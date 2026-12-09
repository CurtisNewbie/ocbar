import AppKit
import Foundation

enum SessionStatus: String {
    case idle, busy, waiting, error
}

struct SessionContext: Equatable {
    var used: Int
    var limit: Int?
    var fraction: Double?
}

// MARK: - Context-usage presentation

/// How context usage is rendered; mirrors the UserDefaults key
/// `ocbar.contextUsageDisplay`.
enum ContextDisplayMode: String, CaseIterable {
    case percent
    case tokens
    case both

    var displayName: String {
        switch self {
        case .percent: return "Percent"
        case .tokens: return "Tokens used"
        case .both: return "Percent + tokens"
        }
    }
}

enum ContextBand: String {
    case none
    case warn
    case critical
    case unknown

    var glyph: String? {
        switch self {
        case .warn: return "exclamationmark.triangle.fill"
        case .critical: return "exclamationmark.octagon.fill"
        case .none, .unknown: return nil
        }
    }

    var menuColor: NSColor {
        switch self {
        case .critical: return .systemRed
        case .warn: return .systemOrange
        case .none: return .labelColor
        case .unknown: return .tertiaryLabelColor
        }
    }

    var inBand: Bool { self == .warn || self == .critical }
}

enum ContextUsageContent: Equatable {
    case placeholder(String)
    case usage(tokensText: String, percentText: String)
}

struct ContextUsagePresentation: Equatable {
    let content: ContextUsageContent
    let band: ContextBand

    static let noCompletedTurn = "Context — no completed turn yet"
    static let unknownLimit = "Context unknown — model limit unavailable"

    /// `warn` and `critical` are absolute token counts, not percentages.
    init(context: SessionContext?, warn: Int, critical: Int) {
        guard let context else {
            content = .placeholder(Self.noCompletedTurn)
            band = .unknown
            return
        }
        guard let limit = context.limit, limit > 0 else {
            content = .placeholder(Self.unknownLimit)
            band = .unknown
            return
        }
        let pct = Self.percent(used: context.used, limit: limit, fraction: context.fraction)
        if context.used >= critical {
            band = .critical
        } else if context.used >= warn {
            band = .warn
        } else {
            band = .none
        }
        content = .usage(
            tokensText: "\(compactTokens(context.used)) / \(compactTokens(limit)) tokens",
            percentText: "\(pct)%"
        )
    }

    private static func percent(used: Int, limit: Int, fraction: Double?) -> Int {
        if let fraction {
            return min(100, max(0, Int((fraction * 100).rounded())))
        }
        return min(100, max(0, Int((Double(used) / Double(limit) * 100).rounded())))
    }

    func displayText(_ display: ContextDisplayMode) -> String {
        switch content {
        case .placeholder(let text):
            return text
        case .usage(let tokensText, let percentText):
            switch display {
            case .percent: return percentText
            case .tokens: return tokensText
            case .both: return "\(tokensText) · \(percentText)"
            }
        }
    }
}

func compactTokens(_ value: Int) -> String {
    if value >= 1_000_000 {
        let millions = Double(value) / 1_000_000
        return millions == millions.rounded() ? "\(Int(millions))M" : String(format: "%.1fM", millions)
    }
    if value >= 1_000 {
        let thousands = Double(value) / 1_000
        return thousands == thousands.rounded() ? "\(Int(thousands))k" : String(format: "%.1fk", thousands)
    }
    return "\(value)"
}

// MARK: - Prompt cache

func promptCacheFraction(input: Int, cacheRead: Int) -> Double? {
    let total = input + cacheRead
    guard total > 0 else { return nil }
    return min(1, max(0, Double(cacheRead) / Double(total)))
}

func promptCacheLabel(_ fraction: Double) -> String {
    String(format: "Cache %.1f%%", min(1, max(0, fraction)) * 100)
}

// MARK: - Pending question forms

let islandQuestionOtherLabel = "Other…"

let islandQuestionUnsupportedText = "Answer in terminal"

