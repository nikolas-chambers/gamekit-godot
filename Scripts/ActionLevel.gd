extends Node3D

var wave := 0
var kills := 0
var score := 0
var enemies: Array = []
var enemy_bars: Array[ProgressBar] = []
var loots: Array = []
var torches: Array = []
var cam: Camera3D
var cam_shake := 0.0
var label: Label
var wave_label: Label
var score_label: Label
var health_bar: ProgressBar
var health_label: Label
var overlay: CanvasLayer
var debug_label: Label
var wave_timer := -1.0
var running := true

func _ready() -> void:
	GameKit.setup_input()
	add_to_group("game")
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.03, 0.02, 0.03)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.16, 0.13, 0.18)
	env.ambient_light_energy = 0.45
	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_EXPONENTIAL
	env.fog_light_color = Color(0.06, 0.04, 0.05)
	env.fog_density = 0.022
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.glow_enabled = true
	env.glow_intensity = 0.8
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.light_energy = 0.4
	sun.light_color = Color(0.55, 0.6, 0.85)
	sun.rotation_degrees = Vector3(-60, 30, 0)
	sun.shadow_enabled = true
	add_child(sun)
	var stone := GameKit.material(
		"res://Art/Textures/ConcreteMoss/concrete_moss_diff_1k.jpg",
		"res://Art/Textures/ConcreteMoss/concrete_moss_nor_gl_1k.jpg", 0.12)
	var iron := GameKit.color_material(Color(0.1, 0.09, 0.1), 0.35)
	GameKit.ground(self, stone, 90.0)
	GameKit.solid_box(self, Vector3(0, 3, -40), Vector3(82, 6, 2), stone)
	GameKit.solid_box(self, Vector3(0, 3, 40), Vector3(82, 6, 2), stone)
	GameKit.solid_box(self, Vector3(-40, 3, 0), Vector3(2, 6, 82), stone)
	GameKit.solid_box(self, Vector3(40, 3, 0), Vector3(2, 6, 82), stone)
	for i in range(12):
		var angle := float(i) / 12.0 * TAU
		var column := GameKit.solid_box(self, Vector3(sin(angle) * 22.0, 2.5, cos(angle) * 22.0), Vector3(2.4, 5.0, 2.4), stone)
		column.rotation.y = angle
	for i in range(8):
		var angle := float(i) / 8.0 * TAU
		var pos := Vector3(sin(angle) * 14.0, 0.0, cos(angle) * 14.0)
		var pole := GameKit.decoration(self, pos + Vector3(0, 1.6, 0), Vector3(0.25, 3.2, 0.25), iron)
		var flame := MeshInstance3D.new()
		var sphere := SphereMesh.new()
		sphere.radius = 0.28
		sphere.height = 0.56
		flame.mesh = sphere
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(1.0, 0.5, 0.1)
		mat.emission = Color(1.0, 0.35, 0.05)
		mat.emission_energy_multiplier = 3.0
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		flame.material_override = mat
		flame.position = pos + Vector3(0, 3.4, 0)
		add_child(flame)
		var light := OmniLight3D.new()
		light.position = pos + Vector3(0, 3.4, 0)
		light.light_color = Color(1.0, 0.45, 0.12)
		light.light_energy = 2.6
		light.omni_range = 16.0
		add_child(light)
		torches.append({"light": light, "flame": flame, "seed": randf() * 10.0})
	for i in range(24):
		var x := randf_range(-34.0, 34.0)
		var z := randf_range(-34.0, 34.0)
		var size := randf_range(0.8, 2.2)
		GameKit.solid_box(self, Vector3(x, size * 0.5, z), Vector3(size, size, size), stone)
	for i in range(10):
		var x := randf_range(-32.0, 32.0)
		var z := randf_range(-32.0, 32.0)
		var pillar := MeshInstance3D.new()
		var cyl := CylinderMesh.new()
		cyl.top_radius = 0.7
		cyl.bottom_radius = 0.7
		cyl.height = 4.0
		pillar.mesh = cyl
		pillar.material_override = stone
		pillar.position = Vector3(x, 2.0, z)
		add_child(pillar)
		var body := StaticBody3D.new()
		var shape := CollisionShape3D.new()
		var cshape := CylinderShape3D.new()
		cshape.radius = 0.7
		cshape.height = 4.0
		shape.shape = cshape
		body.add_child(shape)
		body.position = Vector3(x, 2.0, z)
		add_child(body)
	var ambience := AudioStreamPlayer.new()
	ambience.stream = _loop_stream("res://Audio/dungeon_ambience.wav")
	ambience.volume_db = linear_to_db(maxf(GameKit.music_volume, 0.001)) - 13.0
	ambience.autoplay = true
	add_child(ambience)
	var music := AudioStreamPlayer.new()
	music.stream = _loop_stream("res://Audio/metal_loop.wav")
	music.volume_db = linear_to_db(maxf(GameKit.music_volume, 0.001)) - 19.0
	music.autoplay = true
	add_child(music)
	var player := CharacterBody3D.new()
	player.set_script(load("res://Scripts/ActionPlayer.gd"))
	player.position = Vector3(0, 1.0, 14.0)
	add_child(player)
	cam = Camera3D.new()
	cam.fov = 52.0
	cam.current = true
	add_child(cam)
	var canvas := CanvasLayer.new()
	add_child(canvas)
	label = GameKit.hud(canvas, "THE CURSED RUINS")
	wave_label = GameKit.hud(canvas, "WAVE 0 / 3")
	wave_label.position = Vector2(24, 56)
	score_label = GameKit.hud(canvas, "SCORE 0")
	score_label.position = Vector2(24, 88)
	var hint := GameKit.hud(canvas, "JOYSTICK move  /  ATK slash  /  DODGE dash  /  RUN sprint")
	hint.position = Vector2(24, 120)
	health_label = GameKit.hud(canvas, "HEALTH 200")
	health_label.position = Vector2(24, 152)
	health_bar = ProgressBar.new()
	health_bar.max_value = 200.0
	health_bar.value = 200.0
	health_bar.custom_minimum_size = Vector2(360, 36)
	health_bar.position = Vector2(24, 186)
	debug_label = GameKit.hud(canvas, "BTN: -")
	debug_label.position = Vector2(24, 232)
	_style_bar(health_bar, Color(0.75, 0.12, 0.12))
	canvas.add_child(health_bar)
	spawn_exploration()

