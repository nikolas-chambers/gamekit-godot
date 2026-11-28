extends StaticBody3D

@export var display_name: String = "Villager"
@export var kind: String = "giver"

func _ready() -> void:
	add_to_group("npc")
	var mesh := MeshInstance3D.new()
	var capsule := CapsuleMesh.new()
	capsule.radius = 0.4
	capsule.height = 1.8
	mesh.mesh = capsule
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.42, 0.42, 0.44) if kind == "stone" else (Color(0.6, 0.45, 0.3) if kind == "giver" else Color(0.3, 0.45, 0.6))
	mesh.material_override = mat
	add_child(mesh)
	var shape := CollisionShape3D.new()
	var cshape := CapsuleShape3D.new()
	cshape.radius = 0.5
	cshape.height = 1.8
	shape.shape = cshape
	add_child(shape)
	var label := Label3D.new()
	label.text = display_name
	label.font_size = 52
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.position = Vector3(0, 2.3, 0)
	add_child(label)

func interact() -> void:
	get_tree().call_group("zone", "npc_interacted", self)
