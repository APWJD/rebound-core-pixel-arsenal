extends CharacterBody2D

signal bounce_tier_changed(tier: int, speed: float)
signal enemy_struck(world_pos: Vector2, damage_dealt: float, tier: int, killed: bool)

const ORB_RADIUS: float = 12.0
const MAX_TRAIL_POINTS: int = 12
const PELLET_HURT: float = 5.0
const TIER_SPEEDS: Array[float] = [470.0, 620.0, 790.0, 970.0, 1170.0, 1360.0, 1540.0, 1680.0]
const TIER_DAMAGES: Array[float] = [5.0, 5.0, 5.0, 5.0, 5.0, 5.0, 5.0, 5.0]
const TIER_COLORS: Array[Color] = [
	Color(0.18, 0.90, 1.0, 1.0),
	Color(0.24, 1.0, 0.62, 1.0),
	Color(1.0, 0.86, 0.24, 1.0),
	Color(1.0, 0.50, 0.16, 1.0),
	Color(1.0, 0.26, 0.74, 1.0),
	Color(0.72, 0.36, 1.0, 1.0),
	Color(0.96, 0.92, 1.0, 1.0),
	Color(1.0, 0.84, 0.32, 1.0)
]

@onready var collision_shape: CollisionShape2D = $CollisionShape2D
@onready var trail_line: Line2D = $TrailLine
@onready var shadow_sprite: Sprite2D = $ShadowSprite
@onready var orb_sprite: Sprite2D = $OrbSprite
@onready var spark_particles: CPUParticles2D = $SparkParticles

var bounce_tier: int = 1
var max_tier_cap: int = 5
var magnetic_homing: float = 0.0
var pinball_wizard: bool = false
var is_sub_orb: bool = false
var temp_lifetime: float = -1.0
var player_pellet_damage: float = 5.0

var _frames: Array[ImageTexture] = []
var _anim_clock: float = 0.0
var _tier_decay_timer: float = 4.2
var _wall_chain_cooldown: float = 0.0
var _repulse_lockout: float = 0.0
var _player_hit_grace: float = 0.85
var _player_hit_cooldown: float = 0.0
var _hijacked_timer: float = 0.0
var _enemy_hit_cds: Dictionary = {}
var _orbital_angle: float = 0.0
var _is_being_recalled: bool = false
var _recall_safe_grace: float = 0.0
var _squash_tween: Tween = null
var _last_trail_pos: Vector2 = Vector2(99999.0, 99999.0)

static var _shared_orb_shape: CircleShape2D = null
static var _shared_trail_curve: Curve = null
static var _shared_add_mat: CanvasItemMaterial = null

func _ready() -> void:
	add_to_group("kinetic_orb")
	collision_layer = 8
	collision_mask = 7

	if _shared_orb_shape == null:
		_shared_orb_shape = CircleShape2D.new()
		_shared_orb_shape.radius = ORB_RADIUS
	if collision_shape.shape == null:
		collision_shape.shape = _shared_orb_shape

	shadow_sprite.texture = PixelArt.get_shadow_tex(14)
	shadow_sprite.position = Vector2(0.0, 13.0)
	_setup_visuals()
	_apply_tier_visuals()
	if velocity.length_squared() < 1.0:
		velocity = Vector2(0.75, -0.66).normalized() * TIER_SPEEDS[0]

