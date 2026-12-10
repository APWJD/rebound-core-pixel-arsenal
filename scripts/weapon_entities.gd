extends Node

const MAX_ACTIVE_PLAYER_PROJS: int = 44

var _shared_bullet_shape: CircleShape2D = null
var _shared_molotov_shape: CircleShape2D = null
var _shared_trail_curve: Curve = null
var _shared_add_mat: CanvasItemMaterial = null

var _cache_frame_enemies: int = -1
var _cached_enemies: Array[Node] = []
var _cache_frame_orbs: int = -1
var _cached_orbs: Array[Node] = []
var _cache_frame_bolts: int = -1
var _cached_hostile_bolts: Array[Node] = []

func get_shared_bullet_shape() -> CircleShape2D:
	if _shared_bullet_shape == null:
		_shared_bullet_shape = CircleShape2D.new()
		_shared_bullet_shape.radius = 6.0
	return _shared_bullet_shape

func get_shared_molotov_shape() -> CircleShape2D:
	if _shared_molotov_shape == null:
		_shared_molotov_shape = CircleShape2D.new()
		_shared_molotov_shape.radius = 8.0
	return _shared_molotov_shape

func get_shared_trail_curve() -> Curve:
	if _shared_trail_curve == null:
		_shared_trail_curve = Curve.new()
		_shared_trail_curve.add_point(Vector2(0.0, 0.0))
		_shared_trail_curve.add_point(Vector2(1.0, 1.0))
	return _shared_trail_curve

func get_shared_add_mat() -> CanvasItemMaterial:
	if _shared_add_mat == null:
		_shared_add_mat = CanvasItemMaterial.new()
		_shared_add_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	return _shared_add_mat

func get_cached_enemies(tree: SceneTree) -> Array[Node]:
	var f: int = Engine.get_physics_frames()
	if _cache_frame_enemies != f:
		_cache_frame_enemies = f
		_cached_enemies = tree.get_nodes_in_group("enemies")
	return _cached_enemies

func get_cached_orbs(tree: SceneTree) -> Array[Node]:
	var f: int = Engine.get_physics_frames()
	if _cache_frame_orbs != f:
		_cache_frame_orbs = f
		_cached_orbs = tree.get_nodes_in_group("kinetic_orb")
	return _cached_orbs

func get_cached_hostile_bolts(tree: SceneTree) -> Array[Node]:
	var f: int = Engine.get_physics_frames()
	if _cache_frame_bolts != f:
		_cache_frame_bolts = f
		_cached_hostile_bolts = tree.get_nodes_in_group("hostile_bolts")
	return _cached_hostile_bolts

func _trim_player_projs(parent_node: Node) -> void:
	if parent_node == null:
		return
	while parent_node.get_child_count() >= MAX_ACTIVE_PLAYER_PROJS:
		var oldest: Node = parent_node.get_child(0)
		parent_node.remove_child(oldest)
		oldest.queue_free()

