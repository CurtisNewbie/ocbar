**Status:** ready-for-agent

# Shorten the reminder when you are already looking

## Problem Statement

When an OpenCode session moves from working to idle or to waiting, ocbar announces it with the island alert, the bubble, and the alert sound. Sometimes the transition happens in a terminal the user is already watching — the tmux pane showing that session is on screen, in the frontmost terminal application. The reminder then competes with the change the user has just seen happen, and the island card sits at the notch for its full ten seconds.

A former build shortened the island alert's hold in that case, behind an opt-in setting. It was removed because the check cannot be exact for a terminal with several tabs attached to different tmux sessions. The setting is wanted again.

## Solution

With an opt-in setting enabled (default off), ocbar checks, when a reminder is about to announce a transition, whether the session's terminal is already showing that session: the terminal application that hosts the session's tmux client is frontmost, and tmux is showing that client's pane in its active window with a client attached. When both hold, the reminder's holds are cut to 2 seconds: the island alert card and the small bubble marker. The alert sound is unchanged, the pending-question card keeps its own deadline, and a session outside tmux is never shortened.

The same check runs again if the user brings that terminal application forward while the reminder is still up: the holds are cut then, but only if tmux is still showing the pane.

## Repos

- ocbar — base `main`

## User Stories

1. As someone working in a terminal, I want to switch the behaviour on from the menu, so that reminders stop waiting for me when I have already seen the change.
2. As someone who has switched it on, I want the island alert to fold after about two seconds when I am looking at the session's terminal, so that the card does not sit at the notch repeating what I just watched happen.
3. As someone with the bubble also on, I want the bubble's hold cut on the same check, so that the reminder is not announced twice, once briefly and once for ten seconds.
4. As someone with the alert sound on, I want the sound to keep ringing, so that a muted or quiet terminal does not hide the transition entirely.
5. As someone on a laptop with several displays, I want every screen's island card cut together, so that one alert is one decision.
6. As someone with a session in a background tmux window, I do not want its card cut merely because the terminal application is frontmost, so that a reminder about something I am not looking at keeps its full hold.
7. As someone with a session in a non-active split of the visible window, I do not want its card cut, for the same reason.
8. As someone running a terminal without tmux, I do not want the check to claim I am looking, so that my reminders keep their full hold rather than being cut on a guess about which tab is in front.
9. As someone who was in another application when the alert fired, I want the hold cut when I bring the session's terminal forward, so that the card stops nagging once I am actually looking at it.
10. As someone switching back and forth between applications, I want a later activation to never extend a hold, so that the card cannot be kept alive by activity that is not about it.
11. As someone who brings the terminal forward to a different tab attached to another tmux session, I do not want the card cut, so that the check re-asks tmux instead of trusting the application alone.
12. As someone answering a pending question, I want the question card to keep its own fold setting, so that a shortened alert never hides a form the session is blocked on.
13. As someone who dismisses a reminder, I want the remembered terminal application cleared, so that a later alert is never cut by an earlier alert's terminal.
14. As someone who leaves the setting off, I want no extra work and no behaviour change, so that the default costs nothing.
15. As someone who had the former setting switched on, I want my stored preference respected, so that the feature returns enabled for me.
16. As a maintainer, I want the detection logic to be exercisable by the pure test runner, so that the pane, window, attachment and process-walk rules are pinned without spawning processes.
17. As a maintainer, I want the reminder timing rule to be pinned by a pure seam, so that "a shorter request never extends a hold" is asserted rather than re-derived.
18. As a reader of the decision records, I want the restored rule documented where the alert, the reminder chain and the session monitoring are described, so that the next reader knows what the check claims and what it cannot know.
19. As a user toggling the setting, I want the menu item to show the current state and persist it, so that the setting survives relaunch without a config file.

## Implementation Decisions

