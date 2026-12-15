extends Node
## 单局状态（D-025 实体物品栏重构）
##
## D-025（用户拍板）：没有背包，5 格物品栏就是玩家身上的全部东西；
## 所有东西都是实体物品，每格 1 件、不堆叠；初始 0 金、5 格全空、没有草叉/喷壶；
## 自动售货机新增草叉/喷壶各 20 金。操作：1-5 选格、E 拾取/交互、Q 丢弃、
## 左键使用当前选中物品、F 在阿豆旁直接交付当前选中物；无背包、无面板。
##
## - 物品统一 item_id（15 种，D-026 新增通关任务物品 boss_core 霸主核心）；槽位字典 {item_id, name, value, ammo}：
##   value 只对可价值物品（蘑菇/胡萝卜/南瓜/基础核心/强化核心）有意义；
##   ammo 只对手枪/步枪有意义（新实例满弹，丢弃/拾取保留当前弹药）。
## - 可交付（F）：base_core / elite_core / mushroom / carrot / pumpkin。
##   boss_core 是通关任务物品：F 交付（GuideNPC.secondary_interact 专用分支）直接打开结算，
##   不折金币、不进商店、不在 VALUED_ITEM_DEFAULTS/DELIVERABLE_ITEM_IDS 内。
## - 交付蘑菇才置 guide_mushroom_delivered 并 emit mushroom_delivered()；
##   获得基础/强化核心（成功入栏）置 guide_*_obtained；卖核心/作物不清解锁/阶段。
## - 初始/重置：gold=0、hp=100、5 格空、selected_slot=0；guide_met / guide_auto_shown 不重置（D-023）。
## - 不存档；金币/生命/物品栏/阶段都是运行时状态。
##
## 旧 D-015~D-024 的种子库存、核心数组、蘑菇/肥料计数、工具栏/种子栏/交付面板 API 已全部删除，
## 不做兼容层（D-025 破坏性重构）。

## 物品栏/选中变化：购买、拾取、收获、使用消耗、丢弃、交付、reset 后 emit
signal inventory_changed()
## 成功交付蘑菇后 emit（替代 D-023 的“交付面板关闭”触发组 0→1 自动显示）
signal mushroom_delivered()
signal health_changed(current: int, max_hp: int)

## 作物数据（D-019：胡萝卜 + 南瓜）
const CROPS := {
	"carrot": preload("res://Resources/Crops/carrot.tres"),
	"pumpkin": preload("res://Resources/Crops/pumpkin.tres"),
}

## D-025：物品栏容量（5 格，每格 1 件，不堆叠）
const INVENTORY_SIZE := 5

## 15 个物品的统一显示名（D-026 新增 boss_core 霸主核心）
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

## 工具/武器物品（DevTools --grant-tools / ViewModel 用）
const TOOL_ITEM_IDS: Array[String] = ["pitchfork", "watering_can", "pistol", "rifle"]
## 种子物品
const SEED_ITEM_IDS: Array[String] = ["carrot_seed", "pumpkin_seed", "boss_seed"]
## F 金币可交付物品（D-026：boss_core 不在此集合；它的交付走 GuideNPC 专用结算分支）
const DELIVERABLE_ITEM_IDS: Array[String] = ["base_core", "elite_core", "mushroom", "carrot", "pumpkin"]
## 带价值物品的调试/测试默认值（游戏内路径必须传真实价值）
const VALUED_ITEM_DEFAULTS := {
	"mushroom": 20,
	"carrot": 45,
	"pumpkin": 82,
	"base_core": 150,
	"elite_core": 450,
}
## 武器新实例的满弹弹匣（与 PlayerTool.WEAPONS[*].magazine 保持一致）
const WEAPON_MAGAZINES := {"pistol": 6, "rifle": 30}

