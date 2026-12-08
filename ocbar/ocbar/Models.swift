import AppKit
import Foundation

enum SessionStatus: String {
    case idle, busy, waiting, error
}

/// Context-window usage for a session, derived from its most recent completed
/// assistant turn and the model's usable ceiling. `limit` is nil when the
/// model's limit info is unknown; `fraction` is nil when `limit` is nil/0.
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

/// Severity band for a session's context usage. One vocabulary for the colour
/// and glyph both surfaces paint with, so the menubar detail row and the island
/// row can never disagree about what "in the red" looks like.
enum ContextBand: String {
    case none
    case warn
    case critical
    /// No completed turn yet, or the model's limit is unknown.
    case unknown

    /// The band glyph. Nil out of band and for placeholders, matching the
    /// dropdown (which draws nothing there).
    var glyph: String? {
        switch self {
        case .warn: return "exclamationmark.triangle.fill"
        case .critical: return "exclamationmark.octagon.fill"
        case .none, .unknown: return nil
        }
    }

    /// Band colour exactly as the menubar detail row paints it. The island
    /// dims the neutral cases against its dark card; the warning colours are
    /// deliberately identical on both surfaces.
    var menuColor: NSColor {
        switch self {
        case .critical: return .systemRed
        case .warn: return .systemOrange
        case .none: return .labelColor
        case .unknown: return .tertiaryLabelColor
        }
    }

    /// Whether the value sits in the warn/critical band — the state the menu
    /// additionally renders its percent semibold for.
    var inBand: Bool { self == .warn || self == .critical }
}

/// Display-ready context usage for one session.
enum ContextUsageContent: Equatable {
    /// No completed turn yet, or the model's limit is unknown. Carries the exact
    /// placeholder sentence the dropdown shows, so the island repeats it rather
    /// than inventing a second wording.
    case placeholder(String)
    /// Pre-formatted token count and percent (`12k / 200k tokens`, `6%`).
    case usage(tokensText: String, percentText: String)
}

/// Thresholds, wording and banding for one session's context usage, resolved
/// once so every surface renders the same dialect.
struct ContextUsagePresentation: Equatable {
    let content: ContextUsageContent
    let band: ContextBand

    /// The dropdown's two placeholder sentences, reused verbatim by the island.
    static let noCompletedTurn = "Context — no completed turn yet"
    static let unknownLimit = "Context unknown — model limit unavailable"

