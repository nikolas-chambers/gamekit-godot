extends Node3D

@export var mode: String = "arpg"

var cam: Camera3D
var player: CharacterBody3D
var label: Label
var gold_label: Label
var health_bar: ProgressBar
var dialogue: CanvasLayer
var overlay: CanvasLayer
var quest_state := 0
var kills := 0
var gold := 0
const KILL_TARGET := 8
const REWARD := 150
var cam_shake := 0.0
var running := true
var door: StaticBody3D
var gate_open := false
var gate_quest := 0
var remote_player: Node3D
var remote_nodes: Dictionary = {}
var torches: Array = []
var loots: Array = []
var motes: Array = []

func _ready() -> void:
	GameKit.setup_input()
	add_to_group("zone")
	add_to_group("game")
	GameKit.quality(self)
	_build_environment()
	_build_ground()
	_build_walls()
	_build_props()
	_build_lights()
	_build_npcs()
	_build_player()
	_build_polish()
	_build_hud()
	if Net.active:
		_build_remote_player()
	spawn_enemies()
	PlayMusic()

func _build_environment() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.035, 0.025, 0.035)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.18, 0.16, 0.2)
	env.ambient_light_energy = 0.5
	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_EXPONENTIAL
	env.fog_light_color = Color(0.05, 0.035, 0.045)
	env.fog_density = 0.018
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.glow_enabled = true
	env.glow_intensity = 0.7
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)

func _load(path: String) -> Node:
	var packed: PackedScene = load(path)
	return packed.instantiate()

func _instance(path: String, pos: Vector3, rotation_y: float, scale: float) -> Node3D:
	var node: Node3D = _load(path)
	node.position = pos
	node.rotation.y = rotation_y
	node.scale = Vector3(scale, scale, scale)
	add_child(node)
	return node

func _build_ground() -> void:
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(100, 2, 120)
	shape.shape = box
	body.add_child(shape)
	body.position = Vector3(0, -1.05, -6)
	add_child(body)
	var floor_path := "res://Assets/Packs/kaykit-dungeon-remastered/floor_dirt_large.glb"
	for x in range(-12, 13, 4):
		for z in range(-32, 45, 4):
			_instance(floor_path, Vector3(float(x), 0.0, float(z)), 0.0, 1.0)

func _wall_collision(pos: Vector3, rot: float, width: float = 4.0) -> void:
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(width, 4.0, 1.0)
	shape.shape = box
	body.add_child(shape)
	body.position = pos
	body.rotation.y = rot
	add_child(body)

func _build_walls() -> void:
	var wall_path := "res://Assets/Packs/kaykit-dungeon-remastered/wall.glb"
	for z in range(-28, 25, 4):
		for side in [-1, 1]:
			var pos := Vector3(float(side) * 10.0, 2.0, float(z))
			_instance(wall_path, Vector3(pos.x, 0.0, pos.z), PI / 2.0, 1.0)
			_wall_collision(pos, PI / 2.0)
	for z in [24.0, -28.0]:
		for x in [-7.5, 7.5]:
			var cap_pos := Vector3(x, 2.0, z)
			_instance(wall_path, Vector3(cap_pos.x, 0.0, cap_pos.z), 0.0, 1.25)
			_wall_collision(cap_pos, 0.0, 5.0)
	for i in range(22):
		var x := -44.0 + float(i) * 4.0
		for z in [-52.0, 48.0]:
			var pos := Vector3(x, 2.0, z)
			_instance(wall_path, Vector3(pos.x, 0.0, pos.z), 0.0, 1.0)
			_wall_collision(pos, 0.0)
	for i in range(24):
		var z := -50.0 + float(i) * 4.0
		for x in [-46.0, 46.0]:
			var pos := Vector3(x, 2.0, z)
			_instance(wall_path, Vector3(pos.x, 0.0, pos.z), PI / 2.0, 1.0)
			_wall_collision(pos, PI / 2.0)
	var gate_positions := [Vector3(-6, 2, -38), Vector3(6, 2, -38), Vector3(0, 2, -38)]
	for i in range(gate_positions.size()):
		var gate_wall: Node3D = load(wall_path).instantiate()
		gate_wall.position = Vector3(gate_positions[i].x, 0.0, gate_positions[i].z)
		gate_wall.scale = Vector3(1.25, 1.0, 1.0) if i == 2 else Vector3(1.75, 1.0, 1.0)
		add_child(gate_wall)
		var gate_body := StaticBody3D.new()
		var gate_shape := CollisionShape3D.new()
		var gate_box := BoxShape3D.new()
		gate_box.size = Vector3(5.0 if i == 2 else 7.0, 4.0, 1.0)
		gate_shape.shape = gate_box
		gate_body.add_child(gate_shape)
		gate_body.position = gate_positions[i]
		add_child(gate_body)
		if i == 2:
			door = gate_body