func _setup_visuals() -> void:
	trail_line.top_level = true
	trail_line.global_position = Vector2.ZERO
	trail_line.width = 12.0
	if _shared_trail_curve == null:
		_shared_trail_curve = Curve.new()
		_shared_trail_curve.add_point(Vector2(0.0, 0.0))
		_shared_trail_curve.add_point(Vector2(1.0, 1.0))
	if _shared_add_mat == null:
		_shared_add_mat = CanvasItemMaterial.new()
		_shared_add_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	trail_line.width_curve = _shared_trail_curve
	trail_line.material = _shared_add_mat

	spark_particles.material = _shared_add_mat
	spark_particles.texture = PixelArt.get_particle_tex("chunk")
	spark_particles.amount = 6 if is_sub_orb else 10
	spark_particles.lifetime = 0.25
	spark_particles.emitting = true
	spark_particles.emission_shape = CPUParticles2D.EMISSION_SHAPE_SPHERE
	spark_particles.emission_sphere_radius = ORB_RADIUS * 0.65
	spark_particles.spread = 180.0
	spark_particles.gravity = Vector2.ZERO
	spark_particles.initial_velocity_min = 30.0
	spark_particles.initial_velocity_max = 85.0
	spark_particles.damping_min = 90.0
	spark_particles.damping_max = 150.0
	spark_particles.scale_amount_min = 0.55
	spark_particles.scale_amount_max = 1.0

func configure_sub_orb(spawn_pos: Vector2, launch_dir: Vector2, duration_sec: float = -1.0) -> void:
	is_sub_orb = true
	temp_lifetime = duration_sec
	scale = Vector2(0.84, 0.84)
	if spark_particles != null:
		spark_particles.amount = 6
	reset_orb(spawn_pos, launch_dir)
	if duration_sec > 0.0:
		_set_tier(mini(4, max_tier_cap))

func reset_orb(spawn_pos: Vector2, launch_dir: Vector2) -> void:
	global_position = spawn_pos
	_last_trail_pos = spawn_pos.round()
	if trail_line != null:
		trail_line.clear_points()
	_set_tier(1)
	_tier_decay_timer = 4.2
	_player_hit_grace = 0.85
	_player_hit_cooldown = 0.0
	_hijacked_timer = 0.0
	_enemy_hit_cds.clear()
	var dir: Vector2 = launch_dir.normalized() if launch_dir.length_squared() > 0.001 else Vector2.UP
	velocity = dir * TIER_SPEEDS[0]

func get_tier_color() -> Color:
	return TIER_COLORS[clampi(bounce_tier - 1, 0, TIER_COLORS.size() - 1)]

func force_max_overcharge() -> void:
	_hijacked_timer = 0.0
	_set_tier(max_tier_cap)
	_tier_decay_timer = 6.0
	_player_hit_grace = maxf(_player_hit_grace, 0.40)
	if velocity.length_squared() > 1.0:
		velocity = velocity.normalized() * TIER_SPEEDS[bounce_tier - 1]
	GameFeel.spawn_burst(global_position, get_tier_color(), 20, 1.2, "star")

func boss_hijack_toward(target_pos: Vector2) -> void:
	_is_being_recalled = false
	_hijacked_timer = 4.2
	_set_tier(bounce_tier + 2)
	_tier_decay_timer = 5.5
	_player_hit_grace = 0.16
	var aim: Vector2 = (target_pos - global_position).normalized()
	if aim.length_squared() < 0.001:
		aim = Vector2.DOWN
	velocity = aim * (TIER_SPEEDS[bounce_tier - 1] * 1.14)
	_trigger_squash()
	GameFeel.spawn_shockwave(global_position, 68.0, Color(1.0, 0.24, 0.72, 0.95), 0.26, 4.5)
	GameFeel.spawn_burst(global_position, Color(1.0, 0.30, 0.78, 1.0), 20, 1.25, "star")
	if not is_sub_orb:
		GameFeel.spawn_floating_text(global_position, "PELLET HIJACK!", Color(1.0, 0.38, 0.82, 1.0), 16)
		bounce_tier_changed.emit(bounce_tier, velocity.length())

func _set_tier(new_tier: int) -> void:
	var clamped: int = clampi(new_tier, 1, max_tier_cap)
	var changed: bool = clamped != bounce_tier
	bounce_tier = clamped
	_apply_tier_visuals()
	if changed and not is_sub_orb:
		bounce_tier_changed.emit(bounce_tier, TIER_SPEEDS[bounce_tier - 1])

