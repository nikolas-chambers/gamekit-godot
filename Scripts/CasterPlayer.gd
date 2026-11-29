extends CharacterBody3D

const SPEED := 6.5
const SPRINT := 1.4
const JUMP_SPEED := 7.0

var yaw := 0.0
var pitch := 0.15
var mana := 100.0
var hp := 140.0
var max_hp := 140.0
var target: Node3D
var casting := false
var cast_total := 0.0
var cast_time := 0.0
var cast_heavy := false
var target_ring: MeshInstance3D
var anim: AnimationPlayer
var model: Node3D
var cam: Camera3D
var cast_bar: ProgressBar
var cast_label: Label

func _ready() -> void:
	add_to_group("player")
	var shape := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.4
	capsule.height = 1.8
	shape.shape = capsule
	add_child(shape)
	model = load("res://Models/mage.glb").instantiate()
	model.scale = Vector3(0.55, 0.55, 0.55)
	model.position = Vector3(0, -0.9, 0)
	add_child(model)
	anim = model.find_child("AnimationPlayer", true, false) as AnimationPlayer
	cam = Camera3D.new()
	cam.name = "FreeCamera"
	cam.fov = 55.0
	cam.current = true
	add_child(cam)
	_build_cast_ui()
	_make_target_ring()
	_cycle_target()

func _build_cast_ui() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	cast_bar = ProgressBar.new()
	cast_bar.max_value = 1.0
	cast_bar.value = 0.0
	cast_bar.custom_minimum_size = Vector2(360, 26)
	cast_bar.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	cast_bar.offset_left = -180.0
	cast_bar.offset_right = 180.0
	cast_bar.offset_bottom = -120.0
	cast_bar.offset_top = -146.0
	var fill := StyleBoxFlat.new()
	fill.bg_color = Color(0.9, 0.4, 0.1)
	cast_bar.add_theme_stylebox_override("fill", fill)
	cast_bar.visible = false
	layer.add_child(cast_bar)
	cast_label = Label.new()
	cast_label.text = ""
	cast_label.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	cast_label.offset_left = -180.0
	cast_label.offset_right = 180.0
	cast_label.offset_bottom = -150.0
	cast_label.offset_top = -180.0
	cast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	layer.add_child(cast_label)

func _make_target_ring() -> void:
	target_ring = MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 0.55
	torus.outer_radius = 0.7
	torus.rings = 8
	torus.ring_segments = 20
	target_ring.mesh = torus
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(1.0, 0.3, 0.1)
	mat.emission = Color(1.0, 0.2, 0.05)
	mat.emission_energy_multiplier = 2.0
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	target_ring.material_override = mat
	target_ring.visible = false
	get_parent().add_child.call_deferred(target_ring)

func take_damage(amount: float) -> void:
	if hp <= 0.0:
		return
	hp = maxf(0.0, hp - amount)
	if casting:
		_interrupt("INTERRUPTED")
	get_tree().call_group("game", "update_health", hp)
	get_tree().call_group("game", "sfx", "hurt")
	if hp <= 0.0:
		get_tree().call_group("game", "game_over")

func _interrupt(reason: String) -> void:
	casting = false
	cast_bar.visible = false
	cast_label.text = reason
	get_tree().create_timer(0.8).timeout.connect(func(): cast_label.text = "")

func _cycle_target() -> void:
	var enemies := get_tree().get_nodes_in_group("enemy")
	var valid: Array = []
	for enemy in enemies:
		if is_instance_valid(enemy) and global_position.distance_to(enemy.global_position) < 30.0:
			valid.append(enemy)
	valid.sort_custom(func(a, b): return global_position.distance_to(a.global_position) < global_position.distance_to(b.global_position))
	if valid.is_empty():
		target = null
		return
	var index := valid.find(target)
	target = valid[(index + 1) % valid.size()]

func _play(name: String, fallback: String = "") -> void:
	if anim == null:
		return
	var chosen := name
	if not anim.has_animation(chosen) and anim.has_animation(fallback):
		chosen = fallback
	if anim.has_animation(chosen) and anim.current_animation != chosen:
		anim.play(chosen, 0.15)