class RicochetBullet extends CharacterBody2D:
	var owner_player: Node2D = null
	var proj_parent: Node = null
	var current_damage: float = 16.0
	var speed: float = 820.0
	var max_bounces: int = 3
	var bounce_dmg_mult: float = 1.38
	var homing_strength: float = 0.0
	var aftershock_enabled: bool = false
	var split_on_bounce: bool = false
	var pierce_left: int = 0
	var bounce_mp_refund: float = 0.0
	var _pierced_ids: Dictionary = {}
	var _bounces: int = 0
	var _life: float = 2.4
	var _sprite: Sprite2D = null
	var _trail: Line2D = null
	var _last_trail_pos: Vector2 = Vector2(99999.0, 99999.0)

	func _ready() -> void:
		collision_layer = 0
		collision_mask = 5
		var shape_node: CollisionShape2D = CollisionShape2D.new()
		shape_node.shape = WeaponEntities.get_shared_bullet_shape()
		add_child(shape_node)

		_trail = Line2D.new()
		_trail.top_level = true
		_trail.global_position = Vector2.ZERO
		_trail.width = 5.0
		_trail.default_color = Color(0.28, 0.96, 1.0, 0.72)
		_trail.width_curve = WeaponEntities.get_shared_trail_curve()
		_trail.material = WeaponEntities.get_shared_add_mat()
		add_child(_trail)

		_sprite = Sprite2D.new()
		_sprite.texture = PixelArt.get_projectile_tex("bullet")
		_sprite.rotation = velocity.angle()
		add_child(_sprite)

	func _physics_process(delta: float) -> void:
		_life -= delta
		if _life <= 0.0:
			queue_free()
			return

		var tree: SceneTree = get_tree()
		if homing_strength > 0.01 and velocity.length_squared() > 1.0:
			var cur_dir: Vector2 = velocity.normalized()
			var best_dir: Vector2 = cur_dir
			var best_score: float = 0.25
			for en: Node in WeaponEntities.get_cached_enemies(tree):
				if not is_instance_valid(en):
					continue
				var en2d: Node2D = en as Node2D
				var offset: Vector2 = en2d.global_position - global_position
				var dist_sq: float = offset.length_squared()
				if dist_sq > 64.0 and dist_sq < 115600.0:
					var d_to: Vector2 = offset / sqrt(dist_sq)
					var sc: float = cur_dir.dot(d_to)
					if sc > best_score:
						best_score = sc
						best_dir = d_to
			if best_dir != cur_dir:
				velocity = cur_dir.slerp(best_dir, clampf(homing_strength * delta, 0.0, 1.0)).normalized() * speed
				_sprite.rotation = velocity.angle()

		for orb_n: Node in WeaponEntities.get_cached_orbs(tree):
			if is_instance_valid(orb_n):
				var orb2d: Node2D = orb_n as Node2D
				if orb2d.global_position.distance_squared_to(global_position) <= 400.0 and orb_n.has_method("repulse_smash"):
					orb_n.call("repulse_smash", velocity.normalized(), 1)
					GameFeel.spawn_burst(global_position, Color(0.28, 0.96, 1.0, 1.0), 8, 0.9, "star")
					queue_free()
					return

		for bolt_n: Node in WeaponEntities.get_cached_hostile_bolts(tree):
			if is_instance_valid(bolt_n) and not bool(bolt_n.get("is_boss_bolt")):
				var b2d: Node2D = bolt_n as Node2D
				if b2d.global_position.distance_squared_to(global_position) <= 324.0 and bolt_n.has_method("deflect"):
					var parried: bool = bool(bolt_n.call("deflect", velocity.normalized(), 2, aftershock_enabled, homing_strength))
					if parried and is_instance_valid(owner_player) and owner_player.has_method("notify_remote_parry"):
						owner_player.call("notify_remote_parry", b2d.global_position)
					queue_free()
					return

		var col: KinematicCollision2D = move_and_collide(velocity * delta)
		if col != null:
			var collider: Object = col.get_collider()
			var hit_pos: Vector2 = col.get_position()
			var normal: Vector2 = col.get_normal()

			if collider != null and collider.is_in_group("enemies") and collider.has_method("take_kinetic_hit"):
				var cid_i: int = collider.get_instance_id()
				if _pierced_ids.has(cid_i):
					global_position += velocity.normalized() * 18.0
				else:
					var tier_eq: int = clampi(1 + _bounces, 1, 6)
					var killed: bool = bool(collider.call("take_kinetic_hit", current_damage, velocity.normalized() * (280.0 + float(_bounces) * 90.0), tier_eq, _bounces >= 2))
					GameFeel.play_enemy_hit(tier_eq, killed)
					GameFeel.spawn_burst(hit_pos, Color(1.0, 0.88, 0.28, 1.0), 12, 0.9, "chunk")
					if is_instance_valid(owner_player) and owner_player.has_method("notify_weapon_hit"):
						owner_player.call("notify_weapon_hit", hit_pos, current_damage, killed)
					if killed and aftershock_enabled:
						_trigger_aftershock(hit_pos)
					if pierce_left > 0:
						pierce_left -= 1
						_pierced_ids[cid_i] = true
						global_position = hit_pos + velocity.normalized() * 24.0
					else:
						queue_free()
						return

			elif collider != null:
				if collider.has_method("trigger_bump"):
					collider.call("trigger_bump", hit_pos)
					_bounces = maxi(0, _bounces - 1)

				if _bounces < max_bounces:
					_bounces += 1
					if bounce_mp_refund > 0.0 and is_instance_valid(owner_player) and owner_player.has_method("restore_mp"):
						owner_player.call("restore_mp", bounce_mp_refund)
					speed = minf(speed * 1.12, 1320.0)
					current_damage *= bounce_dmg_mult
					var bounced_dir: Vector2 = velocity.bounce(normal).normalized()
					velocity = bounced_dir * speed
					_sprite.rotation = velocity.angle()
					_trail.default_color = Color(1.0, 0.86, 0.24, 0.85) if _bounces == 1 else Color(1.0, 0.34, 0.76, 0.90)
					GameFeel.play_gun_shot(_bounces)
					GameFeel.spawn_burst(hit_pos, _trail.default_color, 7, 0.75, "star")

					if split_on_bounce and is_instance_valid(proj_parent) and proj_parent.get_child_count() < WeaponEntities.MAX_ACTIVE_PLAYER_PROJS:
						split_on_bounce = false
						var split_b: RicochetBullet = RicochetBullet.new()
						split_b.global_position = hit_pos + bounced_dir * 8.0
						split_b.owner_player = owner_player
						split_b.proj_parent = proj_parent
						split_b.current_damage = current_damage * 0.78
						split_b.speed = speed
						split_b.max_bounces = maxi(1, max_bounces - 1)
						split_b.bounce_dmg_mult = bounce_dmg_mult
						split_b.homing_strength = homing_strength
						split_b.aftershock_enabled = aftershock_enabled
						split_b.split_on_bounce = false
						split_b.pierce_left = pierce_left
						split_b.bounce_mp_refund = 0.0
						split_b.velocity = bounced_dir.rotated(0.24) * speed
						proj_parent.add_child(split_b)
						velocity = bounced_dir.rotated(-0.18) * speed
						_sprite.rotation = velocity.angle()
				else:
					GameFeel.spawn_burst(hit_pos, Color(0.7, 0.88, 1.0, 0.8), 6, 0.6, "chunk")
					queue_free()
					return

		if _last_trail_pos.distance_squared_to(global_position) >= 36.0:
			_last_trail_pos = global_position
			_trail.add_point(global_position.round())
			while _trail.get_point_count() > 7:
				_trail.remove_point(0)

	func _trigger_aftershock(center: Vector2) -> void:
		GameFeel.play_explosion()
		GameFeel.spawn_shockwave(center, 88.0, Color(1.0, 0.76, 0.24, 0.95), 0.24, 4.0)
		for en: Node in WeaponEntities.get_cached_enemies(get_tree()):
			if is_instance_valid(en):
				var en2d: Node2D = en as Node2D
				if en2d.global_position.distance_squared_to(center) <= 7744.0 and en.has_method("take_kinetic_hit"):
					var push: Vector2 = (en2d.global_position - center).normalized() * 380.0
					en.call("take_kinetic_hit", 26.0, push, 2, true)


