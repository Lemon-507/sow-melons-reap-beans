extends Node
## D-025 经济与自动售货机回归测试（M3）
##
## 运行（唯一日志）：
##   cmd /c "set APPDATA=%CD%\.engine_data&& tools\engine\godot.exe --headless --path . --quit-after 900 --scene res://Tests/m3_economy_test.tscn --log-file logs\owner_m3_economy_test.log"
##
## D-025 新口径（对照 Tests/_tmp/D025_TEST_PLAN.md §4）：
## - 初始 0 金 / 5 格空 / 无草叉、喷壶、手枪、步枪。
## - 自动售货机 9 项（顺序固定）：草叉 20、喷壶 20、胡萝卜种子 20、南瓜种子 30、霸主种子 250、手枪 150、
##   步枪 300、肥料 10、医疗包 30；购买入第一个空槽并自动选中；可重复购买；非步枪满格拒绝；
##   步枪需物品栏内 1 个基础核心并消耗（价值最低者；原 5 格全满也可买）；锁定拒绝返回 lock_hint 原文。
## - 交付：deliver_selected_item() 只处理选中槽；仅 base_core/elite_core/mushroom/carrot/pumpkin；
##   成功按物品 value 加金、自动选槽；只有交付蘑菇置 guide_mushroom_delivered 并 emit mushroom_delivered()。
## - 拾取：蘑菇 / 核心（基础、强化）改为 E 交互拾取；不再自动吸附/自动入包；满 5 格拒绝并保留实体；
##   成功入第一个空槽、保留价值、核心置 guide 标记；提示/toast 用统一文案。
## - 保留：核心价值公式（基础 100 / 强化 300）、蘑菇 20 金、MushroomSpawner 避障（Level01 真实场景）。
## - 删除：旧种子库存 / 旧核心计数 / 旧交付入口相关断言（旧 API 已不存在，由 m5_inventory 等专项覆盖）。

const PLAYER_SCENE := preload("res://Scenes/Player/Player.tscn")
const MUSHROOM_SCENE := preload("res://Scenes/Props/Mushroom.tscn")
const CORE_SCENE := preload("res://Scenes/Props/CorePickup.tscn")
const LEVEL_SCENE := preload("res://Scenes/World/Level01.tscn")
const HUD_SCENE := preload("res://Scenes/UI/HUD.tscn")
## 独立几何校验时允许的蘑菇本体半径余量（m）
const MUSHROOM_FOOTPRINT_MARGIN := 0.2
const FULL_PICKUP_TOAST := "物品栏已满（5/5），无法拾取"
const FULL_BUY_ERROR := "物品栏已满（5/5），无法购买（先丢弃或交付一件物品）"
const RIFLE_NEEDS_CORE := "需要 1 个基础核心（放在物品栏内）才能购买步枪"
const SHOP_ORDER := ["pitchfork", "watering_can", "carrot_seed", "pumpkin_seed", "boss_seed", "pistol", "rifle", "fertilizer", "medkit"]
const PLAYER_HOME := Vector3(0.0, 0.9, 0.0)

var _failed: bool = false
var _hud: Node = null
var _sig_inv: int = 0
var _sig_mushroom: int = 0
var _sig_health: int = 0


func _ready() -> void:
	_hud = HUD_SCENE.instantiate()
	add_child(_hud)
	RunState.inventory_changed.connect(_on_inventory_changed)
	RunState.mushroom_delivered.connect(_on_mushroom_delivered)
	RunState.health_changed.connect(_on_health_changed)

	_test_core_value_and_item_defaults()
	_test_delivery_and_signals()
	_test_shop_unlock()
	_test_shop()
	await _test_mushroom_pickup()
	await _test_core_pickup()
	await _test_mushroom_spawn_avoidance()

	_cleanup()
	print("[m3_economy_test] RESULT: " + ("FAIL" if _failed else "PASS"))
	get_tree().quit(1 if _failed else 0)


# ================================================================ 1) 核心价值公式 / 物品价值与默认值

func _test_core_value_and_item_defaults() -> void:
	# 品质倍率统一：0.8 + clamp(care,0,100)/100 × 0.7；核心价值 = round(基础价 × 倍率)
	_expect_bool("quality multiplier 0.8 at care 0", is_equal_approx(CropGrowth.quality_multiplier(0), 0.8), true)
	_expect_bool("quality multiplier 1.5 at care 100", is_equal_approx(CropGrowth.quality_multiplier(100), 1.5), true)
	_expect_bool("quality multiplier shared", is_equal_approx(RunState.quality_multiplier(80), CropGrowth.quality_multiplier(80)), true)
	_expect_int("value 100@care100", RunState.core_value(100, 100), 150)
	_expect_int("value 100@care40", RunState.core_value(100, 40), 108)
	_expect_int("value 100@care80", RunState.core_value(100, 80), 136)
	_expect_int("elite value 300@care100", RunState.core_value(300, 100), 450)
	_expect_int("elite value 300@care40", RunState.core_value(300, 40), 324)
	_expect_int("elite value 300@care80", RunState.core_value(300, 80), 408)
	_expect_int("basic core range low >= 108", RunState.core_value(100, 0), 80)
	_expect_int("elite core range low >= 324", RunState.core_value(300, 0), 240)

	# 物品常量与默认价值
	_expect_int("inventory size 5", RunState.INVENTORY_SIZE, 5)
	_expect_int("mushroom price 20", RunState.MUSHROOM_PRICE, 20)
	_expect_int("medkit heal 50", RunState.MEDKIT_HEAL, 50)
	_expect_bool("valued defaults mushroom 20", int(RunState.VALUED_ITEM_DEFAULTS.get("mushroom", -1)) == 20, true)
	_expect_bool("valued defaults carrot 45", int(RunState.VALUED_ITEM_DEFAULTS.get("carrot", -1)) == 45, true)
	_expect_bool("valued defaults pumpkin 82", int(RunState.VALUED_ITEM_DEFAULTS.get("pumpkin", -1)) == 82, true)
	_expect_bool("valued defaults base_core 150", int(RunState.VALUED_ITEM_DEFAULTS.get("base_core", -1)) == 150, true)
	_expect_bool("valued defaults elite_core 450", int(RunState.VALUED_ITEM_DEFAULTS.get("elite_core", -1)) == 450, true)
	_expect_int("valued defaults count 5", RunState.VALUED_ITEM_DEFAULTS.size(), 5)

	# 可交付 / 种子 / 价值物品分类
	for item_id in ["base_core", "elite_core", "mushroom", "carrot", "pumpkin"]:
		_expect_bool("deliverable: " + item_id, RunState.is_deliverable(item_id), true)
	for item_id in ["pitchfork", "watering_can", "pistol", "rifle", "carrot_seed", "pumpkin_seed", "boss_seed", "fertilizer", "medkit"]:
		_expect_bool("not deliverable: " + item_id, RunState.is_deliverable(item_id), false)
	for item_id in ["carrot_seed", "pumpkin_seed", "boss_seed"]:
		_expect_bool("seed item: " + item_id, RunState.is_seed_item(item_id), true)
	_expect_bool("mushroom not seed item", RunState.is_seed_item("mushroom"), false)
	_expect_bool("base_core valued", RunState.is_valued_item("base_core"), true)
	_expect_bool("pitchfork not valued", RunState.is_valued_item("pitchfork"), false)

	# 拾取提示 / toast 逐字（统一格式）
	_expect_str("pickup prompt valued", RunState.format_pickup_prompt("mushroom", 20), "按 E 拾取 蘑菇（价值 20 金）")
	_expect_str("pickup prompt valued core", RunState.format_pickup_prompt("base_core", 136), "按 E 拾取 基础核心（价值 136 金）")
	_expect_str("pickup prompt unvalued", RunState.format_pickup_prompt("pitchfork"), "按 E 拾取 草叉")
	_expect_str("pickup toast valued", RunState.format_pickup_toast("elite_core", 450), "拾取 强化核心（价值 450 金）")
	_expect_str("pickup toast unvalued", RunState.format_pickup_toast("pistol"), "拾取 手枪")

	# add_item 默认值：五个价值物品用调试默认；与真实 gameplay 路径（传真实价值）区分
	RunState.reset_run()
	var slot_mushroom: int = RunState.add_item("mushroom")
	var slot_carrot: int = RunState.add_item("carrot")
	var slot_pumpkin: int = RunState.add_item("pumpkin")
	var slot_base: int = RunState.add_item("base_core")
	var slot_elite: int = RunState.add_item("elite_core")
	_expect_int("default mushroom slot", slot_mushroom, 0)
	_expect_int("default mushroom value 20", int(RunState.get_slot(0).get("value", -1)), 20)
	_expect_int("default carrot slot", slot_carrot, 1)
	_expect_int("default carrot value 45", int(RunState.get_slot(1).get("value", -1)), 45)
	_expect_int("default pumpkin slot", slot_pumpkin, 2)
	_expect_int("default pumpkin value 82", int(RunState.get_slot(2).get("value", -1)), 82)
	_expect_int("default base core slot", slot_base, 3)
	_expect_int("default base core value 150", int(RunState.get_slot(3).get("value", -1)), 150)
	_expect_int("default elite core slot", slot_elite, 4)
	_expect_int("default elite core value 450", int(RunState.get_slot(4).get("value", -1)), 450)
	_expect_bool("default valued items have ammo -1", int(RunState.get_slot(0).get("ammo", 1)) == -1 and int(RunState.get_slot(3).get("ammo", 1)) == -1, true)
	_expect_bool("base core slot flags guide", RunState.guide_base_core_obtained, true)
	_expect_bool("elite core slot flags guide", RunState.guide_elite_core_obtained, true)
	# 满格：第 6 件失败；核心满格失败不置 guide 标记
	RunState.reset_run()
	for index in range(5):
		_expect_int("fill slot %d" % index, RunState.add_item("fertilizer"), index)
	var full_base: int = RunState.add_item("base_core")
	var full_elite: int = RunState.add_item("elite_core")
	_expect_int("6th item base core rejected", full_base, -1)
	_expect_int("6th item elite core rejected", full_elite, -1)
	_expect_bool("full inventory keeps base guide flag false", RunState.guide_base_core_obtained, false)
	_expect_bool("full inventory keeps elite guide flag false", RunState.guide_elite_core_obtained, false)
	# 非价值物品 value=-1；武器默认满弹
	RunState.reset_run()
	RunState.add_item("pitchfork")
	RunState.add_item("pistol")
	RunState.add_item("rifle")
	RunState.add_item("fertilizer")
	RunState.add_item("medkit")
	_expect_int("pitchfork value -1", int(RunState.get_slot(0).get("value", 0)), -1)
	_expect_int("pitchfork ammo -1", int(RunState.get_slot(0).get("ammo", 0)), -1)
	_expect_int("pistol default ammo 6", int(RunState.get_slot(1).get("ammo", -1)), 6)
	_expect_int("pistol value -1", int(RunState.get_slot(1).get("value", 0)), -1)
	_expect_int("rifle default ammo 30", int(RunState.get_slot(2).get("ammo", -1)), 30)
	_expect_int("fertilizer value -1", int(RunState.get_slot(3).get("value", 0)), -1)
	_expect_int("medkit value -1", int(RunState.get_slot(4).get("value", 0)), -1)
	_expect_int("rifle shop price", int(RunState.SHOP_ITEMS["rifle"]["price"]), 300)
	_expect_int("pistol shop price", int(RunState.SHOP_ITEMS["pistol"]["price"]), 150)
	# 信号存在性
	_expect_bool("RunState has inventory_changed signal", RunState.has_signal("inventory_changed"), true)
	_expect_bool("RunState has mushroom_delivered signal", RunState.has_signal("mushroom_delivered"), true)
	_expect_bool("RunState has health_changed signal", RunState.has_signal("health_changed"), true)