func _physics_process(dt: float) -> void:
	mana = minf(100.0, mana + dt * 8.0)
	var look := GameKit.consume_look()
	yaw += look.x * 0.0025
	pitch = clampf(pitch - look.y * 0.0022, -0.6, 0.9)
	var fwd := Vector3(sin(yaw), 0, cos(yaw))
	var right := Vector3(-cos(yaw), 0, sin(yaw))
	var iv := Input.get_vector("move_left", "move_right", "move_back", "move_forward") + GameKit.touch_move
	var moving: bool = iv.length() > 0.1
	var wish := (fwd * iv.y + right * iv.x).normalized()
	var sprinting: bool = Input.is_action_pressed("sprint") or GameKit.held_touch("sprint")
	var speed := SPEED * (SPRINT if sprinting else 1.0)
	if is_on_floor() and velocity.y < 0.0:
		velocity.y = -1.0
	if (Input.is_action_just_pressed("jump") or GameKit.consume_touch("dodge")) and is_on_floor():
		velocity.y = JUMP_SPEED
	velocity.y -= 18.0 * dt
	velocity.x = wish.x * speed
	velocity.z = wish.z * speed
	move_and_slide()
	model.rotation.y = yaw
	if moving:
		_play("Running_A", "Walking_A")
	else:
		_play("Idle")
	var target_point: Vector3 = global_position + Vector3(0, 1.4, 0)
	if is_instance_valid(target):
		target_point = target_point.lerp(target.global_position + Vector3(0, 1.2, 0), 0.45)
	cam.position = global_position + Vector3(0, 2.2, 0) - fwd * 6.0
	cam.look_at(target_point + Vector3(0, pitch * 3.0, 0))
	if is_instance_valid(target) and target.has_method("take_damage"):
		target_ring.visible = true
		target_ring.position = target.global_position + Vector3(0, 0.15, 0)
		target_ring.rotation.y += dt
	else:
		target_ring.visible = false
		target = null
	if Input.is_action_just_pressed("target") or GameKit.consume_touch("interact"):
		_cycle_target()
	if casting:
		if moving:
			_interrupt("MOVING - CAST INTERRUPTED")
			return
		cast_time += dt
		cast_bar.value = clampf(cast_time / cast_total, 0.0, 1.0)
		if cast_time >= cast_total:
			_release()
		return
	var light: bool = Input.is_action_just_pressed("attack") or GameKit.touch_flags.get("attack", false)
	var heavy: bool = Input.is_action_just_pressed("heavy") or GameKit.touch_flags.get("heavy", false)
	if not is_instance_valid(target):
		return
	if heavy and mana >= 30.0:
		GameKit.touch_flags["heavy"] = false
		_begin_cast(1.8, true)
	elif light and mana >= 10.0:
		GameKit.touch_flags["attack"] = false
		_begin_cast(0.9, false)

func _begin_cast(duration: float, heavy: bool) -> void:
	casting = true
	cast_total = duration
	cast_time = 0.0
	cast_heavy = heavy
	cast_bar.visible = true
	cast_label.text = "FIREBALL" if heavy else "FIREBOLT"
	_play("1H_Ranged_Aiming", "Spellcast_Long")

func _release() -> void:
	casting = false
	cast_bar.visible = false
	cast_label.text = ""
	mana -= 30.0 if cast_heavy else 10.0
	var bolt := Node3D.new()
	bolt.set_script(load("res://Scripts/Firebolt.gd"))
	bolt.position = global_position + Vector3(0, 1.2, 0)
	bolt.set("damage", 70.0 if cast_heavy else 30.0)
	bolt.set("speed", 18.0 if cast_heavy else 24.0)
	get_parent().add_child(bolt)
	var dir: Vector3 = (target.global_position - global_position).normalized()
	bolt.set("velocity", dir + Vector3(0, 0.05, 0))
	bolt.scale = Vector3(2.0, 2.0, 2.0) if cast_heavy else Vector3.ONE
	get_tree().call_group("game", "sfx", "swing")
	get_tree().call_group("game", "camera_shake", 0.25 if cast_heavy else 0.1)
	_play("1H_Ranged_Shoot", "Spellcast_Shoot")