## 改版后初始金币 0：靠采集蘑菇卖钱/交付作物启动
var gold: int = 0
## 玩家生命（MVP_SPEC §7.2）
const MAX_HP := 100
var hp: int = MAX_HP
## 本局已用时间（HUD 计时；打开面板暂停时 HUD 不 process，所以暂停不计时）
var run_time: float = 0.0
var run_active: bool = true
## D-021/D-023：是否已与 NPC 阿豆聊过 —— 玩家第一次在阿豆旁按 E 时置 true；
## 首次自动显示气泡不算聊过；reset_run() 不重置（R 后不自动冒泡、初始「!」不再亮）。
var guide_met: bool = false
## D-023：首次自动显示是否已经发生；reset_run() 不重置；新启动进程才为 false。
var guide_auto_shown: bool = false
## D-023：已显示过的最高组（0..4）；显示任一句时更新为 max；reset_run() 归 0。
var guide_group_seen: int = 0
## D-023/D-025：阶段/解锁标记。长期保持（卖核心不清），reset_run() 全部重置。
## 交付蘑菇才置 guide_mushroom_delivered（只卖核心/作物不触发）。
var guide_mushroom_delivered: bool = false
var guide_base_core_obtained: bool = false
var guide_elite_core_obtained: bool = false
## D-023：通关流程标记；reset_run() 全部重置。
var boss_defeated: bool = false
var boss_result_shown: bool = false
## 医疗包回复量
const MEDKIT_HEAL := 50
## 蘑菇单价（交给阿豆）
const MUSHROOM_PRICE := 20

## 自动售货机 9 项商品（顺序固定；D-025：新增草叉/喷壶各 20 金，均始终可买）
const SHOP_ITEMS := {
	"pitchfork": {"name": "草叉", "price": 20, "desc": "近战 10 伤害 / 2.2m / 0.6s；选中后按左键使用"},
	"watering_can": {"name": "喷壶", "price": 20, "desc": "给 2m 内作物浇水；选中后按左键使用"},
	"carrot_seed": {"name": "胡萝卜种子", "price": 20, "desc": "胡萝卜 ×1；10 秒成熟，5 秒窗口内可早收 45 金，否则变异；选中后按左键种植"},
	"pumpkin_seed": {"name": "南瓜种子", "price": 30, "desc": "南瓜 ×1；永不异变，成熟按品质收获 60 金起；未成熟时可套种胡萝卜；选中后按左键种植", "lock_hint": "未解锁：获得基础核心后解锁"},
	"boss_seed": {"name": "霸主种子", "price": 250, "desc": "在霸主南瓜地举行破土仪式（仪式还需 1 个强化核心）；选中后按左键种下", "lock_hint": "未解锁：获得强化核心后解锁"},
	"pistol": {"name": "手枪", "price": 150, "desc": "15 伤害 / 6 发 / 只能点按 / 换弹 1.2s；选中后按左键使用"},
	"rifle": {"name": "步枪", "price": 300, "desc": "15 伤害 / 30 发 / 可长按连发 / 换弹 1.6s；需 1 个基础核心（物品栏内，购买消耗）"},
	"fertilizer": {"name": "肥料", "price": 10, "desc": "选中后按左键对作物施肥：+15 品质（每株最多 2 次）"},
	"medkit": {"name": "医疗包", "price": 30, "desc": "选中后按左键使用：回复 50 HP"},
}

## 5 格物品栏（空槽 = {}）；第 i 格 = 第 i+1 件（1-5 键）
var _slots: Array[Dictionary] = [{}, {}, {}, {}, {}]
## 当前选中槽（0..4；空槽也可选中；初始第 1 格）
var _selected_slot: int = 0


# ================================================================ 物品栏（D-025）

## 当前选中的槽位索引（0..4）
func get_selected_slot() -> int:
	return _selected_slot