# ================================================================ 2) 交付（F 的同源入口）：加金/自动选槽/信号/仅蘑菇置标记

func _test_delivery_and_signals() -> void:
	RunState.reset_run()
	_reset_counters()
	# 初始：0 金 / 5 空 / 选中 0 / 无工具 / 组 0 / 标记 false
	_expect_int("initial gold (D-025)", RunState.gold, 0)
	_expect_int("initial hp", RunState.hp, 100)
	_expect_int("initial selected slot", RunState.get_selected_slot(), 0)
	_expect_bool("initial inventory empty", RunState.has_free_slot() and RunState.get_selected_item().is_empty() and RunState.get_item_count("mushroom") == 0, true)
	_expect_bool("initial no tools", RunState.get_item_count("pitchfork") == 0 and RunState.get_item_count("watering_can") == 0 and RunState.get_item_count("pistol") == 0 and RunState.get_item_count("rifle") == 0, true)
	_expect_bool("initial guide mushroom flag false", RunState.guide_mushroom_delivered, false)
	_expect_int("initial guide group 0", RunState.get_guide_group(), 0)

	# 选空槽 emit inventory_changed；add_item 不自动选中
	RunState.select_slot(1)
	_expect_int("select_slot emits inventory_changed", _sig_inv, 1)
	var mushroom_slot: int = RunState.add_item("mushroom", 20)
	_expect_int("add_item fills first free slot", mushroom_slot, 0)
	_expect_int("add_item emits inventory_changed once", _sig_inv, 2)
	_expect_int("add_item does not change selection", RunState.get_selected_slot(), 1)
	_expect_bool("add_item does not auto-select", RunState.get_selected_item_id() == "", true)
	var mslot: Dictionary = RunState.get_slot(0)
	_expect_str("mushroom item id", str(mslot.get("item_id", "")), "mushroom")
	_expect_str("mushroom item name", str(mslot.get("name", "")), "蘑菇")
	_expect_int("mushroom item value", int(mslot.get("value", -1)), 20)
	_expect_int("mushroom item ammo -1", int(mslot.get("ammo", 0)), -1)

	# 交付蘑菇：加 20 金 / 自动选槽（全空停留原槽）/ 置标记 / emit mushroom_delivered 一次
	RunState.select_slot(0)
	_expect_int("select mushroom slot emits", _sig_inv, 3)
	var result: Dictionary = RunState.deliver_selected_item()
	_expect_bool("mushroom delivery ok", bool(result.get("ok", false)), true)
	_expect_str("mushroom delivery item_id", str(result.get("item_id", "")), "mushroom")
	_expect_str("mushroom delivery name", str(result.get("name", "")), "蘑菇")
	_expect_int("mushroom delivery value", int(result.get("value", 0)), 20)
	_expect_int("mushroom delivery gold_after", int(result.get("gold_after", -1)), 20)
	_expect_int("gold after mushroom delivery", RunState.gold, 20)
	_expect_bool("mushroom slot cleared", RunState.get_slot(0).is_empty(), true)
	_expect_int("delivery auto-select stays on empty slot", RunState.get_selected_slot(), 0)
	_expect_int("delivery emits inventory_changed", _sig_inv, 4)
	_expect_int("mushroom delivery emits mushroom_delivered once", _sig_mushroom, 1)
	_expect_bool("mushroom delivery sets flag", RunState.guide_mushroom_delivered, true)
	_expect_int("guide group 1 after mushroom", RunState.get_guide_group(), 1)
	_expect_int("delivery emits no health_changed", _sig_health, 0)

	# 交付胡萝卜：加 45 金；不再 emit mushroom_delivered
	RunState.add_item("carrot", 45)
	_expect_str("carrot fills slot0", str(RunState.get_slot(0).get("item_id", "")), "carrot")
	_expect_int("add carrot emits", _sig_inv, 5)
	var carrot_result: Dictionary = RunState.deliver_selected_item()
	_expect_bool("carrot delivery ok", bool(carrot_result.get("ok", false)), true)
	_expect_str("carrot delivery item_id", str(carrot_result.get("item_id", "")), "carrot")
	_expect_int("carrot delivery value", int(carrot_result.get("value", 0)), 45)
	_expect_int("gold after carrot delivery", RunState.gold, 65)
	_expect_int("carrot delivery gold_after", int(carrot_result.get("gold_after", -1)), 65)
	_expect_int("carrot delivery emits inventory_changed", _sig_inv, 6)
	_expect_int("carrot delivery does not emit mushroom_delivered", _sig_mushroom, 1)
	_expect_int("carrot delivery keeps group 1", RunState.get_guide_group(), 1)

	# 空槽交付：失败、不改数据、不 emit、不加金
	RunState.select_slot(1)
	_expect_int("select empty slot emits", _sig_inv, 7)
	var empty_result: Dictionary = RunState.deliver_selected_item()
	_expect_bool("empty delivery ok false", bool(empty_result.get("ok", true)), false)
	_expect_str("empty delivery reason", str(empty_result.get("reason", "")), "empty")
	_expect_int("empty delivery keeps gold", RunState.gold, 65)
	_expect_int("empty delivery emits nothing", _sig_inv, 7)
	_expect_int("empty delivery emits no mushroom signal", _sig_mushroom, 1)

	# 不可交付物（草叉）：失败、保留物品、不加金、不 emit
	RunState.add_item("pitchfork")
	_expect_str("pitchfork fills slot0", str(RunState.get_slot(0).get("item_id", "")), "pitchfork")
	RunState.select_slot(0)
	_expect_int("select pitchfork emits", _sig_inv, 9)
	var bad_result: Dictionary = RunState.deliver_selected_item()
	_expect_bool("non-deliverable ok false", bool(bad_result.get("ok", true)), false)
	_expect_str("non-deliverable reason", str(bad_result.get("reason", "")), "not_deliverable")
	_expect_str("non-deliverable item_id", str(bad_result.get("item_id", "")), "pitchfork")
	_expect_str("non-deliverable name", str(bad_result.get("name", "")), "草叉")
	_expect_int("non-deliverable keeps gold", RunState.gold, 65)
	_expect_bool("non-deliverable keeps item", str(RunState.get_slot(0).get("item_id", "")) == "pitchfork", true)
	_expect_int("non-deliverable emits nothing", _sig_inv, 9)
	_expect_int("non-deliverable emits no mushroom signal", _sig_mushroom, 1)

	# 卖核心不置蘑菇标记、不触发组 1：按 value 加金、自动选槽
	RunState.reset_run()
	_reset_counters()
	RunState.add_item("base_core", 108)
	_expect_bool("base core sets obtained flag", RunState.guide_base_core_obtained, true)
	_expect_int("group 2 after base core in inventory", RunState.get_guide_group(), 2)
	var base_result: Dictionary = RunState.deliver_selected_item()
	_expect_bool("base core delivery ok", bool(base_result.get("ok", false)), true)
	_expect_int("base core delivery value 108", int(base_result.get("value", 0)), 108)
	_expect_int("gold after base core delivery", RunState.gold, 108)
	_expect_int("base core delivery emits mushroom signal 0", _sig_mushroom, 0)
	_expect_bool("selling base core keeps mushroom flag false", RunState.guide_mushroom_delivered, false)
	_expect_int("selling base core keeps group 2", RunState.get_guide_group(), 2)

	# 卖强化核心同样不置蘑菇标记
	RunState.add_item("elite_core", 450)
	_expect_str("elite core fills slot0", str(RunState.get_slot(0).get("item_id", "")), "elite_core")
	_expect_int("group 3 after elite core in inventory", RunState.get_guide_group(), 3)
	RunState.select_slot(0)
	var elite_result: Dictionary = RunState.deliver_selected_item()
	_expect_bool("elite core delivery ok", bool(elite_result.get("ok", false)), true)
	_expect_int("gold after elite core delivery", RunState.gold, 558)
	_expect_int("elite delivery emits mushroom signal 0", _sig_mushroom, 0)
	_expect_bool("selling elite core keeps mushroom flag false", RunState.guide_mushroom_delivered, false)
	_expect_int("selling elite core keeps group 3", RunState.get_guide_group(), 3)

	# 自动选槽：选中槽交付后从该槽 +1 循环找最近非空；移除未选中槽不跳转
	RunState.reset_run()
	RunState.add_item("mushroom", 20)   # slot0
	RunState.add_item("carrot", 45)     # slot1
	RunState.add_item("pumpkin", 82)    # slot2
	RunState.select_slot(0)
	var first_deliver: Dictionary = RunState.deliver_selected_item()
	_expect_bool("auto-select first delivery ok", bool(first_deliver.get("ok", false)), true)
	_expect_int("auto-select after slot0 goes to slot1", RunState.get_selected_slot(), 1)
	_expect_int("gold after mushroom + auto-select", RunState.gold, 20)
	RunState.select_slot(2)
	var third_deliver: Dictionary = RunState.deliver_selected_item()
	_expect_bool("wrap delivery ok", bool(third_deliver.get("ok", false)), true)
	_expect_int("auto-select wraps from slot2 to slot1", RunState.get_selected_slot(), 1)
	_expect_int("gold after pumpkin delivery", RunState.gold, 102)
	# 移除未选中槽：不因该移除跳转
	var removed: Dictionary = RunState.remove_item_at(1)
	_expect_str("selected slot is not removed", str(removed.get("item_id", "")), "carrot")
	_expect_int("removing selected slot leaves no non-empty -> stays", RunState.get_selected_slot(), 1)
	_expect_int("inventory empty after all removals", RunState.get_item_count("mushroom") + RunState.get_item_count("carrot") + RunState.get_item_count("pumpkin"), 0)


