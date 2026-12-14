extends Interactable
## 掉落物（D-025）：Q 丢弃后落在世界里的实体物品；所有 14 个 item_id 都有可见 3D 表现。
##
## - 根 Node3D（无碰撞、不阻挡移动）；_ready 加入 interactables / item_pickups 组；interaction_range = 2.0（场景配置）。
## - setup(item) 保存槽位字典里的 item_id/name/value/ammo；E 拾取走 RunState.add_item(item_id, value, ammo)，
##   保留价值与弹药；满格保持实体并 toast；成功移出分组并 queue_free；暂停时不响应；不自动入包、不自动消失。
## - 视觉全部运行时创建在 Visual 子节点下（根下仅 Visual 承载）：
##   * GLB 物品（工具/武器/种子/作物/霸主种子/肥料/医疗包）：ResourceLoader.exists + load + instantiate；
##     按网格 AABB 归一最长边到目标尺寸，并把底部贴到本地 y≈0（不依赖原始模型单位）。
##   * 蘑菇 / 基础核心 / 强化核心：内置网格造型（不加载 GLB）。
##   * 安全回退：任何加载失败/无网格/未知 item → 彩色小球 + Label3D 符号（不 push_error、不产生 SCRIPT ERROR）。
## - _process 轻微绕 Y 旋转；不自动消失、不阻挡移动。

const ITEM_PICKUP_GROUP := "item_pickups"
const FULL_TOAST := "物品栏已满（5/5），无法拾取"
const ROTATE_SPEED := 1.2
const FALLBACK_TARGET_SIZE := 0.26
const FALLBACK_SYMBOL := "?"
const UNKNOWN_COLOR := Color(0.55, 0.58, 0.64, 1)
## 核心内置造型配色（与 CorePickup 一致：基础青 / 强化橙金）
const CORE_NORMAL_COLOR := Color(0.3, 0.95, 0.95, 1)
const CORE_NORMAL_EMISSION := Color(0.2, 0.9, 0.9, 1)
const CORE_ELITE_COLOR := Color(1.0, 0.62, 0.12, 1)
const CORE_ELITE_EMISSION := Color(1.0, 0.45, 0.05, 1)

