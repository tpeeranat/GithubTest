import SwiftUI
import Combine

struct ArenaView: View {
    @EnvironmentObject var game: GameState
    @ObservedObject var engine: WorldEngine

    // The heartbeat of the world: 30 ticks per second.
    private let heartbeat = Timer.publish(every: 1.0 / 30.0, on: .main, in: .common).autoconnect()

    var body: some View {
        GeometryReader { geo in
            ZStack {
                WorldLayer(engine: engine, viewport: geo.size)
                    .clipped()

                // HUD on top of the world
                VStack(spacing: 6) {
                    ArenaHUD(engine: engine)
                    BossBar(engine: engine)
                    Text(engine.log)
                        .font(.system(.footnote, design: .rounded).weight(.bold))
                        .foregroundColor(Theme.gold)
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 4)
                        .background(Color.black.opacity(0.45))
                        .clipShape(Capsule())
                    Spacer()
                }
                .padding(.top, 6)

                // Zone buttons appear when you stand in a special place.
                VStack {
                    Spacer()
                    HStack(spacing: 12) {
                        if engine.heroInVillage {
                            ZoneButton(title: "🛒 Village Shop") { game.activePlace = .village }
                        }
                        if engine.heroAtBlacksmith {
                            ZoneButton(title: "⚒️ Forge Weapons") { game.activePlace = .blacksmith }
                        }
                    }
                    .padding(.bottom, 190)
                }

                // Controls: joystick bottom-left, abilities bottom-right.
                VStack {
                    Spacer()
                    HStack(alignment: .bottom) {
                        JoystickView { vector in engine.moveVector = vector }
                            .padding(.leading, 24)
                        Spacer()
                        AbilityCluster(engine: engine)
                            .padding(.trailing, 20)
                    }
                    .padding(.bottom, 24)
                }

                if engine.heroDown {
                    RespawnOverlay(engine: engine)
                }
            }
        }
        .onReceive(heartbeat) { _ in engine.tick() }
        .sheet(item: $game.activePlace) { place in
            switch place {
            case .village: VillageView()
            case .blacksmith: BlacksmithView()
            case .inventory: InventoryView()
            }
        }
    }
}

// MARK: - The world itself (camera follows the hero)

struct WorldLayer: View {
    @ObservedObject var engine: WorldEngine
    let viewport: CGSize

    private var camera: CGPoint {
        let half = CGSize(width: viewport.width / 2, height: viewport.height / 2)
        let maxX = max(0, WorldEngine.worldSize.width - viewport.width)
        let maxY = max(0, WorldEngine.worldSize.height - viewport.height)
        return CGPoint(
            x: min(max(0, engine.heroPosition.x - half.width), maxX),
            y: min(max(0, engine.heroPosition.y - half.height), maxY)
        )
    }

    var body: some View {
        ZStack(alignment: .topLeading) {
            // Forest floor
            LinearGradient(
                colors: [Color(red: 0.09, green: 0.05, blue: 0.16),
                         Color(red: 0.05, green: 0.09, blue: 0.10)],
                startPoint: .topLeading, endPoint: .bottomTrailing
            )

            // Millforge Village — the glowing safe zone
            ZoneCircle(emoji: "🏘️", label: "MILLFORGE", color: Theme.gold,
                       radius: WorldEngine.villageRadius)
                .position(WorldEngine.villageCenter)

            // The Blacksmith
            ZoneCircle(emoji: "⚒️", label: "BLACKSMITH", color: Theme.purpleGlow,
                       radius: WorldEngine.blacksmithRadius)
                .position(WorldEngine.blacksmithCenter)

            // Trees
            ForEach(0..<WorldEngine.trees.count, id: \.self) { i in
                Text("🌲")
                    .font(.system(size: 44))
                    .position(WorldEngine.trees[i])
            }

            // Skeletons
            ForEach(engine.enemies) { enemy in
                EnemySprite(engine: engine, enemy: enemy)
                    .position(enemy.position)
            }

            // The hero
            HeroSprite(engine: engine)
                .position(engine.heroPosition)

            // Floating damage numbers
            ForEach(engine.popups) { popup in
                let age = engine.time - popup.bornAt
                Text(popup.text)
                    .font(.system(size: 17, weight: .black, design: .rounded))
                    .foregroundColor(popup.color)
                    .shadow(color: .black, radius: 2)
                    .position(x: popup.position.x,
                              y: popup.position.y - 40 - CGFloat(age) * 45)
                    .opacity(1.0 - age)
            }
        }
        .frame(width: WorldEngine.worldSize.width,
               height: WorldEngine.worldSize.height,
               alignment: .topLeading)
        .offset(x: -camera.x, y: -camera.y)
        .frame(width: viewport.width, height: viewport.height, alignment: .topLeading)
    }
}

