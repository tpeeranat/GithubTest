import SwiftUI

struct MapView: View {
    @EnvironmentObject var game: GameState

    var body: some View {
        VStack(spacing: 12) {
            HeroHUD()

            Text(game.mapMessage)
                .font(.system(.subheadline, design: .rounded).weight(.semibold))
                .foregroundColor(Theme.gold)
                .lineLimit(2)
                .multilineTextAlignment(.center)
                .frame(minHeight: 36)
                .padding(.horizontal)

            ForestGrid()

            HStack(alignment: .center, spacing: 24) {
                DPad()

                VStack(spacing: 10) {
                    Button {
                        game.activePlace = .inventory
                    } label: {
                        Label("Inventory", systemImage: "bag.fill")
                            .font(.system(.body, design: .rounded).weight(.bold))
                            .padding(.vertical, 10)
                            .padding(.horizontal, 16)
                            .background(Theme.panel)
                            .clipShape(Capsule())
                    }
                    .tint(Theme.purpleGlow)

                    legend
                }
            }
            .padding(.bottom, 8)
        }
        .padding(.top, 8)
        .sheet(item: $game.activePlace) { place in
            switch place {
            case .village: VillageView()
            case .blacksmith: BlacksmithView()
            case .inventory: InventoryView()
            }
        }
    }

    private var legend: some View {
        VStack(alignment: .leading, spacing: 3) {
            Text("🏘️ Village (heal)   ⚒️ Blacksmith")
            Text("💀 Warrior   ☠️ Brute   😈 BOSS")
        }
        .font(.system(.caption2, design: .rounded))
        .foregroundColor(.white.opacity(0.55))
    }
}

// MARK: - HUD

struct HeroHUD: View {
    @EnvironmentObject var game: GameState

    var body: some View {
        VStack(spacing: 8) {
            HStack(spacing: 12) {
                Text(game.hero.emoji).font(.system(size: 38))

                VStack(alignment: .leading, spacing: 4) {
                    HStack {
                        Text("\(game.hero.name)  •  Lv.\(game.level)")
                            .font(.system(.headline, design: .rounded).weight(.heavy))
                            .foregroundColor(.white)
                        Spacer()
                        Text("🪙 \(game.coins)")
                            .font(.system(.headline, design: .rounded).weight(.bold))
                            .foregroundColor(Theme.gold)
                    }
                    HPBar(current: game.hp, max: game.maxHP)
                }
            }

            HStack {
                Text("⚔️ \(game.attackPower)")
                Text("🛡 \(game.defense)")
                if let weapon = game.equippedWeapon {
                    Text("\(weapon.emoji) \(weapon.name) +\(weapon.bonus)")
                        .foregroundColor(Theme.gold)
                } else {
                    Text("No weapon — defeat skeletons to find one!")
                        .foregroundColor(.white.opacity(0.5))
                }
                Spacer()
                Text("XP \(game.xp)/\(game.xpToNextLevel)")
                    .foregroundColor(Theme.purpleGlow)
            }
            .font(.system(.footnote, design: .rounded).weight(.semibold))
            .foregroundColor(.white.opacity(0.85))
        }
        .panel()
        .padding(.horizontal)
        .frame(maxWidth: 640)
    }
}

// MARK: - The forest grid

struct ForestGrid: View {
    @EnvironmentObject var game: GameState

