class_name PropFactory
extends RefCounted

## Procedural multi-part physics prop builder for every item in the Spawnmenu.

static func spawn_prop(prop_id: String, world_pos: Vector3, parent: Node3D, add_undo: bool = true) -> Node3D:
	if prop_id.begins_with("ragdoll_"):
		var rag := RagdollBuilder.create_ragdoll(prop_id, world_pos)
		parent.add_child(rag)
		SandboxManager.register_prop(rag, _lookup_name(prop_id), add_undo)
		return rag
	if prop_id == "npc_headcrab_zombie":
		var zombie := HeadcrabZombie.new()
		zombie.position = world_pos
		parent.add_child(zombie)
		SandboxManager.register_prop(zombie, "Headcrab Zombie", add_undo)
		return zombie

	var prop := _create_prop_node(prop_id)
	prop.position = world_pos
	parent.add_child(prop)
	SandboxManager.register_prop(prop, prop.prop_name, add_undo)
	return prop


static func _lookup_name(prop_id: String) -> String:
	for item in SandboxManager.PROP_CATALOG:
		if item["id"] == prop_id:
			return item["name"]
	return prop_id


static func _create_prop_node(prop_id: String) -> PropBase:
	var rb: PropBase
	match prop_id:
		"explosive_barrel":
			rb = ExplosiveBarrel.new()
		"gas_can":
			rb = GasCan.new()
		"bouncy_ball":
			rb = BouncyBall.new()
		"melon":
			rb = Melon.new()
		_:
			rb = PropBase.new()

	rb.prop_id = prop_id
	rb.prop_name = _lookup_name(prop_id)

	match prop_id:
		"wood_crate":
			rb.mass = 18.0
			rb.max_health = 72.0
			rb.breakable_wood = true
			rb.flammable = true
			_add_box(rb, Vector3(0.9, 0.9, 0.9), TextureFactory.make_material("wood_crate", Vector2.ONE, 0.85))
		"metal_crate":
			rb.mass = 45.0
			_add_box(rb, Vector3(1.0, 1.0, 1.0), TextureFactory.make_material("metal_plate", Vector2.ONE, 0.45, 0.6))
		"wood_plank":
			rb.mass = 12.0
			rb.max_health = 48.0
			rb.breakable_wood = true
			rb.flammable = true
			_add_box(rb, Vector3(2.8, 0.12, 0.45), TextureFactory.make_material("wood_plank", Vector2(2, 1), 0.85))
		"metal_plate":
			rb.mass = 36.0
			_add_box(rb, Vector3(2.2, 0.1, 1.4), TextureFactory.make_material("metal_plate", Vector2(2, 1.5), 0.4, 0.7))
		"concrete_block":
			rb.mass = 95.0
			_add_box(rb, Vector3(2.2, 0.9, 0.7), TextureFactory.make_material("concrete", Vector2(2, 1), 0.92))
		"ramp_wedge":
			rb.mass = 60.0
			_build_ramp(rb)
		"explosive_barrel":
			rb.mass = 24.0
			_build_barrel(rb, Color(0.84, 0.16, 0.14), true)
		"blue_barrel":
			rb.mass = 14.0
			_build_barrel(rb, Color(0.16, 0.44, 0.84), false)
		"oil_drum":
			rb.mass = 35.0
			_build_barrel(rb, Color(0.32, 0.36, 0.38), false)
		"traffic_cone":
			rb.mass = 4.0
			_build_cone(rb)
		"sofa":
			rb.mass = 52.0
			rb.flammable = true
			_build_sofa(rb)
		"table":
			rb.mass = 28.0
			rb.max_health = 90.0
			rb.breakable_wood = true
			rb.flammable = true
			_build_table(rb)
		"chair":
			rb.mass = 10.0
			_build_chair(rb)
		"bathtub":
			rb.mass = 58.0
			_build_bathtub(rb)
		"bouncy_ball":
			rb.mass = 3.5
			_build_bouncy_ball(rb)
		"melon":
			rb.mass = 2.4
			rb.max_health = 18.0
			rb.breakable_wood = false
			_build_melon(rb)
		"gas_can":
			rb.mass = 9.0
			rb.flammable = true
			rb.max_health = 28.0
			_build_gas_can(rb)
		"wheel":
			rb.mass = 22.0
			_build_wheel(rb)
		"sawblade":
			rb.mass = 15.0
			_build_sawblade(rb)
		"floor_lamp":
			rb.mass = 8.0
			_build_floor_lamp(rb)
		"wall_lamp":
			rb.mass = 5.0
			_build_wall_lamp(rb)
		"companion_cube":
			rb.mass = 25.0
			_build_companion_cube(rb)
		"buggy_chassis":
			rb.mass = 65.0
			_build_buggy_chassis(rb)
		"camera_prop":
			rb.mass = 6.0
			_build_camera_prop(rb)
		_:
			rb.mass = 15.0
			_add_box(rb, Vector3(0.8, 0.8, 0.8), TextureFactory.make_material("dev_grey", Vector2.ONE, 0.8))

	return rb


