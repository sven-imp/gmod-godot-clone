class_name GModPlayer
extends CharacterBody3D

## First-person Source-style player controller with sandbox tools and firearms.

signal health_changed(hp: int, armor: int)
signal noclip_changed(enabled: bool)
signal target_info_changed(info_text: String)
signal underwater_changed(is_under: bool)
signal weapon_ammo_changed(ammo: int, reserve: int, reloading: bool)

const STAND_HEIGHT := 1.82
const CROUCH_HEIGHT := 1.02
const STAND_EYE := 1.56
const CROUCH_EYE := 0.82

const WALK_SPEED := 7.2
const SPRINT_SPEED := 11.8
const CROUCH_SPEED := 4.2
const NOCLIP_SPEED := 15.0
const NOCLIP_FAST := 30.0
const JUMP_VEL := 7.8

var health: int = 100
var armor: int = 50
var is_noclip: bool = false
var is_crouching: bool = false
var in_water: bool = false
var ui_open: bool = false
var _mobile_move := Vector2.ZERO
var _mobile_look_touch_index: int = -1

var _head: Node3D
var _camera: Camera3D
var _flashlight: SpotLight3D
var _flashlight_enabled: bool = false
var _viewmodel: WeaponViewmodel
var _physgun_beam: PhysgunBeam
var _col_shape: CollisionShape3D
var _capsule: CapsuleShape3D
var _pitch: float = 0.0
var _step_dist: float = 0.0
var _third_person_body: Node3D
var _third_person_torso: Node3D
var _third_person_head: Node3D
var _third_person_hip: Node3D
var _third_person_left_eyebrow: MeshInstance3D
var _third_person_right_eyebrow: MeshInstance3D
var _third_person_left_eye: MeshInstance3D
var _third_person_right_eye: MeshInstance3D
var _third_person_left_arm_pivot_origin: float = 1.40
var _third_person_right_arm_pivot_origin: float = 1.40
var _third_person_left_leg_pivot_origin: float = 0.72
var _third_person_right_leg_pivot_origin: float = 0.72
var _third_person_left_arm: Node3D
var _third_person_right_arm: Node3D
var _third_person_left_leg: Node3D
var _third_person_right_leg: Node3D
var _third_person_phase: float = 0.0
var _third_person_recoil: float = 0.0
var _third_person_crouch_amount: float = 0.0

# Physgun state
var _phys_body: RigidBody3D = null
var _phys_local_pt: Vector3 = Vector3.ZERO
var _phys_dist: float = 4.0
var _phys_target_basis: Basis = Basis.IDENTITY

# Gravgun state
var _grav_body: RigidBody3D = null

# +use hand pickup state
var _use_body: RigidBody3D = null

# Toolgun state
var _weld_first_body: PhysicsBody3D = null
var _weld_first_pos: Vector3 = Vector3.ZERO
var _rope_first_body: Node3D = null
var _rope_first_pt: Vector3 = Vector3.ZERO
var _dup_prop_id: String = ""
var _dup_color: Color = Color.WHITE

# SMG cooldown
var _smg_cd: float = 0.0
var _shotgun_cd: float = 0.0
var _crowbar_cd: float = 0.0
var _ar2_cd: float = 0.0
var _crossbow_cd: float = 0.0
var _crossbow_bolts: Array[Dictionary] = []
var _rocket_cd: float = 0.0
var _grenade_cd: float = 0.0
var _smoke_grenade_cd: float = 0.0
var _pistol_cd: float = 0.0
var _revolver_cd: float = 0.0
var _awp_cd: float = 0.0
var _awp_scoped: bool = false
var _third_person: bool = false
var _rocket_projectiles: Array[Dictionary] = []
var _grenade_projectiles: Array[Dictionary] = []
var _smoke_grenade_projectiles: Array[Dictionary] = []
var _banana_projectiles: Array[Dictionary] = []
var _banana_cd: float = 0.0
var _air_horn_cd: float = 0.0
var _ak201_cd: float = 0.0
var _glock_19x_cd: float = 0.0
var _bullet_mark_texture: Texture2D
var _last_thruster_sfx: bool = false
var _is_underwater: bool = false

var _magazine_sizes := {
	SandboxManager.Weapon.SMG: 45,
	SandboxManager.Weapon.SHOTGUN: 6,
	SandboxManager.Weapon.AR2: 30,
	SandboxManager.Weapon.CROSSBOW: 5,
	SandboxManager.Weapon.ROCKET_LAUNCHER: 1,
	SandboxManager.Weapon.GRENADE: 1,
	SandboxManager.Weapon.SMOKE_GRENADE: 2,
	SandboxManager.Weapon.PISTOL: 12,
	SandboxManager.Weapon.REVOLVER: 6,
	SandboxManager.Weapon.AWP: 5,
	SandboxManager.Weapon.AK201: 30,
	SandboxManager.Weapon.GLOCK_19X: 17,
}
var _ammo: Dictionary = {}
var _reserve_ammo: Dictionary = {}
var _reserve_ammo_limits := {
	SandboxManager.Weapon.SMG: 360,
	SandboxManager.Weapon.SHOTGUN: 96,
	SandboxManager.Weapon.AR2: 360,
	SandboxManager.Weapon.CROSSBOW: 50,
	SandboxManager.Weapon.ROCKET_LAUNCHER: 12,
	SandboxManager.Weapon.GRENADE: 16,
	SandboxManager.Weapon.SMOKE_GRENADE: 12,
	SandboxManager.Weapon.PISTOL: 96,
	SandboxManager.Weapon.REVOLVER: 48,
	SandboxManager.Weapon.AWP: 40,
	SandboxManager.Weapon.AK201: 360,
	SandboxManager.Weapon.GLOCK_19X: 136,
}
var _reload_time: float = 0.0
var _reloading: bool = false
var _reload_weapon: int = -1


func _ready() -> void:
	add_to_group("player")
	collision_layer = 2 # Player
	collision_mask = 1 | 4 | 8 # World, Props, Ragdolls
	floor_snap_length = 0.28

	_ammo = {
		SandboxManager.Weapon.SMG: 45,
		SandboxManager.Weapon.SHOTGUN: 6,
		SandboxManager.Weapon.AR2: 30,
		SandboxManager.Weapon.CROSSBOW: 5,
		SandboxManager.Weapon.ROCKET_LAUNCHER: 1,
		SandboxManager.Weapon.GRENADE: 1,
		SandboxManager.Weapon.SMOKE_GRENADE: 2,
		SandboxManager.Weapon.PISTOL: 12,
		SandboxManager.Weapon.REVOLVER: 6,
		SandboxManager.Weapon.AWP: 5,
		SandboxManager.Weapon.AK201: 30,
		SandboxManager.Weapon.GLOCK_19X: 17,
	}
	_reserve_ammo = {
		SandboxManager.Weapon.SMG: 180,
		SandboxManager.Weapon.SHOTGUN: 48,
		SandboxManager.Weapon.AR2: 180,
		SandboxManager.Weapon.CROSSBOW: 25,
		SandboxManager.Weapon.ROCKET_LAUNCHER: 6,
		SandboxManager.Weapon.GRENADE: 8,
		SandboxManager.Weapon.SMOKE_GRENADE: 6,
		SandboxManager.Weapon.PISTOL: 48,
		SandboxManager.Weapon.REVOLVER: 24,
		SandboxManager.Weapon.AWP: 20,
		SandboxManager.Weapon.AK201: 180,
		SandboxManager.Weapon.GLOCK_19X: 68,
	}

	_capsule = CapsuleShape3D.new()
	_capsule.radius = 0.36
	_capsule.height = STAND_HEIGHT
	_col_shape = CollisionShape3D.new()
	_col_shape.shape = _capsule
	_col_shape.position = Vector3(0, STAND_HEIGHT * 0.5, 0)
	add_child(_col_shape)

	_head = Node3D.new()
	_head.position = Vector3(0, STAND_EYE, 0)
	add_child(_head)

	_camera = Camera3D.new()
	_camera.fov = SandboxManager.camera_fov
	_camera.far = 400.0
	_camera.near = 0.01
	_camera.set_cull_mask_value(3, false)
	_camera.make_current()
	_head.add_child(_camera)

	_flashlight = SpotLight3D.new()
	_flashlight.name = "Flashlight"
	_flashlight.light_color = Color(0.98, 0.96, 0.90)
	_flashlight.light_energy = 0.0
	_flashlight.spot_range = 36.0
	_flashlight.spot_angle = 36.0
	_flashlight.shadow_enabled = true
	_flashlight.visible = false
	_flashlight.position = Vector3.ZERO
	_flashlight.rotation = Vector3.ZERO
	_camera.add_child(_flashlight)

	_viewmodel = WeaponViewmodel.new()
	_camera.add_child(_viewmodel)
	_build_third_person_body()
	_set_third_person_body_layer(3)
	_third_person_body.visible = true
	_bullet_mark_texture = _make_bullet_mark_texture()

	_physgun_beam = PhysgunBeam.new()
	add_child(_physgun_beam)

	SandboxManager.weapon_changed.connect(_on_weapon_changed)
	SandboxManager.spawn_requested.connect(spawn_prop_in_front)

	if DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	health_changed.emit(health, armor)
	_emit_weapon_ammo()


func set_ui_open(open_state: bool) -> void:
	ui_open = open_state
	if DisplayServer.get_name() == "headless":
		return
	if open_state:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	else:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func set_mobile_move(move: Vector2) -> void:
	_mobile_move = move.limit_length(1.0)


func set_mobile_look(relative: Vector2) -> void:
	if ui_open:
		return
	rotate_y(-relative.x * SandboxManager.mouse_sensitivity)
	_pitch = clampf(_pitch - relative.y * SandboxManager.mouse_sensitivity, -1.52, 1.52)
	_head.rotation.x = _pitch
	_viewmodel.add_look_sway(relative)


func add_reserve_ammo(weapon: int, amount: int) -> bool:
	if amount <= 0 or not _reserve_ammo.has(weapon):
		return false
	var limit: int = _reserve_ammo_limits.get(weapon, 240)
	var current: int = _reserve_ammo[weapon]
	if current >= limit:
		SandboxManager.notify("Ammo reserve is full", "info")
		return false
	var gained: int = mini(amount, limit - current)
	_reserve_ammo[weapon] = current + gained
	SandboxManager.notify("Picked up ammo: +%d" % gained, "info")
	_emit_weapon_ammo()
	return true


func give_ammo(weapon: int, amount: int) -> bool:
	return add_reserve_ammo(weapon, amount)


func set_in_water(water: bool) -> void:
	in_water = water


func heal(amount: int) -> void:
	health = mini(100, health + amount)
	health_changed.emit(health, armor)


func set_health(amount: int) -> void:
	health = clampi(amount, 0, 100)
	health_changed.emit(health, armor)


func take_damage(amount: int) -> void:
	if SandboxManager.godmode:
		return
	var absorbed := mini(armor, int(amount * 0.4))
	armor -= absorbed
	health = maxi(0, health - (amount - absorbed))
	health_changed.emit(health, armor)


func toggle_noclip() -> void:
	is_noclip = not is_noclip
	_col_shape.disabled = is_noclip
	velocity = Vector3.ZERO
	noclip_changed.emit(is_noclip)
	SoundManager.play_ui("ui_click", 1.2 if is_noclip else 0.85)
	SandboxManager.notify("Noclip " + ("ON" if is_noclip else "OFF"), "info")


func toggle_flashlight() -> void:
	_flashlight_enabled = not _flashlight_enabled
	_flashlight.visible = _flashlight_enabled
	_flashlight.light_energy = 3.6 if _flashlight_enabled else 0.0
	SoundManager.play_ui("flashlight")


func is_flashlight_enabled() -> bool:
	return _flashlight_enabled


func toggle_third_person() -> void:
	_third_person = not _third_person
	_viewmodel.visible = not _third_person and not _awp_scoped
	if _third_person_body:
		_third_person_body.visible = true
		_set_third_person_body_layer(1 if _third_person else 3)
	SandboxManager.notify("Third-person " + ("ON" if _third_person else "OFF"), "info")


func set_third_person(enabled: bool) -> void:
	if _third_person != enabled:
		toggle_third_person()


func is_third_person() -> bool:
	return _third_person


