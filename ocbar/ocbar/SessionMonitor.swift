import Foundation
import UserNotifications

private struct ServiceEndpoint {
    let url: URL
    let password: String
    let pid: Int32
}

/// `proc_pidinfo` is not exported by the CLT SDK's Darwin module, so the symbol is bound by name.
///
/// `proc_taskinfo` (and `PROC_PIDTASKINFO`) **are** in that module and are used as they come:
/// a hand-written layout with `pti_threads_user`/`system` as `Int32` measures 88 instead of 96,
/// and `proc_pidinfo` then answers 0 with `ENOMEM` — a silent failure. The stride check in
/// `ServiceCPUSampler.sample` is what makes that kind of mismatch visible instead of a zero.
@_silgen_name("proc_pidinfo")
private func ocbar_proc_pidinfo(_ pid: Int32, _ flavor: Int32, _ arg: UInt64,
                                _ buffer: UnsafeMutableRawPointer?, _ buffersize: Int32) -> Int32

/// `proc_listchildpids` is likewise missing from the CLT SDK's Darwin module.
///
/// Its answer is the **number of pids written**, not bytes, and it truncates safely at
/// `buffersize`. The NULL-buffer probe that works
/// for `sysctl` is useless here: `proc_listchildpids(p, NULL, 0)` returned **521** on this machine,
/// an undocumented constant, not a count. The buffer is therefore sized up front and grown once.
@_silgen_name("proc_listchildpids")
private func ocbar_proc_listchildpids(_ ppid: Int32, _ buffer: UnsafeMutableRawPointer?,
                                      _ buffersize: Int32) -> Int32

private struct ServiceCPUSampler {

    private var pid: pid_t?
    private var lastTotals: [pid_t: UInt64] = [:]
    private var lastMach: UInt64?
    private var lastAt: Date?
    private var smoothed: Double?

    private static let riseAlpha = 0.6
    private static let fallAlpha = 0.2
    private static let staleAfter: TimeInterval = 3 * 2
    private static let maxPercent = 999.0
    private static let maxDepth = 8
    private static let maxPIDs = 64

    mutating func reset() {
        pid = nil
        lastTotals = [:]
        lastMach = nil
        lastAt = nil
        smoothed = nil
    }

    mutating func sample(pid newPID: pid_t) -> Double? {
        if pid != newPID {
            reset()
            pid = newPID
        }

        var current: [pid_t: UInt64] = [:]
        let size = Int32(MemoryLayout<proc_taskinfo>.stride)
        for treePID in Self.tree(root: newPID) {
            var info = proc_taskinfo()
            let returned = withUnsafeMutablePointer(to: &info) {
                ocbar_proc_pidinfo(treePID, PROC_PIDTASKINFO, 0, $0, size)
            }
            guard returned == size else { continue }
            current[treePID] = info.pti_total_user &+ info.pti_total_system
        }

        guard current[newPID] != nil else {
            lastTotals = [:]
            lastMach = nil
            lastAt = nil
            smoothed = nil
            return nil
        }

        let now = mach_absolute_time()
        let at = Date()

        guard let baseMach = lastMach, let baseAt = lastAt else {
            lastTotals = current
            lastMach = now
            lastAt = at
            return nil
        }

        let elapsed = at.timeIntervalSince(baseAt)
        guard elapsed > 0, elapsed <= Self.staleAfter, now > baseMach else {
            lastTotals = current
            lastMach = now
            lastAt = at
            smoothed = nil
            return nil
        }

        var delta: UInt64 = 0
        for (treePID, total) in current {
            guard let previous = lastTotals[treePID], total >= previous else { continue }
            delta = delta &+ (total - previous)
        }

        let instant = min(Self.maxPercent,
                          max(0, 100 * Double(delta) / Double(now - baseMach)))

        let value: Double
        if let previous = smoothed {
            value = previous + (instant > previous ? Self.riseAlpha : Self.fallAlpha) * (instant - previous)
        } else {
            value = instant
        }

        smoothed = value
        lastTotals = current
        lastMach = now
        lastAt = at
        return value
    }

    private static func tree(root: pid_t) -> [pid_t] {
        var seen: Set<pid_t> = [root]
        var ordered: [pid_t] = [root]
        var queue: [(pid: pid_t, depth: Int)] = [(root, 0)]
        var head = 0

        while head < queue.count, ordered.count < Self.maxPIDs {
            let (parent, depth) = queue[head]
            head += 1
            guard depth < Self.maxDepth else { continue }
            for child in children(of: parent) where !seen.contains(child) {
                seen.insert(child)
                ordered.append(child)
                queue.append((child, depth + 1))
                if ordered.count >= Self.maxPIDs { break }
            }
        }
        return ordered
    }

    private static func children(of parent: pid_t) -> [pid_t] {
        for capacity in [16, 64] {
            var buffer = [pid_t](repeating: 0, count: capacity)
            let returned = buffer.withUnsafeMutableBytes { raw in
                Int(ocbar_proc_listchildpids(parent, raw.baseAddress, Int32(raw.count)))
            }
            guard returned > 0 else { return [] }
            if returned < capacity || capacity == 64 {
                return Array(buffer[0..<min(returned, capacity)])
            }
        }
        return []
    }
}