static func _add_box(parent: Node3D, size: Vector3, mat: Material, pos: Vector3 = Vector3.ZERO, add_col: bool = true) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = mat
	mi.position = pos
	parent.add_child(mi)
	if add_col:
		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = size
		cs.shape = bs
		cs.position = pos
		parent.add_child(cs)
	return mi


static func _build_barrel(rb: PropBase, col: Color, is_explosive: bool) -> void:
	var body := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.36
	cyl.bottom_radius = 0.36
	cyl.height = 1.15
	body.mesh = cyl
	var mat := TextureFactory.make_pbr_surface(col, "brushed_metal", 0.38 if is_explosive else 0.44, 0.65, Vector2(2, 2), 0.7, 0.25)
	body.material_override = mat
	rb.add_child(body)

	# Rib rings
	for y in [-0.32, 0.32, 0.56, -0.56]:
		var ring := MeshInstance3D.new()
		var rm := CylinderMesh.new()
		rm.top_radius = 0.38
		rm.bottom_radius = 0.38
		rm.height = 0.045
		ring.mesh = rm
		ring.material_override = mat
		ring.position = Vector3(0, y, 0)
		rb.add_child(ring)

	if is_explosive:
		var band := MeshInstance3D.new()
		band.add_to_group("ignore_tint")
		var bm := CylinderMesh.new()
		bm.top_radius = 0.368
		bm.bottom_radius = 0.368
		bm.height = 0.22
		band.mesh = bm
		var hmat := TextureFactory.make_material("hazard", Vector2(4, 1), 0.5)
		band.material_override = hmat
		rb.add_child(band)

	var cs := CollisionShape3D.new()
	var csh := CylinderShape3D.new()
	csh.radius = 0.37
	csh.height = 1.16
	cs.shape = csh
	rb.add_child(cs)


static func _build_ramp(rb: PropBase) -> void:
	# Sloped prism built via PrismMesh rotated so slope rises toward -Z
	var mi := MeshInstance3D.new()
	var pm := PrismMesh.new()
	pm.left_to_right = 1.0 # right triangle slope
	pm.size = Vector3(2.8, 1.1, 2.2)
	mi.mesh = pm
	mi.material_override = TextureFactory.make_material("dev_orange", Vector2(2, 2), 0.75)
	mi.rotation.y = PI * 0.5
	rb.add_child(mi)

	var cs := CollisionShape3D.new()
	cs.shape = pm.create_convex_shape()
	cs.rotation.y = PI * 0.5
	rb.add_child(cs)