func _build_third_person_body() -> void:
	_third_person_body = Node3D.new()
	_third_person_body.name = "ThirdPersonModel"
	_third_person_body.visible = true
	add_child(_third_person_body)

	var suit_mat := StandardMaterial3D.new()
	suit_mat.albedo_color = Color(0.38, 0.45, 0.50)
	suit_mat.roughness = 0.72
	var armor_mat := StandardMaterial3D.new()
	armor_mat.albedo_color = Color(0.16, 0.22, 0.26)
	armor_mat.roughness = 0.48
	var skin_mat := StandardMaterial3D.new()
	skin_mat.albedo_color = Color(0.72, 0.57, 0.44)
	skin_mat.roughness = 0.82

	var torso := MeshInstance3D.new()
	var torso_mesh := BoxMesh.new()
	torso_mesh.size = Vector3(0.62, 0.72, 0.32)
	torso.mesh = torso_mesh
	torso.material_override = armor_mat
	torso.position = Vector3(0.0, 1.12, 0.0)
	_third_person_body.add_child(torso)
	_third_person_torso = torso

	var head := MeshInstance3D.new()
	var head_mesh := SphereMesh.new()
	head_mesh.radius = 0.19
	head_mesh.height = 0.38
	head.mesh = head_mesh
	head.material_override = skin_mat
	head.position = Vector3(0.0, 1.68, 0.0)
	_third_person_body.add_child(head)
	_third_person_head = head

	var eye_mat := StandardMaterial3D.new()
	eye_mat.albedo_color = Color(0.95, 0.95, 0.90)
	eye_mat.roughness = 0.35
	var pupil_mat := StandardMaterial3D.new()
	pupil_mat.albedo_color = Color(0.025, 0.035, 0.04)
	pupil_mat.roughness = 0.20
	for side in [-1.0, 1.0]:
		var eye := MeshInstance3D.new()
		var eye_mesh := SphereMesh.new()
		eye_mesh.radius = 0.042
		eye_mesh.height = 0.084
		eye.mesh = eye_mesh
		eye.material_override = eye_mat
		eye.scale = Vector3(1.0, 1.0, 0.32)
		eye.position = Vector3(side * 0.073, 0.025, -0.188)
		head.add_child(eye)

		var pupil := MeshInstance3D.new()
		var pupil_mesh := SphereMesh.new()
		pupil_mesh.radius = 0.014
		pupil_mesh.height = 0.028
		pupil.mesh = pupil_mesh
		pupil.material_override = pupil_mat
		pupil.scale = Vector3(1.0, 1.0, 0.45)
		pupil.position = Vector3(side * 0.073, 0.025, -0.197)
		head.add_child(pupil)

		if side < 0.0:
			_third_person_left_eye = eye
		else:
			_third_person_right_eye = eye

	var brow_mat := StandardMaterial3D.new()
	brow_mat.albedo_color = Color(0.12, 0.09, 0.07)
	brow_mat.roughness = 0.90
	for side in [-1.0, 1.0]:
		var brow := MeshInstance3D.new()
		var brow_mesh := BoxMesh.new()
		brow_mesh.size = Vector3(0.075, 0.018, 0.018)
		brow.mesh = brow_mesh
		brow.material_override = brow_mat
		brow.position = Vector3(side * 0.073, 0.115, -0.205)
		brow.rotation.z = deg_to_rad(side * -8.0)
		head.add_child(brow)
		if side < 0.0:
			_third_person_left_eyebrow = brow
		else:
			_third_person_right_eyebrow = brow

	var hip := MeshInstance3D.new()
	var hip_mesh := BoxMesh.new()
	hip_mesh.size = Vector3(0.56, 0.28, 0.30)
	hip.mesh = hip_mesh
	hip.material_override = suit_mat
	hip.position = Vector3(0.0, 0.70, 0.0)
	_third_person_body.add_child(hip)
	_third_person_hip = hip

	for side in [-1.0, 1.0]:
		var arm_pivot := Node3D.new()
		arm_pivot.position = Vector3(side * 0.43, 1.40, 0.0)
		_third_person_body.add_child(arm_pivot)

		var arm := MeshInstance3D.new()
		var arm_mesh := BoxMesh.new()
		arm_mesh.size = Vector3(0.16, 0.68, 0.16)
		arm.mesh = arm_mesh
		arm.material_override = suit_mat
		arm.position = Vector3(0.0, -0.34, 0.0)
		arm_pivot.add_child(arm)

		var hand := MeshInstance3D.new()
		var hand_mesh := SphereMesh.new()
		hand_mesh.radius = 0.085
		hand_mesh.height = 0.17
		hand.mesh = hand_mesh
		hand.material_override = skin_mat
		hand.scale = Vector3(0.9, 1.0, 0.8)
		hand.position = Vector3(0.0, -0.74, 0.0)
		arm_pivot.add_child(hand)

		var thumb := MeshInstance3D.new()
		var thumb_mesh := SphereMesh.new()
		thumb_mesh.radius = 0.045
		thumb_mesh.height = 0.09
		thumb.mesh = thumb_mesh
		thumb.material_override = skin_mat
		thumb.position = Vector3(side * 0.07, -0.69, -0.015)
		arm_pivot.add_child(thumb)
		if side < 0.0:
			_third_person_left_arm = arm_pivot
		else:
			_third_person_right_arm = arm_pivot

		var leg_pivot := Node3D.new()
		leg_pivot.position = Vector3(side * 0.17, 0.72, 0.0)
		_third_person_body.add_child(leg_pivot)

		var leg := MeshInstance3D.new()
		var leg_mesh := BoxMesh.new()
		leg_mesh.size = Vector3(0.22, 0.64, 0.24)
		leg.mesh = leg_mesh
		leg.material_override = suit_mat
		leg.position = Vector3(0.0, -0.32, 0.0)
		leg_pivot.add_child(leg)

		var boot := MeshInstance3D.new()
		var boot_mesh := BoxMesh.new()
		boot_mesh.size = Vector3(0.24, 0.16, 0.38)
		boot.mesh = boot_mesh
		boot.material_override = armor_mat
		boot.position = Vector3(0.0, -0.64, -0.07)
		leg_pivot.add_child(boot)
		if side < 0.0:
			_third_person_left_leg = leg_pivot
		else:
			_third_person_right_leg = leg_pivot


func _set_third_person_body_layer(layer: int) -> void:
	if _third_person_body == null:
		return
	_set_visual_layer(_third_person_body, layer)


func _set_visual_layer(node: Node, layer: int) -> void:
	if node is VisualInstance3D:
		(node as VisualInstance3D).set_layer_mask(1 << (layer - 1))
	for child in node.get_children():
		_set_visual_layer(child, layer)


func _update_third_person_animation(delta: float) -> void:
	if _third_person_body == null:
		return

	var horizontal_speed := Vector2(velocity.x, velocity.z).length()
	var moving := horizontal_speed > 0.35 and (is_on_floor() or in_water or is_noclip)
	_third_person_phase += delta * (7.0 if Input.is_action_pressed("sprint") else 5.0) * clampf(horizontal_speed / WALK_SPEED, 0.15, 1.8) if moving else delta * 2.0
	_third_person_recoil = move_toward(_third_person_recoil, 0.0, delta * 5.5)
	_third_person_crouch_amount = lerpf(_third_person_crouch_amount, 1.0 if is_crouching else 0.0, clampf(delta * 12.0, 0.0, 1.0))

	var swing := sin(_third_person_phase) * (0.55 if moving else 0.08)
	var opposite_swing := -swing
	var crouch_amount := _third_person_crouch_amount
	var airborne := not is_on_floor() and not is_noclip and not in_water

	_third_person_torso.position.y = lerpf(_third_person_torso.position.y, 1.12 - crouch_amount * 0.22, clampf(delta * 10.0, 0.0, 1.0))
	_third_person_torso.rotation.x = lerpf(_third_person_torso.rotation.x, deg_to_rad(-8.0) * crouch_amount, clampf(delta * 10.0, 0.0, 1.0))
	_third_person_head.position.y = lerpf(_third_person_head.position.y, 1.68 - crouch_amount * 0.22 + sin(_third_person_phase * 0.5) * 0.018 * float(moving), clampf(delta * 10.0, 0.0, 1.0))
	_third_person_hip.position.y = lerpf(_third_person_hip.position.y, 0.70 - crouch_amount * 0.22, clampf(delta * 10.0, 0.0, 1.0))
	_third_person_left_eyebrow.position.y = lerpf(_third_person_left_eyebrow.position.y, 0.115 - crouch_amount * 0.028, clampf(delta * 12.0, 0.0, 1.0))
	_third_person_right_eyebrow.position.y = lerpf(_third_person_right_eyebrow.position.y, 0.115 - crouch_amount * 0.028, clampf(delta * 12.0, 0.0, 1.0))
	_third_person_left_eyebrow.rotation.z = lerpf(_third_person_left_eyebrow.rotation.z, deg_to_rad(8.0 - crouch_amount * 18.0), clampf(delta * 12.0, 0.0, 1.0))
	_third_person_right_eyebrow.rotation.z = lerpf(_third_person_right_eyebrow.rotation.z, deg_to_rad(-8.0 + crouch_amount * 18.0), clampf(delta * 12.0, 0.0, 1.0))
	_third_person_left_arm.position.y = lerpf(_third_person_left_arm.position.y, _third_person_left_arm_pivot_origin - crouch_amount * 0.22, clampf(delta * 10.0, 0.0, 1.0))
	_third_person_right_arm.position.y = lerpf(_third_person_right_arm.position.y, _third_person_right_arm_pivot_origin - crouch_amount * 0.22, clampf(delta * 10.0, 0.0, 1.0))
	_third_person_left_leg.position.y = lerpf(_third_person_left_leg.position.y, _third_person_left_leg_pivot_origin, clampf(delta * 10.0, 0.0, 1.0))
	_third_person_right_leg.position.y = lerpf(_third_person_right_leg.position.y, _third_person_right_leg_pivot_origin, clampf(delta * 10.0, 0.0, 1.0))

	var left_leg_target: float = opposite_swing if moving else 0.0
	var right_leg_target: float = swing if moving else 0.0
	var left_arm_target: float = swing * 0.65
	var right_arm_target: float = opposite_swing * 0.65

	if airborne:
		left_leg_target = 0.38
		right_leg_target = -0.28
		left_arm_target = -0.65
		right_arm_target = -0.65
	elif is_noclip:
		left_arm_target = -0.20
		right_arm_target = -0.20
	else:
		left_arm_target -= _third_person_recoil * 0.42
		right_arm_target -= _third_person_recoil * 0.42

	if crouch_amount > 0.0:
		if moving:
			left_leg_target = lerpf(left_leg_target, opposite_swing * 0.55, crouch_amount)
			right_leg_target = lerpf(right_leg_target, swing * 0.55, crouch_amount)
		else:
			left_leg_target = lerpf(left_leg_target, -0.12, crouch_amount)
			right_leg_target = lerpf(right_leg_target, 0.12, crouch_amount)
		left_arm_target = lerpf(left_arm_target, -0.35 + swing * 0.15, crouch_amount)
		right_arm_target = lerpf(right_arm_target, -0.35 + opposite_swing * 0.15, crouch_amount)

	_third_person_left_leg.rotation.x = lerpf(_third_person_left_leg.rotation.x, left_leg_target, clampf(delta * 12.0, 0.0, 1.0))
	_third_person_right_leg.rotation.x = lerpf(_third_person_right_leg.rotation.x, right_leg_target, clampf(delta * 12.0, 0.0, 1.0))
	_third_person_left_arm.rotation.x = lerpf(_third_person_left_arm.rotation.x, left_arm_target, clampf(delta * 14.0, 0.0, 1.0))
	_third_person_right_arm.rotation.x = lerpf(_third_person_right_arm.rotation.x, right_arm_target, clampf(delta * 14.0, 0.0, 1.0))


func _on_weapon_changed(weapon_idx: int) -> void:
	_release_physgun()
	_release_gravgun()
	_awp_scoped = false
	_viewmodel.visible = not _third_person
	_viewmodel.set_weapon(weapon_idx)
	SoundManager.play_ui("ui_click", 1.05)
	_emit_weapon_ammo()


