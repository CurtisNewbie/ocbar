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

/// VoiceOver summary for the glyph + count vocabulary ("2 busy, 1 waiting"),
/// ordered most urgent first. Shared by `aggregateTitle` and the plain "ocbar"
/// title, which drops the visible counts but must keep the spoken state.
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
    /// The point size the status glyphs — and therefore the running mark standing among them — are drawn
    /// at in the menubar title and in the dropdown rows. Named because the mark's canvas and its outer
    /// diameter are both measured from the check-circle at exactly this size
    /// (`IslandRing.image(pointSize:angle:)`): a "tidier" number here would silently resize the mark
    /// relative to the discs beside it.
    private let titleMarkPointSize: CGFloat = 11
    private let menuMarkPointSize: CGFloat = 13
    private var menu: NSMenu!
    private var lastSessions: [SessionInfo]? = nil
    private var currentState = AppState()

    private var bubble: StatusBubble!
    private var island: IslandHost!
    private var runningMarkTimer: Timer?
    /// The menubar's running mark's current angle. Advances from the clock (see `tickRunningMark`) and is
    /// held at `IslandRing.restingAngle` whenever the mark may not turn.
    private var runningMarkAngle: CGFloat = IslandRing.restingAngle
    /// Reduce Motion changes have to reach the menubar's mark without waiting for the next poll tick:
    /// turning it on stops the rotation at the resting angle, and turning it off starts it again.
    private var reduceMotionObserver: NSObjectProtocol?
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
    /// The question card, and the unprompted open it does. **On by default** — the surface that knows a
    /// session is blocked exists to be answered — and read at use time, so the toggle applies on the
    /// next render. Off, the waiting state and the "Question pending" notification are untouched.
    private let questionsKey = "ocbar.questions"
    private let defaultBubbleSeconds = 10
    private let contextUsageKey = "ocbar.contextUsage"
    private let contextUsageDisplayKey = "ocbar.contextUsageDisplay"
    private let contextUsageWarnKey = "ocbar.contextUsageWarn"
    private let contextUsageCriticalKey = "ocbar.contextUsageCritical"
    private let promptCacheKey = "ocbar.promptCache"
    /// The collapsed pill's server-CPU readout. `serviceCPU` names **whose** CPU it is — the server
    /// tree, not the machine — and whether it is drawn at all; the value handed over is always that
    /// tree's share of **one core** (`AppState.serviceCPU`), and *which* unit it is drawn in is the
    /// other half of this setting (`CPUUnit`, under its own key, `ocbar.cpuUnit`). One key per
    /// question, because switching the unit must not reset the gate or the sampling.
    private let serviceCPUKey = "ocbar.serviceCPU"
    private let defaultContextUsageWarn = 200_000
    private let defaultContextUsageCritical = 300_000
    /// One shared list of absolute token counts (0.2M…0.9M) for both thresholds.
    private static let contextBandOptions = stride(from: 200_000, through: 900_000, by: 100_000).map { $0 }

    /// Width of the status-glyph slot a session menu row uses, measured from the
    /// same symbols/config `sessionItem` draws them with. The detail row mirrors
    /// this width so AppKit lays its text out under the session name.
    ///
    /// A running row's slot is the *mark's* canvas (`IslandRing.canvasSize`), which is the
    /// check-circle's image box at this point size — so it is already one of the widths measured here
    /// and needs no entry of its own. (It used to need one, for the wedge spinner's canvas.)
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
    /// Extra leading inset (pt) added to the detail row's badge; bump to nudge
    /// the detail text further right if the alignment needs fine-tuning.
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
        // One island per attached screen; the host owns the set and fans the
        // same rows out to all of them.
        island = IslandHost()
        island.onSelectSession = { [weak self] pid in
            self?.monitor.focusSession(pid: pid)
        }
        // With the island on, the menubar item is hidden (`render`), so the card's gear is the way into
        // the dropdown: the same `menu` the status item would have shown, popped up at the pointer.
        island.onSettingsRequested = { [weak self] in self?.showMenuFromIsland() }
        // One form's whole answer set, from whichever screen's card pressed Send: the monitor owns
        // the write, its auth and the form's lifetime.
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
        // Reduce Motion reaches the menubar's running mark for the first time: the island's ring
        // re-reads the setting on this same notification, so the menubar's mark follows it — off stops
        // the rotation and paints the mark still, on starts it turning again. `queue: .main`, so this
        // is the main thread, where `updateRunningMark` and the status item belong.
        reduceMotionObserver = NSWorkspace.shared.notificationCenter.addObserver(
            forName: NSWorkspace.accessibilityDisplayOptionsDidChangeNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            self?.updateRunningMark()
        }
        monitor.start()
        render(AppState())
    }

    private func render(_ state: AppState, forceMenuRefresh: Bool = false) {
        currentState = state
        // **The menubar item exists only while the island is off.** Strictly: with the island on, the
        // island is the app's only surface and its card's gear drops this same `menu` (see
        // `showMenuFromIsland`), so there is nothing for the item to add — and no session-count
        // condition, because the island itself stays up with zero sessions, which is where settings
        // and Quit stay reachable. Every path that can change the toggle (`islandToggled`, launch,
        // each poll tick) runs through this method, so the visibility is decided here and nowhere
        // else. It is set before `updateButton`, which skips its (now invisible) work while hidden.
        statusItem.isVisible = !islandEnabled
        // `updateRunningMark` first: it owns the running mark's angle (it holds it at the resting angle
        // when Reduce Motion forbids turning it), and `updateButton` below renders that angle into the
        // title. Swapping the two would draw one frame at a stale angle on the tick Reduce Motion
        // changes — the observer catches it immediately, but the poll tick should not need catching.
        updateRunningMark()
        updateButton(for: state)
        // `render` is nonisolated but is only ever invoked on the main thread
        // (AppKit callbacks + the monitor's main-actor poll); the island is a
        // @MainActor type, so hop its push onto the main actor explicitly.
        let islandSnapshot = islandRows(for: state.sessions)
        let islandIsEnabled = islandEnabled
        // Gated here as well as in the monitor, so toggling the readout takes effect on this very
        // tick instead of on the next 2s sample — and so the pill never draws a value whose geometry
        // has just been switched off.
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
        menu.addItem(questionsMenu())
        menu.addItem(showSessionTimeMenu())
        menu.addItem(showSessionTitlesMenu())
        menu.addItem(contextUsageMenu())
        menu.addItem(serviceCPUMenu())
        menu.addItem(.separator())
        menu.addItem(NSMenuItem(title: "Quit ocbar", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q"))
    }

    private func updateButton(for state: AppState) {
        // A hidden status item paints nothing: title, running mark and accessibility label would all be
        // invisible work, so skip it. `updateRunningMark()` and `refreshBusyMarks()` are deliberately
        // *not* skipped along with it — they also repaint the dropdown rows' running marks
        // (`busyMenuItems`), and the dropdown can be opened from the island's gear while the menubar
        // item is hidden, so a busy session's row must keep turning. Do not "optimise" that away.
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
            // No sessions: glyph only. The status item shrinks to a bare dot —
            // the same dot-plus-name grammar the populated states use, minus a
            // name to show. The words live in the menu ("No OpenCode sessions").
            if let base = NSImage(systemSymbolName: "circle.fill", accessibilityDescription: "No OpenCode sessions") {
                button.image = tint(base.withSymbolConfiguration(cfg) ?? base, color: .secondaryLabelColor)
            }
            button.imagePosition = .imageOnly
            busyTitleAttachments = []
            currentButtonTitle = nil
            button.attributedTitle = NSAttributedString(string: "", attributes: attrs)
            accessibility = "No OpenCode sessions"
        case .appName:
            // Project names are off but the island is on, so the island already
            // shows the per-status detail; the menubar drops to the bare app
            // name. The visible glyphs and counts are gone, so VoiceOver keeps
            // the spoken state summary rather than reading just "ocbar".
            button.image = nil
            let title = NSAttributedString(string: "ocbar", attributes: attrs)
            busyTitleAttachments = []
            currentButtonTitle = title
            button.attributedTitle = title
            accessibility = aggregateSummary(statuses: state.sessions.map { $0.status.rawValue })
        case .aggregate:
            // No names at all: one glyph + count per status that has sessions.
            // Same status vocabulary the menu rows and the island use, and the
            // glyphs alone are otherwise invisible to VoiceOver.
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
        // **Reduce Motion, honoured on the menubar's mark for the first time.** The mark still says
        // "running" — its tint and its shape do that — but it holds at its resting angle instead of
        // turning, exactly as the island's ring does (`IslandActivityView.shouldPlay`). With nothing
        // moving there is also nothing for a 16.7fps timer to repaint, so it does not run.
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
        // A mark that is not turning is put back to its resting angle rather than left wherever the
        // last tick stopped it: a gap frozen at an arbitrary angle reads as a spinner that has
        // stalled (the island's ring is held the same way).
        runningMarkAngle = IslandRing.restingAngle
        // …and if there *is* something running, repaint it still, now, instead of leaving the last
        // angle on screen until the next render.
        if busy { refreshBusyMarks() }
    }

    /// Repaint every running mark at the current angle: the title's attachments in place, rather than
    /// rebuilding the whole attributed string every frame, and the dropdown rows' images.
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
        // The angle is a function of the clock, not an accumulator, so every ring in the app — this
        // one, the island's pill and its card rows — is at the same angle at the same instant, and a
        // late tick cannot make this mark drift away from the others. The tick only decides *when*
        // the image is redrawn, which is still `IslandRing.tickInterval` (0.06s, the ~16.7fps the
        // wedge spinner ran at; the speed itself is `IslandRing.stepDegrees`/`revolutionSeconds`).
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

    /// Old builds stored percentages here; anything outside the token band is
    /// silently treated as unset, so those values migrate to the new defaults.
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

    /// The island's prompt-cache readout: **default on** and independent of
    /// `contextUsageEnabled`. It comes from the last completed assistant turn,
    /// which the monitor already fetches for the context readout; when context
    /// usage is off, the cache tail still runs that fetch. The dropdown never
    /// shows it.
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

    /// The pill's server-CPU readout; **default on** — a readout hidden behind a menu is a no-op
    /// feature. The same key is read by `SessionMonitor` (the sampling) and by
    /// `CollapsedContentView` (the geometry).
    private var serviceProcessorCPUEnabled: Bool {
        (UserDefaults.standard.object(forKey: serviceCPUKey) as? Bool) ?? true
    }

    /// Which unit the readout draws: **`CPUUnit` owns the key and the default (`machine`)**, because
    /// the pill needs the same answer to size itself and to draw, and two copies of a default are
    /// two chances to disagree.
    private var serviceProcessorCPUUnit: CPUUnit { CPUUnit.stored }

    /// The gate and the unit, in the shape the other multi-choice settings use: a checkable
    /// "Show server CPU" (unchanged, the same key and the same action) over the two units as radio
    /// items. It used to be one checkable item, which was right while the readout had exactly one
    /// presentation; the unit is now the second question, and the parent title names the subject
    /// ("Server CPU") rather than repeating the gate's verb.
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

    /// **`render` alone would not repaint this**, which is why the unit travels with the CPU push:
    /// the pill is handed the same one-core `Double` on every tick, and its equality guard skips an
    /// unchanged value — so the unit goes in beside it (`render` → `IslandHost.update`) and the
    /// readout's own setter resets the drawn string. That is what makes the pick land on this tick
    /// instead of on the next 2s sample.
    @objc private func serviceCPUUnitSelected(_ sender: NSMenuItem) {
        let all = CPUUnit.allCases
        guard all.indices.contains(sender.tag) else { return }
        UserDefaults.standard.set(all[sender.tag].rawValue, forKey: CPUUnit.defaultsKey)
        render(currentState, forceMenuRefresh: true)
    }

    /// Detail row shown beneath a session row when context usage is enabled.
    /// Non-actionable (nil action + isEnabled) so its image slot is not dimmed.
    private func contextDetailItem(for session: SessionInfo) -> NSMenuItem {
        let item = NSMenuItem(title: "", action: nil, keyEquivalent: "")
        item.isEnabled = true
        // The session row's text starts after its status glyph in the image
        // slot. Mirror that exact geometry instead of relying on an indent:
        // image width = session glyph width, indentation = 0. AppKit then lays
        // the detail text at the same x as the session name (under the name,
        // not under the glyph).
        item.indentationLevel = 0

        // Width of this session row's own status-glyph slot, so the detail text
        // lands exactly under the session's name (a running row uses the mark's
        // canvas, other rows the status symbol at the row's point size).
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

        // Thresholds, wording, banding: all shared with the island row via
        // ContextUsagePresentation, so the two surfaces cannot drift.
        let presentation = contextPresentation(for: session)

        switch presentation.content {
        case .placeholder(let text):
            item.attributedTitle = NSAttributedString(string: text, attributes: unknownAttributes)
            item.image = contextDetailImage(glyph: nil, color: .tertiaryLabelColor, width: badgeWidth)
            return item
        case .usage(let tokensText, let percentText):
            let bandColor = presentation.band.menuColor
            // Semibold percent is a redundant, colour-independent cue that only
            // applies inside a band (warn or critical).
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

    /// A fixed-width leading badge for the detail row. Its width equals a
    /// session row's status-glyph slot so the detail text (and the band glyph)
    /// line up under the session name. Transparent when there is no band, so
    /// alignment does not depend on band state.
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

    /// Thresholds, wording and banding for one session's context usage — the
    /// same values the menubar detail row is built from.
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
        // 0 drops every project name; the menubar falls back to a glyph + count
        // summary per status (see aggregateTitle).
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

        /// The ceiling both loudness stages end at, in linear sample units. Stage one scales the
        /// waveform until its loudest sample sits here; stage two pushes the average level up but is
        /// a limiter, so nothing crosses it. Just under 1.0 because the Int16 round-trip below pushes
        /// a sample at exactly full scale one step past it, which clips — 0.94 is -0.5 dBFS and
        /// leaves that margin.
        private static let targetPeak: Float = 0.94

        /// Rendered alerts, keyed by case. The decode and encode cost a few milliseconds and the
        /// same sound rings again on the next reminder, so each one is paid for once.
        private static var rendered: [AlertSound: Data] = [:]

        /// This case's waveform, made louder at an unchanged peak and encoded as 16-bit PCM WAV —
        /// the form `AVAudioPlayer(data:)` opens.
        ///
        /// Two stages, both ending at `targetPeak`. First peak normalization: the bundled alerts
        /// leave 5–15 dB of headroom unused (`Tink` peaks at -8.8 dBFS, `Frog` -15.3, `Hero` -5.4),
        /// and claiming it costs nothing outside our own playback. That alone leaves the average
        /// level low, because these sounds are spiky — `Purr` crests 23.1 dB over its RMS — so the
        /// second stage compresses: channel-linked, -31 dBFS / 6:1, with makeup gain, then a 5 ms
        /// lookahead limiter. On `Purr` that is about +7.8 dB RMS at the same peak. Raising the
        /// output device instead would move a level the user set for every other app, and a mute has
        /// to stay a mute.
        ///
        /// `nil` where there is nothing to amplify: `.off`, and `.system`, whose beep is synthesised
        /// by the OS and has no file. Also `nil` on a failure — no file, an empty read, a peak
        /// already at or above the target — so the caller falls back to the plain sound rather than
        /// turning a broken read into a silent alert.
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

            // Stage two, the loudness stage. Peak normalization above balances the sound's crest
            // factor against the ceiling but leaves the average level low; this trades the crest
            // away. Every gain below is computed from the channel-linked detector — the loudest
            // channel in a frame — so both channels take the same gain and the stereo image holds.
            let thresholdDb = -31.0
            let ratio = 6.0
            let attackCoefficient = exp(-1 / (rate * 0.001))
            let releaseCoefficient = exp(-1 / (rate * 0.040))
            let limiterRelease = Float(exp(-1 / (rate * 0.025)))
            // Makeup is the compressor's own slope up to the ceiling, so a signal sitting at the
            // threshold lands at the threshold plus what the ratio would have taken off it. Constant,
            // so it is folded into the per-frame compressor gain once, not applied per sample.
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

            // How much the limiter will have to take back per frame to stay under the ceiling.
            var need = [Float](repeating: 1, count: frames)
            for frame in 0..<frames {
                var loudest: Float = 0
                for channel in 0..<channelCount {
                    loudest = max(loudest, abs(channels[channel][frame] * scale * loudnessGain[frame]))
                }
                need[frame] = max(1, loudest / targetPeak)
            }

            // The gain must already be down when a peak arrives, so each frame asks what the whole
            // next 5 ms needs: a sliding minimum over that window, clamped at the tail. A monotonic
            // deque keeps it linear — indices ascending by `need`, stale ones dropped from the front.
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
                // Instant down, eased up: a peak is caught by the gain already being low, and the
                // release only decides how quickly the level comes back.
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
        // Preview the pick immediately so the user hears what they chose; .off is a no-op. The
        // selection is saved above, so the alert is the preview.
        playAlert()
        render(currentState, forceMenuRefresh: true)
    }

    // MARK: - Alert playback

    /// The player alive right now. `AVAudioPlayer` keeps the bytes it was handed for as long as it
    /// is retained, so it is held here for the length of the ring and dropped in the delegate
    /// callback that reports the end.
    private var alertPlayer: AVAudioPlayer?

    /// Rings the alert the user picked. `.off` is a no-op; everything else goes through the
    /// amplified waveform, falling back to the plain sound where none could be rendered — the beep
    /// has no file, and a sound file that cannot be read must still be heard.
    private func playAlert() {
        let chosen = alertSound
        guard chosen != .off else { return }
        guard let data = chosen.amplified(), let player = try? AVAudioPlayer(data: data) else {
            chosen.play()
            return
        }
        // 1.0 because the waveform has already been raised to the ceiling; anything lower would
        // give back the quiet this exists to fix.
        player.volume = 1.0
        player.delegate = self
        alertPlayer = player
        player.play()
    }

    func audioPlayerDidFinishPlaying(_ player: AVAudioPlayer, successfully flag: Bool) {
        // Only the player still held may release it: an alert that finished after a later one took
        // the hold would otherwise cut that one short.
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

    /// The island's own timing, sitting next to the island's own toggle: how long the pointer has to
    /// rest on the pill before the card opens. The fold is not this menu's — it is fixed at 0.2s inside
    /// `IslandPanel` (`hoverCloseDelay`), since leaving an open card is a decision the pointer has
    /// already made and should not have to wait out a dwell.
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

    /// The question surface's two settings, in the shape the other multi-choice settings use: a
    /// checkable "Show questions" over the fold deadline as radio items. `Never fold` is the default —
    /// a question card stays until it is answered or hidden — and a seconds value folds it that long
    /// after it took the card, never paused by the pointer.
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
        // Read at use time, so the card that is up takes the new deadline rather than the next form.
        island.rearmQuestionDeadline()
        render(currentState, forceMenuRefresh: true)
    }

    /// Milliseconds to the dropdown's label: `100` → "0.1s", `350` → "0.35s", `1000` → "1s".
    private func islandHoverDelayLabel(_ milliseconds: Int) -> String {
        String(format: "%gs", Double(milliseconds) / 1000)
    }

    /// Rows handed to the island: the same status and age the dropdown uses, plus
    /// the folder name and the session title's leading part on line 1, the
    /// context-usage line when that feature is on — again built from the same
    /// presentation the dropdown's detail row uses — and, on that same line's
    /// right end, how long ago the session was last updated.
    private func islandRows(for sessions: [SessionInfo]) -> [IslandRow] {
        let nowMS = Date().timeIntervalSince1970 * 1000
        let names = islandRowNames(for: sessions, showTitles: showSessionTitles)
        // Gated here rather than in the monitor: the forms are still fetched for the *waiting* state,
        // which is a different fact from whether the card may offer to answer them.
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

    /// The island's third line for one session: the shared context readout when
    /// that feature is on, the last-reply prompt-cache ratio when its own toggle
    /// is on (appended after ` · `), or both. Nil only when both are off/unknown.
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
                // Nudge down so glyph center aligns with text center (glyph sits ~1.84pt high otherwise)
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

    /// Menubar label with no project names: one glyph + count per status that
    /// actually has sessions, most urgent first, so the everyday case is the
    /// same shape the island uses — `● 2  ·  ✓ 1`. Used when "Projects shown"
    /// is 0. `summary` is the VoiceOver text, since glyphs and digits alone
    /// say nothing out loud.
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
                // Nudge down so glyph center aligns with text center (glyph sits ~1.84pt high otherwise)
                attachment.bounds = NSRect(x: 0, y: -1.84, width: img.size.width, height: img.size.height)
                title.append(NSAttributedString(attachment: attachment))
                if status == .busy { busyAttachments.append(attachment) }
            }
            title.append(NSAttributedString(string: " \(count)", attributes: attributes))
        }

        return (title, busyAttachments, aggregateSummary(statuses: sessions.map { $0.status.rawValue }))
    }

    /// VoiceOver text for the menubar item while it renders project names.
    private func spokenNames(for sessions: [SessionInfo]) -> String {
        let names = disambiguatedNames(for: sessions)
        return sessions.map { names[$0.id] ?? sessionName(for: $0) }.joined(separator: ", ")
    }

    /// The folder a session belongs to, shared with the island's line-1 naming so
    /// the two surfaces agree on it. See `sessionFolderName`.
    private func sessionName(for session: SessionInfo) -> String {
        sessionFolderName(for: session)
    }

    // Several live sessions can share one project folder, which would otherwise
    // render as identical rows. Only names that actually collide get a short
    // suffix — the session's server title when it has one, otherwise the tail of
    // its id — so a unique folder name stays clean.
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
        // One shared "display title" — same cleaning the island's title field
        // gets, so the two surfaces never disagree about what a title is.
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

    /// How a status becomes a mark. `symbol` is `nil` for `.busy`: its mark is not an SF Symbol any
    /// more, it is the ring (`IslandRing`) that the island, the menubar and the dropdown all draw —
    /// the same mark, from the same construction. The colour is still resolved here, and `.busy` reads
    /// `IslandRing.runningTint`, so a status still becomes a colour in one place per surface.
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
        // The running mark: the same ring the island draws, rendered as an image because a title
        // attachment and a menu item cannot host a view. Its canvas is the check-circle's image box at
        // this point size — the box the attachment's bounds and baseline nudge are computed against —
        // and its outer edge lands on that circle's measured ink, so a busy entry is neither a
        // different size nor a different shape from the idle one beside it.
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
            // The same ring the menubar's title and the island draw, as a menu-item image.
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
        let trimmedTitle = (title ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        let body = (showSessionTitles && !trimmedTitle.isEmpty) ? trimmedTitle : statusWord
        // Which surface carries the reminder is a chain, not two independent
        // switches: the bubble when it is on, otherwise the island, otherwise
        // nothing (the system notification from SessionMonitor still lands).
        // The icon bounce exists only to draw the eye to the bubble, so with the
        // bubble off it would point at nothing; gating it here keeps the two from
        // ever disagreeing.
        if bubbleEnabled {
            bounceIcon()
            // **A hidden item is passed as no anchor, deliberately.** With the island on there is no icon to
            // hang the bubble under, and asking a hidden item's button for its window is asking for `nil` on
            // some macOS versions and for a rect that is not on screen on others — so the app says which
            // case it is instead: no anchor makes `StatusBubble` place the bubble at every configured
            // position (default `topCenter`), i.e. under the island, on every screen.
            bubble.show(anchor: statusItem.isVisible ? statusItem.button : nil, title: name, body: body, color: color, symbol: symbol, background: bubbleColor.color, positions: Array(bubblePositions), seconds: TimeInterval(bubbleSeconds)) { [weak self] in
                self?.monitor.focusSession(pid: pid)
            }
        } else if islandEnabled {
            // The island takes over: it opens itself on the transition and folds
            // back after the same number of seconds the bubble would have stayed
            // up, so the two surfaces read as one reminder at two durations. The
            // island is a `@MainActor` type and this runs on the transition
            // callback, so the push hops explicitly — the same shape as `render`'s
            // island push.
            let kind: IslandAlertKind = status == .waiting ? .waiting : .ready
            let seconds = TimeInterval(bubbleSeconds)
            // The island arms on the **session id**, not the folder: two sessions can share a directory,
            // and a folder-name key would let one's answer retract the other's alert.
            Task { @MainActor [island] in
                island?.alert(sessionID: reminder.sessionID, kind: kind, pid: pid, seconds: seconds)
            }
        }
        // "Alert sound" is its own setting and is not owned by either surface: it
        // rings whenever one of them is going to show something. `.off` is the
        // default, so a user who never picked a sound is unaffected.
        if bubbleEnabled || islandEnabled {
            playAlert()
        }
    }

    /// The reason for a reminder is gone: the user answered the prompt, or the session went back to work
    /// (`SessionMonitor.onDismiss`, which fires for exactly those two, plus a session that disappears).
    /// The two surfaces are keyed differently because they are two different scopes: the bubble is one
    /// bubble per folder, so it dismisses by the folder's display name; the island's alert is about one
    /// session, so it retracts by the session id the reminder names.
    private func dismissReminders(_ reminder: SessionReminder) {
        bubble.dismiss(ifShowing: displayName(for: reminder.projectDir))
        // The island retracts its own way: it hands the card back to its hover machine rather than folding
        // it (an unattended card closes on the ordinary hover deadline, a card the user is pointing at
        // stays up), and it only touches a panel whose armed alert is this session's. It is a `@MainActor`
        // type and this runs on the monitor's callback, so the push hops explicitly — the same shape as
        // the alert push in `showBubble`.
        Task { @MainActor [island] in island?.dismissAlert(sessionID: reminder.sessionID) }
    }

    private func bounceIcon() {
        // No icon, no bounce: the bounce exists only to point at the bubble anchored to the status
        // item, and while the island is on there is no status item on screen.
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

    /// The island card's gear, while the menubar item is hidden: drop the dropdown `menu` at the
    /// pointer. `in: nil` is screen coordinates and the pointer is on the gear when this fires, so the
    /// menu opens at the click; re-anchoring it to a view would put it in the wrong place.
    ///
    /// No `NSApp.activate(ignoringOtherApps:)`: the app is `.accessory` and the island panel is
    /// deliberately non-activating, and never pulling focus away from the terminal is a standing
    /// invariant here. A pop-up menu from a mouse-down in our own window tracks without activation —
    /// this is the deliberate choice, not an oversight, if a later report says the menu "doesn't
    /// highlight".
    ///
    /// Everything else that must happen as the menu opens (`collapse` every island, `stopPulsing`,
    /// the forced refresh) is already in `menuWillOpen`; the panel's own hover latch keeps the card
    /// from re-opening under the pointer after the menu closes. `menu` is both `statusItem.menu` and
    /// the object popped up here, which is safe because the item is hidden and a pop-up menu is
    /// modal — it cannot be open twice.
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
