extends Node3D
## 玩家第一人称物品 viewmodel 框架（M3；D-008/D-026 视觉层）。
##
## 只读逻辑状态（RunState.get_selected_item_id() / 玩家速度）+ 订阅 PlayerTool.tool_used 做后坐力与物品使用动画；
## **不参与任何玩法判定/计时**（纯视觉，无碰撞）。不做手臂骨骼动画；D-037 新增四件物品的一次性使用动画（Mount 局部变换，根节点 bob/后坐力不变）。
##
## D-026：TOOL_MODELS 扩展为全部 15 个 item_id 的第一人称模型映射（沿用常量名）：
## 4 个工具/武器中，草叉在 D-037 将 yaw/pitch 调为 180°/0° 以指向正前方，其余保持 D-020 原配置；
## 11 个非工具物品（种子/作物/蘑菇/基础核心/强化核心/霸主核心/
## 肥料/医疗包）全部有可见第一人称模型，按选中 item_id 切换；空槽/未知物品/资源缺失时隐藏，不报错。
## 新素材原始尺寸差异很大，非工具项用 normalize 指定的 AABB 目标最长边（米）动态归一（scale 仍可作倍数）；
## 朝向用 yaw/pitch/roll，位置用 center + target_center（纯视觉，一般放画面右下，不遮挡准星/HUD）。
## 模型通过 TOOL_MODELS 映射（路径用运行时 load：干净 clone 无 Assets 时自动隐藏，
## 不影响引擎启动/测试）。后坐力 recoil=true 只给工具/武器（手枪/步枪），非工具项 recoil=false。
## 后坐力用临界阻尼弹簧（不是每帧线性的硬回弹），避免高频抖动/频闪感。

