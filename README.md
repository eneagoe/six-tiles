# Six Tiles

A local macOS app for practising the classic six-tile numbers puzzle: reach a random 3-digit target using six number tiles and `+ − × ÷`. Requires macOS Sequoia 15 or later; runs natively on Intel and Apple silicon.

## Build, test, install

```sh
./build.sh      # universal Release build into .build/
./test.sh       # unit tests
./install.sh    # copy the Release build to /Applications and open it
```

Or open `SixTiles.xcodeproj` in Xcode and run the **SixTiles** scheme.

## How to play

1. A target (101–999) appears. Press **0–4** to choose how many large tiles (25, 50, 75, 100) you want; the rest are small tiles (two each of 1–10).
2. Build an expression and press **Enter** to check it. Every intermediate result must be a positive whole number, and each tile can be used once.
3. After a puzzle, **Space** deals the next one with the same mix, or **0–4** picks a new mix.

| Key | Action |
|---|---|
| `1`–`6` | Insert tile 1–6 |
| `7` / `8` | `(` / `)` |
| `+` `-` `*` `/` (`x` for ×) | Operators |
| `⌫` or numpad `.` | Delete last token |
| numpad `Clear` | Clear the expression |
| `⌘Z` / `⇧⌘Z` | Undo / redo |
| `Enter`, numpad `Enter`, `=` | Check |
| `Esc` | Give up |
| `?` | Is the target possible? |
| `S` | Show a solution |
| `⌘N` | New puzzle |
| `⌘⇧S` | Statistics |

Everything can also be done with the mouse. Settings (`⌘,`) has the time limit, a last-seconds tick, and an option to show the running value while typing.

Attempts are stored locally in `~/Library/Application Support/SixTiles`.

## License

MIT — see [LICENSE](LICENSE).