func _unhandled_input(event: InputEvent) -> void:
	if ui_open:
		return

	if event is InputEventMouseMotion:
		var mm := event as InputEventMouseMotion
		if _phys_body != null and Input.is_action_pressed("use"):
			# Rotate held prop with E + mouse
			var sens := 0.008
			var yaw_axis := Vector3.UP
			var pitch_axis := _camera.global_basis.x.normalized()
			_phys_target_basis = Basis(yaw_axis, mm.relative.x * sens) * _phys_target_basis
			_phys_target_basis = Basis(pitch_axis, mm.relative.y * sens) * _phys_target_basis
			_phys_target_basis = _phys_target_basis.orthonormalized()
		else:
			rotate_y(-mm.relative.x * SandboxManager.mouse_sensitivity)
			_pitch = clampf(_pitch - mm.relative.y * SandboxManager.mouse_sensitivity, -1.52, 1.52)
			_head.rotation.x = _pitch
			_viewmodel.add_look_sway(mm.relative)

	elif event is InputEventScreenDrag:
		var drag := event as InputEventScreenDrag
		if drag.index == _mobile_look_touch_index:
			set_mobile_look(drag.relative)

	elif event is InputEventScreenTouch:
		var touch := event as InputEventScreenTouch
		if touch.pressed:
			var viewport_width := get_viewport().get_visible_rect().size.x
			if touch.position.x >= viewport_width * 0.45:
				_mobile_look_touch_index = touch.index
		elif touch.index == _mobile_look_touch_index:
			_mobile_look_touch_index = -1

	elif event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.pressed:
			if mb.button_index == MOUSE_BUTTON_WHEEL_UP:
				if _phys_body != null:
					_phys_dist = clampf(_phys_dist + 1.1, 1.5, 34.0)
				else:
					var nxt := (SandboxManager.current_weapon - 1 + SandboxManager.Weapon.size()) % SandboxManager.Weapon.size()
					SandboxManager.set_weapon(nxt)
			elif mb.button_index == MOUSE_BUTTON_WHEEL_DOWN:
				if _phys_body != null:
					_phys_dist = clampf(_phys_dist - 1.1, 1.5, 34.0)
				else:
					var nxt := (SandboxManager.current_weapon + 1) % SandboxManager.Weapon.size()
					SandboxManager.set_weapon(nxt)
			elif mb.button_index == MOUSE_BUTTON_LEFT:
				_handle_primary_press()
			elif mb.button_index == MOUSE_BUTTON_RIGHT:
				_handle_secondary_press()
		else:
			if mb.button_index == MOUSE_BUTTON_LEFT and SandboxManager.current_weapon == SandboxManager.Weapon.PHYSGUN:
				_release_physgun()

	elif event is InputEventKey and event.pressed and not event.echo:
		if Input.is_action_just_pressed("noclip"):
			toggle_noclip()
		elif Input.is_action_just_pressed("flashlight"):
			toggle_flashlight()
		elif Input.is_action_just_pressed("toggle_third_person"):
			toggle_third_person()
		elif Input.is_action_just_pressed("undo"):
			SandboxManager.undo_last()
		elif Input.is_action_just_pressed("use"):
			if _phys_body == null:
				_handle_use()
		elif Input.is_action_just_pressed("reload"):
			_handle_reload()
		elif Input.is_action_just_pressed("weapon_1"):
			SandboxManager.set_weapon(SandboxManager.Weapon.PHYSGUN)
		elif Input.is_action_just_pressed("weapon_2"):
			SandboxManager.set_weapon(SandboxManager.Weapon.GRAVGUN)
		elif Input.is_action_just_pressed("weapon_3"):
			SandboxManager.set_weapon(SandboxManager.Weapon.TOOLGUN)
		elif Input.is_action_just_pressed("weapon_4"):
			SandboxManager.set_weapon(SandboxManager.Weapon.CROWBAR)
		elif Input.is_action_just_pressed("weapon_5"):
			SandboxManager.set_weapon(SandboxManager.Weapon.SMG)
		elif Input.is_action_just_pressed("weapon_6"):
			SandboxManager.set_weapon(SandboxManager.Weapon.SHOTGUN)
		elif Input.is_action_just_pressed("weapon_7"):
			SandboxManager.set_weapon(SandboxManager.Weapon.AR2)
		elif Input.is_action_just_pressed("weapon_8"):
			SandboxManager.set_weapon(SandboxManager.Weapon.CROSSBOW)
		elif Input.is_action_just_pressed("weapon_9"):
			SandboxManager.set_weapon(SandboxManager.Weapon.ROCKET_LAUNCHER)
		elif Input.is_action_just_pressed("weapon_0"):
			SandboxManager.set_weapon(SandboxManager.Weapon.GRENADE)
		elif Input.is_action_just_pressed("weapon_pistol"):
			SandboxManager.set_weapon(SandboxManager.Weapon.PISTOL)
		elif Input.is_action_just_pressed("weapon_revolver"):
			SandboxManager.set_weapon(SandboxManager.Weapon.REVOLVER)
		elif Input.is_action_just_pressed("weapon_awp"):
			SandboxManager.set_weapon(SandboxManager.Weapon.AWP)
		elif Input.is_action_just_pressed("weapon_banana"):
			SandboxManager.set_weapon(SandboxManager.Weapon.BANANA_LAUNCHER)
		elif Input.is_action_just_pressed("weapon_air_horn"):
			SandboxManager.set_weapon(SandboxManager.Weapon.AIR_HORN)
		elif Input.is_action_just_pressed("weapon_smoke_grenade"):
			SandboxManager.set_weapon(SandboxManager.Weapon.SMOKE_GRENADE)
		elif Input.is_action_just_pressed("weapon_ak201"):
			SandboxManager.set_weapon(SandboxManager.Weapon.AK201)
		elif Input.is_action_just_pressed("weapon_glock_19x"):
			SandboxManager.set_weapon(SandboxManager.Weapon.GLOCK_19X)


func _process(delta: float) -> void:
	var target_fov := SandboxManager.camera_fov
	if _awp_scoped and SandboxManager.current_weapon == SandboxManager.Weapon.AWP:
		target_fov = 18.0
	_camera.fov = lerpf(_camera.fov, target_fov, delta * 10.0)
	_update_third_person_animation(delta)
	if not ui_open and Input.is_action_just_pressed("primary_fire"):
		_third_person_recoil = 1.0
	if not ui_open and Input.is_action_just_pressed("use"):
		if _phys_body == null:
			_handle_use()
	if _third_person:
		var origin := _head.global_position
		var forward := -_head.global_basis.z.normalized()
		var desired := origin + _head.global_basis.z.normalized() * 3.2 + _head.global_basis.x.normalized() * 0.55
		var query := PhysicsRayQueryParameters3D.create(origin, desired, 1 | 4 | 8)
		query.exclude = [get_rid()]
		var hit := get_world_3d().direct_space_state.intersect_ray(query)
		var distance := 3.2
		if not hit.is_empty():
			distance = clampf(origin.distance_to(hit.position) - 0.12, 0.45, 3.2)
		var target_pos := Vector3(0.55, 0.12, distance)
		_camera.position = _camera.position.lerp(target_pos, clampf(delta * 12.0, 0.0, 1.0))
	else:
		_camera.position = _camera.position.lerp(Vector3.ZERO, clampf(delta * 12.0, 0.0, 1.0))
	if _smg_cd > 0.0:
		_smg_cd -= delta
	if _shotgun_cd > 0.0:
		_shotgun_cd -= delta
	if _crowbar_cd > 0.0:
		_crowbar_cd -= delta
	if _ar2_cd > 0.0:
		_ar2_cd -= delta
	if _crossbow_cd > 0.0:
		_crossbow_cd -= delta
	if _rocket_cd > 0.0:
		_rocket_cd -= delta
	if _grenade_cd > 0.0:
		_grenade_cd -= delta
	if _smoke_grenade_cd > 0.0:
		_smoke_grenade_cd -= delta
	if _pistol_cd > 0.0:
		_pistol_cd -= delta
	if _revolver_cd > 0.0:
		_revolver_cd -= delta
	if _awp_cd > 0.0:
		_awp_cd -= delta
	if _banana_cd > 0.0:
		_banana_cd -= delta
	if _air_horn_cd > 0.0:
		_air_horn_cd -= delta
	if _ak201_cd > 0.0:
		_ak201_cd -= delta
	if _glock_19x_cd > 0.0:
		_glock_19x_cd -= delta
	_update_rocket_projectiles(delta)
	_update_grenade_projectiles(delta)
	_update_smoke_grenade_projectiles(delta)
	_update_banana_projectiles(delta)

	if _reloading:
		_reload_time -= delta
		if _reload_time <= 0.0:
			_finish_reload()

	if not ui_open and SandboxManager.current_weapon == SandboxManager.Weapon.SMG and Input.is_action_pressed("primary_fire"):
		if _smg_cd <= 0.0:
			_fire_smg()
	if not ui_open and SandboxManager.current_weapon == SandboxManager.Weapon.AR2 and Input.is_action_pressed("primary_fire"):
		if _ar2_cd <= 0.0:
			_fire_ar2()
	if not ui_open and SandboxManager.current_weapon == SandboxManager.Weapon.AK201 and Input.is_action_pressed("primary_fire"):
		if _ak201_cd <= 0.0:
			_fire_ak201()

	var thruster_on := (SandboxManager.thrusters_firing or Input.is_action_pressed("thruster_fire")) and not SandboxManager.active_thrusters.is_empty()
	if thruster_on != _last_thruster_sfx:
		_last_thruster_sfx = thruster_on
		SoundManager.set_thruster_loop(thruster_on)

	_update_physgun_beam()
	_update_target_hud()
	_viewmodel.set_physgun_active(is_instance_valid(_phys_body))
	_viewmodel.set_gravgun_active(is_instance_valid(_grav_body))
	_viewmodel.update_motion(delta, Vector2(velocity.x, velocity.z).length(), is_on_floor() and not is_noclip)

	var under_now := false
	for w in get_tree().get_nodes_in_group("gm_construct_world"):
		if w.has_method("is_point_underwater") and w.is_point_underwater(_camera.global_position):
			under_now = true
			break
	if under_now != _is_underwater:
		_is_underwater = under_now
		underwater_changed.emit(_is_underwater)


func _physics_process(delta: float) -> void:
	_update_crossbow_bolts(delta)
	if is_noclip:
		_process_noclip(delta)
	else:
		_process_walk(delta)

	_process_held_bodies(delta)


func _process_noclip(delta: float) -> void:
	var input_dir := Input.get_vector("move_left", "move_right", "move_forward", "move_backward")
	input_dir += _mobile_move
	input_dir = input_dir.limit_length(1.0)
	var basis := _camera.global_basis
	var wish := (-basis.z * -input_dir.y + basis.x * input_dir.x)
	if Input.is_action_pressed("jump"):
		wish += Vector3.UP
	if Input.is_action_pressed("crouch"):
		wish += Vector3.DOWN
	if wish.length_squared() > 0.001:
		wish = wish.normalized()
	var spd := NOCLIP_FAST if Input.is_action_pressed("sprint") else NOCLIP_SPEED
	velocity = velocity.lerp(wish * spd, clampf(delta * 12.0, 0.0, 1.0))
	global_position += velocity * delta


func _process_walk(delta: float) -> void:
	# Smooth crouch height
	var want_crouch := Input.is_action_pressed("crouch") and not ui_open
	# Stand briefly before applying a crouch-jump so the full player capsule
	# has enough room as the jump begins.
	if want_crouch and is_on_floor() and Input.is_action_just_pressed("jump"):
		want_crouch = false
	if want_crouch != is_crouching:
		is_crouching = want_crouch
	var target_h := CROUCH_HEIGHT if is_crouching else STAND_HEIGHT
	var target_eye := CROUCH_EYE if is_crouching else STAND_EYE
	_capsule.height = lerpf(_capsule.height, target_h, delta * 14.0)
	_col_shape.position.y = _capsule.height * 0.5
	_head.position.y = lerpf(_head.position.y, target_eye, delta * 14.0)

	var g := SandboxManager.BASE_GRAVITY * SandboxManager.gravity_scale
	if in_water:
		velocity.y -= g * 0.25 * delta
		if not ui_open and Input.is_action_pressed("jump"):
			velocity.y = lerpf(velocity.y, 5.5, delta * 6.0)
		velocity *= maxf(0.0, 1.0 - delta * 2.5)
	elif not is_on_floor():
		velocity.y -= g * delta

	var input_vec := Vector2.ZERO if ui_open else Input.get_vector("move_left", "move_right", "move_forward", "move_backward")
	if not ui_open:
		input_vec += _mobile_move
		input_vec = input_vec.limit_length(1.0)
	var wish_dir := (global_basis * Vector3(input_vec.x, 0, input_vec.y)).normalized()
	var max_spd := CROUCH_SPEED if is_crouching else (SPRINT_SPEED if Input.is_action_pressed("sprint") else WALK_SPEED)

	if is_on_floor() or in_water:
		# Ground friction & acceleration
		var horiz := Vector3(velocity.x, 0, velocity.z)
		var spd := horiz.length()
		if spd > 0.01:
			var drop := spd * 9.5 * delta
			horiz *= maxf(spd - drop, 0.0) / spd
		var add_spd := wish_dir * max_spd
		horiz = horiz.lerp(add_spd, clampf(delta * 13.0, 0.0, 1.0))
		velocity.x = horiz.x
		velocity.z = horiz.z

		if not ui_open and is_on_floor() and Input.is_action_just_pressed("jump"):
			velocity.y = JUMP_VEL * sqrt(maxf(0.25, SandboxManager.gravity_scale))

		# Footsteps
		if is_on_floor() and horiz.length() > 1.2:
			_step_dist += horiz.length() * delta
			if _step_dist >= 2.25:
				_step_dist = 0.0
				_play_footstep()
	else:
		# Source-style air strafe acceleration
		var horiz := Vector3(velocity.x, 0, velocity.z)
		var current_proj := horiz.dot(wish_dir)
		var add_limit := clampf(max_spd - current_proj, 0.0, 22.0 * delta)
		horiz += wish_dir * add_limit
		velocity.x = horiz.x
		velocity.z = horiz.z

	move_and_slide()

	# Push rigid bodies gently when walking into them
	for i in get_slide_collision_count():
		var col := get_slide_collision(i)
		var collider := col.get_collider()
		if collider is RigidBody3D and not (collider as RigidBody3D).freeze:
			var rb := collider as RigidBody3D
			var push_dir := -col.get_normal()
			push_dir.y = 0.0
			rb.apply_central_impulse(push_dir * clampf(velocity.length() * 1.4, 2.0, 18.0))


func _play_footstep() -> void:
	if in_water:
		SoundManager.play_3d("step_water", global_position, randf_range(0.9, 1.1), -6.0)
		return
	var floor_col := get_last_slide_collision()
	var sfx := "step_concrete"
	if floor_col and floor_col.get_collider() is Node:
		var n := floor_col.get_collider() as Node
		if n.is_in_group("surface_grass"):
			sfx = "step_grass"
	SoundManager.play_3d(sfx, global_position, randf_range(0.92, 1.08), -7.0)