## item_id → 第一人称视觉模型配置（路径 + 包装缩放/朝向/位置；模型内部单位差异由这里归一）
const TOOL_MODELS := {
	"pistol": {
		"path": "res://Assets/Models/Weapons/Pistol/Pistol.glb",
		"scale": 0.121,
		# D-020：Pistol 枪口在局部 +X → yaw +90° 指向 -Z（原 -90° 使枪口朝向玩家，已修正）
		"yaw": 90.0,
		"pitch": 0.0,
		"offset": Vector3.ZERO,
		"recoil": true,
	},
	"rifle": {
		# D-015：步枪 = 原 Assault Rifle 模型（正式装备）
		"path": "res://Assets/Models/Weapons/AssaultRifle/Assault_Rifle.glb",
		"scale": 0.1945,
		"yaw": 0.0,
		"pitch": 0.0,
		"offset": Vector3.ZERO,
		"recoil": true,
	},
	"pitchfork": {
		# D-015：草叉 = 初始近战武器（原 Pitchfork 模型转正）
		# D-037：yaw=180/pitch=0，叉头朝前、玩家正对草叉前进方向；使用动画改为前刺。
		"path": "res://Assets/Models/Weapons/Pitchfork/Pitchfork.glb",
		"scale": 0.18,
		"yaw": 180.0,
		"pitch": 0.0,
		"center": true,
		"target_center": Vector3(0.28, -0.30, -0.45),
		"offset": Vector3.ZERO,
		"recoil": false,
	},
	"watering_can": {
		"path": "res://Assets/Models/Weapons/WateringCan/WaterCan.glb",
		"scale": 0.05,
		"yaw": -90.0,
		"pitch": -12.0,
		"center": true,
		"target_center": Vector3(0.15, -0.06, -0.30),
		"offset": Vector3.ZERO,
		"recoil": false,
	},
	# ---- 以下为 D-026 新增非工具物品（全部 recoil=false；normalize 为目标 AABB 最长边，单位米）----
	# 胡萝卜种子：复用胡萝卜模型，小尺寸、斜握在右下。
	"carrot_seed": {
		"path": "res://Assets/Models/Crops/Carrot/Carrot.glb",
		"scale": 1.0,
		"normalize": 0.10,
		"yaw": 35.0,
		"pitch": 0.0,
		"roll": 35.0,
		"center": true,
		"target_center": Vector3(0.22, -0.06, -0.30),
		"offset": Vector3.ZERO,
		"recoil": false,
	},
	# 南瓜种子：复用普通南瓜模型，小尺寸。
	"pumpkin_seed": {
		"path": "res://Assets/Models/Crops/Pumpkin/Pumpkin.glb",
		"scale": 1.0,
		"normalize": 0.10,
		"yaw": 20.0,
		"pitch": 0.0,
		"roll": 0.0,
		"center": true,
		"target_center": Vector3(0.22, -0.06, -0.30),
		"offset": Vector3.ZERO,
		"recoil": false,
	},
	# 霸主种子：沿用霸主南瓜模型（普通大小为小型展示）。
	"boss_seed": {
		"path": "res://Assets/Models/Boss/Pumpkin/Pumpkin.glb",
		"scale": 1.0,
		"normalize": 0.12,
		"yaw": 20.0,
		"pitch": 0.0,
		"roll": 0.0,
		"center": true,
		"target_center": Vector3(0.22, -0.06, -0.30),
		"offset": Vector3.ZERO,
		"recoil": false,
	},
	# 胡萝卜（收获物）：复用胡萝卜模型，比种子大，斜放在右下。
	"carrot": {
		"path": "res://Assets/Models/Crops/Carrot/Carrot.glb",
		"scale": 1.0,
		"normalize": 0.19,
		"yaw": 30.0,
		"pitch": 0.0,
		"roll": 28.0,
		"center": true,
		"target_center": Vector3(0.23, -0.07, -0.32),
		"offset": Vector3.ZERO,
		"recoil": false,
	},
	# 南瓜（收获物）：复用普通南瓜模型。
	"pumpkin": {
		"path": "res://Assets/Models/Crops/Pumpkin/Pumpkin.glb",
		"scale": 1.0,
		"normalize": 0.16,
		"yaw": 20.0,
		"pitch": 0.0,
		"roll": 0.0,
		"center": true,
		"target_center": Vector3(0.22, -0.06, -0.30),
		"offset": Vector3.ZERO,
		"recoil": false,
	},
	# 蘑菇（D-026 新素材）：Mushrooms.glb 蘑菇丛。
	"mushroom": {
		"path": "res://Assets/Models/Items/Mushroom/Mushrooms.glb",
		"scale": 1.0,
		"normalize": 0.15,
		"yaw": 20.0,
		"pitch": 0.0,
		"roll": 0.0,
		"center": true,
		"target_center": Vector3(0.22, -0.06, -0.30),
		"offset": Vector3.ZERO,
		"recoil": false,
	},
	# 基础核心（D-026 新素材）：Gem.glb。
	"base_core": {
		"path": "res://Assets/Models/Items/BaseCore/Gem.glb",
		"scale": 1.0,
		"normalize": 0.11,
		"yaw": 0.0,
		"pitch": 0.0,
		"roll": 0.0,
		"center": true,
		"target_center": Vector3(0.22, -0.06, -0.30),
		"offset": Vector3.ZERO,
		"recoil": false,
	},
	# 强化核心（D-026 新素材）：GemGreen.glb，明显比基础核心大（约 1.3×）。
	"elite_core": {
		"path": "res://Assets/Models/Items/EliteCore/GemGreen.glb",
		"scale": 1.0,
		"normalize": 0.143,
		"yaw": 0.0,
		"pitch": 0.0,
		"roll": 0.0,
		"center": true,
		"target_center": Vector3(0.22, -0.06, -0.30),
		"offset": Vector3.ZERO,
		"recoil": false,
	},
	# 霸主核心（D-026 新物品/新素材）：Jewel.glb。
	"boss_core": {
		"path": "res://Assets/Models/Items/BossCore/Jewel.glb",
		"scale": 1.0,
		"normalize": 0.16,
		"yaw": 50.0,
		"pitch": -15.0,
		"roll": 15.0,
		"center": true,
		"target_center": Vector3(0.22, -0.06, -0.30),
		"offset": Vector3.ZERO,
		"recoil": false,
	},
	# 肥料（D-026 接入手持）：FertilizerBag.glb，必须明显可见。
	"fertilizer": {
		"path": "res://Assets/Models/Items/Fertilizer/FertilizerBag.glb",
		"scale": 1.0,
		"normalize": 0.15,
		"yaw": 20.0,
		"pitch": 0.0,
		"roll": 0.0,
		"center": true,
		"target_center": Vector3(0.22, -0.06, -0.30),
		"offset": Vector3.ZERO,
		"recoil": false,
	},
	# 医疗包（D-026 接入手持）：FirstAidKit.glb，必须明显可见。
	"medkit": {
		"path": "res://Assets/Models/Items/Medkit/FirstAidKit.glb",
		"scale": 1.0,
		"normalize": 0.13,
		"yaw": 20.0,
		"pitch": 0.0,
		"roll": 0.0,
		"center": true,
		"target_center": Vector3(0.22, -0.06, -0.30),
		"offset": Vector3.ZERO,
		"recoil": false,
	},
}

