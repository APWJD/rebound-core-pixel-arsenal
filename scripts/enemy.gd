extends CharacterBody2D

signal died(enemy: Node2D, world_pos: Vector2, score_value: int, was_wall_slam: bool, is_boss: bool)
signal request_bolt_spawn(spawn_pos: Vector2, direction: Vector2, speed: float, mode_id: int, extra_bounces: int, from_boss: bool)
signal request_minion_spawn(archetype_id: int, spawn_pos: Vector2)
signal boss_health_updated(current_hp: float, max_hp: float, phase_two: bool, boss_title: String)

class BossLaserStrike extends Node2D:
	static var _shared_mat: CanvasItemMaterial = null
	var beam_dir: Vector2 = Vector2.RIGHT
	var beam_color: Color = Color(0.32, 1.0, 0.72, 1.0)
	var damage: float = 7.0
	var warn_duration: float = 0.44
	var fire_duration: float = 0.28
	var ray_length: float = 1320.0
	var _elapsed: float = 0.0
	var _fired: bool = false
	var _hit_applied: bool = false

	func _ready() -> void:
		if _shared_mat == null:
			_shared_mat = CanvasItemMaterial.new()
			_shared_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		material = _shared_mat

	func _physics_process(delta: float) -> void:
		_elapsed += delta
		if not _fired and _elapsed >= warn_duration:
			_fired = true
			GameFeel.play_explosion()
			GameFeel.add_shake(0.18, 0.01)
		if _fired and not _hit_applied:
			for p_node: Node in get_tree().get_nodes_in_group("player"):
				if is_instance_valid(p_node) and p_node.has_method("take_damage"):
					var p2d: Node2D = p_node as Node2D
					if p2d != null:
						var rel: Vector2 = p2d.global_position - global_position
						var proj: float = rel.dot(beam_dir)
						if proj >= -14.0 and proj <= ray_length:
							var closest: Vector2 = beam_dir * clampf(proj, 0.0, ray_length)
							if rel.distance_to(closest) <= 22.0:
								_hit_applied = true
								var perp: Vector2 = Vector2(-beam_dir.y, beam_dir.x)
								p_node.call("take_damage", damage, perp)
		if _elapsed >= warn_duration + fire_duration:
			queue_free()
			return
		queue_redraw()

	func _draw() -> void:
		var end_pt: Vector2 = beam_dir * ray_length
		if not _fired:
			var t: float = clampf(_elapsed / maxf(warn_duration, 0.001), 0.0, 1.0)
			var pulse: float = 0.35 + 0.55 * absf(sin(_elapsed * 28.0))
			draw_line(Vector2.ZERO, end_pt, Color(beam_color.r, beam_color.g, beam_color.b, pulse * 0.72), 2.0 + t * 2.0)
			draw_circle(Vector2.ZERO, 6.0 + t * 6.0, Color(1.0, 1.0, 1.0, pulse * 0.65))
		else:
			var f_t: float = clampf((_elapsed - warn_duration) / maxf(fire_duration, 0.001), 0.0, 1.0)
			var fade: float = 1.0 - f_t * 0.75
			draw_line(Vector2.ZERO, end_pt, Color(beam_color.r, beam_color.g, beam_color.b, 0.45 * fade), 20.0 * fade)
			draw_line(Vector2.ZERO, end_pt, Color(beam_color.r, beam_color.g, beam_color.b, 0.85 * fade), 10.0 * fade)
			draw_line(Vector2.ZERO, end_pt, Color(1.0, 1.0, 1.0, 0.96 * fade), 4.0 * fade)
			draw_circle(Vector2.ZERO, 14.0 * fade, Color(1.0, 1.0, 1.0, 0.90 * fade))


class BossEruptionZone extends Node2D:
	var radius: float = 64.0
	var zone_color: Color = Color(1.0, 0.44, 0.14, 1.0)
	var tick_damage: float = 5.5
	var warn_duration: float = 0.46
	var active_duration: float = 2.8
	var _elapsed: float = 0.0
	var _erupted: bool = false
	var _tick_cd: float = 0.0

	func _physics_process(delta: float) -> void:
		_elapsed += delta
		if not _erupted and _elapsed >= warn_duration:
			_erupted = true
			GameFeel.play_explosion()
			GameFeel.spawn_shockwave(global_position, radius * 1.15, zone_color, 0.25, 4.0)
			GameFeel.spawn_burst(global_position, zone_color, 14, 1.0, "chunk")
		if _erupted:
			_tick_cd -= delta
			if _tick_cd <= 0.0:
				_tick_cd = 0.42
				for p_node: Node in get_tree().get_nodes_in_group("player"):
					if is_instance_valid(p_node):
						var p2d: Node2D = p_node as Node2D
						if p2d != null and p2d.global_position.distance_to(global_position) <= radius:
							if p_node.has_method("apply_hazard_burn"):
								p_node.call("apply_hazard_burn", tick_damage)
		if _elapsed >= warn_duration + active_duration:
			queue_free()
			return
		queue_redraw()

	func _draw() -> void:
		if not _erupted:
			var t: float = clampf(_elapsed / maxf(warn_duration, 0.001), 0.0, 1.0)
			draw_circle(Vector2.ZERO, radius * t, Color(zone_color.r, zone_color.g, zone_color.b, 0.16))
			draw_arc(Vector2.ZERO, radius, 0.0, TAU, 24, Color(zone_color.r, zone_color.g, zone_color.b, 0.55 + 0.4 * sin(_elapsed * 26.0)), 2.5, false)
		else:
			var rem: float = clampf(1.0 - (_elapsed - warn_duration) / maxf(active_duration, 0.001), 0.0, 1.0)
			var pulse: float = 0.28 + 0.10 * sin(_elapsed * 12.0)
			draw_circle(Vector2.ZERO, radius, Color(zone_color.r, zone_color.g, zone_color.b, pulse * rem))
			draw_arc(Vector2.ZERO, radius, 0.0, TAU, 24, Color(1.0, 0.90, 0.48, 0.80 * rem), 3.0, false)
			draw_arc(Vector2.ZERO, radius * 0.55, _elapsed * 3.0, _elapsed * 3.0 + PI * 1.3, 14, Color(1.0, 1.0, 1.0, 0.55 * rem), 2.0, false)


enum Archetype {
	DRONE = 0,
	RUSHER = 1,
	BASTION = 2,
	SPLITTER = 3,
	WEAVER = 4,
	MITE = 5,
	OVERLORD_BOSS = 6,
	CINDER_BOMBER = 7,
	SAWBLADE = 8,
	FROST_LICH = 9,
	PRISM_TURRET = 10,
	VOID_STALKER = 11,
	STORM_CALLER = 12,
	MANA_LEECH = 13,
	MIRROR_KNIGHT = 14,
	GRAV_WEAVER = 15,
	VULCAN_BOSS = 16,
	OMEGA_BOSS = 17,
	CRYO_BOSS = 18,
	TESLA_BOSS = 19,
	NEMESIS_REAPER = 20,
	ECLIPSE_ARCHITECT = 21,
	CYBER_BOSS = 22,
	OBLIVION_SOVEREIGN = 23,
	PLAGUE_HYDRA = 24,
	SOLAR_PHOENIX = 25,
	LEVIATHAN_KRAKEN = 26
}

const BOSS_HP_MULT: float = 10.0
const BOSS_BOLT_MULT: float = 1.75
const BOSS_FREQ_MULT: float = 1.75

@export var archetype: int = Archetype.DRONE

@onready var collision_shape: CollisionShape2D = $CollisionShape2D
@onready var shadow_sprite: Sprite2D = $ShadowSprite
@onready var body_sprite: Sprite2D = $BodySprite
@onready var telegraph_line: Line2D = $TelegraphLine
@onready var action_timer: Timer = $ActionTimer

var max_hp: float = 55.0
var current_hp: float = 55.0
var score_value: int = 120
var attack_damage_mult: float = 1.0
var enemy_hp_mult: float = 1.0
var infinite_wave: int = 0
var _configured_wave: int = 1

var _target: Node2D = null
var _frames: Array[ImageTexture] = []
var _anim_clock: float = 0.0
var _orbit_blade_angle: float = 0.0
var _body_radius: float = 18.0
var _move_speed: float = 135.0
var _knockback_mult: float = 1.0
var _accent_color: Color = Color(0.92, 0.22, 0.44, 1.0)

var _knockback_vel: Vector2 = Vector2.ZERO
var _pellet_vel: Vector2 = Vector2.ZERO
var _pellet_timer: float = 0.0
var _roam_dir: Vector2 = Vector2(0.7, 0.7).normalized()
var _slam_cooldown: float = 0.0
var _contact_cooldown: float = 0.0
var _spawn_warmup: float = 0.48
var _hit_flash: float = 0.0
var _slow_timer: float = 0.0
var _is_dead: bool = false

var _telegraphing: bool = false
var _telegraph_timer: float = 0.0
var _locked_aim_dir: Vector2 = Vector2.LEFT
var _lunge_timer: float = 0.0
var _facing_angle: float = 0.0
var _orbit_sign: float = 1.0
var _attack_cycle: int = 0
var _boss_enraged: bool = false
var _squash_tween: Tween = null
var _squash_cd: float = 0.0
var _pellet_text_cd: float = 0.0

func _ready() -> void:
	add_to_group("enemies")
	collision_layer = 4
	collision_mask = 7
	_orbit_sign = 1.0 if randf() > 0.5 else -1.0
	_roam_dir = Vector2.from_angle(randf() * TAU)

	if not action_timer.timeout.is_connected(_on_action_timer_timeout):
		action_timer.timeout.connect(_on_action_timer_timeout)

	_configure_archetype(_configured_wave)
	scale = Vector2(0.2, 0.2)
	var tw: Tween = create_tween()
	tw.tween_property(self, "scale", Vector2.ONE, 0.38).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func is_boss_archetype() -> bool:
	return archetype in [
		Archetype.OVERLORD_BOSS,
		Archetype.VULCAN_BOSS,
		Archetype.OMEGA_BOSS,
		Archetype.CRYO_BOSS,
		Archetype.TESLA_BOSS,
		Archetype.NEMESIS_REAPER,
		Archetype.ECLIPSE_ARCHITECT,
		Archetype.CYBER_BOSS,
		Archetype.OBLIVION_SOVEREIGN,
		Archetype.PLAGUE_HYDRA,
		Archetype.SOLAR_PHOENIX,
		Archetype.LEVIATHAN_KRAKEN
	]

func get_boss_title() -> String:
	match archetype:
		Archetype.CYBER_BOSS:
			return "CYBER SENTINEL // NEON OVERSEER"
		Archetype.VULCAN_BOSS:
			return "VULCAN TITAN // FORGE COLOSSUS"
		Archetype.CRYO_BOSS:
			return "GLACIER MONARCH // CRYO SOVEREIGN"
		Archetype.TESLA_BOSS:
			return "VOLT ARCHON // REACTOR OVERMIND"
		Archetype.OMEGA_BOSS:
			return "SERAPH OMEGA // ASTRAL ARBITER"
		Archetype.NEMESIS_REAPER:
			return "CHRONO REAPER // ABYSSAL EXECUTIONER"
		Archetype.ECLIPSE_ARCHITECT:
			return "ARCHON ECLIPSE // INFINITE SOVEREIGN"
		Archetype.OBLIVION_SOVEREIGN:
			return "OBLIVION SOVEREIGN // WAVE 25 APEX"
		Archetype.PLAGUE_HYDRA:
			return "PLAGUE HYDRA // BIO-MUTANT APEX"
		Archetype.SOLAR_PHOENIX:
			return "HELIOS PHOENIX // SOLAR SOVEREIGN"
		Archetype.LEVIATHAN_KRAKEN:
			return "ABYSSAL KRAKEN // TRENCH LEVIATHAN"
		_:
			return "OVERLORD AEGIS // CONTAINMENT WARDEN"

