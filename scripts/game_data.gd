extends Node

const CHARACTERS: Array[Dictionary] = [
	{
		"id": "gunner",
		"name": "VANGUARD REX",
		"weapon_name": "RICOCHET GUN",
		"tagline": "Rapid-fire kinetic carbine! Bullets bounce off walls & bumpers; special Gatling & Split-Slug mods.",
		"hp": 22.0,
		"mp": 100.0,
		"mp_cost": 5.5,
		"mp_regen": 13.5,
		"speed_mult": 1.02,
		"cooldown": 0.15,
		"accent": Color(0.28, 0.94, 1.0, 1.0),
		"stats_text": "CORE HP: 22  •  MP: 100 (5.5/shot)  •  RAPID AUTO"
	},
	{
		"id": "laser",
		"name": "PRISM NOVA",
		"weapon_name": "LASER GUN",
		"tagline": "Instant mirror-refracting prism beam! Pierces foes & charges Orbs; special Bifrost & Tesla mods.",
		"hp": 19.0,
		"mp": 120.0,
		"mp_cost": 15.0,
		"mp_regen": 15.5,
		"speed_mult": 1.08,
		"cooldown": 0.30,
		"accent": Color(0.42, 1.0, 0.76, 1.0),
		"stats_text": "CORE HP: 19  •  MP: 120 (15/beam)  •  PRISM BEAM"
	},
	{
		"id": "hook",
		"name": "GRAPPLE JAX",
		"weapon_name": "CHAIN HOOK",
		"tagline": "Spiked pixel grapple claw: yanks foes or zip-pulls you to walls; special Whiplash & Triple Harpoon.",
		"hp": 26.0,
		"mp": 95.0,
		"mp_cost": 13.0,
		"mp_regen": 14.0,
		"speed_mult": 0.97,
		"cooldown": 0.36,
		"accent": Color(1.0, 0.84, 0.24, 1.0),
		"stats_text": "CORE HP: 26  •  MP: 95 (13/hook)  •  GRAPPLE CLAW"
	},
	{
		"id": "molotov",
		"name": "PYRO BLAZE",
		"weapon_name": "MOLOTOV COCKTAIL",
		"tagline": "Bank-shot firebombs ignite pixel napalm pools; special Cluster Bomblets & Blue Thermite flames.",
		"hp": 21.0,
		"mp": 115.0,
		"mp_cost": 18.0,
		"mp_regen": 15.0,
		"speed_mult": 1.04,
		"cooldown": 0.44,
		"accent": Color(1.0, 0.50, 0.18, 1.0),
		"stats_text": "CORE HP: 21  •  MP: 115 (18/throw)  •  NAPALM AOE"
	},
	{
		"id": "gauntlet",
		"name": "AEGIS KNIGHT",
		"weapon_name": "REPULSOR GAUNTLET",
		"tagline": "Fires bouncing Crescent Wave Blades & wide shockwaves; special Aether Blades & Royal Counter.",
		"hp": 23.0,
		"mp": 100.0,
		"mp_cost": 8.5,
		"mp_regen": 14.5,
		"speed_mult": 1.06,
		"cooldown": 0.22,
		"accent": Color(0.76, 0.44, 1.0, 1.0),
		"stats_text": "CORE HP: 23  •  MP: 100 (8.5/wave)  •  WAVE BLADE"
	}
]