struct ZoneCircle: View {
    let emoji: String
    let label: String
    let color: Color
    let radius: CGFloat

    var body: some View {
        ZStack {
            Circle()
                .fill(color.opacity(0.12))
            Circle()
                .strokeBorder(color.opacity(0.5), style: StrokeStyle(lineWidth: 3, dash: [10, 8]))
            VStack(spacing: 2) {
                Text(emoji).font(.system(size: radius * 0.55))
                Text(label)
                    .font(.system(size: 13, weight: .black, design: .rounded))
                    .foregroundColor(color)
            }
        }
        .frame(width: radius * 2, height: radius * 2)
    }
}

struct HeroSprite: View {
    @ObservedObject var engine: WorldEngine

    var body: some View {
        VStack(spacing: 2) {
            HStack(spacing: 2) {
                if engine.time < engine.tankUntil { Text("🛡️").font(.caption) }
                if engine.time < engine.defendUntil { Text("🛡").font(.caption) }
                if engine.strengthActive { Text("💪").font(.caption) }
            }
            .frame(height: 14)

            Text(engine.heroClass.emoji)
                .font(.system(size: 44))
                .shadow(color: Theme.purpleGlow, radius: 10)

            HPBar(current: engine.heroHP, max: engine.maxHP, height: 9)
                .frame(width: 64)
        }
        // Attack range ring, so you can see who you'll hit.
        .background(
            Circle()
                .stroke(Theme.purpleGlow.opacity(0.25), lineWidth: 2)
                .frame(width: engine.attackRange * 2, height: engine.attackRange * 2)
        )
    }
}

struct EnemySprite: View {
    @ObservedObject var engine: WorldEngine
    let enemy: WorldEngine.WorldEnemy

    var isTarget: Bool { engine.targetInRange?.id == enemy.id }

    var body: some View {
        VStack(spacing: 2) {
            HStack(spacing: 2) {
                if engine.isStunned(enemy) {
                    Text(engine.time < engine.paralysisUntil ? "⛓️" : "💫").font(.caption)
                }
                if engine.isBurning(enemy) { Text("🔥").font(.caption) }
            }
            .frame(height: 14)

            Text(enemy.kind.emoji)
                .font(.system(size: enemy.kind == .lord ? 58 : 40))
                .grayscale(engine.isStunned(enemy) ? 0.8 : 0)

            HPBar(current: enemy.hp, max: enemy.kind.maxHP, height: 8)
                .frame(width: enemy.kind == .lord ? 84 : 56)
        }
        .background(
            Circle()
                .stroke(Theme.gold, lineWidth: isTarget ? 3 : 0)
                .frame(width: 70, height: 70)
        )
    }
}

// MARK: - HUD

struct ArenaHUD: View {
    @EnvironmentObject var game: GameState
    @ObservedObject var engine: WorldEngine

    var body: some View {
        HStack(spacing: 10) {
            Text(game.hero.emoji).font(.system(size: 30))

            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 8) {
                    Text("Lv.\(game.level)")
                        .font(.system(.subheadline, design: .rounded).weight(.black))
                        .foregroundColor(.white)
                    Text("⚔️ \(engine.attackPower)")
                        .font(.system(.subheadline, design: .rounded).weight(.bold))
                        .foregroundColor(Theme.gold)
                    if let weapon = game.equippedWeapon {
                        Text("\(weapon.emoji)+\(weapon.bonus)")
                            .font(.system(.subheadline, design: .rounded).weight(.bold))
                            .foregroundColor(Theme.gold)
                    }
                }
                HPBar(current: engine.heroHP, max: engine.maxHP, height: 12)
                    .frame(width: 170)
                // XP bar
                GeometryReader { geo in
                    ZStack(alignment: .leading) {
                        Capsule().fill(Color.black.opacity(0.5))
                        Capsule().fill(Theme.purpleGlow)
                            .frame(width: geo.size.width
                                   * CGFloat(game.xp) / CGFloat(game.xpToNextLevel))
                    }
                }
                .frame(width: 170, height: 5)
            }

