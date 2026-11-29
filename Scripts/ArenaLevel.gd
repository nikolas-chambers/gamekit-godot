extends Node3D

@export var mode: String = "knight"

const RADIUS := 42.0
const WALL_PATH := "res://Assets/Packs/kaykit-dungeon-remastered/wall.glb"

var cam: Camera3D
var player: CharacterBody3D
var health_bar: ProgressBar
var wave_label: Label
var score_label: Label
var hint_label: Label
var wave := 0
var alive := 0
var score := 0
var next_wave := 0.0
var running := true
var cam_shake := 0.0
var torches: Array = []

func _ready() -> void:
	GameKit.setup_input()
	GameKit.load_settings()
	GameKit.quality(self)
	add_to_group("game")
	_build_environment()
	_build_arena()
	_build_lights()
	_build_player()
	_build_hud()
	start_wave()

func _build_environment() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.16, 0.13, 0.18)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.22, 0.16, 0.2)
	env.ambient_light_energy = 1.1
	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_EXPONENTIAL
	env.fog_light_color = Color(0.07, 0.03, 0.04)
	env.fog_density = 0.009
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.glow_enabled = true
	env.glow_intensity = 1.1
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var moon := DirectionalLight3D.new()
	moon.light_energy = 1.3
	moon.light_color = Color(0.6, 0.65, 0.95)
	moon.rotation_degrees = Vector3(-60, 20, 0)
	moon.shadow_enabled = true
	add_child(moon)
	var floor_body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(100, 2, 100)
	shape.shape = box
	floor_body.add_child(shape)
	floor_body.position = Vector3(0, -1.05, 0)
	add_child(floor_body)
	var stone := GameKit.material(
		"res://Art/Textures/ForestGround/forest_ground_04_diff_2k.jpg",
		"res://Art/Textures/ForestGround/forest_ground_04_nor_gl_2k.jpg", 0.16)
	stone.albedo_color = Color(0.85, 0.82, 0.85)
	var ground := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(110, 110)
	ground.mesh = plane
	ground.material_override = stone
	add_child(ground)
	var cobble := GameKit.material(
		"res://Art/Textures/Cobble06/cobblestone_floor_06_diff_2k.jpg",
		"res://Art/Textures/Cobble06/cobblestone_floor_06_nor_gl_2k.jpg", 0.25)
	cobble.albedo_color = Color(0.95, 0.92, 0.95)
	var disc := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 30.0
	cyl.bottom_radius = 30.0
	cyl.height = 0.08
	cyl.radial_segments = 64
	disc.mesh = cyl
	disc.material_override = cobble
	disc.position = Vector3(0, 0.05, 0)
	add_child(disc)
	_build_arena_decor()
	_build_sky()

func _build_sky() -> void:
	var sky := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = 320.0
	sphere.height = 640.0
	sphere.radial_segments = 32
	sphere.rings = 16
	sky.mesh = sphere
	var sky_mat := StandardMaterial3D.new()
	sky_mat.albedo_texture = load("res://Art/HDRIs/kiara_9_dusk_1k.hdr")
	sky_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sky_mat.cull_mode = BaseMaterial3D.CULL_FRONT
	sky.material_override = sky_mat
	sky.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(sky)
	for i in range(7):
		var island: Node3D = load("res://Assets/Photo/namaqualand_cliff_01.glb").instantiate()
		var angle := float(i) / 7.0 * TAU
		island.position = Vector3(sin(angle) * 120.0, 45.0 + randf() * 35.0, cos(angle) * 120.0)
		var s := randf_range(8.0, 18.0)
		island.scale = Vector3(s, s * 0.5, s)
		add_child(island)
	for i in range(12):
		var mountain: Node3D = load("res://Assets/Photo/mountainside.glb").instantiate()
		var angle := float(i) / 12.0 * TAU
		var pos := Vector3(sin(angle) * 160.0, -6.0, cos(angle) * 160.0)
		mountain.position = pos
		var m := randf_range(12.0, 24.0)
		mountain.scale = Vector3(m, m, m)
		add_child(mountain)