- **The effect is a shortened hold, not silence.** The island card and the bubble keep showing; both fold after about two seconds instead of the bubble duration. The sound is a separate setting and is not touched.
- **The check has two halves and both must hold.** The application that hosts the session's terminal is the frontmost application, and — for a tmux client — tmux reports the client's pane as the active pane of the active window with at least one client attached. The pane half is load-bearing: every pane shares the application, so the frontmost check alone reads a session in a background window as seen.
- **The detection is the removed implementation restored.** It was a process table (`ps -Ao pid,ppid,tty,comm`), an upward ppid walk, and one tmux query joining `list-panes` (pane tty, active pane, active window, sessions attached) with `list-clients` (client tty for the session). For a tmux client the walk reaches the terminal through the client's tty, because a pane's shell hangs off the daemonized tmux server and its ppid chain never reaches the terminal. The finder is a pure reporting function on the monitor with no stored state; it returns nil for any client it cannot attribute.
- **The pane source may use the binding's recorded pane.** The session monitor's per-client binding now carries the client's tmux pane and socket, recorded by the TUI plugin, which the removed build did not have. When the binding carries a pane it is used directly; otherwise the finder falls back to the tty match. The socket from the binding is passed to the tmux query, so a second server on the machine cannot answer for the wrong one.
- **The check runs when a reminder is about to announce a transition, and again on application activation.** The transition path arms first and resolves second, because the resolution costs process spawns; the answer is remembered as one host application pid for the armed alert. The activation path watches `didActivateApplicationNotification`, and when the activated application is that remembered host it re-runs the full check — frontmost is established by the event, the pane is asked again — before cutting.
- **Only the deadline moves.** A cut request carries the 2-second hold; a hold that is already shorter is kept, and a request that would land later than the armed deadline is ignored, so repeated activations cannot extend a hold. No re-pop, no new rows, no second dismissal path: the island alert still ends only through its one clear path, and the bubble still dismisses through its one path.
- **The question card is out of the rule.** A pending form's card folds on its own setting, never on this hold; a shortened alert may end while the question card stays up, and its row mark leaving with the alert is correct.
- **The check is gated on the setting, read at use time.** With the setting off there is no process table, no tmux spawn, and the activation observer returns immediately. With the setting on and neither the island nor the bubble announcing, the check is skipped.
- **The existing preference key and menu title are reused**: key `ocbar.alertFocusedFold`, menu item "Fold alert when terminal focused", default off, beside the island's own menu entries. A user who had it on keeps it on.
- **The cut reaches every screen's island panel** through the host's existing fan-out, and the bubble through its own hold.
- **The two second value is a fixed constant**, not a preference: it is the point of the check that the transition was seen, and a shorter card only has to be caught out of the corner of an eye.

## Testing Decisions

A good test here feeds a pure function a table of facts and asserts the decision — no process spawns, no tmux, no AppKit — matching the repo's existing pure-seam assertions. Two seams are pre-agreed:

