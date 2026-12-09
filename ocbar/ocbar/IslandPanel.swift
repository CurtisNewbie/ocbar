import AppKit

struct IslandRow {
    let name: String
    let title: String?
    let status: SessionStatus
    let duration: String
    let pid: Int32?
    let context: IslandContext?
    let stamp: String
    let subagents: Int
    let questions: [PendingQuestion]
}

struct IslandRowName: Equatable {
    let name: String
    let title: String?
}

func islandRowNames(for sessions: [SessionInfo], showTitles: Bool) -> [String: IslandRowName] {
    var occurrences: [String: Int] = [:]
    for session in sessions {
        let key = rowIdentityKey(
            folder: sessionFolderName(for: session),
            title: showTitles ? flattenedSessionTitle(session) : nil
        )
        occurrences[key, default: 0] += 1
    }

    var names: [String: IslandRowName] = [:]
    for session in sessions {
        let folder = sessionFolderName(for: session)
        let title = showTitles ? flattenedSessionTitle(session) : nil
        let collides = (occurrences[rowIdentityKey(folder: folder, title: title)] ?? 0) > 1
        let tail = session.id.suffix(6)
        let name = collides ? "\(folder) (\(tail.isEmpty ? "session" : String(tail)))" : folder
        names[session.id] = IslandRowName(name: name, title: title)
    }
    return names
}

private func rowIdentityKey(folder: String, title: String?) -> String {
    "\(folder)\u{1}\(title ?? "\u{0}")"
}

struct IslandContext: Equatable {
    let text: String
    let cacheText: String?
    let glyph: String?
    let band: ContextBand
}

private let islandFlank = CollapsedContentView.flankWidth

private let islandRowLeadingInset: CGFloat = 10
private let islandRowTrailingInset: CGFloat = 10
private let islandRowGlyphSize: CGFloat = 15
private let islandRowGlyphGap: CGFloat = 8
private let islandRowTextInset = islandRowLeadingInset + islandRowGlyphSize + islandRowGlyphGap
private let islandBandGlyphRise: CGFloat = 0.5

private let islandAgeStampSeparator = "· "
private let islandAgeStampGap: CGFloat = 5

private let islandAlertMarkWidth: CGFloat = 3
private let islandAlertMarkInset: CGFloat = 3
private let islandAlertMarkVerticalInset: CGFloat = 7

private let islandRowGlyphPointSize: CGFloat = 13
private let islandRowGlyphWeight: NSFont.Weight = .semibold

private let islandCardBaseFontSize: CGFloat = 12.5
private let islandCardSecondaryFontSize: CGFloat = 11

private let islandCardFillAlpha: CGFloat = 1

private let islandHoverWashDX: CGFloat = 3
private let islandHoverWashDY: CGFloat = 2
private let islandHoverWashRadius: CGFloat = 7
private let islandHoverWashAlpha: CGFloat = 0.09

let islandActionButtonLabel = "Hide"
let islandActionButtonTooltip = "Hide this card. The session keeps waiting — hover the island to bring it back."
let islandQuestionHideButtonTooltip = "Hide this question. It stays pending — answer it in the terminal."
let islandSendButtonLabel = "Send"
let islandSendButtonTooltip = "Send these answers to the session"
let islandSendButtonDisabledTooltip = "Answer every required question first"
private let islandActionButtonHorizontalPadding: CGFloat = 8
private let islandActionButtonRestingFillAlpha = islandHoverWashAlpha / 2
private let islandActionButtonForegroundAlpha: CGFloat = 0.55
private let islandActionButtonHoverForegroundAlpha: CGFloat = 0.7
private let islandCardDisabledAlpha: CGFloat = 0.3
private let islandActionButtonHoverDuration: TimeInterval = 0.15

let islandSettingsSymbolName = "gearshape.fill"
private let islandSettingsGlyphPointSize: CGFloat = 12
private let islandSettingsGlyphWeight: NSFont.Weight = .medium
let islandSettingsAccessibilityLabel = "Settings"

let islandEmptyStateText = "No OpenCode sessions"


let islandRowOneLineHeight: CGFloat = 30
let islandRowHeightPerExtraLine: CGFloat = 14
let islandRowLineStep: CGFloat = 18

func islandRowLineCount(hasTitle: Bool, hasContext: Bool) -> Int {
    1 + (hasTitle ? 1 : 0) + (hasContext ? 1 : 0)
}

func islandRowHeight(lines: Int) -> CGFloat {
    islandRowOneLineHeight + CGFloat(max(lines, 1) - 1) * islandRowHeightPerExtraLine
}

func islandRowGaps(count: Int, gap: CGFloat) -> CGFloat {
    CGFloat(max(count - 1, 0)) * gap
}

func islandSubagentTally(_ count: Int) -> String? {
    guard count > 0 else { return nil }
    return count == 1 ? "1 subagent running" : "\(count) subagents running"
}

/// Width a label needs to draw its text **without clipping** — which is wider
/// than `intrinsicContentSize`.
///
/// `intrinsicContentSize` is the bare glyph advance, but the cell that draws the
/// label lays the text out a couple of points in from the frame's edge and then
/// **clips at that edge**. A frame sized to the advance therefore shaves the
/// trailing glyph: the pill's `2` lost ~1.2pt, and the row's right-aligned age
/// loses ~0.8pt off its `m` (`5h36m` needs 38.28 in a 37.5 frame).
/// `cellSize` is the cell's own answer for how wide it must be, and unlike the
/// intrinsic width it does not change with the backing scale, so layout is
/// identical on every display.
///
/// Every island label whose frame is derived from its own text is sized through
/// this. Labels the layout sizes instead — the row's name, title and context,
/// which fill the line and truncate — are not affected: when the text is too
/// long the cell truncates *inside* its drawing rect, so the ellipsis is never
/// shaved (measured on 441pt frames, their ink ends 10–166pt short of the edge).
func islandLabelWidth(for label: NSTextField) -> CGFloat {
    let unclipped = label.cell?.cellSize(forBounds: NSRect(x: 0, y: 0, width: 1000, height: 20)).width ?? 0
    return max(label.intrinsicContentSize.width, unclipped)
}

private let islandPlainCollapsedHeight: CGFloat = 24

func islandStandInCapsuleWidth(screenWidth: CGFloat) -> CGFloat {
    let share = min(max(screenWidth * fakeNotchFraction, fakeNotchMinWidth), fakeNotchMaxWidth)
    return max(share, CollapsedContentView.standInCapsuleMinWidth)
}
private let fakeNotchFraction: CGFloat = 0.14
private let fakeNotchMinWidth: CGFloat = 160
private let fakeNotchMaxWidth: CGFloat = 240

let islandExpandedCardTargetWidth: CGFloat = 500

let islandQuestionCardTargetWidth: CGFloat = 640

private let expandedWidthFraction: CGFloat = 0.8

func islandExpandedCardWidth(screenWidth: CGFloat, floor: CGFloat, target: CGFloat) -> CGFloat {
    max(floor, min(target, screenWidth * expandedWidthFraction))
}

struct IslandListBudget {
    let screenFrame: NSRect
    let visibleFrame: NSRect
    let contentTop: CGFloat
    let bottomPadding: CGFloat
    let rowGap: CGFloat
    let summaryRowHeight: CGFloat
    let actionRowHeight: CGFloat
    let extraContentHeight: CGFloat
    let tallestRowHeight: CGFloat
    let fraction: CGFloat

    var rowBudget: CGFloat {
        let soft = visibleFrame.height * fraction
        let hard = screenFrame.maxY - visibleFrame.minY - contentTop - bottomPadding - summaryRowHeight
            - actionRowHeight - extraContentHeight
        return max(tallestRowHeight, min(soft, hard))
    }

    func visibleCount(forRowHeights heights: [CGFloat]) -> Int {
        var used: CGFloat = 0
        var count = 0
        for height in heights {
            let cost = count > 0 ? rowGap + height : height
            if count > 0, used + cost > rowBudget { break }
            used += cost
            count += 1
        }
        return count
    }

    func cardHeight(forRowHeights heights: [CGFloat], folded: Bool) -> CGFloat {
        var height = contentTop + heights.reduce(0, +)
            + islandRowGaps(count: heights.count, gap: rowGap)
            + actionRowHeight + extraContentHeight
        if folded { height += summaryRowHeight }
        return height + bottomPadding
    }

    func fits(forRowHeights heights: [CGFloat], folded: Bool) -> Bool {
        screenFrame.maxY - cardHeight(forRowHeights: heights, folded: folded) >= visibleFrame.minY
    }
}

struct IslandQuestionState: Equatable {
    var answers: [String: [String: QuestionAnswer]] = [:]
    var drafts: [String: [String: String]] = [:]
    var submitting: Set<String> = []
    var hidden: Set<String> = []
}

enum IslandAlertKind {
    case waiting
    case ready

    var color: NSColor {
        switch self {
        case .waiting: return .systemBlue
        case .ready: return .systemGreen
        }
    }
}

// MARK: - Hover dwell preference

let islandHoverDelayOptions = [100, 200, 350, 500, 800, 1000]
let defaultIslandHoverDelay = 100
private let islandHoverDelayKey = "ocbar.islandHoverDelay"

func islandHoverDelay() -> TimeInterval {
    guard let ms = UserDefaults.standard.object(forKey: islandHoverDelayKey) as? Int,
          islandHoverDelayOptions.contains(ms) else {
        return TimeInterval(defaultIslandHoverDelay) / 1000
    }
    return TimeInterval(ms) / 1000
}

func setIslandHoverDelay(milliseconds: Int) {
    guard islandHoverDelayOptions.contains(milliseconds) else { return }
    UserDefaults.standard.set(milliseconds, forKey: islandHoverDelayKey)
}

// MARK: - Question fold preference

let islandQuestionFoldOptions = [5, 10, 20, 30, 60]
private let islandQuestionFoldKey = "ocbar.questionFold"
private let islandQuestionFoldNever = "never"

func islandQuestionFold() -> TimeInterval? {
    guard let raw = UserDefaults.standard.string(forKey: islandQuestionFoldKey),
          let seconds = Int(raw), islandQuestionFoldOptions.contains(seconds) else { return nil }
    return TimeInterval(seconds)
}

func setIslandQuestionFold(seconds: Int?) {
    guard let seconds else {
        UserDefaults.standard.set(islandQuestionFoldNever, forKey: islandQuestionFoldKey)
        return
    }
    guard islandQuestionFoldOptions.contains(seconds) else { return }
    UserDefaults.standard.set(String(seconds), forKey: islandQuestionFoldKey)
}

@MainActor
final class IslandPanel {

    let screen: NSScreen

    init(screen: NSScreen) {
        self.screen = screen
    }

    // MARK: - Public API

    var onRowActivated: (@MainActor (Int32?) -> Void)?

    var onHideRequested: (@MainActor () -> Void)?

    var onQuestionAnswer: (@MainActor (String, String, QuestionAnswer) -> Void)?

    var onSubmitQuestion: (@MainActor (PendingQuestion, [String: QuestionAnswer]) -> Void)?

    var onQuestionHidden: (@MainActor (String) -> Void)?

    var onQuestionDraft: (@MainActor (String, String, String) -> Void)?

    var onQuestionCommit: (@MainActor (String, String, String) -> Void)?

    var onQuestionClear: (@MainActor (String, String, Bool) -> Void)?

    var onQuestionFoldReached: (@MainActor (String) -> Void)?

    var onSettingsRequested: (@MainActor () -> Void)?

    var onHopAnswered: (@MainActor () -> Void)?

    var isExpanded: Bool { expandedState }

    var hasQuestionCardUp: Bool { questionArmed && expandedState }

    func retire() {
        hide()
        panel = nil
        card = nil
        collapsedView = nil
        rowViews = []
    }

    func update(rows newRows: [IslandRow], enabled: Bool, serviceCPU: Double?, cpuUnit: CPUUnit, questionState: IslandQuestionState) {
        guard enabled else {
            hide()
            return
        }
        ensurePanel()
        rows = newRows
        self.serviceCPU = serviceCPU
        self.cpuUnit = cpuUnit
        self.questionState = questionState
        let questionBefore = question?.id
        let contentChanged = refoldCard()
        let actionRowChanged = syncActionRow()
        refreshCollapsed()
        applyAlertMark()

        if !visible {
            present()
        } else if contentChanged || actionRowChanged, expandedState {
            resizeOpenCard()
        }
        if alertArmed, !expandedState, !rows.isEmpty {
            setExpanded(true, animated: true, duration: alertExpandDuration, drop: true)
        }
        if let question, question.id != autoOpenedQuestionID, visible, !rows.isEmpty {
            autoOpenedQuestionID = question.id
            if !expandedState {
                setExpanded(true, animated: true, duration: alertExpandDuration, drop: true)
            }
        }
        if questionBefore != nil, question == nil, expandedState {
            endQuestion()
        }
        if questionBefore != nil, question == nil, alertArmed {
            scheduleHop(after: islandHopPause)
        }
        armQuestionTimer()
    }

    func collapse() {
        hoverLatched = true
        setExpanded(false, animated: false)
        clearAlert()
    }

    func foldQuestion(_ formID: String) {
        guard question?.id == formID else { return }
        questionWork?.cancel()
        questionWork = nil
        questionFoldFormID = nil
        guard expandedState else { return }
        hoverLatched = true
        setExpanded(false, animated: true)
    }

    func rearmQuestionDeadline() {
        questionWork?.cancel()
        questionWork = nil
        questionFoldFormID = nil
        armQuestionTimer()
    }

    func alert(sessionID: String, kind: IslandAlertKind, pid: Int32?, seconds: TimeInterval) {
        alert = ActiveAlert(sessionID: sessionID, kind: kind, pid: pid)
        alertGeneration += 1
        hopSilenced = false
        hoverInsideSince = nil
        cancelPending()
        // The alert's one-shot, at an absolute deadline: `shortenAlert(to:)` re-arms this same
        // shot, so the deadline is kept rather than the duration.
        armAlert(until: Date().addingTimeInterval(max(seconds, alertMinimumSeconds)))
        let contentChanged = refoldCard()
        let chromeChanged = syncActionRow()
        applyAlertMark()
        if chromeChanged || contentChanged { resizeOpenCard() }

        guard visible, !rows.isEmpty else { return }
        guard !expandedState else {
            scheduleHop(after: islandHopPause)
            return
        }
        setExpanded(true, animated: true, duration: alertExpandDuration, drop: true)
    }

    func retractAlert(sessionID: String) {
        guard alert?.sessionID == sessionID else { return }
        endAlert()
    }

    func applyQuestionState(_ state: IslandQuestionState) {
        guard state != questionState else { return }
        questionState = state
        let contentChanged = refoldCard()
        if syncActionRow() || contentChanged { resizeOpenCard() }
        card?.needsLayout = true
    }

    // MARK: - Private state

    private var panel: NSPanel?
    private var card: IslandCardView?
    private var collapsedView: CollapsedContentView?
    private var rowViews: [IslandRowView] = []

    private var rows: [IslandRow] = []
    private var serviceCPU: Double?
    private var cpuUnit: CPUUnit = .stored
    private var visibleRows: [IslandRow] = []
    private var foldedCount = 0
    private var question: PendingQuestion?
    private var questionQueueCount = 0
    private var questionFieldIndex = 0
    private var questionBlockRoomHeight: CGFloat = .greatestFiniteMagnitude
    private var questionState = IslandQuestionState()
    private var questionKeyHeld = false
    private var autoOpenedQuestionID: String?
    private var questionWork: DispatchWorkItem?
    private var questionFoldFormID: String?

    private var questionArmed: Bool { question != nil }
    private var lastSignature: String?
    private var expandedState = false
    private var visible = false
    private var expandWork: DispatchWorkItem?
    private var collapseWork: DispatchWorkItem?
    private var hoverTimer: Timer?

    private var hoverLatched = false

    private struct ActiveAlert {
        let sessionID: String
        let kind: IslandAlertKind
        let pid: Int32?
    }

    private var alert: ActiveAlert?
    private var alertGeneration = 0
    private var alertWork: DispatchWorkItem?

    /// When `alertWork` is due. Kept beside the work item because a hold can be **shortened** after
    /// it is armed (`shortenAlert(to:)`, the terminal was already showing the session) and a second
    /// request must not extend the hold it already applied — the clock, not the second request,
    /// decides. `distantPast` while nothing is armed.
    private var alertDeadline = Date.distantPast

    private var dropWork: Timer?
    private var dropStarted: Date?
    private var dropTarget: NSRect = .zero
    private var dropDistance: CGFloat = 0
    private var applyingDropFrame = false

    private var hopWork: DispatchWorkItem?
    private var hopTimer: Timer?
    private var hopStarted: Date?
    private var hopsRemaining = 0
    private var hopBurstIndex = 0
    private var hopTravel: CGFloat = 0
    private var hopTarget: NSRect = .zero
    private var applyingHopFrame = false
    private var hopSilenced = false
    private var hoverInsideSince: Date?

    private var alertArmed: Bool { alert != nil }

    /// The session the armed alert is about, or nil while nothing is armed. The reminder's cut is
    /// scoped to it: a resolution that lands after the alert ended, or after another armed, has
    /// no card to shorten.
    var armedAlertSessionID: String? { alert?.sessionID }

    private let islandDropResponse: TimeInterval = 0.5
    private let islandDropDamping: CGFloat = 0.45
    private let islandDropStepInterval: TimeInterval = 1.0 / 60.0
    private let islandDropMaximumSeconds: TimeInterval = 2
    private let islandDropEntryTravel: CGFloat = 12
    private let islandHopTravels: [CGFloat] = [8, 6, 4]
    private let islandHopPause: TimeInterval = 2.0
    private var islandHopBurst: Int { islandHopTravels.count }

