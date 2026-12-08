**Status:** done

## Problem Statement

When a notification arrives, the island's card expands from the top edge, but only its height changes: the top edge never moves. The arrival therefore reads as a redraw, not as an event. The owner wants the card to also drop — to fall into place with a short vertical shake — so an unprompted card is noticed as something that happened on screen.

## Solution

The two opens the island performs by itself — an alert and an auto-opened question — start with the card above the screen's top edge and let it fall to its usual frame, then rebound in two or three shrinking upward bobs that never expose the desktop above the card. The rest frame, the card's shape, the hover open and every fold stay exactly as they are.

## Repos

- ocbar — base `main`

## User Stories

1. As someone waiting on a session, I want the alert card to drop into place, so that the notification is noticed without reading the menubar or the terminal.
2. As a user of a notched display, I want the dropping card to stay merged with the top edge, so that no strip of wallpaper appears where the card's top edge meets the notch.
3. As a user of a display without a cutout, I want the same drop on the stand-in capsule's card, so that the second display behaves like the built-in one.
4. As a user who is answering a question, I want the question card to arrive with the same drop as an alert, so that the two unprompted surfaces feel like one behaviour.
5. As a user who moves the pointer over the island, I want the hover card to keep opening as it does today, so that a gesture I made does not animate at me.
6. As a user dismissing an alert, I want the card to fold without travel, so that answering a reminder never re-announces it.
7. As a user who has enabled Reduce Motion, I want the drop removed and the card to appear in place, so that the motion setting is respected.
8. As a user reading the card while it shakes, I want the row and its mark to stay readable, so that the motion never costs me the information.
9. As a user with several screens, I want every screen's card to drop together, so that the reminder is announced on the display I am looking at and not only where the pointer is.
10. As a user whose alert lands on a card that is already open, I want no second drop, so that an open card is not restaged.
11. As a user whose alert arrives before its row exists, I want the drop to run when the card actually opens with that row, so that the animation does not play over an empty card.
12. As a maintainer, I want the drop's motion described by one pure function, so that the shape of the shake is testable without AppKit and cannot drift between the alert and the question paths.

## Implementation Decisions

- **The drop is a frame motion, not a drawing change.** The card keeps its rest frame: top edge at the screen's top edge, square top corners, opaque ground, no shadow. The drop moves that frame downward from above the screen to the rest position and back, so drawing and layout code do not change.
- **The motion is a rectified, damped oscillation.** The top edge's displacement from rest is never negative — the card never passes below its rest frame — so the falling card is clipped by the screen and no gap appears under the notch. The displacement is distance × e^(−ζωt) × |cos(ωt)|, with ω = 2π / response. At t = 0 the card sits distance above rest; each quarter period it touches the rest frame and rebounds upward; the motion ends when the decaying envelope falls under 0.5pt, and the last frame is exactly the rest frame.
- **Numbers:** distance is the expanded card's own height, so the card starts fully hidden above the screen edge; response is 0.5s and dampingFraction is 0.45, which yields two or three bobs: the card is visually still after about half a second, and the envelope falls under half a point by about one second. These are decisions, not derived values; the fall itself is the first quarter period.
- **One pure seam carries the shape.** `islandDropOffset(elapsed:distance:response:damping:)` returns the current displacement in points, and lives beside the app's other pure card functions. The panel samples it and applies each sample through the existing frame path; the sampling function is the only new logic the tests pin.
- **Only unprompted opens drop.** An alert's own open and the auto-open of a pending question drop; the hover machine's open, a resize of an open card, and every fold keep today's animation. The two dropping paths already share one duration constant and one animation path, and they keep sharing it.
- **The pill leaves with the arrival.** The drop moves the whole panel, so the collapsed pill does not linger under the falling card: once the card opens, the pill's slot is the card, and the card's lower edge enters at the screen's top edge from the first sample. No frame shows both, and the notch is never held empty for effect.
- **An already-open card does not drop.** An alert that lands on a hovered card, a re-arm on the same or another session, and a question arriving under an open card change content and mark only. The drop belongs to the transition from folded to open.
- **Reduce Motion removes the drop and nothing else.** The card then opens with today's size change and fade, exactly as it does now, following the alert mark's rule that motion is decorative and the information is drawn either way.
- **Any other frame change cancels the drop.** A fold, a hide, a menu opening, or a content resize stops the sampling and applies its own frame, through the same animator path the surface already requires; the drop never writes a frame after a newer owner has taken the window.
- **Content fades as it does today.** The row fade keeps the current open duration; the drop changes only how long the frame takes to settle.
- **Hover geometry is measured from the rest frame throughout the drop.** The pointer's hover rect and hit testing use the frame the card will rest in, never the animated frame, so a card falling onto a still pointer cannot oscillate the hover machine.
- **One drop per panel, started together.** The host already fans an alert and the render tick out to every screen's panel; each panel drops its own card once.

