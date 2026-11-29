class_name GameKit
extends RefCounted

static var pointer_delta := Vector2.ZERO
static var touch_move := Vector2.ZERO
static var touch_flags: Dictionary = {}
static var touch_held: Dictionary = {}
static var hit_stop := 0.0
static var music_volume := 0.7
static var sfx_volume := 1.0
static var render_scale := 1.0
static var msaa_mode := 2
static var use_taa := false
static var vsync := false
const SETTINGS_PATH := "user://settings.cfg"

static func load_settings() -> void:
	var config := ConfigFile.new()
	if config.load(SETTINGS_PATH) != OK:
		return
	music_volume = config.get_value("audio", "music", music_volume)
	sfx_volume = config.get_value("audio", "sfx", sfx_volume)
	render_scale = config.get_value("graphics", "render_scale", render_scale)
	msaa_mode = config.get_value("graphics", "msaa", msaa_mode)
	use_taa = config.get_value("graphics", "taa", use_taa)
	vsync = config.get_value("graphics", "vsync", vsync)

static func save_settings() -> void:
	var config := ConfigFile.new()
	config.set_value("audio", "music", music_volume)
	config.set_value("audio", "sfx", sfx_volume)
	config.set_value("graphics", "render_scale", render_scale)
	config.set_value("graphics", "msaa", msaa_mode)
	config.set_value("graphics", "taa", use_taa)
	config.set_value("graphics", "vsync", vsync)
	config.save(SETTINGS_PATH)

static func apply_graphics(root: Node) -> void:
	var viewport := root.get_viewport()
	viewport.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR
	viewport.scaling_3d_scale = render_scale
	viewport.msaa_3d = msaa_mode as Viewport.MSAA
	viewport.use_taa = use_taa
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if vsync else DisplayServer.VSYNC_DISABLED)

static func set_quality_preset(preset: int) -> void:
	if preset == 0:
		render_scale = 0.7
		msaa_mode = 0
		use_taa = false
	elif preset == 1:
		render_scale = 0.9
		msaa_mode = Viewport.MSAA_2X
		use_taa = false
	else:
		render_scale = 1.0
		msaa_mode = Viewport.MSAA_4X
		use_taa = true
static var last_touch := ""

static func press_touch(action: String) -> void:
	last_touch = action
	touch_flags[action] = true
	touch_held[action] = true

static func release_touch(action: String) -> void:
	touch_held[action] = false

static func consume_touch(action: String) -> bool:
	if touch_flags.get(action, false):
		touch_flags[action] = false
		return true
	return false

static func held_touch(action: String) -> bool:
	return touch_held.get(action, false)

static func key(code: int) -> InputEventKey:
	var e := InputEventKey.new()
	e.physical_keycode = code
	return e

static func button(idx: int) -> InputEventJoypadButton:
	var e := InputEventJoypadButton.new()
	e.button_index = idx
	return e

static func axis(idx: int, value: float) -> InputEventJoypadMotion:
	var e := InputEventJoypadMotion.new()
	e.axis = idx
	e.axis_value = value
	return e

static func mouse_button(idx: int) -> InputEventMouseButton:
	var e := InputEventMouseButton.new()
	e.button_index = idx
	return e