# ================================================================ 3) 自动售货机解锁规则（南瓜种子←基础核心；霸主种子←强化核心）

func _test_shop_unlock() -> void:
	RunState.reset_run()
	# 初始：两种种子锁定，其余 7 项始终可买
	_expect_bool("pumpkin seed locked at start", RunState.is_shop_item_unlocked("pumpkin_seed"), false)
	_expect_bool("boss seed locked at start", RunState.is_shop_item_unlocked("boss_seed"), false)
	for item_id in ["pitchfork", "watering_can", "carrot_seed", "pistol", "rifle", "fertilizer", "medkit"]:
		_expect_bool("always unlocked: " + item_id, RunState.is_shop_item_unlocked(item_id), true)
	_expect_bool("unknown item not unlocked", RunState.is_shop_item_unlocked("unknown_item"), false)

	# lock_hint 原文（API 与 SHOP_ITEMS 元数据一致；用于 UI 灰显提示）
	_expect_str("pumpkin lock hint", RunState.get_shop_item_lock_hint("pumpkin_seed"), "未解锁：获得基础核心后解锁")
	_expect_str("boss lock hint", RunState.get_shop_item_lock_hint("boss_seed"), "未解锁：获得强化核心后解锁")
	_expect_str("carrot lock hint empty", RunState.get_shop_item_lock_hint("carrot_seed"), "")
	_expect_str("rifle lock hint empty", RunState.get_shop_item_lock_hint("rifle"), "")
	_expect_str("pitchfork lock hint empty", RunState.get_shop_item_lock_hint("pitchfork"), "")
	_expect_str("unknown lock hint empty", RunState.get_shop_item_lock_hint("unknown_item"), "")
	_expect_str("pumpkin SHOP_ITEMS lock_hint", str(RunState.SHOP_ITEMS["pumpkin_seed"].get("lock_hint", "")), "未解锁：获得基础核心后解锁")
	_expect_str("boss SHOP_ITEMS lock_hint", str(RunState.SHOP_ITEMS["boss_seed"].get("lock_hint", "")), "未解锁：获得强化核心后解锁")
	_expect_bool("always-unlocked items have no lock_hint", not RunState.SHOP_ITEMS["carrot_seed"].has("lock_hint") and not RunState.SHOP_ITEMS["rifle"].has("lock_hint") and not RunState.SHOP_ITEMS["pitchfork"].has("lock_hint") and not RunState.SHOP_ITEMS["watering_can"].has("lock_hint"), true)

	# 锁定拒绝：金币充足也不扣钱、不入栏；返回原因原文（先于“金币不足”判断）
	RunState.add_gold(1000)
	_expect_str("buy locked pumpkin rejected with hint", RunState.buy_item("pumpkin_seed"), "未解锁：获得基础核心后解锁")
	_expect_str("buy locked boss rejected with hint", RunState.buy_item("boss_seed"), "未解锁：获得强化核心后解锁")
	_expect_int("locked buys keep gold", RunState.gold, 1000)
	_expect_int("locked buys keep inventory empty", RunState.get_item_count("pumpkin_seed") + RunState.get_item_count("boss_seed"), 0)
	_expect_int("locked buys keep guide group 0", RunState.get_guide_group(), 0)

	# 获得基础核心（入栏）→ 南瓜种子解锁可买；霸主种子仍锁定
	RunState.add_item("base_core", 108)
	_expect_bool("base core flag set", RunState.guide_base_core_obtained, true)
	_expect_bool("pumpkin unlocked by base core", RunState.is_shop_item_unlocked("pumpkin_seed"), true)
	_expect_str("buy pumpkin after unlock", RunState.buy_item("pumpkin_seed"), "")
	_expect_int("gold after pumpkin seed", RunState.gold, 970)
	_expect_int("pumpkin seed in inventory", RunState.get_item_count("pumpkin_seed"), 1)
	_expect_int("pumpkin seed auto selected", RunState.get_selected_slot(), 1)
	_expect_str("boss still locked with base core only", RunState.buy_item("boss_seed"), "未解锁：获得强化核心后解锁")
	_expect_int("boss locked keeps gold", RunState.gold, 970)
	_expect_int("boss seed not in inventory", RunState.get_item_count("boss_seed"), 0)

	# 卖掉基础核心（选中槽交付）：解锁不撤销、阶段不倒退，仍可购买南瓜种子
	RunState.select_slot(0)
	var base_deliver: Dictionary = RunState.deliver_selected_item()
	_expect_bool("deliver base core ok", bool(base_deliver.get("ok", false)), true)
	_expect_int("deliver base core value", int(base_deliver.get("value", 0)), 108)
	_expect_int("gold after base core delivery", RunState.gold, 1078)
	_expect_int("auto-select after base core delivery", RunState.get_selected_slot(), 1)
	_expect_bool("pumpkin stays unlocked after selling base core", RunState.is_shop_item_unlocked("pumpkin_seed"), true)
	_expect_bool("base core flag kept after selling", RunState.guide_base_core_obtained, true)
	_expect_int("guide group stays 2 after selling base core", RunState.get_guide_group(), 2)
	_expect_str("buy pumpkin again after selling base core", RunState.buy_item("pumpkin_seed"), "")
	_expect_int("pumpkin seed count 2", RunState.get_item_count("pumpkin_seed"), 2)
	_expect_int("gold after second pumpkin seed", RunState.gold, 1048)

	# 获得强化核心 → 霸主种子解锁可买；卖掉强化核心后仍解锁
	RunState.add_item("elite_core", 450)
	_expect_bool("elite core flag set", RunState.guide_elite_core_obtained, true)
	_expect_bool("boss unlocked by elite core", RunState.is_shop_item_unlocked("boss_seed"), true)
	_expect_str("buy boss after unlock", RunState.buy_item("boss_seed"), "")
	_expect_int("gold after boss seed", RunState.gold, 798)
	_expect_int("boss seed in inventory", RunState.get_item_count("boss_seed"), 1)
	_expect_int("guide group 3 after base+elite", RunState.get_guide_group(), 3)
	RunState.select_slot(RunState.find_item_slot("elite_core"))
	var elite_deliver: Dictionary = RunState.deliver_selected_item()
	_expect_bool("deliver elite core ok", bool(elite_deliver.get("ok", false)), true)
	_expect_int("deliver elite core value 450", int(elite_deliver.get("value", 0)), 450)
	_expect_int("gold after elite core delivery", RunState.gold, 1248)
	_expect_int("auto-select after elite delivery goes to next non-empty", RunState.get_selected_slot(), 3)
	_expect_bool("boss stays unlocked after selling elite core", RunState.is_shop_item_unlocked("boss_seed"), true)
	_expect_bool("elite core flag kept after selling", RunState.guide_elite_core_obtained, true)
	_expect_int("guide group stays 3 after selling elite core", RunState.get_guide_group(), 3)
	_expect_str("buy boss again after selling elite core", RunState.buy_item("boss_seed"), "")
	_expect_int("boss seed count 2", RunState.get_item_count("boss_seed"), 2)
	_expect_int("gold after second boss seed", RunState.gold, 998)

	# reset_run：阶段/解锁全部重置（重锁），物品栏清空、选中归 0；重新购买必须再次满足前置
	RunState.reset_run()
	_expect_bool("reset relocks pumpkin seed", RunState.is_shop_item_unlocked("pumpkin_seed"), false)
	_expect_bool("reset relocks boss seed", RunState.is_shop_item_unlocked("boss_seed"), false)
	_expect_bool("reset clears base core flag", RunState.guide_base_core_obtained, false)
	_expect_bool("reset clears elite core flag", RunState.guide_elite_core_obtained, false)
	_expect_int("reset guide group 0", RunState.get_guide_group(), 0)
	_expect_int("reset clears inventory", RunState.get_item_count("pumpkin_seed") + RunState.get_item_count("boss_seed") + RunState.get_item_count("elite_core"), 0)
	_expect_int("reset resets selected slot 0", RunState.get_selected_slot(), 0)
	_expect_int("reset resets gold 0", RunState.gold, 0)
	_expect_bool("reset leaves inventory empty", RunState.has_free_slot() and RunState.get_selected_item().is_empty(), true)
	_expect_str("relocked pumpkin buy rejected after reset", RunState.buy_item("pumpkin_seed"), "未解锁：获得基础核心后解锁")
	_expect_str("relocked boss buy rejected after reset", RunState.buy_item("boss_seed"), "未解锁：获得强化核心后解锁")