class CrescentWaveProj extends CharacterBody2D:
	var owner_player: Node2D = null
	var current_damage: float = 22.0
	var speed: float = 690.0
	var max_bounces: int = 1
	var bounce_dmg_mult: float = 1.25
	var aftershock_enabled: bool = false
	var scale_mult: float = 1.0
	var _bounces: int = 0
	var _life: float = 1.55
	var _hit_enemies: Dictionary = {}
	var _sprite: Sprite2D = null
	var _trail: Line2D = null
	var _last_trail_pos: Vector2 = Vector2(99999.0, 99999.0)

	func _ready() -> void:
		collision_layer = 0
		collision_mask = 1
		var shape_node: CollisionShape2D = CollisionShape2D.new()
		var circle: CircleShape2D = CircleShape2D.new()
		circle.radius = 12.0 * scale_mult
		shape_node.shape = circle
		add_child(shape_node)

		var add_mat: CanvasItemMaterial = WeaponEntities.get_shared_add_mat()

		_trail = Line2D.new()
		_trail.top_level = true
		_trail.global_position = Vector2.ZERO
		_trail.width = 10.0 * scale_mult
		_trail.default_color = Color(0.76, 0.44, 1.0, 0.65)
		_trail.width_curve = WeaponEntities.get_shared_trail_curve()
		_trail.material = add_mat
		add_child(_trail)

		_sprite = Sprite2D.new()
		_sprite.texture = PixelArt.get_projectile_tex("crescent_wave")
		_sprite.scale = Vector2(scale_mult, scale_mult)
		_sprite.material = add_mat
		_sprite.rotation = velocity.angle()
		add_child(_sprite)

	func _physics_process(delta: float) -> void:
		_life -= delta
		if _life <= 0.0:
			queue_free()
			return

		var tree: SceneTree = get_tree()
		var hit_r: float = 28.0 * scale_mult
		var hit_r_sq: float = hit_r * hit_r
		var en_hit_r_sq: float = (hit_r + 12.0) * (hit_r + 12.0)
		for orb_n: Node in WeaponEntities.get_cached_orbs(tree):
			if is_instance_valid(orb_n):
				var orb2d: Node2D = orb_n as Node2D
				if orb2d.global_position.distance_squared_to(global_position) <= hit_r_sq and orb_n.has_method("repulse_smash"):
					orb_n.call("repulse_smash", velocity.normalized(), 2)
					GameFeel.spawn_burst(global_position, Color(0.82, 0.50, 1.0, 1.0), 12, 0.95, "star")

		for bolt_n: Node in WeaponEntities.get_cached_hostile_bolts(tree):
			if is_instance_valid(bolt_n) and not bool(bolt_n.get("is_boss_bolt")):
				var b2d: Node2D = bolt_n as Node2D
				if b2d.global_position.distance_squared_to(global_position) <= hit_r_sq and bolt_n.has_method("deflect"):
					var parried: bool = bool(bolt_n.call("deflect", velocity.normalized(), 3, aftershock_enabled, 1.2))
					if parried and is_instance_valid(owner_player) and owner_player.has_method("notify_remote_parry"):
						owner_player.call("notify_remote_parry", b2d.global_position)

		for en: Node in WeaponEntities.get_cached_enemies(tree):
			if is_instance_valid(en) and en.has_method("take_kinetic_hit"):
				var eid: int = en.get_instance_id()
				if not _hit_enemies.has(eid):
					var en2d: Node2D = en as Node2D
					if en2d.global_position.distance_squared_to(global_position) <= en_hit_r_sq:
						_hit_enemies[eid] = true
						var killed: bool = bool(en.call("take_kinetic_hit", current_damage, velocity.normalized() * 440.0, 3, true))
						GameFeel.play_enemy_hit(3, killed)
						GameFeel.spawn_burst(en2d.global_position, Color(0.84, 0.52, 1.0, 1.0), 12, 0.9, "star")
						if is_instance_valid(owner_player) and owner_player.has_method("notify_weapon_hit"):
							owner_player.call("notify_weapon_hit", en2d.global_position, current_damage, killed)

		var col: KinematicCollision2D = move_and_collide(velocity * delta)
		if col != null:
			var collider: Object = col.get_collider()
			var hit_pos: Vector2 = col.get_position()
			var normal: Vector2 = col.get_normal()
			if collider != null and collider.has_method("trigger_bump"):
				collider.call("trigger_bump", hit_pos)
			if _bounces < max_bounces:
				_bounces += 1
				_hit_enemies.clear()
				speed = minf(speed * 1.10, 1180.0)
				current_damage *= bounce_dmg_mult
				velocity = velocity.bounce(normal).normalized() * speed
				_sprite.rotation = velocity.angle()
				GameFeel.play_bounce(2 + _bounces, false)
				GameFeel.spawn_burst(hit_pos, Color(0.84, 0.52, 1.0, 1.0), 8, 0.8, "star")
			else:
				GameFeel.spawn_burst(hit_pos, Color(0.84, 0.52, 1.0, 0.8), 8, 0.7, "chunk")
				queue_free()
				return

		if _last_trail_pos.distance_squared_to(global_position) >= 36.0:
			_last_trail_pos = global_position
			_trail.add_point(global_position.round())
			while _trail.get_point_count() > 7:
				_trail.remove_point(0)


class RefractionLaserFx extends Node2D:
	var points: PackedVector2Array = PackedVector2Array()
	var beam_color: Color = Color(0.36, 1.0, 0.82, 1.0)
	var duration: float = 0.22
	var _elapsed: float = 0.0

	func _ready() -> void:
		z_index = 18
		material = WeaponEntities.get_shared_add_mat()

	func _process(delta: float) -> void:
		_elapsed += delta
		if _elapsed >= duration:
			queue_free()
			return
		queue_redraw()

	func _draw() -> void:
		if points.size() < 2:
			return
		var t: float = 1.0 - clampf(_elapsed / maxf(duration, 0.001), 0.0, 1.0)
		var outer_w: float = maxf(2.0, roundf(14.0 * t))
		var inner_w: float = maxf(1.0, roundf(5.0 * t))
		var outer_c: Color = Color(beam_color.r, beam_color.g, beam_color.b, 0.65 * t)
		var core_c: Color = Color(1.0, 1.0, 1.0, 0.95 * t)

		for idx: int in range(points.size() - 1):
			var a: Vector2 = to_local(points[idx]).round()
			var b: Vector2 = to_local(points[idx + 1]).round()
			draw_line(a, b, outer_c, outer_w, false)
			draw_line(a, b, core_c, inner_w, false)
			draw_circle(b, outer_w * 0.6, outer_c)