struct QuestionOption: Equatable {
    let value: String
    let label: String
    let detail: String?
    let isOther: Bool
    let flag: Bool?
}

enum QuestionAnswer: Equatable {
    case text(String)
    case flag(Bool)
    case list([String])

    var jsonValue: Any {
        switch self {
        case .text(let value): return value
        case .flag(let value): return value
        case .list(let values): return values
        }
    }

    var isEmpty: Bool {
        switch self {
        case .text(let value): return value.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        case .flag: return false
        case .list(let values): return values.isEmpty
        }
    }
}

enum QuestionFieldKind: Equatable {
    case text
    case flag
    case list
    case unsupported
}

/// The field types the server's `Form.Field` carries. Three are drawn; the rest are
/// named as terminal-only rather than dropped, so the card never offers a half-answer.
enum QuestionFieldType: String {
    case string
    case number
    case integer
    case boolean
    case multiselect
    case external
}

private let questionTruthyValues: Set<String> = ["true", "1", "yes"]

struct QuestionField: Equatable {
    let key: String
    let body: String
    let required: Bool
    let kind: QuestionFieldKind
    let options: [QuestionOption]
    let defaultAnswer: QuestionAnswer?

    var allowsText: Bool { kind == .text && (options.last?.isOther ?? false) }

    func showsTextEntry(answer: QuestionAnswer?) -> Bool {
        guard allowsText else { return false }
        if case .text(let value)? = answer,
           !options.contains(where: { !$0.isOther && $0.value == value }) {
            return true
        }
        return options.allSatisfy { $0.isOther }
    }

    func isSelected(_ option: QuestionOption, answer: QuestionAnswer?) -> Bool {
        guard let answer, !option.isOther else { return false }
        switch answer {
        case .text(let value): return option.value == value
        case .list(let values): return values.contains(option.value)
        case .flag(let value): return option.flag == value
        }
    }
}

struct PendingQuestion: Equatable {
    let id: String
    /// The session blocked on it — the reply's path segment, which is the form's
    /// own session and not necessarily the root row it is drawn under.
    let sessionID: String
    let fields: [QuestionField]
    let answerable: Bool
    let payload: String
    var arrival: UInt64 = 0

    var defaultAnswers: [String: QuestionAnswer] {
        var result: [String: QuestionAnswer] = [:]
        for field in fields {
            guard let answer = field.defaultAnswer, result[field.key] == nil else { continue }
            result[field.key] = answer
        }
        return result
    }
}

private func questionText(title: String?, description: String?, key: String) -> String {
    func flattened(_ text: String?) -> String? {
        let flat = (text ?? "").split(whereSeparator: { $0.isWhitespace }).joined(separator: " ")
        return flat.isEmpty ? nil : flat
    }
    return flattened(description) ?? flattened(title) ?? key
}

func pendingQuestion(from json: [String: Any]) -> PendingQuestion? {
    guard let id = json["id"] as? String,
          let sessionID = json["sessionID"] as? String,
          let rawFields = json["fields"] as? [[String: Any]], !rawFields.isEmpty else { return nil }
    let fields = rawFields.compactMap(questionField(from:))
    guard !fields.isEmpty else { return nil }
    let payload = (try? JSONSerialization.data(withJSONObject: json, options: [.sortedKeys]))
        .flatMap { String(data: $0, encoding: .utf8) } ?? ""
    return PendingQuestion(
        id: id,
        sessionID: sessionID,
        fields: fields,
        answerable: fields.allSatisfy { $0.kind != .unsupported },
        payload: payload
    )
}

func islandQuestionHead(in queues: [[PendingQuestion]], hidden: Set<String>) -> (form: PendingQuestion?, count: Int) {
    var head: PendingQuestion?
    var count = 0
    for queue in queues {
        for form in queue {
            guard !hidden.contains(form.id) else { continue }
            count += 1
            if head == nil || form.arrival < head!.arrival { head = form }
        }
    }
    return (head, count)
}

