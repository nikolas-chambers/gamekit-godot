extends SceneTree

func _initialize() -> void:
	for path in ["res://Audio/dungeon_ambience.wav", "res://Audio/dungeon_music.wav", "res://Audio/swing.wav"]:
		var s = load(path)
		print(path, " class=", s.get_class(), " len=", s.get_length(), " data=", s.data.size(), " frames=", s.get_frame_count())
	print("master mute=", AudioServer.is_bus_mute(0), " vol=", AudioServer.get_bus_volume_db(0))
	quit()
