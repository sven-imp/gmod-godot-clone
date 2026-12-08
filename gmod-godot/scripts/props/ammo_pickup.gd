class_name AmmoPickup
extends Area3D

@export var weapon: int = 5
@export var amount: int = 45
@export var respawn_seconds: float = 20.0

var _mesh: MeshInstance3D
var _collision: CollisionShape3D
var _respawn_timer: Timer


func _ready() -> void:
	name = "AmmoPickup"
	collision_layer = 16
	collision_mask = 2
	add_to_group("ammo_pickup")
	body_entered.connect(_on_body_entered)

	_mesh = MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(0.75, 0.45, 0.75)
	_mesh.mesh = box
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(1.0, 0.72, 0.18)
	mat.emission_enabled = true
	mat.emission = Color(0.55, 0.28, 0.03)
	mat.emission_energy_multiplier = 1.8
	_mesh.material_override = mat
	add_child(_mesh)

	_collision = CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(0.9, 0.6, 0.9)
	_collision.shape = shape
	add_child(_collision)

	_respawn_timer = Timer.new()
	_respawn_timer.one_shot = true
	_respawn_timer.timeout.connect(_respawn)
	add_child(_respawn_timer)


func _on_body_entered(body: Node) -> void:
	if not body is GModPlayer:
		return
	var player := body as GModPlayer
	if player.add_reserve_ammo(weapon, amount):
		_collect()


func _collect() -> void:
	visible = false
	monitoring = false
	monitorable = false
	if is_inside_tree():
		_respawn_timer.start(respawn_seconds)


func _respawn() -> void:
	visible = true
	monitoring = true
	monitorable = true
