import Foundation

// MARK: - Heroes

enum HeroClass: String, CaseIterable, Identifiable {
    case knight
    case wizard

    var id: String { rawValue }

    var name: String {
        switch self {
        case .knight: return "Knight"
        case .wizard: return "Wizard"
        }
    }

    var emoji: String {
        switch self {
        case .knight: return "🤺"
        case .wizard: return "🧙🏻‍♂️"
        }
    }

    var maxHP: Int {
        switch self {
        case .knight: return 500
        case .wizard: return 400
        }
    }

    var attack: Int {
        switch self {
        case .knight: return 20
        case .wizard: return 40
        }
    }

    var defense: Int {
        switch self {
        case .knight: return 10
        case .wizard: return 5
        }
    }

    // (name, emoji, description) for the two special abilities.
    var ability1: (name: String, emoji: String, info: String) {
        switch self {
        case .knight: return ("Heavy Slash", "💥", "30 damage + stuns the enemy for 3s")
        case .wizard: return ("Fire Blast", "🔥", "Sets the enemy on fire for 3s")
        }
    }

    var ability2: (name: String, emoji: String, info: String) {
        switch self {
        case .knight: return ("The Tank", "🛡️", "Block 75% of damage for 5s")
        case .wizard: return ("Paralysis", "⛓️", "Holds ALL enemies in place for 10s")
        }
    }
}

// MARK: - Enemies

enum EnemyKind: Equatable {
    case warrior
    case brute
    case lord

    var name: String {
        switch self {
        case .warrior: return "Skeleton Warrior"
        case .brute: return "Skeleton Brute"
        case .lord: return "Skeleton Lord"
        }
    }

    var emoji: String {
        switch self {
        case .warrior: return "💀"
        case .brute: return "☠️"
        case .lord: return "😈"
        }
    }

    var maxHP: Int {
        switch self {
        case .warrior: return 30
        case .brute: return 40
        case .lord: return 100
        }
    }

    var attack: Int {
        switch self {
        case .warrior: return 10
        case .brute: return 30
        case .lord: return 50
        }
    }

    // Seconds between attacks (real-time battles, like RoV / Pokémon Unite).
    var attackInterval: Double {
        switch self {
        case .warrior: return 2.5
        case .brute: return 3.0
        case .lord: return 3.5
        }
    }

    var coinsReward: Int {
        switch self {
        case .warrior: return 10
        case .brute: return 15
        case .lord: return 100
        }
    }

    var xpReward: Int {
        switch self {
        case .warrior: return 25
        case .brute: return 40
        case .lord: return 100
        }
    }

    // The weapon this enemy can drop (50% chance when defeated).
    var weaponDrop: Weapon? {
        switch self {
        case .warrior: return Weapon(name: "Bone Sword", emoji: "🗡️", bonus: 5)
        case .brute: return Weapon(name: "Brute Club", emoji: "🏏", bonus: 10)
        case .lord: return nil
        }
    }
}

// MARK: - Weapons & fusion

struct Weapon: Identifiable, Equatable {
    let id = UUID()
    var name: String
    var emoji: String
    var bonus: Int
}

// Fusing at the Blacksmith: bigger fused weapons get cooler names.
func fusedWeapon(from a: Weapon, and b: Weapon) -> Weapon {
    let bonus = a.bonus + b.bonus + 3
    switch bonus {
    case ..<15: return Weapon(name: "Steel Fang", emoji: "⚔️", bonus: bonus)
    case ..<25: return Weapon(name: "Shadow Cleaver", emoji: "🪓", bonus: bonus)
    case ..<40: return Weapon(name: "Storm Breaker", emoji: "⚡️", bonus: bonus)
    default: return Weapon(name: "Doombringer", emoji: "☄️", bonus: bonus)
    }
}

// MARK: - The map

enum Tile: Equatable {
    case grass
    case tree
    case village
    case blacksmith
    case enemy(EnemyKind)

    var isWalkable: Bool {
        if case .tree = self { return false }
        return true
    }
}

// The Forest of Millforge, 8x8.
//   V = village   B = blacksmith   T = tree
//   w = skeleton warrior   b = skeleton brute   L = Skeleton Lord (BOSS)
//   . = grass
let forestLayout: [String] = [
    "VB.Tw..T",
    "....b...",
    "T.w.T.w.",
    "..T....b",
    "w..bT...",
    ".T...wT.",
    ".bT.w...",
    "T..w..bL",
]

func buildForestMap() -> [[Tile]] {
    forestLayout.map { row in
        row.map { ch -> Tile in
            switch ch {
            case "V": return .village
            case "B": return .blacksmith
            case "T": return .tree
            case "w": return .enemy(.warrior)
            case "b": return .enemy(.brute)
            case "L": return .enemy(.lord)
            default: return .grass
            }
        }
    }
}
