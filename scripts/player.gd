extends CharacterBody2D

signal health_changed(current_hp: float, rally_hp: float, max_hp: float)
signal mp_changed(current_mp: float, max_mp: float)
signal overcharge_changed(current_charge: float, max_charge: float)
signal died()
signal parry_succeeded(world_pos: Vector2, new_combo: int)
signal wall_rebound_triggered(world_pos: Vector2)
signal nova_unleashed(world_pos: Vector2)
signal weapon_enemy_hit(world_pos: Vector2, damage: float, killed: bool)

const PLAYER_RADIUS: float = 15.0
const BASE_MOVE_SPEED: float = 325.0
const ACCEL: float = 2600.0
const FRICTION: float = 2300.0
const DASH_SPEED: float = 810.0
const REPULSE_BASE_RANGE: float = 96.0
const MAX_OVERCHARGE: float = 100.0
const SUPPLEMENT_MP_COST: float = 24.0
const SUPPLEMENT_COOLDOWN: float = 2.6

@onready var collision_shape: CollisionShape2D = $CollisionShape2D
@onready var dash_trail: Line2D = $DashTrail
@onready var recall_tether: Line2D = $RecallTether
@onready var shadow_sprite: Sprite2D = $ShadowSprite
@onready var body_sprite: Sprite2D = $BodySprite
@onready var gauntlet_sprite: Sprite2D = $GauntletSprite
@onready var slash_sprite: Sprite2D = $SlashSprite
@onready var repulse_area: Area2D = $RepulseArea
@onready var repulse_shape: CollisionShape2D = $RepulseArea/CollisionShape2D
@onready var dash_cooldown_timer: Timer = $DashCooldownTimer
@onready var invuln_timer: Timer = $InvulnTimer

var character_id: String = "gunner"
var proj_container: Node2D = null
var effects_container: Node2D = null

# Core Integrity lowered by 80% across all characters (19..26 HP)
var base_max_hp: float = 22.0
var base_max_mp: float = 100.0
var base_mp_cost: float = 5.5
var base_mp_regen: float = 13.5
var base_speed_mult: float = 1.02
var base_weapon_cooldown: float = 0.15

var max_hp: float = 22.0
var current_hp: float = 22.0
var rally_hp: float = 0.0
var max_mp: float = 100.0
var current_mp: float = 100.0
var overcharge: float = 25.0
var total_hp_bounced_back: float = 0.0
var controls_enabled: bool = true

# Universal & Stackable Upgrades
var upg_multi_shot_stacks: int = 0
var upg_mana_reactor_stacks: int = 0
var upg_ricochet_plus_stacks: int = 0
var upg_spell_amp: bool = false
var upg_orb_pad: bool = false
var upg_magnetic: bool = false
var upg_shock_dash: bool = false
var upg_vampiric: bool = false
var upg_wide_arc: bool = false
var upg_aftershock: bool = false
var speed_mult: float = 1.02

# Hero-Exclusive Special Upgrades
var upg_gunner_gatling: bool = false
var upg_gunner_split_slug: bool = false
var upg_gunner_pierce_mag: bool = false

var upg_laser_prism_split: bool = false
var upg_laser_chain_arc: bool = false
var upg_laser_nova_nodes: bool = false

var upg_hook_whiplash: bool = false
var upg_hook_barbed_net: bool = false
var upg_hook_vortex_spin: bool = false

var upg_molotov_cluster: bool = false
var upg_molotov_blue_flame: bool = false
var upg_molotov_fire_trail: bool = false

var upg_gauntlet_wave_blade: bool = false
var upg_gauntlet_aegis_counter: bool = false
var upg_gauntlet_thunder_slam: bool = false

# Infinite-Mode Mythic Rare Upgrades
var upg_mythic_omega_barrage_stacks: int = 0
var upg_mythic_chrono_parry: bool = false
var upg_mythic_orb_mastery: bool = false
var upg_mythic_soul_overdrive: bool = false
var upg_mythic_phoenix_core: bool = false
var _soul_stacks: int = 0
var _phoenix_ready: bool = false

var _shot_counter: int = 0
var _low_mp_notice_cd: float = 0.0
var _supplement_cd: float = 0.0
var _dash_trail_pool_cd: float = 0.0
var _is_recalling_orb: bool = false
var _recall_safe_timer: float = 0.0

var _frames: Array[ImageTexture] = []
var _anim_clock: float = 0.0
var _aim_dir: Vector2 = Vector2.UP
var _dash_timer: float = 0.0
var _dash_vel: Vector2 = Vector2.ZERO
var _dash_can_rebound: bool = false
var _can_dash: bool = true
var _invulnerable: bool = false
var _is_dead: bool = false

var _pellet_timer: float = 0.0
var _pellet_vel: Vector2 = Vector2.ZERO

var _active_hook: Node2D = null
var _hook_zip_active: bool = false
var _hook_zip_target: Vector2 = Vector2.ZERO
var _ice_glide_timer: float = 0.0
var _chill_timer: float = 0.0
var _hazard_burn_cd: float = 0.0

var _repulse_cooldown: float = 0.0
var _slash_anim_timer: float = 0.0
var _slash_dir: Vector2 = Vector2.UP
var _rally_hold_timer: float = 0.0
var _parry_combo: int = 0
var _pulse_clock: float = 0.0

func _ready() -> void:
	add_to_group("player")
	z_index = 10
	collision_layer = 2
	collision_mask = 5

	if collision_shape.shape == null:
		var circle: CircleShape2D = CircleShape2D.new()
		circle.radius = PLAYER_RADIUS
		collision_shape.shape = circle

	repulse_area.collision_layer = 0
	repulse_area.collision_mask = 28
	repulse_area.monitoring = true
	repulse_area.monitorable = false
	if repulse_shape.shape == null:
		var r_circle: CircleShape2D = CircleShape2D.new()
		r_circle.radius = REPULSE_BASE_RANGE * 1.45
		repulse_shape.shape = r_circle

	if not dash_cooldown_timer.timeout.is_connected(_on_dash_cooldown_timeout):
		dash_cooldown_timer.timeout.connect(_on_dash_cooldown_timeout)
	dash_cooldown_timer.one_shot = true
	dash_cooldown_timer.wait_time = 0.78

	if not invuln_timer.timeout.is_connected(_on_invuln_timeout):
		invuln_timer.timeout.connect(_on_invuln_timeout)
	invuln_timer.one_shot = true
	invuln_timer.wait_time = 0.52

	_build_visuals()
	health_changed.emit(current_hp, rally_hp, max_hp)
	mp_changed.emit(current_mp, max_mp)
	overcharge_changed.emit(overcharge, MAX_OVERCHARGE)

func _build_visuals() -> void:
	_frames = PixelArt.get_character_frames(character_id)
	shadow_sprite.texture = PixelArt.get_shadow_tex(16)
	shadow_sprite.position = Vector2(0.0, 15.0)
	if _frames.size() > 0:
		body_sprite.texture = _frames[0]
	gauntlet_sprite.texture = PixelArt.get_weapon_held_tex(character_id, false)
	slash_sprite.texture = PixelArt.get_slash_wave_tex(false)
	slash_sprite.visible = false

	var add_mat: CanvasItemMaterial = CanvasItemMaterial.new()
	add_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	slash_sprite.material = add_mat

	dash_trail.top_level = true
	dash_trail.global_position = Vector2.ZERO
	dash_trail.width = 14.0
	dash_trail.default_color = Color(0.18, 0.92, 1.0, 0.50)
	dash_trail.material = add_mat
	var curve: Curve = Curve.new()
	curve.add_point(Vector2(0.0, 0.0))
	curve.add_point(Vector2(1.0, 1.0))
	dash_trail.width_curve = curve

	recall_tether.top_level = true
	recall_tether.global_position = Vector2.ZERO
	recall_tether.width = 3.0
	recall_tether.default_color = Color(0.35, 0.95, 1.0, 0.0)
	recall_tether.material = add_mat

