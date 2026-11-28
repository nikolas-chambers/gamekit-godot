class_name TouchControls
extends CanvasLayer

var joystick: Control

func _ready() -> void:
	joystick = JoystickZone.new()
	add_child(joystick)
	var box := HBoxContainer.new()
	box.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	box.offset_left = -660.0
	box.offset_top = -160.0
	box.offset_right = -30.0
	box.offset_bottom = -30.0
	box.add_theme_constant_override("separation", 16)
	add_child(box)
	var defs := [
		["SPRINT", "sprint"],
		["JUMP", "jump"],
		["DODGE", "dodge"],
		["ATK", "attack"]
	]
	for def in defs:
		var btn := Button.new()
		btn.text = def[0]
		btn.custom_minimum_size = Vector2(140, 120)
		btn.add_theme_font_size_override("font_size", 26)
		btn.modulate = Color(1, 1, 1, 0.82)
		box.add_child(btn)
		btn.button_down.connect(func(action = def[1]): GameKit.press_touch(action))
		btn.button_up.connect(func(action = def[1]): GameKit.release_touch(action))

class JoystickZone extends Control:
	var origin := Vector2.ZERO
	var active := false

	func _ready() -> void:
		anchor_left = 0.0
		anchor_right = 0.5
		anchor_top = 0.0
		anchor_bottom = 1.0
		offset_left = 0.0
		offset_right = 0.0
		offset_top = 0.0
		offset_bottom = 0.0
		mouse_filter = Control.MOUSE_FILTER_STOP

	func _gui_input(event: InputEvent) -> void:
		if event is InputEventScreenTouch:
			if event.pressed and not active:
				origin = event.position
				active = true
			elif not event.pressed and active:
				active = false
				GameKit.touch_move = Vector2.ZERO
				queue_redraw()
		elif event is InputEventScreenDrag and active:
			var delta: Vector2 = event.position - origin
			GameKit.touch_move = Vector2(delta.x, -delta.y).limit_length(90.0) / 90.0
			queue_redraw()

	func _draw() -> void:
		var center: Vector2 = origin if active else Vector2(150.0, get_size().y - 200.0)
		draw_circle(center, 78.0, Color(1, 1, 1, 0.12))
		draw_circle(center, 30.0, Color(1, 1, 1, 0.3))
		if active:
			draw_circle(center + GameKit.touch_move * 70.0, 26.0, Color(1, 1, 1, 0.65))