func _process_held_bodies(_delta: float) -> void:
	var cam_pos := _camera.global_position
	var fwd := -_camera.global_basis.z.normalized()

	if is_instance_valid(_phys_body):
		if _phys_body.freeze:
			_phys_body.set_frozen(false) if _phys_body.has_method("set_frozen") else (_phys_body.set("freeze", false))
		_phys_body.sleeping = false
		var target_pos := cam_pos + fwd * _phys_dist
		var grab_world := _phys_body.to_global(_phys_local_pt)
		var offset_from_center := grab_world - _phys_body.global_position
		var desired_pos := target_pos - offset_from_center
		var vel := (desired_pos - _phys_body.global_position) * 14.0
		if vel.length() > 38.0:
			vel = vel.normalized() * 38.0
		_phys_body.linear_velocity = vel

		# Smooth angular alignment toward _phys_target_basis
		var diff_basis := _phys_target_basis * _phys_body.global_basis.inverse()
		var q := diff_basis.get_rotation_quaternion()
		if q.w < 0.0:
			q = -q
		var axis := q.get_axis()
		var angle := q.get_angle()
		if angle > 0.005 and axis.length_squared() > 0.001:
			_phys_body.angular_velocity = axis.normalized() * clampf(angle * 10.0, 0.0, 14.0)
		else:
			_phys_body.angular_velocity *= 0.65
	elif _phys_body != null:
		_release_physgun()

	if is_instance_valid(_grav_body):
		if _grav_body.freeze:
			_release_gravgun()
		else:
			_grav_body.sleeping = false
			var hold_pt := cam_pos + fwd * 2.1
			var vel := (hold_pt - _grav_body.global_position) * 16.0
			_grav_body.linear_velocity = vel.limit_length(32.0)
			# Face the held prop toward the camera while preserving a stable world-up axis.
			var toward_camera := (cam_pos - _grav_body.global_position).normalized()
			var up_axis := Vector3.UP - toward_camera * Vector3.UP.dot(toward_camera)
			if up_axis.length_squared() < 0.001:
				up_axis = _camera.global_basis.y
			up_axis = up_axis.normalized()
			var right_axis := up_axis.cross(toward_camera).normalized()
			up_axis = toward_camera.cross(right_axis).normalized()
			# In Godot, -Z is the model-facing direction; face that direction at the camera.
			var target_basis := Basis(right_axis, up_axis, -toward_camera).orthonormalized()
			var diff_basis := target_basis * _grav_body.global_basis.inverse()
			var q := diff_basis.get_rotation_quaternion()
			if q.w < 0.0:
				q = -q
			var axis := q.get_axis()
			var angle := q.get_angle()
			if angle > 0.005 and axis.length_squared() > 0.001:
				_grav_body.angular_velocity = axis.normalized() * clampf(angle * 8.0, 0.0, 12.0)
			else:
				_grav_body.angular_velocity *= 0.65

	if is_instance_valid(_use_body):
		if _use_body.freeze:
			_use_body = null
		else:
			_use_body.sleeping = false
			var hold_pt := cam_pos + fwd * 1.85
			_use_body.linear_velocity = ((hold_pt - _use_body.global_position) * 12.0).limit_length(22.0)
			_use_body.angular_velocity *= 0.75


func _update_physgun_beam() -> void:
	if is_instance_valid(_phys_body):
		var muzzle := _viewmodel.get_muzzle_world_pos(SandboxManager.Weapon.PHYSGUN)
		var target := _phys_body.to_global(_phys_local_pt)
		var fwd := -_camera.global_basis.z.normalized()
		_physgun_beam.update_beam(true, muzzle, fwd, target, _camera.global_position)
		SoundManager.set_physgun_hum(true)
	else:
		_physgun_beam.update_beam(false, Vector3.ZERO, Vector3.FORWARD, Vector3.ZERO, Vector3.ZERO)
		SoundManager.set_physgun_hum(false)


func _raycast(max_dist: float, mask: int = 1 | 4 | 8) -> Dictionary:
	var space := get_world_3d().direct_space_state
	var origin := _camera.global_position
	var end := origin + (-_camera.global_basis.z.normalized()) * max_dist
	var query := PhysicsRayQueryParameters3D.create(origin, end, mask)
	query.exclude = [get_rid()]
	return space.intersect_ray(query)


func _damage_node(node: Node, amount: float, hit_pos: Vector3) -> void:
	if is_instance_valid(node) and node.has_method("take_damage"):
		node.take_damage(amount, hit_pos)


func _update_target_hud() -> void:
	var hit := _raycast(36.0, 4 | 8)
	if hit.is_empty():
		target_info_changed.emit("")
		return
	var col = hit.get("collider")
	if col is PropBase:
		var pb := col as PropBase
		var status := " [FROZEN]" if pb.is_frozen else ""
		target_info_changed.emit("%s  |  %.0f kg%s" % [pb.prop_name, pb.mass, status])
	elif col is RigidBody3D:
		target_info_changed.emit("Physics Body  |  %.0f kg" % (col as RigidBody3D).mass)
	else:
		target_info_changed.emit("")


func _handle_primary_press() -> void:
	match SandboxManager.current_weapon:
		SandboxManager.Weapon.PHYSGUN:
			_physgun_grab()
		SandboxManager.Weapon.GRAVGUN:
			_gravgun_punt()
		SandboxManager.Weapon.TOOLGUN:
			_toolgun_fire(true)
		SandboxManager.Weapon.CROWBAR:
			_swing_crowbar()
		SandboxManager.Weapon.SMG:
			if _smg_cd <= 0.0:
				_fire_smg()
		SandboxManager.Weapon.SHOTGUN:
			if _shotgun_cd <= 0.0:
				_fire_shotgun()
		SandboxManager.Weapon.AR2:
			if _ar2_cd <= 0.0:
				_fire_ar2()
		SandboxManager.Weapon.CROSSBOW:
			if _crossbow_cd <= 0.0:
				_fire_crossbow()
		SandboxManager.Weapon.ROCKET_LAUNCHER:
			if _rocket_cd <= 0.0:
				_fire_rocket()
		SandboxManager.Weapon.GRENADE:
			if _grenade_cd <= 0.0:
				_fire_grenade()
		SandboxManager.Weapon.SMOKE_GRENADE:
			if _smoke_grenade_cd <= 0.0:
				_fire_smoke_grenade()
		SandboxManager.Weapon.PISTOL:
			if _pistol_cd <= 0.0:
				_fire_pistol()
		SandboxManager.Weapon.REVOLVER:
			if _revolver_cd <= 0.0:
				_fire_revolver()
		SandboxManager.Weapon.AWP:
			if _awp_cd <= 0.0:
				_fire_awp()
		SandboxManager.Weapon.BANANA_LAUNCHER:
			if _banana_cd <= 0.0:
				_fire_banana()
		SandboxManager.Weapon.AIR_HORN:
			if _air_horn_cd <= 0.0:
				_fire_air_horn()
		SandboxManager.Weapon.AK201:
			if _ak201_cd <= 0.0:
				_fire_ak201()
		SandboxManager.Weapon.GLOCK_19X:
			if _glock_19x_cd <= 0.0:
				_fire_glock_19x()


func _handle_secondary_press() -> void:
	match SandboxManager.current_weapon:
		SandboxManager.Weapon.PHYSGUN:
			_physgun_freeze_action()
		SandboxManager.Weapon.GRAVGUN:
			_gravgun_pull_toggle()
		SandboxManager.Weapon.TOOLGUN:
			_toolgun_fire(false)
		SandboxManager.Weapon.CROWBAR:
			_swing_crowbar_alt()
		SandboxManager.Weapon.SMG:
			if _smg_cd <= 0.0:
				_fire_smg_burst()
		SandboxManager.Weapon.SHOTGUN:
			if _shotgun_cd <= 0.0:
				_fire_shotgun_slug()
		SandboxManager.Weapon.AR2:
			if _ar2_cd <= 0.0:
				_fire_ar2_explosion()
		SandboxManager.Weapon.CROSSBOW:
			if _crossbow_cd <= 0.0:
				_fire_crossbow(true)
		SandboxManager.Weapon.AWP:
			_awp_scoped = not _awp_scoped
			_viewmodel.visible = not _third_person and not _awp_scoped
			SandboxManager.notify("AWP scope " + ("ON" if _awp_scoped else "OFF"), "info")
		SandboxManager.Weapon.BANANA_LAUNCHER:
			if _banana_cd <= 0.0:
				_fire_banana(true)
		SandboxManager.Weapon.AIR_HORN:
			if _air_horn_cd <= 0.0:
				_fire_air_horn(true)


func _handle_reload() -> void:
	if SandboxManager.current_weapon == SandboxManager.Weapon.PHYSGUN:
		var hit := _raycast(36.0, 4 | 8)
		if not hit.is_empty() and hit.collider is PropBase:
			var pb := hit.collider as PropBase
			if pb.is_frozen:
				pb.set_frozen(false)
				SoundManager.play_ui("physgun_drop")
				SandboxManager.notify("Unfroze " + pb.prop_name, "info")
		return

	var weapon := SandboxManager.current_weapon
	if not _ammo.has(weapon):
		return
	if _reloading:
		return
	if _ammo[weapon] >= _magazine_sizes[weapon]:
		SandboxManager.notify("Magazine is already full", "info")
		return
	if _reserve_ammo[weapon] <= 0:
		SandboxManager.notify("No reserve ammo", "warn")
		return

	_reloading = true
	_reload_time = 1.35 if weapon != SandboxManager.Weapon.SHOTGUN else 1.8
	_reload_weapon = weapon
	_viewmodel.start_reload()
	SoundManager.play_ui("reload_start", randf_range(0.94, 1.06), -3.0)
	SandboxManager.notify("Reloading " + SandboxManager.WEAPON_NAMES[weapon], "info")
	_emit_weapon_ammo()


func _finish_reload() -> void:
	var weapon := _reload_weapon
	if not _ammo.has(weapon) or not _reserve_ammo.has(weapon):
		_reloading = false
		_reload_weapon = -1
		_viewmodel.finish_reload()
		return
	var needed: int = _magazine_sizes[weapon] - _ammo[weapon]
	var loaded: int = mini(needed, _reserve_ammo[weapon])
	_ammo[weapon] += loaded
	_reserve_ammo[weapon] -= loaded
	_reloading = false
	_reload_time = 0.0
	_reload_weapon = -1
	_viewmodel.finish_reload()
	SoundManager.play_ui("reload_finish", randf_range(0.96, 1.04), -2.0)
	SandboxManager.notify("Reloaded", "info")
	_emit_weapon_ammo()


func _consume_ammo(amount: int = 1) -> bool:
	var weapon := SandboxManager.current_weapon
	if not _ammo.has(weapon):
		return true
	if _reloading:
		SandboxManager.notify("Reloading", "warn")
		return false
	if _ammo[weapon] < amount:
		SandboxManager.notify("Not enough ammo | Press R to reload", "warn")
		return false
	_ammo[weapon] -= amount
	_emit_weapon_ammo()
	return true


func _emit_weapon_ammo() -> void:
	var weapon := SandboxManager.current_weapon
	if _ammo.has(weapon):
		weapon_ammo_changed.emit(_ammo[weapon], _reserve_ammo[weapon], _reloading)
	else:
		weapon_ammo_changed.emit(-1, -1, false)


func _handle_use() -> void:
	if is_instance_valid(_use_body):
		_use_body = null
		SoundManager.play_ui("physgun_drop", 1.1)
		return
	var hit := _raycast(3.2, 4 | 8)
	if hit.is_empty():
		return
	var col = hit.collider
	if col.has_method("use_interact"):
		if col.use_interact(self):
			return
	if col is RigidBody3D and not (col as RigidBody3D).freeze and (col as RigidBody3D).mass <= 65.0:
		_use_body = col as RigidBody3D
		SoundManager.play_ui("ui_click", 1.2)


# --- PHYSGUN ---

func _physgun_grab() -> void:
	var hit := _raycast(36.0, 1 | 4 | 8)
	if hit.is_empty():
		return
	var col = hit.collider
	if col is RigidBody3D:
		_phys_body = col as RigidBody3D
		if _phys_body is PropBase and (_phys_body as PropBase).is_frozen:
			(_phys_body as PropBase).set_frozen(false)
		else:
			_phys_body.freeze = false
		var hit_pt: Vector3 = hit.position
		_phys_local_pt = _phys_body.to_local(hit_pt)
		_phys_dist = clampf(_camera.global_position.distance_to(hit_pt), 1.6, 34.0)
		_phys_target_basis = _phys_body.global_basis
		SoundManager.play_ui("physgun_grab", 1.0, -5.0)
		_viewmodel.trigger_fire_anim(SandboxManager.Weapon.PHYSGUN)


func _release_physgun() -> void:
	if _phys_body != null:
		_phys_body = null
		SoundManager.play_ui("physgun_drop", 1.0, -7.0)


func _physgun_freeze_action() -> void:
	if is_instance_valid(_phys_body):
		var b := _phys_body
		_phys_body = null
		if b is PropBase:
			(b as PropBase).set_frozen(true)
		else:
			b.freeze = true
		SoundManager.play_3d("physgun_freeze", b.global_position, 1.0, -3.0)
		return

	var hit := _raycast(36.0, 4 | 8)
	if not hit.is_empty() and hit.collider is PropBase:
		var pb := hit.collider as PropBase
		pb.set_frozen(not pb.is_frozen)
		SoundManager.play_3d("physgun_freeze", pb.global_position, 1.0 if pb.is_frozen else 0.75, -3.0)


# --- GRAVGUN ---

func _gravgun_pull_toggle() -> void:
	if is_instance_valid(_grav_body):
		_release_gravgun()
		return
	var hit := _raycast(16.0, 1 | 4 | 8)
	if not hit.is_empty() and hit.collider is RigidBody3D:
		var rb := hit.collider as RigidBody3D
		if rb is PropBase and (rb as PropBase).is_frozen:
			return
		_grav_body = rb
		SoundManager.play_ui("gravgun_pull", 1.0, -4.0)


func _release_gravgun() -> void:
	_grav_body = null


