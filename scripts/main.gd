extends Node2D

const ARENA_HALF_W: float = 580.0
const ARENA_HALF_H: float = 300.0
const WALL_THICKNESS: float = 40.0
const COMBO_DECAY_SECONDS: float = 3.6
const MAX_ACTIVE_BOLTS: int = 120
const MAX_SUB_ORBS: int = 4
const CAMERA_BASE_ZOOM: float = 1.50
const CAMERA_FOLLOW_SPEED: float = 10.5
const CAMERA_AIM_LEAD: float = 26.0
const CAMERA_VEL_LEAD: float = 0.055
const CAMERA_ARENA_MARGIN_X: float = 76.0
const CAMERA_ARENA_MARGIN_Y: float = 96.0
const BOSS_IDS: Array[int] = [6, 16, 17, 18, 19, 20, 21, 22, 23, 24, 25, 26]

class ArenaPillar extends StaticBody2D:
	var biome_idx: int = 0

	func _ready() -> void:
		collision_layer = 1
		collision_mask = 0
		var sh: CollisionShape2D = CollisionShape2D.new()
		var c: CircleShape2D = CircleShape2D.new()
		c.radius = 24.0
		sh.shape = c
		add_child(sh)

		var shadow: Sprite2D = Sprite2D.new()
		shadow.texture = PixelArt.get_shadow_tex(24)
		shadow.position = Vector2(0.0, 16.0)
		add_child(shadow)

		var spr: Sprite2D = Sprite2D.new()
		spr.texture = PixelArt.get_pillar_tex(biome_idx)
		add_child(spr)


