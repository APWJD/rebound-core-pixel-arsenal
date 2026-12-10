extends CharacterBody2D

signal deflected_enemy_hit(world_pos: Vector2, damage: float, killed: bool)

enum BoltMode {
	STANDARD = 0,
	SNIPER = 1,
	MINE = 2,
	MAGMA_ORB = 3,
	FROST_SHARD = 4,
	STORM_SPARK = 5,
	MANA_SIPHON = 6,
	BOOMERANG_SCYTHE = 7,
	PRISM_SPLITTER = 8,
	GRAV_SINGULARITY = 9
}

const BOLT_RADIUS: float = 8.0
const HOSTILE_COLOR: Color = Color(1.0, 0.22, 0.38, 1.0)
const SNIPER_COLOR: Color = Color(1.0, 0.65, 0.18, 1.0)
const MAGMA_COLOR: Color = Color(1.0, 0.48, 0.12, 1.0)
const FROST_COLOR: Color = Color(0.42, 0.92, 1.0, 1.0)
const STORM_COLOR: Color = Color(0.32, 1.0, 0.56, 1.0)
const SIPHON_COLOR: Color = Color(0.56, 0.36, 1.0, 1.0)
const SCYTHE_COLOR: Color = Color(1.0, 0.22, 0.56, 1.0)
const PRISM_COLOR: Color = Color(1.0, 0.92, 0.34, 1.0)
const SINGULARITY_COLOR: Color = Color(0.76, 0.32, 1.0, 1.0)
const DEFLECTED_COLOR: Color = Color(0.28, 1.0, 0.88, 1.0)

@onready var collision_shape: CollisionShape2D = $CollisionShape2D
@onready var trail_line: Line2D = $TrailLine
@onready var bolt_sprite: Sprite2D = $BoltSprite
@onready var lifetime_timer: Timer = $LifetimeTimer

var bolt_mode: int = BoltMode.STANDARD
var is_deflected: bool = false
var is_boss_bolt: bool = false
var aftershock_blast: bool = false
var magnetic_homing: float = 0.0
var damage_mult: float = 1.0

var _boss_parried: bool = false
var _bounces_remaining: int = 1
var _deflect_tier: int = 2
var _speed: float = 340.0
var _mine_clock: float = 0.0
var _boomerang_age: float = 0.0
var _boomerang_origin_dir: Vector2 = Vector2.RIGHT
var _split_timer: float = 0.62
var _singularity_clock: float = 0.0
var _last_trail_pos: Vector2 = Vector2(99999.0, 99999.0)

static var _shared_circle_shape: CircleShape2D = null
static var _shared_trail_curve: Curve = null
static var _shared_add_mat: CanvasItemMaterial = null
static var _cached_bolt_scene: PackedScene = null
static var _active_bolt_count: int = 0

func _enter_tree() -> void:
	_active_bolt_count += 1

func _exit_tree() -> void:
	_active_bolt_count = maxi(0, _active_bolt_count - 1)

func _ready() -> void:
	add_to_group("enemy_bolts")
	if not is_deflected:
		add_to_group("hostile_bolts")
	collision_layer = 16
	collision_mask = 3

	if _shared_circle_shape == null:
		_shared_circle_shape = CircleShape2D.new()
		_shared_circle_shape.radius = BOLT_RADIUS
	if collision_shape.shape == null:
		collision_shape.shape = _shared_circle_shape

	if _shared_trail_curve == null:
		_shared_trail_curve = Curve.new()
		_shared_trail_curve.add_point(Vector2(0.0, 0.0))
		_shared_trail_curve.add_point(Vector2(1.0, 1.0))
	if _shared_add_mat == null:
		_shared_add_mat = CanvasItemMaterial.new()
		_shared_add_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD

	trail_line.top_level = true
	trail_line.global_position = Vector2.ZERO
	trail_line.width = 8.0
	trail_line.width_curve = _shared_trail_curve
	trail_line.material = _shared_add_mat

	if not lifetime_timer.timeout.is_connected(_on_lifetime_timeout):
		lifetime_timer.timeout.connect(_on_lifetime_timeout)
	lifetime_timer.one_shot = true
	lifetime_timer.wait_time = 6.0
	lifetime_timer.start()

	_update_visual_state()

