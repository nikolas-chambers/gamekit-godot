extends SceneTree

func _initialize() -> void:
	root.size = Vector2i(960, 640)
	var a := Node3D.new()
	a.set_script(load("res://Scripts/ArenaLevel.gd"))
	root.add_child(a)
	for i in range(8): await process_frame
	var img: Image = root.get_texture().get_image()
	img.save_png("res://Art/arena_preview.png")
	print("saved")
	quit()
