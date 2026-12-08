**Status:** done

## Problem Statement

The alert card falls in, bounces twice, and then sits still. Once it stops, nothing on screen keeps saying "look here", so an alert raised while the user is heads-down in a terminal is missed after the first second. The owner wants the card to keep hopping while the alert stands, and the arrival itself to start closer to the top edge — the current one-card-height entry reads as falling from too far off screen.

## Solution

An alert card enters from 12pt above its rest frame instead of a full card height, then repeats a small downward hop: 10pt down and back over 0.28s, 0.52s still, again — for as long as the alert is armed. The hop pauses while the pointer is over the card, so a click never lands on a moving target, and it stops when the alert ends by any of its exits. A question card keeps the single fall and never hops. Reduce Motion removes the entry travel and the hops.

## Repos

- ocbar — base `main`

## User Stories

1. As a user working in a terminal, I want the alert card to keep hopping while it is armed, so that I notice it without watching the screen top.
2. As a user who has read the alert, I want the hopping to stop as soon as I dismiss it, so that the motion never outlives its reason.
3. As a user reaching for the card, I want the hopping to pause while the pointer is over it, so that I can click a row or `Hide` without chasing a moving target.
4. As a user who finds the arrival too dramatic, I want it to start just above the edge, so that it drops into place rather than falling from far above the screen.
5. As a user of a notched display, I want each hop to reveal only a thin sliver above the card, so that the jump is readable but the card still reads as the notch's stand-in.
6. As a user with several screens, I want every screen's alert card to hop too, so that the reminder reaches the display I am looking at.
7. As a user who has enabled Reduce Motion, I want no entry travel and no hops, so that the setting is respected.
8. As a user answering a question, I want the question card to open with a plain fall and no hopping, so that the form never moves while I type.
9. As a maintainer, I want the hop's shape in one pure function, so that its rhythm and amplitude are testable without AppKit.

## Implementation Decisions

- **Entry travel becomes 12pt.** The drop starts 12pt above the rest frame instead of one card height; the rest frame, the rectified damped settle, the 0.5s response and the 0.45 damping are unchanged. The same entry serves the question card; only the hop is alert-only.
- **The hop is a downward excursion from rest.** The whole panel moves down by `travel` and back; the card's top edge leaves the screen's top edge during the hop, which is the visible jump. Nothing is redrawn, so the hop is a frame animation only.
- **One pure function carries the hop shape.** `islandHopOffset(elapsed:hopDuration:travel:)` returns the downward displacement at `elapsed` inside one hop: 0 at the start, `travel` at `hopDuration / 2`, 0 at `hopDuration`. It never returns more than `travel`, and it is 0 outside `0...hopDuration` so the pause needs no separate shape.
- **Numbers:** `travel` 10pt, `hopDuration` 0.28s, cycle 0.8s (0.28 hop + 0.52 still). Constants shared by both arrival paths; no user preference.
- **The hop runs while the alert is armed, on the alert's own card.** It starts after the entry has settled; a re-arm on another session restarts the cycle for the card that is up. A question card never hops, and a hover-open card never hops.
- **Pausing, not latching.** Before each cycle the loop checks whether the pointer is inside the card's rest rect; if it is, that cycle is skipped and the next one is scheduled. Leaving the card resumes at the next period. This keeps clicks on rows, `Hide` and the gear from landing on a moving window.
- **Each screen runs its own cycle.** A hover pause is local to the screen it happens on; phase-locking the panels was dropped because they start milliseconds apart and a pause that froze every display would stop the card the user is *not* pointing at from being noticed.
- **An alert that lands on an already-open card still hops.** There is no entry to play, so the cycle starts straight away — and it holds off while the pointer is inside the card, exactly as any other cycle does. An alert armed under a question card resumes hopping when that question ends.
- **Every exit stops it.** `clearAlert()` (the timer, `Hide`, a row click, the menubar), `collapse()`, `hide()`, and the panel losing visibility all stop the loop; a fold that is later cancelled does not resurrect it — the next unprompted open starts a fresh one.
- **Reduce Motion removes the entry travel and the hop.** The card then opens in place exactly as it does today when the setting is on.
- **The hop is driven by the same frame path as everything else.** Each sampled frame goes through the animator, and any competing frame change cancels the loop, so the hop can never fight a fold, a resize or the entry drop.

