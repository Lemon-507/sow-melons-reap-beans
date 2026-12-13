extends Node
## 单局状态（M3 改版后）
##
## 设计变更 D-015（用户授权）：删除霰弹枪与肉瓜；武器链 = 草叉 → 手枪 → 步枪；
## 初始 0 金、草叉+喷壶；地上随机刷新小蘑菇，采集后在回收站每朵卖 20 金；
## 手枪 150 金商店购买；步枪 300 金且必须持有 1 个豆怪核心（购买时消耗）。
## 金币与库存都是运行时状态，不做存档（MVP_SPEC §1 明确无存档）。

signal seed_changed()
signal health_changed(current: int, max_hp: int)

## 作物数据（改版后只有快豆）
const CROPS := {
	"bean": preload("res://Resources/Crops/bean.tres"),
}
const SEED_ORDER: Array[String] = ["bean"]
## 装备槽顺序（1~4 切换）：1 草叉 / 2 喷壶 / 3 手枪 / 4 步枪
const TOOL_SLOTS: Array[String] = ["pitchfork", "watering_can", "pistol", "rifle"]
const TOOL_NAMES := {
	"pitchfork": "草叉",
	"watering_can": "喷壶",
	"pistol": "手枪",
	"rifle": "步枪",
}

## 改版后初始金币 0：靠采集蘑菇/卖作物启动（D-015）
var gold: int = 0
## 玩家生命（MVP_SPEC §7.2；死亡/重开完整逻辑 M5）
const MAX_HP := 100
var hp: int = MAX_HP
## 本局已用时间（HUD 计时；商店暂停时 HUD 不 process，所以暂停不计时）
var run_time: float = 0.0
var run_active: bool = true
## 背包中的回收核心价值列表（M3：每个核心已在掉落时按品质算好金币）
var core_values: Array[int] = []
## 背包中的蘑菇数量（M3 改版：地上刷新，回收站每朵 20 金）
var mushroom_count: int = 0
## M3 起种子/肥料全部从商店购买（初始无种子；仅快豆 + 霸主种子）
var seed_stock: Dictionary = {"bean": 0, "boss": 0}
var selected_seed_id: String = "bean"
## 初始装备（D-015：草叉 + 喷壶；手枪需购买）
var owned_tools: Array[String] = ["pitchfork", "watering_can"]
var current_tool_id: String = "pitchfork"
var fertilizer_count: int = 0

## 商店商品（D-015 改版）
const SHOP_ITEMS := {
	"boss_seed": {"name": "霸主种子", "price": 250, "desc": "M4 boss 专用"},
	"pistol": {"name": "手枪", "price": 150, "desc": "10 伤害 / 12 发 / 换弹 1.2s"},
	"rifle": {"name": "步枪", "price": 300, "desc": "25 伤害 / 8 发；需持有 1 个豆怪核心（购买消耗）"},
	"fertilizer": {"name": "肥料", "price": 15, "desc": "施肥 +10 品质"},
	"medkit": {"name": "医疗包", "price": 30, "desc": "立即回 50 HP"},
	"bean_seed": {"name": "快豆种子", "price": 20, "desc": "快豆 ×1"},
}

## 蘑菇单价（回收站出售）
const MUSHROOM_PRICE := 20


func get_crop(id: String) -> CropData:
	return CROPS.get(id) as CropData


func selected_crop() -> CropData:
	return get_crop(selected_seed_id)


func seed_count(id: String) -> int:
	return int(seed_stock.get(id, 0))


## 消耗一颗种子；种子耗尽时自动切到还有库存的种子
func consume_seed(id: String) -> bool:
	var count := seed_count(id)
	if count <= 0:
		return false
	seed_stock[id] = count - 1
	if seed_count(id) <= 0 and selected_seed_id == id:
		cycle_seed()
	seed_changed.emit()
	return true


func add_gold(amount: int) -> void:
	gold = maxi(gold + amount, 0)


## 采集蘑菇（D-015）：进背包，回收站出售
func add_mushroom(count: int = 1) -> void:
	mushroom_count = maxi(mushroom_count + count, 0)


## 蘑菇总价值（回收站结算用）
func mushroom_total_gold() -> int:
	return mushroom_count * MUSHROOM_PRICE


## 回收站出售全部蘑菇，返回 {count, gold}
func sell_mushrooms() -> Dictionary:
	var count := mushroom_count
	if count <= 0:
		return {"count": 0, "gold": 0}
	var total := count * MUSHROOM_PRICE
	mushroom_count = 0
	add_gold(total)
	return {"count": count, "gold": total}


## 受到伤害（M3-S1）；返回剩余 HP
func damage(amount: int) -> int:
	if amount <= 0:
		return hp
	hp = clampi(hp - amount, 0, MAX_HP)
	health_changed.emit(hp, MAX_HP)
	return hp


func heal(amount: int) -> void:
	if amount <= 0:
		return
	hp = clampi(hp + amount, 0, MAX_HP)
	health_changed.emit(hp, MAX_HP)


func reset_health() -> void:
	hp = MAX_HP
	health_changed.emit(hp, MAX_HP)