static func _build_cone(rb: PropBase) -> void:
	var base := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.42, 0.05, 0.42)
	base.mesh = bm
	var orange := StandardMaterial3D.new()
	orange.albedo_color = Color(0.96, 0.40, 0.06)
	orange.roughness = 0.55
	base.material_override = orange
	base.position = Vector3(0, -0.32, 0)
	rb.add_child(base)

	var cone := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.045
	cm.bottom_radius = 0.16
	cm.height = 0.65
	cone.mesh = cm
	cone.material_override = orange
	cone.position = Vector3(0, 0.02, 0)
	rb.add_child(cone)

	var stripe := MeshInstance3D.new()
	stripe.add_to_group("ignore_tint")
	var sm := CylinderMesh.new()
	sm.top_radius = 0.095
	sm.bottom_radius = 0.125
	sm.height = 0.14
	stripe.mesh = sm
	var wmat := StandardMaterial3D.new()
	wmat.albedo_color = Color(0.95, 0.95, 0.95)
	stripe.material_override = wmat
	stripe.position = Vector3(0, 0.06, 0)
	rb.add_child(stripe)

	var cs := CollisionShape3D.new()
	var csh := CylinderShape3D.new()
	csh.radius = 0.18
	csh.height = 0.7
	cs.shape = csh
	rb.add_child(cs)


static func _build_sofa(rb: PropBase) -> void:
	var mat := TextureFactory.make_pbr_surface(Color(0.62, 0.24, 0.22), "fabric", 0.92, 0.0, Vector2(4, 3), 0.75)
	_add_box(rb, Vector3(2.1, 0.36, 0.9), mat, Vector3(0, -0.18, 0))
	_add_box(rb, Vector3(2.1, 0.55, 0.22), mat, Vector3(0, 0.24, -0.34))
	_add_box(rb, Vector3(0.24, 0.48, 0.9), mat, Vector3(-0.93, 0.1, 0))
	_add_box(rb, Vector3(0.24, 0.48, 0.9), mat, Vector3(0.93, 0.1, 0))


static func _build_table(rb: PropBase) -> void:
	var wmat := TextureFactory.make_material("wood_plank", Vector2(2, 1), 0.8)
	_add_box(rb, Vector3(1.8, 0.09, 1.0), wmat, Vector3(0, 0.36, 0))
	for x in [-0.78, 0.78]:
		for z in [-0.4, 0.4]:
			_add_box(rb, Vector3(0.09, 0.72, 0.09), wmat, Vector3(x, -0.04, z))


static func _build_chair(rb: PropBase) -> void:
	var seat_mat := TextureFactory.make_pbr_surface(Color(0.24, 0.28, 0.36), "fabric", 0.86, 0.0, Vector2(2, 2), 0.65)
	var leg_mat := TextureFactory.make_material("metal_dark", Vector2.ONE, 0.4, 0.75)
	_add_box(rb, Vector3(0.52, 0.08, 0.52), seat_mat, Vector3(0, 0.05, 0))
	_add_box(rb, Vector3(0.52, 0.52, 0.08), seat_mat, Vector3(0, 0.34, -0.22))
	for x in [-0.21, 0.21]:
		for z in [-0.21, 0.21]:
			_add_box(rb, Vector3(0.05, 0.45, 0.05), leg_mat, Vector3(x, -0.21, z))


static func _build_bathtub(rb: PropBase) -> void:
	var mat := TextureFactory.make_pbr_surface(Color(0.94, 0.96, 0.98), "concrete_clean", 0.18, 0.05, Vector2(2, 2), 0.2, 0.92)
	_add_box(rb, Vector3(1.8, 0.1, 0.86), mat, Vector3(0, -0.25, 0))
	_add_box(rb, Vector3(1.8, 0.52, 0.1), mat, Vector3(0, 0.04, -0.38))
	_add_box(rb, Vector3(1.8, 0.52, 0.1), mat, Vector3(0, 0.04, 0.38))
	_add_box(rb, Vector3(0.1, 0.52, 0.66), mat, Vector3(-0.85, 0.04, 0))
	_add_box(rb, Vector3(0.1, 0.52, 0.66), mat, Vector3(0.85, 0.04, 0))