func _build_props() -> void:
	var gravestones := ["cross.glb", "cross_column.glb", "crypt.glb", "crypt_a.glb"]
	var treasures := ["barrel.glb", "anvil.glb", "bench.glb", "chest_wood.glb", "coin_pile.glb"]
	for i in range(10):
		var path: String = "res://Assets/Packs/kenney-graveyard-kit/" + gravestones[i % gravestones.size()]
		var cluster_x := -20.0 if i < 5 else 20.0
		_instance(path, Vector3(cluster_x + randf_range(-5.0, 5.0), 0.0, randf_range(-26.0, 22.0)), randf() * TAU, randf_range(0.8, 1.4))
	for i in range(12):
		var path: String = "res://Assets/Packs/quaternius-fantasy-props-megakit/" + treasures[i % treasures.size()]
		_instance(path, Vector3(randf_range(-9.0, 9.0), 0.0, randf_range(-26.0, 22.0)), randf() * TAU, randf_range(0.7, 1.2))
	for i in range(8):
		var x := 0.0
		var z := 16.0 - float(i) * 7.0
		_instance("res://Assets/Packs/kaykit-dungeon-remastered/pillar.glb", Vector3(x - 6.0, 0, z), 0.0, 1.0)
		_instance("res://Assets/Packs/kaykit-dungeon-remastered/pillar.glb", Vector3(x + 6.0, 0, z), 0.0, 1.0)

func _build_lights() -> void:
	for i in range(7):
		var z := 18.0 - float(i) * 8.0
		for side in [-1, 1]:
			var pos := Vector3(float(side) * 8.8, 1.2, z)
			_instance("res://Assets/Packs/kaykit-dungeon-remastered/torch_lit.glb", pos, 0.0, 1.0)
			var light := OmniLight3D.new()
			light.position = pos + Vector3(0, 1.0, 0)
			light.light_color = Color(1.0, 0.48, 0.14)
			light.light_energy = 2.4
			light.omni_range = 14.0
			add_child(light)
			torches.append({"light": light, "seed": randf() * 10.0})
	var moon := DirectionalLight3D.new()
	moon.light_energy = 0.35
	moon.light_color = Color(0.5, 0.6, 0.9)
	moon.rotation_degrees = Vector3(-60, 25, 0)
	moon.shadow_enabled = true
	add_child(moon)
	var ambience := AudioStreamPlayer.new()
	ambience.stream = _loop_stream("res://Audio/dungeon_ambience.wav")
	ambience.volume_db = linear_to_db(maxf(GameKit.music_volume, 0.001)) - 13.0
	ambience.autoplay = true
	add_child(ambience)
	var music := AudioStreamPlayer.new()
	music.stream = _loop_stream("res://Audio/metal_loop.wav")
	music.volume_db = linear_to_db(maxf(GameKit.music_volume, 0.001)) - 20.0
	music.autoplay = true
	add_child(music)

func _loop_stream(path: String) -> AudioStreamWAV:
	var stream: AudioStreamWAV = load(path)
	stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
	stream.loop_begin = 0
	stream.loop_end = int(stream.data.size() / 2) - 1
	return stream

