extends StaticBody3D

var marker: Label3D

func set_marker(text: String) -> void:
	if marker != null:
		marker.text = text


@export var display_name: String = "Villager"
@export var kind: String = "giver"

func _ready() -> void:
	add_to_group("npc")
	var outfit_path := "res://Assets/Quaternius/Modular Character Outfits - Fantasy[Standard]/Exports/glTF (Godot-Unreal)/Outfits/"
	var model_path: String = outfit_path + "Male_Ranger.gltf"
	if kind == "turnin":
		model_path = outfit_path + "Female_Ranger.gltf"
	elif kind == "stone":
		model_path = "res://Models/skeleton_warrior.glb"
	var model: Node3D = load(model_path).instantiate()
	if kind == "stone":
		model.scale = Vector3(0.85, 0.85, 0.85)
		model.position = Vector3(0, -0.95, 0)
	add_child(model)
	var shape := CollisionShape3D.new()
	var cshape := CapsuleShape3D.new()
	cshape.radius = 0.5
	cshape.height = 1.8
	shape.shape = cshape
	add_child(shape)
	var label := Label3D.new()
	label.text = display_name
	label.font_size = 44
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.position = Vector3(0, 2.5, 0)
	add_child(label)
	marker = Label3D.new()
	marker.text = ""
	marker.font_size = 96
	marker.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	marker.position = Vector3(0, 3.6, 0)
	marker.modulate = Color(1.0, 0.75, 0.1)
	add_child(marker)

func interact() -> void:
	get_tree().call_group("zone", "npc_interacted", self)
