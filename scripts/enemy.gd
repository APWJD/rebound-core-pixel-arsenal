extends CharacterBody2D

signal died(enemy: Node2D, world_pos: Vector2, score_value: int, was_wall_slam: bool, is_boss: bool)
signal request_bolt_spawn(spawn_pos: Vector2, direction: Vector2, speed: float, mode_id: int)
signal request_minion_spawn(archetype_id: int, spawn_pos: Vector2)
signal boss_health_updated(current_hp: float, max_hp: float, phase_two: bool, boss_title: String)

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
	ECLIPSE_ARCHITECT = 21
}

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
var infinite_wave: int = 0

var _target: Node2D = null
var _frames: Array[ImageTexture] = []
var _anim_clock: float = 0.0
var _orbit_blade_angle: float = 0.0
var _body_radius: float = 18.0
var _move_speed: float = 135.0
var _knockback_mult: float = 1.0
var _accent_color: Color = Color(0.92, 0.22, 0.44, 1.0)

var _knockback_vel: Vector2 = Vector2.ZERO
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

func _ready() -> void:
	add_to_group("enemies")
	collision_layer = 4
	collision_mask = 7
	_orbit_sign = 1.0 if randf() > 0.5 else -1.0
	_roam_dir = Vector2.from_angle(randf() * TAU)

	if not action_timer.timeout.is_connected(_on_action_timer_timeout):
		action_timer.timeout.connect(_on_action_timer_timeout)

	_configure_archetype(1)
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
		Archetype.ECLIPSE_ARCHITECT
	]

func get_boss_title() -> String:
	match archetype:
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
		_:
			return "OVERLORD AEGIS // CONTAINMENT WARDEN"

func apply_slow(duration: float = 0.6) -> void:
	_slow_timer = maxf(_slow_timer, duration)

func setup_enemy(type_id: int, target_node: Node2D, wave_number: int, atk_mult: float = 1.0, inf_wave: int = 0) -> void:
	archetype = clampi(type_id, 0, 21)
	_target = target_node
	attack_damage_mult = maxf(0.5, atk_mult)
	infinite_wave = maxi(0, inf_wave)
	if is_node_ready():
		_configure_archetype(wave_number)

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
			max_hp = 880.0 + wave_bonus * 25.0
			_move_speed = 98.0
			_body_radius = 40.0
			_knockback_mult = 0.24
			score_value = 2000
			_accent_color = Color(1.0, 0.28, 0.48, 1.0)
			action_timer.wait_time = 1.62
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
			max_hp = 780.0 + wave_bonus * 22.0
			_move_speed = 104.0
			_body_radius = 40.0
			_knockback_mult = 0.26
			score_value = 2200
			_accent_color = Color(1.0, 0.48, 0.14, 1.0)
			action_timer.wait_time = 1.58
		Archetype.OMEGA_BOSS:
			max_hp = 1120.0 + wave_bonus * 28.0
			_move_speed = 114.0
			_body_radius = 42.0
			_knockback_mult = 0.22
			score_value = 3200
			_accent_color = Color(1.0, 0.86, 0.26, 1.0)
			action_timer.wait_time = 1.48
		Archetype.CRYO_BOSS:
			max_hp = 840.0 + wave_bonus * 23.0
			_move_speed = 108.0
			_body_radius = 40.0
			_knockback_mult = 0.25
			score_value = 2400
			_accent_color = Color(0.42, 0.98, 1.0, 1.0)
			action_timer.wait_time = 1.56
		Archetype.TESLA_BOSS:
			max_hp = 960.0 + wave_bonus * 26.0
			_move_speed = 116.0
			_body_radius = 40.0
			_knockback_mult = 0.24
			score_value = 2800
			_accent_color = Color(0.32, 1.0, 0.56, 1.0)
			action_timer.wait_time = 1.50
		Archetype.NEMESIS_REAPER:
			max_hp = 540.0 + wave_bonus * 54.0
			_move_speed = 116.0
			_body_radius = 38.0
			_knockback_mult = 0.24
			score_value = 2600
			_accent_color = Color(1.0, 0.20, 0.54, 1.0)
			action_timer.wait_time = 1.44
		Archetype.ECLIPSE_ARCHITECT:
			max_hp = 720.0 + wave_bonus * 68.0
			_move_speed = 96.0
			_body_radius = 42.0
			_knockback_mult = 0.18
			score_value = 3600
			_accent_color = Color(0.88, 0.34, 1.0, 1.0)
			action_timer.wait_time = 1.40

	if infinite_wave > 0:
		action_timer.wait_time = maxf(0.76, action_timer.wait_time / (1.0 + float(infinite_wave - 1) * 0.045))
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