## Contracts

### Data

N/A — not settled: no stored data, table or payload changes. The hop is in-memory presentation state for the life of one alert.

### Interfaces

| Function | Inputs | Output |
|---|---|---|
| `islandHopOffset` | `elapsed` seconds inside one hop; `hopDuration` seconds; `travel` points | Downward displacement in points, 0…travel, and 0 outside the hop window |

No public API, message or failure code.

### Config

N/A — not settled: no user-facing preference is added; the numbers are constants.

## Invariants

- The alert card's rest frame is the same frame the hover rect and hit testing use; hops never change either.
- The hop never moves the card up: displacement is 0…travel downward only.
- A question card and a hover-open card never hop.
- Reduce Motion removes both the entry travel and the hop; the card and its content stay.
- Any dismissal ends the hop in the same frame the alert ends.
- The entry's rectified settle is untouched: the card still touches rest and rebounds upward, never below rest.

## States and failure

| Situation | Motion |
|---|---|
| Alert opens with its row present | 12pt entry, settle, then hop cycle |
| Alert armed before its row exists | Card opens on the row tick, then enters and hops |
| Alert lands on an already-open card | No entry; the hop starts and holds off while the pointer is inside |
| A question takes the card from an armed alert | The hop stops; it resumes when the question ends |
| Pointer enters the card | No new hops; the current 0.28s hop finishes, the next cycle is skipped |
| Pointer leaves the card | Hopping resumes at the next cycle |
| `Hide`, row click, menubar, timer | Hop stops with the alert |
| A fold or resize lands mid-hop | The hop stops; the newer frame wins |
| Question card | Entry only, no hop |
| Reduce Motion | No entry travel, no hop |

There is no failure mode beyond cancellation: the hop is presentation state, and cancellation leaves the card on its rest frame.

## Testing Decisions

- One seam: `islandHopOffset` is pure, AppKit-free, compiled by the existing assertion runner beside `islandDropOffset`.
- Tests pin: 0 at the hop's start and end, `travel` at its midpoint, never above `travel`, 0 outside the hop window, and scale with `travel` (no absolute points).
- The panel's loop, the pause rule, the stop paths and the alert-only scope are not compiled by the harness; `test.sh`'s shortcut note names them and where a future seam would go.
- Manual verification: `./build.sh`, then an alert watched for the 12pt entry, the settle, repeated hops with a thin gap above, a pause on hover, a stop on `Hide`, and no hops on a question card or with Reduce Motion on.

## Required Skills

`tdd`, `code-review` — per the repo's `AGENTS.md` and its review rules.

## Acceptance Criteria

- [x] An alert card enters from 12pt above its rest frame, settles as today, then hops 10pt down and back every 0.8s while the alert stands.
- [x] The hop pauses while the pointer is over the card and resumes after it leaves.
- [x] `Hide`, a row click, the menubar and the alert timer each stop the hop with the alert.
- [x] A question card and a hover-open card never hop.
- [x] Reduce Motion removes the entry travel and the hop.
- [x] Every screen's alert card hops while the alert stands.
- [x] `./test.sh` pins the hop shape and passes; `./build.sh` succeeds and the manual pass above is done.

## Out of Scope

- Changing the rest frame, the card's shape, its width or its ground.
- Hopping the question card, a hover card, or the collapsed pill.
- The alert's duration, its row mark, or its exits.
- A user preference for the hop's amplitude, rhythm or the entry travel.
- The menubar dropdown, the speech bubble and system notifications.

## Further Notes

The owner's words: the card should "drop-down-drop-down a bit, stop for like half a second and do it again, it's just jumping, to catch my attention", and the first entry was "too much off the screen on top" — hence 12pt entry and a 10pt hop. The entry's settle and its numbers are already shipped and documented in `docs/island.md`.