@MainActor
class SessionMonitor {
    private(set) var state = AppState()
    private var service: ServiceEndpoint?
    private var previousStatus: [String: SessionStatus] = [:]
    private var previousDir: [String: String] = [:]
    private var sessionIDToPID: [String: Int32] = [:]
    private var focusByPID: [Int32: TmuxPaneRef] = [:]
    private var modelUsable: [String: Int] = [:]
    private var modelUsableFetchedAt: Date?
    private let modelUsableTTL: TimeInterval = 300
    private var contextCache: [String: (ctx: SessionContext, cache: Double?, fetchedAt: Date)] = [:]
    private let contextRefreshInterval: TimeInterval = 2
    private var cpuSampler = ServiceCPUSampler()
    private var failedForms: [String: String] = [:]
    private var formArrivals: [String: UInt64] = [:]
    private var nextFormArrival: UInt64 = 0
    private var scanTimer: Timer?
    private var pollTimer: Timer?
    private let onStateChange: (AppState) -> Void
    var onTransition: ((SessionStatus, SessionReminder, Int32?, String?) -> Void)?
    var onDismiss: ((SessionReminder) -> Void)?

    private static let recentWindow: TimeInterval = 43200

    init(onStateChange: @escaping (AppState) -> Void) {
        self.onStateChange = onStateChange
    }

    func start() {
        Task { await scan() }
        scanTimer = Timer.scheduledTimer(withTimeInterval: 2, repeats: true) { [weak self] _ in
            guard let self else { return }
            Task { await self.scan() }
        }
        pollTimer = Timer.scheduledTimer(withTimeInterval: 0.5, repeats: true) { [weak self] _ in
            guard let self else { return }
            Task { await self.poll() }
        }
    }

    private func scan() async {
        guard let endpoint = readService(), await isReady(endpoint) else {
            service = nil
            sessionIDToPID = [:]
            focusByPID = [:]
            cpuSampler.reset()
            state.serviceCPU = nil
            await poll()
            return
        }
        service = endpoint
        if serviceCPUEnabled {
            state.serviceCPU = cpuSampler.sample(pid: endpoint.pid)
        } else {
            cpuSampler.reset()
            state.serviceCPU = nil
        }
        let pid = endpoint.pid
        let clients = await Task.detached {
            SessionMonitor.attachedClients(servicePID: pid)
        }.value
        sessionIDToPID = clients.sessionIDToPID
        focusByPID = clients.focusByPID
        await poll()
    }

    private func readService() -> ServiceEndpoint? {
        let path = FileManager.default.homeDirectoryForCurrentUser
            .appendingPathComponent(".local/state/opencode/service.json")
        guard let data = try? Data(contentsOf: path),
              let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let urlString = json["url"] as? String,
              let password = json["password"] as? String,
              let pid = (json["pid"] as? NSNumber)?.int32Value,
              let url = URL(string: urlString).flatMap(Self.connectable) else { return nil }
        return ServiceEndpoint(url: url, password: password, pid: pid)
    }

    private static func connectable(_ url: URL) -> URL? {
        guard let host = url.host, host == "0.0.0.0" || host == "::" else { return url }
        guard var components = URLComponents(url: url, resolvingAgainstBaseURL: false) else { return nil }
        components.host = "127.0.0.1"
        return components.url
    }

    private func isReady(_ endpoint: ServiceEndpoint) async -> Bool {
        await getJSON(endpoint: endpoint, path: "api/info") != nil
    }

    private func poll() async {
        guard let endpoint = service else {
            publish(sessions: [])
            return
        }

        guard let sessionsJSON = await getJSON(
                endpoint: endpoint,
                path: "api/session",
                query: [URLQueryItem(name: "limit", value: "100"),
                        URLQueryItem(name: "order", value: "desc")]
              ) as? [String: Any],
              let sessionList = sessionsJSON["data"] as? [[String: Any]] else {
            publish(sessions: [])
            return
        }

        let active = await activeSessions(endpoint)
        let pending = await waitingSessions(endpoint, sessionList: sessionList, active: active)
        let waiting = pending.waiting
        let liveForms = Set(pending.questions.map(\.id))
        failedForms = failedForms.filter { liveForms.contains($0.key) }

        var children: [String: [String]] = [:]
        for s in sessionList {
            guard let id = s["id"] as? String,
                  let parent = s["parentID"] as? String else { continue }
            children[parent, default: []].append(id)
        }

        var sessions: [SessionInfo] = []
        for s in sessionList {
            guard let id = s["id"] as? String,
                  s["parentID"] == nil,
                  let time = s["time"] as? [String: Any],
                  time["archived"] == nil else { continue }

            let viewed = (time["viewed"] as? NSNumber)?.doubleValue

            let descendants = descendantIDs(of: id, children: children)
            let isWaiting = !descendants.isDisjoint(with: waiting)
            let isBusy = !descendants.isDisjoint(with: active)
            let runningSubagents = descendants.intersection(active).subtracting([id]).count
            let outcome = s["outcome"] as? String

            let status: SessionStatus
            if isWaiting {
                status = .waiting
            } else if isBusy {
                status = .busy
            } else if outcome == "failed" {
                status = .error
            } else {
                status = .idle
            }

            let updated = (time["updated"] as? NSNumber)?.doubleValue ?? 0
            let created = (time["created"] as? NSNumber)?.doubleValue ?? 0
            guard isWaiting || isBusy || (viewed ?? 0) > 0 else { continue }

            guard let pid = sessionIDToPID[id] else { continue }
            let dir = (s["location"] as? [String: Any])?["directory"] as? String ?? ""
            let questions = pending.questions.filter {
                descendants.contains($0.sessionID) && failedForms[$0.id] != $0.payload
            }
            sessions.append(SessionInfo(id: id, status: status, projectDir: dir, clientPID: pid,
                                        sessionTitle: s["title"] as? String,
                                        createdAt: created, updatedAt: updated,
                                        runningSubagents: runningSubagents,
                                        questions: questions))
        }

        let visibleIDs = Set(sessions.map(\.id))
        let supersededIDs = Set(sessionList.compactMap { s -> String? in
            guard let id = s["id"] as? String,
                  visibleIDs.contains(id),
                  let source = (s["fork"] as? [String: Any])?["sessionID"] as? String else { return nil }
            return source
        })
        if !supersededIDs.isEmpty {
            sessions.removeAll { supersededIDs.contains($0.id) }
        }

        await fillContext(for: &sessions, endpoint: endpoint)

        publish(sessions: sessions)
    }

