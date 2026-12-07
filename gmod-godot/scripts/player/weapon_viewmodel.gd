class_name WeaponViewmodel
extends Node3D

## Detailed multi-part Half-Life 2 / GMod first-person viewmodels with animated cores, claws, cylinder, and hands.

var _models: Dictionary = {}
var _muzzle_points: Dictionary = {}

# Animated weapon parts
var _phys_core: Node3D
var _phys_claws: Array[Node3D] = []
var _phys_light: OmniLight3D
var _phys_active: bool = false
var _phys_claw_open: float = 0.0

var _grav_core: Node3D
var _grav_claws: Array[Node3D] = []
var _grav_light: OmniLight3D
var _grav_active: bool = false
var _grav_claw_open: float = 0.0

var _tool_cylinder: Node3D
var _tool_target_spin: float = 0.0
var _tool_current_spin: float = 0.0

var _smg_flash: Node3D
var _ar2_flash: Node3D
var _smg_flash_light: OmniLight3D

# Motion state
var _bob_phase: float = 0.0
var _idle_phase: float = 0.0
var _recoil_z: float = 0.0
var _recoil_pitch: float = 0.0
var _equip_drop: float = 0.0
var _swing_phase: float = 0.0
var _reload_phase: float = 0.0
var _sway_offset: Vector2 = Vector2.ZERO
var _base_pos := Vector3(0.23, -0.21, -0.38)


func _ready() -> void:
	position = _base_pos
	if OS.has_feature("mobile") or OS.has_feature("android") or OS.has_feature("ios"):
		_base_pos = Vector3(0.18, -0.19, -0.34)
		scale = Vector3.ONE * 0.82
		position = _base_pos
	_build_physgun()
	_build_gravgun()
	_build_toolgun()
	_build_crowbar()
	_build_smg()
	_build_shotgun()
	_build_ar2()
	_build_crossbow()
	_build_rocket_launcher()
	_build_grenade()
	_build_smoke_grenade()
	_build_pistol()
	_build_revolver()
	_build_awp()
	_build_ak201()
	_build_glock_19x()
	_build_banana_launcher()
	_build_air_horn()
	set_weapon(SandboxManager.current_weapon)
	_set_viewmodel_render_layer()


func set_weapon(weapon_idx: int) -> void:
	for k in _models:
		_models[k].visible = (k == weapon_idx)
	_equip_drop = 0.16
	_recoil_z = 0.04


func _set_viewmodel_render_layer() -> void:
	_set_visual_layer(self, 2)


func _set_visual_layer(node: Node, layer: int) -> void:
	if node is VisualInstance3D:
		(node as VisualInstance3D).set_layer_mask(1 << (layer - 1))
	for child in node.get_children():
		_set_visual_layer(child, layer)


func set_physgun_active(active: bool) -> void:
	_phys_active = active


func set_gravgun_active(active: bool) -> void:
	_grav_active = active


func trigger_fire_anim(weapon_idx: int) -> void:
	match weapon_idx:
		SandboxManager.Weapon.CROWBAR:
			_swing_phase = 1.0
		SandboxManager.Weapon.TOOLGUN:
			_recoil_z = 0.048
			_recoil_pitch = 0.12
			_tool_target_spin += TAU / 6.0
		SandboxManager.Weapon.SMG:
			_recoil_z = 0.042
			_recoil_pitch = 0.045
			if _smg_flash:
				_smg_flash.visible = true
				_smg_flash.rotation.z = randf() * TAU
				if _smg_flash_light:
					_smg_flash_light.light_energy = 2.8
				get_tree().create_timer(0.045).timeout.connect(func():
					if is_instance_valid(_smg_flash):
						_smg_flash.visible = false
					if is_instance_valid(_smg_flash_light):
						_smg_flash_light.light_energy = 0.0
				)
		SandboxManager.Weapon.SHOTGUN:
			_recoil_z = 0.10
			_recoil_pitch = 0.10
		SandboxManager.Weapon.AR2:
			_recoil_z = 0.065
			_recoil_pitch = 0.06
			if _ar2_flash:
				_ar2_flash.visible = true
				_ar2_flash.rotation.z = randf() * TAU
				get_tree().create_timer(0.045).timeout.connect(func():
					if is_instance_valid(_ar2_flash):
						_ar2_flash.visible = false
				)
		SandboxManager.Weapon.CROSSBOW:
			_recoil_z = 0.12
			_recoil_pitch = 0.08
		SandboxManager.Weapon.ROCKET_LAUNCHER:
			_recoil_z = 0.18
			_recoil_pitch = 0.14
		SandboxManager.Weapon.GRENADE:
			_recoil_z = 0.06
			_swing_phase = 0.7
		SandboxManager.Weapon.SMOKE_GRENADE:
			_recoil_z = 0.06
			_swing_phase = 0.7
		SandboxManager.Weapon.GRAVGUN:
			_recoil_z = 0.085
			_recoil_pitch = 0.09
		SandboxManager.Weapon.PISTOL:
			_recoil_z = 0.055
			_recoil_pitch = 0.055
		SandboxManager.Weapon.REVOLVER:
			_recoil_z = 0.095
			_recoil_pitch = 0.11
		SandboxManager.Weapon.AWP:
			_recoil_z = 0.16
			_recoil_pitch = 0.14
		SandboxManager.Weapon.AK201:
			_recoil_z = 0.052
			_recoil_pitch = 0.052
		SandboxManager.Weapon.GLOCK_19X:
			_recoil_z = 0.050
			_recoil_pitch = 0.050
		SandboxManager.Weapon.BANANA_LAUNCHER:
			_recoil_z = 0.11
			_recoil_pitch = 0.09
		SandboxManager.Weapon.AIR_HORN:
			_recoil_z = 0.055
			_swing_phase = 0.7
		_:
			_recoil_z = 0.035


func add_look_sway(rel: Vector2) -> void:
	_sway_offset.x = clampf(_sway_offset.x - rel.x * 0.00016, -0.032, 0.032)
	_sway_offset.y = clampf(_sway_offset.y + rel.y * 0.00016, -0.032, 0.032)


func start_reload() -> void:
	_reload_phase = 1.0


func finish_reload() -> void:
	_reload_phase = 0.0