private func questionField(from json: [String: Any]) -> QuestionField? {
    guard let key = json["key"] as? String else { return nil }
    let body = questionText(
        title: json["title"] as? String,
        description: json["description"] as? String,
        key: key
    )
    let required = (json["required"] as? Bool) ?? false
    let rawOptions = json["options"] as? [[String: Any]] ?? []
    // Absent `custom` behaves as allowed; only an explicit `false` refuses free text.
    let custom = (json["custom"] as? Bool) ?? true

    func options(_ flag: Bool? = nil) -> [QuestionOption] {
        rawOptions.compactMap { option in
            guard let value = option["value"] as? String else { return nil }
            let label = (option["label"] as? String).flatMap { $0.isEmpty ? nil : $0 } ?? value
            let detail = (option["description"] as? String).flatMap { $0.isEmpty ? nil : $0 }
            let truthy = questionTruthyValues.contains(value.lowercased())
            return QuestionOption(value: value, label: label, detail: detail, isOther: false,
                                  flag: flag.map { _ in truthy })
        }
    }

    let kind: QuestionFieldKind
    var rows: [QuestionOption]
    switch QuestionFieldType(rawValue: json["type"] as? String ?? "") {
    case .string:
        kind = .text
        rows = options()
        if custom {
            rows.append(QuestionOption(value: "", label: islandQuestionOtherLabel,
                                       detail: nil, isOther: true, flag: nil))
        } else if rows.isEmpty {
            return QuestionField(key: key, body: body, required: required,
                                 kind: .unsupported, options: [], defaultAnswer: nil)
        }
    case .boolean:
        kind = .flag
        rows = options(true)
        if rows.isEmpty {
            rows = [
                QuestionOption(value: "true", label: "Yes", detail: nil, isOther: false, flag: true),
                QuestionOption(value: "false", label: "No", detail: nil, isOther: false, flag: false)
            ]
        }
    case .multiselect:
        kind = .list
        rows = options()
        if custom {
            rows.append(QuestionOption(value: "", label: islandQuestionOtherLabel,
                                       detail: nil, isOther: true, flag: nil))
        } else if rows.isEmpty {
            return QuestionField(key: key, body: body, required: required,
                                 kind: .unsupported, options: [], defaultAnswer: nil)
        }
    case .number, .integer, .external, .none:
        return QuestionField(key: key, body: body, required: required,
                             kind: .unsupported, options: [], defaultAnswer: nil)
    }
    return QuestionField(key: key, body: body, required: required, kind: kind, options: rows,
                         defaultAnswer: questionDefaultAnswer(kind: kind, json: json))
}

private func questionDefaultAnswer(kind: QuestionFieldKind, json: [String: Any]) -> QuestionAnswer? {
    guard let raw = json["default"] else { return nil }
    switch kind {
    case .text: return (raw as? String).map { .text($0) }
    case .flag: return (raw as? Bool).map { .flag($0) }
    case .list: return (raw as? [String]).map { .list($0) }
    case .unsupported: return nil
    }
}

struct SessionInfo: Equatable {
    let id: String
    var status: SessionStatus
    var projectDir: String
    var clientPID: Int32? = nil
    /// Optional display title from the session JSON `title` field.
    var sessionTitle: String? = nil
    /// Session creation timestamp in milliseconds (session JSON `time.created`).
    var createdAt: TimeInterval = 0
    /// Last-update timestamp in milliseconds (session JSON `time.updated`), 0
    /// when the payload carries none. It is the same read the monitor already
    /// does to decide visibility, so the card's last-touch stamp costs no extra
    /// request.
    var updatedAt: TimeInterval = 0
    var context: SessionContext? = nil
    var cacheFraction: Double? = nil
    var runningSubagents: Int = 0
    var questions: [PendingQuestion] = []
}

struct SessionReminder: Equatable {
    let sessionID: String
    let projectDir: String
}

enum ReminderEvent: Equatable {
    case dismiss(SessionReminder)
    case transition(kind: SessionStatus, reminder: SessionReminder, pid: Int32?, title: String?)
}

