extends Control

const LOADING_SCENE := "res://scenes/loading.tscn"
const BG := Color(0.035, 0.047, 0.061)
const PANEL := Color(0.07, 0.09, 0.11)
const MUTED := Color(0.57, 0.64, 0.69)
const ACCENT := Color(0.95, 0.48, 0.18)

var _map_select: OptionButton


func _ready() -> void:
	_build_ui()


func _build_ui() -> void:
	var background := ColorRect.new()
	background.color = BG
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(background)

	var art_panel := ColorRect.new()
	art_panel.color = Color(0.055, 0.073, 0.085)
	art_panel.anchor_left = 0.53
	art_panel.anchor_right = 1.0
	art_panel.anchor_bottom = 1.0
	add_child(art_panel)

	var art_accent := ColorRect.new()
	art_accent.color = ACCENT
	art_accent.anchor_left = 0.53
	art_accent.anchor_right = 0.53
	art_accent.offset_left = -2.0
	art_accent.offset_right = 2.0
	art_accent.anchor_bottom = 1.0
	add_child(art_accent)

	var safe_area := MarginContainer.new()
	safe_area.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	safe_area.add_theme_constant_override("margin_left", 88)
	safe_area.add_theme_constant_override("margin_top", 42)
	safe_area.add_theme_constant_override("margin_right", 88)
	safe_area.add_theme_constant_override("margin_bottom", 36)
	add_child(safe_area)

	var page := VBoxContainer.new()
	page.add_theme_constant_override("separation", 28)
	safe_area.add_child(page)

	_add_header(page)

	var content := HBoxContainer.new()
	content.size_flags_vertical = Control.SIZE_EXPAND_FILL
	content.add_theme_constant_override("separation", 72)
	page.add_child(content)
	_add_menu_column(content)
	_add_map_art(content)

	var footer := HBoxContainer.new()
	footer.add_theme_constant_override("separation", 10)
	page.add_child(footer)

	var footer_text := Label.new()
	footer_text.text = "A SANDBOX. YOUR RULES."
	footer_text.add_theme_font_size_override("font_size", 12)
	footer_text.add_theme_color_override("font_color", MUTED)
	footer_text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	footer.add_child(footer_text)

	var version := Label.new()
	version.text = "GODOT SANDBOX  •  v0.1"
	version.add_theme_font_size_override("font_size", 11)
	version.add_theme_color_override("font_color", MUTED)
	footer.add_child(version)


func _add_header(parent: VBoxContainer) -> void:
	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 14)
	parent.add_child(header)

	var mark := ColorRect.new()
	mark.color = ACCENT
	mark.custom_minimum_size = Vector2(6, 34)
	header.add_child(mark)

	var brand := VBoxContainer.new()
	brand.add_theme_constant_override("separation", 0)
	header.add_child(brand)

	var name := Label.new()
	name.text = "SANDBOX"
	name.add_theme_font_size_override("font_size", 15)
	name.add_theme_color_override("font_color", Color(0.95, 0.96, 0.94))
	brand.add_child(name)

	var subtitle := Label.new()
	subtitle.text = "GARRY'S MOD  /  GODOT EDITION"
	subtitle.add_theme_font_size_override("font_size", 10)
	subtitle.add_theme_color_override("font_color", MUTED)
	brand.add_child(subtitle)


