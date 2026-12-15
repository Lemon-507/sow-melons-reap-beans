class_name CropGrowth
extends RefCounted
## 单株作物的纯逻辑状态机（MVP_SPEC §6.2；D-019 扩展南瓜 / 套种）
##
## 胡萝卜（默认）：EMPTY → GERMINATING(5s) → GROWING → MATURE(5s 窗口) → MUTATING(5s 预警) → MONSTER
## 南瓜（can_mutate=false）：EMPTY → GERMINATING(5s) → GROWING → MATURE（永久保持，可随时收获）→ 永不变异
## 套种混种体（南瓜 + 胡萝卜，co_planted=true）：沿用南瓜进度；到达成熟点直接跳过 MATURE →
##   MUTATING(5s 预警，不可采收) → MONSTER（强化萝卜怪）。等效一株：单进度/单份水肥虫/单份品质。
## 不依赖任何场景节点：地块（Plot.gd）只负责显示与输入，逻辑全部在这里，便于 headless 测试。
## D-032 成长规则：GROWING 阶段必须同时满足「水量达标」且「无虫害」才会推进 growth_elapsed；
## 任一条件不满足时成长进度暂停（发芽 5s 照常，成熟/异变时间线不变）；浇水并清完害虫后从冻结进度继续。
## 品质公式（D-019；D-033）：care = clamp(40 + 水达标 20 + 无虫害 20, 0, 100)；
## 肥料不再增加 care/品质，改为每株限施 1 次、最终收获价 / 核心价值 +30（只加在最终结算值上）。

enum State { EMPTY, GERMINATING, GROWING, MATURE, MUTATING, MONSTER }

signal state_changed(new_state: int)
signal became_monster()

## 浇水冷却（秒），2026-11-13 试玩调整：10s → 5s
const WATER_COOLDOWN := 5.0
## D-033：施肥成功后，该株最终收获售价 / 掉落核心价值在原有计算值上 +30（不参与品质倍率）
const FERTILIZE_VALUE_BONUS := 30

var data: CropData = null
var state: State = State.EMPTY
var state_time: float = 0.0

var growth_total: float = 0.0
var growth_elapsed: float = 0.0
var water_units: int = 0
var water_cooldown: float = 0.0
var watered_ok: bool = false
var fertilized_count: int = 0
var pest_count: int = 0
var care_score: int = 40
## D-019：混种标记（南瓜 + 胡萝卜 套种）；等效一株，共享进度与照料
var co_planted: bool = false
## 混种伙伴（胡萝卜）数据；仅 co_planted 时有值（只读引用，不参与自身时间线）
var co_partner: CropData = null


## 品质倍率（统一实现，避免漂移）：0.8 + clamp(care, 0, 100)/100 × 0.7
## 核心价值 / 南瓜收获价都走这里（RunState.core_value 与 harvest_early 共用）。
static func quality_multiplier(score: int) -> float:
	return 0.8 + clampf(float(score), 0.0, 100.0) / 100.0 * 0.7


## 种下作物（重置全部状态，含混种标记）
func plant(crop: CropData) -> void:
	data = crop
	state = State.GERMINATING
	state_time = 0.0
	growth_total = 0.0
	growth_elapsed = 0.0
	water_units = 0
	water_cooldown = 0.0
	watered_ok = false
	fertilized_count = 0
	pest_count = 0
	care_score = 40
	co_planted = false
	co_partner = null
	state_changed.emit(state)


## 是否处于需要持续推进的状态
func is_active() -> bool:
	return state != State.EMPTY and state != State.MONSTER


## 推进时间（由地块每帧调用；测试里可直接用大步长快进）
func tick(delta: float) -> void:
	if not is_active():
		return
	state_time += delta
	if water_cooldown > 0.0:
		water_cooldown = maxf(water_cooldown - delta, 0.0)

	match state:
		State.GERMINATING:
			if state_time >= CropData.GERMINATION_TIME:
				state = State.GROWING
				state_time = 0.0
				growth_total = maxf(data.grow_time - CropData.GERMINATION_TIME, 0.1)
				growth_elapsed = 0.0
				state_changed.emit(state)
		State.GROWING:
			if water_units < data.water_required or pest_count > 0:
				return
			growth_elapsed += delta
			if growth_elapsed >= growth_total:
				watered_ok = true
				_enter_after_growth()
		State.MATURE:
			if not data.can_mutate:
				# D-019：单作南瓜成熟后永远保持 MATURE，永不变异
				return
			if state_time >= CropData.MATURE_WINDOW:
				_enter(State.MUTATING)
		State.MUTATING:
			if state_time >= CropData.MUTATION_WARNING:
				_enter(State.MONSTER)
				became_monster.emit()


