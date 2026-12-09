import AppKit
import AVFoundation
import UserNotifications

// <menubar-title-shape>
// The sentinel comments around this block are load-bearing: an out-of-tree
// harness extracts the bytes between them and compiles this AppKit-free piece
// standalone, so the title decision can be asserted without a status item.
// Anything added inside must stay free of AppKit.
/// Which shape the menubar status item takes. Decided purely from the session
/// count and the two toggles, so the choice can be driven outside AppKit.
/// `appName` is the plain "ocbar" label used when project names are off but the
/// island is on and therefore already carrying the per-status detail.
enum MenubarTitleShape: Equatable {
    case empty
    case appName
    case aggregate
    case named
    case folded
}

func menubarTitleShape(sessionCount: Int, projectsShown: Int, islandEnabled: Bool) -> MenubarTitleShape {
    if sessionCount == 0 { return .empty }
    if projectsShown == 0 { return islandEnabled ? .appName : .aggregate }
    return sessionCount <= projectsShown ? .named : .folded
}

func aggregateSummary(statuses: [String]) -> String {
    var parts: [String] = []
    for status in ["error", "busy", "waiting", "idle"] {
        let count = statuses.filter { $0 == status }.count
        guard count > 0 else { continue }
        parts.append("\(count) \(status)")
    }
    return parts.joined(separator: ", ")
}
// </menubar-title-shape>

class AppDelegate: NSObject, NSApplicationDelegate, NSMenuDelegate, AVAudioPlayerDelegate {
    private var statusItem: NSStatusItem!
    private var monitor: SessionMonitor!
    private let titleMarkPointSize: CGFloat = 11
    private let menuMarkPointSize: CGFloat = 13
    private var menu: NSMenu!
    private var lastSessions: [SessionInfo]? = nil
    private var currentState = AppState()

    private var bubble: StatusBubble!
    private var island: IslandHost!
    private var runningMarkTimer: Timer?
    private var runningMarkAngle: CGFloat = IslandRing.restingAngle
    private var reduceMotionObserver: NSObjectProtocol?
    /// Fires on every app activation, so an armed alert notices the user bringing its terminal
    /// forward (`terminalActivated(_:)`).
    private var activationObserver: NSObjectProtocol?
    /// The app that hosts the currently armed alert's session terminal — resolved at arm time,
    /// because it takes a process walk — and the client it was resolved for. An activation of
    /// that app re-runs the full check (the event establishes frontmost, tmux is asked again), so
    /// the client pid is kept beside it. Cleared on every arm so one alert's host can never
    /// shorten the next.
    private var alertHostAppPID: pid_t?
    private var alertClientPID: Int32?
    /// The announcement the remembered host belongs to: the session id and the bubble's title, so
    /// a cut reaches only the card and marker that are still showing *this* alert.
    private var alertSessionID: String?
    private var alertTitle: String?
    /// The pane the announcement's client runs in, as the monitor last saw it: the reveal watcher's
    /// target, and nil for a binding that predates the pane fields.
    private var alertPane: SessionMonitor.TmuxPaneRef?
    /// The 1s look for the tmux window/pane switch that an app activation cannot see, and the
    /// in-flight guard that keeps a slow tmux query from stacking up behind the tick.
    private var revealTimer: Timer?
    private var revealMisses = 0
    private var revealCheckInFlight = false
    /// Bumped on every arm, dismissal and switch-off. A resolution that finishes after any of
    /// those is stale and applies to nothing, so a late answer cannot cut a hold it is not about.
    private var alertFoldGeneration = 0
    private var busyMenuItems: [NSMenuItem] = []
    private var busyTitleAttachments: [NSTextAttachment] = []
    private var currentButtonTitle: NSAttributedString?
    private let projectsShownKey = "ocbar.projectsShown"
    private let showSessionTimeKey = "ocbar.showSessionTime"
    private let showSessionTitlesKey = "ocbar.showSessionTitles"
    private let defaultProjectsShown = 4
    private let bubblePositionsKey = "ocbar.bubblePositions"
    private let bubbleSecondsKey = "ocbar.bubbleSeconds"
    private let bubbleColorKey = "ocbar.bubbleColor"
    private let bubbleEnabledKey = "ocbar.bubble"
    private let alertSoundKey = "ocbar.alertSound"
    private let islandEnabledKey = "ocbar.island"
    /// Opt-in: cut an alert's holds short when the terminal hosting the session is showing it.
    /// Off by default — the check can only claim "the app is in front and tmux shows this pane",
    /// never which *tab* across different tmux sessions is in front (see
    /// `SessionMonitor.terminalHost(forClient:pane:)`).
    private let alertFocusedFoldKey = "ocbar.alertFocusedFold"
    private let questionsKey = "ocbar.questions"
    private let defaultBubbleSeconds = 10
    /// How long an alert the user has plausibly already seen stays up. Not the bubble's duration:
    /// the point of shortening is that the transition happened in front of them, so the card only
    /// has to be caught out of the corner of an eye.
    private let alertFocusedSeconds: TimeInterval = 2
    private let contextUsageKey = "ocbar.contextUsage"
    private let contextUsageDisplayKey = "ocbar.contextUsageDisplay"
    private let contextUsageWarnKey = "ocbar.contextUsageWarn"
    private let contextUsageCriticalKey = "ocbar.contextUsageCritical"
    private let promptCacheKey = "ocbar.promptCache"
    private let serviceCPUKey = "ocbar.serviceCPU"
    private let defaultContextUsageWarn = 200_000
    private let defaultContextUsageCritical = 300_000
    private static let contextBandOptions = stride(from: 200_000, through: 900_000, by: 100_000).map { $0 }