func configure_character(char_dict: Dictionary, keep_upgrades: Array[String] = []) -> void:
	character_id = str(char_dict.get("id", "gunner"))
	base_max_hp = float(char_dict.get("hp", 34.0))
	base_max_mp = float(char_dict.get("mp", 100.0))
	base_mp_cost = float(char_dict.get("mp_cost", 6.0))
	base_mp_regen = float(char_dict.get("mp_regen", 13.5))
	base_speed_mult = float(char_dict.get("speed_mult", 1.0))
	base_weapon_cooldown = float(char_dict.get("cooldown", 0.20))

	_frames = PixelArt.get_character_frames(character_id)
	if _frames.size() > 0 and body_sprite != null:
		body_sprite.texture = _frames[0]
	if gauntlet_sprite != null:
		gauntlet_sprite.texture = PixelArt.get_weapon_held_tex(character_id, false)

	reset_player(global_position)
	for upg_id: String in keep_upgrades:
		apply_upgrade(upg_id)
	current_hp = max_hp
	current_mp = max_mp
	health_changed.emit(current_hp, rally_hp, max_hp)
	mp_changed.emit(current_mp, max_mp)

func reset_player(spawn_pos: Vector2) -> void:
	global_position = spawn_pos
	velocity = Vector2.ZERO
	_dash_vel = Vector2.ZERO
	_dash_timer = 0.0
	_pellet_vel = Vector2.ZERO
	_pellet_timer = 0.0
	_can_dash = true
	_invulnerable = false
	_is_dead = false
	_hook_zip_active = false
	_ice_glide_timer = 0.0
	_chill_timer = 0.0
	_hazard_burn_cd = 0.0
	_low_mp_notice_cd = 0.0
	_supplement_cd = 0.0
	_dash_trail_pool_cd = 0.0
	_is_recalling_orb = false
	_recall_safe_timer = 0.0
	_shot_counter = 0
	if is_instance_valid(_active_hook):
		_active_hook.queue_free()
	_active_hook = null
	controls_enabled = true
	visible = true

	max_hp = base_max_hp
	current_hp = max_hp
	rally_hp = 0.0
	max_mp = base_max_mp
	current_mp = max_mp
	overcharge = 25.0
	total_hp_bounced_back = 0.0
	_parry_combo = 0

	upg_multi_shot_stacks = 0
	upg_mana_reactor_stacks = 0
	upg_ricochet_plus_stacks = 0
	upg_spell_amp = false
	upg_orb_pad = false
	upg_magnetic = false
	upg_shock_dash = false
	upg_vampiric = false
	upg_wide_arc = false
	upg_aftershock = false
	speed_mult = base_speed_mult

	upg_gunner_gatling = false
	upg_gunner_split_slug = false
	upg_gunner_pierce_mag = false
	upg_laser_prism_split = false
	upg_laser_chain_arc = false
	upg_laser_nova_nodes = false
	upg_hook_whiplash = false
	upg_hook_barbed_net = false
	upg_hook_vortex_spin = false
	upg_molotov_cluster = false
	upg_molotov_blue_flame = false
	upg_molotov_fire_trail = false
	upg_gauntlet_wave_blade = false
	upg_gauntlet_aegis_counter = false
	upg_gauntlet_thunder_slam = false

	upg_mythic_omega_barrage_stacks = 0
	upg_mythic_chrono_parry = false
	upg_mythic_orb_mastery = false
	upg_mythic_soul_overdrive = false
	upg_mythic_phoenix_core = false
	_soul_stacks = 0
	_phoenix_ready = false

	dash_trail.clear_points()
	recall_tether.clear_points()
	slash_sprite.visible = false
	GameFeel.set_base_tint(Color(0.95, 0.97, 1.0, 1.0))
	health_changed.emit(current_hp, rally_hp, max_hp)
	mp_changed.emit(current_mp, max_mp)
	overcharge_changed.emit(overcharge, MAX_OVERCHARGE)

func apply_upgrade(upgrade_id: String) -> void:
	match upgrade_id:
		"multi_shot":
			upg_multi_shot_stacks = mini(upg_multi_shot_stacks + 1, 3)
		"mana_reactor":
			upg_mana_reactor_stacks = mini(upg_mana_reactor_stacks + 1, 3)
			max_mp += 40.0
			current_mp = max_mp
			mp_changed.emit(current_mp, max_mp)
		"ricochet_plus":
			upg_ricochet_plus_stacks = mini(upg_ricochet_plus_stacks + 1, 3)
		"spell_amp":
			upg_spell_amp = true
		"orb_pad":
			upg_orb_pad = true
		"magnetic":
			upg_magnetic = true
		"shock_dash":
			upg_shock_dash = true
		"vampiric":
			upg_vampiric = true
		"wide_arc":
			upg_wide_arc = true
		"aftershock":
			upg_aftershock = true
		"armor_hull":
			max_hp += 7.0
			speed_mult = minf(speed_mult + 0.14, 1.60)
			bank_rally_reserve(7.0)
			health_changed.emit(current_hp, rally_hp, max_hp)
		"gunner_gatling":
			upg_gunner_gatling = true
		"gunner_split_slug":
			upg_gunner_split_slug = true
		"gunner_pierce_mag":
			upg_gunner_pierce_mag = true
		"laser_prism_split":
			upg_laser_prism_split = true
		"laser_chain_arc":
			upg_laser_chain_arc = true
		"laser_nova_nodes":
			upg_laser_nova_nodes = true
		"hook_whiplash":
			upg_hook_whiplash = true
		"hook_barbed_net":
			upg_hook_barbed_net = true
		"hook_vortex_spin":
			upg_hook_vortex_spin = true
		"molotov_cluster":
			upg_molotov_cluster = true
		"molotov_blue_flame":
			upg_molotov_blue_flame = true
		"molotov_fire_trail":
			upg_molotov_fire_trail = true
		"gauntlet_wave_blade":
			upg_gauntlet_wave_blade = true
		"gauntlet_aegis_counter":
			upg_gauntlet_aegis_counter = true
		"gauntlet_thunder_slam":
			upg_gauntlet_thunder_slam = true
		"mythic_omega_barrage":
			upg_mythic_omega_barrage_stacks = mini(upg_mythic_omega_barrage_stacks + 1, 2)
		"mythic_chrono_parry":
			upg_mythic_chrono_parry = true
		"mythic_orb_mastery":
			upg_mythic_orb_mastery = true
		"mythic_soul_overdrive":
			upg_mythic_soul_overdrive = true
		"mythic_tri_star_orbs":
			upg_magnetic = true
		"mythic_phoenix_core":
			upg_mythic_phoenix_core = true
			_phoenix_ready = true
			max_hp += 10.0
			bank_rally_reserve(10.0)
			max_mp += 55.0
			current_mp = max_mp
			health_changed.emit(current_hp, rally_hp, max_hp)
			mp_changed.emit(current_mp, max_mp)

func register_soul_kill() -> void:
	if _is_dead or not upg_mythic_soul_overdrive:
		return
	if _soul_stacks < 50:
		_soul_stacks += 1
		max_hp += 1.0
		bank_rally_reserve(1.5)
		health_changed.emit(current_hp, rally_hp, max_hp)
		if _soul_stacks % 5 == 0:
			GameFeel.spawn_floating_text(global_position + Vector2(0.0, -26.0), "SOUL +%d MAX HP! [R]" % _soul_stacks, Color(1.0, 0.42, 0.76, 1.0), 14)
	else:
		bank_rally_reserve(1.0)
	restore_mp(6.0)

func recharge_phoenix_core() -> void:
	if upg_mythic_phoenix_core and not _phoenix_ready:
		_phoenix_ready = true
		GameFeel.spawn_floating_text(global_position + Vector2(0.0, -28.0), "PHOENIX CORE READY!", Color(1.0, 0.68, 0.22, 1.0), 16)

func _try_phoenix_rebirth() -> bool:
	if not upg_mythic_phoenix_core or not _phoenix_ready:
		return false
	_phoenix_ready = false
	current_hp = 1.0
	rally_hp = maxf(0.0, max_hp - current_hp)
	_rally_hold_timer = 5.0
	current_mp = max_mp
	_invulnerable = true
	invuln_timer.start(1.85)
	GameFeel.play_phoenix_revive()
	GameFeel.spawn_floating_text(global_position + Vector2(0.0, -34.0), "PHOENIX SAVE! PRESS [R] TO SUPPLEMENT!", Color(1.0, 0.72, 0.20, 1.0), 18)
	_unleash_kinetic_nova()
	health_changed.emit(current_hp, rally_hp, max_hp)
	mp_changed.emit(current_mp, max_mp)
	return true

