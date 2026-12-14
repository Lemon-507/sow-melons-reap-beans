extends Node
## 单局状态（D-015 改版 + D-019 南瓜/套种改版）
##
## 设计变更 D-015（用户授权）：删除霰弹枪与肉瓜；武器链 = 草叉 → 手枪 → 步枪；
## 初始 0 金、草叉+喷壶；地上随机刷新小蘑菇，采集后交给阿豆每朵卖 20 金（D-021；旧回收站已移除）；
## 手枪 150 金商店购买；步枪 300 金且必须持有 1 个普通核心（购买时消耗）。
## 设计变更 D-019（用户拍板）：新增南瓜作物与「南瓜+胡萝卜」套种 → 强化萝卜怪 → 强化核心；
## 胡萝卜 10s 成熟、南瓜 15s 成熟；肥料 10 金 / +15 品质；强化核心用于霸主南瓜破土仪式投喂；
## 普通核心 / 强化核心库存分开；步枪门槛仍只认普通核心。
## D-021：回收站由 NPC「阿豆」接管（E 对话 / F 交付）；结算 API（recycle_cores / recycle_elite_cores /
## sell_mushrooms / deliver_cores_and_mushrooms）保留。
## D-022（修改 D-021 的“F 一键交付”）：新增 item 物品栏与选择性交付 deliver_selected；
## F 改为打开 InventoryPanel 交付模式；普通/强化核心逐条勾选、蘑菇整组；门槛消耗改为移除价值最低的核心；
## 旧结算 API 保留（deliver_cores_and_mushrooms 委托新逻辑），不影响其它入口。
## 金币与库存都是运行时状态，不做存档（MVP_SPEC §1 明确无存档）。

signal seed_changed()
signal health_changed(current: int, max_hp: int)

## 作物数据（D-019：胡萝卜 + 南瓜）
const CROPS := {
	"carrot": preload("res://Resources/Crops/carrot.tres"),
	"pumpkin": preload("res://Resources/Crops/pumpkin.tres"),
}
## Q 键循环顺序（boss 种子不参与 Q 循环，在霸主南瓜地直接种植）
const SEED_ORDER: Array[String] = ["carrot", "pumpkin"]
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
## 背包中的普通核心价值列表（每个核心在掉落时按品质算好金币；用于步枪门槛 / 交给阿豆换钱）
var core_values: Array[int] = []
## 背包中的强化核心价值列表（D-019：套种混种体掉落；用于霸主南瓜仪式投喂 / 交给阿豆换钱）
var elite_core_values: Array[int] = []
## 背包中的蘑菇数量（M3 改版：地上刷新，D-021 起交给阿豆每朵 20 金）
var mushroom_count: int = 0
## 种子库存（M3 起全部从商店购买；初始无种子；仅胡萝卜 / 南瓜 / 霸主种子）
var seed_stock: Dictionary = {"carrot": 0, "pumpkin": 0, "boss": 0}
var selected_seed_id: String = "carrot"
## 初始装备（D-015：草叉 + 喷壶；手枪需购买）
var owned_tools: Array[String] = ["pitchfork", "watering_can"]
var current_tool_id: String = "pitchfork"
var fertilizer_count: int = 0
## D-021：是否已见过 NPC 阿豆（自动开场对话/头顶「!」用）。**reset_run() 不重置**，
## 保证死亡/通关按 R 重开后不再自动弹开场；只有全新启动进程才为 false。
var guide_met: bool = false
## 医疗包回复量（D-019 商店描述与 D-021 教程动态引用）
const MEDKIT_HEAL := 50

## 商店商品（D-019：描述必须与真实数值一致）
const SHOP_ITEMS := {
	"carrot_seed": {"name": "胡萝卜种子", "price": 20, "desc": "胡萝卜 ×1；10 秒成熟，5 秒窗口内可早收 45 金，否则变异"},
	"pumpkin_seed": {"name": "南瓜种子", "price": 30, "desc": "南瓜 ×1；永不异变，成熟按品质收获 60 金起；未成熟时可套种胡萝卜"},
	"boss_seed": {"name": "霸主种子", "price": 250, "desc": "在霸主南瓜地举行破土仪式（仪式还需 1 个强化核心）"},
	"pistol": {"name": "手枪", "price": 150, "desc": "15 伤害 / 6 发 / 只能点按 / 换弹 1.2s"},
	"rifle": {"name": "步枪", "price": 300, "desc": "15 伤害 / 30 发 / 可长按连发 / 换弹 1.6s；需 1 个普通核心（购买消耗）"},
	"fertilizer": {"name": "肥料", "price": 10, "desc": "施肥 +15 品质（每株最多 2 次）"},
	"medkit": {"name": "医疗包", "price": 30, "desc": "立即回 50 HP"},
}

