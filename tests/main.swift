import AppKit
import Foundation


var failures = 0
var checks = 0

func check(_ name: String, _ passed: Bool, _ detail: @autoclosure () -> String = "") {
    checks += 1
    if passed {
        print("PASS  \(name)")
    } else {
        failures += 1
        let note = detail()
        print("FAIL  \(name)\(note.isEmpty ? "" : " — \(note)")")
    }
}

func form(_ id: String, arrival: UInt64) -> PendingQuestion {
    PendingQuestion(id: id, sessionID: "ses_1", fields: [], answerable: true,
                    payload: "p", arrival: arrival)
}

func headResult(_ queues: [[PendingQuestion]], hidden: Set<String>) -> (id: String?, count: Int) {
    let head = islandQuestionHead(in: queues, hidden: hidden)
    return (head.form?.id, head.count)
}

do {
    let result = headResult([], hidden: [])
    check("empty queues ask nothing and count nothing", result.id == nil && result.count == 0,
          "got id \(String(describing: result.id)), count \(result.count)")
}

do {
    let rows = [[form("frm_late", arrival: 5)], [form("frm_early", arrival: 2), form("frm_mid", arrival: 3)]]
    let result = headResult(rows, hidden: [])
    check("oldest arrival takes the card across rows", result.id == "frm_early",
          "got \(String(describing: result.id))")
    check("no hidden form counts every pending form", result.count == 3, "got \(result.count)")
}

do {
    let rows = [[form("frm_a", arrival: 1), form("frm_b", arrival: 2)]]
    let result = headResult(rows, hidden: ["frm_a"])
    check("hiding the oldest of a row offers the next in that row", result.id == "frm_b",
          "got \(String(describing: result.id))")
    check("the hidden form is not counted", result.count == 1, "got \(result.count)")
}

do {
    let rows = [[form("frm_a", arrival: 1)], [form("frm_b", arrival: 2)]]
    let result = headResult(rows, hidden: ["frm_a"])
    check("hiding the oldest overall offers the next oldest, in another row", result.id == "frm_b",
          "got \(String(describing: result.id))")
    check("the hidden form leaves the other row's count alone", result.count == 1, "got \(result.count)")
}

do {
    let rows = [[form("frm_a", arrival: 1), form("frm_b", arrival: 2)]]
    let result = headResult(rows, hidden: ["frm_b"])
    check("hiding a later form keeps the oldest on the card", result.id == "frm_a",
          "got \(String(describing: result.id))")
    check("a hidden later form is not counted", result.count == 1, "got \(result.count)")
}

do {
    let rows = [[form("frm_a", arrival: 1)], [form("frm_b", arrival: 2)]]
    let result = headResult(rows, hidden: ["frm_gone"])
    check("an absent hidden id leaves the head alone", result.id == "frm_a",
          "got \(String(describing: result.id))")
    check("an absent hidden id leaves the count alone", result.count == 2, "got \(result.count)")
}

do {
    let rows = [[form("frm_a", arrival: 1), form("frm_b", arrival: 2)], [form("frm_c", arrival: 3)]]
    let result = headResult(rows, hidden: ["frm_a", "frm_b"])
    check("a second Hide leaves the first hidden form out of the queue", result.id == "frm_c",
          "got \(String(describing: result.id))")
    check("only the forms the card may still show are counted", result.count == 1, "got \(result.count)")
}

do {
    let result = headResult([[form("frm_a", arrival: 1)]], hidden: ["frm_a"])
    check("hiding the only form asks nothing", result.id == nil,
          "got \(String(describing: result.id))")
    check("hiding the only form counts nothing", result.count == 0, "got \(result.count)")
}

// MARK: - Prompt cache

do {
    check("no prompt tokens has no cache ratio", promptCacheFraction(input: 0, cacheRead: 0) == nil)
    check("all prompt tokens cached is 100%", promptCacheFraction(input: 0, cacheRead: 100) == 1)
    check("no cached tokens is 0%", promptCacheFraction(input: 100, cacheRead: 0) == 0)
    if let ratio = promptCacheFraction(input: 250, cacheRead: 750) {
        check("ratio is cache read over input plus read", abs(ratio - 0.75) < 1e-9, "got \(ratio)")
    } else {
        check("ratio is cache read over input plus read", false, "got nil")
    }
    check("label has one decimal", promptCacheLabel(0.925) == "Cache 92.5%", "got \(promptCacheLabel(0.925))")
    check("label keeps a trailing zero", promptCacheLabel(0.92) == "Cache 92.0%", "got \(promptCacheLabel(0.92))")
    check("label clamps above 100%", promptCacheLabel(1.5) == "Cache 100.0%", "got \(promptCacheLabel(1.5))")
}

// MARK: - Reminders


func session(_ id: String, _ status: SessionStatus, dir: String = "/p",
             pid: Int32? = nil, title: String? = nil) -> SessionInfo {
    SessionInfo(id: id, status: status, projectDir: dir, clientPID: pid, sessionTitle: title)
}