const UPGRADE_CATALOG: Array[Dictionary] = [
	{
		"id": "multi_shot",
		"char_id": "",
		"max_stacks": 3,
		"badge": "VOLLEY +1 [STACKABLE]",
		"title": "MULTI-VOLLEY BARREL",
		"desc": "+1 Extra Bullet / Beam / Bottle / Harpoon / Wave launched every time you fire!",
		"accent": Color(1.0, 0.90, 0.24, 1.0)
	},
	{
		"id": "mana_reactor",
		"char_id": "",
		"max_stacks": 2,
		"badge": "MP ENGINE [STACKABLE]",
		"title": "ARCANE MP REACTOR",
		"desc": "+40 Max MP, +45% MP Regen, -18% Weapon MP Cost & instant full MP restore!",
		"accent": Color(0.32, 0.64, 1.0, 1.0)
	},
	{
		"id": "ricochet_plus",
		"char_id": "",
		"max_stacks": 2,
		"badge": "BOUNCE +2 [STACKABLE]",
		"title": "DIAMOND RICOCHET",
		"desc": "+2 Wall Bounces on all Bullets, Lasers, Wave Blades & Parried Bolts (+20% bounce dmg)!",
		"accent": Color(0.28, 0.96, 1.0, 1.0)
	},
	{
		"id": "spell_amp",
		"char_id": "",
		"max_stacks": 1,
		"badge": "POWER CORE",
		"title": "OVERAMPED PAYLOAD",
		"desc": "+32% Weapon Damage & +18% Projectile Speed (+2.5 MP cost per shot)!",
		"accent": Color(1.0, 0.44, 0.78, 1.0)
	},
	{
		"id": "orb_pad",
		"char_id": "",
		"max_stacks": 1,
		"badge": "BALL SHIELD",
		"title": "KINETIC INSULATOR",
		"desc": "Reduces Pellet Ball hurt by 60%, restores +22 MP & grants speed burst on hit!",
		"accent": Color(0.42, 1.0, 0.84, 1.0)
	},
	{
		"id": "twin_orb",
		"char_id": "",
		"max_stacks": 2,
		"badge": "SUB-ORB [STACKABLE]",
		"title": "TWIN CORE PROTOCOL",
		"desc": "Deploys an extra permanent Kinetic Sub-Orb into the arena!",
		"accent": Color(0.24, 0.94, 1.0, 1.0)
	},
	{
		"id": "magnetic",
		"char_id": "",
		"max_stacks": 1,
		"badge": "HOMING",
		"title": "MAGNETIC RICOCHET",
		"desc": "Orbs, bullets & parried bolts curve toward foes + wider pickup magnet!",
		"accent": Color(0.36, 1.0, 0.68, 1.0)
	},
	{
		"id": "shock_dash",
		"char_id": "",
		"max_stacks": 1,
		"badge": "DASH MOD",
		"title": "SHOCKWAVE DASH",
		"desc": "Wall-Rebound Dashes unleash 148px lightning blasts & restore +18 MP!",
		"accent": Color(1.0, 0.88, 0.26, 1.0)
	},
	{
		"id": "vampiric",
		"char_id": "",
		"max_stacks": 1,
		"badge": "SUSTAIN",
		"title": "VAMPIRIC RALLY",
		"desc": "100% Rally Reserve banked, slower decay, +3 Reserve/+8 MP on Parry & stronger [R] Supplement (-33% MP)!",
		"accent": Color(1.0, 0.34, 0.54, 1.0)
	},
	{
		"id": "pinball_wiz",
		"char_id": "",
		"max_stacks": 1,
		"badge": "ARENA MOD",
		"title": "PINBALL WIZARD",
		"desc": "Bumpers grant +3x Bounce Tiers and 1.85x zap shockwaves!",
		"accent": Color(1.0, 0.72, 0.20, 1.0)
	},
	{
		"id": "wide_arc",
		"char_id": "",
		"max_stacks": 1,
		"badge": "HASTE",
		"title": "OVERCLOCKED BARREL",
		"desc": "+24% faster weapon fire rate, wider Laser/Molotov/Hook & Parry arc!",
		"accent": Color(0.45, 0.82, 1.0, 1.0)
	},
	{
		"id": "hypernova",
		"char_id": "",
		"max_stacks": 1,
		"badge": "OVERLIMIT",
		"title": "HYPERNOVA CAPACITOR",
		"desc": "Unlocks 6x & 7x HYPERNOVA Bounce Tiers (extreme velocity, Wall Slam knockback & +MP/Reserve)!",
		"accent": Color(0.84, 0.44, 1.0, 1.0)
	},
	{
		"id": "aftershock",
		"char_id": "",
		"max_stacks": 1,
		"badge": "BLAST",
		"title": "AFTERSHOCK PAYLOAD",
		"desc": "+1 Bullet/Laser bounce, longer Napalm & explosive AoE blasts on kill!",
		"accent": Color(0.32, 1.0, 0.86, 1.0)
	},
	{
		"id": "armor_hull",
		"char_id": "",
		"max_stacks": 2,
		"badge": "HULL [STACKABLE]",
		"title": "REINFORCED PLATING",
		"desc": "+7 Max Core HP (+7 Reserve banked for [R] Supplement), and +14% movement speed!",
		"accent": Color(0.62, 0.96, 0.44, 1.0)
	},
	# --- HERO-EXCLUSIVE SPECIAL UPGRADES (3 PER CHARACTER) ---
	{
		"id": "gunner_gatling",
		"char_id": "gunner",
		"max_stacks": 1,
		"badge": "★ REX SPECIAL",
		"title": "GATLING OVERDRIVE",
		"desc": "+32% Fire Rate, -30% MP Cost, and every 3rd shot fires a free 3-bullet burst!",
		"accent": Color(0.28, 0.96, 1.0, 1.0)
	},
	{
		"id": "gunner_split_slug",
		"char_id": "gunner",
		"max_stacks": 1,
		"badge": "★ REX SPECIAL",
		"title": "FRACTURE SLUGS",
		"desc": "Ricochet bullets split into 2 twin shards upon their first wall or bumper bounce!",
		"accent": Color(1.0, 0.82, 0.26, 1.0)
	},
	{
		"id": "gunner_pierce_mag",
		"char_id": "gunner",
		"max_stacks": 1,
		"badge": "★ REX SPECIAL",
		"title": "RAILGUN SABOT",
		"desc": "Bullets pierce straight through 1 enemy (+25% damage) & refund +2 MP on hit!",
		"accent": Color(0.36, 1.0, 0.72, 1.0)
	},
	{
		"id": "laser_prism_split",
		"char_id": "laser",
		"max_stacks": 1,
		"badge": "★ NOVA SPECIAL",
		"title": "BIFROST REFRACTION",
		"desc": "Laser beams split into a second diverging rainbow beam on their first wall bounce!",
		"accent": Color(0.42, 1.0, 0.84, 1.0)
	},
	{
		"id": "laser_chain_arc",
		"char_id": "laser",
		"max_stacks": 1,
		"badge": "★ NOVA SPECIAL",
		"title": "TESLA ARC BEAM",
		"desc": "Enemies struck by your Laser arc chain-lightning to 2 nearby foes & restore +4 MP!",
		"accent": Color(0.48, 0.78, 1.0, 1.0)
	},
	{
		"id": "laser_nova_nodes",
		"char_id": "laser",
		"max_stacks": 1,
		"badge": "★ NOVA SPECIAL",
		"title": "PHOTON FLARE NODES",
		"desc": "Every Laser wall bounce detonates a 76px plasma blast dealing 24 AoE damage!",
		"accent": Color(1.0, 0.46, 0.88, 1.0)
	},
	{
		"id": "hook_whiplash",
		"char_id": "hook",
		"max_stacks": 1,
		"badge": "★ JAX SPECIAL",
		"title": "SEISMIC WHIPLASH",
		"desc": "Hook impacts unleash a 118px shockwave (36 dmg), refund 50% cooldown & +10 MP!",
		"accent": Color(1.0, 0.86, 0.24, 1.0)
	},
	{
		"id": "hook_barbed_net",
		"char_id": "hook",
		"max_stacks": 1,
		"badge": "★ JAX SPECIAL",
		"title": "TRIPLE HARPOON NET",
		"desc": "Launches 2 side harpoon claws alongside your main Chain Hook to yank crowds!",
		"accent": Color(1.0, 0.64, 0.22, 1.0)
	},
	{
		"id": "hook_vortex_spin",
		"char_id": "hook",
		"max_stacks": 1,
		"badge": "★ JAX SPECIAL",
		"title": "CYCLONE CHAIN FLAIL",
		"desc": "Firing or finishing a Hook Zip sweeps a 165px 360° chain-flail vortex around you!",
		"accent": Color(0.96, 0.92, 0.36, 1.0)
	},
	{
		"id": "molotov_cluster",
		"char_id": "molotov",
		"max_stacks": 1,
		"badge": "★ PYRO SPECIAL",
		"title": "CLUSTER FIREBOMBS",
		"desc": "Every shattering Molotov scatters 3 extra mini-napalm bomblets around impact!",
		"accent": Color(1.0, 0.54, 0.18, 1.0)
	},
	{
		"id": "molotov_blue_flame",
		"char_id": "molotov",
		"max_stacks": 1,
		"badge": "★ PYRO SPECIAL",
		"title": "BLUE THERMITE",
		"desc": "Blue pixel fire deals 1.65x burn, slows foes & restores +14 MP/s while you stand in it!",
		"accent": Color(0.28, 0.86, 1.0, 1.0)
	},
	{
		"id": "molotov_fire_trail",
		"char_id": "molotov",
		"max_stacks": 1,
		"badge": "★ PYRO SPECIAL",
		"title": "NITRO DASH TRAIL",
		"desc": "Dashes & bottles ignite blazing napalm pools directly along their path!",
		"accent": Color(1.0, 0.36, 0.26, 1.0)
	},
	{
		"id": "gauntlet_wave_blade",
		"char_id": "gauntlet",
		"max_stacks": 1,
		"badge": "★ AEGIS SPECIAL",
		"title": "TWIN AETHER BLADES",
		"desc": "Gauntlet swings launch +1 extra bouncing Crescent Wave Blade with +35% size & damage!",
		"accent": Color(0.80, 0.48, 1.0, 1.0)
	},
	{
		"id": "gauntlet_aegis_counter",
		"char_id": "gauntlet",
		"max_stacks": 1,
		"badge": "★ AEGIS SPECIAL",
		"title": "ROYAL AEGIS COUNTER",
		"desc": "Parrying any bolt triggers a 6-blade radial burst, brief invulnerability & +16 MP!",
		"accent": Color(1.0, 0.88, 0.32, 1.0)
	},
	{
		"id": "gauntlet_thunder_slam",
		"char_id": "gauntlet",
		"max_stacks": 1,
		"badge": "★ AEGIS SPECIAL",
		"title": "TEMPEST SLAM",
		"desc": "Every 3rd Gauntlet strike calls chain lightning onto 3 foes (32 dmg) & +12 MP!",
		"accent": Color(0.46, 0.94, 1.0, 1.0)
	},
	# --- INFINITE MODE EXCLUSIVE MYTHIC RARE UPGRADES (6 TOTAL) ---
	{
		"id": "mythic_omega_barrage",
		"char_id": "",
		"infinite_only": true,
		"rarity": "mythic",
		"max_stacks": 2,
		"badge": "✦ INFINITE MYTHIC ✦",
		"title": "OMEGA BARRAGE MATRIX",
		"desc": "RARE INFINITE AUGMENT: +2 Extra Projectiles per shot, -25% MP Cost & +22% Fire Rate!",
		"accent": Color(1.0, 0.86, 0.22, 1.0)
	},
	{
		"id": "mythic_chrono_parry",
		"char_id": "",
		"infinite_only": true,
		"rarity": "mythic",
		"max_stacks": 1,
		"badge": "✦ INFINITE MYTHIC ✦",
		"title": "CHRONO PARRY ENGINE",
		"desc": "RARE INFINITE AUGMENT: Parries freeze-slow all foes 1.6s, fire 4 counter-waves & +4 Reserve / +28 MP!",
		"accent": Color(0.38, 0.98, 1.0, 1.0)
	},
	{
		"id": "mythic_orb_mastery",
		"char_id": "",
		"infinite_only": true,
		"rarity": "mythic",
		"max_stacks": 1,
		"badge": "✦ INFINITE MYTHIC ✦",
		"title": "CELESTIAL ORB AEGIS",
		"desc": "RARE INFINITE AUGMENT: 100% Immune to Pellet Ball hurt! Ball hits bank +3 Reserve, +22 MP & MAX-charge Ball!",
		"accent": Color(0.44, 1.0, 0.78, 1.0)
	},
	{
		"id": "mythic_soul_overdrive",
		"char_id": "",
		"infinite_only": true,
		"rarity": "mythic",
		"max_stacks": 1,
		"badge": "✦ INFINITE MYTHIC ✦",
		"title": "ABYSSAL SOUL HARVESTER",
		"desc": "RARE INFINITE AUGMENT: Kills permanently grant +1 Max HP (+1 Reserve) & +2.5% Weapon Dmg (up to +50 HP)!",
		"accent": Color(1.0, 0.34, 0.68, 1.0)
	},
	{
		"id": "mythic_tri_star_orbs",
		"char_id": "",
		"infinite_only": true,
		"rarity": "mythic",
		"max_stacks": 1,
		"badge": "✦ INFINITE MYTHIC ✦",
		"title": "TRINITY COSMIC CORES",
		"desc": "RARE INFINITE AUGMENT: Deploys 2 permanent Magnetic Sub-Orbs & unlocks 8x COSMIC TIER (Max Knockback)!",
		"accent": Color(0.88, 0.50, 1.0, 1.0)
	},
	{
		"id": "mythic_phoenix_core",
		"char_id": "",
		"infinite_only": true,
		"rarity": "mythic",
		"max_stacks": 1,
		"badge": "✦ INFINITE MYTHIC ✦",
		"title": "PHOENIX REBOUND CORE",
		"desc": "RARE INFINITE AUGMENT: +10 Max HP (+10 Reserve), +55 Max MP & Cheat Death once per Boss Cycle!",
		"accent": Color(1.0, 0.56, 0.18, 1.0)
	}
]

