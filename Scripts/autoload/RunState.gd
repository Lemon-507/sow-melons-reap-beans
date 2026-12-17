extends Node
## 单局运行状态（Autoload）：金币、生命、5 格物品栏、教学标记与商店规则。

signal inventory_changed
signal mushroom_delivered
signal health_changed(current: int, max_hp: int)

const INVENTORY_SIZE := 5
const MAX_HP := 100

const ITEM_NAMES := {
	"pitchfork": "草叉",
	"watering_can": "喷壶",
	"pistol": "手枪",
	"rifle": "步枪",
	"carrot_seed": "胡萝卜种子",
	"pumpkin_seed": "南瓜种子",
	"boss_seed": "霸主种子",
	"carrot": "胡萝卜",
	"pumpkin": "南瓜",
	"mushroom": "蘑菇",
	"base_core": "基础核心",
	"elite_core": "强化核心",
	"fertilizer": "肥料",
	"medkit": "医疗包",
	"boss_core": "霸主核心",
}

const TOOL_ITEM_IDS := ["pitchfork", "watering_can", "pistol", "rifle"]
const SEED_ITEM_IDS := ["carrot_seed", "pumpkin_seed", "boss_seed"]
const VALUE_ITEM_DEFAULTS := {
	"mushroom": 20,
	"carrot": 45,
	"pumpkin": 82,
	"base_core": 150,
	"elite_core": 450,
}
const WEAPON_MAX_AMMO := {"pistol": 6, "rifle": 30}

const ITEM_USE_HINTS := {
	"pitchfork": "左键：近战攻击",
	"watering_can": "左键：给作物浇水",
	"pistol": "左键：射击（15 伤害 / 6 发）",
	"rifle": "左键：射击（15 伤害 / 30 发）",
	"carrot_seed": "左键：种植 / 套种胡萝卜",
	"pumpkin_seed": "左键：种植南瓜",
	"boss_seed": "左键：在霸主南瓜地种下",
	"fertilizer": "左键：对作物施肥（每株最多 1 次，收获售价 +30）",
	"medkit": "左键：回复 50 HP",
	"boss_core": "带回阿豆（F）结算",
}

const SHOP_ORDER := [
	"pitchfork", "watering_can", "carrot_seed", "pumpkin_seed", "boss_seed",
	"pistol", "rifle", "fertilizer", "medkit",
]
const SHOP_PRICES := {
	"pitchfork": 20,
	"watering_can": 20,
	"carrot_seed": 20,
	"pumpkin_seed": 30,
	"boss_seed": 250,
	"pistol": 150,
	"rifle": 300,
	"fertilizer": 10,
	"medkit": 30,
}
const SHOP_DESCRIPTIONS := {
	"pitchfork": "可以用来对付害虫，也可以用来对付作物",
	"watering_can": "给作物浇水，快快长高",
	"carrot_seed": "在这个星球上，胡萝卜似乎产生了意想不到的变化……",
	"pumpkin_seed": "南瓜一般不会变异，但万一跟胡萝卜种在一起……？",
	"boss_seed": "好吧，这是不一般的南瓜",
	"pistol": "七步之内，枪又准又快",
	"rifle": "我建议最终boss前带上这个",
	"fertilizer": "作物施点肥能卖更贵一些",
	"medkit": "紧急状态下使用",
}
const LOCK_HINTS := {
	"pumpkin_seed": "未解锁：获得基础核心后解锁",
	"boss_seed": "未解锁：获得强化核心后解锁",
}
const DELIVERABLE_ITEM_IDS := ["base_core", "elite_core", "mushroom", "carrot", "pumpkin"]

const GUIDE_GROUP_NAMES := [
	"阶段 1「落地」· 初见",
	"阶段 1「落地」· 交付蘑菇后",
	"阶段 2「变异与套种」",
	"阶段 3「霸主计划」",
	"阶段 4「通关后」",
]