func _gravgun_punt() -> void:
	var fwd := -_camera.global_basis.z.normalized()
	_viewmodel.trigger_fire_anim(SandboxManager.Weapon.GRAVGUN)
	if is_instance_valid(_grav_body):
		var rb := _grav_body
		_grav_body = null
		rb.sleeping = false
		rb.linear_velocity = fwd * 30.0 + Vector3.UP * 3.0
		SoundManager.play_3d("gravgun_punt", _camera.global_position, 1.0, -2.0)
		return

	var hit := _raycast(12.0, 1 | 4 | 8)
	if not hit.is_empty() and hit.collider is RigidBody3D:
		var rb := hit.collider as RigidBody3D
		if rb is PropBase and (rb as PropBase).is_frozen:
			return
		rb.sleeping = false
		rb.apply_central_impulse(fwd * clampf(rb.mass * 22.0, 260.0, 950.0) + Vector3.UP * 80.0)
		SoundManager.play_3d("gravgun_punt", hit.position, 1.05, -2.0)
		if rb.has_method("take_damage"):
			rb.take_damage(12.0, hit.position)


# --- TOOLGUN ---

func _toolgun_fire(is_primary: bool) -> void:
	var hit := _raycast(50.0, 1 | 4 | 8)
	if hit.is_empty():
		return

	_viewmodel.trigger_fire_anim(SandboxManager.Weapon.TOOLGUN)
	var muzzle := _viewmodel.get_muzzle_world_pos(SandboxManager.Weapon.TOOLGUN)
	_spawn_tracer(muzzle, hit.position, Color(0.25, 0.72, 1.0))
	SoundManager.play_3d("toolgun_fire", hit.position, randf_range(0.94, 1.06), -3.0)

	var col = hit.collider
	var hit_pos: Vector3 = hit.position
	var hit_normal: Vector3 = hit.normal
	var mode := SandboxManager.current_tool

	match mode:
		SandboxManager.ToolMode.WELD:
			if not is_primary:
				_weld_first_body = null
				SandboxManager.notify("Weld selection cleared", "info")
				return
			if _weld_first_body == null:
				if col is RigidBody3D:
					_weld_first_body = col as PhysicsBody3D
					_weld_first_pos = hit_pos
					SandboxManager.notify("Weld: Select second prop or world", "info")
				else:
					SandboxManager.notify("Weld: First target must be a physics prop!", "warn")
			else:
				if not is_instance_valid(_weld_first_body) or col == _weld_first_body:
					_weld_first_body = null
					return
				if col is PhysicsBody3D:
					_create_weld(_weld_first_body, col as PhysicsBody3D, hit_pos)
					_weld_first_body = null
					SandboxManager.notify("Welded!", "info")

		SandboxManager.ToolMode.ROPE:
			if not is_primary:
				_rope_first_body = null
				SandboxManager.notify("Rope selection cleared", "info")
				return
			if _rope_first_body == null and _rope_first_pt == Vector3.ZERO:
				_rope_first_body = col if col is RigidBody3D else null
				_rope_first_pt = _rope_first_body.to_local(hit_pos) if _rope_first_body else hit_pos
				SandboxManager.notify("Rope: Click second point", "info")
			else:
				var body_b: Node3D = col if col is RigidBody3D else null
				var pt_b: Vector3 = body_b.to_local(hit_pos) if body_b else hit_pos
				var world_a := _rope_first_body.to_global(_rope_first_pt) if is_instance_valid(_rope_first_body) else _rope_first_pt
				var rope := RopeVisual.new()
				rope.body_a = _rope_first_body
				rope.local_a = _rope_first_pt
				rope.body_b = body_b
				rope.local_b = pt_b
				rope.rope_length = maxf(0.5, world_a.distance_to(hit_pos) * 1.02)
				SandboxManager.constraints_container.add_child(rope)
				SandboxManager.register_constraint(rope, "Rope")
				_rope_first_body = null
				_rope_first_pt = Vector3.ZERO
				SandboxManager.notify("Rope attached!", "info")

		SandboxManager.ToolMode.THRUSTER:
			if is_primary and col is RigidBody3D:
				_attach_thruster(col as RigidBody3D, hit_pos, hit_normal)
				SandboxManager.notify("Thruster attached (Hold T to fire!)", "info")

		SandboxManager.ToolMode.BALLOON:
			if is_primary:
				_attach_balloon(col as Node3D, hit_pos)
				SandboxManager.notify("Balloon attached!", "info")

		SandboxManager.ToolMode.AXIS:
			if is_primary and col is RigidBody3D:
				_attach_axis(col as RigidBody3D, hit_pos, hit_normal)
				SandboxManager.notify("Spinning Axis attached!", "info")

		SandboxManager.ToolMode.COLOR:
			if col is PropBase:
				var pb := col as PropBase
				var new_col := SandboxManager.tool_color if is_primary else Color.WHITE
				SandboxManager.push_undo({"type": "color", "node": pb, "prev_color": pb.current_tint})
				pb.apply_tint(new_col)
				SandboxManager.notify("Painted " + pb.prop_name, "info")

		SandboxManager.ToolMode.DUPLICATOR:
			if not is_primary:
				if col is PropBase:
					_dup_prop_id = (col as PropBase).prop_id
					_dup_color = (col as PropBase).current_tint
					SandboxManager.notify("Copied: " + (col as PropBase).prop_name, "info")
			else:
				if _dup_prop_id.is_empty():
					SandboxManager.notify("Right-click a prop first to copy!", "warn")
				else:
					var spawned := PropFactory.spawn_prop(_dup_prop_id, hit_pos + hit_normal * 0.65, SandboxManager.props_container, true)
					if spawned is PropBase:
						(spawned as PropBase).apply_tint(_dup_color)
					SandboxManager.notify("Duplicated!", "info")

		SandboxManager.ToolMode.IGNITER:
			if col is PropBase:
				if is_primary:
					(col as PropBase).ignite(10.0)
					SandboxManager.notify("Ignited!", "info")
				else:
					(col as PropBase).extinguish()
					SandboxManager.notify("Extinguished", "info")

		SandboxManager.ToolMode.REMOVER:
			if is_primary:
				if col is BalloonAttachment:
					(col as BalloonAttachment).pop()
					SandboxManager.notify("Removed Balloon", "info")
				elif col is PropBase:
					var parent := (col as Node).get_parent()
					if parent and parent.name.begins_with("Ragdoll_"):
						parent.queue_free()
						SandboxManager.notify("Removed Ragdoll", "info")
					else:
						(col as Node).queue_free()
						SandboxManager.notify("Removed " + (col as PropBase).prop_name, "info")


func _create_weld(body_a: PhysicsBody3D, body_b: PhysicsBody3D, world_pt: Vector3) -> void:
	var j := Generic6DOFJoint3D.new()
	j.position = world_pt
	j.exclude_nodes_from_collision = true
	for axis_flag in [
		Generic6DOFJoint3D.FLAG_ENABLE_LINEAR_LIMIT,
		Generic6DOFJoint3D.FLAG_ENABLE_ANGULAR_LIMIT
	]:
		j.set_flag_x(axis_flag, true)
		j.set_flag_y(axis_flag, true)
		j.set_flag_z(axis_flag, true)
	for p in [
		Generic6DOFJoint3D.PARAM_LINEAR_LOWER_LIMIT,
		Generic6DOFJoint3D.PARAM_LINEAR_UPPER_LIMIT,
		Generic6DOFJoint3D.PARAM_ANGULAR_LOWER_LIMIT,
		Generic6DOFJoint3D.PARAM_ANGULAR_UPPER_LIMIT
	]:
		j.set_param_x(p, 0.0)
		j.set_param_y(p, 0.0)
		j.set_param_z(p, 0.0)
	SandboxManager.constraints_container.add_child(j)
	j.node_a = j.get_path_to(body_a)
	j.node_b = j.get_path_to(body_b)
	SandboxManager.register_constraint(j, "Weld")


func _attach_thruster(rb: RigidBody3D, hit_pos: Vector3, hit_normal: Vector3) -> void:
	var th := ThrusterAttachment.new()
	th.parent_body = rb
	th.thrust_force = SandboxManager.thruster_force
	rb.add_child(th)
	th.global_position = hit_pos + hit_normal * 0.14
	var up := hit_normal.normalized()
	var ref := Vector3.FORWARD if absf(up.dot(Vector3.FORWARD)) < 0.9 else Vector3.RIGHT
	var x := up.cross(ref).normalized()
	var z := x.cross(up).normalized()
	th.global_basis = Basis(x, up, z)
	SandboxManager.register_constraint(th, "Thruster")


func _attach_balloon(target_node: Node3D, hit_pos: Vector3) -> void:
	var b := BalloonAttachment.new()
	b.lift_force = SandboxManager.balloon_lift
	b.position = hit_pos + Vector3(0, 1.8, 0)

	var mi := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.28
	sm.height = 0.64
	mi.mesh = sm
	var mat := StandardMaterial3D.new()
	mat.albedo_color = SandboxManager.tool_color
	mat.roughness = 0.22
	mi.material_override = mat
	b.add_child(mi)

	var cs := CollisionShape3D.new()
	var ss := SphereShape3D.new()
	ss.radius = 0.28
	cs.shape = ss
	b.add_child(cs)

	SandboxManager.props_container.add_child(b)

	var rope := RopeVisual.new()
	rope.body_a = b
	rope.local_a = Vector3(0, -0.3, 0)
	if target_node is RigidBody3D:
		rope.body_b = target_node
		rope.local_b = target_node.to_local(hit_pos)
	else:
		rope.body_b = null
		rope.local_b = hit_pos
	rope.rope_length = 1.55
	rope.stiffness = 120.0
	rope.rope_color = Color(0.92, 0.92, 0.94)
	rope.rope_radius = 0.01
	SandboxManager.constraints_container.add_child(rope)
	b.rope_node = rope

	SandboxManager.register_constraint(b, "Balloon", [rope])


func _attach_axis(rb: RigidBody3D, hit_pos: Vector3, hit_normal: Vector3) -> void:
	var anchor := StaticBody3D.new()
	anchor.collision_layer = 0
	anchor.collision_mask = 0
	anchor.position = hit_pos
	SandboxManager.constraints_container.add_child(anchor)

	var hinge := HingeJoint3D.new()
	hinge.position = hit_pos
	# HingeJoint3D rotates around local Z; align local Z with hit_normal
	var z_axis := hit_normal.normalized()
	var ref := Vector3.UP if absf(z_axis.dot(Vector3.UP)) < 0.9 else Vector3.RIGHT
	var x_axis := ref.cross(z_axis).normalized()
	var y_axis := z_axis.cross(x_axis).normalized()
	hinge.basis = Basis(x_axis, y_axis, z_axis)
	hinge.set_flag(HingeJoint3D.FLAG_USE_LIMIT, false)
	SandboxManager.constraints_container.add_child(hinge)
	hinge.node_a = hinge.get_path_to(rb)
	hinge.node_b = hinge.get_path_to(anchor)
	SandboxManager.register_constraint(hinge, "Axis", [anchor])


# --- CROWBAR & SMG ---

func _swing_crowbar() -> void:
	if _crowbar_cd > 0.0:
		return
	_crowbar_cd = 0.32
	_viewmodel.trigger_fire_anim(SandboxManager.Weapon.CROWBAR)
	SoundManager.play_ui("crowbar_swing", randf_range(0.92, 1.08), -3.0)

	var hit := _raycast(2.9, 1 | 4 | 8 | 16)
	if hit.is_empty():
		return
	var hit_liquid := _spawn_liquid_hit(hit, 0.9)
	if hit_liquid:
		return
	SoundManager.play_3d("crowbar_hit", hit.position, randf_range(0.9, 1.12), -2.0)
	_spawn_impact_spark(hit.position, Color(1.0, 0.85, 0.45))
	var col = hit.collider
	if col is RigidBody3D:
		var rb := col as RigidBody3D
		if rb is PropBase and not (rb as PropBase).is_frozen:
			rb.sleeping = false
			rb.apply_impulse((- _camera.global_basis.z.normalized()) * 210.0, hit.position - rb.global_position)
		_damage_node(rb, 26.0, hit.position)
	elif col is Node and col.has_method("take_damage"):
		_damage_node(col, 26.0, hit.position)


func _swing_crowbar_alt() -> void:
	if _crowbar_cd > 0.0:
		return
	_crowbar_cd = 0.58
	_viewmodel.trigger_fire_anim(SandboxManager.Weapon.CROWBAR)
	SoundManager.play_ui("crowbar_swing", 0.72, -2.0)
	var hit := _raycast(3.8, 1 | 4 | 8 | 16)
	if hit.is_empty():
		return
	_spawn_impact_spark(hit.position, Color(1.0, 0.75, 0.32))
	var col = hit.collider
	if col is RigidBody3D:
		var rb := col as RigidBody3D
		rb.apply_central_impulse((-_camera.global_basis.z.normalized()) * clampf(rb.mass * 38.0, 500.0, 1800.0))
		_damage_node(rb, 38.0, hit.position)
	elif col is Node and col.has_method("take_damage"):
		_damage_node(col, 38.0, hit.position)


func _fire_smg_burst() -> void:
	_smg_cd = 0.55
	SandboxManager.notify("SMG 3-round burst", "info")
	for i in 3:
		get_tree().create_timer(i * 0.075).timeout.connect(_fire_smg)