func _trigger_chrono_parry_burst(origin_pos: Vector2) -> void:
	bank_rally_reserve(4.0)
	restore_mp(28.0)
	GameFeel.spawn_shockwave(origin_pos, 240.0, Color(0.38, 0.98, 1.0, 0.95), 0.30, 4.5)
	for en: Node in get_tree().get_nodes_in_group("enemies"):
		if is_instance_valid(en) and en.has_method("apply_slow"):
			en.call("apply_slow", 1.6)
	if proj_container != null:
		for q_i: int in range(4):
			var c_dir: Vector2 = Vector2.from_angle(float(q_i) * (PI * 0.5) + _aim_dir.angle())
			WeaponEntities.spawn_crescent_wave(proj_container, self, origin_pos + c_dir * 18.0, c_dir, 26.0, 2, upg_aftershock, 1.1, 1.15)

func bank_rally_reserve(amount: float) -> void:
	if _is_dead or amount <= 0.0:
		return
	var missing: float = maxf(0.0, max_hp - current_hp)
	if missing <= 0.01:
		return
	rally_hp = minf(missing, rally_hp + amount)
	_rally_hold_timer = maxf(_rally_hold_timer, 3.2 if upg_vampiric else 2.4)
	health_changed.emit(current_hp, rally_hp, max_hp)

func bank_repair_pickup(amount: float) -> void:
	if _is_dead:
		return
	restore_mp(16.0)
	bank_rally_reserve(amount)
	GameFeel.spawn_floating_text(global_position + Vector2(0.0, -24.0), "+%d RESERVE — PRESS [R]!" % int(round(amount)), Color(0.35, 1.0, 0.68, 1.0), 15)

func heal_direct(amount: float) -> void:
	# Automatic Core Integrity recovery is disabled; bank into Reserve for [R] Core Supplement instead.
	bank_rally_reserve(amount)

func get_supplement_mp_cost() -> float:
	return 16.0 if upg_vampiric else SUPPLEMENT_MP_COST

func get_supplement_cooldown_left() -> float:
	return _supplement_cd

func _try_supplement_core() -> void:
	if _is_dead or not controls_enabled:
		return
	if current_hp >= max_hp - 0.05:
		GameFeel.spawn_floating_text(global_position + Vector2(0.0, -24.0), "CORE INTEGRITY FULL!", Color(0.35, 1.0, 0.86, 1.0), 14)
		return
	if _supplement_cd > 0.0:
		GameFeel.spawn_floating_text(global_position + Vector2(0.0, -24.0), "SUPPLEMENT CD %.1fs" % _supplement_cd, Color(0.68, 0.86, 1.0, 1.0), 14)
		return
	var mp_req: float = get_supplement_mp_cost()
	if current_mp < mp_req:
		GameFeel.play_low_mp()
		GameFeel.spawn_floating_text(global_position + Vector2(0.0, -26.0), "NEED %d MP FOR [R] SUPPLEMENT!" % int(round(mp_req)), Color(1.0, 0.58, 0.30, 1.0), 14)
		return

	current_mp = maxf(0.0, current_mp - mp_req)
	_supplement_cd = 1.6 if upg_vampiric else SUPPLEMENT_COOLDOWN

	var base_supp: float = 8.0 if upg_vampiric else 5.0
	var reserve_used: float = rally_hp
	var raw_heal: float = base_supp + reserve_used
	var actual_heal: float = minf(max_hp - current_hp, raw_heal)
	current_hp = minf(max_hp, current_hp + actual_heal)
	rally_hp = maxf(0.0, maxf(0.0, rally_hp - reserve_used))
	rally_hp = minf(rally_hp, max_hp - current_hp)
	total_hp_bounced_back += actual_heal

	_invulnerable = true
	invuln_timer.start(maxf(invuln_timer.time_left, 0.28))
	if not is_critical_overdrive():
		GameFeel.set_base_tint(Color(0.95, 0.97, 1.0, 1.0))

	GameFeel.play_rally_heal()
	GameFeel.add_shake(0.16, 0.012, Color(0.24, 1.0, 0.72, 0.22))
	GameFeel.spawn_shockwave(global_position, 118.0, Color(0.24, 1.0, 0.72, 0.95), 0.28, 4.5)
	GameFeel.spawn_burst(global_position, Color(0.35, 1.0, 0.68, 1.0), 18, 1.05, "plus")
	GameFeel.spawn_floating_text(global_position + Vector2(0.0, -28.0), "+%d HP CORE SUPPLEMENT!" % maxi(1, int(round(actual_heal))), Color(0.32, 1.0, 0.72, 1.0), 17)

	mp_changed.emit(current_mp, max_mp)
	health_changed.emit(current_hp, rally_hp, max_hp)

func restore_mp(amount: float) -> void:
	if _is_dead or amount <= 0.0:
		return
	current_mp = clampf(current_mp + amount, 0.0, max_mp)
	mp_changed.emit(current_mp, max_mp)

func drain_mp(amount: float) -> void:
	if _is_dead or amount <= 0.0:
		return
	current_mp = clampf(current_mp - amount, 0.0, max_mp)
	GameFeel.spawn_floating_text(global_position + Vector2(0.0, -24.0), "-%d MP!" % int(round(amount)), Color(0.48, 0.68, 1.0, 1.0), 14)
	mp_changed.emit(current_mp, max_mp)

func reduce_weapon_cooldown(fraction: float) -> void:
	_repulse_cooldown *= clampf(1.0 - fraction, 0.1, 1.0)

func add_overcharge(amount: float) -> void:
	if _is_dead or amount <= 0.0:
		return
	var prev: float = overcharge
	overcharge = clampf(overcharge + amount, 0.0, MAX_OVERCHARGE)
	if prev < MAX_OVERCHARGE and overcharge >= MAX_OVERCHARGE:
		GameFeel.spawn_floating_text(global_position + Vector2(0.0, -28.0), "[Q] NOVA READY!", Color(1.0, 0.90, 0.28, 1.0), 17)
	overcharge_changed.emit(overcharge, MAX_OVERCHARGE)

func apply_ice_glide(duration: float = 0.25) -> void:
	_ice_glide_timer = maxf(_ice_glide_timer, duration)

func apply_chill(duration: float = 1.35) -> void:
	if _is_dead:
		return
	var was_chilled: bool = _chill_timer > 0.1
	_chill_timer = maxf(_chill_timer, duration)
	if not was_chilled:
		GameFeel.spawn_floating_text(global_position + Vector2(0.0, -24.0), "CHILLED!", Color(0.45, 0.94, 1.0, 1.0), 14)
		GameFeel.spawn_burst(global_position, Color(0.55, 0.96, 1.0, 1.0), 8, 0.75, "star")

func apply_hazard_burn(dmg: float) -> void:
	if _is_dead or _invulnerable or _dash_timer > 0.0 or _hook_zip_active or not controls_enabled:
		return
	if _hazard_burn_cd > 0.0:
		return
	_hazard_burn_cd = 0.68
	take_damage(dmg, -velocity.normalized() if velocity.length_squared() > 4.0 else Vector2.UP)

func is_recalling_orb_safe() -> bool:
	return _is_recalling_orb or _recall_safe_timer > 0.0 or Input.is_action_pressed("recall")

