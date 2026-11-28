extends StaticBody3D

var hp := 60.0

func _ready() -> void:
	add_to_group("enemy")

func take_damage(amount: float) -> void:
	hp -= amount
	if hp > 0.0:
		return
	get_tree().call_group("game", "register_kill")
	queue_free()