class ArenaHazardZone extends Node2D:
	var hazard_kind: String = "lava"
	var radius: float = 60.0
	var _clock: float = 0.0
	var _tick_cd: float = 0.25
	var _redraw_cd: float = 0.0
	var _orb_cds: Dictionary = {}

	func _physics_process(delta: float) -> void:
		_clock += delta
		for k: Variant in _orb_cds.keys():
			_orb_cds[k] = float(_orb_cds[k]) - delta

		if hazard_kind == "lava":
			_tick_cd -= delta
			if _tick_cd <= 0.0:
				_tick_cd = 0.36
				for en: Node in get_tree().get_nodes_in_group("enemies"):
					if is_instance_valid(en):
						if en.has_method("is_boss_archetype") and bool(en.call("is_boss_archetype")):
							continue
						var en2d: Node2D = en as Node2D
						if en2d.global_position.distance_to(global_position) <= radius and en.has_method("take_kinetic_hit"):
							var push: Vector2 = (en2d.global_position - global_position).normalized() * 110.0
							en.call("take_kinetic_hit", 9.0, push, 2, true)
							GameFeel.play_fire_sizzle()
				for p_node: Node in get_tree().get_nodes_in_group("player"):
					if is_instance_valid(p_node):
						var p2d: Node2D = p_node as Node2D
						if p2d.global_position.distance_to(global_position) <= radius - 6.0 and p_node.has_method("apply_hazard_burn"):
							p_node.call("apply_hazard_burn", 3.0)

			for orb_n: Node in get_tree().get_nodes_in_group("kinetic_orb"):
				if is_instance_valid(orb_n):
					var oid: int = orb_n.get_instance_id()
					if float(_orb_cds.get(oid, 0.0)) <= 0.0:
						var o2d: Node2D = orb_n as Node2D
						if o2d.global_position.distance_to(global_position) <= radius and orb_n.has_method("repulse_smash"):
							_orb_cds[oid] = 1.0
							var v: Vector2 = orb_n.get("velocity")
							orb_n.call("repulse_smash", v.normalized() if v.length_squared() > 1.0 else Vector2.UP, 1)
							GameFeel.spawn_burst(o2d.global_position, Color(1.0, 0.56, 0.14, 1.0), 10, 0.9, "star")

		elif hazard_kind == "ice":
			for p_node: Node in get_tree().get_nodes_in_group("player"):
				if is_instance_valid(p_node):
					var p2d: Node2D = p_node as Node2D
					if p2d.global_position.distance_to(global_position) <= radius and p_node.has_method("apply_ice_glide"):
						p_node.call("apply_ice_glide", 0.22)

			for orb_n: Node in get_tree().get_nodes_in_group("kinetic_orb"):
				if is_instance_valid(orb_n):
					var oid2: int = orb_n.get_instance_id()
					if float(_orb_cds.get(oid2, 0.0)) <= 0.0:
						var o2d2: Node2D = orb_n as Node2D
						if o2d2.global_position.distance_to(global_position) <= radius:
							_orb_cds[oid2] = 0.85
							var cur_v: Vector2 = orb_n.get("velocity")
							if cur_v.length_squared() > 1.0:
								orb_n.set("velocity", cur_v.normalized() * minf(cur_v.length() * 1.14, 1520.0))

		elif hazard_kind == "tesla":
			_tick_cd -= delta
			if _tick_cd <= 0.0:
				_tick_cd = 0.38
				for en: Node in get_tree().get_nodes_in_group("enemies"):
					if is_instance_valid(en):
						if en.has_method("is_boss_archetype") and bool(en.call("is_boss_archetype")):
							continue
						var en2d: Node2D = en as Node2D
						if en2d.global_position.distance_to(global_position) <= radius and en.has_method("take_kinetic_hit"):
							var zap_push: Vector2 = (en2d.global_position - global_position).normalized() * 95.0
							en.call("take_kinetic_hit", 8.5, zap_push, 2, true)
							GameFeel.spawn_burst(en2d.global_position, Color(0.28, 1.0, 0.76, 1.0), 6, 0.65, "spark")

			for p_node: Node in get_tree().get_nodes_in_group("player"):
				if is_instance_valid(p_node):
					var p2d: Node2D = p_node as Node2D
					if p2d.global_position.distance_to(global_position) <= radius * 1.15:
						if p_node.has_method("restore_mp"):
							p_node.call("restore_mp", 22.0 * delta)
						if p_node.has_method("add_overcharge"):
							p_node.call("add_overcharge", 9.0 * delta)

			for orb_n: Node in get_tree().get_nodes_in_group("kinetic_orb"):
				if is_instance_valid(orb_n):
					var oid3: int = orb_n.get_instance_id()
					if float(_orb_cds.get(oid3, 0.0)) <= 0.0:
						var o2d3: Node2D = orb_n as Node2D
						if o2d3.global_position.distance_to(global_position) <= radius and orb_n.has_method("repulse_smash"):
							_orb_cds[oid3] = 1.05
							var tv: Vector2 = orb_n.get("velocity")
							orb_n.call("repulse_smash", tv.normalized() if tv.length_squared() > 1.0 else Vector2.UP, 1)
							GameFeel.spawn_burst(o2d3.global_position, Color(0.28, 1.0, 0.78, 1.0), 10, 0.85, "spark")

		elif hazard_kind == "void":
			for en: Node in get_tree().get_nodes_in_group("enemies"):
				if is_instance_valid(en):
					if en.has_method("is_boss_archetype") and bool(en.call("is_boss_archetype")):
						continue
					var en2d: Node2D = en as Node2D
					var d_en: float = en2d.global_position.distance_to(global_position)
					if d_en > 10.0 and d_en <= radius * 1.65:
						var pull_d: Vector2 = (global_position - en2d.global_position).normalized()
						en2d.global_position += pull_d * 58.0 * delta

			for p_node: Node in get_tree().get_nodes_in_group("player"):
				if is_instance_valid(p_node):
					var p2d: Node2D = p_node as Node2D
					if p2d.global_position.distance_to(global_position) <= radius * 1.20:
						if p_node.has_method("add_overcharge"):
							p_node.call("add_overcharge", 8.0 * delta)
						if p_node.has_method("restore_mp"):
							p_node.call("restore_mp", 10.0 * delta)

		elif hazard_kind == "acid":
			_tick_cd -= delta
			if _tick_cd <= 0.0:
				_tick_cd = 0.38
				for en: Node in get_tree().get_nodes_in_group("enemies"):
					if is_instance_valid(en):
						if en.has_method("is_boss_archetype") and bool(en.call("is_boss_archetype")):
							continue
						var en2d: Node2D = en as Node2D
						if en2d.global_position.distance_to(global_position) <= radius and en.has_method("take_kinetic_hit"):
							if en.has_method("apply_slow"):
								en.call("apply_slow", 0.65)
							var a_push: Vector2 = (en2d.global_position - global_position).normalized() * 85.0
							en.call("take_kinetic_hit", 7.5, a_push, 2, true)
				for p_node: Node in get_tree().get_nodes_in_group("player"):
					if is_instance_valid(p_node):
						var p2d: Node2D = p_node as Node2D
						if p2d.global_position.distance_to(global_position) <= radius - 6.0 and p_node.has_method("apply_hazard_burn"):
							p_node.call("apply_hazard_burn", 2.5)
			for orb_n: Node in get_tree().get_nodes_in_group("kinetic_orb"):
				if is_instance_valid(orb_n):
					var oid_a: int = orb_n.get_instance_id()
					if float(_orb_cds.get(oid_a, 0.0)) <= 0.0:
						var oa2d: Node2D = orb_n as Node2D
						if oa2d.global_position.distance_to(global_position) <= radius and orb_n.has_method("repulse_smash"):
							_orb_cds[oid_a] = 0.95
							var av: Vector2 = orb_n.get("velocity")
							orb_n.call("repulse_smash", av.normalized() if av.length_squared() > 1.0 else Vector2.UP, 1)
							GameFeel.spawn_burst(oa2d.global_position, Color(0.56, 1.0, 0.22, 1.0), 10, 0.9, "star")

		elif hazard_kind == "chrono":
			for p_node: Node in get_tree().get_nodes_in_group("player"):
				if is_instance_valid(p_node):
					var p2d: Node2D = p_node as Node2D
					if p2d.global_position.distance_to(global_position) <= radius * 1.15:
						if p_node.has_method("reduce_weapon_cooldown"):
							p_node.call("reduce_weapon_cooldown", 0.34 * delta)
						if p_node.has_method("restore_mp"):
							p_node.call("restore_mp", 15.0 * delta)
			for orb_n: Node in get_tree().get_nodes_in_group("kinetic_orb"):
				if is_instance_valid(orb_n):
					var oid_c: int = orb_n.get_instance_id()
					if float(_orb_cds.get(oid_c, 0.0)) <= 0.0:
						var oc2d: Node2D = orb_n as Node2D
						if oc2d.global_position.distance_to(global_position) <= radius:
							_orb_cds[oid_c] = 0.80
							var cv: Vector2 = orb_n.get("velocity")
							if cv.length_squared() > 1.0:
								orb_n.set("velocity", cv.normalized() * minf(cv.length() * 1.16, 1560.0))

		_redraw_cd -= delta
		if _redraw_cd <= 0.0:
			_redraw_cd = 0.033
			queue_redraw()

	func _draw() -> void:
		var pulse: float = 0.5 + 0.5 * sin(_clock * 5.5)
		if hazard_kind == "lava":
			draw_circle(Vector2.ZERO, radius, Color(0.45, 0.10, 0.03, 0.72))
			draw_circle(Vector2.ZERO, radius * (0.72 + 0.06 * pulse), Color(0.95, 0.36, 0.08, 0.65))
			draw_circle(Vector2.ZERO, radius * (0.38 + 0.08 * pulse), Color(1.0, 0.82, 0.20, 0.62))
			draw_arc(Vector2.ZERO, radius, 0.0, TAU, 24, Color(1.0, 0.52, 0.14, 0.88), 3.0, false)
		elif hazard_kind == "ice":
			draw_circle(Vector2.ZERO, radius, Color(0.24, 0.78, 0.96, 0.28))
			draw_circle(Vector2.ZERO, radius * 0.68, Color(0.68, 0.98, 1.0, 0.22 + 0.08 * pulse))
			draw_arc(Vector2.ZERO, radius, 0.0, TAU, 24, Color(0.56, 0.98, 1.0, 0.78), 3.0, false)
			draw_line(Vector2(-radius * 0.55, 0.0), Vector2(radius * 0.55, 0.0), Color(0.88, 1.0, 1.0, 0.45), 2.0)
			draw_line(Vector2(0.0, -radius * 0.55), Vector2(0.0, radius * 0.55), Color(0.88, 1.0, 1.0, 0.45), 2.0)
		elif hazard_kind == "tesla":
			draw_circle(Vector2.ZERO, radius, Color(0.04, 0.24, 0.18, 0.68))
			draw_circle(Vector2.ZERO, radius * (0.60 + 0.10 * pulse), Color(0.18, 0.92, 0.68, 0.32))
			var coil_r: float = fmod(_clock * 42.0, radius)
			draw_arc(Vector2.ZERO, maxf(6.0, coil_r), 0.0, TAU, 20, Color(0.45, 1.0, 0.86, 0.72), 2.2, false)
			draw_arc(Vector2.ZERO, radius, 0.0, TAU, 24, Color(0.28, 1.0, 0.74, 0.88), 3.0, false)
			var ang_a: float = _clock * 3.8
			var p1: Vector2 = Vector2.from_angle(ang_a) * (radius * 0.72)
			var p2: Vector2 = Vector2.from_angle(ang_a + PI * 0.5) * (radius * 0.72)
			draw_line(-p1, p1, Color(0.75, 1.0, 0.92, 0.50), 2.0)
			draw_line(-p2, p2, Color(0.75, 1.0, 0.92, 0.50), 2.0)
		elif hazard_kind == "acid":
			draw_circle(Vector2.ZERO, radius, Color(0.08, 0.26, 0.04, 0.76))
			draw_circle(Vector2.ZERO, radius * (0.66 + 0.08 * pulse), Color(0.46, 0.96, 0.16, 0.42))
			draw_circle(Vector2.ZERO, radius * (0.32 + 0.10 * pulse), Color(0.82, 1.0, 0.34, 0.48))
			draw_arc(Vector2.ZERO, radius, 0.0, TAU, 24, Color(0.58, 1.0, 0.22, 0.88), 3.0, false)
		elif hazard_kind == "chrono":
			draw_circle(Vector2.ZERO, radius, Color(0.24, 0.05, 0.14, 0.70))
			var hand_a: float = _clock * 4.6
			var hand_b: float = -_clock * 1.8
			draw_arc(Vector2.ZERO, radius * 0.68, 0.0, TAU, 20, Color(1.0, 0.82, 0.28, 0.48 + 0.16 * pulse), 2.0, false)
			draw_line(Vector2.ZERO, Vector2.from_angle(hand_a) * (radius * 0.72), Color(1.0, 0.92, 0.42, 0.82), 2.5)
			draw_line(Vector2.ZERO, Vector2.from_angle(hand_b) * (radius * 0.48), Color(1.0, 0.34, 0.62, 0.85), 2.5)
			draw_arc(Vector2.ZERO, radius, 0.0, TAU, 24, Color(1.0, 0.32, 0.58, 0.88), 3.0, false)
		else:
			draw_circle(Vector2.ZERO, radius, Color(0.16, 0.05, 0.28, 0.76))
			var r_in: float = fmod(_clock * 28.0, radius)
			draw_arc(Vector2.ZERO, maxf(6.0, radius - r_in), 0.0, TAU, 20, Color(0.86, 0.34, 1.0, 0.65), 2.5, false)
			draw_arc(Vector2.ZERO, radius, 0.0, TAU, 24, Color(0.76, 0.26, 0.98, 0.85), 3.0, false)


@export var enemy_scene: PackedScene
@export var bolt_scene: PackedScene
@export var bumper_scene: PackedScene
@export var pickup_scene: PackedScene
@export var orb_scene: PackedScene

@onready var background_rect: ColorRect = $BackgroundLayer/BackgroundRect
@onready var world_modulate: CanvasModulate = $WorldModulate
@onready var arena_floor_sprite: Sprite2D = $ArenaFloorSprite
@onready var hazard_container: Node2D = $HazardContainer
@onready var decal_container: Node2D = $DecalContainer
@onready var corner_braziers: Node2D = $CornerBraziers
@onready var arena_walls: StaticBody2D = $ArenaWalls
@onready var top_wall: CollisionShape2D = $ArenaWalls/TopWall
@onready var bottom_wall: CollisionShape2D = $ArenaWalls/BottomWall
@onready var left_wall: CollisionShape2D = $ArenaWalls/LeftWall
@onready var right_wall: CollisionShape2D = $ArenaWalls/RightWall
@onready var pillar_container: Node2D = $PillarContainer
@onready var bumper_container: Node2D = $BumperContainer
@onready var pickup_container: Node2D = $PickupContainer
@onready var player_proj_container: Node2D = $PlayerProjContainer
@onready var bolt_container: Node2D = $BoltContainer
@onready var orb_container: Node2D = $OrbContainer
@onready var enemy_container: Node2D = $EnemyContainer
@onready var effects_container: Node2D = $EffectsContainer
@onready var player: CharacterBody2D = $Player
@onready var kinetic_orb: CharacterBody2D = $KineticOrb
@onready var main_camera: Camera2D = $MainCamera
@onready var wave_timer: Timer = $WaveTimer
@onready var hud: CanvasLayer = $HUD