## 到达成熟点后的分支：混种体跳过 MATURE 直接进入 5s 异变预警；其余进入 MATURE
func _enter_after_growth() -> void:
	if co_planted:
		_enter(State.MUTATING)
	else:
		_enter(State.MATURE)


## 浇水（生长阶段有效；每次 1 格，5s 冷却）。混种体共用这一份水。
func water() -> bool:
	if state != State.GERMINATING and state != State.GROWING:
		return false
	if water_cooldown > 0.0:
		return false
	if water_units >= data.water_required:
		return false
	water_units += 1
	water_cooldown = WATER_COOLDOWN
	return true


## 施肥（每株受 fertilize_max 限制，D-033 起为 1 次；不再增加品质，混种体共用这一份肥料）
func fertilize() -> bool:
	if state == State.EMPTY or state == State.MONSTER:
		return false
	if fertilized_count >= data.fertilize_max:
		return false
	fertilized_count += 1
	return true


## 生成虫害（M2-S2 接入概率；测试可直接调用）
func add_pests(count: int) -> void:
	pest_count += maxi(count, 0)


## 进入成长阶段时掷虫害（MVP_SPEC §6.1），返回生成的虫数量（0 = 没有）
## 传入 rng 可复现（测试用）；不传则用随机数
func try_spawn_pests(rng: RandomNumberGenerator = null) -> int:
	if data == null or state != State.GROWING:
		return 0
	if data.pest_spawn_chance <= 0.0 or data.pest_max <= 0:
		return 0
	var generator := rng
	if generator == null:
		generator = RandomNumberGenerator.new()
		generator.randomize()
	if generator.randf() > data.pest_spawn_chance:
		return 0
	var count := generator.randi_range(data.pest_min, data.pest_max)
	pest_count += count
	return count


## 击杀一只虫害
func remove_pest() -> bool:
	if pest_count <= 0:
		return false
	pest_count -= 1
	return true


## 品质分（D-019；D-032 删除已废除的缺水惩罚字段判断；D-033 移除肥料加成）：
## 初始 40；水分达标 +20；无虫害 +20；上限 100（正常成熟 care=80）
func compute_care_score() -> int:
	var score := 40
	if water_units >= data.water_required:
		score += 20
	if pest_count <= 0:
		score += 20
	care_score = clampi(score, 0, 100)
	return care_score


## 当前是否允许按 E 收获（只读判断；真正的收获结算在 harvest_early）
## - 混种体：任何阶段都不可收获（成熟点直接进入预警 → 强化怪）
## - 胡萝卜单作：MATURE / MUTATING 均可提前收割（固定 45）
## - 南瓜单作：只有 MATURE 可收获（按品质结算）；永不进入 MUTATING
func can_harvest() -> bool:
	if data == null or co_planted:
		return false
	if state == State.MATURE:
		return true
	if state == State.MUTATING:
		return data.can_mutate
	return false


## 当前预计收获价（只读预览；不重置状态）
func get_harvest_price() -> int:
	if data == null or not can_harvest():
		return 0
	compute_care_score()
	var value := 0
	if data.harvest_uses_quality:
		value = int(round(float(data.early_harvest_price) * quality_multiplier(care_score)))
	else:
		value = data.early_harvest_price
	# D-033：施肥加算只作用于最终售价，不进入品质倍率
	if fertilized_count > 0:
		value += FERTILIZE_VALUE_BONUS
	return value