## Contracts

### Data

N/A — not settled: no stored data, table, or payload changes. The drop is presentation state held in memory for the duration of one animation.

### Interfaces

One new pure function, beside the app's other card functions:

| Function | Inputs | Output |
|---|---|---|
| `islandDropOffset` | `elapsed` seconds since the drop started; `distance` points of travel at start; `response` seconds; `dampingFraction` (0…1) | Displacement in points, 0…distance, where 0 is the rest frame's top edge and positive is above the rest frame |

No public API, no message, no failure code.

### Config

N/A — not settled: the drop adds no user-facing preference. Its two numbers are constants shared by both unprompted paths; a setting was not asked for and is out of scope.

## Invariants

- The card's rest frame, shape, ground and corner radii are unchanged by this feature.
- The card's top edge never sits below the screen's top edge during the drop; the desktop is never exposed above the card.
- A drop runs only when the card goes from folded to open without the pointer's request, and it runs exactly once per such open.
- The drop ends on the rest frame exactly; no sample leaves a fractional offset on screen.
- Every fold, hide and content resize behaves as it does today, including its duration and its effect on hover.
- Reduce Motion removes the drop; it never removes the card, the row, or the alert mark.

## States and failure

| Situation | Frame behaviour |
|---|---|
| Alert armed with its row already present | Card drops once, then rests |
| Alert armed before its row exists | Nothing visible yet; the card drops when it opens on the tick that has the row |
| Alert armed while a hover card is open | No drop; content, mark and footer change in place |
| Pending question auto-opens the card | Card drops once, same motion as an alert |
| Question form changes under an open card | No drop; the open card resizes as today |
| Pointer open (hover) | No drop; expand as today |
| Alert timer ends, `Hide`, row click, menubar | Fold as today; no upward travel |
| Reduce Motion enabled | No drop; the card opens as today |
| Panel hidden, then enabled with an armed alert | Card is presented, then drops once when it opens |
| A fold or hide lands mid-drop | The drop stops; the fold's own frame wins immediately |

There is no retry and no failure mode beyond cancellation: the drop is in-memory presentation state, and cancellation leaves the card on its rest frame.

## Testing Decisions

- One seam, at the highest point available: `islandDropOffset` is pure, takes no AppKit type, and is compiled by the existing assertion runner beside the app's other pure card functions.
- The tests pin shape, not pixels: the displacement starts at `distance`; it is never negative; each quarter period returns it to 0; the envelope shrinks between successive rebounds; the motion settles exactly to 0 by the cutoff; and the function agrees with itself for a second card height (no absolute coordinates).
- The panel's use of the function, the choice of which opens drop, and the cancellation paths are not compiled by the harness. The runner's shortcut comment must name them and say where a future seam extension would go, as the existing suites do.
- Manual verification is part of the work: `./build.sh` (the only build path), then an alert and a question card watched for the drop, the absence of a wallpaper gap, a hover open that does not drop, a fold that does not travel, and Reduce Motion removing the drop.

## Required Skills

`tdd`, `code-review` — per the repo's `AGENTS.md` and its review rules.

## Acceptance Criteria

- [x] An armed alert's card falls from above the screen's top edge into its existing rest frame, with two or three shrinking upward bobs and no gap above the card at any point.
- [x] An auto-opened question card shows the same drop.
- [x] A hover open, a re-arm on an already-open card, a content resize, and every fold behave exactly as they did before.
- [x] With Reduce Motion enabled, no drop plays and the card opens as before.
- [x] The drop runs on every screen's panel, and on both notched and cutout-less displays.
- [x] A fold or hide landing mid-drop leaves the card on the cancellation's frame, not on a later drop sample.
- [x] `./test.sh` fails against a drop that returns below the rest frame or never settles, and passes against the chosen function.
- [x] `./build.sh` succeeds and the manual pass above is done.

## Out of Scope

- Any change to the card's resting shape, width, ground, shadow or corner radii.
- A resting gap below the top edge, or a detached notification look.
- Motion on hover opens, on folds, on content resizes, or on the island's presentation.
- A user preference for the drop's distance, damping or duration.
- The menubar dropdown, the speech bubble, system notifications, and the alert mark's own pop.
- Touching a shipped spec's text: this change has its own record.

## Further Notes

The shape and numbers came from a grill whose prototype showed three damping variants; the owner chose the multi-bob feel (damping 0.45) and a rebound that stays under the top edge. The prototype is a browser approximation and is not part of the record. The chosen amplitude is the card's own height because the card is tall; if it reads too fast on the built-in display, the response is the number to raise, not the damping.