    var body: some View {
        GeometryReader { geo in
            let rows = game.map.count
            let cols = game.map.first?.count ?? 1
            let cell = min(geo.size.width / CGFloat(cols),
                           geo.size.height / CGFloat(rows))

            VStack(spacing: 2) {
                ForEach(0..<rows, id: \.self) { r in
                    HStack(spacing: 2) {
                        ForEach(0..<cols, id: \.self) { c in
                            TileView(
                                tile: game.map[r][c],
                                hasHero: game.heroRow == r && game.heroCol == c,
                                heroEmoji: game.hero.emoji,
                                size: cell - 2
                            )
                        }
                    }
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .aspectRatio(1, contentMode: .fit)
        .frame(maxWidth: 420, maxHeight: 420)
        .padding(.horizontal)
    }
}

struct TileView: View {
    let tile: Tile
    let hasHero: Bool
    let heroEmoji: String
    let size: CGFloat

    var emoji: String {
        if hasHero { return heroEmoji }
        switch tile {
        case .grass: return ""
        case .tree: return "🌲"
        case .village: return "🏘️"
        case .blacksmith: return "⚒️"
        case .enemy(let kind): return kind.emoji
        }
    }

    var fill: Color {
        if hasHero { return Theme.purpleGlow.opacity(0.45) }
        switch tile {
        case .tree: return Color.black.opacity(0.45)
        case .village, .blacksmith: return Theme.gold.opacity(0.15)
        case .enemy: return Theme.hpRed.opacity(0.18)
        case .grass: return Color.white.opacity(0.05)
        }
    }

    var body: some View {
        RoundedRectangle(cornerRadius: size * 0.2)
            .fill(fill)
            .overlay(
                Text(emoji)
                    .font(.system(size: size * 0.62))
                    .minimumScaleFactor(0.5)
            )
            .overlay(
                RoundedRectangle(cornerRadius: size * 0.2)
                    .stroke(hasHero ? Theme.gold : Color.white.opacity(0.06),
                            lineWidth: hasHero ? 2 : 1)
            )
            .frame(width: size, height: size)
    }
}

// MARK: - D-pad

struct DPad: View {
    @EnvironmentObject var game: GameState

    var body: some View {
        VStack(spacing: 6) {
            arrow("arrowtriangle.up.fill") { game.move(dRow: -1, dCol: 0) }
            HStack(spacing: 6) {
                arrow("arrowtriangle.left.fill") { game.move(dRow: 0, dCol: -1) }
                Circle().fill(Theme.panel).frame(width: 52, height: 52)
                arrow("arrowtriangle.right.fill") { game.move(dRow: 0, dCol: 1) }
            }
            arrow("arrowtriangle.down.fill") { game.move(dRow: 1, dCol: 0) }
        }
    }

    private func arrow(_ symbol: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(.system(size: 24, weight: .black))
                .foregroundColor(.white)
                .frame(width: 52, height: 52)
                .background(Theme.purpleGlow.opacity(0.35))
                .clipShape(RoundedRectangle(cornerRadius: 12))
        }
    }
}

// MARK: - The Millforge Village (safe zone)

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
                Text("A safe zone. No skeleton dares enter.")
                    .font(.system(.subheadline, design: .rounded))
                    .foregroundColor(.white.opacity(0.6))

                Text("🪙 \(game.coins) coins")
                    .font(.system(.title3, design: .rounded).weight(.bold))
                    .foregroundColor(Theme.gold)

                VStack(spacing: 12) {
                    shopButton("😴  Rest at the inn (FREE — full heal)") {
                        game.restAtVillage()
                    }
                    shopButton("🧪  Buy Health Potion (+50 HP) — 10 🪙",
                               disabled: game.coins < 10) {
                        game.buyHealthPotion()
                    }
                    shopButton("💪  Buy Strength Potion (+15 ATK) — 15 🪙",
                               disabled: game.coins < 15) {
                        game.buyStrengthPotion()
                    }
                }
                .padding(.horizontal)

                Text("You have: 🧪 ×\(game.healthPotions)   💪 ×\(game.strengthPotions)")
                    .font(.system(.footnote, design: .rounded))
                    .foregroundColor(.white.opacity(0.7))

                Button("Back to the forest ➡️") { dismiss() }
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
                .frame(maxWidth: 420)
                .padding(.vertical, 12)
                .background(disabled ? Color.gray.opacity(0.2) : Theme.purpleGlow.opacity(0.3))
                .clipShape(RoundedRectangle(cornerRadius: 12))
        }
        .disabled(disabled)
    }
}

// MARK: - The Blacksmith (fuse weapons)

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

                Button("Back to the forest ➡️") { dismiss() }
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