func apply_slow(duration: float = 0.6) -> void:
	_slow_timer = maxf(_slow_timer, duration)

func _boss_cnt(base_count: int) -> int:
	return maxi(1, int(round(float(base_count) * BOSS_BOLT_MULT)))

func _fan_offsets(total_count: int, half_arc: float) -> Array[float]:
	var res: Array[float] = []
	if total_count <= 1:
		res.append(0.0)
		return res
	for i: int in range(total_count):
		var t: float = float(i) / float(total_count - 1)
		res.append(lerpf(-half_arc, half_arc, t))
	return res

func setup_enemy(type_id: int, target_node: Node2D, wave_number: int, atk_mult: float = 1.0, inf_wave: int = 0, hp_mult: float = 1.0) -> void:
	archetype = clampi(type_id, 0, 26)
	_target = target_node
	_configured_wave = maxi(1, wave_number)
	attack_damage_mult = maxf(0.5, atk_mult)
	enemy_hp_mult = maxf(0.5, hp_mult)
	infinite_wave = maxi(0, inf_wave)
	if is_node_ready():
		_configure_archetype(_configured_wave)

func _configure_archetype(wave_number: int) -> void:
	var wave_bonus: float = float(maxi(0, wave_number - 1))
	_boss_enraged = false
	match archetype:
		Archetype.DRONE:
			max_hp = 50.0 + wave_bonus * 8.5
			_move_speed = 132.0
			_body_radius = 17.0
			_knockback_mult = 1.05
			score_value = 120
			_accent_color = Color(0.95, 0.22, 0.44, 1.0)
			action_timer.wait_time = randf_range(1.75, 2.35)
		Archetype.RUSHER:
			max_hp = 44.0 + wave_bonus * 7.5
			_move_speed = 185.0
			_body_radius = 16.0
			_knockback_mult = 1.38
			score_value = 150
			_accent_color = Color(1.0, 0.54, 0.14, 1.0)
			action_timer.wait_time = randf_range(1.60, 2.15)
		Archetype.BASTION:
			max_hp = 138.0 + wave_bonus * 18.0
			_move_speed = 82.0
			_body_radius = 24.0
			_knockback_mult = 0.68
			score_value = 320
			_accent_color = Color(0.66, 0.28, 0.98, 1.0)
			action_timer.wait_time = randf_range(2.20, 2.75)
		Archetype.SPLITTER:
			max_hp = 64.0 + wave_bonus * 9.5
			_move_speed = 155.0
			_body_radius = 18.0
			_knockback_mult = 1.15
			score_value = 180
			_accent_color = Color(0.28, 0.96, 0.48, 1.0)
			action_timer.wait_time = randf_range(2.40, 3.00)
		Archetype.WEAVER:
			max_hp = 58.0 + wave_bonus * 8.5
			_move_speed = 115.0
			_body_radius = 17.0
			_knockback_mult = 1.12
			score_value = 240
			_accent_color = Color(0.86, 0.28, 0.96, 1.0)
			action_timer.wait_time = randf_range(1.85, 2.40)
		Archetype.MITE:
			max_hp = 24.0 + wave_bonus * 3.5
			_move_speed = 235.0
			_body_radius = 11.0
			_knockback_mult = 1.55
			score_value = 75
			_accent_color = Color(0.38, 1.0, 0.56, 1.0)
			_spawn_warmup = 0.18
			action_timer.wait_time = randf_range(1.40, 1.90)
		Archetype.OVERLORD_BOSS:
			max_hp = (880.0 + wave_bonus * 25.0) * BOSS_HP_MULT
			_move_speed = 98.0
			_body_radius = 40.0
			_knockback_mult = 0.24
			score_value = 2000
			_accent_color = Color(1.0, 0.28, 0.48, 1.0)
			action_timer.wait_time = 1.62 / BOSS_FREQ_MULT
		Archetype.CINDER_BOMBER:
			max_hp = 78.0 + wave_bonus * 11.0
			_move_speed = 110.0
			_body_radius = 19.0
			_knockback_mult = 0.95
			score_value = 230
			_accent_color = Color(1.0, 0.48, 0.14, 1.0)
			action_timer.wait_time = randf_range(1.90, 2.45)
		Archetype.SAWBLADE:
			max_hp = 86.0 + wave_bonus * 11.0
			_move_speed = 245.0
			_body_radius = 18.0
			_knockback_mult = 0.85
			score_value = 250
			_accent_color = Color(1.0, 0.28, 0.36, 1.0)
			action_timer.wait_time = randf_range(2.20, 2.80)
		Archetype.FROST_LICH:
			max_hp = 68.0 + wave_bonus * 9.5
			_move_speed = 118.0
			_body_radius = 18.0
			_knockback_mult = 1.08
			score_value = 260
			_accent_color = Color(0.42, 0.96, 1.0, 1.0)
			action_timer.wait_time = randf_range(1.95, 2.50)
		Archetype.PRISM_TURRET:
			max_hp = 112.0 + wave_bonus * 14.0
			_move_speed = 68.0
			_body_radius = 20.0
			_knockback_mult = 0.62
			score_value = 290
			_accent_color = Color(0.38, 0.96, 0.96, 1.0)
			action_timer.wait_time = randf_range(2.05, 2.55)
		Archetype.VOID_STALKER:
			max_hp = 74.0 + wave_bonus * 10.5
			_move_speed = 178.0
			_body_radius = 17.0
			_knockback_mult = 1.12
			score_value = 275
			_accent_color = Color(0.92, 0.28, 0.96, 1.0)
			action_timer.wait_time = randf_range(1.70, 2.20)
		Archetype.STORM_CALLER:
			max_hp = 76.0 + wave_bonus * 11.0
			_move_speed = 138.0
			_body_radius = 18.0
			_knockback_mult = 1.04
			score_value = 285
			_accent_color = Color(0.32, 1.0, 0.56, 1.0)
			action_timer.wait_time = randf_range(1.75, 2.30)
		Archetype.MANA_LEECH:
			max_hp = 56.0 + wave_bonus * 8.5
			_move_speed = 196.0
			_body_radius = 16.0
			_knockback_mult = 1.30
			score_value = 240
			_accent_color = Color(0.42, 0.56, 1.0, 1.0)
			action_timer.wait_time = randf_range(1.55, 2.05)
		Archetype.MIRROR_KNIGHT:
			max_hp = 148.0 + wave_bonus * 19.0
			_move_speed = 96.0
			_body_radius = 22.0
			_knockback_mult = 0.64
			score_value = 360
			_accent_color = Color(1.0, 0.86, 0.30, 1.0)
			action_timer.wait_time = randf_range(1.90, 2.40)
		Archetype.GRAV_WEAVER:
			max_hp = 92.0 + wave_bonus * 12.0
			_move_speed = 112.0
			_body_radius = 19.0
			_knockback_mult = 0.92
			score_value = 340
			_accent_color = Color(0.96, 0.42, 0.82, 1.0)
			action_timer.wait_time = randf_range(1.85, 2.35)
		Archetype.VULCAN_BOSS:
			max_hp = (780.0 + wave_bonus * 22.0) * BOSS_HP_MULT
			_move_speed = 104.0
			_body_radius = 40.0
			_knockback_mult = 0.26
			score_value = 2200
			_accent_color = Color(1.0, 0.48, 0.14, 1.0)
			action_timer.wait_time = 1.58 / BOSS_FREQ_MULT
		Archetype.OMEGA_BOSS:
			max_hp = (1120.0 + wave_bonus * 28.0) * BOSS_HP_MULT
			_move_speed = 114.0
			_body_radius = 42.0
			_knockback_mult = 0.22
			score_value = 3200
			_accent_color = Color(1.0, 0.86, 0.26, 1.0)
			action_timer.wait_time = 1.48 / BOSS_FREQ_MULT
		Archetype.CRYO_BOSS:
			max_hp = (840.0 + wave_bonus * 23.0) * BOSS_HP_MULT
			_move_speed = 108.0
			_body_radius = 40.0
			_knockback_mult = 0.25
			score_value = 2400
			_accent_color = Color(0.42, 0.98, 1.0, 1.0)
			action_timer.wait_time = 1.56 / BOSS_FREQ_MULT
		Archetype.TESLA_BOSS:
			max_hp = (960.0 + wave_bonus * 26.0) * BOSS_HP_MULT
			_move_speed = 116.0
			_body_radius = 40.0
			_knockback_mult = 0.24
			score_value = 2800
			_accent_color = Color(0.32, 1.0, 0.56, 1.0)
			action_timer.wait_time = 1.50 / BOSS_FREQ_MULT
		Archetype.NEMESIS_REAPER:
			max_hp = (540.0 + wave_bonus * 54.0) * BOSS_HP_MULT
			_move_speed = 116.0
			_body_radius = 38.0
			_knockback_mult = 0.24
			score_value = 2600
			_accent_color = Color(1.0, 0.20, 0.54, 1.0)
			action_timer.wait_time = 1.44 / BOSS_FREQ_MULT
		Archetype.ECLIPSE_ARCHITECT:
			max_hp = (720.0 + wave_bonus * 68.0) * BOSS_HP_MULT
			_move_speed = 96.0
			_body_radius = 42.0
			_knockback_mult = 0.18
			score_value = 3600
			_accent_color = Color(0.88, 0.34, 1.0, 1.0)
			action_timer.wait_time = 1.40 / BOSS_FREQ_MULT
		Archetype.CYBER_BOSS:
			max_hp = (700.0 + wave_bonus * 20.0) * BOSS_HP_MULT
			_move_speed = 112.0
			_body_radius = 40.0
			_knockback_mult = 0.26
			score_value = 1900
			_accent_color = Color(0.22, 0.96, 1.0, 1.0)
			action_timer.wait_time = 1.56 / BOSS_FREQ_MULT
		Archetype.OBLIVION_SOVEREIGN:
			max_hp = (1450.0 + wave_bonus * 85.0) * BOSS_HP_MULT
			_move_speed = 118.0
			_body_radius = 46.0
			_knockback_mult = 0.14
			score_value = 8500
			_accent_color = Color(1.0, 0.26, 0.78, 1.0)
			action_timer.wait_time = 1.32 / BOSS_FREQ_MULT
		Archetype.PLAGUE_HYDRA:
			max_hp = (920.0 + wave_bonus * 25.0) * BOSS_HP_MULT
			_move_speed = 108.0
			_body_radius = 41.0
			_knockback_mult = 0.23
			score_value = 2700
			_accent_color = Color(0.56, 1.0, 0.22, 1.0)
			action_timer.wait_time = 1.50 / BOSS_FREQ_MULT
		Archetype.SOLAR_PHOENIX:
			max_hp = (1040.0 + wave_bonus * 27.0) * BOSS_HP_MULT
			_move_speed = 122.0
			_body_radius = 41.0
			_knockback_mult = 0.22
			score_value = 3100
			_accent_color = Color(1.0, 0.68, 0.18, 1.0)
			action_timer.wait_time = 1.44 / BOSS_FREQ_MULT
		Archetype.LEVIATHAN_KRAKEN:
			max_hp = (1180.0 + wave_bonus * 30.0) * BOSS_HP_MULT
			_move_speed = 106.0
			_body_radius = 43.0
			_knockback_mult = 0.19
			score_value = 3800
			_accent_color = Color(0.18, 0.96, 0.78, 1.0)
			action_timer.wait_time = 1.40 / BOSS_FREQ_MULT

	if enemy_hp_mult > 1.001:
		var applied_hp_mult: float = (1.0 + (enemy_hp_mult - 1.0) * 0.55) if is_boss_archetype() else enemy_hp_mult
		max_hp = roundf(max_hp * applied_hp_mult)

	if infinite_wave > 0:
		var min_wait: float = 0.36 if is_boss_archetype() else 0.76
		action_timer.wait_time = maxf(min_wait, action_timer.wait_time / (1.0 + float(infinite_wave - 1) * 0.045))
		_move_speed *= (1.0 + minf(float(infinite_wave - 1) * 0.015, 0.28))

	current_hp = max_hp
	_frames = PixelArt.get_enemy_frames(archetype)
	if _frames.size() > 0:
		body_sprite.texture = _frames[0]

	var shadow_w: int = 44 if is_boss_archetype() else (24 if (archetype == Archetype.BASTION or archetype == Archetype.MIRROR_KNIGHT) else 16)
	shadow_sprite.texture = PixelArt.get_shadow_tex(shadow_w)
	shadow_sprite.position = Vector2(0.0, _body_radius * 0.82)

	var unique_shape: CircleShape2D = CircleShape2D.new()
	unique_shape.radius = _body_radius
	collision_shape.shape = unique_shape

	telegraph_line.width = 2.0
	telegraph_line.default_color = Color(1.0, 0.25, 0.35, 0.0)
	telegraph_line.clear_points()
	telegraph_line.add_point(Vector2.ZERO)
	telegraph_line.add_point(Vector2(300.0, 0.0))
	action_timer.start()

	if is_boss_archetype():
		boss_health_updated.emit(current_hp, max_hp, false, get_boss_title())