func take_orb_pellet_hit(dmg: float, knock_dir: Vector2, orb_tier: int) -> void:
	if _is_dead or _dash_timer > 0.0 or _hook_zip_active or not controls_enabled:
		return
	if is_recalling_orb_safe():
		return

	if upg_mythic_orb_mastery:
		bank_rally_reserve(3.0)
		restore_mp(22.0)
		add_overcharge(14.0)
		apply_ice_glide(0.45)
		var target_dir: Vector2 = _aim_dir
		var nearest_d: float = 9999.0
		for en_n: Node in get_tree().get_nodes_in_group("enemies"):
			if is_instance_valid(en_n):
				var e2d: Node2D = en_n as Node2D
				if e2d != null:
					var d_e: float = e2d.global_position.distance_to(global_position)
					if d_e < nearest_d:
						nearest_d = d_e
						target_dir = (e2d.global_position - global_position).normalized()
		for orb_n: Node in get_tree().get_nodes_in_group("kinetic_orb"):
			if is_instance_valid(orb_n):
				if orb_n.has_method("force_max_overcharge"):
					orb_n.call("force_max_overcharge")
				if orb_n.has_method("repulse_smash"):
					orb_n.call("repulse_smash", target_dir, 2)
		GameFeel.play_parry(2)
		GameFeel.spawn_floating_text(global_position + Vector2(0.0, -26.0), "CELESTIAL AEGIS! +3 RSV [R]", Color(0.44, 1.0, 0.80, 1.0), 16)
		return

	var clean_knock: Vector2 = knock_dir.normalized() if knock_dir.length_squared() > 0.001 else Vector2.DOWN
	var knock_speed: float = 540.0 + float(clampi(orb_tier, 1, 8)) * 45.0
	_pellet_vel = clean_knock * knock_speed
	_pellet_timer = 0.19
	velocity = _pellet_vel

	var final_loss: float = maxf(2.0, roundf(dmg * 0.40)) if upg_orb_pad else dmg
	if upg_orb_pad:
		restore_mp(22.0)
		apply_ice_glide(0.55)
		GameFeel.spawn_floating_text(global_position + Vector2(0.0, -24.0), "-%d HP // +22 MP ABSORBED!" % int(round(final_loss)), Color(0.42, 1.0, 0.86, 1.0), 15)
	else:
		GameFeel.spawn_floating_text(global_position + Vector2(0.0, -24.0), "-%d HP PELLET!" % int(round(final_loss)), Color(1.0, 0.56, 0.18, 1.0), 16)

	var actual_loss: float = minf(current_hp, final_loss)
	current_hp = maxf(0.0, current_hp - final_loss)
	if current_hp <= 0.0:
		if _try_phoenix_rebirth():
			return
		_trigger_player_death()
		return

	var conv_rate: float = 1.0 if upg_vampiric else 0.80
	rally_hp = minf(max_hp - current_hp, rally_hp + actual_loss * conv_rate)
	_rally_hold_timer = maxf(_rally_hold_timer, 1.9)
	if is_critical_overdrive():
		GameFeel.set_base_tint(Color(1.0, 0.92, 0.95, 1.0))
	GameFeel.hit_stop(0.038, 0.05)
	GameFeel.add_shake(0.28, 0.018, Color(1.0, 0.48, 0.16, 0.28))
	health_changed.emit(current_hp, rally_hp, max_hp)

func begin_hook_zip(target_pos: Vector2, grant_invuln: bool = true) -> void:
	if _is_dead:
		return
	_hook_zip_active = true
	_hook_zip_target = target_pos
	_dash_timer = 0.0
	_pellet_timer = 0.0
	if grant_invuln:
		_invulnerable = true
		invuln_timer.start(0.42)
	GameFeel.play_dash(true)

func notify_weapon_hit(world_pos: Vector2, damage: float, killed: bool) -> void:
	if _is_dead:
		return
	add_overcharge(7.5 if killed else 3.2)
	if killed:
		bank_rally_reserve(1.0)
		restore_mp(3.5)
	weapon_enemy_hit.emit(world_pos, damage, killed)

func notify_remote_parry(world_pos: Vector2) -> void:
	if _is_dead:
		return
	_parry_combo += 1
	add_overcharge(18.0)
	bank_rally_reserve(4.5 if upg_vampiric else 2.0)
	restore_mp(20.0 if upg_vampiric else 12.0)
	if upg_gauntlet_aegis_counter:
		_trigger_royal_aegis_counter(world_pos)
	if upg_mythic_chrono_parry:
		_trigger_chrono_parry_burst(world_pos)
	GameFeel.play_parry(_parry_combo)
	GameFeel.spawn_burst(world_pos, Color(0.3, 1.0, 0.88, 1.0), 14, 1.05, "star")
	GameFeel.spawn_floating_text(world_pos, "SHOT PARRY! x%d" % _parry_combo, Color(0.32, 1.0, 0.90, 1.0), 16)
	parry_succeeded.emit(world_pos, _parry_combo)

func is_critical_overdrive() -> bool:
	return current_hp > 0.0 and current_hp <= max_hp * 0.30

func _get_effective_mp_cost() -> float:
	var cost: float = base_mp_cost + (2.5 if upg_spell_amp else 0.0)
	if upg_mana_reactor_stacks > 0:
		cost *= pow(0.82, float(upg_mana_reactor_stacks))
	if upg_mythic_omega_barrage_stacks > 0:
		cost *= pow(0.75, float(upg_mythic_omega_barrage_stacks))
	if character_id == "gunner" and upg_gunner_gatling:
		cost *= 0.70
	return maxf(1.2, cost)

func _physics_process(delta: float) -> void:
	if _is_dead:
		return

	_pulse_clock += delta
	_repulse_cooldown = maxf(0.0, _repulse_cooldown - delta)
	_slash_anim_timer = maxf(0.0, _slash_anim_timer - delta)
	_ice_glide_timer = maxf(0.0, _ice_glide_timer - delta)
	_chill_timer = maxf(0.0, _chill_timer - delta)
	_hazard_burn_cd = maxf(0.0, _hazard_burn_cd - delta)
	_low_mp_notice_cd = maxf(0.0, _low_mp_notice_cd - delta)
	_supplement_cd = maxf(0.0, _supplement_cd - delta)
	_dash_trail_pool_cd = maxf(0.0, _dash_trail_pool_cd - delta)
	_recall_safe_timer = maxf(0.0, _recall_safe_timer - delta)
	_update_rally_decay(delta)

	if current_mp < max_mp:
		var regen_rate: float = base_mp_regen * (1.0 + 0.45 * float(upg_mana_reactor_stacks))
		if is_critical_overdrive():
			regen_rate *= 1.25
		current_mp = minf(max_mp, current_mp + regen_rate * delta)
		mp_changed.emit(current_mp, max_mp)

	if controls_enabled:
		_update_aim()
		_handle_combat_inputs(delta)

	var moving_now: bool = false
	if _hook_zip_active:
		var to_zip: Vector2 = _hook_zip_target - global_position
		var dist_z: float = to_zip.length()
		if dist_z <= 22.0:
			_finish_hook_zip()
		else:
			velocity = (to_zip / dist_z) * 1080.0
			var z_col: KinematicCollision2D = move_and_collide(velocity * delta)
			if z_col != null:
				var z_obj: Object = z_col.get_collider()
				if z_obj != null and z_obj.is_in_group("enemies") and z_obj.has_method("take_kinetic_hit"):
					z_obj.call("take_kinetic_hit", 28.0, velocity.normalized() * 520.0, 3, true)
				_finish_hook_zip()
	elif _dash_timer > 0.0:
		_dash_timer -= delta
		velocity = _dash_vel
		if upg_molotov_fire_trail and is_instance_valid(effects_container) and _dash_trail_pool_cd <= 0.0:
			_dash_trail_pool_cd = 0.09
			var trail_p: WeaponEntities.NapalmPool = WeaponEntities.NapalmPool.new()
			trail_p.global_position = global_position.round()
			trail_p.owner_player = self
			trail_p.pool_radius = 40.0
			trail_p.tick_damage = 8.0
			trail_p.lifetime = 2.2
			trail_p.blue_flame = upg_molotov_blue_flame
			effects_container.add_child(trail_p)
		var col_info: KinematicCollision2D = move_and_collide(velocity * delta)
		if col_info != null:
			_handle_dash_collision(col_info)
	elif _pellet_timer > 0.0:
		_pellet_timer -= delta
		velocity = _pellet_vel
		var p_col: KinematicCollision2D = move_and_collide(velocity * delta)
		if p_col != null:
			_pellet_vel = _pellet_vel.bounce(p_col.get_normal()) * 0.72
			velocity = _pellet_vel
			GameFeel.play_bounce(2, false)
	else:
		var move_input: Vector2 = Vector2.ZERO
		if controls_enabled:
			move_input = Input.get_vector("move_left", "move_right", "move_up", "move_down")
		var glide_boost: float = 1.30 if _ice_glide_timer > 0.0 else 1.0
		var chill_factor: float = 0.72 if _chill_timer > 0.0 else 1.0
		var cur_friction: float = (FRICTION * 0.36) if _ice_glide_timer > 0.0 else FRICTION
		if move_input.length_squared() > 0.001:
			moving_now = true
			velocity = velocity.move_toward(move_input.normalized() * (BASE_MOVE_SPEED * speed_mult * glide_boost * chill_factor), ACCEL * delta)
			GameFeel.play_footstep()
		else:
			velocity = velocity.move_toward(Vector2.ZERO, cur_friction * delta)
		move_and_slide()

	_clamp_arena_position()
	_update_visual_nodes(delta, moving_now)
	queue_redraw()

