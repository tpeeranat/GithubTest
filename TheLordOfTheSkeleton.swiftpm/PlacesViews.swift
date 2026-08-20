import SwiftUI

// MARK: - The Millforge Village shop (the zone itself heals you)

struct VillageView: View {
    @EnvironmentObject var game: GameState
    @Environment(\.dismiss) var dismiss

    var body: some View {
        ZStack {
            Theme.background
            VStack(spacing: 20) {
                Text("🏘️").font(.system(size: 70))
                Text("The Millforge Village")
                    .font(.system(.title, design: .serif).weight(.black))
                    .foregroundColor(.white)
                Text("A safe zone — skeletons can't enter,\nand you heal while you stand inside!")
                    .font(.system(.subheadline, design: .rounded))
                    .foregroundColor(.white.opacity(0.6))
                    .multilineTextAlignment(.center)

                Text("🪙 \(game.coins) coins")
                    .font(.system(.title3, design: .rounded).weight(.bold))
                    .foregroundColor(Theme.gold)

                VStack(spacing: 12) {
                    shopButton("🧪  Buy Health Potion (+50 HP) — 10 🪙",
                               disabled: game.coins < 10) {
                        game.buyHealthPotion()
                    }
                    shopButton("💪  Buy Strength Potion (+15 ATK, 30s) — 15 🪙",
                               disabled: game.coins < 15) {
                        game.buyStrengthPotion()
                    }
                }
                .padding(.horizontal)

                Text("You have: 🧪 ×\(game.healthPotions)   💪 ×\(game.strengthPotions)")
                    .font(.system(.footnote, design: .rounded))
                    .foregroundColor(.white.opacity(0.7))

                Button("Back to the hunt ➡️") { dismiss() }
                    .font(.system(.headline, design: .rounded).weight(.bold))
                    .tint(Theme.purpleGlow)
                    .padding(.top, 8)
            }
            .padding()
        }
    }

    private func shopButton(_ title: String, disabled: Bool = false,
                            action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.system(.body, design: .rounded).weight(.semibold))
                .foregroundColor(.white)
                .frame(maxWidth: 440)
                .padding(.vertical, 12)
                .background(disabled ? Color.gray.opacity(0.2) : Theme.purpleGlow.opacity(0.3))
                .clipShape(RoundedRectangle(cornerRadius: 12))
        }
        .disabled(disabled)
    }
}

// MARK: - The Blacksmith (fuse two weapons into one)

struct BlacksmithView: View {
    @EnvironmentObject var game: GameState
    @Environment(\.dismiss) var dismiss
    @State private var selected: [UUID] = []

    var selectedWeapons: [Weapon] {
        game.weapons.filter { selected.contains($0.id) }
    }

    var body: some View {
        ZStack {
            Theme.background
            VStack(spacing: 16) {
                Text("⚒️").font(.system(size: 70))
                Text("The Blacksmith")
                    .font(.system(.title, design: .serif).weight(.black))
                    .foregroundColor(.white)
                Text("Pick TWO weapons to fuse into one stronger weapon.\nCost: \(game.fuseCost) 🪙   •   You have \(game.coins) 🪙")
                    .font(.system(.subheadline, design: .rounded))
                    .foregroundColor(.white.opacity(0.7))
                    .multilineTextAlignment(.center)

                if game.weapons.count < 2 {
                    Text("You need at least 2 weapons.\nDefeat skeletons — 50% chance they drop one!")
                        .font(.system(.body, design: .rounded))
                        .foregroundColor(Theme.gold)
                        .multilineTextAlignment(.center)
                        .panel()
                } else {
                    ScrollView {
                        VStack(spacing: 8) {
                            ForEach(game.weapons) { weapon in
                                WeaponRow(weapon: weapon,
                                          isEquipped: weapon.id == game.equippedWeaponID,
                                          isSelected: selected.contains(weapon.id))
                                    .onTapGesture { toggle(weapon) }
                            }
                        }
                        .padding(.horizontal)
                    }
                    .frame(maxHeight: 260)

                    Button {
                        if selectedWeapons.count == 2 {
                            game.fuse(selectedWeapons[0], selectedWeapons[1])
                            selected = []
                        }
                    } label: {
                        Text("🔥  FUSE!  (\(selected.count)/2 picked)")
                            .font(.system(.headline, design: .rounded).weight(.black))
                            .foregroundColor(.white)
                            .padding(.vertical, 12)
                            .padding(.horizontal, 28)
                            .background(canFuse ? Theme.gold.opacity(0.5) : Color.gray.opacity(0.25))
                            .clipShape(Capsule())
                    }
                    .disabled(!canFuse)
                }

                Button("Back to the hunt ➡️") { dismiss() }
                    .font(.system(.headline, design: .rounded).weight(.bold))
                    .tint(Theme.purpleGlow)
            }
            .padding()
        }
    }