    private func descendantIDs(of root: String, children: [String: [String]]) -> Set<String> {
        var result: Set<String> = [root]
        var queue = [root]
        while let current = queue.popLast() {
            for child in children[current] ?? [] where !result.contains(child) {
                result.insert(child)
                queue.append(child)
            }
        }
        return result
    }

    private func activeSessions(_ endpoint: ServiceEndpoint) async -> Set<String> {
        guard let json = await getJSON(endpoint: endpoint, path: "api/session/active") as? [String: Any],
              let data = json["data"] as? [String: Any] else { return [] }
        return Set(data.keys)
    }

    private func waitingSessions(_ endpoint: ServiceEndpoint, sessionList: [[String: Any]], active: Set<String>) async -> PendingInput {
        let now = Date().timeIntervalSince1970 * 1000
        let previousWaiting = Set(previousStatus.compactMap { $0.value == .waiting ? $0.key : nil })

        var directories: Set<String> = []
        for s in sessionList {
            guard let id = s["id"] as? String,
                  let dir = (s["location"] as? [String: Any])?["directory"] as? String,
                  !dir.isEmpty else { continue }
            let updated = ((s["time"] as? [String: Any])?["updated"] as? NSNumber)?.doubleValue ?? 0
            let recent = now - updated <= Self.recentWindow * 1000
            if active.contains(id) || recent || previousWaiting.contains(id) {
                directories.insert(dir)
            }
        }

        guard !directories.isEmpty else { return PendingInput() }

        var input = PendingInput()
        let paths: [(path: String, forms: Bool)] = [("api/form", true), ("api/permission/request", false)]
        for dir in directories.sorted() {
            let query = [URLQueryItem(name: "location[directory]", value: dir)]
            for entry in paths {
                guard let json = await getJSON(endpoint: endpoint, path: entry.path, query: query) as? [String: Any],
                      let items = json["data"] as? [[String: Any]] else { continue }
                for item in items {
                    guard let sessionID = item["sessionID"] as? String else { continue }
                    input.waiting.insert(sessionID)
                    if entry.forms, var question = pendingQuestion(from: item) {
                        question.arrival = arrivalOrder(for: question.id)
                        input.questions.append(question)
                    }
                }
            }
        }
        let live = Set(input.questions.map(\.id))
        formArrivals = formArrivals.filter { live.contains($0.key) }
        return input
    }

    private func arrivalOrder(for formID: String) -> UInt64 {
        if let stamp = formArrivals[formID] { return stamp }
        nextFormArrival += 1
        formArrivals[formID] = nextFormArrival
        return nextFormArrival
    }

    private struct PendingInput {
        var waiting: Set<String> = []
        var questions: [PendingQuestion] = []
    }

    // MARK: - Feature gates

    private var contextUsageEnabled: Bool {
        (UserDefaults.standard.object(forKey: "ocbar.contextUsage") as? Bool) ?? false
    }

    private var promptCacheEnabled: Bool {
        (UserDefaults.standard.object(forKey: "ocbar.promptCache") as? Bool) ?? true
    }

    private var serviceCPUEnabled: Bool {
        (UserDefaults.standard.object(forKey: "ocbar.serviceCPU") as? Bool) ?? true
    }

    // MARK: - Context-window usage

    private func fillContext(for sessions: inout [SessionInfo], endpoint: ServiceEndpoint) async {
        guard contextUsageEnabled || promptCacheEnabled, !sessions.isEmpty else {
            contextCache.removeAll()
            return
        }

        let usableByKey = await modelUsableMap(endpoint: endpoint)
        let now = Date()

        for i in sessions.indices {
            let id = sessions[i].id
            if let cached = contextCache[id], now.timeIntervalSince(cached.fetchedAt) < contextRefreshInterval {
                sessions[i].context = cached.ctx
                sessions[i].cacheFraction = cached.cache
            } else if let readout = await fetchContext(endpoint: endpoint, sessionID: id, usableByKey: usableByKey) {
                contextCache[id] = (readout.context, readout.cache, now)
                sessions[i].context = readout.context
                sessions[i].cacheFraction = readout.cache
            } else {
                sessions[i].context = contextCache[id]?.ctx
                sessions[i].cacheFraction = contextCache[id]?.cache
            }
        }

        let visible = Set(sessions.map(\.id))
        contextCache = contextCache.filter { visible.contains($0.key) }
    }

