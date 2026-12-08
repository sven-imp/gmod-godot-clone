class_name GModHUD
extends CanvasLayer

## Classic Garry's Mod HUD: HL2-style Health/Suit, Weapon Strip, Tool info, Crosshair, & Toast Notifications.

var _hp_label: Label
var _armor_label: Label
var _noclip_badge: Label
var _weapon_label: Label
var _sub_label: Label
var _ammo_label: Label
var _prop_count_label: Label
var _target_label: Label
var _crosshair_dot: ColorRect
var _weapon_strip: GridContainer
var _strip_timer: float = 2.5
var _notif_box: VBoxContainer
var _hints_panel: PanelContainer
var _weapon_cards: Array[PanelContainer] = []
var _underwater_fx: ColorRect
var _mobile_player: GModPlayer
var _move_zone: Control
var _move_base: Control
var _move_knob: Control
var _move_touch_index: int = -1


func _ready() -> void:
	layer = 5
	_build_hud()
	_build_mobile_controls()
	SandboxManager.notification_pushed.connect(_on_notification)
	SandboxManager.prop_count_changed.connect(_on_prop_count)
	SandboxManager.weapon_changed.connect(_on_weapon_changed)
	SandboxManager.tool_changed.connect(_on_tool_changed)
	_refresh_weapon_info()


func bind_player(player: GModPlayer) -> void:
	_mobile_player = player
	player.health_changed.connect(func(hp: int, ar: int):
		_hp_label.text = str(hp)
		_armor_label.text = str(ar)
	)
	player.noclip_changed.connect(func(enabled: bool):
		_noclip_badge.visible = enabled
	)
	player.target_info_changed.connect(func(txt: String):
		_target_label.text = txt
		_target_label.visible = not txt.is_empty()
		_crosshair_dot.color = Color(0.3, 0.85, 1.0) if not txt.is_empty() else Color(1, 1, 1, 0.85)
	)
	player.weapon_ammo_changed.connect(func(ammo: int, reserve: int, reloading: bool):
		_ammo_label.visible = ammo >= 0
		if ammo >= 0:
			_ammo_label.text = "RELOADING" if reloading else "%d / %d" % [ammo, reserve]
	)
	player.underwater_changed.connect(func(is_under: bool):
		if _underwater_fx:
			_underwater_fx.visible = is_under
	)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if Input.is_action_just_pressed("toggle_hints"):
			_hints_panel.visible = not _hints_panel.visible


func _process(delta: float) -> void:
	if _strip_timer > 0.0:
		_strip_timer -= delta
		_weapon_strip.modulate.a = clampf(_strip_timer * 1.5, 0.0, 1.0)
		if _strip_timer <= 0.0:
			_weapon_strip.visible = false


func _make_box_style(bg: Color = Color(0.08, 0.09, 0.11, 0.72), radius: int = 6) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.corner_radius_top_left = radius
	sb.corner_radius_top_right = radius
	sb.corner_radius_bottom_left = radius
	sb.corner_radius_bottom_right = radius
	sb.content_margin_left = 14
	sb.content_margin_right = 14
	sb.content_margin_top = 8
	sb.content_margin_bottom = 8
	return sb