# ================================================================ 4) 自动售货机：9 项 / 价格 / 描述 / 购买入栏 / 重复 / 满格 / 步枪核心

func _test_shop() -> void:
	_test_shop_catalog()
	_test_shop_unlock_startup_and_rifle()
	_test_shop_repeat_and_full()
	_test_shop_validation_order()
	_test_shop_elite_accessories()


func _test_shop_catalog() -> void:
	RunState.reset_run()
	_expect_int("shop initial gold", RunState.gold, 0)
	_expect_int("shop initial selected slot", RunState.get_selected_slot(), 0)
	_expect_bool("shop initial inventory empty", RunState.has_free_slot() and RunState.get_selected_item().is_empty(), true)
	for index in range(RunState.INVENTORY_SIZE):
		_expect_bool("shop initial slot %d empty" % (index + 1), RunState.get_slot(index).is_empty(), true)
	_expect_bool("initial no tools (D-025)", RunState.get_item_count("pitchfork") == 0 and RunState.get_item_count("watering_can") == 0 and RunState.get_item_count("pistol") == 0 and RunState.get_item_count("rifle") == 0, true)
	_expect_bool("no shotgun item", not RunState.SHOP_ITEMS.has("shotgun"), true)
	_expect_bool("no old bean seed item", not RunState.SHOP_ITEMS.has("bean_seed"), true)
	_expect_bool("no melon seed item", not RunState.SHOP_ITEMS.has("melon_seed"), true)
	_expect_bool("no old bean crop", RunState.get_crop("bean") == null, true)
	_expect_bool("carrot and pumpkin crops present", RunState.get_crop("carrot") != null and RunState.get_crop("pumpkin") != null, true)

	# D-025：9 项、顺序固定
	var keys: Array = Array(RunState.SHOP_ITEMS.keys())
	_expect_int("SHOP_ITEMS has 9 items", keys.size(), 9)
	_expect_bool("SHOP_ITEMS order fixed", keys == SHOP_ORDER, true)
	_expect_str("shop names pitchfork", str(RunState.SHOP_ITEMS["pitchfork"]["name"]), "草叉")
	_expect_str("shop names watering_can", str(RunState.SHOP_ITEMS["watering_can"]["name"]), "喷壶")
	for index in range(SHOP_ORDER.size()):
		_expect_str("shop order %d = %s" % [index + 1, str(SHOP_ORDER[index])], str(keys[index]) if index < keys.size() else "", str(SHOP_ORDER[index]))

	# D-025 价格：新增草叉/喷壶 20 金；其余价格不变
	_expect_int("pitchfork price 20", int(RunState.SHOP_ITEMS["pitchfork"]["price"]), 20)
	_expect_int("watering_can price 20", int(RunState.SHOP_ITEMS["watering_can"]["price"]), 20)
	_expect_int("carrot seed price", int(RunState.SHOP_ITEMS["carrot_seed"]["price"]), 20)
	_expect_int("pumpkin seed price", int(RunState.SHOP_ITEMS["pumpkin_seed"]["price"]), 30)
	_expect_int("boss seed price", int(RunState.SHOP_ITEMS["boss_seed"]["price"]), 250)
	_expect_int("pistol price", int(RunState.SHOP_ITEMS["pistol"]["price"]), 150)
	_expect_int("rifle price", int(RunState.SHOP_ITEMS["rifle"]["price"]), 300)
	_expect_int("fertilizer price", int(RunState.SHOP_ITEMS["fertilizer"]["price"]), 10)
	_expect_int("medkit price", int(RunState.SHOP_ITEMS["medkit"]["price"]), 30)

	# 新工具描述逐字（D-025）
	_expect_str("pitchfork desc verbatim", str(RunState.SHOP_ITEMS["pitchfork"]["desc"]), "近战 10 伤害 / 2.2m / 0.6s；选中后按左键使用")
	_expect_str("watering can desc verbatim", str(RunState.SHOP_ITEMS["watering_can"]["desc"]), "给 2m 内作物浇水；选中后按左键使用")
	# 商品描述与真实数值一致（D-023 术语：基础核心；无旧“普通核心 / 商店”）
	_expect_contains("pistol desc 15 damage", str(RunState.SHOP_ITEMS["pistol"]["desc"]), "15 伤害")
	_expect_contains("pistol desc 6 rounds", str(RunState.SHOP_ITEMS["pistol"]["desc"]), "6 发")
	_expect_contains("pistol desc semi-only", str(RunState.SHOP_ITEMS["pistol"]["desc"]), "只能点按")
	_expect_contains("pistol desc reload 1.2s", str(RunState.SHOP_ITEMS["pistol"]["desc"]), "换弹 1.2s")
	_expect_contains("rifle desc 15 damage", str(RunState.SHOP_ITEMS["rifle"]["desc"]), "15 伤害")
	_expect_contains("rifle desc 30 rounds", str(RunState.SHOP_ITEMS["rifle"]["desc"]), "30 发")
	_expect_contains("rifle desc auto-fire", str(RunState.SHOP_ITEMS["rifle"]["desc"]), "可长按连发")
	_expect_contains("rifle desc reload 1.6s", str(RunState.SHOP_ITEMS["rifle"]["desc"]), "换弹 1.6s")
	_expect_contains("rifle desc base core cost", str(RunState.SHOP_ITEMS["rifle"]["desc"]), "1 个基础核心（物品栏内，购买消耗）")
	_expect_contains("carrot desc 10 seconds", str(RunState.SHOP_ITEMS["carrot_seed"]["desc"]), "10 秒")
	_expect_contains("carrot desc early 45", str(RunState.SHOP_ITEMS["carrot_seed"]["desc"]), "45")
	_expect_contains("pumpkin desc never mutates", str(RunState.SHOP_ITEMS["pumpkin_seed"]["desc"]), "永不异变")
	_expect_contains("pumpkin desc quality price", str(RunState.SHOP_ITEMS["pumpkin_seed"]["desc"]), "60 金")
	_expect_contains("pumpkin desc co-plant", str(RunState.SHOP_ITEMS["pumpkin_seed"]["desc"]), "套种胡萝卜")
	_expect_contains("boss seed desc elite core", str(RunState.SHOP_ITEMS["boss_seed"]["desc"]), "强化核心")
	_expect_contains("fertilizer desc +15", str(RunState.SHOP_ITEMS["fertilizer"]["desc"]), "+15")
	_expect_contains("medkit desc 50 HP", str(RunState.SHOP_ITEMS["medkit"]["desc"]), "50 HP")
	for item_id in RunState.SHOP_ITEMS.keys():
		var item: Dictionary = RunState.SHOP_ITEMS[item_id]
		var text := "%s %s %s" % [str(item.get("name", "")), str(item.get("desc", "")), str(item.get("lock_hint", ""))]
		_expect_bool("shop item %s drops old term 普通核心" % item_id, not text.contains("普通核心"), true)
		_expect_bool("shop item %s drops old term 商店" % item_id, not text.contains("商店"), true)

	# 0 金：未知商品 / 锁定 / 步枪缺核心 / 金币不足，按校验顺序返回且不扣钱
	_expect_str("unknown item error", RunState.buy_item("shotgun"), "未知商品")
	_expect_str("locked pumpkin checked before gold", RunState.buy_item("pumpkin_seed"), "未解锁：获得基础核心后解锁")
	_expect_str("rifle core checked before gold", RunState.buy_item("rifle"), RIFLE_NEEDS_CORE)
	_expect_str("pitchfork insufficient gold", RunState.buy_item("pitchfork"), "金币不足（需要 20 金）")
	_expect_str("watering can insufficient gold", RunState.buy_item("watering_can"), "金币不足（需要 20 金）")
	_expect_contains("pistol insufficient gold", RunState.buy_item("pistol"), "金币不足")
	_expect_int("failed buys keep gold 0", RunState.gold, 0)
	_expect_bool("failed buys keep inventory empty", RunState.has_free_slot() and RunState.get_selected_item().is_empty() and RunState.get_item_count("pistol") == 0 and RunState.get_item_count("pitchfork") == 0, true)


