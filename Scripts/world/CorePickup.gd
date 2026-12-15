extends Interactable
## 核心掉落物（M3-S1；D-019 区分基础 / 强化；D-023 术语统一；D-025 改为 E 拾取实体物品；
## D-026 接入新模型 Gem.glb / GemGreen.glb）：
## - 基础核心 kind="normal"：萝卜怪掉落（基础 100）；拾取后作为 1 件物品进 5 格物品栏（步枪门槛 / 交给阿豆换钱）
## - 强化核心 kind="elite"：强化萝卜怪掉落（基础 300）；拾取后作为 1 件物品进 5 格物品栏（霸主南瓜仪式 / 交给阿豆换钱）
## 根仍为 Area3D（layer 2、不阻挡移动），继承 Interactable 加入 interactables 组；interaction_range = 2.0 在 tscn 配置。
## 满格/失败：toast「物品栏已满（5/5），无法拾取」、保持原地；成功：RunState.add_item（置 guide 标记）+ toast + 音效 + 移出分组 + queue_free。
## 视觉（D-026）：Visual 下运行时加载 Gem.glb（基础）/ GemGreen.glb（强化，视觉约 1.3×），
## 按可见网格 AABB 归一并居中于根（保持旧核心悬浮在根位置的拾取手感）；以模型原材质为主，
## 不强行套旧颜色。模型缺失/加载失败时退回旧青/橙金发光球（仅 fallback），不产生 SCRIPT ERROR。
## 旋转只作用于 Visual，不影响交互/碰撞。

const KIND_NORMAL := "normal"
const KIND_ELITE := "elite"
## 基础核心 fallback 外观（青）与强化核心 fallback 外观（橙金）
const NORMAL_COLOR := Color(0.3, 0.95, 0.95, 1)
const NORMAL_EMISSION := Color(0.2, 0.9, 0.9, 1)
## 强化核心外观（橙金）
const ELITE_COLOR := Color(1.0, 0.62, 0.12, 1)
const ELITE_EMISSION := Color(1.0, 0.45, 0.05, 1)
const ELITE_SCALE := 1.3
const FULL_TOAST := "物品栏已满（5/5），无法拾取"
## D-026：新核心模型路径（来自 Assets/_inbox，复制到 Assets/Models/Items/）
const MODEL_PATH_NORMAL := "res://Assets/Models/Items/BaseCore/Gem.glb"
const MODEL_PATH_ELITE := "res://Assets/Models/Items/EliteCore/GemGreen.glb"
## 目标尺寸：归一后最长边（米）；强化核心额外 × ELITE_SCALE
const TARGET_SIZE_NORMAL := 0.32
const TARGET_SIZE_ELITE := TARGET_SIZE_NORMAL * ELITE_SCALE

var _visual: Node3D = null
## 核心价值（掉落时由地块按品质算好，拾取后进物品栏）
var value: int = 0
## 核心类型："normal"（默认，兼容旧调用）/ "elite"
var kind: String = KIND_NORMAL
## 是否已成功拾取（只在成功后置 true；失败/满格保持 false，可再次尝试）
var _collected: bool = false
## 视觉来源："model"（Gem/GemGreen 归一）/ "fallback"（旧发光球）/ ""（未构建）
var _visual_mode: String = ""
var _model_path_loaded: String = ""


## 由地块在 add_child 前/后调用：setup(value) 默认基础核心；setup(value, "elite") 强化核心
func setup(core_value: int, core_kind: String = KIND_NORMAL) -> void:
	value = maxi(core_value, 0)
	kind = KIND_ELITE if core_kind == KIND_ELITE else KIND_NORMAL
	if is_inside_tree():
		_apply_kind_visual()