func _apply_tier_visuals() -> void:
	_frames = PixelArt.get_orb_frames(bounce_tier)
	if orb_sprite != null and _frames.size() > 0:
		orb_sprite.texture = _frames[0]
	var col: Color = get_tier_color()
	if trail_line != null:
		trail_line.default_color = Color(col.r, col.g, col.b, 0.68)
		trail_line.width = (10.0 + float(bounce_tier) * 2.2) * (0.8 if is_sub_orb else 1.0)
	if spark_particles != null:
		spark_particles.color = col

func repulse_smash(aim_dir: Vector2, bonus_tiers: int = 1) -> void:
	if _repulse_lockout > 0.0:
		return
	_repulse_lockout = 0.11
	_hijacked_timer = 0.0
	_player_hit_grace = maxf(_player_hit_grace, 0.34)
	_is_being_recalled = false
	_set_tier(bounce_tier + bonus_tiers)
	_tier_decay_timer = 5.0

	var dir: Vector2 = aim_dir.normalized() if aim_dir.length_squared() > 0.001 else Vector2.UP
	var target_speed: float = TIER_SPEEDS[bounce_tier - 1] * 1.08
	velocity = dir * target_speed

	_trigger_squash()
	var col: Color = get_tier_color()
	GameFeel.spawn_burst(global_position, col, 14 + bounce_tier * 3, 1.15, "star")
	GameFeel.spawn_shockwave(global_position, 48.0 + float(bounce_tier) * 9.0, col, 0.22, 4.0)
	if not is_sub_orb:
		if bounce_tier >= 8:
			GameFeel.spawn_floating_text(global_position, "8x COSMIC!!", col, 19)
		elif bounce_tier >= 6:
			GameFeel.spawn_floating_text(global_position, "%dx HYPERNOVA!" % bounce_tier, col, 18)
		elif bounce_tier == 5:
			GameFeel.spawn_floating_text(global_position, "5x SUPERNOVA!", col, 18)
		else:
			GameFeel.spawn_floating_text(global_position, "%dx SMASH!" % bounce_tier, col, 15)
		bounce_tier_changed.emit(bounce_tier, velocity.length())

func pull_toward(anchor_pos: Vector2, delta: float) -> void:
	_is_being_recalled = true
	_recall_safe_grace = 0.24
	_hijacked_timer = 0.0
	var to_anchor: Vector2 = anchor_pos - global_position
	var dist: float = to_anchor.length()
	if dist < 20.0:
		velocity = velocity.lerp(to_anchor * 8.0, clampf(delta * 16.0, 0.0, 1.0))
		return
	var desired_speed: float = maxf(TIER_SPEEDS[bounce_tier - 1], 790.0)
	var desired_vel: Vector2 = to_anchor.normalized() * desired_speed
	velocity = velocity.lerp(desired_vel, clampf(delta * 12.0, 0.0, 1.0))