## 选择槽位（0..4，空槽也可选）；合法返回 true；变化时 emit inventory_changed()
func select_slot(index: int) -> bool:
	if index < 0 or index >= INVENTORY_SIZE:
		return false
	if index != _selected_slot:
		_selected_slot = index
		inventory_changed.emit()
	return true


## 读取槽位物品（副本）；越界/空槽返回 {}
func get_slot(index: int) -> Dictionary:
	if index < 0 or index >= INVENTORY_SIZE:
		return {}
	var slot: Dictionary = _slots[index]
	if slot.is_empty():
		return {}
	return slot.duplicate(true)


## 当前选中槽物品（副本）；空槽返回 {}
func get_selected_item() -> Dictionary:
	return get_slot(_selected_slot)


## 当前选中槽 item_id；空槽返回 ""
func get_selected_item_id() -> String:
	var slot: Dictionary = _slots[_selected_slot]
	if slot.is_empty():
		return ""
	return str(slot.get("item_id", ""))


## 物品栏中某 item_id 的件数（不堆叠，每格 1 件）
func get_item_count(item_id: String) -> int:
	var count := 0
	for slot in _slots:
		if not slot.is_empty() and str(slot.get("item_id", "")) == item_id:
			count += 1
	return count


## 第一个包含 item_id 的槽位（0..4）；没有返回 -1（DevTools/内部用）
func find_item_slot(item_id: String) -> int:
	for index in range(INVENTORY_SIZE):
		if not _slots[index].is_empty() and str(_slots[index].get("item_id", "")) == item_id:
			return index
	return -1


func has_free_slot() -> bool:
	return _first_free_slot() >= 0


## 加入一件物品：放第一个空槽，返回槽位；满/未知返回 -1。
## 不自动选中；成功 emit inventory_changed()；成功加入基础/强化核心时置对应 guide 标记。
## value < 0 时，可价值物品使用调试默认值；武器 ammo < 0 时满弹。
func add_item(item_id: String, value: int = -1, ammo: int = -1) -> int:
	if not ITEM_NAMES.has(item_id):
		return -1
	var slot_index := _add_item_internal(item_id, value, ammo)
	if slot_index < 0:
		return -1
	if item_id == "base_core":
		guide_base_core_obtained = true
	elif item_id == "elite_core":
		guide_elite_core_obtained = true
	inventory_changed.emit()
	return slot_index


## 移除指定槽位并返回物品副本；移除的是当前选中槽时自动选右侧循环最近非空槽（全空停留原槽）；
## 无效/空槽返回 {} 且不 emit；成功 emit inventory_changed()。
func remove_item_at(index: int) -> Dictionary:
	var removed := _take_item_at(index)
	if removed.is_empty():
		return {}
	inventory_changed.emit()
	return removed


## 直接交付当前选中槽（F 入口经阿豆调用；不检查阿豆距离）：仅可交付物品；
## 成功按 value 加金、移除选中物并自动选槽；蘑菇额外置 guide_mushroom_delivered 并 emit mushroom_delivered()。
## 失败不改数据、不 emit。
func deliver_selected_item() -> Dictionary:
	var index := _selected_slot
	var slot: Dictionary = _slots[index]
	if slot.is_empty():
		return {"ok": false, "reason": "empty"}
	var item_id := str(slot.get("item_id", ""))
	var item_name := str(slot.get("name", get_item_name(item_id)))
	if not is_deliverable(item_id):
		return {"ok": false, "reason": "not_deliverable", "item_id": item_id, "name": item_name}
	var value := _resolved_value(item_id, int(slot.get("value", -1)))
	var removed := _take_item_at(index)
	if removed.is_empty():
		return {"ok": false, "reason": "empty"}
	add_gold(value)
	var is_mushroom := item_id == "mushroom"
	if is_mushroom:
		# D-023/D-025：首次成功卖出 ≥1 朵蘑菇 → 组 1（只卖核心/作物不触发）
		guide_mushroom_delivered = true
	inventory_changed.emit()
	if is_mushroom:
		mushroom_delivered.emit()
	return {"ok": true, "item_id": item_id, "name": item_name, "value": value, "gold_after": gold}


