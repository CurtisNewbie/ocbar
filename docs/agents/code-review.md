# Code review rules: ocbar

Mistakes this repo keeps making, each one a tell that shows up in a diff. Written by reviews.

1. **A widened rule needs a widened field.** Tell: a rule goes from "the head, if it is X" to "any form except X" while the field holding X stays single-valued, beside a `Set` of the same keys. Shape: widen the state with the rule and re-check every write, or the value a write drops becomes visible again.

2. **Moving logic into a tested seam makes the call the untested part.** Tell: a pure function is pinned by tests while the caller's delegation is the only thing a revert can break, and the suite stays green. Shape: keep the call trivial and name the gap in the harness ("shortcut: <what is not compiled>, <when to extend>") instead of claiming the behaviour is pinned.

3. **A parse of external output is seam work, never a shortcut-list entry.** Tell: a function turning command or network output into values (tmux `display-message`, `ps`, JSON, an HTTP body) sits in a file `test.sh` does not compile, and the harness comment names it as untested. A parse needs no platform and no clock, so the shortcut list is not its licence — it is the one place the list cannot justify the gap. Shape: parse in `Models.swift` as a function over the raw string, pinned with the output the tool actually emits, trailing newline included (`"1 1 1\n"`, never `"1 1 1"`). The watcher's own tick once read `1 1 1` as not-showing for exactly this: `split(separator: " ")` left `1\n` on the last field and `Int("1\n")` is nil.

4. **A frame sampler must survive the poll tick's own resize.** Tell: a timer-driven window-frame animation (the card's entry drop, its alert hop) is cancelled by `setFrame` the moment the 0.5s render tick resizes the open card, so the feature plays once and stops. Shape: the content-resize path retargets the sampler's rest frame instead of cancelling it, and only the sampler's own writes skip the cancel rule. This repo hit it twice — the drop and then the hop — which is what makes it a rule.