func dismissals(_ events: [ReminderEvent]) -> [SessionReminder] {
    events.compactMap { event in
        guard case .dismiss(let reminder) = event else { return nil }
        return reminder
    }
}

func transitions(_ events: [ReminderEvent])
    -> [(kind: SessionStatus, reminder: SessionReminder, pid: Int32?, title: String?)] {
    events.compactMap { event in
        guard case .transition(let kind, let reminder, let pid, let title) = event else { return nil }
        return (kind, reminder, pid, title)
    }
}

do {
    let events = reminderEvents(
        previousStatus: ["ses_a": .waiting, "ses_b": .waiting],
        previousDir: ["ses_a": "/p", "ses_b": "/p"],
        sessions: [session("ses_a", .idle), session("ses_b", .waiting)]
    )
    check("a session that stops waiting is dismissed by its own id, not its folder",
          dismissals(events).map(\.sessionID) == ["ses_a"], "got \(events)")
    check("the other waiting session in the same folder publishes nothing", events.count == 1,
          "got \(events)")
    check("the dismissal still carries the project directory",
          dismissals(events).first?.projectDir == "/p", "got \(events)")
}

do {
    let events = reminderEvents(
        previousStatus: ["ses_a": .waiting],
        previousDir: ["ses_a": "/p"],
        sessions: [session("ses_a", .busy)]
    )
    check("waiting to busy dismisses that session",
          dismissals(events).map(\.sessionID) == ["ses_a"], "got \(events)")
    check("waiting to busy announces nothing", transitions(events).isEmpty, "got \(events)")
}

do {
    let events = reminderEvents(
        previousStatus: ["ses_a": .idle],
        previousDir: ["ses_a": "/p"],
        sessions: [session("ses_a", .busy)]
    )
    check("idle to busy dismisses that session",
          dismissals(events).map(\.sessionID) == ["ses_a"], "got \(events)")
    check("idle to busy announces nothing", transitions(events).isEmpty, "got \(events)")
}

do {
    let events = reminderEvents(
        previousStatus: ["ses_a": .busy],
        previousDir: ["ses_a": "/p"],
        sessions: [session("ses_a", .idle, pid: 4242, title: "Refactor the parser")]
    )
    let announced = transitions(events)
    check("busy to idle announces the ready transition for that session",
          announced.count == 1 && announced[0].kind == .idle
            && announced[0].reminder.sessionID == "ses_a", "got \(events)")
    check("the ready transition carries the session's client pid, which the row mark is spent on",
          announced.first?.pid == 4242, "got \(events)")
    check("the ready transition carries the session's title",
          announced.first?.title == "Refactor the parser", "got \(events)")
    check("busy to idle dismisses nothing", dismissals(events).isEmpty, "got \(events)")
}

do {
    let events = reminderEvents(
        previousStatus: ["ses_a": .idle],
        previousDir: ["ses_a": "/p"],
        sessions: [session("ses_a", .waiting, pid: 4242, title: "Refactor the parser")]
    )
    let announced = transitions(events)
    check("idle to waiting announces the needs-input transition for that session",
          announced.count == 1 && announced[0].kind == .waiting
            && announced[0].reminder.sessionID == "ses_a", "got \(events)")
    check("the needs-input transition carries the session's client pid and title",
          announced.first?.pid == 4242 && announced.first?.title == "Refactor the parser",
          "got \(events)")
    check("idle to waiting dismisses nothing", dismissals(events).isEmpty, "got \(events)")
}

do {
    let events = reminderEvents(
        previousStatus: ["ses_a": .waiting],
        previousDir: ["ses_a": "/p"],
        sessions: [session("ses_a", .idle)]
    )
    check("waiting to idle dismisses that session",
          dismissals(events).map(\.sessionID) == ["ses_a"], "got \(events)")
    check("waiting to idle announces no ready transition", transitions(events).isEmpty, "got \(events)")
}

do {
    let events = reminderEvents(
        previousStatus: ["ses_gone": .busy],
        previousDir: ["ses_gone": "/gone"],
        sessions: [session("ses_here", .idle)]
    )
    check("a vanished session is dismissed by its own id",
          dismissals(events) == [SessionReminder(sessionID: "ses_gone", projectDir: "/gone")],
          "got \(events)")
    check("a vanished session's dismissal is the tick's only event", events.count == 1,
          "got \(events)")
}

do {
    let events = reminderEvents(
        previousStatus: ["ses_gone": .busy, "ses_a": .idle],
        previousDir: ["ses_gone": "/gone", "ses_a": "/p"],
        sessions: [session("ses_a", .waiting)]
    )
    check("a vanished session is dismissed before the visible sessions' events",
          events.count == 2 && dismissals(Array(events.prefix(1))).count == 1
            && transitions(Array(events.suffix(1))).count == 1, "got \(events)")
}

do {
    let events = reminderEvents(
        previousStatus: ["ses_a": .waiting, "ses_b": .busy],
        previousDir: ["ses_a": "/p", "ses_b": "/q"],
        sessions: [session("ses_a", .waiting), session("ses_b", .busy), session("ses_c", .error)]
    )
    check("a session whose status does not change publishes nothing", events.isEmpty, "got \(events)")
}