func _physics_process(delta: float) -> void:
	if temp_lifetime > 0.0:
		temp_lifetime -= delta
		if temp_lifetime <= 0.0:
			GameFeel.spawn_burst(global_position, get_tier_color(), 14, 0.9, "star")
			if trail_line != null:
				trail_line.clear_points()
			queue_free()
			return

	_wall_chain_cooldown = maxf(0.0, _wall_chain_cooldown - delta)
	_repulse_lockout = maxf(0.0, _repulse_lockout - delta)
	_player_hit_grace = maxf(0.0, _player_hit_grace - delta)
	_player_hit_cooldown = maxf(0.0, _player_hit_cooldown - delta)
	_recall_safe_grace = maxf(0.0, _recall_safe_grace - delta)
	_hijacked_timer = maxf(0.0, _hijacked_timer - delta)
	for eid: Variant in _enemy_hit_cds.keys():
		var next_cd: float = float(_enemy_hit_cds[eid]) - delta
		if next_cd <= 0.0:
			_enemy_hit_cds.erase(eid)
		else:
			_enemy_hit_cds[eid] = next_cd

	var recalled_this_frame: bool = _is_being_recalled
	if not recalled_this_frame:
		_tier_decay_timer -= delta
		if _tier_decay_timer <= 0.0 and bounce_tier > 1:
			_set_tier(bounce_tier - 1)
			_tier_decay_timer = 3.0
		if magnetic_homing > 0.01:
			_apply_magnetic_curve(delta)
		var target_spd: float = TIER_SPEEDS[bounce_tier - 1]
		var cur_spd: float = velocity.length()
		if cur_spd < 40.0:
			velocity = Vector2.from_angle(_orbital_angle) * target_spd
		else:
			var blended_spd: float = move_toward(cur_spd, target_spd, 360.0 * delta)
			velocity = velocity.normalized() * blended_spd
	_is_being_recalled = false

	var remaining: Vector2 = velocity * delta
	var sub_steps: int = 3 if bounce_tier >= 5 else 2
	while remaining.length_squared() > 0.0001 and sub_steps > 0:
		sub_steps -= 1
		var collision: KinematicCollision2D = move_and_collide(remaining)
		if collision == null:
			break
		var normal: Vector2 = collision.get_normal()
		var hit_pos: Vector2 = collision.get_position()
		var collider: Object = collision.get_collider()

		velocity = velocity.bounce(normal)
		remaining = collision.get_remainder().bounce(normal)
		_handle_collision(collider, hit_pos, normal)

	_enforce_arena_bounds()

func _apply_magnetic_curve(delta: float) -> void:
	var best_enemy: Node2D = null
	var best_dist: float = 290.0
	var cur_dir: Vector2 = velocity.normalized()
	for node: Node in get_tree().get_nodes_in_group("enemies"):
		if not is_instance_valid(node):
			continue
		var en: Node2D = node as Node2D
		if en == null:
			continue
		var diff: Vector2 = en.global_position - global_position
		var d: float = diff.length()
		if d < best_dist and cur_dir.dot(diff / maxf(d, 0.001)) > 0.15:
			best_dist = d
			best_enemy = en
	if best_enemy != null:
		var desired_dir: Vector2 = (best_enemy.global_position - global_position).normalized()
		var spd: float = velocity.length()
		velocity = cur_dir.lerp(desired_dir, clampf(magnetic_homing * delta, 0.0, 0.35)).normalized() * spd

