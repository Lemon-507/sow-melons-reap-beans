class_name CrashedShip
extends StaticBody3D
## 坠毁货船「瓜豆号」：碰撞 4.4×1.35×2.9（中心 y=0.6），视觉半埋倾斜。

const MODEL_PATH := "res://Assets/Models/Props/Spaceship/Spaceship.glb"
const COLLISION_SIZE := Vector3(4.4, 1.35, 2.9)
const COLLISION_CENTER_Y := 0.6

var _visual: Node3D


func _ready() -> void:
	collision_layer = 1
	collision_mask = 0
	var shape_node := CollisionShape3D.new()
	shape_node.name = "CollisionShape3D"
	var box := BoxShape3D.new()
	box.size = COLLISION_SIZE
	shape_node.shape = box
	shape_node.position = Vector3(0.0, COLLISION_CENTER_Y, 0.0)
	add_child(shape_node)
	_visual = Node3D.new()
	_visual.name = "Visual"
	add_child(_visual)
	var model := ModelUtil.create_model(_visual, MODEL_PATH, {
		"name": "SpaceshipModel",
		"target_longest": 4.6,
		"yaw": 160.0,
		"pitch": -6.0,
		"roll": 9.0,
		"bottom": true,
	})
	if model != null:
		model.position.y -= 0.22
	else:
		_build_fallback()


func _build_fallback() -> void:
	var pink := ModelUtil.make_standard_material(Color(0.72, 0.22, 0.62))
	var hull := MeshInstance3D.new()
	hull.name = "FallbackHull"
	var hull_mesh := BoxMesh.new()
	hull_mesh.size = Vector3(4.2, 0.8, 1.8)
	hull.mesh = hull_mesh
	hull.material_override = pink
	hull.position = Vector3(0.0, 0.55, 0.0)
	_visual.add_child(hull)
	var tail := MeshInstance3D.new()
	tail.name = "FallbackTail"
	var tail_mesh := BoxMesh.new()
	tail_mesh.size = Vector3(0.8, 0.8, 1.8)
	tail.mesh = tail_mesh
	tail.material_override = pink
	tail.position = Vector3(-1.7, 1.0, 0.0)
	_visual.add_child(tail)