var current_wave: int = 0
var total_waves_in_sector: int = 4
var score: int = 0
var max_orb_tier: int = 1
var total_parries: int = 0
var style_combo: float = 1.0
var _combo_timer: float = 0.0
var _enemies_alive: int = 0
var _run_active: bool = false
var _crt_enabled: bool = true
var _installed_upgrades: Array[String] = []

var _current_biome_idx: int = 0
var _current_sector_title: String = "SECTOR 01 // NEON LAB"
var _current_sector_accent: Color = Color(0.22, 0.92, 1.0, 1.0)
var _sector_waves: Array = []
var _obstacle_points: Array[Vector2] = []

var _is_infinite: bool = false
var _enemy_attack_mult: float = 1.0
var _enemy_hp_mult: float = 1.0
var _current_ball_hurt: float = 5.0
var _pending_spawns: Array[int] = []
var _pending_minions: int = 0
var _reinforce_timer: float = 0.0
var _wave_transitioning: bool = false

var _brazier_sprites: Array[Sprite2D] = []
var _brazier_frames: Array[ImageTexture] = []
var _decor_clock: float = 0.0
var _arena_redraw_cd: float = 0.0
var _camera_pos: Vector2 = Vector2.ZERO

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	hazard_container.process_mode = Node.PROCESS_MODE_PAUSABLE
	pillar_container.process_mode = Node.PROCESS_MODE_PAUSABLE
	bumper_container.process_mode = Node.PROCESS_MODE_PAUSABLE
	pickup_container.process_mode = Node.PROCESS_MODE_PAUSABLE
	player_proj_container.process_mode = Node.PROCESS_MODE_PAUSABLE
	bolt_container.process_mode = Node.PROCESS_MODE_PAUSABLE
	orb_container.process_mode = Node.PROCESS_MODE_PAUSABLE
	enemy_container.process_mode = Node.PROCESS_MODE_PAUSABLE
	effects_container.process_mode = Node.PROCESS_MODE_PAUSABLE
	player.process_mode = Node.PROCESS_MODE_PAUSABLE
	kinetic_orb.process_mode = Node.PROCESS_MODE_PAUSABLE
	wave_timer.process_mode = Node.PROCESS_MODE_PAUSABLE

	if enemy_scene == null:
		enemy_scene = load("res://scenes/enemy.tscn") as PackedScene
	if bolt_scene == null:
		bolt_scene = load("res://scenes/enemy_bolt.tscn") as PackedScene
	if bumper_scene == null:
		bumper_scene = load("res://scenes/bumper.tscn") as PackedScene
	if pickup_scene == null:
		pickup_scene = load("res://scenes/pickup.tscn") as PackedScene
	if orb_scene == null:
		orb_scene = load("res://scenes/kinetic_orb.tscn") as PackedScene

	arena_floor_sprite.z_index = -10
	hazard_container.z_index = -9
	decal_container.z_index = -8
	corner_braziers.z_index = -4

	main_camera.position = Vector2.ZERO
	main_camera.enabled = true
	GameFeel.base_camera_zoom = CAMERA_BASE_ZOOM

	_setup_arena_walls()
	_connect_core_signals()

	player.set("proj_container", player_proj_container)
	player.set("effects_container", effects_container)

	GameFeel.register_arena(main_camera, effects_container, decal_container, world_modulate)
	hud.call("update_toggles", GameFeel.music_enabled, _crt_enabled)
	_start_new_run()

func _setup_arena_walls() -> void:
	arena_walls.collision_layer = 1
	arena_walls.collision_mask = 0
	_configure_wall_shape(top_wall, Vector2(0.0, -(ARENA_HALF_H + WALL_THICKNESS * 0.5)), Vector2(ARENA_HALF_W * 2.0 + WALL_THICKNESS * 2.0, WALL_THICKNESS))
	_configure_wall_shape(bottom_wall, Vector2(0.0, ARENA_HALF_H + WALL_THICKNESS * 0.5), Vector2(ARENA_HALF_W * 2.0 + WALL_THICKNESS * 2.0, WALL_THICKNESS))
	_configure_wall_shape(left_wall, Vector2(-(ARENA_HALF_W + WALL_THICKNESS * 0.5), 0.0), Vector2(WALL_THICKNESS, ARENA_HALF_H * 2.0 + WALL_THICKNESS * 2.0))
	_configure_wall_shape(right_wall, Vector2(ARENA_HALF_W + WALL_THICKNESS * 0.5, 0.0), Vector2(WALL_THICKNESS, ARENA_HALF_H * 2.0 + WALL_THICKNESS * 2.0))

func _configure_wall_shape(wall_node: CollisionShape2D, pos: Vector2, rect_size: Vector2) -> void:
	wall_node.position = pos
	var rect: RectangleShape2D = RectangleShape2D.new()
	rect.size = rect_size
	wall_node.shape = rect

func _rebuild_sector_layout(level_dict: Dictionary) -> void:
	_current_biome_idx = int(level_dict.get("index", 0))
	_current_sector_title = str(level_dict.get("title", "SECTOR 01 // NEON LAB"))
	_current_sector_accent = level_dict.get("accent", Color(0.22, 0.92, 1.0, 1.0))
	_sector_waves = level_dict.get("waves", [[0, 0, 1]])
	total_waves_in_sector = maxi(1, _sector_waves.size())

	GameFeel.current_biome = _current_biome_idx
	background_rect.color = level_dict.get("bg_color", Color(0.03, 0.03, 0.07, 1.0))
	arena_floor_sprite.texture = PixelArt.get_arena_floor_texture_for_biome(int(ARENA_HALF_W * 2.0), int(ARENA_HALF_H * 2.0), _current_biome_idx)

	_brazier_frames = PixelArt.get_brazier_frames_for_biome(_current_biome_idx)
	_brazier_sprites.clear()
	_clear_children(corner_braziers)
	var corners: Array[Vector2] = [
		Vector2(-546.0, -266.0),
		Vector2(546.0, -266.0),
		Vector2(-546.0, 266.0),
		Vector2(546.0, 266.0)
	]
	for c_pos: Vector2 in corners:
		var spr: Sprite2D = Sprite2D.new()
		spr.position = c_pos
		if _brazier_frames.size() > 0:
			spr.texture = _brazier_frames[0]
		corner_braziers.add_child(spr)
		_brazier_sprites.append(spr)

	_obstacle_points.clear()

	_clear_children(bumper_container)
	var bumper_positions: Array = level_dict.get("bumpers", [])
	for b_raw: Variant in bumper_positions:
		var b_pos: Vector2 = b_raw as Vector2
		_obstacle_points.append(b_pos)
		if bumper_scene != null:
			var b_inst: Node2D = bumper_scene.instantiate() as Node2D
			b_inst.position = b_pos
			b_inst.set("wizard_mode", _installed_upgrades.has("pinball_wiz"))
			bumper_container.add_child(b_inst)
			_connect_if_needed(b_inst, &"bumper_triggered", _on_bumper_triggered)

	_clear_children(pillar_container)
	var pillar_positions: Array = level_dict.get("pillars", [])
	for p_raw: Variant in pillar_positions:
		var p_pos: Vector2 = p_raw as Vector2
		_obstacle_points.append(p_pos)
		var pillar: ArenaPillar = ArenaPillar.new()
		pillar.biome_idx = _current_biome_idx
		pillar.position = p_pos
		pillar_container.add_child(pillar)

	_clear_children(hazard_container)
	var hazard_defs: Array = level_dict.get("hazards", [])
	for hz_raw: Variant in hazard_defs:
		var hz_dict: Dictionary = hz_raw as Dictionary
		var hz: ArenaHazardZone = ArenaHazardZone.new()
		hz.position = hz_dict.get("pos", Vector2.ZERO)
		hz.radius = float(hz_dict.get("radius", 60.0))
		hz.hazard_kind = str(hz_dict.get("kind", "lava"))
		hazard_container.add_child(hz)

	_arena_redraw_cd = 0.0
	queue_redraw()

func _connect_if_needed(source: Object, sig_name: StringName, handler: Callable) -> void:
	if source != null and source.has_signal(sig_name) and not source.is_connected(sig_name, handler):
		source.connect(sig_name, handler)

