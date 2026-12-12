class_name CropGrowth
extends RefCounted
## 单株作物的纯逻辑状态机（MVP_SPEC §6.2）
##
## EMPTY → GERMINATING(5s) → GROWING → MATURE(30s 窗口) → MUTATING(5s 预警) → MONSTER
## 不依赖任何场景节点：地块（plot.gd）只负责显示与输入，逻辑全部在这里，便于 headless 测试。
## 缺水规则：成熟时浇水量不足 → 生长耗时 ×1.5（只罚一次）且品质不加水分。

enum State { EMPTY, GERMINATING, GROWING, MATURE, MUTATING, MONSTER }

signal state_changed(new_state: int)
signal became_monster()

## 浇水冷却（秒），2026-11-13 试玩调整：10s → 5s
const WATER_COOLDOWN := 5.0

var data: CropData = null
var state: State = State.EMPTY
var state_time: float = 0.0

var growth_total: float = 0.0
var growth_elapsed: float = 0.0
var water_units: int = 0
var water_cooldown: float = 0.0
var water_penalty_applied: bool = false
var watered_ok: bool = false
var fertilized_count: int = 0
var pest_count: int = 0
var care_score: int = 40


## 种下作物
func plant(crop: CropData) -> void:
	data = crop
	state = State.GERMINATING
	state_time = 0.0
	growth_total = 0.0
	growth_elapsed = 0.0
	water_units = 0
	water_cooldown = 0.0
	water_penalty_applied = false
	watered_ok = false
	fertilized_count = 0
	pest_count = 0
	care_score = 40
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
			growth_elapsed += delta
			if growth_elapsed >= growth_total:
				if water_units >= data.water_required:
					watered_ok = true
					_enter(State.MATURE)
				elif not water_penalty_applied:
					# 缺水：生长耗时 ×1.5，且品质不加水分（只罚一次）
					water_penalty_applied = true
					watered_ok = false
					growth_total *= 1.5
				else:
					_enter(State.MATURE)
		State.MATURE:
			if state_time >= CropData.MATURE_WINDOW:
				_enter(State.MUTATING)
		State.MUTATING:
			if state_time >= CropData.MUTATION_WARNING:
				_enter(State.MONSTER)
				became_monster.emit()


## 浇水（生长阶段有效；每次 1 格，10s 冷却）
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


## 施肥（每次 +10 品质，受 fertilize_max 限制）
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


## 品质分：初始 40；水分达标 +20；施肥每次 +10（最多 +20）；无虫害 +20；上限 100
func compute_care_score() -> int:
	var score := 40
	if water_units >= data.water_required and not water_penalty_applied:
		score += 20
	score += mini(fertilized_count * 10, 20)
	if pest_count <= 0:
		score += 20
	care_score = clampi(score, 0, 100)
	return care_score


## 提前收割（仅成熟窗口/异变预警可收割），返回金币，随后地块清空
func harvest_early() -> int:
	if state != State.MATURE and state != State.MUTATING:
		return 0
	compute_care_score()
	var value: int = data.early_harvest_price
	_reset()
	return value


## 阶段中文名
func get_state_label() -> String:
	match state:
		State.EMPTY:
			return "空地"
		State.GERMINATING:
			return "发芽中"
		State.GROWING:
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
		State.MATURE, State.MUTATING:
			return 0.9 + 0.1 * clampf(state_time / CropData.MATURE_WINDOW, 0.0, 1.0)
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
	water_penalty_applied = false
	watered_ok = false
	fertilized_count = 0
	pest_count = 0
	state_changed.emit(state)