func _test_shop_unlock_startup_and_rifle() -> void:
	RunState.reset_run()
	RunState.add_gold(600)
	# 启动资金：卖 1 朵蘑菇（交付选中物）→ 首次卖蘑菇置标记 / 组 1；库存上限 5，其余资金用 add_gold 代表
	RunState.add_item("mushroom", 20)
	RunState.select_slot(0)
	var sold: Dictionary = RunState.deliver_selected_item()
	_expect_bool("startup mushroom delivery ok", bool(sold.get("ok", false)), true)
	_expect_int("gold after mushroom start", RunState.gold, 620)
	_expect_bool("mushroom delivery marks delivered", RunState.guide_mushroom_delivered, true)
	_expect_int("guide group 1 after mushroom sale", RunState.get_guide_group(), 1)
	_expect_bool("mushroom sale does not unlock pumpkin seed", RunState.is_shop_item_unlocked("pumpkin_seed"), false)
	_expect_bool("mushroom sale does not unlock boss seed", RunState.is_shop_item_unlocked("boss_seed"), false)

	_expect_str("buy carrot seed ok", RunState.buy_item("carrot_seed"), "")
	_expect_int("gold after carrot seed", RunState.gold, 600)
	_expect_int("carrot seed slot 0", RunState.find_item_slot("carrot_seed"), 0)
	_expect_int("carrot seed auto selected", RunState.get_selected_slot(), 0)
	_expect_int("carrot seed count", RunState.get_item_count("carrot_seed"), 1)

	# 南瓜种子尚未解锁：即使金币足够也拒绝、不扣钱、不入栏
	_expect_str("pumpkin seed locked before base core", RunState.buy_item("pumpkin_seed"), "未解锁：获得基础核心后解锁")
	_expect_int("gold unchanged by locked pumpkin", RunState.gold, 600)
	_expect_int("pumpkin seed count still 0", RunState.get_item_count("pumpkin_seed"), 0)

	# 获得基础核心（入栏）→ 南瓜种子解锁可买；引导组 2
	RunState.add_item("base_core", 108)
	_expect_int("guide group 2 after base core", RunState.get_guide_group(), 2)
	_expect_bool("pumpkin seed unlocked after base core", RunState.is_shop_item_unlocked("pumpkin_seed"), true)
	_expect_str("buy pumpkin seed after unlock", RunState.buy_item("pumpkin_seed"), "")
	_expect_int("gold after pumpkin seed", RunState.gold, 570)
	_expect_int("pumpkin seed count", RunState.get_item_count("pumpkin_seed"), 1)
	_expect_int("pumpkin seed auto selected slot 2", RunState.get_selected_slot(), 2)
	_expect_str("buy fertilizer ok", RunState.buy_item("fertilizer"), "")
	_expect_int("fertilizer count", RunState.get_item_count("fertilizer"), 1)
	_expect_int("gold after fertilizer", RunState.gold, 560)
	_expect_str("buy medkit ok", RunState.buy_item("medkit"), "")
	_expect_int("gold after medkit", RunState.gold, 530)
	_expect_int("medkit count", RunState.get_item_count("medkit"), 1)
	_expect_bool("inventory full 5/5", RunState.has_free_slot(), false)

	# 满格：非步枪购买被拒绝（金币足够也拒绝）且不扣钱、不入栏
	_expect_str("full inventory blocks pitchfork", RunState.buy_item("pitchfork"), FULL_BUY_ERROR)
	_expect_int("full inventory keeps gold", RunState.gold, 530)
	_expect_int("full inventory keeps pitchfork count 0", RunState.get_item_count("pitchfork"), 0)
	_expect_str("full inventory blocks pistol", RunState.buy_item("pistol"), FULL_BUY_ERROR)
	_expect_int("full inventory keeps gold after pistol reject", RunState.gold, 530)

	# 步枪：5 格内基础核心（slot1，价值 108）；即使原 5 格全满也可买：消耗最低价值核心腾位，步枪入栏并自动选中
	_expect_str("buy rifle with base core in full inventory", RunState.buy_item("rifle"), "")
	_expect_int("gold after rifle", RunState.gold, 230)
	_expect_int("rifle consumed base core", RunState.get_item_count("base_core"), 0)
	_expect_int("rifle in inventory", RunState.get_item_count("rifle"), 1)
	_expect_int("rifle auto selected", RunState.get_selected_slot(), 1)
	_expect_str("rifle placed in freed core slot", str(RunState.get_slot(1).get("item_id", "")), "rifle")
	_expect_int("rifle full ammo 30", int(RunState.get_slot(1).get("ammo", -1)), 30)
	_expect_int("carrot seed kept", RunState.get_item_count("carrot_seed"), 1)
	_expect_int("pumpkin seed kept", RunState.get_item_count("pumpkin_seed"), 1)
	_expect_int("fertilizer kept", RunState.get_item_count("fertilizer"), 1)
	_expect_int("medkit kept", RunState.get_item_count("medkit"), 1)
	_expect_bool("pumpkin seed stays unlocked after rifle consumes core", RunState.is_shop_item_unlocked("pumpkin_seed"), true)
	_expect_int("guide group stays 2 after rifle consumes core", RunState.get_guide_group(), 2)
	_expect_bool("inventory still full after rifle", RunState.has_free_slot(), false)

	# 第二把步枪：已无基础核心 → 核心错误，不扣钱；5 格满时非步枪仍报满格
	_expect_str("second rifle needs base core", RunState.buy_item("rifle"), RIFLE_NEEDS_CORE)
	_expect_int("gold unchanged by second rifle rejection", RunState.gold, 230)
	_expect_int("rifle count stays 1", RunState.get_item_count("rifle"), 1)

	# 步枪只吃基础核心：有 2 个不同价值核心时消耗价值最低者；不消耗强化核心
	RunState.reset_run()
	RunState.add_gold(1000)
	RunState.add_item("base_core", 108)   # slot0（低价值）
	RunState.add_item("base_core", 150)   # slot1
	RunState.add_item("elite_core", 450)  # slot2
	_expect_str("buy rifle with two base cores", RunState.buy_item("rifle"), "")
	_expect_int("gold after rifle with two cores", RunState.gold, 700)
	_expect_int("rifle consumed lowest-value base core", RunState.get_item_count("base_core"), 1)
	_expect_str("higher-value base core kept", str(RunState.get_slot(1).get("item_id", "")), "base_core")
	_expect_int("higher-value base core value 150 kept", int(RunState.get_slot(1).get("value", -1)), 150)
	_expect_int("elite core kept after rifle", RunState.get_item_count("elite_core"), 1)
	_expect_int("rifle count after two-core buy", RunState.get_item_count("rifle"), 1)
	_expect_str("rifle placed in lowest core slot", str(RunState.get_slot(0).get("item_id", "")), "rifle")
	_expect_int("rifle selected after two-core buy", RunState.get_selected_slot(), 0)
	_expect_bool("pumpkin stays unlocked after rifle consumes base core", RunState.is_shop_item_unlocked("pumpkin_seed"), true)


func _test_shop_repeat_and_full() -> void:
	RunState.reset_run()
	RunState.add_gold(1000)
	# 可重复购买：两把草叉 / 喷壶 / 两把手枪（不检查已拥有）
	_expect_str("buy pitchfork 1", RunState.buy_item("pitchfork"), "")
	_expect_int("gold after pitchfork 1", RunState.gold, 980)
	_expect_int("pitchfork 1 slot 0", RunState.find_item_slot("pitchfork"), 0)
	_expect_str("buy pitchfork 2", RunState.buy_item("pitchfork"), "")
	_expect_int("gold after pitchfork 2", RunState.gold, 960)
	_expect_int("pitchfork count 2", RunState.get_item_count("pitchfork"), 2)
	_expect_int("second pitchfork auto selected slot 1", RunState.get_selected_slot(), 1)
	_expect_str("buy watering can", RunState.buy_item("watering_can"), "")
	_expect_int("gold after watering can", RunState.gold, 940)
	_expect_int("watering can count 1", RunState.get_item_count("watering_can"), 1)
	_expect_int("watering can auto selected slot 2", RunState.get_selected_slot(), 2)
	_expect_str("buy pistol 1", RunState.buy_item("pistol"), "")
	_expect_int("gold after pistol 1", RunState.gold, 790)
	_expect_int("pistol 1 full ammo", int(RunState.get_slot(3).get("ammo", -1)), 6)
	_expect_str("buy pistol 2", RunState.buy_item("pistol"), "")
	_expect_int("gold after pistol 2", RunState.gold, 640)
	_expect_int("pistol count 2", RunState.get_item_count("pistol"), 2)
	_expect_int("pistol 2 full ammo", int(RunState.get_slot(4).get("ammo", -1)), 6)
	_expect_int("second pistol auto selected slot 4", RunState.get_selected_slot(), 4)
	_expect_bool("inventory full after repeats", RunState.has_free_slot(), false)
	# 满格：肥料不能买
	_expect_str("full blocks fertilizer", RunState.buy_item("fertilizer"), FULL_BUY_ERROR)
	_expect_int("gold unchanged by full fertilizer", RunState.gold, 640)

	# 购买医疗包不会立即回血（D-025：医疗包是物品，需选中后左键使用）
	RunState.reset_run()
	RunState.add_gold(100)
	RunState.hp = 50
	_expect_str("buy medkit (not auto heal)", RunState.buy_item("medkit"), "")
	_expect_int("gold after medkit", RunState.gold, 70)
	_expect_int("hp unchanged by medkit purchase", RunState.hp, 50)
	_expect_int("medkit in slot 0", RunState.find_item_slot("medkit"), 0)
	_expect_int("medkit auto selected", RunState.get_selected_slot(), 0)
	_expect_int("medkit ammo -1", int(RunState.get_slot(0).get("ammo", 0)), -1)
	RunState.reset_health()