func _connect_core_signals() -> void:
	if not wave_timer.timeout.is_connected(_on_wave_timer_timeout):
		wave_timer.timeout.connect(_on_wave_timer_timeout)
	wave_timer.one_shot = true

	_connect_if_needed(player, &"health_changed", _on_player_health_changed)
	_connect_if_needed(player, &"mp_changed", _on_player_mp_changed)
	_connect_if_needed(player, &"overcharge_changed", _on_player_overcharge_changed)
	_connect_if_needed(player, &"died", _on_player_died)
	_connect_if_needed(player, &"parry_succeeded", _on_player_parry)
	_connect_if_needed(player, &"wall_rebound_triggered", _on_player_wall_rebound)
	_connect_if_needed(player, &"nova_unleashed", _on_player_nova_unleashed)
	_connect_if_needed(player, &"weapon_enemy_hit", _on_player_weapon_hit)

	_connect_if_needed(kinetic_orb, &"bounce_tier_changed", _on_orb_tier_changed)
	_connect_if_needed(kinetic_orb, &"enemy_struck", _on_orb_enemy_struck)

	_connect_if_needed(hud, &"retry_requested", _on_retry_requested)
	_connect_if_needed(hud, &"next_level_requested", _on_next_level_requested)
	_connect_if_needed(hud, &"menu_requested", _on_menu_requested)
	_connect_if_needed(hud, &"upgrade_selected", _on_upgrade_selected)

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("toggle_music"):
		get_viewport().set_input_as_handled()
		GameFeel.music_enabled = not GameFeel.music_enabled
		hud.call("update_toggles", GameFeel.music_enabled, _crt_enabled)
		return

	if event.is_action_pressed("toggle_crt"):
		get_viewport().set_input_as_handled()
		_crt_enabled = not _crt_enabled
		hud.call("update_toggles", GameFeel.music_enabled, _crt_enabled)
		return

	if event.is_action_pressed("restart"):
		get_viewport().set_input_as_handled()
		GameData.carry_over_run = false
		_start_new_run()
		return

	if event.is_action_pressed("pause_game") and _run_active:
		if bool(hud.call("is_upgrade_open")):
			return
		get_viewport().set_input_as_handled()
		var next_pause: bool = not get_tree().paused
		get_tree().paused = next_pause
		if next_pause:
			GameFeel.reset_effects()
		hud.call("show_pause_modal", next_pause)

func _on_retry_requested() -> void:
	GameData.carry_over_run = false
	_start_new_run()

func _on_next_level_requested() -> void:
	if GameData.advance_to_next_level(score, _installed_upgrades):
		_start_new_run()
	else:
		_on_menu_requested()

func _on_menu_requested() -> void:
	get_tree().paused = false
	GameFeel.reset_effects()
	get_tree().change_scene_to_file("res://scenes/start_menu.tscn")

func _start_new_run() -> void:
	get_tree().paused = false
	GameFeel.reset_effects()
	GameFeel.boss_music_mode = false
	GameFeel.infinite_wave_tempo_boost = 0.0
	GameFeel.current_boss_id = 6

	_clear_children(enemy_container)
	_clear_children(bolt_container)
	_clear_children(player_proj_container)
	_clear_children(pickup_container)
	_clear_children(orb_container)
	_clear_children(decal_container)
	_clear_children(effects_container)

	_is_infinite = GameData.infinite_mode
	_enemy_attack_mult = 1.0
	_enemy_hp_mult = 1.0
	_current_ball_hurt = 5.0
	_pending_spawns.clear()
	_pending_minions = 0
	_reinforce_timer = 0.0
	_wave_transitioning = false

	current_wave = 0
	max_orb_tier = 1
	total_parries = 0
	style_combo = 1.0
	_combo_timer = 0.0
	_enemies_alive = 0
	_run_active = true

	if GameData.carry_over_run and not _is_infinite:
		score = GameData.carried_score
		_installed_upgrades = GameData.carried_upgrades.duplicate()
		GameData.carry_over_run = false
	else:
		GameData.carry_over_run = false
		score = 0
		_installed_upgrades.clear()

	var level_dict: Dictionary = GameData.get_selected_level()
	var char_dict: Dictionary = GameData.get_selected_character()
	_rebuild_sector_layout(level_dict)

	player.global_position = Vector2(0.0, 95.0)
	player.call("configure_character", char_dict, _installed_upgrades)
	_arena_redraw_cd = 0.0
	_update_camera_follow(0.0, true)
	queue_redraw()

	var tier_cap: int = 8 if _installed_upgrades.has("mythic_tri_star_orbs") else (7 if _installed_upgrades.has("hypernova") else 5)
	_sync_orb_upgrades(kinetic_orb)
	kinetic_orb.set("max_tier_cap", tier_cap)
	kinetic_orb.set("player_pellet_damage", _current_ball_hurt)
	kinetic_orb.call("reset_orb", Vector2(0.0, -45.0), Vector2(0.65, -0.76))

	for uid: String in _installed_upgrades:
		if uid == "twin_orb":
			_spawn_sub_orb(Vector2(36.0, -45.0), Vector2(-0.68, -0.73), -1.0)
		elif uid == "mythic_tri_star_orbs":
			_spawn_sub_orb(Vector2(-36.0, -45.0), Vector2(-0.68, -0.73), -1.0)
			_spawn_sub_orb(Vector2(36.0, -45.0), Vector2(0.68, -0.73), -1.0)

	hud.call(
		"update_loadout_header",
		str(char_dict.get("name", "OPERATIVE")),
		str(char_dict.get("weapon_name", "WEAPON")),
		char_dict.get("accent", Color(0.28, 0.94, 1.0, 1.0)),
		_current_sector_title,
		_current_sector_accent
	)
	hud.call("hide_modal")
	hud.call("hide_boss_bar")
	hud.call("update_score", score)
	hud.call("update_combo", style_combo, 0.0)
	hud.call("update_orb_tier", 1, Color(0.18, 0.90, 1.0, 1.0), tier_cap)
	if _is_infinite:
		hud.call("update_infinite_wave", 1, 0, _enemy_attack_mult, _current_ball_hurt, false, _enemy_hp_mult)
	else:
		hud.call("update_wave", 1, total_waves_in_sector, 0, false)
	hud.call("show_banner", "%s // ENGAGE!" % _current_sector_title, _current_sector_accent)
	wave_timer.start(1.1)

func _refresh_wave_hud(is_boss_wave: bool) -> void:
	if _is_infinite:
		hud.call("update_infinite_wave", maxi(1, current_wave), _enemies_alive, _enemy_attack_mult, _current_ball_hurt, is_boss_wave, _enemy_hp_mult)
	else:
		hud.call("update_wave", maxi(1, current_wave), total_waves_in_sector, _enemies_alive, is_boss_wave)

func _sync_pellet_ball_hurt() -> void:
	kinetic_orb.set("player_pellet_damage", _current_ball_hurt)
	for sub: Node in orb_container.get_children():
		if is_instance_valid(sub):
			sub.set("player_pellet_damage", _current_ball_hurt)

func _clear_children(container: Node) -> void:
	for child: Node in container.get_children():
		child.queue_free()

func _get_boss_short_name(archetype_id: int) -> String:
	match archetype_id:
		22:
			return "CYBER SENTINEL"
		16:
			return "VULCAN TITAN"
		18:
			return "GLACIER MONARCH"
		19:
			return "VOLT ARCHON"
		17:
			return "SERAPH OMEGA"
		20:
			return "CHRONO REAPER"
		21:
			return "ARCHON ECLIPSE"
		23:
			return "OBLIVION SOVEREIGN"
		24:
			return "PLAGUE HYDRA"
		25:
			return "HELIOS PHOENIX"
		26:
			return "ABYSSAL KRAKEN"
		_:
			return "OVERLORD AEGIS"

func _get_campaign_wave_diff() -> int:
	if _is_infinite:
		return current_wave + 2
	return int(roundf(float(GameData.selected_level_idx) * 1.45)) + current_wave

