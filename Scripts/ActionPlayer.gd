extends CharacterBody3D

const SPEED := 6.0
const DODGE_SPEED := 15.0

var yaw := 0.0
var hp := 100.0
var alive := true
var attack_cooldown := 0.0
var dodge_timer := 0.0
var dodge_dir := Vector3.ZERO
var hit_timer := 0.0
var shake := 0.0
var anim: AnimationPlayer
var model: Node3D

func _ready() -> void:
	add_to_group("player")
	var shape := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.4
	capsule.height = 1.8
	shape.shape = capsule
	add_child(shape)
	var packed: PackedScene = load("res://Models/knight.glb")
	model = packed.instantiate()
	model.scale = Vector3(0.55, 0.55, 0.55)
	model.position = Vector3(0, -0.9, 0)
	add_child(model)
	anim = model.find_child("AnimationPlayer", true, false) as AnimationPlayer
	_play("Idle")

func _play(name: String) -> void:
	if anim != null and anim.has_animation(name) and anim.current_animation != name:
		anim.play(name, 0.15)

func take_damage(amount: float) -> void:
	if not alive:
		return
	hp = maxf(0.0, hp - amount)
	shake = 0.4
	GameKit.hit_stop = 0.05
	hit_timer = 0.3
	get_tree().call_group("game", "sfx", "hurt")
	_play("Hit_A")
	get_tree().call_group("game", "update_health", hp)
	if hp <= 0.0:
		alive = false
		_play("Death_A")
		get_tree().call_group("game", "game_over")

func _physics_process(dt: float) -> void:
	if not alive:
		return
	if GameKit.hit_stop > 0.0:
		GameKit.hit_stop -= dt
		return
	var look := GameKit.consume_look()
	yaw -= look.x * 0.0025
	var fwd := Vector3(sin(yaw), 0, cos(yaw))
	var right := Vector3(-cos(yaw), 0, sin(yaw))
	var iv := Input.get_vector("move_left", "move_right", "move_back", "move_forward") + GameKit.touch_move
	var wish := (fwd * iv.y + right * iv.x).normalized()
	attack_cooldown -= dt
	hit_timer -= dt
	var dodge_pressed: bool = Input.is_action_just_pressed("dodge") or GameKit.touch_flags.get("dodge", false)
	if dodge_timer > 0.0:
		dodge_timer -= dt
	elif dodge_pressed and wish.length() > 0.1 and dodge_timer <= 0.0:
		GameKit.touch_flags["dodge"] = false
		dodge_timer = 0.22
		dodge_dir = wish
		shake = 0.18
		get_tree().call_group("game", "sfx", "dodge")
		_play("Dodge_Forward")
	var speed := DODGE_SPEED if dodge_timer > 0.0 else SPEED
	var horizontal := dodge_dir * speed if dodge_timer > 0.0 else wish * speed
	if is_on_floor() and velocity.y < 0.0:
		velocity.y = -1.0
	velocity.y -= 18.0 * dt
	velocity.x = horizontal.x
	velocity.z = horizontal.z
	move_and_slide()
	model.rotation.y = yaw
	if hit_timer <= 0.0:
		if attack_cooldown > 0.2:
			_play("1H_Melee_Attack_Chop")
		elif wish.length() > 0.1:
			_play("Running_A")
		else:
			_play("Idle")
	var cam := get_viewport().get_camera_3d()
	if cam != null:
		var offset := Vector3(0, 2.2, 0) - fwd * 4.5
		if shake > 0.0:
			shake -= dt
			offset += Vector3(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0), 0.0) * shake
		cam.position = global_position + offset
		cam.look_at(global_position + Vector3(0, 1.2, 0))
	var attack_pressed: bool = Input.is_action_just_pressed("attack") or GameKit.touch_flags.get("attack", false)
	if attack_pressed and attack_cooldown <= 0.0 and hit_timer <= 0.0:
		GameKit.touch_flags["attack"] = false
		attack_cooldown = 0.28
		_play("1H_Melee_Attack_Chop")
		shake = 0.12
		get_tree().call_group("game", "sfx", "swing")
		_spawn_sweep(fwd)
		var query := PhysicsShapeQueryParameters3D.new()
		var sphere := SphereShape3D.new()
		sphere.radius = 2.4
		query.shape = sphere
		query.transform = Transform3D(Basis.IDENTITY, global_position + fwd * 1.2 + Vector3.UP)
		var hits := get_world_3d().direct_space_state.intersect_shape(query, 16)
		for hit in hits:
			var col = hit["collider"]
			if col != null and col.has_method("take_damage"):
				col.take_damage(25.0)

func _spawn_sweep(fwd: Vector3) -> void:
	var sweep := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 1.1
	torus.outer_radius = 1.3
	torus.rings = 12
	torus.segments = 24
	sweep.mesh = torus
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.75, 0.95, 1.0, 0.55)
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sweep.material_override = mat
	sweep.position = global_position + fwd * 1.3 + Vector3(0, 1.1, 0)
	sweep.look_at(sweep.position + fwd)
	get_parent().add_child(sweep)
	var tween := create_tween()
	tween.tween_property(sweep, "scale", Vector3(1.5, 1.5, 1.5), 0.18)
	tween.tween_callback(sweep.queue_free)