const INFINITE_RIFT_LAYOUT: Dictionary = {
	"id": "singularity_rift",
	"index": 6,
	"title": "∞ // SINGULARITY RIFT",
	"subtitle": "Endless Abyss • Escalating Foes • -5 HP Ball Hurt • Mythic Augments",
	"enemies_desc": "All Hostiles, CHRONO REAPER & ARCHON ECLIPSE",
	"accent": Color(1.0, 0.38, 0.78, 1.0),
	"bg_color": Color(0.05, 0.02, 0.07, 1.0),
	"bumpers": [
		Vector2(-250.0, -135.0),
		Vector2(250.0, -135.0),
		Vector2(-250.0, 135.0),
		Vector2(250.0, 135.0),
		Vector2(0.0, 0.0)
	],
	"pillars": [
		Vector2(-400.0, 0.0),
		Vector2(400.0, 0.0)
	],
	"hazards": [
		{"pos": Vector2(0.0, -185.0), "radius": 54.0, "kind": "tesla"},
		{"pos": Vector2(-340.0, 165.0), "radius": 52.0, "kind": "void"},
		{"pos": Vector2(340.0, 165.0), "radius": 52.0, "kind": "void"}
	],
	"waves": []
}

const LEVELS: Array[Dictionary] = [
	{
		"id": "neon_lab",
		"index": 0,
		"title": "01 // NEON LAB",
		"subtitle": "Pinball bumpers & CYBER SENTINEL BOSS • 4 Waves",
		"enemies_desc": "Drones, Rushers, Bastions & CYBER SENTINEL",
		"accent": Color(0.22, 0.92, 1.0, 1.0),
		"bg_color": Color(0.03, 0.03, 0.07, 1.0),
		"bumpers": [
			Vector2(-280.0, -135.0),
			Vector2(280.0, -135.0),
			Vector2(-280.0, 135.0),
			Vector2(280.0, 135.0)
		],
		"pillars": [],
		"hazards": [],
		"waves": [
			[0, 0, 0, 1],
			[0, 0, 1, 1, 3],
			[0, 1, 2, 3, 4],
			[22, 1, 3]
		]
	},
	{
		"id": "molten_foundry",
		"index": 1,
		"title": "02 // MOLTEN FOUNDRY",
		"subtitle": "Lava pools, forge pillars & VULCAN BOSS • 5 Waves",
		"enemies_desc": "Cinder Bombers, Sawblades & VULCAN TITAN",
		"accent": Color(1.0, 0.52, 0.16, 1.0),
		"bg_color": Color(0.07, 0.03, 0.03, 1.0),
		"bumpers": [
			Vector2(0.0, -155.0),
			Vector2(0.0, 155.0),
			Vector2(-380.0, 0.0),
			Vector2(380.0, 0.0)
		],
		"pillars": [
			Vector2(-190.0, 0.0),
			Vector2(190.0, 0.0)
		],
		"hazards": [
			{"pos": Vector2(-320.0, -165.0), "radius": 58.0, "kind": "lava"},
			{"pos": Vector2(320.0, 165.0), "radius": 58.0, "kind": "lava"}
		],
		"waves": [
			[7, 7, 1, 0],
			[7, 8, 8, 0, 1],
			[7, 7, 8, 2, 3],
			[8, 8, 7, 7, 4, 2],
			[16, 7, 8]
		]
	},
	{
		"id": "cryo_vault",
		"index": 2,
		"title": "03 // CRYO VAULT",
		"subtitle": "Ice speed-rinks & GLACIER BOSS • 5 Waves",
		"enemies_desc": "Frost Liches, Prism Turrets & GLACIER MONARCH",
		"accent": Color(0.44, 0.98, 0.92, 1.0),
		"bg_color": Color(0.02, 0.05, 0.09, 1.0),
		"bumpers": [
			Vector2(-220.0, -140.0),
			Vector2(220.0, -140.0),
			Vector2(-220.0, 140.0),
			Vector2(220.0, 140.0),
			Vector2(0.0, 0.0)
		],
		"pillars": [
			Vector2(-390.0, -120.0),
			Vector2(390.0, -120.0),
			Vector2(-390.0, 120.0),
			Vector2(390.0, 120.0)
		],
		"hazards": [
			{"pos": Vector2(-240.0, 0.0), "radius": 74.0, "kind": "ice"},
			{"pos": Vector2(240.0, 0.0), "radius": 74.0, "kind": "ice"}
		],
		"waves": [
			[9, 9, 0, 1],
			[9, 10, 10, 3],
			[9, 9, 10, 4, 8],
			[10, 10, 9, 9, 14, 4],
			[18, 9, 10]
		]
	},
	{
		"id": "abyssal_core",
		"index": 3,
		"title": "04 // ABYSSAL CITADEL",
		"subtitle": "Gravity wells & OVERLORD AEGIS • 5 Waves",
		"enemies_desc": "Void Stalkers, Mirror Knights & OVERLORD AEGIS",
		"accent": Color(0.86, 0.36, 1.0, 1.0),
		"bg_color": Color(0.04, 0.02, 0.08, 1.0),
		"bumpers": [
			Vector2(-310.0, -145.0),
			Vector2(310.0, -145.0),
			Vector2(-310.0, 145.0),
			Vector2(310.0, 145.0)
		],
		"pillars": [
			Vector2(0.0, -165.0),
			Vector2(0.0, 165.0)
		],
		"hazards": [
			{"pos": Vector2(-210.0, 0.0), "radius": 62.0, "kind": "void"},
			{"pos": Vector2(210.0, 0.0), "radius": 62.0, "kind": "void"}
		],
		"waves": [
			[11, 11, 7, 9],
			[11, 8, 10, 14, 4],
			[11, 11, 14, 9, 7, 13],
			[11, 11, 14, 10, 15, 8],
			[6, 11, 11]
		]
	},
	{
		"id": "volt_reactor",
		"index": 4,
		"title": "05 // VOLT REACTOR",
		"subtitle": "Tesla MP coils & VOLT ARCHON BOSS • 5 Waves",
		"enemies_desc": "Storm Callers, Mana Leeches & VOLT ARCHON",
		"accent": Color(0.32, 1.0, 0.56, 1.0),
		"bg_color": Color(0.02, 0.06, 0.05, 1.0),
		"bumpers": [
			Vector2(-190.0, -135.0),
			Vector2(190.0, -135.0),
			Vector2(-190.0, 135.0),
			Vector2(190.0, 135.0),
			Vector2(0.0, 0.0)
		],
		"pillars": [
			Vector2(-360.0, -140.0),
			Vector2(360.0, -140.0),
			Vector2(-360.0, 140.0),
			Vector2(360.0, 140.0)
		],
		"hazards": [
			{"pos": Vector2(-390.0, 0.0), "radius": 64.0, "kind": "tesla"},
			{"pos": Vector2(390.0, 0.0), "radius": 64.0, "kind": "tesla"}
		],
		"waves": [
			[12, 12, 13, 13],
			[12, 12, 14, 8, 13],
			[12, 13, 13, 14, 10, 10],
			[12, 12, 14, 14, 15, 11],
			[19, 12, 13]
		]
	},
	{
		"id": "omega_sanctum",
		"index": 5,
		"title": "06 // OMEGA SANCTUM",
		"subtitle": "Astral core & SERAPH BOSS • 6 Waves",
		"enemies_desc": "Grav Weavers, All Elites & SERAPH OMEGA",
		"accent": Color(1.0, 0.84, 0.24, 1.0),
		"bg_color": Color(0.06, 0.04, 0.02, 1.0),
		"bumpers": [
			Vector2(-260.0, -145.0),
			Vector2(260.0, -145.0),
			Vector2(-260.0, 145.0),
			Vector2(260.0, 145.0),
			Vector2(-430.0, 0.0),
			Vector2(430.0, 0.0)
		],
		"pillars": [
			Vector2(-150.0, 0.0),
			Vector2(150.0, 0.0)
		],
		"hazards": [
			{"pos": Vector2(0.0, -175.0), "radius": 56.0, "kind": "tesla"},
			{"pos": Vector2(-360.0, 165.0), "radius": 52.0, "kind": "lava"},
			{"pos": Vector2(360.0, 165.0), "radius": 52.0, "kind": "void"}
		],
		"waves": [
			[12, 13, 14, 15],
			[11, 12, 13, 15, 8],
			[9, 10, 12, 14, 14, 15],
			[7, 8, 11, 12, 13, 15],
			[16, 12, 15],
			[17, 13, 15]
		]
	},
	{
		"id": "venom_biolab",
		"index": 7,
		"title": "07 // VENOM BIO-LAB",
		"subtitle": "Acid bio-vats, mutating broods & PLAGUE HYDRA • 5 Waves",
		"enemies_desc": "Splitters, Mites, Cinder Bombers & PLAGUE HYDRA",
		"accent": Color(0.56, 1.0, 0.22, 1.0),
		"bg_color": Color(0.03, 0.06, 0.02, 1.0),
		"bumpers": [
			Vector2(-245.0, -140.0),
			Vector2(245.0, -140.0),
			Vector2(-245.0, 140.0),
			Vector2(245.0, 140.0)
		],
		"pillars": [
			Vector2(0.0, -145.0),
			Vector2(0.0, 145.0)
		],
		"hazards": [
			{"pos": Vector2(-345.0, 0.0), "radius": 66.0, "kind": "acid"},
			{"pos": Vector2(345.0, 0.0), "radius": 66.0, "kind": "acid"}
		],
		"waves": [
			[3, 3, 5, 5, 1],
			[3, 3, 7, 4, 5],
			[3, 7, 7, 8, 2, 5],
			[3, 3, 7, 13, 14, 5],
			[24, 3, 3]
		]
	},
	{
		"id": "chrono_clockwork",
		"index": 8,
		"title": "08 // CHRONO CLOCKWORK",
		"subtitle": "Time-rift gears, haste wells & CHRONO REAPER • 5 Waves",
		"enemies_desc": "Void Stalkers, Sawblades, Mana Leeches & CHRONO REAPER",
		"accent": Color(1.0, 0.28, 0.56, 1.0),
		"bg_color": Color(0.07, 0.02, 0.04, 1.0),
		"bumpers": [
			Vector2(0.0, -160.0),
			Vector2(0.0, 160.0),
			Vector2(-360.0, 0.0),
			Vector2(360.0, 0.0),
			Vector2(0.0, 0.0)
		],
		"pillars": [
			Vector2(-220.0, -135.0),
			Vector2(220.0, -135.0),
			Vector2(-220.0, 135.0),
			Vector2(220.0, 135.0)
		],
		"hazards": [
			{"pos": Vector2(-210.0, 0.0), "radius": 62.0, "kind": "chrono"},
			{"pos": Vector2(210.0, 0.0), "radius": 62.0, "kind": "chrono"}
		],
		"waves": [
			[8, 8, 11, 1],
			[11, 11, 8, 13, 4],
			[8, 8, 11, 13, 10, 2],
			[11, 11, 8, 13, 14, 15],
			[20, 11, 8]
		]
	},
	{
		"id": "solar_citadel",
		"index": 9,
		"title": "09 // SOLAR CITADEL",
		"subtitle": "Heliostat mirrors, sun-cores & HELIOS PHOENIX • 5 Waves",
		"enemies_desc": "Prism Turrets, Cinder Bombers, Mirror Knights & HELIOS PHOENIX",
		"accent": Color(1.0, 0.68, 0.18, 1.0),
		"bg_color": Color(0.08, 0.04, 0.01, 1.0),
		"bumpers": [
			Vector2(-270.0, -145.0),
			Vector2(270.0, -145.0),
			Vector2(-270.0, 145.0),
			Vector2(270.0, 145.0),
			Vector2(-430.0, 0.0),
			Vector2(430.0, 0.0)
		],
		"pillars": [
			Vector2(-150.0, 0.0),
			Vector2(150.0, 0.0)
		],
		"hazards": [
			{"pos": Vector2(-335.0, -165.0), "radius": 54.0, "kind": "lava"},
			{"pos": Vector2(335.0, 165.0), "radius": 54.0, "kind": "lava"},
			{"pos": Vector2(0.0, -175.0), "radius": 56.0, "kind": "tesla"}
		],
		"waves": [
			[7, 10, 10, 1],
			[7, 7, 10, 14, 4],
			[10, 10, 7, 14, 12, 8],
			[14, 14, 10, 7, 12, 15],
			[25, 7, 10]
		]
	},
	{
		"id": "mirror_labyrinth",
		"index": 10,
		"title": "10 // MIRROR LABYRINTH",
		"subtitle": "Crystal ricochet hall, cryo lanes & ARCHON ECLIPSE • 6 Waves",
		"enemies_desc": "Mirror Knights, Frost Liches, Grav Weavers & ARCHON ECLIPSE",
		"accent": Color(0.76, 0.62, 1.0, 1.0),
		"bg_color": Color(0.04, 0.03, 0.09, 1.0),
		"bumpers": [
			Vector2(-205.0, -140.0),
			Vector2(205.0, -140.0),
			Vector2(-205.0, 140.0),
			Vector2(205.0, 140.0),
			Vector2(-425.0, 0.0),
			Vector2(425.0, 0.0)
		],
		"pillars": [
			Vector2(-355.0, -135.0),
			Vector2(355.0, -135.0),
			Vector2(-355.0, 135.0),
			Vector2(355.0, 135.0)
		],
		"hazards": [
			{"pos": Vector2(-245.0, 0.0), "radius": 68.0, "kind": "ice"},
			{"pos": Vector2(245.0, 0.0), "radius": 68.0, "kind": "ice"},
			{"pos": Vector2(0.0, -175.0), "radius": 54.0, "kind": "void"}
		],
		"waves": [
			[9, 10, 14, 4],
			[9, 10, 14, 15, 3],
			[10, 10, 14, 14, 9, 13],
			[14, 15, 15, 10, 11, 9],
			[18, 14, 10],
			[21, 14, 15]
		]
	},
	{
		"id": "abyssal_trench",
		"index": 11,
		"title": "11 // ABYSSAL TRENCH",
		"subtitle": "Bioluminescent whirlpools, cryo vents & ABYSSAL KRAKEN • 6 Waves",
		"enemies_desc": "Frost Liches, Storm Callers, Void Stalkers & ABYSSAL KRAKEN",
		"accent": Color(0.18, 0.96, 0.78, 1.0),
		"bg_color": Color(0.01, 0.05, 0.07, 1.0),
		"bumpers": [
			Vector2(-315.0, -140.0),
			Vector2(315.0, -140.0),
			Vector2(-315.0, 140.0),
			Vector2(315.0, 140.0)
		],
		"pillars": [
			Vector2(0.0, -165.0),
			Vector2(-255.0, 145.0),
			Vector2(255.0, 145.0)
		],
		"hazards": [
			{"pos": Vector2(-215.0, -25.0), "radius": 62.0, "kind": "void"},
			{"pos": Vector2(215.0, -25.0), "radius": 62.0, "kind": "void"},
			{"pos": Vector2(0.0, 175.0), "radius": 62.0, "kind": "ice"}
		],
		"waves": [
			[9, 11, 12, 13],
			[9, 9, 11, 12, 8],
			[11, 12, 12, 13, 15, 2],
			[9, 11, 12, 13, 14, 15],
			[19, 9, 11],
			[26, 11, 12]
		]
	},
	{
		"id": "astral_nexus",
		"index": 12,
		"title": "12 // ASTRAL NEXUS",
		"subtitle": "Cosmic starforge, chrono-tesla rifts & OBLIVION SOVEREIGN • 6 Waves",
		"enemies_desc": "All Apex Elites, Twin Raid Guards & OBLIVION SOVEREIGN",
		"accent": Color(1.0, 0.36, 0.88, 1.0),
		"bg_color": Color(0.05, 0.02, 0.08, 1.0),
		"bumpers": [
			Vector2(-265.0, -145.0),
			Vector2(265.0, -145.0),
			Vector2(-265.0, 145.0),
			Vector2(265.0, 145.0),
			Vector2(-435.0, 0.0),
			Vector2(435.0, 0.0)
		],
		"pillars": [
			Vector2(-180.0, 0.0),
			Vector2(180.0, 0.0)
		],
		"hazards": [
			{"pos": Vector2(0.0, -175.0), "radius": 58.0, "kind": "chrono"},
			{"pos": Vector2(-355.0, 165.0), "radius": 54.0, "kind": "tesla"},
			{"pos": Vector2(355.0, 165.0), "radius": 54.0, "kind": "void"}
		],
		"waves": [
			[11, 12, 14, 15],
			[7, 8, 10, 13, 14, 15],
			[9, 11, 12, 14, 15, 15],
			[10, 11, 12, 13, 14, 15],
			[20, 14, 15],
			[23, 11, 15]
		]
	}
]

