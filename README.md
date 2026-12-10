# Rebound Core: Pixel Arsenal

![Rebound Core: Pixel Arsenal Cover](cover.png)

**Rebound Core: Pixel Arsenal** is a fast-paced 2D arcade-roguelite pixel action game built on the theme **"Bounce Back"** — playable natively in **Godot 4.x** and directly in any web browser via the self-contained HTML5 build (`index.html`).

---

## Core "Bounce Back" Mechanics

- **Kinetic Pellet Orb (`-5 HP` Hurt + Safe `[Shift]` Recall Tether)**: Ricochet the arena's high-velocity Pellet Orb off walls, pinball bumpers, and your own attacks to scale its tier from `1x` up to `8x COSMIC!!` velocity. Un-tethered Pellet Orbs deal **`-5 HP` Pellet Hurt + Kinetic Slam** knockback (`WALL SLAM!`) equally to **both Enemies/Bosses and Players** — **holding `Shift` (or `E`) to attach/recall the ball makes you 100% immune to ball hurt & knockback** and purges boss hijacks!
- **Active `[R]` Core Supplement Skill (No Auto-Heal)**: Core Integrity **never** recovers automatically. Taking damage, parrying bolts, smashing enemies with the Pellet Orb, or collecting Repair Hearts banks **Core Reserve**. Press **`R`** (costs `24 MP`, `16 MP` with *Vampiric*) to actively supplement your Core Integrity (`+5` base HP + `100%` banked Reserve)!
- **9 Raid Bosses & Signature Level Special Moves**: Every Campaign Sector (01–06) culminates in its own Raid Boss with a **Signature Special Move**, plus **10x Raid Blood Volume (`HP`)**, **+75% Bolt Barrage Count (`1.75x`)**, and **+75% Attack Frequency (`1.75x` faster)** — parry their bullet-hell volleys (`[LMB / J]` or `[Space / RMB]`) to supercharge your **MP**, **Core Reserve**, and **Overcharge**!
- **Kinetic Nova (`100% Overcharge`)**: Unleash a screen-clearing shockwave (`[Q / F]`) that vaporizes enemy projectiles and supercharges every active orb.

---

## Features

- **5 Playable Operatives & Signature Weapons**:
  1. **Vanguard Rex** — *Ricochet Gun* (Rapid bouncing kinetic carbine; Gatling, Fracture Slugs & Railgun Sabot specials)
  2. **Prism Nova** — *Laser Gun* (Instant mirror-refracting prism beam; Bifrost Split, Tesla Arc & Photon Flare specials)
  3. **Grapple Jax** — *Chain Hook* (Spiked grapple claw that yanks foes or zip-pulls you to walls; Seismic Whiplash, Triple Harpoon & Cyclone Flail specials)
  4. **Pyro Blaze** — *Molotov Cocktail* (Bank-shot firebombs that ignite pixel napalm pools; Cluster Bomblets, Blue Thermite & Nitro Dash Trail specials)
  5. **Aegis Knight** — *Repulsor Gauntlet* (Crescent wave blades & close shockwave cone; Twin Aether Blades, Royal Counter & Tempest Slam specials)
- **12 Campaign Sectors + Signature Level Boss Moves**:
  - `01 // NEON LAB` — **Cyber Sentinel** (*Neon Ricochet Cage*)
  - `02 // MOLTEN FOUNDRY` — **Vulcan Titan** (*Magma Eruption Zones*)
  - `03 // CRYO VAULT` — **Glacier Monarch** (*Absolute Zero Blizzard*)
  - `04 // ABYSSAL CITADEL` — **Overlord Aegis** (*Aegis Mine Containment & Gravity Core*)
  - `05 // VOLT REACTOR` — **Volt Archon** (*Tesla Arc Laser Beams*)
  - `06 // OMEGA SANCTUM` — **Seraph Omega** (*Divine Judgment Astral Laser Cross*)
  - `07 // VENOM BIO-LAB` — **Plague Hydra** (*Toxic Spore Eruption & Bio-Acid Vats*)
  - `08 // CHRONO CLOCKWORK` — **Chrono Reaper** (*Temporal Haste Wells & Reaper Scythes*)
  - `09 // SOLAR CITADEL` — **Helios Phoenix** (*Solar Supernova Flare & Heliostat Mirrors*)
  - `10 // MIRROR LABYRINTH` — **Archon Eclipse** (*Crystal Ricochet Hall & Singularity Well*)
  - `11 // ABYSSAL TRENCH` — **Abyssal Kraken** (*Maelstrom Tidal Vortex & Cryo Vents*)
  - `12 // ASTRAL NEXUS` — **Oblivion Sovereign** (*Cosmic Starforge Finale*)