func update_motion(delta: float, move_speed: float, on_floor: bool) -> void:
	_idle_phase += delta * 2.1
	if on_floor and move_speed > 0.6:
		_bob_phase += delta * (7.2 + move_speed * 0.52)
	else:
		_bob_phase = lerpf(_bob_phase, 0.0, delta * 3.5)

	var bob_x := sin(_bob_phase) * 0.011 if on_floor and move_speed > 0.6 else cos(_idle_phase * 0.7) * 0.0025
	var bob_y := absf(cos(_bob_phase)) * -0.013 if on_floor and move_speed > 0.6 else sin(_idle_phase) * 0.003

	_recoil_z = lerpf(_recoil_z, 0.0, delta * 14.0)
	_recoil_pitch = lerpf(_recoil_pitch, 0.0, delta * 14.0)
	_equip_drop = lerpf(_equip_drop, 0.0, delta * 10.0)
	_swing_phase = lerpf(_swing_phase, 0.0, delta * 10.5)
	if _reload_phase > 0.0:
		_reload_phase = maxf(0.0, _reload_phase - delta * 0.75)
	_sway_offset = _sway_offset.lerp(Vector2.ZERO, delta * 10.0)

	position = _base_pos + Vector3(
		bob_x + _sway_offset.x - _swing_phase * 0.08,
		bob_y + _sway_offset.y - _equip_drop - sin(clampf(_reload_phase, 0.0, 1.0) * PI) * 0.10,
		_recoil_z - _swing_phase * 0.06 + sin(clampf(_reload_phase, 0.0, 1.0) * PI) * 0.05
	)
	rotation = Vector3(
		_recoil_pitch - _equip_drop * 1.4 - _swing_phase * 1.05 - sin(clampf(_reload_phase, 0.0, 1.0) * PI) * 0.48,
		_swing_phase * 0.62 - sin(clampf(_reload_phase, 0.0, 1.0) * PI) * 0.32,
		_swing_phase * 0.55 + sin(clampf(_reload_phase, 0.0, 1.0) * PI) * 0.24
	)

	# Physgun core spin & claw flare
	if _phys_core:
		_phys_core.rotation.z += delta * (6.5 if _phys_active else 1.8)
	_phys_claw_open = lerpf(_phys_claw_open, 1.0 if _phys_active else 0.0, delta * 10.0)
	for c in _phys_claws:
		c.rotation_degrees.x = lerpf(0.0, 14.0, _phys_claw_open)
	if _phys_light:
		_phys_light.light_energy = lerpf(0.55, 1.65, _phys_claw_open)

	# Gravgun core spin & claw flare
	if _grav_core:
		_grav_core.rotation.z += delta * (7.0 if _grav_active else 2.2)
	_grav_claw_open = lerpf(_grav_claw_open, 1.0 if _grav_active else 0.0, delta * 10.0)
	for c in _grav_claws:
		c.rotation_degrees.x = lerpf(0.0, 13.0, _grav_claw_open)
	if _grav_light:
		_grav_light.light_energy = lerpf(0.45, 1.45, _grav_claw_open)

	# Toolgun revolver cylinder spin
	if _tool_cylinder:
		_tool_current_spin = lerpf(_tool_current_spin, _tool_target_spin, delta * 16.0)
		_tool_cylinder.rotation.z = _tool_current_spin


func get_muzzle_world_pos(weapon_idx: int) -> Vector3:
	if _muzzle_points.has(weapon_idx):
		var mp: Node3D = _muzzle_points[weapon_idx]
		if is_instance_valid(mp):
			return mp.global_position
	return global_position


func _mat(col: Color, metal: float = 0.4, rough: float = 0.45, emit: float = 0.0, alpha: float = 1.0, detail: String = "") -> Material:
	var accent := col
	if emit > 0.0:
		accent = Color(minf(1.0, col.r * 1.35), minf(1.0, col.g * 1.35), minf(1.0, col.b * 1.35), col.a)
	elif detail == "knurled":
		accent = col.lerp(Color(0.05, 0.07, 0.09), 0.65)
	elif detail == "fabric":
		accent = col.lerp(Color(0.40, 0.44, 0.48), 0.35)

	return TextureFactory.make_weapon_shader_material(
		Color(col.r, col.g, col.b, alpha),
		accent,
		rough,
		metal,
		emit,
		alpha,
		0.32 if metal > 0.5 else 0.18
	)