// MARK: - Bubble layout


do {
    let layout = bubbleLayout(projectName: "acme", statusWord: "Needs input",
                              sessionTitle: "Fix the parser", showTitles: true, islandEnabled: false)
    check("bubble alone names the project", layout.title == "acme", "got \(layout.title)")
    check("bubble alone shows the session title as its body", layout.body == "Fix the parser",
          "got \(String(describing: layout.body))")
    check("bubble alone keeps the two-line card", layout.height == 64, "got \(layout.height)")
}

do {
    let layout = bubbleLayout(projectName: "acme", statusWord: "Ready",
                              sessionTitle: nil, showTitles: true, islandEnabled: false)
    check("bubble alone without a session title falls back to the status word",
          layout.body == "Ready", "got \(String(describing: layout.body))")
}

do {
    let layout = bubbleLayout(projectName: "acme", statusWord: "Ready",
                              sessionTitle: "   ", showTitles: true, islandEnabled: false)
    check("a blank session title falls back to the status word", layout.body == "Ready",
          "got \(String(describing: layout.body))")
}

do {
    let layout = bubbleLayout(projectName: "acme", statusWord: "Needs input",
                              sessionTitle: "Fix the parser", showTitles: false, islandEnabled: false)
    check("titles off keeps the status word", layout.body == "Needs input",
          "got \(String(describing: layout.body))")
}

do {
    let layout = bubbleLayout(projectName: "acme", statusWord: "Needs input",
                              sessionTitle: "Fix the parser", showTitles: true, islandEnabled: true)
    check("with the island also on the bubble still names the project", layout.title == "acme",
          "got \(layout.title)")
    check("with the island also on the bubble drops its body", layout.body == nil,
          "got \(String(describing: layout.body))")
    check("the dropped body shrinks the card to one row", layout.height == 44, "got \(layout.height)")
}

do {
    check("the full card is one width", bubbleCardWidth(compact: false, titleWidth: 30) == 340,
          "got \(bubbleCardWidth(compact: false, titleWidth: 30))")
    check("a short title sits at the compact floor", bubbleCardWidth(compact: true, titleWidth: 30) == 160,
          "got \(bubbleCardWidth(compact: true, titleWidth: 30))")
    check("a compact title widens the card by the chrome",
          bubbleCardWidth(compact: true, titleWidth: 120) == 214,
          "got \(bubbleCardWidth(compact: true, titleWidth: 120))")
    check("a long title stays at the full card's width",
          bubbleCardWidth(compact: true, titleWidth: 400) == 340,
          "got \(bubbleCardWidth(compact: true, titleWidth: 400))")
}

do {
    check("a near-black card reads dark", isDarkCard(NSColor(white: 0.12, alpha: 1)))
    check("a white card reads light", !isDarkCard(.white))
    check("a mid-light grey reads light",
          !isDarkCard(NSColor(deviceRed: 0.6, green: 0.6, blue: 0.6, alpha: 1)))
    check("a mid-dark grey reads dark",
          isDarkCard(NSColor(deviceRed: 0.4, green: 0.4, blue: 0.4, alpha: 1)))
}

do {
    check("island off keeps every configured position",
          bubblePositions([.topCenter], islandEnabled: false) == [.topCenter])
    check("island on drops top center",
          bubblePositions([.topCenter, .topLeft], islandEnabled: true) == [.topLeft])
    check("island on with only top center checked falls back to the bottom right",
          bubblePositions([.topCenter], islandEnabled: true) == [.bottomRight])
    check("island on with nothing checked falls back to the bottom right",
          bubblePositions([], islandEnabled: true) == [.bottomRight])
}

do {
    let response = 0.5
    let damping = 0.45
    let distance = 130.0
    func offset(_ t: Double) -> Double {
        Double(islandDropOffset(elapsed: t, distance: CGFloat(distance),
                                response: response, damping: CGFloat(damping)))
    }
    check("the drop starts the full card height above rest", offset(0) == distance,
          "got \(offset(0))")
    for quarter in [1, 3, 5, 7] {
        let contact = response / 4 * Double(quarter)
        check("quarter period \(quarter) is a contact with the rest frame", abs(offset(contact)) < 0.01,
              "got \(offset(contact))")
    }
    var lowest = distance
    var t = 0.0
    while t <= 2 {
        lowest = min(lowest, offset(t))
        t += 0.001
    }
    check("the card never passes below its rest frame", lowest >= 0, "lowest \(lowest)")
    let firstRebound = offset(response / 2)
    let secondRebound = offset(response)
    let thirdRebound = offset(1.5 * response)
    check("the card rebounds above rest after the fall", firstRebound > 0,
          "got \(firstRebound)")
    check("the rebounds' envelope shrinks",
          thirdRebound > 0 && thirdRebound < secondRebound && secondRebound < firstRebound,
          "first \(firstRebound), second \(secondRebound), third \(thirdRebound)")
    check("the card is at rest by the end of the second response", offset(2 * response) == 0,
          "got \(offset(2 * response))")
    let halfCardPeak = islandDropOffset(elapsed: response / 2, distance: 65,
                                        response: response, damping: damping)
    check("the motion scales with the card's height, not an absolute value",
          abs(halfCardPeak - firstRebound / 2) < 0.01,
          "got \(halfCardPeak) against \(firstRebound / 2)")
    check("a card with no height does not move",
          islandDropOffset(elapsed: 0.1, distance: 0, response: response, damping: damping) == 0)
}

