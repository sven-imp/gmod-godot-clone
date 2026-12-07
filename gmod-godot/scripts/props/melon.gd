class_name Melon
extends PropBase

## A ripe melon prop that splats on impacts and can be eaten with +10 HP.

var _splat_cd: float = 0.0


func _ready() -> void:
	super._ready()
	var pm := PhysicsMaterial.new()
	pm.bounce = 0.18
	pm.friction = 0.62
	physics_material_override = pm


func _physics_process(delta: float) -> void:
	super._physics_process(delta)
	if _splat_cd > 0.0:
		_splat_cd -= delta


func use_interact(player: Node) -> bool:
	if player.has_method("heal"):
		player.heal(10)
		SoundManager.play_ui("ui_spawn", 1.25)
		SandboxManager.notify("Ate Melon (+10 HP)", "info")
		queue_free()
		return true
	return false


func take_damage(amount: float, hit_pos: Vector3 = Vector3.ZERO) -> void:
	if health <= 0.0:
		return
	health -= amount
	if health <= 0.0:
		_splat(hit_pos)
		queue_free()


func _splat(hit_pos: Vector3) -> void:
	SoundManager.play_3d("boing", hit_pos if hit_pos != Vector3.ZERO else global_position, randf_range(0.72, 1.05), -8.0)
	var world_parent := get_parent()
	if world_parent == null:
		return

	var outer_mat := StandardMaterial3D.new()
	outer_mat.albedo_color = Color(0.20, 0.50, 0.20)
	outer_mat.roughness = 0.78
	var flesh_mat := StandardMaterial3D.new()
	flesh_mat.albedo_color = Color(0.72, 0.18, 0.14)
	flesh_mat.roughness = 0.82

	for i in 10:
		var piece := RigidBody3D.new()
		piece.position = global_position + Vector3(
			randf_range(-0.12, 0.12),
			randf_range(-0.10, 0.16),
			randf_range(-0.12, 0.12)
		)
		piece.mass = 0.08
		piece.continuous_cd = true

		var visual := MeshInstance3D.new()
		var mesh := SphereMesh.new()
		mesh.radius = randf_range(0.055, 0.095)
		mesh.height = mesh.radius * 2.0
		visual.mesh = mesh
		visual.material_override = flesh_mat if i % 3 == 0 else outer_mat
		piece.add_child(visual)

		var collision := CollisionShape3D.new()
		var shape := SphereShape3D.new()
		shape.radius = mesh.radius
		collision.shape = shape
		piece.add_child(collision)

		world_parent.add_child(piece)
		piece.linear_velocity = Vector3(
			randf_range(-2.8, 2.8),
			randf_range(1.8, 4.2),
			randf_range(-2.8, 2.8)
		)
		piece.angular_velocity = Vector3(
			randf_range(-8.0, 8.0),
			randf_range(-8.0, 8.0),
			randf_range(-8.0, 8.0)
		)

		var timer := get_tree().create_timer(8.0)
		timer.timeout.connect(func():
			if is_instance_valid(piece):
				piece.queue_free()
		)
