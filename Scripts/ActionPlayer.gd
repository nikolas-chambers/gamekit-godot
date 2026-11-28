extends CharacterBody3D

const SPEED := 6.0
const DODGE_SPEED := 15.0

var yaw := 0.0
var attack_cooldown := 0.0
var dodge_timer := 0.0
var dodge_dir := Vector3.ZERO

func _ready() -> void:
	add_to_group("player")
	var shape := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.4
	capsule.height = 1.8
	shape.shape = capsule
	add_child(shape)

func _physics_process(dt: float) -> void:
	if GameKit.hit_stop > 0.0:
		GameKit.hit_stop -= dt
		return
	var look := GameKit.consume_look()
	yaw -= look.x * 0.0025
	var fwd := Vector3(sin(yaw), 0, cos(yaw))
	var right := Vector3(cos(yaw), 0, -sin(yaw))
	var iv := Input.get_vector("move_left", "move_right", "move_back", "move_forward") + GameKit.touch_move
	var wish := (fwd * iv.y + right * iv.x).normalized()
	attack_cooldown -= dt
	if dodge_timer > 0.0:
		dodge_timer -= dt
	elif Input.is_action_just_pressed("dodge") and wish.length() > 0.1:
		dodge_timer = 0.22
		dodge_dir = wish
	var speed := DODGE_SPEED if dodge_timer > 0.0 else SPEED
	var horizontal := dodge_dir * speed if dodge_timer > 0.0 else wish * speed
	if is_on_floor() and velocity.y < 0.0:
		velocity.y = -1.0
	velocity.y -= 18.0 * dt
	velocity.x = horizontal.x
	velocity.z = horizontal.z
	move_and_slide()
	var cam := get_viewport().get_camera_3d()
	if cam != null:
		cam.position = global_position + Vector3(0, 2.2, 0) - fwd * 4.5
		cam.look_at(global_position + Vector3(0, 1.2, 0))
	if Input.is_action_just_pressed("attack") and attack_cooldown <= 0.0:
		attack_cooldown = 0.35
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