    private let alertExpandDuration: TimeInterval = 0.22
    private let alertMinimumSeconds: TimeInterval = 1

    private var hoverDelay: TimeInterval { islandHoverDelay() }
    private let hoverCloseDelay: TimeInterval = 0.2
    private let hoverInterval: TimeInterval = 0.15
    private let hoverSlack: CGFloat = 6
    private let animationDuration: TimeInterval = 0.3
    private let rowInset: CGFloat = 8
    private let bottomPadding: CGFloat = 8
    private let islandRowGap: CGFloat = 6
    private let expandedCornerRadius: CGFloat = 18
    private func fakeNotchWidth(for screen: NSScreen) -> CGFloat {
        islandStandInCapsuleWidth(screenWidth: screen.frame.width)
    }
    private let summaryRowHeight: CGFloat = 14
    private let listHeightFraction: CGFloat = 0.4

    private static func rowHeight(for row: IslandRow) -> CGFloat {
        islandRowHeight(lines: islandRowLineCount(hasTitle: !(row.title ?? "").isEmpty,
                                                 hasContext: row.context != nil))
    }

    private static func signature(for rows: [IslandRow], folded: Int) -> String {
        let list = rows
            .map { row in
                let context = row.context.map { "\($0.text)|\($0.cacheText ?? "-")|\($0.glyph ?? "-")|\($0.band.rawValue)" } ?? "-"
                return "\(row.name)|\(row.title ?? "-")|\(row.status.rawValue)|\(row.duration)|\(row.stamp)|\(row.pid.map { String($0) } ?? "-")|\(context)"
            }
            .joined(separator: "\u{1}")
        return "\(folded)\u{2}\(list)"
    }

    private static func attentionRanked(_ rows: [IslandRow]) -> [IslandRow] {
        rows.enumerated()
            .sorted { lhs, rhs in
                let leftRank = attentionRank(lhs.element.status)
                let rightRank = attentionRank(rhs.element.status)
                return leftRank != rightRank ? leftRank < rightRank : lhs.offset < rhs.offset
            }
            .map { $0.element }
    }

    private static func attentionRank(_ status: SessionStatus) -> Int {
        switch status {
        case .error: return 0
        case .waiting: return 1
        case .busy: return 2
        case .idle: return 3
        }
    }

    // MARK: - Screen metrics

    private struct ScreenMetrics {
        let screen: NSScreen
        let notched: Bool
        let notchWidth: CGFloat
        let notchOrigin: CGFloat
        let topInset: CGFloat
    }

    private func currentMetrics() -> ScreenMetrics {
        Self.metrics(for: screen)
    }

