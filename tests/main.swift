import AppKit
import Foundation

// The pure seams under the island's surfaces, in one runner:
// 1. the head selection of the card's question queue (Models.swift's `islandQuestionHead`): rows in
//    ranked order, arrival order within and across them, and the form the user hid;
// 2. the reminders a tick publishes (Models.swift's `reminderEvents`): which session each dismissal and
//    transition is about, and the order they fire in;
// 3. the bubble's card content (Models.swift's `bubbleLayout`): the text each surface shows and the
//    height that follows from it;
// 4. the unprompted card's drop (Models.swift's `islandDropOffset`): where the frame starts, that it
//    never passes below rest, and that each rebound is smaller until the envelope settles it;
// 5. the alert card's hop (Models.swift's `islandHopOffset`): rest at both ends, the travel at the
//    midpoint, and no displacement outside the hop window; plus the pointer dwell that silences it
//    (`islandHopStopsOnHover`) and the hop's duration.
// The panel's samplers, the entry clamp, the hop's pause and its stop paths are not compiled here; see
// test.sh.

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

// 1. Nothing pending.
do {
    let result = headResult([], hidden: [])
    check("empty queues ask nothing and count nothing", result.id == nil && result.count == 0,
          "got id \(String(describing: result.id)), count \(result.count)")
}

// 2. No hidden form: the oldest arrival across rows wins, and every form counts.
do {
    let rows = [[form("frm_late", arrival: 5)], [form("frm_early", arrival: 2), form("frm_mid", arrival: 3)]]
    let result = headResult(rows, hidden: [])
    check("oldest arrival takes the card across rows", result.id == "frm_early",
          "got \(String(describing: result.id))")
    check("no hidden form counts every pending form", result.count == 3, "got \(result.count)")
}

// 3. The hidden form is the oldest of its row: the next one in that row takes the card.
do {
    let rows = [[form("frm_a", arrival: 1), form("frm_b", arrival: 2)]]
    let result = headResult(rows, hidden: ["frm_a"])
    check("hiding the oldest of a row offers the next in that row", result.id == "frm_b",
          "got \(String(describing: result.id))")
    check("the hidden form is not counted", result.count == 1, "got \(result.count)")
}

// 4. The hidden form is the oldest overall, in another row than the one that must take over.
do {
    let rows = [[form("frm_a", arrival: 1)], [form("frm_b", arrival: 2)]]
    let result = headResult(rows, hidden: ["frm_a"])
    check("hiding the oldest overall offers the next oldest, in another row", result.id == "frm_b",
          "got \(String(describing: result.id))")
    check("the hidden form leaves the other row's count alone", result.count == 1, "got \(result.count)")
}

// 5. A non-oldest form is hidden: the oldest still wins, and the hidden one is not counted.
do {
    let rows = [[form("frm_a", arrival: 1), form("frm_b", arrival: 2)]]
    let result = headResult(rows, hidden: ["frm_b"])
    check("hiding a later form keeps the oldest on the card", result.id == "frm_a",
          "got \(String(describing: result.id))")
    check("a hidden later form is not counted", result.count == 1, "got \(result.count)")
}

// 6. A hidden id that is pending nowhere changes nothing.
do {
    let rows = [[form("frm_a", arrival: 1)], [form("frm_b", arrival: 2)]]
    let result = headResult(rows, hidden: ["frm_gone"])
    check("an absent hidden id leaves the head alone", result.id == "frm_a",
          "got \(String(describing: result.id))")
    check("an absent hidden id leaves the count alone", result.count == 2, "got \(result.count)")
}

// 7. Two forms hidden: neither returns, and the third takes the card.
do {
    let rows = [[form("frm_a", arrival: 1), form("frm_b", arrival: 2)], [form("frm_c", arrival: 3)]]
    let result = headResult(rows, hidden: ["frm_a", "frm_b"])
    check("a second Hide leaves the first hidden form out of the queue", result.id == "frm_c",
          "got \(String(describing: result.id))")
    check("only the forms the card may still show are counted", result.count == 1, "got \(result.count)")
}

