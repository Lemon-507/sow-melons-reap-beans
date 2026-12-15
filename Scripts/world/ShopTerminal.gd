extends Interactable
## 自动售货机终端（M3-S2；D-023 术语统一；D-027 接入 Vending Machine 美术资源；D-028 朝向调整）：
## 靠近按 E 打开自动售货机面板（暂停游戏，ESC 关闭）；提示/交互距离/碰撞与商品逻辑均不变。
##
## 三层拆分（D-008）：逻辑根 Node3D（本脚本，继承 Interactable，interactables 组）+
## Visual（D-027 运行时加载 VendingMachine.glb，按网格 AABB 高度归一到 2.0m、底部贴地；D-028 固定 yaw 180°：
## 背靠飞船、正面朝世界 -Z，与玩家初始朝向一致；缺失/加载失败时构建旧黄色长方体回退，不产生 SCRIPT ERROR）
## + Body/Shape（StaticBody3D + BoxShape3D，
## 0.8×2.0×0.4、中心 y=1，保持 Level01 布局/阻挡不变）。

## 新模型路径（来自 Assets/_inbox/Vending Machine by J-Toastie - ZhziWexNWk.glb）
const MODEL_PATH := "res://Assets/Models/Props/VendingMachine/VendingMachine.glb"
## 归一目标高度（米）；与旧黄盒占位高度一致，避免明显改变商店在场景中的体量。
const TARGET_HEIGHT := 2.0
## 模型正面为局部 +Z；D-028：Level01 的 ShopTerminal 在 (-5.269635,0,10.200746)，背靠飞船
## （CrashedShip 在 (-5.8,0,13)）。旋转 180° 后正面朝世界 -Z（与玩家初始朝向一致），背面朝 +Z 即飞船方向。
const MODEL_YAW_DEGREES := 180.0
## 模型缺失时的旧外观回退（与原场景灰盒视觉一致）
const FALLBACK_SIZE := Vector3(0.8, 2.0, 0.4)
const FALLBACK_COLOR := Color(0.95, 0.8, 0.15, 1)

var _visual: Node3D = null
## 视觉来源："model"（VendingMachine.glb 归一）/ "fallback"（旧黄色长方体回退）/ ""（未构建）
var _visual_mode: String = ""
var _model_path_loaded: String = ""


func _ready() -> void:
	super._ready()
	if prompt_text == "按 E 交互":
		prompt_text = "自动售货机：按 E 打开（购买种子/武器/补给）"
	_visual = get_node_or_null("Visual") as Node3D
	_build_visual()


func interact(_player: Node) -> void:
	var panel := get_tree().get_first_node_in_group("shop_panel")
	if panel and panel.has_method("open"):
		panel.call("open")
	else:
		show_toast("自动售货机面板未加载（场景缺少 ShopPanel）")


# ================================================================ 只读查询（测试/调试用）

## 视觉来源："model" / "fallback" / ""
func get_visual_mode() -> String:
	return _visual_mode


## 当前实际加载的模型路径（fallback / 未构建时为空）
func get_model_path() -> String:
	return _model_path_loaded


func is_visual_fallback() -> bool:
	return _visual_mode == "fallback"


func get_visual_node() -> Node3D:
	return _visual


# ================================================================ D-027 视觉构建

## 重建 Visual 子节点：正常环境只显示归一后的 VendingMachine.glb；缺失/失败时构建旧黄色长方体回退。
## path_override 仅供测试/调试注入缺失路径，正常运行时为空。
func _build_visual(path_override: String = "") -> void:
	if _visual == null:
		return
	for child in _visual.get_children():
		_visual.remove_child(child)
		child.queue_free()
	_visual_mode = ""
	_model_path_loaded = ""
	var path := MODEL_PATH if path_override.is_empty() else path_override
	var model := _try_load_model(path)
	if model != null:
		if _attach_normalized(_visual, model):
			_visual_mode = "model"
			_model_path_loaded = path
			return
		_free_detached(model)
	_build_fallback_visual(_visual)
	_visual_mode = "fallback"


## 把 content 包进枢轴并按网格 AABB 归一：高度 = TARGET_HEIGHT、底部贴 y=0、水平居中；正面朝向出生点。
## 失败时不留下半成品节点并返回 false（content 被摘出、交由调用方释放）。
func _attach_normalized(visual: Node3D, content: Node3D) -> bool:
	var pivot := Node3D.new()
	pivot.name = "Model"
	visual.add_child(pivot)
	pivot.add_child(content)
	content.rotation_degrees.y = MODEL_YAW_DEGREES
	var bounds := _collect_mesh_aabb(pivot)
	if not bool(bounds.get("valid", false)):
		pivot.remove_child(content)
		visual.remove_child(pivot)
		pivot.free()
		return false
	var min_v: Vector3 = bounds["min"]
	var max_v: Vector3 = bounds["max"]
	var size := max_v - min_v
	if size.y <= 0.0001:
		pivot.remove_child(content)
		visual.remove_child(pivot)
		pivot.free()
		return false
	var factor := TARGET_HEIGHT / size.y
	var center := (min_v + max_v) * 0.5
	pivot.scale = Vector3.ONE * factor
	pivot.position = Vector3(-center.x * factor, -min_v.y * factor, -center.z * factor)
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


## 旧黄色长方体（与旧 ShopTerminal 占位外观一致；仅模型缺失/加载失败时的安全回退）
func _build_fallback_visual(visual: Node3D) -> void:
	var mesh := BoxMesh.new()
	mesh.size = FALLBACK_SIZE
	var material := StandardMaterial3D.new()
	material.albedo_color = FALLBACK_COLOR
	mesh.material = material
	var mi := MeshInstance3D.new()
	mi.name = "FallbackBox"
	mi.mesh = mesh
	mi.position = Vector3(0.0, FALLBACK_SIZE.y * 0.5, 0.0)
	visual.add_child(mi)


## 把已摘出的临时节点释放（安全判空）
func _free_detached(node: Node) -> void:
	if node == null or not is_instance_valid(node):
		return
	if node.get_parent() != null:
		node.get_parent().remove_child(node)
	node.free()
