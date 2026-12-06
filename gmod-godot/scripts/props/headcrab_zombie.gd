class_name HeadcrabZombie
extends CharacterBody3D

signal zombie_died

var health: float = 120.0
var prop_id: String = "npc_headcrab_zombie"
var prop_name: String = "Headcrab Zombie"
var is_frozen: bool = false
var max_health: float = 120.0
var _attack_cd: float = 0.0
var _ragdoll_spawned: bool = false
var _walk_phase: float = 0.0
var _arms: Array[MeshInstance3D] = []
var _legs: Array[MeshInstance3D] = []


func _ready() -> void:
	add_to_group("physics_props")
	collision_layer = 8
	collision_mask = 1 | 2 | 4

	var body := MeshInstance3D.new()
	var torso := CapsuleMesh.new()
	torso.radius = 0.30
	torso.height = 1.05
	body.mesh = torso
	body.position = Vector3(0, 0.82, 0)
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/npc_skin.gdshader")
	mat.set_shader_parameter("base_color", Color(0.38, 0.45, 0.22))
	mat.set_shader_parameter("bump_strength", 0.65)
	body.material_override = mat
	add_child(body)

	var head := MeshInstance3D.new()
	var head_mesh := SphereMesh.new()
	head_mesh.radius = 0.22
	head_mesh.height = 0.44
	head.mesh = head_mesh
	head.position = Vector3(0, 1.54, 0)
	head.material_override = mat
	add_child(head)

	var headcrab := MeshInstance3D.new()
	var crab_mesh := SphereMesh.new()
	crab_mesh.radius = 0.28
	crab_mesh.height = 0.38
	headcrab.mesh = crab_mesh
	headcrab.position = Vector3(0, 1.72, -0.16)
	var crab_mat := StandardMaterial3D.new()
	crab_mat.albedo_color = Color(0.68, 0.50, 0.28)
	crab_mat.roughness = 0.72
	headcrab.material_override = crab_mat
	add_child(headcrab)

	for side in [-1.0, 1.0]:
		var arm := MeshInstance3D.new()
		var arm_mesh := CapsuleMesh.new()
		arm_mesh.radius = 0.055
		arm_mesh.height = 0.70
		arm.mesh = arm_mesh
		arm.position = Vector3(side * 0.38, 0.76, -0.05)
		arm.rotation_degrees.z = side * 18.0
		arm.material_override = mat
		add_child(arm)
		_arms.append(arm)

		var leg := MeshInstance3D.new()
		var leg_mesh := CapsuleMesh.new()
		leg_mesh.radius = 0.070
		leg_mesh.height = 0.38
		leg.mesh = leg_mesh
		leg.position = Vector3(side * 0.11, 0.28, 0)
		leg.material_override = mat
		add_child(leg)
		_legs.append(leg)

	var col := CollisionShape3D.new()
	var shape := CapsuleShape3D.new()
	shape.radius = 0.34
	shape.height = 1.50
	col.shape = shape
	col.position = Vector3(0, 0.75, 0)
	add_child(col)


func _physics_process(delta: float) -> void:
	if _attack_cd > 0.0:
		_attack_cd -= delta
	if not is_on_floor():
		velocity.y -= SandboxManager.BASE_GRAVITY * delta
	var players := get_tree().get_nodes_in_group("player")
	if players.is_empty():
		move_and_slide()
		return
	var player: Node3D = players[0]
	var to_player := player.global_position - global_position
	to_player.y = 0.0
	if to_player.length_squared() > 0.01:
		_walk_phase += delta * 5.5
		var swing := sin(_walk_phase) * 0.34
		for i in _legs.size():
			_legs[i].rotation.x = swing if i == 0 else -swing
		for i in _arms.size():
			_arms[i].rotation.x = -swing * 0.35 if i == 0 else swing * 0.35
		velocity.x = move_toward(velocity.x, to_player.normalized().x * 2.0, delta * 3.0)
		velocity.z = move_toward(velocity.z, to_player.normalized().z * 2.0, delta * 3.0)
		look_at(global_position + to_player, Vector3.UP)
	if to_player.length() < 1.25 and _attack_cd <= 0.0:
		if player.has_method("take_damage"):
			player.take_damage(18)
		_attack_cd = 1.05
	move_and_slide()


func take_damage(amount: float, hit_pos: Vector3 = Vector3.ZERO) -> void:
	if _ragdoll_spawned:
		return
	health -= amount
	if health <= 0.0:
		_ragdoll_spawned = true
		zombie_died.emit()
		var ragdoll := RagdollBuilder.create_ragdoll("ragdoll_headcrab_zombie", global_position)
		get_parent().add_child(ragdoll)
		SandboxManager.register_prop(ragdoll, "Headcrab Zombie Ragdoll", true)
		queue_free()


func set_frozen(frozen_state: bool) -> void:
	is_frozen = frozen_state


func apply_tint(_tint: Color) -> void:
	pass