## 14 个 item_id 的视觉配置：
##   path     GLB 模型路径（空 = 不加载 GLB，使用内置造型）
##   size     归一后的最长边目标尺寸（米；AABB 最长边）
##   builtin  true = 内置网格造型（蘑菇/核心）
##   color    回退小球颜色 / 内置造型主色
##   symbol   回退 Label3D 符号
const VISUAL_CONFIGS := {
	"pitchfork": {
		"path": "res://Assets/Models/Weapons/Pitchfork/Pitchfork.glb",
		"size": 0.85, "builtin": false, "color": Color(0.68, 0.5, 0.25, 1), "symbol": "叉",
	},
	"watering_can": {
		"path": "res://Assets/Models/Weapons/WateringCan/WaterCan.glb",
		"size": 0.45, "builtin": false, "color": Color(0.2, 0.62, 0.68, 1), "symbol": "壶",
	},
	"pistol": {
		"path": "res://Assets/Models/Weapons/Pistol/Pistol.glb",
		"size": 0.42, "builtin": false, "color": Color(0.35, 0.37, 0.4, 1), "symbol": "枪",
	},
	"rifle": {
		"path": "res://Assets/Models/Weapons/AssaultRifle/Assault_Rifle.glb",
		"size": 0.85, "builtin": false, "color": Color(0.28, 0.3, 0.33, 1), "symbol": "步",
	},
	"carrot_seed": {
		"path": "res://Assets/Models/Crops/Carrot/Carrot.glb",
		"size": 0.28, "builtin": false, "color": Color(0.92, 0.5, 0.16, 1), "symbol": "萝",
	},
	"pumpkin_seed": {
		"path": "res://Assets/Models/Crops/Pumpkin/Pumpkin.glb",
		"size": 0.28, "builtin": false, "color": Color(0.96, 0.58, 0.14, 1), "symbol": "瓜",
	},
	"boss_seed": {
		"path": "res://Assets/Models/Boss/Pumpkin/Pumpkin.glb",
		"size": 0.30, "builtin": false, "color": Color(0.62, 0.28, 0.72, 1), "symbol": "霸",
	},
	"carrot": {
		"path": "res://Assets/Models/Crops/Carrot/Carrot.glb",
		"size": 0.42, "builtin": false, "color": Color(0.95, 0.5, 0.12, 1), "symbol": "萝",
	},
	"pumpkin": {
		"path": "res://Assets/Models/Crops/Pumpkin/Pumpkin.glb",
		"size": 0.45, "builtin": false, "color": Color(0.95, 0.56, 0.1, 1), "symbol": "瓜",
	},
	"mushroom": {
		"path": "", "size": 0.32, "builtin": true, "color": Color(0.72, 0.22, 0.18, 1), "symbol": "菇",
	},
	"base_core": {
		"path": "", "size": 0.32, "builtin": true, "color": Color(0.3, 0.95, 0.95, 1), "symbol": "核",
	},
	"elite_core": {
		"path": "", "size": 0.43, "builtin": true, "color": Color(1.0, 0.62, 0.12, 1), "symbol": "强",
	},
	"fertilizer": {
		"path": "res://Assets/Models/Items/Fertilizer/FertilizerBag.glb",
		"size": 0.30, "builtin": false, "color": Color(0.35, 0.68, 0.3, 1), "symbol": "肥",
	},
	"medkit": {
		"path": "res://Assets/Models/Items/Medkit/FirstAidKit.glb",
		"size": 0.30, "builtin": false, "color": Color(0.86, 0.25, 0.25, 1), "symbol": "医",
	},
}

var _item_id: String = ""
var _held_name: String = ""
var _value: int = -1
var _ammo: int = -1
var _visual: Node3D = null
## 视觉来源："model"（GLB 归一）/ "builtin"（蘑菇/核心内置造型）/ "fallback"（安全回退）/ ""（未 setup）
var _visual_mode: String = ""
## 是否已成功拾取（只在成功后置 true；满格/暂停保持 false）
var _picked: bool = false


func _ready() -> void:
	super._ready()
	add_to_group(ITEM_PICKUP_GROUP)
	# 容忍 setup 在入树前调用（若入树前未建成视觉则这里补建）
	if _visual == null and not _item_id.is_empty():
		_rebuild_visual()


func _process(delta: float) -> void:
	if _visual != null and is_instance_valid(_visual):
		_visual.rotation.y += delta * ROTATE_SPEED


# ================================================================ 公共 API（PlayerTool / 测试）

## 由 PlayerTool 丢弃时调用：item 为 RunState 槽位字典副本 {item_id, name, value, ammo}。
## 支持调用顺序：add_child → 设 global_position → setup(item)；也容忍 setup 在入树前调用。
func setup(item: Dictionary) -> void:
	var new_id := str(item.get("item_id", ""))
	var new_name := str(item.get("name", ""))
	if new_name.is_empty() and not new_id.is_empty():
		new_name = RunState.get_item_name(new_id)
	_item_id = new_id
	_held_name = new_name
	_value = int(item.get("value", -1))
	_ammo = int(item.get("ammo", -1))
	_rebuild_visual()


## 交互提示：可价值物品「按 E 拾取 %s（价值 %d 金）」；其他「按 E 拾取 %s」。
## 统一走 RunState.format_pickup_prompt，用保存的 value（而非默认值）。
func get_prompt(_player: Node) -> String:
	if _item_id.is_empty():
		return ""
	return RunState.format_pickup_prompt(_item_id, _value)


