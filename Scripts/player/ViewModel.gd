extends Node3D
## 玩家第一人称枪 viewmodel（M2 四件套 #1；D-008 视觉层）。
##
## 只读逻辑状态（RunState.current_tool_id / 玩家速度）+ 订阅 PlayerTool.tool_used 做后坐力；
## **不参与任何玩法判定/计时**（纯视觉，无碰撞）。默认只做“枪-only”，不做手臂骨骼动画。
## M2 用 Pistol.glb 验证管线；M3 再扩 4 工具 viewmodel。

const VISIBLE_TOOL := "pistol"

@export var base_position := Vector3(0.16, -0.13, -0.32)
@export var bob_amplitude := 0.010
@export var bob_speed := 9.0
@export var recoil_kick := 0.055
@export var recoil_recover := 9.0

var _player: Node = null
var _tool: Node = null
var _phase := 0.0
var _recoil := 0.0


func _ready() -> void:
	position = base_position


func _process(delta: float) -> void:
	_ensure_refs()
	_phase += delta
	var speed := 0.0
	if _player is CharacterBody3D:
		speed = (_player as CharacterBody3D).velocity.length()
	var moving := speed > 0.2
	if moving:
		_phase += delta * bob_speed * clampf(speed / 7.2, 0.5, 1.3)
	var bob := Vector3.ZERO
	if moving:
		bob = Vector3(
			sin(_phase) * bob_amplitude * 0.5,
			-absf(sin(_phase * 2.0)) * bob_amplitude,
			0.0
		)
	_recoil = move_toward(_recoil, 0.0, recoil_recover * delta)
	position = base_position + bob + Vector3(0.0, _recoil * 0.18, _recoil)
	rotation.x = _recoil * 0.5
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
	if tool_id == VISIBLE_TOOL:
		_recoil = recoil_kick
