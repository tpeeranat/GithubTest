# Swift Playground Project — Memory Match 🃏

A complete, copy-paste-ready SwiftUI card game for the **Swift Playgrounds** app (iPad or Mac).

## What's inside

| File | Description |
|------|-------------|
| `MemoryMatch.swift` | The full game — model, view model, and SwiftUI views in one file. |

## How to run it in Swift Playgrounds

1. Open the **Swift Playgrounds** app on your iPad or Mac.
2. On the home screen, tap **App** (under *Get a Playground*) to create a new **App playground**.
3. Open the new playground and open its main code file (usually `MyApp` / `ContentView`).
4. **Select all the existing code and delete it.** If the playground has two files (`MyApp.swift` and `ContentView.swift`), delete the contents of both and paste everything into just one of them, leaving the other empty (or delete the extra file).
5. Copy the entire contents of `MemoryMatch.swift` and paste it in.
6. Press **Run** ▶ — the game appears in the live preview.

> **Note:** The file includes its own `@main` app entry point, which is why you must remove the template's existing `@main` struct first — otherwise you'll get a "'main' attribute can only apply to one type" error.

## How to play

- Tap two cards to flip them.
- Matching emojis stay face up: **+2 points**.
- A miss flips both cards back down: **−1 point**.
- Match all 8 pairs to win — try to do it in as few moves as possible!

## Ideas to extend it

- Change `pairCount` to make the board bigger or smaller.
- Swap the `emojiPool` for your own theme (flags, food, sports…).
- Add a timer and show the elapsed time on the win screen.
- Persist the best score with `@AppStorage`.