## 按 E 拾取（D-025）：满格 → toast、实体留在原地；成功 → 按保存的 value/ammo 入栏、toast、音效、移出分组并销毁。
func interact(_player: Node) -> void:
	if _picked:
		return
	if not is_inside_tree():
		return
	if get_tree().paused:
		return
	if _item_id.is_empty():
		return
	var slot := RunState.add_item(_item_id, _value, _ammo)
	if slot < 0:
		show_toast(FULL_TOAST)
		return
	_picked = true
	show_toast(RunState.format_pickup_toast(_item_id, _value))
	Sfx.play_recycle()
	remove_from_group("interactables")
	remove_from_group(ITEM_PICKUP_GROUP)
	queue_free()


## ---- 只读查询（测试/调试用） ----
func get_item_id() -> String:
	return _item_id


func get_held_name() -> String:
	return _held_name


func get_value() -> int:
	return _value


func get_ammo() -> int:
	return _ammo


func get_visual_node() -> Node3D:
	if _visual != null and is_instance_valid(_visual):
		return _visual
	return null


## 视觉来源："model" / "builtin" / "fallback" / ""
func get_visual_mode() -> String:
	return _visual_mode


func is_visual_fallback() -> bool:
	return _visual_mode == "fallback"


# ================================================================ 视觉构建

## 重建 Visual 子节点（保证树里始终最多一个 Visual；重建时释放旧节点）
func _rebuild_visual() -> void:
	if _visual != null and is_instance_valid(_visual):
		if _visual.get_parent() == self:
			remove_child(_visual)
		_visual.queue_free()
	_visual = null
	_visual_mode = ""
	if _item_id.is_empty():
		return
	var visual := Node3D.new()
	visual.name = "Visual"
	add_child(visual)
	_visual = visual
	var config: Dictionary = VISUAL_CONFIGS.get(_item_id, {})
	if not config.is_empty():
		var target_size := float(config.get("size", FALLBACK_TARGET_SIZE))
		if bool(config.get("builtin", false)):
			var builtin := _build_builtin(_item_id)
			if builtin != null:
				if _attach_normalized(visual, builtin, target_size, "Model"):
					_visual_mode = "builtin"
					return
				_free_detached(builtin)
		else:
			var model := _try_load_model(str(config.get("path", "")))
			if model != null:
				_freeze_animations(model)
				if _attach_normalized(visual, model, target_size, "Model"):
					_visual_mode = "model"
					return
				_free_detached(model)
	# 未知 item / 模型缺失 / 加载失败 / 无网格 → 安全回退（不 push_error）
	_build_fallback(visual)
	_visual_mode = "fallback"


## 把 content 包进枢轴并按网格 AABB 归一：最长边 = target_size，底部贴 y=0，水平居中。
## 失败时不留下半成品节点并返回 false（content 被摘出、交由调用方释放）。
func _attach_normalized(visual: Node3D, content: Node3D, target_size: float, pivot_name: String) -> bool:
	var pivot := Node3D.new()
	pivot.name = pivot_name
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
	# 先缩放再平移：底部 min_v.y → 0，水平中心 → 0（绕 Y 旋转时原地转）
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


## 静态姿势：GLB 自带 AnimationPlayer 一律停用（清空 autoplay），保证掉落物造型稳定
func _freeze_animations(root: Node) -> void:
	var stack: Array[Node] = [root]
	while not stack.is_empty():
		var node: Node = stack.pop_back()
		if node is AnimationPlayer:
			var player := node as AnimationPlayer
			player.autoplay = ""
			if player.is_inside_tree():
				player.stop()
				player.pause()
			player.active = false
		for child in node.get_children():
			stack.append(child)


## 内置造型：蘑菇（圆柱柄 + 压扁球盖，红盖米白柄）/ 核心（发光球：基础青、强化橙金更大）
func _build_builtin(item_id: String) -> Node3D:
	match item_id:
		"mushroom":
			return _build_mushroom_model()
		"base_core", "elite_core":
			return _build_core_model(item_id == "elite_core")
	return null