var gold: int = 0
var hp: int = MAX_HP
var inventory: Array = [{}, {}, {}, {}, {}]
var selected_slot: int = 0
var run_time: float = 0.0
var run_active: bool = true

var guide_met: bool = false
var guide_auto_shown: bool = false
var guide_group_seen: int = 0
var guide_mushroom_delivered: bool = false
var guide_base_core_obtained: bool = false
var guide_elite_core_obtained: bool = false
var boss_defeated: bool = false
var boss_result_shown: bool = false


func reset_run() -> void:
	gold = 0
	hp = MAX_HP
	inventory = [{}, {}, {}, {}, {}]
	selected_slot = 0
	run_time = 0.0
	run_active = true
	guide_group_seen = 0
	guide_mushroom_delivered = false
	guide_base_core_obtained = false
	guide_elite_core_obtained = false
	boss_defeated = false
	boss_result_shown = false
	# guide_met / guide_auto_shown 在同一进程内保留。
	health_changed.emit(hp, MAX_HP)
	inventory_changed.emit()


func add_gold(amount: int) -> void:
	gold = maxi(0, gold + amount)


func damage(amount: int) -> int:
	if amount <= 0:
		return hp
	hp = clampi(hp - amount, 0, MAX_HP)
	health_changed.emit(hp, MAX_HP)
	return hp


func heal(amount: int) -> int:
	if amount <= 0:
		return hp
	hp = clampi(hp + amount, 0, MAX_HP)
	health_changed.emit(hp, MAX_HP)
	return hp


func add_item(item_id: String, value: int = -1, ammo: int = -1) -> int:
	if not ITEM_NAMES.has(item_id):
		return -1
	var slot := _first_empty_slot()
	if slot < 0:
		return -1
	var final_value := -1
	var final_ammo := -1
	if WEAPON_MAX_AMMO.has(item_id):
		var max_ammo: int = int(WEAPON_MAX_AMMO[item_id])
		final_ammo = max_ammo if ammo < 0 else clampi(ammo, 0, max_ammo)
	elif item_id == "boss_core":
		final_value = -1
		final_ammo = -1
	elif VALUE_ITEM_DEFAULTS.has(item_id):
		final_value = int(VALUE_ITEM_DEFAULTS[item_id]) if value < 0 else value
	inventory[slot] = {
		"item_id": item_id,
		"name": str(ITEM_NAMES[item_id]),
		"value": final_value,
		"ammo": final_ammo,
	}
	if item_id == "base_core":
		guide_base_core_obtained = true
	elif item_id == "elite_core":
		guide_elite_core_obtained = true
	inventory_changed.emit()
	return slot


func remove_item_at(index: int) -> bool:
	if index < 0 or index >= INVENTORY_SIZE or _is_empty_slot(index):
		return false
	inventory[index] = {}
	if index == selected_slot:
		for step in range(1, INVENTORY_SIZE):
			var candidate := (index + step) % INVENTORY_SIZE
			if not _is_empty_slot(candidate):
				selected_slot = candidate
				break
	inventory_changed.emit()
	return true


func select_slot(index: int) -> bool:
	if index < 0 or index >= INVENTORY_SIZE:
		return false
	if index == selected_slot:
		return true
	selected_slot = index
	inventory_changed.emit()
	return true


func find_item_slot(item_id: String) -> int:
	for index in range(INVENTORY_SIZE):
		if not _is_empty_slot(index) and str(inventory[index].get("item_id", "")) == item_id:
			return index
	return -1


func get_selected_item() -> Dictionary:
	if selected_slot < 0 or selected_slot >= INVENTORY_SIZE:
		return {}
	return inventory[selected_slot]


func get_selected_item_id() -> String:
	var slot := get_selected_item()
	if slot.is_empty():
		return ""
	return str(slot.get("item_id", ""))


func _first_empty_slot() -> int:
	for index in range(INVENTORY_SIZE):
		if _is_empty_slot(index):
			return index
	return -1


