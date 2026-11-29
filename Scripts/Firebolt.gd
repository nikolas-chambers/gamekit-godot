extends Node3D

var velocity := Vector3.FORWARD
var speed := 22.0
var damage := 30.0
var life := 2.5
var homing_target: Node3D

func _ready() -> void:
	var mesh := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = 0.22
	sphere.height = 0.44
	mesh.mesh = sphere
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(1.0, 0.35, 0.05)
	mat.emission = Color(1.0, 0.3, 0.02)
	mat.emission_energy_multiplier = 4.0
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mesh.material_override = mat
	add_child(mesh)

func _process(dt: float) -> void:
	if is_instance_valid(homing_target):
		var aim: Vector3 = (homing_target.global_position - global_position).normalized()
		velocity = velocity.lerp(aim, clampf(dt * 8.0, 0.0, 1.0)).normalized()
	life -= dt
	if life <= 0.0:
		queue_free()
		return
	var from := global_position
	var to := from + velocity * speed * dt
	var query := PhysicsRayQueryParameters3D.create(from, to)
	var owner := get_tree().get_first_node_in_group("player")
	if owner != null:
		query.exclude = [owner]
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if hit.has("collider"):
		var col = hit["collider"]
		if col != null and col.has_method("take_damage"):
			col.take_damage(damage)
			get_tree().call_group("game", "damage_number", hit["position"], int(damage), false)
		queue_free()
		return
	global_position = to