- **`∞` Infinite Abyss Mode & Wave 25 Special Boss**:
  - Endless escalating waves where **Enemy Blood Volume (`HP`)**, enemy count, and enemy attack power all climb every wave (while Pellet Ball hurt stays `-5 HP`), rotating across all arena biomes.
  - **Wave 25 Apex Boss — *Oblivion Sovereign***: Towering `32×22` 6-Winged Cosmic Eye-Deity surrounded by a rotating Star-Hexagram & 6 Abyssal Eye Satellites, unleashing *Oblivion Laser Matrix*, *Chrono-Rift Scythe Vortex*, *Singularity Cataclysm* (ball hijack — hold `Shift` to counter!), and *Ricochet Supernova*.
  - Additional **Abyssal Bosses** (*Chrono Reaper* & *Archon Eclipse*) and **6 Rare Infinite-Only Mythic Augments** (*Omega Barrage Matrix*, *Chrono Parry Engine*, *Celestial Orb Aegis*, *Abyssal Soul Harvester*, *Trinity Cosmic Cores*, *Phoenix Rebound Core*).
- **100% Self-Contained Pixel Art & Chiptune Audio**:
  - Procedurally compiled pixel sprites and real-time synthesized 7-biome + Boss chiptune soundtracks with zero external asset dependencies.

---

## Controls

| Action | Keys / Mouse |
| :--- | :--- |
| **Move** | `W A S D` or `Arrow Keys` |
| **Fire Weapon (MP) & Parry (+MP)** | `Left Mouse Button` or `J` |
| **Wall-Rebound Dash (+MP)** | `Space` or `Right Mouse Button` |
| **Core Supplement Skill (Manual Heal)** | `R` (consumes MP) |
| **Safe Kinetic Orb Recall Tether (0 Ball Hurt)** | Hold `Shift` or `E` |
| **Kinetic Nova (100% Overcharge)** | `Q` or `F` |
| **Restart Sector / Run** | `T` |
| **Toggle Chiptune Music** | `M` |
| **Toggle CRT Scanlines** | `F1` |
| **Pause / Resume** | `ESC` or `P` |

---

## How to Play

### 1. Play or Upload HTML5 Web Build (Godot WebAssembly / itch.io)
- **Play Web Export Locally (macOS)**: Double-click `play_web_export.command` (starts a local `127.0.0.1` HTTP server for `build/web/index.html` — required by browsers for WebAssembly `.wasm`/`.pck` files).
- **Upload to itch.io**: Upload `rebound_core_itch.zip` (which contains `index.html`, `index.js`, `index.wasm`, `index.pck`, icons, and audio worklets at the zip root), set **Kind of project** to **HTML**, check **"This file will be played in the browser"**, and set viewport dimensions to **`1280` × `720`**.
- **Re-export HTML5 + Zip Anytime**: Double-click `export_web_itch.command` or export preset **`Web (itch.io)`** (`build/web/index.html`) inside Godot.

### 2. Build Playable Desktop Releases (macOS `.dmg` & Windows `.exe`)
1. **One-Click Local Build (macOS Terminal or Double-Click)**:
   Run `export_desktop_releases.command` (auto-detects your Godot 4 install and downloads matching desktop export templates if needed):
   ```bash
   chmod +x export_desktop_releases.command && ./export_desktop_releases.command
   ```
   This exports into `releases/`:
   - **`releases/ReboundCore-macOS.dmg`** (plus `releases/macos/Rebound Core.app`) — Universal macOS (`Apple Silicon` + `Intel`) disk image installer; drag `Rebound Core.app` to `Applications` to play.
   - **`releases/windows/ReboundCore.exe`** (and `releases/ReboundCore-Windows.zip`) — Single-file 64-bit Windows executable with `.pck` embedded.
2. **Or Export Directly from Godot Editor**:
   Open **Project -> Export...** and use **`macOS (DMG)`** or **`Windows Desktop (EXE)`** (defined in `export_presets.cfg`).
3. **Publish to GitHub Releases**:
   Run the one-step release publisher (builds macOS `.dmg`, Windows `.exe`, and Web `.zip`, commits/pushes `main`, and publishes the GitHub Release — or triggers GitHub Actions automatically if `gh` isn't signed in):
   ```bash
   zsh publish_github_release.command
   ```
   Or push a version tag directly (`git tag v1.2.0 && git push origin v1.2.0`) to trigger [`.github/workflows/release_builds.yml`](.github/workflows/release_builds.yml).

### 3. Open or Play Natively in Godot Engine (Godot 4.x)
1. Open **Godot 4.x** and import `project.godot`, or run:
   ```bash
   godot --path .
   ```
2. On macOS, double-click `launch_game.command` to launch the playable native Godot build directly.