func _build_infinite_wave(wave_num: int) -> Array[int]:
	var roster: Array[int] = []
	if wave_num > 0 and wave_num % 25 == 0:
		roster.append(23)
		if wave_num >= 50:
			roster.append(14)
			roster.append(15)
		return roster

	if wave_num % 3 == 0:
		var boss_cycle: int = int(float(wave_num) / 3.0) - 1
		var boss_order: Array[int] = [20, 21, 24, 25, 26, 17, 19, 18, 16]
		var primary_boss: int = boss_order[boss_cycle % boss_order.size()]
		roster.append(primary_boss)
		if wave_num >= 12:
			var twin_boss: int = 21 if primary_boss != 21 else 20
			roster.append(twin_boss)
		var escort_pool: Array[int] = [11, 13, 12, 15, 14, 9, 8]
		var escort_count: int = mini(2 + int(float(wave_num) / 3.0), 8)
		for e_i: int in range(escort_count):
			roster.append(escort_pool[(wave_num + e_i * 2) % escort_pool.size()])
		return roster

	var total_foes: int = 3 + wave_num + int(float(wave_num) * 0.65)
	var pool: Array[int] = [0, 1, 3, 4]
	if wave_num >= 2:
		pool.append_array([2, 7, 8, 9])
	if wave_num >= 4:
		pool.append_array([10, 11, 12, 13])
	if wave_num >= 6:
		pool.append_array([14, 15, 5])
	for idx: int in range(total_foes):
		var pick_id: int = pool[(wave_num * 3 + idx * 5 + randi_range(0, 2)) % pool.size()]
		roster.append(pick_id)
	return roster

func _on_wave_timer_timeout() -> void:
	if not _run_active:
		return
	_wave_transitioning = false
	current_wave += 1
	_pending_spawns.clear()
	_pending_minions = 0

	if not _is_infinite and current_wave > total_waves_in_sector:
		_trigger_victory()
		return

	var wave_arr: Array = []
	if _is_infinite:
		_enemy_attack_mult = 1.0 + float(current_wave - 1) * 0.14
		_enemy_hp_mult = 1.0 + float(current_wave - 1) * 0.22 + maxf(0.0, float(current_wave - 10)) * 0.08
		_current_ball_hurt = 5.0
		GameFeel.infinite_wave_tempo_boost = float(current_wave - 1) * 1.25
		_sync_pellet_ball_hurt()

		if current_wave > 1 and (current_wave - 1) % 3 == 0:
			var next_layout: Dictionary = GameData.get_infinite_arena_layout(current_wave)
			var char_dict_now: Dictionary = GameData.get_selected_character()
			_rebuild_sector_layout(next_layout)
			hud.call(
				"update_loadout_header",
				str(char_dict_now.get("name", "OPERATIVE")),
				str(char_dict_now.get("weapon_name", "WEAPON")),
				char_dict_now.get("accent", Color(0.28, 0.94, 1.0, 1.0)),
				_current_sector_title,
				_current_sector_accent
			)

		wave_arr = _build_infinite_wave(current_wave)
	else:
		_enemy_attack_mult = 1.0
		_enemy_hp_mult = 1.0
		_current_ball_hurt = 5.0
		_sync_pellet_ball_hurt()
		wave_arr = _sector_waves[clampi(current_wave - 1, 0, _sector_waves.size() - 1)]

	var boss_id_in_wave: int = -1
	for raw_id: Variant in wave_arr:
		var aid: int = int(raw_id)
		if BOSS_IDS.has(aid):
			boss_id_in_wave = aid
			break

	var has_boss: bool = boss_id_in_wave != -1
	GameFeel.current_boss_id = boss_id_in_wave if has_boss else 6
	_enemies_alive = wave_arr.size()
	_refresh_wave_hud(has_boss)

	if has_boss:
		GameFeel.boss_music_mode = true
		GameFeel.play_boss_warning()
		GameFeel.add_shake(0.40, 0.025, Color(1.0, 0.24, 0.44, 0.28))
		if boss_id_in_wave == 23:
			hud.call("show_banner", "✦ WAVE %d APEX BOSS // OBLIVION SOVEREIGN! ✦" % current_wave, Color(1.0, 0.30, 0.86, 1.0))
		else:
			hud.call("show_banner", "WARNING // %s AWAKENS!" % _get_boss_short_name(boss_id_in_wave), Color(1.0, 0.34, 0.52, 1.0))
	else:
		GameFeel.boss_music_mode = false
		if _is_infinite:
			var atk_pct: int = int(round((_enemy_attack_mult - 1.0) * 100.0))
			var hp_pct: int = int(round((_enemy_hp_mult - 1.0) * 100.0))
			hud.call(
				"show_banner",
				"∞ WAVE %d — %d FOES | HP +%d%% | ATK +%d%% | BALL -%d HP!" % [current_wave, _enemies_alive, hp_pct, atk_pct, int(round(_current_ball_hurt))],
				_current_sector_accent
			)
		else:
			hud.call("show_banner", "WAVE %d / %d — INCOMING!" % [current_wave, total_waves_in_sector], _current_sector_accent)
		GameFeel.play_wave_banner(false)

	var effective_wave_difficulty: int = _get_campaign_wave_diff()
	var spawned_now: int = 0
	for raw_arch: Variant in wave_arr:
		var archetype_id: int = int(raw_arch)
		if BOSS_IDS.has(archetype_id) or spawned_now < 12:
			var forced_pos: Vector2 = Vector2(0.0, -155.0) if BOSS_IDS.has(archetype_id) else _pick_safe_spawn_point()
			if BOSS_IDS.has(archetype_id) and spawned_now > 0:
				forced_pos += Vector2(float((spawned_now % 2) * 140 - 70), 0.0)
			_spawn_enemy_at(archetype_id, forced_pos, effective_wave_difficulty)
			spawned_now += 1
		else:
			_pending_spawns.append(archetype_id)

func _spawn_enemy_at(archetype_id: int, spawn_pos: Vector2, wave_diff: int) -> void:
	if enemy_scene == null:
		return
	var inf_w: int = current_wave if _is_infinite else 0
	var enemy_inst: CharacterBody2D = enemy_scene.instantiate() as CharacterBody2D
	enemy_inst.position = spawn_pos
	enemy_inst.call("setup_enemy", archetype_id, player, wave_diff, _enemy_attack_mult, inf_w, _enemy_hp_mult)

	_connect_if_needed(enemy_inst, &"died", _on_enemy_died)
	_connect_if_needed(enemy_inst, &"request_bolt_spawn", _on_enemy_request_bolt)
	_connect_if_needed(enemy_inst, &"request_minion_spawn", _on_enemy_request_minion)
	_connect_if_needed(enemy_inst, &"boss_health_updated", _on_boss_health_updated)

	enemy_container.add_child(enemy_inst)

	if BOSS_IDS.has(archetype_id):
		_refresh_boss_hud()

func _pick_safe_spawn_point() -> Vector2:
	for _attempt: int in range(36):
		var candidate: Vector2 = Vector2(
			randf_range(-(ARENA_HALF_W - 68.0), ARENA_HALF_W - 68.0),
			randf_range(-(ARENA_HALF_H - 68.0), ARENA_HALF_H - 68.0)
		).round()
		if candidate.distance_to(player.global_position) < 200.0:
			continue
		var near_obs: bool = false
		for op: Vector2 in _obstacle_points:
			if candidate.distance_to(op) < 76.0:
				near_obs = true
				break
		if not near_obs:
			return candidate
	return Vector2(0.0, -210.0)

func _on_enemy_request_minion(archetype_id: int, spawn_pos: Vector2) -> void:
	if not _run_active or _wave_transitioning:
		return
	_pending_minions += 1
	_enemies_alive = _recount_living_enemies()
	_refresh_wave_hud(GameFeel.boss_music_mode)
	call_deferred("_deferred_spawn_minion", archetype_id, spawn_pos)

func _deferred_spawn_minion(archetype_id: int, spawn_pos: Vector2) -> void:
	_pending_minions = maxi(0, _pending_minions - 1)
	if not _run_active or _wave_transitioning:
		return
	var clamped_pos: Vector2 = Vector2(
		clampf(spawn_pos.x, -(ARENA_HALF_W - 36.0), ARENA_HALF_W - 36.0),
		clampf(spawn_pos.y, -(ARENA_HALF_H - 36.0), ARENA_HALF_H - 36.0)
	).round()
	var w_diff: int = _get_campaign_wave_diff()
	_spawn_enemy_at(archetype_id, clamped_pos, w_diff)
	_enemies_alive = _recount_living_enemies()
	_refresh_wave_hud(GameFeel.boss_music_mode)

func _recount_living_enemies(exclude_node: Node = null) -> int:
	var alive_count: int = _pending_spawns.size() + _pending_minions
	for child: Node in enemy_container.get_children():
		if child != exclude_node and is_instance_valid(child) and not child.is_queued_for_deletion() and child.is_in_group("enemies"):
			if not bool(child.get("_is_dead")):
				alive_count += 1
	return alive_count