    private var canFuse: Bool {
        selected.count == 2 && game.coins >= game.fuseCost
    }

    private func toggle(_ weapon: Weapon) {
        if let i = selected.firstIndex(of: weapon.id) {
            selected.remove(at: i)
        } else if selected.count < 2 {
            selected.append(weapon.id)
        }
    }
}

struct WeaponRow: View {
    let weapon: Weapon
    let isEquipped: Bool
    var isSelected: Bool = false

    var body: some View {
        HStack {
            Text(weapon.emoji).font(.title2)
            Text("\(weapon.name)  +\(weapon.bonus) ATK")
                .font(.system(.body, design: .rounded).weight(.semibold))
                .foregroundColor(.white)
            Spacer()
            if isEquipped {
                Text("EQUIPPED")
                    .font(.system(.caption, design: .rounded).weight(.black))
                    .foregroundColor(Theme.gold)
            }
            if isSelected {
                Image(systemName: "checkmark.circle.fill")
                    .foregroundColor(Theme.gold)
            }
        }
        .padding(10)
        .background(isSelected ? Theme.purpleGlow.opacity(0.3) : Theme.panel)
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }
}

// MARK: - Inventory

struct InventoryView: View {
    @EnvironmentObject var game: GameState
    @Environment(\.dismiss) var dismiss

    var body: some View {
        ZStack {
            Theme.background
            VStack(spacing: 16) {
                Text("🎒 Inventory")
                    .font(.system(.title, design: .serif).weight(.black))
                    .foregroundColor(.white)

                HStack(spacing: 20) {
                    Text("🪙 \(game.coins)")
                    Text("🧪 ×\(game.healthPotions)")
                    Text("💪 ×\(game.strengthPotions)")
                }
                .font(.system(.title3, design: .rounded).weight(.bold))
                .foregroundColor(Theme.gold)

                Text("WEAPONS — tap to equip")
                    .font(.system(.footnote, design: .rounded).weight(.heavy))
                    .foregroundColor(.white.opacity(0.6))

                if game.weapons.isEmpty {
                    Text("No weapons yet.\nDefeat skeletons — 50% chance they drop their weapon!")
                        .font(.system(.body, design: .rounded))
                        .foregroundColor(.white.opacity(0.7))
                        .multilineTextAlignment(.center)
                        .panel()
                } else {
                    ScrollView {
                        VStack(spacing: 8) {
                            ForEach(game.weapons) { weapon in
                                WeaponRow(weapon: weapon,
                                          isEquipped: weapon.id == game.equippedWeaponID)
                                    .onTapGesture { game.equip(weapon) }
                            }
                        }
                        .padding(.horizontal)
                    }
                    .frame(maxHeight: 300)
                }

                Button("Close ✖️") { dismiss() }
                    .font(.system(.headline, design: .rounded).weight(.bold))
                    .tint(Theme.purpleGlow)
            }
            .padding()
        }
    }
}
