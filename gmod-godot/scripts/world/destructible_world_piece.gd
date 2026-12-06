class_name DestructibleWorldPiece
extends StaticBody3D

## Destructible map geometry: receives the same damage calls as physics props.

@export var max_health: float = 160.0

var health: float = 160.0
var _destroyed: bool = false
var _falling: bool = false


static func damage_in_radius(origin: Vector3, radius: float, damage: float) -> void:
	if radius <= 0.0 or damage <= 0.0:
		return

	var world := Engine.get_main_loop()
	if not world is SceneTree:
		return
	var tree := world as SceneTree
	for piece in tree.get_nodes_in_group("destructible_world"):
		if not is_instance_valid(piece) or not piece is DestructibleWorldPiece:
			continue
		var node := piece as DestructibleWorldPiece
		if node._destroyed:
			continue
		var dist := node._distance_to_origin(origin)
		if dist >= radius:
			continue
		var falloff := 1.0 - (dist / radius)
		node.take_damage(damage * falloff, origin)


func _distance_to_origin(origin: Vector3) -> float:
	var closest_distance := INF
	var found_box := false

	for child in get_children():
		if not child is CollisionShape3D:
			continue
		var collision := child as CollisionShape3D
		if not collision.shape is BoxShape3D:
			continue
		found_box = true
		var box := collision.shape as BoxShape3D
		var box_transform := collision.global_transform
		var local_origin := box_transform.affine_inverse() * origin
		var half_size := box.size * 0.5
		var closest := Vector3(
			clampf(local_origin.x, -half_size.x, half_size.x),
			clampf(local_origin.y, -half_size.y, half_size.y),
			clampf(local_origin.z, -half_size.z, half_size.z)
		)
		var distance := (box_transform * closest - origin).length()
		closest_distance = minf(closest_distance, distance)

	if found_box:
		return closest_distance
	return (global_position - origin).length()


static func _has_support_below(support_bounds: AABB, target_bounds: AABB) -> bool:
	var vertical_gap := target_bounds.position.y - support_bounds.end.y
	var overlap_tolerance := maxf(0.55, minf(target_bounds.size.y * 0.5, 1.0))
	if vertical_gap < -overlap_tolerance or vertical_gap > 0.55:
		return false
	var overlap_x := minf(support_bounds.end.x, target_bounds.end.x) - maxf(support_bounds.position.x, target_bounds.position.x)
	var overlap_z := minf(support_bounds.end.z, target_bounds.end.z) - maxf(support_bounds.position.z, target_bounds.position.z)
	return overlap_x > 0.05 and overlap_z > 0.05


static func _check_building_supports() -> void:
	var loop := Engine.get_main_loop()
	if not loop is SceneTree:
		return
	var tree := loop as SceneTree
	var pieces: Array[DestructibleWorldPiece] = []
	var bounds_by_piece: Dictionary = {}

	for node in tree.get_nodes_in_group("building_structure"):
		if not node is DestructibleWorldPiece:
			continue
		var piece := node as DestructibleWorldPiece
		if piece._destroyed or piece._falling:
			continue
		pieces.append(piece)
		bounds_by_piece[piece] = piece._get_world_bounds()

	var supported: Dictionary = {}
	var world_pieces := tree.get_nodes_in_group("destructible_world")
	for piece in pieces:
		var piece_bounds: AABB = bounds_by_piece[piece]
		for node in world_pieces:
			if not node is DestructibleWorldPiece or node == piece:
				continue
			var support := node as DestructibleWorldPiece
			if support._destroyed or support.is_in_group("building_structure"):
				continue
			if _has_support_below(support._get_world_bounds(), piece_bounds):
				supported[piece] = true
				break

	var found_support := true
	while found_support:
		found_support = false
		for piece in pieces:
			if supported.has(piece):
				continue
			var piece_bounds: AABB = bounds_by_piece[piece]
			for support in pieces:
				if support == piece or not supported.has(support):
					continue
				if _has_support_below(bounds_by_piece[support], piece_bounds):
					supported[piece] = true
					found_support = true
					break

	for piece in pieces:
		if not supported.has(piece):
			piece._falling = true
			piece.call_deferred("_fall_into_physics")


