class_name MapEasterEggs
extends RefCounted

## Shared in-world joke signs used by the procedural maps.

static func add_sign(
	parent: Node3D,
	text: String,
	pos: Vector3,
	board_size: Vector2 = Vector2(4.8, 1.8),
	rot_deg: Vector3 = Vector3.ZERO
) -> StaticBody3D:
	var sign := StaticBody3D.new()
	sign.name = "EasterEggSign"
	sign.position = pos
	sign.rotation_degrees = rot_deg
	sign.collision_layer = 1
	sign.collision_mask = 0
	sign.add_to_group("world_geometry")
	sign.add_to_group("surface_metal")

	var board_mat := StandardMaterial3D.new()
	board_mat.albedo_color = Color(0.12, 0.16, 0.19)
	board_mat.roughness = 0.72

	var board := MeshInstance3D.new()
	board.name = "SignBoard"
	var board_mesh := BoxMesh.new()
	board_mesh.size = Vector3(board_size.x, board_size.y, 0.12)
	board.mesh = board_mesh
	board.material_override = board_mat
	sign.add_child(board)

	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(board_size.x, board_size.y, 0.12)
	collision.shape = shape
	sign.add_child(collision)

	var label := Label3D.new()
	label.name = "Joke"
	label.text = text
	label.position = Vector3(0.0, 0.0, 0.071)
	label.font_size = 44
	label.pixel_size = 0.012
	label.modulate = Color(1.0, 0.78, 0.22)
	label.outline_modulate = Color(0.02, 0.03, 0.04)
	label.outline_size = 10
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.width = board_size.x * 72.0
	label.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	label.no_depth_test = false
	sign.add_child(label)

	parent.add_child(sign)
	return sign
