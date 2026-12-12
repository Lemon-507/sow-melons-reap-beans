extends Node3D
## 地块的视觉子场景（D-008 Visual 层；纯视觉：无碰撞、无逻辑判定）。
##
## 数据流：逻辑（Plot.gd）只发信号 → VisualController 分发 → 本脚本渲染（on_<event> 回调）。
## **本脚本不修改地块逻辑状态**（动画只读逻辑状态，不反向推进计时/判定）。
## 当前为灰盒视觉（绿色底板 + 按阶段变色/缩放的球体）；M2 四件套接入时把 `Crop` 换成
## 胡萝卜/作物模型场景（4 阶段：缩放 + 换色 + 动画）即可，逻辑零改动。

const STATE_EMPTY := 0
const STATE_GERMINATING := 1
const STATE_GROWING := 2
const STATE_MATURE := 3
const STATE_MUTATING := 4
const STATE_MONSTER := 5

var _crop: MeshInstance3D = null
var _crop_material: StandardMaterial3D = null
var _last_progress: float = 0.0


func _ready() -> void:
	_crop = get_node_or_null("Crop") as MeshInstance3D
	if _crop != null:
		_crop_material = StandardMaterial3D.new()
		_crop.material_override = _crop_material
		_crop.visible = false


## 由 VisualController 在实体就绪时注入逻辑实体引用（只读使用；M2 美术可用于查询调色）
func visual_setup(_owner_entity: Node, _controller: VisualController) -> void:
	pass


## 阶段切换（由逻辑信号触发）
func on_crop_state_changed(state: int, _state_label: String = "") -> void:
	_apply_visual(state, _last_progress)


## 成长进度（逻辑每帧只在有活跃作物时发；用于平滑缩放）
func on_crop_progress_changed(state: int, progress: float) -> void:
	_last_progress = progress
	_apply_visual(state, progress)


func on_watered() -> void:
	pass  # M2 美术接入：播放浇水水花/动画


func on_fertilized() -> void:
	pass  # M2 美术接入：播放施肥特效/动画


func on_harvested(_gold: int = 0, _care: int = 0) -> void:
	if _crop != null:
		_crop.visible = false


func on_mutated(_monster_kind: String = "", _monster_hp: int = 0) -> void:
	if _crop != null:
		_crop.visible = false


func on_monster_killed(_core_value: int = 0) -> void:
	if _crop != null:
		_crop.visible = false


func _apply_visual(state: int, progress: float) -> void:
	if _crop == null or _crop_material == null:
		return
	var scale_factor := 0.35
	match state:
		STATE_EMPTY, STATE_MONSTER:
			_crop.visible = false
			return
		STATE_GERMINATING:
			_crop.visible = true
			_crop_material.albedo_color = Color(0.45, 0.85, 0.45)
			scale_factor = 0.35
		STATE_GROWING:
			_crop.visible = true
			_crop_material.albedo_color = Color(0.3, 0.75, 0.3)
			scale_factor = lerpf(0.45, 1.0, clampf(progress, 0.0, 1.0))
		STATE_MATURE:
			_crop.visible = true
			_crop_material.albedo_color = Color(0.85, 0.8, 0.2)
			scale_factor = 1.0
		STATE_MUTATING:
			_crop.visible = true
			_crop_material.albedo_color = Color(0.9, 0.35, 0.3)
			scale_factor = 1.0 + 0.08 * sin(Time.get_ticks_msec() / 90.0)
		_:
			_crop.visible = false
			return
	_crop.scale = Vector3.ONE * scale_factor
	_crop.position = Vector3(0.0, 0.28 * scale_factor, 0.0)
