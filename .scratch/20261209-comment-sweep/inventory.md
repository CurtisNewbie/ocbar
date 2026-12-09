# Comment sweep inventory — ocbar Swift

Scope: every comment in `ocbar/ocbar/*.swift` and `tests/*.swift`, one row per contiguous block.
Categories: KEEP · RESTATES · STALE · EXCUSE · DECISION RECORD · MARK (kept by user call).
DELETE counts every non-KEEP, non-MARK row.

## ocbar/ocbar/IslandPanel.swift — 655 blocks: KEEP 15, DELETE 612, MARK 28

| line | verdict | comment starts | reason | note |
|---|---|---|---|---|
| 3-3 | RESTATES | One line in the island's expanded list. | restates the struct name and its one job | no loss beyond the name |
| 5-6 | RESTATES | The session's folder — its identity, shown first | names the field and where the layout draws it | id-tail rule is code in `islandRowNames` |
| 8-9 | RESTATES | The leading part of the session title, shown | names the field and its drawn position | line order owned by docs/island.md 17 |
| 14-18 | DECISION | Context-window usage for this session, already resolved | explains reuse of `ContextUsagePresentation` across surfaces | adr: none — docs/context-usage.md 29 records it; alts: island-local formatting |
| 20-24 | DECISION | How long ago the session was last updated, drawn | empty string means "nothing to show" is a choice | adr: none — docs/island.md 19 records it; alts: draw `0m` or created==updated |
| 26-28 | DECISION | How many subagent sessions this root is running right now | pinning the tally to `runningSubagents` is a choice | adr: none — docs/island.md 23 and session-monitoring.md 25 record it; alts: derive from agents |
| 30-32 | DECISION | The pending question forms this session is blocked on | oldest-first head plus fold-the-rest | adr: none — docs/island.md 39 records it; alts: newest-first |
| 36-39 | DECISION | The two text fields a row shows — the folder | splitting name and title into two fields | adr: none — docs/island.md 17 records it; alts: one attributed string |
| 45-54 | DECISION | Resolve the per-row fields for every session, keyed | reuse of the titles toggle and residual-collision tail | adr: none — docs/island.md 17 records title-own-line; alts: second toggle, inline title |
| 56-57 | RESTATES | Two rows match when they agree on both fields | restates the `occurrences` keying two lines below | — |
| 83-87 | DECISION | The island's rendering of one session's third line | shared context portion, island-only cache tail | adr: none — docs/context-usage.md 25/29 records it; alts: island-only formatting |
| 89-90 | RESTATES | The shared context readout (`6%`, `12k / 200k` | repeats what `text` holds and when it is empty | docs/context-usage.md 29 owns the rule |
| 92-94 | DECISION | The last-reply prompt-cache ratio (`Cache 92.0%`) | island-only cache tail and its neutral tone | adr: none — docs/context-usage.md 25 records it; alts: dropdown shows cache |
| 96-96 | RESTATES | Band glyph (SF Symbol name); nil out of band | restates the optional and its nil cases | — |
| 101-130 | DECISION | Width of **each** flank of the collapsed pill | symmetric 130pt wings and the silent-trim cost | adr: none — docs/island-pill.md 5 records it; alts: 108pt wings, content-sized wings |
| 133-134 | RESTATES | Row geometry, shared by a session row and the folded | restates why four constants sit together | — |
| 139-141 | RESTATES | x of a row's text column: past the leading inset | restates the sum on the next line | — |
| 143-144 | DECISION | How far a band glyph rides above its slot centre | eye-measured 0.5pt nudge, no loss named | adr: none — reversible tuning, no doc; alts: geometric centring |
| 147-149 | DECISION | The separator inside line 1's right slot | age and stamp share one slot | adr: none — docs/island.md 17 records it; alts: two columns |
| 151-154 | DECISION | The space left of that separator. The dot brings | 5pt vs the 8pt glyph gap | adr: none — reversible, no doc; alts: reuse 8pt |
| 157-162 | DECISION | The alert's mark on a row: a short saturated rule | rule uses the one unused padding column | adr: none — docs/island-alert.md 5 records mark and padding; alts: wash the row |
| 165-166 | DECISION | Its margin top and bottom, so the rule follows | deriving the margin from row height | adr: none — reversible, no doc; alts: fixed stub height |
| 169-172 | DECISION | Point size and weight every card row's status glyph | one number feeds glyph and ring measurement | adr: none — docs/island-pill.md 29 records 13pt/13.125 ring; alts: separate ring size |
| 176-176 | RESTATES | Point size of the card's body text | names the constant and its readers | — |
| 178-180 | DECISION | Point size of everything subordinate on the card | one subordinate tier for four elements | adr: none — docs/island.md 27 records the 11pt tier; alts: per-element sizes |
| 183-189 | DECISION | The card's ground — **opaque black**, and the card's | opaque ground replaces shipped α0.94 | adr: none — docs/island.md 11 records it; alts: α0.94 |
| 192-195 | DECISION | The card's hover wash: the fill and geometry | one wash shared by row and button | adr: none — docs/island-alert.md 17 records it; alts: separate button hover |
| 201-227 | DECISION | The alert's footer button, `Hide`: a quiet way | full spec of `Hide` type/tone/ground | adr: none — docs/island-alert.md 17 records it; alts: groundless text button |
| 229-230 | RESTATES | The tooltip, and the second half of it | the string itself says hovering brings it back | — |
| 232-234 | RESTATES | The question card's `Hide`, which is **not** the alert's | the string itself says the terminal is the way back | — |
| 236-239 | DECISION | The question card's other footer control, immediately **left** | `Send` borrows `Hide`'s numbers; one submit | adr: none — docs/adr/0001 records one-reply Send; alts: per-field submit |
| 242-243 | RESTATES | Why it is not pressable. `Send` is held back | restates the gate and disabled tooltip | — |
| 245-246 | DECISION | The label's unclipped need plus the card's own | padding provenance; "no height on purpose" | adr: none — reversible, no doc; alts: give the button its own height |
| 248-256 | DECISION | **At rest the button carries half a hovered row's** | half wash over the two brighter tones | adr: none — docs/island-alert.md 17 records the half wash; alts: `restingTint` 0.40, bubble 0.15 |
| 260-261 | DECISION | A control that cannot be pressed: the inert end | placing disabled below age/footnote | adr: none — reversible, no doc; alts: reuse 0.5 |
| 263-263 | RESTATES | The file's own micro duration — the one `present()`'s | restates the value and its other use | — |
| 266-275 | DECISION | The card's footer gear: the way into the dropdown | permanent gear borrowing `Hide`'s tones | adr: none — docs/island.md 7 records it; alts: gear only on some cards |
| 277-281 | DECISION | **12pt, one step above the card's subordinate 11.** | 12pt chosen from a measured gear box | adr: none — measured tuning, no doc; alts: 11pt |
| 283-284 | DECISION | Medium, not the row glyphs' semibold: this is footer-tier | weight keeps the gear unemphatic | adr: none — reversible, no doc; alts: semibold |
| 286-287 | RESTATES | What the gear is, for VoiceOver. It carries no | restates the label constant and its use | — |
| 290-293 | DECISION | The card's one line when it has **nothing to list** | island must repeat the dropdown's words | adr: none — docs/island.md 7 records it; alts: hoist a shared constant |
| 296-308 | DECISION | A row stacks up to three lines, always in this | line order and why title/stamp sit where they do | adr: none — docs/island.md 17 records it; alts: title inline, stamp on line 3 |
| 310-310 | RESTATES | Height of a one-line row — the original single-line | restates the constant name | — |
| 312-316 | DECISION | What each extra line adds. The shipped pair was | +14 per line derived from the shipped pair | adr: none — docs/island.md 17 records the formula; alts: separate heights |
| 318-319 | DECISION | Vertical pitch between a row's stacked lines, centre | 18 = 2× the old 9pt offset | adr: none — reversible, no doc; alts: keep 9pt |
| 322-323 | RESTATES | Lines a row shows: the folder always, the title | restates the function body | — |
| 328-329 | RESTATES | Height of a row showing that many lines. One | restates the formula | — |
| 334-339 | DECISION | Air a list of `count` session rows carries **between** | gaps only between rows, one source | adr: none — docs/island.md 39 records the budget; alts: gap per row |
| 344-353 | DECISION | A row's tooltip for the subagents its session is | tooltip is the only room for the exact tally | adr: none — docs/island.md 25 records it; alts: wider badge, empty string |
| 359-375 | KEEP | Width a label needs to draw its text **without** | AppKit's cell clips a couple of points inside its frame; we cannot reshape | shape: platform workaround; loss: measuring with `intrinsicContentSize` shaves the trailing glyph (~1.2pt on the pill's `2`) |
| 381-383 | RESTATES | Height of a collapsed capsule on a display with no | restates the constant and its cross-file use | — |
| 386-401 | DECISION | Width of the stand-in capsule on a display with no | the 258 content floor beats share and cap | adr: none — docs/island-pill.md 25 records it; alts: share alone |
| 410-428 | DECISION | Width the expanded card aims for, measured from | 500 sized by real titles; 420/400/340 rejected | adr: none — docs/island.md 9 records it; alts: 420, 400, median 197 |
| 431-435 | DECISION | Width the card aims for while it is **answering** | 640 sized by prose; 720 rejected | adr: none — docs/island.md 9 records it; alts: 720, reuse 500 |
| 438-441 | DECISION | Share of the target screen's width the card may | 0.8 cap binds only on small screens | adr: none — docs/island.md 9 records the chain; alts: no cap |
| 444-449 | DECISION | Width the expanded card takes on a screen `screenWidth` | `max(floor, min(target, 0.8w))` ordering | adr: none — docs/island.md 9 records the chain; alts: target wins |
| 454-460 | DECISION | Height budget for the expanded list. Pulled out of | budget extracted as maths over varying rows | adr: none — docs/island.md 39 records it; alts: one row height |
| 462-462 | RESTATES | The target screen's full frame (the card hangs | restates the field | — |
| 464-464 | RESTATES | The target screen's usable frame, i.e. minus the | restates the field | — |
| 466-466 | RESTATES | Where the rows start, so nothing hides under | restates the field | — |
| 469-479 | DECISION | Air between two adjacent session rows, and **only** | gap in the budget avoids the off-by-one | adr: none — docs/island.md 39 records the terms; alts: count rows only |
| 481-482 | DECISION | Height of the folded `+k more` tail — 14 | 14 is the footnote, not a row | adr: none — docs/island.md 39 records it; alts: reuse row height |
| 484-489 | DECISION | Height of the card's footer row — its own **20** | permanent footer pays 20 always | adr: none — docs/island.md 39 records it; alts: conditional footer |
| 491-494 | DECISION | Content on the card that is not a session row | question block is chrome in the budget | adr: none — docs/island.md 39 records it; alts: budget rows only |
| 496-496 | RESTATES | Tallest row in the list, so the budget | restates the field | — |
| 498-498 | RESTATES | Share of the usable height the list may take. | restates the field | — |
| 501-510 | DECISION | Points the visible session rows may use: the smaller | soft vs hard ceiling; chrome off the ceiling only | adr: none — docs/island.md 39 records it; alts: chrome off rows |
| 515-515 | RESTATES | Always leave room for the tallest row, so the | restates the `max()` below | — |
| 519-522 | DECISION | How many leading rows fit, walking the list | first row always taken | adr: none — docs/island.md 39 records it; alts: break on first overflow |
| 527-528 | RESTATES | A row after the first costs its height *and* | restates the cost expression | — |
| 537-538 | RESTATES | Total card height for a set of visible rows | restates the sum | — |
| 547-547 | RESTATES | Whether that card still clears the bottom | restates the predicate | — |
| 553-562 | DECISION | What the user has picked across the question card | answer set lives on the host, keyed by form/field | adr: none — docs/island.md 35 records host-shared answers; alts: per-panel answers |
| 565-567 | DECISION | The typed text of a list field's open `Other…` | drafts are not answers until committed | adr: none — docs/island.md 33 records it; alts: draft as answer |
| 569-570 | DECISION | The forms a reply is in flight for. `Send` | in-flight set blocks a second reply | adr: none — docs/adr/0001 records one reply per form; alts: parallel sends |
| 572-573 | DECISION | The forms the user hid, skipped rather than fatal | hide drops one form, not the queue | adr: none — docs/island.md 39 records it; alts: clear the queue |
| 577-589 | DECISION | Why the island opened itself. The two moments | alert kind is a transition, not a status | adr: none — docs/island-alert.md 5 records it; alts: a general "something happened" |
| 602-602 | MARK | // MARK: - Hover dwell preference | navigation directive (kept per user) |  |
| 604-613 | DECISION | The hover dwell is the one of the island's timings | open is user-set, fold fixed; 0.1 default | adr: none — docs/island.md 45/47 record it; alts: expose fold in the menu |
| 618-620 | DECISION | Read at schedule time rather than cached at launch | a pick applies to the next hover | adr: none — docs/island.md 45 records it; alts: cache at launch |
| 629-630 | RESTATES | Write side of the preference, validated here so | restates the guard on the next lines | — |
| 636-636 | MARK | // MARK: - Question fold preference | navigation directive (kept per user) |  |
| 638-642 | DECISION | How long a question card stays on its own | `never` default and a timer that is not the hover machine's | adr: none — reversible, not in docs; alts: zero default, hover-armed fold |
| 647-650 | DECISION | The question card's fold deadline, or nil for never | read at use time; illegal value reads never | adr: none — same rule as docs/island.md 45; alts: cache at launch |
| 657-657 | RESTATES | Write side, validated like the hover delay's | restates the guard below | — |
| 667-688 | DECISION | CodeIsland-style "Dynamic Island" surface: a borderless | panel shape, per-screen ownership, black-and-white | adr: none — docs/island.md 5/7/11 record it; alts: SwiftUI window, one shared panel |
| 692-694 | DECISION | The screen this island belongs to. Held for | screen held so a retired display's panel dies | adr: none — docs/island.md 5 records retire-on-detach; alts: look up per use |
| 701-701 | MARK | // MARK: - Public API | navigation directive (kept per user) |  |
| 703-706 | DECISION | Fired with the clicked row's pid when a row | row click fans out via the host, not the panel | adr: none — docs/island.md 41 records it; alts: fold locally |
| 709-713 | DECISION | Fired when the alert's `Hide` button is clicked | Hide folds without focus, host-owned | adr: none — docs/island-alert.md 17 records it; alts: also focus the session |
| 716-718 | DECISION | An answer was picked on this card. Answered | answers shared through the host | adr: none — docs/island.md 35 records it; alts: panel-local answers |
| 721-722 | DECISION | `Send` was pressed: the form together with | one reply carries the whole form | adr: none — docs/adr/0001 records it; alts: per-field writes |
| 725-727 | DECISION | `Hide` on a question card, carrying the form | question Hide latches that form | adr: none — docs/island-alert.md 17 and island.md 39 record it; alts: fold without latching |
| 730-731 | DECISION | The in-progress typed text of a list field's | draft shared across screens | adr: none — docs/island.md 33 records drafts; alts: per-panel draft |
| 734-734 | RESTATES | Enter in a list field's `Other…` row: the typed | restates the handler name | — |
| 737-739 | DECISION | Leave a field's text row without answering it | text answer goes, multiselect draft stays | adr: none — docs/island.md 33 records it; alts: clear both |
| 742-743 | DECISION | A question's fold deadline arrived for that form | deadline folds the showing, not the form | adr: none — docs/island-alert.md 15 records it; alts: treat as a dismissal |
| 746-753 | DECISION | Fired when the card's footer gear is clicked | panel-local callback; AppKit's menu collapses all | adr: none — docs/island.md 7 records it; alts: host-fanned fold |
| 756-760 | DECISION | The pointer rested on this card long enough | hop answer fans out from the host | adr: none — docs/island.md 15 records it; alts: silence only this panel |
| 763-763 | RESTATES | Whether the card is currently in its expanded | restates the computed property | — |
| 766-768 | DECISION | Whether a question card is **on screen** right | host reads it to skip folding on a row click | adr: none — docs/island.md 41 records it; alts: fold anyway |
| 771-772 | RESTATES | Retire this panel: off screen, timers stopped | restates the body | — |
| 781-795 | DECISION | Push the current rows. Idempotent: identical content | enabled-alone keeps the island up; cpuUnit rides each tick | adr: none — docs/island.md 7 and island-pill.md 19 record it; alts: separate CPU push |
| 806-809 | DECISION | The fold and the rows it renders, from | fold derived before anything measures the card | adr: none — docs/island-alert.md 9 records it; alts: measure rows first |
| 812-813 | RESTATES | The footer's controls after the fold: `Hide` | restates `syncActionRow` and the equal footer height | — |
| 816-821 | DECISION | Re-applied on *every* tick, not only when | the alert's pid lands on a later row tick | adr: none — docs/island-alert.md 7 records it; alts: apply only on arm |
| 827-832 | DECISION | The card's content changed while it was open | resize top-anchored on content change | adr: none — docs/island-alert.md 9 records it; alts: wait for the next open |
| 835-835 | RESTATES | An alert armed before its row existed opens | restates the `if` below | — |
| 839-843 | DECISION | **A pending question takes the card by itself** | once-per-form auto-open keyed on id | adr: none — docs/island.md 39 and adr/0001 record the auto-open; alts: reopen every tick |
| 850-852 | DECISION | The form is gone and nothing replaced it | hand the card back to the hover machine | adr: none — docs/island-alert.md 15 records it; alts: `collapse()` |
| 856-856 | RESTATES | The question had the card while the alert stood | restates the next `if` | — |
| 863-871 | DECISION | Force the card back to its collapsed state | collapse latches hover and kills the alert | adr: none — docs/island-alert.md 17 records it; alts: fold without latching |
| 874-875 | DECISION | Fold *first*: it takes the card off screen | ordering avoids the frame race | adr: none — docs/island-alert.md 9 records it; alts: clear the alert first |
| 880-885 | DECISION | The question's fold deadline arrived on this panel | fold the showing without latching the form | adr: none — docs/island-alert.md 15 records it; alts: treat as Hide |
| 896-898 | RESTATES | The fold preference changed: give the showing | restates the cancel-and-rearm body | — |
| 906-931 | DECISION | Open the card by itself, on a session transition | unprompted alert, pid held, sessionID retract, one-row scope | adr: none — docs/island-alert.md 5/7/9/13 record it; alts: match by folder, replay full list |
| 935-938 | DECISION | Arming is new information, so it lifts | silence lifted on every arm | adr: none — docs/island.md 15 records it; alts: lift only for a different session |
| 941-946 | STALE | The alert takes over **both** directions of the | cites a 0.35s fold deadline; it is 0.2 | rg: `hoverCloseDelay = 0.2` (line 1196); docs/island.md 45 |
| 949-955 | DECISION | The footer first, then the rows: `Hide` joins | chrome settled before the fold is measured | adr: none — docs/island-alert.md 17 records it; alts: rows first |
| 958-960 | RESTATES | Mark first, expand second: the mark lives | restates the call order below | — |
| 962-964 | RESTATES | The scoped list moves an open card's height | restates the resize condition | — |
| 967-972 | DECISION | Nothing on screen yet, **or nothing to put** | never open a card with no row | adr: none — docs/island-alert.md 13 records it; alts: open empty |
| 974-976 | RESTATES | Already open because the pointer is on it | restates the guard below | — |
| 978-979 | DECISION | An alert can land on a card the pointer | hop still booked on an already-open card | adr: none — docs/island.md 15 records it; alts: skip the hop |
| 986-1000 | STALE | Retract the alert because its **reason** is gone | cites the ordinary 0.35s fold deadline; it is 0.2 | rg: `hoverCloseDelay = 0.2`; the retract rule itself is docs/island-alert.md 17 |
| 1006-1007 | RESTATES | Adopt the host's shared answer set. Pushed | restates the guard and assignment | — |
| 1011-1012 | DECISION | `hidden` is an input to the fold, exactly | hidden set re-derives the fold | adr: none — docs/island-alert.md 9 records it; alts: wait for the next tick |
| 1018-1018 | MARK | // MARK: - Private state | navigation directive (kept per user) |  |
| 1026-1028 | DECISION | The server's own CPU for this tick, passed | one-core percent is the sampler's unit | adr: none — docs/island-pill.md 23 records it; alts: store machine percent |
| 1030-1031 | RESTATES | Which unit that value is drawn in, pushed | restates the field's role | — |
| 1033-1038 | DECISION | The prefix of the card's *listed* rows that | one split feeds card, frame and summary | adr: none — docs/island-alert.md 9 records it; alts: separate lists |
| 1041-1044 | DECISION | The question form on the card — the head | question and its row come from the same fold | adr: none — docs/island.md 39 records it; alts: resolve the question separately |
| 1047-1049 | DECISION | Which of the form's fields the card is showing | field position local, answers shared | adr: none — easy to reverse, not in docs; alts: share the field index |
| 1051-1053 | DECISION | Room the question block has on this screen | block gets computed room and scrolls inside it | adr: none — docs/island.md 37 records it; alts: clip options |
| 1055-1057 | RESTATES | What the user has picked, as the host last | restates the stored state | — |
| 1059-1061 | RESTATES | Whether this panel holds the keyboard for | restates the flag | — |
| 1063-1066 | DECISION | The form this panel has already opened itself | auto-open once per form id | adr: none — docs/island.md 39 records it; alts: reopen per tick |
| 1068-1071 | DECISION | The question's own fold deadline, and which form | question timer kept out of the hover machine | adr: none — docs/island-alert.md 15 records it; alts: park it in `expandWork` |
| 1075-1077 | DECISION | Whether a form is on the card. The question | question card held like an alert card | adr: none — docs/island-alert.md 15 records it; alts: treat as a hover card |
| 1086-1098 | STALE | **A dismissal latches the hover open off** | cites a 0.35s reopen; close is 0.2 and open 0.1 | rg: `hoverCloseDelay = 0.2`; the latch rule itself is docs/island-alert.md 17 |
| 1101-1105 | DECISION | What an alert is, once armed: which transition | alert identity plus `alertArmed` equivalence | adr: none — docs/island-alert.md 7/15 record it; alts: track kind without id |
| 1113-1116 | DECISION | Which alert the current mark belongs to, bumped | generation keys the pop, never reset | adr: none — docs/island-alert.md 15 records it; alts: reuse the same tint |
| 1118-1122 | DECISION | The alert's own one-shot: it, and nothing else | alert timer separate from hover work | adr: none — docs/island-alert.md 15 records it; alts: share `expandWork` |
| 1125-1125 | RESTATES | The drop's sampler state; `applyDropFrame` marks | restates the field | — |
| 1129-1130 | DECISION | The distance the fall started with, held | hold the original travel across resizes | adr: none — docs/island.md 15 records it; alts: re-derive after resize |
| 1134-1134 | RESTATES | The hop's own sampler and its state: one | restates the fields | — |
| 1138-1139 | RESTATES | Hops left in the current burst, the burst's | restates the fields | — |
| 1145-1148 | DECISION | Whether this alert's hop is over for good | silence ends motion, not the alert; alternative rejected | adr: none — docs/island.md 15 records it; alts: resume on pointer exit |
| 1150-1151 | RESTATES | When the pointer entered the card, which is | restates the field | — |
| 1154-1155 | RESTATES | Whether an alert currently owns the card, read | restates `alertArmed` | — |
| 1158-1159 | RESTATES | The drop's two spring numbers and its sampling | restates the three constants | — |
| 1163-1165 | DECISION | A presentation bound, not a physics one | 2s sampler stop because the envelope may never settle | adr: none — defensive cap, not in docs; alts: trust damping > 0 |
| 1167-1167 | RESTATES | The unprompted card's entry travel, and the hop | restates the two constants | — |
| 1169-1170 | DECISION | One burst is one hop per entry, each | burst decays 8/6/4 | adr: none — docs/island.md 15 records it; alts: constant hop |
| 1175-1179 | DECISION | An alert's open, one-shot. Shorter than the hover's | 0.22 alert open vs the hover's 0.3 | adr: none — reversible, not in docs; alts: reuse 0.3 |
| 1181-1184 | DECISION | Floor under whatever duration the caller hands | 1s floor on bubble seconds | adr: none — reversible, not in docs; alts: accept 0 |
| 1187-1189 | RESTATES | The dwell before the card opens: the one | restates the computed property | — |
| 1191-1195 | DECISION | The dwell before the card folds, and **fixed** | fold 0.2 fixed, open user-set | adr: none — docs/island.md 45/47 record it; alts: expose the fold in the menu |
| 1198-1199 | RESTATES | Downward slack on the collapsed hover rect | restates the constant's purpose | — |
| 1203-1212 | DECISION | The air the card keeps **below its last** | one bottom step after the footer became permanent | adr: none — docs/island.md 39 records it; alts: conditional 18 |
| 1214-1231 | DECISION | Air between two adjacent session rows in the | gap 6, with 8 and 4 rejected | adr: none — reversible, 6 not in docs; alts: 8 (the edge), 4 (too quiet) |
| 1234-1238 | DECISION | Fake-notch capsule width for a display with | stand-in uses the shared width rule | adr: none — docs/island-pill.md 25 records it; alts: fixed 240 |
| 1242-1246 | DECISION | Height of the inert `+k more` row that | footnote 14, not a session row | adr: none — docs/island.md 39 records it; alts: 30 row height |
| 1248-1253 | DECISION | Share of the target screen's *usable* height | 0.4 glance cap | adr: none — docs/island.md 39 records it; alts: half the screen |
| 1256-1256 | RESTATES | Height of the row `row` will render at | restates the function | — |
| 1262-1267 | DECISION | Signature of what is actually rendered: the | folded count and stamp in the signature | adr: none — rebuild perf choice, not in docs; alts: compare row arrays |
| 1278-1283 | DECISION | `error < waiting < busy < idle`, mirroring | stable re-rank makes folds safe | adr: none — docs/island.md 39 records it; alts: trust the incoming order |
| 1303-1303 | MARK | // MARK: - Screen metrics | navigation directive (kept per user) |  |
| 1309-1312 | STALE | Left edge of the physical cutout, in screen | says the flanks are asymmetric; both wings are `islandFlank` now | rg: `2 * islandFlank + notchWidth` (line 1358), docs/island-pill.md 5 |
| 1317-1319 | RESTATES | This panel's geometry, re-measured from its own | restates the one-line forwarding call | — |
| 1336-1336 | RESTATES | The notch height is exactly the top safe-area | restates the assignment beside it | — |
| 1350-1355 | DECISION | The collapsed pill. On a notched display it | two pill shapes: flanked cutout vs stand-in | adr: none — docs/island-pill.md 5/25 record it; alts: one shape everywhere |
| 1363-1379 | DECISION | Extra room above the **expanded** card's first | expanded top padding 8; the collapsed 8 must not move | adr: none — docs/island.md 21 records it; alts: one shared top inset |
| 1382-1386 | DECISION | Where the card's rows begin. On a notched | `contentTop` adds the expanded padding | adr: none — docs/island.md 21 records it; alts: same inset folded |
| 1391-1394 | RESTATES | The expanded card sizes itself from the content | restates the height derivation | — |
| 1408-1413 | STALE | Anchor on the cutout, not the screen centre | still names removed `leftFlank`/`rightFlank` | rg: those names exist only in comments; code uses `islandFlank` (line 1417) |
| 1420-1421 | DECISION | No cutout to anchor on: the card is centred | stand-in centres on the screen | adr: none — docs/island.md 13 records the shape; alts: offset to the strip |
| 1424-1426 | RESTATES | Both branches centre the card, and `expandedCardWidth` | restates the clamp below | — |
| 1432-1435 | DECISION | Width the expanded card takes, bounded by the | only the target varies by state | adr: none — docs/island.md 9 records it; alts: per-state chain |
| 1449-1449 | MARK | // MARK: - Panel construction | navigation directive (kept per user) |  |
| 1476-1476 | DECISION | Always dark: the island stands in for the | dark appearance by design | adr: none — docs/island.md 11 records it; alts: follow system appearance |
| 1488-1491 | DECISION | The footer's gear — the one control on every | no local fold; AppKit's menu collapses all | adr: none — docs/island.md 7 records it; alts: call `collapse()` here too |
| 1499-1503 | DECISION | Both flanks are sized so their own worst | `masksToBounds` is the silent-trim backstop | adr: none — docs/island-pill.md 5 records it; alts: grow the pill |
| 1513-1513 | MARK | // MARK: - List folding | navigation directive (kept per user) |  |
| 1515-1534 | DECISION | Split the (attention-ranked) list into what | alert scopes to one row inside the same split | adr: none — docs/island-alert.md 9/13 record it; alts: a second list beside it |
| 1538-1539 | RESTATES | The rows this card is allowed to list, and | restates the local declarations | — |
| 1550-1552 | RESTATES | A question scopes the card to its asking | restates the assignment below | — |
| 1559-1568 | DECISION | The head of the pending question queue: the | question outranks the alert; oldest first | adr: none — docs/island.md 39 records it; alts: top-ranked row's form |
| 1570-1571 | DECISION | **Arrival order, not row order.** See `islandQuestionHead` | arrival stamp, not row rank | adr: none — docs/island.md 39 records it; alts: attention order |
| 1574-1575 | RESTATES | The form changed: the card opens on this | restates the reset and host ownership | — |
| 1582-1583 | RESTATES | Where the asking row sits in the ranked list | restates the guard | — |
| 1589-1594 | DECISION | The alerted row's position in the ranked list | nil pid or unmatched falls back to the whole list | adr: none — docs/island-alert.md 13 records it; alts: open empty |
| 1600-1600 | RESTATES | Height budget for the current screen and row | restates the constructor | — |
| 1616-1621 | DECISION | Room the question block has on this screen | block room comes off the hard term | adr: none — docs/island.md 37 records it; alts: fixed block height |
| 1629-1635 | DECISION | Height of the card's footer row: its own | footer 20 is permanent | adr: none — docs/island.md 39 records it; alts: footer only with `Hide` |
| 1638-1647 | DECISION | Add or remove the alert's `Hide` button **in** | `Hide` joins the permanent footer; hover card needs none | adr: none — docs/island-alert.md 17 records it; alts: `Hide` on every card |
| 1652-1654 | RESTATES | `Hide` belongs to every card the user did | restates the `if` below | — |
| 1660-1662 | DECISION | A question card's dismissal has to say *which* | question Hide carries the form id; host-owned | adr: none — docs/island-alert.md 17 records it; alts: panel-local hide |
| 1670-1671 | RESTATES | New views start in step with the current | restates the alpha assignment | — |
| 1677-1679 | DECISION | The card can turn from an alert's into a | tooltip re-set with the card's state | adr: none — reversible, not in docs; alts: set the tooltip once |
| 1689-1690 | DECISION | `Send` is the question card's alone, and it | disable `Send` instead of removing it, to avoid reflow | adr: none — reversible, not in docs; alts: remove `Send` when gated |
| 1713-1716 | DECISION | Resize an open card to its current height | only the fold moves height now | adr: none — docs/island-alert.md 9 records it; alts: resize on footer change too |
| 1721-1721 | RESTATES | Open, so the list keeps its gap: this | restates the assignment | — |
| 1723-1725 | RESTATES | One step on the bottom in both states | restates the assignment | — |
| 1732-1733 | DECISION | The hop owns the frame while it runs | hop retargets instead of cancelling | adr: none — docs/island.md 15 records it; alts: cancel the hop on resize |
| 1740-1740 | MARK | // MARK: - Content | navigation directive (kept per user) |  |
| 1748-1753 | DECISION | Answered by the host rather than here: one | row click fans out via the host | adr: none — docs/island.md 41 records it; alts: fold locally |
| 1777-1778 | DECISION | A row built on this tick has to inherit | a new row must inherit the on-screen gate | adr: none — docs/island-pill.md 37 records the gate; alts: let the ring start |
| 1781-1782 | RESTATES | New views start visible; keep them in step | restates the alpha loop | — |
| 1798-1798 | RESTATES | Add, refresh or drop the inert `+k more` row | restates the function name and branches | — |
| 1815-1825 | DECISION | Add or drop the one inert line the card shows | why an empty card shows a line rather than bare padding | no ADR — second copy of docs/island.md |
| 1836-1838 | DECISION | The alpha is set on creation, not left to `rebuildRows` | a fold can create it, and a folded card holds alpha 0 | no ADR — trivially reversible local ordering |
| 1845-1852 | DECISION | The block the card draws for the head question | one construction feeds measure and draw; why `1 of N` is 1 | no ADR — second copy of docs/island.md, docs/adr/0001 |
| 1876-1878 | DECISION | Whether the card is drawing a field's text field | a list draft cannot be read off the answer | no ADR — second copy of docs/island.md |
| 1885-1885 | RESTATES | What the text field shows: the typed answer itself | names the two branches immediately below | — |
| 1893-1899 | DECISION | Height the question block costs the card right now | measure at the block's own column, not the card's | no ADR — reversible, no rejected alternative |
| 1907-1908 | RESTATES | The question block's text column on this screen | restates the subtraction it sits above | — |
| 1915-1920 | RESTATES | Add, refresh or drop the question block under the waiting row | the changed-report contract is the `@discardableResult` return | — |
| 1936-1937 | RESTATES | The alpha is set on creation, not left to `rebuildRows` | shorter duplicate of 1836-1838 | — |
| 1949-1950 | DECISION | The block is what shows and hides the text field | keyboard must be reconciled on every rebuild | no ADR — second copy of docs/island.md |
| 1955-1962 | DECISION | The collapsed pill's readouts, as one dictionary | one dictionary keeps ring and badge in step | no ADR — second copy of docs/island-pill.md |
| 1965-1967 | DECISION | The one-core percentage with its fractional part still on it | unit rides with the value so a unit pick repaints | no ADR — second copy of docs/island-pill.md |
| 1972-1978 | DECISION | Sessions per state, for the pill. Every state is counted | no ranking here; the pill owns the order | no ADR — second copy of docs/island-pill.md |
| 1987-1987 | MARK | // MARK: - Show / hide | navigation directive (kept per user) |  |
| 1989-1995 | DECISION | Whether the card's rows are really on screen | an unseen mark must not keep the shared ticker subscribed | no ADR — second copy of docs/island-pill.md |
| 1998-1999 | RESTATES | Push that to every row's mark | restates the loop and its call sites | — |
| 2014-2017 | DECISION | A card that comes back on screen comes back with no dismissal | a latch set off screen must not greet the returning pointer | no ADR — second copy of docs/island-alert.md |
| 2019-2021 | RESTATES | Now that the pill is really on screen its status light may animate | names the assignment and its twin in `hide()` | — |
| 2032-2035 | DECISION | An alert cannot outlive the card it was showing | why hide is the only alert death but the timer | no ADR — second copy of docs/island-alert.md |
| 2037-2038 | DECISION | The question's deadline dies with the panel too | a deadline must not fold an off-screen card | no ADR — second copy of docs/menubar-and-reminders.md |
| 2042-2043 | DECISION | Off screen, no form has been "already opened" | the auto-open marker is cleared on hide | no ADR — reversible bookkeeping |
| 2045-2047 | DECISION | A dismissal latch dies with the panel too | a returning island must not ignore a pointer already there | no ADR — second copy of docs/island-alert.md |
| 2054-2055 | DECISION | An off-screen card holds no keyboard | typing goes back to the terminal | no ADR — second copy of docs/adr/0001, docs/island.md |
| 2059-2061 | DECISION | Off screen means nothing may keep animating | ticker and card marks stop with the panel | no ADR — second copy of docs/island-pill.md |
| 2068-2068 | MARK | // MARK: - Expansion | navigation directive (kept per user) |  |
| 2070-2072 | RESTATES | Open or close the card. `duration` is the alert's | restates the optional parameter and its default | — |
| 2077-2078 | DECISION | Anything *else* opening the card supersedes a dismissal | an alert is news, not the hover machine second-guessing | no ADR — second copy of docs/island-alert.md |
| 2081-2082 | DECISION | The dwell is timed against the rect `evaluateHover` sees | folded dwell time must not carry onto the open card | no ADR — local, reversible |
| 2085-2086 | DECISION | A fold ends the card's one keyboard moment | typing returns now, not on the next tick | no ADR — second copy of docs/island.md |
| 2088-2089 | DECISION | Before the guard: the card's rows follow `expandedState` | a mark must stop when the fold starts | no ADR — local statement order |
| 2102-2103 | DECISION | Begin the unprompted open's fall | first frame before the timer, so no flash at rest | no ADR — second copy of docs/island.md |
| 2136-2136 | RESTATES | Stop the fall without touching the frame | names what the body does | — |
| 2143-2143 | MARK | // MARK: - Hop | navigation directive (kept per user) |  |
| 2145-2147 | DECISION | Re-arm the hop one cycle at a time | only an armed alert's on-screen card hops | no ADR — second copy of docs/island.md |
| 2161-2163 | DECISION | One hop. The pointer's own rect is the rest frame | skipping under a still pointer keeps clicks still | no ADR — second copy of docs/island.md |
| 2185-2187 | DECISION | The hop's ground can vanish mid-cycle | the sample that sees it returns the card to rest | no ADR — second copy of docs/island.md |
| 2195-2195 | DECISION | A burst is several hops back to back | rest belongs between bursts | no ADR — second copy of docs/island.md |
| 2229-2232 | DECISION | The pointer has rested on the card | the dwell ends one motion across every panel | no ADR — second copy of docs/island.md |
| 2239-2241 | DECISION | Leave the card on its rest frame | only a running sampler owns the frame | no ADR — second copy of docs/island.md |
| 2252-2254 | RESTATES | Only an armed alert's own card hops; a question card outranks | repeats `hopEligible`'s expression in prose | — |
| 2257-2257 | RESTATES | Whether the card is one a hop could belong to at all | restates the property name and body | — |
| 2262-2263 | RESTATES | One sampler for every frame sequence this file drives | the `[weak self]` capture in the body says it | — |
| 2273-2274 | DECISION | The window is sized to its visible bounds | the frame change is also the hit-test region | no ADR — reversible |
| 2278-2279 | RESTATES | Flush against the top edge: the card's own `draw` | points at `draw`, which says the same | — |
| 2281-2283 | DECISION | The gap is the expanded card's alone | collapsed rows must keep the pill's geometry | no ADR — second copy of docs/island.md |
| 2285-2287 | DECISION | One step on the bottom in both states | the permanent footer retired the conditional step | no ADR — second copy of docs/island.md |
| 2297-2300 | DECISION | Everything the card holds that is not the collapsed pill | `hitTest` gates on the same alpha | no ADR — second copy of docs/island.md |
| 2324-2339 | DECISION | Move the panel's window to `target` | a direct `setFrame` does not cancel an animation in flight | no ADR — second copy of docs/island.md |
| 2342-2343 | DECISION | A frame change that is not the drop's own ends the fall | a content resize retargets, everything else cancels | no ADR — second copy of docs/island.md |
| 2356-2358 | DECISION | Resize an open card (the fold moved, or the rows | an animated animator supersedes an open still in flight | no ADR — second copy of docs/island.md |
| 2363-2363 | MARK | // MARK: - Hover | navigation directive (kept per user) |  |
| 2365-2370 | DECISION | Poll the pointer against the island's *intended* rect | a tracking area oscillates under the frame animation | no ADR — second copy of docs/island.md |
| 2374-2377 | DECISION | **The dwell is measured here and nowhere else** | only this poll sees the pointer; a graze is no decision | no ADR — second copy of docs/island.md |
| 2389-2393 | DECISION | **The latch, and the only place it can be released** | a dismissal holds until the pointer actually leaves | no ADR — second copy of docs/island-alert.md |
| 2405-2406 | RESTATES | Collapsed: the pill plus downward slack | restates the guard and the offset | — |
| 2426-2428 | DECISION | The delays are one-shot | a naive reschedule pushes the deadline every tick | no ADR — second copy of docs/island.md |
| 2432-2434 | DECISION | The latch is checked here as well as in `evaluateHover` | a second caller would silently bypass a dismissal | no ADR — defensive duplicate, assumption stated |
| 2447-2453 | DECISION | **An alert's or a question's card is not the hover poll's | the poll would fold the card 0.2s after it opened | no ADR — second copy of docs/island-alert.md |
| 2470-2470 | MARK | // MARK: - Question | navigation directive (kept per user) |  |
| 2472-2472 | RESTATES | The field the card is on, or the form's first | restates the ternary below | — |
| 2480-2482 | DECISION | One click on an option row. `Other…` is not a value | `Other…` starts text mode or a draft | no ADR — second copy of docs/island.md |
| 2485-2486 | DECISION | Picking a row is also how the text row closes | the answer is replaced, not left behind hidden | no ADR — second copy of docs/island.md |
| 2490-2491 | DECISION | A list's picked values stay untouched while the draft | `Other…` adds to them, it does not replace | no ADR — second copy of docs/island.md |
| 2496-2497 | DECISION | The text field exists only after that push has been drawn | async push ordering forces the keyboard hand-off here | no ADR — local, reversible |
| 2505-2505 | RESTATES | A multiselect accumulates: the same row again takes the value | restates the if/else toggle below | — |
| 2516-2518 | DECISION | A single choice is the whole answer | step for a single choice, stay for a multiselect | no ADR — second copy of docs/island.md |
| 2529-2531 | DECISION | A keystroke in the free-text field | text answer is the text; a list string is a draft | no ADR — second copy of docs/island.md |
| 2541-2542 | DECISION | Enter on a list field's `Other…` row | the draft is added; empty only closes the row | no ADR — second copy of docs/island.md |
| 2548-2550 | DECISION | Escape in the free-text row: back to the field's options | a field with no rows of its own refuses | no ADR — second copy of docs/island.md |
| 2557-2558 | RESTATES | A chevron: step to the next or previous field | restates the body | — |
| 2568-2569 | RESTATES | The answers picked for the head form, dropping empty ones | restates the `isEmpty` guard | — |
| 2580-2582 | RESTATES | Whether `Send` may be pressed: every required field | restates the three guards | — |
| 2592-2595 | DECISION | `Send`: one reply carrying every field's answer | the form leaves via the monitor's completion | no ADR — second copy of docs/adr/0001 |
| 2602-2604 | DECISION | Take the keyboard for the free-text answer | a non-activating panel that can become key | no ADR — second copy of docs/adr/0001 |
| 2611-2613 | DECISION | Give the keyboard back, because the card's one keyboard moment | resigning key returns typing to the terminal | no ADR — second copy of docs/adr/0001 |
| 2621-2623 | DECISION | Reconcile the keyboard with what the card is actually showing | every text-mode exit must return the typing | no ADR — duplicate of 1949-1950 |
| 2632-2634 | DECISION | The last pending form settled: the card is no longer the question's | hands the card back as the alert's timer does | no ADR — second copy of docs/island-alert.md |
| 2642-2647 | DECISION | Arm (or re-arm) the question's own fold deadline | once per showing; the pointer never moves it | no ADR — second copy of docs/menubar-and-reminders.md |
| 2667-2667 | MARK | // MARK: - Alert | navigation directive (kept per user) |  |
| 2669-2673 | DECISION | Hold the card for `seconds` and then hand it back | re-arming replaces the deadline, never stacks | no ADR — second copy of docs/island-alert.md |
| 2684-2692 | DECISION | The alert's time is up: drop the mark | hand the fold to the hover machine, not a plain fold | no ADR — second copy of docs/island-alert.md |
| 2698-2702 | DECISION | Take the alert off the card: the mark goes | one exit for every way an alert dies | no ADR — second copy of docs/island-alert.md |
| 2704-2705 | DECISION | A hop in flight owns the frame | ending mid-hop restores the rest frame | no ADR — second copy of docs/island.md |
| 2710-2718 | DECISION | The alert is off, so the card is no longer scoped | full list returns now; the hold was rejected as inexpressible | no ADR — second copy of docs/island-alert.md |
| 2721-2727 | DECISION | The alert's `Hide` button goes with the alert | the footer stays; only rows move the height | no ADR — second copy of docs/island-alert.md |
| 2731-2752 | DECISION | Re-derive the fold from the panel's current state | one place a fold becomes a card; the empty line sits outside the signature | no ADR — second copy of docs/island.md |
| 2758-2760 | DECISION | The question block is content like the empty line | a selection changes no row, so it is outside the signature | no ADR — second copy of docs/island.md |
| 2771-2785 | DECISION | Mark the alerted row and clear the mark from every other row | pid is the exact binding; the alert precedes its row | no ADR — second copy of docs/island-alert.md |
| 2795-2795 | MARK | // MARK: - Window | navigation directive (kept per user) |  |
| 2797-2798 | KEEP | Non-key by construction: the island must never pull focus | a non-keyable panel of an accessory app gets no mouse events | shape: platform workaround; loss: a reader sets `canBecomeKey` false and every hover and click path dies. First clause is stale — `focusQuestionText` calls `makeKey()`. |
| 2804-2804 | MARK | // MARK: - Card | navigation directive (kept per user) |  |
| 2806-2811 | RESTATES | Draws the black capsule (radius per state) and routes clicks | restates the class and its four children | — |
| 2816-2819 | RESTATES | The inert `+k more` row, when the list was folded | restates ownership and the `hitTest` fact below | — |
| 2823-2826 | RESTATES | The inert line the card shows when it has **no session | restates ownership and the height it names | — |
| 2830-2832 | RESTATES | The alert's `Hide` button, in the footer's row **left | restates placement and when it is nil | — |
| 2836-2838 | RESTATES | The question card's `Send`, immediately **left of `Hide`** | restates placement and the disabled rule | — |
| 2842-2845 | RESTATES | The question block under the waiting row, when a form | restates ownership, order and height | — |
| 2849-2855 | DECISION | The footer's gear, and the card's only control | the card owns a non-data control; frame from `layout` | no ADR — second copy of docs/island.md |
| 2857-2859 | DECISION | Height of a one-line row. A row is as tall as | the injected constant keeps card and budget in step | no ADR — second copy of docs/island.md |
| 2863-2863 | RESTATES | What each stacked line beyond the first adds to that row. | restates the property name | — |
| 2867-2869 | DECISION | Height of the folded `+k more` tail: 14 | a shared number so frame and layout cannot drift | no ADR — second copy of docs/island.md |
| 2875-2884 | DECISION | Air between two adjacent session rows — **between them only** | pushed to 0 collapsed because the rows stay in the pill | no ADR — second copy of docs/island.md |
| 2899-2900 | RESTATES | First child, so every other view this card gains | restates the add-before-all-others line | — |
| 2908-2908 | RESTATES | Height a row view needs, from the lines it currently shows. | restates the formula | — |
| 2913-2916 | RESTATES | Height of the line that stands in for the rows | restates `{ rowHeight }` | — |
| 2919-2923 | DECISION | Height the card needs for the content it currently holds | one source of truth for the expanded height | no ADR — second copy of docs/island.md |
| 2926-2927 | RESTATES | The air between the rows, which is the same sum | restates the `islandRowGaps` call | — |
| 2929-2933 | DECISION | The line is counted only when it is on the card | counting a line `layout` will not place was a real bug | no ADR — second copy of docs/island.md |
| 2935-2936 | RESTATES | The `+k more` footnote is the list's last element | restates the add order | — |
| 2938-2939 | RESTATES | The question block sits between that footnote and the footer | restates the order and the add | — |
| 2945-2948 | DECISION | Height of the card's footer row: **always** its own 20 | the permanent gear made the footer unconditional | no ADR — second copy of docs/island.md |
| 2953-2959 | DECISION | Anything not claimed by a row or a control is inert | explicit click routing; summary and line stay inert | no ADR — second copy of docs/island.md |
| 2963-2973 | DECISION | **The gear first, and before anything else.** | the gear stays live under an alert; the alpha gate is load-bearing | no ADR — second copy of docs/island.md |
| 2978-2979 | KEEP | The button itself, not `actionButton.hitTest` | AppKit would descend and hand the click to the label inside | shape: platform traversal workaround; loss: a reader "simplifies" to `hitTest` and the button goes dead over its own label. |
| 2988-2990 | DECISION | The question block, descended into: its option rows | a form must swallow clicks on its blank parts | no ADR — second copy of docs/island.md |
| 3003-3003 | RESTATES | Each row is as tall as the lines it shows | restates `height(of:)` | — |
| 3007-3009 | RESTATES | Between rows, and only there | restates the `index < count - 1` condition | — |
| 3013-3015 | DECISION | The line that stands in for an empty list, in the rows' own column | text starts in the folder column, not under a missing glyph | no ADR — reversible placement detail |
| 3020-3021 | DECISION | The folded tail closes the list, immediately under its last row | a clipped option must not read as a fourth option | no ADR — second copy of docs/island.md |
| 3026-3027 | RESTATES | Under the list (and its tail), in the waiting row's **text column** | names the two insets used below | — |
| 3037-3043 | DECISION | The footer closes the card: the last row, under everything | the gear is the footer's fixed point | no ADR — second copy of docs/island.md |
| 3051-3053 | DECISION | `Hide` keeps the footer's trailing end but now sits **left of the gear** | the gear keeps the corner; `Hide` queues behind it | no ADR — second copy of docs/island-alert.md |
| 3063-3063 | RESTATES | `Send` sits left of `Hide` — the order the footer reads in | restates the frame arithmetic | — |
| 3082-3086 | DECISION | Flatten the top: the surface hangs from the screen's top edge | one shape for notched and stand-in screens | no ADR — second copy of docs/island.md |
| 3092-3092 | MARK | // MARK: - Collapsed content | navigation directive (kept per user) |  |
| 3094-3133 | DECISION | The collapsed pill's content, split by the physical cutout | two readings; every state gets a slot; two failed designs | no ADR — second copy of docs/island-pill.md |
| 3136-3140 | DECISION | The states the **right** flank shows, one badge each | the order mirrors the card's ranking | no ADR — second copy of docs/island-pill.md |
| 3143-3148 | DECISION | The state the **left** flank's slot shows | named apart because one urgency list was a lie | no ADR — second copy of docs/island-pill.md |
| 3151-3154 | DECISION | Every status the pill gives a slot to | one list so neither flank forgets a state | no ADR — second copy of docs/island-pill.md |
| 3157-3160 | DECISION | Space between two elements sitting in the same region | 6 must out-read the badge's 4.5pt glyph gap | no ADR — reversible constant rationale |
| 3163-3164 | RESTATES | Clearance kept between the drawn content and each edge | restates the constant | — |
| 3167-3168 | RESTATES | Breathing room on top of that minimum | restates the constant | — |
| 3171-3185 | DECISION | Least width the **stand-in capsule** needs | a floor under the share, counted even with the gate off | no ADR — second copy of docs/island-pill.md |
| 3196-3200 | DECISION | Width of **both** flanks of the notched pill | symmetry = the wider side; the smaller reading trims counts | no ADR — second copy of docs/island-pill.md |
| 3203-3212 | DECISION | What the **left** flank's content costs at its widest | the sum, and the 72.150 provision for both units | no ADR — second copy of docs/island-pill.md |
| 3217-3234 | DECISION | Where the left flank's content starts | a fixed offset keeps the ring a landmark | no ADR — second copy of docs/island-pill.md |
| 3239-3242 | DECISION | Space between the running count and the CPU readout | 6 means "same group"; the readout is not | no ADR — second copy of docs/island-pill.md |
| 3245-3248 | DECISION | The gate for the readout, read from `UserDefaults` | the view needs its own copy for launch geometry | no ADR — second copy of docs/island-pill.md |
| 3253-3264 | DECISION | Width the readout is **provisioned** at | provision at the wider unit's ceiling; trimming is silent | no ADR — second copy of docs/island-pill.md |
| 3267-3269 | DECISION | What the readout costs the flank when its gate is on | gate off restores the pre-readout geometry | no ADR — second copy of docs/island-pill.md |
| 3272-3278 | DECISION | Where the readout starts inside the left flank | a second pinned inset, not a third block item | no ADR — second copy of docs/island-pill.md |
| 3284-3297 | DECISION | Least width the right flank needs | two digits because trimming a count fails silently | no ADR — second copy of docs/island-pill.md |
| 3303-3316 | DECISION | Least width the left flank needs | 123 stays under the right's 130, leaving 7pt | no ADR — second copy of docs/island-pill.md |
| 3321-3323 | DECISION | Width of a two-digit count at the font the counts | `islandLabelWidth`, and tabular digits | no ADR — second copy of docs/island-pill.md |
| 3326-3328 | RESTATES | What one badge costs at the widest count | restates the sum below | — |
| 3335-3341 | DECISION | Sessions in each state, straight from the caller | one dictionary so ring and badge cannot drift | no ADR — second copy of docs/island-pill.md |
| 3350-3354 | KEEP | The OpenCode server tree's CPU as a share of **one core** | unit and range a `Double?` cannot state | shape: value unit/range/provenance; loss: a reader publishes a machine percent into a one-core field and every cap and deadband is wrong. |
| 3363-3367 | DECISION | **Which unit that one-core number is drawn in** | own `didSet` because the same `Double` passes the equality guard | no ADR — second copy of docs/island-pill.md |
| 3375-3377 | DECISION | Whether the island is on screen, forwarded to the left flank's mark | nothing drawn depends on it; the mark must not turn unseen | no ADR — second copy of docs/island-pill.md |
| 3389-3393 | DECISION | The left flank's status light, and one badge group per state | badges exist only as counts; the mark never hides | no ADR — second copy of docs/island-pill.md |
| 3398-3400 | DECISION | The server's CPU, in the left flank past the running count | always present while gated; a vanishing element drags neighbours | no ADR — second copy of docs/island-pill.md |
| 3421-3432 | DECISION | Fill the pill from `counts`: the mark's state first | both sides filled here; the ring tint is `IslandRing`'s | no ADR — second copy of docs/island-pill.md |
| 3447-3457 | DECISION | Push the server's CPU and the unit it is drawn in | must never touch the ring; the unit goes in first | no ADR — second copy of docs/island-pill.md |
| 3464-3467 | DECISION | Point one badge at a status and a count | the failed design drew the flanks separately, 8pt vs 12pt | no ADR — second copy of docs/island-pill.md |
| 3469-3471 | DECISION | The **running** slot has no glyph: the ring beside it | a missing glyph drops the badge whole | no ADR — second copy of docs/island-pill.md |
| 3486-3492 | DECISION | The pill's badge vocabulary: the one place a status | the running glyph is nil; the arrow-circle said it twice | no ADR — second copy of docs/island-pill.md |
| 3504-3504 | RESTATES | The same constant the ring is stroked with | restates the `runningTint` case below | — |
| 3514-3515 | RESTATES | The running badge belongs to the left flank | restates the two lines below | — |
| 3519-3524 | DECISION | The window is positioned so the cutout's left edge | the cutout sits at `islandFlank`, so both regions are that wide | no ADR — second copy of docs/island-pill.md |
| 3527-3530 | DECISION | Left flank: **pinned** at `leftContentInset` | pinning keeps the ring still while the count moves | no ADR — second copy of docs/island-pill.md |
| 3536-3540 | DECISION | The readout is its **own** pinned element | two always-present elements, two pinned insets | no ADR — second copy of docs/island-pill.md |
| 3543-3544 | DECISION | Right flank: **centred** — it holds a tally whose badges | peers, with no always-present element | no ADR — second copy of docs/island-pill.md |
| 3548-3550 | DECISION | No cutout: the ring, the running badge and the rest | one region, so one alignment | no ADR — second copy of docs/island-pill.md |
| 3554-3556 | DECISION | Last, after the running count, and only while its gate | a zero-width element would still cost a `groupGap` | no ADR — reversible layout detail |
| 3562-3562 | RESTATES | How `place` puts a block of elements inside its region. | restates the signature | — |
| 3564-3566 | DECISION | Centre the block, so both edges get the same clearance | a group reflow, not a landmark moving | no ADR — second copy of docs/island-pill.md |
| 3568-3570 | DECISION | Pin the block's leading edge `inset` inside the region | the ring is always there, so it is a landmark | no ADR — second copy of docs/island-pill.md |
| 3574-3604 | DECISION | Lay elements out left-to-right inside `region` | centring vs anchoring, pinning, and the clamp backstops | no ADR — second copy of docs/island-pill.md |
| 3633-3636 | RESTATES | Anything the collapsed pill lays out in a flank or | the protocol's members and three conformers show its role | — |
| 3641-3659 | DECISION | One badge on the collapsed pill — the running one | one marker construction and the rejected 8pt dot are already the doc's | second copy: `docs/island-pill.md` ("Right flank: the tally") |
| 3662-3665 | DECISION | The badge's leading glyph, already tinted for its status, or | nil-marker means "no badge", not "no glyph", a distinction the doc states | second copy: `docs/island-pill.md` |
| 3670-3671 | DECISION | How many sessions the badge counts. **This is what makes | zero count = badge does not exist, already the doc's rule | second copy: `docs/island-pill.md` |
| 3681-3681 | RESTATES | Drop the badge: no glyph, no count. The caller hides | the two assignments are the whole method | — |
| 3687-3690 | DECISION | The pill's number font and the metrics the pill's own | widths derived from the drawn font, already the doc's | second copy: `docs/island-pill.md` |
| 3693-3696 | DECISION | The line box an 11pt count asks for — **14pt**, | measured line box and its reader are already the doc's | second copy: `docs/island-pill.md` |
| 3703-3707 | DECISION | Where the count's baseline falls, measured from the top of | baseline derivation and why centres cannot align are the doc's | second copy: `docs/island-pill.md` |
| 3712-3723 | DECISION | Point size and weight of every badge glyph on the | one point size, measured ink, extent-vs-core: doc owns the rule | second copy: `docs/island-pill.md`; harness name `silhouetteMatch` resolves to no repo file |
| 3727-3727 | RESTATES | Space between a badge's glyph and its count. | the name and `4.5` are the whole fact | — |
| 3730-3731 | RESTATES | A badge's glyph, built exactly as `widestGlyphWidth` measures it | parameter and call show glyph, tint and accessibility description | — |
| 3738-3739 | DECISION | Width of a two-digit count at the width the cell | "two digits is the provision" is already the doc's bound | second copy: `docs/island-pill.md` |
| 3746-3750 | STALE | Width of the widest status glyph at the pill's point | documents `arrow.clockwise.circle.fill`, which nothing draws | `rg arrow.clockwise.circle.fill` → 2 hits, both comments; also in `docs/island-pill.md` |
| 3782-3787 | DECISION | Full width of the badge: the glyph and its gap | zero-without-count and fixed height are already the doc's | second copy: `docs/island-pill.md` |
| 3795-3796 | RESTATES | Where the count starts: past the glyph and its gap | the ternary is the whole rule | — |
| 3801-3802 | RESTATES | The height is `countLineHeight` — the same number `countBaseline(atHeight:)` is | restates the two lines below it | — |
| 3822-3825 | DECISION | Only the glyph's own visibility is the glyph's business. A | glyph/count visibility drawn separately, already the doc's | second copy: `docs/island-pill.md` |
| 3831-3831 | MARK | // MARK: - The server's CPU | navigation directive (kept per user) |  |
| 3833-3843 | DECISION | **What the readout's percentage is a percentage *of*.** The sampler | one-core contract, why it is a setting, the provision: doc owns all | second copy: `docs/island-pill.md`; sampler half in `docs/session-monitoring.md` |
| 3846-3846 | RESTATES | Percentage of the whole machine: every logical core busy reads | defines a case the doc already defines | second copy: `docs/island-pill.md` |
| 3848-3848 | RESTATES | Percentage of one core: `100` is one core saturated, and | same | second copy: `docs/island-pill.md` |
| 3851-3854 | DECISION | **Default `machine`** — the unit the setting was added with, | default, key and why geometry is unaffected are the doc's | second copy: `docs/island-pill.md` |
| 3863-3864 | RESTATES | Menu wording, sentence case like every other pick in the | the switch is the wording; sentence case is the card's one style | — |
| 3872-3873 | DECISION | The machine denominator, read once from the same process info | denominator and one-machine-point-is-`cores` are the doc's | second copy: `docs/island-pill.md` |
| 3876-3876 | RESTATES | The published one-core share, in this unit's own scale. | the switch body is the sentence | — |
| 3884-3887 | DECISION | The highest value this unit can draw, and therefore the | hardware ceilings, no four-digit allowance: doc owns both | second copy: `docs/island-pill.md` |
| 3895-3904 | DECISION | How still the number is held: the shown value only | 3 one-core points, both failures, already the doc's | second copy: `docs/island-pill.md` |
| 3912-3919 | DECISION | Where the readout stops being quiet — **half a core, | half-a-core threshold and the rejected fixed percent are the doc's | second copy: `docs/island-pill.md` |
| 3927-3930 | DECISION | The value the label will actually draw: rounded to the | hold-the-displayed-value rule is the doc's | second copy: `docs/island-pill.md` |
| 3938-3946 | DECISION | The string for one published value, in this unit's format. | why the formats differ and the width ceiling are the doc's | second copy: `docs/island-pill.md` |
| 3954-3954 | RESTATES | The same string from the raw, one-core value the pill | guard, clamp and delegate are the body | — |
| 3961-3995 | DECISION | The OpenCode **server tree's** CPU — the server process and | prefix, one tint, `%`, no glyph, never drives the ring: doc owns all | second copy: `docs/island-pill.md`; tree scope in `docs/session-monitoring.md` |
| 3998-3999 | DECISION | 9.5pt, medium, tabular: smaller than the 11pt counts because it | size is visible; "detail not peer" is reversible type hierarchy | no ADR: reversible; alts: 11pt peer size |
| 4002-4011 | DECISION | **The widest string either unit can draw**, measured: `CPU · | max-over-units provision and its measurements are the doc's | second copy: `docs/island-pill.md` |
| 4020-4021 | DECISION | The **one-core** share the caller published (`0…999`, fractional); nil = | unit separate from value, nil = unknown: doc states it | second copy: `docs/island-pill.md` |
| 4029-4033 | DECISION | Which unit the readout draws, and a change here **repaints | the equality-guard trap and repaint on pick are the doc's | second copy: `docs/island-pill.md` |
| 4041-4044 | DECISION | The value actually drawn — **in `unit`'s scale and at | held at display precision so deadband/tint agree: doc's | second copy: `docs/island-pill.md` |
| 4068-4070 | DECISION | The label's ink width, and **0 while unknown** — nothing | zero-while-unknown and provision-elsewhere are the doc's | second copy: `docs/island-pill.md` |
| 4075-4084 | DECISION | **The readout sits on the count's baseline, not in a | baseline derivation and the replaced 0.1875pt raise are the doc's | second copy: `docs/island-pill.md`; names the removed `labelRaise` |
| 4101-4104 | DECISION | The cap, the step and the deadband all belong to | per-unit members because `shown` is per-unit: doc's rule | second copy: `docs/island-pill.md` |
| 4110-4113 | DECISION | Re-draw what is already held, in a different unit. The | drop-and-reapply on unit change is the doc's | second copy: `docs/island-pill.md` |
| 4120-4124 | DECISION | **The decimal separator is always `.`.** `String(format:)` takes no locale, | locale-free `String(format:)` trap is the doc's | second copy: `docs/island-pill.md` |
| 4127-4132 | DECISION | **Attention is ink, not colour.** The pill's colours belong to | threshold-as-ink with both alphas is the doc's | second copy: `docs/island-pill.md` |
| 4138-4138 | MARK | // MARK: - The running mark | navigation directive (kept per user) |  |
| 4140-4165 | DECISION | The app's one running mark — a hollow ring with | four surfaces, one speed, one tint: doc owns all of it | second copy: `docs/island-pill.md` |
| 4168-4178 | DECISION | Degrees of the ring left open. A three-quarter ring is | 90° with the 3-stroke-width floor is the doc's | second copy: `docs/island-pill.md` |
| 4181-4183 | DECISION | Angle the ring rests at when it is not turning. | gap centred on 12 o'clock is the doc's | second copy: `docs/island-pill.md` |
| 4186-4195 | DECISION | The ring's stroke, as a share of its diameter, and | ratio plus floor, and that the floor binds everywhere: doc's | second copy: `docs/island-pill.md` |
| 4203-4206 | DECISION | The tick interval and the angular step: the ring's *cadence* | cadence/speed pair and 300°/s are the doc's | second copy: `docs/island-pill.md` |
| 4210-4211 | RESTATES | Seconds per revolution, derived from the two above so the | the expression is the derivation | — |
| 4214-4216 | DECISION | The ring's angle `time` into the revolution. Absolute (measured from | clock phase, direction and shared phase are the doc's | second copy: `docs/island-pill.md` |
| 4223-4250 | DECISION | The pill's ceiling for the ring's diameter, and the air | 12pt-lands-on-ink, clamp, rejected 14/24 caps are the doc's rule | second copy: `docs/island-pill.md` |
| 4254-4256 | RESTATES | The pill's rule for the ring's diameter in a pill | `max(0, min(diameterCap, height - 2 * inset))` is the body | — |
| 4261-4263 | DECISION | The mark's tint while something is running. One constant: the | one orange across surfaces is the doc's | second copy: `docs/island-pill.md` |
| 4266-4270 | DECISION | The mark's tint when nothing is running: a dim neutral, | resting tint carrying state under Reduce Motion is the doc's | second copy: `docs/island-pill.md` |
| 4273-4277 | DECISION | The one construction of the mark's shape: an arc whose | shared path, sized by outer edge: doc's | second copy: `docs/island-pill.md` |
| 4293-4304 | DECISION | The mark as an `NSImage`, for the two surfaces that | canvas + measured-ink contract for menubar/dropdown is the doc's | second copy: `docs/island-pill.md` |
| 4319-4321 | RESTATES | The size `image(pointSize:angle:)` returns an image at. A layout that | the body returns `markGeometry().canvas` | — |
| 4326-4335 | DECISION | Outer diameter of the ink of a `*.circle.fill` status glyph | `fittedTo` scaling to 13.125 is the doc's | second copy: `docs/island-pill.md` |
| 4342-4342 | MARK | // MARK: Measurement | navigation directive (kept per user) |  |
| 4344-4349 | DECISION | The disc the mark stands in for: the check-circle, which | check-circle over the error triangle is reversible and unrecorded | no ADR: reversible; alts: error triangle's wider ink |
| 4358-4361 | DECISION | The measured box and ink of each distinct symbol configuration, | memoisation rationale is visible from the cache and the 8× scan cost | no ADR: reversible; alts: measure per frame |
| 4364-4366 | KEEP | Share of the image box a disc's ink occupies, as | value-provenance: nothing else states where `0.857` comes from | shape: provenance of a magic ratio (trim to one line) + loss: a reader takes it as arbitrary, deletes the fallback, and a failed symbol draw becomes a zero-width ring |
| 4383-4386 | DECISION | Size of a symbol's image, i.e. its box rather than | box-vs-ink distinction and that both are measured is the doc's | second copy: `docs/island-pill.md` |
| 4394-4395 | RESTATES | Diameter of a glyph's circle, measured from its opaque bounds | the name and the alpha-scan body say it | — |
| 4424-4433 | DECISION | The island's one tick source. Every live ring on the | one shared timer, per-row cost, menubar exception: doc's | second copy: `docs/island-pill.md` |
| 4441-4442 | KEEP | The handler must capture its view weakly: this class is | api contract: the subscriber dictionary is the only owner | shape: caller contract + loss: a strong capture leaks the ring's view for the app's lifetime and the view never deinits to unsubscribe |
| 4462-4463 | DECISION | The ticker exists only while somebody is playing. A quiet | no timer when nothing plays is the doc's | second copy: `docs/island-pill.md` |
| 4471-4473 | KEEP | A snapshot, because a handler whose gate has closed unsubscribes | stdlib constraint: a handler unsubscribes while the dictionary is iterated | shape: platform/vendor workaround + loss: deleting `Array(...)` traps on mutation-during-iteration in the tick that is meant to catch a closed gate |
| 4478-4563 | DECISION | The left flank's status light: a hollow ring with a | never-hidden, two channels, Reduce Motion, three gates: doc owns all | second copy: `docs/island-pill.md` |
| 4566-4575 | DECISION | Every number about the ring's *shape* — its gap, its | "numbers live in `IslandRing`, no width of its own" is the doc's | second copy: `docs/island-pill.md`; dangling — attaches to no declaration |
| 4577-4580 | DECISION | The mark's diameter when the surface sets it, instead of | rows set it, pill takes the height rule: doc's | second copy: `docs/island-pill.md` |
| 4585-4588 | DECISION | Whether a session is running. The caller sets this from | ring and badge fed by one count is the doc's invariant | second copy: `docs/island-pill.md` |
| 4592-4593 | RESTATES | The tint changed, so the mark must be redrawn whether | the adjacent `needsDisplay = true` is the sentence | — |
| 4599-4600 | RESTATES | What the ring is drawn in: the running tint or | the ternary is the whole rule | — |
| 4603-4607 | DECISION | Whether the island is actually on screen, set by the | present/hide as the only ordering points is the doc's | second copy: `docs/island-pill.md` |
| 4618-4622 | DECISION | How far the **pill's** mark sits below the geometric centre, | 0.5 drop, eye's number, rows take none: doc's | second copy: `docs/island-pill.md` |
| 4626-4627 | DECISION | Drawn in the standard, unflipped space, like the menubar's mark, | unflipped space keeps one rotation sign | no ADR: reversible; alts: flipped view with negated angle |
| 4632-4633 | DECISION | Re-read Reduce Motion when the system says it changed, so | re-read on the notification without relaunch is the doc's | second copy: `docs/island-pill.md` |
| 4649-4650 | RESTATES | Leave the shared ticker the moment this mark goes away: | deinit calling `stopTicking()` is the sentence | — |
| 4656-4658 | RESTATES | Width for layout: the mark's own diameter at this height, | `markDiameter ?? IslandRing.diameter(forHeight:)` is the body | — |
| 4663-4665 | RESTATES | The three gates on the *motion* — the mark itself | `running && !reduceMotion && onScreen` is the body | — |
| 4672-4675 | DECISION | Start or stop turning. `shouldPlay` is the only thing that | gates re-checked per tick, CPU rule: doc's | second copy: `docs/island-pill.md` |
| 4681-4685 | DECISION | A ring that is not playing — reduced motion, nothing | reset to resting angle so a still mark reads deliberate: doc's | second copy: `docs/island-pill.md` |
| 4693-4695 | DECISION | Subscribe to the island's one tick source rather than starting | subscribe instead of owning a timer is the doc's | second copy: `docs/island-pill.md` |
| 4706-4709 | DECISION | One step, handed in by the shared ticker: the angle | per-tick re-check and self-unsubscribe are the doc's | second copy: `docs/island-pill.md` |
| 4724-4725 | DECISION | The same path the image renderer strokes into its canvas | one construction for view and image is the doc's | second copy: `docs/island-pill.md` |
| 4733-4733 | MARK | // MARK: - Row | navigation directive (kept per user) |  |
| 4735-4743 | RESTATES | One clickable session row, stacking up to three lines: folder | the ASCII sketch restates `lines`, `layout()` and `docs/island.md` | second copy: `docs/island.md` (row composition) |
| 4749-4750 | RESTATES | The title, on its own line. Kept as its own | separate field and its tone are the next three lines | — |
| 4755-4757 | DECISION | The last-update stamp, in line 1's right slot immediately right | own field at the trailing edge is the doc's | second copy: `docs/island.md` |
| 4759-4781 | DECISION | How many subagents this session is running, in line 1's | orange bare digits, unpinned slot, 26.56pt: doc owns all | second copy: `docs/island.md`; `candidate-f-orange-slot` resolves to no file |
| 4783-4785 | DECISION | The alert's mark, at the row's leading edge. Inert — | rule-not-wash and which view takes the click are the doc's | second copy: `docs/island-alert.md` |
| 4787-4796 | DECISION | The row's running mark: the same ring the pill's left | resting tint unreachable in a row is the doc's | second copy: `docs/island-pill.md`; also names the removed `arrow.clockwise.circle.fill` |
| 4801-4802 | RESTATES | Band of the context line currently shown, so `layout` can | the stored enum and its one read show it | — |
| 4805-4807 | DECISION | Whether line 1 is carrying a tally this time round. | set in `configure`, read only by `layout`: doc's rule | second copy: `docs/island.md` |
| 4814-4816 | DECISION | The alert's mark on this row, or nil when this | panel is the only writer, mark follows the scoped row | second copy: `docs/island-alert.md` |
| 4825-4827 | DECISION | Whether this row is really on screen — the panel | on-screen = visible && expanded, forwarded to the ring | second copy: `docs/island-pill.md` |
| 4832-4840 | DECISION | Outer diameter of the row's running mark: the disc it | 13.125 from the fitted glyph, rows must match: doc's | second copy: `docs/island-pill.md` |
| 4849-4852 | RESTATES | Number of stacked lines this row currently shows — the | the forwarding expression is the sentence | — |
| 4855-4858 | DECISION | The tally's type and its two widths, all measured off | measured from the row's fonts; one number kind across pill and row | second copy: `docs/island.md` |
| 4864-4867 | DECISION | Width of the widest tally, `9+`, as the cell needs | 18.56 vs 13.2 and the shaved `+` are the doc's | second copy: `docs/island.md` |
| 4874-4877 | DECISION | What the tally takes out of line 1: its own | 26.56, not reserved, folder box give-back: doc's | second copy: `docs/island.md` |
| 4880-4883 | DECISION | The largest tally drawn as digits — ten and above | 1–9 exact, 10+ reads `9+`, tooltip takes the rest: doc's | second copy: `docs/island.md` |
| 4886-4887 | RESTATES | A tally's text: the number up to nine, `9+` above | the clamp is the body | — |
| 4892-4899 | DECISION | Geometry. This view lays its children out by frame — | manual frames over Auto Layout for vertical control | no ADR: local and reversible; alts: Auto Layout |
| 4906-4907 | RESTATES | The lines this row shows, in order, with absent ones | the two `if`s are the order | — |
| 4915-4915 | RESTATES | Flipped so y grows downwards, which puts the name line | `isFlipped = true` plus the centred stack say it | — |
| 4929-4930 | RESTATES | The title is real content, so it stays at the | repeats the two font/alpha lines below it | — |
| 4939-4941 | RESTATES | The context line is deliberately subordinate to both the name | repeats the font/alpha lines around it | second copy: `docs/context-usage.md` (tone ladder) |
| 4946-4948 | DECISION | The stamp borrows the age's font, because it sits in | one font, one step dimmer, laid out as one string: doc's | second copy: `docs/island.md` |
| 4954-4957 | DECISION | The tally borrows the card's subordinate size at the weight | orange, fixed-width field, right-aligned: doc's | second copy: `docs/island.md` |
| 4962-4965 | RESTATES | One field per line is the row's contract, so no | says "belt-and-braces" for a flag the loop already sets | — |
| 4986-4987 | RESTATES | Set once here and never again: the mark is not | `ring.markDiameter = Self.ringDiameter` is the sentence | — |
| 4999-5000 | RESTATES | The title is a line of its own, so it | restates the separate `hasTitleText` handling | — |
| 5004-5005 | RESTATES | An empty string collapses the field's intrinsic width, so the | `stringValue = duration` (empty when omitted) is the code | — |
| 5007-5010 | DECISION | The row's status mark: a tinted SF Symbol for three | symbol-or-ring per state, and recycling, are the doc's | second copy: `docs/island.md` |
| 5017-5025 | DECISION | The tally exists only where the mark does, and that | tally gated on running, colour argument, recycled reset: doc's | second copy: `docs/island.md` |
| 5029-5030 | DECISION | `9+` is the one thing the slot cannot say, so | exact count on the tooltip is the doc's | second copy: `docs/island.md` |
| 5068-5071 | DECISION | Cleared as well as hidden: `configure` also runs on a | recycle-clear and separator-in-text | no ADR: reversible; alts: clear only the label's text |
| 5080-5082 | RESTATES | Stack the row's lines about its midline: the whole block | `centreY` is the sentence | — |
| 5090-5094 | RESTATES | The alert's mark: the row's whole height less its margin | the `NSRect` below is the explanation | second copy: `docs/island-alert.md` (caret is a rule) |
| 5102-5105 | RESTATES | Line 1: status glyph, folder name, and the right slot, | the frame assignments below are the sentence | — |
| 5108-5110 | DECISION | The running mark takes exactly the glyph's box — same | state changes move nothing, already the doc's | second copy: `docs/island-pill.md` |
| 5112-5115 | RESTATES | The stamp is anchored by its own right edge, so | `x: bounds.width - inset - stampWidth` is the sentence | — |
| 5125-5132 | DECISION | Right-aligned age. Its width comes from the text's *unclipped* need, | unclipped width and the 0.8pt clip are the doc's `islandLabelWidth` rule | second copy: `docs/island-pill.md` |
| 5141-5145 | DECISION | The tally, immediately left of the age and inside the | widest-field, right-aligned, constant age x: doc's | second copy: `docs/island.md` |
| 5155-5157 | DECISION | The folder name ends where line 1's right slot begins: at the | pre-tally geometry stays pixel-identical: doc's | second copy: `docs/island.md` |
| 5168-5168 | RESTATES | The other lines run the full width: nothing sits to | `fullWidth` is the sentence | — |
| 5182-5187 | DECISION | The band glyph sits in the status-glyph column — mirroring | glyph under the glyph column, text under the name: doc's | second copy: `docs/context-usage.md` |
| 5204-5206 | DECISION | Context-line colour on the dark card. The warn/critical colours are | system colours on bands, neutrals dimmed: doc's | second copy: `docs/context-usage.md` |
| 5232-5232 | RESTATES | Claim the click so it never bubbles up to the | `mouseDown` calling `onSelect` is the claim | — |
| 5235-5236 | DECISION | The panel is a non-key, non-activating window, so the first | first-click swallow on a non-activating panel: doc's | second copy: `docs/island.md` |
| 5245-5247 | DECISION | The card's hover wash, shared with the alert's button (`islandHoverWash…`): | one wash shared with the button's resting ground | second copy: `docs/island-alert.md` |
| 5257-5266 | DECISION | The row's mark for a status: a tinted SF Symbol, | nil = running, busy colour points at the ring: doc's | second copy: `docs/island-pill.md` |
| 5277-5277 | MARK | // MARK: - Footer | navigation directive (kept per user) |  |
| 5279-5299 | DECISION | The alert's way out: the card's `Hide` button — a | every number borrowed, opacity-only hover, not a row: doc's | second copy: `docs/island-alert.md` |
| 5302-5304 | DECISION | Clicked. Answered by the *host*, with the same dismissal a | host answers with the shared dismissal, no focus | second copy: `docs/island-alert.md` |
| 5307-5307 | RESTATES | The button's label font: the card's subordinate size at regular | the `font` line is the sentence | — |
| 5310-5316 | DECISION | The button's width: its label's **unclipped** need (`islandLabelWidth`) plus the | measured need plus padding, 28.181 vs 24.500: doc's rule | second copy: `docs/island-pill.md` (`islandLabelWidth`) |
| 5325-5327 | RESTATES | Whether the button can be pressed. A disabled button drops | the `applyTone`/`mouseUp` bodies show tone and swallow | — |
| 5356-5358 | DECISION | The layer's colour is plain white and its **alpha is | alpha-as-tone because AppKit cannot animate colour: doc's | second copy: `docs/island-alert.md` |
| 5364-5365 | DECISION | Pure white, with the 0.55/0.7 carried by this view's alpha | one constant colour, one animatable alpha: doc's | second copy: `docs/island-alert.md` |
| 5382-5382 | RESTATES | The wash's own inset, so the button's ground is visibly | `bounds.insetBy(dx: islandHoverWashDX, …)` is the sentence | — |
| 5394-5395 | DECISION | The hover transition: two alphas, the file's own curve, nothing | two alphas, one curve, no scale/pressed/focus | second copy: `docs/island-alert.md` |
| 5414-5417 | KEEP | "Hover by tracking area, the same as the card's rows" | platform constraint: an `NSTrackingArea` on the animating window rect synthesises bogus enter/exit, so the outer rect uses the poll | shape: AppKit tracking-area-vs-frame-animation workaround; loss: reader puts a tracking area back on the island's outer rect (or replaces this subview area with the poll) and hover flaps on every frame animation |
| 5434-5436 | STALE | "Swallow the press — the card's blank area toggles" | no card toggle exists to reach; `IslandCardView` has no `mouseDown`, `hitTest` returns the card whose blank area does nothing | evidence: `rg "toggle"` in IslandPanel.swift returns comments only; `setExpanded` called only from hover/alert (2073); `docs/island.md` "hover-only … inert" |
| 5444-5445 | KEEP | "The panel is a non-key, non-activating window, so without this" | AppKit gives the first click to a non-activating panel; `acceptsFirstMouse` is the only fix | shape: NSWindow non-activating first-click; loss: delete it and the control is dead on the first click while its hover still works |
| 5449-5464 | STALE | "The card's settings gear: the footer's trailing control" | block's key clause rests on "the card's own blank area, whose toggle deliberately refuses the fold then" — that toggle is gone | also duplicates `docs/island.md` (gear on every card, hitTest claims it before the blank area, menu folds nothing); evidence: no toggle in IslandCardView |
| 5467-5469 | DELETE | "Clicked. Answered by the app delegate (`IslandPanel.onSettingsRequested`" | second copy of the wiring the doc already carries | `docs/island.md`: "the menu opening collapses every island itself, so the gear handler folds nothing" |
| 5472-5473 | DELETE | "The glyph, already white: its tone is carried" | restates the white-fill + alpha-tone setup visible three lines below (5511–5513) and stated again at 5503 | — |
| 5480-5486 | DELETE | "The gear's width: the **measured** glyph box plus" | restates `glyphImage.width + 2 * padding`; 31 × 20 is already in the doc | `docs/island.md` "a dead 31 × 20 hole" |
| 5503-5504 | DELETE | "The ground is `Hide`'s, layer for layer" | restates the four layer lines that follow it | — |
| 5528-5529 | DELETE | "The glyph's own box, centred. No nudge" | restates the centring arithmetic; the rejected nudge is a free revert | — |
| 5539-5540 | DELETE | "`Hide`'s transition exactly: two alphas, the file's own" | restates `applyHover` and repeats 5453–5456 | — |
| 5550-5551 | DELETE | "Hover by tracking area, like the card's rows and" | repeats 5414–5417 inside the same file | — |
| 5568-5569 | STALE | "Swallow the press — the card's blank area toggles" | same false claim as 5434: nothing is reached because there is no card toggle | evidence: no `mouseDown`/toggle on `IslandCardView`; `hitTest` blank area inert |
| 5577-5578 | DELETE | "The panel is a non-key, non-activating window: without this" | repeats 5444–5445 in the same file | — |
| 5582-5582 | MARK | // MARK: - Empty state | navigation directive (kept per user) |  |
| 5584-5594 | STALE | "The card's one line when there is **nothing to list**" | last clause says a click "falls through to the card's toggle", which does not exist | styling/inertness otherwise duplicates `docs/island.md` ("content like a row … inert") |
| 5616-5617 | DELETE | "A row's line 1: its text column, its trailing inset" | restates the frame expression immediately below | — |
| 5628-5628 | MARK | // MARK: - Summary row | navigation directive (kept per user) |  |
| 5630-5635 | STALE | "The inert tail row of a folded list: `+3 more`" | says a click "falls through to the card's expand/collapse toggle" — that path is gone | restates `docs/island.md` "The tail is an inert `+k more` row" |
| 5637-5637 | DELETE | "How many sessions the fold hid. Drives the label." | restates `foldedCount` and its `stringValue` line | — |
| 5652-5652 | DELETE | "The card's one secondary tone, same as a context line." | restates the alpha chosen in the next line | — |
| 5675-5675 | MARK | // MARK: - Alert mark | navigation directive (kept per user) |  |
| 5677-5708 | DELETE | "The alert's mark: one saturated rule at the leading" | whole argument (rule not wash; tinted ground raises an all-alpha ladder) is already the doc's | `docs/island-alert.md` "The mark is a rule and not a wash: … a mark would read as hovered from elsewhere … tinting the ground would raise an all-alpha row's every tone" |
| 5711-5717 | DELETE | "The alert this mark is showing: its tint and its" | decision (key the pop on `generation`, not colour equality) fails the ADR gate: a one-line revert | `docs/island-alert.md` already records "its spring is keyed on a monotonic generation, so a poll tick cannot restart it" |
| 5721-5721 | DELETE | "The same alert: at most a repaint of the rule." | restates the branch it sits in | — |
| 5736-5737 | DELETE | "Just for the pop: the rule itself is drawn" | restates why `wantsLayer` is set here | — |
| 5745-5751 | DELETE | "**Reduce Motion takes the pop and leaves the rule.**" | second copy of the documented Reduce-Motion split | `docs/island-alert.md` "Reduce Motion takes only the pop, never the rule: the rule *is* the information" |
| 5756-5758 | DELETE | "From a short rule, to exactly the height it was" | restates `fromValue`/`toValue`; the transform-vs-frame choice is a cheap revert | — |
| 5775-5777 | DELETE | "What a row is told about the alert: the tint to" | restates the struct's two fields and points at another restatement | — |
| 5783-5783 | KEEP | "Height the mark springs up from, as a share of" | `0.35` is a fraction of the mark's own height and the type cannot say so | shape: unit/provenance beside the value; loss: read it as 0.35pt or 35pt and the pop either vanishes or is a blink |
| 5787-5794 | KEEP | "A `CASpringAnimation` stated the way the spring is" | target is macos13 and `response`/`dampingFraction` exist only from macOS 14 | shape: OS-version API gap, cannot be reshaped; loss: "simplify" to the modern names or drop the conversion → does not build at the deployment target |
| 5805-5805 | MARK | // MARK: - Symbol helpers | navigation directive (kept per user) |  |
| 5824-5824 | MARK | // MARK: - Question block | navigation directive (kept per user) |  |
| 5826-5830 | DELETE | "The question block's own geometry. It sits under the" | decision (top gap inside block height, not card `rowGap`) is a cheap revert; restates `height(for:)` | — |
| 5835-5836 | DELETE | "Height of one line of `font` as the cell lays" | restates `ceil(ascender - descender + leading)` | — |
| 5841-5843 | KEEP | "Height one line of `font` takes in a label" | measured AppKit fact: the 11pt cell adds a point that font metrics do not | shape: NSTextFieldCell padding, not derivable; loss: measure both tiers with `islandLineHeight` and a two-line detail's last line is clipped |
| 5850-5852 | DELETE | "Height `text` wraps to at `width`, capped at" | restates the helper and its single caller set | — |
| 5864-5866 | DELETE | "The block's three type tiers, as font objects" | second copy of the tier rule, and it misdescribes the title (15pt, not the card's base size) | `docs/island.md` "**The block's type runs in three tiers**" |
| 5868-5869 | DELETE | "Option labels keep the card's base size: the question" | the head/answers argument is in the doc | `docs/island.md` "The question is the head and the rows are its answers… no head" |
| 5877-5879 | DELETE | "Padding above and below an option row's text" | tuned-constant changelog ("the 6pt it shipped with"); the no-separator fact is the height arithmetic | — |
| 5881-5882 | DELETE | "Air between an option's label and its description" | second copy of the gap rule | `docs/island.md` "**The gap is inside those three numbers, not between rows**… second label at the first one's weight" |
| 5884-5885 | DELETE | "Air between an option row's text and the row's" | second copy | `docs/island.md` "The label starts 6pt in from the row's leading edge" |
| 5887-5892 | DELETE | "Most the options may take before they scroll" | second copy of the 248/217 arithmetic and its caps | `docs/island.md` "**The option area scrolls past 248pt** … comes to 217 and fits whole" |
| 5897-5898 | DELETE | "Height of the free-text answer field: one **label-only**" | second copy of the 31pt label-only row | `docs/island.md` "The typed row is one label-only option row (31pt)" |
| 5902-5903 | DELETE | "Shown inside the card's one editable field before" | restates `placeholderString = islandQuestionTextPlaceholder` | — |
| 5906-5917 | STALE | "The pending question, drawn under the waiting session's row" | says the block's blank parts must not "fall through to the card's open/close toggle" — no such toggle | also duplicates `docs/island.md` (content not a row, hitTest descends into it) and `docs/adr/0001-island-answers-questions.md` |
| 5920-5921 | DELETE | "Everything the block draws, as one value" | restates `Equatable` + the `content != new` compare | — |
| 5924-5925 | DELETE | "The question itself — the field's full text — drawn" | restates the field and the 3-line cap the layout uses | `docs/island.md` owns "the question's headline is the question itself" |
| 5929-5929 | DELETE | "This form's position among all pending forms" | restates `queueIndex`/`queueCount` labels | — |
| 5933-5933 | DELETE | "Whether every field can be drawn and answered here" | restates `answerable` and the `unsupportedLabel` branch | — |
| 5935-5936 | DELETE | "Whether the chevrons do anything. False draws them inert" | restates `steppable` and its two assignment lines | — |
| 5938-5939 | DELETE | "Whether the stepper's row is drawn at all" | second copy | `docs/island.md` "**The field stepper … exists only when there is more than one field**" |
| 5941-5942 | DELETE | "The form's answers so far, by field key" | restates `answers` and the host-owned state | `docs/island.md` "its picked answers live outside it" |
| 5944-5944 | DELETE | "Whether the block draws the field's text field instead" | restates `textEntry`'s name | — |
| 5946-5947 | DELETE | "What that text field holds: the typed answer of" | restates how `text` is fed from the panel | — |
| 5950-5952 | DELETE | "The rows the block draws: the field's options, less" | second copy | `docs/island.md` "**The free-text row sits under the field's options, not in place of them.** `Other…` hides while its own row is open" |
| 5959-5965 | DELETE | "The form's height for the state it is in" | second copy of the one-height-source and clamp rule | `docs/island.md` "The block enters there from the same construction that draws it" / "also clamped by the room the card actually has" |
| 5973-5973 | DELETE | "The stepper's row and its gap are chrome only" | restates the `showsStepper` term in the expression | — |
| 5976-5977 | DELETE | "Text mode adds a row under the options rather than" | second copy of text row under, not instead | `docs/island.md` free-text-row paragraph |
| 5987-5989 | DELETE | "Width the header's one line may use" | restates the subtraction and the "same reservation" single-source claim | — |
| 5995-5996 | DELETE | "Width the `2 of 3` counter needs, from the label's" | restates the `islandLabelWidth` call | `docs/island-pill.md` owns the islandLabelWidth rule |
| 6008-6009 | DELETE | "The block's current height, for the card's layout and" | restates the computed property and its two readers | — |
| 6012-6013 | DELETE | "The block's three interactions. The panel answers each" | restates the closures; "three" is already inaccurate (five `on*` closures follow) | — |
| 6017-6017 | DELETE | "Enter in a list field's `Other…` row: the typed" | second copy | `docs/island.md` "Enter commits, adding a multiselect draft to the picked values" |
| 6019-6020 | DELETE | "Escape in the text row: back to the field's options" | restates the handler's branches | — |
| 6023-6025 | DELETE | "The free-text answer field, for the panel to make" | decision (build the field up front, hide it) is a cheap revert | — |
| 6028-6028 | DELETE | "Whether the text field is on screen right now" | restates `!textField.isHidden` | — |
| 6032-6034 | DELETE | "The text column the block is measured at, set by" | restates `width` and the single-source argument | — |
| 6036-6038 | DELETE | "Room the block may fill, handed down from the card's" | decision (`maxHeight` outside `Content`) is a cheap revert | `docs/island.md` records the clamp itself |
| 6040-6042 | DELETE | "The option set currently built into `optionViews`" | real invariant but matches no KEEP shape and no doc; it belongs in a test, not prose | see CHECK-FIRST |
| 6044-6045 | DELETE | "The question itself, drawn as the block's one heading" | restates `bodyLabel`'s role | — |
| 6062-6064 | DELETE | "The question's own white: the bright line is what" | second copy | `docs/island.md` "wrapped to three lines and truncated there" |
| 6070-6071 | KEEP | "`usesSingleLineMode` alone does not turn wrapping on" | AppKit quirk: switching the flag off does not enable wrapping; the cell's `wraps` does | shape: NSTextFieldCell behaviour, cannot be reshaped; loss: delete `cell?.wraps = true` and the label draws one clipped line with no ellipsis |
| 6076-6076 | DELETE | "The dim line for a form the card cannot answer" | restates the sibling label; "not a mode" is a cheap alternative | — |
| 6083-6084 | DELETE | "`2 of 3`: which form of the queue this is" | restates the label and its `isHidden` gate | — |
| 6092-6093 | DELETE | "`1 / 2`: which field of this form. Between the" | restates the label, font and alignment | — |
| 6107-6109 | DELETE | "The free-text answer: borderless, on the card's own" | restates the five property lines and repeats 6023's prebuild note | — |
| 6123-6124 | DELETE | "Options scroll inside the block rather than clipping" | second copy | `docs/island.md` "Options scroll rather than clip" |
| 6141-6144 | KEEP | "Point the block at a form state, measured at `width`" | the Bool is the call contract: only a height change may resize the card | shape: return-value contract (ignored by `@discardableResult`); loss: caller resizes on every repaint or ignores `true` and the card keeps the stale frame |
| 6159-6160 | DELETE | "One field has nothing to step to: the row" | second copy | `docs/island.md` "one field draws no chevrons and no counter and pays the row's height back" |
| 6169-6171 | KEEP | "`Other…` swaps the answer rows for the text field" | removing rows inside a click's own dispatch deletes the view handling that click | shape: AppKit dispatch keeps the clicked view alive through the action; loss: reader removes the built-and-hidden path and loses the click (or crashes) mid-dispatch |
| 6175-6176 | DELETE | "`Other…` is hidden while its own text row is open" | second copy | `docs/island.md` "`Other…` hides while its own row is open" |
| 6202-6203 | DELETE | "A new field is read from its first option" | restates `scroll.contentView.scroll(to: .zero)` | — |
| 6224-6224 | DELETE | "A keystroke is the answer: the panel stores it" | second copy | `docs/island.md` "A pick, a keystroke and Enter only fill the answer set the host shares" |
| 6229-6230 | DELETE | "Enter confirms a list field's `Other…` row; nothing" | restates the guard, and "nothing else reads the keyboard" is wrong (cancel is handled too) | — |
| 6237-6239 | DELETE | "The typed answer is already recorded keystroke by keystroke" | second copy | `docs/island.md` "Enter commits … and then steps to the next field" |
| 6251-6253 | DELETE | "The header: the question itself wrapped to three lines" | restates 5987–5989 and the layout below it | — |
| 6295-6297 | DELETE | "`y` is the block's chrome; the options take the" | second copy of the clamp | `docs/island.md` "both caps sit inside the card's list budget" |
| 6302-6305 | DELETE | "The text field follows the rows it was opened from" | second copy of the same-left-edge and rows-stay-clickable rules | `docs/island.md` "starts on the labels' left edge, the same 6pt inset" |
| 6318-6320 | DELETE | "One option row's height at `width`: its one-line label" | second copy of 31/48/62 and `optionHeight` | `docs/island.md` "One function (`optionHeight`) derives all three" |
| 6331-6332 | DELETE | "A flipped container for the scroll's document" | restates `override var isFlipped` | — |
| 6337-6342 | DELETE | "One answer row inside the question block: the option's" | restates the subviews and the hover/hand behaviour | `docs/island.md` owns the option-row treatment |
| 6346-6347 | DELETE | "The checkmark, created once so the block can reserve" | restates the static image and its use | — |
| 6351-6352 | DELETE | "The trailing column the checkmark occupies. Reserved on" | second copy | `docs/island.md` "the whole trailing reservation … is held on every row of a field, so a selection appearing or moving changes no label's width" |
| 6354-6355 | DELETE | "The row's text box begins `islandQuestionOptionTextInset`" | restates the sum it names | — |
| 6357-6358 | DELETE | "Where a row's text starts, shared with the block's" | second copy | `docs/island.md` same-left-edge rule |
| 6360-6361 | DELETE | "Air between the tick and the row's trailing edge" | second copy | `docs/island.md` "**The checkmark sits 14pt inside the row's trailing edge**, wider than the text's own inset" |
| 6382-6383 | DELETE | "The server's explanatory line wraps to two lines" | second copy | `docs/island.md` "then the option's description wrapped to two lines and truncated" |
| 6433-6434 | DELETE | "The tick keeps the same air from the row's trailing" | false: `markTrailingInset` is 14 and `textLeftInset` 6, so the airs are not the same | the doc says "wider than the text's own inset"; the comment contradicts the constants |
| 6452-6452 | DELETE | "Claim the click so it never reaches the card's inert" | restates the override; the blank area it "reaches" is inert anyway | — |
| 6455-6455 | DELETE | "The panel is non-key and non-activating, so the first" | repeats 5444–5445 in the same file | — |
| 6474-6476 | STALE | "A chevron that steps the card between a form's fields" | claims one-field chevrons are "drawn dim rather than hidden"; `configure` hides them | evidence: 6161–6165 `let showsNav = field != nil && new.showsStepper`, `previousButton.isHidden = !showsNav`; `showsStepper` is `fieldCount > 1` |
| 6515-6515 | MARK | // MARK: - Host | navigation directive (kept per user) |  |
| 6517-6527 | DELETE | "Owns one `IslandPanel` per attached screen, so every" | second copy of the per-screen host contract | `docs/island.md` "**one panel per attached screen** … only a change to the *set* of displays rebuilds" |
| 6531-6532 | DELETE | "Fired with the clicked row's pid, from whichever screen's" | restates the callback and its writer | — |
| 6535-6541 | DELETE | "Fired when the card's footer gear is clicked, on whichever" | second copy of the gear pass-through | `docs/island.md` "the menu opening collapses every island itself, so the gear handler folds nothing" |
| 6544-6546 | DELETE | "One form's whole answer set, from whichever screen's card" | restates the wiring the delegate performs | `docs/adr/0001-island-answers-questions.md` owns the reply model |
| 6549-6551 | DELETE | "What the user has picked, shared by every panel" | restates both properties; the payload-identity rule is restated again at 6587 | — |
| 6562-6563 | DELETE | "Delivered on the main queue; hop explicitly so the" | the actor-isolation checker holds this, not prose | see CHECK-FIRST (compiler) |
| 6573-6574 | DELETE | "Push the same rows to every screen's island. Any" | restates the loop and each panel's own budget | — |
| 6587-6597 | DELETE | "Forget what belongs to a question that is gone" | decision (seed `defaultAnswers`) fails the ADR gate: a six-line revert, and the payload prune is visible in the body | not recorded in docs |
| 6610-6610 | DELETE | "A reply that resolved, or a form that left the" | restates the `filter` below it | — |
| 6617-6617 | DELETE | "After the prune, so the seed is not what" | restates the statement order it explains | — |
| 6627-6628 | DELETE | "Answer one field of one form. Stored here, on" | second copy of host-shared answers | `docs/island.md` "the answer set the host shares across screens" |
| 6634-6635 | DELETE | "The typed text of a list field's open `Other…` row" | second copy of the shared-draft rule | `docs/island.md` |
| 6641-6643 | DELETE | "Enter on a list field's `Other…` row: the typed string" | second copy | `docs/island.md` "adding a multiselect draft to the picked values" |
| 6655-6657 | DELETE | "`Send` on any screen: **one wall per form, for**" | decision (guard on the host, not the panel) fails the ADR gate: local, cheap revert | — |
| 6665-6667 | DELETE | "The question card's `Hide`: **fold without answering.**" | second copy | `docs/island.md` "a hidden form asks nothing until it settles or is re-asked" |
| 6674-6676 | DELETE | "A question's fold deadline arrived on one screen" | decision (fold ≠ hide) fails the ADR gate; cheap revert | `docs/island-alert.md` records "the question's deadline folds that showing without clearing the alert" |
| 6681-6682 | DELETE | "`ocbar.questionFold` changed: every showing re-arms" | restates the loop and the key it names | — |
| 6691-6693 | DELETE | "Leave a field's text row. The draft always goes" | second copy of the escape/drop rules | `docs/island.md` "Escape, or picking another option, drops what the typed row was holding" |
| 6700-6705 | DELETE | "Collapse every island — the menubar calls this as its" | second copy of the three callers and the latch | `docs/island-alert.md` "`Hide` and the alert's row click both go through `collapse()`" |
| 6710-6724 | DELETE | "A row was clicked on one screen's island: hand the" | second copy of the host-owned row click | `docs/island.md` "**A row click is answered by the host, not the panel** … folds nothing and only focuses" |
| 6732-6735 | DELETE | "The alert's `Hide` button was pressed on one screen" | second copy | `docs/island-alert.md` "the shared dismissal **without** `focusSession`" |
| 6740-6745 | DELETE | "A pointer rested on one screen's alert card" | second copy of the hop fan-out | `docs/island.md` "the panel that saw the dwell has `IslandHost` call `silenceHop()` on **every** panel" |
| 6750-6760 | DELETE | "Open every screen's island on a session transition, and" | second copy, including the no-replay decision | `docs/island.md` "The alert is deliberately **not** replayed onto a newly attached display" |
| 6767-6783 | DELETE | "The alert's **reason** is gone — the user answered" | second copy of the retract and its no-latch rule | `docs/island-alert.md` "(3) The **retract**, which deliberately does *not* latch … merging it into `collapse()` loses a behaviour either way" |
| 6788-6788 | DELETE | "Whether any island is currently expanded." | restates `panels.contains { $0.isExpanded }` | — |
| 6800-6801 | DELETE | "Geometry is re-measured from the screen on every use" | second copy | `docs/island.md` "only a change to the *set* of displays rebuilds" |
| 6814-6815 | DELETE | "The one panel callback with no host behaviour behind" | second copy of the gear pass-through | `docs/island.md` |
| 6817-6819 | DELETE | "The question card's three answers are all host-owned for" | restates the answer/share rule, and "three" is wrong (five callbacks follow) | — |
| 6841-6842 | DELETE | "The alert's hop is one motion for one alert, so a" | second copy of the hop fan-out | `docs/island.md` |
| 6846-6846 | DELETE | "Re-apply the current state so a rebuild does not blank" | restates the loop that follows | — |

## ocbar/ocbar/AppDelegate.swift — 90 blocks: KEEP 7, DELETE 78, MARK 5

| line | verdict | comment starts | reason | note |
|---|---|---|---|---|
| 5-13 | KEEP | The sentinel comments around this block | an out-of-tree harness extracts these bytes and compiles them standalone | shape: external build-step constraint. Loss: deleting the markers or importing AppKit inside breaks the standalone compile the harness runs; nothing in-repo reveals it |
| 28-30 | RESTATES | VoiceOver summary for the glyph + count vocabulary | the loop and both call sites show order and use | — |
| 40-40 | KEEP | `</menubar-title-shape>` | closing delimiter the extraction matches | shape: marker pair opened at L5. Loss: without it the harness has no end marker and swallows the rest of the file |
| 45-49 | DECISION | The point size the status glyphs — and therefore | canvas contract is already island-pill.md L29 and it misattributes the dropdown's 13pt to this 11pt value | doc: island-pill.md L29 — second copy; no ADR |
| 59-60 | RESTATES | The menubar's running mark's current angle. | initialiser and `tickRunningMark` show the value and the reset | — |
| 62-63 | RESTATES | Reduce Motion changes have to reach the menubar's mark | the observer below does exactly this; rule is island-pill.md L37 | — |
| 78-80 | DECISION | The question card, and the unprompted open it does. | default, read-at-use and the off-behaviour are all recorded | doc: menubar-and-reminders.md L10 — second copy; no ADR |
| 88-92 | DECISION | The collapsed pill's server-CPU readout. `serviceCPU` names | gate/unit split and one-core provenance are recorded | doc: island-pill.md L11, L18 — second copy; no ADR |
| 96-96 | RESTATES | One shared list of absolute token counts | the `stride` expression states range and step | — |
| 99-105 | RESTATES | Width of the status-glyph slot a session menu row | the closure measures the same symbols; canvas rule is island-pill.md L29 | the parenthetical names the wedge spinner, gone (rg: no spinner renderer left) |
| 117-118 | EXCUSE | Extra leading inset (pt) added to the detail row's | a permanently-zero tuning constant with an invitation to nudge hides a layout nobody finished | `private static let contextDetailExtraInset: CGFloat = 0` added as `badgeWidth + Self.contextDetailExtraInset` |
| 133-134 | DECISION | One island per attached screen; the host owns | one host fanning to every screen is island.md's subject | doc: island.md — second copy; no ADR |
| 139-140 | DECISION | With the island on, the menubar item is hidden | the gear-as-menu-fallback geometry is recorded | doc: menubar-and-reminders.md L31 — second copy; no ADR |
| 142-143 | DECISION | One form's whole answer set, from whichever screen's | reply ownership is recorded | doc: session-monitoring.md ("the reply is the monitor's one write") + ADR 0001 — second copy; no ADR |
| 155-158 | DECISION | Reduce Motion reaches the menubar's running mark for | the same notification, the same reset, `.main` queue | doc: island-pill.md L37 — second copy; no ADR |
| 172-178 | DECISION | **The menubar item exists only while the island is off.** | the visibility rule and its "every path through render" argument are recorded | doc: menubar-and-reminders.md L19 — second copy; no ADR |
| 180-183 | DECISION | `updateRunningMark` first: it owns the running mark's angle | one frame at a stale angle on the tick Reduce Motion flips | no ADR: swapping two adjacent calls is trivially reversible; alts: `updateButton` first |
| 186-188 | RESTATES | `render` is nonisolated but is only ever invoked | the `Task { @MainActor }` below is the statement, and the compiler enforces the hop | — |
| 191-193 | DECISION | Gated here as well as in the monitor, | gate in the view so a toggle repaints on this tick | doc: island-pill.md L19 — second copy; no ADR |
| 241-245 | DECISION | A hidden status item paints nothing: title, running | the skip and the deliberate non-skip of the mark painters are recorded | doc: menubar-and-reminders.md L19 — second copy; no ADR |
| 262-264 | RESTATES | No sessions: glyph only. The status item shrinks | the branch sets image, position and label; the words are in code | — |
| 274-277 | STALE | Project names are off but the island is on, | describes a menubar that drops to "ocbar", a branch that can never run | rg `menubarTitleShape`: only the pure function and L256; `statusItem.isVisible = !islandEnabled` (L179) + guard (L246) make `.appName` unreachable — menubar-and-reminders.md L24 says so |
| 285-287 | RESTATES | No names at all: one glyph + count per status | `aggregateTitle`'s loop is the same sentence | — |
| 314-317 | DECISION | **Reduce Motion, honoured on the menubar's mark for | gate and restart rule recorded; "for the first time" is history | doc: island-pill.md L37 — second copy; no ADR |
| 330-332 | DECISION | A mark that is not turning is put back | held at `restingAngle` so a still mark reads as deliberate | doc: island-pill.md L37 — second copy; no ADR |
| 334-335 | RESTATES | …and if there *is* something running, repaint it | the `if busy { refreshBusyMarks() }` below is that sentence | — |
| 339-340 | DECISION | Repaint every running mark at the current angle: | mutate `attachment.image` in place instead of rebuilding the string | no ADR: reversible and local; alts: rebuild the attributed string each frame |
| 355-359 | DECISION | The angle is a function of the clock, not | pure clock angle is why every surface agrees | doc: island-pill.md L33 — second copy; no ADR |
| 406-406 | MARK | // MARK: - Context usage | navigation directive (kept per user) |  |
| 419-420 | DECISION | Old builds stored percentages here; anything outside | out-of-band stored value treated as unset, so old percentages migrate | doc: context-usage.md L8 — second copy; no ADR |
| 433-437 | DECISION | The island's prompt-cache readout: **default on** and | source turn, independence from the context gate, dropdown exclusion | doc: context-usage.md "Prompt cache" — second copy; no ADR |
| 518-518 | MARK | // MARK: - Server CPU | navigation directive (kept per user) |  |
| 520-522 | DECISION | The pill's server-CPU readout; **default on** — a readout | default and the shared-key argument are recorded | doc: island-pill.md L11 — second copy; no ADR |
| 527-529 | DECISION | Which unit the readout draws: **`CPUUnit` owns | one owner of key and default because two defaults disagree | doc: island-pill.md L11, L18 — second copy; no ADR |
| 532-536 | DECISION | The gate and the unit, in the shape the other | gate over unit radios, parent titled by subject | doc: island-pill.md L11 — second copy; no ADR |
| 567-571 | DECISION | **`render` alone would not repaint this**, which is | the unit must ride the push past the value's equality guard | doc: island-pill.md L19 — second copy; no ADR |
| 579-580 | DECISION | Detail row shown beneath a session row when context | non-actionable item so the image slot is not dimmed | doc: context-usage.md L31 — second copy; no ADR |
| 584-588 | DECISION | The session row's text starts after its status glyph | mirror the glyph slot rather than indent, so text aligns | doc: context-usage.md L31 — second copy; no ADR |
| 591-593 | RESTATES | Width of this session row's own status-glyph slot, | the if/else immediately below computes exactly this | — |
| 610-611 | DECISION | Thresholds, wording, banding: all shared with the island | one presentation type for both surfaces | doc: context-usage.md L30 — second copy; no ADR |
| 621-622 | DECISION | Semibold percent is a redundant, colour-independent cue | semibold so band state is not carried by colour alone | no ADR: a font weight is reversible; alts: colour only |
| 644-647 | RESTATES | A fixed-width leading badge for the detail row. | the `NSImage` closure's fixed size and empty-glyph path show it | — |
| 663-664 | RESTATES | Thresholds, wording and banding for one session's context | the three-argument constructor is the whole body | — |
| 676-677 | RESTATES | 0 drops every project name; the menubar falls | the `0...10` loop, the "0 (none)" title and `aggregateTitle` are in code | — |
| 840-843 | KEEP | The alert played alongside the bubble. "System alert" | `NSSound` resolves system sounds by capitalised name and `.system` beeps; the path is not in the type | shape: vendor fact beside the enum. Loss: reader renames a case or moves the path and the sound silently stops resolving |
| 878-882 | DECISION | The ceiling both loudness stages end at, in | the 0.94 ceiling and the Int16 clipping margin are recorded | doc: menubar-and-reminders.md L13 — second copy; no ADR |
| 885-886 | RESTATES | Rendered alerts, keyed by case. The decode and | the static dictionary and the cache lookup show the once-only cost | — |
| 889-904 | DECISION | This case's waveform, made louder at an unchanged | whole two-stage loudness design, numbers and rejected device gain | doc: menubar-and-reminders.md L13 — second copy; no ADR |
| 936-939 | DECISION | Stage two, the loudness stage. Peak normalization above | channel-linked detector keeps the stereo image | doc: menubar-and-reminders.md L13 — second copy; no ADR |
| 945-947 | RESTATES | Makeup is the compressor's own slope up to | `makeupDb`/`makeupGain` compute it once | — |
| 967-967 | RESTATES | How much the limiter will have to take back | the `need` loop is that sentence | — |
| 977-979 | DECISION | The gain must already be down when a peak | sliding minimum over the 5 ms lookahead, deque for linearity | no ADR: reversible and local; alts: rescan the window per frame |
| 1006-1007 | KEEP | RIFF/WAVE, 44 bytes: PCM chunk, then the | `AVAudioPlayer(data:)` needs a self-describing WAV stream, so the header is hand-built | shape: wire-format constant the player forces. Loss: reader reorders or resizes the 44-byte header and playback fails |
| 1022-1023 | RESTATES | Instant down, eased up: a peak is caught | the if/else is instant-down, eased-up | — |
| 1031-1031 | KEEP | Interleaved by hand: the buffer is planar, the | `AVAudioPCMBuffer` is planar, a WAV file is interleaved | shape: format constraint. Loss: reader writes the planar order and the file plays as garbage |
| 1069-1070 | RESTATES | Preview the pick immediately so the user hears | `playAlert()` sits after the `set()` above | — |
| 1075-1075 | MARK | // MARK: - Alert playback | navigation directive (kept per user) |  |
| 1077-1079 | KEEP | The player alive right now. `AVAudioPlayer` keeps | the player retains the bytes it was handed; the strong ref is their lifetime | shape: vendor retention rule. Loss: a local player deallocates and the alert is cut off or silent |
| 1082-1084 | DECISION | Rings the alert the user picked. `.off` is | amplified path with a plain-sound fallback for beep and unreadable files | doc: menubar-and-reminders.md L13 — second copy; no ADR |
| 1092-1093 | DECISION | 1.0 because the waveform has already been raised | the waveform is already at the ceiling, so anything lower undoes it | no ADR: one literal; alts: leave volume below 1.0 |
| 1101-1102 | RESTATES | Only the player still held may release it: | the `player === alertPlayer` guard is that rule | — |
| 1106-1106 | MARK | // MARK: - Island | navigation directive (kept per user) |  |
| 1125-1128 | DECISION | The island's own timing, sitting next to the island's | open dwell is tunable, close dwell fixed at 0.2s | no ADR: a constant; alts: one shared delay; the same note is at IslandPanel.swift:606 |
| 1153-1153 | MARK | // MARK: - Questions | navigation directive (kept per user) |  |
| 1159-1162 | DECISION | The question surface's two settings, in the shape | gate over fold radios and the "never fold" default | doc: menubar-and-reminders.md L11 — second copy; no ADR |
| 1200-1200 | DECISION | Read at use time, so the card that is up | deadline re-armed onto the card already up | doc: menubar-and-reminders.md L11 — second copy; no ADR |
| 1205-1205 | RESTATES | Milliseconds to the dropdown's label: `100` → "0.1s", | the format string and the examples say the same thing | — |
| 1210-1214 | DECISION | Rows handed to the island: the same status and | the three stacked lines and their right slot are recorded | doc: island.md ("A row is up to three stacked lines") — second copy; no ADR |
| 1218-1219 | DECISION | Gated here rather than in the monitor: the forms | gate in the view layer, not the sampler | no ADR: reversible; alts: gate in `SessionMonitor` |
| 1238-1240 | RESTATES | The island's third line for one session: the | the three lines below compose exactly this | — |
| 1273-1273 | KEEP | Nudge down so glyph center aligns with text | SF Symbol ink sits ~1.84pt high in an attachment; the number is measured | shape: AppKit baseline metric beside `attachment.bounds`. Loss: dropping the nudge leaves every title glyph high |
| 1301-1301 | RESTATES | Nudge down so glyph center aligns with text | same fact as L1273 | — |
| 1329-1333 | RESTATES | Menubar label with no project names: one glyph | the loop and the `summary` return show it; the `● 2 · ✓ 1` examples are README's | — |
| 1350-1350 | RESTATES | Nudge down so glyph center aligns with text | same fact as L1273 | — |
| 1361-1361 | RESTATES | VoiceOver text for the menubar item while it | the body is one joined map | — |
| 1367-1368 | RESTATES | The folder a session belongs to, shared with | the body forwards to `sessionFolderName` | — |
| 1373-1376 | RESTATES | Several live sessions can share one project folder, | the `counts > 1` branch and the title/id fallback are the code | — |
| 1395-1396 | RESTATES | One shared "display title" — same cleaning the island's | the calls to `flattenedSessionTitle` and `truncated` show both | — |
| 1409-1412 | DECISION | How a status becomes a mark. `symbol` is `nil` | the ring as the busy mark on every surface | doc: island-pill.md L29 — second copy; no ADR |
| 1427-1431 | DECISION | The running mark: the same ring the island draws, | ring rendered as image, canvas = the check-circle's box | doc: island-pill.md L29 — second copy; no ADR |
| 1446-1446 | RESTATES | The same ring the menubar's title and the island | the branch sets exactly that image | — |
| 1484-1486 | DECISION | The two surfaces are independent: an enabled bubble shows | bubble and island both announce, neither is an `else` | doc: menubar-and-reminders.md L9 — second copy; no ADR |
| 1489-1494 | DECISION | **A hidden item is passed as no anchor, deliberately.** | nil anchor when the item is hidden, and the positions it leaves | doc: menubar-and-reminders.md L15 — second copy; no ADR |
| 1500-1503 | RESTATES | Both surfaces announce. The island opens itself on | the `if islandEnabled` block below does it | — |
| 1506-1507 | DECISION | The island arms on the **session id**, not | id, not folder, because two sessions can share a directory | doc: island-alert.md L7 — second copy; no ADR |
| 1512-1514 | RESTATES | "Alert sound" is its own setting and is not | the final `if bubbleEnabled \ | \ |
| 1520-1524 | DECISION | The reason for a reminder is gone: the user | the two dismissal scopes, folder vs session id, are recorded | doc: island-alert.md L17 — second copy; no ADR |
| 1527-1531 | DECISION | The island retracts its own way: it hands | retract returns the card to the hover machine instead of folding | doc: island-alert.md L17 — second copy; no ADR |
| 1536-1537 | RESTATES | No icon, no bounce: the bounce exists only | the `guard statusItem.isVisible` below is that sentence | — |
| 1549-1563 | DECISION | The island card's gear, while the menubar item | screen-coordinate pop-up and the no-activation invariant | doc: menubar-and-reminders.md L31-33 — second copy; no ADR |

## ocbar/ocbar/SessionMonitor.swift — 84 blocks: KEEP 5, DELETE 76, MARK 3

| line | verdict | comment starts | reason | note |
|---|---|---|---|---|
| 10-15 | KEEP | `proc_pidinfo` is not exported by the CLT SDK's | platform/SDK-forced symbol binding, not a choice we can reshape | shape: CLT-SDK omission worked around with `@_silgen_name` + the 96-byte `proc_taskinfo` trap. loss: without it a reader hand-writes the layout with `Int32` thread fields (88 ≠ 96), gets 0 with `ENOMEM` and reads it as a |
| 20-25 | KEEP | `proc_listchildpids` is likewise missing from the CLT SDK's | platform-forced return-value contract that the wrong guess truncates silently | shape: SDK-forced binding + "answer is a pid count, not bytes" + the NULL probe returning 521. loss: reader reads the return as bytes or probes with NULL and silently sees 4 pids. stale clause to fix in place: it cites ` |
| 30-41 | DECISION | The CPU of the server **and of the descendants | published unit + "presentation elsewhere" decision already in the docs | adr: none — docs/session-monitoring.md ¶15 and docs/island-pill.md ¶21 record it, so delete as a second copy; alts: divide by `activeProcessorCount` inside the sampler, publish `0` instead of nil for unknown. |
| 44-45 | DECISION | The process the baseline belongs to. A different pid | restart/pid-reuse re-baseline rule already documented | adr: none — docs/session-monitoring.md ¶13; alts: carry the baseline across a pid change, or drop the first post-restart reading only implicitly. |
| 47-50 | DECISION | `pti_total_user + pti_total_system` per pid of the tree, in | per-pid baseline map semantics already documented | adr: none — docs/session-monitoring.md ¶14; alts: one total for the whole tree (bills a fresh fork's pre-fork CPU), bill a missing pid's whole counter. |
| 53-55 | DECISION | Wall clock, for the gap test only: a wake | sleep/wake gap test already documented | adr: none — docs/session-monitoring.md ¶13 and docs/island-pill.md ¶16; alts: mach clock alone (a wake renders a fake peak), no gap test. |
| 59-60 | DECISION | Asymmetric: a rise is shown at once (a build | EMA asymmetry already documented | adr: none — docs/island-pill.md ¶21; alts: symmetric EMA, no smoothing. |
| 63-63 | RESTATES | Three missed scan ticks (the monitor's 2s cadence) | `3 * 2` beside it already states six seconds | — |
| 65-67 | DECISION | One core, and three digits: this is the raw ratio | clamp-before-smoother already documented | adr: none — docs/island-pill.md ¶21 and docs/session-monitoring.md ¶14; alts: clamp after smoothing, clamp at 100. |
| 69-71 | DECISION | Eight levels is past every real tree here | depth cap already documented | adr: none — docs/session-monitoring.md ¶14 ("depth 8, 64 pids, deduped"); alts: unbounded walk, cap by pid count alone. |
| 73-75 | DECISION | The whole tree in one tick, root included. | pid cap and its cost already documented | adr: none — docs/session-monitoring.md ¶14; alts: unbounded tree, per-session subtree sampling. |
| 86-89 | DECISION | The smoothed share of one core in percent | nil-vs-zero and re-baseline contract already documented | adr: none — docs/session-monitoring.md ¶13 and ¶15, docs/island-pill.md ¶16; alts: `0%` for unknown, hold the previous value across a failure. |
| 96-97 | DECISION | The tree is walked before the clock is read, | ordering rationale exists only here, and it is one statement swap away | adr: none — no doc records it and it fails the hard-to-reverse gate; alts: read the clock first (denominator then excludes the walk). |
| 105-108 | DECISION | The stride check, per pid: a `proc_taskinfo` whose | stride check and mid-walk exit already documented | adr: none — docs/session-monitoring.md ¶13/¶14; alts: check the stride once, treat a 0 return as an error. |
| 113-115 | DECISION | The root is the only pid whose silence means | root-vs-descendant silence rule is not in the docs but is reversible | adr: none — fails the hard-to-reverse gate; alts: any missing pid is an outage, root silence is an ordinary tick. |
| 136-136 | RESTATES | Re-baseline only: this tick is not a measurement | the five assignments below say exactly this | — |
| 144-148 | DECISION | Only pids measured **both** ticks contribute, and only | forward-only delta rule already documented | adr: none — docs/session-monitoring.md ¶14; alts: signed deltas, count one-sided pids. |
| 155-158 | DECISION | **Units: the ratio needs no timebase conversion.** | mach-unit/no-conversion rule already documented | adr: none — docs/session-monitoring.md ¶13, docs/island-pill.md ¶21; alts: convert with `mach_timebase_info`, publish machine percent here. |
| 176-180 | DECISION | The pids this readout covers: the root, then | BFS choice and dedupe already documented | adr: none — docs/session-monitoring.md ¶14; alts: depth-first, omit the `seen` set. |
| 185-186 | DECISION | An index, not `removeFirst`: popping from the front | micro-optimisation, reversible in one line | adr: none — no doc, fails the hard-to-reverse gate; alts: `removeFirst`. |
| 203-209 | DECISION | The direct children of `parent`, from one `proc_listchildpids` | 16/64 single retry already documented | adr: none — docs/session-monitoring.md ¶14 ("allocated up front and grown once"); alts: loop until short, one 64-slot buffer from the start. |
| 214-215 | RESTATES | `buffersize` is bytes, the return value is a pid | repeats the `@_silgen_name` doc at 20-25 | — |
| 234-236 | RESTATES | Client pid -> the tmux pane that client's terminal | names the map, its reader and its fallback | docs/session-monitoring.md ¶41-42 holds the behaviour. |
| 238-239 | RESTATES | Per-model usable context ceiling, keyed by "providerID/id". | dictionary type and the nil path already say it | docs/context-usage.md ¶13. |
| 243-244 | RESTATES | Last computed context usage and last-reply cache ratio | the TTL comparison beside it is the statement | — |
| 247-248 | RESTATES | The server tree's CPU (server + its descendants), sampled | names the field and its type | — |
| 250-253 | DECISION | Forms whose reply was refused, keyed on the form id | suppression-until-payload-changes already documented | adr: none — docs/session-monitoring.md ¶29 and docs/adr/0001-island-answers-questions.md; alts: retry a refused form, re-offer the same payload. |
| 255-257 | DECISION | Arrival stamps for the forms still pending, by form | own-counter arrival order already documented | adr: none — docs/island.md ¶39; alts: server list order, attention rank decides the head. |
| 266-269 | DECISION | Which directories get asked for pending forms/permissions: those | window value with no doc, and it is a one-line constant to change | adr: none — fails the hard-to-reverse gate; alts: no window, a one-hour window. |
| 292-293 | RESTATES | No service, no live clients: the pane hints go | the assignment beside it does it | — |
| 295-296 | RESTATES | And no server, no CPU reading: the baseline dies | `reset()` + `serviceCPU = nil` below say it | — |
| 303-304 | RESTATES | Once per tick, outside the session loop: it is | restates call-site placement and the field it writes | — |
| 332-336 | DECISION | The service publishes the address it **binds** (v2.2.0 | host rewrite already documented | adr: none — docs/session-monitoring.md ¶11; alts: use the published host as-is (URLSession -1000), blank the island. |
| 368-370 | DECISION | A suppression earns its place only while the form | prune-against-unfiltered-list already documented | adr: none — docs/session-monitoring.md ¶29; alts: prune against the filtered list (drops the entry that suppresses). |
| 388-388 | RESTATES | An unviewed session is only shown while its work | the guard two lines below states it | docs/session-monitoring.md ¶22. |
| 394-396 | DECISION | The subagent tally: active descendants, minus the root | tally rule already documented | adr: none — docs/session-monitoring.md ¶25; alts: a second request, count direct children. |
| 413-413 | RESTATES | No recency window: a root stays listed once it | the guard below is the statement | docs/session-monitoring.md ¶22, docs/island.md ¶19. |
| 418-421 | DECISION | The forms this root is blocked on. A form | form-rides-the-root-row already documented | adr: none — docs/session-monitoring.md ¶29; alts: hang each form on its own session row. |
| 432-434 | DECISION | A revert/fork leaves the original session behind | fork supersession already documented | adr: none — docs/session-monitoring.md ¶31; alts: show both roots. |
| 487-489 | DECISION | Sorted so the pending forms arrive in one order | determinism rationale exists only here and is reversible | adr: none — fails the hard-to-reverse gate; alts: iterate the `Set` (tick-varying order), rely on server order. |
| 491-492 | RESTATES | `forms` rather than a second loop: the two lists | restates the tuple list below it | — |
| 502-503 | RESTATES | The form list is already fetched; only the payload | narrates a past change, not a present constraint | — |
| 511-512 | DECISION | Stamps for forms that are gone die with them | stamp lifetime already documented | adr: none — docs/island.md ¶39 ("the stamp dies with the form"); alts: keep every stamp for the process lifetime. |
| 518-520 | DECISION | When a form was first seen, on a counter | arrival ordering already documented | adr: none — docs/island.md ¶39; alts: rank order, server order. |
| 528-529 | RESTATES | The pending user input one scan tick found: which | names the two fields above it | — |
| 535-535 | MARK | // MARK: - Feature gates | navigation directive (kept per user) |  |
| 537-538 | RESTATES | Context-window gate; default off. Reads `UserDefaults` | key, default and restart-free read are all in the body | docs/context-usage.md ¶9. |
| 543-545 | RESTATES | Prompt-cache gate; **default on**. Reads `UserDefaults` | same three facts visible in the body | docs/context-usage.md ¶24. |
| 550-555 | DECISION | Gate for the server-CPU readout; **default on** — a | duplicated-key rationale is reversible and already repeated in IslandPanel | adr: none — fails the hard-to-reverse gate; the three readers are visible by `rg ocbar.serviceCPU` (AppDelegate.swift:93, CollapsedContentView at IslandPanel.swift:3250); alts: one central gate, pass the flag down. |
| 560-560 | MARK | // MARK: - Context-window usage | navigation directive (kept per user) |  |
| 562-565 | RESTATES | Fill each visible session's `context` and last-reply cache | body states the gate, the TTL and the throttle | docs/context-usage.md ¶8, ¶22. |
| 585-585 | RESTATES | Unknown this round: keep the last known value (or | the two `contextCache[...]` reads are the statement | — |
| 591-591 | RESTATES | Drop cache entries for sessions that are no longer | the `filter` below says it | — |
| 596-597 | RESTATES | Usable context ceiling per model key ("providerID/id"), TTL-cached. | repeats the field doc at 238-239 and the body | docs/context-usage.md ¶13. |
| 604-604 | RESTATES | Keep the last known map on failure; don't stamp | `return modelUsable` before `modelUsableFetchedAt` says it | — |
| 623-626 | RESTATES | Usable context ceiling, mirroring opencode's | repeats the three code lines immediately below it | docs/context-usage.md ¶13 holds the provenance. |
| 636-638 | RESTATES | Fetch one session's context usage and last-reply prompt-cache | restates the name, the return and the nil reasons | docs/context-usage.md ¶14. |
| 647-647 | RESTATES | Newest-first; the first completed assistant turn carries | the `first(where:)` below is the statement | — |
| 678-680 | DECISION | Read-before-write: both maps are read once here, before | a callback re-entrancy invariant, reversible and undocumented | adr: none — fails the hard-to-reverse gate; alts: per-session lookups, which would read the maps after callbacks. |
| 749-749 | RESTATES | A request carrying the service's own basic auth — | restates the one call site of `authenticated` | — |
| 757-757 | MARK | // MARK: - Replying to a question | navigation directive (kept per user) |  |
| 759-768 | DECISION | Send one form's whole answer set. A form settles | whole-form write + never-retry already documented | adr: none — docs/session-monitoring.md ¶29 and docs/adr/0001-island-answers-questions.md; alts: per-field writes, retry a refusal, quiet return when there is no endpoint. |
| 801-801 | RESTATES | `204` with an empty body is the contract; any | the `(200..<300)` test is the statement | — |
| 809-810 | DECISION | Drop a form from the published rows the moment | optimistic drop already documented | adr: none — docs/session-monitoring.md ¶29; alts: wait for the next scan tick. |
| 818-829 | DECISION | Map each running `opencode` client (excluding the shared | binding-file source and argv fallback already documented | adr: none — docs/session-monitoring.md ¶35-¶42; alts: directory-level rebinding, argv only. |
| 855-855 | RESTATES | A fresh published binding is authoritative for this client. | restates the `continue` that skips argv | docs/session-monitoring.md ¶42. |
| 860-861 | DECISION | A `nil` binding means the client has no current | null-binding semantics already documented | adr: none — docs/session-monitoring.md ¶42; alts: fall back to the launch-time argv id. |
| 866-866 | RESTATES | No fresh binding file: fall back to the launch-time | restates the branch it heads | — |
| 876-877 | RESTATES | One pass over the running clients: the session each | names the struct's two fields | — |
| 883-896 | DECISION | Read the per-client binding files published by the Web/TUI | 15s/`isRoot`/tmuxPane rules already documented | adr: none — docs/session-monitoring.md ¶41-¶42; alts: pid from the filename only, no staleness check, tty-derived pane. |
| 936-939 | DECISION | A live binding's two answers: the session the client | pane-nil fallback already documented | adr: none — docs/session-monitoring.md ¶49; alts: always resolve the pane from the tty. |
| 945-947 | DECISION | The pane a client is in, as its own process | socket-field provenance already documented | adr: none — docs/session-monitoring.md ¶41/¶50; alts: let tmux guess the socket from `TMPDIR`. |
| 953-954 | RESTATES | Extract the session id passed on the command line | the four accepted forms are the four branches below | — |
| 990-1022 | DECISION | Focus the tmux pane hosting the OpenCode client `pid` | all five bullets and the timings are already documented verbatim | adr: none — docs/session-monitoring.md ¶47-¶53; alts: the osascript `tty` hop, `NSRunningApplication.activate`, serial raise + switch, discovering the pane per click. |
| 1032-1033 | RESTATES | `open -a Ghostty`, run to exit: the caller's task | restates the `waitUntilExit` and the detached caller | docs/session-monitoring.md ¶52. |
| 1042-1056 | DECISION | Make the tmux pane that hosts `pid` the one | three-tier ladder and `switch-client` exit status already documented | adr: none — docs/session-monitoring.md ¶49; alts: tty first, `-c <client>`. |
| 1058-1060 | DECISION | No `-c <client>`: with one attached client that | the dropped `-c` is already documented | adr: none — docs/session-monitoring.md ¶50; alts: name the client, paying a `list-clients` spawn. |
| 1068-1069 | RESTATES | The pane `pid` is in, from its own environment: `$TMUX_PANE` | restates the two reads beside it | — |
| 1077-1082 | KEEP | `pid`'s environment block, read from the kernel: same-uid | platform-forced `KERN_PROCARGS2` blob layout, unreadable otherwise | shape: kernel blob (argc, exec path, NUL padding, argv, `KEY=VALUE`). loss: reader starts the env scan at argc, reads the exec path as a key, and binds garbage. |
| 1117-1117 | RESTATES | The controlling terminal of `pid` in `ps`'s form | restates the name and the nil case | — |
| 1123-1124 | KEEP | `e_tdev` is NODEV (-1) for a process with | two platform sentinel values the type cannot state | shape: `e_tdev` -1 (NODEV) and 0 both mean "no tty". loss: reader keeps the guard for -1 only and calls `devname_r` on 0, or drops both and treats a bogus device as a tty. |
| 1131-1131 | RESTATES | The tmux pane whose tty is `tty` (`ttys004`), as | restates the function's one job | — |
| 1134-1134 | RESTATES | One `list-panes` for the whole server, matched here instead | restates the single call and the loop below | docs/session-monitoring.md ¶53 covers the awk removal. |
| 1142-1150 | KEEP | Run `tmux` and report its stdout and whether it | platform-forced: GUI `PATH` and the shell-vs-GUI socket guess | shape: absolute Homebrew paths, no `sh` wrapper, `-S` from the client's own `$TMUX`. loss: reader shells out to `tmux` on the app's `PATH` (not found) or omits `-S`, so the switch lands on a different server than the use |

## ocbar/ocbar/Models.swift — 82 blocks: KEEP 8, DELETE 71, MARK 3

| line | verdict | comment starts | reason | note |
|---|---|---|---|---|
| 8-10 | DECISION | Context-window usage for a session, derived from its most | nil-means-unknown representation already in docs | second copy: docs/context-usage.md:30; adr: none (doc-recorded); alts: 0 for unknown, fraction from limit alone |
| 17-17 | MARK | // MARK: - Context-usage presentation | navigation directive (kept per user) |  |
| 19-20 | KEEP | How context usage is rendered; mirrors the UserDefaults key | raw values are stored prefs; key is not in the type | shape: provenance (`ocbar.contextUsageDisplay`); loss: a renamed case silently resets every stored display mode |
| 35-37 | DECISION | Severity band for a session's context usage. One vocabulary | one-band-vocabulary rule already in docs | second copy: docs/context-usage.md:29; adr: none (doc-recorded); alts: per-surface thresholds and colours |
| 42-42 | RESTATES | No completed turn yet, or the model's limit is unknown. | the init below maps both conditions to `.unknown` | — |
| 45-46 | RESTATES | The band glyph. Nil out of band and for placeholders, | the switch returns nil for `.none`/`.unknown` | — |
| 55-57 | DECISION | Band colour exactly as the menubar detail row paints it. | shared warning colours are a reversible presenter pick | adr: none (reversible); alts: dim warn/critical on the dark island card, per-surface colours |
| 67-68 | RESTATES | Whether the value sits in the warn/critical band — the | the expression is the whole property | — |
| 72-72 | RESTATES | Display-ready context usage for one session. | the type name and its cases say it | — |
| 74-76 | RESTATES | No completed turn yet, or the model's limit is unknown. Carries | the placeholder constants hold the wording | — |
| 78-78 | RESTATES | Pre-formatted token count and percent (`12k / 200k tokens`, `6%`). | the associated values and init show the shape | — |
| 82-83 | DECISION | Thresholds, wording and banding for one session's context usage, | single-resolver rule already in docs | second copy: docs/context-usage.md:29; adr: none (doc-recorded); alts: each surface resolving its own |
| 88-88 | RESTATES | The dropdown's two placeholder sentences, reused verbatim by the | the two constants are right below | — |
| 92-92 | KEEP | `warn` and `critical` are absolute token counts, not | unit hidden by `Int` parameters | shape: unit (tokens, not percent); loss: caller passes 20 meaning 20% and every session is critical |
| 99-100 | DECISION | A non-positive limit is as good as unknown: `fraction` is | documented trap, recorded against the old crash | second copy: docs/context-usage.md:30; adr: none (doc-recorded); alts: divide and clamp, treat as 0 |
| 127-129 | DECISION | The single-line rendering for a display mode. The island | which surface uses which path is recorded | second copy: docs/context-usage.md:29; adr: none (doc-recorded); alts: island also composes an attributed string |
| 144-144 | RESTATES | Compact token formatter: `1_234 → "1.2k"`, `32_000 → "32k"`, ≥1M | the examples repeat the body's three branches | — |
| 157-157 | MARK | // MARK: - Prompt cache | navigation directive (kept per user) |  |
| 159-161 | DECISION | One completed assistant turn's prompt-cache hit ratio: | ratio and cache-write rule already in docs | second copy: docs/context-usage.md:21; adr: none (doc-recorded); alts: count cache writes in the numerator |
| 168-169 | DECISION | `Cache 92.0%` — one decimal, `.` as the separator | format and locale rule already in two docs | second copy: docs/context-usage.md:23 + docs/island-pill.md:11; adr: none (doc-recorded); alts: locale-aware formatter, no decimal |
| 174-174 | MARK | // MARK: - Pending question forms | navigation directive (kept per user) |  |
| 176-177 | DECISION | The last answer row of a field that allows free text, | `Other…` row behaviour already in docs | second copy: docs/island.md:33; adr: none (doc-recorded); alts: free text as a separate mode of the card |
| 180-181 | RESTATES | What the block says for a form it cannot answer — | the switch names the three unsupported types | — |
| 184-186 | RESTATES | One row the card draws for a form field's answer: | fields and the two option constructors show the shapes | — |
| 188-188 | RESTATES | The option's own value, which is what a `multiselect` answer | `isSelected` shows the membership use | — |
| 191-191 | RESTATES | The server's explanatory line, drawn dim under the label. | docs/island.md:29 owns the row drawing | — |
| 193-193 | DECISION | `Other…`, which is not a value but a mode of the field. | recorded in the island doc | second copy: docs/island.md:33; adr: none (doc-recorded); alts: `Other…` as a sentinel option value |
| 195-195 | RESTATES | A boolean field's value for this row; nil for every | `Optional` plus the `options(true)` call show it | — |
| 199-199 | RESTATES | What a field's answer is, in the three shapes the | the enum's cases say it | — |
| 202-202 | RESTATES | A boolean field's answer, and the only answer that is | `isEmpty` returns false for `.flag` | — |
| 206-206 | RESTATES | The reply's JSON value, in the shape the contract names | the switch is the mapping | — |
| 215-216 | RESTATES | Whether this counts as answered for `Send`'s gate: a | the body is the same sentence | — |
| 226-227 | RESTATES | The four ways a field can be drawn. `unsupported` exists | the cases and their call sites show the rendering | — |
| 235-236 | KEEP | The field types the server's `Form.Field` carries. Three | raw values are the server's wire strings, not local names | shape: provenance (`Form.Field.type`); loss: a renamed case makes that field type silently decode as unsupported |
| 246-247 | RESTATES | The option values a server sends for a boolean field's | the literal set and `jsonValue` show the whole fact | — |
| 250-250 | RESTATES | One field of a pending form, resolved into what the | the type name says it | — |
| 253-254 | DECISION | The block's one heading line — the server's `description`, | fallback chain and 3-line clamp already in docs | second copy: docs/island.md:27; adr: none (doc-recorded); alts: draw the short title as a heading beside the question |
| 258-258 | RESTATES | Answer rows, `Other…` last. Empty for a field the | the append sites and constructors show it | — |
| 260-261 | DECISION | The server's pre-selected answer, in the field's own shape. | seeding is reversible presenter behaviour | adr: none (reversible); alts: ignore the server default and hold `Send` until the user picks |
| 264-266 | DECISION | Whether `Other…` can swap this field for its text field: | multiselect draft mode already in docs | second copy: docs/island.md:33; adr: none (doc-recorded); alts: a typed list answer commits straight to the picked values |
| 269-272 | RESTATES | Whether the card draws this field as its text field, | the body is those two cases | — |
| 282-283 | RESTATES | Whether `option` is the picked answer in the field's | the switch is the rule | — |
| 294-295 | RESTATES | One pending form, resolved to the card's own model. Built | the builder name is in the initializer call | — |
| 298-299 | KEEP | The session blocked on it — the reply's path segment, | reply target is not the row the form is drawn under | shape: contract (`reply(to:)` builds `api/session/<sessionID>/...`); loss: caller replies with the root session id and the server rejects the form |
| 302-304 | DECISION | Every field can be drawn and answered on the card. A | whole-answer-set rule is in the ADR | second copy: docs/adr/0001-island-answers-questions.md; adr: none (doc-recorded); alts: post each field as it is answered |
| 306-307 | DECISION | The server payload's own bytes. A form re-asked under | id+payload suppression already in docs | second copy: docs/session-monitoring.md:29; adr: none (doc-recorded); alts: dedupe by form id alone |
| 309-311 | DECISION | When the monitor first saw this form, as its own | arrival ordering already in the island doc | second copy: docs/island.md:39; adr: none (doc-recorded); alts: order by row rank, or by server list order |
| 314-315 | RESTATES | The fields the server pre-answered, by key — what the | the first-wins guard shows the duplicate rule | — |
| 326-327 | RESTATES | The block's one heading line for a field: the question | the body is the fallback chain | — |
| 336-340 | RESTATES | The pure seam: one server form entry to the block | test rationale; the tests already pin the seam | — |
| 358-367 | DECISION | The pure head selection: one inner array per ranked row, | arrival order and the Hide-skip rule already in docs | second copy: docs/island.md:39; adr: none (doc-recorded); alts: Hide clears the whole queue, order by rank |
| 390-390 | KEEP | Absent `custom` behaves as allowed; only an explicit `false` | server default is hidden behind `?? true` | shape: protocol default (absent key allows free text); loss: reader flips it and every form without `custom` loses its `Other…` row |
| 398-398 | RESTATES | A boolean answer is a JSON bool, so the option's | repeats the same claim as the 246–247 block | — |
| 428-429 | DECISION | `custom` allows values that are not among the options — | multiselect draft row already in docs | second copy: docs/island.md:33; adr: none (doc-recorded); alts: multiselect gets no `Other…` row |
| 447-448 | RESTATES | The server's `default`, in the shape the field's answer | `guard let raw` plus the switch show nil-for-absent | — |
| 464-464 | KEEP | Optional display title from the session JSON `title` field. | the payload field is not in the type | shape: provenance (session JSON `title`); loss: reader fills it from another key and titles stay empty |
| 466-466 | KEEP | Session creation timestamp in milliseconds (session JSON `time.created`). | `TimeInterval` reads as seconds by convention | shape: unit (ms) + provenance; loss: reader treats it as seconds and every age is 1000× wrong |
| 468-471 | KEEP | Last-update timestamp in milliseconds (session JSON `time.updated`), 0 | unit and the 0 sentinel are not in the type | shape: unit (ms) + 0 sentinel; loss: reader reads 0 as a real time and the stamp prints a decades-old age |
| 473-473 | RESTATES | Context-window usage, present only when the feature is enabled | `Optional` plus the docs' gating say it | — |
| 475-478 | DECISION | Prompt-cache hit ratio of the session's most recent completed | range, source and readers already in docs | second copy: docs/context-usage.md:21–25; adr: none (doc-recorded); alts: draw the cache tail in the dropdown too |
| 480-491 | DECISION | How many of this root's descendants are running right now | computation and the free-cost argument already in docs | second copy: docs/session-monitoring.md:25; adr: none (doc-recorded); alts: cap it in the monitor, count direct children only |
| 493-495 | DECISION | Pending question forms this root is blocked on (its own | attachment rule already in docs | second copy: docs/session-monitoring.md:29; adr: none (doc-recorded); alts: a second per-directory request for forms |
| 499-500 | DECISION | What a reminder is about: the session that moved and | session-id identity already in the alert doc | second copy: docs/island-alert.md:7; adr: none (doc-recorded); alts: two loose strings keyed by directory |
| 506-506 | RESTATES | One thing a tick publishes to the reminder surfaces. | the enum's cases say it | — |
| 512-518 | RESTATES | The reminder decisions one tick makes: the sessions that vanished | the body shows the order and the tests pin it | — |
| 548-549 | DECISION | Where the bubble is placed on screens other than the | anchor-screen rule already in docs | second copy: docs/menubar-and-reminders.md:15; adr: none (doc-recorded); alts: also place on the anchor screen's configured position |
| 568-569 | DECISION | Where a bubble may be placed. With the island on, top | topCenter drop and fallback already in docs | second copy: docs/menubar-and-reminders.md:15; adr: none (doc-recorded); alts: show no bubble when everything is filtered out |
| 576-580 | DECISION | What the bubble's card shows, and how tall it is. | two-card rule and derived height already in docs | second copy: docs/menubar-and-reminders.md:14; adr: none (doc-recorded); alts: store the height beside the body |
| 596-597 | DECISION | With the island also on, the bubble is a small | dropped body already in docs | second copy: docs/menubar-and-reminders.md:14; adr: none (doc-recorded); alts: keep two rows beside the island |
| 606-607 | STALE | Whether a card background reads dark, i.e. needs white | no hairline edge exists to share the rule | evidence: `rg -i hairline ocbar/ocbar` finds no drawing code (only the `IslandRing` stroke comment); docs/island.md:13 records the 1px α0.08 edge as gone; the only caller is `StatusBubble.textColors` |
| 614-616 | DECISION | The bubble card's width. The full card is one size; | width-from-title and 160–340 clamp already in docs | second copy: docs/menubar-and-reminders.md:14; adr: none (doc-recorded); alts: one fixed width for both forms |
| 622-622 | RESTATES | `5h36m` / `3h` / `12m` — the card's and the menu's one | the examples are the body's branches | — |
| 636-647 | DECISION | The row's last-touch stamp: how long since the session | no-`ago`, `now`, and updated==created rules already in docs | second copy: docs/island.md:17–19; adr: none (doc-recorded); alts: render `0m`, repeat the age, append `ago` |
| 655-657 | RESTATES | The folder a session belongs to, as the menubar and | the body is the whole rule | — |
| 665-667 | RESTATES | A session's title with runs of whitespace collapsed to | the body is the whole rule | — |
| 682-688 | DECISION | The OpenCode server **tree**'s CPU (the server plus the | unit, nil, and readout-only rules already in two docs | second copy: docs/island-pill.md:11 + docs/session-monitoring.md:15; adr: none (doc-recorded); alts: publish machine percent, let the ring read CPU |
| 699-699 | RESTATES | The unprompted card's displacement above the rest frame's top edge | the name and body say it; docs hold the formula | — |
| 709-710 | DECISION | Below this many points an envelope is the rest frame: | half-point settle already in the island doc | second copy: docs/island.md:15; adr: none (doc-recorded); alts: sample for a fixed duration instead |
| 713-714 | RESTATES | The down-and-back of one hop at \`elapsed\` seconds: 0 | the body and the tests pin the shape | — |
| 721-722 | DECISION | One hop's duration. Faster than the entry drop on | 0.09 vs 0.5 rationale already in docs | second copy: docs/island.md:15; adr: none (doc-recorded); alts: reuse the entry's 0.5s pace |
| 725-726 | DECISION | How long the pointer must rest inside the card before | dwell and graze rule already in docs | second copy: docs/island.md:15; adr: none (doc-recorded); alts: stop on any pointer-inside sample |
| 729-730 | RESTATES | Whether a pointer that has rested inside the card for | the body is the rule and the tests pin it | — |

## ocbar/ocbar/StatusBubble.swift — 21 blocks: KEEP 0, DELETE 21, MARK 0

| line | verdict | comment starts | reason | note |
|---|---|---|---|---|
| 3-5 | DECISION | Notification-style card shown near the ocbar menubar icon | per-screen placement already in docs | second copy: docs/menubar-and-reminders.md:15; adr: none (doc-recorded); alts: one bubble on the anchor screen only |
| 10-10 | RESTATES | One row instead of two: the body line is dropped | `compact` and the `PanelKey` field say it | — |
| 22-22 | RESTATES | The title's font, shared by the card that draws | both uses are in this file (measurement and label) | — |
| 24-24 | DECISION | Padding lets the card pop/bounce inside the window | reversible sizing choice, no doc records it | adr: none (reversible); alts: animate to the window edge and let the pop clip |
| 26-26 | RESTATES | Title of the project currently displayed, or nil when | `dismiss(ifShowing:)` shows the nil case | — |
| 28-28 | RESTATES | Invoked on bubble click, before the bubble dismisses. | the `onInteract` call site shows it | — |
| 34-34 | RESTATES | Panels are reused across shows, so refresh the click | the panel dictionary shows the reuse | — |
| 50-52 | DECISION | The compact card hugs its title, so its width depends | width-from-text and key-not-width already in docs | second copy: docs/menubar-and-reminders.md:14; adr: none (doc-recorded); alts: key includes the width, rebuild a panel per title |
| 61-62 | RESTATES | The form is part of the key: a panel is built | `PanelKey(…, compact:)` shows it | — |
| 71-71 | RESTATES | A reused panel was built for the previous title's width. | the guard's condition says it | — |
| 149-150 | RESTATES | Screens/positions no longer active this call (e.g. user reduced | the loop below says it | — |
| 168-168 | RESTATES | Immediately dismiss the card if it is currently showing | the method name and body say it | — |
| 196-196 | RESTATES | Label colors that stay legible on the chosen card background. | the body is the rule | — |
| 204-204 | RESTATES | Small rounded app-icon tile: a soft tinted square with | the body is the drawing | — |
| 288-288 | DECISION | Dismiss only — never jump to tmux. | the island's `Hide` follows the same rule, recorded | second copy: docs/island-alert.md:17; adr: none (doc-recorded); alts: the ✕ also focuses the session |
| 295-296 | RESTATES | The compact card is one row: the title sits on | `isHidden` plus the constraints say it | — |
| 331-331 | RESTATES | Rounded notification-style card: hosts the icon and text, | class name and members say it | — |
| 335-335 | DECISION | The close affordance, which claims its own clicks so | own-hit-target rule already in the alert doc | second copy: docs/island-alert.md:17; adr: none (doc-recorded); alts: let the card's `hitTest` swallow the ✕ click |
| 342-343 | RESTATES | Route every click to the card so clicking anywhere | the `hitTest` body says it | — |
| 361-362 | DECISION | Small "x" in the card's top-right corner. Highlights | dismissal-without-focus rule already in the alert doc | second copy: docs/island-alert.md:17; adr: none (doc-recorded); alts: the ✕ shares the card's jump |
| 389-389 | RESTATES | Swallow the press so it doesn't bubble up to | the empty override plus the alert doc say it | — |

## tests/main.swift — 30 blocks: KEEP 0, DELETE 27, MARK 3

| line | verdict | comment starts | reason | note |
|---|---|---|---|---|
| 4-17 | RESTATES | The pure seams under the island's surfaces, in one runner: | index repeats each check's own name | — |
| 43-43 | RESTATES | 1. Nothing pending. | the checks below name it | — |
| 50-50 | RESTATES | 2. No hidden form: the oldest arrival across rows wins, | the check names state it | — |
| 59-59 | RESTATES | 3. The hidden form is the oldest of its row: the | the check names state it | — |
| 68-68 | RESTATES | 4. The hidden form is the oldest overall, in another | the check names state it | — |
| 77-77 | RESTATES | 5. A non-oldest form is hidden: the oldest still wins, | the check names state it | — |
| 86-86 | RESTATES | 6. A hidden id that is pending nowhere changes nothing. | the check names state it | — |
| 95-95 | RESTATES | 7. Two forms hidden: neither returns, and the third | the check names state it | — |
| 104-104 | RESTATES | 8. Hiding the only pending form leaves nothing to ask. | the check names state it | — |
| 112-112 | MARK | // MARK: - Prompt cache | navigation directive (kept per user) |  |
| 114-114 | RESTATES | The ratio is one assistant turn's read over input+read. | the checks below assert it | — |
| 129-129 | MARK | // MARK: - Reminders | navigation directive (kept per user) |  |
| 131-132 | RESTATES | Every dismissal and transition names the session it is about. | the check names and docs/island-alert.md:7 say it | — |
| 154-155 | RESTATES | 1. The defect: two sessions in one folder, one stops | the check names state it | — |
| 170-170 | RESTATES | 2. Waiting → busy: the prompt was answered and | the check names state it | — |
| 182-182 | RESTATES | 3. Idle → busy: the user started a new turn, | the check names state it | — |
| 194-195 | RESTATES | 4. Busy → idle: the ready reminder, about that | the check names state it | — |
| 213-213 | RESTATES | 5. Idle → waiting: the needs-input reminder, about that | the check names state it | — |
| 230-231 | RESTATES | 6. Waiting → idle: the reminder is retracted, and | the check names state it | — |
| 243-243 | RESTATES | 7. A session that left the list: dismissed by its | the check names state it | — |
| 257-257 | RESTATES | 8. Order: the vanished sessions first, then the | the ordering check states it | — |
| 269-269 | RESTATES | 9. No status change: nothing is published at all. | the check name states it | — |
| 279-279 | MARK | // MARK: - Bubble layout | navigation directive (kept per user) |  |
| 281-283 | RESTATES | The bubble is the primary surface only while the island | the checks and docs/menubar-and-reminders.md:14 say it | — |
| 325-326 | RESTATES | The compact card hugs its title: the icon, both gaps | the checks assert the same arithmetic | — |
| 340-341 | STALE | One luminance rule for the card's ink: the label | no hairline edge is left for the rule to cover | evidence: `rg -i hairline ocbar/ocbar` finds no drawing code (only the `IslandRing` stroke comment); docs/island.md:13 records the 1px α0.08 edge as gone |
| 351-352 | RESTATES | Placement: the island owns top center, and a configuration | the checks below assert it | — |
| 364-365 | RESTATES | Drop motion: the unprompted card's displacement above its rest | the checks and docs/island.md:15 say it | — |
| 407-408 | RESTATES | Hop motion: the downward displacement of one hop, out | the checks and docs/island.md:15 say it | — |
| 437-437 | RESTATES | The pointer dwell that silences an armed alert's hop, | the checks below assert both constants | — |

## Inline trailing comments — 4 blocks (outside the per-file tables)

| line | verdict | comment starts | reason | note |
|---|---|---|---|---|
| SessionMonitor.swift:690 | EXCUSE | `unreachable: reminderEvents emits only .waiting/.idle` | labels a silently swallowing dead branch; the branch should assert, not be labelled | code: `case .busy, .error: break   // unreachable: …` → replace with `default: assertionFailure("reminderEvents emits only .waiting/.idle")`, then no comment |
| SessionMonitor.swift:1095 | DELETE | `exec path` | second copy of the kernel-blob layout kept at 1077-1082 | — |
| SessionMonitor.swift:1096 | DELETE | `padding` | second copy of the kernel-blob layout kept at 1077-1082 | — |
| SessionMonitor.swift:1098 | DELETE | `argv` | second copy of the kernel-blob layout kept at 1077-1082 | — |
