extends Interactable
## 种植地块（D-019：胡萝卜 / 南瓜 / 套种混种体；D-025：选中物品 + 左键种植/套种，E 只收获）
##
## 普通地块 2x2m 单株，霸主南瓜地 3x3m 专用（BossPlot.gd 负责养育仪式）。
## 逻辑在 CropGrowth（纯 RefCounted）：单 CropGrowth 承载「单作物 / 混种体」两种形态
## （混种体 = 南瓜的 CropGrowth + co_planted，等效一株：单进度 / 单份水肥虫 / 单份品质）。
## 本脚本只做：推进时间、E 收获 / 左键 use_seed、浇水/施肥入口、生成怪物/核心、发视觉信号、HUD 提示。
## D-025：不再持有独立的种子/肥料计数；种植/套种由 use_seed(当前选中种子) 驱动，
## 施肥成功才消耗当前选中肥料，收获把作物放进物品栏（不再直接加金币）；E 只在作物可收获时收获，
## 其余状态仅提示、不推进。逻辑只发信号；视觉由 VisualController → PlotVisual 读取 get_visual_state() 驱动（只读）。

const PEST_SCENE := preload("res://Scenes/Props/Pest.tscn")
const MONSTER_SCENE := preload("res://Scenes/Props/Monster.tscn")
const CORE_SCENE := preload("res://Scenes/Props/CorePickup.tscn")
## 瞄准信息用的碰撞层（与物理层分开）
const AIM_LAYER := 4
const CARROT_ID := "carrot"
const PUMPKIN_ID := "pumpkin"
const CARROT_SEED_ID := "carrot_seed"
const PUMPKIN_SEED_ID := "pumpkin_seed"
const BOSS_SEED_ID := "boss_seed"
const FERTILIZER_ID := "fertilizer"
const FULL_HARVEST_TOAST := "物品栏已满（5/5），无法收获（先丢弃或交付一件物品）"
const BOSS_PLOT_FALLBACK_PROMPT := "霸主南瓜地：选中霸主种子按左键种下"
const BOSS_SEED_WRONG_PLOT := "霸主种子只能在霸主南瓜地使用（靠近霸主南瓜地后选中按左键）"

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
## D-033：最近一次已知的怪物位置（怪物实例异常时的死亡位置兜底，绝不退回田地中心）
var _monster_last_position: Vector3 = Vector3.ZERO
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
	if _monster != null and is_instance_valid(_monster) and _monster is Node3D:
		_monster_last_position = (_monster as Node3D).global_position


# ================================================================ 提示文案

func get_prompt(_player: Node) -> String:
	if is_boss_plot:
		return BOSS_PLOT_FALLBACK_PROMPT
	if _crop.state == CropGrowth.State.EMPTY or _crop.data == null:
		return _empty_prompt()
	if _crop.co_planted:
		return _mixed_prompt()
	if _crop.data.id == PUMPKIN_ID:
		return _pumpkin_prompt()
	return _carrot_prompt()


## 空地：提示选中种子后按左键（D-025：种子作为物品放在物品栏，不再有独立种子栏）
func _empty_prompt() -> String:
	return "空地：选中种子后按左键种植"


## 胡萝卜单作提示（成熟/异变预警按 E 收获，价值取最终收获价：未施肥 45 / 已施肥 75；发芽/成长中不可叠种）
func _carrot_prompt() -> String:
	var progress := int(round(_crop.get_progress() * 100.0))
	match _crop.state:
		CropGrowth.State.MONSTER:
			return "胡萝卜：萝卜怪 HP %d（用武器击败）" % _monster_hp()
		CropGrowth.State.MATURE:
			return "胡萝卜：成熟可收割 %d%%  按 E 收获（价值 %d 金）" % [progress, _crop.get_harvest_price()]
		CropGrowth.State.MUTATING:
			return "胡萝卜：异变预警 %d%%  按 E 收获（价值 %d 金）" % [progress, _crop.get_harvest_price()]
		_:
			return "胡萝卜：%s %d%%（成熟后按 E 收获）" % [_crop.get_state_label(), progress]


