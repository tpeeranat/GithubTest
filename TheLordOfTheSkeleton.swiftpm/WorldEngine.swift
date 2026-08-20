import Foundation
import SwiftUI

// MARK: - Little geometry helpers

func distance(_ a: CGPoint, _ b: CGPoint) -> CGFloat {
    let dx = a.x - b.x, dy = a.y - b.y
    return sqrt(dx * dx + dy * dy)
}

func moved(_ point: CGPoint, toward target: CGPoint, by step: CGFloat) -> CGPoint {
    let d = distance(point, target)
    guard d > 0.01 else { return target }
    let t = min(1, step / d)
    return CGPoint(x: point.x + (target.x - point.x) * t,
                   y: point.y + (target.y - point.y) * t)
}

// MARK: - The real-time world (RoV / Pokémon Unite style)
//
// One seamless arena: run with the joystick, skeletons chase you when you
// get close, abilities sit on cooldown rings in the corner. No battle screen.
@MainActor
final class WorldEngine: ObservableObject {

    struct WorldEnemy: Identifiable {
        let id = UUID()
        let kind: EnemyKind
        let spawn: CGPoint
        var position: CGPoint
        var hp: Int
        var nextAttackAt: Double = 0
        var stunnedUntil: Double = 0
        var burningUntil: Double = 0
        var lastBurnTick: Double = 0
    }

    struct Popup: Identifiable {
        let id = UUID()
        let text: String
        let color: Color
        let position: CGPoint
        let bornAt: Double
    }

    // MARK: World layout

    static let worldSize = CGSize(width: 1400, height: 1400)
    static let villageCenter = CGPoint(x: 210, y: 210)
    static let villageRadius: CGFloat = 145
    static let blacksmithCenter = CGPoint(x: 480, y: 165)
    static let blacksmithRadius: CGFloat = 85
    static let bossHome = CGPoint(x: 1250, y: 1250)

    static let enemySpawns: [(EnemyKind, CGPoint)] = [
        (.warrior, CGPoint(x: 660, y: 320)),
        (.warrior, CGPoint(x: 340, y: 640)),
        (.warrior, CGPoint(x: 760, y: 620)),
        (.warrior, CGPoint(x: 980, y: 340)),
        (.warrior, CGPoint(x: 540, y: 960)),
        (.warrior, CGPoint(x: 1010, y: 820)),
        (.brute, CGPoint(x: 870, y: 470)),
        (.brute, CGPoint(x: 460, y: 860)),
        (.brute, CGPoint(x: 1120, y: 610)),
        (.brute, CGPoint(x: 700, y: 1110)),
        (.brute, CGPoint(x: 1160, y: 1010)),
        (.lord, WorldEngine.bossHome),
    ]

    // Decorative trees, deterministic so the forest looks the same every run.
    static let trees: [CGPoint] = {
        var points: [CGPoint] = []
        var seed = 7
        for i in 0..<56 {
            seed = (seed * 73 + 41) % 997
            let x = CGFloat(60 + (i % 8) * 168 + seed % 90)
            seed = (seed * 73 + 41) % 997
            let y = CGFloat(60 + (i / 8) * 190 + seed % 110)
            let p = CGPoint(x: min(x, 1360), y: min(y, 1360))
            let clearOfZones = distance(p, WorldEngine.villageCenter) > 210
                && distance(p, WorldEngine.blacksmithCenter) > 140
                && distance(p, WorldEngine.bossHome) > 170
            let clearOfSpawns = WorldEngine.enemySpawns.allSatisfy { distance(p, $0.1) > 90 }
            if clearOfZones && clearOfSpawns {
                points.append(p)
            }
        }
        return points
    }()

    // MARK: Tuning

    static let heroSpeed: CGFloat = 175          // points per second
    static let aggroRange: CGFloat = 240         // enemies start chasing
    static let leashRange: CGFloat = 500         // enemies give up and walk home
    static let enemyAttackRange: CGFloat = 58
    static let villageHealPerSecond = 30.0

    static func speed(of kind: EnemyKind) -> CGFloat {
        switch kind {
        case .warrior: return 105
        case .brute: return 75
        case .lord: return 90
        }
    }

