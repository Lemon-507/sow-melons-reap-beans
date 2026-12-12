extends Interactable
## 种植地块（M2：接入 CropGrowth 状态机 + 灰盒作物视觉）
##
## 普通地块 2x2m 单株，boss 地块 3x3m 专用（M4 养育仪式，M2 仍为占位）。
## 逻辑在 CropGrowth（纯 RefCounted），这里只做：推进时间、灰盒视觉、E 交互、HUD 提示。

const PEST_SCRIPT := preload("res://Scripts/world/Pest.gd")
const MONSTER_SCENE := preload("res://Scenes/Props/Monster.tscn")
const CORE_SCENE := preload("res://Scenes/Props/CorePickup.tscn")
## 瞄准信息用的碰撞层（与物理层分开）
const AIM_LAYER := 4

## 地块 ID（HUD 提示 / 后续存档与状态查询）
@export var plot_id: String = ""
## 是否为 boss 专用地
@export var is_boss_plot: bool = false

var _crop := CropGrowth.new()
var _crop_visual: MeshInstance3D = null
var _crop_material: StandardMaterial3D = null
var _monster: Node = null
var _pests: Array[Node] = []


func _ready() -> void:
	super._ready()
	add_to_group("plots")
	_crop.became_monster.connect(_on_became_monster)
	_crop.state_changed.connect(_on_crop_state_changed)
	_create_visuals()


func _process(delta: float) -> void:
	if _crop.is_active():
		_crop.tick(delta)
		_update_visual()


func get_prompt(_player: Node) -> String:
	if is_boss_plot:
		return "boss 地块：按 E 养育（M4 实现）"
	match _crop.state:
		CropGrowth.State.EMPTY:
			var crop := RunState.selected_crop()
			if crop == null or RunState.seed_count(crop.id) <= 0:
				return "无可用种子（M3 商店购买）"
			return "按 E 种下 %s（剩 %d）" % [crop.display_name, RunState.seed_count(crop.id)]
		CropGrowth.State.MONSTER:
			var monster_hp: int = _crop.data.monster_hp
			if _monster and _monster.has_method("get_hp"):
				monster_hp = int(_monster.call("get_hp"))
			return "%s：怪物 HP %d（用武器击败）" % [_crop.data.display_name, monster_hp]
	var progress := int(round(_crop.get_progress() * 100.0))
	var prompt := "%s：%s %d%%" % [_crop.data.display_name, _crop.get_state_label(), progress]
	if _crop.state == CropGrowth.State.MATURE:
		prompt += "  按 E 提前收割（+%d）" % _crop.data.early_harvest_price
	elif _crop.state == CropGrowth.State.MUTATING:
		prompt += "  按 E 提前收割！"
	return prompt


func interact(_player: Node) -> void:
	if is_boss_plot:
		show_toast("boss 地块：养育仪式将在 M4 实现")
		return
	match _crop.state:
		CropGrowth.State.EMPTY:
			_plant_selected()
		CropGrowth.State.MATURE, CropGrowth.State.MUTATING:
			_harvest_early()
		CropGrowth.State.MONSTER:
			var current_hp: int = _crop.data.monster_hp
			if _monster and _monster.has_method("get_hp"):
				current_hp = int(_monster.call("get_hp"))
			show_toast("变异怪物 %s（HP %d）：用武器击败它" % [_crop.data.monster_kind, current_hp])
		_:
			show_toast("%s：%s" % [_crop.data.display_name, _crop.get_state_label()])


## 截图/测试用：快进作物时间（不用于正式游玩）
func debug_advance(seconds: float) -> void:
	var remaining := seconds
	while remaining > 0.0:
		var step := minf(remaining, 0.05)
		_crop.tick(step)
		remaining -= step
	_update_visual()


func _plant_selected() -> void:
	var crop := RunState.selected_crop()
	if crop == null:
		show_toast("没有可用种子")
		return
	if not RunState.consume_seed(crop.id):
		show_toast("%s 种子不足，按 Q 切换种子" % crop.display_name)
		return
	_clear_pests()
	_crop.plant(crop)
	_update_visual()
	show_toast("种下 %s（发芽 %d 秒）" % [crop.display_name, int(CropData.GERMINATION_TIME)])


