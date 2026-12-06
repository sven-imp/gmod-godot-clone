extends Control

const MAIN_SCENE := "res://scenes/main.tscn"
const MENU_SCENE := "res://scenes/menu.tscn"

var _progress_bar: ProgressBar
var _status_label: Label
var _error_box: VBoxContainer


func _ready() -> void:
	_build_ui()
	_load_sandbox()


func _build_ui() -> void:
	var background := ColorRect.new()
	background.color = Color(0.035, 0.047, 0.061)
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(background)

	var content := VBoxContainer.new()
	content.set_anchors_preset(Control.PRESET_CENTER)
	content.position = Vector2(-270, -145)
	content.size = Vector2(540, 290)
	content.add_theme_constant_override("separation", 16)
	add_child(content)

	var brand := Label.new()
	brand.text = "SANDBOX  /  GODOT EDITION"
	brand.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	brand.add_theme_font_size_override("font_size", 12)
	brand.add_theme_color_override("font_color", Color(0.95, 0.48, 0.18))
	content.add_child(brand)

	var title := Label.new()
	title.text = "PREPARING YOUR WORLD"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 27)
	title.add_theme_color_override("font_color", Color(0.94, 0.96, 0.94))
	content.add_child(title)

	var map_label := Label.new()
	map_label.text = "LOADING  /  %s" % SandboxManager.MAP_NAMES.get(
		SandboxManager.current_map, SandboxManager.current_map
	).to_upper()
	map_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	map_label.add_theme_font_size_override("font_size", 11)
	map_label.add_theme_color_override("font_color", Color(0.57, 0.64, 0.69))
	content.add_child(map_label)

	var spacer := Control.new()
	spacer.custom_minimum_size.y = 24
	content.add_child(spacer)

	_progress_bar = ProgressBar.new()
	_progress_bar.custom_minimum_size = Vector2(0, 8)
	_progress_bar.show_percentage = false
	var track := StyleBoxFlat.new()
	track.bg_color = Color(0.10, 0.13, 0.15)
	track.set_corner_radius_all(4)
	_progress_bar.add_theme_stylebox_override("background", track)
	var fill := StyleBoxFlat.new()
	fill.bg_color = Color(0.95, 0.48, 0.18)
	fill.set_corner_radius_all(4)
	_progress_bar.add_theme_stylebox_override("fill", fill)
	content.add_child(_progress_bar)

	_status_label = Label.new()
	_status_label.text = "Warming up the physics..."
	_status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_status_label.add_theme_font_size_override("font_size", 12)
	_status_label.add_theme_color_override("font_color", Color(0.57, 0.64, 0.69))
	content.add_child(_status_label)

	_error_box = VBoxContainer.new()
	_error_box.visible = false
	_error_box.add_theme_constant_override("separation", 10)
	content.add_child(_error_box)


func _load_sandbox() -> void:
	var request_error := ResourceLoader.load_threaded_request(MAIN_SCENE)
	if request_error != OK:
		_show_error("Could not start loading the sandbox (error %d)." % request_error)
		return

	var began_at := Time.get_ticks_msec()
	var load_status := ResourceLoader.THREAD_LOAD_IN_PROGRESS
	while load_status == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
		var progress: Array = []
		load_status = ResourceLoader.load_threaded_get_status(MAIN_SCENE, progress)
		if not progress.is_empty():
			_progress_bar.value = float(progress[0]) * 100.0
		await get_tree().process_frame

	if load_status != ResourceLoader.THREAD_LOAD_LOADED:
		_show_error("The sandbox could not be loaded. Please return to the menu and try again.")
		return

	var packed_scene := ResourceLoader.load_threaded_get(MAIN_SCENE) as PackedScene
	if packed_scene == null:
		_show_error("The sandbox scene was not available after loading.")
		return

	_status_label.text = "Building the selected map..."
	var elapsed := Time.get_ticks_msec() - began_at
	if elapsed < 900:
		await get_tree().create_timer(float(900 - elapsed) / 1000.0).timeout
	_progress_bar.value = 100.0
	get_tree().change_scene_to_packed(packed_scene)


func _show_error(message: String) -> void:
	_status_label.text = message
	_progress_bar.value = 0.0
	var back_button := Button.new()
	back_button.text = "BACK TO MENU"
	back_button.pressed.connect(func() -> void: get_tree().change_scene_to_file(MENU_SCENE))
	_error_box.add_child(back_button)
	_error_box.visible = true
