class_name DestructibleWorldPiece
extends StaticBody3D

## Destructible map geometry: receives the same damage calls as physics props.

@export var max_health: float = 160.0

var health: float = 160.0
var _destroyed: bool = false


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
		var offset := node.global_position - origin
		var dist := offset.length()
		if dist >= radius:
			continue
		var falloff := 1.0 - (dist / radius)
		node.take_damage(damage * falloff, origin)


func configure(size: Vector3) -> void:
	var volume := size.x * size.y * size.z
	max_health = clampf(45.0 + volume * 0.025, 45.0, 500.0)
	health = max_health


func _ready() -> void:
	add_to_group("destructible_world")
	health = max_health


func take_damage(amount: float, hit_pos: Vector3 = Vector3.ZERO) -> void:
	if _destroyed or amount <= 0.0:
		return
	health -= amount
	if health <= 0.0:
		_destroy(hit_pos)


func _destroy(hit_pos: Vector3) -> void:
	if _destroyed:
		return
	_destroyed = true
	var origin := hit_pos if hit_pos != Vector3.ZERO else global_position
	_spawn_debris(origin)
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