do {
    let hopDuration = 0.28
    let travel = 10.0
    func hop(_ t: Double, travel: Double = 10) -> Double {
        Double(islandHopOffset(elapsed: t, hopDuration: hopDuration, travel: CGFloat(travel)))
    }
    check("a hop starts at the rest frame", hop(0) == 0, "got \(hop(0))")
    check("a hop is fully down at its midpoint", abs(hop(hopDuration / 2) - travel) < 0.001,
          "got \(hop(hopDuration / 2))")
    check("a hop returns to rest by its end", hop(hopDuration) == 0, "got \(hop(hopDuration))")
    check("outside the hop window the card is at rest",
          hop(-0.01) == 0 && hop(hopDuration + 0.01) == 0 && hop(0.5) == 0)
    var lowest = 0.0
    var highest = 0.0
    var t = 0.0
    while t <= hopDuration {
        lowest = min(lowest, hop(t))
        highest = max(highest, hop(t))
        t += 0.001
    }
    check("a hop never leaves the rest frame upward", lowest == 0, "lowest \(lowest)")
    check("a hop never passes its travel", highest <= travel, "highest \(highest)")
    check("the hop scales with its travel", hop(hopDuration / 2, travel: 20) == 20,
          "got \(hop(hopDuration / 2, travel: 20))")
    check("a hop with no travel does not move",
          islandHopOffset(elapsed: hopDuration / 2, hopDuration: hopDuration, travel: 0) == 0)
}

do {
    check("a pointer that never rested silences nothing",
          !islandHopStopsOnHover(insideSeconds: nil))
    check("a grazing pointer silences nothing",
          !islandHopStopsOnHover(insideSeconds: 0.29))
    check("a pointer that rested for the dwell silences the hop",
          islandHopStopsOnHover(insideSeconds: 0.3))
    check("one hop lasts 0.09s", islandHopDuration == 0.09, "got \(islandHopDuration)")
}

// MARK: - Context usage

do {
    let noTurn = ContextUsagePresentation(context: nil, warn: 200_000, critical: 400_000)
    check("no context is the unknown band", noTurn.band == .unknown, "got \(noTurn.band)")
    check("no context carries the dropdown's no-turn sentence",
          noTurn.displayText(.percent) == ContextUsagePresentation.noCompletedTurn)
    let noLimit = ContextUsagePresentation(
        context: SessionContext(used: 1_000, limit: nil, fraction: nil),
        warn: 200_000, critical: 400_000)
    check("an unknown limit is the unknown band", noLimit.band == .unknown, "got \(noLimit.band)")
    check("an unknown limit carries its own sentence",
          noLimit.displayText(.percent) == ContextUsagePresentation.unknownLimit)
    let zeroLimit = ContextUsagePresentation(
        context: SessionContext(used: 1_000, limit: 0, fraction: nil),
        warn: 200_000, critical: 400_000)
    check("a non-positive limit reads as unknown", zeroLimit.band == .unknown, "got \(zeroLimit.band)")
}

do {
    func band(_ used: Int) -> ContextBand {
        ContextUsagePresentation(
            context: SessionContext(used: used, limit: 500_000,
                                    fraction: Double(used) / 500_000),
            warn: 200_000, critical: 400_000).band
    }
    check("under the warn count is no band", band(199_999) == .none, "got \(band(199_999))")
    check("the warn count itself is warn", band(200_000) == .warn, "got \(band(200_000))")
    check("the critical count itself is critical", band(400_000) == .critical, "got \(band(400_000))")
    check("only warn and critical are in band",
          ContextBand.warn.inBand && ContextBand.critical.inBand
            && !ContextBand.none.inBand && !ContextBand.unknown.inBand)
    check("out of band draws no glyph",
          ContextBand.none.glyph == nil && ContextBand.unknown.glyph == nil)
}

do {
    let usage = ContextUsagePresentation(
        context: SessionContext(used: 1_234, limit: 32_000, fraction: 0.04),
        warn: 20_000, critical: 28_000)
    check("percent mode is the percent alone", usage.displayText(.percent) == "4%",
          "got \(usage.displayText(.percent))")
    check("tokens mode is the compact pair", usage.displayText(.tokens) == "1.2k / 32k tokens",
          "got \(usage.displayText(.tokens))")
    check("both modes join on the middot",
          usage.displayText(.both) == "1.2k / 32k tokens · 4%", "got \(usage.displayText(.both))")
}