## D-037：四件物品的一次性使用动画（只改 Mount 的视觉变换；0 → 峰值 → 0，播放期间延迟切换模型）。
## 角度为相对静止姿态的 Mount 旋转增量（以物品 AABB 中心为枢轴）；offset 为 Mount 局部空间位移；duration 单位秒。
const USE_ANIMATIONS := {
	"pitchfork": {
		"duration": 0.4,
		"rotation_degrees": Vector3.ZERO,
		"offset": Vector3(0.0, 0.0, -0.34),
	},
	"watering_can": {
		"duration": 0.28,
		"rotation_degrees": Vector3(-30.0, 0.0, 0.0),
		"offset": Vector3(0.0, -0.015, -0.01),
	},
	"fertilizer": {
		"duration": 0.28,
		"rotation_degrees": Vector3(-30.0, 0.0, 0.0),
		"offset": Vector3(0.0, -0.015, -0.01),
	},
	"medkit": {
		"duration": 0.26,
		"rotation_degrees": Vector3(28.0, 0.0, 0.0),
		"offset": Vector3(0.0, 0.0, 0.04),
	},
}

@export var base_position := Vector3(0.17, -0.14, -0.31)
@export var bob_amplitude := 0.008
@export var bob_speed := 7.0
## 后坐力弹簧参数：k 越大越硬、c 决定回弹阻尼（接近临界阻尼最顺滑）
@export var recoil_stiffness := 250.0
@export var recoil_damping := 22.0
## 每次开火注入的向后速度（米/秒）
@export var recoil_kick_velocity := 1.0
@export var recoil_max_offset := 0.05

var _player: Node = null
var _tool: Node = null
var _mount: Node3D = null
var _model: Node3D = null
## 当前显示的选中物品 id（TOOL_MODELS 覆盖全部 15 个 item_id；空槽/未知为空）
var _current_item_id: String = ""
var _recoil_enabled := false
var _phase := 0.0
var _recoil_offset := 0.0
var _recoil_velocity := 0.0
## D-037 一次性使用动画状态（duration <= 0 表示未播放）
var _use_animation_duration := 0.0
var _use_animation_elapsed := 0.0
var _use_animation_pose := 0.0
var _use_animation_rotation := Vector3.ZERO
var _use_animation_offset := Vector3.ZERO
var _use_animation_pivot := Vector3.ZERO


func _ready() -> void:
	position = base_position
	_mount = get_node_or_null("Mount") as Node3D
	_switch_tool(RunState.get_selected_item_id())


func _process(delta: float) -> void:
	_ensure_refs()
	_update_recoil(delta)
	_update_use_animation(delta)
	var selected_id := RunState.get_selected_item_id()
	if selected_id != _current_item_id and not is_use_animation_active():
		_switch_tool(selected_id)
	_update_bob(delta)