func _part(parent: Node3D, mesh: Mesh, mat: Material, pos: Vector3, rot_deg: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	mi.rotation_degrees = rot_deg
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi


func _box(size: Vector3) -> BoxMesh:
	var m := BoxMesh.new()
	m.size = size
	return m


func _cyl(r_top: float, r_bot: float, h: float, segs: int = 16) -> CylinderMesh:
	var m := CylinderMesh.new()
	m.top_radius = r_top
	m.bottom_radius = r_bot
	m.height = h
	m.radial_segments = segs
	return m


func _add_gloved_hand(parent: Node3D, grip_pos: Vector3, rot_deg: Vector3 = Vector3.ZERO, add_sleeve: bool = true) -> void:
	var hand := Node3D.new()
	hand.position = grip_pos
	hand.rotation_degrees = rot_deg
	parent.add_child(hand)

	var glove := _mat(Color(0.14, 0.15, 0.17), 0.05, 0.85, 0.0, 1.0, "knurled")
	var skin := _mat(Color(0.78, 0.62, 0.50), 0.0, 0.72)
	var sleeve := _mat(Color(0.22, 0.25, 0.28), 0.05, 0.88, 0.0, 1.0, "fabric")

	# Palm wrap
	_part(hand, _box(Vector3(0.068, 0.082, 0.078)), glove, Vector3(0, 0, 0))
	# Knuckles / fingers
	_part(hand, _box(Vector3(0.064, 0.062, 0.028)), skin, Vector3(0, -0.005, -0.042))
	# Thumb
	_part(hand, _cyl(0.013, 0.015, 0.058, 10), skin, Vector3(-0.036, 0.025, -0.015), Vector3(55, 0, 20))
	if add_sleeve:
		_part(hand, _cyl(0.042, 0.048, 0.26, 12), sleeve, Vector3(0.02, -0.09, 0.14), Vector3(62, 0, -8))


func _build_physgun() -> void:
	var root := Node3D.new()
	add_child(root)
	_models[SandboxManager.Weapon.PHYSGUN] = root

	var body_mat := _mat(Color(0.18, 0.21, 0.25), 0.75, 0.34)
	var steel := _mat(Color(0.54, 0.58, 0.64), 0.88, 0.24)
	var cyan_glow := _mat(Color(0.24, 0.82, 1.0), 0.0, 0.15, 3.6)
	var glass := _mat(Color(0.65, 0.90, 1.0), 0.1, 0.08, 0.2, 0.28)
	var grip_mat := _mat(Color(0.12, 0.13, 0.15), 0.2, 0.78)

	# Rear chassis & grip
	_part(root, _box(Vector3(0.11, 0.125, 0.22)), body_mat, Vector3(0, 0.0, 0.10))
	_part(root, _box(Vector3(0.125, 0.045, 0.20)), steel, Vector3(0, 0.065, 0.09))
	_part(root, _box(Vector3(0.052, 0.13, 0.062)), grip_mat, Vector3(0, -0.10, 0.12), Vector3(18, 0, 0))
	_add_gloved_hand(root, Vector3(0.005, -0.095, 0.12), Vector3(12, 0, 0), true)

	# Side cooling vent fins with cyan glow slits
	for side in [-1.0, 1.0]:
		_part(root, _box(Vector3(0.018, 0.085, 0.17)), steel, Vector3(side * 0.062, 0.005, 0.09))
		for i in 4:
			_part(root, _box(Vector3(0.008, 0.05, 0.014)), cyan_glow, Vector3(side * 0.071, 0.005, 0.025 + i * 0.042))

	# Glass plasma chamber + spinning inner crystal core
	_part(root, _cyl(0.052, 0.052, 0.17, 20), glass, Vector3(0, 0.005, -0.09), Vector3(90, 0, 0))
	_phys_core = Node3D.new()
	_phys_core.position = Vector3(0, 0.005, -0.09)
	root.add_child(_phys_core)
	_part(_phys_core, _cyl(0.022, 0.022, 0.15, 8), cyan_glow, Vector3.ZERO, Vector3(90, 0, 0))
	for z_off in [-0.045, 0.0, 0.045]:
		var ring := TorusMesh.new()
		ring.inner_radius = 0.024
		ring.outer_radius = 0.038
		_part(_phys_core, ring, cyan_glow, Vector3(0, 0, z_off), Vector3(90, 0, 0))

	# Top bridge rail over glass chamber
	_part(root, _box(Vector3(0.045, 0.024, 0.22)), body_mat, Vector3(0, 0.072, -0.09))
	# Forward emitter collar & glowing torus ring
	_part(root, _cyl(0.064, 0.058, 0.09, 20), steel, Vector3(0, 0.005, -0.21), Vector3(90, 0, 0))
	var collar_torus := TorusMesh.new()
	collar_torus.inner_radius = 0.048
	collar_torus.outer_radius = 0.066
	_part(root, collar_torus, cyan_glow, Vector3(0, 0.005, -0.255), Vector3(90, 0, 0))

	# 3 Articulated claws
	_phys_claws.clear()
	for ang in [90.0, 210.0, 330.0]:
		var mount := Node3D.new()
		mount.position = Vector3(0, 0.005, -0.24)
		mount.rotation_degrees.z = ang
		root.add_child(mount)

		var pivot := Node3D.new()
		pivot.position = Vector3(0, 0.058, 0)
		mount.add_child(pivot)
		_phys_claws.append(pivot)

		_part(pivot, _box(Vector3(0.022, 0.055, 0.08)), body_mat, Vector3(0, 0.022, -0.04), Vector3(-24, 0, 0))
		_part(pivot, _box(Vector3(0.018, 0.022, 0.11)), steel, Vector3(0, 0.036, -0.11), Vector3(14, 0, 0))
		_part(pivot, _box(Vector3(0.016, 0.018, 0.042)), cyan_glow, Vector3(0, 0.022, -0.165), Vector3(28, 0, 0))

	_phys_light = OmniLight3D.new()
	_phys_light.light_color = Color(0.25, 0.85, 1.0)
	_phys_light.omni_range = 1.4
	_phys_light.light_energy = 0.6
	_phys_light.position = Vector3(0, 0.02, -0.15)
	root.add_child(_phys_light)

	var muzzle := Marker3D.new()
	muzzle.position = Vector3(0, 0.005, -0.38)
	root.add_child(muzzle)
	_muzzle_points[SandboxManager.Weapon.PHYSGUN] = muzzle


func _build_gravgun() -> void:
	var root := Node3D.new()
	add_child(root)
	_models[SandboxManager.Weapon.GRAVGUN] = root

	var body_mat := _mat(Color(0.24, 0.22, 0.20), 0.7, 0.42)
	var amber_trim := _mat(Color(0.84, 0.46, 0.10), 0.5, 0.35)
	var copper := _mat(Color(0.72, 0.42, 0.24), 0.85, 0.28)
	var orange_glow := _mat(Color(1.0, 0.56, 0.10), 0.0, 0.18, 3.8)
	var glass := _mat(Color(1.0, 0.78, 0.45), 0.1, 0.08, 0.25, 0.32)

	# Heavy industrial chassis & grips
	_part(root, _box(Vector3(0.125, 0.135, 0.23)), body_mat, Vector3(0, 0.0, 0.10))
	_part(root, _box(Vector3(0.132, 0.048, 0.19)), amber_trim, Vector3(0, 0.072, 0.09))
	_part(root, _box(Vector3(0.055, 0.13, 0.062)), body_mat, Vector3(0, -0.105, 0.12), Vector3(18, 0, 0))
	_add_gloved_hand(root, Vector3(0.005, -0.095, 0.12), Vector3(12, 0, 0), true)

	# Left side pressure gauge & heatsink coils
	_part(root, _cyl(0.028, 0.028, 0.018, 16), copper, Vector3(-0.068, 0.03, 0.08), Vector3(0, 0, 90))
	_part(root, _cyl(0.021, 0.021, 0.021, 16), orange_glow, Vector3(-0.070, 0.03, 0.08), Vector3(0, 0, 90))

	# Amber plasma core inside glass tube
	_part(root, _cyl(0.056, 0.056, 0.17, 20), glass, Vector3(0, 0.005, -0.09), Vector3(90, 0, 0))
	_grav_core = Node3D.new()
	_grav_core.position = Vector3(0, 0.005, -0.09)
	root.add_child(_grav_core)
	_part(_grav_core, _cyl(0.024, 0.024, 0.15, 8), orange_glow, Vector3.ZERO, Vector3(90, 0, 0))
	for z_off in [-0.04, 0.0, 0.04]:
		var ring := TorusMesh.new()
		ring.inner_radius = 0.028
		ring.outer_radius = 0.044
		_part(_grav_core, ring, copper, Vector3(0, 0, z_off), Vector3(90, 0, 0))

	# Forward copper collar
	_part(root, _cyl(0.068, 0.062, 0.09, 20), copper, Vector3(0, 0.005, -0.21), Vector3(90, 0, 0))

	# 3 Heavy amber claws
	_grav_claws.clear()
	for ang in [90.0, 210.0, 330.0]:
		var mount := Node3D.new()
		mount.position = Vector3(0, 0.005, -0.24)
		mount.rotation_degrees.z = ang
		root.add_child(mount)

		var pivot := Node3D.new()
		pivot.position = Vector3(0, 0.062, 0)
		mount.add_child(pivot)
		_grav_claws.append(pivot)

		_part(pivot, _box(Vector3(0.028, 0.06, 0.085)), amber_trim, Vector3(0, 0.024, -0.04), Vector3(-24, 0, 0))
		_part(pivot, _box(Vector3(0.022, 0.024, 0.115)), copper, Vector3(0, 0.038, -0.11), Vector3(14, 0, 0))
		_part(pivot, _box(Vector3(0.018, 0.02, 0.042)), orange_glow, Vector3(0, 0.022, -0.168), Vector3(28, 0, 0))

	_grav_light = OmniLight3D.new()
	_grav_light.light_color = Color(1.0, 0.58, 0.15)
	_grav_light.omni_range = 1.4
	_grav_light.light_energy = 0.5
	_grav_light.position = Vector3(0, 0.02, -0.15)
	root.add_child(_grav_light)

	var muzzle := Marker3D.new()
	muzzle.position = Vector3(0, 0.005, -0.38)
	root.add_child(muzzle)
	_muzzle_points[SandboxManager.Weapon.GRAVGUN] = muzzle


func _build_toolgun() -> void:
	var root := Node3D.new()
	add_child(root)
	_models[SandboxManager.Weapon.TOOLGUN] = root

	var steel := _mat(Color(0.64, 0.67, 0.72), 0.90, 0.24)
	var dark_metal := _mat(Color(0.20, 0.22, 0.25), 0.80, 0.35)
	var wood_grip := _mat(Color(0.42, 0.24, 0.14), 0.05, 0.65, 0.0, 1.0, "wood_plank")
	var screen_glow := _mat(Color(0.16, 0.72, 1.0), 0.0, 0.15, 2.4)
	var copper := _mat(Color(0.80, 0.48, 0.22), 0.85, 0.28)
	var red_wire := _mat(Color(0.88, 0.18, 0.14), 0.1, 0.5)

	# Revolver grip & hand
	_part(root, _box(Vector3(0.042, 0.12, 0.056)), wood_grip, Vector3(0, -0.072, 0.085), Vector3(24, 0, 0))
	_add_gloved_hand(root, Vector3(0.004, -0.072, 0.085), Vector3(16, 0, 0), true)

	# Revolver frame, trigger guard & hammer
	_part(root, _box(Vector3(0.044, 0.072, 0.14)), steel, Vector3(0, 0.005, 0.015))
	_part(root, _box(Vector3(0.014, 0.032, 0.048)), steel, Vector3(0, -0.044, 0.015))
	_part(root, _box(Vector3(0.014, 0.028, 0.022)), dark_metal, Vector3(0, 0.048, 0.072), Vector3(-28, 0, 0))

	# Fluted 6-chamber rotating cylinder
	_tool_cylinder = Node3D.new()
	_tool_cylinder.position = Vector3(0, 0.014, -0.008)
	root.add_child(_tool_cylinder)
	_part(_tool_cylinder, _cyl(0.034, 0.034, 0.074, 18), steel, Vector3.ZERO, Vector3(90, 0, 0))
	for i in 6:
		var a := float(i) * TAU / 6.0
		_part(_tool_cylinder, _cyl(0.009, 0.009, 0.076, 8), dark_metal, Vector3(cos(a) * 0.024, sin(a) * 0.024, 0), Vector3(90, 0, 0))

	# Heavy ventilated barrel + top rib + front sight + cyan diode lens
	_part(root, _cyl(0.018, 0.020, 0.24, 16), steel, Vector3(0, 0.028, -0.17), Vector3(90, 0, 0))
	_part(root, _box(Vector3(0.018, 0.020, 0.23)), steel, Vector3(0, 0.048, -0.165))
	_part(root, _box(Vector3(0.022, 0.022, 0.18)), dark_metal, Vector3(0, 0.006, -0.14))
	_part(root, _box(Vector3(0.006, 0.018, 0.018)), dark_metal, Vector3(0, 0.065, -0.27))
	_part(root, _cyl(0.012, 0.012, 0.015, 12), screen_glow, Vector3(0, 0.028, -0.295), Vector3(90, 0, 0))

	# Top-mounted GMod LCD screen + circuit board + wires + antenna
	_part(root, _box(Vector3(0.076, 0.056, 0.022)), dark_metal, Vector3(0, 0.088, 0.032), Vector3(-22, 0, 0))
	_part(root, _box(Vector3(0.062, 0.042, 0.006)), screen_glow, Vector3(0, 0.090, 0.042), Vector3(-22, 0, 0))
	# Side circuit chip & jumper wires
	_part(root, _box(Vector3(0.010, 0.038, 0.065)), _mat(Color(0.12, 0.44, 0.22), 0.2, 0.6), Vector3(-0.026, 0.054, -0.025))
	_part(root, _cyl(0.004, 0.004, 0.13, 8), red_wire, Vector3(-0.024, 0.055, -0.09), Vector3(90, 0, 0))
	_part(root, _cyl(0.003, 0.003, 0.08, 8), copper, Vector3(0.028, 0.135, 0.025))

	var muzzle := Marker3D.new()
	muzzle.position = Vector3(0, 0.028, -0.31)
	root.add_child(muzzle)
	_muzzle_points[SandboxManager.Weapon.TOOLGUN] = muzzle


func _build_crowbar() -> void:
	var root := Node3D.new()
	add_child(root)
	_models[SandboxManager.Weapon.CROWBAR] = root

	var red := _mat(Color(0.78, 0.13, 0.11), 0.42, 0.36)
	var steel := _mat(Color(0.72, 0.75, 0.80), 0.90, 0.22)

	var bar := Node3D.new()
	bar.position = Vector3(0.02, -0.04, -0.10)
	bar.rotation_degrees = Vector3(24, 8, 12)
	root.add_child(bar)

	# Gloved grip hand near bottom of shaft
	_add_gloved_hand(bar, Vector3(0, -0.14, 0.01), Vector3(-8, 0, 0), true)

	# Main red shaft (8-sided bar)
	_part(bar, _cyl(0.017, 0.017, 0.54, 8), red, Vector3(0, 0.04, 0))
	# Bottom tapered steel chisel tip
	_part(bar, _box(Vector3(0.026, 0.085, 0.014)), steel, Vector3(0, -0.26, 0.01), Vector3(16, 0, 0))

	# Iconic curved pry hook at top
	_part(bar, _cyl(0.016, 0.016, 0.08, 8), steel, Vector3(0, 0.34, -0.016), Vector3(-28, 0, 0))
	_part(bar, _cyl(0.015, 0.016, 0.09, 8), steel, Vector3(0, 0.37, -0.068), Vector3(-76, 0, 0))
	_part(bar, _box(Vector3(0.032, 0.012, 0.075)), steel, Vector3(0, 0.348, -0.132), Vector3(-36, 0, 0))
	# Split-claw forks at tip
	_part(bar, _box(Vector3(0.010, 0.010, 0.036)), steel, Vector3(-0.011, 0.324, -0.168), Vector3(-42, 0, 0))
	_part(bar, _box(Vector3(0.010, 0.010, 0.036)), steel, Vector3(0.011, 0.324, -0.168), Vector3(-42, 0, 0))


func _build_smg() -> void:
	var root := Node3D.new()
	add_child(root)
	_models[SandboxManager.Weapon.SMG] = root

	var body_mat := _mat(Color(0.17, 0.19, 0.22), 0.70, 0.40)
	var steel := _mat(Color(0.45, 0.48, 0.52), 0.88, 0.26)
	var poly := _mat(Color(0.12, 0.13, 0.15), 0.12, 0.72, 0.0, 1.0, "knurled")
	var holo_dot := _mat(Color(0.25, 1.0, 0.45), 0.0, 0.2, 3.5)
	var optic_glass := _mat(Color(0.35, 0.85, 0.75), 0.1, 0.05, 0.1, 0.25)

	# Upper & lower receiver
	_part(root, _box(Vector3(0.058, 0.086, 0.34)), body_mat, Vector3(0, 0.01, -0.04))
	_part(root, _box(Vector3(0.048, 0.022, 0.30)), steel, Vector3(0, 0.058, -0.05)) # Top rail
	# Ejection port & charging handle
	_part(root, _box(Vector3(0.008, 0.024, 0.068)), steel, Vector3(0.030, 0.026, -0.04))
	_part(root, _box(Vector3(0.022, 0.014, 0.028)), steel, Vector3(-0.034, 0.042, -0.12))

	# Pistol grip + extended mag + right hand
	_part(root, _box(Vector3(0.040, 0.125, 0.052)), poly, Vector3(0, -0.082, 0.065), Vector3(18, 0, 0))
	_part(root, _box(Vector3(0.032, 0.16, 0.042)), steel, Vector3(0, -0.10, -0.055), Vector3(12, 0, 0))
	_add_gloved_hand(root, Vector3(0.005, -0.08, 0.068), Vector3(12, 0, 0), true)

	# Forward vertical foregrip + left support hand
	_part(root, _cyl(0.017, 0.018, 0.095, 12), poly, Vector3(0, -0.072, -0.15))
	_add_gloved_hand(root, Vector3(-0.012, -0.078, -0.15), Vector3(8, -18, 0), false)

	# Perforated barrel shroud & extended muzzle barrel
	_part(root, _box(Vector3(0.050, 0.062, 0.14)), body_mat, Vector3(0, 0.014, -0.25))
	_part(root, _cyl(0.014, 0.015, 0.16, 14), steel, Vector3(0, 0.020, -0.34), Vector3(90, 0, 0))
	_part(root, _cyl(0.018, 0.018, 0.036, 12), steel, Vector3(0, 0.020, -0.41), Vector3(90, 0, 0))

	# Collapsible stock rails
	for sx in [-0.033, 0.033]:
		_part(root, _box(Vector3(0.008, 0.012, 0.22)), steel, Vector3(sx, 0.012, 0.08))

	# Reflex holographic sight with glowing reticle dot
	_part(root, _box(Vector3(0.038, 0.014, 0.065)), poly, Vector3(0, 0.072, -0.03))
	_part(root, _box(Vector3(0.006, 0.032, 0.044)), poly, Vector3(-0.018, 0.090, -0.03))
	_part(root, _box(Vector3(0.006, 0.032, 0.044)), poly, Vector3(0.018, 0.090, -0.03))
	_part(root, _box(Vector3(0.036, 0.006, 0.044)), poly, Vector3(0, 0.106, -0.03))
	_part(root, _box(Vector3(0.030, 0.026, 0.004)), optic_glass, Vector3(0, 0.090, -0.03))
	_part(root, _box(Vector3(0.004, 0.004, 0.004)), holo_dot, Vector3(0, 0.090, -0.03))

	# Multi-fin muzzle flash + dynamic light
	_smg_flash = Node3D.new()
	_smg_flash.position = Vector3(0, 0.020, -0.45)
	_smg_flash.visible = false
	root.add_child(_smg_flash)
	var flash_mat := _mat(Color(1.0, 0.84, 0.35), 0.0, 0.2, 5.5)
	_part(_smg_flash, _box(Vector3(0.11, 0.025, 0.04)), flash_mat, Vector3.ZERO)
	_part(_smg_flash, _box(Vector3(0.025, 0.11, 0.04)), flash_mat, Vector3.ZERO)
	_part(_smg_flash, _cyl(0.005, 0.035, 0.11, 8), flash_mat, Vector3(0, 0, -0.04), Vector3(90, 0, 0))

	_smg_flash_light = OmniLight3D.new()
	_smg_flash_light.light_color = Color(1.0, 0.78, 0.32)
	_smg_flash_light.omni_range = 3.0
	_smg_flash_light.light_energy = 0.0
	_smg_flash_light.position = Vector3(0, 0.02, -0.45)
	root.add_child(_smg_flash_light)

	var muzzle := Marker3D.new()
	muzzle.position = Vector3(0, 0.020, -0.44)
	root.add_child(muzzle)
	_muzzle_points[SandboxManager.Weapon.SMG] = muzzle


func _build_shotgun() -> void:
	var root := Node3D.new()
	add_child(root)
	_models[SandboxManager.Weapon.SHOTGUN] = root

	var wood := _mat(Color(0.38, 0.19, 0.08), 0.05, 0.42)
	var steel := _mat(Color(0.28, 0.30, 0.32), 0.82, 0.24)
	var dark := _mat(Color(0.10, 0.11, 0.12), 0.25, 0.62)

	_part(root, _box(Vector3(0.095, 0.105, 0.36)), dark, Vector3(0, 0.0, -0.08))
	_part(root, _cyl(0.027, 0.027, 0.58, 12), steel, Vector3(0, 0.012, -0.44), Vector3(90, 0, 0))
	_part(root, _cyl(0.022, 0.022, 0.55, 12), steel, Vector3(-0.035, -0.018, -0.42), Vector3(90, 0, 0))
	_part(root, _box(Vector3(0.075, 0.13, 0.18)), wood, Vector3(0, -0.105, 0.12), Vector3(18, 0, 0))
	_part(root, _box(Vector3(0.10, 0.10, 0.28)), wood, Vector3(0, -0.02, 0.27))
	_add_gloved_hand(root, Vector3(0.02, -0.09, 0.12), Vector3(12, 0, 0), true)
	_add_gloved_hand(root, Vector3(-0.035, -0.045, -0.28), Vector3(8, -12, 0), false)

	var muzzle := Marker3D.new()
	muzzle.position = Vector3(0, 0.012, -0.76)
	root.add_child(muzzle)
	_muzzle_points[SandboxManager.Weapon.SHOTGUN] = muzzle


func _build_ar2() -> void:
	var root := Node3D.new()
	add_child(root)
	_models[SandboxManager.Weapon.AR2] = root

	var body := _mat(Color(0.18, 0.20, 0.19), 0.68, 0.42)
	var steel := _mat(Color(0.43, 0.46, 0.44), 0.84, 0.3)
	var dark := _mat(Color(0.09, 0.10, 0.10), 0.22, 0.7)
	var orange := _mat(Color(1.0, 0.38, 0.08), 0.0, 0.2, 3.0)

	_part(root, _box(Vector3(0.085, 0.105, 0.31)), body, Vector3(0, 0.02, -0.035))
	_part(root, _box(Vector3(0.072, 0.042, 0.28)), steel, Vector3(0, 0.088, -0.05))
	_part(root, _box(Vector3(0.047, 0.11, 0.1)), dark, Vector3(0, -0.085, 0.055), Vector3(12, 0, 0))
	_part(root, _box(Vector3(0.05, 0.16, 0.055)), dark, Vector3(0, -0.07, -0.085), Vector3(10, 0, 0))
	_add_gloved_hand(root, Vector3(0.005, -0.08, 0.06), Vector3(12, 0, 0), true)
	_add_gloved_hand(root, Vector3(-0.02, -0.07, -0.16), Vector3(8, -12, 0), false)
	_part(root, _cyl(0.017, 0.02, 0.28, 14), steel, Vector3(0, 0.015, -0.31), Vector3(90, 0, 0))
	_part(root, _cyl(0.026, 0.026, 0.08, 12), dark, Vector3(0, 0.015, -0.47), Vector3(90, 0, 0))
	_part(root, _box(Vector3(0.11, 0.045, 0.12)), body, Vector3(0, 0.01, 0.17))
	_part(root, _box(Vector3(0.034, 0.028, 0.09)), orange, Vector3(0, 0.12, -0.065))

	var flash := Node3D.new()
	flash.position = Vector3(0, 0.015, -0.48)
	flash.visible = false
	root.add_child(flash)
	_part(flash, _box(Vector3(0.09, 0.025, 0.025)), orange, Vector3.ZERO)
	_part(flash, _box(Vector3(0.025, 0.09, 0.025)), orange, Vector3.ZERO)
	_ar2_flash = flash

	var muzzle := Marker3D.new()
	muzzle.position = Vector3(0, 0.015, -0.49)
	root.add_child(muzzle)
	_muzzle_points[SandboxManager.Weapon.AR2] = muzzle


func _build_crossbow() -> void:
	var root := Node3D.new()
	add_child(root)
	_models[SandboxManager.Weapon.CROSSBOW] = root

	var frame := _mat(Color(0.22, 0.24, 0.25), 0.75, 0.36)
	var steel := _mat(Color(0.52, 0.55, 0.58), 0.88, 0.24)
	var wood := _mat(Color(0.34, 0.20, 0.11), 0.08, 0.62, 0.0, 1.0, "wood_plank")
	var string_mat := _mat(Color(0.8, 0.82, 0.84), 0.4, 0.3)

	_part(root, _box(Vector3(0.09, 0.095, 0.34)), frame, Vector3(0, 0.005, -0.06))
	_part(root, _box(Vector3(0.07, 0.12, 0.16)), wood, Vector3(0, -0.09, 0.11), Vector3(18, 0, 0))
	_add_gloved_hand(root, Vector3(0.005, -0.075, 0.09), Vector3(12, 0, 0), true)
	_part(root, _box(Vector3(0.036, 0.035, 0.43)), steel, Vector3(0, 0.02, -0.34))
	_part(root, _box(Vector3(0.36, 0.045, 0.07)), frame, Vector3(0, 0.055, -0.29))
	_part(root, _box(Vector3(0.025, 0.16, 0.045)), steel, Vector3(-0.16, 0.075, -0.29), Vector3(0, 0, -28))
	_part(root, _box(Vector3(0.025, 0.16, 0.045)), steel, Vector3(0.16, 0.075, -0.29), Vector3(0, 0, 28))
	_part(root, _cyl(0.009, 0.009, 0.34, 8), string_mat, Vector3(0, 0.08, -0.29))
	_part(root, _cyl(0.012, 0.012, 0.56, 10), steel, Vector3(0, 0.025, -0.54), Vector3(90, 0, 0))

	var muzzle := Marker3D.new()
	muzzle.position = Vector3(0, 0.025, -0.58)
	root.add_child(muzzle)
	_muzzle_points[SandboxManager.Weapon.CROSSBOW] = muzzle


func _build_rocket_launcher() -> void:
	var root := Node3D.new()
	add_child(root)
	_models[SandboxManager.Weapon.ROCKET_LAUNCHER] = root
	var olive := _mat(Color(0.28, 0.34, 0.22), 0.62, 0.48)
	var steel := _mat(Color(0.42, 0.44, 0.40), 0.82, 0.30)
	var dark := _mat(Color(0.10, 0.11, 0.10), 0.30, 0.68)
	_part(root, _cyl(0.075, 0.075, 0.58, 16), olive, Vector3(0, 0.02, -0.26), Vector3(90, 0, 0))
	_part(root, _cyl(0.078, 0.078, 0.035, 16), dark, Vector3(0, 0.02, -0.57), Vector3(90, 0, 0))
	_part(root, _cyl(0.025, 0.025, 0.18, 12), steel, Vector3(0.085, 0.075, -0.20), Vector3(90, 0, 0))
	_part(root, _box(Vector3(0.07, 0.15, 0.12)), dark, Vector3(0, -0.10, 0.02), Vector3(18, 0, 0))
	_add_gloved_hand(root, Vector3(0.01, -0.09, 0.04), Vector3(12, 0, 0), true)
	_add_gloved_hand(root, Vector3(-0.02, -0.04, -0.36), Vector3(8, -12, 0), false)
	var muzzle := Marker3D.new()
	muzzle.position = Vector3(0, 0.02, -0.60)
	root.add_child(muzzle)
	_muzzle_points[SandboxManager.Weapon.ROCKET_LAUNCHER] = muzzle


func _build_grenade() -> void:
	var root := Node3D.new()
	add_child(root)
	_models[SandboxManager.Weapon.GRENADE] = root
	var olive := _mat(Color(0.22, 0.36, 0.18), 0.48, 0.56)
	var steel := _mat(Color(0.38, 0.42, 0.36), 0.72, 0.38)
	_part(root, _cyl(0.105, 0.105, 0.18, 16), olive, Vector3(0.02, -0.06, -0.12))
	_part(root, _cyl(0.055, 0.055, 0.05, 12), steel, Vector3(0.02, 0.055, -0.12))
	_part(root, _box(Vector3(0.075, 0.018, 0.05)), steel, Vector3(0.02, 0.09, -0.12))
	_add_gloved_hand(root, Vector3(0.02, -0.11, -0.04), Vector3(16, 0, 0), true)


func _build_smoke_grenade() -> void:
	var root := Node3D.new()
	add_child(root)
	_models[SandboxManager.Weapon.SMOKE_GRENADE] = root
	var olive := _mat(Color(0.30, 0.39, 0.22), 0.48, 0.56)
	var brass := _mat(Color(0.78, 0.68, 0.26), 0.72, 0.36)
	var cap := _mat(Color(0.17, 0.21, 0.16), 0.40, 0.62)
	_part(root, _cyl(0.105, 0.105, 0.25, 16), olive, Vector3(0.02, -0.02, -0.19))
	_part(root, _cyl(0.11, 0.11, 0.045, 16), brass, Vector3(0.02, -0.07, -0.19))
	_part(root, _cyl(0.065, 0.065, 0.045, 12), cap, Vector3(0.02, 0.13, -0.19))
	_part(root, _box(Vector3(0.07, 0.018, 0.05)), brass, Vector3(0.02, 0.16, -0.19))
	_add_gloved_hand(root, Vector3(0.02, -0.11, -0.04), Vector3(16, 0, 0), true)


func _build_pistol() -> void:
	var root := Node3D.new()
	add_child(root)
	_models[SandboxManager.Weapon.PISTOL] = root
	var steel := _mat(Color(0.28, 0.30, 0.32), 0.82, 0.28)
	var dark := _mat(Color(0.08, 0.09, 0.10), 0.28, 0.68)
	_part(root, _box(Vector3(0.065, 0.075, 0.24)), steel, Vector3(0.02, 0.015, -0.18))
	_part(root, _box(Vector3(0.058, 0.14, 0.075)), dark, Vector3(0.02, -0.105, -0.055), Vector3(12, 0, 0))
	_part(root, _box(Vector3(0.050, 0.018, 0.12)), dark, Vector3(0.02, 0.062, -0.20))
	_add_gloved_hand(root, Vector3(0.02, -0.12, -0.03), Vector3(16, 0, 0), true)
	var muzzle := Marker3D.new()
	muzzle.position = Vector3(0.02, 0.052, -0.32)
	root.add_child(muzzle)
	_muzzle_points[SandboxManager.Weapon.PISTOL] = muzzle


func _build_revolver() -> void:
	var root := Node3D.new()
	add_child(root)
	_models[SandboxManager.Weapon.REVOLVER] = root
	var steel := _mat(Color(0.42, 0.44, 0.46), 0.88, 0.22)
	var wood := _mat(Color(0.34, 0.16, 0.07), 0.08, 0.48)
	var dark := _mat(Color(0.10, 0.11, 0.12), 0.38, 0.58)
	_part(root, _cyl(0.052, 0.052, 0.18, 12), steel, Vector3(0.02, 0.025, -0.18), Vector3(90, 0, 0))
	_part(root, _cyl(0.038, 0.038, 0.17, 12), dark, Vector3(0.02, 0.025, -0.34), Vector3(90, 0, 0))
	_part(root, _box(Vector3(0.085, 0.15, 0.075)), wood, Vector3(0.02, -0.105, -0.04), Vector3(12, 0, 0))
	_add_gloved_hand(root, Vector3(0.02, -0.12, -0.02), Vector3(16, 0, 0), true)
	var muzzle := Marker3D.new()
	muzzle.position = Vector3(0.02, 0.025, -0.43)
	root.add_child(muzzle)
	_muzzle_points[SandboxManager.Weapon.REVOLVER] = muzzle


func _build_ak201() -> void:
	var root := Node3D.new()
	add_child(root)
	_models[SandboxManager.Weapon.AK201] = root
	var polymer := _mat(Color(0.18, 0.22, 0.17), 0.34, 0.56)
	var steel := _mat(Color(0.32, 0.34, 0.34), 0.86, 0.28)
	var dark := _mat(Color(0.07, 0.08, 0.08), 0.42, 0.62)
	_part(root, _box(Vector3(0.075, 0.095, 0.48)), polymer, Vector3(0.02, 0.008, -0.22))
	_part(root, _cyl(0.018, 0.018, 0.58, 12), steel, Vector3(0.02, 0.015, -0.72), Vector3(90, 0, 0))
	_part(root, _cyl(0.027, 0.027, 0.07, 12), dark, Vector3(0.02, 0.015, -1.04), Vector3(90, 0, 0))
	_part(root, _box(Vector3(0.070, 0.17, 0.16)), dark, Vector3(0.02, -0.115, 0.01), Vector3(10, 0, 0))
	_part(root, _box(Vector3(0.090, 0.075, 0.28)), polymer, Vector3(0.02, -0.06, -0.38), Vector3(-8, 0, 0))
	_part(root, _box(Vector3(0.026, 0.032, 0.09)), steel, Vector3(0.02, 0.075, -0.51))
	_add_gloved_hand(root, Vector3(0.02, -0.11, 0.02), Vector3(12, 0, 0), true)
	_add_gloved_hand(root, Vector3(-0.02, -0.055, -0.48), Vector3(8, -12, 0), false)
	var muzzle := Marker3D.new()
	muzzle.position = Vector3(0.02, 0.015, -1.09)
	root.add_child(muzzle)
	_muzzle_points[SandboxManager.Weapon.AK201] = muzzle


func _build_glock_19x() -> void:
	var root := Node3D.new()
	add_child(root)
	_models[SandboxManager.Weapon.GLOCK_19X] = root
	var slide := _mat(Color(0.30, 0.32, 0.34), 0.82, 0.30)
	var frame := _mat(Color(0.10, 0.12, 0.14), 0.30, 0.68)
	var dark := _mat(Color(0.05, 0.06, 0.07), 0.45, 0.58)
	_part(root, _box(Vector3(0.068, 0.080, 0.245)), slide, Vector3(0.02, 0.018, -0.18))
	_part(root, _box(Vector3(0.062, 0.155, 0.082)), frame, Vector3(0.02, -0.105, -0.055), Vector3(8, 0, 0))
	_part(root, _box(Vector3(0.052, 0.018, 0.14)), dark, Vector3(0.02, 0.061, -0.20))
	_part(root, _box(Vector3(0.045, 0.012, 0.06)), dark, Vector3(0.02, 0.100, -0.28))
	_add_gloved_hand(root, Vector3(0.02, -0.12, -0.03), Vector3(16, 0, 0), true)
	var muzzle := Marker3D.new()
	muzzle.position = Vector3(0.02, 0.058, -0.32)
	root.add_child(muzzle)
	_muzzle_points[SandboxManager.Weapon.GLOCK_19X] = muzzle


func _build_awp() -> void:
	var root := Node3D.new()
	add_child(root)
	_models[SandboxManager.Weapon.AWP] = root
	var green := _mat(Color(0.22, 0.34, 0.18), 0.48, 0.48)
	var steel := _mat(Color(0.38, 0.42, 0.44), 0.86, 0.26)
	var dark := _mat(Color(0.08, 0.09, 0.09), 0.30, 0.70)
	var optic_glass := StandardMaterial3D.new()
	optic_glass.albedo_color = Color(0.10, 0.38, 0.55, 0.88)
	optic_glass.metallic = 0.78
	optic_glass.roughness = 0.08
	optic_glass.clearcoat_enabled = true
	optic_glass.clearcoat = 1.0
	optic_glass.clearcoat_roughness = 0.06
	optic_glass.emission_enabled = true
	optic_glass.emission = Color(0.04, 0.22, 0.32)
	optic_glass.emission_energy_multiplier = 0.45
	optic_glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_part(root, _box(Vector3(0.075, 0.09, 0.52)), green, Vector3(0.02, 0.005, -0.18))
	_part(root, _cyl(0.018, 0.018, 0.62, 12), steel, Vector3(0.02, 0.012, -0.64), Vector3(90, 0, 0))
	_part(root, _cyl(0.028, 0.028, 0.08, 12), dark, Vector3(0.02, 0.012, -0.97), Vector3(90, 0, 0))
	_part(root, _box(Vector3(0.058, 0.17, 0.11)), green, Vector3(0.02, -0.12, 0.02), Vector3(14, 0, 0))
	_part(root, _cyl(0.035, 0.035, 0.20, 12), dark, Vector3(0.02, 0.105, -0.18), Vector3(90, 0, 0))
	_part(root, _cyl(0.052, 0.052, 0.06, 16), dark, Vector3(0.02, 0.105, -0.29), Vector3(90, 0, 0))
	_part(root, _cyl(0.043, 0.043, 0.02, 16), optic_glass, Vector3(0.02, 0.105, -0.32), Vector3(90, 0, 0))
	_add_gloved_hand(root, Vector3(0.02, -0.10, 0.02), Vector3(12, 0, 0), true)
	_add_gloved_hand(root, Vector3(-0.02, -0.05, -0.52), Vector3(8, -12, 0), false)
	var muzzle := Marker3D.new()
	muzzle.position = Vector3(0.02, 0.012, -1.01)
	root.add_child(muzzle)
	_muzzle_points[SandboxManager.Weapon.AWP] = muzzle


func _build_banana_launcher() -> void:
	var root := Node3D.new()
	add_child(root)
	_models[SandboxManager.Weapon.BANANA_LAUNCHER] = root

	var yellow := _mat(Color(1.0, 0.82, 0.10), 0.12, 0.42)
	var dark := _mat(Color(0.16, 0.12, 0.04), 0.20, 0.62)
	var orange := _mat(Color(0.96, 0.42, 0.08), 0.30, 0.38)

	_part(root, _cyl(0.072, 0.072, 0.48, 12), yellow, Vector3(0.02, 0.02, -0.26), Vector3(90, 0, 0))
	_part(root, _cyl(0.078, 0.078, 0.055, 12), dark, Vector3(0.02, 0.02, -0.52), Vector3(90, 0, 0))
	_part(root, _box(Vector3(0.075, 0.15, 0.105)), orange, Vector3(0.02, -0.11, -0.02), Vector3(15, 0, 0))
	_part(root, _box(Vector3(0.12, 0.018, 0.12)), yellow, Vector3(0.02, 0.06, -0.38))
	_add_gloved_hand(root, Vector3(0.02, -0.12, -0.01), Vector3(14, 0, 0), true)
	_add_gloved_hand(root, Vector3(-0.02, -0.05, -0.38), Vector3(8, -12, 0), false)

	var muzzle := Marker3D.new()
	muzzle.position = Vector3(0.02, 0.02, -0.57)
	root.add_child(muzzle)
	_muzzle_points[SandboxManager.Weapon.BANANA_LAUNCHER] = muzzle


func _build_air_horn() -> void:
	var root := Node3D.new()
	add_child(root)
	_models[SandboxManager.Weapon.AIR_HORN] = root

	var red := _mat(Color(0.95, 0.12, 0.10), 0.22, 0.42)
	var chrome := _mat(Color(0.68, 0.72, 0.76), 0.86, 0.22)
	var dark := _mat(Color(0.10, 0.10, 0.12), 0.32, 0.68)

	_part(root, _cyl(0.055, 0.055, 0.26, 14), red, Vector3(0.02, -0.04, -0.16), Vector3(90, 0, 0))
	_part(root, _cyl(0.105, 0.055, 0.16, 16), chrome, Vector3(0.02, -0.04, -0.36), Vector3(90, 0, 0))
	_part(root, _cyl(0.058, 0.058, 0.12, 14), red, Vector3(0.02, -0.12, -0.02), Vector3(12, 0, 0))
	_part(root, _cyl(0.018, 0.018, 0.10, 10), dark, Vector3(0.02, 0.08, -0.10), Vector3(90, 0, 0))
	_add_gloved_hand(root, Vector3(0.02, -0.13, -0.01), Vector3(16, 0, 0), true)

	var muzzle := Marker3D.new()
	muzzle.position = Vector3(0.02, -0.04, -0.46)
	root.add_child(muzzle)
	_muzzle_points[SandboxManager.Weapon.AIR_HORN] = muzzle