func setup_bolt(spawn_pos: Vector2, dir: Vector2, initial_speed: float = 340.0, mode_id: int = 0, dmg_scale: float = 1.0, extra_bounces: int = 0, from_boss: bool = false) -> void:
	global_position = spawn_pos
	bolt_mode = clampi(mode_id, 0, 9)
	is_boss_bolt = from_boss
	_boss_parried = false
	damage_mult = maxf(0.5, dmg_scale)
	_speed = initial_speed
	_boomerang_age = 0.0
	_split_timer = 0.62
	_singularity_clock = 0.0
	if is_boss_bolt:
		_bounces_remaining = 1
		collision_mask = 3
	else:
		if bolt_mode == BoltMode.STORM_SPARK or bolt_mode == BoltMode.BOOMERANG_SCYTHE:
			_bounces_remaining = 3
		elif bolt_mode == BoltMode.SNIPER or bolt_mode == BoltMode.FROST_SHARD:
			_bounces_remaining = 2
		else:
			_bounces_remaining = 1
		_bounces_remaining += maxi(0, extra_bounces)
	var clean_dir: Vector2 = dir.normalized() if dir.length_squared() > 0.001 else Vector2.RIGHT
	_boomerang_origin_dir = clean_dir
	velocity = clean_dir * _speed
	if bolt_mode == BoltMode.MINE:
		lifetime_timer.start(5.5)
	elif bolt_mode == BoltMode.GRAV_SINGULARITY:
		lifetime_timer.start(4.2)
	else:
		bolt_sprite.rotation = clean_dir.angle()
	if is_node_ready():
		_update_visual_state()

func deflect(aim_dir: Vector2, start_tier: int = 2, enable_aftershock: bool = false, homing_strength: float = 0.0, extra_bounces: int = 0) -> bool:
	if is_boss_bolt:
		if _boss_parried:
			return false
		_boss_parried = true
		if is_in_group("hostile_bolts"):
			remove_from_group("hostile_bolts")
		collision_mask = 1
		_bounces_remaining = 1
		var boss_redir: Vector2 = aim_dir.normalized() if aim_dir.length_squared() > 0.001 else (-velocity).normalized()
		if boss_redir.length_squared() < 0.001:
			boss_redir = Vector2.UP
		velocity = boss_redir * maxf(_speed, 540.0)
		if bolt_mode != BoltMode.MINE and bolt_mode != BoltMode.BOOMERANG_SCYTHE:
			bolt_sprite.rotation = boss_redir.angle()
		lifetime_timer.start(2.2)
		return true

	aftershock_blast = aftershock_blast or enable_aftershock
	magnetic_homing = maxf(magnetic_homing, homing_strength)

	if is_deflected:
		var redirect: Vector2 = aim_dir.normalized() if aim_dir.length_squared() > 0.001 else velocity.normalized()
		_speed = minf(_speed * 1.12, 1280.0)
		velocity = redirect * _speed
		if bolt_mode != BoltMode.MINE and bolt_mode != BoltMode.BOOMERANG_SCYTHE:
			bolt_sprite.rotation = redirect.angle()
		_bounces_remaining = maxi(_bounces_remaining, 3 + extra_bounces)
		return false

	is_deflected = true
	if is_in_group("hostile_bolts"):
		remove_from_group("hostile_bolts")
	collision_mask = 5
	_deflect_tier = clampi(start_tier, 2, 8)
	_bounces_remaining = (6 if aftershock_blast else 4) + extra_bounces
	_speed = 920.0 if (bolt_mode != BoltMode.SNIPER and bolt_mode != BoltMode.BOOMERANG_SCYTHE) else 1080.0
	var dir: Vector2 = aim_dir.normalized() if aim_dir.length_squared() > 0.001 else (-velocity).normalized()
	if dir.length_squared() < 0.001:
		dir = Vector2.UP
	velocity = dir * _speed
	if bolt_mode != BoltMode.MINE and bolt_mode != BoltMode.BOOMERANG_SCYTHE:
		bolt_sprite.rotation = dir.angle()
	lifetime_timer.start(5.0)
	_update_visual_state()
	queue_redraw()
	return true

func _get_mode_color() -> Color:
	if is_deflected:
		return DEFLECTED_COLOR
	match bolt_mode:
		BoltMode.SNIPER:
			return SNIPER_COLOR
		BoltMode.MAGMA_ORB:
			return MAGMA_COLOR
		BoltMode.FROST_SHARD:
			return FROST_COLOR
		BoltMode.STORM_SPARK:
			return STORM_COLOR
		BoltMode.MANA_SIPHON:
			return SIPHON_COLOR
		BoltMode.BOOMERANG_SCYTHE:
			return SCYTHE_COLOR
		BoltMode.PRISM_SPLITTER:
			return PRISM_COLOR
		BoltMode.GRAV_SINGULARITY:
			return SINGULARITY_COLOR
	return HOSTILE_COLOR

