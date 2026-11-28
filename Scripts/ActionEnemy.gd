extends CharacterBody3D

var hp := 75.0
var target: Node3D
var attack_cooldown := 0.0

func _ready() -> void:
	add_to_group("enemy")
	var shape := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.4
	capsule.height = 1.8
	shape.shape = capsule
	add_child(shape)
	target = get_tree().get_first_node_in_group("player")

func take_damage(amount: float) -> void:
	hp -= amount
	if hp > 0.0:
		return
	get_tree().call_group("game", "register_kill")
	queue_free()

func _physics_process(dt: float) -> void:
	if target == null:
		return
	attack_cooldown -= dt
	var to := target.global_position - global_position
	var dist := to.length()
	var planar := Vector3(to.x, 0, to.z).normalized()
	if dist > 1.8:
		velocity.x = planar.x * 3.2
		velocity.z = planar.z * 3.2
		look_at(Vector3(target.global_position.x, global_position.y, target.global_position.z))
	else:
		velocity.x = 0.0
		velocity.z = 0.0
	if is_on_floor() and velocity.y < 0.0:
		velocity.y = -1.0
	velocity.y -= 18.0 * dt
	move_and_slide()
	if dist <= 1.9 and attack_cooldown <= 0.0:
		attack_cooldown = 1.1
		if target.has_method("take_damage"):
			target.take_damage(12.0)