## M5：重开整局时重置所有单局状态（金币/库存/装备/计时/血量）
func reset_run() -> void:
	gold = 0
	core_values.clear()
	mushroom_count = 0
	seed_stock = {"bean": 0, "boss": 0}
	selected_seed_id = "bean"
	owned_tools = ["pitchfork", "watering_can"]
	current_tool_id = "pitchfork"
	fertilizer_count = 0
	run_time = 0.0
	run_active = true
	hp = MAX_HP
	health_changed.emit(hp, MAX_HP)
	seed_changed.emit()


## 回收核心价值 = 基础回收价 × (0.8 + care_score/100 × 0.7)（MVP_SPEC §6.2，M3 在掉落时计算）
static func core_value(base_price: int, care_score: int) -> int:
	var multiplier := 0.8 + clampf(float(care_score), 0.0, 100.0) / 100.0 * 0.7
	return int(round(float(base_price) * multiplier))


## 把已算好价值的核心加入背包
func add_core(value: int) -> void:
	core_values.append(maxi(value, 0))


func core_count() -> int:
	return core_values.size()


func core_total_gold() -> int:
	var total := 0
	for value in core_values:
		total += value
	return total


## 回收站交付：清空核心并按价值入账，返回结算信息
func recycle_cores() -> Dictionary:
	var count := core_values.size()
	var total := core_total_gold()
	if count <= 0:
		return {"count": 0, "gold": 0}
	core_values.clear()
	add_gold(total)
	return {"count": count, "gold": total}


## 消耗 1 个回收核心（M4 boss 养育仪式投喂 / D-015 步枪购买门槛）
func consume_core() -> bool:
	if core_values.is_empty():
		return false
	core_values.pop_back()
	return true


## 用时格式化 mm:ss（HUD / 通关结算用）
func format_run_time() -> String:
	var total := int(run_time)
	return "%02d:%02d" % [total / 60, total % 60]


## 通关评级初版（MVP_SPEC §11：S≤6:00 / A≤8:00 / B≤12:00 / C；M5 校准）
func compute_rating() -> String:
	var seconds := int(run_time)
	if seconds <= 360:
		return "S"
	if seconds <= 480:
		return "A"
	if seconds <= 720:
		return "B"
	return "C"


## 商店购买（M3 改版）：成功返回空字符串，失败返回给玩家看的原因
func buy_item(item_id: String) -> String:
	var item: Dictionary = SHOP_ITEMS.get(item_id, {})
	if item.is_empty():
		return "未知商品"
	if item_id in ["pistol", "rifle"] and owned_tools.has(item_id):
		return "已拥有%s" % str(item["name"])
	# 步枪门槛：必须持有 1 个豆怪核心（购买时消耗，D-015）
	if item_id == "rifle" and core_count() <= 0:
		return "需要 1 个豆怪核心（击败变异怪掉落）才能购买步枪"
	var price: int = int(item["price"])
	if gold < price:
		return "金币不足（需要 %d 金）" % price
	gold -= price
	match item_id:
		"boss_seed":
			seed_stock["boss"] = seed_count("boss") + 1
		"pistol":
			owned_tools.append("pistol")
			select_tool_by_id("pistol")
		"rifle":
			consume_core()
			owned_tools.append("rifle")
			select_tool_by_id("rifle")
		"fertilizer":
			fertilizer_count += 1
		"medkit":
			heal(50)
		"bean_seed":
			seed_stock["bean"] = seed_count("bean") + 1
	return ""


## Q 切换：在还有库存的种子之间循环
func cycle_seed() -> void:
	var start := SEED_ORDER.find(selected_seed_id)
	if start < 0:
		start = 0
	for offset in range(1, SEED_ORDER.size() + 1):
		var candidate: String = SEED_ORDER[(start + offset) % SEED_ORDER.size()]
		if seed_count(candidate) > 0:
			selected_seed_id = candidate
			seed_changed.emit()
			return


## HUD 底部显示文本
func get_seed_info_text() -> String:
	var crop := selected_crop()
	var tool_name := current_tool_name()
	var base := "工具：%s [1-4]   种子：%s x%d [Q]   核心 %d   蘑菇 %d   肥料 %d" % [
		tool_name,
		crop.display_name if crop != null else "无",
		seed_count(selected_seed_id),
		core_count(),
		mushroom_count,
		fertilizer_count,
	]
	return base


## 当前工具显示名
func current_tool_name() -> String:
	return str(TOOL_NAMES.get(current_tool_id, current_tool_id))


## 按 1~4 切换装备槽（未拥有的装备返回 false）
func select_tool(slot: int) -> bool:
	if slot < 1 or slot > TOOL_SLOTS.size():
		return false
	var tool_id: String = TOOL_SLOTS[slot - 1]
	if not owned_tools.has(tool_id):
		return false
	current_tool_id = tool_id
	return true


## 按 id 切换工具（调试/内部用）
func select_tool_by_id(tool_id: String) -> bool:
	if not owned_tools.has(tool_id):
		return false
	current_tool_id = tool_id
	return true


## 直接选中某种种子（调试/内部用；需有库存）
func select_seed(seed_id: String) -> bool:
	if seed_count(seed_id) <= 0:
		return false
	selected_seed_id = seed_id
	seed_changed.emit()
	return true


func consume_fertilizer() -> bool:
	if fertilizer_count <= 0:
		return false
	fertilizer_count -= 1
	return true
