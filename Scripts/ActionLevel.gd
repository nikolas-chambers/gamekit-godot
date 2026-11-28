extends Node3D

var kills := 0
var label: Label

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
	GameKit.decoration(self, Vector3(0, 1.5, 14.0), Vector3(2, 3, 2), gold)
	var player := CharacterBody3D.new()
	player.set_script(load("res://Scripts/ActionPlayer.gd"))
	player.position = Vector3(0, 1.0, -12.0)
	add_child(player)
	var cam := Camera3D.new()
	cam.current = true
	add_child(cam)
	for i in range(6):
		var a := float(i) / 6.0 * TAU
		var enemy := CharacterBody3D.new()
		enemy.set_script(load("res://Scripts/ActionEnemy.gd"))
		enemy.position = Vector3(sin(a) * 9.0, 1.0, cos(a) * 9.0 + 2.0)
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
	GameKit.hud(canvas, "WASD move  /  mouse look  /  J attack  /  K dodge").position = Vector2(24, 56)

func register_kill() -> void:
	kills += 1
	if label != null:
		label.text = "OBJECTIVE - clear the courtyard (%d/6)" % kills
	if kills >= 6 and label != null:
		label.text = "COURTYARD CLEARED"