func reminderEvents(
    previousStatus: [String: SessionStatus],
    previousDir: [String: String],
    sessions: [SessionInfo]
) -> [ReminderEvent] {
    var events: [ReminderEvent] = []
    let visibleIDs = Set(sessions.map(\.id))
    for id in Set(previousStatus.keys).subtracting(visibleIDs) {
        guard let dir = previousDir[id] else { continue }
        events.append(.dismiss(SessionReminder(sessionID: id, projectDir: dir)))
    }
    for session in sessions {
        let prev = previousStatus[session.id] ?? .idle
        let reminder = SessionReminder(sessionID: session.id, projectDir: session.projectDir)
        if (prev == .waiting && session.status != .waiting) || (prev == .idle && session.status == .busy) {
            events.append(.dismiss(reminder))
        }
        if prev != .waiting && session.status == .waiting {
            events.append(.transition(kind: .waiting, reminder: reminder,
                                      pid: session.clientPID, title: session.sessionTitle))
        }
        if prev == .busy && session.status == .idle {
            events.append(.transition(kind: .idle, reminder: reminder,
                                      pid: session.clientPID, title: session.sessionTitle))
        }
    }
    return events
}

// MARK: - Alert hold

/// The deadline an armed hold keeps when a shorter one is requested, or nil to leave it alone.
///
/// Only ever moves a deadline **earlier**. `armed` is the deadline already booked, so a request
/// that would land at or after it is a no-op: the caller can be an app activation that fires
/// repeatedly (bring the terminal forward, click in it, come back) and a naive re-arm would push
/// the fold out on every one of them. `minimum` is the same floor the arm itself applies, so a
/// caller cannot request a hold shorter than the surface allows.
func shortenedHold(armed: Date, now: Date, requested: TimeInterval, minimum: TimeInterval) -> Date? {
    let target = now.addingTimeInterval(max(requested, minimum))
    return target < armed ? target : nil
}

enum BubblePosition: String, CaseIterable {
    case topCenter
    case topLeft
    case topRight
    case bottomLeft
    case bottomRight

    var displayName: String {
        switch self {
        case .topCenter: return "Top center"
        case .topLeft: return "Top left"
        case .topRight: return "Top right"
        case .bottomLeft: return "Bottom left"
        case .bottomRight: return "Bottom right"
        }
    }
}

func bubblePositions(_ configured: [BubblePosition], islandEnabled: Bool) -> [BubblePosition] {
    guard islandEnabled else { return configured }
    let placed = configured.filter { $0 != .topCenter }
    return placed.isEmpty ? [.bottomRight] : placed
}

struct BubbleLayout {
    let title: String
    let body: String?

    var compact: Bool { body == nil }
    var height: CGFloat { compact ? 44 : 64 }
}