func _build_arena_decor() -> void:
	var iron := GameKit.color_material(Color(0.12, 0.1, 0.1), 0.5)
	for i in range(8):
		var angle := float(i) / 8.0 * TAU + PI / 8.0
		var pos := Vector3(sin(angle) * 33.0, 0, cos(angle) * 33.0)
		var pillar := MeshInstance3D.new()
		var cyl := CylinderMesh.new()
		cyl.top_radius = 0.9
		cyl.bottom_radius = 1.1
		cyl.height = 8.0
		pillar.mesh = cyl
		pillar.material_override = iron
		pillar.position = pos + Vector3(0, 4.0, 0)
		add_child(pillar)
		var body := StaticBody3D.new()
		var shape := CollisionShape3D.new()
		var cshape := CylinderShape3D.new()
		cshape.radius = 1.0
		cshape.height = 8.0
		shape.shape = cshape
		body.add_child(shape)
		body.position = pos + Vector3(0, 4.0, 0)
		add_child(body)
	var nature_path := "res://Assets/Quaternius/glTF/"
	var nature := ["CommonTree_1.gltf", "CommonTree_3.gltf", "Pine_2.gltf", "DeadTree_2.gltf", "Bush_Common.gltf", "Rock_Medium_1.gltf", "Grass_Common_Tall.gltf"]
	for i in range(30):
		var path: String = nature_path + nature[i % nature.size()]
		var node: Node3D = load(path).instantiate()
		var angle := randf() * TAU
		var radius := 24.0 + randf() * 11.0
		node.position = Vector3(sin(angle) * radius, 0, cos(angle) * radius)
		var sc := randf_range(0.9, 2.4)
		node.scale = Vector3(sc, sc, sc)
		node.rotation.y = randf() * TAU
		add_child(node)
	var mote_mat := StandardMaterial3D.new()
	mote_mat.albedo_color = Color(1.0, 0.45, 0.15)
	mote_mat.emission = Color(1.0, 0.3, 0.05)
	mote_mat.emission_energy_multiplier = 2.0
	mote_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	for i in range(40):
		var mote := MeshInstance3D.new()
		var sphere := SphereMesh.new()
		sphere.radius = 0.05
		sphere.height = 0.1
		mote.mesh = sphere
		mote.material_override = mote_mat
		mote.position = Vector3(randf_range(-35.0, 35.0), randf_range(0.5, 8.0), randf_range(-35.0, 35.0))
		add_child(mote)

func _wall(pos: Vector3, angle: float, length: float) -> void:
	var cliff: Node3D = load("res://Assets/Photo/namaqualand_cliff_01.glb").instantiate()
	cliff.position = Vector3(pos.x, 0.0, pos.z)
	cliff.rotation.y = angle
	cliff.scale = Vector3(length / 8.0 + 0.05, 1.8, 1.3)
	add_child(cliff)
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(length, 4.0, 1.0)
	shape.shape = box
	body.add_child(shape)
	body.position = pos
	body.rotation.y = angle
	add_child(body)

func _build_arena() -> void:
	for side in range(8):
		var a0 := float(side) / 8.0 * TAU
		var a1 := float(side + 1) / 8.0 * TAU
		var p0 := Vector3(sin(a0) * RADIUS, 0, cos(a0) * RADIUS)
		var p1 := Vector3(sin(a1) * RADIUS, 0, cos(a1) * RADIUS)
		var direction := (p1 - p0).normalized()
		var length := p0.distance_to(p1)
		var angle := -atan2(direction.z, direction.x)
		var pieces := int(length / 4.0)
		for i in range(pieces):
			var t := (float(i) + 0.5) / float(pieces) - 0.5
			var along := t * length
			var door_side: bool = side % 2 == 0
			if door_side and absf(along) < 3.5:
				continue
			var pos := p0 + direction * (length * 0.5 + along)
			pos.y = 2.0
			_wall(pos, angle, length / float(pieces) + 0.2)

	for door in range(4):
		var angle := float(door) / 4.0 * TAU
		var blocker := StaticBody3D.new()
		blocker.collision_layer = 2
		blocker.collision_mask = 1
		var shape := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = Vector3(8.0, 5.0, 1.0)
		shape.shape = box
		blocker.add_child(shape)
		blocker.position = Vector3(sin(angle) * RADIUS, 2.5, cos(angle) * RADIUS)
		blocker.rotation.y = -angle
		add_child(blocker)

func _build_lights() -> void:
	for i in range(4):
		var angle := float(i) / 4.0 * TAU + PI / 8.0
		var pos := Vector3(sin(angle) * 38.0, 1.2, cos(angle) * 38.0)
		var torch: Node3D = load("res://Assets/Packs/kaykit-dungeon-remastered/torch_lit.glb").instantiate()
		torch.position = pos
		add_child(torch)
		var light := OmniLight3D.new()
		light.position = pos + Vector3(0, 1.0, 0)
		light.light_color = Color(1.0, 0.45, 0.12)
		light.light_energy = 4.5
		light.omni_range = 18.0
		add_child(light)
		torches.append({"light": light, "seed": randf() * 10.0})
	var ambience := AudioStreamPlayer.new()
	var stream: AudioStreamWAV = load("res://Audio/metal_loop.wav")
	stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
	stream.loop_end = int(stream.data.size() / 2) - 1
	ambience.stream = stream
	ambience.volume_db = linear_to_db(maxf(GameKit.music_volume, 0.001)) - 18.0
	ambience.autoplay = true
	add_child(ambience)

func _build_player() -> void:
	player = CharacterBody3D.new()
	if mode == "gunner":
		player.set_script(load("res://Scripts/FpsPlayer.gd"))
	elif mode == "caster":
		player.set_script(load("res://Scripts/CasterPlayer.gd"))
	else:
		player.set_script(load("res://Scripts/ActionPlayer.gd"))
	player.position = Vector3(0, 1, 12)
	player.collision_mask = 3
	add_child(player)
	if mode == "gunner":
		cam = player.find_child("HeadCamera", true, false) as Camera3D
	elif mode == "caster":
		cam = player.find_child("FreeCamera", true, false) as Camera3D
	else:
		cam = Camera3D.new()
		cam.fov = 55.0
		cam.current = true
		add_child(cam)