class ChainGrappleHook extends Node2D:
	var owner_player: Node2D = null
	var hook_dir: Vector2 = Vector2.RIGHT
	var max_range: float = 360.0
	var base_damage: float = 34.0
	var aftershock_enabled: bool = false
	var whiplash_slam: bool = false
	var side_harpoon: bool = false
	var _claw_pos: Vector2 = Vector2.ZERO
	var _traveled: float = 0.0
	var _retracting: bool = false
	var _claw_sprite: Sprite2D = null

	func _ready() -> void:
		z_index = 16
		_claw_pos = global_position
		_claw_sprite = Sprite2D.new()
		_claw_sprite.texture = PixelArt.get_projectile_tex("hook_claw")
		_claw_sprite.rotation = hook_dir.angle()
		if side_harpoon:
			_claw_sprite.scale = Vector2(0.82, 0.82)
		add_child(_claw_sprite)

	func _trigger_whiplash(at_pos: Vector2) -> void:
		if not whiplash_slam or not is_instance_valid(owner_player):
			return
		GameFeel.spawn_shockwave(at_pos, 130.0, Color(1.0, 0.88, 0.24, 0.95), 0.25, 4.5)
		GameFeel.spawn_burst(at_pos, Color(1.0, 0.88, 0.28, 1.0), 14, 1.0, "star")
		if owner_player.has_method("restore_mp"):
			owner_player.call("restore_mp", 8.0)
		if owner_player.has_method("reduce_weapon_cooldown"):
			owner_player.call("reduce_weapon_cooldown", 0.50)
		for en: Node in WeaponEntities.get_cached_enemies(get_tree()):
			if is_instance_valid(en) and en.has_method("take_kinetic_hit"):
				var en2d: Node2D = en as Node2D
				if en2d.global_position.distance_squared_to(at_pos) <= 16900.0:
					var push: Vector2 = (en2d.global_position - at_pos).normalized() * 380.0
					en.call("take_kinetic_hit", 30.0, push, 3, true)

	func _physics_process(delta: float) -> void:
		if not is_instance_valid(owner_player):
			queue_free()
			return

		if _retracting:
			var to_owner: Vector2 = owner_player.global_position - _claw_pos
			if to_owner.length_squared() <= 676.0:
				queue_free()
				return
			_claw_pos += to_owner.normalized() * 1450.0 * delta
			_claw_sprite.global_position = _claw_pos.round()
			queue_redraw()
			return

		var step_dist: float = 1260.0 * delta
		var next_pos: Vector2 = _claw_pos + hook_dir * step_dist
		_traveled += step_dist
		var tree: SceneTree = get_tree()

		for pk: Node in tree.get_nodes_in_group("pickups"):
			if is_instance_valid(pk):
				var pk2d: Node2D = pk as Node2D
				if pk2d.global_position.distance_squared_to(next_pos) <= 900.0:
					pk2d.global_position = owner_player.global_position

		for bolt_n: Node in WeaponEntities.get_cached_hostile_bolts(tree):
			if is_instance_valid(bolt_n) and not bool(bolt_n.get("is_boss_bolt")):
				var b2d: Node2D = bolt_n as Node2D
				if b2d.global_position.distance_squared_to(next_pos) <= 576.0 and bolt_n.has_method("deflect"):
					var parried: bool = bool(bolt_n.call("deflect", hook_dir, 3, aftershock_enabled, 1.2))
					if parried and owner_player.has_method("notify_remote_parry"):
						owner_player.call("notify_remote_parry", b2d.global_position)

		for orb_n: Node in WeaponEntities.get_cached_orbs(tree):
			if is_instance_valid(orb_n):
				var orb2d: Node2D = orb_n as Node2D
				if orb2d.global_position.distance_squared_to(next_pos) <= 576.0 and orb_n.has_method("repulse_smash"):
					orb_n.call("repulse_smash", hook_dir, 2)
					GameFeel.play_hook_latch()
					GameFeel.spawn_burst(next_pos, Color(1.0, 0.88, 0.24, 1.0), 14, 1.0, "star")
					_trigger_whiplash(next_pos)
					_retracting = true
					return

		for en: Node in WeaponEntities.get_cached_enemies(tree):
			if is_instance_valid(en):
				var en2d: Node2D = en as Node2D
				if en2d.global_position.distance_squared_to(next_pos) <= 676.0 and en.has_method("take_kinetic_hit"):
					GameFeel.play_hook_latch()
					var arch: int = int(en.get("archetype"))
					var heavy_unit: bool = arch in [2, 6, 8, 10, 14, 16, 17, 18, 19, 20, 21, 22, 23, 24, 25, 26]
					var impulse: Vector2 = (hook_dir * 320.0) if heavy_unit else (-hook_dir * 780.0)
					var killed: bool = bool(en.call("take_kinetic_hit", base_damage, impulse, 3, true))
					if owner_player.has_method("notify_weapon_hit"):
						owner_player.call("notify_weapon_hit", en2d.global_position, base_damage, killed)
					_trigger_whiplash(en2d.global_position)
					if not side_harpoon and heavy_unit and not killed and owner_player.has_method("begin_hook_zip"):
						owner_player.call("begin_hook_zip", en2d.global_position - hook_dir * 38.0, true)
						queue_free()
						return
					GameFeel.spawn_floating_text(en2d.global_position, "HOOKED!", Color(1.0, 0.86, 0.26, 1.0), 15)
					_retracting = true
					return

		var space: PhysicsDirectSpaceState2D = get_world_2d().direct_space_state
		var query: PhysicsRayQueryParameters2D = PhysicsRayQueryParameters2D.create(_claw_pos, next_pos, 1)
		var hit: Dictionary = space.intersect_ray(query)
		if not hit.is_empty():
			var hit_pos: Vector2 = hit["position"]
			var collider: Object = hit["collider"]
			if collider != null and collider.has_method("trigger_bump"):
				collider.call("trigger_bump", hit_pos)
			GameFeel.play_hook_latch()
			GameFeel.spawn_burst(hit_pos, Color(1.0, 0.86, 0.26, 1.0), 12, 0.9, "star")
			_trigger_whiplash(hit_pos)
			if not side_harpoon and owner_player.has_method("begin_hook_zip"):
				owner_player.call("begin_hook_zip", hit_pos - hook_dir * 24.0, true)
				queue_free()
				return
			_retracting = true
			return

		_claw_pos = next_pos
		_claw_sprite.global_position = _claw_pos.round()
		if _traveled >= max_range:
			_retracting = true
		queue_redraw()

	func _draw() -> void:
		if not is_instance_valid(owner_player):
			return
		var a: Vector2 = to_local(owner_player.global_position).round()
		var b: Vector2 = to_local(_claw_pos).round()
		draw_line(a, b, Color(0.24, 0.28, 0.40, 0.95), 3.0 if side_harpoon else 4.0, false)
		var diff: Vector2 = b - a
		var dist: float = diff.length()
		if dist > 8.0:
			var dir_l: Vector2 = diff / dist
			var step_px: float = 12.0
			var d: float = 6.0
			var link_col: Color = Color(1.0, 0.68, 0.22, 0.92) if side_harpoon else Color(1.0, 0.84, 0.24, 1.0)
			while d < dist:
				var lp: Vector2 = (a + dir_l * d).round()
				draw_rect(Rect2(lp.x - 3.0, lp.y - 3.0, 6.0, 6.0), link_col, true)
				d += step_px


