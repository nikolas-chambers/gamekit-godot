extends CharacterBody3D

const SPEED := 8.0
const SPRINT := 1.5
const JUMP := 6.0

var yaw := 0.0
var pitch := 0.0
var fire_timer := 0.0
var cam: Camera3D

func _ready() -> void:
	add_to_group("player")
	var shape := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.4
	capsule.height = 1.8
	shape.shape = capsule
	add_child(shape)
	cam = Camera3D.new()
	cam.name = "HeadCamera"
	cam.position = Vector3(0, 1.5, 0)
	cam.current = true
	add_child(cam)

func _physics_process(dt: float) -> void:
	var look := GameKit.consume_look()
	yaw -= look.x * 0.0022
	pitch = clampf(pitch - look.y * 0.0022, -1.2, 1.2)
	rotation.y = yaw
	cam.rotation.x = pitch
	var fwd := Vector3(-sin(yaw), 0, -cos(yaw))
	var right := Vector3(cos(yaw), 0, -sin(yaw))
	var iv := Input.get_vector("move_left", "move_right", "move_back", "move_forward") + GameKit.touch_move
	var sprinting := Input.is_action_pressed("sprint") or GameKit.held_touch("sprint")
	var speed := SPEED * (SPRINT if sprinting else 1.0)
	var wish := fwd * iv.y + right * iv.x
	if is_on_floor():
		if velocity.y < 0.0:
			velocity.y = -1.0
		if Input.is_action_just_pressed("jump") or GameKit.touch_flags.get("jump", false):
			GameKit.touch_flags["jump"] = false
			velocity.y = JUMP
	velocity.y -= 18.0 * dt
	velocity.x = wish.x * speed
	velocity.z = wish.z * speed
	move_and_slide()
	fire_timer -= dt
	var firing: bool = Input.is_action_pressed("attack") or GameKit.held_touch("attack") or GameKit.touch_flags.get("attack", false)
	if not firing or fire_timer > 0.0:
		return
	GameKit.touch_flags["attack"] = false
	fire_timer = 0.14
	var from := cam.global_position
	var dir := -cam.global_transform.basis.z
	var query := PhysicsRayQueryParameters3D.create(from, from + dir * 80.0)
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if hit.has("collider") and hit["collider"].has_method("take_damage"):
		get_tree().call_group("game", "damage_number", hit["position"], 20, false)
		hit["collider"].take_damage(20.0)
	get_tree().call_group("game", "sfx", "swing")
