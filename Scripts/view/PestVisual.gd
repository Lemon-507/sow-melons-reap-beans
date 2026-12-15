extends Node3D
## 害虫视觉层（D-032：纯视觉，无逻辑/无碰撞）。
##
## 运行时加载 Ladybug.glb（Poly by Google，CC-BY 3.0），按可见 MeshInstance3D 合并 AABB 的
## 最长边归一到 0.30m，并把 AABB 三轴居中到 Visual 原点（与根节点/碰撞球心对齐；不做底部贴地）。
## 模型缺失/加载失败时只显示 Pest.tscn 原有的 Visual/Body 红球（fallback），不产生 SCRIPT ERROR。
## 本脚本不读写 Pest 逻辑/HP/绕圈/瞄准/碰撞；不新增动画/粒子/受击表现。

const MODEL_PATH := "res://Assets/Models/Props/Pest/Ladybug.glb"
## 归一化目标：合并 AABB 的最长边（米）
const TARGET_SIZE := 0.30

var _body: MeshInstance3D = null
var _visual_mode: String = ""
var _model_path_loaded: String = ""


func _ready() -> void:
	_body = get_node_or_null("Body") as MeshInstance3D
	_build_visual(MODEL_PATH)


## 构建视觉（也供测试用缺失路径验证安全回退与重建）。
## 先清理旧的 Visual/Model 并恢复 fallback，再安全加载并归一模型；任何一步失败只显示旧红球。
func _build_visual(path: String = MODEL_PATH) -> void:
	_clear_model()
	_visual_mode = ""
	_model_path_loaded = ""
	_body = get_node_or_null("Body") as MeshInstance3D
	if _body != null:
		_body.visible = true
	var model := _try_load_model(path)
	if model != null:
		if _attach_normalized(model):
			_model_path_loaded = path
			_visual_mode = "model"
			if _body != null:
				_body.visible = false
			return
		_free_detached(model)
	_visual_mode = "fallback"


## 视觉来源："model"（Ladybug 归一）/ "fallback"（旧红球）/ ""（尚未构建）
func get_visual_mode() -> String:
	return _visual_mode


## 当前实际加载的模型路径（fallback / 未构建时为空）
func get_model_path() -> String:
	return _model_path_loaded


func is_visual_fallback() -> bool:
	return _visual_mode == "fallback"


## 把 content 包进 Visual/Model 枢轴并按合并 AABB 归一：最长边 = TARGET_SIZE，三轴居中于 Visual 原点。
## 失败时不留下半成品节点并返回 false（content 被摘出、交由调用方释放）。
func _attach_normalized(content: Node3D) -> bool:
	var pivot := Node3D.new()
	pivot.name = "Model"
	add_child(pivot)
	pivot.add_child(content)
	var bounds := _collect_mesh_aabb(pivot)
	if not bool(bounds.get("valid", false)):
		pivot.remove_child(content)
		remove_child(pivot)
		pivot.free()
		return false
	var min_v: Vector3 = bounds["min"]
	var max_v: Vector3 = bounds["max"]
	var size := max_v - min_v
	var longest := maxf(size.x, maxf(size.y, size.z))
	if longest <= 0.0001:
		pivot.remove_child(content)
		remove_child(pivot)
		pivot.free()
		return false
	var factor := TARGET_SIZE / longest
	var center := (min_v + max_v) * 0.5
	pivot.scale = Vector3.ONE * factor
	pivot.position = -center * factor
	return true


## 统计 root 子树里全部可见 MeshInstance3D 的合并 AABB（相对于 root 的本地坐标，含各节点变换）
func _collect_mesh_aabb(root: Node3D) -> Dictionary:
	var min_v := Vector3(INF, INF, INF)
	var max_v := Vector3(-INF, -INF, -INF)
	var found := false
	var stack: Array = [{"node": root, "xform": Transform3D.IDENTITY}]
	while not stack.is_empty():
		var entry: Dictionary = stack.pop_back()
		var node: Node = entry["node"]
		var xform: Transform3D = entry["xform"]
		if node is Node3D:
			xform = xform * (node as Node3D).transform
		if node is MeshInstance3D:
			var mi := node as MeshInstance3D
			if mi.mesh != null and mi.visible:
				var box: AABB = xform * mi.get_aabb()
				min_v = Vector3(minf(min_v.x, box.position.x), minf(min_v.y, box.position.y), minf(min_v.z, box.position.z))
				max_v = Vector3(maxf(max_v.x, box.end.x), maxf(max_v.y, box.end.y), maxf(max_v.z, box.end.z))
				found = true
		for child in node.get_children():
			stack.append({"node": child, "xform": xform})
	return {"valid": found, "min": min_v, "max": max_v}


## 运行时加载 GLB 场景：exists 检查 + load + instantiate；任何一步失败返回 null（不抛错）
func _try_load_model(path: String) -> Node3D:
	if path.is_empty():
		return null
	if not ResourceLoader.exists(path):
		return null
	var resource: Resource = ResourceLoader.load(path)
	if resource == null:
		return null
	var scene := resource as PackedScene
	if scene == null:
		return null
	var instance: Node = scene.instantiate()
	if instance == null:
		return null
	var model := instance as Node3D
	if model == null:
		instance.free()
		return null
	return model


## 清理旧的 Visual/Model（含子节点），让 fallback Body 回到唯一可见状态
func _clear_model() -> void:
	var old_model := get_node_or_null("Model")
	if old_model != null:
		remove_child(old_model)
		old_model.free()


## 把已摘出的临时节点释放（安全判空）
func _free_detached(node: Node) -> void:
	if node == null or not is_instance_valid(node):
		return
	if node.get_parent() != null:
		node.get_parent().remove_child(node)
	node.free()