func _fire_pistol() -> void:
	if not _consume_ammo():
		return
	_pistol_cd = 0.28
	_viewmodel.trigger_fire_anim(SandboxManager.Weapon.PISTOL)
	SoundManager.play_3d("smg_fire", _camera.global_position, 1.18, -5.0)
	_pitch = clampf(_pitch + 0.018, -1.52, 1.52)
	_head.rotation.x = _pitch
	var hit := _raycast(120.0, 1 | 4 | 8 | 16)
	if hit.is_empty():
		return
	if _spawn_liquid_hit(hit, 0.55):
		return
	var muzzle := _viewmodel.get_muzzle_world_pos(SandboxManager.Weapon.PISTOL)
	_spawn_tracer(muzzle, hit.position, Color(1.0, 0.72, 0.28), 0.52)
	_spawn_impact_spark(hit.position, Color(1.0, 0.68, 0.26))
	_spawn_bullet_decal(hit.position, hit.normal, 0.12, hit.collider)
	var col = hit.collider
	if col is RigidBody3D:
		var rb := col as RigidBody3D
		_damage_node(rb, 24.0, hit.position)
	elif col is Node and col.has_method("take_damage"):
		_damage_node(col, 24.0, hit.position)


func _fire_revolver() -> void:
	if not _consume_ammo():
		return
	_revolver_cd = 0.70
	_viewmodel.trigger_fire_anim(SandboxManager.Weapon.REVOLVER)
	SoundManager.play_3d("smg_fire", _camera.global_position, 0.68, 2.0)
	_pitch = clampf(_pitch + 0.045, -1.52, 1.52)
	_head.rotation.x = _pitch
	var hit := _raycast(150.0, 1 | 4 | 8 | 16)
	if hit.is_empty():
		return
	if _spawn_liquid_hit(hit, 0.75):
		return
	var muzzle := _viewmodel.get_muzzle_world_pos(SandboxManager.Weapon.REVOLVER)
	_spawn_tracer(muzzle, hit.position, Color(1.0, 0.46, 0.16), 0.72)
	_spawn_impact_spark(hit.position, Color(1.0, 0.58, 0.18))
	_spawn_bullet_decal(hit.position, hit.normal, 0.18, hit.collider)
	var col = hit.collider
	if col is RigidBody3D:
		var rb := col as RigidBody3D
		rb.apply_impulse((-_camera.global_basis.z.normalized()) * clampf(rb.mass * 55.0, 700.0, 2200.0), hit.position - rb.global_position)
		_damage_node(rb, 55.0, hit.position)
	elif col is Node and col.has_method("take_damage"):
		_damage_node(col, 55.0, hit.position)


func _fire_ak201() -> void:
	if not _consume_ammo():
		return
	_ak201_cd = 0.095
	_viewmodel.trigger_fire_anim(SandboxManager.Weapon.AK201)
	SoundManager.play_3d("smg_fire", _camera.global_position, randf_range(0.88, 0.96), -2.0)
	_pitch = clampf(_pitch + 0.012, -1.52, 1.52)
	_head.rotation.x = _pitch
	var hit := _raycast(180.0, 1 | 4 | 8 | 16)
	if hit.is_empty():
		return
	if _spawn_liquid_hit(hit, 0.65):
		return
	var muzzle := _viewmodel.get_muzzle_world_pos(SandboxManager.Weapon.AK201)
	_spawn_tracer(muzzle, hit.position, Color(1.0, 0.62, 0.22), 0.48)
	_spawn_impact_spark(hit.position, Color(1.0, 0.58, 0.20))
	_spawn_bullet_decal(hit.position, hit.normal, 0.14, hit.collider)
	var col = hit.collider
	if col is RigidBody3D:
		_damage_node(col, 31.0, hit.position)
	elif col is Node and col.has_method("take_damage"):
		_damage_node(col, 31.0, hit.position)


func _fire_glock_19x() -> void:
	if not _consume_ammo():
		return
	_glock_19x_cd = 0.20
	_viewmodel.trigger_fire_anim(SandboxManager.Weapon.GLOCK_19X)
	SoundManager.play_3d("smg_fire", _camera.global_position, 1.25, -6.0)
	_pitch = clampf(_pitch + 0.014, -1.52, 1.52)
	_head.rotation.x = _pitch
	var hit := _raycast(130.0, 1 | 4 | 8 | 16)
	if hit.is_empty():
		return
	if _spawn_liquid_hit(hit, 0.55):
		return
	var muzzle := _viewmodel.get_muzzle_world_pos(SandboxManager.Weapon.GLOCK_19X)
	_spawn_tracer(muzzle, hit.position, Color(1.0, 0.82, 0.42), 0.46)
	_spawn_impact_spark(hit.position, Color(1.0, 0.72, 0.32))
	_spawn_bullet_decal(hit.position, hit.normal, 0.12, hit.collider)
	var col = hit.collider
	if col is RigidBody3D:
		_damage_node(col, 26.0, hit.position)
	elif col is Node and col.has_method("take_damage"):
		_damage_node(col, 26.0, hit.position)


func _fire_awp() -> void:
	if not _consume_ammo():
		return
	_awp_cd = 1.45
	_viewmodel.trigger_fire_anim(SandboxManager.Weapon.AWP)
	SoundManager.play_3d("smg_fire", _camera.global_position, 0.42, 4.0)
	var hit := _raycast(300.0, 1 | 4 | 8 | 16)
	if hit.is_empty():
		return
	if _spawn_liquid_hit(hit, 0.95):
		return
	var muzzle := _viewmodel.get_muzzle_world_pos(SandboxManager.Weapon.AWP)
	_spawn_tracer(muzzle, hit.position, Color(0.78, 0.92, 1.0), 0.38)
	_spawn_impact_spark(hit.position, Color(0.72, 0.88, 1.0))
	_spawn_bullet_decal(hit.position, hit.normal, 0.16, hit.collider)
	var col = hit.collider
	if col is RigidBody3D:
		var rb := col as RigidBody3D
		rb.apply_impulse((-_camera.global_basis.z.normalized()) * clampf(rb.mass * 100.0, 1000.0, 4000.0), hit.position - rb.global_position)
		_damage_node(rb, 100.0, hit.position)
	elif col is Node and col.has_method("take_damage"):
		_damage_node(col, 100.0, hit.position)


func _fire_smg() -> void:
	if not _consume_ammo():
		return
	_smg_cd = 0.095
	_viewmodel.trigger_fire_anim(SandboxManager.Weapon.SMG)
	SoundManager.play_3d("smg_fire", _camera.global_position, randf_range(0.95, 1.08), -4.0)
	_pitch = clampf(_pitch + 0.012, -1.52, 1.52)
	_head.rotation.x = _pitch

	var hit := _raycast(95.0, 1 | 4 | 8 | 16)
	if hit.is_empty():
		return
	if _spawn_liquid_hit(hit, 0.55):
		return
	var muzzle := _viewmodel.get_muzzle_world_pos(SandboxManager.Weapon.SMG)
	_spawn_tracer(muzzle, hit.position, Color(1.0, 0.85, 0.45))
	_spawn_impact_spark(hit.position, Color(1.0, 0.78, 0.35))
	_spawn_bullet_decal(hit.position, hit.normal, 0.13, hit.collider)

	var col = hit.collider
	if col is RigidBody3D:
		var rb := col as RigidBody3D
		if rb is PropBase and not (rb as PropBase).is_frozen:
			rb.sleeping = false
			rb.apply_impulse((-_camera.global_basis.z.normalized()) * 135.0, hit.position - rb.global_position)
		_damage_node(rb, 18.0, hit.position)
	elif col is Node and col.has_method("take_damage"):
		_damage_node(col, 18.0, hit.position)


func _fire_shotgun() -> void:
	if not _consume_ammo():
		return
	_shotgun_cd = 0.75
	_viewmodel.trigger_fire_anim(SandboxManager.Weapon.SHOTGUN)
	SoundManager.play_3d("smg_fire", _camera.global_position, 0.72, 1.0)
	_pitch = clampf(_pitch + 0.028, -1.52, 1.52)
	_head.rotation.x = _pitch

	var forward := -_camera.global_basis.z.normalized()
	var right := _camera.global_basis.x.normalized()
	var up := _camera.global_basis.y.normalized()
	var muzzle := _camera.global_position

	for pellet in range(8):
		var spread := Vector2(randf_range(-0.045, 0.045), randf_range(-0.045, 0.045))
		var direction := (forward + right * spread.x + up * spread.y).normalized()
		var origin := _camera.global_position
		var query := PhysicsRayQueryParameters3D.create(origin, origin + direction * 55.0, 1 | 4 | 8 | 16)
		query.exclude = [get_rid()]
		var hit := get_world_3d().direct_space_state.intersect_ray(query)
		if hit.is_empty():
			continue
		if _spawn_liquid_hit(hit, 0.85):
			continue
		_spawn_tracer(muzzle, hit.position, Color(1.0, 0.72, 0.28))
		_spawn_bullet_decal(hit.position, hit.normal, 0.16, hit.collider)
		var col = hit.collider
		if col is RigidBody3D:
			var rb := col as RigidBody3D
			rb.apply_impulse(direction * 65.0, hit.position - rb.global_position)
			_damage_node(rb, 10.0, hit.position)
		elif col is Node and col.has_method("take_damage"):
			_damage_node(col, 10.0, hit.position)


func _fire_shotgun_slug() -> void:
	if not _consume_ammo(2):
		return
	_shotgun_cd = 1.05
	_viewmodel.trigger_fire_anim(SandboxManager.Weapon.SHOTGUN)
	SoundManager.play_3d("smg_fire", _camera.global_position, 0.62, 2.0)
	_pitch = clampf(_pitch + 0.055, -1.52, 1.52)
	_head.rotation.x = _pitch
	var hit := _raycast(180.0, 1 | 4 | 8 | 16)
	if hit.is_empty():
		return
	if _spawn_liquid_hit(hit, 0.9):
		return
	var muzzle := _viewmodel.get_muzzle_world_pos(SandboxManager.Weapon.SHOTGUN)
	_spawn_tracer(muzzle, hit.position, Color(1.0, 0.42, 0.16))
	_spawn_impact_spark(hit.position, Color(1.0, 0.62, 0.24))
	_spawn_bullet_decal(hit.position, hit.normal, 0.22, hit.collider)
	var col = hit.collider
	if col is RigidBody3D:
		var rb := col as RigidBody3D
		rb.apply_impulse((-_camera.global_basis.z.normalized()) * clampf(rb.mass * 95.0, 900.0, 3500.0), hit.position - rb.global_position)
		_damage_node(rb, 65.0, hit.position)
	elif col is Node and col.has_method("take_damage"):
		_damage_node(col, 65.0, hit.position)


func _fire_ar2() -> void:
	if not _consume_ammo():
		return
	_ar2_cd = 0.14
	_viewmodel.trigger_fire_anim(SandboxManager.Weapon.AR2)
	SoundManager.play_3d("ar2_fire", _camera.global_position, randf_range(0.95, 1.05), -2.0)
	_pitch = clampf(_pitch + 0.009, -1.52, 1.52)
	_head.rotation.x = _pitch

	var hit := _raycast(130.0, 1 | 4 | 8 | 16)
	if hit.is_empty() or _spawn_liquid_hit(hit, 0.5):
		return
	var muzzle := _viewmodel.get_muzzle_world_pos(SandboxManager.Weapon.AR2)
	_spawn_tracer(muzzle, hit.position, Color(0.46, 0.86, 1.0))
	_spawn_impact_spark(hit.position, Color(0.42, 0.82, 1.0))
	_spawn_bullet_decal(hit.position, hit.normal, 0.14, hit.collider)

	var col = hit.collider
	if col is RigidBody3D:
		var rb := col as RigidBody3D
		if rb is PropBase and not (rb as PropBase).is_frozen:
			rb.sleeping = false
			rb.apply_impulse((-_camera.global_basis.z.normalized()) * 175.0, hit.position - rb.global_position)
		_damage_node(rb, 28.0, hit.position)
	elif col is Node and col.has_method("take_damage"):
		_damage_node(col, 28.0, hit.position)


func _fire_ar2_explosion() -> void:
	if not _consume_ammo(10):
		return
	_ar2_cd = 1.15
	_viewmodel.trigger_fire_anim(SandboxManager.Weapon.AR2)
	SoundManager.play_3d("ar2_fire", _camera.global_position, 0.48, 3.0)
	var hit := _raycast(90.0, 1 | 4 | 8 | 16)
	var origin: Vector3 = hit.position if not hit.is_empty() else _camera.global_position - _camera.global_basis.z * 90.0
	var muzzle := _viewmodel.get_muzzle_world_pos(SandboxManager.Weapon.AR2)
	_spawn_tracer(muzzle, origin, Color(0.46, 0.86, 1.0))
	_explode_at(origin, 4.5, 75.0)


func _fire_crossbow(explosive: bool = false) -> void:
	if not _consume_ammo():
		return
	_crossbow_cd = 0.85
	_viewmodel.trigger_fire_anim(SandboxManager.Weapon.CROSSBOW)
	SoundManager.play_3d("crossbow_fire", _camera.global_position, randf_range(0.94, 1.06), -1.0)

	var root := get_tree().current_scene
	if not root:
		return
	var bolt := Node3D.new()
	var shaft := MeshInstance3D.new()
	var shaft_mesh := CylinderMesh.new()
	shaft_mesh.top_radius = 0.012
	shaft_mesh.bottom_radius = 0.018
	shaft_mesh.height = 0.78
	shaft.mesh = shaft_mesh
	shaft.rotation.x = -PI * 0.5
	var shaft_mat := StandardMaterial3D.new()
	shaft_mat.albedo_color = Color(0.62, 0.66, 0.7)
	shaft_mat.metallic = 0.82
	shaft_mat.roughness = 0.28
	shaft.material_override = shaft_mat
	bolt.add_child(shaft)
	var tip := MeshInstance3D.new()
	var tip_mesh := CylinderMesh.new()
	tip_mesh.top_radius = 0.0
	tip_mesh.bottom_radius = 0.034
	tip_mesh.height = 0.13
	tip.mesh = tip_mesh
	tip.rotation.x = -PI * 0.5
	tip.position.z = -0.43
	tip.material_override = shaft_mat
	bolt.add_child(tip)
	root.add_child(bolt)

	var direction := -_camera.global_basis.z.normalized()
	bolt.global_position = _viewmodel.get_muzzle_world_pos(SandboxManager.Weapon.CROSSBOW)
	var up := Vector3.RIGHT if absf(direction.dot(Vector3.UP)) > 0.98 else Vector3.UP
	bolt.look_at(bolt.global_position + direction, up)
	_crossbow_bolts.append({
		"node": bolt,
		"velocity": direction * 72.0,
		"lifetime": 8.0,
		"explosive": explosive,
	})


