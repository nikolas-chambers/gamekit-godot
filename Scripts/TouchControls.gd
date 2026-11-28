class_name TouchControls
extends CanvasLayer

func _ready() -> void:
	add_to_group("touch")
	var joystick := JoystickZone.new()
	add_child(joystick)
	var look := LookZone.new()
	add_child(look)
	var defs := [
		["RUN", "sprint", 0.66, 0.36, 0.79, 0.50, Color(1.0, 0.8, 0.25)],
		["TALK", "interact", 0.84, 0.36, 0.96, 0.50, Color(0.8, 0.4, 1.0)],
		["DODGE", "dodge", 0.66, 0.57, 0.79, 0.72, Color(0.35, 0.65, 1.0)],
		["JUMP", "jump", 0.81, 0.57, 0.94, 0.72, Color(0.35, 1.0, 0.45)],
		["HEAVY", "heavy", 0.66, 0.77, 0.79, 0.97, Color(1.0, 0.5, 0.1)],
		["ATK", "attack", 0.81, 0.77, 0.96, 0.97, Color(1.0, 0.3, 0.2)]
	]
	for def in defs:
		var btn := Button.new()
		btn.text = def[0]
		btn.add_theme_font_size_override("font_size", 34)
		btn.modulate = def[6]
		btn.anchor_left = def[2]
		btn.anchor_top = def[3]
		btn.anchor_right = def[4]
		btn.anchor_bottom = def[5]
		btn.offset_left = 0.0
		btn.offset_top = 0.0
		btn.offset_right = 0.0
		btn.offset_bottom = 0.0
		add_child(btn)
		btn.button_down.connect(func(action = def[1]):
			GameKit.press_touch(action)
			Input.action_press(action))
		btn.button_up.connect(func(action = def[1]):
			GameKit.release_touch(action)
			Input.action_release(action))

class JoystickZone extends Control:
	var origin := Vector2.ZERO
	var active := false

	func _ready() -> void:
		anchor_left = 0.0
		anchor_top = 0.0
		anchor_right = 0.45
		anchor_bottom = 1.0
		offset_left = 0.0
		offset_top = 0.0
		offset_right = 0.0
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
			accept_event()
		elif event is InputEventScreenDrag and active:
			var delta: Vector2 = event.position - origin
			GameKit.touch_move = Vector2(delta.x, -delta.y).limit_length(90.0) / 90.0
			queue_redraw()
			accept_event()

	func _draw() -> void:
		var s: Vector2 = get_size()
		var center: Vector2 = origin if active else Vector2(s.x * 0.35, s.y * 0.68)
		draw_circle(center, 82.0, Color(1, 1, 1, 0.14))
		draw_circle(center, 30.0, Color(1, 1, 1, 0.32))
		if active:
			draw_circle(center + GameKit.touch_move * 74.0, 28.0, Color(0.4, 0.85, 1.0, 0.75))

class LookZone extends Control:
	func _ready() -> void:
		anchor_left = 0.45
		anchor_top = 0.0
		anchor_right = 1.0
		anchor_bottom = 0.34
		offset_left = 0.0
		offset_top = 0.0
		offset_right = 0.0
		offset_bottom = 0.0
		mouse_filter = Control.MOUSE_FILTER_STOP

	func _gui_input(event: InputEvent) -> void:
		if event is InputEventScreenDrag:
			GameKit.pointer_delta += event.relative
			accept_event()
