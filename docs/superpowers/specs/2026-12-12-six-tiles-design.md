# Six Tiles — Design

A personal macOS app for practising the numbers round of a TV words-and-numbers game: reach a random 3-digit target using six number tiles and `+ − × ÷`. The UI and name are original; no show branding, set design or music is reproduced.

## Platform

- SwiftUI app, macOS 15 (Sequoia) minimum.
- Universal 2 binary (`arm64` + `x86_64`), ad-hoc signed, not sandboxed, installed locally to `/Applications`. No notarization, no App Store.
- Project setup mirrors github.com/eneagoe/codewords: hand-written minimal Xcode 16 project with folder-synchronized groups, `build.sh` / `install.sh`, plus a unit-test target and `test.sh`. Swift 5 language mode. No third-party dependencies, no Homebrew tools.
- App name **Six Tiles**, bundle ID `com.eneagoe.SixTiles`.

## Game flow

1. **Target first.** A random target 101–999 (uniform) is drawn and shown. No solvability filter (unless the v2 "only solvable" setting is on).
2. **Choose the mix.** The tile row shows `Large tiles? 0 1 2 3 4`. Press a key `0`–`4` or click. Large tiles are drawn without replacement from {25, 50, 75, 100}; the remaining 6 − n small tiles are drawn without replacement from the 20-tile pool (two each of 1–10). Large tiles are displayed first.
3. **Solve.** The clock starts when the tiles are dealt. Build an expression (see Input) and press Check.
4. **Result.** Exact → puzzle finished. Not exact → "Off by N · P pts", the clock keeps running and you may keep editing and re-check. `Esc` gives up.
5. **Next.** After a puzzle is finished, `Space`/`Enter` deals a new target + tiles with the same mix; `0`–`4` deals a new target + tiles with that mix.

## Input

The expression is a sequence of tokens: `tile(i)`, `+ − × ÷`, `(`, `)`. Digits are never typed as text — tile keys select tiles by position.

| Key | Action |
|---|---|
| `1`–`6` | Insert tile 1–6 (display order; each tile shows its key) |
| `7` / `8` | `(` / `)` |
| `+` `-` `*` `/` (also `x` for ×) | Operators; numpad and main keyboard behave the same |
| `⌫` or numpad `.` | Delete last token |
| numpad `Clear` | Clear expression |
| `⌘Z` / `⇧⌘Z` | Undo / redo (token edits) |
| `Enter`, numpad `Enter`, `=` | Check |
| `Esc` | Give up |
| `?` | (v2) Possible? |
| `S` | (v2) Show solution |

Grammar is enforced at entry; invalid keypresses are ignored and the expression line shakes briefly:
- Expecting an operand (start, after an operator, after `(`): only an unused tile or `(`.
- After an operand (tile or `)`): only an operator, or `)` if a `(` is open.
- A tile already used is shown dimmed and cannot be inserted again.

Everything is also possible with the mouse: tiles are buttons, and there are buttons for `( ) + − × ÷`, delete, undo, redo, and Check.

## Rules (strict, show rules)

- Each tile at most once; not all tiles need to be used.
- Standard precedence (× ÷ before + −), left-associative, parentheses as typed.
- Every intermediate result must be a positive whole number: division must be exact, subtraction must not reach zero or below.
- A violation is reported with the offending step and the sub-expression highlighted, e.g. "75 ÷ 2 is not a whole number", "3 − 8 is not positive".

Check outcomes:
- Expression empty or ending in an operator → "Incomplete"; not a try.
- Unclosed `(` → "Missing )" with the unmatched `(` highlighted; not auto-closed; not a try.
- Rule violation → message; **counts as a try**.
- Valid → value compared to target; counts as a try.

## Scoring and result

- Exact → "Exact! 725 · 22s" (10 pts).
- Within 5 → 7 pts, within 10 → 5 pts, otherwise 0. Shown as "Off by N · P pts".
- The running value of the expression is **hidden** by default; Settings option "Show running value" shows `= N` while typing (only when the expression is complete and valid).

## Clock

- Default 30 s; Settings: 30 / 45 / 60 / Off.
- Countdown shown next to the target. At 0 the clock keeps counting up and the result is marked **overtime** — no lockout.
- Optional setting (off by default): a subtle tick sound in the last 5 seconds.

## Outcomes and stats

Each puzzle produces one recorded attempt when it ends:
- **exact** (with overtime flag), **gaveUp** (Esc), or **abandoned** (a new deal or quitting the app while a puzzle is in play).
- Stored: date, target, tiles, large count, final expression text, outcome, tries, seconds taken, overtime flag, time limit, best off-by among checked tries (nil if none). v2 adds `solvable`.

Definitions:
- **Played** counts all attempts, including abandoned.
- **Exact %** = exact / (attempts that are not abandoned). An "in time" exact % (exact and not overtime) is shown alongside.
- **Average time** = mean seconds of exact attempts.
- **Streak** = consecutive exact attempts in date order, ignoring abandoned; gaveUp breaks it. Current and best.

Display:
- **Session bar** (main window bottom): `Today: 12 played · 8 exact (67%) · avg 24s` (today = calendar day, local time).
- **Stats window** (`⌘⇧S`): overall (played, exact %, in-time exact %, avg time, current/best streak); per large-tile count 0–4 (played, exact %, avg time); last 7 days and last 30 days (same numbers, plain text, no charts).

## Persistence

SwiftData, store at `~/Library/Application Support/SixTiles/SixTiles.store` (explicit URL — the default `default.store` name is shared between non-sandboxed apps). Settings in `UserDefaults` via `@AppStorage`.

## Layout

One fixed-size window, native macOS look (system colors, light/dark), SF Mono digits, large readable sizes:

```
┌────────────────────────────────────────┐
│              [  7 2 5  ]     ⏱ 0:18    │  target ~64pt, timer
│  [100] [ 4 ] [ 7 ] [ 3 ] [ 9 ] [ 1 ]   │  tiles ~34pt, key hints 1–6 below
│    1     2     3     4     5     6     │
│  ( 100 + 4 ) × 7 − 3▌                  │  expression ~30pt monospaced
│  [(] [)] [+] [−] [×] [÷]  [⌫] [Check]  │  buttons ~18pt
│  ✓ Exact! 725 · 22s                    │  result line ~18pt
├────────────────────────────────────────┤
│ Today: 12 played · 8 exact · avg 24s   │  session bar
└────────────────────────────────────────┘
```

Settings window (`⌘,`): time limit, tick sound, show running value; (v2) only deal solvable targets.

## v2 — Solver (built right after v1)

- Exhaustive search under the strict rules; must answer in well under a second on an Intel Mac.
- **Possible?** (`?` / button): "Yes" or "No — closest is 723 (off by 2)".
- **Show solution** (`S` / button): reveals one solution using the fewest tiles. Pressed during play it ends the puzzle as given up (a revealed answer never counts as solved). Also offered after giving up.
- Each recorded attempt stores `solvable` (exact solution exists). Exact % excludes attempts known to be impossible.
- Setting **Only deal solvable targets** (off by default): target is still drawn first; tiles are redrawn until an exact solution exists (after 50 failed draws a new target is drawn).

## Testing

Unit tests for: token grammar and undo/redo, evaluator and rule violations, dealing (pools, ranges, no duplicates beyond the pool), scoring, key mapping, game state machine (tries, outcomes, overtime, clock off), stats calculations, SwiftData recording, and the solver (correctness + timing). UI verified by running the app.

## Later (not in v1/v2)

Browsable history, replay a puzzle, charts, export, within-5/within-10 breakdowns, custom puzzle entry.
