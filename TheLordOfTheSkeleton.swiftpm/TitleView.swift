import SwiftUI

struct TitleView: View {
    @EnvironmentObject var game: GameState
    @State private var chosenHero: HeroClass = .knight

    var body: some View {
        ScrollView {
            VStack(spacing: 24) {
                Spacer().frame(height: 20)

                Text("💀")
                    .font(.system(size: 90))
                    .shadow(color: Theme.purpleGlow, radius: 25)

                VStack(spacing: 6) {
                    Text("THE LORD OF")
                        .font(.system(size: 26, weight: .black, design: .serif))
                        .foregroundColor(.white.opacity(0.85))
                    Text("THE SKELETON")
                        .font(.system(size: 42, weight: .black, design: .serif))
                        .foregroundColor(Theme.purpleGlow)
                        .shadow(color: Theme.purpleGlow.opacity(0.8), radius: 12)
                }

                Text("Explore the forest • Collect weapons • Defeat the Skeleton Lord")
                    .font(.system(.subheadline, design: .rounded))
                    .foregroundColor(.white.opacity(0.6))
                    .multilineTextAlignment(.center)
                    .padding(.horizontal)

                Text("CHOOSE YOUR HERO")
                    .font(.system(.headline, design: .rounded).weight(.heavy))
                    .foregroundColor(Theme.gold)
                    .padding(.top, 8)

                HStack(spacing: 16) {
                    ForEach(HeroClass.allCases) { heroClass in
                        HeroCard(heroClass: heroClass, isSelected: chosenHero == heroClass)
                            .onTapGesture { chosenHero = heroClass }
                    }
                }
                .padding(.horizontal)

                Button {
                    game.startGame(as: chosenHero)
                } label: {
                    Text("⚔️  START ADVENTURE  ⚔️")
                        .font(.system(.title2, design: .rounded).weight(.black))
                        .foregroundColor(.white)
                        .padding(.vertical, 16)
                        .padding(.horizontal, 32)
                        .background(
                            LinearGradient(colors: [Theme.purpleGlow, .purple],
                                           startPoint: .top, endPoint: .bottom)
                        )
                        .clipShape(Capsule())
                        .shadow(color: Theme.purpleGlow.opacity(0.7), radius: 14)
                }
                .padding(.bottom, 30)
            }
            .frame(maxWidth: 700)
            .frame(maxWidth: .infinity)
        }
    }
}

struct HeroCard: View {
    let heroClass: HeroClass
    let isSelected: Bool

    var body: some View {
        VStack(spacing: 8) {
            Text(heroClass.emoji)
                .font(.system(size: 56))
            Text(heroClass.name)
                .font(.system(.title3, design: .rounded).weight(.heavy))
                .foregroundColor(.white)

            VStack(alignment: .leading, spacing: 3) {
                statRow("❤️ HP", "\(heroClass.maxHP)")
                statRow("⚔️ Attack", "\(heroClass.attack)")
                statRow("🛡 Defense", "\(heroClass.defense)")
            }
            .font(.system(.footnote, design: .rounded))

            Divider().background(Color.white.opacity(0.2))

            VStack(alignment: .leading, spacing: 4) {
                abilityRow(heroClass.ability1)
                abilityRow(heroClass.ability2)
            }
        }
        .padding(14)
        .frame(maxWidth: 240)
        .background(isSelected ? Theme.purpleGlow.opacity(0.25) : Theme.panel)
        .clipShape(RoundedRectangle(cornerRadius: 18))
        .overlay(
            RoundedRectangle(cornerRadius: 18)
                .stroke(isSelected ? Theme.gold : Theme.purpleGlow.opacity(0.3),
                        lineWidth: isSelected ? 3 : 1)
        )
        .scaleEffect(isSelected ? 1.04 : 1.0)
        .animation(.spring(response: 0.3), value: isSelected)
    }

    private func statRow(_ label: String, _ value: String) -> some View {
        HStack {
            Text(label).foregroundColor(.white.opacity(0.7))
            Spacer()
            Text(value).bold().foregroundColor(.white)
        }
    }

    private func abilityRow(_ ability: (name: String, emoji: String, info: String)) -> some View {
        VStack(alignment: .leading, spacing: 1) {
            Text("\(ability.emoji) \(ability.name)")
                .font(.system(.footnote, design: .rounded).weight(.bold))
                .foregroundColor(Theme.gold)
            Text(ability.info)
                .font(.system(.caption2, design: .rounded))
                .foregroundColor(.white.opacity(0.6))
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}
