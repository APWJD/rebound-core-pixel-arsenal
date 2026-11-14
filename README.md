# Rebound Core: Pixel Arsenal

![Rebound Core: Pixel Arsenal Cover](cover.png)

**Rebound Core: Pixel Arsenal** is a fast-paced 2D arcade-roguelite pixel action game built on the theme **"Bounce Back"** — playable natively in **Godot 4.x** and directly in any web browser via the self-contained HTML5 build (`index.html`).

---

## Core "Bounce Back" Mechanics

- **Kinetic Pellet Orb**: Ricochet the arena's high-velocity Pellet Orb off walls, pinball bumpers, and your own attacks to scale its tier from `1x` up to `8x COSMIC!!` (`235` damage) — **watch out**, because the Pellet Orb also damages and knocks back your own fragile Core (`-5 HP` base, escalating in Infinite Mode) unless you Dash, Parry, or equip insulator augments!
- **Parry & Deflect (`+MP`)**: Time primary strikes or Wall-Rebound Dashes to reflect enemy bolts back at hostiles and instantly recharge your **MP** and **Overcharge**.
- **Rally Shield Recovery**: Damage taken converts into temporary orange **Rally HP** — bounce back immediately with aggressive orb hits, parries, and dashes to reclaim lost Core Integrity before it decays.
- **Kinetic Nova (`100% Overcharge`)**: Unleash a screen-clearing shockwave (`[Q / F]`) that vaporizes enemy projectiles and supercharges every active orb.

---

## Features

- **5 Playable Operatives & Signature Weapons**:
  1. **Vanguard Rex** — *Ricochet Gun* (Rapid bouncing kinetic carbine; Gatling, Fracture Slugs & Railgun Sabot specials)
  2. **Prism Nova** — *Laser Gun* (Instant mirror-refracting prism beam; Bifrost Split, Tesla Arc & Photon Flare specials)
  3. **Grapple Jax** — *Chain Hook* (Spiked grapple claw that yanks foes or zip-pulls you to walls; Seismic Whiplash, Triple Harpoon & Cyclone Flail specials)
  4. **Pyro Blaze** — *Molotov Cocktail* (Bank-shot firebombs that ignite pixel napalm pools; Cluster Bomblets, Blue Thermite & Nitro Dash Trail specials)
  5. **Aegis Knight** — *Repulsor Gauntlet* (Crescent wave blades & close shockwave cone; Twin Aether Blades, Royal Counter & Tempest Slam specials)
- **6 Campaign Sectors + Unique Arena Hazards**:
  - `01 // NEON LAB` • `02 // MOLTEN FOUNDRY` (Lava Pools) • `03 // CRYO VAULT` (Ice Rinks) • `04 // ABYSSAL CITADEL` (Void Wells) • `05 // VOLT REACTOR` (Tesla MP Coils) • `06 // OMEGA SANCTUM`
- **`∞` Infinite Abyss Mode**:
  - Endless escalating waves where enemy count, enemy attack power, and Pellet Ball hurt climb every wave, rotating across all arena biomes.
  - Exclusive **Abyssal Bosses** (*Chrono Reaper* & *Archon Eclipse* with Pellet Ball Hijack!) and **6 Rare Infinite-Only Mythic Augments** (*Omega Barrage Matrix*, *Chrono Parry Engine*, *Celestial Orb Aegis*, *Abyssal Soul Harvester*, *Trinity Cosmic Cores*, *Phoenix Rebound Core*).
- **100% Self-Contained Pixel Art & Chiptune Audio**:
  - Procedurally compiled pixel sprites and real-time synthesized 7-biome + Boss chiptune soundtracks with zero external asset dependencies.

---

## Controls

| Action | Keys / Mouse |
| :--- | :--- |
| **Move** | `W A S D` or `Arrow Keys` |
| **Fire Weapon (MP) & Parry (+MP)** | `Left Mouse Button` or `J` |
| **Wall-Rebound Dash (+MP)** | `Space` or `Right Mouse Button` |
| **Kinetic Orb Recall Tether** | Hold `Shift` or `E` |
| **Kinetic Nova (100% Overcharge)** | `Q` or `F` |
| **Toggle Chiptune Music** | `M` |
| **Toggle CRT Scanlines** | `F1` |
| **Pause / Resume** | `ESC` or `P` |

---

## How to Play

### 1. Play Instantly in Browser (HTML5 / GitHub Pages / itch.io)
Open `index.html` directly in any modern browser (Chrome, Safari, Firefox, Edge), or enable **GitHub Pages** on the `main` branch (`/ (root)`) to host the game live online.

### 2. Open or Edit in Godot Engine (Godot 4.3+)
1. Open **Godot 4.x** and import `project.godot`, or run:
   ```bash
   godot --path .
   ```
2. On macOS, double-click `launch_game.command` to launch the playable Godot build directly.
