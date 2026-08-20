import SwiftUI

struct VictoryView: View {
    @EnvironmentObject var game: GameState
    @State private var glow = false

    var body: some View {
        VStack(spacing: 24) {
            Spacer()

            Text("👑")
                .font(.system(size: 100))
                .shadow(color: Theme.gold.opacity(glow ? 1 : 0.3), radius: glow ? 40 : 10)
                .scaleEffect(glow ? 1.1 : 1.0)
                .animation(.easeInOut(duration: 1.2).repeatForever(autoreverses: true),
                           value: glow)

            Text("YOU WIN")
                .font(.system(size: 56, weight: .black, design: .serif))
                .foregroundColor(Theme.gold)
                .shadow(color: Theme.gold.opacity(0.7), radius: 16)

            Text("The Skeleton Lord has fallen!\nThe Forest of Millforge is safe once more.")
                .font(.system(.title3, design: .rounded).weight(.semibold))
                .foregroundColor(.white.opacity(0.85))
                .multilineTextAlignment(.center)

            VStack(spacing: 6) {
                Text("\(game.hero.emoji) \(game.hero.name) — Level \(game.level)")
                Text("🪙 \(game.coins) coins collected")
                if let weapon = game.equippedWeapon {
                    Text("Legendary weapon: \(weapon.emoji) \(weapon.name) +\(weapon.bonus)")
                }
            }
            .font(.system(.body, design: .rounded).weight(.bold))
            .foregroundColor(.white)
            .panel()

            Button {
                game.backToTitle()
            } label: {
                Text("🔄  START THE GAME AGAIN")
                    .font(.system(.title2, design: .rounded).weight(.black))
                    .foregroundColor(.black)
                    .padding(.vertical, 16)
                    .padding(.horizontal, 36)
                    .background(Theme.gold)
                    .clipShape(Capsule())
                    .shadow(color: Theme.gold.opacity(0.6), radius: 14)
            }

            Spacer()
        }
        .padding()
        .onAppear { glow = true }
    }
}
