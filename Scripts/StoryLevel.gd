extends Node3D

@export var mode: String = "knight"

var cam: Camera3D
var player: CharacterBody3D
var objective: Label
var gold_label: Label
var health_bar: ProgressBar
var overlay: CanvasLayer
var quest := 0
var gold := 0
var fragments := 0
var rats := 0
var lamb_found := false
var boss: Node3D
var cam_shake := 0.0
var running := true
var bell: MeshInstance3D
var lamb: Node3D
var pickups: Array = []

func _ready() -> void:
	GameKit.setup_input()
	GameKit.load_settings()
	GameKit.quality(self)
	add_to_group("game")
	_build_environment()
	_build_village()
	_build_road()
	_build_npcs()
	_build_player()
	_build_hud()
	_update_objective()

func _build_environment() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.045, 0.05, 0.07)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.16, 0.2, 0.26)
	env.ambient_light_energy = 0.7
	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_EXPONENTIAL
	env.fog_light_color = Color(0.04, 0.05, 0.07)
	env.fog_density = 0.02
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.glow_enabled = true
	env.glow_intensity = 0.9
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var moon := DirectionalLight3D.new()
	moon.light_energy = 0.5
	moon.light_color = Color(0.55, 0.65, 0.9)
	moon.rotation_degrees = Vector3(-60, 20, 0)
	moon.shadow_enabled = true
	add_child(moon)
	var ground_body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(120, 2, 160)
	shape.shape = box
	ground_body.add_child(shape)
	ground_body.position = Vector3(0, -1.05, -20)
	add_child(ground_body)
	var stone := GameKit.material(
		"res://Art/Textures/Cobble06/cobblestone_floor_06_diff_2k.jpg",
		"res://Art/Textures/Cobble06/cobblestone_floor_06_nor_gl_2k.jpg", 0.18)
	stone.albedo_color = Color(0.5, 0.52, 0.56)
	var ground := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(120, 160)
	ground.mesh = plane
	ground.material_override = stone
	ground.position = Vector3(0, 0, -20)
	add_child(ground)
	var dirge := AudioStreamPlayer.new()
	var stream: AudioStreamWAV = load("res://Audio/dungeon_ambience.wav")
	stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
	stream.loop_end = int(stream.data.size() / 2) - 1
	dirge.stream = stream
	dirge.volume_db = linear_to_db(maxf(GameKit.music_volume, 0.001)) - 12.0
	dirge.autoplay = true
	add_child(dirge)

func _box(pos: Vector3, size: Vector3, mat: Material, solid: bool) -> void:
	var mesh := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	mesh.mesh = box
	mesh.material_override = mat
	mesh.position = pos
	add_child(mesh)
	if solid:
		var body := StaticBody3D.new()
		var shape := CollisionShape3D.new()
		var cshape := BoxShape3D.new()
		cshape.size = size
		shape.shape = cshape
		body.add_child(shape)
		body.position = pos
		add_child(body)

func _build_village() -> void:
	var stone := GameKit.color_material(Color(0.16, 0.17, 0.19), 0.3)
	var wood := GameKit.color_material(Color(0.2, 0.13, 0.1), 0.2)
	for i in range(6):
		var angle := float(i) / 6.0 * TAU
		var pos := Vector3(sin(angle) * 16.0, 1.6, cos(angle) * 16.0 + 20.0)
		_box(pos, Vector3(6, 3.2, 6), stone, true)
		_box(pos + Vector3(0, 2.2, 0), Vector3(7, 0.4, 7), wood, false)
	bell = MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = 0.7
	sphere.height = 1.2
	bell.mesh = sphere
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.5, 0.5, 0.52)
	mat.metallic = 0.7
	mat.roughness = 0.35
	bell.material_override = mat
	bell.position = Vector3(0, 1.4, 20)
	add_child(bell)
	for i in range(4):
		var angle := float(i) / 4.0 * TAU
		var pos := Vector3(sin(angle) * 22.0, 1.4, cos(angle) * 22.0 + 20.0)
		var torch: Node3D = load("res://Assets/Packs/kaykit-dungeon-remastered/torch_lit.glb").instantiate()
		torch.position = pos
		add_child(torch)
		var light := OmniLight3D.new()
		light.position = pos + Vector3(0, 1.0, 0)
		light.light_color = Color(1.0, 0.55, 0.2)
		light.light_energy = 2.4
		light.omni_range = 14.0
		add_child(light)

