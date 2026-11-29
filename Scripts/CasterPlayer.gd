extends CharacterBody3D

const SPEED := 6.5
const SPRINT := 1.4
const JUMP_SPEED := 7.0

var yaw := 0.0
var pitch := 0.15
var cooldown := 0.0
var heavy_cooldown := 0.0
var mana := 100.0
var anim: AnimationPlayer
var model: Node3D
var cam: Camera3D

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

func _play(name: String, fallback: String = "") -> void:
	if anim == null:
		return
	var chosen := name
	if not anim.has_animation(chosen) and anim.has_animation(fallback):
		chosen = fallback
	if anim.has_animation(chosen) and anim.current_animation != chosen:
		anim.play(chosen, 0.15)

func _physics_process(dt: float) -> void:
	cooldown -= dt
	heavy_cooldown -= dt
	mana = minf(100.0, mana + dt * 8.0)
	var look := GameKit.consume_look()
	yaw += look.x * 0.0025
	pitch = clampf(pitch - look.y * 0.0022, -0.6, 0.9)
	var fwd := Vector3(sin(yaw), 0, cos(yaw))
	var right := Vector3(-cos(yaw), 0, sin(yaw))
	var iv := Input.get_vector("move_left", "move_right", "move_back", "move_forward") + GameKit.touch_move
	var wish := (fwd * iv.y + right * iv.x).normalized()
	var sprinting: bool = Input.is_action_pressed("sprint") or GameKit.held_touch("sprint")
	var speed := SPEED * (SPRINT if sprinting else 1.0)
	if is_on_floor() and velocity.y < 0.0:
		velocity.y = -1.0
	if Input.is_action_just_pressed("jump") or GameKit.consume_touch("jump"):
		if is_on_floor():
			velocity.y = JUMP_SPEED
	velocity.y -= 18.0 * dt
	velocity.x = wish.x * speed
	velocity.z = wish.z * speed
	move_and_slide()
	model.rotation.y = yaw
	if wish.length() > 0.1:
		_play("Running_A", "Walking_A")
	else:
		_play("Idle")
	var target: Vector3 = global_position + Vector3(0, 1.4, 0)
	cam.position = target - fwd * 6.0 + Vector3(0, 2.2, 0)
	cam.look_at(target + fwd * 2.0 + Vector3(0, pitch * 3.0, 0))
	var attack: bool = Input.is_action_pressed("attack") or GameKit.held_touch("attack") or GameKit.touch_flags.get("attack", false)
	if attack and cooldown <= 0.0 and mana >= 10.0:
		GameKit.touch_flags["attack"] = false
		cooldown = 0.45
		mana -= 10.0
		_cast(fwd, false)
	var heavy: bool = Input.is_action_pressed("heavy") or GameKit.held_touch("heavy") or GameKit.touch_flags.get("heavy", false)
	if heavy and heavy_cooldown <= 0.0 and mana >= 30.0:
		GameKit.touch_flags["heavy"] = false
		heavy_cooldown = 2.2
		mana -= 30.0
		_cast(fwd, true)
		_play("1H_Ranged_Shoot", "Attack")

func _cast(fwd: Vector3, heavy: bool) -> void:
	var bolt := Node3D.new()
	bolt.set_script(load("res://Scripts/Firebolt.gd"))
	bolt.position = global_position + Vector3(0, 1.2, 0) + fwd * 1.0
	bolt.set("damage", 70.0 if heavy else 30.0)
	bolt.set("speed", 18.0 if heavy else 24.0)
	get_parent().add_child(bolt)
	var dir := (fwd + Vector3(0, 0.08, 0)).normalized()
	bolt.set("velocity", dir)
	bolt.scale = Vector3(2.0, 2.0, 2.0) if heavy else Vector3.ONE
	get_tree().call_group("game", "sfx", "swing")
	get_tree().call_group("game", "camera_shake", 0.2 if heavy else 0.08)