    private func modelUsableMap(endpoint: ServiceEndpoint) async -> [String: Int] {
        if let fetched = modelUsableFetchedAt, Date().timeIntervalSince(fetched) < modelUsableTTL {
            return modelUsable
        }
        guard let json = await getJSON(endpoint: endpoint, path: "api/model") as? [String: Any],
              let data = json["data"] as? [[String: Any]] else {
            return modelUsable
        }
        var map: [String: Int] = [:]
        for m in data {
            guard let providerID = m["providerID"] as? String,
                  let id = m["id"] as? String else { continue }
            let limit = m["limit"] as? [String: Any]
            let usable = Self.usableCeiling(
                context: (limit?["context"] as? NSNumber)?.intValue,
                input: (limit?["input"] as? NSNumber)?.intValue,
                output: (limit?["output"] as? NSNumber)?.intValue)
            if let usable { map["\(providerID)/\(id)"] = usable }
        }
        modelUsable = map
        modelUsableFetchedAt = Date()
        return map
    }

    private static func usableCeiling(context: Int?, input: Int?, output: Int?) -> Int? {
        if input == nil && context == nil { return nil }
        let outputTokenMax = 32000
        let mx = min(output ?? outputTokenMax, outputTokenMax)
        let reserved = min(20000, mx)
        if let input { return max(0, input - reserved) }
        return max(0, (context ?? 0) - mx)
    }

    private func fetchContext(endpoint: ServiceEndpoint, sessionID: String, usableByKey: [String: Int]) async -> (context: SessionContext, cache: Double?)? {
        guard let json = await getJSON(
                endpoint: endpoint,
                path: "api/session/\(sessionID)/message",
                query: [URLQueryItem(name: "limit", value: "10")]
              ) as? [String: Any],
              let messages = json["data"] as? [[String: Any]] else { return nil }

        guard let assistant = messages.first(where: {
                ($0["type"] as? String) == "assistant" && $0["tokens"] != nil
              }),
              let tokens = assistant["tokens"] as? [String: Any] else { return nil }

        let cache = tokens["cache"] as? [String: Any]
        let input = (tokens["input"] as? NSNumber)?.intValue ?? 0
        let cacheRead = (cache?["read"] as? NSNumber)?.intValue ?? 0
        let used = input
            + ((tokens["output"] as? NSNumber)?.intValue ?? 0)
            + cacheRead
            + ((cache?["write"] as? NSNumber)?.intValue ?? 0)
        let cacheFraction = promptCacheFraction(input: input, cacheRead: cacheRead)

        var limit: Int?
        if let model = assistant["model"] as? [String: Any],
           let providerID = model["providerID"] as? String,
           let modelID = model["id"] as? String {
            limit = usableByKey["\(providerID)/\(modelID)"]
        }

        let fraction: Double? = {
            guard let limit, limit > 0 else { return nil }
            return Double(used) / Double(limit)
        }()

        return (SessionContext(used: used, limit: limit, fraction: fraction), cacheFraction)
    }

    private func publish(sessions: [SessionInfo]) {
        let events = reminderEvents(previousStatus: previousStatus, previousDir: previousDir, sessions: sessions)
        for event in events {
            switch event {
            case .dismiss(let reminder):
                onDismiss?(reminder)
            case .transition(let kind, let reminder, let pid, let title):
                switch kind {
                case .waiting: sendWaitingNotification(projectDir: reminder.projectDir)
                case .idle: sendIdleNotification(projectDir: reminder.projectDir)
                case .busy, .error: break
                }
                onTransition?(kind, reminder, pid, title)
            }
        }

        let visibleIDs = Set(sessions.map(\.id))
        for id in Set(previousStatus.keys).subtracting(visibleIDs) {
            previousDir.removeValue(forKey: id)
            previousStatus.removeValue(forKey: id)
        }

        for session in sessions {
            previousStatus[session.id] = session.status
            previousDir[session.id] = session.projectDir
        }

        let sorted = sessions.sorted { lhs, rhs in
            let lr = attentionRank(lhs.status)
            let rr = attentionRank(rhs.status)
            if lr != rr { return lr < rr }
            let byName = projectName(for: lhs.projectDir).localizedStandardCompare(projectName(for: rhs.projectDir))
            if byName != .orderedSame { return byName == .orderedAscending }
            return lhs.id < rhs.id
        }

        state.sessions = sorted
        onStateChange(state)
    }

    private func attentionRank(_ status: SessionStatus) -> Int {
        switch status {
        case .error: return 0
        case .waiting: return 1
        case .busy: return 2
        case .idle: return 3
        }
    }

    private func projectName(for dir: String) -> String {
        guard !dir.isEmpty && dir != "/" else { return "" }
        return URL(fileURLWithPath: dir).lastPathComponent
    }