func _build_npcs() -> void:
	var giver := StaticBody3D.new()
	giver.set_script(load("res://Scripts/Npc.gd"))
	giver.position = Vector3(0, 0, 30)
	giver.set("display_name", "ELDER MARA")
	giver.set("kind", "giver")
	add_child(giver)
	var keeper := StaticBody3D.new()
	keeper.set_script(load("res://Scripts/Npc.gd"))
	keeper.position = Vector3(0, 0, -34)
	keeper.set("display_name", "WARDEN HOLLOW")
	keeper.set("kind", "turnin")
	add_child(keeper)
	var stone := StaticBody3D.new()
	stone.set_script(load("res://Scripts/Npc.gd"))
	stone.position = Vector3(4, 0, -30)
	stone.set("display_name", "STONE WARDEN")
	stone.set("kind", "stone")
	add_child(stone)

func _build_player() -> void:
	player = CharacterBody3D.new()
	var player_class: String = _class_name()
	if player_class == "gunner":
		player.set_script(load("res://Scripts/FpsPlayer.gd"))
	elif player_class == "caster":
		player.set_script(load("res://Scripts/CasterPlayer.gd"))
	else:
		player.set_script(load("res://Scripts/ActionPlayer.gd"))
	player.position = Vector3(0, 1, 24)
	add_child(player)
	if mode == "fps":
		cam = player.find_child("HeadCamera", true, false) as Camera3D
	elif mode == "caster":
		cam = player.find_child("FreeCamera", true, false) as Camera3D
	else:
		cam = Camera3D.new()
		cam.fov = 52.0
		cam.current = true
		add_child(cam)

func _build_hud() -> void:
	var canvas := CanvasLayer.new()
	add_child(canvas)
	label = GameKit.hud(canvas, "QUEST - speak to Elder Mara")
	gold_label = GameKit.hud(canvas, "GOLD 0")
	gold_label.position = Vector2(24, 56)
	var hint_text: String = "L-STICK move  /  R-STICK look  /  L light  /  R heavy  /  1 dodge  /  2 target"
	if mode == "caster":
		hint_text = "L-STICK move  /  R-STICK look  /  2 select target  /  L firebolt  /  R fireball"
	elif mode == "knight" or mode == "arpg":
		hint_text = "L-STICK move  /  R-STICK look  /  L light  /  R heavy  /  1 dodge  /  2 talk"
	var hint := GameKit.hud(canvas, hint_text)
	hint.position = Vector2(24, 88)
	health_bar = ProgressBar.new()
	health_bar.max_value = 200.0
	health_bar.value = 200.0
	health_bar.custom_minimum_size = Vector2(360, 34)
	health_bar.position = Vector2(24, 126)
	var fill := StyleBoxFlat.new()
	fill.bg_color = Color(0.72, 0.12, 0.12)
	health_bar.add_theme_stylebox_override("fill", fill)
	canvas.add_child(health_bar)
	if mode == "fps":
		var crosshair := Label.new()
		crosshair.text = "+"
		crosshair.add_theme_font_size_override("font_size", 48)
		crosshair.set_anchors_preset(Control.PRESET_CENTER)
		crosshair.position = Vector2(-12, -24)
		canvas.add_child(crosshair)

func spawn_enemies() -> void:
	var packs := [
		Vector3(-5, 1, 8), Vector3(5, 1, -2), Vector3(-6, 1, -12),
		Vector3(6, 1, -20), Vector3(-4, 1, -27), Vector3(5, 1, -30)
	]
	for cluster in packs:
		var count := 1 + randi() % 2
		for i in range(count):
			var enemy := CharacterBody3D.new()
			enemy.set_script(load("res://Scripts/ActionEnemy.gd"))
			enemy.position = cluster + Vector3(randf_range(-2, 2), 0, randf_range(-2, 2))
			add_child(enemy)

func PlayMusic() -> void:
	pass

