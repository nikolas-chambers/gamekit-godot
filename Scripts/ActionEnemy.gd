extends CharacterBody3D

var max_hp := 45.0
var hp := 45.0
var target: Node3D
var home := Vector3.ZERO
var aggro := false
var aggro_radius := 5.5
var leash := 12.0
var attack_cd := 0.0
var anim: AnimationPlayer
var model: Node3D

func _ready() -> void:
	add_to_group("enemy")
	var shape := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.45
	capsule.height = 1.8
	shape.shape = capsule
	add_child(shape)
	var path: String = "res://Models/minion-a01.glb" if randi() % 2 == 0 else "res://Models/minion-b01.glb"
	model = load(path).instantiate()
	model.scale = Vector3(2.4, 2.4, 2.4)
	model.position = Vector3(0, -0.8, 0)
	add_child(model)
	anim = model.find_child("AnimationPlayer", true, false) as AnimationPlayer
	if anim != null and anim.has_animation("movement"):
		anim.play("movement")
	target = get_tree().get_first_node_in_group("player")
	home = global_position

func take_damage(amount: float) -> void:
	hp -= amount
	aggro = true
	get_tree().call_group("game", "sfx", "hit")
	var tween := create_tween()
	tween.tween_property(model, "scale", Vector3(2.9, 1.9, 2.9), 0.06)
	tween.tween_property(model, "scale", Vector3(2.4, 2.4, 2.4), 0.12)
	if hp > 0.0:
		return
	get_tree().call_group("game", "sfx", "death")
	get_tree().call_group("game", "enemy_down", self, global_position)
	queue_free()

func _physics_process(dt: float) -> void:
	if target == null:
		return
	attack_cd -= dt
	var dist := global_position.distance_to(target.global_position)
	if not aggro and dist <= aggro_radius:
		aggro = true
	elif aggro and global_position.distance_to(home) > leash:
		aggro = false
	var destination := home
	if aggro:
		destination = target.global_position
	var to := destination - global_position
	var planar := Vector3(to.x, 0, to.z)
	var far := planar.length()
	var velocity_goal := Vector3.ZERO
	if far > 1.7:
		velocity_goal = planar.normalized() * (3.0 if aggro else 1.6)
		model.rotation.y = atan2(planar.x, planar.z)
	velocity.x = velocity_goal.x
	velocity.z = velocity_goal.z
	if is_on_floor() and velocity.y < 0.0:
		velocity.y = -1.0
	velocity.y -= 18.0 * dt
	move_and_slide()
	if aggro and dist <= 1.8 and attack_cd <= 0.0:
		attack_cd = 2.0
		if target.has_method("take_damage"):
			target.take_damage(6.0)
