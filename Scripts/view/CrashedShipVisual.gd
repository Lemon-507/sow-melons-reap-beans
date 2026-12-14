extends Node3D
## 坠毁飞船「瓜豆号」视觉（D-021；纯视觉，无碰撞、无逻辑脚本）。
##
## 运行时加载 Spaceship（Quaternius，CC0；缺失时用灰盒占位）；按 AABB 归一到约 4.6m 长；
## 半埋 + 倾斜 + 偏转做坠毁感；模型自带任何动画一律冻结（不参与玩法）。
## 碰撞在 CrashedShip 根下的 Collision（StaticBody3D，layer 1）单独提供。

const MODEL_PATH := "res://Assets/Models/Props/Spaceship/Spaceship.glb"
const TARGET_LENGTH := 4.6
const YAW_DEGREES := 160.0
const TILT_DEGREES := Vector3(-6.0, 0.0, 9.0)
const SINK_DEPTH := 0.22

var _model: Node3D = null


func _ready() -> void:
	_load_model()


func _load_model() -> void:
	var holder := get_node_or_null("Model") as Node3D
	if holder == null:
		holder = self
	var model: Node3D = null
	if ResourceLoader.exists(MODEL_PATH):
		var scene := load(MODEL_PATH) as PackedScene
		if scene != null:
			model = scene.instantiate() as Node3D
	if model == null:
		model = _make_placeholder()
	_model = model
	holder.add_child(model)
	_freeze_animations(model)
	var box := _local_aabb(model)
	var longest := maxf(box.size.x, maxf(box.size.y, box.size.z))
	var factor := TARGET_LENGTH / maxf(longest, 0.001)
	model.scale = Vector3.ONE * factor
	model.position = Vector3(-box.get_center().x, -box.position.y, -box.get_center().z) * factor
	model.position.y -= SINK_DEPTH
	model.rotation_degrees = Vector3(TILT_DEGREES.x, YAW_DEGREES + TILT_DEGREES.y, TILT_DEGREES.z)


func _make_placeholder() -> Node3D:
	var root := Node3D.new()
	var hull := MeshInstance3D.new()
	var hull_mesh := BoxMesh.new()
	hull_mesh.size = Vector3(4.2, 0.8, 1.8)
	hull.mesh = hull_mesh
	var hull_mat := StandardMaterial3D.new()
	hull_mat.albedo_color = Color(0.78, 0.42, 0.68, 1.0)
	hull.material_override = hull_mat
	root.add_child(hull)
	hull.position.y = 0.5
	var fin := MeshInstance3D.new()
	var fin_mesh := BoxMesh.new()
	fin_mesh.size = Vector3(0.8, 0.8, 1.8)
	fin.mesh = fin_mesh
	fin.material_override = hull_mat
	root.add_child(fin)
	fin.position = Vector3(-1.5, 1.0, 0.0)
	return root


func _freeze_animations(model: Node3D) -> void:
	var player := model.find_child("AnimationPlayer", true, false) as AnimationPlayer
	if player != null:
		player.stop()
		player.active = false


func _local_aabb(model: Node3D) -> AABB:
	var box := AABB()
	var has_box := false
	var stack: Array = [{"node": model, "xform": model.transform}]
	while not stack.is_empty():
		var item: Dictionary = stack.pop_back()
		var node: Node = item["node"]
		var xform: Transform3D = item["xform"]
		if node is MeshInstance3D:
			var mesh_node := node as MeshInstance3D
			if mesh_node.mesh != null and mesh_node.visible:
				var b: AABB = xform * mesh_node.mesh.get_aabb()
				box = b if not has_box else box.merge(b)
				has_box = true
		for child in node.get_children():
			if child is Node3D:
				stack.append({"node": child, "xform": xform * (child as Node3D).transform})
	return box