func _update_crossbow_bolts(delta: float) -> void:
	var active_bolts: Array[Dictionary] = []
	for bolt_state in _crossbow_bolts:
		var bolt = bolt_state.get("node") as Node3D
		if not is_instance_valid(bolt):
			continue
		var lifetime: float = bolt_state.get("lifetime", 0.0) - delta
		if lifetime <= 0.0:
			bolt.queue_free()
			continue

		var velocity: Vector3 = bolt_state.get("velocity", Vector3.ZERO)
		velocity.y -= 2.4 * delta
		var next_position: Vector3 = bolt.global_position + velocity * delta
		var query := PhysicsRayQueryParameters3D.create(bolt.global_position, next_position, 1 | 4 | 8 | 16)
		query.exclude = [get_rid()]
		var hit := get_world_3d().direct_space_state.intersect_ray(query)
		if not hit.is_empty():
			var hit_pos: Vector3 = hit.position
			if not _spawn_liquid_hit(hit, 0.75):
				if bolt_state.get("explosive", false):
					_explode_at(hit_pos, 5.0, 95.0)
				_spawn_bullet_decal(hit_pos, hit.normal, 0.2, hit.collider)
				_spawn_impact_spark(hit_pos, Color(0.72, 0.78, 0.84))
				var collider = hit.collider
				if collider is RigidBody3D:
					var rb := collider as RigidBody3D
					if not rb.freeze:
						rb.sleeping = false
						rb.apply_impulse(velocity.normalized() * 260.0, hit_pos - rb.global_position)
					_damage_node(rb, 80.0, hit_pos)
				elif collider is Node and collider.has_method("take_damage"):
					_damage_node(collider, 80.0, hit_pos)
				if collider is Node3D:
					bolt.reparent(collider, true)
					bolt.global_position = hit_pos
					get_tree().create_timer(12.0).timeout.connect(bolt.queue_free)
				else:
					bolt.queue_free()
			else:
				bolt.queue_free()
			continue

		bolt.global_position = next_position
		var up := Vector3.RIGHT if absf(velocity.normalized().dot(Vector3.UP)) > 0.98 else Vector3.UP
		bolt.look_at(next_position + velocity.normalized(), up)
		bolt_state["velocity"] = velocity
		bolt_state["lifetime"] = lifetime
		active_bolts.append(bolt_state)
	_crossbow_bolts = active_bolts


func _fire_rocket() -> void:
	if not _consume_ammo():
		return
	_rocket_cd = 1.25
	_viewmodel.trigger_fire_anim(SandboxManager.Weapon.ROCKET_LAUNCHER)
	SoundManager.play_3d("smg_fire", _camera.global_position, 0.48, 3.0)

	var root := get_tree().current_scene
	if not root:
		return
	var rocket := Node3D.new()
	var body := MeshInstance3D.new()
	var body_mesh := CylinderMesh.new()
	body_mesh.top_radius = 0.095
	body_mesh.bottom_radius = 0.095
	body_mesh.height = 0.58
	body.mesh = body_mesh
	body.rotation.x = PI * 0.5
	var body_mat := StandardMaterial3D.new()
	body_mat.albedo_color = Color(0.78, 0.80, 0.76)
	body_mat.metallic = 0.72
	body_mat.roughness = 0.34
	body.material_override = body_mat
	rocket.add_child(body)
	var nose := MeshInstance3D.new()
	var nose_mesh := CylinderMesh.new()
	nose_mesh.top_radius = 0.0
	nose_mesh.bottom_radius = 0.095
	nose_mesh.height = 0.18
	nose.mesh = nose_mesh
	nose.rotation.x = PI * 0.5
	nose.position.z = -0.38
	nose.material_override = body_mat
	rocket.add_child(nose)
	root.add_child(rocket)

	var direction := -_camera.global_basis.z.normalized()
	rocket.global_position = _viewmodel.get_muzzle_world_pos(SandboxManager.Weapon.ROCKET_LAUNCHER)
	rocket.look_at(rocket.global_position + direction, Vector3.UP)
	_rocket_projectiles.append({
		"node": rocket,
		"velocity": direction * 34.0,
		"lifetime": 8.0,
	})


func _fire_grenade() -> void:
	if not _consume_ammo():
		return
	_grenade_cd = 0.8
	_viewmodel.trigger_fire_anim(SandboxManager.Weapon.GRENADE)
	SoundManager.play_ui("ui_click", 0.72)

	var root := get_tree().current_scene
	if not root:
		return
	var grenade := _create_grenade_world_model(false)
	root.add_child(grenade)

	var direction := (-_camera.global_basis.z + Vector3.UP * 0.22).normalized()
	grenade.global_position = _camera.global_position + direction * 0.8
	_grenade_projectiles.append({
		"node": grenade,
		"velocity": direction * 20.0,
		"lifetime": 3.5,
	})


func _fire_smoke_grenade() -> void:
	if not _consume_ammo():
		return
	_smoke_grenade_cd = 0.65
	_viewmodel.trigger_fire_anim(SandboxManager.Weapon.SMOKE_GRENADE)
	SoundManager.play_ui("ui_click", 0.78)

	var root := get_tree().current_scene
	if not root:
		return
	var grenade := _create_grenade_world_model(true)
	root.add_child(grenade)
	var direction := (-_camera.global_basis.z + Vector3.UP * 0.24).normalized()
	grenade.global_position = _camera.global_position + direction * 0.8
	_smoke_grenade_projectiles.append({
		"node": grenade,
		"velocity": direction * 18.0,
		"lifetime": 2.2,
	})


func _create_grenade_world_model(smoke: bool) -> Node3D:
	var grenade := Node3D.new()

	var body_mat := StandardMaterial3D.new()
	body_mat.albedo_color = Color(0.30, 0.39, 0.22) if smoke else Color(0.24, 0.38, 0.20)
	body_mat.metallic = 0.24
	body_mat.roughness = 0.58

	var steel_mat := StandardMaterial3D.new()
	steel_mat.albedo_color = Color(0.42, 0.44, 0.39)
	steel_mat.metallic = 0.62
	steel_mat.roughness = 0.38

	var brass_mat := StandardMaterial3D.new()
	brass_mat.albedo_color = Color(0.78, 0.68, 0.26)
	brass_mat.metallic = 0.48
	brass_mat.roughness = 0.38

	var body := MeshInstance3D.new()
	var body_mesh := CylinderMesh.new()
	body_mesh.top_radius = 0.105
	body_mesh.bottom_radius = 0.105
	body_mesh.height = 0.24 if smoke else 0.22
	body_mesh.radial_segments = 16
	body.mesh = body_mesh
	body.material_override = body_mat
	grenade.add_child(body)

	var top := MeshInstance3D.new()
	var top_mesh := CylinderMesh.new()
	top_mesh.top_radius = 0.082
	top_mesh.bottom_radius = 0.082
	top_mesh.height = 0.018
	top_mesh.radial_segments = 16
	top.mesh = top_mesh
	top.position.y = 0.129 if smoke else 0.119
	top.material_override = brass_mat if smoke else steel_mat
	grenade.add_child(top)

	var bottom := MeshInstance3D.new()
	var bottom_mesh := CylinderMesh.new()
	bottom_mesh.top_radius = 0.098
	bottom_mesh.bottom_radius = 0.098
	bottom_mesh.height = 0.018
	bottom_mesh.radial_segments = 16
	bottom.mesh = bottom_mesh
	bottom.position.y = -0.129 if smoke else -0.119
	bottom.material_override = steel_mat
	grenade.add_child(bottom)

	for i in range(8):
		var rib := MeshInstance3D.new()
		var rib_mesh := BoxMesh.new()
		rib_mesh.size = Vector3(0.012, 0.19 if not smoke else 0.21, 0.018)
		rib.mesh = rib_mesh
		var angle := float(i) / 8.0 * TAU
		rib.position = Vector3(cos(angle) * 0.106, 0.0, sin(angle) * 0.106)
		rib.rotation.y = angle
		rib.material_override = steel_mat
		grenade.add_child(rib)

	var fuze := MeshInstance3D.new()
	var fuze_mesh := CylinderMesh.new()
	fuze_mesh.top_radius = 0.055
	fuze_mesh.bottom_radius = 0.055
	fuze_mesh.height = 0.038
	fuze_mesh.radial_segments = 12
	fuze.mesh = fuze_mesh
	fuze.position = Vector3(0.0, 0.148 if smoke else 0.138, 0.0)
	fuze.material_override = steel_mat
	grenade.add_child(fuze)

	var lever := MeshInstance3D.new()
	var lever_mesh := BoxMesh.new()
	lever_mesh.size = Vector3(0.075, 0.018, 0.112)
	lever.mesh = lever_mesh
	lever.position = Vector3(0.0, 0.158 if smoke else 0.148, -0.058)
	lever.rotation.x = deg_to_rad(-8.0)
	lever.material_override = steel_mat
	grenade.add_child(lever)

	var pin := MeshInstance3D.new()
	var pin_mesh := TorusMesh.new()
	pin_mesh.inner_radius = 0.018
	pin_mesh.outer_radius = 0.027
	pin_mesh.rings = 8
	pin_mesh.ring_segments = 12
	pin.mesh = pin_mesh
	pin.position = Vector3(0.0, 0.175 if smoke else 0.165, -0.095)
	pin.rotation.x = deg_to_rad(90.0)
	pin.material_override = brass_mat
	grenade.add_child(pin)

	return grenade


func _update_rocket_projectiles(delta: float) -> void:
	var active: Array[Dictionary] = []
	for state in _rocket_projectiles:
		var rocket = state.get("node") as Node3D
		if not is_instance_valid(rocket):
			continue
		var lifetime: float = state.get("lifetime", 0.0) - delta
		if lifetime <= 0.0:
			_explode_at(rocket.global_position, 7.0, 150.0, true)
			rocket.queue_free()
			continue
		var velocity: Vector3 = state.get("velocity", Vector3.ZERO)
		var next_position: Vector3 = rocket.global_position + velocity * delta
		var query := PhysicsRayQueryParameters3D.create(rocket.global_position, next_position, 1 | 4 | 8 | 16)
		query.exclude = [get_rid()]
		var hit := get_world_3d().direct_space_state.intersect_ray(query)
		if not hit.is_empty():
			_explode_at(hit.position, 7.0, 150.0, true)
			rocket.queue_free()
			continue
		rocket.global_position = next_position
		rocket.look_at(next_position + velocity.normalized(), Vector3.UP)
		state["lifetime"] = lifetime
		active.append(state)
	_rocket_projectiles = active


func _update_grenade_projectiles(delta: float) -> void:
	var active: Array[Dictionary] = []
	for state in _grenade_projectiles:
		var grenade = state.get("node") as Node3D
		if not is_instance_valid(grenade):
			continue
		var lifetime: float = state.get("lifetime", 0.0) - delta
		if lifetime <= 0.0:
			_explode_at(grenade.global_position, 5.5, 110.0)
			grenade.queue_free()
			continue
		var velocity: Vector3 = state.get("velocity", Vector3.ZERO)
		velocity.y -= SandboxManager.BASE_GRAVITY * delta
		var next_position: Vector3 = grenade.global_position + velocity * delta
		var query := PhysicsRayQueryParameters3D.create(grenade.global_position, next_position, 1 | 4 | 8 | 16)
		query.exclude = [get_rid()]
		var hit := get_world_3d().direct_space_state.intersect_ray(query)
		if not hit.is_empty():
			var normal: Vector3 = hit.normal
			velocity = velocity - normal * 2.0 * velocity.dot(normal)
			velocity *= 0.58
			next_position = hit.position + normal * 0.035
		grenade.global_position = next_position
		grenade.rotate(Vector3.UP, velocity.length() * delta * 2.4)
		state["velocity"] = velocity
		state["lifetime"] = lifetime
		active.append(state)
	_grenade_projectiles = active


func _update_smoke_grenade_projectiles(delta: float) -> void:
	var active: Array[Dictionary] = []
	for state in _smoke_grenade_projectiles:
		var grenade := state.get("node") as Node3D
		if not is_instance_valid(grenade):
			continue
		var lifetime: float = state.get("lifetime", 0.0) - delta
		if lifetime <= 0.0:
			SmokeVolume.spawn(get_tree().current_scene, grenade.global_position)
			grenade.queue_free()
			continue
		var velocity: Vector3 = state.get("velocity", Vector3.ZERO)
		velocity.y -= SandboxManager.BASE_GRAVITY * delta
		var next_position := grenade.global_position + velocity * delta
		var query := PhysicsRayQueryParameters3D.create(grenade.global_position, next_position, 1 | 4 | 8 | 16)
		query.exclude = [get_rid()]
		var hit := get_world_3d().direct_space_state.intersect_ray(query)
		if not hit.is_empty():
			var normal: Vector3 = hit.normal
			velocity = (velocity - normal * 2.0 * velocity.dot(normal)) * 0.52
			next_position = hit.position + normal * 0.035
		grenade.global_position = next_position
		grenade.rotate(Vector3.UP, velocity.length() * delta * 2.8)
		state["velocity"] = velocity
		state["lifetime"] = lifetime
		active.append(state)
	_smoke_grenade_projectiles = active