func _update_visual_state() -> void:
	if bolt_sprite != null:
		bolt_sprite.texture = PixelArt.get_bolt_tex(bolt_mode, is_deflected)
	var col: Color = _get_mode_color()
	if trail_line != null:
		trail_line.default_color = Color(col.r, col.g, col.b, 0.74)
		trail_line.width = 11.0 if is_deflected else (10.0 if bolt_mode == BoltMode.GRAV_SINGULARITY else 7.5)

func _physics_process(delta: float) -> void:
	var hostile_active: bool = (not is_deflected) and (not _boss_parried)
	if bolt_mode == BoltMode.MINE and hostile_active:
		_mine_clock += delta
		velocity = velocity.move_toward(Vector2.ZERO, 240.0 * delta)
		bolt_sprite.rotation += delta * 2.2
		_check_mine_proximity()
		queue_redraw()
	elif bolt_mode == BoltMode.MANA_SIPHON and hostile_active:
		_steer_toward_player(delta)
	elif bolt_mode == BoltMode.BOOMERANG_SCYTHE and hostile_active:
		_boomerang_age += delta
		bolt_sprite.rotation += delta * 15.5
		if _boomerang_age < 0.52:
			var out_spd: float = maxf(145.0, _speed * (1.0 - _boomerang_age * 0.82))
			velocity = velocity.rotated(0.72 * delta).normalized() * out_spd
		else:
			var ret_dir: Vector2 = -_boomerang_origin_dir
			var players: Array[Node] = get_tree().get_nodes_in_group("player")
			if players.size() > 0 and is_instance_valid(players[0]):
				var p2d: Node2D = players[0] as Node2D
				if p2d != null:
					ret_dir = (p2d.global_position - global_position).normalized()
			var cur_d: Vector2 = velocity.normalized() if velocity.length_squared() > 1.0 else ret_dir
			var ramp: float = clampf((_boomerang_age - 0.52) * 2.4, 0.35, 1.15)
			velocity = cur_d.lerp(ret_dir, clampf(4.6 * delta, 0.0, 0.42)).normalized() * (_speed * ramp)
	elif bolt_mode == BoltMode.PRISM_SPLITTER and hostile_active:
		_split_timer -= delta
		bolt_sprite.rotation += delta * 9.5
		if _split_timer <= 0.0:
			_shatter_prism_splitter()
			return
	elif bolt_mode == BoltMode.GRAV_SINGULARITY and hostile_active:
		_singularity_clock += delta
		bolt_sprite.rotation -= delta * 7.5
		_apply_singularity_pull(delta)
		queue_redraw()
	elif is_deflected:
		if bolt_mode == BoltMode.BOOMERANG_SCYTHE:
			bolt_sprite.rotation += delta * 18.0
		if magnetic_homing > 0.01:
			_steer_toward_enemy(delta)

	var remaining: Vector2 = velocity * delta
	var steps: int = 2 if is_deflected else 1
	while remaining.length_squared() > 0.0001 and steps > 0:
		steps -= 1
		var col_info: KinematicCollision2D = move_and_collide(remaining)
		if col_info == null:
			break
		var normal: Vector2 = col_info.get_normal()
		var hit_pos: Vector2 = col_info.get_position()
		var collider: Object = col_info.get_collider()

		if hostile_active and collider != null and collider.has_method("take_damage"):
			if bolt_mode == BoltMode.MINE or bolt_mode == BoltMode.MAGMA_ORB or bolt_mode == BoltMode.GRAV_SINGULARITY:
				_detonate_mine(false)
				return
			var base_p: float = 6.5 if (bolt_mode == BoltMode.SNIPER or bolt_mode == BoltMode.BOOMERANG_SCYTHE) else 4.5
			var dmg_p: float = base_p * damage_mult
			collider.call("take_damage", dmg_p, velocity.normalized())
			if bolt_mode == BoltMode.FROST_SHARD and collider.has_method("apply_chill"):
				collider.call("apply_chill", 1.35)
			elif bolt_mode == BoltMode.STORM_SPARK and collider.has_method("drain_mp"):
				collider.call("drain_mp", 14.0)
			elif bolt_mode == BoltMode.MANA_SIPHON and collider.has_method("drain_mp"):
				collider.call("drain_mp", 24.0)
			GameFeel.spawn_burst(hit_pos, _get_mode_color(), 14, 1.0, "chunk")
			queue_free()
			return

		if is_deflected and not is_boss_bolt and collider != null and collider.has_method("take_kinetic_hit"):
			var hit_boss: bool = collider.has_method("is_boss_archetype") and bool(collider.call("is_boss_archetype"))
			if not hit_boss:
				if bolt_mode == BoltMode.MINE or bolt_mode == BoltMode.MAGMA_ORB or bolt_mode == BoltMode.GRAV_SINGULARITY:
					_detonate_mine(true)
					return
				var dmg: float = 42.0 + float(_deflect_tier - 2) * 24.0
				var killed: bool = bool(collider.call("take_kinetic_hit", dmg, velocity.normalized() * 460.0, _deflect_tier, true))
				GameFeel.play_enemy_hit(_deflect_tier, killed)
				GameFeel.hit_stop(0.038, 0.05)
				GameFeel.add_shake(0.22, 0.014, Color(0.3, 1.0, 0.88, 0.20))
				GameFeel.spawn_burst(hit_pos, DEFLECTED_COLOR, 18, 1.15, "star")
				if killed and aftershock_blast:
					_trigger_aftershock(hit_pos)
				deflected_enemy_hit.emit(hit_pos, dmg, killed)
			if _bounces_remaining <= 0:
				queue_free()
				return
			_bounces_remaining -= 1
			_deflect_tier = mini(_deflect_tier + 1, 8)
			velocity = velocity.bounce(normal).normalized() * (_speed * 1.06)
			remaining = col_info.get_remainder().bounce(normal)
			if bolt_mode != BoltMode.BOOMERANG_SCYTHE:
				bolt_sprite.rotation = velocity.angle()
			continue

		if is_deflected and not is_boss_bolt and collider != null and collider.has_method("trigger_bump"):
			collider.call("trigger_bump", hit_pos)
			_deflect_tier = mini(_deflect_tier + 1, 8)
			_bounces_remaining = mini(_bounces_remaining + 1, 9)
			_speed = minf(_speed * 1.12, 1280.0)

		if (bolt_mode == BoltMode.MINE or bolt_mode == BoltMode.GRAV_SINGULARITY) and is_deflected and _bounces_remaining <= 2:
			_detonate_mine(true)
			return

		if _bounces_remaining <= 0:
			if is_deflected or _active_bolt_count <= 32:
				var burst_col: Color = _get_mode_color()
				GameFeel.spawn_burst(hit_pos, burst_col, 6, 0.75, "chunk")
			queue_free()
			return

		_bounces_remaining -= 1
		if is_deflected:
			_deflect_tier = mini(_deflect_tier + 1, 8)
			_speed = minf(_speed * 1.06, 1240.0)
			GameFeel.play_bounce(_deflect_tier, false)
		velocity = velocity.bounce(normal).normalized() * _speed
		remaining = col_info.get_remainder().bounce(normal)
		if bolt_mode != BoltMode.MINE and bolt_mode != BoltMode.BOOMERANG_SCYTHE and bolt_mode != BoltMode.GRAV_SINGULARITY:
			bolt_sprite.rotation = velocity.angle()
		if is_deflected or _active_bolt_count <= 22:
			var spark_col: Color = _get_mode_color()
			GameFeel.spawn_burst(hit_pos, spark_col, 5, 0.7, "chunk")

	if absf(global_position.x) > 610.0 or absf(global_position.y) > 340.0:
		queue_free()

