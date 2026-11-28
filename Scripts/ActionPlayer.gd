extends CharacterBody3D

const SPEED := 7.0
const SPRINT_SPEED := 11.0
const DASH_SPEED := 14.0
const JUMP_SPEED := 7.0

var hp := 200.0
var max_hp := 200.0
var alive := true
var attack_cd := 0.0
var attack_anim := 0.0
var heavy_cd := 0.0
var dash_time := 0.0
var dash_dir := Vector3.ZERO
var hit_time := 0.0
var invuln := 0.0
var combo := 0
var anim: AnimationPlayer
var model: Node3D

func _ready() -> void:
	add_to_group("player")
	var shape := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.45
	capsule.height = 1.8
	shape.shape = capsule
	add_child(shape)
	var packed: PackedScene = load("res://Models/knight.glb")
	model = packed.instantiate()
	model.scale = Vector3(0.55, 0.55, 0.55)
	model.position = Vector3(0, -0.9, 0)
	add_child(model)
	anim = model.find_child("AnimationPlayer", true, false) as AnimationPlayer
	var hand := model.find_child("handslot_r", true, false)
	if hand != null:
		var sword: Node = load("res://Models/sword_1handed.glb").instantiate()
		sword.name = "Sword"
		hand.add_child(sword)
	_play("Idle")

func _play(name: String, fallback: String = "") -> void:
	if anim == null:
		return
	var chosen := name
	if not anim.has_animation(chosen) and fallback != "" and anim.has_animation(fallback):
		chosen = fallback
	if not anim.has_animation(chosen):
		return
	if anim.current_animation != chosen:
		anim.play(chosen, 0.12)