    private static func metrics(for screen: NSScreen) -> ScreenMetrics {
        var notched = false
        var notchWidth: CGFloat = 0
        var notchOrigin: CGFloat = 0
        var topInset: CGFloat = 0
        if #available(macOS 12.0, *) {
            if let left = screen.auxiliaryTopLeftArea, let right = screen.auxiliaryTopRightArea {
                let width = right.minX - left.maxX
                if width > 8 {
                    notched = true
                    notchWidth = width
                    notchOrigin = left.maxX
                    topInset = max(screen.safeAreaInsets.top, islandPlainCollapsedHeight)
                }
            }
        }
        return ScreenMetrics(
            screen: screen,
            notched: notched,
            notchWidth: notchWidth,
            notchOrigin: notchOrigin,
            topInset: topInset
        )
    }

    private func collapsedSize(metrics: ScreenMetrics) -> NSSize {
        if metrics.notched {
            return NSSize(width: 2 * islandFlank + metrics.notchWidth, height: metrics.topInset)
        }
        return NSSize(width: fakeNotchWidth(for: metrics.screen), height: islandPlainCollapsedHeight)
    }

    private let islandExpandedTopPadding: CGFloat = 8

    private func contentTop(for metrics: ScreenMetrics) -> CGFloat {
        (metrics.notched ? metrics.topInset : rowInset) + islandExpandedTopPadding
    }

    private func frame(expanded: Bool, metrics: ScreenMetrics) -> NSRect {
        let collapsed = collapsedSize(metrics: metrics)
        let size: NSSize
        if expanded {
            let height = card?.contentHeight
                ?? (contentTop(for: metrics) + islandRowOneLineHeight + actionRowHeight + bottomPadding)
            size = NSSize(width: expandedCardWidth(collapsedWidth: collapsed.width, metrics: metrics), height: height)
        } else {
            size = collapsed
        }
        let screenFrame = metrics.screen.frame
        var x: CGFloat
        if metrics.notched {
            if expanded {
                x = metrics.notchOrigin + metrics.notchWidth / 2 - size.width / 2
            } else {
                x = metrics.notchOrigin - islandFlank
            }
        } else {
            x = screenFrame.midX - size.width / 2
        }
        x = min(max(x, screenFrame.minX + 4), screenFrame.maxX - size.width - 4)
        let y = screenFrame.maxY - size.height
        return NSRect(x: x.rounded(), y: y.rounded(), width: size.width, height: size.height)
    }

    private func expandedCardWidth(collapsedWidth: CGFloat, metrics: ScreenMetrics) -> CGFloat {
        islandExpandedCardWidth(
            screenWidth: metrics.screen.frame.width,
            floor: collapsedWidth,
            target: questionArmed ? islandQuestionCardTargetWidth : islandExpandedCardTargetWidth
        )
    }

    private func cornerRadius(expanded: Bool, metrics: ScreenMetrics) -> CGFloat {
        let height = expanded ? frame(expanded: true, metrics: metrics).height : collapsedSize(metrics: metrics).height
        return expanded ? min(expandedCornerRadius, height / 2) : min(height / 2, 14)
    }

    // MARK: - Panel construction

    @discardableResult
    private func ensurePanel() -> NSPanel {
        if let panel { return panel }
        let created = makePanel()
        panel = created
        return created
    }

    private func makePanel() -> NSPanel {
        let initial = collapsedSize(metrics: currentMetrics())
        let panel = IslandWindow(
            contentRect: NSRect(origin: .zero, size: initial),
            styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered,
            defer: false
        )
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = false
        panel.hidesOnDeactivate = false
        panel.isMovable = false
        panel.isReleasedWhenClosed = false
        panel.ignoresMouseEvents = false
        panel.level = NSWindow.Level(rawValue: Int(CGWindowLevelForKey(.mainMenuWindow)) + 2)
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary, .ignoresCycle]
        panel.appearance = NSAppearance(named: .darkAqua)

        let card = IslandCardView(frame: NSRect(origin: .zero, size: initial))
        card.autoresizingMask = [.width, .height]
        card.wantsLayer = true
        card.rowHeight = islandRowOneLineHeight
        card.rowHeightPerExtraLine = islandRowHeightPerExtraLine
        card.rowInset = rowInset
        card.summaryRowHeight = summaryRowHeight
        card.actionRowHeight = actionRowHeight
        card.bottomPadding = bottomPadding
        card.settingsButton.onActivate = { [weak self] in
            self?.onSettingsRequested?()
        }

        let collapsed = CollapsedContentView(frame: card.bounds)
        collapsed.autoresizingMask = [.width, .height]
        collapsed.wantsLayer = true
        collapsed.layer?.masksToBounds = true
        card.addSubview(collapsed)

        panel.contentView = card
        self.card = card
        self.collapsedView = collapsed
        return panel
    }

    // MARK: - List folding

    private func recomputeFold(metrics: ScreenMetrics) {
        let ranked = Self.attentionRanked(rows)
        resolveQuestion(in: ranked)
        let listed: [IslandRow]
        let foldedAway: Int
        if let focused = questionScopedIndex(in: ranked) ?? alertScopedIndex(in: ranked) {
            listed = [ranked[focused]]
            foldedAway = ranked.count - 1
        } else {
            listed = ranked
            foldedAway = 0
        }
        let heights = listed.map(Self.rowHeight(for:))
        questionBlockRoomHeight = questionBlockRoom(for: metrics, rows: heights, tail: foldedAway > 0)
        let budget = listBudget(for: metrics, tallestRowHeight: heights.max() ?? islandRowOneLineHeight)
        visibleRows = Array(listed.prefix(budget.visibleCount(forRowHeights: heights)))
        foldedCount = max(0, foldedAway + listed.count - visibleRows.count)
    }

    private func resolveQuestion(in ranked: [IslandRow]) {
        let head = islandQuestionHead(in: ranked.map(\.questions), hidden: questionState.hidden)
        if head.form?.id != question?.id {
            questionFieldIndex = 0
        }
        question = head.form
        questionQueueCount = head.count
    }

    private func questionScopedIndex(in ranked: [IslandRow]) -> Int? {
        guard let question else { return nil }
        return ranked.firstIndex { row in row.questions.contains { $0.id == question.id } }
    }

    private func alertScopedIndex(in ranked: [IslandRow]) -> Int? {
        guard let pid = alert?.pid else { return nil }
        return ranked.firstIndex { $0.pid == pid }
    }

    private func listBudget(for metrics: ScreenMetrics, tallestRowHeight: CGFloat) -> IslandListBudget {
        IslandListBudget(
            screenFrame: metrics.screen.frame,
            visibleFrame: metrics.screen.visibleFrame,
            contentTop: contentTop(for: metrics),
            bottomPadding: bottomPadding,
            rowGap: islandRowGap,
            summaryRowHeight: summaryRowHeight,
            actionRowHeight: actionRowHeight,
            extraContentHeight: questionBlockHeight(for: metrics),
            tallestRowHeight: tallestRowHeight,
            fraction: listHeightFraction
        )
    }

    private func questionBlockRoom(for metrics: ScreenMetrics, rows: [CGFloat], tail: Bool) -> CGFloat {
        let usable = metrics.screen.frame.maxY - metrics.screen.visibleFrame.minY
        return max(0, usable - contentTop(for: metrics)
            - rows.reduce(0, +) - islandRowGaps(count: rows.count, gap: islandRowGap)
            - (tail ? summaryRowHeight : 0) - actionRowHeight - bottomPadding)
    }

    private let actionRowHeight: CGFloat = 20

    @discardableResult
    private func syncActionRow() -> Bool {
        guard let card else { return false }
        var changed = false
        if alertArmed || questionArmed {
            if card.actionButton == nil {
                let button = IslandCardButton()
                button.onActivate = { [weak self] in
                    guard let self else { return }
                    if let question = self.question {
                        self.releaseQuestionKeyboard()
                        self.onQuestionHidden?(question.id)
                    } else {
                        self.onHideRequested?()
                    }
                }
                button.alphaValue = expandedState ? 1 : 0
                card.addSubview(button)
                card.actionButton = button
                changed = true
            }
            card.actionButton?.toolTip = questionArmed
                ? islandQuestionHideButtonTooltip
                : islandActionButtonTooltip
        } else if let button = card.actionButton {
            button.removeFromSuperview()
            card.actionButton = nil
            changed = true
        }

        if questionArmed {
            if let button = card.sendButton {
                button.isEnabled = canSendCurrentQuestion
            } else {
                let button = IslandCardButton(text: islandSendButtonLabel,
                                              tooltip: islandSendButtonTooltip,
                                              disabledTooltip: islandSendButtonDisabledTooltip)
                button.onActivate = { [weak self] in self?.submitQuestion() }
                button.isEnabled = canSendCurrentQuestion
                button.alphaValue = expandedState ? 1 : 0
                card.addSubview(button)
                card.sendButton = button
                changed = true
            }
        } else if let button = card.sendButton {
            button.removeFromSuperview()
            card.sendButton = nil
            changed = true
        }
        return changed
    }

    private func resizeOpenCard() {
        guard visible, expandedState, let card else { return }
        let metrics = currentMetrics()
        card.contentTop = contentTop(for: metrics)
        card.rowGap = islandRowGap
        card.bottomPadding = bottomPadding
        card.needsLayout = true
        let target = frame(expanded: true, metrics: metrics)
        if dropWork != nil {
            dropTarget = target
        } else if hopWork != nil || hopTimer != nil {
            hopTarget = target
        } else {
            animateFrame(to: target)
        }
    }

    // MARK: - Content

    private func rebuildRows() {
        guard let card else { return }
        while rowViews.count < visibleRows.count {
            let view = IslandRowView(frame: .zero)
            view.onSelect = { [weak self] pid in
                guard let self else { return }
                self.onRowActivated?(pid)
            }
            card.addSubview(view)
            rowViews.append(view)
        }
        while rowViews.count > visibleRows.count {
            rowViews.removeLast().removeFromSuperview()
        }
        for (index, row) in visibleRows.enumerated() {
            rowViews[index].configure(
                name: row.name,
                title: row.title,
                status: row.status,
                duration: row.duration,
                pid: row.pid,
                context: row.context,
                stamp: row.stamp,
                subagents: row.subagents
            )
        }
        card.rowViews = rowViews
        rebuildSummary(in: card)
        rebuildEmptyState(in: card)
        updateRowOnScreen()

        let alpha: CGFloat = expandedState ? 1 : 0
        for view in rowViews where view.alphaValue != alpha {
            view.alphaValue = alpha
        }
        if let empty = card.emptyStateView, empty.alphaValue != alpha {
            empty.alphaValue = alpha
        }
        if let question = card.questionView, question.alphaValue != alpha {
            question.alphaValue = alpha
        }
        if let summary = card.summaryView, summary.alphaValue != alpha {
            summary.alphaValue = alpha
        }
    }

    private func rebuildSummary(in card: IslandCardView) {
        guard foldedCount > 0 else {
            card.summaryView?.removeFromSuperview()
            card.summaryView = nil
            return
        }
        if let existing = card.summaryView {
            existing.foldedCount = foldedCount
        } else {
            let summary = IslandSummaryView(frame: .zero)
            summary.foldedCount = foldedCount
            card.addSubview(summary)
            card.summaryView = summary
        }
    }

    @discardableResult
    private func rebuildEmptyState(in card: IslandCardView) -> Bool {
        guard visibleRows.isEmpty else {
            guard card.emptyStateView != nil else { return false }
            card.emptyStateView?.removeFromSuperview()
            card.emptyStateView = nil
            return true
        }
        guard card.emptyStateView == nil else { return false }
        let view = IslandEmptyStateView(frame: .zero)
        view.alphaValue = expandedState ? 1 : 0
        card.addSubview(view)
        card.emptyStateView = view
        return true
    }

    private func questionContent() -> IslandQuestionView.Content? {
        guard let question else { return nil }
        let fields = question.fields
        let index = fields.indices.contains(questionFieldIndex) ? questionFieldIndex : 0
        let field = fields.isEmpty ? nil : fields[index]
        let answers = questionState.answers[question.id] ?? [:]
        let textMode = field.map { isTyping($0) } ?? false
        return IslandQuestionView.Content(
            formID: question.id,
            body: field?.body ?? "",
            fieldIndex: index,
            fieldCount: fields.count,
            queueIndex: 1,
            queueCount: questionQueueCount,
            field: field,
            answerable: question.answerable,
            steppable: fields.count > 1,
            answers: answers,
            textEntry: textMode,
            text: field.map { textMode ? typedText($0) : "" } ?? ""
        )
    }

    private func isTyping(_ field: QuestionField) -> Bool {
        guard let question else { return false }
        if field.kind == .list { return questionState.drafts[question.id]?[field.key] != nil }
        return field.showsTextEntry(answer: questionState.answers[question.id]?[field.key])
    }

    private func typedText(_ field: QuestionField) -> String {
        guard let question else { return "" }
        if field.kind == .list { return questionState.drafts[question.id]?[field.key] ?? "" }
        guard case .text(let value)? = questionState.answers[question.id]?[field.key] else { return "" }
        return value
    }

    private func questionBlockHeight(for metrics: ScreenMetrics) -> CGFloat {
        questionContent().map {
            IslandQuestionView.height(for: $0, width: questionBlockWidth(for: metrics),
                                      maxHeight: questionBlockRoomHeight)
        } ?? 0
    }

    private func questionBlockWidth(for metrics: ScreenMetrics) -> CGFloat {
        let collapsed = collapsedSize(metrics: metrics)
        return max(0, expandedCardWidth(collapsedWidth: collapsed.width, metrics: metrics)
            - islandRowTextInset - islandRowTrailingInset)
    }

    @discardableResult
    private func syncQuestion() -> Bool {
        guard let card else { return false }
        guard let content = questionContent() else {
            guard let view = card.questionView else { return false }
            view.removeFromSuperview()
            card.questionView = nil
            syncQuestionKeyboard()
            return true
        }
        let view: IslandQuestionView
        if let existing = card.questionView {
            view = existing
        } else {
            view = IslandQuestionView(frame: .zero)
            view.alphaValue = expandedState ? 1 : 0
            view.onOption = { [weak self] option in self?.selectOption(option) }
            view.onText = { [weak self] text in self?.textEntered(text) }
            view.onStep = { [weak self] delta in self?.stepField(delta) }
            view.onCommitText = { [weak self] text in self?.commitQuestionText(text) }
            view.onCancelText = { [weak self] in self?.cancelQuestionText() }
            card.addSubview(view)
            card.questionView = view
        }
        let changed = view.configure(content, width: questionBlockWidth(for: currentMetrics()),
                                     maxHeight: questionBlockRoomHeight)
        syncQuestionKeyboard()
        return changed
    }

    private func refreshCollapsed() {
        collapsedView?.counts = Self.statusCounts(rows)
        collapsedView?.cpuUnit = cpuUnit
        collapsedView?.cpu = serviceCPU
    }

    private static func statusCounts(_ rows: [IslandRow]) -> [SessionStatus: Int] {
        var counts: [SessionStatus: Int] = [:]
        for row in rows {
            counts[row.status, default: 0] += 1
        }
        return counts
    }

    // MARK: - Show / hide

    private var rowsOnScreen: Bool { visible && expandedState }

    private func updateRowOnScreen() {
        for view in rowViews { view.onScreen = rowsOnScreen }
    }

    private func present() {
        let metrics = currentMetrics()
        let panel = ensurePanel()
        cancelPending()
        expandedState = false
        applyAppearance(expanded: false, metrics: metrics, animated: false)
        setFrame(frame(expanded: false, metrics: metrics), display: false, animated: false)
        panel.alphaValue = 0
        panel.orderFrontRegardless()
        visible = true
        hoverLatched = false
        collapsedView?.onScreen = true
        updateRowOnScreen()
        startHoverTimer()
        NSAnimationContext.runAnimationGroup { ctx in
            ctx.duration = 0.15
            panel.animator().alphaValue = 1
        }
    }

    private func hide() {
        clearAlert()
        questionWork?.cancel()
        questionWork = nil
        questionFoldFormID = nil
        autoOpenedQuestionID = nil
        hoverLatched = false
        cancelPending()
        cancelDrop()
        cancelHop()
        stopHoverTimer()
        expandedState = false
        releaseQuestionKeyboard()
        guard visible else { return }
        visible = false
        collapsedView?.onScreen = false
        updateRowOnScreen()
        panel?.orderOut(nil)
        applyAppearance(expanded: false, metrics: currentMetrics(), animated: false)
    }

    // MARK: - Expansion

    private func setExpanded(_ value: Bool, animated: Bool, duration: TimeInterval? = nil, drop: Bool = false) {
        cancelPending()
        cancelDrop()
        cancelHop()
        if value { hoverLatched = false }
        expandedState = value
        if value { hoverInsideSince = nil }
        let time = duration ?? animationDuration
        syncQuestionKeyboard()
        updateRowOnScreen()
        guard visible else { return }
        let metrics = currentMetrics()
        applyAppearance(expanded: value, metrics: metrics, animated: animated, duration: time)
        let target = frame(expanded: value, metrics: metrics)
        if value, drop, animated, !motionReduced {
            startDrop(to: target)
        } else {
            setFrame(target, display: true, animated: animated, duration: time)
        }
    }

    private func startDrop(to target: NSRect) {
        dropWork?.invalidate()
        dropTarget = target
        dropDistance = min(target.height, islandDropEntryTravel)
        dropStarted = Date()
        applyDropFrame(target.offsetBy(dx: 0, dy: dropDistance))
        dropWork = startFrameSampler { $0.stepDrop() }
    }

    private func stepDrop() {
        guard let started = dropStarted else {
            cancelDrop()
            return
        }
        let elapsed = Date().timeIntervalSince(started)
        let offset = islandDropOffset(elapsed: elapsed, distance: dropDistance,
                                      response: islandDropResponse, damping: islandDropDamping)
        guard offset > 0, elapsed < islandDropMaximumSeconds else {
            cancelDrop()
            applyDropFrame(dropTarget)
            scheduleHop(after: islandHopPause)
            return
        }
        applyDropFrame(dropTarget.offsetBy(dx: 0, dy: offset))
    }

    private func applyDropFrame(_ frame: NSRect) {
        applyingDropFrame = true
        setFrame(frame, display: true, animated: false)
        applyingDropFrame = false
    }

    private func cancelDrop() {
        dropWork?.invalidate()
        dropWork = nil
        dropStarted = nil
    }

    // MARK: - Hop

    private func scheduleHop(after delay: TimeInterval) {
        guard hopAllowed else { return }
        hopWork?.cancel()
        let work = DispatchWorkItem { [weak self] in
            guard let self else { return }
            self.hopsRemaining = self.islandHopBurst
            self.hopBurstIndex = 0
            self.beginHop()
        }
        hopWork = work
        DispatchQueue.main.asyncAfter(deadline: .now() + delay, execute: work)
    }

    private func beginHop() {
        hopWork = nil
        guard hopAllowed, dropWork == nil, hopTimer == nil else { return }
        let metrics = currentMetrics()
        guard !hoverRect(metrics: metrics).contains(NSEvent.mouseLocation) else {
            hopsRemaining = 0
            scheduleHop(after: islandHopPause)
            return
        }
        if hopsRemaining == 0 { hopsRemaining = 1 }
        hopTravel = islandHopTravels[min(hopBurstIndex, islandHopTravels.count - 1)]
        hopTarget = frame(expanded: true, metrics: metrics)
        hopStarted = Date()
        hopTimer = startFrameSampler { $0.stepHop() }
    }

    private func stepHop() {
        guard let started = hopStarted else {
            cancelHop()
            return
        }
        guard hopAllowed else {
            cancelHop()
            applyHopFrame(hopTarget)
            return
        }
        let elapsed = Date().timeIntervalSince(started)
        guard elapsed < islandHopDuration else {
            let remaining = hopsRemaining
            let index = hopBurstIndex
            cancelHop()
            applyHopFrame(hopTarget)
            if remaining > 1 {
                hopsRemaining = remaining - 1
                hopBurstIndex = index + 1
                beginHop()
            } else {
                scheduleHop(after: islandHopPause)
            }
            return
        }
        let offset = islandHopOffset(elapsed: elapsed, hopDuration: islandHopDuration, travel: hopTravel)
        applyHopFrame(hopTarget.offsetBy(dx: 0, dy: -offset))
    }

    private func applyHopFrame(_ frame: NSRect) {
        applyingHopFrame = true
        setFrame(frame, display: true, animated: false)
        applyingHopFrame = false
    }

    private func cancelHop() {
        hopWork?.cancel()
        hopWork = nil
        hopTimer?.invalidate()
        hopTimer = nil
        hopStarted = nil
        hopsRemaining = 0
        hopBurstIndex = 0
    }

    func silenceHop() {
        guard !hopSilenced else { return }
        hopSilenced = true
        stopHopAtRest()
    }

    private func stopHopAtRest() {
        let wasHopping = hopTimer != nil
        cancelHop()
        if wasHopping, expandedState {
            applyHopFrame(frame(expanded: true, metrics: currentMetrics()))
        }
    }

    private var motionReduced: Bool { NSWorkspace.shared.accessibilityDisplayShouldReduceMotion }

    private var hopAllowed: Bool { hopEligible && !hopSilenced }

    private var hopEligible: Bool {
        alertArmed && question == nil && expandedState && visible && !motionReduced
    }

    private func startFrameSampler(_ tick: @escaping @MainActor (IslandPanel) -> Void) -> Timer {
        let timer = Timer(timeInterval: islandDropStepInterval, repeats: true) { [weak self] _ in
            guard let self else { return }
            Task { @MainActor in tick(self) }
        }
        RunLoop.main.add(timer, forMode: .common)
        return timer
    }

    private func applyAppearance(expanded: Bool, metrics: ScreenMetrics, animated: Bool, duration: TimeInterval? = nil) {
        guard let card, let collapsedView else { return }
        card.cornerRadius = cornerRadius(expanded: expanded, metrics: metrics)
        card.contentTop = expanded ? contentTop(for: metrics) : rowInset
        card.rowGap = expanded ? islandRowGap : 0
        card.bottomPadding = bottomPadding
        card.rowViews = rowViews
        card.needsLayout = true

        collapsedView.notched = metrics.notched
        collapsedView.notchWidth = metrics.notchWidth

        let collapsedAlpha: CGFloat = expanded ? 0 : 1
        let rowsAlpha: CGFloat = expanded ? 1 : 0
        var contentViews: [NSView] = rowViews
        if let empty = card.emptyStateView { contentViews.append(empty) }
        if let question = card.questionView { contentViews.append(question) }
        if let summary = card.summaryView { contentViews.append(summary) }
        contentViews.append(card.settingsButton)
        if let actionButton = card.actionButton { contentViews.append(actionButton) }
        if let sendButton = card.sendButton { contentViews.append(sendButton) }
        if animated {
            NSAnimationContext.runAnimationGroup { ctx in
                ctx.duration = (duration ?? animationDuration) * 0.7
                collapsedView.animator().alphaValue = collapsedAlpha
                for view in contentViews {
                    view.animator().alphaValue = rowsAlpha
                }
            }
        } else {
            collapsedView.alphaValue = collapsedAlpha
            for view in contentViews {
                view.alphaValue = rowsAlpha
            }
        }
    }

    private func setFrame(_ target: NSRect, display: Bool, animated: Bool, duration: TimeInterval? = nil) {
        guard let panel else { return }
        if !applyingDropFrame, !applyingHopFrame {
            cancelDrop()
            cancelHop()
        }
        if animated, panel.frame == target { return }
        NSAnimationContext.runAnimationGroup { ctx in
            ctx.duration = animated ? (duration ?? animationDuration) : 0
            ctx.timingFunction = CAMediaTimingFunction(controlPoints: 0.22, 1.0, 0.36, 1.0)
            panel.animator().setFrame(target, display: display)
        }
    }

    private func animateFrame(to target: NSRect) {
        setFrame(target, display: true, animated: true, duration: 0.25)
    }

    // MARK: - Hover

    private func evaluateHover() {
        guard visible else { return }
        let inside = hoverRect(metrics: currentMetrics()).contains(NSEvent.mouseLocation)
        let now = Date()
        if inside {
            let since = hoverInsideSince ?? now
            hoverInsideSince = since
            if hopEligible, !hopSilenced, islandHopStopsOnHover(insideSeconds: now.timeIntervalSince(since)) {
                silenceHop()
                onHopAnswered?()
            }
        } else {
            hoverInsideSince = nil
        }
        if hoverLatched {
            guard !inside else { return }
            hoverLatched = false
        }
        if inside {
            scheduleExpand()
        } else {
            scheduleCollapse()
        }
    }

    private func hoverRect(metrics: ScreenMetrics) -> NSRect {
        let rect = frame(expanded: expandedState, metrics: metrics)
        guard !expandedState else { return rect }
        return NSRect(x: rect.minX, y: rect.minY - hoverSlack, width: rect.width, height: rect.height + hoverSlack)
    }

    private func startHoverTimer() {
        guard hoverTimer == nil else { return }
        hoverTimer = Timer.scheduledTimer(withTimeInterval: hoverInterval, repeats: true) { [weak self] _ in
            guard let self else { return }
            Task { @MainActor in self.evaluateHover() }
        }
    }

    private func stopHoverTimer() {
        hoverTimer?.invalidate()
        hoverTimer = nil
    }

    private func scheduleExpand() {
        collapseWork?.cancel()
        collapseWork = nil
        guard visible, !hoverLatched, !expandedState, expandWork == nil else { return }
        let work = DispatchWorkItem { [weak self] in
            guard let self else { return }
            self.setExpanded(true, animated: true)
        }
        expandWork = work
        DispatchQueue.main.asyncAfter(deadline: .now() + hoverDelay, execute: work)
    }

    private func scheduleCollapse() {
        expandWork?.cancel()
        expandWork = nil
        guard !alertArmed, !questionArmed, expandedState, collapseWork == nil else { return }
        let work = DispatchWorkItem { [weak self] in
            guard let self else { return }
            self.setExpanded(false, animated: true)
        }
        collapseWork = work
        DispatchQueue.main.asyncAfter(deadline: .now() + hoverCloseDelay, execute: work)
    }

    private func cancelPending() {
        expandWork?.cancel()
        expandWork = nil
        collapseWork?.cancel()
        collapseWork = nil
    }

    // MARK: - Question

    private var currentField: QuestionField? {
        guard let question else { return nil }
        return question.fields.indices.contains(questionFieldIndex)
            ? question.fields[questionFieldIndex]
            : question.fields.first
    }

    private func selectOption(_ option: QuestionOption) {
        guard let question, let field = currentField else { return }
        if isTyping(field) { onQuestionClear?(question.id, field.key, field.kind != .list) }
        if option.isOther {
            if field.kind == .list {
                onQuestionDraft?(question.id, field.key, "")
            } else {
                onQuestionAnswer?(question.id, field.key, .text(""))
            }
            DispatchQueue.main.async { [weak self] in self?.focusQuestionText() }
            return
        }
        switch field.kind {
        case .flag:
            onQuestionAnswer?(question.id, field.key, .flag(option.flag ?? false))
        case .list:
            var values = currentList(of: field.key, formID: question.id)
            if let index = values.firstIndex(of: option.value) {
                values.remove(at: index)
            } else {
                values.append(option.value)
            }
            onQuestionAnswer?(question.id, field.key, .list(values))
        case .text, .unsupported:
            onQuestionAnswer?(question.id, field.key, .text(option.value))
        }
        if field.kind != .list, question.fields.indices.contains(questionFieldIndex + 1) {
            stepField(1)
        }
    }

    private func currentList(of key: String, formID: String) -> [String] {
        guard case .list(let values) = questionState.answers[formID]?[key] else { return [] }
        return values
    }

    private func textEntered(_ text: String) {
        guard let question, let field = currentField else { return }
        if field.kind == .list {
            onQuestionDraft?(question.id, field.key, text)
        } else {
            onQuestionAnswer?(question.id, field.key, .text(text))
        }
    }

    private func commitQuestionText(_ text: String) {
        guard let question, let field = currentField, field.kind == .list else { return }
        onQuestionCommit?(question.id, field.key, text)
    }

    private func cancelQuestionText() {
        guard let question, let field = currentField, isTyping(field) else { return }
        guard field.options.contains(where: { !$0.isOther }) else { return }
        onQuestionClear?(question.id, field.key, field.kind != .list)
    }

    private func stepField(_ delta: Int) {
        guard let question else { return }
        let next = questionFieldIndex + delta
        guard question.fields.indices.contains(next) else { return }
        questionFieldIndex = next
        let heightChanged = syncQuestion()
        if heightChanged { resizeOpenCard() } else { card?.needsLayout = true }
    }

    private func answersForSubmission(_ question: PendingQuestion) -> [String: QuestionAnswer] {
        let picked = questionState.answers[question.id] ?? [:]
        var answers: [String: QuestionAnswer] = [:]
        for field in question.fields {
            guard let answer = picked[field.key], !answer.isEmpty else { continue }
            answers[field.key] = answer
        }
        return answers
    }

    private var canSendCurrentQuestion: Bool {
        guard let question, question.answerable, !questionState.submitting.contains(question.id) else { return false }
        let picked = questionState.answers[question.id] ?? [:]
        return question.fields.allSatisfy { field in
            guard field.required else { return true }
            return !(picked[field.key]?.isEmpty ?? true)
        }
    }

    private func submitQuestion() {
        guard let question, canSendCurrentQuestion else { return }
        releaseQuestionKeyboard()
        onSubmitQuestion?(question, answersForSubmission(question))
    }

    private func focusQuestionText() {
        guard let panel, let entry = card?.questionView?.textEntry else { return }
        panel.makeKey()
        if panel.makeFirstResponder(entry) { questionKeyHeld = true }
    }

    private func releaseQuestionKeyboard() {
        guard questionKeyHeld else { return }
        questionKeyHeld = false
        panel?.makeFirstResponder(nil)
        panel?.resignKey()
    }

    private func syncQuestionKeyboard() {
        guard questionKeyHeld else { return }
        guard expandedState, card?.questionView?.isTextEntryVisible == true else {
            releaseQuestionKeyboard()
            return
        }
    }

    private func endQuestion() {
        questionWork?.cancel()
        questionWork = nil
        questionFoldFormID = nil
        evaluateHover()
    }

    private func armQuestionTimer() {
        guard let question, expandedState, let seconds = islandQuestionFold() else {
            questionWork?.cancel()
            questionWork = nil
            questionFoldFormID = nil
            return
        }
        guard questionFoldFormID != question.id else { return }
        questionFoldFormID = question.id
        questionWork?.cancel()
        let formID = question.id
        let work = DispatchWorkItem { [weak self] in
            guard let self, self.question?.id == formID else { return }
            self.onQuestionFoldReached?(formID)
        }
        questionWork = work
        DispatchQueue.main.asyncAfter(deadline: .now() + seconds, execute: work)
    }

    // MARK: - Alert

    /// Arm the alert's one-shot at an absolute deadline. The deadline is stored rather than the
    /// duration because `shortenAlert(to:)` re-arms this same shot against it.
    private func armAlert(until target: Date) {
        alertWork?.cancel()
        let work = DispatchWorkItem { [weak self] in
            guard let self else { return }
            self.endAlert()
        }
        alertWork = work
        alertDeadline = target
        DispatchQueue.main.asyncAfter(deadline: .now() + max(target.timeIntervalSinceNow, 0), execute: work)
    }

    /// Cut the alert's hold to `seconds` **from now**, because the user is already looking at the
    /// terminal this alert is about — they saw the transition in the terminal itself, so the card
    /// does not have to stand for the bubble's full duration to be noticed.
    ///
    /// **Only ever shortens, and only while an alert is armed.** `shortenedHold` owns the rule: the
    /// caller can be an app activation that fires more than once (bring the terminal forward, click
    /// in it, come back), and a naive re-arm would push the fold out on every one of them, so a
    /// request that would land at or later than the armed deadline is ignored.
    ///
    /// It deliberately touches neither `alert`, nor `alertGeneration`, nor the rows: nothing about
    /// *what* the card says changed, only how long it stays. Bumping the generation would replay
    /// the row's pop (which is keyed on it), and re-deriving the fold would be `clearAlert`/`alert`'s
    /// job, not this one's.
    func shortenAlert(to seconds: TimeInterval) {
        guard alertArmed,
              let target = shortenedHold(armed: alertDeadline, now: Date(),
                                         requested: seconds, minimum: alertMinimumSeconds)
        else { return }
        armAlert(until: target)
    }

    private func endAlert() {
        clearAlert()
        evaluateHover()
    }

    private func clearAlert() {
        stopHopAtRest()
        alertWork?.cancel()
        alertWork = nil
        alertDeadline = .distantPast
        alert = nil
        let contentChanged = refoldCard()
        applyAlertMark()
        if syncActionRow() || contentChanged { resizeOpenCard() }
    }

    @discardableResult
    private func refoldCard() -> Bool {
        recomputeFold(metrics: currentMetrics())
        var emptyChanged = false
        if let card { emptyChanged = rebuildEmptyState(in: card) }
        let questionChanged = syncQuestion()
        let signature = Self.signature(for: visibleRows, folded: foldedCount)
        if signature != lastSignature {
            lastSignature = signature
            rebuildRows()
            return true
        }
        return emptyChanged || questionChanged
    }

    private func applyAlertMark() {
        let current = alert.map { IslandRowAlert(tint: $0.kind.color, generation: alertGeneration) }
        for (index, row) in visibleRows.enumerated() where index < rowViews.count {
            let marksThisRow = current != nil && alert?.pid != nil && row.pid == alert?.pid
            rowViews[index].alert = marksThisRow ? current : nil
        }
    }
}