class NapalmPool extends Node2D:
	var owner_player: Node2D = null
	var pool_radius: float = 78.0
	var tick_damage: float = 9.0
	var lifetime: float = 3.8
	var blue_flame: bool = false
	var _elapsed: float = 0.0
	var _tick_timer: float = 0.08
	var _flames: Array[Sprite2D] = []
	var _flame_tex_0: ImageTexture = null
	var _flame_tex_1: ImageTexture = null
	var _orb_cooldowns: Dictionary = {}
	var _redraw_cd: float = 0.0

	func _ready() -> void:
		z_index = -2
		_flame_tex_0 = PixelArt.get_projectile_tex("blue_napalm_0" if blue_flame else "napalm_0")
		_flame_tex_1 = PixelArt.get_projectile_tex("blue_napalm_1" if blue_flame else "napalm_1")
		var count: int = 7 if pool_radius >= 55.0 else 4
		for i: int in range(count):
			var sp: Sprite2D = Sprite2D.new()
			var ang: float = (TAU / float(count)) * float(i)
			var r: float = pool_radius * (0.25 if i == 0 else 0.58)
			sp.position = (Vector2.from_angle(ang) * r).round() if i > 0 else Vector2.ZERO
			sp.texture = _flame_tex_0 if (i % 2 == 0) else _flame_tex_1
			add_child(sp)
			_flames.append(sp)

	func _physics_process(delta: float) -> void:
		_elapsed += delta
		if _elapsed >= lifetime:
			queue_free()
			return

		var f_phase: int = int(_elapsed * 9.0)
		var fade: float = clampf((lifetime - _elapsed) / 0.75, 0.0, 1.0)
		for idx: int in range(_flames.size()):
			var fl: Sprite2D = _flames[idx]
			fl.texture = _flame_tex_0 if ((f_phase + idx) % 2 == 0) else _flame_tex_1
			fl.modulate.a = fade

		var tree: SceneTree = get_tree()
		if blue_flame and is_instance_valid(owner_player):
			var mp_r: float = pool_radius + 10.0
			if owner_player.global_position.distance_squared_to(global_position) <= mp_r * mp_r and owner_player.has_method("restore_mp"):
				owner_player.call("restore_mp", 14.0 * delta)

		for orb_id: Variant in _orb_cooldowns.keys():
			_orb_cooldowns[orb_id] = float(_orb_cooldowns[orb_id]) - delta

		var pool_r_sq: float = pool_radius * pool_radius
		for orb_n: Node in WeaponEntities.get_cached_orbs(tree):
			if is_instance_valid(orb_n):
				var oid: int = orb_n.get_instance_id()
				if float(_orb_cooldowns.get(oid, 0.0)) <= 0.0:
					var orb2d: Node2D = orb_n as Node2D
					if orb2d.global_position.distance_squared_to(global_position) <= pool_r_sq and orb_n.has_method("repulse_smash"):
						_orb_cooldowns[oid] = 0.75
						var vel_v: Vector2 = orb_n.get("velocity")
						var boost_dir: Vector2 = vel_v.normalized() if vel_v.length_squared() > 1.0 else Vector2.UP
						orb_n.call("repulse_smash", boost_dir, 1)
						GameFeel.spawn_burst(orb2d.global_position, Color(0.32, 0.90, 1.0, 1.0) if blue_flame else Color(1.0, 0.56, 0.16, 1.0), 12, 1.0, "star")
						GameFeel.spawn_floating_text(orb2d.global_position, "IGNITED ORB!", Color(0.42, 0.94, 1.0, 1.0) if blue_flame else Color(1.0, 0.76, 0.22, 1.0), 14)

		_tick_timer -= delta
		if _tick_timer <= 0.0:
			_tick_timer = 0.28
			var hit_any: bool = false
			var en_r: float = pool_radius + 12.0
			var en_r_sq: float = en_r * en_r
			for en: Node in WeaponEntities.get_cached_enemies(tree):
				if is_instance_valid(en):
					var en2d: Node2D = en as Node2D
					if en2d.global_position.distance_squared_to(global_position) <= en_r_sq and en.has_method("take_kinetic_hit"):
						hit_any = true
						if blue_flame and en.has_method("apply_slow"):
							en.call("apply_slow", 0.45)
						var push: Vector2 = (en2d.global_position - global_position).normalized() * 65.0
						var killed: bool = bool(en.call("take_kinetic_hit", tick_damage, push, 2, true))
						if is_instance_valid(owner_player) and owner_player.has_method("notify_weapon_hit"):
							owner_player.call("notify_weapon_hit", en2d.global_position, tick_damage, killed)
			if hit_any:
				GameFeel.play_fire_sizzle()
		_redraw_cd -= delta
		if _redraw_cd <= 0.0:
			_redraw_cd = 0.06
			queue_redraw()

	func _draw() -> void:
		var fade: float = clampf((lifetime - _elapsed) / 0.75, 0.0, 1.0)
		var pulse: float = 0.5 + 0.5 * sin(_elapsed * 10.0)
		if blue_flame:
			draw_circle(Vector2.ZERO, pool_radius, Color(0.12, 0.42, 0.95, 0.28 * fade))
			draw_circle(Vector2.ZERO, pool_radius * 0.65, Color(0.38, 0.94, 1.0, (0.24 + 0.08 * pulse) * fade))
			draw_arc(Vector2.ZERO, pool_radius, 0.0, TAU, 24, Color(0.42, 0.96, 1.0, 0.80 * fade), 3.0, false)
		else:
			draw_circle(Vector2.ZERO, pool_radius, Color(0.95, 0.30, 0.08, 0.26 * fade))
			draw_circle(Vector2.ZERO, pool_radius * 0.65, Color(1.0, 0.68, 0.14, (0.22 + 0.08 * pulse) * fade))
			draw_arc(Vector2.ZERO, pool_radius, 0.0, TAU, 24, Color(1.0, 0.62, 0.16, 0.75 * fade), 3.0, false)


