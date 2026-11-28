extends Node3D

var kills := 0
var label: Label

func _ready() -> void:
	GameKit.setup_input()
	add_to_group("game")
	GameKit.environment(self, "res://Art/HDRIs/kiara_9_dusk_1k.hdr", Color(0.34, 0.32, 0.38), 0.01)
	var stone := GameKit.material(
		"res://Art/Textures/ConcreteMoss/concrete_moss_diff_1k.jpg",
		"res://Art/Textures/ConcreteMoss/concrete_moss_nor_gl_1k.jpg", 0.16)
	var grass := GameKit.material(
		"res://Art/Textures/GrassRock/aerial_grass_rock_diff_1k.jpg",
		"res://Art/Textures/GrassRock/aerial_grass_rock_nor_gl_1k.jpg", 0.12)
	var red := GameKit.color_material(Color(0.72, 0.16, 0.12), 0.3)
	GameKit.ground(self, grass, 80.0)
	for i in range(-3, 4):
		var z := 3.0 if i % 2 == 0 else -3.0
		GameKit.solid_box(self, Vector3(i * 5.0, 1.5, z), Vector3(2, 3, 2), stone)
	var player := CharacterBody3D.new()
	player.set_script(load("res://Scripts/FpsPlayer.gd"))
	player.position = Vector3(0, 1.0, -14.0)
	add_child(player)
	for i in range(6):
		var a := float(i) / 6.0 * TAU
		var target := StaticBody3D.new()
		target.set_script(load("res://Scripts/FpsTarget.gd"))
		target.position = Vector3(sin(a) * 11.0, 1.0, cos(a) * 11.0)
		var path: String = "res://Models/minion-a01.glb" if i % 2 == 0 else "res://Models/minion-b01.glb"
		var packed: PackedScene = load(path)
		var model := packed.instantiate()
		model.scale = Vector3(2.2, 2.2, 2.2)
		model.position = Vector3(0, -0.75, 0)
		target.add_child(model)
		var shape := CollisionShape3D.new()
		var cshape := CapsuleShape3D.new()
		cshape.radius = 0.5
		cshape.height = 1.8
		shape.shape = cshape
		target.add_child(shape)
		add_child(target)
	var canvas := CanvasLayer.new()
	add_child(canvas)
	label = GameKit.hud(canvas, "OBJECTIVE - clear the arena (0/6)")
	GameKit.hud(canvas, "WASD move  /  mouse aim  /  left click fire  /  shift sprint").position = Vector2(24, 56)

func register_kill() -> void:
	kills += 1
	if label != null:
		label.text = "OBJECTIVE - clear the arena (%d/6)" % kills
	if kills >= 6 and label != null:
		label.text = "ARENA CLEARED"