## 蘑菇单价（交给阿豆出售）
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


## 采集蘑菇（D-015）：进背包，D-021 起交给阿豆出售
func add_mushroom(count: int = 1) -> void:
	mushroom_count = maxi(mushroom_count + count, 0)


## 蘑菇总价值（交给阿豆结算用）
func mushroom_total_gold() -> int:
	return mushroom_count * MUSHROOM_PRICE


## 交给阿豆：出售全部蘑菇，返回 {count, gold}（沿用旧回收站 API 名）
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
	elite_core_values.clear()
	# 注意：guide_met（D-021）刻意不重置（重开后不再自动弹开场对话）
	mushroom_count = 0
	seed_stock = {"carrot": 0, "pumpkin": 0, "boss": 0}
	selected_seed_id = "carrot"
	owned_tools = ["pitchfork", "watering_can"]
	current_tool_id = "pitchfork"
	fertilizer_count = 0
	run_time = 0.0
	run_active = true
	hp = MAX_HP
	health_changed.emit(hp, MAX_HP)
	seed_changed.emit()


## 品质倍率统一实现（D-019）：0.8 + clamp(care, 0, 100)/100 × 0.7
static func quality_multiplier(care_score: int) -> float:
	return CropGrowth.quality_multiplier(care_score)


## 核心价值 = 基础回收价 × 品质倍率（MVP_SPEC §6.2；M3 在掉落时计算）
## 普通核心基础 100（实得 108–150）；强化核心基础 300（实得 324–450）
static func core_value(base_price: int, care_score: int) -> int:
	return int(round(float(base_price) * quality_multiplier(care_score)))


## 把已算好价值的普通核心加入背包
func add_core(value: int) -> void:
	core_values.append(maxi(value, 0))


func core_count() -> int:
	return core_values.size()


func core_total_gold() -> int:
	var total := 0
	for value in core_values:
		total += value
	return total


## 交给阿豆：清空普通核心并按价值入账，返回结算信息（D-021 起阿豆代收；旧回收站 API 名保留）
func recycle_cores() -> Dictionary:
	var count := core_values.size()
	var total := core_total_gold()
	if count <= 0:
		return {"count": 0, "gold": 0}
	core_values.clear()
	add_gold(total)
	return {"count": count, "gold": total}


## 消耗 1 个普通核心（D-015 步枪购买门槛；D-022 起移除价值最低的那个，同值任取）
func consume_core() -> bool:
	if core_values.is_empty():
		return false
	var lowest_index := 0
	for index in range(1, core_values.size()):
		if core_values[index] < core_values[lowest_index]:
			lowest_index = index
	core_values.remove_at(lowest_index)
	return true


## 把已算好价值的强化核心加入背包（D-019）
func add_elite_core(value: int) -> void:
	elite_core_values.append(maxi(value, 0))


func elite_core_count() -> int:
	return elite_core_values.size()


func elite_core_total_gold() -> int:
	var total := 0
	for value in elite_core_values:
		total += value
	return total


## 交给阿豆：清空强化核心并按价值入账，返回结算信息（D-019；D-021 起阿豆代收）
func recycle_elite_cores() -> Dictionary:
	var count := elite_core_values.size()
	var total := elite_core_total_gold()
	if count <= 0:
		return {"count": 0, "gold": 0}
	elite_core_values.clear()
	add_gold(total)
	return {"count": count, "gold": total}


## 消耗 1 个强化核心（D-019 霸主南瓜破土仪式第 3 步投喂；D-022 起移除价值最低的那个，同值任取）
func consume_elite_core() -> bool:
	if elite_core_values.is_empty():
		return false
	var lowest_index := 0
	for index in range(1, elite_core_values.size()):
		if elite_core_values[index] < elite_core_values[lowest_index]:
			lowest_index = index
	elite_core_values.remove_at(lowest_index)
	return true