- **The host finder's decision core.** Given the client's pid, a process table (pid, ppid, tty, command), and the tmux pane state (whether the pane is showing, and the attached client's tty), it answers the hosting application's pid or nil. Asserts: an unattributable client is nil; a tmux client whose pane is not the active pane of the active window is nil; one with no attached client is nil; an active, attached pane resolves to the application's pid through the client's tty; a chain that never reaches an application is nil; the walk is bounded.
- **The hold rule.** Given the armed deadline, the current time and a requested hold, it answers the deadline to keep. Asserts: the first request shortens; a request later than the armed deadline is ignored; a request that is not shorter than what remains keeps what remains.

Prior art: the pure assertions the test script already compiles and runs over the model file, including the question-head ordering checks.

The panel and the bubble are not compiled by the test script; their behaviour is verified by the build and the manual pass: the alert and bubble folding together, the uncut background-pane case, the activation cut and its refused case (activation with another tab attached to a different session), and the setting off.

## Required Skills

None beyond the repository's own `AGENTS.md`. `tdd` and `code-review` are the lane's.

## Acceptance Criteria

- [ ] With the setting off, a busy → idle/waiting transition runs no process table and no tmux query, and both holds are the bubble duration.
- [ ] With the setting on and a tmux client whose pane is active, whose window is active and whose session has a client attached, and whose terminal application is frontmost, the island alert and the bubble fold after about two seconds.
- [ ] With the setting on and the pane in a background window, or not the active pane of its window, the holds are the bubble duration.
- [ ] With the setting on and a session outside tmux, the holds are the bubble duration.
- [ ] Bringing the remembered terminal application forward while an alert is armed cuts both holds if tmux still shows the pane, and does not cut them if it does not.
- [ ] A second activation, or any activation after the armed deadline, never pushes a hold out.
- [ ] The alert sound is unchanged by the check, and a question card keeps its own fold deadline.
- [ ] Every screen's island panel is cut together.
- [ ] The menu item shows and persists the setting under `ocbar.alertFocusedFold`, default off, and the former key's stored value is honoured.
- [ ] The decision records for the alert, the reminder chain and session monitoring describe the restored rule, its two halves, and the tab-across-sessions residual.
- [ ] The pure test script and the build both pass.

## Contracts

### Data

There is no table store. The state the rule owns, and its cardinality:

- At most one armed alert per island panel, and at most one armed host application pid beside it, cleared on every arm and on dismissal.
- At most one bubble window, with one armed dismiss deadline; a new announcement replaces the deadline rather than stacking.
- One client pid per session row, from the monitor's binding; a session has at most one hosting application pid, or none.

### Interfaces

- The monitor answers the hosting application pid for a client pid: nil when the client is not found, is not in a tmux pane, its pane is not showing, or no ancestor is a bundled application.
- The island host accepts a shorter hold for the armed alert and applies it to every panel; a panel without an armed alert ignores it.
- The bubble accepts a shorter hold for the showing announcement; with nothing showing it is a no-op.
- The setting is a read-only boolean; the menu item reports and toggles it.

### Config

| Key | Type | Domain | Default | Owner | Effect |
|---|---|---|---|---|---|
| `ocbar.alertFocusedFold` | Bool | on/off | off | the menu's reminder group | On: the check runs on transitions and activations. Off: no check at all. |

The check reads the key at use time; changing it affects the next transition or activation, not a hold already armed.

## Invariants

- The check never runs on the main thread.
- A cut request only ever moves a deadline earlier; it never extends one and never re-notifies.
- The alert has exactly one ending path, and the bubble one; a cut is not an ending path.
- Outside tmux the answer is never "showing".
- The question card's fold is never touched by this rule.
- With the setting off the feature adds no process spawn and no behaviour change.

## States and failure

States: idle (nothing armed), armed (alert and/or bubble up, host pid remembered), cut (deadline pulled to two seconds), ended. Legal transitions: armed → cut → ended; armed → ended (timer, dismissal, or retract). Cut is not terminal.

Failure handling: an unattributable client, a missing tmux, a pane that vanished between the query and the answer, or a failed process read all answer "not showing" and leave the holds alone. A resolution that completes after the alert ended or after a different alert armed applies to nothing. The bubble shortening is a no-op when the bubble is not showing.

## Boundaries

- **tmux** is read-only: the pane's tty, active-pane flag, active-window flag and attached-session count from the pane list, and the client tty from the client list. A second server is excluded by the socket from the binding. When tmux is absent or the pane is gone, the answer degrades to "not showing".
- **The process table** is read-only, from one `ps` snapshot; its writer is the operating system. A client that exited between the binding and the read is nil.
- **The window server application activation** is read-only; the notification is the event, nothing is polled.
- **Ordering**: the reminder is armed first, then the check resolves, then the holds are cut only if the arm still stands.

## Out of Scope

- Silencing the alert sound, the bubble, or the alert card outright.
- Touching a pending-question card's fold.
- Determining which terminal tab is in front when several tabs attach to different tmux sessions (Accessibility, or a per-terminal script, neither of which ocbar asks for).
- Any change to which sessions appear, how focus is reached, or the bubble's placement.
- A preference for the two-second value.

## Further Notes

The former implementation is in commit `5ef68fc` (removal) and can be read as the reference for the detection. It was removed, not broken: the removal recorded that the tab-across-sessions approximation made the switch opt-in and that the switch saw little use. This run keeps it opt-in and default off for the same residual, and widens the effect to the bubble because with both surfaces on the reminder was otherwise announced twice.

The binding that records the client's tmux pane and socket postdates the removal, so the restored finder reads a direct pane when it has one and keeps the tty walk as the fallback for clients whose plugin predates those fields.