extends Node3D

var menu: Control
var current: Node3D

var touch_layer: CanvasLayer

func _ready() -> void:
	GameKit.setup_input()
	GameKit.quality(self)
	_build_menu()
	if OS.has_feature("mobile"):
		_build_touch_controls()

func _build_touch_controls() -> void:
	touch_layer = CanvasLayer.new()
	add_child(touch_layer)
	var size: Vector2 = get_viewport().size
	var defs := [
		["ATK", "attack", size.x - 420],
		["DODGE", "dodge", size.x - 290],
		["JUMP", "jump", size.x - 160]
	]
	for def in defs:
		var btn := Button.new()
		btn.text = def[0]
		btn.custom_minimum_size = Vector2(120, 100)
		btn.add_theme_font_size_override("font_size", 24)
		btn.position = Vector2(def[2], size.y - 140)
		touch_layer.add_child(btn)
		btn.button_down.connect(func(action = def[1]): Input.action_press(action))
		btn.button_up.connect(func(action = def[1]): Input.action_release(action))

func _build_menu() -> void:
	menu = Control.new()
	menu.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(menu)
	var dim := ColorRect.new()
	dim.color = Color(0.03, 0.04, 0.07, 0.85)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	menu.add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	menu.add_child(center)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 24)
	center.add_child(box)
	var title := Label.new()
	title.text = "GAMEKIT DEMO"
	title.add_theme_font_size_override("font_size", 56)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(title)
	var hint := Label.new()
	hint.text = "WASD move  /  mouse look  /  J attack  /  K dodge"
	hint.add_theme_font_size_override("font_size", 24)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(hint)
	var games := [
		["ACTION  -  courtyard combat", "res://Scripts/ActionLevel.gd"],
		["FPS  -  arena shooting", "res://Scripts/FpsLevel.gd"],
		["RACING  -  one lap time trial", "res://Scripts/RacingLevel.gd"]
	]
	for game in games:
		var btn := Button.new()
		btn.text = game[0]
		btn.custom_minimum_size = Vector2(560, 76)
		btn.add_theme_font_size_override("font_size", 30)
		btn.pressed.connect(_start.bind(game[1]))
		box.add_child(btn)

func _start(script_path: String) -> void:
	if current != null:
		current.queue_free()
	menu.queue_free()
	menu = null
	current = Node3D.new()
	current.set_script(load(script_path))
	add_child(current)

func _input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		GameKit.pointer_delta += event.relative
	elif event is InputEventScreenDrag:
		if event.position.x > get_viewport().size.x * 0.5:
			GameKit.pointer_delta += event.relative
		else:
			GameKit.touch_move = (event.relative / 60.0).clamped(1.0)
	elif event is InputEventScreenTouch and not event.pressed:
		if event.position.x <= get_viewport().size.x * 0.5:
			GameKit.touch_move = Vector2.ZERO
