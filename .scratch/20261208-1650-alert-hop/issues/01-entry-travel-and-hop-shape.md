# 01: Arrival starts at 12 points, and the hop has a tested shape

**What to build:** The unprompted card's entry travel drops from a full card height to 12pt, and the
hop's shape moves into a pure function beside the drop's: `islandHopOffset(elapsed:hopDuration:travel:)`
returns the downward displacement at `elapsed` inside one hop — 0 at its start and end, `travel` at its
midpoint, nothing outside the window. The function is written test-first in `tests/main.swift` beside
the drop's suite. No panel wiring in this ticket; the card still settles and stops.

**Blocked by:** None (can start immediately).

**Status:** done

- [x] The alert entry starts 12pt above its rest frame and settles with the existing 0.5s / 0.45
      response; the question card shares the 12pt entry.
- [x] `islandHopOffset` returns 0 at the start of a hop, `travel` at `hopDuration / 2`, and 0 at
      `hopDuration`, and never exceeds `travel`.
- [x] The function returns 0 outside `0...hopDuration`, so the pause carries no shape.
- [x] Its output scales with `travel` and is 0 for a 0 travel.
- [x] `./test.sh` fails against a hop that starts away from rest or never returns to it, and passes
      against the chosen function.
- [x] `./build.sh` succeeds; the card visibly starts closer to the top edge than before.