    private static let sessionMenuImageWidth: CGFloat = {
        let cfg = NSImage.SymbolConfiguration(pointSize: 13, weight: .regular)
        let symbols = ["questionmark.circle.fill",
                       "checkmark.circle.fill", "exclamationmark.triangle.fill"]
        let widths = symbols.compactMap { symbol -> CGFloat? in
            guard let img = NSImage(systemSymbolName: symbol, accessibilityDescription: nil) else { return nil }
            return (img.withSymbolConfiguration(cfg) ?? img).size.width
        }
        return widths.max() ?? 16
    }()
    private static let sessionMenuImageHeight: CGFloat = 16
    private static let contextDetailExtraInset: CGFloat = 0

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.accessory)
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        menu = NSMenu()
        menu.autoenablesItems = false
        menu.delegate = self
        statusItem.menu = menu

        monitor = SessionMonitor { [weak self] state in
            self?.render(state)
        }
        bubble = StatusBubble()
        island = IslandHost()
        island.onSelectSession = { [weak self] pid in
            self?.monitor.focusSession(pid: pid)
        }
        island.onSettingsRequested = { [weak self] in self?.showMenuFromIsland() }
        island.onReplyQuestion = { [weak self] question, answers in
            self?.monitor.reply(to: question, answers: answers)
        }
        monitor.onTransition = { [weak self] status, reminder, pid, title in
            self?.showBubble(status: status, reminder: reminder, pid: pid, title: title)
        }
        monitor.onDismiss = { [weak self] reminder in
            self?.dismissReminders(reminder)
        }

        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound]) { _, _ in }
        reduceMotionObserver = NSWorkspace.shared.notificationCenter.addObserver(
            forName: NSWorkspace.accessibilityDisplayOptionsDidChangeNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            self?.updateRunningMark()
        }
        // An armed alert's hold can be cut short by an app activation: the user bringing the
        // terminal forward is that event, so it needs no poll — see `terminalActivated(_:)`.
        activationObserver = NSWorkspace.shared.notificationCenter.addObserver(
            forName: NSWorkspace.didActivateApplicationNotification,
            object: nil,
            queue: .main
        ) { [weak self] note in
            self?.terminalActivated(note)
        }
        monitor.start()
        render(AppState())
    }

    private func render(_ state: AppState, forceMenuRefresh: Bool = false) {
        currentState = state
        statusItem.isVisible = !islandEnabled
        updateRunningMark()
        updateButton(for: state)
        let islandSnapshot = islandRows(for: state.sessions)
        let islandIsEnabled = islandEnabled
        let islandCPU = serviceProcessorCPUEnabled ? state.serviceCPU : nil
        let islandCPUUnit = serviceProcessorCPUUnit
        Task { @MainActor [island] in
            island?.update(rows: islandSnapshot, enabled: islandIsEnabled,
                           serviceCPU: islandCPU, cpuUnit: islandCPUUnit)
        }

        let sessions = state.sessions
        guard forceMenuRefresh || sessions != lastSessions else { return }
        lastSessions = sessions

        menu.removeAllItems()
        busyMenuItems.removeAll()
        if sessions.isEmpty {
            menu.addItem(menuLabel("No OpenCode sessions"))
        } else {
            let nowMS = Date().timeIntervalSince1970 * 1000
            let names = disambiguatedNames(for: sessions)
            for s in sessions {
                let item = sessionItem(name: names[s.id] ?? sessionName(for: s), status: s.status, pid: s.clientPID,
                                       duration: showSessionTime ? formatDurationLabel(sinceMS: s.createdAt, nowMS: nowMS) : "")
                if s.status == .busy { busyMenuItems.append(item) }
                menu.addItem(item)
                if contextUsageEnabled {
                    menu.addItem(contextDetailItem(for: s))
                }
            }
        }
        menu.addItem(.separator())
        menu.addItem(projectsShownMenu())
        menu.addItem(showBubbleMenu())
        menu.addItem(bubblePositionMenu())
        menu.addItem(bubbleSecondsMenu())
        menu.addItem(bubbleColorMenu())
        menu.addItem(alertSoundMenu())
        menu.addItem(islandMenu())
        menu.addItem(islandHoverDelayMenu())
        menu.addItem(alertFocusedFoldMenu())
        menu.addItem(questionsMenu())
        menu.addItem(showSessionTimeMenu())
        menu.addItem(showSessionTitlesMenu())
        menu.addItem(contextUsageMenu())
        menu.addItem(serviceCPUMenu())
        menu.addItem(.separator())
        menu.addItem(NSMenuItem(title: "Quit ocbar", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q"))
    }

    private func updateButton(for state: AppState) {
        guard statusItem.isVisible else { return }
        guard let button = statusItem.button else { return }

        let cfg = NSImage.SymbolConfiguration(pointSize: titleMarkPointSize, weight: .medium)
        let attrs: [NSAttributedString.Key: Any] = [
            .foregroundColor: NSColor.labelColor,
            .font: NSFont.menuBarFont(ofSize: 13)
        ]

        let total = state.sessions.count
        let shape = menubarTitleShape(sessionCount: total, projectsShown: projectsShown, islandEnabled: islandEnabled)
        var accessibility: String

        switch shape {
        case .empty:
            button.image = nil
            if let base = NSImage(systemSymbolName: "circle.fill", accessibilityDescription: "No OpenCode sessions") {
                button.image = tint(base.withSymbolConfiguration(cfg) ?? base, color: .secondaryLabelColor)
            }
            button.imagePosition = .imageOnly
            busyTitleAttachments = []
            currentButtonTitle = nil
            button.attributedTitle = NSAttributedString(string: "", attributes: attrs)
            accessibility = "No OpenCode sessions"
        case .appName:
            button.image = nil
            let title = NSAttributedString(string: "ocbar", attributes: attrs)
            busyTitleAttachments = []
            currentButtonTitle = title
            button.attributedTitle = title
            accessibility = aggregateSummary(statuses: state.sessions.map { $0.status.rawValue })
        case .aggregate:
            button.image = nil
            let built = aggregateTitle(for: state.sessions, attributes: attrs)
            busyTitleAttachments = built.busyAttachments
            currentButtonTitle = built.title
            button.attributedTitle = built.title
            accessibility = built.summary
        case .named:
            button.image = nil
            let built = sessionTitle(for: state.sessions, attributes: attrs)
            busyTitleAttachments = built.busyAttachments
            currentButtonTitle = built.title
            button.attributedTitle = built.title
            accessibility = spokenNames(for: state.sessions)
        case .folded:
            button.image = nil
            let built = foldedTitle(for: state.sessions, attributes: attrs)
            busyTitleAttachments = built.busyAttachments
            currentButtonTitle = built.title
            button.attributedTitle = built.title
            accessibility = spokenNames(for: state.sessions)
        }
        button.setAccessibilityLabel(accessibility)
    }

    private func updateRunningMark() {
        let busy = currentState.sessions.contains { $0.status == .busy }
        let turning = busy && !NSWorkspace.shared.accessibilityDisplayShouldReduceMotion
        if turning {
            guard runningMarkTimer == nil else { return }
            let timer = Timer(timeInterval: IslandRing.tickInterval, repeats: true) { [weak self] _ in
                self?.tickRunningMark()
            }
            RunLoop.main.add(timer, forMode: .common)
            runningMarkTimer = timer
            return
        }
        runningMarkTimer?.invalidate()
        runningMarkTimer = nil
        runningMarkAngle = IslandRing.restingAngle
        if busy { refreshBusyMarks() }
    }

    private func refreshBusyMarks() {
        if !busyTitleAttachments.isEmpty, let title = currentButtonTitle {
            let img = IslandRing.image(pointSize: titleMarkPointSize, angle: runningMarkAngle)
            for attachment in busyTitleAttachments {
                attachment.image = img
            }
            statusItem.button?.attributedTitle = title
        }
        for item in busyMenuItems {
            item.image = IslandRing.image(pointSize: menuMarkPointSize, angle: runningMarkAngle)
        }
    }

    private func tickRunningMark() {
        runningMarkAngle = IslandRing.angle(at: Date())
        refreshBusyMarks()
    }

    private var projectsShown: Int {
        guard let stored = UserDefaults.standard.object(forKey: projectsShownKey) as? Int,
              (0...10).contains(stored) else {
            return defaultProjectsShown
        }
        return stored
    }

    private var showSessionTime: Bool {
        guard let stored = UserDefaults.standard.object(forKey: showSessionTimeKey) as? Bool else { return true }
        return stored
    }

    private func showSessionTimeMenu() -> NSMenuItem {
        let item = NSMenuItem(title: "Show session time", action: #selector(showSessionTimeToggled(_:)), keyEquivalent: "")
        item.target = self
        item.state = showSessionTime ? .on : .off
        return item
    }

    @objc private func showSessionTimeToggled(_ sender: NSMenuItem) {
        UserDefaults.standard.set(!showSessionTime, forKey: showSessionTimeKey)
        render(currentState, forceMenuRefresh: true)
    }

    private var showSessionTitles: Bool {
        guard let stored = UserDefaults.standard.object(forKey: showSessionTitlesKey) as? Bool else { return true }
        return stored
    }

    private func showSessionTitlesMenu() -> NSMenuItem {
        let item = NSMenuItem(title: "Show session titles", action: #selector(showSessionTitlesToggled(_:)), keyEquivalent: "")
        item.target = self
        item.state = showSessionTitles ? .on : .off
        return item
    }

    @objc private func showSessionTitlesToggled(_ sender: NSMenuItem) {
        UserDefaults.standard.set(!showSessionTitles, forKey: showSessionTitlesKey)
        render(currentState, forceMenuRefresh: true)
    }

    // MARK: - Context usage

    private var contextUsageEnabled: Bool {
        guard let stored = UserDefaults.standard.object(forKey: contextUsageKey) as? Bool else { return false }
        return stored
    }

    private var contextUsageDisplay: ContextDisplayMode {
        guard let raw = UserDefaults.standard.string(forKey: contextUsageDisplayKey),
              let display = ContextDisplayMode(rawValue: raw) else { return .both }
        return display
    }

    private var contextUsageWarn: Int {
        guard let stored = UserDefaults.standard.object(forKey: contextUsageWarnKey) as? Int,
              Self.contextBandOptions.contains(stored) else { return defaultContextUsageWarn }
        return stored
    }

    private var contextUsageCritical: Int {
        guard let stored = UserDefaults.standard.object(forKey: contextUsageCriticalKey) as? Int,
              Self.contextBandOptions.contains(stored) else { return defaultContextUsageCritical }
        return stored
    }

    private var promptCacheEnabled: Bool {
        guard let stored = UserDefaults.standard.object(forKey: promptCacheKey) as? Bool else { return true }
        return stored
    }

    private func contextUsageMenu() -> NSMenuItem {
        let submenu = NSMenu()
        submenu.autoenablesItems = false

        let toggle = NSMenuItem(title: "Show context usage", action: #selector(contextUsageToggled(_:)), keyEquivalent: "")
        toggle.target = self
        toggle.state = contextUsageEnabled ? .on : .off
        submenu.addItem(toggle)

        let cacheToggle = NSMenuItem(title: "Show prompt cache", action: #selector(promptCacheToggled(_:)), keyEquivalent: "")
        cacheToggle.target = self
        cacheToggle.state = promptCacheEnabled ? .on : .off
        submenu.addItem(cacheToggle)
        submenu.addItem(.separator())

        for (index, display) in ContextDisplayMode.allCases.enumerated() {
            let item = NSMenuItem(title: display.displayName, action: #selector(contextUsageDisplaySelected(_:)), keyEquivalent: "")
            item.target = self
            item.tag = index
            item.state = display == contextUsageDisplay ? .on : .off
            submenu.addItem(item)
        }
        submenu.addItem(.separator())

        for value in Self.contextBandOptions {
            let item = NSMenuItem(title: "Warn at \(compactTokens(value))", action: #selector(contextUsageWarnSelected(_:)), keyEquivalent: "")
            item.target = self
            item.tag = value
            item.state = value == contextUsageWarn ? .on : .off
            submenu.addItem(item)
        }

        for value in Self.contextBandOptions {
            let item = NSMenuItem(title: "Critical at \(compactTokens(value))", action: #selector(contextUsageCriticalSelected(_:)), keyEquivalent: "")
            item.target = self
            item.tag = value
            item.state = value == contextUsageCritical ? .on : .off
            submenu.addItem(item)
        }

        let item = NSMenuItem(title: "Context & cache", action: nil, keyEquivalent: "")
        item.submenu = submenu
        item.isEnabled = true
        return item
    }

    @objc private func contextUsageToggled(_ sender: NSMenuItem) {
        UserDefaults.standard.set(!contextUsageEnabled, forKey: contextUsageKey)
        render(currentState, forceMenuRefresh: true)
    }

    @objc private func promptCacheToggled(_ sender: NSMenuItem) {
        UserDefaults.standard.set(!promptCacheEnabled, forKey: promptCacheKey)
        render(currentState, forceMenuRefresh: true)
    }

    @objc private func contextUsageDisplaySelected(_ sender: NSMenuItem) {
        let all = ContextDisplayMode.allCases
        guard all.indices.contains(sender.tag) else { return }
        UserDefaults.standard.set(all[sender.tag].rawValue, forKey: contextUsageDisplayKey)
        render(currentState, forceMenuRefresh: true)
    }

    @objc private func contextUsageWarnSelected(_ sender: NSMenuItem) {
        guard Self.contextBandOptions.contains(sender.tag) else { return }
        UserDefaults.standard.set(sender.tag, forKey: contextUsageWarnKey)
        render(currentState, forceMenuRefresh: true)
    }

    @objc private func contextUsageCriticalSelected(_ sender: NSMenuItem) {
        guard Self.contextBandOptions.contains(sender.tag) else { return }
        UserDefaults.standard.set(sender.tag, forKey: contextUsageCriticalKey)
        render(currentState, forceMenuRefresh: true)
    }

    // MARK: - Server CPU

    private var serviceProcessorCPUEnabled: Bool {
        (UserDefaults.standard.object(forKey: serviceCPUKey) as? Bool) ?? true
    }

    private var serviceProcessorCPUUnit: CPUUnit { CPUUnit.stored }

    private func serviceCPUMenu() -> NSMenuItem {
        let submenu = NSMenu()
        submenu.autoenablesItems = false

        let toggle = NSMenuItem(title: "Show server CPU", action: #selector(serviceCPUToggled(_:)), keyEquivalent: "")
        toggle.target = self
        toggle.state = serviceProcessorCPUEnabled ? .on : .off
        submenu.addItem(toggle)
        submenu.addItem(.separator())

        let selected = serviceProcessorCPUUnit
        for (index, unit) in CPUUnit.allCases.enumerated() {
            let item = NSMenuItem(title: unit.displayName, action: #selector(serviceCPUUnitSelected(_:)), keyEquivalent: "")
            item.target = self
            item.tag = index
            item.state = unit == selected ? .on : .off
            submenu.addItem(item)
        }

        let item = NSMenuItem(title: "Server CPU", action: nil, keyEquivalent: "")
        item.submenu = submenu
        item.isEnabled = true
        return item
    }

    @objc private func serviceCPUToggled(_ sender: NSMenuItem) {
        UserDefaults.standard.set(!serviceProcessorCPUEnabled, forKey: serviceCPUKey)
        render(currentState, forceMenuRefresh: true)
    }

    @objc private func serviceCPUUnitSelected(_ sender: NSMenuItem) {
        let all = CPUUnit.allCases
        guard all.indices.contains(sender.tag) else { return }
        UserDefaults.standard.set(all[sender.tag].rawValue, forKey: CPUUnit.defaultsKey)
        render(currentState, forceMenuRefresh: true)
    }

    private func contextDetailItem(for session: SessionInfo) -> NSMenuItem {
        let item = NSMenuItem(title: "", action: nil, keyEquivalent: "")
        item.isEnabled = true
        item.indentationLevel = 0

        let badgeWidth: CGFloat
        if session.status == .busy {
            badgeWidth = IslandRing.canvasSize(pointSize: menuMarkPointSize).width
        } else if let symbol = statusAppearance(for: session.status).symbol,
                  let img = NSImage(systemSymbolName: symbol, accessibilityDescription: nil) {
            badgeWidth = (img.withSymbolConfiguration(NSImage.SymbolConfiguration(pointSize: menuMarkPointSize, weight: .regular)) ?? img).size.width
        } else {
            badgeWidth = Self.sessionMenuImageWidth
        }

        let baseFont = NSFont.menuFont(ofSize: 0)
        let unknownAttributes: [NSAttributedString.Key: Any] = [
            .font: baseFont,
            .foregroundColor: NSColor.tertiaryLabelColor
        ]

        let presentation = contextPresentation(for: session)

        switch presentation.content {
        case .placeholder(let text):
            item.attributedTitle = NSAttributedString(string: text, attributes: unknownAttributes)
            item.image = contextDetailImage(glyph: nil, color: .tertiaryLabelColor, width: badgeWidth)
            return item
        case .usage(let tokensText, let percentText):
            let bandColor = presentation.band.menuColor
            let inBand = presentation.band.inBand
            let percentFont = inBand ? NSFont.systemFont(ofSize: baseFont.pointSize, weight: .semibold) : baseFont
            let normalAttributes: [NSAttributedString.Key: Any] = [.font: baseFont, .foregroundColor: bandColor]
            let percentAttributes: [NSAttributedString.Key: Any] = [.font: percentFont, .foregroundColor: bandColor]

            let title = NSMutableAttributedString()
            switch contextUsageDisplay {
            case .percent:
                title.append(NSAttributedString(string: percentText, attributes: percentAttributes))
            case .tokens:
                title.append(NSAttributedString(string: tokensText, attributes: normalAttributes))
            case .both:
                title.append(NSAttributedString(string: "\(tokensText) · ", attributes: normalAttributes))
                title.append(NSAttributedString(string: percentText, attributes: percentAttributes))
            }
            item.attributedTitle = title
            item.image = contextDetailImage(glyph: presentation.band.glyph, color: bandColor, width: badgeWidth)
            return item
        }
    }

    private func contextDetailImage(glyph: String?, color: NSColor, width badgeWidth: CGFloat) -> NSImage {
        let width = badgeWidth + Self.contextDetailExtraInset
        let height = Self.sessionMenuImageHeight
        return NSImage(size: NSSize(width: width, height: height), flipped: false) { rect in
            guard let glyph,
                  let base = NSImage(systemSymbolName: glyph, accessibilityDescription: nil) else { return true }
            let cfg = NSImage.SymbolConfiguration(pointSize: 11, weight: .medium)
            let img = self.tint(base.withSymbolConfiguration(cfg) ?? base, color: color)
            let x = (rect.width - img.size.width) / 2
            let y = (rect.height - img.size.height) / 2
            img.draw(in: NSRect(x: x, y: y, width: img.size.width, height: img.size.height))
            return true
        }
    }

    private func contextPresentation(for session: SessionInfo) -> ContextUsagePresentation {
        ContextUsagePresentation(
            context: session.context,
            warn: contextUsageWarn,
            critical: contextUsageCritical
        )
    }

    private func projectsShownMenu() -> NSMenuItem {
        let submenu = NSMenu()
        submenu.autoenablesItems = false
        for count in 0...10 {
            let title = count == 0 ? "0 (none)" : "\(count)"
            let item = NSMenuItem(title: title, action: #selector(projectsShownSelected(_:)), keyEquivalent: "")
            item.target = self
            item.tag = count
            item.state = count == projectsShown ? .on : .off
            submenu.addItem(item)
        }

        let item = NSMenuItem(title: "Projects shown", action: nil, keyEquivalent: "")
        item.submenu = submenu
        item.isEnabled = true
        return item
    }

    @objc private func projectsShownSelected(_ sender: NSMenuItem) {
        guard (0...10).contains(sender.tag) else { return }
        UserDefaults.standard.set(sender.tag, forKey: projectsShownKey)
        render(currentState, forceMenuRefresh: true)
    }

    private var bubbleEnabled: Bool {
        guard let stored = UserDefaults.standard.object(forKey: bubbleEnabledKey) as? Bool else { return true }
        return stored
    }

    private func showBubbleMenu() -> NSMenuItem {
        let item = NSMenuItem(title: "Show bubble", action: #selector(showBubbleToggled(_:)), keyEquivalent: "")
        item.target = self
        item.state = bubbleEnabled ? .on : .off
        return item
    }

    @objc private func showBubbleToggled(_ sender: NSMenuItem) {
        UserDefaults.standard.set(!bubbleEnabled, forKey: bubbleEnabledKey)
        render(currentState, forceMenuRefresh: true)
    }

    private var bubblePositions: Set<BubblePosition> {
        guard let raw = UserDefaults.standard.array(forKey: bubblePositionsKey) as? [String] else {
            return [.topCenter]
        }
        let positions = Set(raw.compactMap(BubblePosition.init(rawValue:)))
        return positions.isEmpty ? [.topCenter] : positions
    }

    private func bubblePositionMenu() -> NSMenuItem {
        let submenu = NSMenu()
        submenu.autoenablesItems = false
        let selected = bubblePositions
        for (index, position) in BubblePosition.allCases.enumerated() {
            let item = NSMenuItem(title: position.displayName, action: #selector(bubblePositionToggled(_:)), keyEquivalent: "")
            item.target = self
            item.tag = index
            item.state = selected.contains(position) ? .on : .off
            submenu.addItem(item)
        }

        let item = NSMenuItem(title: "Bubble position", action: nil, keyEquivalent: "")
        item.submenu = submenu
        item.isEnabled = true
        return item
    }

    @objc private func bubblePositionToggled(_ sender: NSMenuItem) {
        let all = BubblePosition.allCases
        guard all.indices.contains(sender.tag) else { return }
        let tapped = all[sender.tag]
        var current = bubblePositions
        if current.contains(tapped) {
            guard current.count > 1 else { return }
            current.remove(tapped)
        } else {
            current.insert(tapped)
        }
        UserDefaults.standard.set(current.map { $0.rawValue }, forKey: bubblePositionsKey)
        render(currentState, forceMenuRefresh: true)
    }

    private var bubbleSeconds: Int {
        guard let stored = UserDefaults.standard.object(forKey: bubbleSecondsKey) as? Int,
              [5, 10, 20, 30, 60].contains(stored) else {
            return defaultBubbleSeconds
        }
        return stored
    }

    private func bubbleSecondsMenu() -> NSMenuItem {
        let submenu = NSMenu()
        submenu.autoenablesItems = false
        for seconds in [5, 10, 20, 30, 60] {
            let item = NSMenuItem(title: "\(seconds)s", action: #selector(bubbleSecondsSelected(_:)), keyEquivalent: "")
            item.target = self
            item.tag = seconds
            item.state = seconds == bubbleSeconds ? .on : .off
            submenu.addItem(item)
        }

        let item = NSMenuItem(title: "Bubble duration", action: nil, keyEquivalent: "")
        item.submenu = submenu
        item.isEnabled = true
        return item
    }

    @objc private func bubbleSecondsSelected(_ sender: NSMenuItem) {
        guard [5, 10, 20, 30, 60].contains(sender.tag) else { return }
        UserDefaults.standard.set(sender.tag, forKey: bubbleSecondsKey)
        render(currentState, forceMenuRefresh: true)
    }

    private enum BubbleColor: String, CaseIterable {
        case system
        case light
        case dark

        var displayName: String {
            switch self {
            case .system: return "System"
            case .light: return "Light"
            case .dark: return "Dark"
            }
        }

        var color: NSColor {
            switch self {
            case .system: return .windowBackgroundColor
            case .light: return .white
            case .dark: return NSColor(white: 0.12, alpha: 1)
            }
        }
    }

    private var bubbleColor: BubbleColor {
        guard let raw = UserDefaults.standard.string(forKey: bubbleColorKey),
              let color = BubbleColor(rawValue: raw) else { return .light }
        return color
    }

    private func bubbleColorMenu() -> NSMenuItem {
        let submenu = NSMenu()
        submenu.autoenablesItems = false
        for (index, color) in BubbleColor.allCases.enumerated() {
            let item = NSMenuItem(title: color.displayName, action: #selector(bubbleColorSelected(_:)), keyEquivalent: "")
            item.target = self
            item.tag = index
            item.state = color == bubbleColor ? .on : .off
            submenu.addItem(item)
        }

        let item = NSMenuItem(title: "Bubble color", action: nil, keyEquivalent: "")
        item.submenu = submenu
        item.isEnabled = true
        return item
    }

    @objc private func bubbleColorSelected(_ sender: NSMenuItem) {
        let all = BubbleColor.allCases
        guard all.indices.contains(sender.tag) else { return }
        UserDefaults.standard.set(all[sender.tag].rawValue, forKey: bubbleColorKey)
        render(currentState, forceMenuRefresh: true)
    }

    // The alert played alongside the bubble. "System alert" uses the user's
    // configured alert sound (NSSound.beep()); the rest are the macOS system
    // sounds in /System/Library/Sounds, which NSSound also looks up by their
    // capitalized name.
    private enum AlertSound: String, CaseIterable {
        case off
        case system
        case basso
        case blow
        case bottle
        case frog
        case funk
        case glass
        case hero
        case morse
        case ping
        case pop
        case purr
        case sosumi
        case submarine
        case tink

        var displayName: String {
            switch self {
            case .off: return "Off"
            case .system: return "System alert"
            default: return rawValue.capitalized
            }
        }

        func play() {
            switch self {
            case .off: return
            case .system: NSSound.beep()
            default: NSSound(named: rawValue.capitalized)?.play()
            }
        }

        private static let targetPeak: Float = 0.94

        private static var rendered: [AlertSound: Data] = [:]

        func amplified() -> Data? {
            switch self {
            case .off, .system: return nil
            default: break
            }
            if let cached = AlertSound.rendered[self] { return cached }
            guard let data = AlertSound.render(self) else { return nil }
            AlertSound.rendered[self] = data
            return data
        }

        private static func render(_ sound: AlertSound) -> Data? {
            let url = URL(fileURLWithPath: "/System/Library/Sounds/\(sound.rawValue.capitalized).aiff")
            guard let file = try? AVAudioFile(forReading: url) else { return nil }
            let capacity = AVAudioFrameCount(file.length)
            guard capacity > 0, let buffer = AVAudioPCMBuffer(pcmFormat: file.processingFormat, frameCapacity: capacity),
                  (try? file.read(into: buffer)) != nil, let channels = buffer.floatChannelData,
                  buffer.frameLength > 0 else { return nil }

            let channelCount = Int(buffer.format.channelCount)
            let frames = Int(buffer.frameLength)
            var peak: Float = 0
            for channel in 0..<channelCount {
                for frame in 0..<frames { peak = max(peak, abs(channels[channel][frame])) }
            }
            guard peak > 0, peak < targetPeak else { return nil }

            let scale = targetPeak / peak
            let rate = buffer.format.sampleRate
            let sampleRate = UInt32(rate)

            let thresholdDb = -31.0
            let ratio = 6.0
            let attackCoefficient = exp(-1 / (rate * 0.001))
            let releaseCoefficient = exp(-1 / (rate * 0.040))
            let limiterRelease = Float(exp(-1 / (rate * 0.025)))
            let makeupDb = (20 * log10(Double(targetPeak)) - thresholdDb) * (1 - 1 / ratio)
            let makeupGain = Float(pow(10, makeupDb / 20))

            var loudnessGain = [Float](repeating: 1, count: frames)
            var envelope = 0.0
            for frame in 0..<frames {
                var detector: Float = 0
                for channel in 0..<channelCount {
                    detector = max(detector, abs(channels[channel][frame] * scale))
                }
                let coefficient = Double(detector) > envelope ? attackCoefficient : releaseCoefficient
                envelope = coefficient * envelope + (1 - coefficient) * Double(detector)
                var gainDb = 0.0
                if envelope > 0 {
                    gainDb = max(0, (20 * log10(envelope) - thresholdDb) * (1 - 1 / ratio))
                }
                loudnessGain[frame] = Float(pow(10, -gainDb / 20)) * makeupGain
            }

            var need = [Float](repeating: 1, count: frames)
            for frame in 0..<frames {
                var loudest: Float = 0
                for channel in 0..<channelCount {
                    loudest = max(loudest, abs(channels[channel][frame] * scale * loudnessGain[frame]))
                }
                need[frame] = max(1, loudest / targetPeak)
            }

            let window = max(1, Int(rate * 0.005))
            var required = [Float](repeating: 1, count: frames)
            var deque = [Int]()
            deque.reserveCapacity(window + 1)
            var head = 0
            var pushed = 0
            for frame in 0..<frames {
                let last = min(frame + window - 1, frames - 1)
                while pushed <= last {
                    while deque.count > head, need[deque[deque.count - 1]] >= need[pushed] { deque.removeLast() }
                    deque.append(pushed)
                    pushed += 1
                }
                while deque[head] < frame { head += 1 }
                required[frame] = need[deque[head]]
                if head > 4096, head * 2 > deque.count {
                    deque.removeFirst(head)
                    head = 0
                }
            }

            let blockAlign = channelCount * 2
            var data = Data(capacity: 44 + frames * blockAlign)
            func append<T: FixedWidthInteger>(_ value: T) {
                withUnsafeBytes(of: value.littleEndian) { data.append(contentsOf: $0) }
            }
            // RIFF/WAVE, 44 bytes: PCM chunk, then the interleaved samples. Hand-built because the
            // player wants a self-describing byte stream and there is nothing here worth a writer.
            data.append(contentsOf: Array("RIFF".utf8))
            append(UInt32(36 + frames * blockAlign))
            data.append(contentsOf: Array("WAVEfmt ".utf8))
            append(UInt32(16))
            append(UInt16(1))
            append(UInt16(channelCount))
            append(sampleRate)
            append(sampleRate * UInt32(blockAlign))
            append(UInt16(blockAlign))
            append(UInt16(16))
            data.append(contentsOf: Array("data".utf8))
            append(UInt32(frames * blockAlign))
            var limiterGain: Float = 1
            for frame in 0..<frames {
                let target = 1 / required[frame]
                if target < limiterGain {
                    limiterGain = target
                } else {
                    limiterGain = limiterRelease * limiterGain + (1 - limiterRelease) * target
                }
                let gain = scale * loudnessGain[frame] * limiterGain
                // Interleaved by hand: the buffer is planar, the file is not.
                for channel in 0..<channelCount {
                    let sample = max(-targetPeak, min(targetPeak, channels[channel][frame] * gain))
                    append(Int16((sample * 32767).rounded()))
                }
            }
            return data
        }
    }

    private var alertSound: AlertSound {
        guard let raw = UserDefaults.standard.string(forKey: alertSoundKey),
              let sound = AlertSound(rawValue: raw) else { return .off }
        return sound
    }

    private func alertSoundMenu() -> NSMenuItem {
        let submenu = NSMenu()
        submenu.autoenablesItems = false
        for (index, sound) in AlertSound.allCases.enumerated() {
            let item = NSMenuItem(title: sound.displayName, action: #selector(alertSoundSelected(_:)), keyEquivalent: "")
            item.target = self
            item.tag = index
            item.state = sound == alertSound ? .on : .off
            submenu.addItem(item)
        }

        let item = NSMenuItem(title: "Alert sound", action: nil, keyEquivalent: "")
        item.submenu = submenu
        item.isEnabled = true
        return item
    }

    @objc private func alertSoundSelected(_ sender: NSMenuItem) {
        let all = AlertSound.allCases
        guard all.indices.contains(sender.tag) else { return }
        let selected = all[sender.tag]
        UserDefaults.standard.set(selected.rawValue, forKey: alertSoundKey)
        playAlert()
        render(currentState, forceMenuRefresh: true)
    }

    // MARK: - Focused fold

    /// Opt-in, read at use time: an alert whose session terminal is already showing it is cut to
    /// `alertFocusedSeconds` instead of the bubble's duration, and one the user returns to is
    /// closed. The sound and a pending question card's own deadline are untouched — this is only
    /// about how long a card the user is plausibly looking at anyway stands.
    private var alertFocusedFold: Bool {
        UserDefaults.standard.bool(forKey: alertFocusedFoldKey)
    }

    private func alertFocusedFoldMenu() -> NSMenuItem {
        let item = NSMenuItem(title: "Fold alert when terminal focused",
                              action: #selector(alertFocusedFoldToggled(_:)), keyEquivalent: "")
        item.target = self
        item.state = alertFocusedFold ? .on : .off
        return item
    }

    @objc private func alertFocusedFoldToggled(_ sender: NSMenuItem) {
        UserDefaults.standard.set(!alertFocusedFold, forKey: alertFocusedFoldKey)
        // Switching it off must not leave a host from an alert that is still up to be cut the
        // moment the user activates it. The generation bump also drops any resolution in flight.
        if !alertFocusedFold { resetAlertFocus() }
        render(currentState, forceMenuRefresh: true)
    }

    /// The alert's one early fold, and the only one the user does not have to answer: the
    /// terminal this session runs in was already showing it when the alert fired, so the
    /// transition happened in front of them and the card has no reason to hold for the bubble's
    /// full duration. Both holds are cut to `alertFocusedSeconds` — every screen's island panel,
    /// and the bubble when it is announcing the same transition.
    ///
    /// **The check has two halves, and both must hold:** the app hosting the session's terminal is
    /// `NSWorkspace.frontmostApplication`, and tmux says the client's pane is the one being shown
    /// (`SessionMonitor.terminalHost(forClient:pane:)`). A session outside tmux is never
    /// shortened; the tab across different tmux sessions is the residual
    /// `docs/session-monitoring.md` owns.
    ///
    /// This arms nothing: the surfaces have already been armed, and only their deadlines can move.
    /// Every announcement forgets the previous alert's host first, and the pid is resolved off the
    /// main thread and only when the setting is on, so the default costs no process spawn at all.
    private func trackAlertHost(reminder: SessionReminder, clientPID: Int32?) {
        resetAlertFocus()
        // Kept whether or not the check runs, so a cut can prove it is still about this
        // announcement's card and marker.
        alertSessionID = reminder.sessionID
        alertTitle = displayName(for: reminder.projectDir)
        guard alertFocusedFold, bubbleEnabled || islandEnabled, let clientPID else { return }
        let generation = alertFoldGeneration
        Task { @MainActor [weak self] in
            guard let self else { return }
            // The pane is main-actor state; read it before the walk leaves the main thread.
            let pane = self.monitor.tmuxPane(forClient: clientPID)
            self.alertPane = pane
            let host = await Task.detached(priority: .utility) {
                SessionMonitor.terminalHost(forClient: clientPID, pane: pane)
            }.value
            self.alertHostResolved(host, clientPID: clientPID, generation: generation)
        }
    }

    @MainActor
    private func alertHostResolved(_ host: SessionMonitor.TerminalHost, clientPID: Int32, generation: Int) {
        guard generation == alertFoldGeneration else { return }
        // The host is remembered even when the pane is hidden: that is what lets a later switch to
        // its tmux window be noticed.
        alertHostAppPID = host.appPID
        alertClientPID = clientPID
        let seenNow = host.isShowing
            && NSWorkspace.shared.frontmostApplication?.processIdentifier == host.appPID
        if seenNow {
            // The transition happened in front of the user: the short hold is the whole effect.
            cutAlertHolds()
        } else {
            startRevealWatcher()
        }
    }

    /// The user brought an app forward while an alert was armed: if it is the app that hosts the
    /// alert's terminal and tmux is showing the pane, they are now looking at the session the card
    /// is about, so the reminder is answered by the act of returning. The activation is the
    /// frontmost half of the check; the pane half is tmux's and is asked again, so bringing the
    /// terminal forward to a different tab attached to another session closes nothing.
    ///
    /// A cut (`shortenAlert`) is the arm-time effect, when the transition happened in front of the
    /// user; returning to a reminder that fired elsewhere closes it outright, on both surfaces.
    private func terminalActivated(_ notification: Notification) {
        guard alertFocusedFold, let host = alertHostAppPID, let clientPID = alertClientPID,
              let app = notification.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication,
              app.processIdentifier == host else { return }
        let generation = alertFoldGeneration
        Task { @MainActor [weak self] in
            guard let self else { return }
            // The full check again, tmux included: the event establishes which app is in front,
            // and tmux still has to say its pane is the one being shown.
            let pane = self.monitor.tmuxPane(forClient: clientPID)
            self.alertPane = pane
            let result = await Task.detached(priority: .utility) {
                SessionMonitor.terminalHost(forClient: clientPID, pane: pane)
            }.value
            guard generation == self.alertFoldGeneration,
                  self.alertFocusedFold, result.isShowing, result.appPID == host else { return }
            self.closeAnnouncement()
        }
    }

    /// The reminder this app armed is answered: the card retracts through its own ending (so a
    /// pending question card stays and the card hands back to the hover machine) and the bubble
    /// dismisses. Both are scoped to the announcement's session id and title, so a late resolution
    /// or a different reminder is untouched.
    @MainActor
    private func closeAnnouncement() {
        if let sessionID = alertSessionID {
            island.dismissAlert(sessionID: sessionID)
        }
        if let title = alertTitle {
            bubble.dismiss(ifShowing: title)
        }
        resetAlertFocus()
    }

    /// Whether the announcement the tracker holds is still on a surface. The watcher's stop
    /// condition, and the reason a closed or answered reminder costs nothing afterwards.
    @MainActor
    private var announcementIsUp: Bool {
        if let sessionID = alertSessionID, island.isAlertArmed(sessionID: sessionID) { return true }
        if let title = alertTitle, bubble.currentTitle == title { return true }
        return false
    }

    /// Watch for the user coming back **without** an app activation: switching to the session's
    /// tmux window or pane inside an already-frontmost terminal is a tmux event, not an app one,
    /// so it is polled at 1s. The tick is nearly free: `frontmostApplication` is checked first and
    /// the one-spawn tmux query runs only while that terminal is in front. Not started when the
    /// alert was seen as it happened — that case is the 2s cut, not a close.
    private func startRevealWatcher() {
        stopRevealWatcher()
        guard alertFocusedFold, alertHostAppPID != nil, alertPane != nil else { return }
        revealMisses = 0
        let timer = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { [weak self] _ in
            Task { @MainActor [weak self] in self?.revealTick() }
        }
        timer.tolerance = 0.2
        revealTimer = timer
    }

    @MainActor
    private func revealTick() {
        guard alertFocusedFold, let host = alertHostAppPID, let pane = alertPane else {
            stopRevealWatcher()
            return
        }
        // A tick or two of grace while the surfaces arm; then the announcement is gone and there
        // is nothing left to reveal.
        guard announcementIsUp else {
            revealMisses += 1
            if revealMisses >= 3 { stopRevealWatcher() }
            return
        }
        revealMisses = 0
        guard !revealCheckInFlight else { return }
        guard NSWorkspace.shared.frontmostApplication?.processIdentifier == host else { return }
        let generation = alertFoldGeneration
        revealCheckInFlight = true
        Task { @MainActor [weak self] in
            guard let self else { return }
            let shows = await Task.detached(priority: .utility) {
                SessionMonitor.paneShows(pane)
            }.value
            self.revealCheckInFlight = false
            guard generation == self.alertFoldGeneration, self.alertFocusedFold else { return }
            if shows { self.closeAnnouncement() }
        }
    }

    private func stopRevealWatcher() {
        revealTimer?.invalidate()
        revealTimer = nil
        revealMisses = 0
        revealCheckInFlight = false
    }

    @MainActor
    private func cutAlertHolds() {
        let seconds = alertFocusedSeconds
        // Each surface is cut only while it is still announcing *this* alert: an answer that
        // lands after the timer ended, after a retract, or after another armed cuts nothing.
        if let sessionID = alertSessionID, island.isAlertArmed(sessionID: sessionID) {
            island.shortenAlert(to: seconds)
        }
        if let title = alertTitle, bubble.currentTitle == title {
            bubble.shorten(to: seconds)
        }
    }

    /// Forget the armed alert's card identity and terminal, and invalidate any resolution still in
    /// flight. Called on every arm, on dismissal, and when the setting is switched off.
    private func resetAlertFocus() {
        stopRevealWatcher()
        alertFoldGeneration &+= 1
        alertHostAppPID = nil
        alertClientPID = nil
        alertSessionID = nil
        alertTitle = nil
        alertPane = nil
    }

    // MARK: - Alert playback

    /// The player alive right now. `AVAudioPlayer` keeps the bytes it was handed for as long as it
    /// is retained, so it is held here for the length of the ring and dropped in the delegate
    /// callback that reports the end.
    private var alertPlayer: AVAudioPlayer?

    private func playAlert() {
        let chosen = alertSound
        guard chosen != .off else { return }
        guard let data = chosen.amplified(), let player = try? AVAudioPlayer(data: data) else {
            chosen.play()
            return
        }
        player.volume = 1.0
        player.delegate = self
        alertPlayer = player
        player.play()
    }

    func audioPlayerDidFinishPlaying(_ player: AVAudioPlayer, successfully flag: Bool) {
        if player === alertPlayer { alertPlayer = nil }
    }

    // MARK: - Island

    private var islandEnabled: Bool {
        guard let stored = UserDefaults.standard.object(forKey: islandEnabledKey) as? Bool else { return true }
        return stored
    }

    private func islandMenu() -> NSMenuItem {
        let item = NSMenuItem(title: "Show island", action: #selector(islandToggled(_:)), keyEquivalent: "")
        item.target = self
        item.state = islandEnabled ? .on : .off
        return item
    }

    @objc private func islandToggled(_ sender: NSMenuItem) {
        UserDefaults.standard.set(!islandEnabled, forKey: islandEnabledKey)
        render(currentState, forceMenuRefresh: true)
    }

    private func islandHoverDelayMenu() -> NSMenuItem {
        let submenu = NSMenu()
        submenu.autoenablesItems = false
        let current = Int((islandHoverDelay() * 1000).rounded())
        for milliseconds in islandHoverDelayOptions {
            let item = NSMenuItem(title: islandHoverDelayLabel(milliseconds),
                                  action: #selector(islandHoverDelaySelected(_:)), keyEquivalent: "")
            item.target = self
            item.tag = milliseconds
            item.state = milliseconds == current ? .on : .off
            submenu.addItem(item)
        }

        let item = NSMenuItem(title: "Island hover delay", action: nil, keyEquivalent: "")
        item.submenu = submenu
        item.isEnabled = true
        return item
    }

    @objc private func islandHoverDelaySelected(_ sender: NSMenuItem) {
        setIslandHoverDelay(milliseconds: sender.tag)
        render(currentState, forceMenuRefresh: true)
    }

    // MARK: - Questions

    private var questionsEnabled: Bool {
        (UserDefaults.standard.object(forKey: questionsKey) as? Bool) ?? true
    }

    private func questionsMenu() -> NSMenuItem {
        let submenu = NSMenu()
        submenu.autoenablesItems = false

        let toggle = NSMenuItem(title: "Show questions", action: #selector(questionsToggled(_:)), keyEquivalent: "")
        toggle.target = self
        toggle.state = questionsEnabled ? .on : .off
        submenu.addItem(toggle)
        submenu.addItem(.separator())

        let current = islandQuestionFold()
        let never = NSMenuItem(title: "Never fold", action: #selector(questionFoldSelected(_:)), keyEquivalent: "")
        never.target = self
        never.tag = 0
        never.state = current == nil ? .on : .off
        submenu.addItem(never)
        for seconds in islandQuestionFoldOptions {
            let item = NSMenuItem(title: "Fold after \(seconds)s", action: #selector(questionFoldSelected(_:)), keyEquivalent: "")
            item.target = self
            item.tag = seconds
            item.state = Int(current ?? 0) == seconds ? .on : .off
            submenu.addItem(item)
        }

        let item = NSMenuItem(title: "Questions", action: nil, keyEquivalent: "")
        item.submenu = submenu
        item.isEnabled = true
        return item
    }

    @objc private func questionsToggled(_ sender: NSMenuItem) {
        UserDefaults.standard.set(!questionsEnabled, forKey: questionsKey)
        render(currentState, forceMenuRefresh: true)
    }

    @objc @MainActor private func questionFoldSelected(_ sender: NSMenuItem) {
        setIslandQuestionFold(seconds: sender.tag == 0 ? nil : sender.tag)
        island.rearmQuestionDeadline()
        render(currentState, forceMenuRefresh: true)
    }

    private func islandHoverDelayLabel(_ milliseconds: Int) -> String {
        String(format: "%gs", Double(milliseconds) / 1000)
    }

    private func islandRows(for sessions: [SessionInfo]) -> [IslandRow] {
        let nowMS = Date().timeIntervalSince1970 * 1000
        let names = islandRowNames(for: sessions, showTitles: showSessionTitles)
        let questionsShown = questionsEnabled
        return sessions.map { session in
            let naming = names[session.id]
                ?? IslandRowName(name: sessionFolderName(for: session), title: nil)
            return IslandRow(
                name: naming.name,
                title: naming.title,
                status: session.status,
                duration: showSessionTime ? formatDurationLabel(sinceMS: session.createdAt, nowMS: nowMS) : "",
                pid: session.clientPID,
                context: islandContext(for: session),
                stamp: showSessionTime ? formatStampLabel(updatedMS: session.updatedAt, createdMS: session.createdAt, nowMS: nowMS) : "",
                subagents: session.runningSubagents,
                questions: questionsShown ? session.questions : []
            )
        }
    }

    private func islandContext(for session: SessionInfo) -> IslandContext? {
        let presentation = contextUsageEnabled ? contextPresentation(for: session) : nil
        let cacheText = promptCacheEnabled ? session.cacheFraction.map(promptCacheLabel) : nil
        guard presentation != nil || cacheText != nil else { return nil }
        return IslandContext(
            text: presentation?.displayText(contextUsageDisplay) ?? "",
            cacheText: cacheText,
            glyph: presentation.flatMap { $0.band.glyph },
            band: presentation?.band ?? .none
        )
    }

    private func menuLabel(_ text: String) -> NSMenuItem {
        let item = NSMenuItem(title: text, action: nil, keyEquivalent: "")
        item.isEnabled = true
        return item
    }

    private func sessionTitle(for sessions: [SessionInfo], attributes: [NSAttributedString.Key: Any]) -> (title: NSAttributedString, busyAttachments: [NSTextAttachment]) {
        let title = NSMutableAttributedString()
        let cfg = NSImage.SymbolConfiguration(pointSize: titleMarkPointSize, weight: .medium)
        var busyAttachments: [NSTextAttachment] = []

        for (index, session) in sessions.enumerated() {
            if index > 0 {
                title.append(NSAttributedString(string: "  ·  ", attributes: attributes))
            }

            let appearance = statusAppearance(for: session.status)
            if let img = statusGlyphImage(appearance: appearance, status: session.status, cfg: cfg) {
                let attachment = NSTextAttachment()
                attachment.image = img
                // Nudge down so glyph center aligns with text center (glyph sits ~1.84pt high otherwise)
                attachment.bounds = NSRect(x: 0, y: -1.84, width: img.size.width, height: img.size.height)
                title.append(NSAttributedString(attachment: attachment))
                if session.status == .busy { busyAttachments.append(attachment) }
            }
            title.append(NSAttributedString(string: " \(sessionName(for: session))", attributes: attributes))
        }

        return (title, busyAttachments)
    }

    private func foldedTitle(for sessions: [SessionInfo], attributes: [NSAttributedString.Key: Any]) -> (title: NSAttributedString, busyAttachments: [NSTextAttachment]) {
        let title = NSMutableAttributedString()
        let cfg = NSImage.SymbolConfiguration(pointSize: titleMarkPointSize, weight: .medium)
        var busyAttachments: [NSTextAttachment] = []

        let active = sessions.filter { $0.status != .idle }
        let idle = sessions.filter { $0.status == .idle }

        for session in active {
            if title.length > 0 {
                title.append(NSAttributedString(string: "  ·  ", attributes: attributes))
            }

            let appearance = statusAppearance(for: session.status)
            if let img = statusGlyphImage(appearance: appearance, status: session.status, cfg: cfg) {
                let attachment = NSTextAttachment()
                attachment.image = img
                attachment.bounds = NSRect(x: 0, y: -1.84, width: img.size.width, height: img.size.height)
                title.append(NSAttributedString(attachment: attachment))
                if session.status == .busy { busyAttachments.append(attachment) }
            }
            title.append(NSAttributedString(string: " \(sessionName(for: session))", attributes: attributes))
        }

        if !idle.isEmpty {
            if title.length > 0 {
                title.append(NSAttributedString(string: "  ·  ", attributes: attributes))
            }

            let appearance = statusAppearance(for: .idle)
            if let symbol = appearance.symbol,
               let base = NSImage(systemSymbolName: symbol, accessibilityDescription: SessionStatus.idle.rawValue) {
                let img = tint(base.withSymbolConfiguration(cfg) ?? base, color: appearance.color)
                let attachment = NSTextAttachment()
                attachment.image = img
                attachment.bounds = NSRect(x: 0, y: -1.84, width: img.size.width, height: img.size.height)
                title.append(NSAttributedString(attachment: attachment))
            }
            title.append(NSAttributedString(string: " \(idle.count) idle", attributes: attributes))
        }

        return (title, busyAttachments)
    }

    private func aggregateTitle(for sessions: [SessionInfo], attributes: [NSAttributedString.Key: Any]) -> (title: NSAttributedString, busyAttachments: [NSTextAttachment], summary: String) {
        let cfg = NSImage.SymbolConfiguration(pointSize: titleMarkPointSize, weight: .medium)
        let title = NSMutableAttributedString()
        var busyAttachments: [NSTextAttachment] = []

        for status in [SessionStatus.error, .busy, .waiting, .idle] {
            let count = sessions.filter { $0.status == status }.count
            guard count > 0 else { continue }
            if title.length > 0 {
                title.append(NSAttributedString(string: "  ·  ", attributes: attributes))
            }

            let appearance = statusAppearance(for: status)
            if let img = statusGlyphImage(appearance: appearance, status: status, cfg: cfg) {
                let attachment = NSTextAttachment()
                attachment.image = img
                attachment.bounds = NSRect(x: 0, y: -1.84, width: img.size.width, height: img.size.height)
                title.append(NSAttributedString(attachment: attachment))
                if status == .busy { busyAttachments.append(attachment) }
            }
            title.append(NSAttributedString(string: " \(count)", attributes: attributes))
        }

        return (title, busyAttachments, aggregateSummary(statuses: sessions.map { $0.status.rawValue }))
    }

    private func spokenNames(for sessions: [SessionInfo]) -> String {
        let names = disambiguatedNames(for: sessions)
        return sessions.map { names[$0.id] ?? sessionName(for: $0) }.joined(separator: ", ")
    }

    private func sessionName(for session: SessionInfo) -> String {
        sessionFolderName(for: session)
    }

    private func disambiguatedNames(for sessions: [SessionInfo]) -> [String: String] {
        var counts: [String: Int] = [:]
        for session in sessions {
            counts[sessionName(for: session), default: 0] += 1
        }
        var names: [String: String] = [:]
        for session in sessions {
            let base = sessionName(for: session)
            if (counts[base] ?? 0) > 1 {
                names[session.id] = "\(base) (\(sessionDisambiguator(for: session)))"
            } else {
                names[session.id] = base
            }
        }
        return names
    }

    private func sessionDisambiguator(for session: SessionInfo) -> String {
        if showSessionTitles, let title = flattenedSessionTitle(session) {
            return truncated(title, limit: 24)
        }
        let tail = session.id.suffix(6)
        return tail.isEmpty ? "session" : String(tail)
    }

    private func truncated(_ text: String, limit: Int) -> String {
        guard text.count > limit else { return text }
        return String(text.prefix(limit)).trimmingCharacters(in: .whitespaces) + "…"
    }

    private func statusAppearance(for status: SessionStatus) -> (symbol: String?, color: NSColor) {
        switch status {
        case .busy:
            return (nil, IslandRing.runningTint)
        case .waiting:
            return ("questionmark.circle.fill", .systemBlue)
        case .idle:
            return ("checkmark.circle.fill", .systemGreen)
        case .error:
            return ("exclamationmark.triangle.fill", .systemRed)
        }
    }

    private func statusGlyphImage(appearance: (symbol: String?, color: NSColor), status: SessionStatus, cfg: NSImage.SymbolConfiguration) -> NSImage? {
        if status == .busy {
            return IslandRing.image(pointSize: titleMarkPointSize, angle: runningMarkAngle)
        }
        guard let symbol = appearance.symbol,
              let base = NSImage(systemSymbolName: symbol, accessibilityDescription: status.rawValue) else { return nil }
        return tint(base.withSymbolConfiguration(cfg) ?? base, color: appearance.color)
    }

    private func sessionItem(name: String, status: SessionStatus, pid: Int32?, duration: String) -> NSMenuItem {
        let appearance = statusAppearance(for: status)
        let title = duration.isEmpty ? name : "\(name)  ·  \(duration)"
        let item = NSMenuItem(title: title, action: nil, keyEquivalent: "")
        let cfg = NSImage.SymbolConfiguration(pointSize: menuMarkPointSize, weight: .regular)
        if status == .busy {
            item.image = IslandRing.image(pointSize: menuMarkPointSize, angle: runningMarkAngle)
        } else if let symbol = appearance.symbol,
                  let base = NSImage(systemSymbolName: symbol, accessibilityDescription: status.rawValue) {
            item.image = tint(base.withSymbolConfiguration(cfg) ?? base, color: appearance.color)
        }
        item.isEnabled = true
        item.target = self
        item.action = #selector(focusSessionFromMenu(_:))
        item.representedObject = pid.map { NSNumber(value: $0) }
        return item
    }

    @MainActor @objc private func focusSessionFromMenu(_ sender: NSMenuItem) {
        let pid = (sender.representedObject as? NSNumber)?.int32Value
        monitor.focusSession(pid: pid)
    }

    private func showBubble(status: SessionStatus, reminder: SessionReminder, pid: Int32?, title: String?) {
        let name = displayName(for: reminder.projectDir)
        let statusWord: String
        let color: NSColor
        let symbol: String
        switch status {
        case .idle:
            statusWord = "Ready"
            color = .systemGreen
            symbol = "checkmark.circle.fill"
        case .waiting:
            statusWord = "Needs input"
            color = .systemBlue
            symbol = "questionmark.circle.fill"
        default:
            return
        }
        let layout = bubbleLayout(projectName: name, statusWord: statusWord,
                                  sessionTitle: title, showTitles: showSessionTitles,
                                  islandEnabled: islandEnabled)
        if bubbleEnabled {
            bounceIcon()
            bubble.show(anchor: statusItem.isVisible ? statusItem.button : nil, layout: layout, color: color, symbol: symbol, background: bubbleColor.color, positions: Array(bubblePositions), seconds: TimeInterval(bubbleSeconds)) { [weak self] in
                self?.monitor.focusSession(pid: pid)
            }
        }
        if islandEnabled {
            let kind: IslandAlertKind = status == .waiting ? .waiting : .ready
            let seconds = TimeInterval(bubbleSeconds)
            Task { @MainActor [island] in
                island?.alert(sessionID: reminder.sessionID, kind: kind, pid: pid, seconds: seconds)
            }
        }
        if bubbleEnabled || islandEnabled {
            playAlert()
        }
        // Arms first, resolves second: the surfaces above are already up, and the check only ever
        // moves their deadlines. `nil` client pid arms nothing to cut.
        trackAlertHost(reminder: reminder, clientPID: pid)
    }

    private func dismissReminders(_ reminder: SessionReminder) {
        bubble.dismiss(ifShowing: displayName(for: reminder.projectDir))
        Task { @MainActor [island] in island?.dismissAlert(sessionID: reminder.sessionID) }
        // Only this announcement's tracker is over: a dismissal for another session must not stop
        // the watcher or forget the host of an alert that is still up.
        if reminder.sessionID == alertSessionID { resetAlertFocus() }
    }

    private func bounceIcon() {
        guard statusItem.isVisible else { return }
        guard let button = statusItem.button else { return }
        button.wantsLayer = true
        let bounce = CAKeyframeAnimation(keyPath: "transform.scale")
        bounce.values = [1.0, 1.15, 0.95, 1.05, 1.0]
        bounce.keyTimes = [0, 0.25, 0.5, 0.75, 1]
        bounce.duration = 0.6
        bounce.timingFunction = CAMediaTimingFunction(name: .easeInEaseOut)
        button.layer?.add(bounce, forKey: "bubbleBounce")
    }

    private func showMenuFromIsland() {
        menu.popUp(positioning: nil, at: NSEvent.mouseLocation, in: nil)
    }

    func menuWillOpen(_ menu: NSMenu) {
        bubble.stopPulsing()
        island.collapse()
        render(currentState, forceMenuRefresh: true)
    }

    private func displayName(for dir: String) -> String {
        guard !dir.isEmpty && dir != "/" else { return "OpenCode" }
        return URL(fileURLWithPath: dir).lastPathComponent
    }

    private func tint(_ image: NSImage, color: NSColor) -> NSImage {
        NSImage(size: image.size, flipped: false) { rect in
            image.draw(in: rect)
            NSGraphicsContext.current?.compositingOperation = .sourceAtop
            color.setFill()
            NSBezierPath(rect: rect).fill()
            return true
        }
    }
}