    private func getJSON(endpoint: ServiceEndpoint, path: String, query: [URLQueryItem] = []) async -> Any? {
        var components = URLComponents(url: endpoint.url.appendingPathComponent(path), resolvingAgainstBaseURL: false)
        if !query.isEmpty {
            components?.queryItems = query
        }
        guard let url = components?.url else { return nil }

        var request = authenticated(endpoint: endpoint, url: url)
        request.cachePolicy = .reloadIgnoringLocalCacheData

        guard let (data, response) = try? await URLSession.shared.data(for: request),
              (response as? HTTPURLResponse)?.statusCode == 200 else { return nil }
        return try? JSONSerialization.jsonObject(with: data)
    }

    private func authenticated(endpoint: ServiceEndpoint, url: URL) -> URLRequest {
        var request = URLRequest(url: url)
        let token = Data("opencode:\(endpoint.password)".utf8).base64EncodedString()
        request.setValue("Basic \(token)", forHTTPHeaderField: "Authorization")
        return request
    }

    // MARK: - Replying to a question

    func reply(to question: PendingQuestion, answers: [String: QuestionAnswer]) {
        guard let endpoint = service else {
            NSLog("ocbar: form %@ dropped unanswered — no OpenCode service endpoint to reply to", question.id)
            failedForms[question.id] = question.payload
            dropQuestion(question.id)
            return
        }
        let body: [String: Any] = ["answer": answers.mapValues { $0.jsonValue }]
        Task { @MainActor in
            let accepted = await self.postReply(endpoint: endpoint, question: question, body: body)
            if !accepted { self.failedForms[question.id] = question.payload }
            self.dropQuestion(question.id)
        }
    }

    private func postReply(endpoint: ServiceEndpoint, question: PendingQuestion, body: [String: Any]) async -> Bool {
        let path = "api/session/\(question.sessionID)/form/\(question.id)/reply"
        let data: Data
        do {
            data = try JSONSerialization.data(withJSONObject: body)
        } catch {
            NSLog("ocbar: form %@ reply could not be encoded: %@", question.id, error.localizedDescription)
            return false
        }
        var request = authenticated(endpoint: endpoint, url: endpoint.url.appendingPathComponent(path))
        request.httpMethod = "POST"
        request.cachePolicy = .reloadIgnoringLocalCacheData
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = data
        do {
            let (_, response) = try await URLSession.shared.data(for: request)
            guard let status = (response as? HTTPURLResponse)?.statusCode else { return false }
            return (200..<300).contains(status)
        } catch {
            NSLog("ocbar: form %@ reply failed in transport: %@", question.id, error.localizedDescription)
            return false
        }
    }

    private func dropQuestion(_ id: String) {
        for index in state.sessions.indices {
            state.sessions[index].questions.removeAll { $0.id == id }
        }
        onStateChange(state)
    }

    private nonisolated static func attachedClients(servicePID: Int32) -> ClientScan {
        var scan = ClientScan()

        var argvByPID: [Int32: String] = [:]
        let argsOutput = runShell("ps -Ao pid=,args= -ww")
        for line in argsOutput.components(separatedBy: "\n") {
            let cols = line.split(separator: " ", maxSplits: 1, omittingEmptySubsequences: true)
            guard cols.count == 2, let pid = Int32(cols[0]) else { continue }
            argvByPID[pid] = String(cols[1]).trimmingCharacters(in: .whitespacesAndNewlines)
        }

        let published = publishedBindings()

        var clientPIDs: [Int32] = []
        let output = runShell("ps -Ao pid=,comm=")
        for line in output.components(separatedBy: "\n") {
            let cols = line.split(separator: " ", maxSplits: 1, omittingEmptySubsequences: true)
            guard cols.count == 2, let pid = Int32(cols[0]) else { continue }
            let comm = String(cols[1]).trimmingCharacters(in: .whitespacesAndNewlines)
            guard (comm as NSString).lastPathComponent == "opencode" else { continue }
            guard pid != servicePID else { continue }
            clientPIDs.append(pid)
        }

        for pid in clientPIDs.sorted() {
            if let binding = published[pid] {
                if let sessionID = binding.sessionID, scan.sessionIDToPID[sessionID] == nil {
                    scan.sessionIDToPID[sessionID] = pid
                }
                if let pane = binding.pane { scan.focusByPID[pid] = pane }
                continue
            }

            if let argv = argvByPID[pid],
               let sessionID = sessionID(fromArgv: argv),
               scan.sessionIDToPID[sessionID] == nil {
                scan.sessionIDToPID[sessionID] = pid
            }
        }
        return scan
    }

    private struct ClientScan {
        var sessionIDToPID: [String: Int32] = [:]
        var focusByPID: [Int32: TmuxPaneRef] = [:]
    }

    private nonisolated static func publishedBindings() -> [Int32: PublishedBinding] {
        var bindings: [Int32: PublishedBinding] = [:]
        let dir = FileManager.default.homeDirectoryForCurrentUser
            .appendingPathComponent(".local/state/ocbar/bindings")
        guard let files = try? FileManager.default.contentsOfDirectory(
                at: dir,
                includingPropertiesForKeys: nil,
                options: [.skipsHiddenFiles]) else { return [:] }

        let nowMS = Date().timeIntervalSince1970 * 1000

        for file in files where file.pathExtension == "json" {
            guard let data = try? Data(contentsOf: file),
                  let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else { continue }

            let pid: Int32?
            if let jsonPID = (json["pid"] as? NSNumber)?.int32Value {
                pid = jsonPID
            } else if let name = Int32(file.deletingPathExtension().lastPathComponent) {
                pid = name
            } else {
                pid = nil
            }
            guard let pid else { continue }

            guard let updatedAt = (json["updatedAt"] as? NSNumber)?.doubleValue else { continue }
            guard abs(nowMS - updatedAt) <= 15_000 else { continue }

            if let isRoot = json["isRoot"] as? Bool, isRoot == false { continue }

            bindings[pid] = PublishedBinding(
                sessionID: json["sessionID"] as? String,
                pane: (json["tmuxPane"] as? String).map {
                    TmuxPaneRef(pane: $0, socket: json["tmuxSocket"] as? String)
                })
        }
        return bindings
    }