func bubbleLayout(
    projectName: String,
    statusWord: String,
    sessionTitle: String?,
    showTitles: Bool,
    islandEnabled: Bool
) -> BubbleLayout {
    if islandEnabled {
        return BubbleLayout(title: projectName, body: nil)
    }
    let trimmed = (sessionTitle ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
    let body = (showTitles && !trimmed.isEmpty) ? trimmed : statusWord
    return BubbleLayout(title: projectName, body: body)
}

func isDarkCard(_ color: NSColor) -> Bool {
    let rgb = color.usingColorSpace(.deviceRGB) ?? color
    let luminance = 0.299 * rgb.redComponent + 0.587 * rgb.greenComponent + 0.114 * rgb.blueComponent
    return luminance < 0.5
}

func bubbleCardWidth(compact: Bool, titleWidth: CGFloat) -> CGFloat {
    guard compact else { return 340 }
    return min(340, max(160, 94 + titleWidth))
}

func durationText(minutes: Int) -> String {
    let h = minutes / 60
    let m = minutes % 60
    if h > 0 { return m > 0 ? "\(h)h\(m)m" : "\(h)h" }
    return "\(m)m"
}

func formatDurationLabel(sinceMS: TimeInterval, nowMS: TimeInterval) -> String {
    guard sinceMS > 0 else { return "" }
    let minutes = max(0, Int((nowMS - sinceMS) / 60_000))
    return durationText(minutes: minutes)
}

func formatStampLabel(updatedMS: TimeInterval, createdMS: TimeInterval, nowMS: TimeInterval) -> String {
    guard updatedMS > 0 else { return "" }
    guard updatedMS - createdMS >= 60_000 else { return "" }
    let minutes = max(0, Int((nowMS - updatedMS) / 60_000))
    return minutes == 0 ? "now" : durationText(minutes: minutes)
}

func sessionFolderName(for session: SessionInfo) -> String {
    if !session.projectDir.isEmpty && session.projectDir != "/" {
        return URL(fileURLWithPath: session.projectDir).lastPathComponent
    }
    return session.id.isEmpty ? "session" : String(session.id.suffix(6))
}

func flattenedSessionTitle(_ session: SessionInfo) -> String? {
    let cleaned = (session.sessionTitle ?? "")
        .split(whereSeparator: { $0.isWhitespace })
        .joined(separator: " ")
    return cleaned.isEmpty ? nil : cleaned
}

// MARK: - Terminal host detection

/// One row of `ps -Ao pid=,ppid=,tty=,comm=`.
struct TerminalProcess: Equatable {
    let pid: Int32
    let ppid: Int32
    let tty: String
    let comm: String
}

/// What tmux says about the pane a client runs in: the three raw view facts and the tty of an
/// attached client (the terminal surface's own tty). "Showing" is the fold's decision, not
/// tmux's: it is the active pane of the active window with at least one client attached.
struct TmuxPaneState: Equatable {
    let paneActive: Bool
    let windowActive: Bool
    let attachedClients: Int
    let clientTTY: String?
}

/// Whether the client runs inside a tmux pane, read off its ancestor chain: a pane's shell is a
/// child of the tmux *server*, so the server appears in the chain even though the client's own
/// ppid chain never reaches the terminal. Outside tmux there is no pane to ask, and the fold's
/// answer is "not showing" rather than a guess from the frontmost application.
func isTmuxClient(_ clientPID: Int32, processes: [TerminalProcess]) -> Bool {
    var table: [Int32: TerminalProcess] = [:]
    for process in processes { table[process.pid] = process }
    return terminalAncestors(of: clientPID, in: table)?
        .contains { ($0.comm as NSString).lastPathComponent == "tmux" } ?? false
}

/// The **application** that owns the terminal client `clientPID` runs in, or nil when its chain
/// never reaches a bundle.
///
/// This is the pure decision core: a process table and tmux's raw pane facts are handed in,
/// nothing is spawned and no AppKit is touched. `SessionMonitor.terminalHost` builds the facts.
///
/// The host is resolved **whether or not the pane is showing**: an alert can fire while its
/// session sits in a background tmux window, and the app must still be remembered so a later
/// switch to that window can be noticed. What the pane shows is `tmuxPaneShows`, and the fold's
/// arm-time rule (`terminalHostAppForFold`) requires both.
///
/// The walk is the ppid chain, with one hop for tmux: a pane's shell hangs off the daemonized
/// server, and the terminal is a parent of the attached **client**, so the walk continues from
/// whichever process holds `clientTTY`. The first ancestor that is a bundled application's main
/// executable is the terminal; matching the bundle layout keeps this free of LaunchServices, and
/// `login`, the shell and `tmux` themselves cannot be mistaken for one.
///
/// The tab across different tmux sessions is the residual that `docs/session-monitoring.md` owns.
func terminalHostAppPID(clientPID: Int32,
                        processes: [TerminalProcess],
                        paneState: TmuxPaneState?) -> Int32? {
    var table: [Int32: TerminalProcess] = [:]
    for process in processes { table[process.pid] = process }
    guard var chain = terminalAncestors(of: clientPID, in: table) else { return nil }

    if chain.contains(where: { ($0.comm as NSString).lastPathComponent == "tmux" }) {
        guard let paneState,
              let clientTTY = paneState.clientTTY,
              let holder = processes.first(where: { $0.tty == clientTTY }),
              let clientChain = terminalAncestors(of: holder.pid, in: table) else { return nil }
        chain = clientChain
    }
    return chain.first { $0.comm.contains(".app/Contents/MacOS/") }?.pid
}

/// tmux's own view state for a pane: it is the active pane of its active window, with at least
/// one client attached. Any of the three failing means the session is not on screen, whatever the
/// terminal application is doing — the whole reason the pane half exists.
func tmuxPaneShows(_ paneState: TmuxPaneState?) -> Bool {
    guard let paneState else { return false }
    return paneState.paneActive && paneState.windowActive && paneState.attachedClients > 0
}

/// The reveal watcher's one-spawn answer — `display-message -p '#{pane_active} #{window_active}
/// #{session_attached}'` — as a bool. Split on any whitespace, not on spaces: tmux ends the line
/// with a newline, and a space-only split leaves `1\n` on the last field, which reads as no
/// number and turns every showing answer into a false one.
func tmuxPaneShows(displayMessage: String) -> Bool {
    let fields = displayMessage.split(whereSeparator: { $0.isWhitespace })
    guard fields.count >= 3 else { return false }
    return fields[0] == "1" && fields[1] == "1" && (Int(fields[2]) ?? 0) > 0
}

/// The fold's arm-time answer: the host, but only for a tmux pane that tmux is showing. Outside
/// tmux it is nil, so a reminder is never shortened on a guess about which tab is in front.
func terminalHostAppForFold(clientPID: Int32,
                            processes: [TerminalProcess],
                            paneState: TmuxPaneState?) -> Int32? {
    guard isTmuxClient(clientPID, processes: processes), tmuxPaneShows(paneState) else { return nil }
    return terminalHostAppPID(clientPID: clientPID, processes: processes, paneState: paneState)
}

/// `pid` and its parents, nearest first. Capped, because a ppid cycle would spin here forever.
private func terminalAncestors(of pid: Int32,
                               in table: [Int32: TerminalProcess]) -> [TerminalProcess]? {
    var chain: [TerminalProcess] = []
    var seen: Set<Int32> = []
    var current = pid
    while chain.count < 32, !seen.contains(current), let entry = table[current] {
        seen.insert(current)
        chain.append(entry)
        current = entry.ppid
    }
    return chain.isEmpty ? nil : chain
}

enum AggregateStatus {
    case none, busy, idle, error
}

struct AppState {
    var sessions: [SessionInfo] = []

    var serviceCPU: Double?

    var aggregate: AggregateStatus {
        if sessions.isEmpty { return .none }
        if sessions.contains(where: { $0.status == .error }) { return .error }
        if sessions.contains(where: { $0.status == .idle }) { return .idle }
        return .busy
    }
}

func islandDropOffset(elapsed: TimeInterval, distance: CGFloat, response: TimeInterval, damping: CGFloat) -> CGFloat {
    guard distance > 0, response > 0 else { return 0 }
    guard elapsed > 0 else { return distance }
    let omega = 2 * Double.pi / response
    let envelope = distance * CGFloat(exp(-damping * omega * elapsed))
    guard envelope >= dropSettleFloor else { return 0 }
    return envelope * abs(cos(omega * elapsed))
}

private let dropSettleFloor: CGFloat = 0.5

func islandHopOffset(elapsed: TimeInterval, hopDuration: TimeInterval, travel: CGFloat) -> CGFloat {
    guard travel > 0, hopDuration > 0 else { return 0 }
    guard elapsed > 0, elapsed < hopDuration else { return 0 }
    return travel * CGFloat((1 - cos(2 * Double.pi * elapsed / hopDuration)) / 2)
}

let islandHopDuration: TimeInterval = 0.09

let islandHopHoverDwell: TimeInterval = 0.3

func islandHopStopsOnHover(insideSeconds: TimeInterval?) -> Bool {
    guard let insideSeconds else { return false }
    return insideSeconds >= islandHopHoverDwell
}

struct SSEEvent {
    let type: String
    let data: String
}
