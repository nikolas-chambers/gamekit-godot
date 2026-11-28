extends RigidBody3D

func _ready() -> void:
	axis_lock_angular_x = true
	axis_lock_angular_z = true
	angular_damping = 2.0
	linear_damping = 0.3
	mass = 900.0

func _integrate_forces(_state: PhysicsDirectBodyState3D) -> void:
	var iv := Input.get_vector("move_left", "move_right", "move_back", "move_forward") + GameKit.touch_move
	var fwd := -transform.basis.z.normalized()
	apply_central_force(fwd * iv.y * 3000.0)
	angular_velocity.y = lerp(angular_velocity.y, -iv.x * 2.5, 0.15)
	apply_central_force(Vector3.DOWN * mass * 12.0)