func _emit_bolt(pos: Vector2, dir: Vector2, base_speed: float, mode_id: int) -> void:
	var spd_scale: float = 1.0 + minf(float(maxi(0, infinite_wave - 1)) * 0.03, 0.45)
	request_bolt_spawn.emit(pos, dir, base_speed * spd_scale, mode_id)

func _physics_process(delta: float) -> void:
	if _is_dead:
		return

	_slam_cooldown = maxf(0.0, _slam_cooldown - delta)
	_contact_cooldown = maxf(0.0, _contact_cooldown - delta)
	_slow_timer = maxf(0.0, _slow_timer - delta)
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

	if _lunge_timer > 0.0:
		_lunge_timer -= delta
		var lunge_spd: float = (660.0 if is_boss_archetype() else 520.0) * slow_mult
		ai_vel = _locked_aim_dir * lunge_spd

	velocity = ai_vel + _knockback_vel
	var col_info: KinematicCollision2D = move_and_collide(velocity * delta)
	if col_info != null:
		_handle_body_collision(col_info)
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
		Archetype.OVERLORD_BOSS, Archetype.VULCAN_BOSS, Archetype.OMEGA_BOSS, Archetype.CRYO_BOSS, Archetype.TESLA_BOSS, Archetype.NEMESIS_REAPER, Archetype.ECLIPSE_ARCHITECT:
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
	_telegraph_timer = 0.44 if archetype == Archetype.RUSHER else (0.44 if is_boss_archetype() else 0.52)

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

func _blink_teleport() -> void:
	GameFeel.play_enemy_teleport()
	GameFeel.spawn_burst(global_position, _accent_color, 14, 0.9, "star")
	for _i: int in range(16):
		var candidate: Vector2 = Vector2(randf_range(-490.0, 490.0), randf_range(-225.0, 225.0))
		if is_instance_valid(_target) and candidate.distance_to(_target.global_position) > 190.0:
			global_position = candidate
			break
	GameFeel.spawn_burst(global_position, _accent_color, 14, 0.9, "star")

func _execute_aegis_boss_pattern() -> void:
	var pattern_slot: int = _attack_cycle % 3
	if pattern_slot == 1:
		var count: int = 12 if _boss_enraged else 8
		var base_rot: float = float(_attack_cycle) * 0.35
		for i: int in range(count):
			var ang: float = base_rot + (TAU / float(count)) * float(i)
			var d: Vector2 = Vector2.from_angle(ang)
			_emit_bolt(global_position + d * (_body_radius + 12.0), d, 320.0, 0)
	elif pattern_slot == 2:
		for off: float in [-0.22, 0.0, 0.22]:
			var d2: Vector2 = _locked_aim_dir.rotated(off)
			_emit_bolt(global_position + d2 * (_body_radius + 12.0), d2, 520.0, 1)
		_emit_bolt(global_position - _locked_aim_dir * 32.0, -_locked_aim_dir, 120.0, 2)
	else:
		if _boss_enraged:
			_lunge_timer = 0.52
			GameFeel.play_boss_warning()
			GameFeel.spawn_shockwave(global_position, 120.0, _accent_color, 0.28, 4.0)
		else:
			if get_tree().get_nodes_in_group("enemies").size() < 5:
				request_minion_spawn.emit(Archetype.RUSHER, global_position + Vector2(-58.0, 24.0))
				request_minion_spawn.emit(Archetype.MITE, global_position + Vector2(58.0, 24.0))