static func _build_bouncy_ball(rb: PropBase) -> void:
	var mi := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.28
	sm.height = 0.56
	mi.mesh = sm
	var palette := [Color(0.2, 0.9, 0.35), Color(0.95, 0.25, 0.45), Color(0.2, 0.72, 1.0), Color(0.98, 0.8, 0.18)]
	var col: Color = palette[randi() % palette.size()]
	var mat := TextureFactory.make_pbr_surface(col, "knurled", 0.16, 0.05, Vector2(3, 2), 0.25, 0.88, 0.25)
	mi.material_override = mat
	rb.add_child(mi)

	var cs := CollisionShape3D.new()
	var ss := SphereShape3D.new()
	ss.radius = 0.28
	cs.shape = ss
	rb.add_child(cs)


static func _build_melon(rb: PropBase) -> void:
	var mi := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.34
	sm.height = 0.68
	mi.mesh = sm
	mi.material_override = TextureFactory.make_pbr_surface(
		Color(0.18, 0.48, 0.20),
		"knurled",
		0.82,
		0.05,
		Vector2(3, 2),
		0.35,
		0.72
	)
	rb.add_child(mi)

	var stripe_mat := StandardMaterial3D.new()
	stripe_mat.albedo_color = Color(0.28, 0.58, 0.24)
	for angle in [-0.16, 0.16]:
		var stripe := MeshInstance3D.new()
		var stripe_mesh := TorusMesh.new()
		stripe_mesh.inner_radius = 0.315
		stripe_mesh.outer_radius = 0.325
		stripe.mesh = stripe_mesh
		stripe.material_override = stripe_mat
		stripe.rotation.z = angle
		stripe.scale = Vector3(1.0, 1.08, 1.0)
		rb.add_child(stripe)

	var cs := CollisionShape3D.new()
	var ss := SphereShape3D.new()
	ss.radius = 0.34
	cs.shape = ss
	rb.add_child(cs)


static func _build_gas_can(rb: PropBase) -> void:
	var body := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.58, 0.72, 0.34)
	body.mesh = bm
	var mat := TextureFactory.make_pbr_surface(Color(0.75, 0.12, 0.08), "metal_plate", 0.38, 0.55, Vector2(2, 2), 0.55)
	body.material_override = mat
	rb.add_child(body)

	var handle := MeshInstance3D.new()
	var ht := TorusMesh.new()
	ht.inner_radius = 0.11
	ht.outer_radius = 0.16
	handle.mesh = ht
	handle.scale = Vector3(0.8, 1.0, 0.35)
	handle.position = Vector3(0, 0.48, 0)
	handle.material_override = mat
	rb.add_child(handle)

	var cap := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.055
	cm.bottom_radius = 0.065
	cm.height = 0.09
	cap.mesh = cm
	cap.material_override = mat
	cap.position = Vector3(0.19, 0.31, -0.08)
	rb.add_child(cap)

	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(0.58, 0.72, 0.34)
	cs.shape = bs
	rb.add_child(cs)


static func _build_wheel(rb: PropBase) -> void:
	var tire := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.45
	cm.bottom_radius = 0.45
	cm.height = 0.26
	tire.mesh = cm
	tire.rotation.z = PI * 0.5
	var tmat := TextureFactory.make_pbr_surface(Color(0.15, 0.15, 0.17), "rubber_tread", 0.86, 0.02, Vector2(4, 1), 1.1)
	tire.material_override = tmat
	rb.add_child(tire)

	var rim := MeshInstance3D.new()
	rim.add_to_group("ignore_tint")
	var rm := CylinderMesh.new()
	rm.top_radius = 0.24
	rm.bottom_radius = 0.24
	rm.height = 0.28
	rim.mesh = rm
	rim.rotation.z = PI * 0.5
	var rmat := TextureFactory.make_material("metal_plate", Vector2.ONE, 0.3, 0.8)
	rim.material_override = rmat
	rb.add_child(rim)

	var cs := CollisionShape3D.new()
	var csh := CylinderShape3D.new()
	csh.radius = 0.45
	csh.height = 0.26
	cs.shape = csh
	cs.rotation.z = PI * 0.5
	rb.add_child(cs)


