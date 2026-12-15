extends Interactable
## 小蘑菇（M3 改版经济，D-015；D-025 改为靠近后按 E 拾取实体物品；D-026 接入新素材 Mushrooms.glb）：
## 地上随机刷新，E 拾取进 5 格物品栏（不堆叠，占 1 格，价值 20 金；可交给阿豆 F 交付换钱）。
## 满格/失败：toast 提示、实体留在原地（不移出分组、不 queue_free）；成功才移出 mushrooms/interactables 并 queue_free。
## 三层拆分：逻辑根 Area3D（碰撞层 2，可被瞄准/不影响移动）+ Visual（D-026 运行时加载 Mushrooms.glb，
## 按可见网格 AABB 归一并贴地；模型缺失/加载失败时用程序化蘑菇作为 fallback，不产生 SCRIPT ERROR）；
## 继承 Interactable 接入玩家 InteractionComponent 的 E 交互（interaction_range = 2.0 在场景里配置）。

const FULL_TOAST := "物品栏已满（5/5），无法拾取"
## D-026：新蘑菇模型（来自 Assets/_inbox/Mushrooms by Danni Bittman - f35tumnmt3N.glb）
const MODEL_PATH := "res://Assets/Models/Items/Mushroom/Mushrooms.glb"
## 目标尺寸：归一后最长边约 0.42m（世界蘑菇 0.35–0.45m 区间，按截图微调）
const TARGET_SIZE := 0.42

## 程序化回退蘑菇配色（仅模型缺失时可见）
const FALLBACK_STEM_COLOR := Color(0.92, 0.9, 0.82, 1)
const FALLBACK_CAP_COLOR := Color(0.72, 0.22, 0.18, 1)

var _visual: Node3D = null
var _collected: bool = false
## 视觉来源："model"（Mushrooms.glb 归一）/ "fallback"（程序化蘑菇）/ ""（未构建）
var _visual_mode: String = ""


func _ready() -> void:
	super._ready()
	add_to_group("mushrooms")
	# 碰撞层/不主动监测等 Area3D 原生属性在 Mushroom.tscn 中配置（逻辑根仍为 Area3D、layer 2）
	_visual = get_node_or_null("Visual") as Node3D
	_build_visual()


func _process(delta: float) -> void:
	# 纯视觉旋转（不影响逻辑/判定）
	if _visual != null:
		_visual.rotation.y += delta * 1.5


## HUD 交互提示（由 InteractionComponent 在玩家进入 interaction_range 时读取）
## → 按 E 拾取 蘑菇（价值 20 金）
func get_prompt(_player: Node) -> String:
	return RunState.format_pickup_prompt("mushroom", RunState.MUSHROOM_PRICE)


## ---- 只读查询（测试/调试用） ----
## 视觉来源："model" / "fallback" / ""
func get_visual_mode() -> String:
	return _visual_mode


func get_model_path() -> String:
	return MODEL_PATH if _visual_mode == "model" else ""


func is_visual_fallback() -> bool:
	return _visual_mode == "fallback"


## 按 E 拾取：成功才入物品栏并移除实体（D-025；满格保持实体；重复同帧调用由 _collected 保护）
func interact(_player: Node) -> void:
	if _collected:
		return
	if get_tree().paused:
		return
	var slot := RunState.add_item("mushroom", RunState.MUSHROOM_PRICE)
	if slot < 0:
		show_toast(FULL_TOAST)
		return
	# 成功后才置位并立即退出分组，避免同一帧内被交互组件/刷新器重复计数
	_collected = true
	remove_from_group("mushrooms")
	remove_from_group("interactables")
	show_toast(RunState.format_pickup_toast("mushroom", RunState.MUSHROOM_PRICE))
	queue_free()


# ================================================================ D-026 视觉构建

## 重建 Visual 子节点：正常环境只显示归一后的 Mushrooms.glb；缺失/失败时构建程序化回退蘑菇。
func _build_visual() -> void:
	if _visual == null:
		return
	for child in _visual.get_children():
		_visual.remove_child(child)
		child.queue_free()
	_visual_mode = ""
	var model := _try_load_model(MODEL_PATH)
	if model != null:
		if _attach_normalized(_visual, model, TARGET_SIZE):
			_visual_mode = "model"
			return
		_free_detached(model)
	_build_fallback_visual(_visual)
	_visual_mode = "fallback"


## 把 content 包进枢轴并按网格 AABB 归一：最长边 = target_size，底部贴 y=0，水平居中。
## 失败时不留下半成品节点并返回 false（content 被摘出、交由调用方释放）。
func _attach_normalized(visual: Node3D, content: Node3D, target_size: float) -> bool:
	var pivot := Node3D.new()
	pivot.name = "Model"
	visual.add_child(pivot)
	pivot.add_child(content)
	var bounds := _collect_mesh_aabb(pivot)
	if not bool(bounds.get("valid", false)):
		pivot.remove_child(content)
		visual.remove_child(pivot)
		pivot.free()
		return false
	var min_v: Vector3 = bounds["min"]
	var max_v: Vector3 = bounds["max"]
	var size := max_v - min_v
	var longest := maxf(size.x, maxf(size.y, size.z))
	if longest <= 0.0001:
		pivot.remove_child(content)
		visual.remove_child(pivot)
		pivot.free()
		return false
	var factor := target_size / longest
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


## 运行时加载 GLB 场景：exists 检查 + load + instantiate；任何一步失败返回 null（不抛错、不打印错误）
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


## 程序化回退蘑菇（旧占位造型只在模型缺失时构建；正常环境不会出现）
func _build_fallback_visual(visual: Node3D) -> void:
	var root := Node3D.new()
	root.name = "FallbackModel"
	var stem_mesh := CylinderMesh.new()
	stem_mesh.top_radius = 0.06
	stem_mesh.bottom_radius = 0.08
	stem_mesh.height = 0.24
	stem_mesh.radial_segments = 12
	stem_mesh.rings = 2
	stem_mesh.material = _make_material(FALLBACK_STEM_COLOR, 0.9)
	var stem := MeshInstance3D.new()
	stem.name = "FallbackStem"
	stem.mesh = stem_mesh
	stem.position = Vector3(0.0, 0.12, 0.0)
	root.add_child(stem)
	var cap_mesh := SphereMesh.new()
	cap_mesh.radius = 0.22
	cap_mesh.height = 0.22
	cap_mesh.radial_segments = 16
	cap_mesh.rings = 8
	cap_mesh.material = _make_material(FALLBACK_CAP_COLOR, 0.85)
	var cap := MeshInstance3D.new()
	cap.name = "FallbackCap"
	cap.mesh = cap_mesh
	cap.position = Vector3(0.0, 0.27, 0.0)
	cap.scale = Vector3(1.0, 0.6, 1.0)
	root.add_child(cap)
	visual.add_child(root)


func _make_material(color: Color, roughness: float) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = roughness
	return material


## 把已摘出的临时节点释放（安全判空）
func _free_detached(node: Node) -> void:
	if node == null or not is_instance_valid(node):
		return
	if node.get_parent() != null:
		node.get_parent().remove_child(node)
	node.free()