// MARK: - Window

/// Non-activating but key-capable: the question field takes the keyboard while the
/// terminal keeps focus, and `canBecomeKey: false` would kill every hover and click.
private final class IslandWindow: NSPanel {
    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { false }
}

// MARK: - Card

private final class IslandCardView: NSView {
    var rowViews: [IslandRowView] = [] {
        didSet { needsLayout = true }
    }
    var summaryView: IslandSummaryView? {
        didSet { needsLayout = true }
    }
    var emptyStateView: IslandEmptyStateView? {
        didSet { needsLayout = true }
    }
    var actionButton: IslandCardButton? {
        didSet { needsLayout = true }
    }
    var sendButton: IslandCardButton? {
        didSet { needsLayout = true }
    }
    var questionView: IslandQuestionView? {
        didSet { needsLayout = true }
    }
    let settingsButton = IslandCardGearButton(frame: .zero)
    var rowHeight: CGFloat = 30 {
        didSet { if rowHeight != oldValue { needsLayout = true } }
    }
    var rowHeightPerExtraLine: CGFloat = 14 {
        didSet { if rowHeightPerExtraLine != oldValue { needsLayout = true } }
    }
    var summaryRowHeight: CGFloat = 14 {
        didSet { if summaryRowHeight != oldValue { needsLayout = true } }
    }
    var rowInset: CGFloat = 8
    var bottomPadding: CGFloat = 8
    var rowGap: CGFloat = 0 {
        didSet { if rowGap != oldValue { needsLayout = true } }
    }
    var contentTop: CGFloat = 0 {
        didSet { if contentTop != oldValue { needsLayout = true } }
    }
    var cornerRadius: CGFloat = 12 {
        didSet { if cornerRadius != oldValue { needsDisplay = true } }
    }

    override var isFlipped: Bool { true }

    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        addSubview(settingsButton)
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) is not used")
    }

    private func height(of view: IslandRowView) -> CGFloat {
        rowHeight + CGFloat(max(view.lineCount, 1) - 1) * rowHeightPerExtraLine
    }

    private var emptyStateHeight: CGFloat { rowHeight }

    var contentHeight: CGFloat {
        var total = contentTop + rowViews.reduce(0) { $0 + height(of: $1) }
        total += islandRowGaps(count: rowViews.count, gap: rowGap)
        if rowViews.isEmpty, emptyStateView != nil { total += emptyStateHeight }
        if summaryView != nil { total += summaryRowHeight }
        if let questionView { total += questionView.height }
        total += actionRowHeight
        return total + bottomPadding
    }

    var actionRowHeight: CGFloat = 20 {
        didSet { if actionRowHeight != oldValue { needsLayout = true } }
    }

    override func hitTest(_ point: NSPoint) -> NSView? {
        let local = convert(point, from: superview)
        guard bounds.contains(local) else { return nil }
        if settingsButton.alphaValue > 0.5, settingsButton.frame.contains(local) {
            return settingsButton
        }
        if let actionButton, actionButton.alphaValue > 0.5, actionButton.frame.contains(local) {
            // The button itself, not `actionButton.hitTest`: its frame is the target, and letting AppKit
            // descend one level further would hand the click to the label inside it, which does nothing.
            return actionButton
        }
        if let sendButton, sendButton.alphaValue > 0.5, sendButton.frame.contains(local) {
            return sendButton
        }
        for view in rowViews.reversed() where view.alphaValue > 0.5 && view.frame.contains(local) {
            return view
        }
        if let questionView, questionView.alphaValue > 0.5, questionView.frame.contains(local) {
            return questionView.hitTest(local) ?? questionView
        }
        return self
    }

    override func layout() {
        super.layout()
        let inset = rowInset
        let width = max(0, bounds.width - inset * 2)
        var y = contentTop
        for (index, view) in rowViews.enumerated() {
            let h = height(of: view)
            view.frame = NSRect(x: inset, y: y, width: width, height: h)
            y += h
            if index < rowViews.count - 1 { y += rowGap }
        }
        if rowViews.isEmpty, let emptyStateView {
            emptyStateView.frame = NSRect(x: inset, y: y, width: width, height: emptyStateHeight)
            y += emptyStateHeight
        }
        if let summaryView {
            summaryView.frame = NSRect(x: inset, y: y, width: width, height: summaryRowHeight)
            y += summaryRowHeight
        }
        if let questionView {
            let qInset = islandRowTextInset
            questionView.frame = NSRect(
                x: qInset,
                y: y,
                width: max(0, bounds.width - qInset - islandRowTrailingInset),
                height: questionView.height
            )
            y += questionView.height
        }
        let footerY = y
        settingsButton.frame = NSRect(
            x: bounds.width - inset - IslandCardGearButton.width,
            y: footerY,
            width: IslandCardGearButton.width,
            height: actionRowHeight
        )
        if let actionButton {
            let width = IslandCardButton.width
            actionButton.frame = NSRect(
                x: bounds.width - inset - IslandCardGearButton.width - islandRowGlyphGap - width,
                y: footerY,
                width: width,
                height: actionRowHeight
            )
        }
        if let sendButton {
            let width = IslandCardButton.width(for: islandSendButtonLabel)
            let right = actionButton.map { $0.frame.minX }
                ?? (bounds.width - inset - IslandCardGearButton.width)
            sendButton.frame = NSRect(
                x: right - islandRowGlyphGap - width,
                y: footerY,
                width: width,
                height: actionRowHeight
            )
        }
    }

    override func draw(_ dirtyRect: NSRect) {
        let radius = min(cornerRadius, min(bounds.width, bounds.height) / 2)
        let path = NSBezierPath(roundedRect: bounds, xRadius: radius, yRadius: radius)
        NSColor.black.withAlphaComponent(islandCardFillAlpha).setFill()
        path.fill()
        let strip = NSRect(x: bounds.minX, y: bounds.minY, width: bounds.width, height: radius + 0.5)
        NSBezierPath(rect: strip).fill()
    }
}

// MARK: - Collapsed content

private final class CollapsedContentView: NSView {

    static let rightBadgeOrder: [SessionStatus] = [.error, .waiting, .idle]

    static let runningStatus: SessionStatus = .busy

    static var badgeStatuses: [SessionStatus] { [runningStatus] + rightBadgeOrder }

    static let groupGap: CGFloat = 6

    static let minFlankClearance: CGFloat = 2

    static let flankMargin: CGFloat = 2

    static let standInCapsuleMinWidth: CGFloat = {
        let items = 2 + badgeStatuses.count
        let content = IslandRing.diameterCap
            + CGFloat(badgeStatuses.count - 1) * twoDigitBadgeWidth
            + twoDigitCountWidth
            + cpuGap + IslandCPUView.widestWidth
        let gaps = CGFloat(items - 1) * groupGap
        return (content + gaps + 2 * minFlankClearance + flankMargin).rounded(.up)
    }()

    static let flankWidth: CGFloat = max(requiredLeftFlankWidth, requiredRightFlankWidth)

    private static var leftContentWidth: CGFloat {
        IslandRing.diameterCap + groupGap + twoDigitCountWidth + serviceCPUWidth
    }

    static var leftContentInset: CGFloat {
        ((flankWidth - leftContentWidth) / 2).rounded()
    }

    static let cpuGap: CGFloat = 8

    static var cpuEnabled: Bool {
        (UserDefaults.standard.object(forKey: "ocbar.serviceCPU") as? Bool) ?? true
    }

    static var cpuReadoutWidth: CGFloat { IslandCPUView.widestWidth }

    private static var serviceCPUWidth: CGFloat { cpuEnabled ? cpuGap + cpuReadoutWidth : 0 }

    static var cpuReadoutInset: CGFloat {
        guard cpuEnabled else { return 0 }
        return (leftContentInset + IslandRing.diameterCap + groupGap + twoDigitCountWidth + cpuGap).rounded()
    }

    static let requiredRightFlankWidth: CGFloat = {
        let slots = CGFloat(rightBadgeOrder.count)
        return (slots * twoDigitBadgeWidth + (slots - 1) * groupGap + 2 * minFlankClearance + flankMargin).rounded(.up)
    }()

    static let requiredLeftFlankWidth: CGFloat = {
        (leftContentWidth + 2 * minFlankClearance + flankMargin).rounded(.up)
    }()

    private static var twoDigitCountWidth: CGFloat { IslandMarkerGroup.twoDigitCountWidth }

    private static var twoDigitBadgeWidth: CGFloat {
        IslandMarkerGroup.widestGlyphWidth
            + IslandMarkerGroup.markerGap
            + IslandMarkerGroup.twoDigitCountWidth
    }

    var counts: [SessionStatus: Int] = [:] {
        didSet {
            guard counts != oldValue else { return }
            applyCounts()
            needsLayout = true
        }
    }

    /// The OpenCode server tree's CPU as a share of **one core** (`0…999`, fractional) — the unit the
    /// sampler publishes in, whichever unit is drawn; nil = unknown (its gate is off, or this tick had
    /// no honest reading). Unknown means the element draws nothing *and* costs nothing, which is why it
    /// is a `didSet` of its own rather than a fifth badge: the count's dictionary and the server's CPU
    /// are two different facts about two different things.
    var cpu: Double? {
        didSet {
            guard cpu != oldValue else { return }
            applyCPU()
            needsLayout = true
        }
    }

    var cpuUnit: CPUUnit = .stored {
        didSet {
            guard cpuUnit != oldValue else { return }
            applyCPU()
        }
    }

    var onScreen = false {
        didSet { activity.onScreen = onScreen }
    }

    var notched = false {
        didSet { if notched != oldValue { needsLayout = true } }
    }
    var notchWidth: CGFloat = 0 {
        didSet { if notchWidth != oldValue { needsLayout = true } }
    }

    private let activity = IslandActivityView(frame: .zero)
    private let groups: [SessionStatus: IslandMarkerGroup] = Dictionary(
        uniqueKeysWithValues: CollapsedContentView.badgeStatuses.map { ($0, IslandMarkerGroup(frame: .zero)) }
    )
    private let cpuReadout = IslandCPUView(frame: .zero)

    override var isFlipped: Bool { true }

    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        addSubview(activity)
        cpuReadout.isHidden = true
        addSubview(cpuReadout)
        for status in Self.badgeStatuses {
            guard let group = groups[status] else { continue }
            group.isHidden = true
            addSubview(group)
        }
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) is not used")
    }

    private func applyCounts() {
        activity.running = (counts[Self.runningStatus] ?? 0) > 0
        for status in Self.badgeStatuses {
            guard let group = groups[status] else { continue }
            let count = counts[status] ?? 0
            guard count > 0 else {
                group.clear()
                group.isHidden = true
                continue
            }
            show(status, count: count, in: group)
        }
    }

    private func applyCPU() {
        cpuReadout.unit = cpuUnit
        cpuReadout.value = cpu
        cpuReadout.isHidden = cpu == nil
    }

    private func show(_ status: SessionStatus, count: Int, in group: IslandMarkerGroup) {
        let symbol = Self.symbol(for: status)
        let image = symbol.flatMap {
            IslandMarkerGroup.badgeImage(symbol: $0, color: Self.color(for: status), description: status.rawValue)
        }
        guard symbol == nil || image != nil else {
            group.clear()
            group.isHidden = true
            return
        }
        group.marker = image
        group.number = count
        group.isHidden = false
    }

    private static func symbol(for status: SessionStatus) -> String? {
        switch status {
        case .busy: return nil
        case .waiting: return "questionmark.circle.fill"
        case .idle: return "checkmark.circle.fill"
        case .error: return "exclamationmark.triangle.fill"
        }
    }

    private static func color(for status: SessionStatus) -> NSColor {
        switch status {
        case .busy: return IslandRing.runningTint
        case .waiting: return .systemBlue
        case .idle: return .systemGreen
        case .error: return .systemRed
        }
    }

    override func layout() {
        super.layout()
        let leftBadges = [Self.runningStatus].compactMap { groups[$0] }.filter { !$0.isHidden }
        let rightBadges = Self.rightBadgeOrder.compactMap { groups[$0] }.filter { !$0.isHidden }
        if notched && notchWidth > 0 {
            let cutoutStart = islandFlank
            let cutoutEnd = cutoutStart + notchWidth
            var leftItems: [IslandFlankElement] = [activity]
            leftItems.append(contentsOf: leftBadges)
            let leftRegion = NSRect(x: 0, y: 0, width: cutoutStart, height: bounds.height)
            place(leftItems, in: leftRegion,
                  alignment: .pinned(inset: Self.leftContentInset))
            place([cpuReadout], in: leftRegion, alignment: .pinned(inset: Self.cpuReadoutInset))
            if !rightBadges.isEmpty {
                place(rightBadges, in: NSRect(x: cutoutEnd, y: 0, width: bounds.width - cutoutEnd, height: bounds.height))
            }
        } else {
            var items: [IslandFlankElement] = [activity]
            items.append(contentsOf: leftBadges)
            items.append(contentsOf: rightBadges)
            if Self.cpuEnabled { items.append(cpuReadout) }
            place(items, in: bounds)
        }
    }

    private enum FlankAlignment {
        case centred
        case pinned(inset: CGFloat)
    }

    private func place(_ items: [IslandFlankElement], in region: NSRect, alignment: FlankAlignment = .centred) {
        let widths = items.map { $0.flankWidth(atHeight: region.height) }
        let content = widths.reduce(0, +)
        var gap = Self.groupGap
        if items.count > 1 {
            gap = min(gap, max(0, region.width - content - Self.minFlankClearance * 2))
        }
        let total = content + gap * CGFloat(items.count - 1)
        let x: CGFloat
        switch alignment {
        case .centred:
            x = max(region.minX, min(region.minX + (region.width - total) / 2, region.maxX - total))
        case .pinned(let inset):
            x = max(region.minX, min(region.minX + inset, region.maxX - total))
        }
        var cursor = x
        for (index, item) in items.enumerated() {
            item.frame = NSRect(
                x: cursor.rounded(),
                y: region.minY,
                width: widths[index],
                height: region.height
            )
            cursor += widths[index] + gap
        }
    }
}

private protocol IslandFlankElement: NSView {
    func flankWidth(atHeight height: CGFloat) -> CGFloat
}

private final class IslandMarkerGroup: NSView, IslandFlankElement {

    var marker: NSImage? {
        didSet { applyMarker() }
    }

    var number: Int = 0 {
        didSet {
            guard number != oldValue else { return }
            numberLabel.stringValue = "\(number)"
            numberLabel.isHidden = number == 0
            needsLayout = true
        }
    }

    func clear() {
        marker = nil
        number = 0
    }

    static let numberFont = NSFont.monospacedDigitSystemFont(ofSize: 11, weight: .semibold)

    static let countLineHeight: CGFloat = {
        let label = NSTextField(labelWithString: "0")
        label.font = numberFont
        return label.intrinsicContentSize.height
    }()

    static func countBaseline(atHeight height: CGFloat) -> CGFloat {
        (height - countLineHeight) / 2 + numberFont.ascender
    }

    static let markerPointSize: CGFloat = 11
    static let markerWeight: NSFont.Weight = .semibold

    static let markerGap: CGFloat = 4.5

    static func badgeImage(symbol: String, color: NSColor, description: String?) -> NSImage? {
        let config = NSImage.SymbolConfiguration(pointSize: markerPointSize, weight: markerWeight)
        guard let base = NSImage(systemSymbolName: symbol, accessibilityDescription: description) else { return nil }
        return islandTinted(base.withSymbolConfiguration(config) ?? base, color: color)
    }

    static let twoDigitCountWidth: CGFloat = {
        let label = NSTextField(labelWithString: "99")
        label.font = numberFont
        return islandLabelWidth(for: label)
    }()

    static let widestGlyphWidth: CGFloat = {
        let config = NSImage.SymbolConfiguration(pointSize: markerPointSize, weight: markerWeight)
        let symbols = ["questionmark.circle.fill",
                       "checkmark.circle.fill", "exclamationmark.triangle.fill"]
        let widths = symbols.compactMap { name -> CGFloat? in
            guard let base = NSImage(systemSymbolName: name, accessibilityDescription: nil) else { return nil }
            return (base.withSymbolConfiguration(config) ?? base).size.width
        }
        return widths.max() ?? 14
    }()