func _handle_collision(collider: Object, hit_pos: Vector2, normal: Vector2) -> void:
	_trigger_squash()

	if collider != null and collider.is_in_group("player"):
		var p2d: Node2D = collider as Node2D
		var away_from_player: Vector2 = normal.normalized()
		if p2d != null and (global_position - p2d.global_position).length_squared() > 1.0:
			away_from_player = (global_position - p2d.global_position).normalized()
		var player_recalling: bool = _recall_safe_grace > 0.0
		if collider.has_method("is_recalling_orb_safe") and bool(collider.call("is_recalling_orb_safe")):
			player_recalling = true
		if player_recalling:
			_hijacked_timer = 0.0
			global_position += away_from_player * 4.0
			velocity = away_from_player * (TIER_SPEEDS[bounce_tier - 1] * 0.55)
			return
		var knock_to_player: Vector2 = -away_from_player
		global_position += away_from_player * 5.0
		velocity = away_from_player * TIER_SPEEDS[bounce_tier - 1]
		if _player_hit_grace <= 0.0 and _player_hit_cooldown <= 0.0:
			_player_hit_cooldown = 0.48
			var p_dmg: float = player_pellet_damage
			_hijacked_timer = 0.0
			if collider.has_method("take_orb_pellet_hit"):
				collider.call("take_orb_pellet_hit", p_dmg, knock_to_player, bounce_tier)
			GameFeel.play_orb_pellet_player()
			GameFeel.spawn_burst(hit_pos, Color(1.0, 0.56, 0.18, 1.0), 14, 1.05, "star")
			GameFeel.spawn_shockwave(hit_pos, 46.0, Color(1.0, 0.52, 0.22, 0.92), 0.22, 4.0)
		return

	if collider != null and collider.has_method("trigger_bump"):
		collider.call("trigger_bump", hit_pos)
		var tier_gain: int = 3 if pinball_wizard else 2
		_set_tier(bounce_tier + tier_gain)
		_tier_decay_timer = 5.0
		velocity = velocity.normalized() * (TIER_SPEEDS[bounce_tier - 1] * 1.12)
		GameFeel.play_bounce(bounce_tier, true)
		GameFeel.spawn_burst(hit_pos, get_tier_color(), 18, 1.2, "star")
		if not is_sub_orb:
			GameFeel.spawn_floating_text(hit_pos, "%dx BUMPER!" % bounce_tier, Color(1.0, 0.90, 0.30, 1.0), 16)
			bounce_tier_changed.emit(bounce_tier, velocity.length())
		return

	if collider != null and collider.is_in_group("enemies"):
		_strike_enemy_with_pellet(collider as Node2D, hit_pos, normal)
		return

	if _wall_chain_cooldown <= 0.0:
		_wall_chain_cooldown = 0.06
		_set_tier(bounce_tier + 1)
		_tier_decay_timer = 3.9
		velocity = velocity.normalized() * TIER_SPEEDS[bounce_tier - 1]
		if not is_sub_orb:
			bounce_tier_changed.emit(bounce_tier, velocity.length())
	GameFeel.play_bounce(bounce_tier, false)
	GameFeel.spawn_burst(hit_pos, get_tier_color(), 6 + bounce_tier, 0.85, "chunk")
	if not is_sub_orb or bounce_tier >= 4:
		GameFeel.spawn_shockwave(hit_pos, 24.0 + float(bounce_tier) * 5.0, get_tier_color(), 0.16, 3.0)

func notify_enemy_body_contact(enemy_node: Node2D) -> void:
	if enemy_node == null or not is_instance_valid(enemy_node):
		return
	var away: Vector2 = global_position - enemy_node.global_position
	var n_dir: Vector2 = away.normalized() if away.length_squared() > 0.01 else Vector2.UP
	var contact_pt: Vector2 = global_position - n_dir * ORB_RADIUS
	velocity = n_dir * TIER_SPEEDS[bounce_tier - 1]
	_strike_enemy_with_pellet(enemy_node, contact_pt, n_dir)

func _strike_enemy_with_pellet(enemy_node: Node2D, hit_pos: Vector2, normal: Vector2) -> void:
	if enemy_node == null or not is_instance_valid(enemy_node):
		return
	var away_from_enemy: Vector2 = normal.normalized()
	if (global_position - enemy_node.global_position).length_squared() > 1.0:
		away_from_enemy = (global_position - enemy_node.global_position).normalized()
	global_position += away_from_enemy * 5.0

	var eid: int = enemy_node.get_instance_id()
	if float(_enemy_hit_cds.get(eid, 0.0)) > 0.0:
		return
	_enemy_hit_cds[eid] = 0.14

	var knock_to_enemy: Vector2 = -away_from_enemy
	var pellet_hurt: float = player_pellet_damage
	var dealt_dmg: float = pellet_hurt
	var killed: bool = false
	if enemy_node.has_method("take_orb_pellet_hit"):
		var res: Dictionary = enemy_node.call("take_orb_pellet_hit", pellet_hurt, 0.0, knock_to_enemy, bounce_tier)
		dealt_dmg = float(res.get("damage", dealt_dmg))
		killed = bool(res.get("killed", false))
	elif enemy_node.has_method("take_kinetic_hit"):
		var knockback: Vector2 = knock_to_enemy * (540.0 + float(bounce_tier) * 55.0)
		killed = bool(enemy_node.call("take_kinetic_hit", dealt_dmg, knockback, bounce_tier, true))

	_set_tier(bounce_tier + 1)
	_tier_decay_timer = 4.8
	velocity = away_from_enemy * TIER_SPEEDS[bounce_tier - 1]

	var col: Color = get_tier_color()
	GameFeel.play_orb_pellet_player()
	GameFeel.play_enemy_hit(bounce_tier, killed)
	if not is_sub_orb and (killed or bounce_tier >= 5):
		GameFeel.hit_stop(0.022, 0.20)
	if not is_sub_orb:
		GameFeel.add_shake(0.08 + float(bounce_tier) * 0.015, 0.006, Color(1.0, 0.54, 0.18, 0.12))
	GameFeel.spawn_burst(hit_pos, col, 10 + bounce_tier, 1.05, "star")
	if not is_sub_orb or killed:
		GameFeel.spawn_shockwave(hit_pos, 46.0, Color(1.0, 0.52, 0.22, 0.92), 0.20, 4.0)
	enemy_struck.emit(hit_pos, dealt_dmg, bounce_tier, killed)
	if not is_sub_orb:
		bounce_tier_changed.emit(bounce_tier, velocity.length())

