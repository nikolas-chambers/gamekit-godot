extends Node3D

var menu: Control
var current: Node3D
var touch_layer: CanvasLayer

func _ready() -> void:
	add_to_group("menu")
	GameKit.setup_input()
	GameKit.quality(self)
	_build_menu()

func _build_menu() -> void:
	menu = Control.new()
	menu.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(menu)
	var image := Image.create(8, 256, false, Image.FORMAT_RGBA8)
	for y in range(256):
		var t := float(y) / 255.0
		var color := Color(0.03, 0.015, 0.02).lerp(Color(0.16, 0.05, 0.035), t)
		for x in range(8):
			image.set_pixel(x, y, color)
	var texture := ImageTexture.create_from_image(image)
	var background := TextureRect.new()
	background.texture = texture
	background.set_anchors_preset(Control.PRESET_FULL_RECT)
	background.stretch_mode = TextureRect.STRETCH_SCALE
	menu.add_child(background)
	var picture := TextureRect.new()
	picture.texture = load("res://Art/menu_knight.png")
	picture.anchor_left = 0.48
	picture.anchor_right = 1.0
	picture.anchor_top = 0.0
	picture.anchor_bottom = 1.0
	picture.offset_left = 0.0
	picture.offset_top = 0.0
	picture.offset_right = 0.0
	picture.offset_bottom = 0.0
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	menu.add_child(picture)
	var picture_shade := ColorRect.new()
	picture_shade.color = Color(0.02, 0.01, 0.03, 0.22)
	picture_shade.anchor_left = 0.48
	picture_shade.anchor_right = 1.0
	picture_shade.anchor_top = 0.0
	picture_shade.anchor_bottom = 1.0
	picture_shade.offset_left = 0.0
	picture_shade.offset_top = 0.0
	picture_shade.offset_right = 0.0
	picture_shade.offset_bottom = 0.0
	picture_shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	menu.add_child(picture_shade)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.anchor_right = 0.52
	center.offset_right = 0.0
	menu.add_child(center)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 18)
	center.add_child(box)
	var title := Label.new()
	title.text = "THE CURSED RUINS"
	title.add_theme_font_size_override("font_size", 76)
	title.add_theme_color_override("font_color", Color(0.95, 0.62, 0.22))
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(title)
	var subtitle := Label.new()
	subtitle.text = "A DUNGEON CRAWLER"
	subtitle.add_theme_font_size_override("font_size", 26)
	subtitle.add_theme_color_override("font_color", Color(0.65, 0.57, 0.52))
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(subtitle)
	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(0, 36)
	box.add_child(spacer)
	var entries := [
		["ARPG", _start_arpg],
		["FPS", _start_fps],
		["OPTIONS", _show_options],
		["EXIT", _exit_game]
	]
	for entry in entries:
		var btn := Button.new()
		btn.text = entry[0]
		btn.custom_minimum_size = Vector2(480, 84)
		btn.add_theme_font_size_override("font_size", 32)
		_style_button(btn)
		if entry[0] == "ARPG":
			btn.pressed.connect(_start_arpg)
		elif entry[0] == "FPS":
			btn.pressed.connect(_start_fps)
		elif entry[0] == "OPTIONS":
			btn.pressed.connect(_show_options)
		else:
			btn.pressed.connect(_exit_game)
		box.add_child(btn)

func _style_button(btn: Button) -> void:
	var normal := StyleBoxFlat.new()
	normal.bg_color = Color(0.14, 0.045, 0.035, 0.96)
	normal.border_color = Color(0.72, 0.34, 0.13)
	normal.set_border_width_all(3)
	normal.corner_radius_top_left = 8
	normal.corner_radius_top_right = 8
	normal.corner_radius_bottom_left = 8
	normal.corner_radius_bottom_right = 8
	btn.add_theme_stylebox_override("normal", normal)
	var hover := normal.duplicate()
	hover.bg_color = Color(0.36, 0.10, 0.05, 1.0)
	hover.border_color = Color(1.0, 0.55, 0.2)
	btn.add_theme_stylebox_override("hover", hover)
	var pressed := normal.duplicate()
	pressed.bg_color = Color(0.55, 0.16, 0.06, 1.0)
	btn.add_theme_stylebox_override("pressed", pressed)

func _start_arpg() -> void:
	start_zone("res://Scripts/ZoneLevel.gd", "arpg")

func _start_fps() -> void:
	start_zone("res://Scripts/ZoneLevel.gd", "fps")

func start_zone(script_path: String, mode: String = "arpg") -> void:
	if menu != null:
		menu.queue_free()
		menu = null
	if current != null:
		current.queue_free()
	current = Node3D.new()
	current.set_script(load(script_path))
	current.set("mode", mode)
	add_child(current)
	if OS.has_feature("mobile") and touch_layer == null:
		touch_layer = TouchControls.new()
		add_child(touch_layer)

func _show_options() -> void:
	var panel := Control.new()
	panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	var dim := ColorRect.new()
	dim.color = Color(0.0, 0.0, 0.0, 0.88)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	panel.add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	panel.add_child(center)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 20)
	center.add_child(box)
	var title := Label.new()
	title.text = "OPTIONS"
	title.add_theme_font_size_override("font_size", 52)
	title.add_theme_color_override("font_color", Color(0.95, 0.62, 0.22))
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(title)
	var music := HSlider.new()
	music.min_value = 0.0
	music.max_value = 1.0
	music.step = 0.05
	music.value = GameKit.music_volume
	music.custom_minimum_size = Vector2(420, 50)
	music.value_changed.connect(func(value): GameKit.music_volume = value)
	box.add_child(music)
	var music_label := Label.new()
	music_label.text = "MUSIC VOLUME"
	music_label.add_theme_font_size_override("font_size", 22)
	music_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(music_label)
	var sfx := HSlider.new()
	sfx.min_value = 0.0
	sfx.max_value = 1.0
	sfx.step = 0.05
	sfx.value = GameKit.sfx_volume
	sfx.custom_minimum_size = Vector2(420, 50)
	sfx.value_changed.connect(func(value): GameKit.sfx_volume = value)
	box.add_child(sfx)
	var sfx_label := Label.new()
	sfx_label.text = "SFX VOLUME"
	sfx_label.add_theme_font_size_override("font_size", 22)
	sfx_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(sfx_label)
	var back := Button.new()
	back.text = "BACK"
	back.custom_minimum_size = Vector2(420, 70)
	back.add_theme_font_size_override("font_size", 28)
	_style_button(back)
	back.pressed.connect(func(): panel.queue_free())
	box.add_child(back)
	menu.add_child(panel)

func _exit_game() -> void:
	get_tree().quit()

func _input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		GameKit.pointer_delta += event.relative
	elif event is InputEventScreenDrag:
		if event.position.x > get_viewport().size.x * 0.5:
			GameKit.pointer_delta += event.relative
