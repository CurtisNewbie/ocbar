# Context-window usage

This file documents the optional per-session context-window readout: where its numbers come from, how it is presented, and which knobs change it.

## Gating and carriers

- Off by default; when on it shows on the dropdown's detail row and, when the island is on too, as the island row's third line.
- Filled by `SessionMonitor.fillContext` and carried as `SessionInfo.context` (`SessionContext{used, limit, fraction}`, `Models.swift`). Per-session refresh is throttled to 2s. The same call fills `SessionInfo.cacheFraction` (see below).
- Gated on `UserDefaults` keys `ocbar.contextUsage` (master, default false), `ocbar.contextUsageDisplay` (`percent`|`tokens`|`both`, default `both`), `ocbar.contextUsageWarn` (default `200000`) and `ocbar.contextUsageCritical` (default `300000`), all menu-driven in `contextUsageMenu()`. The two thresholds are **absolute token counts**, each offered as 200k–900k in 100k steps; a stored value outside that set (e.g. the old percent values) is treated as unset.

## Where the numbers come from

- **Ceiling** — `GET /api/model` (`limit.input`/`limit.context`/`limit.output`, TTL-cached 300s), run through a copy of opencode's own `usable()` rule (`packages/opencode/src/session/overflow.ts`: `mx = min(output ?? 32000, 32000)`, `usable = input ? input - min(20000, mx) : context - mx`; 46/110 models have no `limit.input`).
- **Usage** — `GET /api/session/<id>/message?limit=10`, taking the first entry with `type == "assistant"` **and** a `tokens` object, because the list is newest-first and the in-flight turn carries no `tokens`.
- `used = input + output + cache.read + cache.write` — `reasoning` is deliberately excluded and `input` excludes cache, so the prompt is `input + cache.read + cache.write`.
- `Session.Info.tokens` in the session list is **cumulative** and must not be used for this.

## Prompt cache

- **Source** — the **same per-session `GET /api/session/<id>/message?limit=10` sample** the context readout uses. `fillContext` already selects the newest completed assistant turn (first `type == "assistant"` with a `tokens` object); the cache ratio comes from that one turn. The session list's cumulative `Session.Info.tokens` is **not** used.
- **Ratio** — that turn's `cache.read / (input + cache.read)`. Cache **writes count as misses** (they are not in the numerator). Nil means that turn has no prompt tokens; `0.0` is a valid reading. Last reply only, not the session's total: the number can move turn to turn, and a turn that only wrote to cache reads `0.0%`.
- **Cost** — no *extra* request while the context readout is on: both values come out of the same message fetch. With context usage off and the cache tail on, that per-session fetch still runs (throttled to `contextRefreshInterval`, 2s), and the `/api/model` ceiling map keeps its own 300s TTL (it is unused by the cache tail). With both readouts off, the fetch is skipped and the cache is cleared.
- **Formatting** — `SessionInfo.cacheFraction` is a 0...1 fraction; `promptCacheFraction(input:cacheRead:)` returns nil when `input + cache.read == 0`, and `promptCacheLabel(_:)` renders `Cache 92.0%`: one decimal, `.` as the separator (`String(format:)` takes no locale), no space before `%`, clamped to 0...1.
- **Gating** — `UserDefaults` key `ocbar.promptCache`, **default true**, toggled by `Show prompt cache` in the `Context & cache` submenu (that submenu's title was `Context usage` before the cache existed). **Independent of `ocbar.contextUsage`**. With context usage off, the cache text is the whole third line.
- **Island only** — appended to the island row's third line after ` · `. The **dropdown never shows it**. When both are on, the context portion keeps its band colour and the cache portion uses the line's neutral tone (`contextColor(for: .none)`).

## Presentation invariants

- The dropdown and the island cannot disagree **on the context portion**: thresholds, wording, display mode and banding are resolved once in `Models.swift` (`ContextUsagePresentation`, `ContextBand`, `ContextDisplayMode`, `compactTokens`) and consumed by both `contextDetailItem` and `AppDelegate.islandContext`. The band compares `used` (tokens) against the thresholds, not the percentage — a model whose ceiling is below the warn threshold therefore never colours. The island-only `Cache 92.0%` tail is outside this invariant: it has no dropdown counterpart.
- A non-positive model `limit` must be treated as unknown rather than divided by (it once trapped on a divide by zero).
- The dropdown row is an indented, non-actionable item whose leading badge image is the session row's own glyph width (`contextDetailItem(for:)`), which is what aligns its text under the session name; `contextDetailExtraInset` is the tuning knob.

See also: [`session-monitoring.md`](session-monitoring.md), [`menubar-and-reminders.md`](menubar-and-reminders.md), [`island.md`](island.md), [`island-pill.md`](island-pill.md), [`island-alert.md`](island-alert.md), [`../AGENTS.md`](../AGENTS.md).