    // Cooldown lengths (seconds)
    static let basicCooldown = 0.8
    static let ability1Cooldown = 6.0
    static let ability2Cooldown: [HeroClass: Double] = [.knight: 15, .wizard: 20]
    static let defendCooldown = 8.0
    static let strengthDuration = 30.0

    // MARK: State

    weak var game: GameState?

    @Published var heroPosition = WorldEngine.villageCenter
    @Published var heroHP: Int
    @Published var heroDown = false
    @Published var enemies: [WorldEnemy] = []
    @Published var popups: [Popup] = []
    @Published var time: Double = 0
    @Published var log = "Run with the joystick. Slay skeletons. Find the Lord 😈!"

    // Cooldowns: the game-time when each action is ready again.
    @Published var basicReadyAt: Double = 0
    @Published var ability1ReadyAt: Double = 0
    @Published var ability2ReadyAt: Double = 0
    @Published var defendReadyAt: Double = 0

    // Status effects on the hero.
    @Published var defendUntil: Double = 0     // 50% damage reduction
    @Published var tankUntil: Double = 0       // Knight: 75% damage reduction
    @Published var paralysisUntil: Double = 0  // Wizard: nearby enemies frozen
    @Published var strengthUntil: Double = 0   // potion: +15 attack

    // Set by the joystick every frame; unit-length or zero.
    var moveVector = CGVector(dx: 0, dy: 0)

    private var healAccumulator = 0.0
    private var hasSummoned = false

    init(game: GameState) {
        self.game = game
        self.heroHP = game.maxHP
        self.enemies = Self.enemySpawns.map {
            WorldEnemy(kind: $0.0, spawn: $0.1, position: $0.1, hp: $0.0.maxHP)
        }
    }

    // MARK: Derived hero stats

    var heroClass: HeroClass { game?.hero ?? .knight }
    var maxHP: Int { game?.maxHP ?? 500 }
    var defense: Int { heroClass.defense }
    var strengthActive: Bool { time < strengthUntil }
    var attackPower: Int { (game?.attackPower ?? 20) + (strengthActive ? 15 : 0) }
    var attackRange: CGFloat { heroClass == .wizard ? 190 : 95 }

    var heroInVillage: Bool { distance(heroPosition, Self.villageCenter) < Self.villageRadius }
    var heroAtBlacksmith: Bool { distance(heroPosition, Self.blacksmithCenter) < Self.blacksmithRadius }

    func isStunned(_ enemy: WorldEnemy) -> Bool {
        time < enemy.stunnedUntil || time < paralysisUntil
    }

    func isBurning(_ enemy: WorldEnemy) -> Bool {
        time < enemy.burningUntil
    }

    // The skeleton the hero would hit right now (nearest one in range).
    var targetInRange: WorldEnemy? {
        enemies
            .filter { distance($0.position, heroPosition) <= attackRange }
            .min { distance($0.position, heroPosition) < distance($1.position, heroPosition) }
    }

    private func addPopup(_ text: String, color: Color, at point: CGPoint) {
        popups.append(Popup(text: text, color: color, position: point, bornAt: time))
    }

    // MARK: - Game loop (30 ticks per second)

    func tick(dt: Double = 1.0 / 30.0) {
        guard game?.screen == .arena else { return }
        time += dt
        popups.removeAll { time - $0.bornAt > 1.0 }
        guard !heroDown else { return }

        moveHero(dt: dt)
        healInVillage(dt: dt)
        updateEnemies(dt: dt)

        if heroHP <= 0 {
            heroHP = 0
            heroDown = true
            log = "💀 You fell! The villagers drag you back to Millforge…"
        }
    }

    private func moveHero(dt: Double) {
        guard moveVector.dx != 0 || moveVector.dy != 0 else { return }
        let step = Self.heroSpeed * CGFloat(dt)
        var p = CGPoint(x: heroPosition.x + moveVector.dx * step,
                        y: heroPosition.y + moveVector.dy * step)
        p.x = min(max(30, p.x), Self.worldSize.width - 30)
        p.y = min(max(30, p.y), Self.worldSize.height - 30)
        heroPosition = p
    }

