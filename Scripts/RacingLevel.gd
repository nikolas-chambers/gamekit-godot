extends Node3D

var vehicle: RigidBody3D
var camera: Camera3D
var checkpoints: Array[Vector3] = []
var next_index := 0
var label: Label
var started := false

func _ready() -> void:
	GameKit.setup_input()
	add_to_group("game")
	GameKit.environment(self, "res://Art/HDRIs/spruit_sunrise_1k.hdr", Color(0.44, 0.48, 0.56), 0.006)
	var road := GameKit.material(
		"res://Art/Textures/Pavement/concrete_pavement_02_diff_1k.jpg",
		"res://Art/Textures/Pavement/concrete_pavement_02_nor_gl_1k.jpg", 0.28)
	var grass := GameKit.material(
		"res://Art/Textures/GrassRock/aerial_grass_rock_diff_1k.jpg",
		"res://Art/Textures/GrassRock/aerial_grass_rock_nor_gl_1k.jpg", 0.12)
	var blue := GameKit.color_material(Color(0.12, 0.34, 0.78), 0.75)
	GameKit.ground(self, grass, 220.0)
	for i in range(8):
		var a := float(i) / 8.0 * TAU
		var pos := Vector3(sin(a) * 38.0, 0.05, cos(a) * 38.0)
		checkpoints.append(pos)
		GameKit.decoration(self, pos, Vector3(9, 0.1, 3), road)
	vehicle = RigidBody3D.new()
	vehicle.set_script(load("res://Scripts/RacingVehicle.gd"))
	vehicle.position = Vector3(0, 1.0, -38.0)
	var mesh := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(1.8, 0.8, 3.4)
	mesh.mesh = box
	mesh.material_override = blue
	vehicle.add_child(mesh)
	var shape := CollisionShape3D.new()
	var bshape := BoxShape3D.new()
	bshape.size = Vector3(1.8, 0.8, 3.4)
	shape.shape = bshape
	vehicle.add_child(shape)
	add_child(vehicle)
	camera = Camera3D.new()
	camera.current = true
	add_child(camera)
	var canvas := CanvasLayer.new()
	add_child(canvas)
	label = GameKit.hud(canvas, "OBJECTIVE - complete 8 checkpoints (0/8)")
	started = true

func _process(_dt: float) -> void:
	if not started or vehicle == null or camera == null:
		return
	var fwd := -vehicle.transform.basis.z.normalized()
	camera.position = vehicle.position + Vector3(0, 3.2, 0) - fwd * 7.0
	camera.look_at(vehicle.position + Vector3(0, 0.8, 0))
	if next_index >= checkpoints.size():
		return
	if vehicle.position.distance_to(checkpoints[next_index]) < 7.0:
		next_index += 1
		if label != null:
			label.text = "OBJECTIVE - complete 8 checkpoints (%d/8)" % next_index
		if next_index >= checkpoints.size() and label != null:
			label.text = "LAP COMPLETE"
