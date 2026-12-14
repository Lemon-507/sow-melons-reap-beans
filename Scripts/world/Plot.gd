extends Interactable
## 种植地块（D-019：胡萝卜 / 南瓜 / 套种混种体；三层拆分 D-008）
##
## 普通地块 2x2m 单株，霸主南瓜地 3x3m 专用（BossPlot.gd 负责养育仪式）。
## 逻辑在 CropGrowth（纯 RefCounted）：单 CropGrowth 承载「单作物 / 混种体」两种形态
## （混种体 = 南瓜的 CropGrowth + co_planted，等效一株：单进度 / 单份水肥虫 / 单份品质）。
## 本脚本只做：推进时间、E/F/浇水交互、吃种子与肥料、生成怪物/核心、发视觉信号、HUD 提示。
## 逻辑只发信号；视觉由 VisualController → PlotVisual 读取 get_visual_state() 驱动（只读）。

const PEST_SCENE := preload("res://Scenes/Props/Pest.tscn")
const MONSTER_SCENE := preload("res://Scenes/Props/Monster.tscn")
const CORE_SCENE := preload("res://Scenes/Props/CorePickup.tscn")
## 瞄准信息用的碰撞层（与物理层分开）
const AIM_LAYER := 4
const CARROT_ID := "carrot"
const PUMPKIN_ID := "pumpkin"

## 地块 ID（HUD 提示 / 后续存档与状态查询）
@export var plot_id: String = ""
## 是否为 boss 专用地
@export var is_boss_plot: bool = false

## ---- 逻辑 → 视觉层信号（D-008：逻辑只发信号，VisualController 订阅并驱动视觉/音频） ----
signal crop_state_changed(state: int, state_label: String)
signal crop_progress_changed(state: int, progress: float)
signal watered()
signal fertilized()
signal harvested(gold: int, care: int)
signal mutated(monster_kind: String, monster_hp: int)
signal monster_killed(core_value: int)

var _crop := CropGrowth.new()
var _monster: Node = null
var _pests: Array[Node] = []


func _ready() -> void:
	super._ready()
	add_to_group("plots")
	_crop.became_monster.connect(_on_became_monster)
	_crop.state_changed.connect(_on_crop_state_changed)
	_create_aim_area()


func _process(delta: float) -> void:
	if _crop.is_active():
		_crop.tick(delta)
		crop_progress_changed.emit(_crop.state, _crop.get_progress())


# ================================================================ 提示文案

func get_prompt(_player: Node) -> String:
	if is_boss_plot:
		return "霸主南瓜地：按 E 养育（专用地块）"
	if _crop.state == CropGrowth.State.EMPTY or _crop.data == null:
		return _empty_prompt()
	if _crop.co_planted:
		return _mixed_prompt()
	if _crop.data.id == PUMPKIN_ID:
		return _pumpkin_prompt()
	return _carrot_prompt()


func _empty_prompt() -> String:
	var crop := RunState.selected_crop()
	if crop == null:
		return "无可用种子（自动售货机购买）"
	if RunState.seed_count(crop.id) <= 0:
		return "无可用种子（%s 种子不足，自动售货机购买；按 Q 切换）" % crop.display_name
	return "按 E 种下 %s（剩 %d）" % [crop.display_name, RunState.seed_count(crop.id)]


## 胡萝卜单作提示（成熟/预警可按 E 早收 45；发芽/成长中不可叠种）
func _carrot_prompt() -> String:
	var progress := int(round(_crop.get_progress() * 100.0))
	match _crop.state:
		CropGrowth.State.MONSTER:
			return "胡萝卜：萝卜怪 HP %d（用武器击败）" % _monster_hp()
		CropGrowth.State.MATURE:
			return "胡萝卜：成熟可收割 %d%%  按 E 提前收割（+%d）" % [progress, _crop.data.early_harvest_price]
		CropGrowth.State.MUTATING:
			return "胡萝卜：异变预警 %d%%  按 E 提前收割（+%d）" % [progress, _crop.data.early_harvest_price]
		_:
			return "胡萝卜：%s %d%%" % [_crop.get_state_label(), progress]