// 8. Hiding the only pending form leaves nothing to ask.
do {
    let result = headResult([[form("frm_a", arrival: 1)]], hidden: ["frm_a"])
    check("hiding the only form asks nothing", result.id == nil,
          "got \(String(describing: result.id))")
    check("hiding the only form counts nothing", result.count == 0, "got \(result.count)")
}

// MARK: - Prompt cache

// The ratio is one assistant turn's read over input+read.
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

// Every dismissal and transition names the session it is about. Two sessions in one folder are two
// independent reminders, so the folder is carried beside the id and never stands in for it.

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

// 1. The defect: two sessions in one folder, one stops waiting. Only that session's reminder is
//    dismissed; the other's stays armed.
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

// 2. Waiting → busy: the prompt was answered and the agent went back to work.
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

// 3. Idle → busy: the user started a new turn, so the ready reminder is stale.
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

// 4. Busy → idle: the ready reminder, about that session, and carrying the row the island marks and
//    the title the bubble shows.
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

// 5. Idle → waiting: the needs-input reminder, about that session.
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

// 6. Waiting → idle: the reminder is retracted, and no ready reminder replaces it — the session was
//    already waiting for the user, so going idle is the answer, not news.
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

// 7. A session that left the list: dismissed by its id, carrying the directory it was last seen in.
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

// 8. Order: the vanished sessions first, then the visible ones in the monitor's order.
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

// 9. No status change: nothing is published at all.
do {
    let events = reminderEvents(
        previousStatus: ["ses_a": .waiting, "ses_b": .busy],
        previousDir: ["ses_a": "/p", "ses_b": "/q"],
        sessions: [session("ses_a", .waiting), session("ses_b", .busy), session("ses_c", .error)]
    )
    check("a session whose status does not change publishes nothing", events.isEmpty, "got \(events)")
}

// MARK: - Bubble layout

// The bubble is the primary surface only while the island is off. With the island also on the bubble is
// the small marker beside it: the island's rows already name the session, so the card drops its body
// line and shrinks to one row.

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

// The compact card hugs its title: the icon, both gaps and the ✕ clearance plus the text, clamped
// between a readable floor and the full card's width.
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

// One luminance rule for the card's ink: the label colors and the hairline edge must never disagree
// about which way the card reads.
do {
    check("a near-black card reads dark", isDarkCard(NSColor(white: 0.12, alpha: 1)))
    check("a white card reads light", !isDarkCard(.white))
    check("a mid-light grey reads light",
          !isDarkCard(NSColor(deviceRed: 0.6, green: 0.6, blue: 0.6, alpha: 1)))
    check("a mid-dark grey reads dark",
          isDarkCard(NSColor(deviceRed: 0.4, green: 0.4, blue: 0.4, alpha: 1)))
}

// Placement: the island owns top center, and a configuration left with nothing falls back to the
// bottom-right corner rather than showing no bubble.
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

// Drop motion: the unprompted card's displacement above its rest frame, as the panel samples it
// while the card falls in. Read as points, where 0 is the rest frame's top edge.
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

// Hop motion: the downward displacement of one hop, out from rest and back, sampled by the panel
// while an alert card keeps jumping. Read as points below the rest frame.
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

// The pointer dwell that silences an armed alert's hop, and the hop's per-hop duration.
do {
    check("a pointer that never rested silences nothing",
          !islandHopStopsOnHover(insideSeconds: nil))
    check("a grazing pointer silences nothing",
          !islandHopStopsOnHover(insideSeconds: 0.29))
    check("a pointer that rested for the dwell silences the hop",
          islandHopStopsOnHover(insideSeconds: 0.3))
    check("one hop lasts 0.09s", islandHopDuration == 0.09, "got \(islandHopDuration)")
}

print(failures == 0 ? "\(checks) checks passed" : "\(failures) of \(checks) checks failed")
exit(failures == 0 ? 0 : 1)
