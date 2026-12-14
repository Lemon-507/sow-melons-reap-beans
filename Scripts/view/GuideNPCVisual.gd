extends Node3D
## NPC「阿豆」视觉（D-021；纯视觉，无碰撞，不改逻辑）。
##
## 运行时加载 Astronaut（Quaternius，CC0；缺失时用灰盒占位）；按 AABB 归一到约 1.85m、脚底贴地；
## 默认静态 Idle 站姿（播放 Idle → seek → pause，避免 T-pose/rest 姿势）。模型局部正面 = +Z
## （D-021 四向 yaw 探针实测），经 MODEL_YAW_DEGREES=180 转到 Visual 的 -Z 约定；视觉整体朝向出生点。
## 模型自带的手枪网格（Pistol）在 NPC 身上隐藏（阿豆不拿枪）。
## 不使用 logic 信号；如后续要接 Idle 循环/靠近 Wave，按 D-008 由逻辑发信号、VisualController 分发到这里。

const MODEL_PATH := "res://Assets/Models/Characters/Astronaut/Astronaut.glb"
const TARGET_HEIGHT := 1.85
const MODEL_YAW_DEGREES := 180.0
const IDLE_SUFFIX := "|Idle"
const IDLE_SEEK_TIME := 0.1
## 面向的默认点 = 玩家出生点（M4 重摆后仍朝出生点；可在场景里改）
@export var face_target: Vector3 = Vector3(0.0, 0.0, 13.0)

var _model_holder: Node3D = null
var _model: Node3D = null


func _ready() -> void:
	_model_holder = get_node_or_null("Model") as Node3D
	if _model_holder == null:
		_model_holder = self
	_face_target()
	_load_model()


## 三层契约入口（VisualController 自动调用；暂无需响应的逻辑事件）
func visual_setup(_entity: Node, _controller: Node) -> void:
	pass


func _face_target() -> void:
	var dir := face_target - global_position
	if Vector2(dir.x, dir.z).length() > 0.01:
		# 视觉 -Z 为正面：让 -Z 指向目标
		rotation.y = atan2(-dir.x, -dir.z)


func _load_model() -> void:
	var model: Node3D = null
	if ResourceLoader.exists(MODEL_PATH):
		var scene := load(MODEL_PATH) as PackedScene
		if scene != null:
			model = scene.instantiate() as Node3D
	if model == null:
		model = _make_placeholder()
	_model = model
	_model_holder.add_child(model)
	_hide_held_pistol(model)
	_apply_idle_pose(model)
	_normalize(model)


func _make_placeholder() -> Node3D:
	var root := Node3D.new()
	var body := MeshInstance3D.new()
	var capsule := CapsuleMesh.new()
	capsule.radius = 0.32
	capsule.height = 1.7
	body.mesh = capsule
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.86, 0.86, 0.9, 1.0)
	body.material_override = mat
	root.add_child(body)
	body.position.y = 0.85
	return root


func _hide_held_pistol(model: Node3D) -> void:
	var pistol := model.find_child("Pistol", true, false)
	if pistol is MeshInstance3D:
		(pistol as MeshInstance3D).visible = false


## 默认静态站姿：播 Idle → seek 到自然帧 → pause（保留 AnimationPlayer，方便以后接 Idle/Wave）
func _apply_idle_pose(model: Node3D) -> void:
	var player := model.find_child("AnimationPlayer", true, false) as AnimationPlayer
	if player == null:
		return
	var idle_name := ""
	for name in player.get_animation_list():
		if str(name).ends_with(IDLE_SUFFIX) or str(name) == "Idle":
			idle_name = str(name)
			break
	if idle_name == "":
		return
	player.play(idle_name)
	player.seek(IDLE_SEEK_TIME, true)
	player.pause()


## 按静止姿势（绑定 AABB）归一到 TARGET_HEIGHT，脚底贴地、水平居中；模型正面转到 -Z。
func _normalize(model: Node3D) -> void:
	var box := _local_aabb(model)
	if box.size.y <= 0.001:
		return
	var factor := TARGET_HEIGHT / box.size.y
	model.scale = Vector3.ONE * factor
	model.position = Vector3(-box.get_center().x, -box.position.y, -box.get_center().z) * factor
	model.rotation_degrees.y = MODEL_YAW_DEGREES


## 以 model 自身局部空间（忽略外层 Visual 旋转）统计可见网格的 AABB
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