    private struct PublishedBinding {
        let sessionID: String?
        let pane: TmuxPaneRef?
    }

    struct TmuxPaneRef {
        let pane: String
        let socket: String?
    }

    /// The terminal that hosts a client, and whether tmux is showing its pane right now. The two
    /// facts travel together because they are read from the same snapshot, but only the arm-time
    /// cut needs both; the host is remembered even while the pane is hidden.
    struct TerminalHost {
        let appPID: pid_t?
        let isShowing: Bool
    }

    private nonisolated static func sessionID(fromArgv argv: String) -> String? {
        let tokens = argv.split(whereSeparator: { $0 == " " || $0 == "\t" || $0 == "\n" })
        var i = 0
        while i < tokens.count {
            let token = String(tokens[i])
            if token == "--session" || token == "-s" {
                if i + 1 < tokens.count {
                    let id = String(tokens[i + 1])
                    if id.hasPrefix("ses") { return id }
                }
            } else if token.hasPrefix("--session=") {
                let id = String(token.dropFirst("--session=".count))
                if id.hasPrefix("ses") { return id }
            } else if token.hasPrefix("-s=") {
                let id = String(token.dropFirst("-s=".count))
                if id.hasPrefix("ses") { return id }
            }
            i += 1
        }
        return nil
    }

    private nonisolated static func runShell(_ cmd: String) -> String {
        let p = Process()
        p.executableURL = URL(fileURLWithPath: "/bin/sh")
        p.arguments = ["-c", cmd]
        let pipe = Pipe()
        p.standardOutput = pipe
        p.standardError = Pipe()
        try? p.run()
        let data = pipe.fileHandleForReading.readDataToEndOfFile()
        p.waitUntilExit()
        return String(data: data, encoding: .utf8) ?? ""
    }

    /// The tmux pane the monitor currently has for `pid`. Read on the main actor before the
    /// fold's check runs detached: `focusByPID` is main-actor state, and the check must not touch
    /// the main thread once it starts spawning processes.
    func tmuxPane(forClient pid: Int32) -> TmuxPaneRef? {
        focusByPID[pid]
    }

    func focusSession(pid: Int32?) {
        let known = pid.flatMap { focusByPID[$0] }
        Task.detached(priority: .userInitiated) {
            async let raised: Void = SessionMonitor.activateTerminal()
            if let pid { SessionMonitor.showPane(ofClient: pid, known: known) }
            await raised
        }
    }

    private nonisolated static func activateTerminal() {
        let p = Process()
        p.executableURL = URL(fileURLWithPath: "/usr/bin/open")
        p.arguments = ["-a", "Ghostty"]
        try? p.run()
        p.waitUntilExit()
    }

    private nonisolated static func showPane(ofClient pid: pid_t, known: TmuxPaneRef?) {
        if let known, tmux(["switch-client", "-t", known.pane], socket: known.socket).ok { return }
        if let live = paneFromEnvironment(of: pid),
           tmux(["switch-client", "-t", live.pane], socket: live.socket).ok { return }
        guard let tty = controllingTTY(of: pid), let pane = paneID(forTTY: tty) else { return }
        _ = tmux(["switch-client", "-t", pane])
    }

    private nonisolated static func paneFromEnvironment(of pid: pid_t) -> TmuxPaneRef? {
        let env = environment(of: pid)
        guard let pane = env["TMUX_PANE"], !pane.isEmpty else { return nil }
        let socket = env["TMUX"].flatMap { $0.split(separator: ",").first.map(String.init) }
        return TmuxPaneRef(pane: pane, socket: (socket?.isEmpty ?? true) ? nil : socket)
    }

    /// `pid`'s environment block, read from the kernel: same-uid processes only, which is every
    /// client ocbar shows, and no process spawn.
    ///
    /// `KERN_PROCARGS2` hands back one buffer: an `Int32` argc, the exec path, NUL padding, `argc`
    /// argv strings, then the `KEY=VALUE` block. Anything unreadable (a restricted process, a
    /// truncated read) is an empty dictionary — the caller then falls through to the tty route.
    private nonisolated static func environment(of pid: pid_t) -> [String: String] {
        var mib: [Int32] = [CTL_KERN, KERN_PROCARGS2, pid]
        var size = 0
        guard sysctl(&mib, 3, nil, &size, nil, 0) == 0,
              size > MemoryLayout<Int32>.size else { return [:] }
        var buf = [UInt8](repeating: 0, count: size)
        guard buf.withUnsafeMutableBytes({ sysctl(&mib, 3, $0.baseAddress, &size, nil, 0) }) == 0 else { return [:] }
        let end = min(size, buf.count)

        var argc: Int32 = 0
        memcpy(&argc, buf, MemoryLayout<Int32>.size)
        var i = MemoryLayout<Int32>.size
        while i < end && buf[i] != 0 { i += 1 }
        while i < end && buf[i] == 0 { i += 1 }
        var arg = 0
        while arg < Int(argc) && i < end {
            while i < end && buf[i] != 0 { i += 1 }
            i += 1
            arg += 1
        }

        var env: [String: String] = [:]
        while i < end && buf[i] != 0 {
            let start = i
            while i < end && buf[i] != 0 { i += 1 }
            let pair = String(decoding: buf[start..<i], as: UTF8.self)
            if let eq = pair.firstIndex(of: "=") {
                env[String(pair[pair.startIndex..<eq])] = String(pair[pair.index(after: eq)...])
            }
            i += 1
        }
        return env
    }