do {
    check("compact tokens below a thousand are exact", compactTokens(999) == "999")
    check("compact tokens round to one decimal of a thousand", compactTokens(1_234) == "1.2k",
          "got \(compactTokens(1_234))")
    check("a whole thousand drops the decimal", compactTokens(32_000) == "32k",
          "got \(compactTokens(32_000))")
    check("a whole million drops the decimal", compactTokens(1_000_000) == "1M",
          "got \(compactTokens(1_000_000))")
    check("a part million keeps one decimal", compactTokens(1_500_000) == "1.5M",
          "got \(compactTokens(1_500_000))")
}

// MARK: - Time labels

do {
    check("no minutes is zero minutes", durationText(minutes: 0) == "0m")
    check("under an hour is minutes", durationText(minutes: 12) == "12m")
    check("a whole hour drops the minutes", durationText(minutes: 60) == "1h")
    check("hours and minutes join", durationText(minutes: 336) == "5h36m",
          "got \(durationText(minutes: 336))")
}

do {
    check("no update stamp shows nothing",
          formatStampLabel(updatedMS: 0, createdMS: 1_000_000, nowMS: 2_000_000) == "")
    check("an update equal to the creation shows nothing",
          formatStampLabel(updatedMS: 1_000_000, createdMS: 1_000_000, nowMS: 2_000_000) == "")
    check("an update within a minute of creation shows nothing",
          formatStampLabel(updatedMS: 1_059_999, createdMS: 1_000_000, nowMS: 2_000_000) == "")
    check("the first minute after an update reads now",
          formatStampLabel(updatedMS: 1_060_000, createdMS: 1_000_000, nowMS: 1_060_000) == "now")
    check("a later update reads its own age",
          formatStampLabel(updatedMS: 1_060_000, createdMS: 1_000_000,
                           nowMS: 1_060_000 + 3 * 60_000) == "3m")
}

// MARK: - Session identity

do {
    check("a folder is the directory's last path component",
          sessionFolderName(for: SessionInfo(id: "ses_1", status: .idle,
                                             projectDir: "/Users/photon/dev/acme")) == "acme")
    check("no directory falls back to the id tail",
          sessionFolderName(for: SessionInfo(id: "ses_a1b2c3", status: .idle, projectDir: "")) == "a1b2c3",
          "got \(sessionFolderName(for: SessionInfo(id: "ses_a1b2c3", status: .idle, projectDir: "")))")
    check("the root directory is no folder name",
          sessionFolderName(for: SessionInfo(id: "ses_a1b2c3", status: .idle, projectDir: "/")) == "a1b2c3")
    check("no id either is the session fallback",
          sessionFolderName(for: SessionInfo(id: "", status: .idle, projectDir: "")) == "session")
}

do {
    check("a title's whitespace runs collapse to single spaces",
          flattenedSessionTitle(SessionInfo(id: "s", status: .idle, projectDir: "/p",
                                            sessionTitle: "  Fix\n the\tparser ")) == "Fix the parser")
    check("a blank title is no title",
          flattenedSessionTitle(SessionInfo(id: "s", status: .idle, projectDir: "/p",
                                            sessionTitle: " \n\t ")) == nil)
    check("no title is no title",
          flattenedSessionTitle(SessionInfo(id: "s", status: .idle, projectDir: "/p")) == nil)
}

// MARK: - Form fields

func formField(_ key: String, _ kind: QuestionFieldKind, _ options: [QuestionOption]) -> QuestionField {
    QuestionField(key: key, body: key, required: false, kind: kind, options: options,
                  defaultAnswer: nil)
}

let optionA = QuestionOption(value: "a", label: "A", detail: nil, isOther: false, flag: nil)
let optionB = QuestionOption(value: "b", label: "B", detail: nil, isOther: false, flag: nil)
let optionOther = QuestionOption(value: "", label: islandQuestionOtherLabel, detail: nil,
                                 isOther: true, flag: nil)
let optionTrue = QuestionOption(value: "true", label: "Yes", detail: nil, isOther: false, flag: true)
let optionFalse = QuestionOption(value: "false", label: "No", detail: nil, isOther: false, flag: false)

do {
    let text = formField("f", .text, [optionA, optionOther])
    check("a picked option draws the rows", !text.showsTextEntry(answer: .text("a")))
    check("a typed answer that is not an option draws the text field",
          text.showsTextEntry(answer: .text("typed")))
    check("nothing picked draws the rows", !text.showsTextEntry(answer: nil))
    check("a free-text-only field draws the text field at once",
          formField("f", .text, [optionOther]).showsTextEntry(answer: nil))
    check("a list field never draws the text field",
          !formField("f", .list, [optionA, optionOther]).showsTextEntry(answer: .text("typed")))
    check("a field with no Other row never draws the text field",
          !formField("f", .text, [optionA]).showsTextEntry(answer: .text("typed")))
}

