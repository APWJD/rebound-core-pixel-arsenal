extends StaticBody2D

signal bumper_triggered(world_pos: Vector2)

const BUMPER_RADIUS: float = 26.0
const BASE_SHOCKWAVE_RADIUS: float = 108.0
const BASE_SHOCKWAVE_DAMAGE: float = 20.0

@onready var collision_shape: CollisionShape2D = $CollisionShape2D
@onready var shadow_sprite: Sprite2D = $ShadowSprite
@onready var bumper_sprite: Sprite2D = $BumperSprite
@onready var hit_burst_particles: CPUParticles2D = $HitBurstParticles

var wizard_mode: bool = false
var _pulse_phase: float = 0.0
var _lit_timer: float = 0.0
var _bump_tween: Tween = null
var _idle_tex: ImageTexture = null
var _lit_tex: ImageTexture = null

func _ready() -> void:
	add_to_group("bumpers")
	collision_layer = 1
	collision_mask = 0

	if collision_shape.shape == null:
		var circle: CircleShape2D = CircleShape2D.new()
		circle.radius = BUMPER_RADIUS
		collision_shape.shape = circle

	_idle_tex = PixelArt.get_bumper_tex(false)
	_lit_tex = PixelArt.get_bumper_tex(true)
	shadow_sprite.texture = PixelArt.get_shadow_tex(24)
	shadow_sprite.position = Vector2(0.0, 16.0)
	bumper_sprite.texture = _idle_tex
	_configure_particles()

func _configure_particles() -> void:
	var add_mat: CanvasItemMaterial = CanvasItemMaterial.new()
	add_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	hit_burst_particles.material = add_mat
	hit_burst_particles.texture = PixelArt.get_particle_tex("star")
	hit_burst_particles.amount = 16
	hit_burst_particles.lifetime = 0.36
	hit_burst_particles.one_shot = true
	hit_burst_particles.explosiveness = 0.95
	hit_burst_particles.emitting = false
	hit_burst_particles.emission_shape = CPUParticles2D.EMISSION_SHAPE_SPHERE
	hit_burst_particles.emission_sphere_radius = BUMPER_RADIUS * 0.65
	hit_burst_particles.spread = 180.0
	hit_burst_particles.gravity = Vector2.ZERO
	hit_burst_particles.initial_velocity_min = 110.0
	hit_burst_particles.initial_velocity_max = 260.0
	hit_burst_particles.damping_min = 200.0
	hit_burst_particles.damping_max = 320.0
	hit_burst_particles.scale_amount_min = 0.8
	hit_burst_particles.scale_amount_max = 1.4
	hit_burst_particles.color = Color(1.0, 0.88, 0.28, 1.0)

func _process(delta: float) -> void:
	_pulse_phase = fmod(_pulse_phase + delta * 3.0, TAU)
	if _lit_timer > 0.0:
		_lit_timer -= delta
		bumper_sprite.texture = _lit_tex
	else:
		bumper_sprite.texture = _idle_tex
	queue_redraw()

func trigger_bump(_impact_point: Vector2) -> void:
	_lit_timer = 0.22
	bumper_sprite.texture = _lit_tex

	if _bump_tween != null and _bump_tween.is_valid():
		_bump_tween.kill()
	bumper_sprite.scale = Vector2(1.36, 1.36)
	_bump_tween = create_tween()
	_bump_tween.tween_property(bumper_sprite, "scale", Vector2.ONE, 0.30).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)

	hit_burst_particles.restart()
	hit_burst_particles.emitting = true
	var radius: float = BASE_SHOCKWAVE_RADIUS * (1.35 if wizard_mode else 1.0)
	var ring_col: Color = Color(0.35, 1.0, 0.72, 0.95) if wizard_mode else Color(1.0, 0.86, 0.25, 0.92)
	GameFeel.spawn_shockwave(global_position, radius, ring_col, 0.28, 4.0)
	GameFeel.add_shake(0.06, 0.005)
	_zap_nearby_enemies(radius)
	bumper_triggered.emit(global_position)

func _zap_nearby_enemies(radius: float) -> void:
	var dmg: float = BASE_SHOCKWAVE_DAMAGE * (1.85 if wizard_mode else 1.0)
	var enemies: Array[Node] = get_tree().get_nodes_in_group("enemies")
	for node: Node in enemies:
		if not is_instance_valid(node):
			continue
		var enemy_body: Node2D = node as Node2D
		if enemy_body == null:
			continue
		var offset: Vector2 = enemy_body.global_position - global_position
		var dist: float = offset.length()
		if dist <= radius and enemy_body.has_method("take_kinetic_hit"):
			var push_dir: Vector2 = offset.normalized() if dist > 0.01 else Vector2.UP
			enemy_body.call("take_kinetic_hit", dmg, push_dir * 440.0, 3 if wizard_mode else 2, false)

func _draw() -> void:
	var idle_pulse: float = 0.5 + 0.5 * sin(_pulse_phase)
	var base_col: Color = Color(0.28, 1.0, 0.75, 0.38) if wizard_mode else Color(0.22, 0.85, 1.0, 0.32)
	var draw_col: Color = base_col.lerp(Color(1.0, 0.92, 0.30, 0.90), 1.0 if _lit_timer > 0.0 else 0.0)
	draw_arc(Vector2.ZERO, roundf(BUMPER_RADIUS + 4.0 + idle_pulse * 3.0), 0.0, TAU, 16, draw_col, 2.0, false)
