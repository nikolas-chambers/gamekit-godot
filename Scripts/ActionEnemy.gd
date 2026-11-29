extends CharacterBody3D

var max_hp := 45.0
var hp := 45.0
var damage_scale := 1.0
var target: Node3D
var home := Vector3.ZERO
var wander_point := Vector3.ZERO
var wander_timer := 0.0
var aggro := false
var aggro_radius := 5.5
var leash := 12.0
var attack_cd := 0.0
var anim: AnimationPlayer
var model: Node3D
var is_zombie := false

func _ready() -> void:
	add_to_group("enemy")
	var shape := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.45
	capsule.height = 1.8
	shape.shape = capsule
	add_child(shape)
	var options := ["skeleton_minion", "skeleton_warrior", "kenney_zombie"]
	var model_name: String = options[randi() % options.size()]
	is_zombie = model_name == "kenney_zombie"
	model = load("res://Models/" + model_name + ".glb").instantiate()
	if is_zombie:
		model.scale = Vector3(2.8, 2.8, 2.8)
		model.position = Vector3(0, -0.6, 0)
	else:
		model.scale = Vector3(0.85, 0.85, 0.85)
		model.position = Vector3(0, -0.95, 0)
	add_child(model)
	anim = model.find_child("AnimationPlayer", true, false) as AnimationPlayer
	_play("idle", "Idle")
	target = get_tree().get_first_node_in_group("player")
	home = global_position

func _play(primary: String, fallback: String) -> void:
	if anim == null:
		return
	var chosen := fallback
	if anim.has_animation(primary):
		chosen = primary
	elif not anim.has_animation(fallback):
		return
	if anim.current_animation != chosen:
		anim.play(chosen, 0.15)

func set_home(pos: Vector3) -> void:
	home = pos
	wander_point = pos

func configure(hp_scale: float, damage_mult: float) -> void:
	max_hp = 45.0 * hp_scale
	hp = max_hp
	damage_scale = damage_mult

func take_damage(amount: float) -> void:
	hp -= amount
	aggro = true
	get_tree().call_group("game", "sfx", "hit")
	var tween := create_tween()
	tween.tween_property(model, "scale", model.scale * Vector3(1.15, 0.85, 1.15), 0.06)
	tween.tween_property(model, "scale", Vector3(0.85, 0.85, 0.85) if not is_zombie else Vector3(2.8, 2.8, 2.8), 0.12)
	if hp > 0.0:
		return
	_play("die", "Death_A")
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
	wander_timer -= dt
	if not aggro and wander_timer <= 0.0:
		wander_timer = randf_range(2.0, 5.0)
		wander_point = home + Vector3(randf_range(-4.0, 4.0), 0, randf_range(-4.0, 4.0))
	var destination := wander_point if not aggro else target.global_position
	var to := destination - global_position
	var planar := Vector3(to.x, 0, to.z)
	var far := planar.length()
	var moving := false
	if far > 1.7:
		var speed := 3.0 if aggro else 1.1
		velocity.x = planar.normalized().x * speed
		velocity.z = planar.normalized().z * speed
		model.rotation.y = atan2(planar.x, planar.z)
		moving = true
	else:
		velocity.x = 0.0
		velocity.z = 0.0
	if is_on_floor() and velocity.y < 0.0:
		velocity.y = -1.0
	velocity.y -= 18.0 * dt
	move_and_slide()
	if moving:
		_play("walking", "Running_A")
	else:
		_play("idle", "Idle")
	if aggro and dist <= 1.8 and attack_cd <= 0.0:
		attack_cd = 2.0
		_play("attack-melee-left", "1H_Melee_Attack_Chop")
		if target.has_method("take_damage"):
			target.take_damage(6.0 * damage_scale)
