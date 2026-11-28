extends SceneTree

func _initialize() -> void:
	var s := load("res://Audio/ambience.wav")
	print("class=", s.get_class())
	for p in ClassDB.class_get_property_list(s.get_class(), true):
		var n: String = p["name"]
		if n.contains("loop"):
			print(n, " = ", s.get(n))
	quit()
