import Foundation
import SwiftUI

// Real-time battle engine (RoV / Pokémon Unite style):
// enemies attack on timers, your abilities have cooldowns,
// and stuns / burns / paralysis last real seconds.
@MainActor
final class BattleEngine: ObservableObject {

    struct BattleEnemy: Identifiable {
        let id = UUID()
        let kind: EnemyKind
        var hp: Int
        var nextAttackAt: Double
        var stunnedUntil: Double = 0
        var burningUntil: Double = 0
        var lastBurnTick: Double = 0
    }

    struct Rewards {
        var coins = 0
        var xp = 0
        var weapons: [Weapon] = []
    }

    enum Outcome: Equatable {
        case won
        case lost
    }

    // Hero snapshot for this battle
    let heroClass: HeroClass
    let heroMaxHP: Int
    let baseAttack: Int      // hero attack + level bonus + weapon bonus
    let heroDefense: Int
    let bossBattle: Bool

    @Published var heroHP: Int
    @Published var enemies: [BattleEnemy] = []
    @Published var targetID: UUID?
    @Published var time: Double = 0
    @Published var outcome: Outcome?
    @Published var log: [String] = []
    @Published var rewards = Rewards()

    // Cooldowns: the game-time when each action is ready again.
    @Published var basicReadyAt: Double = 0
    @Published var ability1ReadyAt: Double = 0
    @Published var ability2ReadyAt: Double = 0
    @Published var defendReadyAt: Double = 0

    // Status effects on the hero.
    @Published var defendUntil: Double = 0       // 50% damage reduction
    @Published var tankUntil: Double = 0         // Knight: 75% damage reduction
    @Published var paralysisUntil: Double = 0    // Wizard: enemies frozen
    @Published var strengthActive = false        // +15 attack for this battle

    // Potions (copied in at battle start; synced back by GameState).
    @Published var healthPotions: Int
    @Published var strengthPotions: Int
    private let startingHealthPotions: Int
    private let startingStrengthPotions: Int

    private let originalKind: EnemyKind
    private var hasSummoned = false
    private var defeatedKinds: [EnemyKind] = []

    // Cooldown lengths (seconds)
    static let basicCooldown = 1.0
    static let ability1Cooldown = 6.0
    static let ability2Cooldown: [HeroClass: Double] = [.knight: 15, .wizard: 20]
    static let defendCooldown = 8.0

    init(heroClass: HeroClass, heroHP: Int, heroMaxHP: Int, attack: Int, defense: Int,
         enemyKind: EnemyKind, healthPotions: Int, strengthPotions: Int) {
        self.heroClass = heroClass
        self.heroMaxHP = heroMaxHP
        self.heroHP = heroHP
        self.baseAttack = attack
        self.heroDefense = defense
        self.bossBattle = enemyKind == .lord
        self.originalKind = enemyKind
        self.healthPotions = healthPotions
        self.strengthPotions = strengthPotions
        self.startingHealthPotions = healthPotions
        self.startingStrengthPotions = strengthPotions
        spawn(kind: enemyKind, firstAttackDelay: 2.0)
        targetID = enemies.first?.id
        addLog("⚔️ A \(enemyKind.name) \(enemyKind.emoji) attacks!")
    }

    var currentAttack: Int { baseAttack + (strengthActive ? 15 : 0) }

    private func spawn(kind: EnemyKind, firstAttackDelay: Double) {
        enemies.append(
            BattleEnemy(kind: kind, hp: kind.maxHP, nextAttackAt: time + firstAttackDelay)
        )
    }

    private func addLog(_ text: String) {
        log.append(text)
        if log.count > 4 { log.removeFirst(log.count - 4) }
    }

    func isStunned(_ enemy: BattleEnemy) -> Bool {
        time < enemy.stunnedUntil || time < paralysisUntil
    }

    func isBurning(_ enemy: BattleEnemy) -> Bool {
        time < enemy.burningUntil
    }

    // MARK: - Game loop (called 10x per second by the battle view)

    func tick() {
        guard outcome == nil else { return }
        time += 0.1

        for i in enemies.indices {
            guard enemies[i].hp > 0 else { continue }

            // Burn damage: 5 HP every half second while on fire.
            if time < enemies[i].burningUntil, time - enemies[i].lastBurnTick >= 0.5 {
                enemies[i].hp -= 5
                enemies[i].lastBurnTick = time
            }

            // Enemy attacks (unless stunned or paralyzed).
            if time >= enemies[i].nextAttackAt, !isStunned(enemies[i]) {
                let raw = max(1, enemies[i].kind.attack - heroDefense)
                var dmg = Double(raw)
                if time < tankUntil { dmg *= 0.25 }
                if time < defendUntil { dmg *= 0.5 }
                let final = max(1, Int(dmg.rounded()))
                heroHP -= final
                addLog("\(enemies[i].kind.emoji) \(enemies[i].kind.name) hits you for \(final)!")
                enemies[i].nextAttackAt = time + enemies[i].kind.attackInterval
            }
        }

        removeDefeatedEnemies()
        checkBossSummon()

        if heroHP <= 0 {
            heroHP = 0
            outcome = .lost
        } else if enemies.isEmpty {
            collectRewards()
            outcome = .won
        }
    }

