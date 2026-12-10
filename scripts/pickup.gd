extends Area2D

signal collected(kind: int, world_pos: Vector2)

enum Kind {
	HEART = 0,
	BATTERY = 1,
	GEM = 2,
	MANA_POTION = 3
}

@onready var collision_shape: CollisionShape2D = $CollisionShape2D
@onready var shadow_sprite: Sprite2D = $ShadowSprite
@onready var item_sprite: Sprite2D = $ItemSprite

var pickup_kind: int = Kind.GEM
var _scatter_vel: Vector2 = Vector2.ZERO
var _bob_clock: float = 0.0
var _life_left: float = 11.5
var _collected_flag: bool = false

func _ready() -> void:
	add_to_group("pickups")
	collision_layer = 0
	collision_mask = 2
	monitoring = true
	monitorable = false

	if collision_shape.shape == null:
		var circle: CircleShape2D = CircleShape2D.new()
		circle.radius = 16.0
		collision_shape.shape = circle

	if not body_entered.is_connected(_on_body_entered):
		body_entered.connect(_on_body_entered)

	shadow_sprite.texture = PixelArt.get_shadow_tex(12)
	shadow_sprite.position = Vector2(0.0, 9.0)
	_apply_kind_visual()

func setup_pickup(kind_id: int, spawn_pos: Vector2) -> void:
	pickup_kind = clampi(kind_id, 0, 3)
	global_position = spawn_pos
	var ang: float = randf() * TAU
	_scatter_vel = Vector2.from_angle(ang) * randf_range(95.0, 175.0)
	_bob_clock = randf() * TAU
	if is_node_ready():
		_apply_kind_visual()

func _apply_kind_visual() -> void:
	if item_sprite != null:
		item_sprite.texture = PixelArt.get_pickup_tex(pickup_kind)

func _physics_process(delta: float) -> void:
	if _collected_flag:
		return

	_life_left -= delta
	if _life_left <= 0.0:
		queue_free()
		return

	_bob_clock += delta * 6.5
	item_sprite.position.y = roundf(sin(_bob_clock) * 3.5) - 2.0

	if _life_left < 2.6:
		visible = int(_life_left * 14.0) % 2 == 0

	_scatter_vel = _scatter_vel.move_toward(Vector2.ZERO, 380.0 * delta)
	var players: Array[Node] = get_tree().get_nodes_in_group("player")
	if players.size() > 0:
		var p_node: Node2D = players[0] as Node2D
		if is_instance_valid(p_node):
			var magnet_radius: float = 175.0 if bool(p_node.get("upg_magnetic")) else 115.0
			var to_p: Vector2 = p_node.global_position - global_position
			var dist: float = to_p.length()
			if dist < 20.0:
				_collect(p_node)
				return
			if dist < magnet_radius:
				var pull_spd: float = lerpf(480.0, 185.0, dist / magnet_radius)
				global_position += (to_p / maxf(dist, 0.001)) * pull_spd * delta

	global_position += _scatter_vel * delta
	global_position.x = clampf(global_position.x, -555.0, 555.0)
	global_position.y = clampf(global_position.y, -275.0, 275.0)

func _on_body_entered(body: Node2D) -> void:
	if _collected_flag or body == null:
		return
	if body.is_in_group("player"):
		_collect(body)

func _collect(player_node: Node2D) -> void:
	if _collected_flag:
		return
	_collected_flag = true
	GameFeel.play_pickup(pickup_kind)

	match pickup_kind:
		Kind.HEART:
			if player_node.has_method("bank_repair_pickup"):
				player_node.call("bank_repair_pickup", 8.0)
			elif player_node.has_method("heal_direct"):
				player_node.call("heal_direct", 6.0)
			GameFeel.spawn_burst(global_position, Color(0.35, 1.0, 0.68, 1.0), 12, 0.85, "plus")
		Kind.BATTERY:
			if player_node.has_method("add_overcharge"):
				player_node.call("add_overcharge", 32.0)
			GameFeel.spawn_burst(global_position, Color(0.26, 0.96, 1.0, 1.0), 12, 0.85, "star")
			GameFeel.spawn_floating_text(global_position, "+32% CHARGE", Color(0.28, 0.96, 1.0, 1.0), 15)
		Kind.MANA_POTION:
			if player_node.has_method("restore_mp"):
				player_node.call("restore_mp", 38.0)
			GameFeel.spawn_burst(global_position, Color(0.28, 0.62, 1.0, 1.0), 14, 0.90, "star")
			GameFeel.spawn_floating_text(global_position, "+38 MP", Color(0.42, 0.78, 1.0, 1.0), 15)
		Kind.GEM:
			if player_node.has_method("restore_mp"):
				player_node.call("restore_mp", 10.0)
			GameFeel.spawn_burst(global_position, Color(1.0, 0.88, 0.26, 1.0), 12, 0.85, "star")
			GameFeel.spawn_floating_text(global_position, "+10 MP", Color(1.0, 0.90, 0.36, 1.0), 13)

	collected.emit(pickup_kind, global_position)
	queue_free()