do {
    let text = formField("f", .text, [optionA])
    check("a text answer selects its own value", text.isSelected(optionA, answer: .text("a")))
    check("a text answer selects nothing else", !text.isSelected(optionB, answer: .text("a")))
    check("a list answer selects each carried value",
          text.isSelected(optionA, answer: .list(["a", "b"])) && text.isSelected(optionB, answer: .list(["a", "b"])))
    check("a list answer selects nothing outside it", !text.isSelected(optionB, answer: .list(["a"])))
    let flag = formField("f", .flag, [optionTrue, optionFalse])
    check("a boolean answer selects the matching flag",
          flag.isSelected(optionTrue, answer: .flag(true)) && !flag.isSelected(optionFalse, answer: .flag(true)))
    check("the Other row is never selected", !text.isSelected(optionOther, answer: .text("")))
}

func formJson(_ fields: [[String: Any]]) -> PendingQuestion? {
    pendingQuestion(from: ["id": "frm_1", "sessionID": "ses_1", "fields": fields])
}

func fieldJson(_ type: String, options: [[String: Any]] = [], _ extra: [String: Any] = [:]) -> [String: Any] {
    var field: [String: Any] = ["key": "k", "type": type, "options": options]
    for (key, value) in extra { field[key] = value }
    return field
}

func optionJson(_ value: String, label: String? = nil) -> [String: Any] {
    var option: [String: Any] = ["value": value]
    if let label { option["label"] = label }
    return option
}

do {
    let field = formJson([fieldJson("string", options: [optionJson("a"), optionJson("b")])])?.fields.first
    check("an absent custom flag leaves the Other row", field?.options.last?.isOther == true,
          "got \(String(describing: field?.options))")
    check("an absent custom flag counts the server's options first",
          field?.options.count == 3, "got \(String(describing: field?.options.count))")
    let refused = formJson([fieldJson("string", options: [optionJson("a")], ["custom": false])])?.fields.first
    check("an explicit false refuses the Other row", refused?.options.last?.isOther == false)
    let emptyRefused = formJson([fieldJson("string", options: [], ["custom": false])])?.fields.first
    check("a free-text field with custom refused cannot be drawn", emptyRefused?.kind == .unsupported,
          "got \(String(describing: emptyRefused?.kind))")
    let list = formJson([fieldJson("multiselect", options: [optionJson("a")])])?.fields.first
    check("a multiselect gets the Other row too",
          list?.kind == .list && list?.options.last?.isOther == true)
}

do {
    check("a missing default is no default",
          formJson([fieldJson("string", options: [optionJson("a")])])?.fields.first?.defaultAnswer == nil)
    check("a default in the field's own shape is carried",
          formJson([fieldJson("string", options: [optionJson("a")], ["default": "a"])])?
            .fields.first?.defaultAnswer == .text("a"))
    check("a default in the wrong shape is no default",
          formJson([fieldJson("string", options: [optionJson("a")], ["default": 3])])?
            .fields.first?.defaultAnswer == nil)
    check("a boolean default is a flag",
          formJson([fieldJson("boolean", options: [], ["default": true])])?
            .fields.first?.defaultAnswer == .flag(true))
    check("a list default is a list",
          formJson([fieldJson("multiselect", options: [optionJson("a")], ["default": ["a"]])])?
            .fields.first?.defaultAnswer == .list(["a"]))
}

do {
    check("a number field is named, not dropped",
          formJson([fieldJson("number", options: [])])?.fields.first?.kind == .unsupported)
    check("an external field is named, not dropped",
          formJson([fieldJson("external", options: [])])?.fields.first?.kind == .unsupported)
    check("a form with an unsupported field is not answerable",
          formJson([fieldJson("string", options: [optionJson("a")]),
                    fieldJson("number", options: [])])?.answerable == false)
    check("a form whose fields are all drawable is answerable",
          formJson([fieldJson("string", options: [optionJson("a")])])?.answerable == true)
    let heading = formJson([fieldJson("string", options: [],
                                     ["description": "  Which\n branch? ", "title": "Branch"])])?
        .fields.first?.body
    check("the description wins and its whitespace collapses", heading == "Which branch?",
          "got \(String(describing: heading))")
    let titleOnly = formJson([fieldJson("string", options: [], ["title": "Branch"])])?.fields.first?.body
    check("without a description the title is the heading", titleOnly == "Branch")
    let keyOnly = formJson([fieldJson("string", options: [])])?.fields.first?.body
    check("without either the key is the heading", keyOnly == "k")
    check("a field without a key drops out",
          formJson([["type": "string", "options": []]]) == nil)
    check("a form with no fields is no form",
          formJson([["type": "number"]]) == nil)
}

// MARK: - Reminder kinds

do {
    let events = reminderEvents(
        previousStatus: ["a": .idle, "b": .waiting, "c": .busy, "d": .error, "e": .idle],
        previousDir: ["a": "/p", "b": "/p", "c": "/p", "d": "/p", "e": "/p"],
        sessions: [session("a", .waiting), session("b", .idle), session("c", .idle),
                   session("d", .busy), session("e", .busy)]
    )
    let kinds = transitions(events).map(\.kind)
    check("a transition is only ever waiting or idle", Set(kinds).isSubset(of: [.waiting, .idle]),
          "got \(kinds)")
}

