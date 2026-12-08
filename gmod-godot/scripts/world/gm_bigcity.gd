class_name GmBigCity
extends Node3D

## A large procedural city map with streets, blocks, rooftops, and street lighting.

var props_container: Node3D
var constraints_container: Node3D


func _ready() -> void:
	_setup_environment()
	_build_easter_eggs()
	_build_city()

	props_container = Node3D.new()
	props_container.name = "Props"
	add_child(props_container)
	SandboxManager.props_container = props_container

	constraints_container = Node3D.new()
	constraints_container.name = "Constraints"
	add_child(constraints_container)
	SandboxManager.constraints_container = constraints_container

	add_to_group("gm_bigcity_world")
	_spawn_starter_props()
	var ammo_pickup := AmmoPickup.new()
	ammo_pickup.weapon = SandboxManager.Weapon.PISTOL
	ammo_pickup.amount = 24
	ammo_pickup.position = Vector3(8.0, 1.0, 8.0)
	add_child(ammo_pickup)


func is_point_underwater(_pos: Vector3) -> bool:
	return false


func _build_easter_eggs() -> void:
	MapEasterEggs.add_sign(
		self,
		"CITY LIMITS\nNPC routefinding: loading...",
		Vector3(-72.0, 3.1, -18.0),
		Vector2(6.4, 1.8),
		Vector3(0.0, 90.0, 0.0)
	)
	MapEasterEggs.add_sign(
		self,
		"ROAD WORK AHEAD\nLOD 0: approximately 200%",
		Vector3(18.0, 3.1, 78.0),
		Vector2(6.2, 1.8),
		Vector3(0.0, 180.0, 0.0)
	)
	MapEasterEggs.add_sign(
		self,
		"UNREAL DISTRICT\nNanite: busy becoming a road.",
		Vector3(-18.0, 3.1, 78.0),
		Vector2(6.2, 1.8),
		Vector3(0.0, 180.0, 0.0)
	)
	MapEasterEggs.add_sign(
		self,
		"UNITY HIGH STREET\nHere comes the package update.",
		Vector3(72.0, 3.1, -18.0),
		Vector2(6.2, 1.8),
		Vector3(0.0, 270.0, 0.0)
	)
	MapEasterEggs.add_sign(
		self,
		"SOURCE CITY HALL\nFastest route: crouch through an air vent.",
		Vector3(-72.0, 3.1, 18.0),
		Vector2(6.4, 1.8),
		Vector3(0.0, 90.0, 0.0)
	)


func _setup_environment() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.34, 0.58, 0.82)
	sky_mat.sky_horizon_color = Color(0.72, 0.78, 0.82)
	sky_mat.ground_bottom_color = Color(0.18, 0.20, 0.20)
	sky.sky_material = sky_mat
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.62
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.fog_enabled = true
	env.fog_light_color = Color(0.62, 0.70, 0.78)
	env.fog_density = 0.0008
	var world_env := WorldEnvironment.new()
	world_env.environment = env
	add_child(world_env)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48, 34, 0)
	sun.light_energy = 1.35
	sun.light_color = Color(1.0, 0.96, 0.86)
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 180.0
	add_child(sun)


func _make_static_box(
	size: Vector3,
	pos: Vector3,
	mat: Material,
	surface_group: String = "surface_concrete"
) -> StaticBody3D:
	var body := DestructibleWorldPiece.new()
	body.collision_layer = 1
	body.collision_mask = 0
	body.position = pos
	body.add_to_group("world_geometry")
	body.add_to_group(surface_group)
	body.configure(size)

	var mesh := MeshInstance3D.new()
	mesh.name = "Mesh"
	var box := BoxMesh.new()
	box.size = size
	mesh.mesh = box
	mesh.material_override = mat
	body.add_child(mesh)

	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	collision.shape = shape
	body.add_child(collision)

	add_child(body)
	return body


