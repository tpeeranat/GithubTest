//
//  SnakeGame.swift
//
//  A classic Snake game built with SwiftUI — eat apples to grow
//  bigger and bigger, and survive the challenges!
//
//  HOW TO USE IN SWIFT PLAYGROUNDS (iPad or Mac):
//  1. Open the Swift Playgrounds app.
//  2. Tap "App" under "Get a Playground" to create a NEW App playground.
//  3. Open the file named "ContentView", select ALL the code in it,
//     delete it, and paste this entire file in its place.
//     Do NOT touch the "MyApp" file.
//  4. Press "Run" — the game appears in the live preview.
//
//  HOW TO PLAY:
//  - Swipe on the board (up / down / left / right) to steer the snake,
//    or use the ARROW KEYS (or W/A/S/D) on a keyboard.
//  - Press SPACE to start or restart the game.
//  - Eat apples 🍎 to grow bigger and bigger (+1 point each).
//
//  CHALLENGES:
//  - The snake speeds up every 3 apples you eat.
//  - Brick walls 🧱 appear on the board as you grow — don't crash!
//  - A golden star ⭐️ sometimes appears, worth +5 points…
//    but it vanishes if you don't grab it quickly.
//  - Hitting the edge, a brick, or your own tail ends the game.
//

import SwiftUI
import UIKit

// MARK: - Root View
// The playground's own MyApp file provides the @main entry point
// and launches this view.

struct ContentView: View {
    var body: some View {
        SnakeGameView()
    }
}

// MARK: - Model

struct GridPoint: Hashable {
    var x: Int
    var y: Int
}

enum Direction {
    case up, down, left, right

    var dx: Int {
        switch self {
        case .left: return -1
        case .right: return 1
        default: return 0
        }
    }

    var dy: Int {
        switch self {
        case .up: return -1
        case .down: return 1
        default: return 0
        }
    }

    var opposite: Direction {
        switch self {
        case .up: return .down
        case .down: return .up
        case .left: return .right
        case .right: return .left
        }
    }
}

enum GameState {
    case ready, playing, over
}

final class SnakeViewModel: ObservableObject {
    static let cols = 16
    static let rows = 16

    @Published private(set) var snake: [GridPoint] = []
    @Published private(set) var food = GridPoint(x: 0, y: 0)
    @Published private(set) var bonus: GridPoint?
    @Published private(set) var obstacles: Set<GridPoint> = []
    @Published private(set) var score = 0
    @Published private(set) var highScore = UserDefaults.standard.integer(forKey: "snakeHighScore")
    @Published private(set) var speedLevel = 1
    @Published private(set) var state: GameState = .ready

    private var direction: Direction = .right
    private var pendingDirection: Direction?
    private var timer: Timer?
    private var tickInterval: TimeInterval = 0.30
    private var applesEaten = 0
    private var bonusTicksRemaining = 0

    deinit {
        timer?.invalidate()
    }

    // MARK: Game control

    func start() {
        snake = [GridPoint(x: 5, y: 8), GridPoint(x: 4, y: 8), GridPoint(x: 3, y: 8)]
        direction = .right
        pendingDirection = nil
        obstacles = []
        bonus = nil
        score = 0
        applesEaten = 0
        speedLevel = 1
        tickInterval = 0.30
        spawnFood()
        state = .playing
        startTimer()
    }

    func turn(_ newDirection: Direction) {
        guard state == .playing else { return }
        let current = pendingDirection ?? direction
        guard newDirection != current, newDirection != current.opposite else { return }
        pendingDirection = newDirection
    }

    // MARK: Game loop

    private func startTimer() {
        timer?.invalidate()
        timer = Timer.scheduledTimer(withTimeInterval: tickInterval, repeats: true) { [weak self] _ in
            self?.tick()
        }
    }

    private func tick() {
        guard state == .playing, let head = snake.first else { return }

        if let pending = pendingDirection {
            direction = pending
            pendingDirection = nil
        }

        let newHead = GridPoint(x: head.x + direction.dx, y: head.y + direction.dy)

        // Challenge: the edges, the bricks, and your own tail are all deadly.
        let hitsWall = newHead.x < 0 || newHead.x >= Self.cols || newHead.y < 0 || newHead.y >= Self.rows
        let hitsSelf = snake.dropLast().contains(newHead)
        if hitsWall || hitsSelf || obstacles.contains(newHead) {
            gameOver()
            return
        }

        snake.insert(newHead, at: 0)

        if newHead == food {
            eatApple()
        } else if newHead == bonus {
            score += 5
            bonus = nil
        } else {
            snake.removeLast()
        }

        // The star doesn't wait around forever.
        if bonus != nil {
            bonusTicksRemaining -= 1
            if bonusTicksRemaining <= 0 {
                bonus = nil
            }
        }
    }

