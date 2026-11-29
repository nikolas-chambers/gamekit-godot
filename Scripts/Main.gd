extends Node3D

var menu: Control
var current: Node3D
var touch_layer: CanvasLayer

func _ready() -> void:
	add_to_group("menu")
	GameKit.setup_input()
	GameKit.load_settings()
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
		["KNIGHT", _start_knight],
		["GUNNER", _start_gunner],
		["CASTER", _start_caster],
		["ARENA", _start_arena],
		["STORY ZONE", _start_zone],
		["CO-OP HOST", _start_host],
		["CO-OP JOIN", _start_join],
		["OPTIONS", _show_options],
		["EXIT", _exit_game]
	]
	for entry in entries:
		var btn := Button.new()
		btn.text = entry[0]
		btn.custom_minimum_size = Vector2(480, 84)
		btn.add_theme_font_size_override("font_size", 32)
		_style_button(btn)
		if entry[0] == "KNIGHT":
			btn.pressed.connect(_start_knight)
		elif entry[0] == "GUNNER":
			btn.pressed.connect(_start_gunner)
		elif entry[0] == "CASTER":
			btn.pressed.connect(_start_caster)
		elif entry[0] == "ARENA":
			btn.pressed.connect(_start_arena)
		elif entry[0] == "STORY ZONE":
			btn.pressed.connect(_start_zone)
		elif entry[0] == "CO-OP HOST":
			btn.pressed.connect(_start_host)
		elif entry[0] == "CO-OP JOIN":
			btn.pressed.connect(_start_join)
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

func _start_arena() -> void:
	start_zone("res://Scripts/ArenaLevel.gd", "knight")

func _start_zone() -> void:
	start_zone("res://Scripts/StoryLevel.gd", "knight")

func _start_knight() -> void:
	start_zone("res://Scripts/ArenaLevel.gd", "knight")

func _start_gunner() -> void:
	start_zone("res://Scripts/ArenaLevel.gd", "gunner")

func _start_caster() -> void:
	start_zone("res://Scripts/ArenaLevel.gd", "caster")

func _start_host() -> void:
	if Net.host_game():
		start_zone("res://Scripts/ArenaLevel.gd", "knight")