## 南瓜单作提示（未成熟可按 E 套种胡萝卜；成熟按 E 品质收获）
func _pumpkin_prompt() -> String:
	var progress := int(round(_crop.get_progress() * 100.0))
	match _crop.state:
		CropGrowth.State.GERMINATING, CropGrowth.State.GROWING:
			var selected := RunState.selected_crop()
			var suffix := ""
			if selected != null and selected.id == CARROT_ID:
				var carrot_stock := RunState.seed_count(CARROT_ID)
				if carrot_stock > 0:
					suffix = "  按 E 套种胡萝卜（剩 %d；混种不可收获 → 强化萝卜怪）" % carrot_stock
				else:
					suffix = "  套种需要胡萝卜种子（自动售货机购买；按 Q 切换）"
			else:
				suffix = "  套种需按 Q 切到胡萝卜（南瓜不能叠种）"
			return "南瓜：%s %d%%%s" % [_crop.get_state_label(), progress, suffix]
		CropGrowth.State.MATURE:
			return "南瓜：成熟可收获 %d%%  按 E 收获（品质 %d，预计 +%d 金）" % [
				progress,
				_crop.compute_care_score(),
				_crop.get_harvest_price(),
			]
		_:
			return "南瓜：%s" % _crop.get_state_label()


## 混种体提示（不可采收；到成熟点直接异变为强化萝卜怪）
func _mixed_prompt() -> String:
	var progress := int(round(_crop.get_progress() * 100.0))
	match _crop.state:
		CropGrowth.State.MONSTER:
			return "混种（南瓜+胡萝卜）：强化萝卜怪 HP %d（用武器击败）" % _monster_hp()
		CropGrowth.State.MUTATING:
			return "混种（南瓜+胡萝卜）：异变预警 %d%%  强化萝卜怪即将出现（不可采收）" % progress
		CropGrowth.State.GERMINATING, CropGrowth.State.GROWING:
			return "混种（南瓜+胡萝卜）：%s %d%%  成熟将异变为强化萝卜怪（不可采收）" % [
				_crop.get_state_label(),
				progress,
			]
		_:
			return "混种（南瓜+胡萝卜）"


# ================================================================ E 键交互

func interact(_player: Node) -> void:
	if is_boss_plot:
		show_toast("霸主南瓜地：养育仪式在专用地块进行")
		return
	match _crop.state:
		CropGrowth.State.EMPTY:
			_plant_selected()
			return
		_:
			pass
	if _crop.co_planted:
		if _crop.state == CropGrowth.State.MONSTER:
			show_toast("强化萝卜怪 HP %d：用武器击败它" % _monster_hp())
		else:
			show_toast("混种中，无法采收/再种（成熟将直接异变为强化萝卜怪）")
		return
	if _crop.data != null and _crop.data.id == PUMPKIN_ID:
		match _crop.state:
			CropGrowth.State.GERMINATING, CropGrowth.State.GROWING:
				_try_co_plant()
			CropGrowth.State.MATURE:
				_harvest_crop()
			_:
				show_toast("南瓜：%s" % _crop.get_state_label())
		return
	# 胡萝卜单作
	match _crop.state:
		CropGrowth.State.MATURE, CropGrowth.State.MUTATING:
			_harvest_crop()
		CropGrowth.State.MONSTER:
			show_toast("萝卜怪 HP %d：用武器击败它" % _monster_hp())
		_:
			# 胡萝卜（发芽/成长）不能叠种：按当前选中的种子给出明确拒绝
			var selected := RunState.selected_crop()
			if selected != null and selected.id == PUMPKIN_ID:
				show_toast("只能先种南瓜，再在南瓜未成熟时套种胡萝卜")
			else:
				show_toast("胡萝卜不能叠种胡萝卜")