// MARK: - Terminal host detection

let ghostty = "/Applications/Ghostty.app/Contents/MacOS/ghostty"

func proc(_ pid: Int32, _ ppid: Int32, tty: String = "??", comm: String = "/usr/bin/some") -> TerminalProcess {
    TerminalProcess(pid: pid, ppid: ppid, tty: tty, comm: comm)
}

do {
    let chain = [
        proc(100, 90, tty: "ttys001", comm: "/opt/homebrew/bin/opencode"),
        proc(90, 80, tty: "ttys001", comm: "/bin/zsh"),
        proc(80, 1, comm: ghostty),
        proc(1, 0, comm: "/sbin/launchd")
    ]
    check("an unknown client is nil",
          terminalHostAppPID(clientPID: 9, processes: chain, paneState: nil) == nil)
    check("a chain outside tmux reaches the terminal application",
          terminalHostAppPID(clientPID: 100, processes: chain, paneState: nil) == 80,
          "got \(String(describing: terminalHostAppPID(clientPID: 100, processes: chain, paneState: nil)))")
}

do {
    let chain = [
        proc(100, 90, comm: "/opt/homebrew/bin/opencode"),
        proc(90, 80, comm: "/bin/zsh"),
        proc(80, 1, comm: "/sbin/launchd")
    ]
    check("a chain outside tmux that never reaches an application is nil",
          terminalHostAppPID(clientPID: 100, processes: chain, paneState: nil) == nil)
}

do {
    let chain = [
        proc(100, 90, tty: "ttys001", comm: "/opt/homebrew/bin/opencode"),
        proc(90, 80, tty: "ttys001", comm: "/bin/zsh"),
        proc(80, 1, comm: "/opt/homebrew/bin/tmux"),
        proc(200, 190, tty: "ttys002", comm: "/opt/homebrew/bin/tmux"),
        proc(190, 180, tty: "ttys002", comm: "/bin/zsh"),
        proc(180, 1, comm: ghostty)
    ]
    func pane(_ paneActive: Bool, _ windowActive: Bool, _ attached: Int,
              _ tty: String?) -> TmuxPaneState {
        TmuxPaneState(paneActive: paneActive, windowActive: windowActive,
                      attachedClients: attached, clientTTY: tty)
    }
    check("the host resolves even when the pane is not the active pane",
          terminalHostAppPID(clientPID: 100, processes: chain,
                             paneState: pane(false, true, 1, "ttys002")) == 180)
    check("the host resolves even in a non-active window",
          terminalHostAppPID(clientPID: 100, processes: chain,
                             paneState: pane(true, false, 1, "ttys002")) == 180)
    check("the host resolves with no attached client",
          terminalHostAppPID(clientPID: 100, processes: chain,
                             paneState: pane(true, true, 0, "ttys002")) == 180)
    check("a tmux pane without an answer from tmux is nil",
          terminalHostAppPID(clientPID: 100, processes: chain, paneState: nil) == nil)
    check("a pane with no attached client tty is nil",
          terminalHostAppPID(clientPID: 100, processes: chain,
                             paneState: pane(true, true, 1, nil)) == nil)
    check("a pane whose client tty no process holds is nil",
          terminalHostAppPID(clientPID: 100, processes: chain,
                             paneState: pane(true, true, 1, "ttys009")) == nil)
    check("a showing pane resolves the app through the attached client's chain",
          terminalHostAppPID(clientPID: 100, processes: chain,
                             paneState: pane(true, true, 1, "ttys002")) == 180,
          "got \(String(describing: terminalHostAppPID(clientPID: 100, processes: chain, paneState: pane(true, true, 1, "ttys002"))))")
    check("showing needs the active pane, the active window and an attached client",
          tmuxPaneShows(pane(true, true, 1, nil)))
    check("an inactive pane is not showing", !tmuxPaneShows(pane(false, true, 1, nil)))
    check("a non-active window is not showing", !tmuxPaneShows(pane(true, false, 1, nil)))
    check("a pane with no attached client is not showing", !tmuxPaneShows(pane(true, true, 0, nil)))
    check("tmux answering nothing is not showing", !tmuxPaneShows(nil))
    // The watcher's one-spawn answer arrives with a trailing newline; a space-only split would
    // leave "1\n" on the attached-clients field and read the showing answer as not showing.
    check("a showing display-message answer parses with its trailing newline",
          tmuxPaneShows(displayMessage: "1 1 1\n"))
    check("an inactive window in the display-message answer is not showing",
          !tmuxPaneShows(displayMessage: "1 0 1\n"))
    check("no attached client in the display-message answer is not showing",
          !tmuxPaneShows(displayMessage: "1 1 0\n"))
    check("a short display-message answer is not showing",
          !tmuxPaneShows(displayMessage: "1 1\n"))
}