## 静默修改某槽武器的当前弹药（PlayerTool 开火/换弹用；不 emit）
func set_slot_ammo(index: int, ammo: int) -> bool:
	if index < 0 or index >= INVENTORY_SIZE:
		return false
	if _slots[index].is_empty():
		return false
	var item_id := str(_slots[index].get("item_id", ""))
	if not WEAPON_MAGAZINES.has(item_id):
		return false
	_slots[index]["ammo"] = clampi(ammo, 0, int(WEAPON_MAGAZINES[item_id]))
	return true


func get_item_name(item_id: String) -> String:
	return str(ITEM_NAMES.get(item_id, item_id))


func is_deliverable(item_id: String) -> bool:
	return DELIVERABLE_ITEM_IDS.has(item_id)


func is_seed_item(item_id: String) -> bool:
	return SEED_ITEM_IDS.has(item_id)


func is_valued_item(item_id: String) -> bool:
	return VALUED_ITEM_DEFAULTS.has(item_id)


## HUD ItemInfo 第二行（D-025 逐字文案；value < 0 时用调试默认值）
func get_item_use_hint(item_id: String, value: int = -1) -> String:
	var v := _resolved_value(item_id, value)
	match item_id:
		"pitchfork":
			return "左键：近战攻击"
		"watering_can":
			return "左键：给作物浇水"
		"pistol":
			return "左键：射击（15 伤害 / 6 发）"
		"rifle":
			return "左键：射击（15 伤害 / 30 发）"
		"carrot_seed":
			return "左键：种植 / 套种胡萝卜"
		"pumpkin_seed":
			return "左键：种植南瓜"
		"boss_seed":
			return "左键：在霸主南瓜地种下"
		"carrot":
			return "价值 %d 金 · 交给阿豆（F）" % v
		"pumpkin":
			return "价值 %d 金 · 交给阿豆（F）" % v
		"mushroom":
			return "价值 %d 金 · 交给阿豆（F）" % v
		"base_core":
			return "价值 %d 金 · 可买步枪 / 交给阿豆（F）" % v
		"elite_core":
			return "价值 %d 金 · 可喂霸主南瓜 / 交给阿豆（F）" % v
		"fertilizer":
			return "左键：对作物施肥（+15 品质，每株最多 2 次）"
		"medkit":
			return "左键：回复 50 HP"
		"boss_core":
			return "带回阿豆（F）结算"
	return ""


## 统一拾取提示：有 value 的物品显示价值（核心/蘑菇/胡萝卜/南瓜）
func format_pickup_prompt(item_id: String, value: int = -1) -> String:
	var item_name := get_item_name(item_id)
	if is_valued_item(item_id):
		return "按 E 拾取 %s（价值 %d 金）" % [item_name, _resolved_value(item_id, value)]
	return "按 E 拾取 %s" % item_name


## 统一拾取成功 toast
func format_pickup_toast(item_id: String, value: int = -1) -> String:
	var item_name := get_item_name(item_id)
	if is_valued_item(item_id):
		return "拾取 %s（价值 %d 金）" % [item_name, _resolved_value(item_id, value)]
	return "拾取 %s" % item_name


# ================================================================ 内部物品栏辅助

func _first_free_slot() -> int:
	for index in range(INVENTORY_SIZE):
		if _slots[index].is_empty():
			return index
	return -1


## 内部加入（不 emit、不置 guide 标记；调用方负责 emit 与标记）
func _add_item_internal(item_id: String, value: int = -1, ammo: int = -1) -> int:
	if not ITEM_NAMES.has(item_id):
		return -1
	var slot_index := _first_free_slot()
	if slot_index < 0:
		return -1
	_slots[slot_index] = _make_item(item_id, value, ammo)
	return slot_index


