# Swift Playground Projects 🕹️

Complete, copy-paste-ready SwiftUI games for the **Swift Playgrounds** app (iPad or Mac).

## What's inside

| File | Description |
|------|-------------|
| `MemoryMatch.swift` | Memory Match card game — flip cards and find all the pairs. |
| `SnakeGame.swift` | Classic Snake — swipe to steer, eat apples to grow, dodge bricks, grab bonus stars. |

Each game is a single self-contained file. Use **one game per playground** — create a separate App playground for each.

## How to run a game in Swift Playgrounds

1. Open the **Swift Playgrounds** app on your iPad or Mac.
2. On the home screen, tap **App** (under *Get a Playground*) to create a new **App playground**.
3. The new playground has two files: `MyApp` and `ContentView`. **Leave `MyApp` alone.**
4. Open `ContentView`, select all the code in it, and delete it.
5. Copy the entire contents of the game file (e.g. `SnakeGame.swift`) and paste it into the now-empty `ContentView`.
6. Press **Run** ▶ — the game appears in the live preview.

> **Note:** Each game file defines a `ContentView` that the template's `MyApp` launches automatically, so no other changes are needed. If you see *"Invalid redeclaration of 'ContentView'"*, the template's original ContentView code still exists somewhere — make sure only one file defines `ContentView`. If you see *"'main' attribute can only apply to one type"*, an extra `@main` struct got pasted — only `MyApp` should have `@main`.

## Memory Match — how to play

- Tap two cards to flip them.
- Matching emojis stay face up: **+2 points**.
- A miss flips both cards back down: **−1 point**.
- Match all 15 pairs (30 cards) to win — try to do it in as few moves as possible!

### Ideas to extend it

- Change `pairCount` to make the board bigger or smaller.
- Swap the `emojiPool` for your own theme (flags, food, sports…).
- Add a timer and show the elapsed time on the win screen.

## Snake — how to play

- Swipe on the board (up / down / left / right) to steer the snake — or use the **arrow keys** (or **W/A/S/D**) on a keyboard, and **Space** to start/restart.
- Eat apples 🍎 to grow bigger and bigger: **+1 point** each.
- Grab the golden star ⭐️ for **+5 points** — but it vanishes if you're slow!

### Challenges

- The snake **speeds up** every 3 apples.
- **Brick walls 🧱** appear on the board as you grow — don't crash into them.
- Hitting the edge, a brick, or your own tail ends the game.
- Your best score is saved between games.

### Ideas to extend it

- Change `cols`/`rows` in `SnakeViewModel` for a bigger board.
- Adjust `tickInterval` (start speed) or the `0.025` speed-up step.
- Make bricks appear more often by changing `applesEaten % 3`.
- Add a second food type that shrinks the snake as a power-up.
