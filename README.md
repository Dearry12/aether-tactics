# ⚔️ Aether Tactics

> **A native iOS turn-based tactical roguelike built entirely with Swift and SpriteKit**—featuring zero external dependencies, programmatic PCM audio synthesis, tactical Action Point (AP) banking, elemental combo detonations, and procedural 5-floor dungeon runs.

![Platform](https://img.shields.io/badge/Platform-iOS%2016.0%2B-0A84FF?style=flat-square&logo=apple)
![Swift](https://img.shields.io/badge/Swift-5.9%2B-FA7343?style=flat-square&logo=swift)
![Framework](https://img.shields.io/badge/Engine-SpriteKit-00D2FF?style=flat-square)
![Dependencies](https://img.shields.io/badge/Dependencies-Zero%20(100%25%20Native)-28CD41?style=flat-square)

---

## 📖 Table of Contents
1. [Overview](#-overview)
2. [Core Gameplay Mechanics](#-core-gameplay-mechanics)
3. [Hero Classes & Skill Trees](#-hero-classes--skill-trees)
4. [Elemental Resonance & Combat Synergies](#-elemental-resonance--combat-synergies)
5. [Dungeon Progression, Relics & Overdrive](#-dungeon-progression-relics--overdrive)
6. [How to Play & Tactical Controls](#-how-to-play--tactical-controls)
7. [Technical Architecture](#-technical-architecture)
8. [Engineering Highlights](#-engineering-highlights)
9. [Getting Started](#-getting-started)
10. [Future Roadmap](#-future-roadmap)
11. [License](#-license)

---

## 🎯 Overview

**Aether Tactics** blends grid-based spatial positioning (*Into the Breach*) with Action Point (AP) resource banking and elemental chain reactions. Every tile, unit silhouette, sound effect, and ambient synth loop is generated programmatically in Swift—delivering crisp 60fps performance and tactile iOS haptic feedback without third-party assets or libraries.

---

## ⚙️ Core Gameplay Mechanics

* **Action Point (AP) Economy & Banking:**
  * Heroes regenerate **3 AP** per turn (**4 AP** for *Shadowblade*), up to a maximum cap of **5 AP**.
  * **AP Banking:** Unspent AP carries over into subsequent turns, rewarding defensive setup turns that unleash multi-skill burst combos.
* **Two-Step Move Preview & Tactical Undo:**
  * Tapping a blue reachable tile displays the exact BFS movement path, AP cost, and remaining AP tactical advice (e.g., whether enough AP remains for a 2-AP skill or 1-AP basic attack).
  * Players can safely undo their last floor movement (`UNDO MOVE`) before committing to an attack, skill, or tile trigger.
* **Interactive Grid Tiles:**
  * **Floor:** Standard traversable dungeon tile.
  * **Obsidian Pillar (`Obstacle`):** Blocks movement and line-of-path; slamming enemies into pillars deals bonus collision damage.
  * **Gold Chest (`Relic`):** Grants an immediate permanent stat boost (+10 ATK or +30 HP).
  * **Aether Shrine (`Sanctuary`):** Restores **+25 HP** and **+2 AP** upon entry.
  * **Spike Trap (`Hazard`):** Deals **15 DMG** to any hero or enemy knocked onto it.

---

## 🛡️ Hero Classes & Skill Trees

Before descending into the dungeon, players assemble a **2-Hero Squad** from three specialized classes. Leveling up via combat XP unlocks Tier-2 active skills and permanent class passives:

| Class | Base Stats | Basic Attack | Skill 1 (2 AP) | Skill 2 (2 AP — Unlockable) | Class Passive (Unlockable) |
| :--- | :--- | :--- | :--- | :--- | :--- |
| **Vanguard** *(Frontline Tank)* | **130 HP**<br>3 AP/turn<br>Rng 1 | **30 DMG** melee strike | **Shield Bash:** 25 DMG & knockback 1 tile (45 DMG if slammed into a wall/obstacle). | **Iron Cleave:** Hits all adjacent foes for full ATK DMG & heals **+15 HP**. | **Thorns:** Reflects **12 DMG** back to melee attackers. |
| **Arcanist** *(Ranged Caster)* | **85 HP**<br>3 AP/turn<br>Rng 3 | **35 DMG** bolt + applies `⚡ SHOCK` | **Aether Mend:** Restores **+35 HP** to any ally within Range 3. | **Chain Bolt:** Deals ATK+10 DMG + `⚡ SHOCK`, arcing 25 DMG to a nearby foe. | **Siphon:** Restores **+1 AP** on every enemy kill. |
| **Shadowblade** *(Mobile Flanker)* | **95 HP**<br>4 AP/turn<br>Rng 1 | **34 DMG** strike (`☠ POISON` if empowered) | **Shadow Blink:** Teleport up to 3 tiles; empowers next attack with **+12 DMG** & `☠ POISON`. | **Venom Fan:** Range-2 AoE daggers hitting nearby foes & applying `☠ POISON`. | **Executioner:** Deals **+25% DMG** to enemies below 50% HP. |

---

## ⚡ Elemental Resonance & Combat Synergies

### 1. Elemental Status Effects
* **`⚡ SHOCK` (Lightning):** Applied by *Arcanist* basic attacks and *Chain Bolt*. Shocked enemies suffer **+20% incoming damage** and lose **1 AP** on their next turn.
* **`☠ POISON` (Venom):** Applied by *Shadowblade* empowered strikes and *Venom Fan*. Poisoned enemies suffer **12 DoT (Damage over Time)** at the start of their turn for 2 turns.

### 2. `AETHER RESONANCE` Detonation
Triggering `⚡ SHOCK` on a `☠ POISONED` enemy (or vice versa) consumes both statuses to detonate an **Aether Resonance** shockwave—dealing **+28 Bonus AoE DMG** to the primary target and all enemies within 1 tile.

### 3. Flanking Criticals
Positioning both heroes on **opposite sides** of an enemy triggers a **Flanking Crit**, dealing **+35% Bonus Damage** (upgraded to **+50%** with the *Aether Lens* relic).

---

## 🏆 Dungeon Progression, Relics & Overdrive

### 5-Floor Procedural Campaign
1. **Floor 1 — Crypt Entrance:** Skeleton corridor guards introducing AP banking and flanking.
2. **Floor 2 — Shadow Hall:** Introduces high-mobility *Shadow Assassins* (4 AP).
3. **Floor 3 — Necro Reliquary:** Introduces ranged *Necromancers* (Range 3).
4. **Floor 4 — Obsidian Gauntlet:** Mixed squad ambush with dense pillar cover.
5. **Floor 5 — Overlord Throne:** Boss encounter against the **Overlord Golem (280 HP)**, which telegraphs red AoE slam zones at the end of its turn.

### Aether Vault Relics (Drafted Between Floors)
* **Vampiric Fang:** Heroes heal **+12 HP** whenever they defeat an enemy.
* **Chrono Boots:** Party starts every floor with **+1 Bonus AP**.
* **Aether Lens:** Flanking Crits deal **+50% DMG** (up from +35%).
* **Iron Heart:** Grants **+25 Max HP** immediately to all surviving heroes.

### Overdrive Mode & Rank S / A / B Rating
* Clearing Floor 5 permanently unlocks **Overdrive Mode** on the home screen (+25% enemy Max HP and +1 extra spike trap per floor).
* Completed runs are graded from **Rank B** to **Rank S** (achieved by conquering all 5 floors in **≤ 18 turns** with both heroes alive).

---

## 🎮 How to Play & Tactical Controls

1. **Assemble Squad:** Tap two hero cards on the Home Screen (optionally toggle **Overdrive Mode**).
2. **Select Unit:** Tap any hero to view reachable tiles (blue), AP costs, and attack targets (red).
3. **Inspect Enemies:** Tap any enemy to view its **Enemy Intel** card, active elemental statuses, and full threat range.
4. **Preview & Move:** Tap a blue tile once to inspect the BFS path and remaining AP; tap the same tile again (or tap **CONFIRM**) to move.
5. **Cast Skills:** Tap the purple skill button (or `SKILL 1` / `SKILL 2` tabs once unlocked) to highlight valid skill targets.
6. **End Turn:** Tap **END TURN** when ready to pass priority to the enemy AI.

---

## 🏗️ Technical Architecture

The codebase follows a clean Model-Scene-Node architecture with deterministic state transitions:

```text
AetherTactics/
├── Audio/
│   └── SoundEngine.swift       # Procedural 16-bit PCM WAV synthesizer, ambient synth loop & UIKit Haptics
├── Models/
│   ├── GridMap.swift           # 6x6 grid coordinates & interactive tile types
│   ├── UnitModel.swift         # Hero/Enemy attributes, AP economy, skill trees, XP & elemental statuses
│   ├── Pathfinder.swift        # Breadth-First Search (BFS) reachable tiles & shortest-path routing
│   ├── EnemyAI.swift           # Enemy threat evaluation, target scoring & movement decision engine
│   ├── TurnPhase.swift         # Turn-based Finite State Machine (.playerTurn, .enemyTurn, .victory, .defeat)
│   ├── RunStatsManager.swift   # Persistent lifetime records, Overdrive unlock state & Best Rank tracking
│   └── RunSaveManager.swift    # JSON/Codable floor-by-floor run snapshot persistence
├── Nodes/
│   ├── TileNode.swift          # Grid cell rendering, AP cost badges & boss telegraph highlights
│   └── UnitNode.swift          # Custom vector class silhouettes, AP pips, HP bars & status badges
├── Scenes/
│   ├── MainMenuScene.swift     # Party assembly UI, Overdrive toggle, Continue Run & lifetime records
│   └── GameScene.swift         # Core combat loop, micro-hitstop juice, skill execution & draft modals
└── GameViewController.swift    # SpriteKit SKView host & portrait lock configuration
```

---

## 💡 Engineering Highlights

* **Zero-Asset Procedural Audio (`AVFoundation`):** Synthesizes raw 16-bit PCM WAV audio buffers directly in memory for retro-tactical SFX alongside a dynamic D-Minor pentatonic ambient synth loop that accelerates tempo on Floor 5.
* **Procedural Vector Silhouettes (`CoreGraphics`):** Every hero and monster class is rendered using custom `CGMutablePath` vector geometry (shields, 8-point arcane stars, twin daggers, skulls, and boss octagons) with breathing idle animations.
* **Tactile Game Feel ("Juice"):** Synchronizes `UIImpactFeedbackGenerator` haptics, micro-hitstop freeze frames (`0.045s`), camera shake, shockwave rings, and ghost movement trails.
* **Automatic Run Continuity:** Serializes active run state (`SavedRunState`) to `UserDefaults` via `Codable` upon entering each floor, enabling seamless `CONTINUE` resumption across app launches.

---

## 🚀 Getting Started

### Prerequisites
* **macOS** with **Xcode 15.0+**
* **iOS 16.0+** Simulator or physical iPhone/iPad
* **Swift 5.9+**

### Installation
1. Clone the repository:
   ```bash
   git clone https://github.com/Dearry12/AetherTactics.git
   cd AetherTactics
   ```
2. Open `AetherTactics.xcodeproj` in Xcode.
3. Select a target device (e.g., **iPhone 16 Pro**).
4. Press **`Cmd + R`** to build and launch.

---

## 🗺️ Future Roadmap

* [ ] Two-step damage & elemental resonance preview card before confirming attacks
* [ ] Additional hero classes (*Chronomancer* & *Pyromancer*)
* [ ] Daily Seeded Dungeon Challenges with deterministic map generation
* [ ] Game Center leaderboards for fastest Overdrive Rank S clears

---

## 📄 License

This project is licensed under the **MIT License** — feel free to explore, fork, and build upon it.