func _build_mushroom_model() -> Node3D:
	var root := Node3D.new()
	root.name = "MushroomModel"
	var stem_mesh := CylinderMesh.new()
	stem_mesh.top_radius = 0.05
	stem_mesh.bottom_radius = 0.07
	stem_mesh.height = 0.22
	stem_mesh.radial_segments = 12
	stem_mesh.rings = 2
	stem_mesh.material = _make_material(Color(0.92, 0.9, 0.82, 1), 0.9)
	var stem := MeshInstance3D.new()
	stem.name = "Stem"
	stem.mesh = stem_mesh
	stem.position = Vector3(0.0, 0.11, 0.0)
	root.add_child(stem)
	var cap_mesh := SphereMesh.new()
	cap_mesh.radius = 0.16
	cap_mesh.height = 0.14
	cap_mesh.radial_segments = 16
	cap_mesh.rings = 8
	cap_mesh.material = _make_material(Color(0.72, 0.22, 0.18, 1), 0.85)
	var cap := MeshInstance3D.new()
	cap.name = "Cap"
	cap.mesh = cap_mesh
	cap.position = Vector3(0.0, 0.225, 0.0)
	cap.scale = Vector3(1.0, 0.75, 1.0)
	root.add_child(cap)
	return root


func _build_core_model(is_elite: bool) -> Node3D:
	var root := Node3D.new()
	root.name = "CoreModel"
	var mesh := SphereMesh.new()
	mesh.radius = 0.16
	mesh.height = 0.32
	mesh.radial_segments = 24
	mesh.rings = 12
	var material := StandardMaterial3D.new()
	material.emission_enabled = true
	material.roughness = 0.35
	if is_elite:
		material.albedo_color = CORE_ELITE_COLOR
		material.emission = CORE_ELITE_EMISSION
		material.emission_energy_multiplier = 2.6
	else:
		material.albedo_color = CORE_NORMAL_COLOR
		material.emission = CORE_NORMAL_EMISSION
		material.emission_energy_multiplier = 2.0
	mesh.material = material
	var mi := MeshInstance3D.new()
	mi.name = "Core"
	mi.mesh = mesh
	root.add_child(mi)
	return root


## 安全回退：彩色小球（按 AABB 落地）+ 头顶 Label3D 符号；不含任何外部资源依赖
func _build_fallback(visual: Node3D) -> void:
	var config: Dictionary = VISUAL_CONFIGS.get(_item_id, {})
	var color: Color = UNKNOWN_COLOR
	var symbol: String = FALLBACK_SYMBOL
	if not config.is_empty():
		color = config.get("color", UNKNOWN_COLOR)
		symbol = str(config.get("symbol", FALLBACK_SYMBOL))
	var mesh := SphereMesh.new()
	mesh.radius = 0.13
	mesh.height = 0.26
	mesh.radial_segments = 16
	mesh.rings = 8
	mesh.material = _make_material(color, 0.7)
	var mi := MeshInstance3D.new()
	mi.name = "FallbackMesh"
	mi.mesh = mesh
	var content := Node3D.new()
	content.name = "FallbackShape"
	content.add_child(mi)
	if _attach_normalized(visual, content, FALLBACK_TARGET_SIZE, "Fallback"):
		pass
	else:
		_free_detached(content)
	var label := Label3D.new()
	label.name = "Symbol"
	label.text = symbol
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.no_depth_test = true
	label.pixel_size = 0.0028
	label.font_size = 64
	label.outline_size = 18
	label.modulate = Color(1, 1, 1, 1)
	label.outline_modulate = Color(0, 0, 0, 0.9)
	label.position = Vector3(0.0, FALLBACK_TARGET_SIZE * 0.5, 0.0)
	visual.add_child(label)


func _make_material(color: Color, roughness: float) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = roughness
	return material


## 把已从父节点摘出的临时节点释放（安全判空）
func _free_detached(node: Node) -> void:
	if node == null or not is_instance_valid(node):
		return
	if node.get_parent() != null:
		node.get_parent().remove_child(node)
	node.free()
