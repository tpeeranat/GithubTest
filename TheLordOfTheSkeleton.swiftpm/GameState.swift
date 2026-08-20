import Foundation
import SwiftUI

@MainActor
final class GameState: ObservableObject {

    enum Screen: Equatable {
        case title
        case map
        case battle
        case victory
    }

    enum Place: Identifiable {
        case village
        case blacksmith
        case inventory
        var id: Int {
            switch self {
            case .village: return 0
            case .blacksmith: return 1
            case .inventory: return 2
            }
        }
    }

    @Published var screen: Screen = .title

    // Hero
    @Published var hero: HeroClass = .knight
    @Published var level = 1
    @Published var xp = 0
    @Published var hp = 500
    @Published var coins = 30
    @Published var healthPotions = 2
    @Published var strengthPotions = 1
    @Published var weapons: [Weapon] = []
    @Published var equippedWeaponID: UUID?

    // World
    @Published var map: [[Tile]] = buildForestMap()
    @Published var heroRow = 0
    @Published var heroCol = 0
    @Published var activePlace: Place?
    @Published var mapMessage = "Explore the forest. Defeat the Skeleton Lord 😈!"

    // Battle
    @Published var battle: BattleEngine?
    private var battleTile: (row: Int, col: Int)?

    // Leveling: each level needs 80 × level XP, and gives +5 DMG and +25 HP.
    var xpToNextLevel: Int { 80 * level }
    var maxHP: Int { hero.maxHP + (level - 1) * 25 }
    var equippedWeapon: Weapon? { weapons.first { $0.id == equippedWeaponID } }
    var attackPower: Int { hero.attack + (level - 1) * 5 + (equippedWeapon?.bonus ?? 0) }
    var defense: Int { hero.defense }

    // MARK: - Game flow

    func startGame(as heroClass: HeroClass) {
        hero = heroClass
        level = 1
        xp = 0
        hp = heroClass.maxHP
        coins = 30
        healthPotions = 2
        strengthPotions = 1
        weapons = []
        equippedWeaponID = nil
        map = buildForestMap()
        heroRow = 0
        heroCol = 0
        battle = nil
        battleTile = nil
        activePlace = nil
        mapMessage = "Explore the forest. Defeat the Skeleton Lord 😈!"
        screen = .map
    }

    func backToTitle() {
        screen = .title
    }

    // MARK: - Moving on the map

    func move(dRow: Int, dCol: Int) {
        guard screen == .map, activePlace == nil else { return }
        let r = heroRow + dRow
        let c = heroCol + dCol
        guard r >= 0, r < map.count, c >= 0, c < map[r].count else { return }
        let tile = map[r][c]
        guard tile.isWalkable else {
            mapMessage = "🌲 The trees are too thick to pass."
            return
        }

        heroRow = r
        heroCol = c

        switch tile {
        case .enemy(let kind):
            startBattle(with: kind, atRow: r, col: c)
        case .village:
            activePlace = .village
        case .blacksmith:
            activePlace = .blacksmith
        default:
            mapMessage = "You walk through the dark forest…"
        }
    }

    // MARK: - Battles

    private func startBattle(with kind: EnemyKind, atRow row: Int, col: Int) {
        battleTile = (row, col)
        battle = BattleEngine(
            heroClass: hero,
            heroHP: hp,
            heroMaxHP: maxHP,
            attack: attackPower,
            defense: defense,
            enemyKind: kind,
            healthPotions: healthPotions,
            strengthPotions: strengthPotions
        )
        screen = .battle
    }

    func finishBattleWon() {
        guard let engine = battle else { return }
        let wasBoss = engine.bossBattle

        // Bring the battle results back into the adventure.
        hp = engine.heroHP
        healthPotions = engine.healthPotions
        strengthPotions = engine.strengthPotions
        coins += engine.rewards.coins
        for weapon in engine.rewards.weapons {
            weapons.append(weapon)
            // Auto-equip if it's better than what we hold.
            if weapon.bonus > (equippedWeapon?.bonus ?? 0) {
                equippedWeaponID = weapon.id
            }
        }
        // Clear the defeated enemy from the map.
        if let tile = battleTile {
            map[tile.row][tile.col] = .grass
        }
        battle = nil
        battleTile = nil

        mapMessage = "🏆 Victory! +\(engine.rewards.coins) coins, +\(engine.rewards.xp) XP"
        gainXP(engine.rewards.xp) // may replace the message with a LEVEL UP one

        screen = wasBoss ? .victory : .map
    }

    private func gainXP(_ amount: Int) {
        xp += amount
        while xp >= xpToNextLevel {
            xp -= xpToNextLevel
            level += 1
            hp = maxHP // level up = full heal!
            mapMessage = "⬆️ LEVEL UP! Now level \(level): +5 DMG, +25 HP!"
        }
    }

    // MARK: - Village (safe zone)

    func restAtVillage() {
        hp = maxHP
        mapMessage = "🏘️ You rest at Millforge. Fully healed!"
    }

    func buyHealthPotion() {
        guard coins >= 10 else { return }
        coins -= 10
        healthPotions += 1
    }

    func buyStrengthPotion() {
        guard coins >= 15 else { return }
        coins -= 15
        strengthPotions += 1
    }

    // MARK: - Blacksmith

    let fuseCost = 20

    func fuse(_ first: Weapon, _ second: Weapon) {
        guard coins >= fuseCost, first.id != second.id else { return }
        coins -= fuseCost
        let result = fusedWeapon(from: first, and: second)
        weapons.removeAll { $0.id == first.id || $0.id == second.id }
        weapons.append(result)
        equippedWeaponID = weapons.max(by: { $0.bonus < $1.bonus })?.id
        mapMessage = "⚒️ Forged: \(result.emoji) \(result.name) +\(result.bonus)!"
    }

    func equip(_ weapon: Weapon) {
        equippedWeaponID = weapon.id
    }
}