func _execute_vulcan_boss_pattern() -> void:
	var slot: int = _attack_cycle % 3
	if slot == 1:
		var m_count: int = 8 if _boss_enraged else 6
		for i: int in range(m_count):
			var ang: float = float(_attack_cycle) * 0.30 + (TAU / float(m_count)) * float(i)
			var md: Vector2 = Vector2.from_angle(ang)
			_emit_bolt(global_position + md * (_body_radius + 14.0), md, 295.0, 3)
		GameFeel.play_explosion()
		GameFeel.spawn_shockwave(global_position, 130.0, _accent_color, 0.26, 4.5)
	elif slot == 2:
		_lunge_timer = 0.58 if _boss_enraged else 0.44
		for side_a: float in [-0.35, 0.0, 0.35]:
			var fd: Vector2 = _locked_aim_dir.rotated(side_a)
			_emit_bolt(global_position + fd * (_body_radius + 12.0), fd, 380.0, 0)
		GameFeel.play_boss_warning()
	else:
		if get_tree().get_nodes_in_group("enemies").size() < 6:
			var summon_id: int = Archetype.SAWBLADE if _boss_enraged else Archetype.CINDER_BOMBER
			request_minion_spawn.emit(summon_id, global_position + Vector2(-60.0, 20.0))
			request_minion_spawn.emit(Archetype.MITE, global_position + Vector2(60.0, 20.0))
		else:
			for s_off: float in [-0.25, 0.25]:
				var sd: Vector2 = _locked_aim_dir.rotated(s_off)
				_emit_bolt(global_position + sd * 44.0, sd, 320.0, 3)

func _execute_omega_boss_pattern() -> void:
	var slot: int = _attack_cycle % 4
	if slot == 1:
		var count: int = 14 if _boss_enraged else 10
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
		for a_off: float in [-0.30, -0.10, 0.10, 0.30]:
			var ad: Vector2 = _locked_aim_dir.rotated(a_off)
			_emit_bolt(global_position + ad * (_body_radius + 12.0), ad, 390.0, 4)
		_emit_bolt(global_position + _locked_aim_dir * 42.0, _locked_aim_dir, 360.0, 6)
	elif slot == 3:
		_lunge_timer = 0.56 if _boss_enraged else 0.42
		GameFeel.play_boss_warning()
		GameFeel.spawn_shockwave(global_position, 155.0, _accent_color, 0.30, 5.0)
	else:
		if get_tree().get_nodes_in_group("enemies").size() < 6:
			request_minion_spawn.emit(Archetype.MANA_LEECH, global_position + Vector2(-64.0, 24.0))
			request_minion_spawn.emit(Archetype.STORM_CALLER if _boss_enraged else Archetype.MITE, global_position + Vector2(64.0, 24.0))