func _refresh_boss_hud(exclude_node: Node = null) -> void:
	var total_cur: float = 0.0
	var total_max: float = 0.0
	var any_enraged: bool = false
	var boss_count: int = 0
	var single_title: String = "OVERLORD AEGIS // CONTAINMENT WARDEN"
	for child: Node in enemy_container.get_children():
		if child == exclude_node or not is_instance_valid(child) or child.is_queued_for_deletion() or not child.is_in_group("enemies"):
			continue
		if bool(child.get("_is_dead")):
			continue
		if child.has_method("is_boss_archetype") and bool(child.call("is_boss_archetype")):
			boss_count += 1
			total_cur += maxf(0.0, float(child.get("current_hp")))
			total_max += maxf(1.0, float(child.get("max_hp")))
			if bool(child.get("_boss_enraged")):
				any_enraged = true
			if child.has_method("get_boss_title"):
				single_title = str(child.call("get_boss_title"))
	if boss_count <= 0 or total_cur <= 0.0:
		hud.call("hide_boss_bar")
	else:
		var display_title: String = "TWIN ABYSSAL SOVEREIGNS // DUAL RAID" if boss_count > 1 else single_title
		hud.call("update_boss_health", total_cur, total_max, any_enraged, display_title)

func _on_enemy_request_bolt(spawn_pos: Vector2, direction: Vector2, bolt_speed: float, mode_id: int, extra_bounces: int = 0, from_boss: bool = false) -> void:
	if not _run_active or bolt_scene == null:
		return
	if bolt_container.get_child_count() >= MAX_ACTIVE_BOLTS:
		var freed_one: bool = false
		for old_b: Node in bolt_container.get_children():
			if is_instance_valid(old_b) and not bool(old_b.get("is_deflected")):
				bolt_container.remove_child(old_b)
				old_b.queue_free()
				freed_one = true
				break
		if not freed_one:
			return
	var bolt: CharacterBody2D = bolt_scene.instantiate() as CharacterBody2D
	bolt.position = spawn_pos
	bolt_container.add_child(bolt)
	bolt.call("setup_bolt", spawn_pos, direction, bolt_speed, mode_id, _enemy_attack_mult, extra_bounces, from_boss)
	_connect_if_needed(bolt, &"deflected_enemy_hit", _on_deflected_bolt_hit)

func _on_boss_health_updated(_cur_hp: float, _max_hp: float, _phase_two: bool, _boss_title: String) -> void:
	_refresh_boss_hud()

func _on_player_weapon_hit(_world_pos: Vector2, _damage: float, killed: bool) -> void:
	_bump_combo(0.24 if killed else 0.10)
	_add_score(35 if killed else 14)

func _on_deflected_bolt_hit(_world_pos: Vector2, _damage: float, killed: bool) -> void:
	_bump_combo(0.35 if killed else 0.20)
	_add_score(70 if killed else 35)
	player.call("recover_rally_health", 4.5 if killed else 2.5)
	player.call("restore_mp", 9.0 if killed else 5.0)
	player.call("add_overcharge", 9.0 if killed else 5.0)

func _on_orb_enemy_struck(_world_pos: Vector2, _damage: float, tier: int, killed: bool) -> void:
	_bump_combo(0.25 if killed else 0.14)
	_add_score(22 * tier + (45 if killed else 0))
	var heal_amt: float = 1.8 + float(tier) * 0.8 + (2.5 if killed else 0.0)
	player.call("recover_rally_health", heal_amt)
	player.call("restore_mp", 3.5 + float(tier) * 1.5 + (5.0 if killed else 0.0))
	player.call("add_overcharge", 4.0 + float(tier) * 1.5 + (5.0 if killed else 0.0))

func _on_orb_tier_changed(tier: int, _spd: float) -> void:
	max_orb_tier = maxi(max_orb_tier, tier)
	var primary_tier: int = int(kinetic_orb.get("bounce_tier"))
	var cap: int = int(kinetic_orb.get("max_tier_cap"))
	var col: Color = kinetic_orb.call("get_tier_color")
	hud.call("update_orb_tier", primary_tier, col, cap)
	_arena_redraw_cd = 0.0

func _on_player_health_changed(cur_hp: float, rally_hp: float, max_hp: float) -> void:
	hud.call("update_health", cur_hp, rally_hp, max_hp)

func _on_player_mp_changed(cur_mp: float, max_mp: float) -> void:
	hud.call("update_mp", cur_mp, max_mp)

func _on_player_overcharge_changed(cur_charge: float, max_charge: float) -> void:
	hud.call("update_overcharge", cur_charge, max_charge)

func _on_player_parry(_world_pos: Vector2, combo: int) -> void:
	total_parries += 1
	_bump_combo(0.35)
	_add_score(65 * combo)

func _on_player_wall_rebound(_world_pos: Vector2) -> void:
	_bump_combo(0.15)
	_add_score(30)

func _on_player_nova_unleashed(world_pos: Vector2) -> void:
	_bump_combo(0.60)
	_add_score(150)
	_spawn_sub_orb(world_pos, Vector2.from_angle(randf() * TAU), 10.0)

func _on_bumper_triggered(_world_pos: Vector2) -> void:
	_bump_combo(0.12)
	_add_score(20)

func _on_pickup_collected(kind: int, _world_pos: Vector2) -> void:
	_bump_combo(0.18)
	if kind == 2:
		_add_score(140)
	elif kind == 3:
		_add_score(55)
	else:
		_add_score(45)

func _on_enemy_died(dead_enemy: Node2D, world_pos: Vector2, base_score: int, was_wall_slam: bool, is_boss: bool) -> void:
	if not _run_active:
		return

	_bump_combo(0.85 if is_boss else (0.40 if was_wall_slam else 0.22))
	var bonus: int = 100 if was_wall_slam else 0
	var earned: int = _add_score(base_score + bonus)
	GameFeel.spawn_floating_text(world_pos + Vector2(0.0, -18.0), "+%d" % earned, Color(0.98, 0.96, 0.84, 1.0), 15)
	player.call("register_soul_kill")

	if is_boss:
		var other_boss_alive: bool = false
		for chk: Node in enemy_container.get_children():
			if chk != dead_enemy and is_instance_valid(chk) and not chk.is_queued_for_deletion() and not bool(chk.get("_is_dead")) and chk.has_method("is_boss_archetype") and bool(chk.call("is_boss_archetype")):
				other_boss_alive = true
				break

		if not other_boss_alive:
			if _wave_transitioning:
				return
			_wave_transitioning = true
			hud.call("hide_boss_bar")
			GameFeel.boss_music_mode = false
			_pending_spawns.clear()
			_pending_minions = 0
			for rem: Node in enemy_container.get_children():
				if rem != dead_enemy and is_instance_valid(rem):
					var rem2d: Node2D = rem as Node2D
					if rem2d != null:
						GameFeel.spawn_burst(rem2d.global_position, Color(1.0, 0.5, 0.2, 1.0), 18, 1.1, "chunk")
					rem.queue_free()
			_enemies_alive = 0
			_refresh_wave_hud(true)
			_clear_children(bolt_container)
			player.call("recharge_phoenix_core")
			if not _is_infinite and current_wave >= total_waves_in_sector:
				_trigger_victory()
			else:
				player.call("recover_rally_health", 9.0)
				player.call("restore_mp", 40.0)
				player.call("add_overcharge", 25.0)
				_maybe_drop_pickup(world_pos)
				_open_between_wave_draft(_is_infinite)
			return
		else:
			_refresh_boss_hud(dead_enemy)

	_maybe_drop_pickup(world_pos)

	_enemies_alive = _recount_living_enemies(dead_enemy)
	_refresh_wave_hud(GameFeel.boss_music_mode)

	if not _wave_transitioning and _enemies_alive <= 0 and _pending_spawns.is_empty() and _pending_minions <= 0:
		_wave_transitioning = true
		_clear_children(bolt_container)
		if not _is_infinite and current_wave >= total_waves_in_sector:
			_trigger_victory()
		else:
			player.call("recover_rally_health", 7.0)
			player.call("restore_mp", 28.0)
			player.call("add_overcharge", 18.0)
			_open_between_wave_draft(false)