## 空地种植：按当前选中的种子（胡萝卜 / 南瓜）种下并消耗 1 个种子
func _plant_selected() -> void:
	var crop := RunState.selected_crop()
	if crop == null:
		show_toast("没有可用种子（自动售货机购买）")
		return
	if RunState.seed_count(crop.id) <= 0:
		show_toast("%s种子不足（自动售货机购买；按 Q 切换）" % crop.display_name)
		return
	if not RunState.consume_seed(crop.id):
		show_toast("%s种子不足，按 Q 切换种子" % crop.display_name)
		return
	_clear_pests()
	_crop.plant(crop)
	if crop.id == PUMPKIN_ID:
		show_toast("种下 南瓜（15 秒成熟；未成熟时可按 E 套种胡萝卜）")
	else:
		show_toast("种下 胡萝卜（10 秒成熟；5 秒窗口内可早收 45 金，否则变异）")


## 南瓜未成熟时套种胡萝卜（D-019）：消耗 1 个胡萝卜种子，保留南瓜进度与照料
func _try_co_plant() -> void:
	var selected := RunState.selected_crop()
	if selected == null or selected.id != CARROT_ID:
		show_toast("南瓜不能叠种南瓜（按 Q 切到胡萝卜可套种）")
		return
	if RunState.seed_count(CARROT_ID) <= 0:
		show_toast("需要胡萝卜种子（自动售货机购买；按 Q 切换）")
		return
	if not _crop.can_co_plant(selected):
		show_toast("现在不能套种（南瓜成熟后不可套种）")
		return
	if not RunState.consume_seed(CARROT_ID):
		show_toast("需要胡萝卜种子（自动售货机购买；按 Q 切换）")
		return
	_crop.co_plant(selected)
	show_toast("套种胡萝卜成功：混种后不可收获，成熟将直接异变为强化萝卜怪")


# ================================================================ 浇水 / 施肥

## 浇水（喷壶左键；M2-S2）：返回给玩家看的反馈文本
func water_crop() -> String:
	if is_boss_plot:
		return "霸主南瓜地：养育仪式在专用地块进行"
	if _crop.state == CropGrowth.State.EMPTY:
		return "地块是空的，先按 E 种植"
	if not _crop.is_active() or _crop.state == CropGrowth.State.MONSTER:
		return "现在不能浇水"
	if _crop.water_units >= _crop.data.water_required:
		return "水量已够（%d/%d）" % [_crop.water_units, _crop.data.water_required]
	if _crop.water_cooldown > 0.0:
		return "浇水冷却中：还需 %.1f 秒" % _crop.water_cooldown
	if _crop.water():
		watered.emit()
		return "浇水 +1 格（%d/%d）" % [_crop.water_units, _crop.data.water_required]
	return "现在不能浇水"


## 施肥（F；M2-S2；D-019 每次 +15 品质）：返回给玩家看的反馈文本
func fertilize_crop() -> String:
	if is_boss_plot:
		return "霸主南瓜地：养育仪式在专用地块进行"
	if _crop.state == CropGrowth.State.EMPTY or _crop.state == CropGrowth.State.MONSTER:
		return "现在不能施肥"
	if _crop.fertilized_count >= _crop.data.fertilize_max:
		return "施肥已达上限（%d/%d）" % [_crop.fertilized_count, _crop.data.fertilize_max]
	if RunState.fertilizer_count <= 0:
		return "没有肥料了（自动售货机购买：10 金 / 袋）"
	if _crop.fertilize():
		RunState.consume_fertilizer()
		fertilized.emit()
		return "施肥 +15 品质（%d/%d，剩肥料 %d）" % [
			_crop.fertilized_count,
			_crop.data.fertilize_max,
			RunState.fertilizer_count,
		]
	return "现在不能施肥"


# ================================================================ 瞄准信息