func _build_road() -> void:
	var crystal_mat := StandardMaterial3D.new()
	crystal_mat.albedo_color = Color(0.45, 0.8, 1.0)
	crystal_mat.emission = Color(0.3, 0.7, 1.0)
	crystal_mat.emission_energy_multiplier = 3.0
	crystal_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var stone := GameKit.color_material(Color(0.12, 0.12, 0.15), 0.4)
	for i in range(3):
		var z := -10.0 - float(i) * 18.0
		var x := -10.0 if i % 2 == 0 else 10.0
		_box(Vector3(x, 1.6, z + 3), Vector3(1, 3.2, 1), stone, true)
		_box(Vector3(x, 1.6, z - 3), Vector3(1, 3.2, 1), stone, true)
		_box(Vector3(x, 3.2, z), Vector3(1, 0.4, 7), stone, false)
		var crystal := MeshInstance3D.new()
		var oct := SphereMesh.new()
		oct.radius = 0.4
		oct.height = 0.8
		crystal.mesh = oct
		crystal.material_override = crystal_mat
		crystal.position = Vector3(x, 1.4, z)
		add_child(crystal)
		pickups.append(crystal)
		for j in range(2):
			var enemy := CharacterBody3D.new()
			enemy.set_script(load("res://Scripts/ActionEnemy.gd"))
			enemy.position = Vector3(x + randf_range(-4, 4), 1.0, z + randf_range(-4, 4))
			add_child(enemy)
	# mill and lamb
	_box(Vector3(14, 2.0, -44), Vector3(7, 4, 7), stone, true)
	lamb = Node3D.new()
	var body := MeshInstance3D.new()
	var cap := CapsuleMesh.new()
	cap.radius = 0.35
	cap.height = 1.0
	body.mesh = cap
	var wool := GameKit.color_material(Color(0.85, 0.84, 0.78), 0.1)
	body.material_override = wool
	lamb.add_child(body)
	lamb.position = Vector3(18, 0.5, -48)
	add_child(lamb)

func _make_npc(name: String, kind: String, pos: Vector3) -> void:
	var npc := StaticBody3D.new()
	npc.set_script(load("res://Scripts/Npc.gd"))
	npc.position = pos
	npc.set("display_name", name)
	npc.set("kind", kind)
	add_child(npc)

func _build_npcs() -> void:
	_make_npc("ELDER MARA", "giver", Vector3(-4, 0, 18))
	_make_npc("SILENT SHEPHERD", "hollow", Vector3(12, 0, -44))
	_make_npc("WARDEN OF THE HUSH", "turnin", Vector3(0, 0, -62))
	for i in range(3):
		_make_npc("HOLLOW VILLAGER", "hollow", Vector3(-12 + i * 4, 0, 24 + randf_range(-4, 4)))

func _build_player() -> void:
	player = CharacterBody3D.new()
	if mode == "gunner":
		player.set_script(load("res://Scripts/FpsPlayer.gd"))
	elif mode == "caster":
		player.set_script(load("res://Scripts/CasterPlayer.gd"))
	else:
		player.set_script(load("res://Scripts/ActionPlayer.gd"))
	player.position = Vector3(0, 1, 12)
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
	objective = GameKit.hud(canvas, "")
	gold_label = GameKit.hud(canvas, "GOLD 0")
	gold_label.position = Vector2(24, 56)
	health_bar = ProgressBar.new()
	health_bar.max_value = 200.0
	health_bar.value = 200.0
	health_bar.custom_minimum_size = Vector2(360, 34)
	health_bar.position = Vector2(24, 96)
	var fill := StyleBoxFlat.new()
	fill.bg_color = Color(0.6, 0.1, 0.12)
	health_bar.add_theme_stylebox_override("fill", fill)
	canvas.add_child(health_bar)
	var hint := GameKit.hud(canvas, "L-STICK move  /  R-STICK look  /  2 interact  /  L light  /  R heavy")
	hint.position = Vector2(24, 140)

func _update_objective() -> void:
	if objective == null:
		return
	objective.text = [
		"RING THE CRACKED BELL IN THE SQUARE",
		"REMEMBER THE THREE FRAGMENTS ALONG THE ROAD (%d/3)" % fragments,
		"FIND THE LAMB BEHIND THE MILL",
		"FACE THE WARDEN AT THE SEALED GATE",
		"DAWN RETURNS. NO ONE REMEMBERS YOUR NAME."
	][quest]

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
	text.font_size = 80 if crit else 60
	text.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	text.position = pos + Vector3(0, 2.0, 0)
	text.modulate = Color(1.0, 0.5, 0.1) if crit else Color(1, 1, 1)
	add_child(text)
	var tween := create_tween()
	tween.tween_property(text, "position", text.position + Vector3(0, 1.5, 0), 0.55)
	tween.parallel().tween_property(text, "modulate:a", 0.0, 0.55)
	tween.tween_callback(text.queue_free)

