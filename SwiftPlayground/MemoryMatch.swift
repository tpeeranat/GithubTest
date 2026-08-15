//
//  MemoryMatch.swift
//
//  A complete Memory Match card game built with SwiftUI.
//
//  HOW TO USE IN SWIFT PLAYGROUNDS (iPad or Mac):
//  1. Open the Swift Playgrounds app.
//  2. Tap "App" under "Get a Playground" to create a new App playground.
//  3. Open the file named "ContentView" in the new playground.
//  4. Select ALL the code in ContentView, delete it, and paste this
//     entire file in its place. Do NOT touch the "MyApp" file.
//  5. Press "Run" — the game appears in the live preview.
//
//  HOW TO PLAY:
//  - Tap two cards to flip them over.
//  - If the emojis match, the pair stays face up and you score points.
//  - Match every pair in as few moves as you can!
//

import SwiftUI

// MARK: - Root View
// This replaces the template's ContentView. The playground's own MyApp
// file provides the @main entry point and launches this view.

struct ContentView: View {
    var body: some View {
        GameView()
    }
}

// MARK: - Model

struct Card: Identifiable, Equatable {
    let id = UUID()
    let emoji: String
    var isFaceUp = false
    var isMatched = false
}

final class GameViewModel: ObservableObject {
    @Published private(set) var cards: [Card] = []
    @Published private(set) var moves = 0
    @Published private(set) var score = 0
    @Published private(set) var isGameOver = false

    private let emojiPool = ["🐶", "🐱", "🦊", "🐼", "🦁", "🐸", "🐵", "🦄",
                             "🐙", "🦋", "🐢", "🐳", "🦖", "🐝", "🦉", "🐠"]
    private var indexOfFaceUpCard: Int?
    private let pairCount = 15   // 15 pairs = 30 cards

    init() {
        newGame()
    }

    func newGame() {
        let chosen = emojiPool.shuffled().prefix(pairCount)
        cards = (chosen + chosen).shuffled().map { Card(emoji: $0) }
        moves = 0
        score = 0
        isGameOver = false
        indexOfFaceUpCard = nil
    }

    func choose(_ card: Card) {
        guard let chosenIndex = cards.firstIndex(where: { $0.id == card.id }),
              !cards[chosenIndex].isFaceUp,
              !cards[chosenIndex].isMatched
        else { return }

        if let potentialMatchIndex = indexOfFaceUpCard {
            // Second card of the pair
            cards[chosenIndex].isFaceUp = true
            moves += 1

            if cards[chosenIndex].emoji == cards[potentialMatchIndex].emoji {
                cards[chosenIndex].isMatched = true
                cards[potentialMatchIndex].isMatched = true
                score += 2
                checkForGameOver()
            } else {
                score = max(0, score - 1)
                // Flip both back down after a short delay
                let first = potentialMatchIndex
                let second = chosenIndex
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.9) { [weak self] in
                    guard let self else { return }
                    withAnimation(.easeInOut(duration: 0.3)) {
                        if !self.cards[first].isMatched { self.cards[first].isFaceUp = false }
                        if !self.cards[second].isMatched { self.cards[second].isFaceUp = false }
                    }
                }
            }
            indexOfFaceUpCard = nil
        } else {
            // First card of the pair — flip any unmatched cards back down
            for index in cards.indices where !cards[index].isMatched {
                cards[index].isFaceUp = false
            }
            cards[chosenIndex].isFaceUp = true
            indexOfFaceUpCard = chosenIndex
        }
    }

    private func checkForGameOver() {
        if cards.allSatisfy({ $0.isMatched }) {
            isGameOver = true
        }
    }
}

// MARK: - Views

struct GameView: View {
    @StateObject private var game = GameViewModel()

    private let columns = [GridItem(.adaptive(minimum: 55), spacing: 10)]

    var body: some View {
        ZStack {
            LinearGradient(colors: [.indigo, .purple],
                           startPoint: .topLeading,
                           endPoint: .bottomTrailing)
                .ignoresSafeArea()

            VStack(spacing: 16) {
                Text("Memory Match")
                    .font(.largeTitle.bold())
                    .foregroundStyle(.white)

                HStack(spacing: 24) {
                    StatBadge(label: "Moves", value: "\(game.moves)")
                    StatBadge(label: "Score", value: "\(game.score)")
                }

                ScrollView {
                    LazyVGrid(columns: columns, spacing: 10) {
                        ForEach(game.cards) { card in
                            CardView(card: card)
                                .aspectRatio(2/3, contentMode: .fit)
                                .onTapGesture {
                                    withAnimation(.easeInOut(duration: 0.3)) {
                                        game.choose(card)
                                    }
                                }
                        }
                    }
                    .padding(.horizontal)
                }

                Button {
                    withAnimation {
                        game.newGame()
                    }
                } label: {
                    Label("New Game", systemImage: "arrow.counterclockwise")
                        .font(.headline)
                        .padding(.horizontal, 24)
                        .padding(.vertical, 12)
                        .background(.white.opacity(0.25), in: Capsule())
                        .foregroundStyle(.white)
                }
            }
            .padding()

            if game.isGameOver {
                GameOverView(moves: game.moves, score: game.score) {
                    withAnimation {
                        game.newGame()
                    }
                }
            }
        }
    }
}

struct StatBadge: View {
    let label: String
    let value: String

    var body: some View {
        VStack(spacing: 2) {
            Text(value)
                .font(.title2.bold())
            Text(label)
                .font(.caption)
                .opacity(0.8)
        }
        .foregroundStyle(.white)
        .padding(.horizontal, 20)
        .padding(.vertical, 8)
        .background(.white.opacity(0.15), in: RoundedRectangle(cornerRadius: 12))
    }
}

struct CardView: View {
    let card: Card

    var body: some View {
        ZStack {
            let shape = RoundedRectangle(cornerRadius: 12)

            if card.isFaceUp || card.isMatched {
                shape.fill(.white)
                shape.strokeBorder(.orange, lineWidth: 3)
                Text(card.emoji)
                    .font(.system(size: 30))
            } else {
                shape.fill(
                    LinearGradient(colors: [.orange, .pink],
                                   startPoint: .top,
                                   endPoint: .bottom)
                )
                Text("❓")
                    .font(.system(size: 28))
                    .opacity(0.6)
            }
        }
        .opacity(card.isMatched ? 0.6 : 1)
        .rotation3DEffect(
            .degrees(card.isFaceUp || card.isMatched ? 0 : 180),
            axis: (x: 0, y: 1, z: 0)
        )
    }
}

struct GameOverView: View {
    let moves: Int
    let score: Int
    let onPlayAgain: () -> Void

    var body: some View {
        ZStack {
            Color.black.opacity(0.6).ignoresSafeArea()

            VStack(spacing: 16) {
                Text("🎉")
                    .font(.system(size: 60))
                Text("You Win!")
                    .font(.largeTitle.bold())
                Text("Finished in \(moves) moves with a score of \(score).")
                    .multilineTextAlignment(.center)

                Button(action: onPlayAgain) {
                    Text("Play Again")
                        .font(.headline)
                        .padding(.horizontal, 32)
                        .padding(.vertical, 12)
                        .background(.indigo, in: Capsule())
                        .foregroundStyle(.white)
                }
                .padding(.top, 8)
            }
            .padding(32)
            .background(.white, in: RoundedRectangle(cornerRadius: 24))
            .padding(40)
        }
        .transition(.opacity.combined(with: .scale))
    }
}
