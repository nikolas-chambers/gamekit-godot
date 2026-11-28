extends SceneTree

func _initialize() -> void:
	var paths := [
		"res://Scripts/ActionLevel.gd",
		"res://Scripts/FpsLevel.gd",
		"res://Scripts/RacingLevel.gd"
	]
	for path in paths:
		print("LOADING ", path)
		var script = load(path)
		var node := Node3D.new()
		node.set_script(script)
		root.add_child(node)
		await process_frame
		await physics_frame
		print("OK ", path)
		node.queue_free()
	quit()