func _emit_bolt(pos: Vector2, dir: Vector2, base_speed: float, mode_id: int, extra_bounces: int = 0) -> void:
	var spd_scale: float = 1.0 + minf(float(maxi(0, infinite_wave - 1)) * 0.03, 0.45)
	var boss_shot: bool = is_boss_archetype()
	request_bolt_spawn.emit(pos, dir, base_speed * spd_scale, mode_id, 0 if boss_shot else extra_bounces, boss_shot)

func _spawn_boss_laser(origin_pos: Vector2, angle_rad: float, col: Color, warn_sec: float = 0.44, fire_sec: float = 0.28) -> void:
	var host: Node = get_tree().current_scene.get_node_or_null("EffectsContainer") if get_tree().current_scene != null else null
	if host == null and get_parent() != null and get_parent().get_parent() != null:
		host = get_parent().get_parent().get_node_or_null("EffectsContainer")
	if host == null:
		host = get_parent()
	if host == null:
		return
	var strike: BossLaserStrike = BossLaserStrike.new()
	strike.global_position = origin_pos
	strike.beam_dir = Vector2.from_angle(angle_rad)
	strike.beam_color = col
	strike.damage = 7.0 * attack_damage_mult
	strike.warn_duration = warn_sec
	strike.fire_duration = fire_sec
	host.add_child(strike)

func _spawn_boss_eruption(world_pos: Vector2, rad: float, col: Color, warn_sec: float = 0.46, active_sec: float = 2.8) -> void:
	var host: Node = get_tree().current_scene.get_node_or_null("EffectsContainer") if get_tree().current_scene != null else null
	if host == null and get_parent() != null and get_parent().get_parent() != null:
		host = get_parent().get_parent().get_node_or_null("EffectsContainer")
	if host == null:
		host = get_parent()
	if host == null:
		return
	var clamped: Vector2 = Vector2(clampf(world_pos.x, -515.0, 515.0), clampf(world_pos.y, -235.0, 235.0))
	var zone: BossEruptionZone = BossEruptionZone.new()
	zone.global_position = clamped
	zone.radius = rad
	zone.zone_color = col
	zone.tick_damage = 5.5 * attack_damage_mult
	zone.warn_duration = warn_sec
	zone.active_duration = active_sec
	host.add_child(zone)

func _physics_process(delta: float) -> void:
	if _is_dead:
		return

	_slam_cooldown = maxf(0.0, _slam_cooldown - delta)
	_contact_cooldown = maxf(0.0, _contact_cooldown - delta)
	_slow_timer = maxf(0.0, _slow_timer - delta)
	_squash_cd = maxf(0.0, _squash_cd - delta)
	_pellet_text_cd = maxf(0.0, _pellet_text_cd - delta)
	_hit_flash = move_toward(_hit_flash, 0.0, delta * 6.0)
	_anim_clock += delta * (9.0 if _lunge_timer > 0.0 else 5.5)
	_orbit_blade_angle = fmod(_orbit_blade_angle + delta * 3.6, TAU)

	if _frames.size() >= 2:
		body_sprite.texture = _frames[int(_anim_clock) % _frames.size()]

	if _spawn_warmup > 0.0:
		_spawn_warmup -= delta
		queue_redraw()
		return

	if archetype == Archetype.GRAV_WEAVER:
		_apply_grav_weaver_pull(delta)

	var slow_mult: float = 0.62 if _slow_timer > 0.0 else 1.0
	var ai_vel: Vector2 = _compute_ai_velocity(delta) * slow_mult
	_knockback_vel = _knockback_vel.move_toward(Vector2.ZERO, 680.0 * delta)

	if _pellet_timer > 0.0:
		_pellet_timer -= delta
		velocity = _pellet_vel
	else:
		if _lunge_timer > 0.0:
			_lunge_timer -= delta
			var lunge_spd: float = (860.0 if is_boss_archetype() else 520.0) * slow_mult
			ai_vel = _locked_aim_dir * lunge_spd
		velocity = ai_vel + _knockback_vel

	var col_info: KinematicCollision2D = move_and_collide(velocity * delta)
	if col_info != null:
		if _pellet_timer > 0.0:
			_pellet_vel = _pellet_vel.bounce(col_info.get_normal()) * 0.76
			_knockback_vel = _pellet_vel
		_handle_body_collision(col_info)
	if _is_dead:
		return

	var orb_touch_r: float = _body_radius + 12.5
	var orb_touch_sq: float = orb_touch_r * orb_touch_r
	for orb_n: Node in get_tree().get_nodes_in_group("kinetic_orb"):
		if is_instance_valid(orb_n):
			var o2d: Node2D = orb_n as Node2D
			if o2d != null and o2d.global_position.distance_squared_to(global_position) <= orb_touch_sq:
				if orb_n.has_method("notify_enemy_body_contact"):
					orb_n.call("notify_enemy_body_contact", self)
				if _is_dead:
					return

	_clamp_inside_arena()
	if not is_boss_archetype():
		body_sprite.flip_h = cos(_facing_angle) < -0.12
	var flash_v: float = 1.0 + _hit_flash * 1.8
	var base_alpha: float = 1.0
	if archetype == Archetype.VOID_STALKER and not _telegraphing and _lunge_timer <= 0.0 and _hit_flash <= 0.05:
		base_alpha = 0.42
	if _slow_timer > 0.0:
		body_sprite.modulate = Color(0.55 * flash_v, 0.92 * flash_v, 1.0 * flash_v, base_alpha)
	else:
		body_sprite.modulate = Color(flash_v, flash_v, flash_v, base_alpha)
	if current_hp < max_hp or is_boss_archetype() or archetype == Archetype.BASTION or archetype == Archetype.MIRROR_KNIGHT or archetype == Archetype.GRAV_WEAVER:
		queue_redraw()

func _apply_grav_weaver_pull(delta: float) -> void:
	if is_instance_valid(_target):
		var d_p: float = _target.global_position.distance_to(global_position)
		if d_p > 38.0 and d_p < 220.0:
			var pull_p: Vector2 = (global_position - _target.global_position).normalized()
			_target.global_position += pull_p * 34.0 * delta

func _compute_ai_velocity(delta: float) -> Vector2:
	if not is_instance_valid(_target):
		var players: Array[Node] = get_tree().get_nodes_in_group("player")
		if players.size() > 0:
			_target = players[0] as Node2D
	if not is_instance_valid(_target):
		return Vector2.ZERO

	var to_player: Vector2 = _target.global_position - global_position
	var dist: float = to_player.length()
	var dir: Vector2 = to_player / maxf(dist, 0.001)

	if _telegraphing:
		_telegraph_timer -= delta
		if archetype != Archetype.RUSHER and not is_boss_archetype():
			_locked_aim_dir = _locked_aim_dir.lerp(dir, clampf(delta * 4.5, 0.0, 1.0)).normalized()
		_facing_angle = _locked_aim_dir.angle()
		telegraph_line.rotation = _facing_angle
		var pulse_alpha: float = 0.45 + 0.45 * absf(sin(_telegraph_timer * 24.0))
		var t_col: Color = Color(_accent_color.r, _accent_color.g, _accent_color.b, pulse_alpha)
		telegraph_line.default_color = t_col
		if _telegraph_timer <= 0.0:
			_execute_telegraphed_action()
		return dir * (_move_speed * 0.18)

	telegraph_line.default_color = Color(1.0, 0.25, 0.35, 0.0)
	_facing_angle = lerp_angle(_facing_angle, dir.angle(), clampf(delta * 8.0, 0.0, 1.0))

	match archetype:
		Archetype.DRONE, Archetype.WEAVER, Archetype.CINDER_BOMBER, Archetype.FROST_LICH, Archetype.STORM_CALLER, Archetype.GRAV_WEAVER:
			var tangent: Vector2 = Vector2(-dir.y, dir.x) * _orbit_sign
			if dist > 300.0:
				return (dir * 0.8 + tangent * 0.45).normalized() * _move_speed
			elif dist < 195.0:
				return (-dir * 0.75 + tangent * 0.55).normalized() * _move_speed
			return tangent * _move_speed
		Archetype.RUSHER, Archetype.MITE, Archetype.VOID_STALKER, Archetype.MANA_LEECH:
			return dir * _move_speed
		Archetype.SPLITTER:
			return (_roam_dir * 0.72 + dir * 0.28).normalized() * _move_speed
		Archetype.SAWBLADE:
			_roam_dir = _roam_dir.slerp(dir, clampf(delta * 0.85, 0.0, 1.0)).normalized()
			return _roam_dir * _move_speed
		Archetype.BASTION, Archetype.PRISM_TURRET, Archetype.MIRROR_KNIGHT:
			if dist > 220.0:
				return dir * _move_speed
			return Vector2(-dir.y, dir.x) * (_move_speed * 0.65 * _orbit_sign)
		Archetype.OVERLORD_BOSS, Archetype.VULCAN_BOSS, Archetype.OMEGA_BOSS, Archetype.CRYO_BOSS, Archetype.TESLA_BOSS, Archetype.NEMESIS_REAPER, Archetype.ECLIPSE_ARCHITECT, Archetype.CYBER_BOSS, Archetype.OBLIVION_SOVEREIGN, Archetype.PLAGUE_HYDRA, Archetype.SOLAR_PHOENIX, Archetype.LEVIATHAN_KRAKEN:
			var spd_mult: float = 1.32 if _boss_enraged else 1.0
			var boss_tangent: Vector2 = Vector2(-dir.y, dir.x) * _orbit_sign
			if dist > 235.0:
				return (dir * 0.7 + boss_tangent * 0.5).normalized() * (_move_speed * spd_mult)
			return boss_tangent * (_move_speed * spd_mult)

	return Vector2.ZERO