func _build_hud() -> void:
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	_underwater_fx = ColorRect.new()
	_underwater_fx.set_anchors_preset(Control.PRESET_FULL_RECT)
	_underwater_fx.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var uw_mat := ShaderMaterial.new()
	uw_mat.shader = load("res://shaders/underwater_overlay.gdshader")
	_underwater_fx.material = uw_mat
	_underwater_fx.visible = false
	root.add_child(_underwater_fx)

	# Crosshair center
	var ch := Control.new()
	ch.set_anchors_preset(Control.PRESET_CENTER)
	ch.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(ch)

	_crosshair_dot = ColorRect.new()
	_crosshair_dot.size = Vector2(4, 4)
	_crosshair_dot.position = Vector2(-2, -2)
	_crosshair_dot.color = Color(1, 1, 1, 0.85)
	_crosshair_dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ch.add_child(_crosshair_dot)

	for offset in [Vector2(-11, -1), Vector2(5, -1)]:
		var tick := ColorRect.new()
		tick.size = Vector2(6, 2)
		tick.position = offset
		tick.color = Color(1, 1, 1, 0.6)
		tick.mouse_filter = Control.MOUSE_FILTER_IGNORE
		ch.add_child(tick)
	for offset in [Vector2(-1, -11), Vector2(-1, 5)]:
		var tick := ColorRect.new()
		tick.size = Vector2(2, 6)
		tick.position = offset
		tick.color = Color(1, 1, 1, 0.6)
		tick.mouse_filter = Control.MOUSE_FILTER_IGNORE
		ch.add_child(tick)

	_target_label = Label.new()
	_target_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_target_label.position = Vector2(-220, 22)
	_target_label.custom_minimum_size = Vector2(440, 24)
	_target_label.add_theme_font_size_override("font_size", 14)
	_target_label.add_theme_color_override("font_color", Color(0.85, 0.94, 1.0))
	_target_label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.85))
	_target_label.add_theme_constant_override("shadow_offset_x", 1)
	_target_label.add_theme_constant_override("shadow_offset_y", 1)
	_target_label.visible = false
	ch.add_child(_target_label)

	# Bottom-Left: HL2/GMod Health & Suit
	var bl := PanelContainer.new()
	bl.add_theme_stylebox_override("panel", _make_box_style())
	bl.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	bl.position = Vector2(24, -92)
	bl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(bl)

	var bl_row := HBoxContainer.new()
	bl_row.add_theme_constant_override("separation", 24)
	bl.add_child(bl_row)

	var hp_box := HBoxContainer.new()
	hp_box.add_theme_constant_override("separation", 8)
	bl_row.add_child(hp_box)
	var hp_title := Label.new()
	hp_title.text = "HEALTH"
	hp_title.add_theme_font_size_override("font_size", 12)
	hp_title.add_theme_color_override("font_color", Color(1.0, 0.78, 0.22))
	hp_box.add_child(hp_title)
	_hp_label = Label.new()
	_hp_label.text = "100"
	_hp_label.add_theme_font_size_override("font_size", 30)
	_hp_label.add_theme_color_override("font_color", Color(1.0, 0.84, 0.30))
	hp_box.add_child(_hp_label)

	var ar_box := HBoxContainer.new()
	ar_box.add_theme_constant_override("separation", 8)
	bl_row.add_child(ar_box)
	var ar_title := Label.new()
	ar_title.text = "SUIT"
	ar_title.add_theme_font_size_override("font_size", 12)
	ar_title.add_theme_color_override("font_color", Color(0.5, 0.82, 1.0))
	ar_box.add_child(ar_title)
	_armor_label = Label.new()
	_armor_label.text = "50"
	_armor_label.add_theme_font_size_override("font_size", 30)
	_armor_label.add_theme_color_override("font_color", Color(0.65, 0.90, 1.0))
	ar_box.add_child(_armor_label)

	_noclip_badge = Label.new()
	_noclip_badge.text = "NOCLIP"
	_noclip_badge.add_theme_font_size_override("font_size", 14)
	_noclip_badge.add_theme_color_override("font_color", Color(0.35, 0.95, 0.55))
	_noclip_badge.visible = false
	bl_row.add_child(_noclip_badge)

	# Bottom-Right: Weapon / Toolgun status
	var br := PanelContainer.new()
	br.add_theme_stylebox_override("panel", _make_box_style())
	br.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	br.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	br.grow_vertical = Control.GROW_DIRECTION_BEGIN
	br.offset_right = -24
	br.offset_bottom = -24
	br.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(br)

	var br_col := VBoxContainer.new()
	br_col.add_theme_constant_override("separation", 3)
	br.add_child(br_col)

	_weapon_label = Label.new()
	_weapon_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_weapon_label.add_theme_font_size_override("font_size", 20)
	_weapon_label.add_theme_color_override("font_color", Color(0.95, 0.97, 1.0))
	br_col.add_child(_weapon_label)

	_sub_label = Label.new()
	_sub_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_sub_label.add_theme_font_size_override("font_size", 13)
	_sub_label.add_theme_color_override("font_color", Color(0.68, 0.84, 1.0))
	br_col.add_child(_sub_label)

	_ammo_label = Label.new()
	_ammo_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_ammo_label.add_theme_font_size_override("font_size", 18)
	_ammo_label.add_theme_color_override("font_color", Color(1.0, 0.82, 0.35))
	_ammo_label.visible = false
	br_col.add_child(_ammo_label)

	_prop_count_label = Label.new()
	_prop_count_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_prop_count_label.text = "Props: 0"
	_prop_count_label.add_theme_font_size_override("font_size", 12)
	_prop_count_label.add_theme_color_override("font_color", Color(0.7, 0.74, 0.78))
	br_col.add_child(_prop_count_label)

	# Top-Left: Weapon Switcher Strip
	_weapon_strip = GridContainer.new()
	_weapon_strip.position = Vector2(24, 20)
	_weapon_strip.columns = 6
	_weapon_strip.add_theme_constant_override("h_separation", 8)
	_weapon_strip.add_theme_constant_override("v_separation", 6)
	_weapon_strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_weapon_strip)

	for i in SandboxManager.Weapon.size():
		var card := PanelContainer.new()
		card.add_theme_stylebox_override("panel", _make_box_style(Color(0.08, 0.1, 0.14, 0.78), 5))
		var lbl := Label.new()
		var key_label := str(i + 1)
		if i == SandboxManager.Weapon.ROCKET_LAUNCHER:
			key_label = "9"
		elif i == SandboxManager.Weapon.GRENADE:
			key_label = "0"
		elif i == SandboxManager.Weapon.PISTOL:
			key_label = "F1"
		elif i == SandboxManager.Weapon.REVOLVER:
			key_label = "F2"
		elif i == SandboxManager.Weapon.AWP:
			key_label = "F3"
		elif i == SandboxManager.Weapon.BANANA_LAUNCHER:
			key_label = "F4"
		elif i == SandboxManager.Weapon.AIR_HORN:
			key_label = "F5"
		elif i == SandboxManager.Weapon.SMOKE_GRENADE:
			key_label = "F6"
		elif i == SandboxManager.Weapon.AK201:
			key_label = "F7"
		elif i == SandboxManager.Weapon.GLOCK_19X:
			key_label = "F8"
		lbl.text = "%s. %s" % [key_label, SandboxManager.WEAPON_NAMES[i]]
		lbl.add_theme_font_size_override("font_size", 13)
		card.add_child(lbl)
		_weapon_strip.add_child(card)
		_weapon_cards.append(card)

	# Top-Right: Notification Toasts
	_notif_box = VBoxContainer.new()
	_notif_box.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_notif_box.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_notif_box.offset_right = -24
	_notif_box.offset_top = 20
	_notif_box.add_theme_constant_override("separation", 6)
	_notif_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_notif_box)

	# Bottom-Center: Controls quick hint strip
	_hints_panel = PanelContainer.new()
	_hints_panel.add_theme_stylebox_override("panel", _make_box_style(Color(0.06, 0.07, 0.09, 0.58), 5))
	_hints_panel.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_hints_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_hints_panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_hints_panel.offset_bottom = -18
	_hints_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_hints_panel)

	var hint_lbl := Label.new()
	hint_lbl.text = "[Q] Spawnmenu  |  [1-9, 0, F1-F8] Weapons  |  [V] Noclip  |  [F] Flashlight  |  [P] Third-person  |  [Z] Undo  |  [T] Thrusters  |  [H] Hide"
	hint_lbl.add_theme_font_size_override("font_size", 12)
	hint_lbl.add_theme_color_override("font_color", Color(0.86, 0.90, 0.96))
	_hints_panel.add_child(hint_lbl)


