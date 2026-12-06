class_name ContextMenu
extends CanvasLayer

var is_open: bool = false
var _player: GModPlayer
var _panel: PanelContainer


func _ready() -> void:
	layer = 11
	_build_ui()
	_panel.visible = false


func bind_player(player: GModPlayer) -> void:
	_player = player


func set_open(open_state: bool) -> void:
	is_open = open_state
	_panel.visible = open_state
	if _player:
		_player.set_ui_open(open_state)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.physical_keycode == KEY_C:
			set_open(not is_open)
			get_viewport().set_input_as_handled()


func _build_ui() -> void:
	_panel = PanelContainer.new()
	_panel.anchor_left = 0.5
	_panel.anchor_top = 0.5
	_panel.anchor_right = 0.5
	_panel.anchor_bottom = 0.5
	_panel.offset_left = -220
	_panel.offset_top = -170
	_panel.offset_right = 220
	_panel.offset_bottom = 170
	add_child(_panel)

	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.08, 0.10, 0.13, 0.96)
	style.border_color = Color(0.28, 0.68, 1.0, 0.9)
	style.set_border_width_all(1)
	style.set_corner_radius_all(8)
	style.content_margin_left = 14
	style.content_margin_right = 14
	style.content_margin_top = 12
	style.content_margin_bottom = 12
	_panel.add_theme_stylebox_override("panel", style)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	_panel.add_child(box)

	var title := Label.new()
	title.text = "CONTEXT MENU"
	title.add_theme_font_size_override("font_size", 18)
	title.add_theme_color_override("font_color", Color(0.32, 0.78, 1.0))
	box.add_child(title)

	_add_action(box, "Spawn Headcrab Zombie", func(): SandboxManager.spawn_requested.emit("npc_headcrab_zombie"))
	_add_action(box, "Spawn Rebel Ragdoll", func(): SandboxManager.spawn_requested.emit("ragdoll_melon"))
	_add_action(box, "Spawn Melon", func(): SandboxManager.spawn_requested.emit("melon"))
	_add_action(box, "Unfreeze All Props", func(): SandboxManager.unfreeze_all())
	_add_action(box, "Remove All Constraints", func(): SandboxManager.remove_all_constraints())
	_add_action(box, "Cleanup Everything", func(): SandboxManager.cleanup_all())

	var god := CheckBox.new()
	god.text = "Godmode"
	god.button_pressed = SandboxManager.godmode
	god.toggled.connect(func(on: bool): SandboxManager.godmode = on)
	box.add_child(god)

	var close := Button.new()
	close.text = "Close (C)"
	close.pressed.connect(func(): set_open(false))
	box.add_child(close)


func _add_action(parent: Control, text: String, action: Callable) -> void:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(390, 38)
	button.pressed.connect(action)
	parent.add_child(button)