func _execute_cryo_boss_pattern() -> void:
	var slot: int = _attack_cycle % 3
	if slot == 1:
		var count: int = 12 if _boss_enraged else 8
		var rot: float = float(_attack_cycle) * 0.32
		for i: int in range(count):
			var ang: float = rot + (TAU / float(count)) * float(i)
			var cd: Vector2 = Vector2.from_angle(ang)
			_emit_bolt(global_position + cd * (_body_radius + 12.0), cd, 365.0, 4)
		GameFeel.spawn_shockwave(global_position, 135.0, _accent_color, 0.25, 4.0)
	elif slot == 2:
		_blink_teleport()
		if is_instance_valid(_target):
			_locked_aim_dir = (_target.global_position - global_position).normalized()
		for off_c: float in [-0.32, -0.16, 0.0, 0.16, 0.32]:
			var fd: Vector2 = _locked_aim_dir.rotated(off_c)
			_emit_bolt(global_position + fd * (_body_radius + 12.0), fd, 455.0, 4 if absf(off_c) > 0.05 else 1)
	else:
		if _boss_enraged:
			_lunge_timer = 0.50
			GameFeel.play_boss_warning()
		if get_tree().get_nodes_in_group("enemies").size() < 6:
			request_minion_spawn.emit(Archetype.FROST_LICH if _boss_enraged else Archetype.MITE, global_position + Vector2(-56.0, 24.0))
			request_minion_spawn.emit(Archetype.MITE, global_position + Vector2(56.0, 24.0))

