# Swift Playground Project — Memory Match 🃏

A complete, copy-paste-ready SwiftUI card game for the **Swift Playgrounds** app (iPad or Mac).

## What's inside

| File | Description |
|------|-------------|
| `MemoryMatch.swift` | The full game — model, view model, and SwiftUI views in one file. |

## How to run it in Swift Playgrounds

1. Open the **Swift Playgrounds** app on your iPad or Mac.
2. On the home screen, tap **App** (under *Get a Playground*) to create a new **App playground**.
3. The new playground has two files: `MyApp` and `ContentView`. **Leave `MyApp` alone.**
4. Open `ContentView`, select all the code in it, and delete it.
5. Copy the entire contents of `MemoryMatch.swift` and paste it into the now-empty `ContentView`.
6. Press **Run** ▶ — the game appears in the live preview.

> **Note:** This file defines a `ContentView` that the template's `MyApp` launches automatically, so no other changes are needed. If you see the error *"'main' attribute can only apply to one type in a module"*, it means an older copy of the game (one that had its own `@main` struct) is still pasted somewhere — replace it with this version.

## How to play

- Tap two cards to flip them.
- Matching emojis stay face up: **+2 points**.
- A miss flips both cards back down: **−1 point**.
- Match all 15 pairs (30 cards) to win — try to do it in as few moves as possible!

## Ideas to extend it

- Change `pairCount` to make the board bigger or smaller.
- Swap the `emojiPool` for your own theme (flags, food, sports…).
- Add a timer and show the elapsed time on the win screen.
- Persist the best score with `@AppStorage`.