## 浇水（喷壶左键；M2-S2）：返回给玩家看的反馈文本
func water_crop() -> String:
	if is_boss_plot:
		return "boss 地块：养育仪式 M4 实现"
	if _crop.state == CropGrowth.State.EMPTY:
		return "地块是空的，先按 E 种植"
	if not _crop.is_active() or _crop.state == CropGrowth.State.MONSTER:
		return "现在不能浇水"
	if _crop.water_units >= _crop.data.water_required:
		return "水量已够（%d/%d）" % [_crop.water_units, _crop.data.water_required]
	if _crop.water_cooldown > 0.0:
		return "浇水冷却中：还需 %.1f 秒" % _crop.water_cooldown
	if _crop.water():
		return "浇水 +1 格（%d/%d）" % [_crop.water_units, _crop.data.water_required]
	return "现在不能浇水"


## 施肥（F；M2-S2）：返回给玩家看的反馈文本
func fertilize_crop() -> String:
	if is_boss_plot:
		return "boss 地块：施肥 M4 实现"
	if _crop.state == CropGrowth.State.EMPTY or _crop.state == CropGrowth.State.MONSTER:
		return "现在不能施肥"
	if _crop.fertilized_count >= _crop.data.fertilize_max:
		return "施肥已达上限（%d/%d）" % [_crop.fertilized_count, _crop.data.fertilize_max]
	if RunState.fertilizer_count <= 0:
		return "没有肥料了（M3 商店购买）"
	if _crop.fertilize():
		RunState.consume_fertilizer()
		return "施肥 +10 品质（%d/%d，剩肥料 %d）" % [
			_crop.fertilized_count,
			_crop.data.fertilize_max,
			RunState.fertilizer_count,
		]
	return "现在不能施肥"


## 瞄准该地块时 HUD 顶部显示的状态（M2-S2）
func get_crop_status_text() -> String:
	if _crop.state == CropGrowth.State.EMPTY or _crop.data == null:
		return ""
	if _crop.state == CropGrowth.State.MONSTER:
		var monster_hp: int = _crop.data.monster_hp
		if _monster and _monster.has_method("get_hp"):
			monster_hp = int(_monster.call("get_hp"))
		return "%s · 怪物 · HP %d" % [_crop.data.display_name, monster_hp]
	return "%s · %s · 水 %d/%d · 肥 %d/%d · 虫 %d" % [
		_crop.data.display_name,
		_crop.get_state_label(),
		_crop.water_units,
		_crop.data.water_required,
		_crop.fertilized_count,
		_crop.data.fertilize_max,
		_crop.pest_count,
	]


## 害虫被击杀（pest.gd 回调）
func on_pest_killed(pest: Node) -> void:
	_pests.erase(pest)
	_crop.remove_pest()
	show_toast("击杀 1 只害虫（剩余 %d）" % _crop.pest_count)


func _on_crop_state_changed(new_state: int) -> void:
	if new_state == CropGrowth.State.MUTATING:
		# 变异瞬间冻结品质分，怪物掉落核心时按这个分数结算（M3）
		_crop.compute_care_score()
	if new_state == CropGrowth.State.GROWING and not is_boss_plot:
		var count := _crop.try_spawn_pests()
		if count > 0:
			_spawn_pests(count)
			show_toast("发现虫害：%d 只（切换手枪射击清除）" % count)


func _spawn_pests(count: int) -> void:
	for index in range(count):
		var pest := Area3D.new()
		pest.set_script(PEST_SCRIPT)
		pest.collision_layer = 2
		pest.collision_mask = 0
		pest.monitoring = false
		pest.monitorable = true

		var mesh_instance := MeshInstance3D.new()
		var sphere := SphereMesh.new()
		sphere.radius = 0.1
		sphere.height = 0.2
		mesh_instance.mesh = sphere
		var material := StandardMaterial3D.new()
		material.albedo_color = Color(0.9, 0.15, 0.15)
		mesh_instance.material_override = material
		pest.add_child(mesh_instance)

		var collision := CollisionShape3D.new()
		var shape := SphereShape3D.new()
		shape.radius = 0.18
		collision.shape = shape
		pest.add_child(collision)

		add_child(pest)
		var start_angle := TAU * float(index) / float(maxi(count, 1))
		pest.call("setup", self, global_position + Vector3(0.0, 0.3, 0.0), start_angle)
		_pests.append(pest)


func _clear_pests() -> void:
	for pest in _pests:
		if is_instance_valid(pest):
			pest.queue_free()
	_pests.clear()
	_crop.pest_count = 0