func _on_action_timer_timeout() -> void:
	if _is_dead or _spawn_warmup > 0.0 or _telegraphing or _lunge_timer > 0.0:
		return
	if not is_instance_valid(_target):
		return

	if archetype == Archetype.SPLITTER:
		var shot_d: Vector2 = (_target.global_position - global_position).normalized()
		_emit_bolt(global_position + shot_d * 20.0, shot_d, 315.0, 0)
		GameFeel.play_enemy_attack_sfx(archetype)
		return

	if archetype == Archetype.MITE:
		_locked_aim_dir = (_target.global_position - global_position).normalized()
		_lunge_timer = 0.26
		GameFeel.play_enemy_attack_sfx(archetype)
		return

	_telegraphing = true
	_locked_aim_dir = (_target.global_position - global_position).normalized()
	if _locked_aim_dir.length_squared() < 0.001:
		_locked_aim_dir = Vector2.LEFT
	_telegraph_timer = (0.44 / BOSS_FREQ_MULT) if is_boss_archetype() else (0.44 if archetype == Archetype.RUSHER else 0.52)

func _execute_telegraphed_action() -> void:
	_telegraphing = false
	telegraph_line.default_color = Color(1.0, 0.25, 0.35, 0.0)
	if _is_dead:
		return

	_attack_cycle += 1
	GameFeel.play_enemy_attack_sfx(archetype)

	match archetype:
		Archetype.DRONE:
			if infinite_wave >= 5:
				for d_off: float in [-0.14, 0.14]:
					var dd: Vector2 = _locked_aim_dir.rotated(d_off)
					_emit_bolt(global_position + dd * (_body_radius + 10.0), dd, 355.0, 0)
			else:
				var muzzle: Vector2 = global_position + _locked_aim_dir * (_body_radius + 10.0)
				_emit_bolt(muzzle, _locked_aim_dir, 345.0, 0)
		Archetype.RUSHER:
			_lunge_timer = 0.40
			GameFeel.spawn_burst(global_position, _accent_color, 10, 0.8, "chunk")
		Archetype.BASTION:
			var b_angles: Array[float] = [-0.36, -0.18, 0.0, 0.18, 0.36] if infinite_wave >= 7 else [-0.28, 0.0, 0.28]
			for offset_ang: float in b_angles:
				var shot_dir: Vector2 = _locked_aim_dir.rotated(offset_ang)
				_emit_bolt(global_position + shot_dir * (_body_radius + 10.0), shot_dir, 325.0, 0)
		Archetype.WEAVER:
			if _attack_cycle % 2 == 0:
				_emit_bolt(global_position, _locked_aim_dir, 145.0, 2)
				_blink_teleport()
			else:
				var s_pos: Vector2 = global_position + _locked_aim_dir * (_body_radius + 12.0)
				_emit_bolt(s_pos, _locked_aim_dir, 535.0, 1)
		Archetype.CINDER_BOMBER:
			for off_b: float in [-0.20, 0.20]:
				var b_dir: Vector2 = _locked_aim_dir.rotated(off_b)
				_emit_bolt(global_position + b_dir * (_body_radius + 10.0), b_dir, 290.0, 3)
		Archetype.SAWBLADE:
			_roam_dir = _locked_aim_dir
			_lunge_timer = 0.45
			GameFeel.spawn_burst(global_position, _accent_color, 10, 0.9, "star")
		Archetype.FROST_LICH:
			var f_angles: Array[float] = [-0.34, -0.17, 0.0, 0.17, 0.34] if infinite_wave >= 7 else [-0.26, 0.0, 0.26]
			for off_i: float in f_angles:
				var i_dir: Vector2 = _locked_aim_dir.rotated(off_i)
				_emit_bolt(global_position + i_dir * (_body_radius + 10.0), i_dir, 360.0, 4)
			if _attack_cycle % 3 == 0 and get_tree().get_nodes_in_group("enemies").size() < 8:
				request_minion_spawn.emit(Archetype.MITE, global_position + Vector2(24.0, 0.0))
				_blink_teleport()
		Archetype.PRISM_TURRET:
			var base_a: float = (PI * 0.25) if (_attack_cycle % 2 == 0) else 0.0
			for q_idx: int in range(4):
				var p_dir: Vector2 = Vector2.from_angle(base_a + float(q_idx) * (PI * 0.5))
				_emit_bolt(global_position + p_dir * (_body_radius + 10.0), p_dir, 460.0, 1)
		Archetype.VOID_STALKER:
			if is_instance_valid(_target):
				var flank: Vector2 = _target.global_position - _locked_aim_dir * 135.0
				flank.x = clampf(flank.x, -510.0, 510.0)
				flank.y = clampf(flank.y, -240.0, 240.0)
				GameFeel.play_enemy_teleport()
				GameFeel.spawn_burst(global_position, _accent_color, 12, 0.9, "star")
				global_position = flank
				GameFeel.spawn_burst(global_position, _accent_color, 12, 0.9, "star")
				_locked_aim_dir = (_target.global_position - global_position).normalized()
			_lunge_timer = 0.34
			for v_off: float in [-0.18, 0.18]:
				var vd: Vector2 = _locked_aim_dir.rotated(v_off)
				_emit_bolt(global_position + vd * 22.0, vd, 380.0, 0)
		Archetype.STORM_CALLER:
			var s_angles: Array[float] = [-0.34, -0.17, 0.0, 0.17, 0.34] if infinite_wave >= 7 else [-0.24, 0.0, 0.24]
			for s_off: float in s_angles:
				var sd: Vector2 = _locked_aim_dir.rotated(s_off)
				_emit_bolt(global_position + sd * (_body_radius + 10.0), sd, 430.0, 5)
		Archetype.MANA_LEECH:
			_emit_bolt(global_position + _locked_aim_dir * 20.0, _locked_aim_dir, 355.0, 6)
			_lunge_timer = 0.28
		Archetype.MIRROR_KNIGHT:
			if _attack_cycle % 2 == 0:
				_lunge_timer = 0.38
				GameFeel.spawn_burst(global_position, _accent_color, 10, 0.9, "star")
			else:
				for mk_off: float in [-0.14, 0.14]:
					var mk_d: Vector2 = _locked_aim_dir.rotated(mk_off)
					_emit_bolt(global_position + mk_d * (_body_radius + 10.0), mk_d, 510.0, 1)
		Archetype.GRAV_WEAVER:
			GameFeel.spawn_shockwave(global_position, 150.0, _accent_color, 0.25, 3.5)
			for gw_i: int in range(6):
				var gw_ang: float = float(_attack_cycle) * 0.4 + (TAU / 6.0) * float(gw_i)
				var gw_dir: Vector2 = Vector2.from_angle(gw_ang)
				var b_mode: int = 4 if (gw_i % 2 == 0) else 6
				_emit_bolt(global_position + gw_dir * 24.0, gw_dir, 340.0, b_mode)
			if _attack_cycle % 2 == 0:
				_blink_teleport()
		Archetype.OVERLORD_BOSS:
			_execute_aegis_boss_pattern()
		Archetype.VULCAN_BOSS:
			_execute_vulcan_boss_pattern()
		Archetype.CRYO_BOSS:
			_execute_cryo_boss_pattern()
		Archetype.TESLA_BOSS:
			_execute_tesla_boss_pattern()
		Archetype.OMEGA_BOSS:
			_execute_omega_boss_pattern()
		Archetype.NEMESIS_REAPER:
			_execute_reaper_boss_pattern()
		Archetype.ECLIPSE_ARCHITECT:
			_execute_eclipse_boss_pattern()
		Archetype.CYBER_BOSS:
			_execute_cyber_boss_pattern()
		Archetype.OBLIVION_SOVEREIGN:
			_execute_oblivion_boss_pattern()
		Archetype.PLAGUE_HYDRA:
			_execute_hydra_boss_pattern()
		Archetype.SOLAR_PHOENIX:
			_execute_phoenix_boss_pattern()
		Archetype.LEVIATHAN_KRAKEN:
			_execute_kraken_boss_pattern()

func _blink_teleport() -> void:
	GameFeel.play_enemy_teleport()
	GameFeel.spawn_burst(global_position, _accent_color, 14, 0.9, "star")
	for _i: int in range(16):
		var candidate: Vector2 = Vector2(randf_range(-490.0, 490.0), randf_range(-225.0, 225.0))
		if is_instance_valid(_target) and candidate.distance_to(_target.global_position) > 190.0:
			global_position = candidate
			break
	GameFeel.spawn_burst(global_position, _accent_color, 14, 0.9, "star")

# Level 01 Boss: CYBER SENTINEL — Special Move: NEON RICOCHET CAGE!
func _execute_cyber_boss_pattern() -> void:
	var slot: int = _attack_cycle % 3
	if slot == 1:
		var count: int = _boss_cnt(10 if _boss_enraged else 7)
		var base_rot: float = float(_attack_cycle) * 0.28 + PI * 0.125
		for i: int in range(count):
			var ang: float = base_rot + (TAU / float(count)) * float(i)
			var d: Vector2 = Vector2.from_angle(ang)
			var m_id: int = 1 if (i % 2 == 0) else 5
			_emit_bolt(global_position + d * (_body_radius + 12.0), d, 375.0, m_id, 2)
		var scene_root: Node = get_tree().current_scene
		if scene_root != null:
			var bump_box: Node = scene_root.get_node_or_null("BumperContainer")
			if bump_box != null:
				for b_node: Node in bump_box.get_children():
					if is_instance_valid(b_node) and b_node is Node2D:
						GameFeel.spawn_shockwave((b_node as Node2D).global_position, 72.0, Color(0.24, 0.98, 1.0, 0.90), 0.24, 3.5)
		GameFeel.play_boss_warning()
		GameFeel.spawn_shockwave(global_position, 150.0, _accent_color, 0.28, 4.5)
		GameFeel.spawn_floating_text(global_position + Vector2(0.0, -34.0), "NEON RICOCHET CAGE!", Color(0.28, 0.98, 1.0, 1.0), 16)
	elif slot == 2:
		_lunge_timer = 0.24 if _boss_enraged else 0.19
		for off: float in _fan_offsets(_boss_cnt(4), 0.56):
			var fd: Vector2 = _locked_aim_dir.rotated(off)
			_emit_bolt(global_position + fd * (_body_radius + 12.0), fd, 420.0, 0, 2)
		GameFeel.play_boss_warning()
	else:
		for p_off: float in _fan_offsets(_boss_cnt(2), 0.42):
			var pd: Vector2 = _locked_aim_dir.rotated(p_off)
			_emit_bolt(global_position + pd * (_body_radius + 14.0), pd, 305.0, 8, 1)
		if get_tree().get_nodes_in_group("enemies").size() < 6:
			request_minion_spawn.emit(Archetype.SPLITTER if _boss_enraged else Archetype.DRONE, global_position + Vector2(-58.0, 22.0))
			request_minion_spawn.emit(Archetype.RUSHER, global_position + Vector2(58.0, 22.0))

