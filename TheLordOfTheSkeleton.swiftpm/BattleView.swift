import SwiftUI
import Combine

struct BattleView: View {
    @EnvironmentObject var game: GameState
    @ObservedObject var engine: BattleEngine

    // The heartbeat of the real-time battle: 10 ticks per second.
    private let heartbeat = Timer.publish(every: 0.1, on: .main, in: .common).autoconnect()

    var body: some View {
        ZStack {
            VStack(spacing: 12) {
                Text(engine.bossBattle ? "👑 BOSS BATTLE 👑" : "⚔️ BATTLE ⚔️")
                    .font(.system(.headline, design: .serif).weight(.black))
                    .foregroundColor(engine.bossBattle ? Theme.gold : Theme.purpleGlow)
                    .padding(.top, 6)

                // Enemies — tap one to target it.
                HStack(spacing: 10) {
                    ForEach(engine.enemies) { enemy in
                        EnemyCard(engine: engine, enemy: enemy)
                            .onTapGesture { engine.targetID = enemy.id }
                    }
                }
                .padding(.horizontal)
                .frame(minHeight: 150)

                // Battle log
                VStack(alignment: .leading, spacing: 2) {
                    ForEach(Array(engine.log.enumerated()), id: \.offset) { _, line in
                        Text(line)
                            .font(.system(.caption, design: .rounded).weight(.medium))
                            .foregroundColor(.white.opacity(0.8))
                            .lineLimit(1)
                    }
                }
                .frame(maxWidth: 500, minHeight: 64, alignment: .bottomLeading)
                .padding(.horizontal)

                Spacer(minLength: 0)

                HeroBattlePanel(engine: engine)
                ActionButtons(engine: engine)
                    .padding(.bottom, 10)
            }

            // Outcome overlays
            if engine.outcome == .won {
                WonOverlay(engine: engine)
            } else if engine.outcome == .lost {
                LostOverlay(engine: engine)
            }
        }
        .onReceive(heartbeat) { _ in engine.tick() }
    }
}

// MARK: - Enemy card

struct EnemyCard: View {
    @ObservedObject var engine: BattleEngine
    let enemy: BattleEngine.BattleEnemy

    var isTarget: Bool { engine.targetID == enemy.id }

    var body: some View {
        VStack(spacing: 6) {
            ZStack {
                Text(enemy.kind.emoji)
                    .font(.system(size: enemy.kind == .lord ? 64 : 48))
                    .grayscale(engine.isStunned(enemy) ? 0.8 : 0)

                if engine.isBurning(enemy) {
                    Text("🔥").font(.title2).offset(x: 22, y: -20)
                }
                if engine.isStunned(enemy) {
                    Text(engine.time < engine.paralysisUntil ? "⛓️" : "💫")
                        .font(.title2).offset(x: -22, y: -20)
                }
            }

            Text(enemy.kind.name)
                .font(.system(.caption, design: .rounded).weight(.bold))
                .foregroundColor(.white)
                .lineLimit(1)
                .minimumScaleFactor(0.6)

            HPBar(current: enemy.hp, max: enemy.kind.maxHP, height: 12)

            if isTarget {
                Text("🎯 TARGET")
                    .font(.system(size: 10, weight: .black, design: .rounded))
                    .foregroundColor(Theme.gold)
            }
        }
        .padding(10)
        .frame(maxWidth: 170)
        .background(isTarget ? Theme.hpRed.opacity(0.18) : Theme.panel)
        .clipShape(RoundedRectangle(cornerRadius: 14))
        .overlay(
            RoundedRectangle(cornerRadius: 14)
                .stroke(isTarget ? Theme.gold : Color.white.opacity(0.1),
                        lineWidth: isTarget ? 2 : 1)
        )
    }
}

// MARK: - Hero panel

struct HeroBattlePanel: View {
    @EnvironmentObject var game: GameState
    @ObservedObject var engine: BattleEngine

    var body: some View {
        VStack(spacing: 6) {
            HStack(spacing: 12) {
                Text(engine.heroClass.emoji).font(.system(size: 40))
                VStack(alignment: .leading, spacing: 4) {
                    HStack {
                        Text("\(engine.heroClass.name)  Lv.\(game.level)")
                            .font(.system(.headline, design: .rounded).weight(.heavy))
                            .foregroundColor(.white)
                        Spacer()
                        Text("⚔️ \(engine.currentAttack)")
                            .font(.system(.headline, design: .rounded).weight(.bold))
                            .foregroundColor(Theme.gold)
                    }
                    HPBar(current: engine.heroHP, max: engine.heroMaxHP)
                }
            }

            HStack(spacing: 10) {
                if engine.time < engine.tankUntil {
                    statusChip("🛡️ TANK -75%")
                }
                if engine.time < engine.defendUntil {
                    statusChip("🛡 DEFEND -50%")
                }
                if engine.strengthActive {
                    statusChip("💪 +15 ATK")
                }
                if engine.time < engine.paralysisUntil {
                    statusChip("⛓️ ENEMIES FROZEN")
                }
                Spacer()
            }
            .frame(minHeight: 20)
        }
        .panel()
        .padding(.horizontal)
        .frame(maxWidth: 640)
    }

    private func statusChip(_ text: String) -> some View {
        Text(text)
            .font(.system(size: 11, weight: .black, design: .rounded))
            .foregroundColor(.black)
            .padding(.vertical, 3)
            .padding(.horizontal, 8)
            .background(Theme.gold)
            .clipShape(Capsule())
    }
}