    private nonisolated static func controllingTTY(of pid: pid_t) -> String? {
        var mib: [Int32] = [CTL_KERN, KERN_PROC, KERN_PROC_PID, pid]
        var info = kinfo_proc()
        var size = MemoryLayout<kinfo_proc>.stride
        let rc = mib.withUnsafeMutableBufferPointer { sysctl($0.baseAddress, 4, &info, &size, nil, 0) }
        // `e_tdev` is NODEV (-1) for a process with no controlling terminal, and 0 when the kernel
        // has nothing to say; both mean "not in a terminal" here.
        guard rc == 0, info.kp_eproc.e_tdev != -1, info.kp_eproc.e_tdev != 0 else { return nil }
        var buf = [CChar](repeating: 0, count: Int(MAXPATHLEN))
        guard devname_r(info.kp_eproc.e_tdev, S_IFCHR, &buf, Int32(buf.count)) != nil else { return nil }
        return String(cString: buf)
    }

    private nonisolated static func paneID(forTTY tty: String) -> String? {
        let want = Substring("/dev/" + tty)
        for line in tmux(["list-panes", "-a", "-F", "#{pane_tty} #{pane_id}"]).out.split(separator: "\n") {
            let fields = line.split(separator: " ", omittingEmptySubsequences: true)
            if fields.count == 2, fields[0] == want { return String(fields[1]) }
        }
        return nil
    }

    /// Run `tmux` and report its stdout and whether it succeeded.
    ///
    /// `tmux` lives in Homebrew's paths that a GUI app's `PATH` does not include, so the binary is
    /// found by absolute path — no `sh` wrapper — and the environment is inherited untouched, so the
    /// server (and its socket directory) is the one the user is actually attached to.
    ///
    /// `socket` is passed as `-S` when the caller got it from a client's own `$TMUX`: that names the
    /// exact server socket, instead of leaving tmux to guess it from `TMUX_TMPDIR`/`TMPDIR`, which a
    /// GUI app's environment can answer differently from the shell's.
    private nonisolated static func tmux(_ args: [String], socket: String? = nil) -> (out: String, ok: Bool) {
        let candidates = ["/opt/homebrew/bin/tmux", "/usr/local/bin/tmux", "/opt/local/bin/tmux"]
        guard let path = candidates.first(where: { FileManager.default.isExecutableFile(atPath: $0) })
        else { return ("", false) }
        let p = Process()
        p.executableURL = URL(fileURLWithPath: path)
        p.arguments = socket.map { ["-S", $0] + args } ?? args
        let out = Pipe()
        p.standardOutput = out
        p.standardError = Pipe()
        try? p.run()
        let data = out.fileHandleForReading.readDataToEndOfFile()
        p.waitUntilExit()
        return (String(data: data, encoding: .utf8) ?? "", p.terminationStatus == 0)
    }

    // MARK: - Terminal host

    /// The **application** that owns the terminal client `pid` runs in, plus whether tmux is
    /// showing that client's pane. Only tmux sessions are ever answered: outside tmux there is no
    /// pane to ask, and "the terminal app is in front" alone would claim a session in a background
    /// tab is seen.
    ///
    /// `appPID` is resolved **even while the pane is hidden** — an alert can fire with its session
    /// in a background tmux window, and the app has to be remembered so a later switch to that
    /// window can be noticed (`paneShows` is the watcher's one-spawn query). `isShowing` is the
    /// same snapshot's pane gate, for the arm-time cut.
    ///
    /// The facts are built here — one `ps` table, and tmux asked for its raw pane facts — and the
    /// decisions are `terminalHostAppPID` and `tmuxPaneShows` in `Models.swift`, so the pane gate,
    /// the tmux-only rule and the process walk are pinned by the pure test runner.
    ///
    /// The binding's recorded pane is used when it has one — the plugin publishes it, so tmux need
    /// not be asked which pane the client's tty belongs to — and its socket comes along so a
    /// second server cannot answer for the wrong one. A binding from before those fields existed
    /// falls back to the client's tty. Off the main thread by construction: callers run it detached.
    nonisolated static func terminalHost(forClient pid: Int32, pane: TmuxPaneRef?) -> TerminalHost {
        let table = processTable()
        // The tmux-only rule is repeated inside the pure rule, but this guard is what keeps tmux
        // from being spawned at all for a client that is not in a pane.
        guard isTmuxClient(pid, processes: table) else {
            return TerminalHost(appPID: nil, isShowing: false)
        }
        let paneState: TmuxPaneState?
        if let pane {
            paneState = tmuxPaneState(pane: pane.pane, socket: pane.socket)
        } else if let tty = table.first(where: { $0.pid == pid })?.tty, !tty.isEmpty, tty != "??" {
            paneState = tmuxPaneState(pane: nil, tty: tty, socket: nil)
        } else {
            paneState = nil
        }
        return TerminalHost(
            appPID: terminalHostAppPID(clientPID: pid, processes: table, paneState: paneState),
            isShowing: tmuxPaneShows(paneState)
        )
    }