# Level 04 Boss: OVERLORD AEGIS — Special Move: AEGIS CONTAINMENT FORTRESS!
func _execute_aegis_boss_pattern() -> void:
	var pattern_slot: int = _attack_cycle % 3
	if pattern_slot == 1:
		var count: int = _boss_cnt(12 if _boss_enraged else 8)
		var base_rot: float = float(_attack_cycle) * 0.35
		for i: int in range(count):
			var ang: float = base_rot + (TAU / float(count)) * float(i)
			var d: Vector2 = Vector2.from_angle(ang)
			_emit_bolt(global_position + d * (_body_radius + 12.0), d, 320.0, 0)
	elif pattern_slot == 2:
		var trap_cnt: int = 8 if _boss_enraged else 6
		var center_pos: Vector2 = _target.global_position if is_instance_valid(_target) else global_position + _locked_aim_dir * 180.0
		for ti: int in range(trap_cnt):
			var tang: float = (TAU / float(trap_cnt)) * float(ti)
			var tpos: Vector2 = center_pos + Vector2.from_angle(tang) * 112.0
			tpos = Vector2(clampf(tpos.x, -520.0, 520.0), clampf(tpos.y, -245.0, 245.0))
			var inward: Vector2 = (center_pos - tpos).normalized()
			_emit_bolt(tpos, inward, 85.0, 2)
		_emit_bolt(global_position + _locked_aim_dir * (_body_radius + 16.0), _locked_aim_dir, 175.0, 9)
		for off: float in _fan_offsets(_boss_cnt(3), 0.52):
			var d2: Vector2 = _locked_aim_dir.rotated(off)
			_emit_bolt(global_position + d2 * (_body_radius + 12.0), d2, 520.0, 1)
		GameFeel.play_singularity_pulse()
		GameFeel.spawn_floating_text(global_position + Vector2(0.0, -34.0), "AEGIS CONTAINMENT!", Color(1.0, 0.42, 0.76, 1.0), 16)
	else:
		var burst_n: int = _boss_cnt(4)
		for bi: int in range(burst_n):
			var bd: Vector2 = Vector2.from_angle(float(_attack_cycle) * 0.25 + (TAU / float(burst_n)) * float(bi))
			_emit_bolt(global_position + bd * (_body_radius + 12.0), bd, 335.0, 0)
		if _boss_enraged:
			_lunge_timer = 0.22
			GameFeel.play_boss_warning()
			GameFeel.spawn_shockwave(global_position, 120.0, _accent_color, 0.28, 4.0)
		else:
			if get_tree().get_nodes_in_group("enemies").size() < 6:
				request_minion_spawn.emit(Archetype.RUSHER, global_position + Vector2(-58.0, 24.0))
				request_minion_spawn.emit(Archetype.MITE, global_position + Vector2(58.0, 24.0))

# Level 02 Boss: VULCAN TITAN — Special Move: CATACLYSMIC MAGMA ERUPTION!
func _execute_vulcan_boss_pattern() -> void:
	var slot: int = _attack_cycle % 3
	if slot == 1:
		var m_count: int = _boss_cnt(8 if _boss_enraged else 6)
		for i: int in range(m_count):
			var ang: float = float(_attack_cycle) * 0.30 + (TAU / float(m_count)) * float(i)
			var md: Vector2 = Vector2.from_angle(ang)
			_emit_bolt(global_position + md * (_body_radius + 14.0), md, 295.0, 3)
		var erupt_cnt: int = 3 if _boss_enraged else 2
		var base_target: Vector2 = _target.global_position if is_instance_valid(_target) else Vector2.ZERO
		for ei: int in range(erupt_cnt):
			var e_off: Vector2 = Vector2.ZERO if ei == 0 else Vector2.from_angle(float(_attack_cycle) + float(ei) * 2.1) * 115.0
			_spawn_boss_eruption(base_target + e_off, 64.0, Color(1.0, 0.44, 0.12, 1.0), 0.46, 2.8)
		GameFeel.play_explosion()
		GameFeel.spawn_shockwave(global_position, 145.0, _accent_color, 0.28, 4.5)
		GameFeel.spawn_floating_text(global_position + Vector2(0.0, -34.0), "MAGMA ERUPTION!", Color(1.0, 0.58, 0.18, 1.0), 16)
	elif slot == 2:
		_lunge_timer = 0.24 if _boss_enraged else 0.20
		for side_a: float in _fan_offsets(_boss_cnt(3), 0.62):
			var fd: Vector2 = _locked_aim_dir.rotated(side_a)
			_emit_bolt(global_position + fd * (_body_radius + 12.0), fd, 380.0, 0)
		GameFeel.play_boss_warning()
	else:
		if get_tree().get_nodes_in_group("enemies").size() < 6:
			var summon_id: int = Archetype.SAWBLADE if _boss_enraged else Archetype.CINDER_BOMBER
			request_minion_spawn.emit(summon_id, global_position + Vector2(-60.0, 20.0))
			request_minion_spawn.emit(Archetype.MITE, global_position + Vector2(60.0, 20.0))
		for s_off: float in _fan_offsets(_boss_cnt(2), 0.48):
			var sd: Vector2 = _locked_aim_dir.rotated(s_off)
			_emit_bolt(global_position + sd * 44.0, sd, 320.0, 3)

# Level 06 Boss: SERAPH OMEGA — Special Move: ASTRAL DIVINE JUDGMENT!
func _execute_omega_boss_pattern() -> void:
	var slot: int = _attack_cycle % 4
	if slot == 1:
		var count: int = _boss_cnt(14 if _boss_enraged else 10)
		var rot: float = float(_attack_cycle) * 0.28
		for i: int in range(count):
			var ang: float = rot + (TAU / float(count)) * float(i)
			var od: Vector2 = Vector2.from_angle(ang)
			var mode_i: int = 5 if (i % 2 == 0) else 1
			_emit_bolt(global_position + od * (_body_radius + 12.0), od, 415.0, mode_i)
	elif slot == 2:
		_blink_teleport()
		if is_instance_valid(_target):
			_locked_aim_dir = (_target.global_position - global_position).normalized()
		for a_off: float in _fan_offsets(_boss_cnt(4), 0.56):
			var ad: Vector2 = _locked_aim_dir.rotated(a_off)
			_emit_bolt(global_position + ad * (_body_radius + 12.0), ad, 390.0, 4)
		for d_off: float in _fan_offsets(_boss_cnt(1), 0.28):
			var dd: Vector2 = _locked_aim_dir.rotated(d_off)
			_emit_bolt(global_position + dd * 42.0, dd, 360.0, 6)
	elif slot == 3:
		GameFeel.play_enemy_teleport()
		GameFeel.spawn_burst(global_position, _accent_color, 16, 1.0, "star")
		global_position = Vector2(0.0, -25.0)
		var ray_count: int = 8 if _boss_enraged else 4
		var base_ang: float = (PI * 0.25) if (_attack_cycle % 2 == 0) else 0.0
		for ri: int in range(ray_count):
			var r_ang: float = base_ang + (TAU / float(ray_count)) * float(ri)
			_spawn_boss_laser(global_position, r_ang, Color(1.0, 0.88, 0.32, 1.0), 0.46, 0.30)
		for sg_i: int in [-1, 1]:
			var sg_dir: Vector2 = Vector2(float(sg_i), 0.25).normalized()
			_emit_bolt(global_position + sg_dir * (_body_radius + 14.0), sg_dir, 155.0, 9)
		GameFeel.play_boss_warning()
		GameFeel.spawn_shockwave(global_position, 185.0, _accent_color, 0.32, 5.0)
		GameFeel.spawn_floating_text(global_position + Vector2(0.0, -36.0), "DIVINE JUDGMENT!", Color(1.0, 0.92, 0.36, 1.0), 17)
	else:
		for s_off: float in _fan_offsets(_boss_cnt(4), 0.50):
			var sd: Vector2 = _locked_aim_dir.rotated(s_off)
			_emit_bolt(global_position + sd * (_body_radius + 12.0), sd, 405.0, 1)
		if get_tree().get_nodes_in_group("enemies").size() < 6:
			request_minion_spawn.emit(Archetype.MANA_LEECH, global_position + Vector2(-64.0, 24.0))
			request_minion_spawn.emit(Archetype.STORM_CALLER if _boss_enraged else Archetype.MITE, global_position + Vector2(64.0, 24.0))

# Level 03 Boss: GLACIER MONARCH — Special Move: ABSOLUTE ZERO BLIZZARD!
func _execute_cryo_boss_pattern() -> void:
	var slot: int = _attack_cycle % 3
	if slot == 1:
		var count: int = _boss_cnt(12 if _boss_enraged else 8)
		var rot: float = float(_attack_cycle) * 0.32
		for i: int in range(count):
			var ang: float = rot + (TAU / float(count)) * float(i)
			var cd: Vector2 = Vector2.from_angle(ang)
			var c_mode: int = 8 if (i % 3 == 0) else 4
			_emit_bolt(global_position + cd * (_body_radius + 12.0), cd, 355.0, c_mode)
		if is_instance_valid(_target) and _target.global_position.distance_to(global_position) <= 280.0:
			if _target.has_method("apply_chill"):
				_target.call("apply_chill", 1.85)
		GameFeel.play_boss_warning()
		GameFeel.spawn_shockwave(global_position, 280.0, Color(0.42, 0.98, 1.0, 0.95), 0.34, 5.5)
		GameFeel.spawn_floating_text(global_position + Vector2(0.0, -34.0), "ABSOLUTE ZERO BLIZZARD!", Color(0.52, 0.98, 1.0, 1.0), 16)
	elif slot == 2:
		_blink_teleport()
		if is_instance_valid(_target):
			_locked_aim_dir = (_target.global_position - global_position).normalized()
		for off_c: float in _fan_offsets(_boss_cnt(5), 0.58):
			var fd: Vector2 = _locked_aim_dir.rotated(off_c)
			_emit_bolt(global_position + fd * (_body_radius + 12.0), fd, 455.0, 4 if absf(off_c) > 0.05 else 1)
	else:
		var ring_c: int = _boss_cnt(4)
		for ci: int in range(ring_c):
			var cd2: Vector2 = Vector2.from_angle(float(_attack_cycle) * 0.2 + (TAU / float(ring_c)) * float(ci))
			_emit_bolt(global_position + cd2 * (_body_radius + 12.0), cd2, 350.0, 4)
		if _boss_enraged:
			_lunge_timer = 0.22
			GameFeel.play_boss_warning()
		if get_tree().get_nodes_in_group("enemies").size() < 6:
			request_minion_spawn.emit(Archetype.FROST_LICH if _boss_enraged else Archetype.MITE, global_position + Vector2(-56.0, 24.0))
			request_minion_spawn.emit(Archetype.MITE, global_position + Vector2(56.0, 24.0))

# Level 05 Boss: VOLT ARCHON — Special Move: TESLA ARC BEAM OVERLOAD!
func _execute_tesla_boss_pattern() -> void:
	var slot: int = _attack_cycle % 3
	if slot == 1:
		var count: int = _boss_cnt(12 if _boss_enraged else 8)
		var rot: float = float(_attack_cycle) * 0.26
		for i: int in range(count):
			var ang: float = rot + (TAU / float(count)) * float(i)
			var td: Vector2 = Vector2.from_angle(ang)
			var b_m: int = 5 if (i % 2 == 0) else 6
			_emit_bolt(global_position + td * (_body_radius + 12.0), td, 410.0, b_m)
		GameFeel.spawn_shockwave(global_position, 145.0, _accent_color, 0.26, 4.5)
	elif slot == 2:
		_blink_teleport()
		if is_instance_valid(_target):
			_locked_aim_dir = (_target.global_position - global_position).normalized()
		var arc_beams: int = 5 if _boss_enraged else 3
		var base_aim_a: float = _locked_aim_dir.angle()
		for b_off: float in _fan_offsets(arc_beams, 0.44 if _boss_enraged else 0.30):
			_spawn_boss_laser(global_position, base_aim_a + b_off, Color(0.32, 1.0, 0.64, 1.0), 0.42, 0.26)
		for dr_off: float in _fan_offsets(_boss_cnt(2), 0.32):
			var dr_d: Vector2 = _locked_aim_dir.rotated(dr_off)
			_emit_bolt(global_position + dr_d * 40.0, dr_d, 360.0, 6)
		GameFeel.play_boss_warning()
		GameFeel.spawn_floating_text(global_position + Vector2(0.0, -34.0), "TESLA ARC BEAMS!", Color(0.36, 1.0, 0.66, 1.0), 16)
	else:
		_lunge_timer = 0.22 if _boss_enraged else 0.18
		for l_off: float in _fan_offsets(_boss_cnt(4), 0.55):
			var ld: Vector2 = _locked_aim_dir.rotated(l_off)
			_emit_bolt(global_position + ld * (_body_radius + 12.0), ld, 420.0, 5)
		GameFeel.play_boss_warning()
		if get_tree().get_nodes_in_group("enemies").size() < 6:
			request_minion_spawn.emit(Archetype.MANA_LEECH, global_position + Vector2(-58.0, 22.0))
			request_minion_spawn.emit(Archetype.STORM_CALLER if _boss_enraged else Archetype.MITE, global_position + Vector2(58.0, 22.0))

