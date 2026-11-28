extends CharacterBody3D

var max_hp := 75.0
var hp := 75.0
var target: Node3D
var attack_cooldown := 0.0
var anim: AnimationPlayer
var model: Node3D

func _ready() -> void:
	add_to_group("enemy")
	var shape := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.4
	capsule.height = 1.8
	shape.shape = capsule
	add_child(shape)
	var path: String = "res://Models/minion-a01.glb" if randi() % 2 == 0 else "res://Models/minion-b01.glb"
	var packed: PackedScene = load(path)
	model = packed.instantiate()
	model.scale = Vector3(2.2, 2.2, 2.2)
	model.position = Vector3(0, -0.75, 0)
	add_child(model)
	anim = model.find_child("AnimationPlayer", true, false) as AnimationPlayer
	if anim != null and anim.has_animation("movement"):
		anim.play("movement")
	target = get_tree().get_first_node_in_group("player")

func take_damage(amount: float) -> void:
	hp -= amount
	get_tree().call_group("game", "sfx", "hit")
	var tween := create_tween()
	tween.tween_property(model, "scale", Vector3(2.7, 1.7, 2.7), 0.06)
	tween.tween_property(model, "scale", Vector3(2.2, 2.2, 2.2), 0.12)
	_spawn_damage_number(int(amount))
	if hp > 0.0:
		return
	get_tree().call_group("game", "sfx", "death")
	get_tree().call_group("game", "register_kill")
	queue_free()

func _spawn_damage_number(value: int) -> void:
	var label := Label3D.new()
	label.text = str(value)
	label.font_size = 64
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.position = global_position + Vector3(0, 2.0, 0)
	label.modulate = Color(1.0, 0.85, 0.3)
	get_parent().add_child(label)
	var tween := create_tween()
	tween.tween_property(label, "position", label.position + Vector3(0, 1.2, 0), 0.5)
	tween.parallel().tween_property(label, "modulate:a", 0.0, 0.5)
	tween.tween_callback(label.queue_free)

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
