extends SceneTree

func _initialize() -> void:
	for path in ["res://Models/knight.glb", "res://Models/minion-a01.glb", "res://Models/minion-b01.glb", "res://Models/police.glb"]:
		var packed: PackedScene = load(path)
		if packed == null:
			print(path, " FAILED")
			continue
		var node := packed.instantiate()
		var clips := []
		var ap := node.find_child("AnimationPlayer", true, false) as AnimationPlayer
		if ap != null:
			for name in ap.get_animation_list():
				clips.append(name)
		print(path, " | nodes: ", node.get_child_count(), " | clips: ", clips)
		node.free()
	quit()