func take_damage(amount: float) -> void:
	if not alive or invuln > 0.0:
		return
	invuln = 0.7
	hp = maxf(0.0, hp - amount)
	hit_time = 0.3
	GameKit.hit_stop = 0.05
	get_tree().call_group("game", "sfx", "hurt")
	get_tree().call_group("game", "camera_shake", 0.5)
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
	var iv := Input.get_vector("move_left", "move_right", "move_back", "move_forward") + GameKit.touch_move
	var wish := (Vector3(0, 0, -1) * iv.y + Vector3(1, 0, 0) * iv.x).normalized()
	attack_cd -= dt
	attack_anim -= dt
	heavy_cd -= dt
	hit_time -= dt
	invuln -= dt
	var dodge: bool = Input.is_action_just_pressed("dodge") or GameKit.touch_flags.get("dodge", false)
	if dodge and wish.length() > 0.1 and dash_time <= 0.0:
		GameKit.touch_flags["dodge"] = false
		dash_time = 0.28
		dash_dir = -wish
		invuln = maxf(invuln, 0.35)
		get_tree().call_group("game", "sfx", "dodge")
	if dash_time > 0.0:
		dash_time -= dt
	var jump: bool = Input.is_action_just_pressed("jump") or GameKit.touch_flags.get("jump", false)
	if jump and is_on_floor():
		GameKit.touch_flags["jump"] = false
		velocity.y = JUMP_SPEED
		_play("Jump_Start")
	if is_on_floor() and velocity.y < 0.0:
		velocity.y = -1.0
	velocity.y -= 18.0 * dt
	var sprinting: bool = Input.is_action_pressed("sprint") or GameKit.held_touch("sprint")
	var speed := DASH_SPEED if dash_time > 0.0 else (SPRINT_SPEED if sprinting else SPEED)
	var move := dash_dir if dash_time > 0.0 else wish
	velocity.x = move.x * speed
	velocity.z = move.z * speed
	move_and_slide()
	if wish.length() > 0.1:
		model.rotation.y = atan2(wish.x, wish.z)
	if hit_time <= 0.0 and attack_anim <= 0.0:
		if dash_time > 0.0:
			_play("Dodge_Backward", "Dodge_Forward")
		elif wish.length() > 0.1:
			_play("Running_A")
		else:
			_play("Idle")
	var heavy: bool = Input.is_action_just_pressed("heavy") or GameKit.touch_flags.get("heavy", false)
	if heavy and heavy_cd <= 0.0 and attack_cd <= 0.0:
		GameKit.touch_flags["heavy"] = false
		heavy_cd = 0.9
		attack_cd = 0.85
		attack_anim = 0.7
		var heavy_facing := Vector3(sin(model.rotation.y), 0, cos(model.rotation.y))
		_play("2H_Melee_Attack_Spin", "2H_Melee_Attack_Slice")
		get_tree().call_group("game", "sfx", "swing")
		get_tree().call_group("game", "camera_shake", 0.55)
		GameKit.hit_stop = 0.09
		_spawn_sweep(heavy_facing, true)
		var heavy_query := PhysicsShapeQueryParameters3D.new()
		var heavy_sphere := SphereShape3D.new()
		heavy_sphere.radius = 3.6
		heavy_query.shape = heavy_sphere
		heavy_query.transform = Transform3D(Basis.IDENTITY, global_position + heavy_facing * 1.5 + Vector3(0, 1.0, 0))
		heavy_query.exclude = [self]
		var heavy_hits := get_world_3d().direct_space_state.intersect_shape(heavy_query, 32)
		for heavy_hit in heavy_hits:
			var heavy_col = heavy_hit["collider"]
			if heavy_col == self:
				continue
			if heavy_col != null and heavy_col.has_method("take_damage"):
				get_tree().call_group("game", "damage_number", heavy_col.global_position, 130, true)
				heavy_col.take_damage(130.0)
		return
	var attack: bool = Input.is_action_just_pressed("attack") or GameKit.touch_flags.get("attack", false)
	if not attack or attack_cd > 0.0:
		return
	GameKit.touch_flags["attack"] = false
	attack_cd = 0.3
	attack_anim = 0.34
	combo = (combo + 1) % 3
	_play("1H_Melee_Attack_Chop" if combo == 0 else "1H_Melee_Attack_Slice_Horizontal")
	get_tree().call_group("game", "sfx", "swing")
	get_tree().call_group("game", "camera_shake", 0.18)
	var facing := Vector3(sin(model.rotation.y), 0, cos(model.rotation.y))
	_spawn_sweep(facing)
	var query := PhysicsShapeQueryParameters3D.new()
	var sphere := SphereShape3D.new()
	sphere.radius = 2.2
	query.shape = sphere
	query.transform = Transform3D(Basis.IDENTITY, global_position + facing * 1.7 + Vector3(0, 0.9, 0))
	query.exclude = [self]
	var hits := get_world_3d().direct_space_state.intersect_shape(query, 32)
	var crit: bool = combo == 0
	var damage: float = 95.0 if crit else 45.0
	for hit in hits:
		var col = hit["collider"]
		if col == self:
			continue
		if col != null and col.has_method("take_damage"):
			get_tree().call_group("game", "damage_number", col.global_position, int(damage), crit)
			col.take_damage(damage)

func _spawn_sweep(facing: Vector3, heavy: bool = false) -> void:
	var right := Vector3(facing.z, 0, -facing.x)
	var count := 13 if heavy else 9
	var spread := 100.0 if heavy else 70.0
	for i in range(count):
		var a := deg_to_rad(-spread + float(i) * (spread * 2.0 / float(count - 1)))
		var direction := (facing * cos(a) + right * sin(a)).normalized()
		var spark := MeshInstance3D.new()
		var sphere := SphereMesh.new()
		sphere.radius = 0.2 if heavy else 0.14
		sphere.height = 0.4 if heavy else 0.28
		spark.mesh = sphere
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(1.0, 0.4, 0.1) if heavy else Color(1.0, 0.72, 0.2)
		mat.emission = mat.albedo_color
		mat.emission_energy_multiplier = 3.0
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		spark.material_override = mat
		spark.position = global_position + Vector3(0, 1.0, 0) + direction * (1.8 if heavy else 1.4)
		get_parent().add_child(spark)
		var tween := create_tween()
		tween.tween_property(spark, "position", spark.position + direction * (2.6 if heavy else 1.8), 0.22)
		tween.parallel().tween_property(spark, "scale", Vector3(0.2, 0.2, 0.2), 0.22)
		tween.tween_callback(spark.queue_free)
