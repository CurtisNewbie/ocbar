# 02: The alert card keeps hopping until it is answered

**What to build:** Once the alert's entry has settled, its card repeats a hop — 10pt down and back over
0.28s, then 0.52s still — for as long as the alert is armed, on every screen's panel. Before each cycle
the loop checks the pointer against the card's rest rect: inside, it skips the cycle and schedules the
next, so rows, `Hide` and the gear are never moving when clicked. The loop starts only for an alert
card; a question card and a hover card never hop. `clearAlert()`, `collapse()`, `hide()` and a fold stop
it, and Reduce Motion removes it along with the entry travel. It is driven through the same animator
frame path as the drop: the entry settle and any fold or resize cancel it.

**Blocked by:** 01.

**Status:** done

- [x] After the entry settles, the alert card hops 10pt down and back every 0.8s, continuing while the
      alert stands.
- [x] The hop pauses while the pointer is over the card and resumes on a later cycle after it leaves.
- [x] `Hide`, a row click, the menubar opening and the alert timer each stop the hop in the same
      frame they end the alert.
- [x] A question card and a hover-open card never hop.
- [x] Reduce Motion removes the hop and the entry travel; the card still opens.
- [x] Every screen's alert card hops during the same alert.
- [x] A fold, resize or a new entry during a hop cancels the hop cleanly, leaving the rest frame.
- [x] `./test.sh` passes; `./build.sh` succeeds and the manual pass in the spec is done.