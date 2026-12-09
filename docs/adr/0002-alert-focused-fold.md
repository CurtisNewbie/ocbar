# 0002: The alert's focused fold

**Status:** Accepted

## Context

An alert holds for the bubble's duration (`ocbar.bubbleSeconds`) wherever the user is. When the
session's terminal is already showing the transition that fired it, the user has just watched the
thing the card is about to announce, and the full hold is a second interruption rather than a
notification.

The question the fold answers is narrow: is this session's terminal showing, right now? A terminal
application is shared by every tmux pane it hosts, and a tmux client can be attached to a session
that is not on screen. Neither fact is available for free, and the tab across different tmux
sessions cannot be resolved at all without permissions ocbar does not ask for.

## Decision

The fold is opt-in (`ocbar.alertFocusedFold`, default off). It changes how long a card that is
already armed stays up, or closes it when the user comes back; it never decides whether a card is
shown.

- **Seen means two halves hold.** The application hosting the session's tmux client is
  `NSWorkspace.frontmostApplication`, and tmux reports that client's pane as the active pane of its
  active window with at least one client attached. A session outside tmux is never shortened, and
  neither is one in a split that is not selected.
- **The host is resolved at arm time and remembered even while its pane is hidden.** An alert can
  fire with its session in a background tmux window; the application must still be known so a later
  switch to that window can be noticed. The showing fact is separate and is what gates the arm-time
  cut.
- **Detection is a pure decision over facts another layer collects.** `terminalHostAppPID`,
  `tmuxPaneShows` and `terminalHostAppForFold` in `Models.swift` take a `ps` table and tmux's raw
  pane facts, so the process walk, the pane gate and the tmux-only rule are pinned by the test
  runner. The walk is the ppid chain with one hop for tmux: a pane's shell hangs off the daemonized
  server, so the chain continues from whichever process holds the attached client's tty. The first
  ancestor whose `comm` contains `.app/Contents/MacOS/` is the terminal; matching the bundle layout
  rather than asking LaunchServices keeps `login`, the shell and `tmux` from matching.
- **A seen transition cuts both holds to two seconds.** `shortenedHold` only ever moves a deadline
  earlier, compared against the absolute deadline already booked, so the repeated activations of an
  application the user is working in cannot extend a hold. The cut touches neither the alert's card
  state nor the generation: a bump would replay the row's pop, and re-deriving the fold belongs to
  the alert itself.
- **A return closes the announcement.** An app activation re-runs the full check, tmux included.
  When the terminal is already frontmost, a 1s watcher covers the switch to the session's tmux
  window or pane, checking the frontmost application before it spawns tmux. The watcher stops with
  the announcement, tolerating a few ticks in which the surfaces are still arming. Closing reuses
  the answer path's retract and dismiss rather than adding a fourth exit.
- **Scoping is the announcement's.** A cut or close names the alert's session id and title and is
  fenced by a generation counter, so a late resolution cannot touch a later alert or another
  session's reminder.
- **Order is arm, then resolve.** The surfaces are already up when the check starts, and only their
  deadlines can move; a nil client pid arms nothing to cut.

## Consequences

The default path spawns no process. With the setting on, an alert costs one `ps` spawn and two tmux
spawns, and the watcher costs one frontmost check per tick plus a single tmux spawn only while the
host terminal is in front.

The check fails closed. A client missing from the table, no answer from tmux, no attached client
tty, a tty no process holds, or a chain that never reaches a bundle all answer "not showing", so the
reminder keeps its full hold. The bias is deliberate: the cost of a wrong "seen" is a reminder the
user misses.

What the check cannot know is the tab across different tmux sessions, which is why the setting is
off by default. A session in a non-selected split of the visible window also keeps its full hold.

## Alternatives rejected

- **The frontmost application alone.** Every pane shares the application, so a session in a
  background tmux window or an inactive split would read as seen.
- **Accessibility or a per-terminal AppleScript for the tab.** It needs a permission ocbar does not
  ask for, and Ghostty 1.3 dropped the `tty` property the old script was written against.
- **Re-arming with the new duration and letting the latest request win.** Activations repeat while
  the user works in the terminal, so each one would push the fold out again.
- **Bumping the generation to apply the cut.** The row's pop is keyed on the generation, so the card
  would replay its entry for a change that only concerns its deadline.
- **Resolving the host only when the pane is showing.** A session in a background window could then
  never be noticed when the user switches to it.
- **Polling for app activation.** Activation is already an event; only a switch inside an
  already-frontmost terminal needs the timer.
- **A fourth reminder exit.** The close is the answer path's retract and dismiss, scoped to the
  announcement.