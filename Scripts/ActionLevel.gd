extends Node3D

var kills := 0
var label: Label
var health_bar: ProgressBar
var overlay: CanvasLayer

func _ready() -> void:
	GameKit.setup_input()
	add_to_group("game")
	GameKit.environment(self, "res://Art/HDRIs/kiara_9_dusk_1k.hdr", Color(0.36, 0.35, 0.42), 0.008)
	var stone := GameKit.material(
		"res://Art/Textures/ConcreteMoss/concrete_moss_diff_1k.jpg",
		"res://Art/Textures/ConcreteMoss/concrete_moss_nor_gl_1k.jpg", 0.16)
	var gold := GameKit.color_material(Color(1.0, 0.72, 0.2), 0.6)
	var red := GameKit.color_material(Color(0.72, 0.16, 0.12), 0.3)
	GameKit.ground(self, stone, 80.0)
	for i in range(-2, 3):
		GameKit.solid_box(self, Vector3(i * 7.0, 2.0, 10.0), Vector3(1.5, 4.0, 1.5), stone)
	var shrine := GameKit.decoration(self, Vector3(0, 1.5, 14.0), Vector3(2, 3, 2), gold)
	var glow := OmniLight3D.new()
	glow.position = Vector3(0, 3.0, 14.0)
	glow.light_color = Color(1.0, 0.7, 0.25)
	glow.light_energy = 3.0
	glow.omni_range = 14.0
	add_child(glow)
	var props := ["Bush001", "Grass001", "Cliff001", "Rock001"]
	for i in range(16):
		var packed: PackedScene = load("res://Models/" + props[i % props.size()] + ".glb")
		var prop := packed.instantiate()
		var angle := float(i) / 16.0 * TAU
		var radius := 16.0 + float(i % 4) * 3.0
		prop.position = Vector3(sin(angle) * radius, 0.0, cos(angle) * radius)
		prop.scale = Vector3(1.6, 1.6, 1.6)
		prop.rotation.y = angle
		add_child(prop)
	var player := CharacterBody3D.new()
	player.set_script(load("res://Scripts/ActionPlayer.gd"))
	player.position = Vector3(0, 1.0, -12.0)
	add_child(player)
	var cam := Camera3D.new()
	cam.current = true
	add_child(cam)
	for i in range(6):
		var angle := float(i) / 6.0 * TAU
		var enemy := CharacterBody3D.new()
		enemy.set_script(load("res://Scripts/ActionEnemy.gd"))
		enemy.position = Vector3(sin(angle) * 9.0, 1.0, cos(angle) * 9.0 + 2.0)
		var mesh := MeshInstance3D.new()
		var cap := CapsuleMesh.new()
		cap.radius = 0.4
		cap.height = 1.8
		mesh.mesh = cap
		mesh.material_override = red
		enemy.add_child(mesh)
		add_child(enemy)
	var canvas := CanvasLayer.new()
	add_child(canvas)
	label = GameKit.hud(canvas, "OBJECTIVE - clear the courtyard (0/6)")
	var hint := GameKit.hud(canvas, "WASD move  /  mouse look  /  J attack  /  K dodge")
	hint.position = Vector2(24, 56)
	health_bar = ProgressBar.new()
	health_bar.max_value = 100.0
	health_bar.value = 100.0
	health_bar.custom_minimum_size = Vector2(320, 28)
	health_bar.position = Vector2(24, 96)
	canvas.add_child(health_bar)

func update_health(value: float) -> void:
	if health_bar != null:
		health_bar.value = value

func register_kill() -> void:
	kills += 1
	if label != null:
		label.text = "OBJECTIVE - clear the courtyard (%d/6)" % kills
	if kills >= 6:
		_show_overlay("VICTORY", "The courtyard is clear")

func game_over() -> void:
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