    private let numberLabel = NSTextField(labelWithString: "0")
    private let glyphView = NSImageView()

    override var isFlipped: Bool { true }

    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        numberLabel.font = Self.numberFont
        numberLabel.textColor = NSColor.white.withAlphaComponent(0.92)
        numberLabel.isHidden = true
        addSubview(numberLabel)
        glyphView.imageScaling = .scaleProportionallyDown
        glyphView.isHidden = true
        addSubview(glyphView)
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) is not used")
    }

    func flankWidth(atHeight height: CGFloat) -> CGFloat {
        guard number > 0 else { return 0 }
        return markerOffset + islandLabelWidth(for: numberLabel)
    }

    private var markerWidth: CGFloat { marker?.size.width ?? 0 }

    private var markerOffset: CGFloat { marker == nil ? 0 : markerWidth + Self.markerGap }

    override func layout() {
        super.layout()
        let labelHeight = Self.countLineHeight
        numberLabel.frame = NSRect(
            x: markerOffset,
            y: (bounds.height - labelHeight) / 2,
            width: islandLabelWidth(for: numberLabel),
            height: labelHeight
        )
        if let image = marker {
            glyphView.frame = NSRect(
                x: 0,
                y: (bounds.height - image.size.height) / 2,
                width: image.size.width,
                height: image.size.height
            )
        }
    }

    private func applyMarker() {
        glyphView.image = marker
        glyphView.isHidden = marker == nil
        needsLayout = true
    }
}

// MARK: - The server's CPU

enum CPUUnit: String, CaseIterable {

    case machine
    case core

    static let defaultsKey = "ocbar.cpuUnit"

    static var stored: CPUUnit {
        guard let raw = UserDefaults.standard.string(forKey: defaultsKey),
              let unit = CPUUnit(rawValue: raw) else { return .machine }
        return unit
    }

    var displayName: String {
        switch self {
        case .machine: return "Percent of machine"
        case .core: return "Percent of one core"
        }
    }

    static let cores = Double(max(1, ProcessInfo.processInfo.activeProcessorCount))

    func scaled(_ oneCorePercent: Double) -> Double {
        switch self {
        case .core: return oneCorePercent
        case .machine: return oneCorePercent / Self.cores
        }
    }

    var cap: Double {
        switch self {
        case .machine: return 100.0
        case .core: return 999
        }
    }

    var deadband: Double {
        switch self {
        case .machine: return 0.3
        case .core: return 3
        }
    }

    var attentionThreshold: Double {
        switch self {
        case .machine: return 50 / Self.cores
        case .core: return 50
        }
    }

    func roundedToStep(_ value: Double) -> Double {
        switch self {
        case .machine: return (value * 10).rounded() / 10
        case .core: return value.rounded()
        }
    }

    func text(forScaled value: Double) -> String {
        switch self {
        case .machine: return String(format: "CPU · %.1f%%", value)
        case .core: return String(format: "CPU · %.0f%%", value)
        }
    }

    func string(_ oneCorePercent: Double?) -> String {
        guard let oneCorePercent else { return "" }
        return text(forScaled: min(scaled(oneCorePercent), cap))
    }
}

private final class IslandCPUView: NSView, IslandFlankElement {

    static let font = NSFont.monospacedDigitSystemFont(ofSize: 9.5, weight: .medium)

    static let widestWidth: CGFloat = {
        CPUUnit.allCases.map { unit -> CGFloat in
            let label = NSTextField(labelWithString: unit.text(forScaled: unit.cap))
            label.font = font
            return islandLabelWidth(for: label)
        }.max() ?? 0
    }()

    var value: Double? {
        didSet {
            guard value != oldValue else { return }
            updateShown()
        }
    }

    var unit: CPUUnit = .stored {
        didSet {
            guard unit != oldValue else { return }
            repaintInNewUnit()
        }
    }

    private var shown: Double? {
        didSet {
            guard shown != oldValue else { return }
            applyShown()
        }
    }

    private let label = NSTextField(labelWithString: "")

    override var isFlipped: Bool { true }

    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        label.font = Self.font
        label.textColor = NSColor.white.withAlphaComponent(0.50)
        label.isHidden = true
        addSubview(label)
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) is not used")
    }

    func flankWidth(atHeight height: CGFloat) -> CGFloat {
        shown == nil ? 0 : islandLabelWidth(for: label)
    }

    override func layout() {
        super.layout()
        let size = label.intrinsicContentSize
        label.frame = NSRect(
            x: 0,
            y: IslandMarkerGroup.countBaseline(atHeight: bounds.height) - Self.font.ascender,
            width: islandLabelWidth(for: label),
            height: size.height
        )
    }

    private func updateShown() {
        guard let target = value else {
            shown = nil
            return
        }
        let capped = unit.roundedToStep(min(unit.scaled(target), unit.cap))
        if let current = shown, abs(capped - current) < unit.deadband { return }
        shown = capped
    }

    private func repaintInNewUnit() {
        shown = nil
        updateShown()
    }

    private func applyShown() {
        label.stringValue = shown.map { unit.text(forScaled: $0) } ?? ""
        label.isHidden = shown == nil
        label.textColor = NSColor.white.withAlphaComponent((shown ?? 0) >= unit.attentionThreshold ? 0.92 : 0.50)
        needsLayout = true
    }
}

// MARK: - The running mark

enum IslandRing {

    static let gapDegrees: CGFloat = 90

    static let restingAngle: CGFloat = 90 - gapDegrees / 2

    static let strokeRatio: CGFloat = 0.14
    static let strokeFloor: CGFloat = 2.0

    static func strokeWidth(forDiameter diameter: CGFloat) -> CGFloat {
        max(strokeFloor, diameter * strokeRatio)
    }

    static let tickInterval: TimeInterval = 0.06
    static let stepDegrees: CGFloat = 18

    static let revolutionSeconds: TimeInterval = tickInterval * Double(360 / stepDegrees)

    static func angle(at time: Date) -> CGFloat {
        let phase = time.timeIntervalSinceReferenceDate
            .truncatingRemainder(dividingBy: revolutionSeconds) / revolutionSeconds
        return restingAngle - CGFloat(phase) * 360
    }

    static let diameterCap: CGFloat = 12
    static let inset: CGFloat = 4

    static func diameter(forHeight height: CGFloat) -> CGFloat {
        max(0, min(diameterCap, height - 2 * inset))
    }

    static let runningTint = NSColor.systemOrange

    static let restingTint = NSColor.white.withAlphaComponent(0.40)

    static func arcPath(diameter: CGFloat, angle: CGFloat, center: NSPoint) -> NSBezierPath {
        let radius = (diameter - strokeWidth(forDiameter: diameter)) / 2
        let path = NSBezierPath()
        path.appendArc(
            withCenter: center,
            radius: radius,
            startAngle: angle,
            endAngle: angle - (360 - gapDegrees),
            clockwise: true
        )
        path.lineWidth = strokeWidth(forDiameter: diameter)
        path.lineCapStyle = .round
        return path
    }

    static func image(pointSize: CGFloat, angle: CGFloat) -> NSImage {
        let geometry = markGeometry(pointSize: pointSize)
        let path = arcPath(
            diameter: geometry.diameter,
            angle: angle,
            center: NSPoint(x: geometry.canvas.width / 2, y: geometry.canvas.height / 2)
        )
        return NSImage(size: geometry.canvas, flipped: false) { _ in
            runningTint.setStroke()
            path.stroke()
            return true
        }
    }

    static func canvasSize(pointSize: CGFloat) -> NSSize {
        markGeometry(pointSize: pointSize).canvas
    }

    static func discDiameter(symbol: String, pointSize: CGFloat, weight: NSFont.Weight, fittedTo box: CGFloat? = nil) -> CGFloat {
        let measured = measure(GlyphKey(symbol: symbol, pointSize: pointSize, weight: weight.rawValue))
        guard let box, measured.box.width > box else { return measured.ink }
        return measured.ink * box / measured.box.width
    }

    // MARK: Measurement

    private static let discSymbol = "checkmark.circle.fill"

    private struct GlyphKey: Hashable {
        let symbol: String
        let pointSize: CGFloat
        let weight: CGFloat
    }

    private static var measuredDiscs: [GlyphKey: (box: NSSize, ink: CGFloat)] = [:]

    /// Share of the image box a disc's ink occupies, as a fallback for the day a symbol cannot be
    /// measured: the low end of what this machine measures (0.8571 at 11pt, 0.8750 at 13pt). Better a
    /// slightly small ring than a zero-width one.
    private static let discInkFallbackRatio: CGFloat = 0.857

    private static func markGeometry(pointSize: CGFloat) -> (canvas: NSSize, diameter: CGFloat) {
        let measured = measure(GlyphKey(symbol: discSymbol, pointSize: pointSize, weight: NSFont.Weight.medium.rawValue))
        return (canvas: measured.box, diameter: measured.ink)
    }

    private static func measure(_ key: GlyphKey) -> (box: NSSize, ink: CGFloat) {
        if let cached = measuredDiscs[key] { return cached }
        let cfg = NSImage.SymbolConfiguration(pointSize: key.pointSize, weight: NSFont.Weight(rawValue: key.weight))
        let box = symbolImageSize(key.symbol, cfg: cfg)
        let measured = (box: box, ink: visualGlyphDiameter(symbol: key.symbol, cfg: cfg) ?? box.width * discInkFallbackRatio)
        measuredDiscs[key] = measured
        return measured
    }

    private static func symbolImageSize(_ symbol: String, cfg: NSImage.SymbolConfiguration) -> NSSize {
        guard let base = NSImage(systemSymbolName: symbol, accessibilityDescription: nil) else {
            return NSSize(width: 14, height: 14)
        }
        return (base.withSymbolConfiguration(cfg) ?? base).size
    }

    private static func visualGlyphDiameter(symbol: String, cfg: NSImage.SymbolConfiguration) -> CGFloat? {
        guard let base = NSImage(systemSymbolName: symbol, accessibilityDescription: nil) else { return nil }
        let image = base.withSymbolConfiguration(cfg) ?? base
        let scale: CGFloat = 8
        let px = Int((max(image.size.width, image.size.height) * scale).rounded())
        guard px > 0,
              let ctx = CGContext(data: nil, width: px, height: px, bitsPerComponent: 8,
                                  bytesPerRow: 0, space: CGColorSpaceCreateDeviceRGB(),
                                  bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return nil }
        ctx.clear(CGRect(x: 0, y: 0, width: px, height: px))
        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current = NSGraphicsContext(cgContext: ctx, flipped: false)
        image.draw(in: NSRect(x: 0, y: 0, width: CGFloat(px), height: CGFloat(px)))
        NSGraphicsContext.restoreGraphicsState()
        guard let data = ctx.data else { return nil }
        let ptr = data.bindMemory(to: UInt8.self, capacity: px * px * 4)
        var minX = px, maxX = -1, minY = px, maxY = -1
        for y in 0..<px { for x in 0..<px where ptr[(y * px + x) * 4 + 3] > 128 {
            if x < minX { minX = x }
            if x > maxX { maxX = x }
            if y < minY { minY = y }
            if y > maxY { maxY = y }
        } }
        guard maxX >= 0, maxY >= 0 else { return nil }
        return CGFloat(max(maxX - minX + 1, maxY - minY + 1)) / scale
    }
}

private final class IslandRingTicker {

    static let shared = IslandRingTicker()

    private var timer: Timer?
    private var subscribers: [ObjectIdentifier: (CGFloat) -> Void] = [:]

    /// The handler must capture its view weakly: this class is the only thing holding it, and a ring
    /// must never be what keeps a view alive.
    func subscribe(_ view: IslandActivityView, handler: @escaping (CGFloat) -> Void) {
        subscribers[ObjectIdentifier(view)] = handler
        start()
    }

    func unsubscribe(_ view: IslandActivityView) {
        subscribers.removeValue(forKey: ObjectIdentifier(view))
        if subscribers.isEmpty { stop() }
    }

    private func start() {
        guard timer == nil else { return }
        let timer = Timer(timeInterval: IslandRing.tickInterval, repeats: true) { [weak self] _ in
            self?.tick()
        }
        RunLoop.main.add(timer, forMode: .common)
        self.timer = timer
    }

    private func stop() {
        timer?.invalidate()
        timer = nil
    }

    private func tick() {
        let angle = IslandRing.angle(at: Date())
        // A snapshot, because a handler whose gate has closed unsubscribes itself from inside this
        // loop (`ringTick` → `updateMotion` → `stopTicking`) — mutating the dictionary mid-iteration
        // would be a crash, and that is exactly the case the tick is meant to catch.
        for handler in Array(subscribers.values) { handler(angle) }
    }
}

private final class IslandActivityView: NSView, IslandFlankElement {


    var markDiameter: CGFloat? {
        didSet { if markDiameter != oldValue { needsDisplay = true } }
    }

    var running = false {
        didSet {
            guard running != oldValue else { return }
            needsDisplay = true
            updateMotion()
        }
    }

    private var tint: NSColor { running ? IslandRing.runningTint : IslandRing.restingTint }

    var onScreen = false {
        didSet {
            guard onScreen != oldValue else { return }
            updateMotion()
        }
    }

    private var angle = IslandRing.restingAngle
    private var workspaceObservers: [NSObjectProtocol] = []

    private var pillMarkDrop: CGFloat { markDiameter == nil ? Self.pillMarkDropPoints : 0 }
    private static let pillMarkDropPoints: CGFloat = 0.5

    override var isFlipped: Bool { false }

    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        let workspace = NSWorkspace.shared.notificationCenter
        workspaceObservers.append(workspace.addObserver(
            forName: NSWorkspace.accessibilityDisplayOptionsDidChangeNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            self?.updateMotion()
        })
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) is not used")
    }

    deinit {
        stopTicking()
        let workspace = NSWorkspace.shared.notificationCenter
        for observer in workspaceObservers { workspace.removeObserver(observer) }
    }

    func flankWidth(atHeight height: CGFloat) -> CGFloat {
        markDiameter ?? IslandRing.diameter(forHeight: height)
    }

    private var shouldPlay: Bool {
        running
            && !NSWorkspace.shared.accessibilityDisplayShouldReduceMotion
            && onScreen
    }

    private func updateMotion() {
        if shouldPlay {
            startTicking()
        } else {
            stopTicking()
            if angle != IslandRing.restingAngle {
                angle = IslandRing.restingAngle
                needsDisplay = true
            }
        }
    }

    private func startTicking() {
        IslandRingTicker.shared.subscribe(self) { [weak self] angle in
            self?.ringTick(angle)
        }
    }

    private func stopTicking() {
        IslandRingTicker.shared.unsubscribe(self)
    }

    private func ringTick(_ angle: CGFloat) {
        guard shouldPlay else {
            updateMotion()
            return
        }
        if self.angle != angle {
            self.angle = angle
            needsDisplay = true
        }
    }

    override func draw(_ dirtyRect: NSRect) {
        let diameter = markDiameter ?? IslandRing.diameter(forHeight: bounds.height)
        guard diameter > 0 else { return }
        let ring = IslandRing.arcPath(diameter: diameter, angle: angle,
                                      center: NSPoint(x: bounds.midX, y: bounds.midY - pillMarkDrop))
        tint.setStroke()
        ring.stroke()
    }
}

// MARK: - Row

private final class IslandRowView: NSView {
    var onSelect: (@MainActor (Int32?) -> Void)?

    private let glyph = NSImageView()
    private let nameLabel = NSTextField(labelWithString: "")
    private let titleLabel = NSTextField(labelWithString: "")
    private let durationLabel = NSTextField(labelWithString: "")
    private let contextGlyph = NSImageView()
    private let contextLabel = NSTextField(labelWithString: "")
    private let stampLabel = NSTextField(labelWithString: "")
    private let tallyLabel = NSTextField(labelWithString: "")
    private let alertMark = IslandAlertMark(frame: .zero)
    private let ring = IslandActivityView(frame: .zero)
    private var tracking: NSTrackingArea?
    private var pid: Int32?
    private var hasContext = false
    private var contextBand: ContextBand?
    private var hasStamp = false
    private var hasTally = false
    private var hasTitleText = false
    private var hovering = false {
        didSet { if hovering != oldValue { needsDisplay = true } }
    }

    var alert: IslandRowAlert? {
        didSet {
            guard alert != oldValue else { return }
            alertMark.alert = alert
            alertMark.isHidden = alert == nil
        }
    }

    var onScreen = false {
        didSet { ring.onScreen = onScreen }
    }

    private static let ringDiameter: CGFloat = {
        let reference = appearance(for: .idle).symbol ?? "checkmark.circle.fill"
        return IslandRing.discDiameter(symbol: reference,
                                       pointSize: islandRowGlyphPointSize,
                                       weight: islandRowGlyphWeight,
                                       fittedTo: islandRowGlyphSize)
    }()

    var lineCount: Int { islandRowLineCount(hasTitle: hasTitleText, hasContext: hasContext) }

    private static let tallyFont = NSFont.monospacedDigitSystemFont(
        ofSize: islandCardSecondaryFontSize,
        weight: .semibold
    )

    private static let tallyTextWidth: CGFloat = {
        let reference = NSTextField(labelWithString: "\(tallyCeiling)+")
        reference.font = tallyFont
        return islandLabelWidth(for: reference)
    }()