func _maybe_drop_pickup(world_pos: Vector2) -> void:
	if pickup_scene == null or randf() > 0.36:
		return
	var hp_ratio: float = float(player.get("current_hp")) / maxf(float(player.get("max_hp")), 1.0)
	var mp_ratio: float = float(player.get("current_mp")) / maxf(float(player.get("max_mp")), 1.0)

	# Substantially lowered HP bag rate; MP Potions & Gems support weapon energy economy
	var heart_cut: float = 0.10 if hp_ratio < 0.55 else 0.04
	var mana_span: float = 0.42 if mp_ratio < 0.55 else 0.28
	var roll: float = randf()
	var kind_id: int = 2
	if roll < heart_cut:
		kind_id = 0
	elif roll < heart_cut + mana_span:
		kind_id = 3
	elif roll < heart_cut + mana_span + 0.22:
		kind_id = 1
	else:
		kind_id = 2
	call_deferred("_deferred_spawn_pickup", kind_id, world_pos)

func _deferred_spawn_pickup(kind_id: int, world_pos: Vector2) -> void:
	if not _run_active or pickup_scene == null:
		return
	var item: Area2D = pickup_scene.instantiate() as Area2D
	pickup_container.add_child(item)
	item.call("setup_pickup", kind_id, world_pos)
	_connect_if_needed(item, &"collected", _on_pickup_collected)

func _count_upgrade_stacks(uid: String) -> int:
	var count: int = 0
	for s: String in _installed_upgrades:
		if s == uid:
			count += 1
	return count

func _open_between_wave_draft(guaranteed_mythic: bool = false) -> void:
	var char_dict: Dictionary = GameData.get_selected_character()
	var current_char_id: String = str(char_dict.get("id", "gunner"))
	var hero_name: String = str(char_dict.get("name", "HERO"))

	var mythic_pool: Array[Dictionary] = []
	var hero_pool: Array[Dictionary] = []
	var priority_pool: Array[Dictionary] = []
	var general_pool: Array[Dictionary] = []

	for entry: Dictionary in GameData.UPGRADE_CATALOG:
		var uid: String = str(entry.get("id", ""))
		var inf_only: bool = bool(entry.get("infinite_only", false))
		if inf_only and not _is_infinite:
			continue
		var req_char: String = str(entry.get("char_id", ""))
		if req_char != "" and req_char != current_char_id:
			continue

		var max_stk: int = int(entry.get("max_stacks", 1))
		var cur_stk: int = _count_upgrade_stacks(uid)
		if cur_stk >= max_stk:
			continue

		var card_dict: Dictionary = entry.duplicate()
		if inf_only and max_stk > 1:
			card_dict["stack_info"] = "✦ MYTHIC STACK %d / %d ✦" % [cur_stk + 1, max_stk]
		elif inf_only:
			card_dict["stack_info"] = "✦ INFINITE RARE AUGMENT ✦"
		elif max_stk > 1:
			card_dict["stack_info"] = "STACK %d / %d" % [cur_stk + 1, max_stk]
		elif req_char != "":
			card_dict["stack_info"] = "★ %s EXCLUSIVE ★" % hero_name
		else:
			card_dict["stack_info"] = ""

		if inf_only:
			mythic_pool.append(card_dict)
		elif req_char != "":
			hero_pool.append(card_dict)
		elif uid in ["multi_shot", "mana_reactor", "ricochet_plus", "spell_amp", "orb_pad"]:
			priority_pool.append(card_dict)
		else:
			general_pool.append(card_dict)

	mythic_pool.shuffle()
	hero_pool.shuffle()
	priority_pool.shuffle()
	general_pool.shuffle()

	var choices: Array[Dictionary] = []
	var mythic_drawn: bool = false
	if _is_infinite and mythic_pool.size() > 0:
		var mythic_chance: float = minf(0.38 + float(current_wave) * 0.045, 0.78)
		if guaranteed_mythic or randf() < mythic_chance:
			choices.append(mythic_pool.pop_back())
			mythic_drawn = true

	if hero_pool.size() > 0 and choices.size() < 3:
		choices.append(hero_pool.pop_back())
	if priority_pool.size() > 0 and choices.size() < 3:
		choices.append(priority_pool.pop_back())

	var remainder: Array[Dictionary] = []
	remainder.append_array(hero_pool)
	remainder.append_array(priority_pool)
	remainder.append_array(general_pool)
	remainder.shuffle()

	for cand: Dictionary in remainder:
		if choices.size() >= 3:
			break
		choices.append(cand)

	if choices.size() < 3:
		for fallback_entry: Dictionary in GameData.UPGRADE_CATALOG:
			if choices.size() >= 3:
				break
			var f_uid: String = str(fallback_entry.get("id", ""))
			if f_uid in ["armor_hull", "mana_reactor", "twin_orb"]:
				var dup_f: Dictionary = fallback_entry.duplicate()
				dup_f["stack_info"] = "BONUS OVERCLOCK"
				choices.append(dup_f)

	GameFeel.reset_effects()
	if mythic_drawn:
		GameFeel.play_rare_upgrade()
	else:
		GameFeel.play_upgrade_open()
	get_tree().paused = true
	hud.call("present_upgrade_choices", choices)

func _on_upgrade_selected(upgrade_id: String) -> void:
	_installed_upgrades.append(upgrade_id)

	if upgrade_id.begins_with("mythic_"):
		GameFeel.play_rare_upgrade()
	else:
		GameFeel.play_upgrade_pick()
	player.call("apply_upgrade", upgrade_id)

	match upgrade_id:
		"twin_orb":
			_spawn_sub_orb(player.global_position + Vector2(0.0, -44.0), Vector2(-0.68, -0.73), -1.0)
		"mythic_tri_star_orbs":
			_sync_orb_upgrades(kinetic_orb)
			for sub_m: Node in orb_container.get_children():
				if is_instance_valid(sub_m):
					_sync_orb_upgrades(sub_m)
			_spawn_sub_orb(player.global_position + Vector2(-34.0, -44.0), Vector2(-0.68, -0.73), -1.0)
			_spawn_sub_orb(player.global_position + Vector2(34.0, -44.0), Vector2(0.68, -0.73), -1.0)
			var col_m: Color = kinetic_orb.call("get_tier_color")
			hud.call("update_orb_tier", int(kinetic_orb.get("bounce_tier")), col_m, 8)
		"magnetic", "pinball_wiz", "hypernova":
			_sync_orb_upgrades(kinetic_orb)
			for sub: Node in orb_container.get_children():
				if is_instance_valid(sub):
					_sync_orb_upgrades(sub)
			if upgrade_id == "pinball_wiz":
				for b_node: Node in bumper_container.get_children():
					b_node.set("wizard_mode", true)
			if upgrade_id == "hypernova":
				var new_cap: int = int(kinetic_orb.get("max_tier_cap"))
				var col: Color = kinetic_orb.call("get_tier_color")
				hud.call("update_orb_tier", int(kinetic_orb.get("bounce_tier")), col, new_cap)

	get_tree().paused = false
	hud.call("show_banner", "AUGMENT INSTALLED // NEXT WAVE!", Color(0.32, 1.0, 0.76, 1.0))
	wave_timer.start(1.15)

func _spawn_sub_orb(spawn_pos: Vector2, launch_dir: Vector2, duration_sec: float) -> void:
	if orb_scene == null:
		return
	if orb_container.get_child_count() >= MAX_SUB_ORBS:
		for existing: Node in orb_container.get_children():
			if is_instance_valid(existing) and float(existing.get("temp_lifetime")) > 0.0:
				existing.set("temp_lifetime", maxf(float(existing.get("temp_lifetime")), duration_sec if duration_sec > 0.0 else 10.0))
				if existing.has_method("force_max_overcharge"):
					existing.call("force_max_overcharge")
				return
		if duration_sec > 0.0:
			return
	var sub_orb: CharacterBody2D = orb_scene.instantiate() as CharacterBody2D
	orb_container.add_child(sub_orb)
	_sync_orb_upgrades(sub_orb)
	sub_orb.set("player_pellet_damage", _current_ball_hurt)
	sub_orb.call("configure_sub_orb", spawn_pos, launch_dir, duration_sec)
	_connect_if_needed(sub_orb, &"enemy_struck", _on_orb_enemy_struck)
	_connect_if_needed(sub_orb, &"bounce_tier_changed", _on_sub_orb_tier_changed)

func _on_sub_orb_tier_changed(tier: int, _spd: float) -> void:
	max_orb_tier = maxi(max_orb_tier, tier)

func _sync_orb_upgrades(orb_node: Node) -> void:
	if _installed_upgrades.has("mythic_tri_star_orbs"):
		orb_node.set("max_tier_cap", 8)
		orb_node.set("magnetic_homing", 2.4)
	else:
		orb_node.set("max_tier_cap", 7 if _installed_upgrades.has("hypernova") else 5)
		orb_node.set("magnetic_homing", 2.4 if _installed_upgrades.has("magnetic") else 0.0)
	orb_node.set("pinball_wizard", _installed_upgrades.has("pinball_wiz"))

