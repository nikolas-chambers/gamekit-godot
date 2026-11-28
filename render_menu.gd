extends SceneTree

func _initialize() -> void:
	root.size = Vector2i(960, 640)
	var world := Node3D.new()
	root.add_child(world)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.04, 0.03, 0.05)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.2, 0.18, 0.22)
	env.ambient_light_energy = 0.6
	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_EXPONENTIAL
	env.fog_light_color = Color(0.05, 0.035, 0.05)
	env.fog_density = 0.02
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.glow_enabled = true
	env.glow_intensity = 0.8
	var we := WorldEnvironment.new()
	we.environment = env
	world.add_child(we)
	var floor_path := "res://Assets/Packs/kaykit-dungeon-remastered/floor_dirt_large.glb"
	for x in range(-8, 9, 4):
		for z in range(-8, 9, 4):
			var tile: Node3D = load(floor_path).instantiate()
			tile.position = Vector3(float(x), 0.0, float(z))
			world.add_child(tile)
	var wall_path := "res://Assets/Packs/kaykit-dungeon-remastered/wall.glb"
	for x in range(-8, 9, 4):
		var wall: Node3D = load(wall_path).instantiate()
		wall.position = Vector3(float(x), 2.0, -10.0)
		world.add_child(wall)
	for x in [-9.0, 9.0]:
		var wall2: Node3D = load(wall_path).instantiate()
		wall2.position = Vector3(x, 2.0, 0.0)
		wall2.rotation.y = PI / 2.0
		world.add_child(wall2)
	for pos in [Vector3(-6, 1.2, -6), Vector3(6, 1.2, -6)]:
		var torch: Node3D = load("res://Assets/Packs/kaykit-dungeon-remastered/torch_lit.glb").instantiate()
		torch.position = pos
		world.add_child(torch)
		var light := OmniLight3D.new()
		light.position = pos + Vector3(0, 1.0, 0)
		light.light_color = Color(1.0, 0.45, 0.12)
		light.light_energy = 3.2
		light.omni_range = 16.0
		world.add_child(light)
	var knight: Node3D = load("res://Models/knight.glb").instantiate()
	knight.position = Vector3(2.5, 0.0, 1.5)
	knight.scale = Vector3(0.62, 0.62, 0.62)
	knight.rotation.y = -0.5
	world.add_child(knight)
	var sword: Node3D = load("res://Models/sword_1handed.glb").instantiate()
	var hand := knight.find_child("handslot_r", true, false)
	if hand != null:
		hand.add_child(sword)
	var camera := Camera3D.new()
	camera.fov = 50.0
	camera.look_at_from_position(Vector3(8.0, 5.5, 9.0), Vector3(1.0, 1.3, -0.5), Vector3.UP)
	world.add_child(camera)
	camera.current = true
	var fill := DirectionalLight3D.new()
	fill.light_energy = 0.8
	fill.light_color = Color(0.6, 0.7, 1.0)
	fill.rotation_degrees = Vector3(-55, 30, 0)
	world.add_child(fill)
	await process_frame
	await process_frame
	await process_frame
	var image: Image = root.get_texture().get_image()
	image.save_png("res://Art/menu_knight.png")
	print("saved menu image")
	quit()