func _finish_hook_zip() -> void:
	_hook_zip_active = false
	velocity *= 0.35
	add_overcharge(10.0)
	var zip_r: float = 165.0 if upg_hook_vortex_spin else (132.0 if upg_shock_dash else 86.0)
	var ring_col: Color = Color(1.0, 0.92, 0.30, 0.98) if upg_hook_vortex_spin else Color(1.0, 0.86, 0.24, 0.95)
	GameFeel.spawn_shockwave(global_position, zip_r, ring_col, 0.26, 4.5)
	if upg_hook_vortex_spin:
		GameFeel.spawn_burst(global_position, ring_col, 22, 1.15, "star")
		GameFeel.spawn_floating_text(global_position, "CYCLONE FLAIL!", ring_col, 15)
	for en: Node in get_tree().get_nodes_in_group("enemies"):
		if is_instance_valid(en):
			var en2d: Node2D = en as Node2D
			var d_en: float = en2d.global_position.distance_to(global_position)
			if d_en <= zip_r and en.has_method("take_kinetic_hit"):
				var push_dir: Vector2 = (global_position - en2d.global_position).normalized() if upg_hook_vortex_spin else (en2d.global_position - global_position).normalized()
				var slam_dmg: float = 42.0 if upg_hook_vortex_spin else (36.0 if upg_shock_dash else 22.0)
				en.call("take_kinetic_hit", slam_dmg, push_dir * 420.0, 3, true)

func _update_aim() -> void:
	var to_mouse: Vector2 = get_global_mouse_position() - global_position
	if to_mouse.length_squared() > 9.0:
		_aim_dir = to_mouse.normalized()

func _handle_combat_inputs(delta: float) -> void:
	var want_fire: bool = Input.is_action_pressed("repulse") if character_id == "gunner" else Input.is_action_just_pressed("repulse")
	if not want_fire and Input.is_action_pressed("repulse") and _repulse_cooldown <= 0.0:
		want_fire = true

	if want_fire and _repulse_cooldown <= 0.0:
		_perform_weapon_and_repulse()

	if Input.is_action_just_pressed("dash") and _can_dash and not _hook_zip_active:
		_start_dash()

	if Input.is_action_just_pressed("nova") and overcharge >= MAX_OVERCHARGE:
		_unleash_kinetic_nova()

	if Input.is_action_just_pressed("supplement_core"):
		_try_supplement_core()

	var orbs: Array[Node] = get_tree().get_nodes_in_group("kinetic_orb")
	if Input.is_action_pressed("recall") and orbs.size() > 0:
		_is_recalling_orb = true
		_recall_safe_timer = 0.24
		var anchor: Vector2 = global_position + _aim_dir * 42.0
		recall_tether.clear_points()
		for orb_node: Node in orbs:
			if is_instance_valid(orb_node) and orb_node.has_method("pull_toward"):
				orb_node.call("pull_toward", anchor, delta)
				recall_tether.add_point(global_position.round())
				recall_tether.add_point((orb_node as Node2D).global_position.round())
		recall_tether.default_color = Color(0.32, 0.96, 1.0, 0.72)
	else:
		_is_recalling_orb = false
		recall_tether.clear_points()

func _compute_volley_angles(count: int, step_rad: float) -> Array[float]:
	var angles: Array[float] = []
	if count <= 1:
		angles.append(0.0)
		return angles
	var half: float = float(count - 1) * 0.5
	for i: int in range(count):
		angles.append((float(i) - half) * step_rad)
	return angles