    private func healInVillage(dt: Double) {
        guard heroInVillage, heroHP < maxHP else { return }
        healAccumulator += Self.villageHealPerSecond * dt
        if healAccumulator >= 1 {
            let heal = Int(healAccumulator)
            healAccumulator -= Double(heal)
            heroHP = min(maxHP, heroHP + heal)
        }
    }

    private func updateEnemies(dt: Double) {
        for i in enemies.indices {
            // Burn damage: 5 HP every half second while on fire.
            if time < enemies[i].burningUntil, time - enemies[i].lastBurnTick >= 0.5 {
                enemies[i].hp -= 5
                enemies[i].lastBurnTick = time
                addPopup("-5 🔥", color: .orange, at: enemies[i].position)
            }

            guard !isStunned(enemies[i]) else { continue }

            let distToHero = distance(enemies[i].position, heroPosition)
            let distFromSpawn = distance(enemies[i].position, enemies[i].spawn)
            let shouldChase = !heroDown
                && !heroInVillage
                && distToHero < Self.aggroRange
                && distFromSpawn < Self.leashRange

            if shouldChase {
                if distToHero > Self.enemyAttackRange {
                    // Chase!
                    let step = Self.speed(of: enemies[i].kind) * CGFloat(dt)
                    enemies[i].position = moved(enemies[i].position, toward: heroPosition, by: step)
                } else if time >= enemies[i].nextAttackAt {
                    // Swing!
                    let raw = max(1, enemies[i].kind.attack - defense)
                    var dmg = Double(raw)
                    if time < tankUntil { dmg *= 0.25 }
                    if time < defendUntil { dmg *= 0.5 }
                    let final = max(1, Int(dmg.rounded()))
                    heroHP -= final
                    addPopup("-\(final)", color: Theme.hpRed, at: heroPosition)
                    enemies[i].nextAttackAt = time + enemies[i].kind.attackInterval
                }
            } else if distFromSpawn > 8 {
                // Walk home and shake off the damage.
                let step = Self.speed(of: enemies[i].kind) * CGFloat(dt)
                enemies[i].position = moved(enemies[i].position, toward: enemies[i].spawn, by: step)
                if distance(enemies[i].position, enemies[i].spawn) <= 8 {
                    enemies[i].hp = enemies[i].kind.maxHP
                }
            }
        }
        cleanUpDefeated()
    }

    // MARK: - Dealing damage to skeletons

    private func damage(_ id: UUID, amount: Int, stun: Double = 0, burn: Double = 0) {
        guard let i = enemies.firstIndex(where: { $0.id == id }) else { return }
        enemies[i].hp -= amount
        addPopup("-\(amount)", color: .white, at: enemies[i].position)
        if stun > 0 {
            enemies[i].stunnedUntil = max(enemies[i].stunnedUntil, time + stun)
        }
        if burn > 0 {
            enemies[i].burningUntil = max(enemies[i].burningUntil, time + burn)
            enemies[i].lastBurnTick = time
        }
        checkBossSummon()
        cleanUpDefeated()
    }

    // BOSS special move: Summoning — 2 Skeleton Warriors at half HP.
    private func checkBossSummon() {
        guard !hasSummoned,
              let lord = enemies.first(where: { $0.kind == .lord }),
              lord.hp > 0, lord.hp <= EnemyKind.lord.maxHP / 2
        else { return }
        hasSummoned = true
        let left = CGPoint(x: lord.position.x - 70, y: lord.position.y + 40)
        let right = CGPoint(x: lord.position.x + 70, y: lord.position.y + 40)
        enemies.append(WorldEnemy(kind: .warrior, spawn: left, position: left,
                                  hp: EnemyKind.warrior.maxHP))
        enemies.append(WorldEnemy(kind: .warrior, spawn: right, position: right,
                                  hp: EnemyKind.warrior.maxHP))
        log = "😈 SUMMONING! The Lord raises 2 Skeleton Warriors!"
    }