static func setup_input() -> void:
	if InputMap.has_action("move_forward"):
		return
	var defs := {
		"move_forward": [key(KEY_W), key(KEY_UP), axis(JOY_AXIS_LEFT_Y, -1.0)],
		"move_back": [key(KEY_S), key(KEY_DOWN), axis(JOY_AXIS_LEFT_Y, 1.0)],
		"move_left": [key(KEY_A), key(KEY_LEFT), axis(JOY_AXIS_LEFT_X, -1.0)],
		"move_right": [key(KEY_D), key(KEY_RIGHT), axis(JOY_AXIS_LEFT_X, 1.0)],
		"look_left": [axis(JOY_AXIS_RIGHT_X, -1.0)],
		"look_right": [axis(JOY_AXIS_RIGHT_X, 1.0)],
		"look_up": [axis(JOY_AXIS_RIGHT_Y, -1.0)],
		"look_down": [axis(JOY_AXIS_RIGHT_Y, 1.0)],
		"jump": [key(KEY_SPACE), button(JOY_BUTTON_A), key(KEY_K)],
		"interact": [key(KEY_E), button(JOY_BUTTON_Y)],
		"target": [key(KEY_TAB), button(JOY_BUTTON_DPAD_RIGHT)],
		"attack": [key(KEY_J), mouse_button(MOUSE_BUTTON_LEFT), button(JOY_BUTTON_X)],
		"heavy": [key(KEY_L), mouse_button(MOUSE_BUTTON_RIGHT), button(JOY_BUTTON_B)],
		"dodge": [key(KEY_K), button(JOY_BUTTON_A)],
		"sprint": [key(KEY_SHIFT), button(JOY_BUTTON_RIGHT_SHOULDER)]
	}
	for action_name in defs:
		InputMap.add_action(action_name, 0.2)
		for event in defs[action_name]:
			InputMap.action_add_event(action_name, event)

static func consume_look() -> Vector2:
	var result := pointer_delta
	pointer_delta = Vector2.ZERO
	result += Vector2(
		Input.get_joy_axis(0, JOY_AXIS_RIGHT_X),
		Input.get_joy_axis(0, JOY_AXIS_RIGHT_Y)
	) * 0.35
	return result

static func quality(root: Node) -> void:
	if OS.has_feature("mobile") or OS.has_feature("web"):
		root.get_viewport().scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR
		root.get_viewport().scaling_3d_scale = 0.75
	Engine.max_physics_steps_per_frame = 5
	apply_graphics(root)

static func material(diffuse: String, normal: String, smoothness: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_texture = load(diffuse)
	if normal != "":
		m.normal_texture = load(normal)
	m.roughness = 1.0 - smoothness
	m.metallic = 0.0
	return m

static func color_material(c: Color, smoothness: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 1.0 - smoothness
	return m

static func solid_box(parent: Node, pos: Vector3, size: Vector3, mat: Material) -> StaticBody3D:
	var body := StaticBody3D.new()
	var mesh := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	mesh.mesh = box
	mesh.material_override = mat
	body.add_child(mesh)
	var shape := CollisionShape3D.new()
	var bshape := BoxShape3D.new()
	bshape.size = size
	shape.shape = bshape
	body.add_child(shape)
	body.position = pos
	parent.add_child(body)
	return body

static func decoration(parent: Node, pos: Vector3, size: Vector3, mat: Material) -> MeshInstance3D:
	var mesh := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	mesh.mesh = box
	mesh.material_override = mat
	mesh.position = pos
	parent.add_child(mesh)
	return mesh

static func ground(parent: Node, mat: Material, size: float) -> void:
	GameKit.solid_box(parent, Vector3(0, -0.5, 0), Vector3(size, 1, size), mat)

static func environment(parent: Node, hdri: String, fog: Color, density: float) -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = fog
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.45, 0.48, 0.56)
	env.ambient_light_energy = 0.7
	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_EXPONENTIAL
	env.fog_light_color = fog
	env.fog_density = density
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.glow_enabled = true
	env.glow_intensity = 0.4
	var we := WorldEnvironment.new()
	we.environment = env
	parent.add_child(we)
	var sun := DirectionalLight3D.new()
	sun.light_energy = 1.6
	sun.light_color = Color(1.0, 0.87, 0.7)
	sun.rotation_degrees = Vector3(-48, -35, 0)
	sun.shadow_enabled = true
	parent.add_child(sun)

static func hud(parent: CanvasLayer, title: String) -> Label:
	var label := Label.new()
	label.text = title
	label.position = Vector2(24, 20)
	label.add_theme_font_size_override("font_size", 26)
	parent.add_child(label)
	return label