class MolotovBottle extends CharacterBody2D:
	var owner_player: Node2D = null
	var effects_parent: Node2D = null
	var base_damage: float = 30.0
	var base_radius: float = 78.0
	var pool_duration: float = 3.8
	var flight_time: float = 0.48
	var cluster_bombs: bool = false
	var blue_flame: bool = false
	var fire_trail: bool = false
	var _trail_drop_cd: float = 0.14
	var _bank_bounces: int = 0
	var _sprite: Sprite2D = null
	var _exploded: bool = false

	func _ready() -> void:
		collision_layer = 0
		collision_mask = 5
		var sh: CollisionShape2D = CollisionShape2D.new()
		sh.shape = WeaponEntities.get_shared_molotov_shape()
		add_child(sh)

		_sprite = Sprite2D.new()
		_sprite.texture = PixelArt.get_projectile_tex("molotov")
		add_child(_sprite)

	func _physics_process(delta: float) -> void:
		if _exploded:
			return
		_sprite.rotation += 13.5 * delta
		if fire_trail and is_instance_valid(effects_parent) and effects_parent.get_child_count() < 24:
			_trail_drop_cd -= delta
			if _trail_drop_cd <= 0.0:
				_trail_drop_cd = 0.16
				var mini_p: NapalmPool = NapalmPool.new()
				mini_p.global_position = global_position.round()
				mini_p.owner_player = owner_player
				mini_p.pool_radius = 36.0
				mini_p.tick_damage = 6.5
				mini_p.lifetime = 2.0
				mini_p.blue_flame = blue_flame
				effects_parent.add_child(mini_p)
		flight_time -= delta
		if flight_time <= 0.0:
			_detonate()
			return

		var col: KinematicCollision2D = move_and_collide(velocity * delta)
		if col != null:
			var collider: Object = col.get_collider()
			var hit_pos: Vector2 = col.get_position()
			var normal: Vector2 = col.get_normal()

			if collider != null and collider.is_in_group("enemies"):
				_detonate()
				return

			if collider != null and collider.has_method("trigger_bump"):
				collider.call("trigger_bump", hit_pos)

			if _bank_bounces < 2:
				_bank_bounces += 1
				flight_time += 0.18
				velocity = velocity.bounce(normal) * 0.92
				GameFeel.play_bounce(2 + _bank_bounces, false)
				GameFeel.spawn_burst(hit_pos, Color(1.0, 0.72, 0.20, 1.0), 8, 0.75, "star")
			else:
				_detonate()

	func _detonate() -> void:
		if _exploded:
			return
		_exploded = true
		var bounce_scale: float = 0.45 if fire_trail else 0.24
		var mult: float = 1.0 + float(_bank_bounces) * bounce_scale
		var thermite_mult: float = 1.45 if blue_flame else 1.0
		var final_radius: float = base_radius * mult
		var final_dmg: float = base_damage * mult * (1.25 if blue_flame else 1.0)
		var fx_col: Color = Color(0.36, 0.92, 1.0, 0.95) if blue_flame else Color(1.0, 0.62, 0.16, 0.95)

		GameFeel.play_molotov_shatter()
		GameFeel.add_shake(0.24, 0.018, Color(fx_col.r, fx_col.g, fx_col.b, 0.22))
		GameFeel.spawn_decal(global_position, true, Color(1.0, 0.5, 0.2, 0.9))
		GameFeel.spawn_shockwave(global_position, final_radius, fx_col, 0.28, 4.5)
		GameFeel.spawn_burst(global_position, fx_col, 22, 1.15, "chunk")

		var tree: SceneTree = get_tree()
		var rad_sq: float = final_radius * final_radius
		var en_rad_sq: float = (final_radius + 10.0) * (final_radius + 10.0)
		for bolt_n: Node in WeaponEntities.get_cached_hostile_bolts(tree):
			if is_instance_valid(bolt_n) and not bool(bolt_n.get("is_boss_bolt")):
				var b2d: Node2D = bolt_n as Node2D
				if b2d.global_position.distance_squared_to(global_position) <= rad_sq and bolt_n.has_method("deflect"):
					var out_d: Vector2 = (b2d.global_position - global_position).normalized()
					bolt_n.call("deflect", out_d, 2, false, 0.8)

		for en: Node in WeaponEntities.get_cached_enemies(tree):
			if is_instance_valid(en):
				var en2d: Node2D = en as Node2D
				if en2d.global_position.distance_squared_to(global_position) <= en_rad_sq and en.has_method("take_kinetic_hit"):
					var push: Vector2 = (en2d.global_position - global_position).normalized() * 340.0
					var killed: bool = bool(en.call("take_kinetic_hit", final_dmg, push, 2 + _bank_bounces, true))
					if is_instance_valid(owner_player) and owner_player.has_method("notify_weapon_hit"):
						owner_player.call("notify_weapon_hit", en2d.global_position, final_dmg, killed)

		if is_instance_valid(effects_parent):
			var pool: NapalmPool = NapalmPool.new()
			pool.global_position = global_position.round()
			pool.owner_player = owner_player
			pool.pool_radius = final_radius
			pool.tick_damage = 9.0 * mult * thermite_mult
			pool.lifetime = pool_duration
			pool.blue_flame = blue_flame
			effects_parent.add_child(pool)

			if cluster_bombs:
				for c_idx: int in range(3):
					var c_ang: float = (TAU / 3.0) * float(c_idx) + randf() * 0.4
					var c_pos: Vector2 = global_position + Vector2.from_angle(c_ang) * (final_radius * 0.85)
					c_pos.x = clampf(c_pos.x, -530.0, 530.0)
					c_pos.y = clampf(c_pos.y, -250.0, 250.0)
					var sub_pool: NapalmPool = NapalmPool.new()
					sub_pool.global_position = c_pos.round()
					sub_pool.owner_player = owner_player
					sub_pool.pool_radius = final_radius * 0.58
					sub_pool.tick_damage = 7.5 * thermite_mult
					sub_pool.lifetime = pool_duration * 0.82
					sub_pool.blue_flame = blue_flame
					effects_parent.add_child(sub_pool)

		queue_free()