## D-022：选择性交付——只出售指定索引的普通/强化核心 +（sell_mushrooms=true 时）全部蘑菇。
## 索引越界/重复安全忽略（非数字元素也忽略）；只删除选中项；一次结算入账。
## 返回 { normal_count, normal_gold, elite_count, elite_gold, mushroom_count, mushroom_gold, gold, gold_after }；
## 空选择返回全 0、不改数据、不报错。（由 InventoryPanel 确认交付时调用；F 不再直接卖光。）
func deliver_selected(normal_indices: Array, elite_indices: Array, sell_mushrooms: bool) -> Dictionary:
	var picked_normal := _unique_valid_indices(normal_indices, core_values.size())
	var normal_gold := 0
	var normal_count := 0
	var kept_normal: Array[int] = []
	for index in range(core_values.size()):
		if picked_normal.has(index):
			normal_gold += core_values[index]
			normal_count += 1
		else:
			kept_normal.append(core_values[index])
	core_values = kept_normal

	var picked_elite := _unique_valid_indices(elite_indices, elite_core_values.size())
	var elite_gold := 0
	var elite_count := 0
	var kept_elite: Array[int] = []
	for index in range(elite_core_values.size()):
		if picked_elite.has(index):
			elite_gold += elite_core_values[index]
			elite_count += 1
		else:
			kept_elite.append(elite_core_values[index])
	elite_core_values = kept_elite

	var sold_mushrooms := 0
	var mushroom_gold := 0
	if sell_mushrooms and mushroom_count > 0:
		sold_mushrooms = mushroom_count
		mushroom_gold = mushroom_count * MUSHROOM_PRICE
		mushroom_count = 0

	var total := normal_gold + elite_gold + mushroom_gold
	if total > 0:
		add_gold(total)
	return {
		"normal_count": normal_count,
		"normal_gold": normal_gold,
		"elite_count": elite_count,
		"elite_gold": elite_gold,
		"mushroom_count": sold_mushrooms,
		"mushroom_gold": mushroom_gold,
		"gold": total,
		"gold_after": gold,
	}


## 去重 + 过滤越界/非数字索引（D-022 内部用）
func _unique_valid_indices(indices: Array, size: int) -> Array[int]:
	var picked: Array[int] = []
	for raw in indices:
		if not (raw is int or raw is float):
			continue
		var index := int(raw)
		if index < 0 or index >= size:
			continue
		if not picked.has(index):
			picked.append(index)
	return picked


## D-021：交给阿豆（NPC 接管回收站）——一次结算普通核心 + 强化核心 + 蘑菇。
## D-022：委托 deliver_selected（全选 + 卖全部蘑菇）；不再由 GuideNPC 的 F 直接调用，
## 但保留给旧测试/其它入口（兼容）。返回键与 deliver_selected 相同（含 normal_count / elite_count /
## mushroom_count / gold / gold_after）。
func deliver_cores_and_mushrooms() -> Dictionary:
	var normal_indices: Array = []
	for index in range(core_values.size()):
		normal_indices.append(index)
	var elite_indices: Array = []
	for index in range(elite_core_values.size()):
		elite_indices.append(index)
	return deliver_selected(normal_indices, elite_indices, true)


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


## 商店购买（D-019）：成功返回空字符串，失败返回给玩家看的原因
func buy_item(item_id: String) -> String:
	var item: Dictionary = SHOP_ITEMS.get(item_id, {})
	if item.is_empty():
		return "未知商品"
	if item_id in ["pistol", "rifle"] and owned_tools.has(item_id):
		return "已拥有%s" % str(item["name"])
	# 步枪门槛：必须持有 1 个普通核心（购买时消耗；强化核心不能用于买步枪，D-019）
	if item_id == "rifle" and core_count() <= 0:
		return "需要 1 个普通核心（击败萝卜怪掉落）才能购买步枪"
	var price: int = int(item["price"])
	if gold < price:
		return "金币不足（需要 %d 金）" % price
	gold -= price
	match item_id:
		"carrot_seed":
			seed_stock["carrot"] = seed_count("carrot") + 1
		"pumpkin_seed":
			seed_stock["pumpkin"] = seed_count("pumpkin") + 1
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
			heal(MEDKIT_HEAL)
	return ""


## Q 切换：在还有库存的种子之间循环（胡萝卜 ↔ 南瓜；boss 种子不参与）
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


## HUD 底部显示文本（D-019：同时显示普通核心 / 强化核心数量）
func get_seed_info_text() -> String:
	var crop := selected_crop()
	var tool_name := current_tool_name()
	var base := "工具：%s [1-4]   种子：%s x%d [Q]   普通核心 %d   强化核心 %d   蘑菇 %d   肥料 %d" % [
		tool_name,
		crop.display_name if crop != null else "无",
		seed_count(selected_seed_id),
		core_count(),
		elite_core_count(),
		mushroom_count,
		fertilizer_count,
	]
	return base + "   [Tab] 物品栏"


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
