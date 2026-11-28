extends Node3D

var kills := 0
var label: Label
var health_bar: ProgressBar
var health_label: Label
var overlay: CanvasLayer
var enemies: Array = []
var enemy_bars: Array[ProgressBar] = []
var fireflies: Array = []

func _ready() -> void:
	GameKit.setup_input()
	add_to_group("game")
	GameKit.environment(self, "res://Art/HDRIs/kiara_9_dusk_1k.hdr", Color(0.36, 0.35, 0.42), 0.008)
	var stone := GameKit.material(
		"res://Art/Textures/ConcreteMoss/concrete_moss_diff_1k.jpg",
		"res://Art/Textures/ConcreteMoss/concrete_moss_nor_gl_1k.jpg", 0.16)
	var gold := GameKit.color_material(Color(1.0, 0.72, 0.2), 0.6)
	var grass := GameKit.material(
		"res://Art/Textures/GrassRock/aerial_grass_rock_diff_1k.jpg",
		"res://Art/Textures/GrassRock/aerial_grass_rock_nor_gl_1k.jpg", 0.12)
	GameKit.ground(self, grass, 120.0)
	GameKit.solid_box(self, Vector3(0, 3, -55), Vector3(110, 6, 2), stone)
	GameKit.solid_box(self, Vector3(0, 3, 55), Vector3(110, 6, 2), stone)
	GameKit.solid_box(self, Vector3(-55, 3, 0), Vector3(2, 6, 110), stone)
	GameKit.solid_box(self, Vector3(55, 3, 0), Vector3(2, 6, 110), stone)
	for i in range(16):
		var angle := float(i) / 16.0 * TAU
		var wall := GameKit.solid_box(self, Vector3(sin(angle) * 22.0, 2.0, cos(angle) * 22.0), Vector3(9.5, 4.0, 1.2), stone)
		wall.rotation.y = angle + PI / 2.0
	GameKit.decoration(self, Vector3(0, 1.5, 14.0), Vector3(2, 3, 2), gold)
	var glow := OmniLight3D.new()
	glow.position = Vector3(0, 3.0, 14.0)
	glow.light_color = Color(1.0, 0.7, 0.25)
	glow.light_energy = 3.0
	glow.omni_range = 14.0
	add_child(glow)
	var props := [
		"TreeHigh001", "TreeHigh002", "TreeMed001", "TreeMed002", "TreeMed003",
		"TreeLow001", "TreeLow002", "Bush001", "Bush002", "Rock001", "Rock002",
		"Grass001", "Grass002", "Reed001", "Cliff001", "Cliff002"
	]
	for i in range(60):
		var packed: PackedScene = load("res://Models/" + props[i % props.size()] + ".glb")
		var prop := packed.instantiate()
		var angle := randf() * TAU
		var radius := 13.0 + randf() * 38.0
		var s := randf_range(1.2, 2.6)
		var body := StaticBody3D.new()
		var shape := CollisionShape3D.new()
		var bshape := BoxShape3D.new()
		bshape.size = Vector3(1.2 * s, 3.0 * s, 1.2 * s)
		shape.shape = bshape
		body.add_child(shape)
		prop.scale = Vector3(s, s, s)
		prop.rotation.y = randf() * TAU
		body.add_child(prop)
		body.position = Vector3(sin(angle) * radius, 0.0, cos(angle) * radius)
		add_child(body)
	var ambience := AudioStreamPlayer.new()
	ambience.stream = load("res://Audio/ambience.wav")
	ambience.volume_db = -16.0
	ambience.autoplay = true
	add_child(ambience)
	_build_fireflies()
	var player := CharacterBody3D.new()
	player.set_script(load("res://Scripts/ActionPlayer.gd"))
	player.position = Vector3(0, 1.0, -12.0)
	add_child(player)
	var cam := Camera3D.new()
	cam.current = true
	add_child(cam)
	var canvas := CanvasLayer.new()
	add_child(canvas)
	label = GameKit.hud(canvas, "OBJECTIVE - clear the courtyard (0/6)")
	var hint := GameKit.hud(canvas, "WASD move  /  mouse look  /  J attack  /  K dodge")
	hint.position = Vector2(24, 56)
	health_label = GameKit.hud(canvas, "HEALTH")
	health_label.position = Vector2(24, 88)
	health_bar = ProgressBar.new()
	health_bar.max_value = 100.0
	health_bar.value = 100.0
	health_bar.custom_minimum_size = Vector2(360, 36)
	health_bar.position = Vector2(24, 122)
	_style_bar(health_bar, Color(0.2, 0.85, 0.32))
	canvas.add_child(health_bar)
	for i in range(6):
		var angle := float(i) / 6.0 * TAU
		var enemy := CharacterBody3D.new()
		enemy.set_script(load("res://Scripts/ActionEnemy.gd"))
		enemy.position = Vector3(sin(angle) * 9.0, 1.0, cos(angle) * 9.0 + 2.0)
		add_child(enemy)
		enemies.append(enemy)
		var bar := ProgressBar.new()
		bar.max_value = 100.0
		bar.value = 100.0
		bar.custom_minimum_size = Vector2(96, 14)
		_style_bar(bar, Color(0.9, 0.22, 0.16))
		canvas.add_child(bar)
		enemy_bars.append(bar)