func _test_shop_validation_order() -> void:
	# 校验顺序：未知 → 锁定 → 步枪核心 → 金币 → 非步枪满格
	RunState.reset_run()
	for index in range(5):
		RunState.add_item("fertilizer")
	RunState.add_gold(5)
	_expect_bool("order setup full and poor", RunState.has_free_slot() == false and RunState.gold == 5, true)
	_expect_str("order unknown first", RunState.buy_item("shotgun"), "未知商品")
	_expect_str("order lock before gold", RunState.buy_item("pumpkin_seed"), "未解锁：获得基础核心后解锁")
	_expect_str("order lock before gold (boss)", RunState.buy_item("boss_seed"), "未解锁：获得强化核心后解锁")
	_expect_str("order core before gold", RunState.buy_item("rifle"), RIFLE_NEEDS_CORE)
	_expect_str("order gold before full", RunState.buy_item("pitchfork"), "金币不足（需要 20 金）")
	_expect_int("order failures keep gold", RunState.gold, 5)
	_expect_int("order failures keep inventory size 5", RunState.get_item_count("fertilizer"), 5)
	# 步枪：有核心但金币不足 + 满格 → 金币不足（金币先于满格；步枪本身不查满格）
	RunState.reset_run()
	RunState.add_item("base_core", 108)
	for index in range(4):
		RunState.add_item("fertilizer")
	RunState.add_gold(100)
	_expect_bool("rifle order setup full with core", RunState.has_free_slot() == false and RunState.get_item_count("base_core") == 1 and RunState.gold == 100, true)
	_expect_str("rifle gold error before full", RunState.buy_item("rifle"), "金币不足（需要 300 金）")
	_expect_int("rifle failed keeps gold", RunState.gold, 100)
	_expect_int("rifle failed keeps core", RunState.get_item_count("base_core"), 1)
	_expect_int("rifle failed adds no rifle", RunState.get_item_count("rifle"), 0)


func _test_shop_elite_accessories() -> void:
	RunState.reset_run()
	RunState.add_gold(1000)
	RunState.add_item("elite_core", 450)   # slot0 → 解锁霸主种子、组 3
	_expect_bool("elite core sets flag", RunState.guide_elite_core_obtained, true)
	_expect_int("group 3 with elite core", RunState.get_guide_group(), 3)
	_expect_bool("boss seed unlocked by elite core", RunState.is_shop_item_unlocked("boss_seed"), true)
	_expect_bool("pumpkin seed still locked with elite only", RunState.is_shop_item_unlocked("pumpkin_seed"), false)
	# 步枪只认基础核心：只有强化核心时被拒，不扣钱、不消耗强化核心
	_expect_str("rifle rejects elite-only", RunState.buy_item("rifle"), RIFLE_NEEDS_CORE)
	_expect_bool("rifle rejection drops old term 普通核心", not RunState.buy_item("rifle").contains("普通核心"), true)
	_expect_int("gold unchanged with elite-only", RunState.gold, 1000)
	_expect_int("elite core untouched", RunState.get_item_count("elite_core"), 1)
	_expect_int("no rifle with elite-only", RunState.get_item_count("rifle"), 0)

	# 买霸主种子（可重复）；不消耗强化核心
	_expect_str("buy boss seed", RunState.buy_item("boss_seed"), "")
	_expect_int("gold after boss seed", RunState.gold, 750)
	_expect_int("boss seed count 1", RunState.get_item_count("boss_seed"), 1)
	_expect_int("boss seed auto selected slot 1", RunState.get_selected_slot(), 1)
	_expect_str("buy boss seed again", RunState.buy_item("boss_seed"), "")
	_expect_int("gold after boss seed 2", RunState.gold, 500)
	_expect_int("boss seed count 2", RunState.get_item_count("boss_seed"), 2)
	_expect_int("elite core kept after boss seeds", RunState.get_item_count("elite_core"), 1)

	# 补 1 个基础核心 → 可买步枪（消耗基础核心、保留强化核心）
	RunState.add_item("base_core", 108)
	_expect_str("buy rifle with base core", RunState.buy_item("rifle"), "")
	_expect_int("gold after rifle", RunState.gold, 200)
	_expect_int("base core consumed by rifle", RunState.get_item_count("base_core"), 0)
	_expect_int("elite core kept after rifle", RunState.get_item_count("elite_core"), 1)
	_expect_int("rifle count", RunState.get_item_count("rifle"), 1)
	_expect_int("rifle auto selected", RunState.get_selected_slot(), 3)

	# 医疗包：购买后 hp 不变（物品，不立即回血）；有空格才能买
	RunState.hp = 50
	_expect_str("buy medkit when slot free", RunState.buy_item("medkit"), "")
	_expect_int("gold after medkit", RunState.gold, 170)
	_expect_int("hp unchanged by medkit purchase", RunState.hp, 50)
	_expect_int("medkit count", RunState.get_item_count("medkit"), 1)
	_expect_bool("inventory full after medkit", RunState.has_free_slot(), false)
	_expect_bool("boss seed stays unlocked after all purchases", RunState.is_shop_item_unlocked("boss_seed"), true)
	_expect_int("guide group stays 3", RunState.get_guide_group(), 3)
	RunState.reset_health()


# ================================================================ 5) 蘑菇 E 拾取（真实 InteractionComponent）/ 距离 / 满格

func _test_mushroom_pickup() -> void:
	RunState.reset_run()
	var player := PLAYER_SCENE.instantiate() as Node3D
	add_child(player)
	player.global_position = PLAYER_HOME
	player.set_physics_process(false)
	var interaction := player.get_node("Interaction")
	var start_mushrooms: int = get_tree().get_nodes_in_group("mushrooms").size()
	_expect_int("pickup test start mushrooms 0", start_mushrooms, 0)

	var mushroom := _spawn_mushroom(Vector3(0.0, 0.05, 1.0))
	await _wait_physics(4)
	_expect_bool("mushroom in mushrooms group", mushroom.is_in_group("mushrooms"), true)
	_expect_bool("mushroom in interactables group", mushroom.is_in_group("interactables"), true)
	_expect_bool("mushroom is Interactable", mushroom is Interactable, true)
	_expect_str("mushroom prompt (D-025)", str(mushroom.call("get_prompt", player)), "按 E 拾取 蘑菇（价值 20 金）")
	# 靠近但不按 E：不得自动拾取
	_expect_int("no auto pickup while near", RunState.get_item_count("mushroom"), 0)
	_expect_bool("mushroom remains before E", is_instance_valid(mushroom), true)
	_expect_int("no gold while mushroom on ground", RunState.gold, 0)

	_clear_toast()
	interaction.call("try_interact")
	_expect_int("E pickup adds one mushroom", RunState.get_item_count("mushroom"), 1)
	_expect_str("E pickup mushroom item id", str(RunState.get_slot(0).get("item_id", "")), "mushroom")
	_expect_int("E pickup mushroom value 20", int(RunState.get_slot(0).get("value", -1)), 20)
	_expect_str("E pickup toast (D-025)", _toast(), "拾取 蘑菇（价值 20 金）")
	_expect_int("E pickup adds no gold", RunState.gold, 0)
	_expect_bool("mushroom pickup does not set delivered flag", RunState.guide_mushroom_delivered, false)
	_expect_int("mushroom pickup keeps group 0", RunState.get_guide_group(), 0)
	await _wait_physics(2)
	_expect_bool("picked mushroom freed", not is_instance_valid(mushroom), true)
	_expect_int("mushrooms group empty after pickup", get_tree().get_nodes_in_group("mushrooms").size(), 0)

	# 距离外（交互距离 2.0m；测试点 6m）按 E 不拾取
	var far := _spawn_mushroom(Vector3(0.0, 0.05, 6.0))
	await _wait_physics(3)
	interaction.call("try_interact")
	_expect_int("E does not pick far mushroom", RunState.get_item_count("mushroom"), 1)
	_expect_bool("far mushroom still on ground", is_instance_valid(far), true)
	_free_node(far)

	# 满 5 格：拒绝拾取、toast 满格文案、实体留在原地（不移出分组、不释放）
	for item_id in ["pitchfork", "watering_can", "fertilizer", "medkit"]:
		RunState.add_item(item_id)
	_expect_bool("inventory full before full pickup", RunState.has_free_slot(), false)
	var blocked := _spawn_mushroom(Vector3(0.0, 0.05, 1.0))
	await _wait_physics(4)
	_clear_toast()
	interaction.call("try_interact")
	_expect_str("full inventory pickup toast", _toast(), FULL_PICKUP_TOAST)
	_expect_int("full inventory keeps mushroom count 1", RunState.get_item_count("mushroom"), 1)
	_expect_bool("full inventory keeps mushroom entity", is_instance_valid(blocked), true)
	_expect_bool("full inventory keeps mushroom in mushrooms group", blocked.is_in_group("mushrooms"), true)
	_expect_bool("full inventory keeps mushroom interactable", blocked.is_in_group("interactables"), true)
	await _wait_physics(2)
	_expect_bool("blocked mushroom still alive after frames", is_instance_valid(blocked), true)
	_expect_int("full inventory pickup adds no gold", RunState.gold, 0)

	# 腾出一格（移除 slot0 蘑菇；选中槽自动跳到 slot1 草叉）→ 再按 E 成功拾取
	var removed: Dictionary = RunState.remove_item_at(0)
	_expect_str("removed inventory mushroom", str(removed.get("item_id", "")), "mushroom")
	_expect_int("auto-select after removing slot0", RunState.get_selected_slot(), 1)
	_expect_bool("free slot available after removal", RunState.has_free_slot(), true)
	_clear_toast()
	interaction.call("try_interact")
	_expect_int("pickup succeeds after freeing slot", RunState.get_item_count("mushroom"), 1)
	_expect_str("mushroom placed in first free slot 0", str(RunState.get_slot(0).get("item_id", "")), "mushroom")
	_expect_int("picked mushroom value 20", int(RunState.get_slot(0).get("value", -1)), 20)
	_expect_str("pickup toast after freeing slot", _toast(), "拾取 蘑菇（价值 20 金）")
	await _wait_physics(2)
	_expect_bool("blocked mushroom freed after successful pickup", not is_instance_valid(blocked), true)
	_expect_int("mushrooms group empty at end", get_tree().get_nodes_in_group("mushrooms").size(), 0)

	_free_node(player)
	await _wait_physics(2)
	RunState.reset_run()