    private func eatApple() {
        score += 1
        applesEaten += 1
        spawnFood()

        // Challenge: every 3 apples the game gets faster and adds bricks.
        if applesEaten % 3 == 0 {
            speedLevel += 1
            tickInterval = max(0.12, tickInterval - 0.025)
            startTimer()
            addObstacles(2)
        }

        // Challenge: sometimes a golden star appears for a short time.
        if bonus == nil && Int.random(in: 0..<4) == 0 {
            if let spot = randomFreeCell(awayFromHead: 3) {
                bonus = spot
                bonusTicksRemaining = 25
            }
        }
    }

    private func gameOver() {
        state = .over
        timer?.invalidate()
        if score > highScore {
            highScore = score
            UserDefaults.standard.set(highScore, forKey: "snakeHighScore")
        }
    }

    // MARK: Spawning

    private func spawnFood() {
        if let spot = randomFreeCell(awayFromHead: 0) {
            food = spot
        }
    }

    private func addObstacles(_ count: Int) {
        for _ in 0..<count {
            // Keep new bricks away from the head so they never feel unfair.
            if let spot = randomFreeCell(awayFromHead: 4) {
                obstacles.insert(spot)
            }
        }
    }

    private func randomFreeCell(awayFromHead minDistance: Int) -> GridPoint? {
        let head = snake.first
        var free: [GridPoint] = []
        for x in 0..<Self.cols {
            for y in 0..<Self.rows {
                let p = GridPoint(x: x, y: y)
                guard !snake.contains(p),
                      !obstacles.contains(p),
                      p != food,
                      p != bonus
                else { continue }
                if let head, abs(p.x - head.x) + abs(p.y - head.y) < minDistance { continue }
                free.append(p)
            }
        }
        return free.randomElement()
    }
}

// MARK: - Views

struct SnakeGameView: View {
    @StateObject private var game = SnakeViewModel()

    var body: some View {
        ZStack {
            LinearGradient(colors: [Color(red: 0.05, green: 0.25, blue: 0.15), .black],
                           startPoint: .top,
                           endPoint: .bottom)
                .ignoresSafeArea()

            VStack(spacing: 12) {
                Text("🐍 Snake")
                    .font(.largeTitle.bold())
                    .foregroundStyle(.white)

                HStack(spacing: 16) {
                    ScorePill(label: "Score", value: "\(game.score)")
                    ScorePill(label: "Best", value: "\(game.highScore)")
                    ScorePill(label: "Speed", value: "\(game.speedLevel)")
                }

                BoardView(game: game)
                    .aspectRatio(CGFloat(SnakeViewModel.cols) / CGFloat(SnakeViewModel.rows),
                                 contentMode: .fit)
                    .padding(.horizontal)

                Text("Swipe on the board or use arrow keys to steer")
                    .font(.footnote)
                    .foregroundStyle(.white.opacity(0.6))
            }
            .padding()
            .background(KeyCatcher { key in handleKey(key) })

            if game.state == .ready {
                OverlayCard(
                    emoji: "🐍",
                    title: "Snake",
                    message: "Swipe to steer.\nEat 🍎 to grow bigger and bigger.\nGrab ⭐️ for +5 before it vanishes.\nAvoid 🧱, the walls, and your own tail!",
                    buttonTitle: "Start Game",
                    action: { game.start() }
                )
            } else if game.state == .over {
                OverlayCard(
                    emoji: "💀",
                    title: "Game Over",
                    message: "You scored \(game.score) points\nand your snake grew \(game.snake.count) segments long!",
                    buttonTitle: "Play Again",
                    action: { game.start() }
                )
            }
        }
    }

    private func handleKey(_ key: UIKeyboardHIDUsage) {
        switch key {
        case .keyboardUpArrow, .keyboardW:
            game.turn(.up)
        case .keyboardDownArrow, .keyboardS:
            game.turn(.down)
        case .keyboardLeftArrow, .keyboardA:
            game.turn(.left)
        case .keyboardRightArrow, .keyboardD:
            game.turn(.right)
        case .keyboardSpacebar, .keyboardReturnOrEnter:
            if game.state != .playing {
                game.start()
            }
        default:
            break
        }
    }
}

struct BoardView: View {
    @ObservedObject var game: SnakeViewModel