## 内部移除：清空槽位；若移除的是当前选中槽 → 自动选右侧循环最近非空槽（全空停留原槽）。
## 不 emit；返回物品副本（无效/空返回 {}）。
func _take_item_at(index: int) -> Dictionary:
	if index < 0 or index >= INVENTORY_SIZE:
		return {}
	var slot: Dictionary = _slots[index]
	if slot.is_empty():
		return {}
	_slots[index] = {}
	if _selected_slot == index:
		_select_next_non_empty_after(index)
	return slot.duplicate(true)


## 从 index 的右侧循环方向找最近非空槽；没有则停在 index（空槽）
func _select_next_non_empty_after(index: int) -> void:
	for offset in range(1, INVENTORY_SIZE):
		var candidate := (index + offset) % INVENTORY_SIZE
		if not _slots[candidate].is_empty():
			_selected_slot = candidate
			return
	_selected_slot = index


func _make_item(item_id: String, value: int = -1, ammo: int = -1) -> Dictionary:
	var stored_value := -1
	if is_valued_item(item_id):
		stored_value = _resolved_value(item_id, value)
	var stored_ammo := -1
	if WEAPON_MAGAZINES.has(item_id):
		var magazine := int(WEAPON_MAGAZINES[item_id])
		stored_ammo = magazine if ammo < 0 else clampi(ammo, 0, magazine)
	return {
		"item_id": item_id,
		"name": get_item_name(item_id),
		"value": stored_value,
		"ammo": stored_ammo,
	}


func _resolved_value(item_id: String, value: int = -1) -> int:
	if value >= 0:
		return value
	return int(VALUED_ITEM_DEFAULTS.get(item_id, 0))


## 5 格内价值最低的基础核心槽位；没有返回 -1（同值取最靠左）
func _lowest_base_core_slot() -> int:
	var lowest_index := -1
	var lowest_value := 0
	for index in range(INVENTORY_SIZE):
		if _slots[index].is_empty() or str(_slots[index].get("item_id", "")) != "base_core":
			continue
		var value := int(_slots[index].get("value", 0))
		if lowest_index < 0 or value < lowest_value:
			lowest_index = index
			lowest_value = value
	return lowest_index


# ================================================================ 金币 / 生命 / 计时

func add_gold(amount: int) -> void:
	gold = maxi(gold + amount, 0)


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


## M5：重开整局时重置所有单局状态（D-025：5 格清空、选中归 0；D-023 阶段/解锁/通关标记重置）
## 注意：guide_met 与 guide_auto_shown 刻意不重置（重开后不自动冒泡、初始「!」不再亮；
## 只有全新启动进程才重新自动显示）。
func reset_run() -> void:
	gold = 0
	_slots = [{}, {}, {}, {}, {}]
	_selected_slot = 0
	run_time = 0.0
	run_active = true
	hp = MAX_HP
	# D-023：阶段进度、解锁、句子进度、「!」读状态、通关标记重置；guide_met/guide_auto_shown 保留
	guide_group_seen = 0
	guide_mushroom_delivered = false
	guide_base_core_obtained = false
	guide_elite_core_obtained = false
	boss_defeated = false
	boss_result_shown = false
	health_changed.emit(hp, MAX_HP)
	inventory_changed.emit()


# ================================================================ D-023 阶段/解锁/已读

## 当前对话组（0..4）：命中条件中的最高组（4 > 3 > 2 > 1 > 0）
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


## 头顶「!」的逻辑条件：有未读新内容（未聊过 / 当前组高于已显示组 / 阶段 4 未打开通关结算）
func has_unread_guide_content() -> bool:
	# D-026：通关结算已经打开后，全部「未读新内容」提示熄灭；即使玩家从未按 E 与阿豆聊过
	# （例如直接击败霸主→拾取霸主核心→F 交付结算），交付后「!」也必须熄灭。
	if boss_defeated and boss_result_shown:
		return false
	if not guide_met:
		return true
	if get_guide_group() > guide_group_seen:
		return true
	if boss_defeated and not boss_result_shown:
		return true
	return false


