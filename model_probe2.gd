extends SceneTree

func _initialize() -> void:
	for path in ["res://Models/knight.glb", "res://Models/minion-a01.glb", "res://Models/police.glb"]:
		var packed: PackedScene = load(path)
		if packed == null:
			print(path, " FAILED")
			continue
		var node := packed.instantiate()
		var aabb: AABB = AABB()
		var first := true
		for mesh in node.find_children("*", "MeshInstance3D", true, false):
			var m := mesh as MeshInstance3D
			if m.mesh == null:
				continue
			var box := m.mesh.get_aabb()
			box.position += m.position
			if first:
				aabb = box
				first = false
			else:
				aabb = aabb.merge(box)
		print(path, " size=", aabb.size, " pos=", aabb.position)
		node.free()
	quit()