    var body: some View {
        GeometryReader { geo in
            let cell = min(geo.size.width / CGFloat(SnakeViewModel.cols),
                           geo.size.height / CGFloat(SnakeViewModel.rows))

            ZStack(alignment: .topLeading) {
                // Board background with a subtle checkerboard
                ForEach(0..<SnakeViewModel.cols, id: \.self) { x in
                    ForEach(0..<SnakeViewModel.rows, id: \.self) { y in
                        Rectangle()
                            .fill((x + y).isMultiple(of: 2)
                                  ? Color.white.opacity(0.05)
                                  : Color.white.opacity(0.02))
                            .frame(width: cell, height: cell)
                            .position(center(GridPoint(x: x, y: y), cell))
                    }
                }

                // Bricks
                ForEach(Array(game.obstacles), id: \.self) { brick in
                    Text("🧱")
                        .font(.system(size: cell * 0.75))
                        .position(center(brick, cell))
                }

                // Apple
                Text("🍎")
                    .font(.system(size: cell * 0.75))
                    .position(center(game.food, cell))

                // Golden star bonus
                if let bonus = game.bonus {
                    Text("⭐️")
                        .font(.system(size: cell * 0.8))
                        .position(center(bonus, cell))
                        .transition(.scale)
                }

                // Snake
                ForEach(Array(game.snake.enumerated()), id: \.offset) { index, segment in
                    RoundedRectangle(cornerRadius: cell * 0.3)
                        .fill(index == 0 ? Color.yellow : Color.green)
                        .frame(width: cell * 0.9, height: cell * 0.9)
                        .position(center(segment, cell))
                }
            }
            .frame(width: cell * CGFloat(SnakeViewModel.cols),
                   height: cell * CGFloat(SnakeViewModel.rows))
            .background(Color.black.opacity(0.35))
            .clipShape(RoundedRectangle(cornerRadius: 12))
            .overlay(
                RoundedRectangle(cornerRadius: 12)
                    .strokeBorder(.white.opacity(0.25), lineWidth: 2)
            )
            .contentShape(Rectangle())
            .gesture(
                DragGesture(minimumDistance: 15)
                    .onEnded { value in
                        let dx = value.translation.width
                        let dy = value.translation.height
                        if abs(dx) > abs(dy) {
                            game.turn(dx > 0 ? .right : .left)
                        } else {
                            game.turn(dy > 0 ? .down : .up)
                        }
                    }
            )
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }

    private func center(_ point: GridPoint, _ cell: CGFloat) -> CGPoint {
        CGPoint(x: (CGFloat(point.x) + 0.5) * cell,
                y: (CGFloat(point.y) + 0.5) * cell)
    }
}

// An invisible UIKit view that listens for physical key presses
// (Bluetooth / Smart / Magic keyboards) and reports them to the game.
// It grabs keyboard focus itself, so no tapping or setup is needed.
struct KeyCatcher: UIViewRepresentable {
    let onKey: (UIKeyboardHIDUsage) -> Void

    func makeUIView(context: Context) -> KeyCatcherView {
        let view = KeyCatcherView()
        view.onKey = onKey
        return view
    }

    func updateUIView(_ view: KeyCatcherView, context: Context) {
        // Re-claim keyboard focus whenever the game state changes,
        // in case something else took it (e.g. after Game Over).
        DispatchQueue.main.async {
            if view.window != nil && !view.isFirstResponder {
                view.becomeFirstResponder()
            }
        }
    }

    final class KeyCatcherView: UIView {
        var onKey: ((UIKeyboardHIDUsage) -> Void)?

        override var canBecomeFirstResponder: Bool { true }

        override func didMoveToWindow() {
            super.didMoveToWindow()
            DispatchQueue.main.async { [weak self] in
                self?.becomeFirstResponder()
            }
        }

        override func pressesBegan(_ presses: Set<UIPress>, with event: UIPressesEvent?) {
            var handled = false
            for press in presses {
                if let keyCode = press.key?.keyCode {
                    onKey?(keyCode)
                    handled = true
                }
            }
            if !handled {
                super.pressesBegan(presses, with: event)
            }
        }
    }
}

struct ScorePill: View {
    let label: String
    let value: String

    var body: some View {
        VStack(spacing: 2) {
            Text(value)
                .font(.title3.bold())
            Text(label)
                .font(.caption2)
                .opacity(0.7)
        }
        .foregroundStyle(.white)
        .padding(.horizontal, 18)
        .padding(.vertical, 6)
        .background(.white.opacity(0.15), in: RoundedRectangle(cornerRadius: 10))
    }
}

struct OverlayCard: View {
    let emoji: String
    let title: String
    let message: String
    let buttonTitle: String
    let action: () -> Void

    var body: some View {
        ZStack {
            Color.black.opacity(0.6).ignoresSafeArea()

            VStack(spacing: 14) {
                Text(emoji)
                    .font(.system(size: 56))
                Text(title)
                    .font(.largeTitle.bold())
                Text(message)
                    .multilineTextAlignment(.center)
                    .font(.body)

                Button(action: action) {
                    Text(buttonTitle)
                        .font(.headline)
                        .padding(.horizontal, 32)
                        .padding(.vertical, 12)
                        .background(.green, in: Capsule())
                        .foregroundStyle(.white)
                }
                .padding(.top, 6)

                Text("(or press Space)")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            .padding(30)
            .background(.white, in: RoundedRectangle(cornerRadius: 24))
            .padding(36)
        }
        .transition(.opacity)
    }
}