## 显示某组句子后标记已读；group < 0 时取当前组（只增不减）
func mark_guide_group_seen(group: int = -1) -> void:
	var target := get_guide_group() if group < 0 else group
	guide_group_seen = maxi(guide_group_seen, target)


## 自动售货机商品是否已解锁：南瓜种子←首次获得基础核心；霸主种子←首次获得强化核心；其余始终可买
func is_shop_item_unlocked(item_id: String) -> bool:
	match item_id:
		"pumpkin_seed":
			return guide_base_core_obtained
		"boss_seed":
			return guide_elite_core_obtained
		"pitchfork", "watering_can", "carrot_seed", "pistol", "rifle", "fertilizer", "medkit":
			return true
	return false


## 锁定商品的玩家可见原因（未解锁）；其它商品返回空字符串
func get_shop_item_lock_hint(item_id: String) -> String:
	return str(SHOP_ITEMS.get(item_id, {}).get("lock_hint", ""))


## 品质倍率统一实现（D-019）：0.8 + clamp(care, 0, 100)/100 × 0.7
static func quality_multiplier(care_score: int) -> float:
	return CropGrowth.quality_multiplier(care_score)


## 核心价值 = 基础回收价 × 品质倍率（MVP_SPEC §6.2；M3 在掉落时计算）
## 基础核心基础 100（实得 108–150）；强化核心基础 300（实得 324–450）
static func core_value(base_price: int, care_score: int) -> int:
	return int(round(float(base_price) * quality_multiplier(care_score)))


## 作物数据读取（Plot 用）
func get_crop(id: String) -> CropData:
	return CROPS.get(id) as CropData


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


# ================================================================ 自动售货机（D-025）

## 购买商品：成功返回空字符串，失败返回给玩家看的原因（不扣钱/不改物）。
## 顺序：未知→锁定→步枪核心→金币→非步枪满格；全通过才扣钱/消耗核心/入栏并自动选中新物品。
## 可重复购买（不检查已拥有）；步枪即使原 5 格全满，只要栏内有基础核心就允许购买（消耗最低价值核心腾位）。
func buy_item(item_id: String) -> String:
	var item: Dictionary = SHOP_ITEMS.get(item_id, {})
	if item.is_empty():
		return "未知商品"
	if not is_shop_item_unlocked(item_id):
		return get_shop_item_lock_hint(item_id)
	var is_rifle := item_id == "rifle"
	var core_slot := -1
	if is_rifle:
		core_slot = _lowest_base_core_slot()
		if core_slot < 0:
			return "需要 1 个基础核心（放在物品栏内）才能购买步枪"
	var price: int = int(item["price"])
	if gold < price:
		return "金币不足（需要 %d 金）" % price
	if not is_rifle and not has_free_slot():
		return "物品栏已满（5/5），无法购买（先丢弃或交付一件物品）"
	# 全部校验通过：扣钱；步枪消耗最低价值基础核心；新物品放第一个空槽并自动选中
	gold -= price
	if is_rifle:
		if core_slot < 0:
			core_slot = _lowest_base_core_slot()
		var consumed := _take_item_at(core_slot)
		if consumed.is_empty():
			gold += price
			return "需要 1 个基础核心（放在物品栏内）才能购买步枪"
	var new_slot := _add_item_internal(item_id)
	if new_slot < 0:
		# 理论不可达（非步枪已预检空槽；步枪消耗核心后必腾出一格）；防御性退款，避免吞钱
		gold += price
		if is_rifle:
			_add_item_internal("base_core", -1)
		return "物品栏已满（5/5），无法购买（先丢弃或交付一件物品）"
	_selected_slot = new_slot
	inventory_changed.emit()
	return ""