## 按选中的 item_id 切换第一人称模型；空槽/未知/资源缺失隐藏模型（纯视觉，不反向影响逻辑）。
func _switch_tool(item_id: String) -> void:
	_current_item_id = item_id
	_recoil_enabled = false
	# 切换时重置后坐力，避免残留偏移；同时立刻摘除旧模型，保证 Mount 下同时最多 1 个物品模型
	_recoil_offset = 0.0
	_recoil_velocity = 0.0
	_use_animation_duration = 0.0
	_use_animation_elapsed = 0.0
	_use_animation_pose = 0.0
	_use_animation_rotation = Vector3.ZERO
	_use_animation_offset = Vector3.ZERO
	if _mount != null:
		_mount.transform = Transform3D.IDENTITY
	if _model != null:
		if _model.get_parent() == _mount:
			_mount.remove_child(_model)
		_model.queue_free()
		_model = null
	if _mount == null or not TOOL_MODELS.has(item_id):
		return
	var config: Dictionary = TOOL_MODELS[item_id]
	var path := str(config.get("path", ""))
	if path.is_empty() or not ResourceLoader.exists(path):
		return  # 资产未到货（如喷壶）：保持隐藏，不报错
	var scene := load(path) as PackedScene
	if scene == null:
		return
	_model = scene.instantiate() as Node3D
	if _model == null:
		return
	var base_scale := float(config.get("scale", 1.0))
	_model.scale = Vector3.ONE * base_scale
	_model.rotation_degrees = Vector3(
		float(config.get("pitch", 0.0)),
		float(config.get("yaw", 0.0)),
		float(config.get("roll", 0.0))
	)
	_mount.add_child(_model)
	# D-026：新素材原始尺寸差异很大 → 按 AABB 最长边动态归一到指定目标尺寸（scale 作为额外倍数）
	var normalize_to := float(config.get("normalize", 0.0))
	if normalize_to > 0.0:
		_model.position = Vector3.ZERO
		var raw_box := _model_aabb(_model)
		var raw_longest := maxf(raw_box.size.x, maxf(raw_box.size.y, raw_box.size.z))
		if raw_longest > 0.0001:
			_model.scale = Vector3.ONE * base_scale * (normalize_to / raw_longest)
	if bool(config.get("center", false)):
		_model.position = Vector3.ZERO
		var box := _model_aabb(_model)
		_model.position = config.get("target_center", Vector3.ZERO) - box.get_center()
	else:
		_model.position = config.get("offset", Vector3.ZERO)
	_recoil_enabled = bool(config.get("recoil", false))


## ---- 只读查询（测试/调试用） ----
func get_current_item_id() -> String:
	return _current_item_id


func get_displayed_model() -> Node3D:
	if _model != null and is_instance_valid(_model):
		return _model
	return null


## 当前显示的是否是对应 item_id 的模型（资源缺失/空槽/未知为 false）
func is_model_visible() -> bool:
	return _model != null and is_instance_valid(_model) and _model.get_parent() == _mount


func is_recoil_enabled() -> bool:
	return _recoil_enabled


func is_use_animation_active() -> bool:
	return _use_animation_duration > 0.0


func get_use_animation_config(item_id: String) -> Dictionary:
	return USE_ANIMATIONS.get(item_id, {})


func has_config(item_id: String) -> bool:
	return TOOL_MODELS.has(item_id)


func get_config(item_id: String) -> Dictionary:
	return TOOL_MODELS.get(item_id, {})


func get_config_path(item_id: String) -> String:
	return str((TOOL_MODELS.get(item_id, {}) as Dictionary).get("path", ""))


func _update_bob(delta: float) -> void:
	var speed := 0.0
	if _player is CharacterBody3D:
		speed = (_player as CharacterBody3D).velocity.length()
	var moving := speed > 0.2
	if moving:
		_phase += delta * bob_speed * clampf(speed / 7.2, 0.6, 1.25)
	var bob := Vector3.ZERO
	if moving:
		bob = Vector3(
			sin(_phase) * bob_amplitude * 0.4,
			-absf(sin(_phase * 2.0)) * bob_amplitude,
			0.0
		)
	position = base_position + bob + Vector3(0.0, _recoil_offset * 0.15, _recoil_offset)
	rotation = Vector3(_recoil_offset * 0.9, 0.0, 0.0)