func _is_mobile() -> bool:
	return OS.has_feature("mobile") or OS.has_feature("android") or OS.has_feature("ios")


func _build_mobile_controls() -> void:
	if not _is_mobile():
		return

	var controls := Control.new()
	controls.name = "MobileControls"
	controls.set_anchors_preset(Control.PRESET_FULL_RECT)
	controls.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(controls)

	_move_zone = Control.new()
	_move_zone.position = Vector2(36, -222)
	_move_zone.anchor_left = 0.0
	_move_zone.anchor_top = 1.0
	_move_zone.size = Vector2(180, 180)
	_move_zone.mouse_filter = Control.MOUSE_FILTER_STOP
	_move_zone.gui_input.connect(_on_move_gui_input)
	controls.add_child(_move_zone)

	_move_base = ColorRect.new()
	_move_base.size = Vector2(180, 180)
	_move_base.position = Vector2.ZERO
	_move_base.color = Color(0.08, 0.10, 0.13, 0.48)
	_move_base.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_move_zone.add_child(_move_base)

	_move_knob = ColorRect.new()
	_move_knob.size = Vector2(64, 64)
	_move_knob.position = Vector2(58, 58)
	_move_knob.color = Color(0.55, 0.76, 1.0, 0.82)
	_move_knob.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_move_zone.add_child(_move_knob)

	var actions := [
		["FIRE", "primary_fire", Vector2(-172, -180), Vector2(112, 112)],
		["JUMP", "jump", Vector2(-172, -310), Vector2(112, 112)],
		["USE", "use", Vector2(-48, -310), Vector2(112, 112)],
		["MENU", "spawn_menu", Vector2(-48, -180), Vector2(112, 112)],
		["RELOAD", "reload", Vector2(-296, -180), Vector2(112, 112)],
		["CROUCH", "crouch", Vector2(-296, -310), Vector2(112, 112)]
	]
	for item in actions:
		var button := Button.new()
		button.text = str(item[0])
		button.anchor_left = 1.0
		button.anchor_top = 1.0
		button.position = item[2]
		button.size = item[3]
		button.add_theme_font_size_override("font_size", 16)
		controls.add_child(button)
		var action := StringName(item[1])
		button.button_down.connect(func():
			Input.action_press(action)
			if action == "spawn_menu":
				var spawn_menu := get_tree().root.find_child("SpawnMenu", true, false)
				if spawn_menu and spawn_menu.has_method("set_open"):
					spawn_menu.set_open(not spawn_menu.is_open)
		)
		button.button_up.connect(func():
			Input.action_release(action)
		)


