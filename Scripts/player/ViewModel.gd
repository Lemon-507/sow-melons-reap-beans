extends Node3D
## 玩家第一人称枪 viewmodel（M2 四件套 #1；D-008 视觉层）。
##
## 只读逻辑状态（RunState.current_tool_id / 玩家速度）+ 订阅 PlayerTool.tool_used 做后坐力；
## **不参与任何玩法判定/计时**（纯视觉，无碰撞）。默认只做“枪-only”，不做手臂骨骼动画。
## M2 用 Pistol.glb 验证管线；M3 再扩 4 工具 viewmodel。
##
## 后坐力用临界阻尼弹簧（不是每帧线性的硬回弹），避免高频抖动/频闪感。

const VISIBLE_TOOL := "pistol"

@export var base_position := Vector3(0.17, -0.14, -0.31)
## 模型包装：缩放与朝向在代码里设置（.tscn 里 Transform3D 的 basis 参数顺序易错，统一在脚本里明确语义）
@export var model_scale := 0.121
## 让模型枪口指向 -Z（Godot 正面）；Pistol.glb 枪口在模型局部 -X 方向
@export var model_yaw_degrees := -90.0
@export var model_pitch_degrees := 0.0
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
var _phase := 0.0
var _recoil_offset := 0.0
var _recoil_velocity := 0.0


func _ready() -> void:
	position = base_position
	var model := get_node_or_null("Mount/Pistol") as Node3D
	if model != null:
		model.scale = Vector3.ONE * model_scale
		model.rotation_degrees = Vector3(model_pitch_degrees, model_yaw_degrees, 0.0)


func _process(delta: float) -> void:
	_ensure_refs()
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
	# 弹簧回弹（平滑，无硬跳变）
	var acceleration := -recoil_stiffness * _recoil_offset - recoil_damping * _recoil_velocity
	_recoil_velocity += acceleration * delta
	_recoil_offset = clampf(_recoil_offset + _recoil_velocity * delta, 0.0, recoil_max_offset)
	position = base_position + bob + Vector3(0.0, _recoil_offset * 0.15, _recoil_offset)
	rotation.x = _recoil_offset * 0.9
	visible = RunState.current_tool_id == VISIBLE_TOOL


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
	if tool_id != VISIBLE_TOOL:
		return
	_recoil_velocity = minf(_recoil_velocity + recoil_kick_velocity, 3.0)