func _bump_combo(amount: float) -> void:
	style_combo = clampf(style_combo + amount, 1.0, 5.0)
	_combo_timer = COMBO_DECAY_SECONDS
	hud.call("update_combo", style_combo, 1.0)

func _add_score(base_points: int) -> int:
	var final_pts: int = int(round(float(base_points) * style_combo))
	score += final_pts
	hud.call("update_score", score)
	return final_pts

func _trigger_victory() -> void:
	_run_active = false
	GameFeel.boss_music_mode = false
	player.set("controls_enabled", false)
	GameFeel.play_wave_banner(true)
	GameFeel.spawn_shockwave(player.global_position, 320.0, Color(0.28, 1.0, 0.78, 1.0), 0.60, 6.0)
	GameFeel.spawn_burst(player.global_position, Color(1.0, 0.90, 0.30, 1.0), 34, 1.35, "star")
	var recovered: float = float(player.get("total_hp_bounced_back"))
	var has_more_levels: bool = (GameData.selected_level_idx + 1) < GameData.LEVELS.size()
	hud.call("show_end_modal", true, has_more_levels, _current_sector_title, score, max_orb_tier, total_parries, recovered, _installed_upgrades.size())

func _on_player_died() -> void:
	_run_active = false
	_pending_spawns.clear()
	GameFeel.boss_music_mode = false
	hud.call("hide_boss_bar")
	var recovered: float = float(player.get("total_hp_bounced_back"))
	if _is_infinite:
		var w_reached: int = maxi(1, current_wave)
		GameData.record_infinite_stats(w_reached, score)
		hud.call("show_end_modal", false, false, _current_sector_title, score, max_orb_tier, total_parries, recovered, _installed_upgrades.size(), w_reached, GameData.infinite_best_wave)
	else:
		hud.call("show_end_modal", false, false, _current_sector_title, score, max_orb_tier, total_parries, recovered, _installed_upgrades.size())

func _update_camera_follow(delta: float, snap_now: bool = false) -> void:
	if not is_instance_valid(main_camera) or not is_instance_valid(player):
		return
	var vp_size: Vector2 = get_viewport_rect().size
	if vp_size.x <= 1.0 or vp_size.y <= 1.0:
		vp_size = Vector2(1280.0, 720.0)
	var zoom_val: float = maxf(GameFeel.base_camera_zoom, 1.0)
	var half_view: Vector2 = (vp_size * 0.5) / zoom_val
	var max_cam_x: float = maxf(0.0, (ARENA_HALF_W + CAMERA_ARENA_MARGIN_X) - half_view.x)
	var max_cam_y: float = maxf(0.0, (ARENA_HALF_H + CAMERA_ARENA_MARGIN_Y) - half_view.y)

	var aim_vec: Vector2 = player.get("_aim_dir")
	var vel_lead: Vector2 = player.velocity * CAMERA_VEL_LEAD
	if vel_lead.length_squared() > 576.0:
		vel_lead = vel_lead.normalized() * 24.0
	var desired: Vector2 = player.global_position + aim_vec * CAMERA_AIM_LEAD + vel_lead
	desired.x = clampf(desired.x, -max_cam_x, max_cam_x)
	desired.y = clampf(desired.y, -max_cam_y, max_cam_y)

	if snap_now or delta <= 0.0:
		_camera_pos = desired
	else:
		var blend: float = clampf(1.0 - exp(-CAMERA_FOLLOW_SPEED * delta), 0.0, 1.0)
		_camera_pos = _camera_pos.lerp(desired, blend)
	main_camera.position = _camera_pos

func _process(delta: float) -> void:
	if not get_tree().paused:
		_update_camera_follow(delta, false)
		_decor_clock += delta
		if _brazier_frames.size() >= 2:
			var f_idx: int = int(_decor_clock * 6.5) % 2
			for b_idx: int in range(_brazier_sprites.size()):
				var spr: Sprite2D = _brazier_sprites[b_idx]
				if is_instance_valid(spr):
					spr.texture = _brazier_frames[(f_idx + b_idx) % 2]

		if _run_active and _pending_spawns.size() > 0:
			_reinforce_timer -= delta
			if _reinforce_timer <= 0.0 and enemy_container.get_child_count() < 12:
				_reinforce_timer = 0.95
				var next_arch: int = _pending_spawns.pop_front()
				var wave_diff_r: int = _get_campaign_wave_diff()
				_spawn_enemy_at(next_arch, _pick_safe_spawn_point(), wave_diff_r)

		if _run_active and _combo_timer > 0.0:
			_combo_timer = maxf(0.0, _combo_timer - delta)
			if _combo_timer <= 0.0:
				style_combo = 1.0
			hud.call("update_combo", style_combo, _combo_timer / COMBO_DECAY_SECONDS)

		_arena_redraw_cd -= delta
		if _arena_redraw_cd <= 0.0:
			_arena_redraw_cd = 0.065
			queue_redraw()

func _draw() -> void:
	var arena_rect: Rect2 = Rect2(-ARENA_HALF_W, -ARENA_HALF_H, ARENA_HALF_W * 2.0, ARENA_HALF_H * 2.0)
	var outer_wall: Rect2 = arena_rect.grow(18.0)

	var wall_fill: Color = Color(0.11, 0.13, 0.21, 1.0)
	if _current_biome_idx == 1:
		wall_fill = Color(0.22, 0.10, 0.08, 1.0)
	elif _current_biome_idx == 2:
		wall_fill = Color(0.10, 0.20, 0.30, 1.0)
	elif _current_biome_idx == 3:
		wall_fill = Color(0.16, 0.09, 0.26, 1.0)
	elif _current_biome_idx == 4:
		wall_fill = Color(0.08, 0.22, 0.16, 1.0)
	elif _current_biome_idx == 5:
		wall_fill = Color(0.24, 0.16, 0.08, 1.0)
	elif _current_biome_idx == 6:
		wall_fill = Color(0.22, 0.08, 0.24, 1.0)
	elif _current_biome_idx == 7:
		wall_fill = Color(0.12, 0.22, 0.07, 1.0)
	elif _current_biome_idx == 8:
		wall_fill = Color(0.24, 0.08, 0.14, 1.0)
	elif _current_biome_idx == 9:
		wall_fill = Color(0.26, 0.14, 0.05, 1.0)
	elif _current_biome_idx == 10:
		wall_fill = Color(0.15, 0.12, 0.26, 1.0)
	elif _current_biome_idx == 11:
		wall_fill = Color(0.06, 0.20, 0.22, 1.0)
	elif _current_biome_idx == 12:
		wall_fill = Color(0.22, 0.08, 0.26, 1.0)

	draw_rect(outer_wall, wall_fill, false, 18.0)
	draw_rect(arena_rect.grow(18.0), Color(0.04, 0.03, 0.08, 1.0), false, 4.0)

	var orb_col: Color = kinetic_orb.call("get_tier_color") if is_instance_valid(kinetic_orb) else _current_sector_accent
	draw_rect(arena_rect.grow(4.0), Color(orb_col.r, orb_col.g, orb_col.b, 0.24), false, 8.0)
	draw_rect(arena_rect, Color(orb_col.r, orb_col.g, orb_col.b, 0.95), false, 4.0)

	var rivet_col: Color = _current_sector_accent.darkened(0.35)
	var rx: float = -ARENA_HALF_W + 24.0
	while rx <= ARENA_HALF_W - 24.0:
		draw_rect(Rect2(rx - 2.0, -ARENA_HALF_H - 12.0, 4.0, 4.0), rivet_col, true)
		draw_rect(Rect2(rx - 2.0, ARENA_HALF_H + 8.0, 4.0, 4.0), rivet_col, true)
		rx += 64.0

	var ry: float = -ARENA_HALF_H + 24.0
	while ry <= ARENA_HALF_H - 24.0:
		draw_rect(Rect2(-ARENA_HALF_W - 12.0, ry - 2.0, 4.0, 4.0), rivet_col, true)
		draw_rect(Rect2(ARENA_HALF_W + 8.0, ry - 2.0, 4.0, 4.0), rivet_col, true)
		ry += 64.0

	var flicker: float = 0.12 + 0.05 * sin(_decor_clock * 9.0)
	for spr: Sprite2D in _brazier_sprites:
		if is_instance_valid(spr):
			draw_circle(spr.position, 44.0, Color(_current_sector_accent.r, _current_sector_accent.g, _current_sector_accent.b, flicker))