func enemy_down(enemy: Node, pos: Vector3) -> void:
	if boss != null and enemy == boss:
		gold += 250
		quest = 4
		_update_objective()
		sfx("victory")
		_show_ending()
		return
	if rats > 0:
		rats -= 1
		if rats == 0:
			_update_objective()

func _reward(amount: int) -> void:
	gold += amount
	if gold_label != null:
		gold_label.text = "GOLD %d" % gold
	sfx("victory")

func _show_ending() -> void:
	running = false
	var layer := CanvasLayer.new()
	add_child(layer)
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.9)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(center)
	var box := VBoxContainer.new()
	center.add_child(box)
	var title := Label.new()
	title.text = "DAWN, AND NO NAME"
	title.add_theme_font_size_override("font_size", 64)
	box.add_child(title)
	var body := Label.new()
	body.text = "The bell rings. Hollowmoor wakes. They walk past you without seeing. Only the lamb sleeps at your boots."
	body.custom_minimum_size = Vector2(760, 0)
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(body)
	var button := Button.new()
	button.text = "RETURN TO MENU"
	button.pressed.connect(func(): get_tree().change_scene_to_file("res://Main.tscn"))
	box.add_child(button)

func game_over() -> void:
	running = false
	sfx("death")
	_show_ending()

func _near(pos: Vector3, distance: float) -> bool:
	return player != null and player.global_position.distance_to(pos) < distance

func _process(dt: float) -> void:
	if not running or player == null or cam == null:
		return
	if mode == "knight":
		var offset := Vector3(0, 13.0, 10.0)
		if cam_shake > 0.0:
			cam_shake -= dt
			offset += Vector3(randf_range(-1, 1), randf_range(-1, 1), 0) * cam_shake
		cam.position = player.global_position + offset
		cam.look_at(player.global_position + Vector3(0, 1.0, 0))
	if Input.is_action_just_pressed("interact") or GameKit.consume_touch("interact"):
		_interact()
	if quest == 1:
		for i in range(pickups.size()):
			var crystal = pickups[i]
			if is_instance_valid(crystal) and crystal.visible and _near(crystal.global_position, 2.0):
				crystal.visible = false
				fragments += 1
				sfx("victory")
				_update_objective()

func _interact() -> void:
	var npcs := get_tree().get_nodes_in_group("npc")
	if quest == 0 and _near(bell.global_position, 3.0):
		sfx("victory")
		rats = 4
		for i in range(4):
			var enemy := CharacterBody3D.new()
			enemy.set_script(load("res://Scripts/ActionEnemy.gd"))
			enemy.position = Vector3(randf_range(-8, 8), 1.0, 16.0 + randf_range(-6, 6))
			add_child(enemy)
		objective.text = "THE HUSH ANSWERS - KILL THE RATS"
		return
	for npc in npcs:
		if not _near(npc.global_position, 3.5):
			continue
		var kind: String = npc.get("kind")
		if kind == "giver":
			if quest == 0 and rats == 0:
				_reward(100)
				quest = 1
				_update_objective()
			elif quest == 1 and fragments >= 3:
				_reward(150)
				quest = 2
				_update_objective()
			else:
				sfx("hurt")
		elif kind == "hollow":
			if quest == 2 and npc.get("display_name") == "SILENT SHEPHERD" and lamb_found:
				_reward(80)
				quest = 3
				_update_objective()
			else:
				sfx("hurt")
		elif kind == "turnin" and quest == 3:
			boss = CharacterBody3D.new()
			boss.set_script(load("res://Scripts/ActionEnemy.gd"))
			boss.position = Vector3(0, 1.0, -56.0)
			add_child(boss)
			boss.configure(6.0, 2.0)
			quest = 4
			objective.text = "THE WARDEN WEARS YOUR OLD ARMOR"
			return
	if quest == 2 and is_instance_valid(lamb) and _near(lamb.global_position, 3.0):
		lamb_found = true
		objective.text = "RETURN THE LAMB TO THE SILENT SHEPHERD"