func sfx(name: String) -> void:
	var path: String = "res://Audio/" + name + ".wav"
	if not FileAccess.file_exists(path):
		return
	var player_audio := AudioStreamPlayer.new()
	player_audio.stream = load(path)
	player_audio.volume_db = linear_to_db(maxf(GameKit.sfx_volume, 0.001))
	add_child(player_audio)
	player_audio.play()
	player_audio.finished.connect(player_audio.queue_free)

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
	kills += 1
	_check_completion()
	if randf() < 0.5:
		_spawn_loot(pos, false)
	if Net.active:
		if Net.host:
			Net.sync_state.rpc(kills, gold, quest_state)
		else:
			Net.report_kill.rpc_id(1)

func _check_completion() -> void:
	if kills < KILL_TARGET or quest_state >= 2:
		return
	quest_state = 2
	if label != null:
		label.text = "QUEST - return to Warden Hollow"
	sfx("victory")

func _spawn_loot(pos: Vector3, rare: bool) -> void:
	var orb := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = 0.22 if not rare else 0.32
	sphere.height = 0.44 if not rare else 0.64
	orb.mesh = sphere
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.2, 1.0, 0.5) if not rare else Color(1.0, 0.75, 0.1)
	mat.emission = mat.albedo_color
	mat.emission_energy_multiplier = 3.0
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	orb.material_override = mat
	orb.position = pos + Vector3(0, 0.6, 0)
	add_child(orb)
	loots.append(orb)

func npc_interacted(npc: Node) -> void:
	if npc.get("kind") == "stone":
		if gate_quest == 0:
			gate_quest = 1
			_open_gate()
			_show_dialogue("STONE WARDEN", "The vault lies beyond this gate. Accept this quest, and the seal shall open. Clear the vault to continue deeper.")
			if label != null:
				label.text = "DESCEND - enter the opened gate"
		else:
			_show_dialogue("STONE WARDEN", "The gate is open. The Lower Vault awaits below.")
		return
	if npc.get("kind") == "giver":
		if quest_state == 0:
			quest_state = 1
			_check_completion()
			_show_dialogue("ELDER MARA", "The ruins below have awakened. Clear the undead from the old road, then return to Warden Hollow at the far outpost. Your reward is 150 gold.")
			if label != null:
				label.text = "QUEST - clear the ruins (0/%d)" % KILL_TARGET
		else:
			_show_dialogue("ELDER MARA", "The dead walk the old road. Warden Hollow waits beyond the ruins.")
	else:
		_check_completion()
		if quest_state >= 3:
			_show_dialogue("WARDEN HOLLOW", "The road is safe again. Rest here, traveler.")
		elif quest_state == 2:
			quest_state = 3
			gold += REWARD
			if gold_label != null:
				gold_label.text = "GOLD %d" % gold
			sfx("victory")
			_show_dialogue("WARDEN HOLLOW", "You cleared the old road. The village is safe. Here is your reward: 150 gold.")
			if label != null:
				label.text = "QUEST COMPLETE - +150 GOLD"
		else:
			_show_dialogue("WARDEN HOLLOW", "I will reward you once the ruins are clear.")

func _open_gate() -> void:
	gate_open = true
	if door == null:
		return
	var shape := door.find_child("CollisionShape3D", true, false) as CollisionShape3D
	if shape != null:
		shape.disabled = true
	var tween := create_tween()
	tween.tween_property(door, "position", door.position + Vector3(0, 5.0, 0), 1.2)
	sfx("victory")

func _show_dialogue(speaker: String, text: String) -> void:
	get_tree().call_group("touch", "hide")
	dialogue = CanvasLayer.new()
	add_child(dialogue)
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.75)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dialogue.add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	dialogue.add_child(center)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 18)
	center.add_child(box)
	var name_label := Label.new()
	name_label.text = speaker
	name_label.add_theme_font_size_override("font_size", 36)
	name_label.add_theme_color_override("font_color", Color(0.95, 0.62, 0.22))
	box.add_child(name_label)
	var body := Label.new()
	body.text = text
	body.custom_minimum_size = Vector2(760, 0)
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.add_theme_font_size_override("font_size", 24)
	box.add_child(body)
	var close := Button.new()
	close.text = "CLOSE"
	close.custom_minimum_size = Vector2(300, 70)
	close.pressed.connect(_close_dialogue)
	box.add_child(close)