var selected_character_idx: int = 0
var selected_level_idx: int = 0
var infinite_mode: bool = false
var infinite_best_wave: int = 0
var infinite_best_score: int = 0
var carry_over_run: bool = false
var carried_score: int = 0
var carried_upgrades: Array[String] = []

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS

func get_selected_character() -> Dictionary:
	return CHARACTERS[clampi(selected_character_idx, 0, CHARACTERS.size() - 1)]

func get_selected_level() -> Dictionary:
	if infinite_mode:
		return INFINITE_RIFT_LAYOUT
	return LEVELS[clampi(selected_level_idx, 0, LEVELS.size() - 1)]

func get_infinite_arena_layout(wave_num: int) -> Dictionary:
	var cycle: int = int(float(maxi(0, wave_num - 1)) / 3.0) % (LEVELS.size() + 1)
	if cycle == 0:
		return INFINITE_RIFT_LAYOUT
	var base_lvl: Dictionary = LEVELS[clampi(cycle - 1, 0, LEVELS.size() - 1)].duplicate()
	base_lvl["title"] = "∞ ABYSS // " + str(base_lvl.get("title", "RIFT")).substr(6)
	return base_lvl

func start_fresh_campaign(char_idx: int, level_idx: int) -> void:
	selected_character_idx = clampi(char_idx, 0, CHARACTERS.size() - 1)
	selected_level_idx = clampi(level_idx, 0, LEVELS.size() - 1)
	infinite_mode = false
	carry_over_run = false
	carried_score = 0
	carried_upgrades.clear()

func start_infinite_run(char_idx: int) -> void:
	selected_character_idx = clampi(char_idx, 0, CHARACTERS.size() - 1)
	infinite_mode = true
	carry_over_run = false
	carried_score = 0
	carried_upgrades.clear()

func record_infinite_stats(wave_reached: int, final_score: int) -> void:
	infinite_best_wave = maxi(infinite_best_wave, wave_reached)
	infinite_best_score = maxi(infinite_best_score, final_score)

func advance_to_next_level(current_score: int, upgrades: Array[String]) -> bool:
	if infinite_mode:
		return false
	if selected_level_idx + 1 >= LEVELS.size():
		return false
	selected_level_idx += 1
	carry_over_run = true
	carried_score = current_score
	carried_upgrades = upgrades.duplicate()
	return true
