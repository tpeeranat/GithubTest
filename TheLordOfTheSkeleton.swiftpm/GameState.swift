import Foundation
import SwiftUI

@MainActor
final class GameState: ObservableObject {

    enum Screen: Equatable {
        case title
        case arena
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
    @Published var activePlace: Place?

    // Hero
    @Published var hero: HeroClass = .knight
    @Published var level = 1
    @Published var xp = 0
    @Published var coins = 30
    @Published var healthPotions = 2
    @Published var strengthPotions = 1
    @Published var weapons: [Weapon] = []
    @Published var equippedWeaponID: UUID?

    // The live world (created fresh each run)
    @Published var world: WorldEngine?

    // Leveling: each level needs 80 × level XP, and gives +5 DMG and +25 HP.
    var xpToNextLevel: Int { 80 * level }
    var maxHP: Int { hero.maxHP + (level - 1) * 25 }
    var equippedWeapon: Weapon? { weapons.first { $0.id == equippedWeaponID } }
    var attackPower: Int { hero.attack + (level - 1) * 5 + (equippedWeapon?.bonus ?? 0) }

    // MARK: - Game flow

    func startGame(as heroClass: HeroClass) {
        hero = heroClass
        level = 1
        xp = 0
        coins = 30
        healthPotions = 2
        strengthPotions = 1
        weapons = []
        equippedWeaponID = nil
        activePlace = nil
        world = WorldEngine(game: self)
        screen = .arena
    }

    func backToTitle() {
        world = nil
        screen = .title
    }

    // Returns true if the hero leveled up (the world engine full-heals on it).
    @discardableResult
    func gainXP(_ amount: Int) -> Bool {
        xp += amount
        var leveledUp = false
        while xp >= xpToNextLevel {
            xp -= xpToNextLevel
            level += 1
            leveledUp = true
        }
        return leveledUp
    }

    // MARK: - Weapons

    func collect(_ weapon: Weapon) {
        weapons.append(weapon)
        // Auto-equip if it's better than what we hold.
        if weapon.bonus > (equippedWeapon?.bonus ?? 0) {
            equippedWeaponID = weapon.id
        }
    }

    func equip(_ weapon: Weapon) {
        equippedWeaponID = weapon.id
    }

    // MARK: - Village shop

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
        world?.log = "⚒️ Forged: \(result.emoji) \(result.name) +\(result.bonus)!"
    }
}