func _add_menu_column(parent: HBoxContainer) -> void:
	var column := VBoxContainer.new()
	column.custom_minimum_size.x = 390
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	column.add_theme_constant_override("separation", 16)
	parent.add_child(column)

	var eyebrow := Label.new()
	eyebrow.text = "THE WORLD IS YOURS"
	eyebrow.add_theme_font_size_override("font_size", 12)
	eyebrow.add_theme_color_override("font_color", ACCENT)
	column.add_child(eyebrow)

	var title := Label.new()
	title.text = "MAKE\nSOMETHING."
	title.add_theme_font_size_override("font_size", 48)
	title.add_theme_color_override("font_color", Color(0.96, 0.97, 0.95))
	column.add_child(title)

	var description := Label.new()
	description.text = "Build, experiment, and let physics do its thing."
	description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	description.add_theme_font_size_override("font_size", 15)
	description.add_theme_color_override("font_color", MUTED)
	column.add_child(description)

	var spacer := Control.new()
	spacer.custom_minimum_size.y = 12
	column.add_child(spacer)

	var map_label := Label.new()
	map_label.text = "SELECT YOUR MAP"
	map_label.add_theme_font_size_override("font_size", 11)
	map_label.add_theme_color_override("font_color", MUTED)
	column.add_child(map_label)

	_map_select = OptionButton.new()
	_map_select.custom_minimum_size = Vector2(0, 48)
	_style_option_button(_map_select)
	for map_id in SandboxManager.MAP_NAMES:
		_map_select.add_item(SandboxManager.MAP_NAMES[map_id])
		_map_select.set_item_metadata(_map_select.item_count - 1, map_id)
		if map_id == SandboxManager.current_map:
			_map_select.select(_map_select.item_count - 1)
	column.add_child(_map_select)

	var play_button := Button.new()
	play_button.text = "ENTER SANDBOX     →"
	play_button.custom_minimum_size = Vector2(0, 56)
	play_button.pressed.connect(_start_game)
	_style_button(play_button, true)
	column.add_child(play_button)

	var quit_button := Button.new()
	quit_button.text = "QUIT GAME"
	quit_button.custom_minimum_size = Vector2(0, 42)
	quit_button.pressed.connect(func() -> void: get_tree().quit())
	_style_button(quit_button, false)
	column.add_child(quit_button)

	var controls := Label.new()
	controls.text = "WASD MOVE   •   Q SPAWNMENU   •   ESC PAUSE"
	controls.add_theme_font_size_override("font_size", 10)
	controls.add_theme_color_override("font_color", MUTED)
	controls.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(controls)


func _add_map_art(parent: HBoxContainer) -> void:
	var preview := VBoxContainer.new()
	preview.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	preview.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	preview.add_theme_constant_override("separation", 12)
	parent.add_child(preview)

	var overline := Label.new()
	overline.text = "OPEN WORLD  /  PHYSICS PLAYGROUND"
	overline.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	overline.add_theme_font_size_override("font_size", 11)
	overline.add_theme_color_override("font_color", MUTED)
	preview.add_child(overline)

	var map_title := Label.new()
	map_title.text = "BUILD\nWITHOUT\nLIMITS"
	map_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	map_title.add_theme_font_size_override("font_size", 55)
	map_title.add_theme_color_override("font_color", Color(0.88, 0.91, 0.90, 0.92))
	preview.add_child(map_title)

	var rule := ColorRect.new()
	rule.color = Color(ACCENT, 0.85)
	rule.custom_minimum_size = Vector2(92, 3)
	rule.size_flags_horizontal = Control.SIZE_SHRINK_END
	preview.add_child(rule)

	var map_hint := Label.new()
	map_hint.text = "Choose a map, grab the Physgun,\nand make a little chaos."
	map_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	map_hint.add_theme_font_size_override("font_size", 14)
	map_hint.add_theme_color_override("font_color", MUTED)
	preview.add_child(map_hint)


func _style_button(button: Button, primary: bool) -> void:
	var normal := StyleBoxFlat.new()
	normal.bg_color = ACCENT if primary else Color(0.08, 0.10, 0.12)
	normal.border_color = ACCENT if primary else Color(0.22, 0.27, 0.29)
	normal.set_border_width_all(1)
	normal.set_content_margin_all(12)
	var hover := normal.duplicate() as StyleBoxFlat
	hover.bg_color = Color(1.0, 0.57, 0.25) if primary else Color(0.12, 0.15, 0.17)
	button.add_theme_stylebox_override("normal", normal)
	button.add_theme_stylebox_override("hover", hover)
	button.add_theme_stylebox_override("pressed", hover)
	button.add_theme_color_override("font_color", Color(0.98, 0.98, 0.96))
	button.add_theme_color_override("font_hover_color", Color(1.0, 1.0, 1.0))
	button.add_theme_font_size_override("font_size", 13)


func _style_option_button(button: OptionButton) -> void:
	var style := StyleBoxFlat.new()
	style.bg_color = PANEL
	style.border_color = Color(0.22, 0.27, 0.29)
	style.set_border_width_all(1)
	style.set_content_margin_all(12)
	button.add_theme_stylebox_override("normal", style)
	button.add_theme_stylebox_override("hover", style)
	button.add_theme_color_override("font_color", Color(0.92, 0.94, 0.93))


func _start_game() -> void:
	if _map_select.selected < 0:
		return
	SandboxManager.current_map = str(_map_select.get_item_metadata(_map_select.selected))
	get_tree().change_scene_to_file(LOADING_SCENE)