func _update_recoil(delta: float) -> void:
	var acceleration := -recoil_stiffness * _recoil_offset - recoil_damping * _recoil_velocity
	_recoil_velocity += acceleration * delta
	_recoil_offset = clampf(_recoil_offset + _recoil_velocity * delta, 0.0, recoil_max_offset)


func _update_use_animation(delta: float) -> void:
	if _use_animation_duration <= 0.0:
		_use_animation_pose = 0.0
		if _mount != null:
			_mount.transform = Transform3D.IDENTITY
		return
	_use_animation_elapsed += delta
	if _use_animation_elapsed >= _use_animation_duration:
		_use_animation_duration = 0.0
		_use_animation_elapsed = 0.0
		_use_animation_pose = 0.0
		_use_animation_rotation = Vector3.ZERO
		_use_animation_offset = Vector3.ZERO
		if _mount != null:
			_mount.transform = Transform3D.IDENTITY
		return
	var t := _use_animation_elapsed / _use_animation_duration
	_use_animation_pose = sin(t * PI)
	if _mount != null:
		# D-037：以物品 AABB 中心为枢轴旋转，避免整件物品被甩出视野；再叠加小位移。
		var use_rotation := _use_animation_rotation * _use_animation_pose
		var use_offset := _use_animation_offset * _use_animation_pose
		var use_basis := Basis.from_euler(use_rotation)
		_mount.transform = Transform3D(use_basis, use_offset + _use_animation_pivot - use_basis * _use_animation_pivot)


func _ensure_refs() -> void:
	if _player != null:
		return
	_player = get_tree().get_first_node_in_group("player")
	if _player == null:
		return
	_tool = _player.get_node_or_null("PlayerTool")
	if _tool != null and _tool.has_signal("tool_used"):
		_tool.connect("tool_used", _on_tool_used)


func _on_tool_used(tool_id: String) -> void:
	if _recoil_enabled:
		_recoil_velocity = minf(_recoil_velocity + recoil_kick_velocity, 3.0)
	if not USE_ANIMATIONS.has(tool_id) or tool_id != _current_item_id:
		return
	var config: Dictionary = USE_ANIMATIONS[tool_id]
	var degrees: Vector3 = config.get("rotation_degrees", Vector3.ZERO)
	_use_animation_duration = maxf(float(config.get("duration", 0.25)), 0.01)
	_use_animation_elapsed = 0.0
	_use_animation_pose = 0.0
	_use_animation_rotation = Vector3(deg_to_rad(degrees.x), deg_to_rad(degrees.y), deg_to_rad(degrees.z))
	_use_animation_offset = config.get("offset", Vector3.ZERO)
	_use_animation_pivot = (TOOL_MODELS.get(tool_id, {}) as Dictionary).get("target_center", Vector3.ZERO)


## 计算模型在 Mount 空间下的合并包围盒（用于长柄工具按中心摆放）
func _model_aabb(root: Node3D) -> AABB:
	var box := AABB()
	var has_box := false
	var stack: Array = []
	stack.append({"node": root, "transform": root.transform})
	while not stack.is_empty():
		var item: Dictionary = stack.pop_back()
		var node: Node = item["node"]
		var xform: Transform3D = item["transform"]
		if node is MeshInstance3D:
			var mi := node as MeshInstance3D
			if mi.mesh != null:
				var local_box: AABB = xform * mi.mesh.get_aabb()
				if not has_box:
					box = local_box
					has_box = true
				else:
					box = box.merge(local_box)
		for child in node.get_children():
			stack.append({"node": child, "transform": xform * (child as Node3D).transform if child is Node3D else xform})
	return box
