# 💀 The Lord of the Skeleton

Cooper's RPG, built in SwiftUI for **Swift Playgrounds on iPad**.

Walk around a dark forest, collect weapons for your inventory, and fight skeletons —
all the way up to the **Skeleton Lord** 😈.

## How to play it on your iPad

**Option A (easiest):** get this whole `TheLordOfTheSkeleton.swiftpm` folder onto your
iPad (AirDrop it from a Mac, or save it to iCloud Drive / the Files app), then tap it —
it opens straight into Swift Playgrounds as an app. Press ▶️ Run.

**Option B (copy & paste):** in Swift Playgrounds, create a new **App**, then create one
file for each `.swift` file here (skip `Package.swift` — Playgrounds makes its own) and
paste the code in. Delete the `ContentView.swift` that Playgrounds creates for you.

## The game

| | |
|---|---|
| 🤺 **Knight** | 500 HP, 20 ATK, 10 DEF — 💥 Heavy Slash (30 dmg + 3s stun), 🛡️ The Tank (block 75% for 5s) |
| 🧙🏻‍♂️ **Wizard** | 400 HP, 40 ATK, 5 DEF — 🔥 Fire Blast (burn 3s), ⛓️ Paralysis (freeze ALL enemies 10s) |
| 💀 Skeleton Warrior | 30 HP, 10 ATK |
| ☠️ Skeleton Brute | 40 HP, 30 ATK |
| 😈 **Skeleton Lord (BOSS)** | 100 HP, 50 ATK — Summons 2 Skeleton Warriors at half HP! |

- **Battles are real-time** (like RoV / Pokémon Unite): enemies attack on timers, your
  abilities have cooldown rings, stuns and burns last real seconds. Tap an enemy to target it.
- **Explore** the 8×8 forest with the D-pad. 🏘️ Millforge Village heals you and sells
  potions; ⚒️ the Blacksmith fuses two weapons into a stronger one (20 coins).
- **Win a battle** → coins + XP, and a 50% chance to grab the enemy's weapon.
- **Level up** → +5 DMG, +25 HP, full heal.
- **HP hits 0** → restart the battle. **Beat the boss** → You Win! 👑

## Version 2 ideas (from the design doc)

- Multiple bosses
- Full crafting system
