extends Node3D
## 地块的视觉子场景（D-008 Visual 层；纯视觉：无碰撞、无逻辑判定）。
##
## 数据流：逻辑（Plot.gd）只发信号 → VisualController 分发 → 本脚本 on_<event> 回调渲染。
## **本脚本不修改地块逻辑状态**（动画只读逻辑状态，不反向推进计时/判定）。
## M2 四件套 #2：快豆 4 阶段先用 Carrot 模型占位（用户指定）——同一模型按阶段缩放 + 换色：
##   发芽(0.30) / 成长(0.40→1.0 随进度) / 成熟(1.0) / 变异预警(1.0+抖动，红调)。

const STATE_EMPTY := 0
const STATE_GERMINATING := 1
const STATE_GROWING := 2
const STATE_MATURE := 3
const STATE_MUTATING := 4
const STATE_MONSTER := 5

## 成熟株高（米）
const MATURE_HEIGHT := 0.85
## 地块表面高度（Base 盒顶面，米）
const PLOT_SURFACE_Y := 0.10

var _crop_root: Node3D = null
var _tinted: Array[Dictionary] = []
var _base_colors: Array[Color] = []
var _mature_scale := 1.0
var _min_y := 0.0
var _last_progress := 0.0


func _ready() -> void:
	_crop_root = get_node_or_null("CropRoot") as Node3D
	if _crop_root == null:
		return
	_collect(_crop_root)
	_measure()
	_crop_root.visible = false


## 由 VisualController 注入逻辑实体（只读使用）
func visual_setup(_owner_entity: Node, _controller: VisualController) -> void:
	pass


## 阶段切换（逻辑信号）
func on_crop_state_changed(state: int, _state_label: String = "") -> void:
	_apply_visual(state, _last_progress)


## 成长进度（逻辑只在作物活跃时逐帧发；用于平滑缩放）
func on_crop_progress_changed(state: int, progress: float) -> void:
	_last_progress = progress
	_apply_visual(state, progress)


func on_watered() -> void:
	pass  # M2 美术接入：水花/动画


func on_fertilized() -> void:
	pass  # M2 美术接入：施肥特效


func on_harvested(_gold: int = 0, _care: int = 0) -> void:
	_set_hidden()


func on_mutated(_monster_kind: String = "", _monster_hp: int = 0) -> void:
	_set_hidden()


func on_monster_killed(_core_value: int = 0) -> void:
	_set_hidden()


func _set_hidden() -> void:
	if _crop_root != null:
		_crop_root.visible = false


func _apply_visual(state: int, progress: float) -> void:
	if _crop_root == null:
		return
	var factor := 0.0
	match state:
		STATE_EMPTY, STATE_MONSTER:
			_crop_root.visible = false
			return
		STATE_GERMINATING:
			factor = 0.30
		STATE_GROWING:
			factor = lerpf(0.40, 1.0, clampf(progress, 0.0, 1.0))
		STATE_MATURE:
			factor = 1.0
		STATE_MUTATING:
			factor = 1.0 + 0.06 * sin(Time.get_ticks_msec() / 90.0)
		_:
			_crop_root.visible = false
			return
	_crop_root.visible = true
	var scale_value := _mature_scale * factor
	_crop_root.scale = Vector3.ONE * scale_value
	# 模型原点在包围盒中心：按包围盒最低点把“脚底”对齐地块表面
	_crop_root.position.y = PLOT_SURFACE_Y - _min_y * scale_value
	if state == STATE_MUTATING:
		_apply_tint(Color(1.0, 0.2, 0.15))
	else:
		_apply_tint(Color.WHITE)


## 递归收集模型网格表面并复制材质（避免多地块共享材质互相染色）
func _collect(node: Node) -> void:
	for child in node.get_children():
		if child is MeshInstance3D:
			var mi := child as MeshInstance3D
			if mi.mesh != null:
				for surface in range(mi.mesh.get_surface_count()):
					var active := mi.get_active_material(surface)
					if active is StandardMaterial3D:
						var dup := (active as StandardMaterial3D).duplicate(true) as StandardMaterial3D
						mi.set_surface_override_material(surface, dup)
						_tinted.append({"mesh": mi, "material": dup})
						_base_colors.append(dup.albedo_color)
		_collect(child)


## 用 CropRoot 局部空间包围盒计算成熟缩放与底部偏移
func _measure() -> void:
	var box := AABB()
	var has_box := false
	var crop_inverse := _crop_root.global_transform.affine_inverse()
	for entry in _tinted:
		var mi: MeshInstance3D = entry["mesh"]
		if mi.mesh == null:
			continue
		var relative := crop_inverse * mi.global_transform
		var local_box: AABB = relative * mi.mesh.get_aabb()
		if not has_box:
			box = local_box
			has_box = true
		else:
			box = box.merge(local_box)
	if has_box and box.size.y > 0.0001:
		_mature_scale = MATURE_HEIGHT / box.size.y
		_min_y = box.position.y


func _apply_tint(tint: Color) -> void:
	for index in range(_tinted.size()):
		var entry: Dictionary = _tinted[index]
		var material: StandardMaterial3D = entry["material"]
		var base: Color = _base_colors[index]
		material.albedo_color = base if tint == Color.WHITE else base.lerp(tint, 0.55)