func _shatter_prism_splitter() -> void:
	var parent_node: Node = get_parent()
	GameFeel.play_prism_shatter()
	GameFeel.spawn_shockwave(global_position, 64.0, PRISM_COLOR, 0.22, 3.5)
	GameFeel.spawn_burst(global_position, PRISM_COLOR, 14, 1.15, "star")
	if parent_node != null:
		if _cached_bolt_scene == null:
			_cached_bolt_scene = ResourceLoader.load("res://scenes/enemy_bolt.tscn") as PackedScene
		var bolt_scene: PackedScene = _cached_bolt_scene
		if bolt_scene != null:
			var base_ang: float = velocity.angle()
			for i: int in range(5):
				if parent_node.get_child_count() >= 120:
					break
				var ang: float = base_ang + (TAU / 5.0) * float(i)
				var shard_dir: Vector2 = Vector2.from_angle(ang)
				var spawn_at: Vector2 = global_position + shard_dir * 10.0
				var child_bolt: Node2D = bolt_scene.instantiate() as Node2D
				child_bolt.position = spawn_at
				parent_node.add_child(child_bolt)
				var sub_mode: int = BoltMode.FROST_SHARD if (i % 2 == 1) else BoltMode.STANDARD
				child_bolt.call("setup_bolt", spawn_at, shard_dir, 365.0, sub_mode, damage_mult, 0, is_boss_bolt)
				var main_scene: Node = get_tree().current_scene
				if main_scene != null and main_scene.has_method("_on_deflected_bolt_hit") and child_bolt.has_signal("deflected_enemy_hit"):
					child_bolt.connect("deflected_enemy_hit", Callable(main_scene, "_on_deflected_bolt_hit"))
	queue_free()

