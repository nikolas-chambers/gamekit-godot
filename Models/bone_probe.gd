extends SceneTree

func _initialize() -> void:
	var n = load("res://Models/knight.glb").instantiate()
	for c in n.find_children("*", "Node3D", true, false):
		var nm = c.name.to_lower()
		if nm.contains("hand") or nm.contains("weapon") or nm.contains("bone"): print(c.name)
	quit()