func _fire_banana(burst: bool = false) -> void:
	_banana_cd = 0.18 if burst else 0.42
	_viewmodel.trigger_fire_anim(SandboxManager.Weapon.BANANA_LAUNCHER)
	SoundManager.play_ui("ui_click", 1.35 if burst else 1.15, -2.0)

	var root := get_tree().current_scene
	if not root:
		return
	var count: int = 5 if burst else 1
	var direction := -_camera.global_basis.z.normalized()
	for i in count:
		var banana := Node3D.new()
		var fruit := MeshInstance3D.new()
		var fruit_mesh := CapsuleMesh.new()
		fruit_mesh.radius = 0.055
		fruit_mesh.height = 0.24
		fruit.mesh = fruit_mesh
		fruit.rotation.z = randf_range(-0.45, 0.45)
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(1.0, randf_range(0.68, 0.88), 0.08)
		mat.roughness = 0.55
		fruit.material_override = mat
		banana.add_child(fruit)
		root.add_child(banana)

		var spread: Vector3 = _camera.global_basis.x * randf_range(-0.16, 0.16)
		spread += _camera.global_basis.y * randf_range(-0.10, 0.10)
		var velocity := (direction + spread + Vector3.UP * randf_range(0.12, 0.24)).normalized() * randf_range(18.0, 24.0)
		banana.global_position = _viewmodel.get_muzzle_world_pos(SandboxManager.Weapon.BANANA_LAUNCHER)
		_banana_projectiles.append({
			"node": banana,
			"velocity": velocity,
			"lifetime": 5.0,
			"bounces": 0,
		})


func _update_banana_projectiles(delta: float) -> void:
	var active: Array[Dictionary] = []
	for state in _banana_projectiles:
		var banana = state.get("node") as Node3D
		if not is_instance_valid(banana):
			continue
		var lifetime: float = state.get("lifetime", 0.0) - delta
		if lifetime <= 0.0:
			banana.queue_free()
			continue

		var velocity: Vector3 = state.get("velocity", Vector3.ZERO)
		velocity.y -= SandboxManager.BASE_GRAVITY * 0.55 * delta
		var next_position: Vector3 = banana.global_position + velocity * delta
		var query := PhysicsRayQueryParameters3D.create(banana.global_position, next_position, 1 | 4 | 8 | 16)
		query.exclude = [get_rid()]
		var hit := get_world_3d().direct_space_state.intersect_ray(query)
		if not hit.is_empty():
			var normal: Vector3 = hit.normal
			var bounces: int = state.get("bounces", 0)
			_spawn_impact_spark(hit.position, Color(1.0, 0.78, 0.12))
			SoundManager.play_3d("balloon_pop", hit.position, randf_range(1.05, 1.18), -3.0)
			if bounces < 4:
				velocity = velocity - normal * 1.65 * velocity.dot(normal)
				velocity *= 0.72
				velocity.y = maxf(velocity.y, 4.5)
				next_position = hit.position + normal * 0.04
				state["bounces"] = bounces + 1
			else:
				var collider = hit.collider
				if collider is RigidBody3D:
					var rb := collider as RigidBody3D
					rb.apply_impulse((-normal) * clampf(rb.mass * 12.0, 220.0, 900.0), hit.position - rb.global_position)
					_damage_node(rb, 8.0, hit.position)
				banana.queue_free()
				continue

		banana.global_position = next_position
		banana.rotate(Vector3.FORWARD, velocity.length() * delta * 1.8)
		banana.rotate(Vector3.RIGHT, velocity.length() * delta)
		state["velocity"] = velocity
		state["lifetime"] = lifetime
		active.append(state)
	_banana_projectiles = active


func _fire_air_horn(party: bool = false) -> void:
	_air_horn_cd = 1.5 if party else 0.85
	_viewmodel.trigger_fire_anim(SandboxManager.Weapon.AIR_HORN)
	SoundManager.play_ui("ui_click", 0.45 if party else 0.58, 8.0)
	SandboxManager.notify("HOOOOONK!" if party else "Honk!", "info")

	var radius: float = 14.0 if party else 9.0
	var origin: Vector3 = global_position
	for node in get_tree().get_nodes_in_group("physics_props"):
		if not is_instance_valid(node) or not node is RigidBody3D:
			continue
		var rb := node as RigidBody3D
		var offset: Vector3 = rb.global_position - origin
		var dist: float = offset.length()
		if dist <= 0.01 or dist > radius:
			continue
		var falloff: float = 1.0 - dist / radius
		rb.sleeping = false
		rb.apply_central_impulse((offset.normalized() + Vector3.UP * (0.55 if party else 0.25)).normalized() * clampf(rb.mass * 28.0 * falloff, 350.0, 1800.0))
		if party:
			_damage_node(rb, 5.0, rb.global_position)

	for i in (42 if party else 18):
		var pos := origin + Vector3(
			randf_range(-radius * 0.65, radius * 0.65),
			randf_range(0.3, radius * 0.8),
			randf_range(-radius * 0.65, radius * 0.65)
		)
		var colors: Array[Color] = [
			Color(1.0, 0.2, 0.2),
			Color(1.0, 0.85, 0.12),
			Color(0.2, 0.75, 1.0),
			Color(0.72, 0.28, 1.0),
		]
		_spawn_impact_spark(pos, colors[i % colors.size()])


# --- SPAWNING & VFX ---

func spawn_prop_in_front(prop_id: String) -> Node3D:
	if not SandboxManager.props_container:
		return null
	var hit := _raycast(12.0, 1 | 4 | 8)
	var pos: Vector3
	if not hit.is_empty():
		pos = hit.position + hit.normal * 0.85
	else:
		pos = _camera.global_position + (-_camera.global_basis.z.normalized()) * 4.5
	pos.y = maxf(pos.y, 0.45)

	var node := PropFactory.spawn_prop(prop_id, pos, SandboxManager.props_container, true)
	SoundManager.play_ui("ui_spawn", randf_range(0.95, 1.08))
	SandboxManager.notify("Spawned " + _get_prop_label(prop_id), "spawn")
	return node


func _get_prop_label(prop_id: String) -> String:
	for item in SandboxManager.PROP_CATALOG:
		if item["id"] == prop_id:
			return item["name"]
	return prop_id


func _explode_at(origin: Vector3, radius: float, damage: float, rocket_blast: bool = false) -> void:
	_spawn_custom_explosion_vfx(origin, radius)
	_spawn_impact_spark(origin, Color(1.0, 0.38, 0.12))
	SoundManager.play_3d("explosion", origin, randf_range(0.92, 1.08), 0.0, radius * 12.0)
	DestructibleWorldPiece.damage_in_radius(origin, radius, damage)
	if rocket_blast:
		var player_offset := global_position - origin
		var player_distance := player_offset.length()
		if player_distance < radius:
			var falloff := 1.0 - player_distance / radius
			var launch_direction := player_offset.normalized()
			launch_direction.y = maxf(launch_direction.y, 0.65)
			velocity += launch_direction.normalized() * (27.0 * falloff)
			take_damage(roundi(damage * falloff * 0.35))
	for node in get_tree().get_nodes_in_group("physics_props"):
		if not is_instance_valid(node) or not node is Node3D:
			continue
		var body := node as Node3D
		var offset := body.global_position - origin
		var dist := offset.length()
		if dist > radius:
			continue
		var falloff := 1.0 - dist / radius
		if body is RigidBody3D:
			var rb := body as RigidBody3D
			rb.sleeping = false
			rb.apply_central_impulse(offset.normalized() * (780.0 * falloff) + Vector3.UP * 220.0 * falloff)
		if body.has_method("take_damage"):
			body.take_damage(damage * falloff, origin)


func _spawn_custom_explosion_vfx(origin: Vector3, radius: float) -> void:
	var root := get_tree().current_scene
	if not root:
		return
	var vfx := Node3D.new()
	vfx.global_position = origin
	root.add_child(vfx)
	var sphere := MeshInstance3D.new()
	var mesh := SphereMesh.new()
	mesh.radius = 1.0
	mesh.height = 2.0
	sphere.mesh = mesh
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/explosion.gdshader")
	mat.set_shader_parameter("time_seed", randf_range(0.0, 10.0))
	mat.set_shader_parameter("progress", 0.0)
	sphere.material_override = mat
	vfx.add_child(sphere)
	var light := OmniLight3D.new()
	light.light_color = Color(1.0, 0.48, 0.14)
	light.light_energy = 14.0
	light.omni_range = radius * 1.8
	vfx.add_child(light)
	var tw := vfx.create_tween()
	tw.set_parallel(true)
	tw.tween_property(sphere, "scale", Vector3.ONE * clampf(radius * 0.32, 1.8, 3.4), 0.34).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_EXPO)
	tw.tween_property(mat, "shader_parameter/progress", 1.0, 0.48).set_ease(Tween.EASE_IN)
	tw.tween_property(light, "light_energy", 0.0, 0.38)
	tw.chain().tween_callback(vfx.queue_free)


func _spawn_tracer(from_pt: Vector3, to_pt: Vector3, col: Color, width: float = 0.55) -> void:
	var root := get_tree().current_scene
	if not root:
		return
	var diff := to_pt - from_pt
	var dist := diff.length()
	if dist < 0.1:
		return
	var mi := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	var tracer_radius := 0.018 * (0.65 + width)
	cyl.top_radius = tracer_radius
	cyl.bottom_radius = tracer_radius
	cyl.height = dist
	mi.mesh = cyl
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/bullet_tracer.gdshader")
	mat.set_shader_parameter("tracer_color", col)
	mat.set_shader_parameter("tracer_width", width)
	mat.set_shader_parameter("progress", 0.0)
	mi.material_override = mat
	root.add_child(mi)
	mi.global_position = (from_pt + to_pt) * 0.5
	var up := diff / dist
	mi.quaternion = Quaternion(Vector3.UP, up)

	var tw := mi.create_tween()
	tw.set_parallel(true)
	tw.tween_property(mat, "shader_parameter/progress", 1.0, 0.09)
	tw.tween_property(mat, "shader_parameter/tracer_width", width * 0.15, 0.09)
	tw.tween_callback(mi.queue_free)


func _spawn_liquid_hit(hit: Dictionary, intensity: float) -> bool:
	if hit.is_empty():
		return false
	var collider = hit.get("collider")
	if not collider is Node:
		return false
	var node := collider as Node
	if not node.is_in_group("water_surface"):
		return false
	var pos: Vector3 = hit.position
	pos.y = GmConstruct.WATER_LEVEL
	WaterSplashFX.spawn_splash(get_tree().current_scene, pos, intensity)
	SoundManager.play_3d("step_water", pos, randf_range(0.86, 1.12), clampf(-5.0 + intensity * 4.0, -8.0, 2.0))
	return true


func _spawn_impact_spark(pos: Vector3, col: Color) -> void:
	var root := get_tree().current_scene
	if not root:
		return
	var mi := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.08
	sm.height = 0.16
	mi.mesh = sm
	var mat := StandardMaterial3D.new()
	mat.albedo_color = col
	mat.emission_enabled = true
	mat.emission = col
	mat.emission_energy_multiplier = 4.0
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mi.material_override = mat
	root.add_child(mi)
	mi.global_position = pos

	var tw := mi.create_tween()
	tw.set_parallel(true)
	tw.tween_property(mi, "scale", Vector3.ONE * 2.2, 0.12)
	tw.tween_property(mat, "albedo_color:a", 0.0, 0.12)
	tw.chain().tween_callback(mi.queue_free)


func _make_bullet_mark_texture() -> Texture2D:
	var image := Image.create(32, 32, false, Image.FORMAT_RGBA8)
	for y in 32:
		for x in 32:
			var radius := Vector2(x - 15.5, y - 15.5).length() / 15.5
			var alpha := clampf((1.0 - radius) * 7.0, 0.0, 0.9)
			if radius < 0.28:
				alpha *= 0.58
			elif radius > 0.72:
				alpha *= 0.72
			image.set_pixel(x, y, Color(0.018, 0.014, 0.012, alpha))
	return ImageTexture.create_from_image(image)


func _spawn_bullet_decal(pos: Vector3, normal: Vector3, diameter: float, collider: Object = null) -> void:
	var root := get_tree().current_scene
	if not root or not _bullet_mark_texture:
		return
	var decal := Decal.new()
	decal.texture_albedo = _bullet_mark_texture
	decal.size = Vector3(diameter, diameter, 0.24)
	decal.modulate = Color(1.0, 1.0, 1.0, 0.92)
	var parent := root
	if collider is Node3D:
		parent = collider as Node3D
	parent.add_child(decal)
	decal.global_position = pos + normal * 0.012
	var up := Vector3.RIGHT if absf(normal.dot(Vector3.UP)) > 0.98 else Vector3.UP
	decal.look_at(decal.global_position - normal, up)
	var tween := decal.create_tween()
	tween.tween_property(decal, "modulate:a", 0.0, 18.0)
	tween.tween_callback(decal.queue_free)