func _style_bar(bar: ProgressBar, color: Color) -> void:
	var fill := StyleBoxFlat.new()
	fill.bg_color = color
	bar.add_theme_stylebox_override("fill", fill)
	var background := StyleBoxFlat.new()
	background.bg_color = Color(0.04, 0.03, 0.04, 0.9)
	bar.add_theme_stylebox_override("background", background)

func spawn_exploration() -> void:
	var clusters := [
		Vector3(-12, 1, -6),
		Vector3(11, 1, -13),
		Vector3(-16, 1, -20),
		Vector3(15, 1, -24),
		Vector3(-8, 1, -29),
		Vector3(10, 1, -32),
		Vector3(-20, 1, -12)
	]
	for cluster in clusters:
		var pack_size := 1 + randi() % 2
		for i in range(pack_size):
			var offset := Vector3(randf_range(-3.0, 3.0), 0, randf_range(-3.0, 3.0))
			var enemy := CharacterBody3D.new()
			enemy.set_script(load("res://Scripts/ActionEnemy.gd"))
			enemy.position = cluster + offset
			add_child(enemy)
			enemies.append(enemy)
			var bar := ProgressBar.new()
			bar.max_value = 100.0
			bar.value = 100.0
			bar.custom_minimum_size = Vector2(96, 14)
			_style_bar(bar, Color(0.85, 0.18, 0.12))
			add_child(bar)
			enemy_bars.append(bar)
	if wave_label != null:
		wave_label.text = "EXPLORE - %d enemies remain" % enemies.size()

func _loop_stream(path: String) -> AudioStreamWAV:
	var stream: AudioStreamWAV = load(path)
	stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
	stream.loop_begin = 0
	stream.loop_end = int(stream.data.size() / 2) - 1
	return stream

func sfx(name: String) -> void:
	var path: String = "res://Audio/" + name + ".wav"
	if not FileAccess.file_exists(path):
		return
	var player := AudioStreamPlayer.new()
	player.stream = load(path)
	player.volume_db = linear_to_db(maxf(GameKit.sfx_volume, 0.001))
	add_child(player)
	player.play()
	player.finished.connect(player.queue_free)

func camera_shake(amount: float) -> void:
	cam_shake = maxf(cam_shake, amount)

func damage_number(pos: Vector3, value: int, crit: bool) -> void:
	var text := Label3D.new()
	text.text = str(value)
	text.font_size = 88 if crit else 64
	text.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	text.position = pos + Vector3(0, 2.2, 0)
	text.modulate = Color(1.0, 0.55, 0.1) if crit else Color(1.0, 1.0, 1.0)
	add_child(text)
	var tween := create_tween()
	tween.tween_property(text, "position", text.position + Vector3(0, 1.5, 0), 0.55)
	tween.parallel().tween_property(text, "modulate:a", 0.0, 0.55)
	tween.tween_callback(text.queue_free)