# NEW Infinite Boss #1: CHRONO REAPER — Shadow-Blink + Boomerang Scythes + Execution Lunge
func _execute_reaper_boss_pattern() -> void:
	var slot: int = _attack_cycle % 3
	if slot == 1:
		_blink_teleport()
		if is_instance_valid(_target):
			_locked_aim_dir = (_target.global_position - global_position).normalized()
		var fan_n: int = _boss_cnt(5 if _boss_enraged else 3)
		for sc_off: float in _fan_offsets(fan_n, 0.62 if _boss_enraged else 0.48):
			var sc_dir: Vector2 = _locked_aim_dir.rotated(sc_off)
			_emit_bolt(global_position + sc_dir * (_body_radius + 12.0), sc_dir, 430.0, 7)
		GameFeel.play_boomerang_scythe()
		GameFeel.spawn_shockwave(global_position, 140.0, _accent_color, 0.26, 4.5)
	elif slot == 2:
		_lunge_timer = 0.25 if _boss_enraged else 0.20
		GameFeel.play_boss_warning()
		GameFeel.spawn_floating_text(global_position, "REAPER SLASH!", _accent_color.lightened(0.25), 16)
		for m_off: float in _fan_offsets(_boss_cnt(3), 0.65):
			var m_dir: Vector2 = (-_locked_aim_dir).rotated(m_off)
			_emit_bolt(global_position + m_dir * 34.0, m_dir, 145.0, 2)
	else:
		var count: int = _boss_cnt(12 if _boss_enraged else 8)
		var rot: float = float(_attack_cycle) * 0.34
		for i: int in range(count):
			var ang: float = rot + (TAU / float(count)) * float(i)
			var rd: Vector2 = Vector2.from_angle(ang)
			var r_mode: int = 7 if (i % 2 == 0) else 6
			_emit_bolt(global_position + rd * (_body_radius + 14.0), rd, 390.0, r_mode)
		GameFeel.play_boomerang_scythe()
		if get_tree().get_nodes_in_group("enemies").size() < 7:
			request_minion_spawn.emit(Archetype.VOID_STALKER, global_position + Vector2(-62.0, 24.0))
			if _boss_enraged:
				request_minion_spawn.emit(Archetype.MANA_LEECH, global_position + Vector2(62.0, 24.0))

# NEW Infinite Boss #2: ARCHON ECLIPSE — Prism Splitters + Gravity Singularity + Pellet Ball Hijack
func _execute_eclipse_boss_pattern() -> void:
	var slot: int = _attack_cycle % 4
	if slot == 1:
		var p_cnt: int = _boss_cnt(4 if _boss_enraged else 3)
		for p_off: float in _fan_offsets(p_cnt, 0.60 if _boss_enraged else 0.48):
			var p_dir: Vector2 = _locked_aim_dir.rotated(p_off)
			_emit_bolt(global_position + p_dir * (_body_radius + 14.0), p_dir, 310.0, 8)
		GameFeel.spawn_shockwave(global_position, 150.0, Color(1.0, 0.90, 0.34, 0.95), 0.28, 4.5)
	elif slot == 2:
		var sing_cnt: int = _boss_cnt(2 if _boss_enraged else 1)
		for sg_off: float in _fan_offsets(sing_cnt, 0.52):
			var sg_d: Vector2 = _locked_aim_dir.rotated(sg_off)
			_emit_bolt(global_position + sg_d * (_body_radius + 16.0), sg_d, 165.0, 9)
		for sn_off: float in _fan_offsets(_boss_cnt(4), 0.56):
			var sn_d: Vector2 = _locked_aim_dir.rotated(sn_off)
			_emit_bolt(global_position + sn_d * (_body_radius + 12.0), sn_d, 495.0, 1)
		GameFeel.play_singularity_pulse()
		GameFeel.spawn_floating_text(global_position, "SINGULARITY WELL!", Color(0.86, 0.44, 1.0, 1.0), 16)
	elif slot == 3:
		if is_instance_valid(_target):
			GameFeel.play_orb_hijack()
			GameFeel.spawn_shockwave(global_position, 185.0, Color(1.0, 0.28, 0.78, 0.95), 0.32, 5.0)
			for orb_n: Node in get_tree().get_nodes_in_group("kinetic_orb"):
				if is_instance_valid(orb_n) and orb_n.has_method("boss_hijack_toward"):
					orb_n.call("boss_hijack_toward", _target.global_position)
		var st_cnt: int = _boss_cnt(6)
		for st_i: int in range(st_cnt):
			var st_ang: float = float(_attack_cycle) * 0.25 + (TAU / float(st_cnt)) * float(st_i)
			var st_d: Vector2 = Vector2.from_angle(st_ang)
			_emit_bolt(global_position + st_d * (_body_radius + 12.0), st_d, 420.0, 5)
	else:
		_blink_teleport()
		if is_instance_valid(_target):
			_locked_aim_dir = (_target.global_position - global_position).normalized()
		var sp_count: int = _boss_cnt(10 if _boss_enraged else 8)
		for i: int in range(sp_count):
			var ang: float = float(_attack_cycle) * 0.4 + (TAU / float(sp_count)) * float(i)
			var ed: Vector2 = Vector2.from_angle(ang)
			var emode: int = 7 if (i % 2 == 0) else 4
			_emit_bolt(global_position + ed * (_body_radius + 14.0), ed, 405.0, emode)
		GameFeel.play_boomerang_scythe()
		if get_tree().get_nodes_in_group("enemies").size() < 7:
			var escort_id: int = Archetype.MIRROR_KNIGHT if _boss_enraged else Archetype.GRAV_WEAVER
			request_minion_spawn.emit(escort_id, global_position + Vector2(-64.0, 24.0))

# SPECIAL INFINITE WAVE 25 APEX BOSS: OBLIVION SOVEREIGN — 4 Totally Unique Cosmic Moves!
func _execute_oblivion_boss_pattern() -> void:
	var slot: int = _attack_cycle % 4
	if slot == 1:
		# Move 1: OBLIVION OCTA-LASER MATRIX — Sweeping cosmic death-rays from central Eye Core!
		var laser_cnt: int = 8 if _boss_enraged else 6
		var base_rot: float = float(_attack_cycle) * 0.34
		for li: int in range(laser_cnt):
			var l_ang: float = base_rot + (TAU / float(laser_cnt)) * float(li)
			var l_col: Color = Color(1.0, 0.24, 0.78, 1.0) if (li % 2 == 0) else Color(0.24, 0.98, 1.0, 1.0)
			_spawn_boss_laser(global_position, l_ang, l_col, 0.44, 0.30)
		var ring_n: int = _boss_cnt(8)
		for ri: int in range(ring_n):
			var rd: Vector2 = Vector2.from_angle(base_rot + PI / float(laser_cnt) + (TAU / float(ring_n)) * float(ri))
			_emit_bolt(global_position + rd * (_body_radius + 14.0), rd, 390.0, 5 if (ri % 2 == 0) else 6)
		GameFeel.play_boss_warning()
		GameFeel.spawn_shockwave(global_position, 210.0, Color(1.0, 0.28, 0.80, 0.95), 0.34, 5.5)
		GameFeel.spawn_floating_text(global_position + Vector2(0.0, -40.0), "OBLIVION LASER MATRIX!", Color(1.0, 0.38, 0.86, 1.0), 17)
	elif slot == 2:
		# Move 2: CHRONO-RIFT BLINK & SCYTHE VORTEX — Leaves Void Eruption behind & fires curving scythe halo!
		_spawn_boss_eruption(global_position, 72.0, Color(0.76, 0.20, 1.0, 1.0), 0.38, 3.0)
		_blink_teleport()
		if is_instance_valid(_target):
			_locked_aim_dir = (_target.global_position - global_position).normalized()
		var sc_count: int = _boss_cnt(10 if _boss_enraged else 8)
		for si: int in range(sc_count):
			var sang: float = float(_attack_cycle) * 0.28 + (TAU / float(sc_count)) * float(si)
			var sdir: Vector2 = Vector2.from_angle(sang)
			_emit_bolt(global_position + sdir * (_body_radius + 14.0), sdir, 430.0, 7 if (si % 2 == 0) else 6)
		GameFeel.play_boomerang_scythe()
		GameFeel.spawn_floating_text(global_position + Vector2(0.0, -40.0), "CHRONO-RIFT SCYTHE VORTEX!", Color(0.42, 0.98, 1.0, 1.0), 17)
	elif slot == 3:
		# Move 3: DIMENSIONAL ORB & SINGULARITY CATACLYSM — Warps Pellet Balls + Tri-Void Eruptions + Twin Singularities!
		var p_pos: Vector2 = _target.global_position if is_instance_valid(_target) else Vector2.ZERO
		if is_instance_valid(_target):
			GameFeel.play_orb_hijack()
			for orb_n: Node in get_tree().get_nodes_in_group("kinetic_orb"):
				if is_instance_valid(orb_n) and orb_n.has_method("boss_hijack_toward"):
					orb_n.call("boss_hijack_toward", p_pos)
		for ei: int in range(3):
			var e_ang: float = float(_attack_cycle) * 0.5 + (TAU / 3.0) * float(ei)
			_spawn_boss_eruption(p_pos + Vector2.from_angle(e_ang) * 96.0, 62.0, Color(0.92, 0.22, 0.84, 1.0), 0.48, 2.8)
		for sg_off: float in [-0.36, 0.36]:
			var sg_d: Vector2 = _locked_aim_dir.rotated(sg_off)
			_emit_bolt(global_position + sg_d * (_body_radius + 16.0), sg_d, 175.0, 9)
		GameFeel.play_singularity_pulse()
		GameFeel.spawn_shockwave(global_position, 220.0, Color(0.88, 0.32, 1.0, 0.95), 0.36, 5.5)
		GameFeel.spawn_floating_text(global_position + Vector2(0.0, -40.0), "SINGULARITY CATACLYSM!", Color(1.0, 0.88, 0.34, 1.0), 17)
	else:
		# Move 4: RICOCHET SUPERNOVA SPIRAL — Multi-bounce Prism Splitters + Ricochet Starburst!
		var sp_n: int = _boss_cnt(12 if _boss_enraged else 9)
		for i: int in range(sp_n):
			var ang: float = -float(_attack_cycle) * 0.36 + (TAU / float(sp_n)) * float(i)
			var dir_s: Vector2 = Vector2.from_angle(ang)
			var m_s: int = 8 if (i % 3 == 0) else (1 if (i % 2 == 0) else 4)
			_emit_bolt(global_position + dir_s * (_body_radius + 14.0), dir_s, 395.0, m_s, 2)
		if get_tree().get_nodes_in_group("enemies").size() < 7:
			var herald_id: int = Archetype.MIRROR_KNIGHT if _boss_enraged else Archetype.VOID_STALKER
			request_minion_spawn.emit(herald_id, global_position + Vector2(-72.0, 26.0))
		GameFeel.play_boss_warning()
		GameFeel.spawn_floating_text(global_position + Vector2(0.0, -40.0), "RICOCHET SUPERNOVA!", Color(1.0, 0.92, 0.36, 1.0), 17)