do {
    let chain = [
        proc(100, 90, tty: "ttys001", comm: "/opt/homebrew/bin/opencode"),
        proc(80, 1, comm: "/opt/homebrew/bin/tmux"),
        proc(200, 190, tty: "ttys002", comm: "/opt/homebrew/bin/tmux"),
        proc(190, 1, tty: "ttys002", comm: "/bin/zsh")
    ]
    check("a showing pane whose attached client never reaches an application is nil",
          terminalHostAppPID(clientPID: 100, processes: chain,
                             paneState: TmuxPaneState(paneActive: true, windowActive: true,
                                                      attachedClients: 1, clientTTY: "ttys002")) == nil)
}

do {
    let inside = [
        proc(100, 90, tty: "ttys001", comm: "/opt/homebrew/bin/opencode"),
        proc(90, 80, tty: "ttys001", comm: "/bin/zsh"),
        proc(80, 1, comm: "/opt/homebrew/bin/tmux")
    ]
    let outside = [
        proc(100, 90, tty: "ttys001", comm: "/opt/homebrew/bin/opencode"),
        proc(90, 80, tty: "ttys001", comm: "/bin/zsh"),
        proc(80, 1, comm: "/sbin/launchd")
    ]
    check("a client in a tmux pane is a tmux client", isTmuxClient(100, processes: inside))
    check("a client outside tmux is not a tmux client", !isTmuxClient(100, processes: outside))
}

do {
    let outside = [
        proc(100, 90, tty: "ttys001", comm: "/opt/homebrew/bin/opencode"),
        proc(90, 80, tty: "ttys001", comm: "/bin/zsh"),
        proc(80, 1, comm: ghostty)
    ]
    let inside = [
        proc(100, 90, tty: "ttys001", comm: "/opt/homebrew/bin/opencode"),
        proc(90, 80, tty: "ttys001", comm: "/bin/zsh"),
        proc(80, 1, comm: "/opt/homebrew/bin/tmux"),
        proc(200, 190, tty: "ttys002", comm: "/opt/homebrew/bin/tmux"),
        proc(190, 180, tty: "ttys002", comm: "/bin/zsh"),
        proc(180, 1, comm: ghostty)
    ]
    let showing = TmuxPaneState(paneActive: true, windowActive: true,
                                attachedClients: 1, clientTTY: "ttys002")
    check("the fold never claims a session outside tmux",
          terminalHostAppForFold(clientPID: 100, processes: outside, paneState: showing) == nil)
    check("the fold answers the app for a tmux pane that is showing",
          terminalHostAppForFold(clientPID: 100, processes: inside, paneState: showing) == 180,
          "got \(String(describing: terminalHostAppForFold(clientPID: 100, processes: inside, paneState: showing)))")
    let hidden = TmuxPaneState(paneActive: true, windowActive: false,
                               attachedClients: 1, clientTTY: "ttys002")
    check("the fold is nil for a pane tmux is not showing",
          terminalHostAppForFold(clientPID: 100, processes: inside, paneState: hidden) == nil)
}

do {
    let cycle = [
        proc(100, 101, comm: "/opt/homebrew/bin/opencode"),
        proc(101, 100, comm: "/bin/zsh")
    ]
    check("a ppid cycle terminates and answers nil",
          terminalHostAppPID(clientPID: 100, processes: cycle, paneState: nil) == nil)
}

do {
    func chain(appAt index: Int) -> [TerminalProcess] {
        var rows: [TerminalProcess] = []
        for i in 0..<40 {
            rows.append(proc(Int32(1000 + i), i == 39 ? Int32(1) : Int32(1001 + i),
                             comm: i == index ? ghostty : "/usr/bin/some"))
        }
        rows.append(proc(1, 0, comm: "/sbin/launchd"))
        return rows
    }
    check("the walk reaches an application inside its 32-hop cap",
          terminalHostAppPID(clientPID: 1000, processes: chain(appAt: 31), paneState: nil) == 1031)
    check("the walk stops at its 32-hop cap",
          terminalHostAppPID(clientPID: 1000, processes: chain(appAt: 35), paneState: nil) == nil)
}

// MARK: - Alert hold

let holdNow = Date(timeIntervalSince1970: 1_000_000)

func held(_ armed: TimeInterval, _ requested: TimeInterval, minimum: TimeInterval = 2) -> Date? {
    shortenedHold(armed: holdNow.addingTimeInterval(armed), now: holdNow,
                  requested: requested, minimum: minimum)
}

do {
    check("a first cut shortens the hold", held(10, 2) == holdNow.addingTimeInterval(2),
          "got \(String(describing: held(10, 2)))")
    check("a request landing later than the armed deadline is ignored", held(10, 20) == nil)
    check("a request equal to what remains is ignored", held(2, 2) == nil)
    check("the minimum is a floor under a tiny request",
          held(10, 0.2) == holdNow.addingTimeInterval(2),
          "got \(String(describing: held(10, 0.2)))")
    check("a hold already shorter than the request keeps its value", held(1, 2) == nil)
}

print(failures == 0 ? "\(checks) checks passed" : "\(failures) of \(checks) checks failed")
exit(failures == 0 ? 0 : 1)