func _build_city() -> void:
	var asphalt := TextureFactory.make_material("asphalt", Vector2(180, 180), 0.92)
	var sidewalk_mat := TextureFactory.make_material("concrete", Vector2(80, 80), 0.9)
	var brick := TextureFactory.make_material("brick", Vector2(4, 3), 0.88)
	var concrete := TextureFactory.make_material("concrete_clean", Vector2(5, 5), 0.86)
	var dark_concrete := TextureFactory.make_material("concrete_dark", Vector2(5, 5), 0.88)
	var dev := TextureFactory.make_material("dev_orange", Vector2(4, 4), 0.75)

	_make_static_box(Vector3(240, 2.0, 240), Vector3(0, -1.0, 0), asphalt)

	# Broad intersecting avenues and raised sidewalks.
	for offset in [-80.0, -40.0, 0.0, 40.0, 80.0]:
		_make_static_box(Vector3(12.0, 0.12, 240), Vector3(offset, 0.08, 0), sidewalk_mat)
		_make_static_box(Vector3(240, 0.12, 12.0), Vector3(0, 0.08, offset), sidewalk_mat)

	# Road markings along the main axes.
	for offset in [-80.0, -40.0, 0.0, 40.0, 80.0]:
		for z in range(-110, 111, 12):
			_make_static_box(Vector3(0.18, 0.015, 5.0), Vector3(offset, 0.15, float(z)), dev)
		for x in range(-110, 111, 12):
			_make_static_box(Vector3(5.0, 0.015, 0.18), Vector3(float(x), 0.15, offset), dev)

	# City blocks, each filled with varied buildings.
	var centers: Array[Vector2] = [
		Vector2(-60, -60), Vector2(-20, -60), Vector2(20, -60), Vector2(60, -60),
		Vector2(-60, -20), Vector2(-20, -20), Vector2(20, -20), Vector2(60, -20),
		Vector2(-60, 20), Vector2(-20, 20), Vector2(20, 20), Vector2(60, 20),
		Vector2(-60, 60), Vector2(-20, 60), Vector2(20, 60), Vector2(60, 60),
	]
	var block_index := 0
	for center in centers:
		block_index += 1
		var width := 22.0
		var depth := 22.0
		var height := 10.0 + float((block_index * 7) % 42)
		var mat := brick if block_index % 3 == 0 else (concrete if block_index % 3 == 1 else dark_concrete)
		var building := _make_static_box(Vector3(width, height, depth), Vector3(center.x, height * 0.5, center.y), mat)
		building.add_to_group("building_structure")
		var roof := _make_static_box(Vector3(width + 0.8, 0.7, depth + 0.8), Vector3(center.x, height + 0.35, center.y), dev)
		roof.add_to_group("building_structure")

		# A few roof structures make the skyline and rooftops more interesting.
		if block_index % 2 == 0:
			var rooftop := _make_static_box(Vector3(5.0, 3.0, 5.0), Vector3(center.x - 6.0, height + 1.5, center.y), concrete)
			rooftop.add_to_group("building_structure")
		if block_index % 4 == 0:
			var rooftop_addition := _make_static_box(Vector3(7.0, 1.8, 4.0), Vector3(center.x + 5.0, height + 0.9, center.y + 4.0), brick)
			rooftop_addition.add_to_group("building_structure")

	# Perimeter walls keep the city bounded and readable.
	_make_static_box(Vector3(240, 14.0, 2.0), Vector3(0, 6.0, -120), concrete)
	_make_static_box(Vector3(240, 14.0, 2.0), Vector3(0, 6.0, 120), concrete)
	_make_static_box(Vector3(2.0, 14.0, 240), Vector3(-120, 6.0, 0), concrete)
	_make_static_box(Vector3(2.0, 14.0, 240), Vector3(120, 6.0, 0), concrete)

	# Street lights at major intersections.
	var lamp_mat := TextureFactory.make_material("metal", Vector2(1, 1), 0.35)
	for x in [-40.0, 40.0]:
		for z in [-40.0, 40.0]:
			_make_street_light(Vector3(x - 7.0, 0.0, z - 7.0), lamp_mat)


func _make_street_light(pos: Vector3, mat: Material) -> void:
	var pole := _make_static_box(Vector3(0.35, 5.8, 0.35), Vector3(pos.x, 2.9, pos.z), mat)
	pole.add_to_group("surface_metal")
	var lamp := OmniLight3D.new()
	lamp.position = Vector3(pos.x, 5.9, pos.z)
	lamp.light_color = Color(1.0, 0.82, 0.58)
	lamp.light_energy = 2.2
	lamp.omni_range = 13.0
	add_child(lamp)


func _spawn_starter_props() -> void:
	PropFactory.spawn_prop("wood_crate", Vector3(-6, 0.9, -5), props_container, false)
	PropFactory.spawn_prop("metal_crate", Vector3(-4.7, 0.9, -5.1), props_container, false)
	PropFactory.spawn_prop("bouncy_ball", Vector3(2.2, 1.2, -3.5), props_container, false)
	PropFactory.spawn_prop("melon", Vector3(3.2, 0.9, -3.5), props_container, false)
	PropFactory.spawn_prop("explosive_barrel", Vector3(6.5, 0.9, -6), props_container, false)