# Level 07 Boss: PLAGUE HYDRA — Special Move: TOXIC SPORE ERUPTION!
func _execute_hydra_boss_pattern() -> void:
	var slot: int = _attack_cycle % 3
	if slot == 1:
		var count: int = _boss_cnt(10 if _boss_enraged else 8)
		var rot: float = float(_attack_cycle) * 0.31
		for i: int in range(count):
			var ang: float = rot + (TAU / float(count)) * float(i)
			var vd: Vector2 = Vector2.from_angle(ang)
			var m_id: int = 3 if (i % 3 == 0) else 5
			_emit_bolt(global_position + vd * (_body_radius + 12.0), vd, 355.0, m_id)
		var p_pos: Vector2 = _target.global_position if is_instance_valid(_target) else Vector2.ZERO
		var pool_cnt: int = 3 if _boss_enraged else 2
		for pi: int in range(pool_cnt):
			var p_off: Vector2 = Vector2.ZERO if pi == 0 else Vector2.from_angle(float(_attack_cycle) + float(pi) * 2.2) * 105.0
			_spawn_boss_eruption(p_pos + p_off, 64.0, Color(0.56, 1.0, 0.22, 1.0), 0.44, 2.8)
		GameFeel.play_boss_warning()
		GameFeel.spawn_shockwave(global_position, 165.0, Color(0.56, 1.0, 0.22, 0.95), 0.30, 4.5)
		GameFeel.spawn_floating_text(global_position + Vector2(0.0, -36.0), "TOXIC SPORE ERUPTION!", Color(0.62, 1.0, 0.28, 1.0), 16)
	elif slot == 2:
		for h_i: int in [-1, 0, 1]:
			var head_aim: Vector2 = _locked_aim_dir.rotated(float(h_i) * 0.34)
			for sub_off: float in _fan_offsets(_boss_cnt(2), 0.14):
				var sd: Vector2 = head_aim.rotated(sub_off)
				_emit_bolt(global_position + sd * (_body_radius + 12.0), sd, 405.0, 8 if h_i == 0 else 0)
		if _boss_enraged:
			_lunge_timer = 0.21
	else:
		for m_off: float in _fan_offsets(_boss_cnt(4), 0.62):
			var md: Vector2 = _locked_aim_dir.rotated(m_off)
			_emit_bolt(global_position + md * 38.0, md, 155.0, 2)
		if get_tree().get_nodes_in_group("enemies").size() < 7:
			request_minion_spawn.emit(Archetype.SPLITTER if _boss_enraged else Archetype.MITE, global_position + Vector2(-58.0, 24.0))
			request_minion_spawn.emit(Archetype.MITE, global_position + Vector2(58.0, 24.0))

# Level 09 Boss: HELIOS PHOENIX — Special Move: SOLAR SUPERNOVA FLARE!
func _execute_phoenix_boss_pattern() -> void:
	var slot: int = _attack_cycle % 3
	if slot == 1:
		_blink_teleport()
		var ray_cnt: int = 6 if _boss_enraged else 4
		var rot_b: float = float(_attack_cycle) * 0.26
		for ri: int in range(ray_cnt):
			_spawn_boss_laser(global_position, rot_b + (TAU / float(ray_cnt)) * float(ri), Color(1.0, 0.72, 0.18, 1.0), 0.42, 0.28)
		var f_cnt: int = _boss_cnt(8)
		for fi: int in range(f_cnt):
			var fd: Vector2 = Vector2.from_angle(rot_b + PI / float(ray_cnt) + (TAU / float(f_cnt)) * float(fi))
			_emit_bolt(global_position + fd * (_body_radius + 12.0), fd, 415.0, 3 if (fi % 2 == 0) else 1)
		GameFeel.play_boss_warning()
		GameFeel.spawn_shockwave(global_position, 190.0, Color(1.0, 0.68, 0.18, 0.95), 0.32, 5.0)
		GameFeel.spawn_floating_text(global_position + Vector2(0.0, -36.0), "SOLAR SUPERNOVA FLARE!", Color(1.0, 0.80, 0.24, 1.0), 17)
	elif slot == 2:
		_lunge_timer = 0.24 if _boss_enraged else 0.19
		if is_instance_valid(_target):
			_locked_aim_dir = (_target.global_position - global_position).normalized()
		for w_off: float in _fan_offsets(_boss_cnt(5), 0.58):
			var wd: Vector2 = _locked_aim_dir.rotated(w_off)
			_emit_bolt(global_position + wd * (_body_radius + 12.0), wd, 445.0, 7 if absf(w_off) > 0.25 else 1)
		_spawn_boss_eruption(global_position, 68.0, Color(1.0, 0.56, 0.14, 1.0), 0.36, 2.6)
	else:
		for s_off: float in _fan_offsets(_boss_cnt(3), 0.46):
			var sd2: Vector2 = _locked_aim_dir.rotated(s_off)
			_emit_bolt(global_position + sd2 * (_body_radius + 14.0), sd2, 330.0, 8)
		if get_tree().get_nodes_in_group("enemies").size() < 6:
			request_minion_spawn.emit(Archetype.CINDER_BOMBER, global_position + Vector2(-60.0, 22.0))
			if _boss_enraged:
				request_minion_spawn.emit(Archetype.PRISM_TURRET, global_position + Vector2(60.0, 22.0))

# Level 11 Boss: ABYSSAL KRAKEN — Special Move: MAELSTROM TIDAL VORTEX!
func _execute_kraken_boss_pattern() -> void:
	var slot: int = _attack_cycle % 3
	if slot == 1:
		var arm_cnt: int = _boss_cnt(12 if _boss_enraged else 8)
		var base_a: float = float(_attack_cycle) * 0.33
		for ai: int in range(arm_cnt):
			var ad: Vector2 = Vector2.from_angle(base_a + (TAU / float(arm_cnt)) * float(ai))
			var am: int = 4 if (ai % 2 == 0) else 6
			_emit_bolt(global_position + ad * (_body_radius + 14.0), ad, 375.0, am)
		for sg_s: float in [-0.42, 0.42]:
			var sg_dir: Vector2 = _locked_aim_dir.rotated(sg_s)
			_emit_bolt(global_position + sg_dir * (_body_radius + 16.0), sg_dir, 165.0, 9)
		GameFeel.play_singularity_pulse()
		GameFeel.spawn_shockwave(global_position, 200.0, Color(0.18, 0.96, 0.78, 0.95), 0.34, 5.0)
		GameFeel.spawn_floating_text(global_position + Vector2(0.0, -38.0), "MAELSTROM TIDAL VORTEX!", Color(0.28, 1.0, 0.84, 1.0), 17)
	elif slot == 2:
		_blink_teleport()
		if is_instance_valid(_target):
			_locked_aim_dir = (_target.global_position - global_position).normalized()
			_spawn_boss_eruption(_target.global_position, 66.0, Color(0.18, 0.92, 0.82, 1.0), 0.45, 2.6)
		for t_off: float in _fan_offsets(_boss_cnt(5), 0.56):
			var td: Vector2 = _locked_aim_dir.rotated(t_off)
			_emit_bolt(global_position + td * (_body_radius + 12.0), td, 430.0, 7 if absf(t_off) > 0.2 else 4)
	else:
		for r_off: float in _fan_offsets(_boss_cnt(4), 0.48):
			var rd2: Vector2 = _locked_aim_dir.rotated(r_off)
			_emit_bolt(global_position + rd2 * (_body_radius + 12.0), rd2, 395.0, 5)
		if get_tree().get_nodes_in_group("enemies").size() < 6:
			request_minion_spawn.emit(Archetype.VOID_STALKER, global_position + Vector2(-62.0, 24.0))
			request_minion_spawn.emit(Archetype.FROST_LICH if _boss_enraged else Archetype.MANA_LEECH, global_position + Vector2(62.0, 24.0))

func _handle_body_collision(col_info: KinematicCollision2D) -> void:
	var normal: Vector2 = col_info.get_normal()
	var hit_pos: Vector2 = col_info.get_position()
	var collider: Object = col_info.get_collider()

	if archetype == Archetype.SPLITTER or archetype == Archetype.SAWBLADE:
		_roam_dir = _roam_dir.bounce(normal)
		if archetype == Archetype.SAWBLADE:
			GameFeel.play_bounce(2, false)
			GameFeel.spawn_burst(hit_pos, Color(1.0, 0.72, 0.24, 1.0), 7, 0.8, "star")

	if collider != null and collider.is_in_group("player"):
		if _contact_cooldown <= 0.0 and collider.has_method("take_damage"):
			_contact_cooldown = 0.65
			var push_to_player: Vector2 = (-normal).normalized()
			var base_c: float = 7.0 if is_boss_archetype() else 4.5
			var c_dmg: float = base_c * attack_damage_mult
			collider.call("take_damage", c_dmg, push_to_player)
			if archetype == Archetype.MANA_LEECH and collider.has_method("drain_mp"):
				collider.call("drain_mp", 16.0)
			_knockback_vel = normal * 260.0
			_lunge_timer = 0.0
		return

	var knock_speed: float = _knockback_vel.length()
	if knock_speed > 255.0 and _slam_cooldown <= 0.0:
		_slam_cooldown = 0.16
		if not is_boss_archetype() and collider != null and collider.has_method("trigger_bump"):
			collider.call("trigger_bump", hit_pos)
		var slam_dmg: float = 5.0 if _pellet_timer > 0.0 else 34.0
		var col_dmg: float = 5.0 if _pellet_timer > 0.0 else 26.0
		if collider != null and collider.is_in_group("enemies") and collider.has_method("take_kinetic_hit"):
			var hit_boss: bool = collider.has_method("is_boss_archetype") and bool(collider.call("is_boss_archetype"))
			if not hit_boss:
				collider.call("take_kinetic_hit", col_dmg, (-normal) * (knock_speed * 0.8), 2, false)
			_knockback_vel = _knockback_vel.bounce(normal) * 0.65
			return
		_knockback_vel = _knockback_vel.bounce(normal) * 0.72
		if is_boss_archetype():
			return
		GameFeel.play_wall_slam()
		GameFeel.spawn_decal(hit_pos, false, _accent_color)
		GameFeel.add_shake(0.22, 0.012)
		GameFeel.spawn_burst(hit_pos, Color(1.0, 0.78, 0.25, 1.0), 14, 1.0, "chunk")
		GameFeel.spawn_floating_text(global_position, "WALL SLAM!", Color(1.0, 0.82, 0.25, 1.0), 16)
		_apply_damage(slam_dmg, true)
	elif _lunge_timer > 0.0:
		if is_boss_archetype():
			_locked_aim_dir = _locked_aim_dir.bounce(normal)
			GameFeel.play_wall_slam()
			GameFeel.add_shake(0.26, 0.015)
		else:
			_lunge_timer = 0.0
			_knockback_vel = normal * 240.0