    /// `warn` and `critical` are absolute token counts, not percentages.
    init(context: SessionContext?, warn: Int, critical: Int) {
        guard let context else {
            content = .placeholder(Self.noCompletedTurn)
            band = .unknown
            return
        }
        // A non-positive limit is as good as unknown: `fraction` is nil for it
        // by construction, and dividing by it would be undefined.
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

    /// The single-line rendering for a display mode. The island uses this
    /// directly; the menu composes the same pieces as an attributed string so it
    /// can take the percent semibold in band.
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

/// Compact token formatter: `1_234 → "1.2k"`, `32_000 → "32k"`, ≥1M → `"1M"`.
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

/// One completed assistant turn's prompt-cache hit ratio:
/// `cache.read / (input + cache.read)`. Nil when that turn has no prompt
/// tokens. Cache writes count as misses (they are not in the numerator).
func promptCacheFraction(input: Int, cacheRead: Int) -> Double? {
    let total = input + cacheRead
    guard total > 0 else { return nil }
    return min(1, max(0, Double(cacheRead) / Double(total)))
}

/// `Cache 92.0%` — one decimal, `.` as the separator (`String(format:)` takes no
/// locale), and `%` always. The pill's CPU readout follows the same format rule.
func promptCacheLabel(_ fraction: Double) -> String {
    String(format: "Cache %.1f%%", min(1, max(0, fraction)) * 100)
}

// MARK: - Pending question forms

/// The last answer row of a field that allows free text, and the reason a field is
/// never a dead end. It is a row like any other, not a mode switch in the chrome.
let islandQuestionOtherLabel = "Other…"

/// What the block says for a form it cannot answer — a field type outside the
/// card's set (`number`, `integer`, `external`), named rather than hidden.
let islandQuestionUnsupportedText = "Answer in terminal"

/// One row the card draws for a form field's answer: a server option, the card's own
/// `Yes`/`No` pair for a boolean, or the trailing `Other…` row that swaps the field
/// for a text field.
struct QuestionOption: Equatable {
    /// The option's own value, which is what a `multiselect` answer carries.
    let value: String
    let label: String
    /// The server's explanatory line, drawn dim under the label.
    let detail: String?
    /// `Other…`, which is not a value but a mode of the field.
    let isOther: Bool
    /// A boolean field's value for this row; nil for every other kind.
    let flag: Bool?
}

/// What a field's answer is, in the three shapes the card can actually produce.
enum QuestionAnswer: Equatable {
    case text(String)
    /// A boolean field's answer, and the only answer that is never "empty".
    case flag(Bool)
    case list([String])

    /// The reply's JSON value, in the shape the contract names per field type.
    var jsonValue: Any {
        switch self {
        case .text(let value): return value
        case .flag(let value): return value
        case .list(let values): return values
        }
    }

    /// Whether this counts as answered for `Send`'s gate: a typed answer must be
    /// non-empty, and a multiselect must carry at least one value.
    var isEmpty: Bool {
        switch self {
        case .text(let value): return value.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        case .flag: return false
        case .list(let values): return values.isEmpty
        }
    }
}

/// The four ways a field can be drawn. `unsupported` exists so the card can still
/// name a form it cannot answer instead of dropping fields silently.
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

/// The option values a server sends for a boolean field's true side. A boolean answer is
/// a JSON bool, so an option's own value has to be read as one.
private let questionTruthyValues: Set<String> = ["true", "1", "yes"]

/// One field of a pending form, resolved into what the card draws.
struct QuestionField: Equatable {
    let key: String
    /// The block's one heading line — the server's `description`, else the short title, else the key —
    /// wrapped to three lines on the card and truncated there.
    let body: String
    let required: Bool
    let kind: QuestionFieldKind
    /// Answer rows, `Other…` last. Empty for a field the card cannot render.
    let options: [QuestionOption]
    /// The server's pre-selected answer, in the field's own shape. The card starts from it,
    /// so a required field the server already answered does not hold `Send` back forever.
    let defaultAnswer: QuestionAnswer?

    /// Whether `Other…` can swap this field for its text field: a text field's answer is the typed
    /// text itself. A list field has the row too, but its typed answer is a draft added to the
    /// picked values on confirm, so the card tracks that mode with the host's `drafts` instead.
    var allowsText: Bool { kind == .text && (options.last?.isOther ?? false) }

    /// Whether the card draws this field as its text field, which is two cases:
    /// `Other…` was picked (so the answer is a text that is not one of the options), or
    /// `Other…` is the field's only row — a free-text-only field, which has nothing else
    /// to draw and no reason to make the user click once first.
    func showsTextEntry(answer: QuestionAnswer?) -> Bool {
        guard allowsText else { return false }
        if case .text(let value)? = answer,
           !options.contains(where: { !$0.isOther && $0.value == value }) {
            return true
        }
        return options.allSatisfy { $0.isOther }
    }

    /// Whether `option` is the picked answer in the field's own shape: one value for a
    /// text field, a membership test for a multiselect, the boolean for a boolean.
    func isSelected(_ option: QuestionOption, answer: QuestionAnswer?) -> Bool {
        guard let answer, !option.isOther else { return false }
        switch answer {
        case .text(let value): return option.value == value
        case .list(let values): return values.contains(option.value)
        case .flag(let value): return option.flag == value
        }
    }
}

/// One pending form, resolved to the card's own model. Built from the server's
/// `Form.Info` by `pendingQuestion(from:)`.
struct PendingQuestion: Equatable {
    let id: String
    /// The session blocked on it — the reply's path segment, which is the form's
    /// own session and not necessarily the root row it is drawn under.
    let sessionID: String
    let fields: [QuestionField]
    /// Every field can be drawn and answered on the card. A form with even one
    /// field outside that set is named instead of half-answered: the reply carries
    /// the form's whole answer set, so a partial one is a guaranteed rejection.
    let answerable: Bool
    /// The server payload's own bytes. A form re-asked under the same id with
    /// different fields is a different question; an identical one is the same.
    let payload: String
    /// When the monitor first saw this form, as its own increasing counter. The server exposes no
    /// order across directories, so arrival is what makes "oldest first" true: a question asked
    /// later never takes the card from one already waiting on it.
    var arrival: UInt64 = 0

    /// The fields the server pre-answered, by key — what the card starts with before the user
    /// touches anything. Duplicate keys (a malformed payload) keep the first, rather than crash.
    var defaultAnswers: [String: QuestionAnswer] {
        var result: [String: QuestionAnswer] = [:]
        for field in fields {
            guard let answer = field.defaultAnswer, result[field.key] == nil else { continue }
            result[field.key] = answer
        }
        return result
    }
}

/// The block's one heading line for a field: the question `description`, else the short `title`, else
/// the field's key, so a malformed form still names what it is asking about.
private func questionText(title: String?, description: String?, key: String) -> String {
    func flattened(_ text: String?) -> String? {
        let flat = (text ?? "").split(whereSeparator: { $0.isWhitespace }).joined(separator: " ")
        return flat.isEmpty ? nil : flat
    }
    return flattened(description) ?? flattened(title) ?? key
}

/// The pure seam: one server form entry to the block the card renders.
///
/// Every decision the card's content depends on lives here — which field types it
/// can answer, the order of the option rows, `Other…` last, the header fallback,
/// and whether the form is answerable at all — so it can be pinned without a view.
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

/// The pure head selection: one inner array per ranked row, in ranked order, plus the forms the user hid.
///
/// The card shows the oldest form still waiting for an answer — by the monitor's arrival stamp, not by
/// row rank, since a session that asked last can rank above one that asked first. `count` is how many
/// pending forms the card may still show.
///
/// **Hide takes one form out of the card's queue, never the queue itself.** A hidden form is skipped
/// rather than fatal: it asks nothing until it settles, while every other pending form keeps its place
/// and takes the card on the following tick, in the same session or another. It is not counted either,
/// so `1 of N` counts only the forms the card may still show.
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
            // A boolean answer is a JSON bool, so the option's own value has to be read as one.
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
        // `custom` allows values that are not among the options — the server accepts arbitrary
        // strings in the array — so the list gets the same `Other…` row a text field has.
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

/// The server's `default`, in the shape the field's answer takes. Absent — or in a shape the
/// card cannot answer — is no default at all, never an empty answer that would read as one.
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
    /// Context-window usage, present only when the feature is enabled and known.
    var context: SessionContext? = nil
    /// Prompt-cache hit ratio of the session's most recent completed assistant
    /// turn (0...1), filled by the monitor beside `context` from the same
    /// message sample. Nil when that turn is unknown. The island's third line
    /// appends it; the dropdown does not read it.
    var cacheFraction: Double? = nil
    /// How many of this root's descendants are running right now — the sessions
    /// the `task` tool spawned (and anything those spawned in turn). Zero when
    /// nothing but the root itself is working.
    ///
    /// Free to compute: `poll` already asks for `/api/session/active` and already
    /// walks the `parentID` tree to decide the root's status, so the count is
    /// those two sets intersected minus the root. The root is excluded because it
    /// is in `active` for its own turn — a session thinking by itself runs zero
    /// subagents.
    ///
    /// Not capped here: what will not fit on screen is the renderer's problem,
    /// not the monitor's.
    var runningSubagents: Int = 0
    /// Pending question forms this root is blocked on (its own or a descendant's),
    /// oldest first in the server's own order. The monitor keeps the payload it
    /// already fetched; the card draws the first one.
    var questions: [PendingQuestion] = []
}

/// What a reminder is about: the session that moved and the project it lives in. One value rather than
/// two loose strings, so a directory can never be passed where an id belongs.
struct SessionReminder: Equatable {
    let sessionID: String
    let projectDir: String
}

/// One thing a tick publishes to the reminder surfaces.
enum ReminderEvent: Equatable {
    case dismiss(SessionReminder)
    case transition(kind: SessionStatus, reminder: SessionReminder, pid: Int32?, title: String?)
}

/// The reminder decisions one tick makes: the sessions that vanished from the list first (unordered
/// among themselves — they come out of a `Set`), then each visible session in the order the monitor
/// passes them, a dismissal before its transition.
///
/// The one thing it cannot show is *why* — the notification a transition also sends and the state it
/// stores are the caller's. Pure on purpose: the identity each event carries is the part a refactor
/// breaks silently, and the harness pins it here.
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

/// Where the bubble is placed on screens other than the one hosting the
/// menubar icon (the anchor screen always anchors to the icon itself).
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

/// Where a bubble may be placed. With the island on, top center is dropped — the pill sits there — and a
/// configuration left with nothing falls back to the bottom-right corner rather than no bubble at all.
func bubblePositions(_ configured: [BubblePosition], islandEnabled: Bool) -> [BubblePosition] {
    guard islandEnabled else { return configured }
    let placed = configured.filter { $0 != .topCenter }
    return placed.isEmpty ? [.bottomRight] : placed
}

/// What the bubble's card shows, and how tall it is.
///
/// The card is drawn twice: two rows while the bubble is the reminder's own surface, one row (the icon
/// tile and the project name) when the island is also on. The height is derived from the body rather
/// than stored beside it, so a one-row card can never be built with two lines of text in it.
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
    // With the island also on, the bubble is a small marker beside the island card that opens on the
    // same transition: the body is dropped on purpose, and the island card carries the detail.
    if islandEnabled {
        return BubbleLayout(title: projectName, body: nil)
    }
    let trimmed = (sessionTitle ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
    let body = (showTitles && !trimmed.isEmpty) ? trimmed : statusWord
    return BubbleLayout(title: projectName, body: body)
}

/// Whether a card background reads dark, i.e. needs white ink. One threshold for the card's labels and
/// its hairline edge, so the two never disagree about which way the card reads.
func isDarkCard(_ color: NSColor) -> Bool {
    let rgb = color.usingColorSpace(.deviceRGB) ?? color
    let luminance = 0.299 * rgb.redComponent + 0.587 * rgb.greenComponent + 0.114 * rgb.blueComponent
    return luminance < 0.5
}

/// The bubble card's width. The full card is one size; the compact one hugs its title — the icon, the
/// two gaps and the ✕ clearance plus the text — clamped between a readable floor and the full card's
/// width, so a one-word project is not a sliver and a long one does not draw past its neighbour.
func bubbleCardWidth(compact: Bool, titleWidth: CGFloat) -> CGFloat {
    guard compact else { return 340 }
    return min(340, max(160, 94 + titleWidth))
}

/// `5h36m` / `3h` / `12m` — the card's and the menu's one duration form.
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

/// The row's last-touch stamp: how long since the session was updated, or "now".
///
/// No "ago": the stamp sits immediately right of the session's age in line 1's
/// right slot (`5h36m · 2m`), so it is a second number in one right-aligned
/// column of times, not a sentence of its own — one unit, one font, no words.
/// The first minute still gets `now` rather than `0m`, which would read as a
/// broken clock.
///
/// Empty in two cases. No `time.updated` at all, and — the subtle one — a
/// session that has never been updated since it was created: its updated
/// timestamp is just the creation one, so the stamp would repeat the age beside
/// it (`3h12m · 3h12m`). Only a real update earns the second number.
func formatStampLabel(updatedMS: TimeInterval, createdMS: TimeInterval, nowMS: TimeInterval) -> String {
    guard updatedMS > 0 else { return "" }
    guard updatedMS - createdMS >= 60_000 else { return "" }
    let minutes = max(0, Int((nowMS - updatedMS) / 60_000))
    return minutes == 0 ? "now" : durationText(minutes: minutes)
}

/// The folder a session belongs to, as the menubar and the island identify it:
/// the project directory's last path component, or a short id tail when there
/// is no usable directory.
func sessionFolderName(for session: SessionInfo) -> String {
    if !session.projectDir.isEmpty && session.projectDir != "/" {
        return URL(fileURLWithPath: session.projectDir).lastPathComponent
    }
    return session.id.isEmpty ? "session" : String(session.id.suffix(6))
}

/// A session's title with runs of whitespace collapsed to single spaces, or nil
/// when it has none. A title is shown on a single line, so newlines and stray
/// tabs must not survive into it.
func flattenedSessionTitle(_ session: SessionInfo) -> String? {
    let cleaned = (session.sessionTitle ?? "")
        .split(whereSeparator: { $0.isWhitespace })
        .joined(separator: " ")
    return cleaned.isEmpty ? nil : cleaned
}

enum AggregateStatus {
    case none, busy, idle, error
}

struct AppState {
    var sessions: [SessionInfo] = []