    private static let tallySlotWidth = tallyTextWidth + islandRowGlyphGap

    private static let tallyCeiling = 9

    private static func tallyText(_ count: Int) -> String {
        count > tallyCeiling ? "\(tallyCeiling)+" : String(max(0, count))
    }

    private enum RowLine: Int, CaseIterable {
        case name
        case title
        case context
    }

    private var lines: [RowLine] {
        var lines: [RowLine] = [.name]
        if hasTitleText { lines.append(.title) }
        if hasContext { lines.append(.context) }
        return lines
    }

    override var isFlipped: Bool { true }

    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        wantsLayer = true

        glyph.imageScaling = .scaleProportionallyDown
        contextGlyph.imageScaling = .scaleProportionallyDown

        nameLabel.font = NSFont.systemFont(ofSize: islandCardBaseFontSize, weight: .medium)
        nameLabel.textColor = .white
        nameLabel.lineBreakMode = .byTruncatingTail

        titleLabel.font = NSFont.systemFont(ofSize: islandCardBaseFontSize, weight: .regular)
        titleLabel.textColor = NSColor.white.withAlphaComponent(0.7)
        titleLabel.lineBreakMode = .byTruncatingTail

        durationLabel.font = NSFont.monospacedDigitSystemFont(ofSize: islandCardSecondaryFontSize, weight: .regular)
        durationLabel.textColor = NSColor.white.withAlphaComponent(0.55)
        durationLabel.alignment = .right

        contextLabel.font = NSFont.systemFont(ofSize: islandCardSecondaryFontSize, weight: .regular)
        contextLabel.textColor = NSColor.white.withAlphaComponent(0.5)
        contextLabel.lineBreakMode = .byTruncatingTail

        stampLabel.font = NSFont.monospacedDigitSystemFont(ofSize: islandCardSecondaryFontSize, weight: .regular)
        stampLabel.textColor = NSColor.white.withAlphaComponent(0.5)
        stampLabel.alignment = .right
        stampLabel.lineBreakMode = .byTruncatingTail

        tallyLabel.font = Self.tallyFont
        tallyLabel.textColor = IslandRing.runningTint
        tallyLabel.alignment = .right

        for label in [nameLabel, titleLabel, durationLabel, contextLabel, stampLabel, tallyLabel] {
            label.usesSingleLineMode = true
        }

        addSubview(glyph)
        addSubview(nameLabel)
        addSubview(titleLabel)
        addSubview(durationLabel)
        addSubview(contextGlyph)
        addSubview(contextLabel)
        addSubview(stampLabel)
        addSubview(tallyLabel)
        addSubview(alertMark)
        addSubview(ring)
        titleLabel.isHidden = true
        contextGlyph.isHidden = true
        contextLabel.isHidden = true
        stampLabel.isHidden = true
        tallyLabel.isHidden = true
        alertMark.isHidden = true
        ring.markDiameter = Self.ringDiameter
        ring.isHidden = true
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) is not used")
    }

    func configure(name: String, title: String?, status: SessionStatus, duration: String, pid: Int32?, context: IslandContext?, stamp: String, subagents: Int) {
        self.pid = pid
        nameLabel.stringValue = name
        hasTitleText = !(title ?? "").isEmpty
        titleLabel.stringValue = hasTitleText ? (title ?? "") : ""
        titleLabel.isHidden = !hasTitleText
        durationLabel.stringValue = duration
        let appearance = Self.appearance(for: status)
        let isRunning = appearance.symbol == nil
        ring.isHidden = !isRunning
        ring.running = isRunning
        glyph.isHidden = isRunning
        glyph.image = appearance.symbol.flatMap { islandSymbolImage(symbol: $0, color: appearance.color) }
        hasTally = isRunning && subagents > 0
        tallyLabel.isHidden = !hasTally
        tallyLabel.stringValue = hasTally ? Self.tallyText(subagents) : ""
        toolTip = hasTally ? islandSubagentTally(subagents) : nil

        hasContext = context != nil
        contextBand = context?.band
        contextLabel.isHidden = context == nil
        contextGlyph.isHidden = true
        contextGlyph.image = nil
        if let context {
            let color = Self.contextColor(for: context.band)
            contextLabel.textColor = color
            if let cacheText = context.cacheText {
                let font = contextLabel.font
                    ?? NSFont.systemFont(ofSize: islandCardSecondaryFontSize, weight: .regular)
                let composed = NSMutableAttributedString()
                if !context.text.isEmpty {
                    composed.append(NSAttributedString(string: context.text, attributes: [
                        .font: font, .foregroundColor: color
                    ]))
                    composed.append(NSAttributedString(string: " · ", attributes: [
                        .font: font, .foregroundColor: color
                    ]))
                }
                composed.append(NSAttributedString(string: cacheText, attributes: [
                    .font: font, .foregroundColor: Self.contextColor(for: .none)
                ]))
                contextLabel.attributedStringValue = composed
            } else {
                contextLabel.stringValue = context.text
            }
            if let symbol = context.glyph,
               let image = islandSymbolImage(symbol: symbol, color: color, pointSize: 11) {
                contextGlyph.image = image
                contextGlyph.isHidden = false
            }
        } else {
            contextLabel.stringValue = ""
        }
        hasStamp = !stamp.isEmpty
        stampLabel.stringValue = hasStamp ? islandAgeStampSeparator + stamp : ""
        stampLabel.isHidden = !hasStamp
        needsLayout = true
    }

    override func layout() {
        super.layout()
        let shown = lines
        let count = CGFloat(shown.count)
        func centreY(_ index: Int) -> CGFloat {
            bounds.midY + (CGFloat(index) - (count - 1) / 2) * islandRowLineStep
        }
        let nameCenterY = centreY(0)

        alertMark.frame = NSRect(
            x: islandAlertMarkInset,
            y: islandAlertMarkVerticalInset,
            width: islandAlertMarkWidth,
            height: max(0, bounds.height - islandAlertMarkVerticalInset * 2)
        )

        glyph.frame = NSRect(x: islandRowLeadingInset, y: nameCenterY - islandRowGlyphSize / 2,
                             width: islandRowGlyphSize, height: islandRowGlyphSize)
        ring.frame = glyph.frame
        let stampWidth = hasStamp ? islandLabelWidth(for: stampLabel) : 0
        let stampSize = stampLabel.intrinsicContentSize
        stampLabel.frame = NSRect(
            x: bounds.width - islandRowTrailingInset - stampWidth,
            y: nameCenterY - stampSize.height / 2,
            width: stampWidth,
            height: stampSize.height
        )
        let durationSize = durationLabel.intrinsicContentSize
        let durationWidth = islandLabelWidth(for: durationLabel)
        let durationRight = hasStamp ? stampLabel.frame.minX - islandAgeStampGap : bounds.width - islandRowTrailingInset
        durationLabel.frame = NSRect(
            x: durationRight - durationWidth,
            y: nameCenterY - durationSize.height / 2,
            width: durationWidth,
            height: durationSize.height
        )
        if hasTally {
            let tallySize = tallyLabel.intrinsicContentSize
            tallyLabel.frame = NSRect(
                x: durationLabel.frame.minX - Self.tallySlotWidth,
                y: nameCenterY - tallySize.height / 2,
                width: Self.tallyTextWidth,
                height: tallySize.height
            )
        }
        let slotLeft = hasTally ? tallyLabel.frame.minX : durationLabel.frame.minX
        let nameWidth = max(0, slotLeft - islandRowGlyphGap - islandRowTextInset)
        let nameSize = nameLabel.intrinsicContentSize
        nameLabel.frame = NSRect(
            x: islandRowTextInset,
            y: nameCenterY - nameSize.height / 2,
            width: nameWidth,
            height: nameSize.height
        )

        let fullWidth = max(0, bounds.width - islandRowTrailingInset - islandRowTextInset)
        for (index, line) in shown.enumerated() where line != .name {
            let centreYValue = centreY(index)
            switch line {
            case .title:
                let size = titleLabel.intrinsicContentSize
                titleLabel.frame = NSRect(
                    x: islandRowTextInset,
                    y: centreYValue - size.height / 2,
                    width: fullWidth,
                    height: size.height
                )
            case .context:
                let glyphRise = contextBand?.inBand == true ? islandBandGlyphRise : 0
                contextGlyph.frame = NSRect(x: islandRowLeadingInset, y: centreYValue - islandRowGlyphSize / 2 - glyphRise,
                                            width: islandRowGlyphSize, height: islandRowGlyphSize)
                let size = contextLabel.intrinsicContentSize
                contextLabel.frame = NSRect(
                    x: islandRowTextInset,
                    y: centreYValue - size.height / 2,
                    width: fullWidth,
                    height: size.height
                )
            case .name:
                break
            }
        }
    }

    private static func contextColor(for band: ContextBand) -> NSColor {
        switch band {
        case .critical: return .systemRed
        case .warn: return .systemOrange
        case .none: return NSColor.white.withAlphaComponent(0.5)
        case .unknown: return NSColor.white.withAlphaComponent(0.32)
        }
    }

    override func updateTrackingAreas() {
        super.updateTrackingAreas()
        if let tracking { removeTrackingArea(tracking) }
        let area = NSTrackingArea(
            rect: .zero,
            options: [.mouseEnteredAndExited, .activeAlways, .inVisibleRect],
            owner: self,
            userInfo: nil
        )
        addTrackingArea(area)
        tracking = area
    }

    override func mouseEntered(with event: NSEvent) { hovering = true }
    override func mouseExited(with event: NSEvent) { hovering = false }

    override func mouseDown(with event: NSEvent) { onSelect?(pid) }

    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }

    override func resetCursorRects() {
        addCursorRect(bounds, cursor: .pointingHand)
    }

    override func draw(_ dirtyRect: NSRect) {
        guard hovering else { return }
        let path = NSBezierPath(
            roundedRect: bounds.insetBy(dx: islandHoverWashDX, dy: islandHoverWashDY),
            xRadius: islandHoverWashRadius,
            yRadius: islandHoverWashRadius
        )
        NSColor.white.withAlphaComponent(islandHoverWashAlpha).setFill()
        path.fill()
    }

    private static func appearance(for status: SessionStatus) -> (symbol: String?, color: NSColor) {
        switch status {
        case .busy: return (nil, IslandRing.runningTint)
        case .waiting: return ("questionmark.circle.fill", .systemBlue)
        case .idle: return ("checkmark.circle.fill", .systemGreen)
        case .error: return ("exclamationmark.triangle.fill", .systemRed)
        }
    }
}

// MARK: - Footer

private final class IslandCardButton: NSView {

    var onActivate: (@MainActor () -> Void)?

    static let font = NSFont.systemFont(ofSize: islandCardSecondaryFontSize, weight: .regular)

    static func width(for label: String) -> CGFloat {
        let reference = NSTextField(labelWithString: label)
        reference.font = font
        return islandLabelWidth(for: reference) + 2 * islandActionButtonHorizontalPadding
    }

    static let width: CGFloat = width(for: islandActionButtonLabel)

    var isEnabled = true {
        didSet {
            guard isEnabled != oldValue else { return }
            applyTone(animated: false)
            toolTip = isEnabled ? tooltipEnabled : tooltipDisabled
        }
    }

    private let fill = NSView()
    private let label: NSTextField
    private let tooltipEnabled: String?
    private let tooltipDisabled: String?
    private var tracking: NSTrackingArea?
    private var hovering = false {
        didSet {
            guard hovering != oldValue else { return }
            applyTone(animated: true)
        }
    }

    init(text: String = islandActionButtonLabel,
         tooltip: String? = islandActionButtonTooltip,
         disabledTooltip: String? = nil) {
        label = NSTextField(labelWithString: text)
        tooltipEnabled = tooltip
        tooltipDisabled = disabledTooltip
        super.init(frame: .zero)
        fill.wantsLayer = true
        fill.layer?.backgroundColor = NSColor.white.cgColor
        fill.layer?.cornerRadius = islandHoverWashRadius
        fill.alphaValue = islandActionButtonRestingFillAlpha
        addSubview(fill)

        label.font = Self.font
        label.textColor = .white
        label.alphaValue = islandActionButtonForegroundAlpha
        label.alignment = .center
        label.usesSingleLineMode = true
        addSubview(label)

        toolTip = tooltip
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) is not used")
    }

    override func layout() {
        super.layout()
        fill.frame = bounds.insetBy(dx: islandHoverWashDX, dy: islandHoverWashDY)
        let labelWidth = islandLabelWidth(for: label)
        let labelSize = label.intrinsicContentSize
        label.frame = NSRect(
            x: (bounds.width - labelWidth) / 2,
            y: (bounds.height - labelSize.height) / 2,
            width: labelWidth,
            height: labelSize.height
        )
    }

    private func applyTone(animated: Bool) {
        let ground = (hovering && isEnabled) ? islandHoverWashAlpha : islandActionButtonRestingFillAlpha
        let ink: CGFloat = isEnabled
            ? (hovering ? islandActionButtonHoverForegroundAlpha : islandActionButtonForegroundAlpha)
            : islandCardDisabledAlpha
        guard animated else {
            fill.alphaValue = ground
            label.alphaValue = ink
            return
        }
        NSAnimationContext.runAnimationGroup { ctx in
            ctx.duration = islandActionButtonHoverDuration
            ctx.timingFunction = CAMediaTimingFunction(controlPoints: 0.22, 1.0, 0.36, 1.0)
            fill.animator().alphaValue = ground
            label.animator().alphaValue = ink
        }
    }

    /// Hover by tracking area, the same as the card's rows and the bubble's ✕. The panel's *poll* exists
    /// for the island's outer rect (the window frame animates, so a tracking area there synthesises bogus
    /// enter/exit pairs); a subview inside the card is what both of this app's other hover-highlighted
    /// controls use, and this is the third.
    override func updateTrackingAreas() {
        super.updateTrackingAreas()
        if let tracking { removeTrackingArea(tracking) }
        let area = NSTrackingArea(
            rect: .zero,
            options: [.mouseEnteredAndExited, .activeAlways, .inVisibleRect],
            owner: self,
            userInfo: nil
        )
        addTrackingArea(area)
        tracking = area
    }

    override func mouseEntered(with event: NSEvent) { hovering = true }
    override func mouseExited(with event: NSEvent) { hovering = false }

    override func mouseDown(with event: NSEvent) {}

    override func mouseUp(with event: NSEvent) {
        guard isEnabled, bounds.contains(convert(event.locationInWindow, from: nil)) else { return }
        onActivate?()
    }

    // The panel is a non-key, non-activating window, so without this the first click is delivered
    // nowhere and the button is silently dead while its hover still works.
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
}

private final class IslandCardGearButton: NSView {

    var onActivate: (@MainActor () -> Void)?

    private static let glyphImage: NSImage? = {
        let config = NSImage.SymbolConfiguration(pointSize: islandSettingsGlyphPointSize, weight: islandSettingsGlyphWeight)
        guard let base = NSImage(systemSymbolName: islandSettingsSymbolName, accessibilityDescription: nil) else { return nil }
        return islandTinted(base.withSymbolConfiguration(config) ?? base, color: .white)
    }()

    static let width: CGFloat = {
        (glyphImage?.size.width ?? islandRowGlyphSize) + 2 * islandActionButtonHorizontalPadding
    }()

    private let fill = NSView()
    private let glyph = NSImageView()
    private var tracking: NSTrackingArea?
    private var hovering = false {
        didSet {
            guard hovering != oldValue else { return }
            applyHover()
        }
    }

    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        fill.wantsLayer = true
        fill.layer?.backgroundColor = NSColor.white.cgColor
        fill.layer?.cornerRadius = islandHoverWashRadius
        fill.alphaValue = islandActionButtonRestingFillAlpha
        addSubview(fill)

        glyph.image = Self.glyphImage
        glyph.imageScaling = .scaleNone
        glyph.alphaValue = islandActionButtonForegroundAlpha
        addSubview(glyph)

        setAccessibilityLabel(islandSettingsAccessibilityLabel)
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) is not used")
    }

    override var isFlipped: Bool { true }

    override func layout() {
        super.layout()
        fill.frame = bounds.insetBy(dx: islandHoverWashDX, dy: islandHoverWashDY)
        let size = Self.glyphImage?.size ?? .zero
        glyph.frame = NSRect(
            x: (bounds.width - size.width) / 2,
            y: (bounds.height - size.height) / 2,
            width: size.width,
            height: size.height
        )
    }

    private func applyHover() {
        NSAnimationContext.runAnimationGroup { ctx in
            ctx.duration = islandActionButtonHoverDuration
            ctx.timingFunction = CAMediaTimingFunction(controlPoints: 0.22, 1.0, 0.36, 1.0)
            fill.animator().alphaValue = hovering ? islandHoverWashAlpha : islandActionButtonRestingFillAlpha
            glyph.animator().alphaValue = hovering ? islandActionButtonHoverForegroundAlpha : islandActionButtonForegroundAlpha
        }
    }

    override func updateTrackingAreas() {
        super.updateTrackingAreas()
        if let tracking { removeTrackingArea(tracking) }
        let area = NSTrackingArea(
            rect: .zero,
            options: [.mouseEnteredAndExited, .activeAlways, .inVisibleRect],
            owner: self,
            userInfo: nil
        )
        addTrackingArea(area)
        tracking = area
    }

    override func mouseEntered(with event: NSEvent) { hovering = true }
    override func mouseExited(with event: NSEvent) { hovering = false }

    override func mouseDown(with event: NSEvent) {}

    override func mouseUp(with event: NSEvent) {
        guard bounds.contains(convert(event.locationInWindow, from: nil)) else { return }
        onActivate?()
    }

    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
}