func _perform_weapon_and_repulse() -> void:
	var cd_factor: float = 0.76 if upg_wide_arc else 1.0
	if upg_mythic_omega_barrage_stacks > 0:
		cd_factor *= pow(0.82, float(upg_mythic_omega_barrage_stacks))
	if character_id == "gunner" and upg_gunner_gatling:
		cd_factor *= 0.68
	_repulse_cooldown = maxf(0.065, base_weapon_cooldown * cd_factor)
	_slash_anim_timer = 0.14 if character_id != "gauntlet" else 0.18
	_slash_dir = _aim_dir

	body_sprite.scale = Vector2(1.24, 0.80)
	var tw: Tween = create_tween()
	tw.tween_property(body_sprite, "scale", Vector2.ONE, 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

	var overdrive: bool = is_critical_overdrive()
	var muzzle_pos: Vector2 = global_position + _aim_dir * 22.0
	slash_sprite.texture = PixelArt.get_slash_wave_tex(overdrive)

	var mp_cost_now: float = _get_effective_mp_cost()
	var has_mp_for_weapon: bool = current_mp >= mp_cost_now
	var soul_dmg_mult: float = 1.0 + float(_soul_stacks) * 0.025
	var amp_dmg_mult: float = (1.32 if upg_spell_amp else 1.0) * soul_dmg_mult
	var amp_spd_mult: float = 1.18 if upg_spell_amp else 1.0
	var extra_bounces: int = upg_ricochet_plus_stacks * 2 + (1 if upg_aftershock else 0)
	var bounce_dmg_gain: float = 1.38 + float(upg_ricochet_plus_stacks) * 0.20
	var bonus_volley: int = upg_multi_shot_stacks + upg_mythic_omega_barrage_stacks * 2

	if has_mp_for_weapon:
		_shot_counter += 1
		var free_gatling_burst: bool = character_id == "gunner" and upg_gunner_gatling and (_shot_counter % 4 == 0)
		if not free_gatling_burst:
			current_mp = maxf(0.0, current_mp - mp_cost_now)
			mp_changed.emit(current_mp, max_mp)

		match character_id:
			"gunner":
				var b_dmg: float = (22.0 if overdrive else 15.5) * amp_dmg_mult
				var max_b: int = 3 + extra_bounces
				var hom_g: float = 2.6 if upg_magnetic else 0.45
				var volley_n: int = 1 + bonus_volley + (2 if free_gatling_burst else 0)
				var pierce_n: int = 1 if upg_gunner_pierce_mag else 0
				var refund_b: float = 3.0 if upg_gunner_pierce_mag else 0.0
				for ang: float in _compute_volley_angles(volley_n, 0.12):
					var shot_d: Vector2 = _aim_dir.rotated(ang)
					WeaponEntities.spawn_bullet(proj_container, self, global_position + shot_d * 22.0, shot_d, b_dmg, max_b, hom_g, upg_aftershock, upg_gunner_split_slug, amp_spd_mult, bounce_dmg_gain, pierce_n, refund_b)
				if free_gatling_burst:
					GameFeel.spawn_floating_text(global_position + Vector2(0.0, -24.0), "GATLING FAN!", Color(0.28, 0.96, 1.0, 1.0), 13)
				GameFeel.add_shake(0.07)

			"laser":
				var l_dmg: float = (40.0 if overdrive else 28.0) * amp_dmg_mult * (1.28 if upg_laser_prism_split else 1.0)
				var refl: int = 3 + extra_bounces
				var half_w: float = 19.0 if upg_wide_arc else 13.0
				var volley_l: int = 1 + bonus_volley
				for ang_l: float in _compute_volley_angles(volley_l, 0.15):
					var dir_l: Vector2 = _aim_dir.rotated(ang_l)
					WeaponEntities.fire_laser(proj_container, self, global_position + dir_l * 22.0, dir_l, l_dmg, refl, half_w, upg_aftershock, upg_laser_prism_split, upg_laser_chain_arc, Color(0.36, 1.0, 0.82, 1.0), upg_laser_nova_nodes)
				GameFeel.add_shake(0.14, 0.01)

			"hook":
				var h_range: float = 445.0 if upg_wide_arc else 365.0
				var h_dmg: float = (46.0 if overdrive else 34.0) * amp_dmg_mult
				if not is_instance_valid(_active_hook):
					_active_hook = WeaponEntities.launch_hook(proj_container, self, muzzle_pos, _aim_dir, h_range, h_dmg, upg_aftershock, upg_hook_whiplash, false)
					var extra_harpoons: int = bonus_volley + (2 if upg_hook_barbed_net else 0)
					for h_idx: int in range(extra_harpoons):
						var side_sign: float = -1.0 if (h_idx % 2 == 0) else 1.0
						var tier_step: float = float(1 + int(h_idx / 2)) * 0.20
						var side_dir: Vector2 = _aim_dir.rotated(side_sign * tier_step)
						WeaponEntities.launch_hook(proj_container, self, global_position + side_dir * 20.0, side_dir, h_range * 0.88, h_dmg * 0.80, upg_aftershock, upg_hook_whiplash, true)
					GameFeel.add_shake(0.12)
				else:
					current_mp = minf(max_mp, current_mp + mp_cost_now)
					mp_changed.emit(current_mp, max_mp)
					GameFeel.play_repulse()

			"molotov":
				var m_dmg: float = (42.0 if overdrive else 30.0) * amp_dmg_mult
				var m_rad: float = 98.0 if upg_wide_arc else 78.0
				var m_dur: float = 4.6 if upg_aftershock else 3.8
				var aim_dist: float = clampf(get_global_mouse_position().distance_to(global_position), 105.0, 345.0)
				var volley_m: int = 1 + bonus_volley
				for ang_m: float in _compute_volley_angles(volley_m, 0.18):
					var dir_m: Vector2 = _aim_dir.rotated(ang_m)
					var target_pt: Vector2 = global_position + dir_m * aim_dist
					WeaponEntities.throw_molotov(proj_container, effects_container, self, global_position + dir_m * 20.0, target_pt, m_dmg, m_rad, m_dur, upg_molotov_cluster, upg_molotov_blue_flame, amp_spd_mult, upg_molotov_fire_trail)
				GameFeel.add_shake(0.10)

			_:
				var w_dmg: float = (30.0 if overdrive else 22.0) * amp_dmg_mult * (1.35 if upg_gauntlet_wave_blade else 1.0)
				var w_bounces: int = 1 + extra_bounces + (2 if upg_gauntlet_wave_blade else 0)
				var w_scale: float = 1.32 if upg_gauntlet_wave_blade else 1.0
				var volley_w: int = 1 + bonus_volley + (1 if upg_gauntlet_wave_blade else 0)
				for ang_w: float in _compute_volley_angles(volley_w, 0.18):
					var dir_w: Vector2 = _aim_dir.rotated(ang_w)
					WeaponEntities.spawn_crescent_wave(proj_container, self, global_position + dir_w * 24.0, dir_w, w_dmg, w_bounces, upg_aftershock, w_scale, amp_spd_mult)
				if upg_gauntlet_thunder_slam and (_shot_counter % 3 == 0):
					_trigger_tempest_lightning()
				GameFeel.play_repulse()
	else:
		GameFeel.play_low_mp()
		GameFeel.play_repulse()
		if _low_mp_notice_cd <= 0.0:
			_low_mp_notice_cd = 0.85
			GameFeel.spawn_floating_text(global_position + Vector2(0.0, -26.0), "LOW MP! PARRY TO RECHARGE", Color(0.46, 0.76, 1.0, 1.0), 14)

	var is_gauntlet: bool = character_id == "gauntlet"
	var base_arc_reach: float = (REPULSE_BASE_RANGE * 1.15) if is_gauntlet else 70.0
	var reach: float = base_arc_reach * (1.28 if upg_wide_arc else 1.0) * (1.20 if overdrive else 1.0)
	var reach_sq: float = reach * reach
	var min_dot: float = -0.35 if (upg_wide_arc or is_gauntlet) else -0.10
	var bonus_tier: int = (3 if overdrive else 2) if is_gauntlet else (2 if overdrive else 1)
	var homing_val: float = 2.4 if upg_magnetic else 0.0

	for orb_node: Node in get_tree().get_nodes_in_group("kinetic_orb"):
		if not is_instance_valid(orb_node):
			continue
		var orb2d: Node2D = orb_node as Node2D
		if orb2d == null:
			continue
		var offset_o: Vector2 = orb2d.global_position - global_position
		var dist_sq_o: float = offset_o.length_squared()
		if dist_sq_o > reach_sq:
			continue
		if dist_sq_o > 1600.0 and _aim_dir.dot(offset_o / sqrt(dist_sq_o)) < min_dot:
			continue
		if orb2d.has_method("repulse_smash"):
			orb2d.call("repulse_smash", _aim_dir, bonus_tier)
			add_overcharge(9.0)
			restore_mp(8.0)
			if upg_gauntlet_aegis_counter:
				_trigger_royal_aegis_counter(orb2d.global_position)
			GameFeel.hit_stop(0.022, 0.20)
			GameFeel.add_shake(0.16, 0.012)

	for bolt_node: Node in get_tree().get_nodes_in_group("enemy_bolts"):
		if not is_instance_valid(bolt_node):
			continue
		var bolt2d: Node2D = bolt_node as Node2D
		if bolt2d == null:
			continue
		var offset_b: Vector2 = bolt2d.global_position - global_position
		var dist_sq_b: float = offset_b.length_squared()
		if dist_sq_b > reach_sq:
			continue
		if dist_sq_b > 1600.0 and _aim_dir.dot(offset_b / sqrt(dist_sq_b)) < min_dot:
			continue
		if bolt2d.has_method("deflect"):
			var freshly_parried: bool = bool(bolt2d.call("deflect", _aim_dir, 3 if overdrive else 2, upg_aftershock, homing_val, upg_ricochet_plus_stacks * 2))
			if freshly_parried:
				_parry_combo += 1
				add_overcharge(22.0)
				bank_rally_reserve(5.0 if upg_vampiric else 2.5)
				restore_mp(23.0 if upg_vampiric else 15.0)
				if upg_gauntlet_aegis_counter:
					_trigger_royal_aegis_counter(bolt2d.global_position)
				if upg_mythic_chrono_parry:
					_trigger_chrono_parry_burst(bolt2d.global_position)
				GameFeel.play_parry(_parry_combo)
				GameFeel.hit_stop(0.032, 0.18)
				GameFeel.add_shake(0.24, 0.018, Color(0.28, 1.0, 0.88, 0.24))
				GameFeel.spawn_burst(bolt2d.global_position, Color(0.3, 1.0, 0.88, 1.0), 14, 1.15, "star")
				GameFeel.spawn_floating_text(bolt2d.global_position, "PARRY! x%d" % _parry_combo, Color(0.32, 1.0, 0.90, 1.0), 17)
				parry_succeeded.emit(bolt2d.global_position, _parry_combo)

	if is_gauntlet:
		for en_node: Node in get_tree().get_nodes_in_group("enemies"):
			if not is_instance_valid(en_node):
				continue
			var en2d: Node2D = en_node as Node2D
			if en2d == null:
				continue
			var offset_e: Vector2 = en2d.global_position - global_position
			var dist_sq_e: float = offset_e.length_squared()
			if dist_sq_e > reach_sq:
				continue
			if dist_sq_e > 1600.0 and _aim_dir.dot(offset_e / sqrt(dist_sq_e)) < min_dot:
				continue
			if en2d.has_method("take_kinetic_hit"):
				var killed_g: bool = bool(en2d.call("take_kinetic_hit", 26.0 if overdrive else 19.0, _aim_dir * 580.0, 2, false))
				notify_weapon_hit(en2d.global_position, 22.0, killed_g)
				GameFeel.add_shake(0.14)

func _trigger_royal_aegis_counter(origin_pos: Vector2) -> void:
	_invulnerable = true
	invuln_timer.start(maxf(invuln_timer.time_left, 0.45))
	GameFeel.spawn_shockwave(origin_pos, 140.0, Color(1.0, 0.88, 0.28, 0.96), 0.26, 4.5)
	for en: Node in get_tree().get_nodes_in_group("enemies"):
		if is_instance_valid(en) and en.has_method("take_kinetic_hit"):
			var en2d: Node2D = en as Node2D
			if en2d.global_position.distance_to(origin_pos) <= 140.0:
				var push: Vector2 = (en2d.global_position - origin_pos).normalized() * 460.0
				var killed_c: bool = bool(en.call("take_kinetic_hit", 34.0, push, 3, true))
				notify_weapon_hit(en2d.global_position, 34.0, killed_c)

func _trigger_tempest_lightning() -> void:
	restore_mp(12.0)
	GameFeel.spawn_floating_text(global_position + Vector2(0.0, -28.0), "TEMPEST STRIKE! +12 MP", Color(0.52, 0.96, 1.0, 1.0), 14)
	var struck: int = 0
	for en: Node in get_tree().get_nodes_in_group("enemies"):
		if struck >= 3:
			break
		if is_instance_valid(en) and en.has_method("take_kinetic_hit"):
			var en2d: Node2D = en as Node2D
			if en2d.global_position.distance_to(global_position) <= 320.0:
				struck += 1
				GameFeel.spawn_shockwave(en2d.global_position, 56.0, Color(0.52, 0.96, 1.0, 0.95), 0.20, 3.5)
				GameFeel.spawn_burst(en2d.global_position, Color(0.56, 0.96, 1.0, 1.0), 12, 1.0, "star")
				var push_t: Vector2 = (en2d.global_position - global_position).normalized() * 320.0
				var killed_t: bool = bool(en.call("take_kinetic_hit", 32.0, push_t, 3, true))
				notify_weapon_hit(en2d.global_position, 32.0, killed_t)

func _unleash_kinetic_nova() -> void:
	overcharge = 0.0
	overcharge_changed.emit(overcharge, MAX_OVERCHARGE)
	_invulnerable = true
	invuln_timer.start(maxf(invuln_timer.time_left, 0.75))

	bank_rally_reserve(5.0)
	restore_mp(35.0)
	GameFeel.play_kinetic_nova()
	GameFeel.hit_stop(0.085, 0.04)
	GameFeel.add_shake(0.52, 0.045, Color(0.32, 0.98, 1.0, 0.38))
	GameFeel.spawn_shockwave(global_position, 320.0, Color(0.28, 0.98, 1.0, 0.98), 0.42, 6.0)
	GameFeel.spawn_burst(global_position, Color(1.0, 0.90, 0.30, 1.0), 32, 1.45, "star")
	GameFeel.spawn_floating_text(global_position + Vector2(0.0, -32.0), "KINETIC NOVA! +35 MP", Color(1.0, 0.92, 0.30, 1.0), 20)

	var homing_val: float = 2.6 if upg_magnetic else 1.2
	for bolt_n: Node in get_tree().get_nodes_in_group("enemy_bolts"):
		if is_instance_valid(bolt_n) and bolt_n.has_method("deflect"):
			var b2d: Node2D = bolt_n as Node2D
			var out_dir: Vector2 = (b2d.global_position - global_position).normalized()
			bolt_n.call("deflect", out_dir, 4, true, homing_val, upg_ricochet_plus_stacks * 2)

	for orb_n: Node in get_tree().get_nodes_in_group("kinetic_orb"):
		if is_instance_valid(orb_n) and orb_n.has_method("force_max_overcharge"):
			orb_n.call("force_max_overcharge")

	for en_n: Node in get_tree().get_nodes_in_group("enemies"):
		if not is_instance_valid(en_n):
			continue
		var en2d: Node2D = en_n as Node2D
		if en2d != null and en2d.global_position.distance_to(global_position) <= 275.0 and en2d.has_method("take_kinetic_hit"):
			var push_d: Vector2 = (en2d.global_position - global_position).normalized()
			en2d.call("take_kinetic_hit", 48.0, push_d * 680.0, 4, true)

	nova_unleashed.emit(global_position)

func _start_dash() -> void:
	var move_vec: Vector2 = Input.get_vector("move_left", "move_right", "move_up", "move_down")
	var dash_dir: Vector2 = move_vec.normalized() if move_vec.length_squared() > 0.01 else _aim_dir
	_dash_vel = dash_dir * DASH_SPEED
	_dash_timer = 0.21
	_pellet_timer = 0.0
	_dash_can_rebound = true
	_can_dash = false
	_invulnerable = true
	invuln_timer.start(0.28)
	dash_cooldown_timer.start(0.78)

	GameFeel.play_dash(false)
	GameFeel.spawn_burst(global_position, Color(0.18, 0.92, 1.0, 1.0), 10, 0.8, "chunk")

func _handle_dash_collision(col_info: KinematicCollision2D) -> void:
	var normal: Vector2 = col_info.get_normal()
	var hit_pos: Vector2 = col_info.get_position()
	var collider: Object = col_info.get_collider()

	if collider != null and collider.is_in_group("enemies") and collider.has_method("take_kinetic_hit"):
		collider.call("take_kinetic_hit", 24.0, _dash_vel.normalized() * 540.0, 2, false)
		_dash_vel = _dash_vel.bounce(normal) * 0.74
		_dash_timer = 0.12
		add_overcharge(8.0)
		restore_mp(6.0)
		GameFeel.play_enemy_hit(2, false)
		GameFeel.add_shake(0.20, 0.014)
		return

	if _dash_can_rebound:
		_dash_can_rebound = false
		_dash_vel = _dash_vel.bounce(normal) * 1.08
		_dash_timer = 0.17
		_invulnerable = true
		invuln_timer.start(0.34)
		dash_cooldown_timer.start(0.32)
		if collider != null and collider.has_method("trigger_bump"):
			collider.call("trigger_bump", hit_pos)
		add_overcharge(12.0)
		bank_rally_reserve(2.0)
		restore_mp(18.0 if upg_shock_dash else 8.0)
		GameFeel.play_dash(true)
		GameFeel.add_shake(0.22, 0.016, Color(0.25, 0.95, 1.0, 0.18))
		var shock_r: float = 148.0 if upg_shock_dash else 74.0
		GameFeel.spawn_shockwave(hit_pos, shock_r, Color(1.0, 0.90, 0.28, 0.95) if upg_shock_dash else Color(0.25, 0.95, 1.0, 0.95), 0.26, 4.5)
		GameFeel.spawn_floating_text(hit_pos, "SHOCK REBOUND!" if upg_shock_dash else "WALL REBOUND!", Color(0.32, 0.98, 1.0, 1.0), 16)

		if upg_shock_dash:
			for en: Node in get_tree().get_nodes_in_group("enemies"):
				if is_instance_valid(en) and (en as Node2D).global_position.distance_to(hit_pos) <= shock_r and en.has_method("take_kinetic_hit"):
					var push_e: Vector2 = ((en as Node2D).global_position - hit_pos).normalized() * 520.0
					en.call("take_kinetic_hit", 42.0, push_e, 3, true)

		wall_rebound_triggered.emit(hit_pos)
	else:
		_dash_timer = 0.0

func _trigger_player_death() -> void:
	rally_hp = 0.0
	_is_dead = true
	controls_enabled = false
	visible = false
	dash_trail.clear_points()
	recall_tether.clear_points()
	GameFeel.play_game_over()
	GameFeel.hit_stop(0.12, 0.05)
	GameFeel.add_shake(0.55, 0.04, Color(1.0, 0.2, 0.3, 0.42))
	GameFeel.spawn_decal(global_position, true)
	GameFeel.spawn_burst(global_position, Color(1.0, 0.25, 0.35, 1.0), 34, 1.4, "chunk")
	GameFeel.spawn_shockwave(global_position, 140.0, Color(1.0, 0.25, 0.35, 1.0), 0.40, 6.0)
	health_changed.emit(current_hp, rally_hp, max_hp)
	died.emit()

func take_damage(amount: float, hit_dir: Vector2) -> void:
	if _is_dead or _invulnerable or not controls_enabled:
		return

	var actual_loss: float = minf(current_hp, amount)
	current_hp = maxf(0.0, current_hp - amount)
	_parry_combo = 0

	if current_hp <= 0.0:
		if _try_phoenix_rebirth():
			return
		_trigger_player_death()
		return

	var conv_rate: float = 1.0 if upg_vampiric else 0.85
	rally_hp = minf(max_hp - current_hp, rally_hp + actual_loss * conv_rate)
	_rally_hold_timer = 2.6 if upg_vampiric else 2.0
	_invulnerable = true
	invuln_timer.start(0.60)
	velocity = hit_dir.normalized() * 340.0

	if is_critical_overdrive():
		GameFeel.set_base_tint(Color(1.0, 0.92, 0.95, 1.0))
		GameFeel.spawn_floating_text(global_position, "CRITICAL OVERDRIVE!", Color(1.0, 0.35, 0.45, 1.0), 17)

	GameFeel.play_player_hurt()
	GameFeel.hit_stop(0.065, 0.05)
	GameFeel.add_shake(0.36, 0.025, Color(1.0, 0.18, 0.28, 0.34))
	health_changed.emit(current_hp, rally_hp, max_hp)

func recover_rally_health(amount: float) -> float:
	# Automatic Rally-to-HP healing is disabled; bank into Reserve for [R] Core Supplement instead.
	bank_rally_reserve(amount * 0.5)
	return 0.0

func _update_rally_decay(delta: float) -> void:
	if rally_hp <= 0.0:
		return
	if _rally_hold_timer > 0.0:
		_rally_hold_timer -= delta
		return
	var decay_spd: float = 0.85 if upg_vampiric else 1.75
	rally_hp = maxf(0.0, rally_hp - decay_spd * delta)
	health_changed.emit(current_hp, rally_hp, max_hp)

func _clamp_arena_position() -> void:
	var lx: float = 580.0 - PLAYER_RADIUS
	var ly: float = 300.0 - PLAYER_RADIUS
	global_position.x = clampf(global_position.x, -lx, lx)
	global_position.y = clampf(global_position.y, -ly, ly)

func _update_visual_nodes(delta: float, moving_now: bool) -> void:
	_anim_clock += delta * (10.0 if moving_now else 4.0)
	if _frames.size() >= 5:
		if _dash_timer > 0.0 or _hook_zip_active:
			body_sprite.texture = _frames[4]
			body_sprite.rotation = velocity.angle()
			body_sprite.flip_h = false
		else:
			body_sprite.rotation = 0.0
			body_sprite.flip_h = _aim_dir.x < -0.05
			var idx: int = (2 + (int(_anim_clock) % 2)) if moving_now else (int(_anim_clock) % 2)
			body_sprite.texture = _frames[idx]

	var od: bool = is_critical_overdrive()
	gauntlet_sprite.texture = PixelArt.get_weapon_held_tex(character_id, od)
	gauntlet_sprite.position = (_aim_dir * 20.0).round()
	gauntlet_sprite.rotation = _aim_dir.angle()
	gauntlet_sprite.flip_v = _aim_dir.x < -0.05 and character_id != "molotov"

	if _slash_anim_timer > 0.0:
		var max_t: float = 0.14 if character_id != "gauntlet" else 0.18
		var t: float = 1.0 - clampf(_slash_anim_timer / max_t, 0.0, 1.0)
		var base_scale: float = 1.0 if character_id == "gauntlet" else 0.68
		var reach_mult: float = base_scale * (1.28 if upg_wide_arc else 1.0) * (1.20 if od else 1.0)
		slash_sprite.visible = true
		slash_sprite.position = (_slash_dir * lerpf(22.0, 54.0 * reach_mult, t)).round()
		slash_sprite.rotation = _slash_dir.angle()
		slash_sprite.scale = Vector2(1.0 + t * 0.40, 1.0 + t * 0.50) * reach_mult
		slash_sprite.modulate.a = 1.0 - t * 0.88
	else:
		slash_sprite.visible = false

	var alpha_val: float = 1.0
	if _invulnerable and _dash_timer <= 0.0 and not _hook_zip_active:
		alpha_val = 0.40 + 0.60 * absf(sin(_pulse_clock * 28.0))
	if _chill_timer > 0.0:
		body_sprite.modulate = Color(0.68, 0.94, 1.0, alpha_val)
	else:
		body_sprite.modulate = Color(1.0, 1.0, 1.0, alpha_val)

	if _dash_timer > 0.0 or _hook_zip_active or _pellet_timer > 0.0:
		dash_trail.add_point(global_position.round())
		while dash_trail.get_point_count() > 14:
			dash_trail.remove_point(0)
	elif dash_trail.get_point_count() > 0:
		dash_trail.remove_point(0)

func _on_dash_cooldown_timeout() -> void:
	_can_dash = true

func _on_invuln_timeout() -> void:
	_invulnerable = false

func _draw() -> void:
	if not _can_dash:
		var cd_ratio: float = 1.0 - clampf(dash_cooldown_timer.time_left / maxf(dash_cooldown_timer.wait_time, 0.01), 0.0, 1.0)
		draw_arc(Vector2.ZERO, PLAYER_RADIUS + 7.0, -PI * 0.5, -PI * 0.5 + TAU * cd_ratio, 16, Color(0.3, 0.9, 1.0, 0.45), 2.0, false)

	if _phoenix_ready:
		draw_arc(Vector2.ZERO, PLAYER_RADIUS + 4.0, _pulse_clock * 2.4, _pulse_clock * 2.4 + PI * 0.85, 10, Color(1.0, 0.68, 0.20, 0.72), 2.0, false)

	if _supplement_cd > 0.0:
		var supp_max: float = 1.6 if upg_vampiric else SUPPLEMENT_COOLDOWN
		var supp_ratio: float = 1.0 - clampf(_supplement_cd / supp_max, 0.0, 1.0)
		draw_arc(Vector2.ZERO, PLAYER_RADIUS + 9.0, PI * 0.5, PI * 0.5 + TAU * supp_ratio, 14, Color(0.28, 1.0, 0.72, 0.42), 2.0, false)
	elif rally_hp >= 1.0 and current_hp < max_hp:
		var r_pulse: float = 0.45 + 0.35 * sin(_pulse_clock * 7.5)
		draw_arc(Vector2.ZERO, PLAYER_RADIUS + 9.0, 0.0, TAU, 16, Color(0.28, 1.0, 0.72, r_pulse), 2.0, false)

	if overcharge >= MAX_OVERCHARGE:
		var pulse_r: float = PLAYER_RADIUS + 11.0 + sin(_pulse_clock * 9.0) * 2.0
		draw_arc(Vector2.ZERO, pulse_r, 0.0, TAU, 16, Color(1.0, 0.90, 0.28, 0.55), 2.0, false)

	if controls_enabled and not get_tree().paused:
		var m: Vector2 = get_local_mouse_position().round()
		var c_col: Color = Color(1.0, 0.90, 0.28, 0.92) if overcharge >= MAX_OVERCHARGE else Color(0.32, 0.98, 1.0, 0.88)
		draw_rect(Rect2(m.x - 8.0, m.y - 1.0, 5.0, 2.0), c_col, true)
		draw_rect(Rect2(m.x + 4.0, m.y - 1.0, 5.0, 2.0), c_col, true)
		draw_rect(Rect2(m.x - 1.0, m.y - 8.0, 2.0, 5.0), c_col, true)
		draw_rect(Rect2(m.x - 1.0, m.y + 4.0, 2.0, 5.0), c_col, true)
		draw_rect(Rect2(m.x - 1.0, m.y - 1.0, 2.0, 2.0), Color.WHITE, true)