            Spacer()

            Text("🪙 \(game.coins)")
                .font(.system(.headline, design: .rounded).weight(.black))
                .foregroundColor(Theme.gold)

            Button {
                game.activePlace = .inventory
            } label: {
                Text("🎒")
                    .font(.system(size: 24))
                    .padding(8)
                    .background(Color.black.opacity(0.45))
                    .clipShape(Circle())
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background(Color.black.opacity(0.4))
        .clipShape(RoundedRectangle(cornerRadius: 16))
        .padding(.horizontal, 12)
    }
}

// The boss's HP bar appears at the top when you get close (MOBA-style).
struct BossBar: View {
    @ObservedObject var engine: WorldEngine

    var body: some View {
        if let lord = engine.enemies.first(where: { $0.kind == .lord }),
           distance(lord.position, engine.heroPosition) < 600 {
            VStack(spacing: 2) {
                Text("😈 SKELETON LORD 😈")
                    .font(.system(.footnote, design: .serif).weight(.black))
                    .foregroundColor(Theme.hpRed)
                HPBar(current: lord.hp, max: EnemyKind.lord.maxHP, height: 12)
                    .frame(width: 260)
            }
            .padding(8)
            .background(Color.black.opacity(0.5))
            .clipShape(RoundedRectangle(cornerRadius: 12))
        }
    }
}

struct ZoneButton: View {
    let title: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.system(.headline, design: .rounded).weight(.black))
                .foregroundColor(.black)
                .padding(.vertical, 10)
                .padding(.horizontal, 18)
                .background(Theme.gold)
                .clipShape(Capsule())
                .shadow(color: Theme.gold.opacity(0.6), radius: 8)
        }
    }
}

// MARK: - Joystick (left thumb)

struct JoystickView: View {
    let onMove: (CGVector) -> Void
    @State private var knob: CGSize = .zero
    private let radius: CGFloat = 62

    var body: some View {
        ZStack {
            Circle()
                .fill(Color.black.opacity(0.35))
                .overlay(Circle().stroke(Color.white.opacity(0.25), lineWidth: 2))
            Circle()
                .fill(Theme.purpleGlow.opacity(0.8))
                .frame(width: 54, height: 54)
                .offset(knob)
                .shadow(radius: 4)
        }
        .frame(width: radius * 2, height: radius * 2)
        .contentShape(Circle().scale(1.6)) // easy to grab
        .gesture(
            DragGesture(minimumDistance: 0)
                .onChanged { value in
                    let dx = value.translation.width
                    let dy = value.translation.height
                    let length = max(1, sqrt(dx * dx + dy * dy))
                    let clamped = min(length, radius)
                    knob = CGSize(width: dx / length * clamped,
                                  height: dy / length * clamped)
                    onMove(CGVector(dx: dx / length, dy: dy / length))
                }
                .onEnded { _ in
                    knob = .zero
                    onMove(CGVector(dx: 0, dy: 0))
                }
        )
    }
}

// MARK: - Ability buttons (right thumb, MOBA-style cooldown rings)

struct AbilityCluster: View {
    @EnvironmentObject var game: GameState
    @ObservedObject var engine: WorldEngine

