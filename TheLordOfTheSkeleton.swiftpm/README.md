# 💀 The Lord of the Skeleton

Cooper's RPG, built in SwiftUI for **Swift Playgrounds on iPad**.

A **real-time action RPG** (RoV / Pokémon Unite style): run around one seamless
forest arena with a virtual joystick, skeletons chase you when you get close, and
your abilities sit on cooldown rings under your right thumb.

## How to play it on your iPad

**Option A (easiest):** get this whole `TheLordOfTheSkeleton.swiftpm` folder onto your
iPad (AirDrop it from a Mac, or save it to iCloud Drive / the Files app), then tap it —
it opens straight into Swift Playgrounds as an app. Press ▶️ Run.

**Option B (copy & paste):** in Swift Playgrounds, create a new **App**, then create one
file for each `.swift` file here (skip `Package.swift` — Playgrounds makes its own) and
paste the code in. Delete the `ContentView.swift` that Playgrounds creates for you.

## Controls

- **Left thumb** — joystick: run around the forest
- **Right thumb** — ⚔️ Attack (hits the nearest skeleton in your range ring),
  two hero abilities, 🛡 Defend, and potion buttons — all with MOBA cooldown rings
- Stand in **🏘️ Millforge Village** to heal (skeletons can't enter) and open the shop
- Stand at the **⚒️ Blacksmith** to fuse two weapons into a stronger one (20 🪙)

## The game

| | |
|---|---|
| 🤺 **Knight** | 500 HP, 20 ATK, 10 DEF — 💥 Heavy Slash (30 dmg + 3s stun), 🛡️ The Tank (block 75% for 5s) |
| 🧙🏻‍♂️ **Wizard** | 400 HP, 40 ATK, 5 DEF — longer attack range! 🔥 Fire Blast (burn 3s), ⛓️ Paralysis (freeze enemies 10s) |
| 💀 Skeleton Warrior | 30 HP, 10 ATK, fast |
| ☠️ Skeleton Brute | 40 HP, 30 ATK, slow but scary |
| 😈 **Skeleton Lord (BOSS)** | 100 HP, 50 ATK — Summons 2 Skeleton Warriors at half HP! |

- Skeletons **aggro** when you get close and **give up and walk home** (healing up)
  if you run far enough — kite them like a real MOBA!
- **Kill a skeleton** → coins + XP on the spot, and a 50% chance to grab its weapon.
- **Level up** → +5 DMG, +25 HP, instant full heal.
- **HP hits 0** → respawn at Millforge; the skeletons reset too.
- **Slay the Skeleton Lord** in the deep forest → You Win! 👑

## Version 2 ideas (from the design doc)

- Multiple bosses
- Full crafting system