## 瞄准该地块时 HUD 顶部显示的状态（M2-S2；D-019 增加混种 / 双作物 / 强化萝卜怪信息）
func get_crop_status_text() -> String:
	if _crop.state == CropGrowth.State.EMPTY or _crop.data == null:
		return ""
	if _crop.state == CropGrowth.State.MONSTER:
		if _crop.co_planted:
			return "混种（南瓜+胡萝卜）· 强化萝卜怪 · HP %d" % _monster_hp()
		return "胡萝卜 · 萝卜怪 · HP %d" % _monster_hp()
	var progress := int(round(_crop.get_progress() * 100.0))
	var head := "混种（南瓜+胡萝卜）" if _crop.co_planted else _crop.data.display_name
	var text := "%s · %s %d%% · 水 %d/%d · 肥 %d/%d · 虫 %d" % [
		head,
		_crop.get_state_label(),
		progress,
		_crop.water_units,
		_crop.data.water_required,
		_crop.fertilized_count,
		_crop.data.fertilize_max,
		_crop.pest_count,
	]
	if _crop.co_planted:
		if _crop.state == CropGrowth.State.MUTATING:
			text += " · 不可采收（即将出现强化萝卜怪）"
		else:
			text += " · 成熟将异变为强化萝卜怪（不可采收）"
	elif _crop.data.harvest_uses_quality and _crop.state == CropGrowth.State.MATURE:
		text += " · 可收获（品质 %d，按品质结算 +%d 金）" % [
			_crop.compute_care_score(),
			_crop.get_harvest_price(),
		]
	return text


# ================================================================ 害虫

## 害虫被击杀（pest.gd 回调）
func on_pest_killed(pest: Node) -> void:
	_pests.erase(pest)
	_crop.remove_pest()
	show_toast("击杀 1 只害虫（剩余 %d）" % _crop.pest_count)


func _spawn_pests(count: int) -> void:
	for index in range(count):
		# 视觉/碰撞都在 Pest.tscn（三层拆分：逻辑根 Area3D + Visual 子场景）
		var pest := PEST_SCENE.instantiate()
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


# ================================================================ 状态变化

func _on_crop_state_changed(new_state: int) -> void:
	if new_state == CropGrowth.State.MUTATING:
		# 变异瞬间冻结品质分（混种体同样在预警开始时冻结）
		_crop.compute_care_score()
	if new_state == CropGrowth.State.GROWING and not is_boss_plot:
		# 虫害只在进入成长时掷一次（混种体也共享这一份虫害）
		var count := _crop.try_spawn_pests()
		if count > 0:
			_spawn_pests(count)
			show_toast("发现虫害：%d 只（切换手枪射击清除）" % count)
	crop_state_changed.emit(new_state, _crop.get_state_label())


# ================================================================ 收获 / 异变 / 击杀

## 收获（胡萝卜早收固定 45 / 南瓜按品质结算）；混种体不可收获
func _harvest_crop() -> void:
	if _crop.data == null or not _crop.can_harvest():
		show_toast("混种中不可采收" if _crop.co_planted else "现在不能采收")
		return
	var crop_name: String = _crop.data.display_name
	var quality_based: bool = _crop.data.harvest_uses_quality
	var care: int = _crop.compute_care_score()
	var water_ok := _crop.water_units >= _crop.data.water_required and not _crop.water_penalty_applied
	var pest_free := _crop.pest_count <= 0
	var fert_count := _crop.fertilized_count
	var gold: int = _crop.harvest_early()
	if gold <= 0:
		show_toast("现在不能采收")
		return
	RunState.add_gold(gold)
	_clear_pests()
	harvested.emit(gold, care)
	var verb := "收获" if quality_based else "提前收割"
	show_toast("%s %s +%d 金 · 品质 %d（水%s 肥%d 虫%s）" % [
		crop_name,
		verb,
		gold,
		care,
		"达标" if water_ok else "缺水",
		fert_count,
		"已清" if pest_free else "残留",
	])