func _close_dialogue() -> void:
	if dialogue != null:
		dialogue.queue_free()
		dialogue = null
	get_tree().call_group("touch", "show")

func _build_polish() -> void:
	var vignette := CanvasLayer.new()
	add_child(vignette)
	var image := Image.create(128, 128, false, Image.FORMAT_RGBA8)
	for y in range(128):
		for x in range(128):
			var dx := (float(x) / 127.0 - 0.5) * 2.0
			var dy := (float(y) / 127.0 - 0.5) * 2.0
			var d := sqrt(dx * dx + dy * dy)
			var alpha := clampf((d - 0.6) / 0.4, 0.0, 1.0) * 0.42
			image.set_pixel(x, y, Color(0.0, 0.0, 0.0, alpha))
	var texture := ImageTexture.create_from_image(image)
	var rect := TextureRect.new()
	rect.texture = texture
	rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	rect.stretch_mode = TextureRect.STRETCH_SCALE
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vignette.add_child(rect)
	var mote_mat := StandardMaterial3D.new()
	mote_mat.albedo_color = Color(1.0, 0.75, 0.4)
	mote_mat.emission = Color(1.0, 0.6, 0.2)
	mote_mat.emission_energy_multiplier = 2.0
	mote_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	for i in range(36):
		var mote := MeshInstance3D.new()
		var sphere := SphereMesh.new()
		sphere.radius = 0.035
		sphere.height = 0.07
		mote.mesh = sphere
		mote.material_override = mote_mat
		mote.position = Vector3(randf_range(-9.0, 9.0), randf_range(0.5, 5.0), randf_range(-30.0, 24.0))
		add_child(mote)
		motes.append(mote)
	for i in range(10):
		var side := 1 if i % 2 == 0 else -1
		_instance("res://Assets/Packs/kaykit-dungeon-remastered/banner_red.glb", Vector3(float(side) * 9.2, 2.6, float(i * 6 - 26)), PI / 2.0, 1.0)
	for i in range(6):
		_instance("res://Assets/Packs/kenney-graveyard-kit/crypt.glb", Vector3(randf_range(-18.0, 18.0), 0.0, randf_range(-28.0, 20.0)), randf() * TAU, randf_range(0.9, 1.3))
	_instance("res://Assets/Packs/quaternius-fantasy-props-megakit/chest_wood.glb", Vector3(6, 0, 26), 0.5, 1.0)
	_instance("res://Assets/Packs/quaternius-fantasy-props-megakit/coin_pile.glb", Vector3(-6, 0, 26), 0.0, 1.0)

func _update_markers() -> void:
	for npc in get_tree().get_nodes_in_group("npc"):
		var kind: String = npc.get("kind")
		if kind == "giver":
			npc.set_marker("!" if quest_state == 0 else "")
		elif kind == "turnin":
			npc.set_marker("?" if quest_state == 2 else "")
		elif kind == "stone":
			npc.set_marker("!" if gate_quest == 0 else "")

func _update_loot(dt: float, target: Vector3) -> void:
	for i in range(loots.size() - 1, -1, -1):
		var orb = loots[i]
		if not is_instance_valid(orb):
			loots.remove_at(i)
			continue
		orb.rotation.y += dt * 2.0
		if orb.global_position.distance_to(target) < 1.6:
			if player.has_method("take_damage"):
				player.hp = minf(player.max_hp, player.hp + 20.0)
				update_health(player.hp)
			gold += 5
			if gold_label != null:
				gold_label.text = "GOLD %d" % gold
			orb.queue_free()
			loots.remove_at(i)

func _class_name() -> String:
	if mode == "fps":
		return "gunner"
	if mode == "arpg":
		return "knight"
	return mode