func _style_bar(bar: ProgressBar, color: Color) -> void:
	var fill := StyleBoxFlat.new()
	fill.bg_color = color
	bar.add_theme_stylebox_override("fill", fill)
	var background := StyleBoxFlat.new()
	background.bg_color = Color(0.05, 0.05, 0.07, 0.85)
	bar.add_theme_stylebox_override("background", background)

func _build_fireflies() -> void:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(1.0, 0.95, 0.45)
	mat.emission = Color(1.0, 0.85, 0.3)
	mat.emission_energy_multiplier = 2.0
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	for i in range(18):
		var dot := MeshInstance3D.new()
		var sphere := SphereMesh.new()
		sphere.radius = 0.06
		sphere.height = 0.12
		dot.mesh = sphere
		dot.material_override = mat
		var angle := randf() * TAU
		var radius := 6.0 + randf() * 22.0
		dot.position = Vector3(sin(angle) * radius, randf_range(0.8, 4.0), cos(angle) * radius)
		add_child(dot)
		fireflies.append(dot)

func sfx(name: String) -> void:
	var path: String = "res://Audio/" + name + ".wav"
	if not FileAccess.file_exists(path):
		return
	var player := AudioStreamPlayer.new()
	player.stream = load(path)
	player.volume_db = -8.0
	add_child(player)
	player.play()
	player.finished.connect(player.queue_free)

func _process(dt: float) -> void:
	for i in range(fireflies.size()):
		var dot = fireflies[i]
		if is_instance_valid(dot):
			dot.position.y += sin(Time.get_ticks_msec() * 0.001 + float(i)) * dt * 0.35
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var screen_size: Vector2 = get_viewport().size
	for i in range(enemies.size()):
		var enemy = enemies[i]
		var bar = enemy_bars[i]
		if not is_instance_valid(enemy) or enemy.hp <= 0.0:
			bar.visible = false
			continue
		var world_point: Vector3 = enemy.global_position + Vector3(0, 2.2, 0)
		var point: Vector2 = cam.unproject_position(world_point)
		bar.visible = not cam.is_position_behind(world_point) and point.x > -60.0 and point.x < screen_size.x + 60.0
		bar.position = Vector2(point.x - 48.0, point.y - 7.0)
		bar.value = clampf(enemy.hp / enemy.max_hp * 100.0, 0.0, 100.0)

func update_health(value: float) -> void:
	if health_bar != null:
		health_bar.value = value
		if health_label != null:
			health_label.text = "HEALTH  %d" % int(value)

func register_kill() -> void:
	kills += 1
	if label != null:
		label.text = "OBJECTIVE - clear the courtyard (%d/6)" % kills
	if kills >= 6:
		sfx("victory")
		_show_overlay("VICTORY", "The forest is clear")

func game_over() -> void:
	sfx("death")
	_show_overlay("GAME OVER", "The guardians defeated you")

func _show_overlay(title: String, subtitle: String) -> void:
	overlay = CanvasLayer.new()
	add_child(overlay)
	var dim := ColorRect.new()
	dim.color = Color(0.0, 0.0, 0.0, 0.75)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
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
	sub.add_theme_font_size_override("font_size", 28)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(sub)
	var button := Button.new()
	button.text = "RESTART"
	button.custom_minimum_size = Vector2(320, 80)
	button.add_theme_font_size_override("font_size", 30)
	button.pressed.connect(func(): get_tree().change_scene_to_file("res://Main.tscn"))
	box.add_child(button)