func _on_became_monster() -> void:
	_clear_pests()
	var mixed: bool = _crop.co_planted
	var kind: String = _crop.get_monster_kind()
	var hp: int = _crop.get_monster_hp()
	var monster := MONSTER_SCENE.instantiate()
	# 先 setup 再入树：VisualController 在 _ready 时即可读到 kind（强化萝卜怪外观）
	monster.call("setup", kind, hp, self)
	get_parent().add_child(monster)
	monster.global_position = global_position + Vector3(0.0, 0.8, 0.0)
	_monster = monster
	mutated.emit(kind, hp)
	if mixed:
		show_toast("变异了！强化萝卜怪出现（HP %d，用武器击败；掉落强化核心）" % hp)
	else:
		show_toast("变异了！萝卜怪出现（HP %d，用武器击败）" % hp)


## 怪物被击败（monster.gd 回调）：清空地块 + 掉落核心（基础 / 强化）
func on_monster_killed(monster: Node) -> void:
	if monster != _monster:
		return
	_monster = null
	var mixed: bool = _crop.co_planted
	var care: int = _crop.compute_care_score()
	var base_price: int = _crop.get_base_recycle_price()
	var value: int = RunState.core_value(base_price, care)
	var core_kind := "elite" if mixed else "normal"
	var core := CORE_SCENE.instantiate()
	core.call("setup", value, core_kind)
	get_parent().add_child(core)
	core.global_position = global_position + Vector3(0.0, 0.35, 0.0)
	_crop.reset_after_monster()
	monster_killed.emit(value)
	if mixed:
		show_toast("强化萝卜怪被击败！掉落强化核心（价值 %d 金 · 品质 %d）" % [value, care])
	else:
		show_toast("萝卜怪被击败！掉落基础核心（价值 %d 金 · 品质 %d）" % [value, care])


# ================================================================ 工具

## 截图/测试用：快进作物时间（不用于正式游玩）
func debug_advance(seconds: float) -> void:
	var remaining := seconds
	while remaining > 0.0:
		var step := minf(remaining, 0.05)
		_crop.tick(step)
		remaining -= step


## 当前怪物 HP（无怪物时取数据表值；强化怪取 co_plant HP）
func _monster_hp() -> int:
	if _monster != null and is_instance_valid(_monster) and _monster.has_method("get_hp"):
		return int(_monster.call("get_hp"))
	if _crop.data == null:
		return 0
	return _crop.get_monster_hp()


## 视觉层只读查询：当前阶段 / 进度 / 作物 id / 是否混种（动画只读逻辑状态，不反向推进）
func get_visual_state() -> Dictionary:
	var crop_id := ""
	if _crop.data != null and _crop.state != CropGrowth.State.EMPTY:
		crop_id = _crop.data.id
	return {
		"state": _crop.state,
		"progress": _crop.get_progress(),
		"active": _crop.is_active(),
		"state_label": _crop.get_state_label(),
		"crop_id": crop_id,
		"mixed": _crop.co_planted and _crop.state != CropGrowth.State.EMPTY,
	}


## 瞄准信息用的碰撞体（射线命中后读 get_crop_status_text）
## 属于「碰撞层」（D-008），不是 Visual；层 4 与玩家/地形互不干扰
func _create_aim_area() -> void:
	var size := Vector3(2, 0.6, 2)
	if is_boss_plot:
		size = Vector3(3, 0.6, 3)
	var shape := BoxShape3D.new()
	shape.size = size
	var collision := CollisionShape3D.new()
	collision.shape = shape
	var aim_body := StaticBody3D.new()
	aim_body.name = "AimArea"
	aim_body.collision_layer = AIM_LAYER
	aim_body.collision_mask = 0
	aim_body.position = Vector3(0.0, 0.3, 0.0)
	aim_body.set_meta("plot_ref", self)
	aim_body.add_child(collision)
	add_child(aim_body)