// MARK: - Action buttons (MOBA-style, with cooldown rings)

struct ActionButtons: View {
    @ObservedObject var engine: BattleEngine

    var body: some View {
        VStack(spacing: 10) {
            HStack(spacing: 10) {
                CooldownButton(
                    emoji: "⚔️", title: "Attack",
                    readyAt: engine.basicReadyAt,
                    cooldown: BattleEngine.basicCooldown,
                    time: engine.time
                ) { engine.basicAttack() }

                CooldownButton(
                    emoji: engine.heroClass.ability1.emoji,
                    title: engine.heroClass.ability1.name,
                    readyAt: engine.ability1ReadyAt,
                    cooldown: BattleEngine.ability1Cooldown,
                    time: engine.time
                ) { engine.useAbility1() }

                CooldownButton(
                    emoji: engine.heroClass.ability2.emoji,
                    title: engine.heroClass.ability2.name,
                    readyAt: engine.ability2ReadyAt,
                    cooldown: BattleEngine.ability2Cooldown[engine.heroClass] ?? 15,
                    time: engine.time
                ) { engine.useAbility2() }
            }
            HStack(spacing: 10) {
                CooldownButton(
                    emoji: "🛡", title: "Defend",
                    readyAt: engine.defendReadyAt,
                    cooldown: BattleEngine.defendCooldown,
                    time: engine.time
                ) { engine.defend() }

                CooldownButton(
                    emoji: "🧪", title: "Potion ×\(engine.healthPotions)",
                    readyAt: 0, cooldown: 1, time: engine.time,
                    forceDisabled: engine.healthPotions == 0
                ) { engine.useHealthPotion() }

                CooldownButton(
                    emoji: "💪", title: "Strength ×\(engine.strengthPotions)",
                    readyAt: 0, cooldown: 1, time: engine.time,
                    forceDisabled: engine.strengthPotions == 0 || engine.strengthActive
                ) { engine.useStrengthPotion() }
            }
        }
        .padding(.horizontal)
        .frame(maxWidth: 640)
    }
}

struct CooldownButton: View {
    let emoji: String
    let title: String
    let readyAt: Double
    let cooldown: Double
    let time: Double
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
            VStack(spacing: 4) {
                ZStack {
                    Circle()
                        .stroke(Color.white.opacity(0.15), lineWidth: 4)
                    Circle()
                        .trim(from: 0, to: progress)
                        .stroke(onCooldown ? Theme.purpleGlow : Theme.gold,
                                style: StrokeStyle(lineWidth: 4, lineCap: .round))
                        .rotationEffect(.degrees(-90))
                    Text(onCooldown ? String(format: "%.0f", ceil(remaining)) : emoji)
                        .font(.system(size: onCooldown ? 20 : 26, weight: .black))
                        .foregroundColor(.white)
                }
                .frame(width: 56, height: 56)

                Text(title)
                    .font(.system(size: 11, weight: .bold, design: .rounded))
                    .foregroundColor(.white.opacity(0.85))
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 8)
            .background(Theme.panel)
            .clipShape(RoundedRectangle(cornerRadius: 14))
            .opacity(forceDisabled || onCooldown ? 0.55 : 1)
        }
        .disabled(forceDisabled || onCooldown)
    }
}

// MARK: - Outcome overlays

struct WonOverlay: View {
    @EnvironmentObject var game: GameState
    @ObservedObject var engine: BattleEngine

    var body: some View {
        ZStack {
            Color.black.opacity(0.75).ignoresSafeArea()
            VStack(spacing: 16) {
                Text("🏆").font(.system(size: 70))
                Text("VICTORY!")
                    .font(.system(size: 36, weight: .black, design: .serif))
                    .foregroundColor(Theme.gold)

                VStack(spacing: 8) {
                    Text("🪙 +\(engine.rewards.coins) coins")
                    Text("✨ +\(engine.rewards.xp) XP")
                    if engine.rewards.weapons.isEmpty {
                        Text("No weapon dropped this time…")
                            .foregroundColor(.white.opacity(0.6))
                    } else {
                        ForEach(engine.rewards.weapons) { weapon in
                            Text("\(weapon.emoji) You got the \(weapon.name)! (+\(weapon.bonus) ATK)")
                                .foregroundColor(Theme.gold)
                        }
                    }
                }
                .font(.system(.title3, design: .rounded).weight(.bold))
                .foregroundColor(.white)

                Button {
                    game.finishBattleWon()
                } label: {
                    Text("Continue ➡️")
                        .font(.system(.title2, design: .rounded).weight(.black))
                        .foregroundColor(.white)
                        .padding(.vertical, 14)
                        .padding(.horizontal, 40)
                        .background(Theme.purpleGlow)
                        .clipShape(Capsule())
                }
            }
            .padding(30)
            .panel()
            .padding()
        }
    }
}

struct LostOverlay: View {
    @ObservedObject var engine: BattleEngine

    var body: some View {
        ZStack {
            Color.black.opacity(0.8).ignoresSafeArea()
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
                    engine.retry()
                } label: {
                    Text("🔁 Restart Battle")
                        .font(.system(.title2, design: .rounded).weight(.black))
                        .foregroundColor(.white)
                        .padding(.vertical, 14)
                        .padding(.horizontal, 40)
                        .background(Theme.hpRed.opacity(0.8))
                        .clipShape(Capsule())
                }
            }
            .padding(30)
            .panel()
            .padding()
        }
    }
}