## 提前收割结算（M2：金币入账 + 品质/照料明细展示；回收站品质倍率 M3 实现）
func _harvest_early() -> void:
	if _crop.data == null:
		return
	var crop_name: String = _crop.data.display_name
	var care: int = _crop.compute_care_score()
	var water_ok := _crop.water_units >= _crop.data.water_required and not _crop.water_penalty_applied
	var pest_free := _crop.pest_count <= 0
	var fert_count := _crop.fertilized_count
	var gold: int = _crop.harvest_early()
	RunState.add_gold(gold)
	_clear_pests()
	_crop_visual.visible = false
	show_toast("%s 提前收割 +%d 金 · 品质 %d（水%s 肥%d 虫%s）" % [
		crop_name,
		gold,
		care,
		"达标" if water_ok else "缺水",
		fert_count,
		"已清" if pest_free else "残留",
	])


func _on_became_monster() -> void:
	_crop_visual.visible = false
	_clear_pests()
	# 真正的怪物 AI 实体（M3-S1）：加到道具层，方便追击玩家
	var monster := MONSTER_SCENE.instantiate()
	get_parent().add_child(monster)
	monster.global_position = global_position + Vector3(0.0, 0.8, 0.0)
	monster.call("setup", _crop.data.monster_kind, _crop.data.monster_hp, self)
	_monster = monster
	show_toast("变异了！%s 出现（HP %d，用武器击败）" % [_crop.data.monster_kind, _crop.data.monster_hp])


## 怪物被击败（monster.gd 回调）：清空地块 + 掉落回收核心
func on_monster_killed(monster: Node) -> void:
	if monster != _monster:
		return
	_monster = null
	var care: int = _crop.compute_care_score()
	var value: int = RunState.core_value(_crop.data.base_recycle_price, care)
	var core := CORE_SCENE.instantiate()
	get_parent().add_child(core)
	core.global_position = global_position + Vector3(0.0, 0.35, 0.0)
	if core.has_method("setup"):
		core.call("setup", value)
	_crop.reset_after_monster()
	_update_visual()
	show_toast("怪物被击败！掉落回收核心（价值 %d 金 · 品质 %d）" % [value, care])


func _create_visuals() -> void:
	# 作物占位：一个可缩放的球体，按阶段变色/变大；M2 灰盒阶段不做正式模型
	_crop_material = StandardMaterial3D.new()
	_crop_material.albedo_color = Color(0.35, 0.8, 0.35)
	var crop_mesh := SphereMesh.new()
	crop_mesh.radius = 0.28
	crop_mesh.height = 0.56
	_crop_visual = MeshInstance3D.new()
	_crop_visual.mesh = crop_mesh
	_crop_visual.material_override = _crop_material
	_crop_visual.visible = false
	add_child(_crop_visual)
	_create_aim_area()


func _update_visual() -> void:
	if _crop_visual == null:
		return
	var scale_factor := 0.35
	match _crop.state:
		CropGrowth.State.EMPTY, CropGrowth.State.MONSTER:
			_crop_visual.visible = false
			return
		CropGrowth.State.GERMINATING:
			_crop_visual.visible = true
			_crop_material.albedo_color = Color(0.45, 0.85, 0.45)
			scale_factor = 0.35
		CropGrowth.State.GROWING:
			_crop_visual.visible = true
			_crop_material.albedo_color = Color(0.3, 0.75, 0.3)
			var progress := clampf(_crop.growth_elapsed / maxf(_crop.growth_total, 0.01), 0.0, 1.0)
			scale_factor = lerpf(0.45, 1.0, progress)
		CropGrowth.State.MATURE:
			_crop_visual.visible = true
			_crop_material.albedo_color = Color(0.85, 0.8, 0.2)
			scale_factor = 1.0
		CropGrowth.State.MUTATING:
			_crop_visual.visible = true
			_crop_material.albedo_color = Color(0.9, 0.35, 0.3)
			scale_factor = 1.0 + 0.08 * sin(Time.get_ticks_msec() / 90.0)
	_crop_visual.scale = Vector3.ONE * scale_factor
	_crop_visual.position = Vector3(0.0, 0.28 * scale_factor, 0.0)


## 瞄准信息用的碰撞体（射线命中后读 get_crop_status_text）
## 用 StaticBody3D 而不是 Area3D：物理查询对实体更稳定；层 4 与玩家/地形互不干扰
func _create_aim_area() -> void:
	var size := Vector3(2, 0.6, 2)
	if is_boss_plot:
		size = Vector3(3, 0.6, 3)
	var shape := BoxShape3D.new()
	shape.size = size
	var collision := CollisionShape3D.new()
	collision.shape = shape
	var aim_body := StaticBody3D.new()
	aim_body.collision_layer = AIM_LAYER
	aim_body.collision_mask = 0
	aim_body.position = Vector3(0.0, 0.3, 0.0)
	aim_body.set_meta("plot_ref", self)
	aim_body.add_child(collision)
	add_child(aim_body)