func _is_empty_slot(index: int) -> bool:
	if index < 0 or index >= inventory.size():
		return true
	var slot: Variant = inventory[index]
	return not (slot is Dictionary) or (slot as Dictionary).is_empty()


func has_empty_slot() -> bool:
	return _first_empty_slot() >= 0


func get_item_name(item_id: String) -> String:
	return str(ITEM_NAMES.get(item_id, item_id))


func get_item_use_line(item_id: String, value: int = -1) -> String:
	match item_id:
		"carrot", "pumpkin", "mushroom":
			var v := value
			if v < 0:
				v = int(VALUE_ITEM_DEFAULTS.get(item_id, 0))
			return "价值 %d 金 · 交给阿豆（F）" % v
		"base_core":
			var bv := value if value >= 0 else int(VALUE_ITEM_DEFAULTS["base_core"])
			return "价值 %d 金 · 可买步枪 / 交给阿豆（F）" % bv
		"elite_core":
			var ev := value if value >= 0 else int(VALUE_ITEM_DEFAULTS["elite_core"])
			return "价值 %d 金 · 可喂霸主南瓜 / 交给阿豆（F）" % ev
	return str(ITEM_USE_HINTS.get(item_id, ""))


func get_slot_info_text() -> String:
	if _is_empty_slot(selected_slot):
		return "当前物品：空"
	var slot: Dictionary = inventory[selected_slot]
	var item_id := str(slot.get("item_id", ""))
	var value := int(slot.get("value", -1))
	return "当前物品：%s\n%s" % [get_item_name(item_id), get_item_use_line(item_id, value)]


# ---------------------------------------------------------------- 教学进度

func get_guide_group() -> int:
	if boss_defeated:
		return 4
	if guide_elite_core_obtained:
		return 3
	if guide_base_core_obtained:
		return 2
	if guide_mushroom_delivered:
		return 1
	return 0


func is_item_locked(item_id: String) -> bool:
	match item_id:
		"pumpkin_seed":
			return not guide_base_core_obtained
		"boss_seed":
			return not guide_elite_core_obtained
	return false


func get_shop_lock_hint(item_id: String) -> String:
	return str(LOCK_HINTS.get(item_id, ""))


func get_shop_price_text(item_id: String) -> String:
	if item_id == "rifle":
		return "300金且物品栏内至少有一个基础核心"
	return "%d 金" % int(SHOP_PRICES.get(item_id, 0))


func get_shop_button_text(item_id: String) -> String:
	var text := "%s    %s    —  %s" % [
		get_item_name(item_id),
		get_shop_price_text(item_id),
		str(SHOP_DESCRIPTIONS.get(item_id, "")),
	]
	if is_item_locked(item_id):
		text += "    · " + get_shop_lock_hint(item_id)
	return text


func buy_item(item_id: String) -> String:
	if not SHOP_PRICES.has(item_id):
		return "未知商品"
	if is_item_locked(item_id):
		return get_shop_lock_hint(item_id)
	var cost := int(SHOP_PRICES[item_id])
	var core_slot := -1
	if item_id == "rifle":
		core_slot = _find_cheapest_base_core_slot()
		if core_slot < 0:
			return "需要 1 个基础核心（放在物品栏内）才能购买步枪"
	if gold < cost:
		return "金币不足（需要 %d 金）" % cost
	if item_id != "rifle" and _first_empty_slot() < 0:
		return "物品栏已满（5/5），无法购买（先丢弃或交付一件物品）"
	gold -= cost
	if item_id == "rifle":
		remove_item_at(core_slot)
	var new_slot := add_item(item_id)
	if new_slot < 0:
		return "物品栏已满（5/5），无法购买（先丢弃或交付一件物品）"
	select_slot(new_slot)
	return ""


func _find_cheapest_base_core_slot() -> int:
	var best_slot := -1
	var best_value := 0
	for index in range(INVENTORY_SIZE):
		if _is_empty_slot(index):
			continue
		var slot: Dictionary = inventory[index]
		if str(slot.get("item_id", "")) != "base_core":
			continue
		var value := int(slot.get("value", value_default("base_core")))
		if best_slot < 0 or value < best_value:
			best_slot = index
			best_value = value
	return best_slot