    var body: some View {
        VStack(alignment: .trailing, spacing: 10) {
            HStack(spacing: 10) {
                CooldownButton(
                    emoji: "🧪", title: "×\(game.healthPotions)",
                    readyAt: 0, cooldown: 1, time: engine.time, diameter: 48,
                    forceDisabled: game.healthPotions == 0
                ) { engine.useHealthPotion() }

                CooldownButton(
                    emoji: "💪", title: "×\(game.strengthPotions)",
                    readyAt: 0, cooldown: 1, time: engine.time, diameter: 48,
                    forceDisabled: game.strengthPotions == 0 || engine.strengthActive
                ) { engine.useStrengthPotion() }

                CooldownButton(
                    emoji: "🛡", title: "Defend",
                    readyAt: engine.defendReadyAt,
                    cooldown: WorldEngine.defendCooldown,
                    time: engine.time, diameter: 48
                ) { engine.defend() }
            }
            HStack(alignment: .bottom, spacing: 10) {
                CooldownButton(
                    emoji: engine.heroClass.ability1.emoji,
                    title: engine.heroClass.ability1.name,
                    readyAt: engine.ability1ReadyAt,
                    cooldown: WorldEngine.ability1Cooldown,
                    time: engine.time, diameter: 62
                ) { engine.useAbility1() }

                CooldownButton(
                    emoji: engine.heroClass.ability2.emoji,
                    title: engine.heroClass.ability2.name,
                    readyAt: engine.ability2ReadyAt,
                    cooldown: WorldEngine.ability2Cooldown[engine.heroClass] ?? 15,
                    time: engine.time, diameter: 62
                ) { engine.useAbility2() }

                CooldownButton(
                    emoji: "⚔️", title: "Attack",
                    readyAt: engine.basicReadyAt,
                    cooldown: WorldEngine.basicCooldown,
                    time: engine.time, diameter: 84
                ) { engine.basicAttack() }
            }
        }
    }
}

struct CooldownButton: View {
    let emoji: String
    let title: String
    let readyAt: Double
    let cooldown: Double
    let time: Double
    var diameter: CGFloat = 56
    var forceDisabled = false
    let action: () -> Void

    var remaining: Double { max(0, readyAt - time) }
    var onCooldown: Bool { remaining > 0.05 }
    var progress: Double {
        guard cooldown > 0 else { return 1 }
        return 1 - min(1, remaining / cooldown)
    }

    var body: some View {
        Button(action: action) {
            VStack(spacing: 3) {
                ZStack {
                    Circle().fill(Color.black.opacity(0.45))
                    Circle().stroke(Color.white.opacity(0.15), lineWidth: 4)
                    Circle()
                        .trim(from: 0, to: progress)
                        .stroke(onCooldown ? Theme.purpleGlow : Theme.gold,
                                style: StrokeStyle(lineWidth: 4, lineCap: .round))
                        .rotationEffect(.degrees(-90))
                    Text(onCooldown ? String(format: "%.0f", ceil(remaining)) : emoji)
                        .font(.system(size: diameter * (onCooldown ? 0.34 : 0.44),
                                      weight: .black))
                        .foregroundColor(.white)
                }
                .frame(width: diameter, height: diameter)

                Text(title)
                    .font(.system(size: 10, weight: .bold, design: .rounded))
                    .foregroundColor(.white.opacity(0.9))
                    .shadow(color: .black, radius: 2)
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
                    .frame(maxWidth: diameter + 20)
            }
            .opacity(forceDisabled || onCooldown ? 0.55 : 1)
        }
        .disabled(forceDisabled || onCooldown)
    }
}

// MARK: - Down! (respawn at the village)

struct RespawnOverlay: View {
    @ObservedObject var engine: WorldEngine

    var body: some View {
        ZStack {
            Color.black.opacity(0.75).ignoresSafeArea()
            VStack(spacing: 16) {
                Text("💀").font(.system(size: 70))
                Text("YOU FELL IN BATTLE")
                    .font(.system(size: 28, weight: .black, design: .serif))
                    .foregroundColor(Theme.hpRed)
                Text("The skeletons cackle… but a hero never gives up!")
                    .font(.system(.subheadline, design: .rounded))
                    .foregroundColor(.white.opacity(0.7))
                    .multilineTextAlignment(.center)

                Button {
                    engine.respawn()
                } label: {
                    Text("🔁 Respawn at Millforge")
                        .font(.system(.title2, design: .rounded).weight(.black))
                        .foregroundColor(.white)
                        .padding(.vertical, 14)
                        .padding(.horizontal, 36)
                        .background(Theme.hpRed.opacity(0.85))
                        .clipShape(Capsule())
                }
            }
            .padding(30)
            .panel()
            .padding()
        }
    }
}
