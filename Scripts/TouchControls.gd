class_name TouchControls
extends CanvasLayer

func _ready() -> void:
	var joystick := JoystickZone.new()
	add_child(joystick)
	var look := LookZone.new()
	add_child(look)
	var pad := ActionPad.new()
	add_child(pad)

class JoystickZone extends Control:
	var origin := Vector2.ZERO
	var active := false

	func _ready() -> void:
		set_anchors_preset(Control.PRESET_FULL_RECT)
		anchor_right = 0.45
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
		var center: Vector2 = origin if active else Vector2(140.0, get_size().y - 200.0)
		draw_circle(center, 88.0, Color(1, 1, 1, 0.14))
		draw_circle(center, 32.0, Color(1, 1, 1, 0.32))
		if active:
			draw_circle(center + GameKit.touch_move * 76.0, 30.0, Color(0.4, 0.85, 1.0, 0.75))

class LookZone extends Control:
	func _ready() -> void:
		set_anchors_preset(Control.PRESET_FULL_RECT)
		anchor_left = 0.45
		anchor_bottom = 0.62
		offset_left = 0.0
		offset_right = 0.0
		offset_bottom = 0.0
		mouse_filter = Control.MOUSE_FILTER_STOP

	func _gui_input(event: InputEvent) -> void:
		if event is InputEventScreenDrag:
			GameKit.pointer_delta += event.relative
			accept_event()

class ActionPad extends Control:
	var buttons: Array = []

	func _ready() -> void:
		set_anchors_preset(Control.PRESET_FULL_RECT)
		anchor_left = 0.62
		anchor_top = 0.62
		offset_left = 0.0
		offset_right = 0.0
		offset_bottom = 0.0
		mouse_filter = Control.MOUSE_FILTER_STOP
		var size: Vector2 = get_viewport().size
		var defs := [
			["DODGE", "dodge", -180.0, -40.0],
			["JUMP", "jump", -70.0, -130.0],
			["ATK", "attack", -70.0, -20.0],
			["RUN", "sprint", -180.0, -140.0]
		]
		for def in defs:
			buttons.append({
				"action": def[1],
				"label": def[0],
				"center": Vector2(size.x + float(def[2]), size.y + float(def[3]))
			})

	func _gui_input(event: InputEvent) -> void:
		if not event is InputEventScreenTouch:
			return
		for b in buttons:
			if Vector2(b["center"]).distance_to(event.position) <= 58.0:
				if event.pressed:
					GameKit.press_touch(b["action"])
				else:
					GameKit.release_touch(b["action"])
				queue_redraw()
				accept_event()
				return

	func _draw() -> void:
		for b in buttons:
			var center: Vector2 = b["center"]
			var pressed: bool = GameKit.held_touch(b["action"])
			var color := Color(0.15, 0.55, 0.9, 0.55) if pressed else Color(0.9, 0.9, 0.95, 0.25)
			draw_circle(center, 56.0, color)
			draw_arc(center, 56.0, 0.0, TAU, 32, Color(1, 1, 1, 0.6), 3.0)