func take_orb_pellet_hit(pellet_hurt: float, base_tier_dmg: float, knock_dir: Vector2, orb_tier: int) -> Dictionary:
	if _is_dead:
		return {"damage": 0.0, "killed": false}

	var clean_dir: Vector2 = knock_dir.normalized() if knock_dir.length_squared() > 0.001 else Vector2.UP
	var tier_clamped: int = clampi(orb_tier, 1, 8)
	var pellet_spd: float = (560.0 + float(tier_clamped) * 55.0) * (0.38 if is_boss_archetype() else 1.0)
	_pellet_vel = clean_dir * pellet_spd
	_pellet_timer = 0.14 if is_boss_archetype() else 0.22
	_knockback_vel = _pellet_vel

	if not is_boss_archetype():
		_telegraphing = false
		_lunge_timer = 0.0
		telegraph_line.default_color = Color(1.0, 0.25, 0.35, 0.0)

	var total_dmg: float = pellet_hurt
	if _pellet_text_cd <= 0.0:
		_pellet_text_cd = 0.42
		GameFeel.spawn_floating_text(global_position + Vector2(0.0, -_body_radius - 10.0), "-%d PELLET!" % int(round(total_dmg)), Color(1.0, 0.56, 0.18, 1.0), 16 if is_boss_archetype() else 14)
	var killed_now: bool = _apply_damage(total_dmg, false)
	return {"damage": total_dmg, "killed": killed_now}

func take_kinetic_hit(amount: float, impulse: Vector2, hit_tier: int = 1, ignore_armor: bool = false) -> bool:
	if _is_dead:
		return false

	var final_damage: float = amount
	if (archetype == Archetype.BASTION or archetype == Archetype.MIRROR_KNIGHT) and not ignore_armor and hit_tier < 3:
		var incoming_dir: Vector2 = (-impulse).normalized()
		var facing_vec: Vector2 = Vector2.from_angle(_facing_angle)
		if facing_vec.dot(incoming_dir) > 0.35:
			final_damage *= (0.35 if archetype == Archetype.MIRROR_KNIGHT else 0.45)
			var block_txt: String = "MIRROR AEGIS!" if archetype == Archetype.MIRROR_KNIGHT else "ARMOR!"
			GameFeel.spawn_floating_text(global_position, block_txt, Color(1.0, 0.88, 0.38, 1.0), 14)

	_knockback_vel += impulse * _knockback_mult
	if _knockback_vel.length() > 920.0:
		_knockback_vel = _knockback_vel.normalized() * 920.0
	if not is_boss_archetype():
		_telegraphing = false
		_lunge_timer = 0.0
		telegraph_line.default_color = Color(1.0, 0.25, 0.35, 0.0)
	return _apply_damage(final_damage, false)

func _apply_damage(amount: float, from_wall_slam: bool) -> bool:
	if _is_dead:
		return false
	current_hp = maxf(0.0, current_hp - amount)
	_hit_flash = 1.0

	if is_boss_archetype():
		if not _boss_enraged and current_hp > 0.0 and current_hp <= max_hp * 0.5:
			_boss_enraged = true
			action_timer.wait_time = maxf(0.36, action_timer.wait_time * 0.72)
			GameFeel.play_boss_warning()
			GameFeel.add_shake(0.42, 0.03, Color(1.0, 0.25, 0.4, 0.3))
			GameFeel.spawn_shockwave(global_position, 195.0, _accent_color, 0.38, 5.0)
			GameFeel.spawn_floating_text(global_position, "PHASE II: ENRAGED!", _accent_color.lightened(0.25), 19)
		boss_health_updated.emit(current_hp, max_hp, _boss_enraged, get_boss_title())

	if _squash_cd <= 0.0:
		_squash_cd = 0.075
		if _squash_tween != null and _squash_tween.is_valid():
			_squash_tween.kill()
		body_sprite.scale = Vector2(1.22, 0.80)
		_squash_tween = create_tween()
		_squash_tween.tween_property(body_sprite, "scale", Vector2.ONE, 0.13).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

	if current_hp <= 0.0:
		_die(from_wall_slam)
		return true
	return false

func _die(from_wall_slam: bool) -> void:
	if _is_dead:
		return
	_is_dead = true
	var is_boss_unit: bool = is_boss_archetype()
	GameFeel.play_enemy_death_sfx(archetype)
	GameFeel.spawn_decal(global_position, is_boss_unit, _accent_color)
	GameFeel.spawn_burst(global_position, _accent_color, 36 if is_boss_unit else 22, 1.35 if is_boss_unit else 1.15, "chunk")
	GameFeel.spawn_shockwave(global_position, _body_radius * 3.0, _accent_color, 0.34 if is_boss_unit else 0.25, 4.5)

	if archetype == Archetype.SPLITTER:
		GameFeel.play_enemy_split()
		request_minion_spawn.emit(Archetype.MITE, global_position + Vector2(-18.0, -10.0))
		request_minion_spawn.emit(Archetype.MITE, global_position + Vector2(18.0, 10.0))
	elif archetype == Archetype.MANA_LEECH:
		if is_instance_valid(_target) and _target.has_method("restore_mp"):
			_target.call("restore_mp", 16.0)
			GameFeel.spawn_floating_text(global_position, "+16 MP SIPHONED!", Color(0.45, 0.78, 1.0, 1.0), 14)
	elif archetype == Archetype.CINDER_BOMBER:
		GameFeel.play_explosion()
		GameFeel.spawn_shockwave(global_position, 92.0, Color(1.0, 0.56, 0.16, 0.95), 0.28, 4.5)
		for other: Node in get_tree().get_nodes_in_group("enemies"):
			if other != self and is_instance_valid(other) and other.has_method("take_kinetic_hit"):
				if other.has_method("is_boss_archetype") and bool(other.call("is_boss_archetype")):
					continue
				var o2d: Node2D = other as Node2D
				if o2d.global_position.distance_to(global_position) <= 92.0:
					var push_o: Vector2 = (o2d.global_position - global_position).normalized() * 380.0
					other.call("take_kinetic_hit", 32.0, push_o, 2, true)

	died.emit(self, global_position, score_value, from_wall_slam, is_boss_unit)
	queue_free()

func _clamp_inside_arena() -> void:
	var lx: float = 580.0 - _body_radius
	var ly: float = 300.0 - _body_radius
	global_position.x = clampf(global_position.x, -lx, lx)
	global_position.y = clampf(global_position.y, -ly, ly)

func _draw() -> void:
	if _spawn_warmup > 0.0:
		var t: float = _spawn_warmup / 0.48
		draw_arc(Vector2.ZERO, _body_radius + t * 22.0, 0.0, TAU, 16, Color(_accent_color.r, _accent_color.g, _accent_color.b, 0.78), 2.0, false)

	if archetype == Archetype.BASTION or archetype == Archetype.MIRROR_KNIGHT:
		var sh_col: Color = Color(1.0, 0.88, 0.32, 0.92) if archetype == Archetype.MIRROR_KNIGHT else Color(0.82, 0.55, 1.0, 0.88)
		draw_arc(Vector2.ZERO, _body_radius + 6.0, _facing_angle - 0.95, _facing_angle + 0.95, 12, sh_col, 3.0, false)

	if archetype == Archetype.GRAV_WEAVER:
		var g_pulse: float = 0.22 + 0.12 * sin(_anim_clock * 1.5)
		draw_arc(Vector2.ZERO, _body_radius + 16.0, 0.0, TAU, 18, Color(0.96, 0.42, 0.86, g_pulse), 2.0, false)

	if archetype == Archetype.NEMESIS_REAPER:
		draw_arc(Vector2.ZERO, _body_radius + 10.0, _orbit_blade_angle, _orbit_blade_angle + 1.35, 12, Color(1.0, 0.24, 0.58, 0.85), 3.0, false)
		draw_arc(Vector2.ZERO, _body_radius + 10.0, _orbit_blade_angle + PI, _orbit_blade_angle + PI + 1.35, 12, Color(1.0, 0.86, 0.34, 0.85), 3.0, false)

	if archetype == Archetype.ECLIPSE_ARCHITECT:
		draw_arc(Vector2.ZERO, _body_radius + 14.0, 0.0, TAU, 24, Color(0.86, 0.38, 1.0, 0.36), 2.0, false)
		for sat_i: int in range(4):
			var s_ang: float = _orbit_blade_angle * 0.85 + (TAU / 4.0) * float(sat_i)
			var s_pos: Vector2 = Vector2.from_angle(s_ang) * (_body_radius + 14.0)
			var s_col: Color = Color(1.0, 0.88, 0.32, 0.95) if (sat_i % 2 == 0) else Color(0.38, 0.96, 1.0, 0.95)
			draw_circle(s_pos, 4.5, s_col)

	if archetype == Archetype.CYBER_BOSS:
		var c_ang: float = _orbit_blade_angle * 1.1
		var d_pts: PackedVector2Array = PackedVector2Array()
		for di: int in range(5):
			var a_d: float = c_ang + (TAU / 4.0) * float(di % 4)
			d_pts.append(Vector2.from_angle(a_d) * (_body_radius + 13.0))
		draw_polyline(d_pts, Color(0.24, 0.98, 1.0, 0.55), 2.0, false)

	if archetype == Archetype.OBLIVION_SOVEREIGN:
		var outer_r: float = _body_radius + 24.0
		var tri_a: PackedVector2Array = PackedVector2Array()
		var tri_b: PackedVector2Array = PackedVector2Array()
		for ti: int in range(4):
			var ang1: float = _orbit_blade_angle * 0.7 + (TAU / 3.0) * float(ti % 3)
			var ang2: float = -_orbit_blade_angle * 0.7 + PI / 3.0 + (TAU / 3.0) * float(ti % 3)
			tri_a.append(Vector2.from_angle(ang1) * outer_r)
			tri_b.append(Vector2.from_angle(ang2) * outer_r)
		draw_polyline(tri_a, Color(1.0, 0.88, 0.32, 0.62), 2.5, false)
		draw_polyline(tri_b, Color(0.24, 0.98, 1.0, 0.62), 2.5, false)
		draw_arc(Vector2.ZERO, outer_r + 5.0, 0.0, TAU, 28, Color(1.0, 0.24, 0.78, 0.42), 2.0, false)
		for eye_i: int in range(6):
			var e_ang: float = -_orbit_blade_angle * 0.95 + (TAU / 6.0) * float(eye_i)
			var e_pos: Vector2 = Vector2.from_angle(e_ang) * (outer_r + 6.0)
			var iris_col: Color = Color(1.0, 0.22, 0.72, 0.96) if (eye_i % 2 == 0) else Color(0.26, 0.98, 1.0, 0.96)
			draw_line(Vector2.ZERO, e_pos, Color(iris_col.r, iris_col.g, iris_col.b, 0.24), 1.5)
			draw_circle(e_pos, 6.5, Color(1.0, 0.96, 0.88, 0.95))
			draw_circle(e_pos, 4.0, iris_col)
			draw_circle(e_pos, 1.8, Color(0.06, 0.02, 0.12, 1.0))

	if is_boss_archetype() and _boss_enraged:
		var aura_r: float = _body_radius + 8.0 + sin(_anim_clock) * 3.0
		draw_arc(Vector2.ZERO, aura_r, 0.0, TAU, 20, Color(_accent_color.r, _accent_color.g, _accent_color.b, 0.62), 3.0, false)

	if not is_boss_archetype() and current_hp < max_hp:
		var ratio: float = clampf(current_hp / max_hp, 0.0, 1.0)
		var bar_w: float = roundf(_body_radius * 1.9)
		var top_y: float = roundf(-_body_radius - 14.0)
		draw_rect(Rect2(-bar_w * 0.5 - 1.0, top_y - 1.0, bar_w + 2.0, 6.0), Color(0.03, 0.03, 0.07, 0.95), true)
		draw_rect(Rect2(-bar_w * 0.5, top_y, roundf(bar_w * ratio), 4.0), _accent_color.lightened(0.22), true)