// MARK: - Empty state

private final class IslandEmptyStateView: NSView {

    private let label = NSTextField(labelWithString: islandEmptyStateText)

    override var isFlipped: Bool { true }

    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        label.font = NSFont.systemFont(ofSize: islandCardBaseFontSize, weight: .medium)
        label.textColor = NSColor.white.withAlphaComponent(0.5)
        label.lineBreakMode = .byTruncatingTail
        label.usesSingleLineMode = true
        addSubview(label)
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) is not used")
    }

    override func layout() {
        super.layout()
        let size = label.intrinsicContentSize
        label.frame = NSRect(
            x: islandRowTextInset,
            y: (bounds.height - size.height) / 2,
            width: max(0, bounds.width - islandRowTextInset - islandRowTrailingInset),
            height: size.height
        )
    }
}

// MARK: - Summary row

private final class IslandSummaryView: NSView {
    var foldedCount: Int = 0 {
        didSet {
            guard foldedCount != oldValue else { return }
            label.stringValue = "+\(foldedCount) more"
            needsLayout = true
        }
    }

    private let label = NSTextField(labelWithString: "")

    override var isFlipped: Bool { true }

    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        label.font = NSFont.systemFont(ofSize: islandCardSecondaryFontSize, weight: .regular)
        label.textColor = NSColor.white.withAlphaComponent(0.5)
        label.lineBreakMode = .byTruncatingTail
        addSubview(label)
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) is not used")
    }

    override func layout() {
        super.layout()
        let size = label.intrinsicContentSize
        label.frame = NSRect(
            x: islandRowTextInset,
            y: (bounds.height - size.height) / 2,
            width: max(0, bounds.width - islandRowTextInset - islandRowTrailingInset),
            height: size.height
        )
    }
}

// MARK: - Alert mark

private final class IslandAlertMark: NSView {

    var alert: IslandRowAlert? {
        didSet {
            guard alert?.generation != oldValue?.generation else {
                if alert?.tint != oldValue?.tint { needsDisplay = true }
                return
            }
            needsDisplay = true
            if alert == nil {
                layer?.removeAnimation(forKey: islandAlertMarkPopKey)
            } else {
                play()
            }
        }
    }

    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        wantsLayer = true
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) is not used")
    }

    private func play() {
        guard !NSWorkspace.shared.accessibilityDisplayShouldReduceMotion else { return }
        let spring = islandSpring(response: 0.3, dampingFraction: 0.65)
        spring.keyPath = "transform.scale.y"
        spring.fromValue = islandAlertMarkPopScale
        spring.toValue = 1
        layer?.add(spring, forKey: islandAlertMarkPopKey)
    }

    override func draw(_ dirtyRect: NSRect) {
        guard let tint = alert?.tint, bounds.width > 0, bounds.height > 0 else { return }
        tint.setFill()
        NSBezierPath(
            roundedRect: bounds,
            xRadius: bounds.width / 2,
            yRadius: bounds.width / 2
        ).fill()
    }
}

struct IslandRowAlert: Equatable {
    let tint: NSColor
    let generation: Int
}

/// Height the mark springs up from, as a share of its own height.
private let islandAlertMarkPopScale: CGFloat = 0.35
private let islandAlertMarkPopKey = "islandAlertPop"

/// A `CASpringAnimation` stated the way the spring is actually described —
/// `response` in seconds and `dampingFraction` — and converted to the two numbers
/// macOS 13 can be given. `CASpringAnimation.response`/`dampingFraction` only exist
/// from macOS 14, while `stiffness`/`damping`/`mass` have been there since 10.11, and
/// this app builds for 13; so the response is turned into stiffness and the damping
/// fraction into damping for a unit mass, which is the textbook conversion. Kept in
/// one place so the spring's intent stays the number in the caller rather than the
/// two derived constants nobody can check by eye.
private func islandSpring(response: TimeInterval, dampingFraction: CGFloat) -> CASpringAnimation {
    let mass: CGFloat = 1
    let omega = 2 * CGFloat.pi / CGFloat(response)
    let spring = CASpringAnimation()
    spring.mass = mass
    spring.stiffness = mass * omega * omega
    spring.damping = 4 * CGFloat.pi * mass * dampingFraction / CGFloat(response)
    return spring
}

// MARK: - Symbol helpers

private func islandSymbolImage(symbol: String, color: NSColor, pointSize: CGFloat = islandRowGlyphPointSize) -> NSImage? {
    let config = NSImage.SymbolConfiguration(pointSize: pointSize, weight: islandRowGlyphWeight)
    guard let base = NSImage(systemSymbolName: symbol, accessibilityDescription: nil) else { return nil }
    let configured = base.withSymbolConfiguration(config) ?? base
    return islandTinted(configured, color: color)
}

private func islandTinted(_ image: NSImage, color: NSColor) -> NSImage {
    NSImage(size: image.size, flipped: false) { rect in
        image.draw(in: rect)
        NSGraphicsContext.current?.compositingOperation = .sourceAtop
        color.setFill()
        NSBezierPath(rect: rect).fill()
        return true
    }
}

// MARK: - Question block

private let islandQuestionTopGap: CGFloat = 8
private let islandQuestionNavHeight: CGFloat = 20
private let islandQuestionGap: CGFloat = 4

private func islandLineHeight(_ font: NSFont) -> CGFloat {
    ceil(font.ascender - font.descender + font.leading)
}

/// Height one line of `font` takes in a label **cell**. The base tier's cell adds nothing to the font's
/// own line box; the 11pt tier's adds a point (measured), so a frame measured from font metrics alone
/// would clip a two-line detail's last line.
private func islandLabelLineHeight(_ font: NSFont) -> CGFloat {
    let cell = NSTextFieldCell(textCell: "Ag")
    cell.font = font
    return ceil(cell.cellSize(forBounds: NSRect(x: 0, y: 0, width: 1000, height: 100)).height)
}

private func islandWrappedHeight(_ text: String, font: NSFont, width: CGFloat, maxLines: Int) -> CGFloat {
    guard !text.isEmpty else { return 0 }
    let measured = (text as NSString).boundingRect(
        with: NSSize(width: max(1, width), height: .greatestFiniteMagnitude),
        options: [.usesLineFragmentOrigin, .usesFontLeading],
        attributes: [.font: font]
    ).height
    let lines = min(maxLines, max(1, Int((measured / islandLineHeight(font)).rounded())))
    return islandLabelLineHeight(font) * CGFloat(lines)
}

private let islandQuestionTitleFont = NSFont.systemFont(ofSize: 15, weight: .semibold)
private let islandQuestionOptionLabelFont = NSFont.systemFont(ofSize: islandCardBaseFontSize, weight: .regular)
private let islandQuestionSecondaryFont = NSFont.systemFont(ofSize: islandCardSecondaryFontSize, weight: .regular)
private let islandQuestionQueueFont = NSFont.monospacedDigitSystemFont(ofSize: islandCardSecondaryFontSize, weight: .regular)
private let islandQuestionTitleLineHeight = islandLabelLineHeight(islandQuestionTitleFont)
private let islandQuestionOptionLabelLineHeight = islandLabelLineHeight(islandQuestionOptionLabelFont)
private let islandQuestionSecondaryLineHeight = islandLabelLineHeight(islandQuestionSecondaryFont)

private let islandQuestionOptionVerticalPadding: CGFloat = 8
private let islandQuestionOptionLabelGap: CGFloat = 3
private let islandQuestionOptionTextInset: CGFloat = 6
private let islandQuestionOptionsMaxHeight: CGFloat =
    4 * (islandQuestionOptionVerticalPadding * 2 + islandQuestionOptionLabelLineHeight
         + islandQuestionOptionLabelGap + 2 * islandQuestionSecondaryLineHeight)
private let islandQuestionEmptyLineHeight: CGFloat = 15
private let islandQuestionTextHeight: CGFloat =
    islandQuestionOptionVerticalPadding * 2 + islandQuestionOptionLabelLineHeight
private let islandQuestionStepButtonSize: CGFloat = 20
private let islandQuestionTextPlaceholder = "Type an answer…"

private final class IslandQuestionView: NSView, NSTextFieldDelegate {

    struct Content: Equatable {
        let formID: String
        let body: String
        let fieldIndex: Int
        let fieldCount: Int
        let queueIndex: Int
        let queueCount: Int
        let field: QuestionField?
        let answerable: Bool
        let steppable: Bool
        var showsStepper: Bool { fieldCount > 1 }
        let answers: [String: QuestionAnswer]
        let textEntry: Bool
        let text: String

        var answerRows: [QuestionOption] {
            let rows = field?.options ?? []
            return textEntry ? rows.filter { !$0.isOther } : rows
        }
    }

    static func height(for content: Content, width: CGFloat, maxHeight: CGFloat) -> CGFloat {
        let textWidth = headerTextWidth(content, width: width)
        let header = islandWrappedHeight(content.body, font: islandQuestionTitleFont, width: textWidth, maxLines: 3)
        guard content.answerable, content.field != nil else {
            return islandQuestionTopGap + header
                + islandQuestionGap + islandQuestionEmptyLineHeight
        }
        let chrome = islandQuestionTopGap + header + islandQuestionGap
            + (content.showsStepper ? islandQuestionNavHeight + islandQuestionGap : 0)
        let rows = content.answerRows
        let textRow = content.textEntry ? islandQuestionGap + islandQuestionTextHeight : 0
        let optionsBlock = rows.isEmpty ? 0
            : min(optionsHeight(rows, width: width),
                  islandQuestionOptionsMaxHeight,
                  max(0, maxHeight - chrome - textRow))
        return chrome + optionsBlock + textRow
    }

    private static func headerTextWidth(_ content: Content, width: CGFloat) -> CGFloat {
        guard content.queueCount > 1 else { return width }
        return max(0, width - queueWidth(content) - islandRowGlyphGap)
    }

    private static func queueWidth(_ content: Content) -> CGFloat {
        guard content.queueCount > 1 else { return 0 }
        let label = NSTextField(labelWithString: "\(content.queueIndex) of \(content.queueCount)")
        label.font = islandQuestionQueueFont
        return islandLabelWidth(for: label)
    }

    private static func optionsHeight(_ options: [QuestionOption], width: CGFloat) -> CGFloat {
        options.reduce(0) { $0 + optionHeight($1, width: width) }
    }

    var height: CGFloat { content.map { Self.height(for: $0, width: width, maxHeight: maxHeight) } ?? 0 }

    var onOption: (@MainActor (QuestionOption) -> Void)?
    var onText: (@MainActor (String) -> Void)?
    var onStep: (@MainActor (Int) -> Void)?
    var onCommitText: (@MainActor (String) -> Void)?
    var onCancelText: (@MainActor () -> Void)?

    var textEntry: NSView { textField }

    var isTextEntryVisible: Bool { !textField.isHidden }

    private var content: Content?
    private var width: CGFloat = 0
    private var maxHeight: CGFloat = .greatestFiniteMagnitude
    private var optionsKey: String?
    private let bodyLabel = NSTextField(labelWithString: "")
    private let unsupportedLabel = NSTextField(labelWithString: islandQuestionUnsupportedText)
    private let queueLabel = NSTextField(labelWithString: "")
    private let counterLabel = NSTextField(labelWithString: "")
    private let previousButton = IslandQuestionStepButton(symbol: "chevron.left")
    private let nextButton = IslandQuestionStepButton(symbol: "chevron.right")
    private let scroll = NSScrollView()
    private let optionsDocument = FlippedView()
    private let textField = NSTextField()
    private var optionViews: [IslandQuestionOptionView] = []

    override var isFlipped: Bool { true }

    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)

        bodyLabel.font = islandQuestionTitleFont
        bodyLabel.textColor = NSColor.white.withAlphaComponent(0.92)
        bodyLabel.lineBreakMode = .byTruncatingTail
        bodyLabel.usesSingleLineMode = false
        bodyLabel.maximumNumberOfLines = 3
        // `usesSingleLineMode` alone does not turn wrapping on: the cell's own `wraps` is what makes the
        // frame's height hold several lines and the last one end in an ellipsis.
        bodyLabel.cell?.wraps = true
        bodyLabel.cell?.isScrollable = false
        addSubview(bodyLabel)

        unsupportedLabel.font = islandQuestionSecondaryFont
        unsupportedLabel.textColor = NSColor.white.withAlphaComponent(0.5)
        unsupportedLabel.usesSingleLineMode = true
        unsupportedLabel.isHidden = true
        addSubview(unsupportedLabel)

        queueLabel.font = islandQuestionQueueFont
        queueLabel.textColor = NSColor.white.withAlphaComponent(0.5)
        queueLabel.alignment = .right
        queueLabel.usesSingleLineMode = true
        queueLabel.isHidden = true
        addSubview(queueLabel)

        counterLabel.font = islandQuestionQueueFont
        counterLabel.textColor = NSColor.white.withAlphaComponent(0.55)
        counterLabel.usesSingleLineMode = true
        counterLabel.isHidden = true
        addSubview(counterLabel)

        previousButton.isHidden = true
        nextButton.isHidden = true
        previousButton.onStep = { [weak self] in self?.onStep?(-1) }
        nextButton.onStep = { [weak self] in self?.onStep?(1) }
        addSubview(previousButton)
        addSubview(nextButton)

        textField.font = NSFont.systemFont(ofSize: islandCardBaseFontSize, weight: .regular)
        textField.textColor = .white
        textField.isBordered = false
        textField.isBezeled = false
        textField.drawsBackground = false
        textField.focusRingType = .none
        textField.usesSingleLineMode = true
        textField.isEditable = true
        textField.placeholderString = islandQuestionTextPlaceholder
        textField.delegate = self
        textField.isHidden = true
        addSubview(textField)

        scroll.drawsBackground = false
        scroll.hasVerticalScroller = true
        scroll.autohidesScrollers = true
        scroll.scrollerStyle = .overlay
        scroll.verticalScrollElasticity = .none
        scroll.horizontalScrollElasticity = .none
        scroll.borderType = .noBorder
        scroll.documentView = optionsDocument
        scroll.isHidden = true
        addSubview(scroll)
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) is not used")
    }

    /// Point the block at a form state, measured at `width` — the text column the card will lay it out
    /// in — and clamped to `maxHeight`, the room the card's budget leaves it. Returns whether the
    /// block's **height** changed, which is the one thing the card has to act on; a repaint inside the
    /// same height is the block's own.
    @discardableResult
    func configure(_ new: Content, width newWidth: CGFloat, maxHeight newMaxHeight: CGFloat) -> Bool {
        let heightChanged = content.map { Self.height(for: $0, width: width, maxHeight: maxHeight) }
            != Self.height(for: new, width: newWidth, maxHeight: newMaxHeight)
        guard content != new || newWidth != width || newMaxHeight != maxHeight else { return false }
        content = new
        width = newWidth
        maxHeight = newMaxHeight

        bodyLabel.stringValue = new.body
        queueLabel.isHidden = new.queueCount <= 1
        queueLabel.stringValue = "\(new.queueIndex) of \(new.queueCount)"
        unsupportedLabel.isHidden = new.answerable
        let field = new.answerable ? new.field : nil
        let showsNav = field != nil && new.showsStepper
        counterLabel.isHidden = !showsNav
        counterLabel.stringValue = "\(new.fieldIndex + 1) / \(max(new.fieldCount, 1))"
        previousButton.isHidden = !showsNav
        nextButton.isHidden = !showsNav
        previousButton.isEnabled = new.steppable && new.fieldIndex > 0
        nextButton.isEnabled = new.steppable && new.fieldIndex + 1 < new.fieldCount

        // `Other…` swaps the answer rows for the text field. The rows stay built and hidden: removing
        // them here would delete the very view whose click is on the stack. What to draw is the
        // panel's call (`Content.textEntry`) — a list field's unconfirmed draft is not in its answer.
        let textMode = new.textEntry
        scroll.isHidden = new.answerRows.isEmpty
        textField.isHidden = !textMode
        for (option, view) in zip(field?.options ?? [], optionViews) {
            view.isHidden = textMode && option.isOther
        }
        if textMode, textField.stringValue != new.text {
            textField.stringValue = new.text
        }
        rebuildOptionsIfNeeded(new)
        applySelections(new)
        needsLayout = true
        return heightChanged
    }

    private func optionsKey(for content: Content) -> String {
        let values = content.field?.options
            .map { "\($0.value)\u{1}\($0.label)\u{1}\($0.detail ?? "")" }
            .joined(separator: "\u{2}") ?? ""
        return "\(content.formID)\u{3}\(content.field?.key ?? "")\u{3}\(values)"
    }

    private func rebuildOptionsIfNeeded(_ content: Content) {
        let key = optionsKey(for: content)
        guard key != optionsKey else { return }
        optionsKey = key
        for view in optionViews { view.removeFromSuperview() }
        optionViews = []
        scroll.contentView.scroll(to: .zero)
        scroll.reflectScrolledClipView(scroll.contentView)
        guard let field = content.field, content.answerable else { return }
        for option in field.options {
            let view = IslandQuestionOptionView(frame: .zero)
            view.configure(option: option, selected: false)
            view.onSelect = { [weak self] in self?.onOption?(option) }
            optionsDocument.addSubview(view)
            optionViews.append(view)
        }
    }

    private func applySelections(_ content: Content) {
        guard let field = content.field, content.answerable else { return }
        let answer = content.answers[field.key]
        for (option, view) in zip(field.options, optionViews) {
            view.configure(option: option, selected: field.isSelected(option, answer: answer))
        }
    }

    func controlTextDidChange(_ obj: Notification) {
        onText?(textField.stringValue)
    }

    func control(_ control: NSControl, textView: NSTextView, doCommandBy commandSelector: Selector) -> Bool {
        if commandSelector == #selector(NSResponder.cancelOperation(_:)) {
            onCancelText?()
            return true
        }
        guard commandSelector == #selector(NSResponder.insertNewline(_:)) else { return false }
        onCommitText?(textField.stringValue)
        onStep?(1)
        return true
    }

    override func layout() {
        super.layout()
        var y = islandQuestionTopGap
        let fullWidth = max(0, bounds.width)
        let content = self.content

        let headerWidth = content.map { Self.headerTextWidth($0, width: fullWidth) } ?? fullWidth
        if let content {
            let bodyHeight = islandWrappedHeight(content.body, font: islandQuestionTitleFont,
                                                 width: headerWidth, maxLines: 3)
            bodyLabel.frame = NSRect(x: 0, y: y, width: headerWidth, height: bodyHeight)
            y += bodyHeight
        }
        if let content, content.queueCount > 1 {
            let queueWidth = Self.queueWidth(content)
            let queueHeight = queueLabel.intrinsicContentSize.height
            queueLabel.frame = NSRect(x: max(0, fullWidth - queueWidth),
                                      y: islandQuestionTopGap + (islandQuestionTitleLineHeight - queueHeight) / 2,
                                      width: queueWidth, height: queueHeight)
        }
        y += islandQuestionGap

        guard let content, content.answerable, let field = content.field else {
            let size = unsupportedLabel.intrinsicContentSize
            unsupportedLabel.frame = NSRect(x: 0, y: y + (islandQuestionEmptyLineHeight - size.height) / 2,
                                            width: fullWidth, height: size.height)
            return
        }

        if content.showsStepper {
            let navY = y
            previousButton.frame = NSRect(x: 0, y: navY + (islandQuestionNavHeight - islandQuestionStepButtonSize) / 2,
                                          width: islandQuestionStepButtonSize, height: islandQuestionStepButtonSize)
            let counterWidth = islandLabelWidth(for: counterLabel)
            let counterSize = counterLabel.intrinsicContentSize
            counterLabel.frame = NSRect(x: islandQuestionStepButtonSize + islandQuestionGap,
                                        y: navY + (islandQuestionNavHeight - counterSize.height) / 2,
                                        width: counterWidth, height: counterSize.height)
            nextButton.frame = NSRect(x: counterLabel.frame.maxX + islandQuestionGap,
                                      y: previousButton.frame.minY,
                                      width: islandQuestionStepButtonSize, height: islandQuestionStepButtonSize)
            y += islandQuestionNavHeight + islandQuestionGap
        }

        let rows = content.answerRows
        let textRow = content.textEntry ? islandQuestionGap + islandQuestionTextHeight : 0
        let rowsHeight = Self.optionsHeight(rows, width: fullWidth)
        let visibleOptionsHeight = min(rowsHeight, islandQuestionOptionsMaxHeight,
                                       max(0, maxHeight - y - textRow))
        scroll.frame = NSRect(x: 0, y: y, width: fullWidth, height: visibleOptionsHeight)
        optionsDocument.frame = NSRect(x: 0, y: 0, width: fullWidth, height: rowsHeight)
        textField.frame = NSRect(x: IslandQuestionOptionView.textLeftInset,
                                 y: y + visibleOptionsHeight + (content.textEntry ? islandQuestionGap : 0),
                                 width: max(0, fullWidth - IslandQuestionOptionView.textLeftInset * 2),
                                 height: islandQuestionTextHeight)
        var optionY: CGFloat = 0
        for (option, view) in zip(field.options, optionViews) where !view.isHidden {
            let h = Self.optionHeight(option, width: fullWidth)
            view.frame = NSRect(x: 0, y: optionY, width: fullWidth, height: h)
            optionY += h
        }
    }

    private static func optionHeight(_ option: QuestionOption, width: CGFloat) -> CGFloat {
        let textWidth = max(0, width - IslandQuestionOptionView.textColumnInset)
        let detail = option.detail.map {
            islandWrappedHeight($0, font: islandQuestionSecondaryFont, width: textWidth, maxLines: 2)
        } ?? 0
        return islandQuestionOptionVerticalPadding * 2 + islandQuestionOptionLabelLineHeight
            + (detail > 0 ? islandQuestionOptionLabelGap : 0) + detail
    }
}