func _apply_singularity_pull(delta: float) -> void:
	for n: Node in get_tree().get_nodes_in_group("player"):
		if is_instance_valid(n):
			var p2d: Node2D = n as Node2D
			if p2d != null:
				var d_p: float = p2d.global_position.distance_to(global_position)
				if d_p > 22.0 and d_p < 195.0:
					var pull_dir: Vector2 = (global_position - p2d.global_position).normalized()
					p2d.global_position += pull_dir * 58.0 * delta

	for orb_n: Node in get_tree().get_nodes_in_group("kinetic_orb"):
		if is_instance_valid(orb_n):
			var orb_body: CharacterBody2D = orb_n as CharacterBody2D
			if orb_body != null:
				var d_o: float = orb_body.global_position.distance_to(global_position)
				if d_o > 18.0 and d_o < 245.0:
					var to_well: Vector2 = (global_position - orb_body.global_position).normalized()
					var cur_spd: float = orb_body.velocity.length()
					if cur_spd > 10.0:
						orb_body.velocity = orb_body.velocity.normalized().lerp(to_well, clampf(2.4 * delta, 0.0, 0.35)).normalized() * cur_spd

func _steer_toward_player(delta: float) -> void:
	var players: Array[Node] = get_tree().get_nodes_in_group("player")
	if players.is_empty():
		return
	var p: Node2D = players[0] as Node2D
	if is_instance_valid(p) and velocity.length_squared() > 1.0:
		var cur_dir: Vector2 = velocity.normalized()
		var want: Vector2 = (p.global_position - global_position).normalized()
		velocity = cur_dir.lerp(want, clampf(1.35 * delta, 0.0, 0.25)).normalized() * _speed
		bolt_sprite.rotation = velocity.angle()

func _steer_toward_enemy(delta: float) -> void:
	var cur_dir: Vector2 = velocity.normalized()
	var best_en: Node2D = null
	var best_d: float = 240.0
	for n: Node in get_tree().get_nodes_in_group("enemies"):
		if not is_instance_valid(n):
			continue
		if n.has_method("is_boss_archetype") and bool(n.call("is_boss_archetype")):
			continue
		var en: Node2D = n as Node2D
		if en == null:
			continue
		var diff: Vector2 = en.global_position - global_position
		var d: float = diff.length()
		if d < best_d and cur_dir.dot(diff / maxf(d, 0.001)) > 0.2:
			best_d = d
			best_en = en
	if best_en != null:
		var want: Vector2 = (best_en.global_position - global_position).normalized()
		velocity = cur_dir.lerp(want, clampf(magnetic_homing * delta, 0.0, 0.30)).normalized() * velocity.length()
		if bolt_mode != BoltMode.MINE and bolt_mode != BoltMode.BOOMERANG_SCYTHE:
			bolt_sprite.rotation = velocity.angle()

func _check_mine_proximity() -> void:
	var players: Array[Node] = get_tree().get_nodes_in_group("player")
	if players.is_empty():
		return
	var p: Node2D = players[0] as Node2D
	if is_instance_valid(p) and p.global_position.distance_to(global_position) < 46.0:
		_detonate_mine(false)