    /// Whether tmux is showing `pane` right now, in **one** spawn: the reveal watcher's query.
    /// Any failure — no tmux, no server, a pane that vanished — answers false and the reminder
    /// keeps its hold.
    nonisolated static func paneShows(_ pane: TmuxPaneRef) -> Bool {
        let out = tmux(["display-message", "-p", "-t", pane.pane,
                        "#{pane_active} #{window_active} #{session_attached}"], socket: pane.socket).out
        let fields = out.split(separator: " ", omittingEmptySubsequences: true)
        guard fields.count >= 3 else { return false }
        return fields[0] == "1" && fields[1] == "1" && (Int(fields[2]) ?? 0) > 0
    }

    private nonisolated static func processTable() -> [TerminalProcess] {
        var table: [TerminalProcess] = []
        for line in runShell("ps -Ao pid=,ppid=,tty=,comm=").split(separator: "\n") {
            // `comm` can hold spaces (`Google Chrome Helper`), so it takes the rest of the line.
            let fields = line.split(separator: " ", maxSplits: 3, omittingEmptySubsequences: true)
            guard fields.count == 4, let pid = Int32(fields[0]), let ppid = Int32(fields[1]) else { continue }
            // `ps` pads its columns, and the remainder taken past `maxSplits` keeps that padding —
            // without the trim, `comm` reads "      tmux" and matches no bundle path.
            table.append(TerminalProcess(pid: pid, ppid: ppid,
                                         tty: fields[2].trimmingCharacters(in: .whitespaces),
                                         comm: fields[3].trimmingCharacters(in: .whitespaces)))
        }
        return table
    }

    /// The raw facts about one pane: whether it is the active pane, whether its window is active,
    /// how many clients are attached, and the tty of a client attached to its session. The fold
    /// decides what "showing" means; collapsing them here would put the rule outside the seam.
    ///
    /// The pane is named by id when the binding carried one, and by its tty otherwise (the client
    /// inherits the pane's tty, so it is the pane's tty as `ps` prints it). The client's tty comes
    /// back because it is the only route to the app: the pane's shell hangs off the daemonized
    /// tmux server, and the terminal is a parent of the attached **client**.
    private nonisolated static func tmuxPaneState(pane: String?, tty: String? = nil,
                                                  socket: String?) -> TmuxPaneState? {
        let panes = tmux(["list-panes", "-a", "-F",
                          "#{pane_id} #{pane_tty} #{session_name} #{pane_active} #{window_active} #{session_attached}"],
                         socket: socket).out
        var session: Substring?
        var paneActive = false
        var windowActive = false
        var attachedClients = 0
        for line in panes.split(separator: "\n") {
            let fields = line.split(separator: " ", omittingEmptySubsequences: true)
            guard fields.count >= 6 else { continue }
            let matches = pane.map { $0 == fields[0] } ?? tty.map { Substring("/dev/" + $0) == fields[1] }
            guard matches == true else { continue }
            paneActive = fields[3] == "1"
            windowActive = fields[4] == "1"
            attachedClients = Int(fields[5]) ?? 0
            session = fields[2]
            break
        }
        guard let session else { return nil }
        let clients = tmux(["list-clients", "-F", "#{client_tty} #{client_session}"], socket: socket).out
        var clientTTY: String?
        for line in clients.split(separator: "\n") {
            let fields = line.split(separator: " ", omittingEmptySubsequences: true)
            guard fields.count >= 2, fields[1] == session else { continue }
            // `/dev/ttys000` → `ttys000`, the form `ps` prints.
            clientTTY = (String(fields[0]) as NSString).lastPathComponent
            break
        }
        return TmuxPaneState(paneActive: paneActive, windowActive: windowActive,
                             attachedClients: attachedClients, clientTTY: clientTTY)
    }

    private func sendIdleNotification(projectDir: String) {
        let name = displayName(for: projectDir)
        let content = UNMutableNotificationContent()
        content.title = "Session ready"
        content.body = "\(name) is waiting for input"
        content.sound = .default
        UNUserNotificationCenter.current().add(
            UNNotificationRequest(identifier: UUID().uuidString, content: content, trigger: nil)
        )
    }

    private func sendWaitingNotification(projectDir: String) {
        let name = displayName(for: projectDir)
        let content = UNMutableNotificationContent()
        content.title = "Question pending"
        content.body = "\(name) is waiting for you to answer a question"
        content.sound = .default
        UNUserNotificationCenter.current().add(
            UNNotificationRequest(identifier: UUID().uuidString, content: content, trigger: nil)
        )
    }

    private func displayName(for dir: String) -> String {
        guard !dir.isEmpty && dir != "/" else { return "OpenCode" }
        return URL(fileURLWithPath: dir).lastPathComponent
    }
}