private final class FlippedView: NSView {
    override var isFlipped: Bool { true }
}

private final class IslandQuestionOptionView: NSView {
    var onSelect: (@MainActor () -> Void)?

    private static let markImage = islandSymbolImage(
        symbol: "checkmark", color: NSColor.white.withAlphaComponent(0.9), pointSize: 10
    )
    static let markColumnWidth: CGFloat = (markImage?.size.width ?? 0) + islandRowGlyphGap
    static let textColumnInset: CGFloat = markColumnWidth + markTrailingInset + islandQuestionOptionTextInset
    static let textLeftInset: CGFloat = islandQuestionOptionTextInset
    static let markTrailingInset: CGFloat = 14

    private let label = NSTextField(labelWithString: "")
    private let detail = NSTextField(labelWithString: "")
    private let mark = NSImageView()
    private var tracking: NSTrackingArea?
    private var hovering = false {
        didSet { if hovering != oldValue { needsDisplay = true } }
    }

    override var isFlipped: Bool { true }

    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        label.font = islandQuestionOptionLabelFont
        label.textColor = NSColor.white.withAlphaComponent(0.7)
        label.lineBreakMode = .byTruncatingTail
        label.usesSingleLineMode = true
        addSubview(label)

        detail.font = islandQuestionSecondaryFont
        detail.textColor = NSColor.white.withAlphaComponent(0.5)
        detail.lineBreakMode = .byTruncatingTail
        detail.usesSingleLineMode = false
        detail.maximumNumberOfLines = 2
        detail.cell?.wraps = true
        detail.cell?.isScrollable = false
        detail.isHidden = true
        addSubview(detail)

        mark.image = Self.markImage
        mark.imageScaling = .scaleNone
        mark.isHidden = true
        addSubview(mark)
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) is not used")
    }

    func configure(option: QuestionOption, selected: Bool) {
        label.stringValue = option.label
        label.textColor = NSColor.white.withAlphaComponent(selected ? 1 : 0.7)
        detail.stringValue = option.detail ?? ""
        detail.isHidden = option.detail == nil
        mark.isHidden = !selected
        toolTip = option.isOther ? "Type an answer instead of picking one" : nil
        needsLayout = true
    }

    override func layout() {
        super.layout()
        let textX = islandQuestionOptionTextInset
        let textWidth = max(0, bounds.width - Self.textColumnInset)
        let labelHeight = islandQuestionOptionLabelLineHeight
        if detail.isHidden {
            label.frame = NSRect(x: textX, y: (bounds.height - labelHeight) / 2,
                                 width: textWidth, height: labelHeight)
        } else {
            let detailHeight = islandWrappedHeight(detail.stringValue, font: islandQuestionSecondaryFont,
                                                   width: textWidth, maxLines: 2)
            label.frame = NSRect(x: textX, y: islandQuestionOptionVerticalPadding,
                                 width: textWidth, height: labelHeight)
            detail.frame = NSRect(x: textX,
                                  y: islandQuestionOptionVerticalPadding + labelHeight
                                      + islandQuestionOptionLabelGap,
                                  width: textWidth, height: detailHeight)
        }
        let markSize = mark.image?.size ?? .zero
        mark.frame = NSRect(x: bounds.width - markSize.width - Self.markTrailingInset,
                            y: (bounds.height - markSize.height) / 2,
                            width: markSize.width, height: markSize.height)
    }

    override func updateTrackingAreas() {
        super.updateTrackingAreas()
        if let tracking { removeTrackingArea(tracking) }
        let area = NSTrackingArea(rect: .zero, options: [.mouseEnteredAndExited, .activeAlways, .inVisibleRect],
                                  owner: self, userInfo: nil)
        addTrackingArea(area)
        tracking = area
    }

    override func mouseEntered(with event: NSEvent) { hovering = true }
    override func mouseExited(with event: NSEvent) { hovering = false }

    override func mouseDown(with event: NSEvent) { onSelect?() }

    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }

    override func resetCursorRects() {
        addCursorRect(bounds, cursor: .pointingHand)
    }

    override func draw(_ dirtyRect: NSRect) {
        guard hovering else { return }
        let path = NSBezierPath(
            roundedRect: bounds.insetBy(dx: islandHoverWashDX, dy: islandHoverWashDY),
            xRadius: islandHoverWashRadius,
            yRadius: islandHoverWashRadius
        )
        NSColor.white.withAlphaComponent(islandHoverWashAlpha).setFill()
        path.fill()
    }
}

private final class IslandQuestionStepButton: NSView {
    var onStep: (@MainActor () -> Void)?

    private let glyph = NSImageView()

    override var isFlipped: Bool { true }

    init(symbol: String) {
        super.init(frame: .zero)
        glyph.image = islandSymbolImage(symbol: symbol, color: NSColor.white.withAlphaComponent(0.55), pointSize: 10)
        glyph.imageScaling = .scaleNone
        addSubview(glyph)
        alphaValue = islandCardDisabledAlpha
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) is not used")
    }

    var isEnabled = false {
        didSet { alphaValue = isEnabled ? 1 : islandCardDisabledAlpha }
    }

    override func layout() {
        super.layout()
        let size = glyph.image?.size ?? .zero
        glyph.frame = NSRect(x: (bounds.width - size.width) / 2, y: (bounds.height - size.height) / 2,
                             width: size.width, height: size.height)
    }

    override func mouseDown(with event: NSEvent) {
        guard isEnabled else { return }
        onStep?()
    }

    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
}

// MARK: - Host

@MainActor
final class IslandHost {

    var onSelectSession: (@MainActor (Int32?) -> Void)?

    var onSettingsRequested: (@MainActor () -> Void)?

    var onReplyQuestion: (@MainActor (PendingQuestion, [String: QuestionAnswer]) -> Void)?

    private var questionState = IslandQuestionState()
    private var questionPayloads: [String: String] = [:]

    init() {
        rebuild(for: NSScreen.screens)
        observer = NotificationCenter.default.addObserver(
            forName: NSApplication.didChangeScreenParametersNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            guard let host = self else { return }
            Task { @MainActor in host.screensDidChange() }
        }
    }

    deinit {
        if let observer { NotificationCenter.default.removeObserver(observer) }
    }

    func update(rows: [IslandRow], enabled: Bool, serviceCPU: Double?, cpuUnit: CPUUnit) {
        lastRows = rows
        lastEnabled = enabled
        lastServiceCPU = serviceCPU
        lastCPUUnit = cpuUnit
        pruneQuestionState(rows: rows)
        for panel in panels {
            panel.update(rows: rows, enabled: enabled, serviceCPU: serviceCPU, cpuUnit: cpuUnit,
                         questionState: questionState)
        }
    }

    private func pruneQuestionState(rows: [IslandRow]) {
        var live: [String: String] = [:]
        for row in rows {
            for question in row.questions { live[question.id] = question.payload }
        }
        let previous = questionPayloads
        questionPayloads = live
        for formID in Set(questionState.answers.keys).union(questionState.drafts.keys) {
            guard previous[formID] != live[formID] else { continue }
            questionState.answers[formID] = nil
            questionState.drafts[formID] = nil
        }
        questionState.submitting = questionState.submitting.filter {
            previous[$0] == live[$0] && live[$0] != nil
        }
        questionState.hidden = questionState.hidden.filter {
            previous[$0] == live[$0] && live[$0] != nil
        }
        for row in rows {
            for question in row.questions where questionState.answers[question.id] == nil {
                let seeded = question.defaultAnswers
                guard !seeded.isEmpty else { continue }
                questionState.answers[question.id] = seeded
            }
        }
    }

    private func answer(formID: String, fieldKey: String, answer: QuestionAnswer) {
        questionState.answers[formID, default: [:]][fieldKey] = answer
        pushQuestionState()
    }

    private func draft(formID: String, fieldKey: String, text: String) {
        questionState.drafts[formID, default: [:]][fieldKey] = text
        pushQuestionState()
    }

    private func commitDraft(formID: String, fieldKey: String, text: String) {
        let typed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        var values: [String] = []
        if case .list(let picked)? = questionState.answers[formID]?[fieldKey] { values = picked }
        if !typed.isEmpty, !values.contains(typed) { values.append(typed) }
        questionState.answers[formID, default: [:]][fieldKey] = .list(values)
        questionState.drafts[formID]?[fieldKey] = nil
        if questionState.drafts[formID]?.isEmpty == true { questionState.drafts[formID] = nil }
        pushQuestionState()
    }

    private func submitQuestion(_ question: PendingQuestion, answers: [String: QuestionAnswer]) {
        guard !questionState.submitting.contains(question.id) else { return }
        questionState.submitting.insert(question.id)
        pushQuestionState()
        onReplyQuestion?(question, answers)
    }

    private func hideQuestion(_ formID: String) {
        questionState.hidden.insert(formID)
        collapse()
        pushQuestionState()
    }

    private func foldQuestion(_ formID: String) {
        for panel in panels { panel.foldQuestion(formID) }
    }

    func rearmQuestionDeadline() {
        for panel in panels { panel.rearmQuestionDeadline() }
    }

    private func pushQuestionState() {
        for panel in panels { panel.applyQuestionState(questionState) }
    }

    private func clearQuestionText(formID: String, fieldKey: String, dropsAnswer: Bool) {
        if dropsAnswer { questionState.answers[formID]?[fieldKey] = nil }
        questionState.drafts[formID]?[fieldKey] = nil
        pushQuestionState()
    }

    func collapse() {
        for panel in panels { panel.collapse() }
    }

    private func rowActivated(pid: Int32?) {
        if !panels.contains(where: { $0.hasQuestionCardUp }) {
            collapse()
        }
        onSelectSession?(pid)
    }

    private func hideRequested() {
        collapse()
    }

    private func hopAnswered() {
        for panel in panels { panel.silenceHop() }
    }

    func alert(sessionID: String, kind: IslandAlertKind, pid: Int32?, seconds: TimeInterval) {
        for panel in panels {
            panel.alert(sessionID: sessionID, kind: kind, pid: pid, seconds: seconds)
        }
    }

    func dismissAlert(sessionID: String) {
        for panel in panels { panel.retractAlert(sessionID: sessionID) }
    }

    /// The alert's session terminal was already showing it when the alert fired, or came to the
    /// front while the alert was up: every screen's hold is cut short
    /// (`IslandPanel.shortenAlert(to:)`), on the same fan-out as the alert itself — the reminder is
    /// shown on every screen, so the user having seen it on one is the whole of the reason to let
    /// it go early. A panel with no armed alert ignores the request.
    func shortenAlert(to seconds: TimeInterval) {
        for panel in panels { panel.shortenAlert(to: seconds) }
    }

    /// Whether any screen's panel is holding the alert for `sessionID`. The cut is scoped to its
    /// announcement, so a late answer after the alert ended or another armed cuts nothing.
    func isAlertArmed(sessionID: String) -> Bool {
        panels.contains { $0.armedAlertSessionID == sessionID }
    }

    var isExpanded: Bool { panels.contains { $0.isExpanded } }

    private var panels: [IslandPanel] = []
    private var lastRows: [IslandRow] = []
    private var lastEnabled = false
    private var lastServiceCPU: Double?
    private var lastCPUUnit: CPUUnit = .stored
    private var observer: NSObjectProtocol?

    private func screensDidChange() {
        let screens = NSScreen.screens
        let sameDisplays = screens.count == panels.count
            && zip(screens, panels).allSatisfy { pair in pair.0 === pair.1.screen }
        guard !sameDisplays else { return }
        rebuild(for: screens)
    }

    private func rebuild(for screens: [NSScreen]) {
        for panel in panels { panel.retire() }
        panels = screens.map { screen in
            let panel = IslandPanel(screen: screen)
            panel.onRowActivated = { [weak self] pid in self?.rowActivated(pid: pid) }
            panel.onHideRequested = { [weak self] in self?.hideRequested() }
            panel.onSettingsRequested = { [weak self] in self?.onSettingsRequested?() }
            panel.onQuestionAnswer = { [weak self] formID, fieldKey, answer in
                self?.answer(formID: formID, fieldKey: fieldKey, answer: answer)
            }
            panel.onSubmitQuestion = { [weak self] question, answers in
                self?.submitQuestion(question, answers: answers)
            }
            panel.onQuestionDraft = { [weak self] formID, fieldKey, text in
                self?.draft(formID: formID, fieldKey: fieldKey, text: text)
            }
            panel.onQuestionCommit = { [weak self] formID, fieldKey, text in
                self?.commitDraft(formID: formID, fieldKey: fieldKey, text: text)
            }
            panel.onQuestionClear = { [weak self] formID, fieldKey, dropsAnswer in
                self?.clearQuestionText(formID: formID, fieldKey: fieldKey, dropsAnswer: dropsAnswer)
            }
            panel.onQuestionHidden = { [weak self] formID in
                self?.hideQuestion(formID)
            }
            panel.onQuestionFoldReached = { [weak self] formID in
                self?.foldQuestion(formID)
            }
            panel.onHopAnswered = { [weak self] in self?.hopAnswered() }
            return panel
        }
        for panel in panels {
            panel.update(rows: lastRows, enabled: lastEnabled, serviceCPU: lastServiceCPU,
                         cpuUnit: lastCPUUnit, questionState: questionState)
        }
    }
}