func spawn_bullet(
	parent_node: Node,
	owner_p: Node2D,
	spawn_pos: Vector2,
	aim_dir: Vector2,
	dmg: float,
	max_bounces: int,
	homing: float,
	aftershock: bool,
	split_slug: bool = false,
	spd_mult: float = 1.0,
	bounce_mult: float = 1.38,
	pierce_cnt: int = 0,
	mp_refund: float = 0.0
) -> void:
	if parent_node == null:
		return
	_trim_player_projs(parent_node)
	var b: RicochetBullet = RicochetBullet.new()
	b.global_position = spawn_pos
	b.owner_player = owner_p
	b.proj_parent = parent_node
	b.current_damage = dmg
	b.speed = 820.0 * spd_mult
	b.max_bounces = max_bounces
	b.bounce_dmg_mult = bounce_mult
	b.homing_strength = homing
	b.aftershock_enabled = aftershock
	b.split_on_bounce = split_slug
	b.pierce_left = pierce_cnt
	b.bounce_mp_refund = mp_refund
	b.velocity = aim_dir.normalized() * b.speed
	parent_node.add_child(b)
	GameFeel.play_gun_shot(0)


func spawn_crescent_wave(
	parent_node: Node,
	owner_p: Node2D,
	spawn_pos: Vector2,
	aim_dir: Vector2,
	dmg: float,
	max_bounces: int,
	aftershock: bool,
	scale_mult: float = 1.0,
	spd_mult: float = 1.0
) -> void:
	if parent_node == null:
		return
	_trim_player_projs(parent_node)
	var w: CrescentWaveProj = CrescentWaveProj.new()
	w.global_position = spawn_pos
	w.owner_player = owner_p
	w.current_damage = dmg
	w.speed = 700.0 * spd_mult
	w.max_bounces = max_bounces
	w.aftershock_enabled = aftershock
	w.scale_mult = scale_mult
	w.velocity = aim_dir.normalized() * w.speed
	parent_node.add_child(w)
	GameFeel.play_wave_blade()


func fire_laser(
	parent_node: Node2D,
	owner_p: Node2D,
	start_pos: Vector2,
	aim_dir: Vector2,
	dmg: float,
	reflections: int,
	beam_half_w: float,
	aftershock: bool,
	prism_split: bool = false,
	chain_arc: bool = false,
	beam_tint: Color = Color(0.36, 1.0, 0.82, 1.0),
	flare_nodes: bool = false
) -> void:
	if parent_node == null or not is_instance_valid(owner_p):
		return
	var tree: SceneTree = owner_p.get_tree()
	var space: PhysicsDirectSpaceState2D = owner_p.get_world_2d().direct_space_state
	var pts: PackedVector2Array = PackedVector2Array([start_pos])
	var cur_origin: Vector2 = start_pos
	var cur_dir: Vector2 = aim_dir.normalized()
	var remaining_len: float = 1450.0
	var actual_bounces: int = 0
	var split_origin: Vector2 = Vector2.ZERO
	var split_dir: Vector2 = Vector2.ZERO
	var did_split: bool = false

	for _step: int in range(reflections + 1):
		var target_pt: Vector2 = cur_origin + cur_dir * remaining_len
		var q: PhysicsRayQueryParameters2D = PhysicsRayQueryParameters2D.create(cur_origin, target_pt, 1)
		var hit: Dictionary = space.intersect_ray(q)
		if hit.is_empty():
			pts.append(target_pt)
			break
		var hit_pos: Vector2 = hit["position"]
		var normal: Vector2 = hit["normal"]
		var collider: Object = hit["collider"]
		pts.append(hit_pos)
		if collider != null and collider.has_method("trigger_bump"):
			collider.call("trigger_bump", hit_pos)
		GameFeel.spawn_burst(hit_pos, beam_tint, 8, 0.8, "star")
		if flare_nodes:
			GameFeel.spawn_shockwave(hit_pos, 76.0, Color(1.0, 0.52, 0.92, 0.95), 0.22, 3.5)
			for en_f: Node in get_cached_enemies(tree):
				if is_instance_valid(en_f) and en_f.has_method("take_kinetic_hit"):
					var ef2d: Node2D = en_f as Node2D
					if ef2d.global_position.distance_squared_to(hit_pos) <= 5776.0:
						var push_f: Vector2 = (ef2d.global_position - hit_pos).normalized() * 300.0
						var killed_f: bool = bool(en_f.call("take_kinetic_hit", 24.0, push_f, 3, true))
						if owner_p.has_method("notify_weapon_hit"):
							owner_p.call("notify_weapon_hit", ef2d.global_position, 24.0, killed_f)
		remaining_len = maxf(140.0, remaining_len - cur_origin.distance_to(hit_pos))
		cur_dir = cur_dir.bounce(normal).normalized()
		cur_origin = hit_pos + cur_dir * 3.0
		actual_bounces += 1
		if prism_split and not did_split:
			did_split = true
			split_origin = cur_origin
			split_dir = cur_dir.rotated(0.34)

	GameFeel.play_laser_beam(actual_bounces)

	var struck_counts: Dictionary = {}
	var beam_hit_sq: float = (beam_half_w + 14.0) * (beam_half_w + 14.0)
	for s_idx: int in range(pts.size() - 1):
		var sa: Vector2 = pts[s_idx]
		var sb: Vector2 = pts[s_idx + 1]
		var seg_dir: Vector2 = (sb - sa).normalized()

		for orb_n: Node in get_cached_orbs(tree):
			if is_instance_valid(orb_n):
				var o2d: Node2D = orb_n as Node2D
				var closest_o: Vector2 = Geometry2D.get_closest_point_to_segment(o2d.global_position, sa, sb)
				if o2d.global_position.distance_squared_to(closest_o) <= 676.0 and orb_n.has_method("repulse_smash"):
					orb_n.call("repulse_smash", seg_dir, 1)

		for bolt_n: Node in get_cached_hostile_bolts(tree):
			if is_instance_valid(bolt_n) and not bool(bolt_n.get("is_boss_bolt")):
				var b2d: Node2D = bolt_n as Node2D
				var closest_b: Vector2 = Geometry2D.get_closest_point_to_segment(b2d.global_position, sa, sb)
				if b2d.global_position.distance_squared_to(closest_b) <= 576.0 and bolt_n.has_method("deflect"):
					var parried: bool = bool(bolt_n.call("deflect", seg_dir, 3, aftershock, 1.4))
					if parried and owner_p.has_method("notify_remote_parry"):
						owner_p.call("notify_remote_parry", b2d.global_position)

		for en: Node in get_cached_enemies(tree):
			if is_instance_valid(en) and en.has_method("take_kinetic_hit"):
				var en2d: Node2D = en as Node2D
				var closest_e: Vector2 = Geometry2D.get_closest_point_to_segment(en2d.global_position, sa, sb)
				if en2d.global_position.distance_squared_to(closest_e) <= beam_hit_sq:
					var eid: int = en.get_instance_id()
					var prev_hits: int = int(struck_counts.get(eid, 0))
					if prev_hits < 2:
						struck_counts[eid] = prev_hits + 1
						var seg_dmg: float = dmg if prev_hits == 0 else dmg * 0.62
						var killed: bool = bool(en.call("take_kinetic_hit", seg_dmg, seg_dir * 320.0, 3, true))
						GameFeel.spawn_burst(en2d.global_position, beam_tint, 10, 0.85, "star")
						if owner_p.has_method("notify_weapon_hit"):
							owner_p.call("notify_weapon_hit", en2d.global_position, seg_dmg, killed)
						if chain_arc and prev_hits == 0:
							if owner_p.has_method("restore_mp"):
								owner_p.call("restore_mp", 4.0)
							_arc_tesla_lightning(parent_node, owner_p, en2d)

	var fx: RefractionLaserFx = RefractionLaserFx.new()
	fx.points = pts
	fx.beam_color = beam_tint
	parent_node.add_child(fx)

	if did_split:
		fire_laser(parent_node, owner_p, split_origin, split_dir, dmg * 0.72, maxi(1, reflections - 1), beam_half_w * 0.85, aftershock, false, chain_arc, Color(1.0, 0.44, 0.92, 1.0), flare_nodes)