    private func removeDefeatedEnemies() {
        for enemy in enemies where enemy.hp <= 0 {
            defeatedKinds.append(enemy.kind)
            addLog("💥 \(enemy.kind.name) is destroyed!")
        }
        enemies.removeAll { $0.hp <= 0 }
        if let target = targetID, !enemies.contains(where: { $0.id == target }) {
            targetID = enemies.first?.id
        }
    }

    // BOSS special move: Summoning — 2 Skeleton Warriors at half HP.
    private func checkBossSummon() {
        guard !hasSummoned,
              let lord = enemies.first(where: { $0.kind == .lord }),
              lord.hp <= EnemyKind.lord.maxHP / 2
        else { return }
        hasSummoned = true
        spawn(kind: .warrior, firstAttackDelay: 1.5)
        spawn(kind: .warrior, firstAttackDelay: 2.5)
        addLog("😈 SUMMONING! The Lord raises 2 Skeleton Warriors!")
    }

    private func collectRewards() {
        for kind in defeatedKinds {
            rewards.coins += kind.coinsReward
            rewards.xp += kind.xpReward
            // 50% chance to take the enemy's weapon!
            if let drop = kind.weaponDrop, Bool.random() {
                rewards.weapons.append(drop)
            }
        }
    }

    // MARK: - Player actions

    private var targetIndex: Int? {
        enemies.firstIndex { $0.id == targetID }
    }

    private func hitTarget(damage: Int, stun: Double = 0, burn: Double = 0) {
        guard let i = targetIndex else { return }
        enemies[i].hp -= damage
        if stun > 0 {
            enemies[i].stunnedUntil = max(enemies[i].stunnedUntil, time + stun)
        }
        if burn > 0 {
            enemies[i].burningUntil = max(enemies[i].burningUntil, time + burn)
            enemies[i].lastBurnTick = time
        }
        removeDefeatedEnemies()
    }

    func basicAttack() {
        guard outcome == nil, time >= basicReadyAt, targetIndex != nil else { return }
        basicReadyAt = time + Self.basicCooldown
        let dmg = currentAttack
        addLog("⚔️ You strike for \(dmg)!")
        hitTarget(damage: dmg)
    }

    func useAbility1() {
        guard outcome == nil, time >= ability1ReadyAt, targetIndex != nil else { return }
        ability1ReadyAt = time + Self.ability1Cooldown
        switch heroClass {
        case .knight:
            addLog("💥 HEAVY SLASH! 30 damage + 3s stun!")
            hitTarget(damage: 30 + (strengthActive ? 15 : 0), stun: 3)
        case .wizard:
            addLog("🔥 FIRE BLAST! The enemy burns for 3s!")
            hitTarget(damage: 10 + (strengthActive ? 15 : 0), burn: 3)
        }
    }

    func useAbility2() {
        guard outcome == nil, time >= ability2ReadyAt else { return }
        ability2ReadyAt = time + (Self.ability2Cooldown[heroClass] ?? 15)
        switch heroClass {
        case .knight:
            tankUntil = time + 5
            addLog("🛡️ THE TANK! Blocking 75% damage for 5s!")
        case .wizard:
            paralysisUntil = time + 10
            addLog("⛓️ PARALYSIS! All enemies frozen for 10s!")
        }
    }

    func defend() {
        guard outcome == nil, time >= defendReadyAt else { return }
        defendReadyAt = time + Self.defendCooldown
        defendUntil = time + 3
        addLog("🛡 You brace yourself — half damage for 3s!")
    }

    func useHealthPotion() {
        guard outcome == nil, healthPotions > 0, heroHP < heroMaxHP else { return }
        healthPotions -= 1
        heroHP = min(heroMaxHP, heroHP + 50)
        addLog("🧪 Health Potion! +50 HP")
    }

    func useStrengthPotion() {
        guard outcome == nil, strengthPotions > 0, !strengthActive else { return }
        strengthPotions -= 1
        strengthActive = true
        addLog("💪 Strength Potion! +15 attack this battle!")
    }

    // Hero HP hit 0 → restart the battle (full HP, fresh enemies, potions back).
    func retry() {
        heroHP = heroMaxHP
        time = 0
        outcome = nil
        enemies = []
        defeatedKinds = []
        hasSummoned = false
        rewards = Rewards()
        log = []
        basicReadyAt = 0; ability1ReadyAt = 0; ability2ReadyAt = 0; defendReadyAt = 0
        defendUntil = 0; tankUntil = 0; paralysisUntil = 0
        strengthActive = false
        healthPotions = startingHealthPotions
        strengthPotions = startingStrengthPotions
        spawn(kind: originalKind, firstAttackDelay: 2.0)
        targetID = enemies.first?.id
        addLog("🔁 Battle restarted. Fight!")
    }
}