func value_default(item_id: String) -> int:
	return int(VALUE_ITEM_DEFAULTS.get(item_id, 0))


# ---------------------------------------------------------------- 计时与评级

func format_run_time() -> String:
	return format_time_seconds(int(run_time))


func format_time_seconds(total_seconds: int) -> String:
	var seconds := maxi(total_seconds, 0)
	return "%02d:%02d" % [seconds / 60, seconds % 60]


func compute_rating() -> String:
	var seconds := int(run_time)
	if seconds <= 360:
		return "S"
	if seconds <= 480:
		return "A"
	if seconds <= 720:
		return "B"
	return "C"


# ---------------------------------------------------------------- 快照

func serialize_state() -> Dictionary:
	var inv: Array = []
	for index in range(INVENTORY_SIZE):
		inv.append((inventory[index] as Dictionary).duplicate(true) if not _is_empty_slot(index) else {})
	return {
		"gold": gold,
		"hp": hp,
		"inventory": inv,
		"selected_slot": selected_slot,
		"run_time": run_time,
		"run_active": run_active,
		"guide_group_seen": guide_group_seen,
		"guide_met": guide_met,
		"guide_auto_shown": guide_auto_shown,
		"guide_mushroom_delivered": guide_mushroom_delivered,
		"guide_base_core_obtained": guide_base_core_obtained,
		"guide_elite_core_obtained": guide_elite_core_obtained,
		"boss_defeated": boss_defeated,
		"boss_result_shown": boss_result_shown,
	}


func restore_state(data: Dictionary) -> void:
	gold = maxi(0, int(data.get("gold", 0)))
	hp = clampi(int(data.get("hp", MAX_HP)), 0, MAX_HP)
	var inv: Array = [{}, {}, {}, {}, {}]
	var raw_inv: Variant = data.get("inventory", [])
	if raw_inv is Array:
		for index in range(mini((raw_inv as Array).size(), INVENTORY_SIZE)):
			inv[index] = _sanitize_slot((raw_inv as Array)[index])
	inventory = inv
	selected_slot = clampi(int(data.get("selected_slot", 0)), 0, INVENTORY_SIZE - 1)
	run_time = maxf(0.0, float(data.get("run_time", 0.0)))
	run_active = bool(data.get("run_active", true))
	guide_group_seen = clampi(int(data.get("guide_group_seen", 0)), 0, 4)
	guide_met = bool(data.get("guide_met", false))
	guide_auto_shown = bool(data.get("guide_auto_shown", false))
	guide_mushroom_delivered = bool(data.get("guide_mushroom_delivered", false))
	guide_base_core_obtained = bool(data.get("guide_base_core_obtained", false))
	guide_elite_core_obtained = bool(data.get("guide_elite_core_obtained", false))
	boss_defeated = bool(data.get("boss_defeated", false))
	boss_result_shown = bool(data.get("boss_result_shown", false))
	health_changed.emit(hp, MAX_HP)
	inventory_changed.emit()


func _sanitize_slot(raw: Variant) -> Dictionary:
	if not (raw is Dictionary):
		return {}
	var slot: Dictionary = raw
	var item_id := str(slot.get("item_id", ""))
	if not ITEM_NAMES.has(item_id):
		return {}
	var value := int(slot.get("value", -1))
	var ammo := int(slot.get("ammo", -1))
	if WEAPON_MAX_AMMO.has(item_id):
		value = -1
		ammo = clampi(ammo, 0, int(WEAPON_MAX_AMMO[item_id]))
	elif item_id == "boss_core":
		value = -1
		ammo = -1
	elif not VALUE_ITEM_DEFAULTS.has(item_id):
		value = -1
		ammo = -1
	return {
		"item_id": item_id,
		"name": str(ITEM_NAMES[item_id]),
		"value": value,
		"ammo": ammo,
	}