    private func cleanUpDefeated() {
        let defeated = enemies.filter { $0.hp <= 0 }
        guard !defeated.isEmpty else { return }
        enemies.removeAll { $0.hp <= 0 }

        var slainLord = false
        for enemy in defeated {
            game?.coins += enemy.kind.coinsReward
            addPopup("+\(enemy.kind.coinsReward) 🪙", color: Theme.gold, at: enemy.position)

            if let leveledUp = game?.gainXP(enemy.kind.xpReward), leveledUp {
                heroHP = maxHP // level up = full heal!
                log = "⬆️ LEVEL UP! Level \(game?.level ?? 0): +5 DMG, +25 HP!"
                addPopup("LEVEL UP!", color: Theme.gold, at: heroPosition)
            }

            // 50% chance to take the enemy's weapon!
            if let drop = enemy.kind.weaponDrop, Bool.random() {
                game?.collect(drop)
                log = "\(drop.emoji) You got the \(drop.name)! (+\(drop.bonus) ATK)"
                addPopup("\(drop.emoji) \(drop.name)!", color: Theme.gold, at: enemy.position)
            }

            if enemy.kind == .lord { slainLord = true }
        }

        if slainLord {
            game?.screen = .victory
        }
    }

    // MARK: - Player actions

    func basicAttack() {
        guard !heroDown, time >= basicReadyAt else { return }
        guard let target = targetInRange else {
            addPopup("Too far!", color: .gray, at: heroPosition)
            return
        }
        basicReadyAt = time + Self.basicCooldown
        damage(target.id, amount: attackPower)
    }

    func useAbility1() {
        guard !heroDown, time >= ability1ReadyAt else { return }
        guard let target = targetInRange else {
            addPopup("Too far!", color: .gray, at: heroPosition)
            return
        }
        ability1ReadyAt = time + Self.ability1Cooldown
        switch heroClass {
        case .knight:
            log = "💥 HEAVY SLASH! 30 damage + 3s stun!"
            damage(target.id, amount: 30 + (strengthActive ? 15 : 0), stun: 3)
        case .wizard:
            log = "🔥 FIRE BLAST! The skeleton burns for 3s!"
            damage(target.id, amount: 10 + (strengthActive ? 15 : 0), burn: 3)
        }
    }

    func useAbility2() {
        guard !heroDown, time >= ability2ReadyAt else { return }
        ability2ReadyAt = time + (Self.ability2Cooldown[heroClass] ?? 15)
        switch heroClass {
        case .knight:
            tankUntil = time + 5
            log = "🛡️ THE TANK! Blocking 75% damage for 5s!"
        case .wizard:
            paralysisUntil = time + 10
            log = "⛓️ PARALYSIS! Nearby enemies frozen for 10s!"
        }
    }

    func defend() {
        guard !heroDown, time >= defendReadyAt else { return }
        defendReadyAt = time + Self.defendCooldown
        defendUntil = time + 3
        log = "🛡 You brace yourself — half damage for 3s!"
    }

    func useHealthPotion() {
        guard !heroDown, let game, game.healthPotions > 0, heroHP < maxHP else { return }
        game.healthPotions -= 1
        heroHP = min(maxHP, heroHP + 50)
        addPopup("+50 🧪", color: Theme.hpGreen, at: heroPosition)
    }

    func useStrengthPotion() {
        guard !heroDown, let game, game.strengthPotions > 0, !strengthActive else { return }
        game.strengthPotions -= 1
        strengthUntil = time + Self.strengthDuration
        addPopup("+15 ⚔️ (30s)", color: Theme.gold, at: heroPosition)
    }

    // Fell in battle → wake up safe in Millforge; skeletons walk home and heal.
    func respawn() {
        heroDown = false
        heroPosition = Self.villageCenter
        heroHP = maxHP
        defendUntil = 0
        tankUntil = 0
        paralysisUntil = 0
        strengthUntil = 0
        moveVector = CGVector(dx: 0, dy: 0)
        for i in enemies.indices {
            enemies[i].position = enemies[i].spawn
            enemies[i].hp = enemies[i].kind.maxHP
            enemies[i].stunnedUntil = 0
            enemies[i].burningUntil = 0
        }
        log = "You wake up in Millforge. Back to the hunt!"
    }
}