func _get_world_bounds() -> AABB:
	var collision := get_node_or_null("CollisionShape3D") as CollisionShape3D
	if not collision or not collision.shape is BoxShape3D:
		return AABB(global_position, Vector3.ZERO)
	var half_size := (collision.shape as BoxShape3D).size * 0.5
	var basis := collision.global_transform.basis
	var extents := Vector3(
		absf(basis.x.x) * half_size.x + absf(basis.y.x) * half_size.y + absf(basis.z.x) * half_size.z,
		absf(basis.x.y) * half_size.x + absf(basis.y.y) * half_size.y + absf(basis.z.y) * half_size.z,
		absf(basis.x.z) * half_size.x + absf(basis.y.z) * half_size.y + absf(basis.z.z) * half_size.z
	)
	return AABB(collision.global_position - extents, extents * 2.0)


func configure(size: Vector3) -> void:
	var volume := size.x * size.y * size.z
	max_health = clampf(45.0 + volume * 0.025, 45.0, 500.0)
	health = max_health


func _ready() -> void:
	add_to_group("destructible_world")
	health = max_health


func take_damage(amount: float, hit_pos: Vector3 = Vector3.ZERO) -> void:
	if _destroyed or _falling or amount <= 0.0:
		return
	health -= amount
	if health <= 0.0:
		_destroy(hit_pos)


func _destroy(hit_pos: Vector3) -> void:
	if _destroyed:
		return
	_destroyed = true
	_check_building_supports()
	var origin := hit_pos if hit_pos != Vector3.ZERO else global_position
	_spawn_debris(origin)
	queue_free()


func _fall_into_physics() -> void:
	if _destroyed:
		return
	var root := get_tree().current_scene
	if not root:
		queue_free()
		return

	var falling_piece := RigidBody3D.new()
	falling_piece.name = name + " (Falling)"
	falling_piece.collision_layer = collision_layer
	falling_piece.collision_mask = 1 | 2 | 4 | 8
	var bounds := _get_world_bounds()
	falling_piece.mass = clampf(bounds.size.x * bounds.size.y * bounds.size.z * 0.1, 1.0, 250.0)
	falling_piece.linear_damp = 0.08
	root.add_child(falling_piece)
	falling_piece.global_transform = global_transform

	for group_name in get_groups():
		if group_name != &"destructible_world" and group_name != &"building_structure":
			falling_piece.add_to_group(group_name)
	for child in get_children():
		falling_piece.add_child(child.duplicate())

	remove_from_group("destructible_world")
	remove_from_group("building_structure")
	queue_free()


func _spawn_debris(origin: Vector3) -> void:
	var root := get_tree().current_scene
	if not root:
		return

	var source_mesh := get_node_or_null("Mesh") as MeshInstance3D
	var material := source_mesh.material_override if source_mesh else null
	var shape_size := Vector3.ONE
	for child in get_children():
		if child is CollisionShape3D and (child as CollisionShape3D).shape is BoxShape3D:
			shape_size = ((child as CollisionShape3D).shape as BoxShape3D).size
			break

	for i in mini(8, maxi(3, int(shape_size.length()))):
		var dimensions := Vector3(
			clampf(shape_size.x * randf_range(0.08, 0.18), 0.12, 1.4),
			clampf(shape_size.y * randf_range(0.08, 0.18), 0.12, 1.4),
			clampf(shape_size.z * randf_range(0.08, 0.18), 0.12, 1.4)
		)
		var debris := RigidBody3D.new()
		debris.collision_layer = 4
		debris.collision_mask = 1 | 2 | 4 | 8
		debris.mass = clampf(dimensions.length() * 8.0, 0.5, 12.0)
		debris.linear_damp = 0.08

		var mesh := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = dimensions
		mesh.mesh = box
		mesh.material_override = material
		debris.add_child(mesh)

		var collision := CollisionShape3D.new()
		var box_shape := BoxShape3D.new()
		box_shape.size = dimensions
		collision.shape = box_shape
		debris.add_child(collision)

		root.add_child(debris)
		debris.global_position = origin + Vector3(
			randf_range(-0.6, 0.6),
			randf_range(-0.2, 0.8),
			randf_range(-0.6, 0.6)
		)
		debris.apply_central_impulse(Vector3(
			randf_range(-4.0, 4.0),
			randf_range(2.0, 6.0),
			randf_range(-4.0, 4.0)
		) * debris.mass)
		get_tree().create_timer(10.0).timeout.connect(debris.queue_free)