func _on_move_gui_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		var touch := event as InputEventScreenTouch
		if touch.pressed:
			_move_touch_index = touch.index
		elif touch.index == _move_touch_index:
			_move_touch_index = -1
			_update_mobile_move(Vector2.ZERO)
	elif event is InputEventScreenDrag:
		var drag := event as InputEventScreenDrag
		if drag.index == _move_touch_index:
			var center := _move_zone.size * 0.5
			var value := (drag.position - center).limit_length(78.0)
			_move_knob.position = center - _move_knob.size * 0.5 + value
			_update_mobile_move(value / 78.0)


func _update_mobile_move(value: Vector2) -> void:
	if _move_touch_index < 0:
		value = Vector2.ZERO
		_move_knob.position = Vector2(
			(_move_zone.size.x - _move_knob.size.x) * 0.5,
			(_move_zone.size.y - _move_knob.size.y) * 0.5
		)
	if _mobile_player:
		_mobile_player.set_mobile_move(value)


func _on_weapon_changed(_idx: int) -> void:
	_refresh_weapon_info()
	_weapon_strip.visible = true
	_weapon_strip.modulate.a = 1.0
	_strip_timer = 2.6


func _on_tool_changed(_mode: int) -> void:
	_refresh_weapon_info()


func _refresh_weapon_info() -> void:
	var w := SandboxManager.current_weapon
	_weapon_label.text = SandboxManager.WEAPON_NAMES.get(w, "Weapon")
	match w:
		SandboxManager.Weapon.PHYSGUN:
			_sub_label.text = "LMB: Grab | RMB: Freeze | E+Mouse: Rotate | Wheel: Dist"
		SandboxManager.Weapon.GRAVGUN:
			_sub_label.text = "RMB: Pull & Hold | LMB: Punt!"
		SandboxManager.Weapon.TOOLGUN:
			var info: Dictionary = SandboxManager.TOOL_INFO.get(SandboxManager.current_tool, {})
			_weapon_label.text = "Tool Gun: " + str(info.get("name", ""))
			_sub_label.text = str(info.get("desc", ""))
		SandboxManager.Weapon.CROWBAR:
			_sub_label.text = "LMB: Swing | RMB: Heavy Knockback"
		SandboxManager.Weapon.SMG:
			_sub_label.text = "LMB: Full-Auto | RMB: 3-Round Burst | R: Reload"
		SandboxManager.Weapon.SHOTGUN:
			_sub_label.text = "LMB: 8-Pellet Spread | RMB: Slug | R: Reload"
		SandboxManager.Weapon.AR2:
			_sub_label.text = "Hold LMB: Pulse Fire | RMB: Combine Ball | R: Reload"
		SandboxManager.Weapon.CROSSBOW:
			_sub_label.text = "LMB: Bolt | RMB: Explosive Bolt | R: Reload"
		SandboxManager.Weapon.ROCKET_LAUNCHER:
			_sub_label.text = "LMB: Fire Rocket | Blast-jump on detonation | R: Reload"
		SandboxManager.Weapon.GRENADE:
			_sub_label.text = "LMB: Throw Grenade | 3.5s fuse | R: Reload"
		SandboxManager.Weapon.SMOKE_GRENADE:
			_sub_label.text = "LMB: Throw Smoke Grenade | 2.2s fuse | R: Reload"
		SandboxManager.Weapon.PISTOL:
			_sub_label.text = "LMB: Semi-Auto | R: Reload"
		SandboxManager.Weapon.REVOLVER:
			_sub_label.text = "LMB: Heavy Shot | R: Reload"
		SandboxManager.Weapon.AWP:
			_sub_label.text = "LMB: Long-Range Shot | R: Reload"
		SandboxManager.Weapon.BANANA_LAUNCHER:
			_sub_label.text = "LMB: Launch Banana | RMB: Banana Burst"
		SandboxManager.Weapon.AIR_HORN:
			_sub_label.text = "LMB: Honk Blast | RMB: Party Honk"
		SandboxManager.Weapon.AK201:
			_sub_label.text = "Hold LMB: Full-Auto Rifle | R: Reload"
		SandboxManager.Weapon.GLOCK_19X:
			_sub_label.text = "LMB: Semi-Auto Pistol | R: Reload"

	for i in _weapon_cards.size():
		var sb := _make_box_style(
			Color(0.14, 0.42, 0.72, 0.92) if i == w else Color(0.08, 0.10, 0.14, 0.72),
			5
		)
		_weapon_cards[i].add_theme_stylebox_override("panel", sb)