func _ready() -> void:
	super._ready()
	add_to_group("cores")
	# 根节点仍是 Area3D（脚本基类是 Interactable/Node3D，这里用动态属性设置物理层，避免静态类型不识别）
	set("collision_layer", 2)
	set("collision_mask", 0)
	set("monitoring", false)
	set("monitorable", true)
	_visual = get_node_or_null("Visual") as Node3D
	_apply_kind_visual()


## 视觉区分（D-026）：基础=Gem.glb；强化=GemGreen.glb 且归一尺寸 × 1.3；模型缺失时用旧发光球回退。
func _apply_kind_visual() -> void:
	if _visual == null:
		return
	for child in _visual.get_children():
		_visual.remove_child(child)
		child.queue_free()
	_visual_mode = ""
	_model_path_loaded = ""
	var is_elite := kind == KIND_ELITE
	var path := MODEL_PATH_ELITE if is_elite else MODEL_PATH_NORMAL
	var target_size := TARGET_SIZE_ELITE if is_elite else TARGET_SIZE_NORMAL
	var model := _try_load_model(path)
	if model != null:
		if _attach_normalized(_visual, model, target_size):
			_visual_mode = "model"
			_model_path_loaded = path
			return
		_free_detached(model)
	_build_fallback_visual(_visual, is_elite)
	_visual_mode = "fallback"


## 物理帧只保留视觉旋转（D-025：拾取走 E 交互；不再自动入包）
func _physics_process(delta: float) -> void:
	if _visual != null:
		_visual.rotation.y += delta * 2.0


func _pickup_item_id() -> String:
	return "elite_core" if kind == KIND_ELITE else "base_core"


## HUD 交互提示：按 E 拾取 基础核心（价值 %d 金） / 按 E 拾取 强化核心（价值 %d 金）
func get_prompt(_player: Node) -> String:
	return RunState.format_pickup_prompt(_pickup_item_id(), value)


## 按 E 拾取：成功才入物品栏并移除实体；满格/失败保持原地；成功前不置永久 picked 标志
func interact(_player: Node) -> void:
	if _collected:
		return
	if get_tree().paused:
		return
	var item_id := _pickup_item_id()
	var slot := RunState.add_item(item_id, value)
	if slot < 0:
		show_toast(FULL_TOAST)
		return
	_collected = true
	show_toast(RunState.format_pickup_toast(item_id, value))
	Sfx.play_recycle()
	remove_from_group("cores")
	remove_from_group("interactables")
	queue_free()


## ---- 只读查询（测试/调试用） ----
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


# ================================================================ 视觉构建

## 把 content 包进枢轴并按网格 AABB 归一：最长边 = target_size，三轴居中于枢轴原点（保持悬浮位置不变）。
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


## 运行时加载 GLB 场景：exists 检查 + load + instantiate；任何一步失败返回 null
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


## 旧青/橙金发光球（仅模型缺失/加载失败时的安全回退，正常外观不是它）
func _build_fallback_visual(visual: Node3D, is_elite: bool) -> void:
	var mesh := SphereMesh.new()
	mesh.radius = 0.16
	mesh.height = 0.32
	mesh.radial_segments = 24
	mesh.rings = 12
	var material := StandardMaterial3D.new()
	material.emission_enabled = true
	material.roughness = 0.35
	if is_elite:
		material.albedo_color = ELITE_COLOR
		material.emission = ELITE_EMISSION
		material.emission_energy_multiplier = 2.6
	else:
		material.albedo_color = NORMAL_COLOR
		material.emission = NORMAL_EMISSION
		material.emission_energy_multiplier = 2.0
	mesh.material = material
	var mi := MeshInstance3D.new()
	mi.name = "FallbackCore"
	mi.mesh = mesh
	visual.add_child(mi)
	if is_elite:
		mi.scale = Vector3.ONE * ELITE_SCALE


## 把已摘出的临时节点释放（安全判空）
func _free_detached(node: Node) -> void:
	if node == null or not is_instance_valid(node):
		return
	if node.get_parent() != null:
		node.get_parent().remove_child(node)
	node.free()