## 南瓜单作提示（未成熟时选中胡萝卜种子按左键可套种；成熟按 E 收获品质价）
func _pumpkin_prompt() -> String:
	var progress := int(round(_crop.get_progress() * 100.0))
	match _crop.state:
		CropGrowth.State.GERMINATING, CropGrowth.State.GROWING:
			var suffix := "  左键套种胡萝卜"
			if RunState.get_selected_item_id() != CARROT_SEED_ID:
				suffix = "  选中胡萝卜种子按左键可套种"
			return "南瓜：%s %d%%%s" % [_crop.get_state_label(), progress, suffix]
		CropGrowth.State.MATURE:
			return "南瓜：成熟可收获 %d%%  按 E 收获（品质 %d，价值 %d 金）" % [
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


# ================================================================ E 键交互（只收获）

## 按 E：只在 _crop.can_harvest() 为真时收获（胡萝卜成熟/异变预警、南瓜成熟）；其余状态
## （空地/发芽/成长/混种/怪物/南瓜成熟前/霸主地回退）不改状态、不消耗、不种植/套种/投喂，只提示。
## 种植/套种走左键 use_seed；浇水/施肥/投喂分别由喷壶/肥料/强化核心的左键入口触发。
func interact(_player: Node) -> void:
	if _crop.can_harvest():
		_harvest_crop()
		return
	show_toast(get_prompt(null))


# ================================================================ 左键种子入口（种植 / 套种）

## 左键种子入口（PlayerTool 在 2.5m 内最近普通地块调用；霸主地由 BossPlot 处理）。
## 校验当前选中物品与 seed_item_id 一致；任何失败都不消耗、不改地块状态。返回并 toast 给玩家看的文本。
func use_seed(seed_item_id: String) -> String:
	var selected_id := RunState.get_selected_item_id()
	if selected_id.is_empty() or selected_id != seed_item_id:
		return _seed_result("现在不能种植")
	if seed_item_id == BOSS_SEED_ID:
		return _seed_result(BOSS_SEED_WRONG_PLOT)
	if is_boss_plot:
		return _seed_result("现在不能种植")
	if seed_item_id != CARROT_SEED_ID and seed_item_id != PUMPKIN_SEED_ID:
		return _seed_result("现在不能种植")
	# 空地：种下对应作物（成功才消耗当前选中种子）
	if _crop.state == CropGrowth.State.EMPTY or _crop.data == null:
		return _plant_from_seed(seed_item_id)
	# 混种体：不可再种/套种（怪物阶段给怪物提示）
	if _crop.co_planted:
		if _crop.state == CropGrowth.State.MONSTER:
			return _seed_result("混种（南瓜+胡萝卜）：强化萝卜怪 HP %d（用武器击败）" % _monster_hp())
		return _seed_result("现在不能种植")
	# 南瓜单作
	if _crop.data.id == PUMPKIN_ID:
		match _crop.state:
			CropGrowth.State.GERMINATING, CropGrowth.State.GROWING:
				if seed_item_id == CARROT_SEED_ID:
					return _co_plant_from_seed()
				return _seed_result("南瓜不能叠种南瓜（选中胡萝卜种子按左键可套种）")
			CropGrowth.State.MATURE:
				return _seed_result("南瓜已成熟，按 E 收获")
			_:
				return _seed_result("现在不能种植")
	# 胡萝卜单作
	match _crop.state:
		CropGrowth.State.MATURE, CropGrowth.State.MUTATING:
			return _seed_result("胡萝卜已成熟，按 E 收获")
		CropGrowth.State.MONSTER:
			return _seed_result("胡萝卜：萝卜怪 HP %d（用武器击败）" % _monster_hp())
		CropGrowth.State.GERMINATING, CropGrowth.State.GROWING:
			if seed_item_id == CARROT_SEED_ID:
				return _seed_result("胡萝卜不能叠种胡萝卜")
			return _seed_result("只能先种南瓜，再在南瓜未成熟时套种胡萝卜")
		_:
			return _seed_result("现在不能种植")


## 空地种植：消耗当前选中种子并种下；失败不消耗、不改地块
func _plant_from_seed(seed_item_id: String) -> String:
	var crop_id := CARROT_ID if seed_item_id == CARROT_SEED_ID else PUMPKIN_ID
	var crop := RunState.get_crop(crop_id)
	if crop == null:
		return _seed_result("现在不能种植")
	if RunState.remove_item_at(RunState.get_selected_slot()).is_empty():
		return _seed_result("现在不能种植")
	_clear_pests()
	_crop.plant(crop)
	if crop_id == PUMPKIN_ID:
		return _seed_result("种下 南瓜（15 秒成熟；未成熟时选中胡萝卜种子按左键可套种）")
	return _seed_result("种下 胡萝卜（10 秒成熟；5 秒窗口内可早收 45 金，否则变异）")


## 南瓜未成熟时套种胡萝卜（D-019）：消耗当前选中胡萝卜种子，保留南瓜进度与照料
func _co_plant_from_seed() -> String:
	var carrot := RunState.get_crop(CARROT_ID)
	if carrot == null:
		return _seed_result("现在不能种植")
	if not _crop.can_co_plant(carrot):
		return _seed_result("现在不能套种（南瓜成熟后不可套种）")
	if RunState.remove_item_at(RunState.get_selected_slot()).is_empty():
		return _seed_result("现在不能套种（南瓜成熟后不可套种）")
	if not _crop.co_plant(carrot):
		return _seed_result("现在不能套种（南瓜成熟后不可套种）")
	return _seed_result("套种胡萝卜成功：混种后不可收获，成熟将直接异变为强化萝卜怪")


## 种子反馈统一出口：toast 并返回同一文本（PlayerTool 拿返回值再 toast 一次也是同一句话）
func _seed_result(text: String) -> String:
	show_toast(text)
	return text


# ================================================================ 浇水 / 施肥

## 浇水（喷壶左键；M2-S2）：返回给玩家看的反馈文本；不消耗喷壶
func water_crop() -> String:
	if is_boss_plot:
		return "先选中霸主种子按左键种下"
	if _crop.state == CropGrowth.State.EMPTY:
		return "地块是空的，先选中种子按左键种植"
	if not _crop.is_active() or _crop.state == CropGrowth.State.MONSTER:
		return "现在不能浇水"
	if _crop.water_units >= _crop.data.water_required:
		return "水量已够（%d/%d）" % [_crop.water_units, _crop.data.water_required]
	if _crop.water_cooldown > 0.0:
		return "浇水冷却中：还需 %.1f 秒" % _crop.water_cooldown
	if _crop.water():
		watered.emit()
		return "浇水成功！"
	return "现在不能浇水"


## 施肥（肥料左键；M2-S2；D-025 成功才消耗当前选中 1 个肥料；D-033 每株 1 次、不再加品质，
## 改为最终收获价 / 核心价值 +30）：返回给玩家看的反馈文本
func fertilize_crop() -> String:
	if is_boss_plot:
		return "现在不能施肥"
	if _crop.state == CropGrowth.State.EMPTY or _crop.state == CropGrowth.State.MONSTER or _crop.data == null:
		return "现在不能施肥"
	if _crop.fertilized_count >= _crop.data.fertilize_max:
		return "施肥已达上限（%d/%d）" % [_crop.fertilized_count, _crop.data.fertilize_max]
	if RunState.get_selected_item_id() != FERTILIZER_ID:
		return "现在不能施肥"
	if not _crop.fertilize():
		return "现在不能施肥"
	RunState.remove_item_at(RunState.get_selected_slot())
	fertilized.emit()
	return "施肥成功！"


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
		text += " · 可收获（品质 %d，价值 %d 金）" % [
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
			show_toast("发现虫害：%d 只（用手枪射击清除）" % count)
	crop_state_changed.emit(new_state, _crop.get_state_label())


# ================================================================ 收获 / 异变 / 击杀

## 收获（E；D-025）：先查物品栏空位，满 5 格不改作物；成功把作物作为物品放入第一个空槽（不自动选中），
## 不再直接加金币；胡萝卜 value=45，南瓜 value=品质价（与 harvest_early() 返回值一致）；harvested 信号照旧。
func _harvest_crop() -> void:
	if _crop.data == null or not _crop.can_harvest():
		show_toast("混种中不可采收" if _crop.co_planted else "现在不能采收")
		return
	if not RunState.has_free_slot():
		show_toast(FULL_HARVEST_TOAST)
		return
	var item_id: String = _crop.data.id
	var quality_based: bool = _crop.data.harvest_uses_quality
	var care: int = _crop.compute_care_score()
	var value: int = _crop.get_harvest_price()
	if value <= 0:
		show_toast("现在不能采收")
		return
	# 防御性：先入栏再收作物；入栏失败绝不改变作物状态
	var slot := RunState.add_item(item_id, value)
	if slot < 0:
		show_toast(FULL_HARVEST_TOAST)
		return
	var gold: int = _crop.harvest_early()
	if gold <= 0:
		# 防御性回滚：作物仍在，移除刚放入的物品
		RunState.remove_item_at(slot)
		show_toast("现在不能采收")
		return
	_clear_pests()
	harvested.emit(gold, care)
	if quality_based:
		show_toast("收获 南瓜：价值 %d 金 · 品质 %d（已放入物品栏）" % [gold, care])
	else:
		show_toast("提前收割 胡萝卜：价值 %d 金（已放入物品栏）" % gold)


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
	_monster_last_position = monster.global_position
	mutated.emit(kind, hp)
	if mixed:
		show_toast("变异了！强化萝卜怪出现（HP %d，用武器击败；掉落强化核心）" % hp)
	else:
		show_toast("变异了！萝卜怪出现（HP %d，用武器击败）" % hp)


## 怪物被击败（monster.gd 回调）：清空地块 + 掉落核心（基础 / 强化；D-025 核心改为 E 拾取）
## D-033：核心落在怪物死亡瞬间的 xz（向下求地面 +0.35）；施肥过的作物核心价值在基础值上 +30。
func on_monster_killed(monster: Node) -> void:
	if monster != _monster:
		return
	# 先记录死亡位置（回调期间 monster 仍有效；之后才重置地块）
	var death_position := _monster_death_position(monster)
	_monster = null
	var mixed: bool = _crop.co_planted
	var care: int = _crop.compute_care_score()
	var base_price: int = _crop.get_base_recycle_price()
	var value: int = RunState.core_value(base_price, care)
	if _crop.fertilized_count > 0:
		value += CropGrowth.FERTILIZE_VALUE_BONUS
	var core_kind := "elite" if mixed else "normal"
	var core := CORE_SCENE.instantiate()
	core.call("setup", value, core_kind)
	get_parent().add_child(core)
	core.global_position = _core_drop_position(death_position, monster)
	_crop.reset_after_monster()
	monster_killed.emit(value)
	if mixed:
		show_toast("强化萝卜怪被击败！掉落强化核心（价值 %d 金 · 品质 %d）" % [value, care])
	else:
		show_toast("萝卜怪被击败！掉落基础核心（价值 %d 金 · 品质 %d）" % [value, care])


## D-033：死亡位置（优先 monster 当前全局位置；实例异常时用最后已知位置，不退回田地中心）
func _monster_death_position(monster: Node) -> Vector3:
	if monster != null and is_instance_valid(monster) and monster is Node3D:
		return (monster as Node3D).global_position
	return _monster_last_position


## D-033：核心落点 = 死亡位置 xz；从死亡位置上方朝下找物理层 1 的 body 地面（忽略 Area，
## 排除玩家 / 怪物 / 霸主），命中则 y = 地面 y + 0.35；无物理世界 / 无命中（测试）时
## 保留死亡 xz 且 y = 死亡 y + 0.35。
func _core_drop_position(death_position: Vector3, monster: Node = null) -> Vector3:
	var fallback := Vector3(death_position.x, death_position.y + 0.35, death_position.z)
	if not is_inside_tree():
		return fallback
	var world := get_world_3d()
	if world == null:
		return fallback
	var space := world.direct_space_state
	if space == null:
		return fallback
	var from := Vector3(death_position.x, death_position.y + 5.0, death_position.z)
	var to := Vector3(death_position.x, death_position.y - 50.0, death_position.z)
	var query := PhysicsRayQueryParameters3D.create(from, to)
	query.collision_mask = 1
	query.collide_with_areas = false
	query.collide_with_bodies = true
	query.exclude = _core_drop_ray_excludes(monster)
	var hit := space.intersect_ray(query)
	if hit.is_empty():
		return fallback
	var hit_position: Vector3 = hit.get("position", death_position)
	return Vector3(death_position.x, hit_position.y + 0.35, death_position.z)


## D-033：核心落点射线的排除列表：死亡怪物、玩家、所有怪物与霸主（避免射线打到角色而非地面）
func _core_drop_ray_excludes(monster: Node = null) -> Array[RID]:
	var exclude: Array[RID] = []
	if monster != null and is_instance_valid(monster) and monster is CollisionObject3D:
		exclude.append((monster as CollisionObject3D).get_rid())
	for group_name in ["player", "monsters", "boss"]:
		for node in get_tree().get_nodes_in_group(group_name):
			if node is CollisionObject3D:
				var rid := (node as CollisionObject3D).get_rid()
				if not exclude.has(rid):
					exclude.append(rid)
	return exclude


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