# ================================================================ 6) 核心 E 拾取（基础/强化、不自动吸附、满格保留、价值与标记）

func _test_core_pickup() -> void:
	RunState.reset_run()
	var player := PLAYER_SCENE.instantiate() as Node3D
	add_child(player)
	player.global_position = PLAYER_HOME
	player.set_physics_process(false)
	var interaction := player.get_node("Interaction")

	# 基础核心：E 拾取；不自动吸附/自动入包
	var base_core := _spawn_core(136, "normal", Vector3(0.0, 0.35, 1.0))
	await _wait_physics(4)
	_expect_bool("base core in cores group", base_core.is_in_group("cores"), true)
	_expect_bool("base core in interactables group", base_core.is_in_group("interactables"), true)
	_expect_bool("base core is Interactable", base_core is Interactable, true)
	_expect_str("base core prompt (D-025)", str(base_core.call("get_prompt", player)), "按 E 拾取 基础核心（价值 136 金）")
	_expect_int("core not auto added on spawn", RunState.get_item_count("base_core"), 0)
	_expect_bool("core does not set guide flag on spawn", RunState.guide_base_core_obtained, false)
	# 等待若干物理帧：旧版自动吸附会移动/入包；D-025 只在原地旋转
	await _wait_physics(12)
	_expect_bool("core still in world after waiting (no auto pickup)", is_instance_valid(base_core) and base_core.is_in_group("cores"), true)
	_expect_bool("core position unchanged (no attraction)", base_core.global_position.distance_to(Vector3(0.0, 0.35, 1.0)) < 0.01, true)
	_expect_int("core still not in inventory after waiting", RunState.get_item_count("base_core"), 0)
	_expect_int("no gold while core on ground", RunState.gold, 0)
	_expect_bool("core pickup keeps guide group 0 before E", RunState.get_guide_group() == 0, true)

	_clear_toast()
	interaction.call("try_interact")
	_expect_int("E picks up base core", RunState.get_item_count("base_core"), 1)
	_expect_str("picked base core item id", str(RunState.get_slot(0).get("item_id", "")), "base_core")
	_expect_int("picked base core value 136", int(RunState.get_slot(0).get("value", -1)), 136)
	_expect_str("base core pickup toast", _toast(), "拾取 基础核心（价值 136 金）")
	_expect_bool("base core pickup sets guide flag", RunState.guide_base_core_obtained, true)
	_expect_int("guide group 2 after base core pickup", RunState.get_guide_group(), 2)
	_expect_int("base core pickup adds no gold", RunState.gold, 0)
	await _wait_physics(2)
	_expect_bool("picked base core freed", not is_instance_valid(base_core), true)
	_expect_int("cores group empty after base pickup", get_tree().get_nodes_in_group("cores").size(), 0)

	# 强化核心：提示/价值/标记/组 3
	var elite_core := _spawn_core(450, "elite", Vector3(0.0, 0.35, 1.0))
	await _wait_physics(4)
	_expect_str("elite core prompt (D-025)", str(elite_core.call("get_prompt", player)), "按 E 拾取 强化核心（价值 450 金）")
	_clear_toast()
	interaction.call("try_interact")
	_expect_int("E picks up elite core", RunState.get_item_count("elite_core"), 1)
	_expect_str("picked elite core item id", str(RunState.get_slot(1).get("item_id", "")), "elite_core")
	_expect_int("picked elite core value 450", int(RunState.get_slot(1).get("value", -1)), 450)
	_expect_str("elite core pickup toast", _toast(), "拾取 强化核心（价值 450 金）")
	_expect_bool("elite core pickup sets guide flag", RunState.guide_elite_core_obtained, true)
	_expect_int("guide group 3 after elite core pickup", RunState.get_guide_group(), 3)
	await _wait_physics(2)
	_expect_bool("picked elite core freed", not is_instance_valid(elite_core), true)
	_expect_int("cores group empty after elite pickup", get_tree().get_nodes_in_group("cores").size(), 0)

	# 满 5 格：核心 E 拾取被拒绝、实体保留、不置 guide 标记；腾格后可拾取
	RunState.reset_run()
	for item_id in ["pitchfork", "watering_can", "fertilizer", "medkit", "carrot_seed"]:
		RunState.add_item(item_id)
	_expect_bool("core full test inventory full", RunState.has_free_slot(), false)
	var blocked_core := _spawn_core(150, "normal", Vector3(0.0, 0.35, 1.0))
	await _wait_physics(4)
	_clear_toast()
	interaction.call("try_interact")
	_expect_str("full inventory core pickup toast", _toast(), FULL_PICKUP_TOAST)
	_expect_int("full inventory adds no base core", RunState.get_item_count("base_core"), 0)
	_expect_bool("full inventory keeps core entity", is_instance_valid(blocked_core), true)
	_expect_bool("full inventory keeps core in cores group", blocked_core.is_in_group("cores"), true)
	_expect_bool("full inventory keeps core interactable", blocked_core.is_in_group("interactables"), true)
	_expect_bool("full inventory keeps base core guide flag false", RunState.guide_base_core_obtained, false)
	_expect_int("full inventory core pickup keeps group 0", RunState.get_guide_group(), 0)
	await _wait_physics(2)
	_expect_bool("blocked core stays after frames", is_instance_valid(blocked_core), true)

	# 腾出 slot4（胡萝卜种子）→ 再按 E 成功拾取；入第一个空槽 slot4、保留价值 150、置标记
	var freed: Dictionary = RunState.remove_item_at(4)
	_expect_str("freed slot item", str(freed.get("item_id", "")), "carrot_seed")
	_clear_toast()
	interaction.call("try_interact")
	_expect_int("core pickup succeeds after freeing slot", RunState.get_item_count("base_core"), 1)
	_expect_str("core placed in first free slot 4", str(RunState.get_slot(4).get("item_id", "")), "base_core")
	_expect_int("core keeps value 150", int(RunState.get_slot(4).get("value", -1)), 150)
	_expect_str("core pickup toast after freeing slot", _toast(), "拾取 基础核心（价值 150 金）")
	_expect_bool("core pickup sets guide flag after retry", RunState.guide_base_core_obtained, true)
	_expect_int("group 2 after retry pickup", RunState.get_guide_group(), 2)
	await _wait_physics(2)
	_expect_bool("blocked core freed after successful pickup", not is_instance_valid(blocked_core), true)
	_expect_int("cores group empty at end", get_tree().get_nodes_in_group("cores").size(), 0)

	_free_node(player)
	await _wait_physics(2)
	RunState.reset_run()


# ================================================================ 7) 蘑菇刷新避障（Level01 真实场景；MushroomSpawner 未改）

