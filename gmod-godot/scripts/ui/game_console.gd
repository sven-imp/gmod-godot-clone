class_name GameConsole
extends CanvasLayer

## Source-style developer console for cheats and sandbox commands.

var is_open: bool = false
var _player: GModPlayer = null
var _root: Control
var _output: RichTextLabel
var _input: LineEdit
var _history: Array[String] = []
var _history_index: int = 0


func _ready() -> void:
	layer = 100
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build_ui()
	_root.visible = false


func bind_player(player: GModPlayer) -> void:
	_player = player


func set_open(state: bool) -> void:
	is_open = state
	_root.visible = state
	if _player:
		_player.set_ui_open(state)
	if state:
		_input.grab_focus()
		_input.text = ""
	else:
		_input.release_focus()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		var key := event as InputEventKey
		if key.physical_keycode == KEY_QUOTELEFT:
			set_open(not is_open)
			get_viewport().set_input_as_handled()
		elif is_open and key.physical_keycode == KEY_ESCAPE:
			set_open(false)
			get_viewport().set_input_as_handled()
		elif is_open and key.physical_keycode == KEY_UP:
			_history_up()
			get_viewport().set_input_as_handled()
		elif is_open and key.physical_keycode == KEY_DOWN:
			_history_down()
			get_viewport().set_input_as_handled()


func _build_ui() -> void:
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)

	var panel := PanelContainer.new()
	panel.set_anchors_preset(Control.PRESET_TOP_WIDE)
	panel.offset_top = 24
	panel.offset_left = 24
	panel.offset_right = -24
	panel.custom_minimum_size = Vector2(0, 260)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.02, 0.035, 0.05, 0.94)
	style.border_color = Color(0.32, 0.58, 0.82, 0.9)
	style.set_border_width_all(2)
	style.set_corner_radius_all(6)
	style.content_margin_left = 10
	style.content_margin_right = 10
	style.content_margin_top = 8
	style.content_margin_bottom = 8
	panel.add_theme_stylebox_override("panel", style)
	_root.add_child(panel)

	var vbox := VBoxContainer.new()
	panel.add_child(vbox)

	_output = RichTextLabel.new()
	_output.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_output.scroll_following = true
	_output.bbcode_enabled = false
	_output.add_theme_font_size_override("font_size", 14)
	_output.add_theme_color_override("default_color", Color(0.82, 0.90, 0.95))
	vbox.add_child(_output)

	var prompt := HBoxContainer.new()
	vbox.add_child(prompt)
	var prompt_label := Label.new()
	prompt_label.text = "]"
	prompt_label.add_theme_color_override("font_color", Color(0.35, 0.78, 1.0))
	prompt.add_child(prompt_label)

	_input = LineEdit.new()
	_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_input.placeholder_text = "Enter console command (type help)"
	_input.add_theme_font_size_override("font_size", 15)
	_input.text_submitted.connect(_submit_command)
	prompt.add_child(_input)

	_append_output("GMod Godot Console")
	_append_output("Type help for available commands.")


func _submit_command(text: String) -> void:
	var command := text.strip_edges()
	if command.is_empty():
		return
	_history.append(command)
	_history_index = _history.size()
	_append_output("] " + command)

	var result := _execute(command)
	if result == "__CLEAR__":
		_output.clear()
	elif not result.is_empty():
		_append_output(result)
	_input.text = ""
	_input.grab_focus()


func _execute(command_line: String) -> String:
	var parts := command_line.strip_edges().split(" ", false)
	if parts.is_empty():
		return ""
	var command := str(parts[0]).to_lower()
	match command:
		"noclip":
			var should_enable := _player != null and not _player.is_noclip
			if parts.size() > 1:
				should_enable = parts[1].to_int() != 0
			if _player and _player.is_noclip != should_enable:
				_player.toggle_noclip()
			return "Noclip " + ("ON" if should_enable else "OFF")
		"thirdperson", "third_person":
			if _player:
				var should_enable := not _player.is_third_person()
				if parts.size() > 1:
					should_enable = parts[1].to_int() != 0
				_player.set_third_person(should_enable)
				return "Third-person " + ("ON" if should_enable else "OFF")
			return "No player"
		"heal":
			if _player:
				var amount := 100 if parts.size() < 2 else clampi(parts[1].to_int(), 0, 100)
				_player.heal(amount)
				return "Healed by %d" % amount
			return "No player"
		"hp", "health":
			if _player:
				var hp := 100 if parts.size() < 2 else clampi(parts[1].to_int(), 0, 100)
				_player.health = hp
				_player.health_changed.emit(_player.health, _player.armor)
				return "Health set to %d" % hp
			return "No player"
		"armor":
			if _player:
				var armor := 50 if parts.size() < 2 else clampi(parts[1].to_int(), 0, 100)
				_player.armor = armor
				_player.health_changed.emit(_player.health, _player.armor)
				return "Armor set to %d" % armor
			return "No player"
		"map", "changelevel":
			if parts.size() < 2:
				return "Usage: map <gm_construct|gm_flatgrass>"
			var map_id := str(parts[1]).to_lower()
			if not SandboxManager.MAP_NAMES.has(map_id):
				return "Unknown map: " + map_id
			SandboxManager.current_map = map_id
			SandboxManager.reset_session_state()
			set_open(false)
			get_tree().reload_current_scene()
			return ""
		_:
			return SandboxManager.execute_console_command(command_line)


func _append_output(text: String) -> void:
	_output.add_text(text)
	_output.newline()


func _history_up() -> void:
	if _history.is_empty():
		return
	_history_index = maxi(0, _history_index - 1)
	_input.text = _history[_history_index]
	_input.caret_column = _input.text.length()


func _history_down() -> void:
	if _history.is_empty():
		return
	_history_index = mini(_history.size(), _history_index + 1)
	if _history_index >= _history.size():
		_input.text = ""
	else:
		_input.text = _history[_history_index]
		_input.caret_column = _input.text.length()