func _build_hud() -> void:
	var canvas := CanvasLayer.new()
	add_child(canvas)
	wave_label = GameKit.hud(canvas, "WAVE 0")
	score_label = GameKit.hud(canvas, "SCORE 0")
	score_label.position = Vector2(24, 56)
	health_bar = ProgressBar.new()
	health_bar.max_value = 200.0
	health_bar.value = 200.0
	health_bar.custom_minimum_size = Vector2(360, 34)
	health_bar.position = Vector2(24, 96)
	var fill := StyleBoxFlat.new()
	fill.bg_color = Color(0.72, 0.12, 0.12)
	health_bar.add_theme_stylebox_override("fill", fill)
	canvas.add_child(health_bar)
	hint_label = GameKit.hud(canvas, "L-STICK move  /  R-STICK look  /  L light  /  R heavy  /  1 dodge  /  2 target")
	hint_label.position = Vector2(24, 140)

func start_wave() -> void:
	wave += 1
	var tier: int = (wave - 1) / 3
	var base_count: int = [6, 10, 14][(wave - 1) % 3]
	var hp_scale: float = 1.0 + float(tier) * 0.55
	var damage_scale: float = 1.0 + float(tier) * 0.35
	alive = base_count
	next_wave = 0.0
	if wave_label != null:
		wave_label.text = "WAVE %d  -  TIER %d  -  %d ENEMIES" % [wave, tier + 1, base_count]
	for i in range(base_count):
		var door: int = i % 4
		var angle := float(door) / 4.0 * TAU
		var spawn := Vector3(sin(angle) * (RADIUS + 4.0), 1.0, cos(angle) * (RADIUS + 4.0))
		var home_pos := Vector3(sin(angle) * (RADIUS - 10.0), 1.0, cos(angle) * (RADIUS - 10.0))
		var enemy := CharacterBody3D.new()
		enemy.set_script(load("res://Scripts/ActionEnemy.gd"))
		enemy.position = spawn
		add_child(enemy)
		enemy.set_home(home_pos)
		enemy.configure(hp_scale, damage_scale)
	sfx("victory")

func sfx(name: String) -> void:
	var path: String = "res://Audio/" + name + ".wav"
	if not FileAccess.file_exists(path):
		return
	var audio := AudioStreamPlayer.new()
	audio.stream = load(path)
	audio.volume_db = linear_to_db(maxf(GameKit.sfx_volume, 0.001))
	add_child(audio)
	audio.play()
	audio.finished.connect(audio.queue_free)

func camera_shake(amount: float) -> void:
	cam_shake = maxf(cam_shake, amount)

func update_health(value: float) -> void:
	if health_bar != null:
		health_bar.value = value

func damage_number(pos: Vector3, value: int, crit: bool) -> void:
	var text := Label3D.new()
	text.text = str(value)
	text.font_size = 88 if crit else 64
	text.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	text.position = pos + Vector3(0, 2.2, 0)
	text.modulate = Color(1.0, 0.55, 0.1) if crit else Color(1, 1, 1)
	add_child(text)
	var tween := create_tween()
	tween.tween_property(text, "position", text.position + Vector3(0, 1.5, 0), 0.55)
	tween.parallel().tween_property(text, "modulate:a", 0.0, 0.55)
	tween.tween_callback(text.queue_free)

func enemy_down(enemy: Node, pos: Vector3) -> void:
	alive -= 1
	score += 100
	if score_label != null:
		score_label.text = "SCORE %d" % score
	if wave_label != null:
		wave_label.text = "WAVE %d  -  %d REMAINING" % [wave, maxi(0, alive)]
	if alive <= 0:
		next_wave = 3.0

func game_over() -> void:
	running = false
	sfx("death")
	var layer := CanvasLayer.new()
	add_child(layer)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(center)
	var box := VBoxContainer.new()
	center.add_child(box)
	var title := Label.new()
	title.text = "YOU DIED"
	title.add_theme_font_size_override("font_size", 72)
	box.add_child(title)
	var score_text := Label.new()
	score_text.text = "WAVE %d  -  SCORE %d" % [wave, score]
	box.add_child(score_text)
	var button := Button.new()
	button.text = "RESTART"
	button.pressed.connect(func(): get_tree().change_scene_to_file("res://Main.tscn"))
	box.add_child(button)

func _process(dt: float) -> void:
	if not running or player == null or cam == null:
		return
	if mode == "knight":
		var target: Vector3 = player.global_position
		var offset := Vector3(0, 16.0, 26.0)
		if cam_shake > 0.0:
			cam_shake -= dt
			offset += Vector3(randf_range(-1, 1), randf_range(-1, 1), 0) * cam_shake
		cam.position = target + offset
		cam.look_at(target + Vector3(0, 1.0, 0))
	for t in torches:
		t["light"].light_energy = 2.8 + sin(Time.get_ticks_msec() * 0.006 + t["seed"]) * 0.6
	if next_wave > 0.0:
		next_wave -= dt
		if next_wave <= 0.0:
			start_wave()