## 收获（仅 can_harvest() 为真时生效），返回金币，随后地块清空；否则返回 0 且不改变状态
func harvest_early() -> int:
	if data == null or not can_harvest():
		return 0
	compute_care_score()
	var value := 0
	if data.harvest_uses_quality:
		# 南瓜：基础 60 金 × 品质倍率（care 40–100 → 65–90 金）
		value = int(round(float(data.early_harvest_price) * quality_multiplier(care_score)))
	else:
		# 胡萝卜：早收固定 45 金，不随品质
		value = data.early_harvest_price
	# D-033：施肥加算只作用于最终售价，不进入品质倍率
	if fertilized_count > 0:
		value += FERTILIZE_VALUE_BONUS
	_reset()
	return value


## 是否可以在当前状态把 partner 套种到本株（仅南瓜；且南瓜处于发芽/成长中、尚未混种）
func can_co_plant(partner: CropData) -> bool:
	if data == null or partner == null:
		return false
	if co_planted:
		return false
	if data.co_plant_partner_id.is_empty() or partner.id != data.co_plant_partner_id:
		return false
	return state == State.GERMINATING or state == State.GROWING


## 套种：只打标记、不重置进度与照料（D-019：混种体沿用南瓜进度与照料）
func co_plant(partner: CropData) -> bool:
	if not can_co_plant(partner):
		return false
	co_planted = true
	co_partner = partner
	return true


## 异变时生成的怪物 kind（混种体为强化萝卜怪）
func get_monster_kind() -> String:
	if co_planted and not data.co_plant_monster_kind.is_empty():
		return data.co_plant_monster_kind
	return data.monster_kind


## 异变时生成的怪物 HP（混种体 200）
func get_monster_hp() -> int:
	if co_planted and data.co_plant_monster_hp > 0:
		return data.co_plant_monster_hp
	return data.monster_hp


## 掉落核心的基础回收价（混种体=强化核心 300；基础=100）
func get_base_recycle_price() -> int:
	if co_planted and data.co_plant_base_recycle_price > 0:
		return data.co_plant_base_recycle_price
	return data.base_recycle_price


## D-032：成长阶段是否因缺水或有害虫而暂停推进（只读查询，与 get_state_label() 的暂停文案同判定）
func is_growth_paused() -> bool:
	if state != State.GROWING or data == null:
		return false
	return water_units < data.water_required or pest_count > 0


## 阶段中文名
func get_state_label() -> String:
	match state:
		State.EMPTY:
			return "空地"
		State.GERMINATING:
			return "发芽中"
		State.GROWING:
			if is_growth_paused():
				var missing_water := water_units < data.water_required
				var has_pests := pest_count > 0
				if missing_water and has_pests:
					return "缺水+虫害暂停"
				if missing_water:
					return "缺水暂停"
				return "虫害暂停"
			return "成长中"
		State.MATURE:
			return "成熟可收割"
		State.MUTATING:
			return "异变预警"
		State.MONSTER:
			return "怪物"
	return "未知"


## 0~1 的总体进度（HUD 用）
func get_progress() -> float:
	match state:
		State.EMPTY:
			return 0.0
		State.GERMINATING:
			return 0.1 * clampf(state_time / CropData.GERMINATION_TIME, 0.0, 1.0)
		State.GROWING:
			return lerpf(0.1, 0.9, clampf(growth_elapsed / maxf(growth_total, 0.01), 0.0, 1.0))
		State.MATURE:
			if data != null and not data.can_mutate:
				return 1.0  # 南瓜成熟后永久保持满进度
			return 0.9 + 0.1 * clampf(state_time / CropData.MATURE_WINDOW, 0.0, 1.0)
		State.MUTATING:
			return 0.9 + 0.1 * clampf(state_time / CropData.MUTATION_WARNING, 0.0, 1.0)
	return 1.0


## 怪物被击败后清空地块（M3）
func reset_after_monster() -> void:
	_reset()


func _enter(new_state: State) -> void:
	state = new_state
	state_time = 0.0
	state_changed.emit(state)


func _reset() -> void:
	var old_data := data
	data = old_data
	state = State.EMPTY
	state_time = 0.0
	growth_total = 0.0
	growth_elapsed = 0.0
	water_units = 0
	water_cooldown = 0.0
	watered_ok = false
	fertilized_count = 0
	pest_count = 0
	co_planted = false
	co_partner = null
	state_changed.emit(state)
