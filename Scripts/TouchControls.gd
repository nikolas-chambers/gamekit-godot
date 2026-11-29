class_name TouchControls
extends CanvasLayer

func _ready() -> void:
	add_to_group("touch")
	var left := StickZone.new(false)
	add_child(left)
	var right := StickZone.new(true)
	add_child(right)
	var pad := RoundPad.new()
	add_child(pad)
	var shoulders := ShoulderPad.new()
	add_child(shoulders)

class StickZone extends Control:
	var origin := Vector2.ZERO
	var active := false
	var is_look := false

	func _init(look: bool) -> void:
		is_look = look

	func _ready() -> void:
		if is_look:
			anchor_left = 0.55
			anchor_right = 1.0
			anchor_top = 0.0
			anchor_bottom = 0.48
		else:
			anchor_left = 0.0
			anchor_right = 0.45
			anchor_top = 0.0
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
				if not is_look:
					GameKit.touch_move = Vector2.ZERO
				queue_redraw()
			accept_event()
		elif event is InputEventScreenDrag and active:
			var delta: Vector2 = event.position - origin
			if is_look:
				GameKit.pointer_delta += delta * 0.35
			else:
				GameKit.touch_move = Vector2(delta.x, -delta.y).limit_length(90.0) / 90.0
			queue_redraw()
			accept_event()

	func _draw() -> void:
		var s: Vector2 = get_size()
		var center: Vector2 = origin if active else Vector2(s.x * 0.5, s.y * (0.7 if not is_look else 0.5))
		var color := Color(0.4, 0.8, 1.0, 0.2) if is_look else Color(1.0, 0.7, 0.3, 0.2)
		draw_circle(center, 82.0, color)
		draw_arc(center, 82.0, 0.0, TAU, 32, Color(1, 1, 1, 0.35), 3.0)
		draw_circle(center, 30.0, Color(1, 1, 1, 0.25))
		if active:
			var knob: Vector2 = Vector2.ZERO
			if is_look:
				knob = Vector2.ZERO
			else:
				knob = GameKit.touch_move * 70.0
			draw_circle(center + knob, 28.0, Color(1, 1, 1, 0.7))

class RoundPad extends Control:
	var buttons: Array = []

	func _ready() -> void:
		anchor_left = 0.62
		anchor_top = 0.48
		anchor_right = 1.0
		anchor_bottom = 1.0
		offset_left = 0.0
		offset_top = 0.0
		offset_right = 0.0
		offset_bottom = 0.0
		mouse_filter = Control.MOUSE_FILTER_STOP
		buttons = [
			{"action": "attack", "label": "L", "x": 0.84, "y": 0.82, "color": Color(1.0, 0.35, 0.2)},
			{"action": "heavy", "label": "R", "x": 0.70, "y": 0.82, "color": Color(1.0, 0.6, 0.1)},
			{"action": "dodge", "label": "1", "x": 0.70, "y": 0.64, "color": Color(0.35, 0.7, 1.0)},
			{"action": "interact", "label": "2", "x": 0.84, "y": 0.64, "color": Color(0.75, 0.45, 1.0)}
		]

	func _center(b: Dictionary) -> Vector2:
		var s: Vector2 = get_viewport().size
		return Vector2(s.x * float(b["x"]), s.y * float(b["y"]))

	func _gui_input(event: InputEvent) -> void:
		if not event is InputEventScreenTouch:
			return
		for b in buttons:
			if _center(b).distance_to(event.position) <= 50.0:
				if event.pressed:
					GameKit.press_touch(b["action"])
				else:
					GameKit.release_touch(b["action"])
				queue_redraw()
				accept_event()
				return

	func _draw() -> void:
		for b in buttons:
			var center: Vector2 = _center(b)
			var pressed: bool = GameKit.held_touch(b["action"])
			var color: Color = b["color"]
			draw_circle(center, 50.0, Color(color.r, color.g, color.b, 0.55 if pressed else 0.28))
			draw_arc(center, 50.0, 0.0, TAU, 32, Color(1, 1, 1, 0.65), 3.0)

class ShoulderPad extends Control:
	var buttons: Array = []

	func _ready() -> void:
		anchor_left = 0.0
		anchor_top = 0.0
		anchor_right = 1.0
		anchor_bottom = 0.20
		offset_left = 0.0
		offset_top = 0.0
		offset_right = 0.0
		offset_bottom = 0.0
		mouse_filter = Control.MOUSE_FILTER_STOP
		buttons = [
			{"action": "dodge", "label": "L1", "x": 0.12, "y": 0.12},
			{"action": "sprint", "label": "L2", "x": 0.27, "y": 0.12},
			{"action": "heavy", "label": "R1", "x": 0.73, "y": 0.12},
			{"action": "interact", "label": "R2", "x": 0.88, "y": 0.12}
		]

	func _center(b: Dictionary) -> Vector2:
		var s: Vector2 = get_viewport().size
		return Vector2(s.x * float(b["x"]), s.y * float(b["y"]))

	func _gui_input(event: InputEvent) -> void:
		if not event is InputEventScreenTouch:
			return
		for b in buttons:
			if _center(b).distance_to(event.position) <= 36.0:
				if event.pressed:
					GameKit.press_touch(b["action"])
				else:
					GameKit.release_touch(b["action"])
				queue_redraw()
				accept_event()
				return

	func _draw() -> void:
		for b in buttons:
			var center: Vector2 = _center(b)
			var pressed: bool = GameKit.held_touch(b["action"])
			draw_circle(center, 36.0, Color(0.2, 0.3, 0.4, 0.6 if pressed else 0.4))
			draw_arc(center, 36.0, 0.0, TAU, 24, Color(1, 1, 1, 0.5), 2.0)