func _on_prop_count(count: int) -> void:
	_prop_count_label.text = "Props: %d" % count


func _on_notification(text: String, kind: String) -> void:
	var toast := PanelContainer.new()
	var accent := Color(0.24, 0.70, 1.0)
	if kind == "undo":
		accent = Color(0.95, 0.72, 0.22)
	elif kind == "warn":
		accent = Color(0.95, 0.34, 0.28)
	elif kind == "spawn":
		accent = Color(0.32, 0.88, 0.48)

	var sb := _make_box_style(Color(0.09, 0.10, 0.13, 0.86), 5)
	sb.border_width_left = 4
	sb.border_color = accent
	toast.add_theme_stylebox_override("panel", sb)

	var lbl := Label.new()
	lbl.text = text
	lbl.add_theme_font_size_override("font_size", 14)
	lbl.add_theme_color_override("font_color", Color(0.95, 0.97, 1.0))
	toast.add_child(lbl)

	_notif_box.add_child(toast)
	while _notif_box.get_child_count() > 6:
		var oldest := _notif_box.get_child(0)
		_notif_box.remove_child(oldest)
		oldest.queue_free()

	var tw := toast.create_tween()
	tw.tween_interval(2.6)
	tw.tween_property(toast, "modulate:a", 0.0, 0.45)
	tw.tween_callback(toast.queue_free)