func _detonate_mine(friendly: bool) -> void:
	if is_boss_bolt and _boss_parried:
		GameFeel.spawn_burst(global_position, _get_mode_color(), 10, 0.85, "chunk")
		queue_free()
		return
	var use_friendly: bool = friendly and not is_boss_bolt
	var is_grav: bool = bolt_mode == BoltMode.GRAV_SINGULARITY
	var radius: float = (138.0 if is_grav else 128.0) if use_friendly else (94.0 if is_grav else 84.0)
	var col: Color = DEFLECTED_COLOR if use_friendly else (SINGULARITY_COLOR if is_grav else Color(1.0, 0.42, 0.22, 1.0))
	GameFeel.play_explosion()
	GameFeel.spawn_decal(global_position, true)
	GameFeel.spawn_shockwave(global_position, radius, col, 0.32, 5.0)
	GameFeel.spawn_burst(global_position, col, 24, 1.35, "chunk")
	GameFeel.add_shake(0.32, 0.02, Color(col.r, col.g, col.b, 0.24))

	if use_friendly:
		var f_dmg: float = 98.0 if is_grav else 88.0
		for n: Node in get_tree().get_nodes_in_group("enemies"):
			if not is_instance_valid(n):
				continue
			if n.has_method("is_boss_archetype") and bool(n.call("is_boss_archetype")):
				continue
			var en: Node2D = n as Node2D
			if en != null and en.global_position.distance_to(global_position) <= radius and en.has_method("take_kinetic_hit"):
				var push: Vector2 = (en.global_position - global_position).normalized() * 520.0
				var killed: bool = bool(en.call("take_kinetic_hit", f_dmg, push, 4, true))
				deflected_enemy_hit.emit(en.global_position, f_dmg, killed)
	else:
		var h_dmg: float = 7.0 * damage_mult
		for n: Node in get_tree().get_nodes_in_group("player"):
			if is_instance_valid(n) and (n as Node2D).global_position.distance_to(global_position) <= radius and n.has_method("take_damage"):
				var push_p: Vector2 = ((n as Node2D).global_position - global_position).normalized()
				n.call("take_damage", h_dmg, push_p)
				if is_grav and n.has_method("drain_mp"):
					n.call("drain_mp", 18.0)
	queue_free()

func _trigger_aftershock(center: Vector2) -> void:
	GameFeel.play_explosion()
	GameFeel.spawn_decal(center, true)
	GameFeel.spawn_shockwave(center, 92.0, Color(1.0, 0.86, 0.28, 0.95), 0.26, 4.0)
	for n: Node in get_tree().get_nodes_in_group("enemies"):
		if not is_instance_valid(n):
			continue
		if n.has_method("is_boss_archetype") and bool(n.call("is_boss_archetype")):
			continue
		var en: Node2D = n as Node2D
		if en != null and en.global_position.distance_to(center) <= 92.0 and en.has_method("take_kinetic_hit"):
			var push: Vector2 = (en.global_position - center).normalized() * 380.0
			en.call("take_kinetic_hit", 32.0, push, 3, true)

func _process(_delta: float) -> void:
	if not is_deflected and (bolt_mode == BoltMode.MINE or _active_bolt_count > 42):
		if trail_line.get_point_count() > 0:
			trail_line.clear_points()
		return
	var cur_pos: Vector2 = global_position.round()
	if cur_pos.distance_squared_to(_last_trail_pos) < 64.0 and trail_line.get_point_count() > 0:
		return
	_last_trail_pos = cur_pos
	trail_line.add_point(cur_pos)
	var max_pts: int = 7 if is_deflected else 4
	while trail_line.get_point_count() > max_pts:
		trail_line.remove_point(0)

func _on_lifetime_timeout() -> void:
	if bolt_mode == BoltMode.MINE or bolt_mode == BoltMode.GRAV_SINGULARITY:
		_detonate_mine(is_deflected)
		return
	queue_free()

func _draw() -> void:
	if bolt_mode == BoltMode.MINE and not is_deflected:
		var pulse: float = 0.3 + 0.35 * absf(sin(_mine_clock * 9.0))
		draw_arc(Vector2.ZERO, 44.0, 0.0, TAU, 16, Color(1.0, 0.28, 0.32, pulse), 1.5, false)
	elif bolt_mode == BoltMode.GRAV_SINGULARITY and not is_deflected:
		var g_pulse: float = 0.38 + 0.30 * absf(sin(_singularity_clock * 7.5))
		draw_arc(Vector2.ZERO, 24.0, _singularity_clock * 4.0, _singularity_clock * 4.0 + PI * 1.4, 14, Color(0.86, 0.42, 1.0, g_pulse), 2.0, false)
		draw_arc(Vector2.ZERO, 44.0, -_singularity_clock * 2.6, -_singularity_clock * 2.6 + PI * 1.2, 16, Color(1.0, 0.86, 0.34, g_pulse * 0.72), 1.5, false)