func _execute_tesla_boss_pattern() -> void:
	var slot: int = _attack_cycle % 3
	if slot == 1:
		var count: int = 12 if _boss_enraged else 8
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
		for t_off: float in [-0.24, 0.0, 0.24]:
			var sd: Vector2 = _locked_aim_dir.rotated(t_off)
			_emit_bolt(global_position + sd * (_body_radius + 12.0), sd, 480.0, 5)
		_emit_bolt(global_position + _locked_aim_dir * 40.0, _locked_aim_dir, 360.0, 6)
	else:
		_lunge_timer = 0.52 if _boss_enraged else 0.38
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
		var fan: Array[float] = [-0.46, -0.23, 0.0, 0.23, 0.46] if _boss_enraged else [-0.30, 0.0, 0.30]
		for sc_off: float in fan:
			var sc_dir: Vector2 = _locked_aim_dir.rotated(sc_off)
			_emit_bolt(global_position + sc_dir * (_body_radius + 12.0), sc_dir, 430.0, 7)
		GameFeel.play_boomerang_scythe()
		GameFeel.spawn_shockwave(global_position, 140.0, _accent_color, 0.26, 4.5)
	elif slot == 2:
		_lunge_timer = 0.62 if _boss_enraged else 0.48
		GameFeel.play_boss_warning()
		GameFeel.spawn_floating_text(global_position, "REAPER SLASH!", _accent_color.lightened(0.25), 16)
		for m_off: float in [-0.45, 0.0, 0.45]:
			var m_dir: Vector2 = (-_locked_aim_dir).rotated(m_off)
			_emit_bolt(global_position + m_dir * 34.0, m_dir, 145.0, 2)
	else:
		var count: int = 12 if _boss_enraged else 8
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
		var p_fan: Array[float] = [-0.42, -0.14, 0.14, 0.42] if _boss_enraged else [-0.30, 0.0, 0.30]
		for p_off: float in p_fan:
			var p_dir: Vector2 = _locked_aim_dir.rotated(p_off)
			_emit_bolt(global_position + p_dir * (_body_radius + 14.0), p_dir, 310.0, 8)
		GameFeel.spawn_shockwave(global_position, 150.0, Color(1.0, 0.90, 0.34, 0.95), 0.28, 4.5)
	elif slot == 2:
		_emit_bolt(global_position + _locked_aim_dir * (_body_radius + 16.0), _locked_aim_dir, 165.0, 9)
		if _boss_enraged:
			_emit_bolt(global_position - _locked_aim_dir * (_body_radius + 16.0), _locked_aim_dir.rotated(0.55), 155.0, 9)
		for sn_off: float in [-0.36, -0.14, 0.14, 0.36]:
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
		for st_i: int in range(6):
			var st_ang: float = float(_attack_cycle) * 0.25 + (TAU / 6.0) * float(st_i)
			var st_d: Vector2 = Vector2.from_angle(st_ang)
			_emit_bolt(global_position + st_d * (_body_radius + 12.0), st_d, 420.0, 5)
	else:
		_blink_teleport()
		if is_instance_valid(_target):
			_locked_aim_dir = (_target.global_position - global_position).normalized()
		var sp_count: int = 10 if _boss_enraged else 8
		for i: int in range(sp_count):
			var ang: float = float(_attack_cycle) * 0.4 + (TAU / float(sp_count)) * float(i)
			var ed: Vector2 = Vector2.from_angle(ang)
			var emode: int = 7 if (i % 2 == 0) else 4
			_emit_bolt(global_position + ed * (_body_radius + 14.0), ed, 405.0, emode)
		GameFeel.play_boomerang_scythe()
		if get_tree().get_nodes_in_group("enemies").size() < 7:
			var escort_id: int = Archetype.MIRROR_KNIGHT if _boss_enraged else Archetype.GRAV_WEAVER
			request_minion_spawn.emit(escort_id, global_position + Vector2(-64.0, 24.0))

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
		if collider != null and collider.has_method("trigger_bump"):
			collider.call("trigger_bump", hit_pos)
		if collider != null and collider.is_in_group("enemies") and collider.has_method("take_kinetic_hit"):
			collider.call("take_kinetic_hit", 26.0, (-normal) * (knock_speed * 0.8), 2, false)
			_knockback_vel = _knockback_vel.bounce(normal) * 0.65
			return
		_knockback_vel = _knockback_vel.bounce(normal) * 0.72
		GameFeel.play_wall_slam()
		GameFeel.spawn_decal(hit_pos, false, _accent_color)
		GameFeel.add_shake(0.22, 0.012)
		GameFeel.spawn_burst(hit_pos, Color(1.0, 0.78, 0.25, 1.0), 14, 1.0, "chunk")
		GameFeel.spawn_floating_text(global_position, "WALL SLAM!", Color(1.0, 0.82, 0.25, 1.0), 16)
		_apply_damage(34.0, true)
	elif _lunge_timer > 0.0:
		if is_boss_archetype():
			_locked_aim_dir = _locked_aim_dir.bounce(normal)
			GameFeel.play_wall_slam()
			GameFeel.add_shake(0.26, 0.015)
		else:
			_lunge_timer = 0.0
			_knockback_vel = normal * 240.0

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
			action_timer.wait_time = maxf(0.88, action_timer.wait_time * 0.72)
			GameFeel.play_boss_warning()
			GameFeel.add_shake(0.42, 0.03, Color(1.0, 0.25, 0.4, 0.3))
			GameFeel.spawn_shockwave(global_position, 195.0, _accent_color, 0.38, 5.0)
			GameFeel.spawn_floating_text(global_position, "PHASE II: ENRAGED!", _accent_color.lightened(0.25), 19)
		boss_health_updated.emit(current_hp, max_hp, _boss_enraged, get_boss_title())

	var tw: Tween = create_tween()
	body_sprite.scale = Vector2(1.26, 0.76)
	tw.tween_property(body_sprite, "scale", Vector2.ONE, 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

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

	if is_boss_archetype() and _boss_enraged:
		var aura_r: float = _body_radius + 8.0 + sin(_anim_clock) * 3.0
		draw_arc(Vector2.ZERO, aura_r, 0.0, TAU, 20, Color(_accent_color.r, _accent_color.g, _accent_color.b, 0.62), 3.0, false)

	if not is_boss_archetype() and current_hp < max_hp:
		var ratio: float = clampf(current_hp / max_hp, 0.0, 1.0)
		var bar_w: float = roundf(_body_radius * 1.9)
		var top_y: float = roundf(-_body_radius - 14.0)
		draw_rect(Rect2(-bar_w * 0.5 - 1.0, top_y - 1.0, bar_w + 2.0, 6.0), Color(0.03, 0.03, 0.07, 0.95), true)
		draw_rect(Rect2(-bar_w * 0.5, top_y, roundf(bar_w * ratio), 4.0), _accent_color.lightened(0.22), true)
