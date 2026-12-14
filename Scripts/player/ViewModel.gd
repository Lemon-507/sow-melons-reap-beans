extends Node3D
## 玩家第一人称工具 viewmodel 框架（M3；D-008 视觉层）。
##
## 只读逻辑状态（RunState.get_selected_item_id() / 玩家速度）+ 订阅 PlayerTool.tool_used 做后坐力；
## **不参与任何玩法判定/计时**（纯视觉，无碰撞）。默认“枪-only”，不做手臂骨骼动画。
##
## D-025：按当前选中物品 id 切换模型；只有 4 个工具/武器（草叉/喷壶/手枪/步枪）有第一人称模型，
## 选中种子/作物/核心/肥料/医疗包/空槽时隐藏模型；不再读旧工具字段。
## 模型通过 TOOL_MODELS 映射（路径用运行时 load：干净 clone 无 Assets 时自动隐藏，
## 不影响引擎启动/测试）。每个工具可配缩放/朝向/偏移。
## 后坐力用临界阻尼弹簧（不是每帧线性的硬回弹），避免高频抖动/频闪感。

## 工具 → 视觉模型配置（路径 + 包装缩放/朝向；模型内部单位差异由这里归一）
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
		"path": "res://Assets/Models/Weapons/Pitchfork/Pitchfork.glb",
		"scale": 0.18,
		"yaw": -90.0,
		"pitch": -30.0,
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
	# "watering_can": 缺失（P0 待下载）→ 无模型时自动隐藏，工具逻辑照常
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
## 当前显示的选中物品 id（只有 TOOL_MODELS 内的 4 件工具有模型；其余为空/隐藏）
var _current_item_id: String = ""
var _recoil_enabled := false
var _phase := 0.0
var _recoil_offset := 0.0
var _recoil_velocity := 0.0


func _ready() -> void:
	position = base_position
	_mount = get_node_or_null("Mount") as Node3D
	_switch_tool(RunState.get_selected_item_id())


func _process(delta: float) -> void:
	_ensure_refs()
	var selected_id := RunState.get_selected_item_id()
	if selected_id != _current_item_id:
		_switch_tool(selected_id)
	_update_bob(delta)
	_update_recoil(delta)


## 按选中的 item_id 切换第一人称模型；非工具/空槽隐藏模型（纯视觉，不反向影响逻辑）。
func _switch_tool(item_id: String) -> void:
	_current_item_id = item_id
	_recoil_enabled = false
	if _model != null:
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
	_model.scale = Vector3.ONE * float(config.get("scale", 1.0))
	_model.rotation_degrees = Vector3(float(config.get("pitch", 0.0)), float(config.get("yaw", 0.0)), 0.0)
	_mount.add_child(_model)
	if bool(config.get("center", false)):
		_model.position = Vector3.ZERO
		var box := _model_aabb(_model)
		_model.position = config.get("target_center", Vector3.ZERO) - box.get_center()
	else:
		_model.position = config.get("offset", Vector3.ZERO)
	_recoil_enabled = bool(config.get("recoil", false))
	# 切换工具时重置后坐力，避免残留偏移
	_recoil_offset = 0.0
	_recoil_velocity = 0.0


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
	rotation.x = _recoil_offset * 0.9


func _update_recoil(delta: float) -> void:
	var acceleration := -recoil_stiffness * _recoil_offset - recoil_damping * _recoil_velocity
	_recoil_velocity += acceleration * delta
	_recoil_offset = clampf(_recoil_offset + _recoil_velocity * delta, 0.0, recoil_max_offset)


func _ensure_refs() -> void:
	if _player != null:
		return
	_player = get_tree().get_first_node_in_group("player")
	if _player == null:
		return
	_tool = _player.get_node_or_null("PlayerTool")
	if _tool != null and _tool.has_signal("tool_used"):
		_tool.connect("tool_used", _on_tool_used)


func _on_tool_used(_tool_id: String) -> void:
	if not _recoil_enabled:
		return
	_recoil_velocity = minf(_recoil_velocity + recoil_kick_velocity, 3.0)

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