static func _build_sawblade(rb: PropBase) -> void:
	var blade := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.52
	cm.bottom_radius = 0.52
	cm.height = 0.04
	blade.mesh = cm
	var mat := TextureFactory.make_material("metal_plate", Vector2.ONE, 0.25, 0.85)
	blade.material_override = mat
	rb.add_child(blade)

	var hub := MeshInstance3D.new()
	hub.add_to_group("ignore_tint")
	var hm := CylinderMesh.new()
	hm.top_radius = 0.12
	hm.bottom_radius = 0.12
	hm.height = 0.07
	hub.mesh = hm
	var hmat := StandardMaterial3D.new()
	hmat.albedo_color = Color(0.62, 0.18, 0.14)
	hub.material_override = hmat
	rb.add_child(hub)

	var cs := CollisionShape3D.new()
	var csh := CylinderShape3D.new()
	csh.radius = 0.52
	csh.height = 0.05
	cs.shape = csh
	rb.add_child(cs)
	rb.angular_velocity = Vector3(0, 12.0, 0)


static func _build_floor_lamp(rb: PropBase) -> void:
	var metal := TextureFactory.make_pbr_surface(Color(0.18, 0.20, 0.22), "brushed_metal", 0.32, 0.75)
	var shade_mat := TextureFactory.make_pbr_surface(Color(0.92, 0.78, 0.48), "fabric", 0.6, 0.0)

	_add_box(rb, Vector3(0.58, 0.055, 0.58), metal, Vector3(0, -0.72, 0))
	var pole := MeshInstance3D.new()
	var pm := CylinderMesh.new()
	pm.top_radius = 0.035
	pm.bottom_radius = 0.035
	pm.height = 1.25
	pole.mesh = pm
	pole.position = Vector3(0, -0.08, 0)
	pole.material_override = metal
	rb.add_child(pole)

	var shade := MeshInstance3D.new()
	var sm := CylinderMesh.new()
	sm.top_radius = 0.28
	sm.bottom_radius = 0.42
	sm.height = 0.42
	shade.mesh = sm
	shade.position = Vector3(0, 0.62, 0)
	shade.material_override = shade_mat
	rb.add_child(shade)

	var bulb := OmniLight3D.new()
	bulb.light_color = Color(1.0, 0.82, 0.54)
	bulb.light_energy = 3.2
	bulb.omni_range = 10.0
	bulb.shadow_enabled = true
	bulb.position = Vector3(0, 0.58, 0)
	rb.add_child(bulb)

	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(0.58, 1.55, 0.58)
	cs.shape = bs
	cs.position = Vector3(0, -0.05, 0)
	rb.add_child(cs)


static func _build_wall_lamp(rb: PropBase) -> void:
	var metal := TextureFactory.make_pbr_surface(Color(0.18, 0.20, 0.22), "brushed_metal", 0.32, 0.75)
	var shade_mat := TextureFactory.make_pbr_surface(Color(0.96, 0.84, 0.58), "fabric", 0.55, 0.0)

	var bracket := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.42, 0.08, 0.12)
	bracket.mesh = bm
	bracket.material_override = metal
	rb.add_child(bracket)

	var shade := MeshInstance3D.new()
	var sm := CylinderMesh.new()
	sm.top_radius = 0.15
	sm.bottom_radius = 0.24
	sm.height = 0.28
	shade.mesh = sm
	shade.position = Vector3(0, -0.12, -0.14)
	shade.rotation.x = PI * 0.5
	shade.material_override = shade_mat
	rb.add_child(shade)

	var bulb := OmniLight3D.new()
	bulb.light_color = Color(1.0, 0.86, 0.62)
	bulb.light_energy = 2.8
	bulb.omni_range = 8.0
	bulb.shadow_enabled = true
	bulb.position = Vector3(0, -0.12, -0.18)
	rb.add_child(bulb)

	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(0.42, 0.32, 0.28)
	cs.shape = bs
	rb.add_child(cs)


