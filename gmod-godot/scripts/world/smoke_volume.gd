class_name SmokeVolume
extends Node3D

const LIFETIME := 20.0

var _age: float = 0.0
var _material: ShaderMaterial
var _drift := Vector3.ZERO
var _time_offset: float = 0.0


static func spawn(parent: Node, world_position: Vector3) -> void:
	if not is_instance_valid(parent):
		return
	var volume := SmokeVolume.new()
	parent.add_child(volume)
	volume.global_position = world_position


func _ready() -> void:
	_drift = Vector3(randf_range(-0.18, 0.18), randf_range(0.12, 0.2), randf_range(-0.18, 0.18))
	_time_offset = randf_range(0.0, 100.0)

	var mesh_instance := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = 1.0
	sphere.height = 2.0
	sphere.radial_segments = 24
	sphere.rings = 16
	mesh_instance.mesh = sphere
	_material = ShaderMaterial.new()
	_material.shader = load("res://shaders/volumetric_smoke.gdshader")
	_material.set_shader_parameter("time_offset", _time_offset)
	mesh_instance.material_override = _material
	add_child(mesh_instance)


func _process(delta: float) -> void:
	_age += delta
	if _age >= LIFETIME:
		queue_free()
		return

	global_position += _drift * delta
	var growth := smoothstep(0.0, 3.0, _age)
	scale = Vector3.ONE * lerpf(0.35, 4.4, growth)
	_material.set_shader_parameter("age", _age)
	_material.set_shader_parameter("fade", 1.0 - smoothstep(14.0, LIFETIME, _age))