    /// The OpenCode server **tree**'s CPU (the server plus the descendants it spawned), as a share of
    /// **one core** — the raw ratio, so it can read past 100, and 100 is one core rather than the
    /// machine. The pill's `CPUUnit` decides which unit is drawn (`100 / ncpu` for machine percent).
    /// Nil means unknown: the feature is
    /// off, or this tick had no honest reading. It is a **readout and nothing else** — the island's
    /// running mark keeps reading only `counts[.busy] > 0`, because high CPU is not a session that
    /// is running (a server idling on a big session, or its own tool subprocesses, is not work).
    var serviceCPU: Double?

    var aggregate: AggregateStatus {
        if sessions.isEmpty { return .none }
        if sessions.contains(where: { $0.status == .error }) { return .error }
        if sessions.contains(where: { $0.status == .idle }) { return .idle }
        return .busy
    }
}

/// The unprompted card's displacement above the rest frame's top edge at `elapsed`.
func islandDropOffset(elapsed: TimeInterval, distance: CGFloat, response: TimeInterval, damping: CGFloat) -> CGFloat {
    guard distance > 0, response > 0 else { return 0 }
    guard elapsed > 0 else { return distance }
    let omega = 2 * Double.pi / response
    let envelope = distance * CGFloat(exp(-damping * omega * elapsed))
    guard envelope >= dropSettleFloor else { return 0 }
    return envelope * abs(cos(omega * elapsed))
}

/// Below this many points an envelope is the rest frame: the card is close enough that a further
/// sample would only snap it there.
private let dropSettleFloor: CGFloat = 0.5

/// The down-and-back of one hop at \`elapsed\` seconds: 0 at either end of the window and \`travel\` at
/// its midpoint, 0 outside it.
func islandHopOffset(elapsed: TimeInterval, hopDuration: TimeInterval, travel: CGFloat) -> CGFloat {
    guard travel > 0, hopDuration > 0 else { return 0 }
    guard elapsed > 0, elapsed < hopDuration else { return 0 }
    return travel * CGFloat((1 - cos(2 * Double.pi * elapsed / hopDuration)) / 2)
}

/// One hop's duration. Faster than the entry drop on purpose: the hop repeats, so at the drop's pace
/// it would read as a sway rather than a nudge.
let islandHopDuration: TimeInterval = 0.09

/// How long the pointer must rest inside the card before an armed alert stops hopping. Below it a
/// pointer only grazing the card would kill the motion, which is why the rule is not "inside at all".
let islandHopHoverDwell: TimeInterval = 0.3

/// Whether a pointer that has rested inside the card for `insideSeconds` silences the hop. Nil means
/// the pointer is not inside; anything under the dwell is a graze and leaves the motion alone.
func islandHopStopsOnHover(insideSeconds: TimeInterval?) -> Bool {
    guard let insideSeconds else { return false }
    return insideSeconds >= islandHopHoverDwell
}

struct SSEEvent {
    let type: String
    let data: String
}