static func _build_companion_cube(rb: PropBase) -> void:
	var base_mat := TextureFactory.make_pbr_surface(Color(0.32, 0.34, 0.38), "brushed_metal", 0.42, 0.65, Vector2.ONE, 0.7)
	_add_box(rb, Vector3(0.82, 0.82, 0.82), base_mat)

	var pink_mat := TextureFactory.make_pbr_surface(Color(0.95, 0.45, 0.72), "brushed_metal", 0.28, 0.25, Vector2.ONE, 0.4, 0.6, 0.65)
	_add_box(rb, Vector3(0.86, 0.28, 0.28), pink_mat, Vector3.ZERO, false)
	_add_box(rb, Vector3(0.28, 0.86, 0.28), pink_mat, Vector3.ZERO, false)
	_add_box(rb, Vector3(0.28, 0.28, 0.86), pink_mat, Vector3.ZERO, false)


static func _build_camera_prop(rb: PropBase) -> void:
	var dark := StandardMaterial3D.new()
	dark.albedo_color = Color(0.12, 0.14, 0.16)
	dark.metallic = 0.55
	dark.roughness = 0.38
	var lens := StandardMaterial3D.new()
	lens.albedo_color = Color(0.08, 0.22, 0.30)
	lens.metallic = 0.72
	lens.roughness = 0.12

	_add_box(rb, Vector3(0.38, 0.28, 0.30), dark, Vector3(0, 0.12, 0))
	var lens_mesh := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.105
	cyl.bottom_radius = 0.105
	cyl.height = 0.035
	cyl.radial_segments = 12
	lens_mesh.mesh = cyl
	lens_mesh.material_override = lens
	lens_mesh.position = Vector3(0, 0.12, -0.175)
	lens_mesh.rotation_degrees.x = 90.0
	rb.add_child(lens_mesh)

	var mount := MeshInstance3D.new()
	var mount_mesh := CylinderMesh.new()
	mount_mesh.top_radius = 0.055
	mount_mesh.bottom_radius = 0.055
	mount_mesh.height = 0.32
	mount_mesh.radial_segments = 10
	mount.mesh = mount_mesh
	mount.material_override = dark
	mount.position = Vector3(0, -0.20, 0)
	rb.add_child(mount)


static func _build_buggy_chassis(rb: PropBase) -> void:
	var frame_mat := TextureFactory.make_pbr_surface(Color(0.84, 0.62, 0.16), "brushed_metal", 0.35, 0.72, Vector2(2, 2), 0.6, 0.35)
	_add_box(rb, Vector3(1.3, 0.14, 2.6), frame_mat, Vector3(0, -0.1, 0))
	_add_box(rb, Vector3(1.1, 0.1, 0.9), frame_mat, Vector3(0, 0.55, 0.1))
	for x in [-0.52, 0.52]:
		_add_box(rb, Vector3(0.08, 0.68, 0.08), frame_mat, Vector3(x, 0.24, -0.35))
		_add_box(rb, Vector3(0.08, 0.68, 0.08), frame_mat, Vector3(x, 0.24, 0.55))
	var seat_mat := TextureFactory.make_pbr_surface(Color(0.18, 0.18, 0.2), "fabric", 0.88, 0.0, Vector2(2, 2), 0.7)
	_add_box(rb, Vector3(0.75, 0.36, 0.48), seat_mat, Vector3(0, 0.12, 0.2), false)