func _start_join() -> void:
	var ip_field := LineEdit.new()
	ip_field.placeholder_text = "HOST IP"
	ip_field.text = "192.168.1.1"
	ip_field.custom_minimum_size = Vector2(320, 50)
	ip_field.position = Vector2(320, 540)
	add_child(ip_field)
	var class_pick := OptionButton.new()
	class_pick.add_item("KNIGHT")
	class_pick.add_item("GUNNER")
	class_pick.add_item("CASTER")
	class_pick.custom_minimum_size = Vector2(200, 50)
	class_pick.position = Vector2(660, 540)
	add_child(class_pick)
	var join_button := Button.new()
	join_button.text = "CONNECT"
	join_button.custom_minimum_size = Vector2(200, 50)
	join_button.position = Vector2(880, 540)
	add_child(join_button)
	join_button.pressed.connect(func():
		var classes := ["knight", "gunner", "caster"]
		if Net.join_game(ip_field.text.strip_edges()):
			start_zone("res://Scripts/ArenaLevel.gd", classes[class_pick.selected])
		ip_field.queue_free()
		join_button.queue_free()
		class_pick.queue_free())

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
	dim.color = Color(0.0, 0.0, 0.0, 0.92)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	panel.add_child(dim)
	var scroll := ScrollContainer.new()
	scroll.set_anchors_preset(Control.PRESET_FULL_RECT)
	panel.add_child(scroll)
	var box := VBoxContainer.new()
	box.custom_minimum_size = Vector2(600, 0)
	box.add_theme_constant_override("separation", 10)
	scroll.add_child(box)
	var title := Label.new()
	title.text = "OPTIONS"
	title.add_theme_font_size_override("font_size", 52)
	title.add_theme_color_override("font_color", Color(0.95, 0.62, 0.22))
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(title)
	_add_option_label(box, "QUALITY PRESET")
	var quality := OptionButton.new()
	quality.add_item("LOW - 0.7x, no AA")
	quality.add_item("MEDIUM - 0.9x, 2x MSAA")
	quality.add_item("HIGH - 1.0x, 4x MSAA + TAA")
	quality.selected = 2 if GameKit.render_scale >= 0.99 else (1 if GameKit.render_scale >= 0.85 else 0)
	quality.item_selected.connect(func(index: int):
		GameKit.set_quality_preset(index)
		GameKit.apply_graphics(self)
		GameKit.save_settings())
	box.add_child(quality)
	_add_option_label(box, "RENDER SCALE")
	var scale := HSlider.new()
	scale.min_value = 0.5
	scale.max_value = 1.0
	scale.step = 0.05
	scale.value = GameKit.render_scale
	scale.custom_minimum_size = Vector2(560, 44)
	scale.value_changed.connect(func(value: float):
		GameKit.render_scale = value
		GameKit.apply_graphics(self)
		GameKit.save_settings())
	box.add_child(scale)
	_add_option_label(box, "ANTI-ALIASING (MSAA)")
	var aa := OptionButton.new()
	aa.add_item("OFF")
	aa.add_item("2X")
	aa.add_item("4X")
	aa.add_item("8X")
	aa.selected = GameKit.msaa_mode
	aa.item_selected.connect(func(index: int):
		GameKit.msaa_mode = index
		GameKit.apply_graphics(self)
		GameKit.save_settings())
	box.add_child(aa)
	var taa := CheckButton.new()
	taa.text = "TEMPORAL AA"
	taa.button_pressed = GameKit.use_taa
	taa.toggled.connect(func(pressed: bool):
		GameKit.use_taa = pressed
		GameKit.apply_graphics(self)
		GameKit.save_settings())
	box.add_child(taa)
	var vsync := CheckButton.new()
	vsync.text = "VSYNC"
	vsync.button_pressed = GameKit.vsync
	vsync.toggled.connect(func(pressed: bool):
		GameKit.vsync = pressed
		GameKit.apply_graphics(self)
		GameKit.save_settings())
	box.add_child(vsync)
	_add_option_label(box, "MUSIC VOLUME")
	var music := HSlider.new()
	music.min_value = 0.0
	music.max_value = 1.0
	music.step = 0.05
	music.value = GameKit.music_volume
	music.custom_minimum_size = Vector2(560, 44)
	music.value_changed.connect(func(value: float):
		GameKit.music_volume = value
		GameKit.save_settings())
	box.add_child(music)
	_add_option_label(box, "SFX VOLUME")
	var sfx := HSlider.new()
	sfx.min_value = 0.0
	sfx.max_value = 1.0
	sfx.step = 0.05
	sfx.value = GameKit.sfx_volume
	sfx.custom_minimum_size = Vector2(560, 44)
	sfx.value_changed.connect(func(value: float):
		GameKit.sfx_volume = value
		GameKit.save_settings())
	box.add_child(sfx)
	var back := Button.new()
	back.text = "BACK"
	back.custom_minimum_size = Vector2(560, 70)
	back.add_theme_font_size_override("font_size", 28)
	_style_button(back)
	back.pressed.connect(func(): panel.queue_free())
	box.add_child(back)
	menu.add_child(panel)

func _add_option_label(box: VBoxContainer, text: String) -> void:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", 22)
	label.add_theme_color_override("font_color", Color(0.8, 0.72, 0.65))
	box.add_child(label)

func _exit_game() -> void:
	get_tree().quit()

func _input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		GameKit.pointer_delta += event.relative
	elif event is InputEventScreenDrag:
		if event.position.x > get_viewport().size.x * 0.5:
			GameKit.pointer_delta += event.relative