func _trigger_squash() -> void:
	if _squash_tween != null and _squash_tween.is_valid():
		_squash_tween.kill()
	orb_sprite.scale = Vector2(1.38, 0.68)
	_squash_tween = create_tween()
	_squash_tween.tween_property(orb_sprite, "scale", Vector2.ONE, 0.16).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)

func _enforce_arena_bounds() -> void:
	var limit_x: float = 580.0 - ORB_RADIUS
	var limit_y: float = 300.0 - ORB_RADIUS
	if absf(global_position.x) > limit_x:
		global_position.x = clampf(global_position.x, -limit_x, limit_x)
		if (global_position.x > 0.0 and velocity.x > 0.0) or (global_position.x < 0.0 and velocity.x < 0.0):
			velocity.x = -velocity.x
	if absf(global_position.y) > limit_y:
		global_position.y = clampf(global_position.y, -limit_y, limit_y)
		if (global_position.y > 0.0 and velocity.y > 0.0) or (global_position.y < 0.0 and velocity.y < 0.0):
			velocity.y = -velocity.y

func _process(delta: float) -> void:
	_orbital_angle = fmod(_orbital_angle + delta * (3.5 + float(bounce_tier) * 1.8), TAU)
	_anim_clock += delta * (7.0 + float(bounce_tier) * 2.0)
	if _frames.size() >= 2:
		orb_sprite.texture = _frames[int(_anim_clock) % _frames.size()]

	var cur_pos: Vector2 = global_position.round()
	if cur_pos.distance_squared_to(_last_trail_pos) >= 25.0 or trail_line.get_point_count() == 0:
		_last_trail_pos = cur_pos
		trail_line.add_point(cur_pos)
		var max_pts: int = 8 if is_sub_orb else MAX_TRAIL_POINTS
		while trail_line.get_point_count() > max_pts:
			trail_line.remove_point(0)
	queue_redraw()

func _draw() -> void:
	var col: Color = get_tier_color()
	if _hijacked_timer > 0.0:
		draw_arc(Vector2.ZERO, ORB_RADIUS + 7.0 + sin(_anim_clock * 2.5) * 2.0, 0.0, TAU, 16, Color(1.0, 0.18, 0.52, 0.90), 3.0, false)
	draw_arc(Vector2.ZERO, ORB_RADIUS + 4.0, _orbital_angle, _orbital_angle + PI * 1.15, 12, Color(col.r, col.g, col.b, 0.65), 2.0, false)
	if bounce_tier >= 4:
		draw_arc(Vector2.ZERO, ORB_RADIUS + 8.0, -_orbital_angle * 1.4, -_orbital_angle * 1.4 + PI, 12, Color(1.0, 1.0, 1.0, 0.55), 2.0, false)
	if bounce_tier >= 8:
		draw_arc(Vector2.ZERO, ORB_RADIUS + 12.0, _orbital_angle * 2.0, _orbital_angle * 2.0 + PI * 1.35, 14, Color(1.0, 0.86, 0.34, 0.72), 2.0, false)