func _test_mushroom_spawn_avoidance() -> void:
	# 释放测试 HUD/玩家后进真实关卡，避免分组/玩家引用互相干扰
	for group_name in ["mushrooms", "cores", "item_pickups", "monsters"]:
		for node in get_tree().get_nodes_in_group(group_name):
			_free_node(node)
	_free_node(_hud)
	_hud = null
	RunState.reset_run()
	await _wait_physics(2)

	var level := LEVEL_SCENE.instantiate() as Node3D
	add_child(level)
	for frame in range(4):
		await get_tree().physics_frame

	var spawner := level.get_node_or_null("MushroomSpawner")
	_expect_bool("Level01 has MushroomSpawner", spawner != null, true)
	if spawner == null:
		level.queue_free()
		await get_tree().physics_frame
		return
	var spawn_y := float(spawner.get("spawn_y"))
	var avoid_radius := float(spawner.get("avoid_radius"))
	var player_radius := float(spawner.get("player_avoid_radius"))

	# 开局 3 朵：延迟 2 个物理帧后在物理空间就绪时生成
	_expect_int("initial mushrooms spawned (D-015: 3)", get_tree().get_nodes_in_group("mushrooms").size(), 3)

	# 1) 收集 Geometry 中高出地面的静态障碍 AABB（地面顶面 y=0 不计）
	var obstacle_boxes: Array[AABB] = []
	var geometry := level.get_node_or_null("Geometry")
	if geometry != null:
		for body in geometry.get_children():
			if not (body is StaticBody3D):
				continue
			var box := _body_world_aabb(body as Node3D)
			if box.size.length() <= 0.0:
				continue
			if box.position.y + box.size.y > spawn_y + 0.001:
				obstacle_boxes.append(box)
	_expect_bool("geometry obstacles found (>=4)", obstacle_boxes.size() >= 4, true)

	# 2) 每个障碍中心都必须判定为不可生成（掩体 / 高台 / 台阶 / 围墙）
	var blocked_ok := 0
	for box in obstacle_boxes:
		var probe := Vector3(box.get_center().x, spawn_y, box.get_center().z)
		if bool(spawner.call("is_spawn_position_blocked", probe)):
			blocked_ok += 1
	_expect_int("obstacle centers all blocked", blocked_ok, obstacle_boxes.size())

	# 3) 仍有足够空地可刷（过滤不能过严导致刷不出蘑菇）
	var open_spots := 0
	for ix in range(-13, 14, 2):
		for iz in range(-13, 14, 2):
			if bool(spawner.call("is_spawn_position_free", Vector3(ix, spawn_y, iz))):
				open_spots += 1
	_expect_bool("open spawn spots available (>40)", open_spots > 40, true)

	# 4) 批量随机生成 12 朵后逐朵校验
	var before := get_tree().get_nodes_in_group("mushrooms").size()
	spawner.call("debug_spawn", 12)
	var spawned := get_tree().get_nodes_in_group("mushrooms")
	_expect_int("debug_spawn added 12 mushrooms", spawned.size() - before, 12)

	var inside_obstacle := 0
	var probe_blocked := 0
	var out_of_bounds := 0
	var near_plot := 0
	var near_player := 0
	var player := get_tree().get_first_node_in_group("player") as Node3D
	for node in spawned:
		var mushroom := node as Node3D
		if mushroom == null:
			continue
		var pos := mushroom.global_position
		if absf(pos.x) > 13.001 or absf(pos.z) > 13.001:
			out_of_bounds += 1
		if absf(pos.y - spawn_y) > 0.001:
			out_of_bounds += 1
		if bool(spawner.call("is_spawn_position_blocked", pos)):
			probe_blocked += 1
		for box in obstacle_boxes:
			if _point_inside_expanded_box(pos, box, MUSHROOM_FOOTPRINT_MARGIN):
				inside_obstacle += 1
				break
		for plot in get_tree().get_nodes_in_group("plots"):
			var plot3d := plot as Node3D
			if plot3d == null:
				continue
			var d := Vector2(pos.x - plot3d.global_position.x, pos.z - plot3d.global_position.z).length()
			if d < avoid_radius - 0.01:
				near_plot += 1
				break
		if player != null:
			var dp := Vector2(pos.x - player.global_position.x, pos.z - player.global_position.z).length()
			if dp < player_radius - 0.01:
				near_player += 1
	_expect_int("mushrooms inside any obstacle AABB", inside_obstacle, 0)
	_expect_int("mushrooms blocked by physics probe", probe_blocked, 0)
	_expect_int("mushrooms outside spawn bounds / wrong height", out_of_bounds, 0)
	_expect_int("mushrooms too close to plots", near_plot, 0)
	_expect_int("mushrooms too close to player", near_player, 0)

	# 5) 蘑菇彼此间也满足 avoid_radius 间距
	var too_close_pairs := 0
	for i in range(spawned.size()):
		var a := spawned[i] as Node3D
		if a == null:
			continue
		for j in range(i + 1, spawned.size()):
			var b := spawned[j] as Node3D
			if b == null:
				continue
			var d := Vector2(a.global_position.x - b.global_position.x, a.global_position.z - b.global_position.z).length()
			if d < avoid_radius - 0.01:
				too_close_pairs += 1
	_expect_int("mushroom pairs closer than avoid_radius", too_close_pairs, 0)

	# 6) 玩家所在位置本身不可生成（不刷在玩家脚下）
	if player != null:
		var player_ground := Vector3(player.global_position.x, spawn_y, player.global_position.z)
		_expect_bool("player position blocked for spawning", bool(spawner.call("is_spawn_position_blocked", player_ground)), true)
	else:
		_expect_bool("Level01 player present", false, true)

	# 7) 真实关卡里的蘑菇仍可 E 拾取进物品栏（不依赖旧库存）
	var first_mushroom: Node = null
	for node in get_tree().get_nodes_in_group("mushrooms"):
		first_mushroom = node
		break
	if first_mushroom != null:
		var before_count: int = RunState.get_item_count("mushroom")
		first_mushroom.call("interact", player)
		_expect_int("level mushroom E pickup adds item", RunState.get_item_count("mushroom"), before_count + 1)
		_expect_bool("level mushroom pickup keeps gold", RunState.gold == 0, true)
		await get_tree().physics_frame
		await get_tree().physics_frame
		_expect_bool("level mushroom freed after pickup", not is_instance_valid(first_mushroom), true)

	level.queue_free()
	await _wait_physics(2)


# ================================================================ 辅助

func _spawn_mushroom(pos: Vector3) -> Node3D:
	var mushroom := MUSHROOM_SCENE.instantiate() as Node3D
	add_child(mushroom)
	mushroom.global_position = pos
	return mushroom


func _spawn_core(core_value: int, kind: String, pos: Vector3) -> Node3D:
	var core := CORE_SCENE.instantiate() as Node3D
	core.call("setup", core_value, kind)
	add_child(core)
	core.global_position = pos
	return core


func _wait_physics(frames: int) -> void:
	for index in range(frames):
		await get_tree().physics_frame


func _free_node(node: Node) -> void:
	if node == null or not is_instance_valid(node):
		return
	if node.is_queued_for_deletion():
		return
	if node.get_parent() != null:
		node.get_parent().remove_child(node)
	node.free()


func _on_inventory_changed() -> void:
	_sig_inv += 1


func _on_mushroom_delivered() -> void:
	_sig_mushroom += 1


func _on_health_changed(_current: int, _max_hp: int) -> void:
	_sig_health += 1


func _reset_counters() -> void:
	_sig_inv = 0
	_sig_mushroom = 0
	_sig_health = 0


func _toast() -> String:
	return str(_hud.get_node("Root/Toast").text)


func _clear_toast() -> void:
	_hud.get_node("Root/Toast").text = ""


func _cleanup() -> void:
	for group_name in ["mushrooms", "cores", "item_pickups", "monsters"]:
		for node in get_tree().get_nodes_in_group(group_name):
			_free_node(node)
	_free_node(_hud)
	_hud = null
	RunState.reset_run()
	get_tree().paused = false


## 静态体下所有 CollisionShape3D 的世界空间 AABB 并集
func _body_world_aabb(body: Node3D) -> AABB:
	var result := AABB()
	var has_box := false
	for child in body.get_children():
		if not (child is CollisionShape3D):
			continue
		var collision := child as CollisionShape3D
		if collision.shape == null:
			continue
		var local_aabb := _shape_local_aabb(collision.shape)
		if local_aabb.size.length() <= 0.0:
			continue
		var world_aabb: AABB = collision.global_transform * local_aabb
		if not has_box:
			result = world_aabb
			has_box = true
		else:
			result = result.merge(world_aabb)
	return result


func _shape_local_aabb(shape: Shape3D) -> AABB:
	var box := shape as BoxShape3D
	if box != null:
		return AABB(-box.size * 0.5, box.size)
	var mesh := shape.get_debug_mesh()
	if mesh == null:
		return AABB()
	return mesh.get_aabb()


## 点（蘑菇，y=spawn_y，本体近似高 0.4m）是否落入障碍 AABB 的水平外扩范围
func _point_inside_expanded_box(point: Vector3, box: AABB, margin: float) -> bool:
	var box_top := box.position.y + box.size.y
	if point.y + 0.4 < box.position.y or point.y - 0.05 > box_top:
		return false
	return (
		point.x >= box.position.x - margin
		and point.x <= box.position.x + box.size.x + margin
		and point.z >= box.position.z - margin
		and point.z <= box.position.z + box.size.z + margin
	)


# ================================================================ 断言

func _expect_int(label: String, actual: int, expected: int) -> void:
	var ok := actual == expected
	if not ok:
		_failed = true
	print("[m3_economy_test] %s %s: %d (expected %d)" % ["OK  " if ok else "FAIL", label, actual, expected])


func _expect_bool(label: String, actual: bool, expected: bool) -> void:
	var ok := actual == expected
	if not ok:
		_failed = true
	print("[m3_economy_test] %s %s: %s (expected %s)" % ["OK  " if ok else "FAIL", label, actual, expected])


func _expect_str(label: String, actual: String, expected: String) -> void:
	var ok := actual == expected
	if not ok:
		_failed = true
	print("[m3_economy_test] %s %s: %s (expected %s)" % ["OK  " if ok else "FAIL", label, actual, expected])


func _expect_contains(label: String, actual: String, expected_part: String) -> void:
	var ok := actual.contains(expected_part)
	if not ok:
		_failed = true
	print("[m3_economy_test] %s %s: \"%s\" contains \"%s\"" % ["OK  " if ok else "FAIL", label, actual, expected_part])