func _make_avatar(player_class: String) -> Node3D:
	var avatar := Node3D.new()
	var model_path: String = "res://Models/knight.glb"
	if player_class == "caster":
		model_path = "res://Models/mage.glb"
	var figure: Node3D = load(model_path).instantiate()
	figure.scale = Vector3(0.55, 0.55, 0.55)
	figure.position = Vector3(0, -0.9, 0)
	avatar.add_child(figure)
	if player_class != "caster":
		var hand := figure.find_child("handslot_r", true, false)
		if hand != null:
			hand.add_child(load("res://Models/sword_1handed.glb").instantiate())
	return avatar

func _build_remote_player() -> void:
	remote_player = _make_avatar("knight")
	remote_player.visible = false
	add_child(remote_player)

func _sync_net(dt: float) -> void:
	if not Net.active:
		return
	Net.send_transform.rpc(player.global_position, player.rotation.y, _class_name())
	for peer_id in Net.remotes:
		var data: Dictionary = Net.remotes[peer_id]
		var avatar: Node3D = remote_nodes.get(peer_id)
		if avatar == null:
			avatar = _make_avatar(String(data.get("class", "knight")))
			remote_nodes[peer_id] = avatar
			add_child(avatar)
		avatar.visible = true
		avatar.position = data.get("pos", Vector3.ZERO)
		avatar.rotation.y = float(data.get("rot", 0.0))

func remote_kill() -> void:
	kills += 1
	_check_completion()
	if Net.host:
		Net.sync_state.rpc(kills, gold, quest_state)

func apply_net_state(kill_count: int, gold_count: int, quest: int) -> void:
	kills = kill_count
	gold = gold_count
	quest_state = quest
	if gold_label != null:
		gold_label.text = "GOLD %d" % gold
	_check_completion()

func _process(dt: float) -> void:
	if not running or player == null or cam == null:
		return
	var target: Vector3 = player.global_position
	_sync_net(dt)
	if mode == "fps" or mode == "caster":
		_update_markers()
		_update_loot(dt, target)
		return
	if gate_open and target.z < -42.0:
		get_tree().call_group("menu", "start_zone", "res://Scripts/Zone2Level.gd")
		return
	var offset := Vector3(0, 12.0, 9.5)
	if cam_shake > 0.0:
		cam_shake -= dt
		offset += Vector3(randf_range(-1, 1), randf_range(-1, 1), 0) * cam_shake
	cam.position = target + offset
	cam.look_at(target + Vector3(0, 1.0, 0))
	_update_markers()
	for t in torches:
		t["light"].light_energy = 2.2 + sin(Time.get_ticks_msec() * 0.006 + t["seed"]) * 0.5
	for mote in motes:
		if is_instance_valid(mote):
			mote.position.y += dt * 0.25
			if mote.position.y > 5.5:
				mote.position.y = 0.4
	for i in range(loots.size() - 1, -1, -1):
		var orb = loots[i]
		if not is_instance_valid(orb):
			loots.remove_at(i)
			continue
		orb.rotation.y += dt * 2.0
		if orb.global_position.distance_to(target) < 1.6:
			if player.has_method("take_damage"):
				player.hp = minf(player.max_hp, player.hp + 20.0)
				update_health(player.hp)
			gold += 5
			if gold_label != null:
				gold_label.text = "GOLD %d" % gold
			orb.queue_free()
			loots.remove_at(i)
	if Input.is_action_just_pressed("interact"):
		_try_interact()

func _try_interact() -> void:
	for npc in get_tree().get_nodes_in_group("npc"):
		if npc.global_position.distance_to(player.global_position) < 3.5:
			npc.interact()
			return

func game_over() -> void:
	running = false
	sfx("death")
	get_tree().call_group("touch", "hide")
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
	var btn := Button.new()
	btn.text = "RESTART"
	btn.pressed.connect(func(): get_tree().change_scene_to_file("res://Main.tscn"))
	box.add_child(btn)