func _arc_tesla_lightning(parent_node: Node2D, owner_p: Node2D, source_en: Node2D) -> void:
	var zapped: int = 0
	for other: Node in get_cached_enemies(owner_p.get_tree()):
		if zapped >= 2:
			break
		if other != source_en and is_instance_valid(other) and other.has_method("take_kinetic_hit"):
			var o2d: Node2D = other as Node2D
			if o2d.global_position.distance_squared_to(source_en.global_position) <= 28900.0:
				zapped += 1
				var push: Vector2 = (o2d.global_position - source_en.global_position).normalized() * 240.0
				var killed: bool = bool(other.call("take_kinetic_hit", 18.0, push, 2, true))
				if owner_p.has_method("notify_weapon_hit"):
					owner_p.call("notify_weapon_hit", o2d.global_position, 18.0, killed)
				var arc_fx: RefractionLaserFx = RefractionLaserFx.new()
				arc_fx.points = PackedVector2Array([source_en.global_position, o2d.global_position])
				arc_fx.beam_color = Color(0.48, 0.86, 1.0, 1.0)
				arc_fx.duration = 0.16
				parent_node.add_child(arc_fx)


func launch_hook(
	parent_node: Node2D,
	owner_p: Node2D,
	start_pos: Vector2,
	aim_dir: Vector2,
	max_range: float,
	dmg: float,
	aftershock: bool,
	whiplash: bool = false,
	is_side_harpoon: bool = false
) -> Node2D:
	if parent_node == null:
		return null
	_trim_player_projs(parent_node)
	var hk: ChainGrappleHook = ChainGrappleHook.new()
	hk.global_position = start_pos
	hk.owner_player = owner_p
	hk.hook_dir = aim_dir.normalized()
	hk.max_range = max_range
	hk.base_damage = dmg
	hk.aftershock_enabled = aftershock
	hk.whiplash_slam = whiplash
	hk.side_harpoon = is_side_harpoon
	parent_node.add_child(hk)
	if not is_side_harpoon:
		GameFeel.play_hook_launch()
	return hk


func throw_molotov(
	proj_parent: Node2D,
	fx_parent: Node2D,
	owner_p: Node2D,
	start_pos: Vector2,
	target_pos: Vector2,
	dmg: float,
	radius: float,
	duration: float,
	cluster: bool = false,
	blue_thermite: bool = false,
	spd_mult: float = 1.0,
	nitro_trail: bool = false
) -> void:
	if proj_parent == null:
		return
	_trim_player_projs(proj_parent)
	var to_target: Vector2 = target_pos - start_pos
	var dist: float = to_target.length()
	var dir: Vector2 = to_target.normalized() if dist > 1.0 else Vector2.RIGHT
	var spd: float = 520.0 * spd_mult

	var bottle: MolotovBottle = MolotovBottle.new()
	bottle.global_position = start_pos
	bottle.owner_player = owner_p
	bottle.effects_parent = fx_parent
	bottle.base_damage = dmg
	bottle.base_radius = radius
	bottle.pool_duration = duration
	bottle.cluster_bombs = cluster
	bottle.blue_flame = blue_thermite
	bottle.fire_trail = nitro_trail
	bottle.flight_time = clampf(dist / spd, 0.20, 0.68)
	bottle.velocity = dir * spd
	proj_parent.add_child(bottle)
	GameFeel.play_molotov_throw()