func enemy_down(enemy: Node, pos: Vector3) -> void:
	var index := enemies.find(enemy)
	if index >= 0:
		enemies.remove_at(index)
		var bar = enemy_bars[index]
		enemy_bars.remove_at(index)
		bar.queue_free()
	kills += 1
	score += 100
	if score_label != null:
		score_label.text = "SCORE %d" % score
	if randf() < 0.45:
		var orb := MeshInstance3D.new()
		var sphere := SphereMesh.new()
		sphere.radius = 0.25
		sphere.height = 0.5
		orb.mesh = sphere
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(0.2, 1.0, 0.5)
		mat.emission = Color(0.1, 0.9, 0.3)
		mat.emission_energy_multiplier = 3.0
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		orb.material_override = mat
		orb.position = pos + Vector3(0, 0.6, 0)
		add_child(orb)
		loots.append(orb)
	if wave_label != null:
		wave_label.text = "EXPLORE - %d enemies remain" % enemies.size()
	if enemies.is_empty():
		running = false
		sfx("victory")
		_show_overlay("RUINS CLEARED", "Final score %d" % score)

func update_health(value: float) -> void:
	if health_bar != null:
		health_bar.value = value
	if health_label != null:
		health_label.text = "HEALTH %d" % int(value)

func _process(dt: float) -> void:
	if not running:
		return
	if debug_label != null:
		debug_label.text = "BTN: " + GameKit.last_touch
	var player = get_tree().get_first_node_in_group("player")
	if player == null:
		return
	var target: Vector3 = player.global_position
	var offset := Vector3(0, 11.0, 8.5)
	if cam_shake > 0.0:
		cam_shake -= dt
		offset += Vector3(randf_range(-1, 1), randf_range(-1, 1), 0.0) * cam_shake
	cam.position = target + offset
	cam.look_at(target + Vector3(0, 1.0, 0))
	for t in torches:
		var light = t["light"]
		var flame = t["flame"]
		var flicker := 2.4 + sin(Time.get_ticks_msec() * 0.006 + t["seed"]) * 0.5
		light.light_energy = flicker
		flame.scale = Vector3(1.0, 0.85 + flicker * 0.08, 1.0)
	var screen_size: Vector2 = get_viewport().size
	for i in range(enemies.size()):
		var enemy = enemies[i]
		var bar = enemy_bars[i]
		if not is_instance_valid(enemy) or enemy.hp <= 0.0:
			bar.visible = false
			continue
		var world: Vector3 = enemy.global_position + Vector3(0, 2.2, 0)
		var point: Vector2 = cam.unproject_position(world)
		var show_bar: bool = enemy.aggro or enemy.hp < enemy.max_hp
		bar.visible = show_bar and not cam.is_position_behind(world) and point.x > -60.0 and point.x < screen_size.x + 60.0
		bar.position = Vector2(point.x - 48.0, point.y - 7.0)
		bar.value = clampf(enemy.hp / enemy.max_hp * 100.0, 0.0, 100.0)
	for i in range(loots.size() - 1, -1, -1):
		var orb = loots[i]
		if not is_instance_valid(orb):
			loots.remove_at(i)
			continue
		orb.rotation.y += dt * 2.0
		orb.position.y = 0.6 + sin(Time.get_ticks_msec() * 0.003 + float(i)) * 0.15
		if orb.global_position.distance_to(target) < 1.6:
			sfx("victory")
			if player.has_method("take_damage"):
				player.hp = minf(player.max_hp, player.hp + 35.0)
				update_health(player.hp)
			score += 50
			if score_label != null:
				score_label.text = "SCORE %d" % score
			orb.queue_free()
			loots.remove_at(i)


func game_over() -> void:
	running = false
	sfx("death")
	_show_overlay("YOU DIED", "Score %d  -  %d slain" % [score, kills])

func _show_overlay(title: String, subtitle: String) -> void:
	get_tree().call_group("touch", "hide")
	overlay = CanvasLayer.new()
	add_child(overlay)
	var dim := ColorRect.new()
	dim.color = Color(0.0, 0.0, 0.0, 0.8)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.add_child(center)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 24)
	center.add_child(box)
	var main := Label.new()
	main.text = title
	main.add_theme_font_size_override("font_size", 72)
	main.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(main)
	var sub := Label.new()
	sub.text = subtitle
	sub.add_theme_font_size_override("font_size", 30)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(sub)
	var button := Button.new()
	button.text = "TAP TO RESTART"
	button.custom_minimum_size = Vector2(520, 110)
	button.add_theme_font_size_override("font_size", 36)
	button.pressed.connect(_restart)
	box.add_child(button)

func _restart() -> void:
	get_tree().change_scene_to_file("res://Main.tscn")

func _unhandled_input(event: InputEvent) -> void:
	if running:
		return
	if event is InputEventScreenTouch and event.pressed:
		_restart()
	elif event is InputEventMouseButton and event.pressed:
		_restart()
	elif event is InputEventKey and event.pressed:
		_restart()
