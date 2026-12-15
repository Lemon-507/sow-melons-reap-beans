extends Node
## D-025/D-026 物品栏核心测试（D-025 整体重写；D-026 适配 15 个 item_id 与霸主核心）
##
## 新规则（D-025）：5 格实体物品栏、无背包、所有物品占 1 格不堆叠；1-5 选格（空槽可选）、E 交互/拾取、
## 左键使用当前选中物品、Q 丢弃、F 在阿豆旁直接交付；Tab 与 InventoryPanel 已删除。
##
## 运行（唯一日志名，避免与他人冲突）：
##   $env:APPDATA = (Join-Path (Get-Location) '.engine_data')
##   godot.exe --headless --path . --quit-after 1200 --scene res://Tests/m5_inventory_test.tscn --log-file logs/owner_inventory.log
##
## 覆盖（8 大块）：
## 1) 5 格模型/初始/空槽可选/1-5 选格/自动选槽（右侧循环、全空停留）/不堆叠/信号/核心 guide 标记/默认值/复制语义；
## 2) 商店 SHOP_ITEMS 9 项逐字 + 全部购买规则（基础购买/可重复/满格/锁定/金币不足/步枪最低价值核心/原满格可买/
##    校验顺序/不检查已拥有/重置重锁/HUD 暂停中购买即时刷新）；
## 3) 蘑菇 / CorePickup / ItemPickup 的 E 拾取、无自动吸附、满格保留、价值/弹药保留、提示/toast 逐字、
##    MushroomSpawner 避障保留；
## 4) 收获物品化（胡萝卜 45、南瓜品质价 82/90、不立即加金币、满格拒绝且作物保持、混种不可收获、E 不只种植、
##    收获物 F 可交付、harvested 信号值语义）；
## 5) 左键使用（种子种植/套种全部分支、成功才消耗+自动选槽、喷壶/肥料/医疗包/强化核心选中那枚/基础核心不消耗/
##    蘑菇与作物提示/空槽无动作/Boss 仪式与 E 不推进/范围 2.0/2.5m 与最近地块）；
## 6) Q 丢弃（3D ItemPickup、数据保留、可拾回、空槽无动作、15 类物品全可丢、满格保留、场景随附与重置、
##    丢枪取消换弹并保留弹药）；
## 7) F 交付（只交付选中可交付物、按价值入账、逐字消息、空槽/不可交付、距离 2.8m、不暂停不改鼠标不开面板、
##    附近有别的交互物也可交付、附近地块 F 不施肥、卖蘑菇置标记+信号、只卖核心/作物不触发组 1、
##    组 0→1 自动显示与 GuideNPC/SpeechBubble 联动；Tab 无效果；InventoryPanel 不存在）；
## 8) InputMap 新动作/旧动作删除、RunState 旧字段/方法/常量/信号清理（运行时 + 生产代码静态扫描）、
##    PlayerController 不消费 Q、InteractionComponent 无次级交互、GuideNPC 无 deliver()、HUD 旧节点/API 清理。
##
## 注意：guide_met / guide_auto_shown 不被 reset_run 重置，相关用例显式设置；每个用例前 await _case() 清场。
## 测试场景是普通 Node（非 Level01）：Player / GuideNPC / SpeechBubble / ShopPanel / 地面桩直接实例化；
## Level01 只在 MushroomSpawner 避障用例里短暂实例化，用完立即释放。

const HUD_SCENE := preload("res://Scenes/UI/HUD.tscn")
const SHOP_SCENE := preload("res://Scenes/UI/ShopPanel.tscn")
const SPEECH_BUBBLE_SCENE := preload("res://Scenes/UI/SpeechBubble.tscn")
const PLOT_SCENE := preload("res://Scenes/Props/Plot.tscn")
const BOSS_PLOT_SCENE := preload("res://Scenes/Props/BossPlot.tscn")
const GUIDE_SCENE := preload("res://Scenes/Props/GuideNPC.tscn")
const MUSHROOM_SCENE := preload("res://Scenes/Props/Mushroom.tscn")
const CORE_PICKUP_SCENE := preload("res://Scenes/Props/CorePickup.tscn")
const ITEM_PICKUP_SCENE := preload("res://Scenes/Props/ItemPickup.tscn")
const PLAYER_SCENE := preload("res://Scenes/Player/Player.tscn")
const LEVEL_SCENE := preload("res://Scenes/World/Level01.tscn")

## 阿豆初始放在远处（不参与拾取/使用/丢弃用例）；F 交付用例再移到玩家旁
const GUIDE_FAR := Vector3(0.0, 0.0, 40.0)
const GROUP1_LINE1 := "好了，现在赶紧去自动售货机买点胡萝卜种子吧！"
const MUSHROOM_FULL_TOAST := "物品栏已满（5/5），无法拾取"
const HUD_PICKUP_FULL_TOAST := "物品栏已满（5/5），无法拾取"

const ALL_ITEM_IDS: Array[String] = [
	"pitchfork", "watering_can", "pistol", "rifle",
	"carrot_seed", "pumpkin_seed", "boss_seed",
	"carrot", "pumpkin", "mushroom", "base_core", "elite_core",
	"fertilizer", "medkit", "boss_core",
]

const ITEM_NAMES_EXPECT := {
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

const SHOP_ORDER: Array[String] = [
	"pitchfork", "watering_can", "carrot_seed", "pumpkin_seed", "boss_seed",
	"pistol", "rifle", "fertilizer", "medkit",
]

const SHOP_EXPECT := {
	"pitchfork": {
		"name": "草叉", "price": 20,
		"desc": "可以用来对付害虫，也可以用来对付作物",
	},
	"watering_can": {
		"name": "喷壶", "price": 20,
		"desc": "给作物浇水，快快长高",
	},
	"carrot_seed": {
		"name": "胡萝卜种子", "price": 20,
		"desc": "在这个星球上，胡萝卜似乎产生了意想不到的变化……",
	},
	"pumpkin_seed": {
		"name": "南瓜种子", "price": 30,
		"desc": "南瓜一般不会变异，但万一跟胡萝卜种在一起……？",
		"lock_hint": "未解锁：获得基础核心后解锁",
	},
	"boss_seed": {
		"name": "霸主种子", "price": 250,
		"desc": "好吧，这是不一般的南瓜",
		"lock_hint": "未解锁：获得强化核心后解锁",
	},
	"pistol": {
		"name": "手枪", "price": 150,
		"desc": "七步之内，枪又准又快",
	},
	"rifle": {
		"name": "步枪", "price": 300,
		"desc": "我建议最终boss前带上这个",
		"price_text": "300金且物品栏内至少有一个基础核心",
	},
	"fertilizer": {
		"name": "肥料", "price": 10,
		"desc": "作物施点肥能卖更贵一些",
	},
	"medkit": {
		"name": "医疗包", "price": 30,
		"desc": "紧急状态下使用",
	},
}

## 旧 D-015~D-024 的 RunState 字段/方法/信号/常量（D-025 全部删除，不应再存在）
const OLD_RUNSTATE_FIELDS: Array[String] = [
	"core_values", "elite_core_values", "mushroom_count", "seed_stock", "selected_seed_id",
	"owned_tools", "current_tool_id", "fertilizer_count",
]
const OLD_RUNSTATE_METHODS: Array[String] = [
	"seed_count", "consume_seed", "cycle_seed", "select_seed", "selected_crop",
	"add_mushroom", "sell_mushrooms", "mushroom_total_gold",
	"add_core", "add_elite_core", "core_count", "elite_core_count",
	"core_total_gold", "elite_core_total_gold", "recycle_cores", "recycle_elite_cores",
	"consume_core", "consume_elite_core",
	"deliver_selected", "deliver_cores_and_mushrooms",
	"consume_fertilizer", "select_tool", "select_tool_by_id", "current_tool_name",
]
const OLD_RUNSTATE_SIGNALS: Array[String] = ["seed_changed", "tools_changed"]
const OLD_RUNSTATE_CONSTS: Array[String] = ["TOOL_SLOTS", "SEED_ORDER", "TOOL_NAMES"]
const OLD_INPUT_ACTIONS: Array[String] = ["seed_cycle", "fertilize", "inventory"]
const GAME_ACTIONS: Array[String] = [
	"move_forward", "move_backward", "move_left", "move_right", "sprint", "jump",
	"interact", "tool_use", "restart",
	"hotbar_1", "hotbar_2", "hotbar_3", "hotbar_4", "hotbar_5", "drop_item", "deliver",
]
## 生产代码里不应再出现的旧 action 字面量 / 旧面板标识（文档与旧测试不在扫描范围）
const OLD_ACTION_LITERALS: Array[String] = ["\"seed_cycle\"", "\"fertilize\"", "\"inventory\""]
const OLD_PANEL_LITERALS: Array[String] = ["inventory_panel", "InventoryPanel"]


## 轻量 HUD 桩：只记录 toast/prompt；普通用例用它读取逐字 toast（真实 HUD 由商店暂停刷新与清理用例单独实例化）
class StubHUD:
	extends Node
	var toast: String = ""
	var prompt: String = ""
	var crop_info: String = ""
	var ammo_info: String = ""

	func show_toast(text: String) -> void:
		toast = text

	func set_prompt(text: String) -> void:
		prompt = text

	func set_crop_info(text: String) -> void:
		crop_info = text

	func set_ammo_info(text: String) -> void:
		ammo_info = text


var _failed: bool = false
var _stub_hud: StubHUD = null
var _player: CharacterBody3D = null
var _tool: Node = null
var _interaction: Node = null
var _npc: Node3D = null
var _bubble: Node = null
var _shop: Node = null
var _ground: StaticBody3D = null
var _trash: Array[Node] = []
var _real_hud: Node = null
var _inv_emits: int = 0
var _mushroom_emits: int = 0
var _health_emits: int = 0
var _last_harvest_gold: int = -1
var _last_harvest_care: int = -1


func _ready() -> void:
	RunState.inventory_changed.connect(_on_inventory_changed)
	RunState.mushroom_delivered.connect(_on_mushroom_delivered)
	RunState.health_changed.connect(_on_health_changed)

	_stub_hud = StubHUD.new()
	_stub_hud.name = "StubHUD"
	add_child(_stub_hud)
	_stub_hud.add_to_group("hud")

	_build_ground()

	_player = PLAYER_SCENE.instantiate() as CharacterBody3D
	add_child(_player)
	# 只测物品/交互逻辑：关掉角色移动与重力，玩家保持在测试设定的位置
	_player.set_physics_process(false)
	_player.global_position = Vector3.ZERO
	_tool = _player.get_node("PlayerTool")
	_interaction = _player.get_node("Interaction")

	_npc = GUIDE_SCENE.instantiate() as Node3D
	add_child(_npc)
	_npc.global_position = GUIDE_FAR

	_bubble = SPEECH_BUBBLE_SCENE.instantiate()
	add_child(_bubble)

	_shop = SHOP_SCENE.instantiate()
	add_child(_shop)

	await _test_slots_and_signals()
	await _test_shop()
	await _test_pickups()
	await _test_spawner_avoidance()
	await _test_harvest()
	await _test_growth_pause_inventory()
	await _test_use_seeds()
	await _test_use_ritual()
	await _test_use_tools()
	await _test_drop()
	await _test_deliver()
	await _test_cleanup()

	await _free_trash()
	if _real_hud != null and is_instance_valid(_real_hud):
		_real_hud.queue_free()
	if get_tree().paused:
		get_tree().paused = false
	RunState.reset_run()
	print("[m5_inventory_test] RESULT: " + ("FAIL" if _failed else "PASS"))
	get_tree().quit(1 if _failed else 0)


# ================================================================ 信号

func _on_inventory_changed() -> void:
	_inv_emits += 1


func _on_mushroom_delivered() -> void:
	_mushroom_emits += 1


func _on_health_changed(_current: int, _max_hp: int) -> void:
	_health_emits += 1


func _on_plot_harvested(gold: int, care: int) -> void:
	_last_harvest_gold = gold
	_last_harvest_care = care


# ================================================================ 公共辅助

func _build_ground() -> void:
	_ground = StaticBody3D.new()
	_ground.name = "TestGround"
	_ground.collision_layer = 1
	_ground.collision_mask = 0
	var shape := BoxShape3D.new()
	shape.size = Vector3(80.0, 1.0, 80.0)
	var collision := CollisionShape3D.new()
	collision.shape = shape
	collision.position = Vector3(0.0, -0.5, 0.0)
	_ground.add_child(collision)
	add_child(_ground)


## 每个用例前清场：释放上一用例生成的 Plot/拾取物/Level 等，恢复暂停/商店/玩家/阿豆位置并重置 RunState
func _case() -> void:
	if get_tree().paused:
		get_tree().paused = false
	if _shop != null and bool(_shop.get("visible")):
		_shop.call("close")
	for node in _trash:
		if is_instance_valid(node):
			node.queue_free()
	_trash.clear()
	for group_name in ["item_pickups", "mushrooms", "cores"]:
		for node in get_tree().get_nodes_in_group(group_name):
			if is_instance_valid(node):
				node.queue_free()
	await get_tree().process_frame
	await get_tree().process_frame
	RunState.reset_run()
	_inv_emits = 0
	_mushroom_emits = 0
	_health_emits = 0
	_last_harvest_gold = -1
	_last_harvest_care = -1
	_player.global_position = Vector3.ZERO
	_player.rotation = Vector3.ZERO
	_npc.global_position = GUIDE_FAR
	_npc.call("refresh_state")


func _free_trash() -> void:
	for node in _trash:
		if is_instance_valid(node):
			node.queue_free()
	_trash.clear()
	await get_tree().process_frame
	await get_tree().process_frame


func _toast() -> String:
	return _stub_hud.toast


func _action_event(action: String) -> InputEventAction:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = true
	return event


func _key_event(key: Key, pressed: bool = true) -> InputEventKey:
	var event := InputEventKey.new()
	event.keycode = key
	event.physical_keycode = key
	event.pressed = pressed
	return event


func _action_has_key(events: Array, key: Key) -> bool:
	for ev in events:
		if ev is InputEventKey:
			var key_event := ev as InputEventKey
			if key_event.physical_keycode == key or key_event.keycode == key:
				return true
	return false


func _action_has_mouse_button(events: Array, button_index: int) -> bool:
	for ev in events:
		if ev is InputEventMouseButton and (ev as InputEventMouseButton).button_index == button_index:
			return true
	return false


## 新 Plot（普通地块）；冻结 _process 以便用 debug_advance 精确构造阶段
func _new_plot(pos: Vector3, boss: bool = false) -> Node3D:
	var scene: PackedScene = BOSS_PLOT_SCENE if boss else PLOT_SCENE
	var plot := scene.instantiate() as Node3D
	add_child(plot)
	plot.global_position = pos
	plot.set_process(false)
	_trash.append(plot)
	return plot


func _crop(plot: Node3D) -> CropGrowth:
	return plot.get("_crop") as CropGrowth


func _plot_state(plot: Node3D) -> int:
	return int((plot.call("get_visual_state") as Dictionary).get("state", -1))


func _plot_crop_id(plot: Node3D) -> String:
	return str((plot.call("get_visual_state") as Dictionary).get("crop_id", ""))


## 用真实入口种下/套种一颗种子：add_item → 选中该槽 → Plot.use_seed（不经过 PlayerTool 的距离判定）
func _plant(plot: Node3D, seed_id: String) -> String:
	var slot := RunState.add_item(seed_id)
	if slot < 0:
		return "物品栏已满"
	RunState.select_slot(slot)
	return str(plot.call("use_seed", seed_id))


## D-032：按正常玩家行为快进——进入成长时若随机生虫立即清掉，再推进剩余时间；
## 不自动浇水，也不绕过缺水/虫害暂停（缺水时无论等多久都不会成熟）。
func _advance_clean(plot: Node3D, seconds: float) -> void:
	var crop := plot.get("_crop") as CropGrowth
	var remaining := seconds
	while remaining > 0.0:
		var step := minf(remaining, 0.05)
		var before_state := crop.state
		plot.call("debug_advance", step)
		remaining -= step
		if before_state != CropGrowth.State.GROWING and crop.state == CropGrowth.State.GROWING:
			plot.call("_clear_pests")


func _fill_inventory(ids: Array = []) -> void:
	if ids.is_empty():
		ids = ["fertilizer", "fertilizer", "fertilizer", "fertilizer", "fertilizer"]
	for id in ids:
		RunState.add_item(str(id))


func _slot_id(index: int) -> String:
	var slot := RunState.get_slot(index)
	return "" if slot.is_empty() else str(slot.get("item_id", ""))


func _slot_value(index: int) -> int:
	var slot := RunState.get_slot(index)
	return -999 if slot.is_empty() else int(slot.get("value", -999))


func _slot_ammo(index: int) -> int:
	var slot := RunState.get_slot(index)
	return -999 if slot.is_empty() else int(slot.get("ammo", -999))


func _item_ids() -> Array[String]:
	var ids: Array[String] = []
	for index in range(RunState.INVENTORY_SIZE):
		ids.append(_slot_id(index))
	return ids


func _expect_slot(label: String, index: int, item_id: String, value: int = -999, ammo: int = -999) -> void:
	var slot := RunState.get_slot(index)
	_expect_str(label + " item", "" if slot.is_empty() else str(slot.get("item_id", "")), item_id)
	if value != -999:
		_expect_int(label + " value", -999 if slot.is_empty() else int(slot.get("value", -999)), value)
	if ammo != -999:
		_expect_int(label + " ammo", -999 if slot.is_empty() else int(slot.get("ammo", -999)), ammo)


## 节点子树里是否有 CollisionObject3D（掉落物必须不阻挡、无物理碰撞）
func _has_collision_object(node: Node) -> bool:
	if node is CollisionObject3D:
		return true
	for child in node.get_children():
		if _has_collision_object(child):
			return true
	return false


# ================================================================ 1) 5 格模型 / 选格 / 自动选槽 / 不堆叠 / 信号 / 核心 guide 标记

func _test_slots_and_signals() -> void:
	await _case()

	# ---- 常量 / 初始状态（0 金、HP 100、5 格空、selected=0、无草叉/喷壶）----
	_expect_int("INVENTORY_SIZE is 5", RunState.INVENTORY_SIZE, 5)
	_expect_int("ITEM_NAMES has 15 items", RunState.ITEM_NAMES.size(), 15)
	_expect_int("initial selected slot 0", RunState.get_selected_slot(), 0)
	for i in range(5):
		_expect_bool("initial slot %d empty" % i, RunState.get_slot(i).is_empty(), true)
	_expect_bool("initial get_selected_item empty", RunState.get_selected_item().is_empty(), true)
	_expect_str("initial get_selected_item_id empty", RunState.get_selected_item_id(), "")
	_expect_bool("initial has_free_slot", RunState.has_free_slot(), true)
	_expect_int("initial find_item_slot -1", RunState.find_item_slot("pitchfork"), -1)
	_expect_int("initial item count 0", RunState.get_item_count("pitchfork"), 0)
	_expect_int("initial gold 0", RunState.gold, 0)
	_expect_int("initial hp 100", RunState.hp, 100)
	_expect_bool("get_slot(-1) empty", RunState.get_slot(-1).is_empty(), true)
	_expect_bool("get_slot(5) empty", RunState.get_slot(5).is_empty(), true)
	_expect_bool("has inventory_changed signal", RunState.has_signal("inventory_changed"), true)
	_expect_bool("has mushroom_delivered signal", RunState.has_signal("mushroom_delivered"), true)
	_expect_bool("has health_changed signal", RunState.has_signal("health_changed"), true)
	for id in ALL_ITEM_IDS:
		_expect_str("ITEM_NAMES[%s]" % id, RunState.get_item_name(id), str(ITEM_NAMES_EXPECT[id]))
	_expect_bool("TOOL_ITEM_IDS", RunState.TOOL_ITEM_IDS == ["pitchfork", "watering_can", "pistol", "rifle"], true)
	_expect_bool("SEED_ITEM_IDS", RunState.SEED_ITEM_IDS == ["carrot_seed", "pumpkin_seed", "boss_seed"], true)
	_expect_bool("DELIVERABLE_ITEM_IDS", RunState.DELIVERABLE_ITEM_IDS == ["base_core", "elite_core", "mushroom", "carrot", "pumpkin"], true)
	_expect_bool("WEAPON_MAGAZINES", RunState.WEAPON_MAGAZINES == {"pistol": 6, "rifle": 30}, true)
	_expect_bool("VALUED_ITEM_DEFAULTS", RunState.VALUED_ITEM_DEFAULTS == {"mushroom": 20, "carrot": 45, "pumpkin": 82, "base_core": 150, "elite_core": 450}, true)
	_expect_int("MEDKIT_HEAL 50", RunState.MEDKIT_HEAL, 50)
	_expect_int("MUSHROOM_PRICE 20", RunState.MUSHROOM_PRICE, 20)
	for id in ALL_ITEM_IDS:
		_expect_bool("is_deliverable(%s)" % id, RunState.is_deliverable(id), id in ["base_core", "elite_core", "mushroom", "carrot", "pumpkin"])
		_expect_bool("is_seed_item(%s)" % id, RunState.is_seed_item(id), id in ["carrot_seed", "pumpkin_seed", "boss_seed"])
		_expect_bool("is_valued_item(%s)" % id, RunState.is_valued_item(id), id in ["mushroom", "carrot", "pumpkin", "base_core", "elite_core"])
	_expect_bool("is_deliverable unknown false", RunState.is_deliverable("banana"), false)
	_expect_bool("is_seed_item unknown false", RunState.is_seed_item("banana"), false)
	_expect_bool("is_valued_item unknown false", RunState.is_valued_item("banana"), false)
	_expect_str("get_item_name unknown returns id", RunState.get_item_name("banana"), "banana")
	# D-026：霸主核心 = 第 15 个 item_id；非金币可交付、无价值、不进商店，仅供 F 交付直接结算
	_expect_str("ITEM_NAMES boss_core", RunState.get_item_name("boss_core"), "霸主核心")
	_expect_bool("boss_core not in DELIVERABLE_ITEM_IDS", RunState.DELIVERABLE_ITEM_IDS.has("boss_core"), false)
	_expect_bool("boss_core is_deliverable false", RunState.is_deliverable("boss_core"), false)
	_expect_bool("boss_core not in VALUED_ITEM_DEFAULTS", RunState.VALUED_ITEM_DEFAULTS.has("boss_core"), false)
	_expect_bool("boss_core is_valued_item false", RunState.is_valued_item("boss_core"), false)
	_expect_bool("boss_core not in SHOP_ITEMS", RunState.SHOP_ITEMS.has("boss_core"), false)
	_expect_str("boss_core use hint exact", RunState.get_item_use_hint("boss_core"), "带回阿豆（F）结算")
	_expect_str("D-033 fertilizer use hint exact", RunState.get_item_use_hint("fertilizer"), "左键：对作物施肥（每株最多 1 次，收获售价 +30）")
	_expect_str("boss_core pickup prompt exact", RunState.format_pickup_prompt("boss_core"), "按 E 拾取 霸主核心")
	_expect_str("boss_core pickup toast exact", RunState.format_pickup_toast("boss_core"), "拾取 霸主核心")
	_expect_str("buy_item boss_core unknown", RunState.buy_item("boss_core"), "未知商品")

	# ---- select_slot：0..4 均可选（含空槽）；非法 false；变化才 emit ----
	_inv_emits = 0
	_expect_bool("select empty slot 3 returns true", RunState.select_slot(3), true)
	_expect_int("select empty slot 3 -> selected 3", RunState.get_selected_slot(), 3)
	_expect_int("select slot emits once", _inv_emits, 1)
	_expect_bool("select empty slot 4 returns true", RunState.select_slot(4), true)
	_expect_int("select empty slot 4 -> selected 4", RunState.get_selected_slot(), 4)
	_expect_int("select another emits once", _inv_emits, 2)
	_expect_bool("select same slot returns true", RunState.select_slot(4), true)
	_expect_int("select same slot emits nothing", _inv_emits, 2)
	_expect_bool("select -1 false", RunState.select_slot(-1), false)
	_expect_int("select -1 keeps selection", RunState.get_selected_slot(), 4)
	_expect_bool("select 5 false", RunState.select_slot(5), false)
	_expect_int("select 5 keeps selection", RunState.get_selected_slot(), 4)
	_expect_bool("select size false", RunState.select_slot(RunState.INVENTORY_SIZE), false)
	_expect_int("invalid selects emit nothing", _inv_emits, 2)
	_expect_bool("select 0 true", RunState.select_slot(0), true)
	_expect_int("select 0 -> selected 0", RunState.get_selected_slot(), 0)
	_expect_int("select 0 emits once", _inv_emits, 3)

	# ---- 1-5 键选格（InputMap 动作经 PlayerTool；空槽也可选；暂停不响应）----
	_inv_emits = 0
	_tool.call("_unhandled_input", _action_event("hotbar_3"))
	_expect_int("hotbar_3 selects slot index 2 (empty ok)", RunState.get_selected_slot(), 2)
	_expect_int("hotbar_3 emits inventory_changed", _inv_emits, 1)
	_tool.call("_unhandled_input", _action_event("hotbar_5"))
	_expect_int("hotbar_5 selects slot index 4", RunState.get_selected_slot(), 4)
	_tool.call("_unhandled_input", _action_event("hotbar_2"))
	_expect_int("hotbar_2 selects slot index 1", RunState.get_selected_slot(), 1)
	_expect_int("hotbar emits total 3", _inv_emits, 3)
	# 有物品的槽：1-5 选中后 get_selected_* 跟随
	RunState.add_item("pitchfork")  # slot 0
	RunState.add_item("pistol")     # slot 1
	_tool.call("_unhandled_input", _action_event("hotbar_1"))
	_expect_int("hotbar_1 selects slot 0", RunState.get_selected_slot(), 0)
	_expect_str("selected item id is pitchfork", RunState.get_selected_item_id(), "pitchfork")
	_tool.call("_unhandled_input", _action_event("hotbar_2"))
	_expect_int("hotbar_2 selects pistol slot 1", RunState.get_selected_slot(), 1)
	_expect_str("selected item id is pistol", RunState.get_selected_item_id(), "pistol")
	_expect_str("selected item name is 手枪", str(RunState.get_selected_item().get("name", "")), "手枪")
	# 暂停时 1-5 不响应
	get_tree().paused = true
	_tool.call("_unhandled_input", _action_event("hotbar_4"))
	get_tree().paused = false
	_expect_int("paused hotbar ignored", RunState.get_selected_slot(), 1)

	# ---- add_item：第一个空槽；不自动选中；成功 emit 一次；返回槽位 ----
	await _case()
	RunState.select_slot(2)
	_inv_emits = 0
	_expect_int("add pitchfork -> slot 0", RunState.add_item("pitchfork"), 0)
	_expect_int("add does not auto-select (selected stays 2)", RunState.get_selected_slot(), 2)
	_expect_int("add emits once", _inv_emits, 1)
	_expect_bool("selected slot 2 still empty", RunState.get_selected_item().is_empty(), true)
	_expect_int("add carrot_seed -> slot 1", RunState.add_item("carrot_seed"), 1)
	_expect_int("second add emits once", _inv_emits, 2)
	_expect_int("find_item_slot carrot_seed", RunState.find_item_slot("carrot_seed"), 1)
	_expect_int("find_item_slot pitchfork", RunState.find_item_slot("pitchfork"), 0)
	_expect_int("find_item_slot absent", RunState.find_item_slot("medkit"), -1)
	# 不堆叠：同类物品各占一格
	_expect_int("second pitchfork -> slot 2", RunState.add_item("pitchfork"), 2)
	_expect_int("pitchfork count 2 (not stacked)", RunState.get_item_count("pitchfork"), 2)
	_expect_int("carrot_seed count 1", RunState.get_item_count("carrot_seed"), 1)
	# get_slot / get_selected_item 返回副本
	var copy := RunState.get_slot(0)
	copy["item_id"] = "hacked"
	copy["value"] = 999
	_expect_str("get_slot returns copy (item_id intact)", _slot_id(0), "pitchfork")
	var selected_copy := RunState.get_selected_item()
	selected_copy["item_id"] = "hacked"
	_expect_str("get_selected_item copy does not change slot 2", _slot_id(2), "pitchfork")
	_expect_int("add medkit -> slot 3", RunState.add_item("medkit"), 3)
	_expect_int("add pumpkin_seed -> slot 4", RunState.add_item("pumpkin_seed"), 4)

	# ---- 默认值：可价值物品五类 / 武器满弹 / 其他 -1；自定义值保留 ----
	await _case()
	_expect_int("default mushroom slot", RunState.add_item("mushroom"), 0)
	_expect_slot("default mushroom", 0, "mushroom", 20, -1)
	_expect_int("default carrot slot", RunState.add_item("carrot"), 1)
	_expect_slot("default carrot", 1, "carrot", 45, -1)
	_expect_int("default pumpkin slot", RunState.add_item("pumpkin"), 2)
	_expect_slot("default pumpkin", 2, "pumpkin", 82, -1)
	_expect_int("default base_core slot", RunState.add_item("base_core"), 3)
	_expect_slot("default base_core", 3, "base_core", 150, -1)
	_expect_bool("base_core sets guide flag", RunState.guide_base_core_obtained, true)
	_expect_int("base_core -> guide group 2", RunState.get_guide_group(), 2)
	_expect_int("default elite_core slot", RunState.add_item("elite_core"), 4)
	_expect_slot("default elite_core", 4, "elite_core", 450, -1)
	_expect_bool("elite_core sets guide flag", RunState.guide_elite_core_obtained, true)
	_expect_int("elite_core -> guide group 3", RunState.get_guide_group(), 3)
	_expect_bool("inventory now full", RunState.has_free_slot(), false)
	_expect_int("selected never auto-changed by add", RunState.get_selected_slot(), 0)
	_inv_emits = 0
	_expect_int("add 6th item fails", RunState.add_item("pistol"), -1)
	_expect_int("failed add emits nothing", _inv_emits, 0)
	_expect_int("failed add keeps count", RunState.get_item_count("pistol"), 0)
	_expect_str("failed add keeps slot 0", _slot_id(0), "mushroom")

	# 武器默认满弹 / 工具与种子无价值无弹药 / 自定义 value、ammo 保留
	await _case()
	_expect_int("add pistol default", RunState.add_item("pistol"), 0)
	_expect_slot("default pistol", 0, "pistol", -1, 6)
	_expect_int("add rifle default", RunState.add_item("rifle"), 1)
	_expect_slot("default rifle", 1, "rifle", -1, 30)
	_expect_int("add pitchfork", RunState.add_item("pitchfork"), 2)
	_expect_slot("pitchfork no value/ammo", 2, "pitchfork", -1, -1)
	_expect_int("add carrot_seed", RunState.add_item("carrot_seed"), 3)
	_expect_slot("carrot_seed no value/ammo", 3, "carrot_seed", -1, -1)
	_expect_int("add fertilizer", RunState.add_item("fertilizer"), 4)
	_expect_slot("fertilizer no value/ammo", 4, "fertilizer", -1, -1)
	await _case()
	_expect_int("add custom carrot", RunState.add_item("carrot", 60), 0)
	_expect_slot("custom carrot keeps 60", 0, "carrot", 60, -1)
	_expect_int("add pistol with ammo 2", RunState.add_item("pistol", -1, 2), 1)
	_expect_slot("pistol keeps ammo 2", 1, "pistol", -1, 2)
	_expect_int("add elite core custom value", RunState.add_item("elite_core", 378), 2)
	_expect_slot("elite core keeps 378", 2, "elite_core", 378, -1)
	_expect_int("add mushroom custom value", RunState.add_item("mushroom", 25), 3)
	_expect_slot("mushroom keeps 25", 3, "mushroom", 25, -1)

	# ---- 未知 id / 满格失败不置 guide 标记 / 不 emit ----
	await _case()
	_inv_emits = 0
	_expect_int("unknown item rejected", RunState.add_item("banana"), -1)
	_expect_int("unknown item emits nothing", _inv_emits, 0)
	_fill_inventory()
	RunState.select_slot(1)
	_inv_emits = 0
	_expect_int("full add base_core rejected", RunState.add_item("base_core"), -1)
	_expect_bool("full add base_core does not set guide flag", RunState.guide_base_core_obtained, false)
	_expect_int("full add base_core keeps group 0", RunState.get_guide_group(), 0)
	_expect_int("full add elite_core rejected", RunState.add_item("elite_core"), -1)
	_expect_bool("full add elite_core does not set guide flag", RunState.guide_elite_core_obtained, false)
	_expect_bool("full add unknown rejected", RunState.add_item("banana") == -1, true)
	_expect_int("full failed adds emit nothing", _inv_emits, 0)
	# 腾出一格后成功入栏才置标记
	_expect_str("remove one item", str(RunState.remove_item_at(0).get("item_id", "")), "fertilizer")
	_expect_int("add base_core after free", RunState.add_item("base_core"), 0)
	_expect_bool("base_core flag set on success", RunState.guide_base_core_obtained, true)
	_expect_int("guide group 2 after base core", RunState.get_guide_group(), 2)

	# ---- D-026：霸主核心槽位语义（无价值/无弹药、不改变阶段、不得走金币交付 API）----
	await _case()
	_expect_int("add boss_core -> slot 0", RunState.add_item("boss_core"), 0)
	_expect_slot("boss_core stores value=-1 ammo=-1", 0, "boss_core", -1, -1)
	_expect_bool("boss_core add sets no guide flags", RunState.guide_mushroom_delivered == false and RunState.guide_base_core_obtained == false and RunState.guide_elite_core_obtained == false, true)
	_expect_int("boss_core add keeps guide group 0", RunState.get_guide_group(), 0)
	RunState.select_slot(0)
	_inv_emits = 0
	var boss_core_deliver: Dictionary = RunState.deliver_selected_item()
	_expect_bool("RunState.deliver_selected_item rejects boss_core", bool(boss_core_deliver.get("ok", true)), false)
	_expect_str("boss_core deliver reason not_deliverable", str(boss_core_deliver.get("reason", "")), "not_deliverable")
	_expect_int("boss_core deliver does not add gold", RunState.gold, 0)
	_expect_int("boss_core deliver keeps core", RunState.get_item_count("boss_core"), 1)
	_expect_int("boss_core deliver emits nothing", _inv_emits, 0)
	_expect_bool("boss_core deliver leaves mushroom flag false", RunState.guide_mushroom_delivered, false)
	await _case()
	_expect_int("add boss_core ignores bogus value/ammo", RunState.add_item("boss_core", 999, 7), 0)
	_expect_slot("boss_core still stores -1/-1", 0, "boss_core", -1, -1)

	# ---- 核心 guide 标记：成功入栏置位；移出/交付不倒退（由后续用例补充交付不倒退）----
	await _case()
	_expect_bool("fresh base flag false", RunState.guide_base_core_obtained, false)
	_expect_bool("fresh elite flag false", RunState.guide_elite_core_obtained, false)
	RunState.add_item("base_core", 132)
	_expect_bool("add base_core sets flag", RunState.guide_base_core_obtained, true)
	_expect_bool("add base_core keeps elite flag false", RunState.guide_elite_core_obtained, false)
	_expect_int("group 2 with base core", RunState.get_guide_group(), 2)
	_expect_bool("pumpkin seed unlocked by base core", RunState.is_shop_item_unlocked("pumpkin_seed"), true)
	_expect_bool("boss seed still locked", RunState.is_shop_item_unlocked("boss_seed"), false)
	RunState.remove_item_at(0)
	_expect_bool("remove base core keeps flag/unlock", RunState.guide_base_core_obtained, true)
	_expect_int("group stays 2 after removing core", RunState.get_guide_group(), 2)
	RunState.add_item("elite_core", 324)
	_expect_bool("add elite_core sets flag", RunState.guide_elite_core_obtained, true)
	_expect_int("group 3 with elite core", RunState.get_guide_group(), 3)
	_expect_bool("boss seed unlocked by elite core", RunState.is_shop_item_unlocked("boss_seed"), true)

	# ---- set_slot_ammo：静默改弹药（不 emit）；非枪/空槽/越界 false ----
	await _case()
	RunState.add_item("pistol")
	RunState.add_item("fertilizer")
	_inv_emits = 0
	_expect_bool("set_slot_ammo pistol true", RunState.set_slot_ammo(0, 3), true)
	_expect_int("set_slot_ammo updates ammo", _slot_ammo(0), 3)
	_expect_int("set_slot_ammo is silent", _inv_emits, 0)
	_expect_bool("set_slot_ammo non-weapon false", RunState.set_slot_ammo(1, 2), false)
	_expect_int("set_slot_ammo non-weapon keeps ammo", _slot_ammo(1), -1)
	_expect_bool("set_slot_ammo empty false", RunState.set_slot_ammo(2, 2), false)
	_expect_bool("set_slot_ammo negative false", RunState.set_slot_ammo(-1, 2), false)
	_expect_bool("set_slot_ammo out of range false", RunState.set_slot_ammo(5, 2), false)
	_expect_bool("set_slot_ammo clamps high", RunState.set_slot_ammo(0, 99), true)
	_expect_int("set_slot_ammo high -> 6", _slot_ammo(0), 6)
	_expect_bool("set_slot_ammo clamps low", RunState.set_slot_ammo(0, -5), true)
	_expect_int("set_slot_ammo low -> 0", _slot_ammo(0), 0)
	_expect_bool("set_slot_ammo rifle accepted", RunState.add_item("rifle") == 2, true)
	_expect_bool("set_slot_ammo rifle 30->7", RunState.set_slot_ammo(2, 7), true)
	_expect_int("rifle ammo 7", _slot_ammo(2), 7)

	# ---- remove_item_at：返回副本；选中槽被移除 → 右侧循环最近非空槽；全空停留；未选中不跳转；空/无效不 emit ----
	await _case()
	var five: Array[String] = ["pitchfork", "watering_can", "pistol", "carrot_seed", "pumpkin_seed"]
	for id in five:
		RunState.add_item(id)
	RunState.select_slot(0)
	_inv_emits = 0
	var removed: Dictionary = RunState.remove_item_at(0)
	_expect_str("remove selected slot 0 returns item", str(removed.get("item_id", "")), "pitchfork")
	_expect_str("remove returns name", str(removed.get("name", "")), "草叉")
	_expect_int("remove selected emits once", _inv_emits, 1)
	_expect_int("remove selected auto-selects next non-empty 1", RunState.get_selected_slot(), 1)
	_expect_bool("removed slot 0 empty", RunState.get_slot(0).is_empty(), true)
	_inv_emits = 0
	removed = RunState.remove_item_at(1)
	_expect_str("remove selected slot 1 returns watering_can", str(removed.get("item_id", "")), "watering_can")
	_expect_int("remove selected auto-selects 2", RunState.get_selected_slot(), 2)
	_expect_int("remove emits once (2)", _inv_emits, 1)
	# 移除未选中槽不跳转
	RunState.select_slot(4)
	_inv_emits = 0
	removed = RunState.remove_item_at(2)
	_expect_str("remove non-selected slot 2 returns pistol", str(removed.get("item_id", "")), "pistol")
	_expect_int("remove non-selected keeps selection 4", RunState.get_selected_slot(), 4)
	_expect_int("remove non-selected emits once", _inv_emits, 1)
	_expect_str("removed non-selected slot 2 now empty", _slot_id(2), "")
	# 空槽 / 越界：返回 {} 且不 emit、不改选中
	_inv_emits = 0
	_expect_bool("remove empty slot returns empty dict", RunState.remove_item_at(2).is_empty(), true)
	_expect_bool("remove out-of-range -1 returns empty", RunState.remove_item_at(-1).is_empty(), true)
	_expect_bool("remove out-of-range 5 returns empty", RunState.remove_item_at(5).is_empty(), true)
	_expect_int("remove empty/invalid emits nothing", _inv_emits, 0)
	_expect_int("remove empty keeps selection 4", RunState.get_selected_slot(), 4)
	# 移除未选中槽返回的 dict 含完整字段（武器弹药随物走）
	await _case()
	RunState.add_item("pistol")
	RunState.add_item("rifle")
	RunState.select_slot(1)
	RunState.set_slot_ammo(0, 4)
	var taken: Dictionary = RunState.remove_item_at(0)
	_expect_int("removed pistol ammo 4 returned", int(taken.get("ammo", -1)), 4)
	_expect_str("removed pistol id", str(taken.get("item_id", "")), "pistol")
	_expect_int("removed pistol value -1", int(taken.get("value", 0)), -1)
	_expect_int("remove non-selected keeps selection 1", RunState.get_selected_slot(), 1)

	# 右侧循环：选中 4 移除 → 回绕到 0；跳空槽
	await _case()
	for id in five:
		RunState.add_item(id)
	RunState.select_slot(4)
	_inv_emits = 0
	removed = RunState.remove_item_at(4)
	_expect_str("wrap remove slot 4 returns pumpkin_seed", str(removed.get("item_id", "")), "pumpkin_seed")
	_expect_int("wrap auto-selects slot 0", RunState.get_selected_slot(), 0)
	_expect_int("wrap remove emits once", _inv_emits, 1)
	# 跳过空槽：slots [pitchfork, 空, 空, carrot, 空]，选中 0 移除 → 3
	await _case()
	RunState.add_item("pitchfork")   # 0
	RunState.add_item("pistol")      # 1
	RunState.add_item("fertilizer")  # 2
	RunState.add_item("carrot")      # 3
	RunState.remove_item_at(1)
	RunState.remove_item_at(2)
	RunState.select_slot(0)
	removed = RunState.remove_item_at(0)
	_expect_str("remove slot 0 returns pitchfork", str(removed.get("item_id", "")), "pitchfork")
	_expect_int("skips empty slots to slot 3", RunState.get_selected_slot(), 3)
	_expect_str("selected item is carrot after skip", RunState.get_selected_item_id(), "carrot")

	# 全空时移除选中槽：停留原槽（槽 3 最后一件被移除 → 仍选 3）
	await _case()
	for id in ["pitchfork", "watering_can", "pistol", "carrot_seed"]:
		RunState.add_item(id)  # slots 0..3
	RunState.select_slot(4)
	RunState.remove_item_at(0)
	RunState.remove_item_at(1)
	RunState.remove_item_at(2)
	RunState.select_slot(3)
	removed = RunState.remove_item_at(3)
	_expect_str("all-empty remove returns carrot_seed", str(removed.get("item_id", "")), "carrot_seed")
	_expect_int("all-empty stays at removed slot 3", RunState.get_selected_slot(), 3)
	_expect_bool("all-empty selected item is empty", RunState.get_selected_item().is_empty(), true)
	_expect_bool("all-empty has_free_slot", RunState.has_free_slot(), true)
	await _case()
	RunState.add_item("pistol")
	RunState.select_slot(0)
	RunState.remove_item_at(0)
	_expect_int("single item removed -> stays at slot 0", RunState.get_selected_slot(), 0)
	_expect_int("single item removed -> inventory empty", RunState.get_item_count("pistol"), 0)

	# remove 后 get_selected_item/get_selected_item_id 跟随新选中
	await _case()
	RunState.add_item("carrot")
	RunState.add_item("pumpkin")
	RunState.select_slot(0)
	RunState.remove_item_at(0)
	_expect_int("after auto-select selected slot 1", RunState.get_selected_slot(), 1)
	_expect_str("after auto-select selected id pumpkin", RunState.get_selected_item_id(), "pumpkin")
	_expect_int("after auto-select selected value 82", int(RunState.get_selected_item().get("value", 0)), 82)

	# ---- reset_run：清空 5 格/selected=0/gold/hp/计时/阶段；guide_met/guide_auto_shown 保留；emit 两个信号 ----
	await _case()
	RunState.guide_met = true
	RunState.guide_auto_shown = true
	RunState.guide_mushroom_delivered = true
	RunState.guide_group_seen = 3
	RunState.boss_defeated = true
	RunState.boss_result_shown = true
	RunState.add_item("mushroom")
	RunState.add_item("base_core", 132)
	RunState.add_item("elite_core", 450)
	RunState.add_item("boss_core")
	RunState.add_item("carrot", 45)
	_expect_int("pre-reset: boss_core in inventory", RunState.get_item_count("boss_core"), 1)
	RunState.add_gold(123)
	RunState.hp = 37
	RunState.run_time = 12.5
	RunState.run_active = false
	RunState.select_slot(2)
	_inv_emits = 0
	_health_emits = 0
	var m_emits_before := _mushroom_emits
	RunState.reset_run()
	_expect_int("reset emits inventory_changed once", _inv_emits, 1)
	_expect_int("reset emits health_changed once", _health_emits, 1)
	_expect_int("reset does not emit mushroom_delivered", _mushroom_emits - m_emits_before, 0)
	for i in range(5):
		_expect_bool("reset slot %d empty" % i, RunState.get_slot(i).is_empty(), true)
	_expect_int("reset selected 0", RunState.get_selected_slot(), 0)
	_expect_bool("reset selected item empty", RunState.get_selected_item().is_empty(), true)
	_expect_int("reset gold 0", RunState.gold, 0)
	_expect_int("reset hp 100", RunState.hp, 100)
	_expect_bool("reset run_time 0", is_equal_approx(RunState.run_time, 0.0), true)
	_expect_bool("reset run_active true", RunState.run_active, true)
	_expect_bool("reset clears guide_mushroom_delivered", RunState.guide_mushroom_delivered, false)
	_expect_bool("reset clears guide_base_core_obtained", RunState.guide_base_core_obtained, false)
	_expect_bool("reset clears guide_elite_core_obtained", RunState.guide_elite_core_obtained, false)
	_expect_int("reset clears guide_group_seen", RunState.guide_group_seen, 0)
	_expect_bool("reset clears boss_defeated", RunState.boss_defeated, false)
	_expect_bool("reset clears boss_result_shown", RunState.boss_result_shown, false)
	_expect_int("reset clears boss_core item", RunState.get_item_count("boss_core"), 0)
	_expect_int("reset group back to 0", RunState.get_guide_group(), 0)
	_expect_bool("reset keeps guide_met true", RunState.guide_met, true)
	_expect_bool("reset keeps guide_auto_shown true", RunState.guide_auto_shown, true)
	_expect_bool("reset has_free_slot", RunState.has_free_slot(), true)
	_expect_bool("reset relocks pumpkin_seed", RunState.is_shop_item_unlocked("pumpkin_seed"), false)
	_expect_bool("reset relocks boss_seed", RunState.is_shop_item_unlocked("boss_seed"), false)
	# 恢复默认测试前提（guide_met / guide_auto_shown 不被 reset_run 重置，显式还原 false）
	RunState.guide_met = false
	RunState.guide_auto_shown = false

	# ---- 无关的旧计数/旧堆叠语义：同 id 多件可分别移除、计数正确 ----
	await _case()
	RunState.add_item("fertilizer")
	RunState.add_item("fertilizer")
	RunState.add_item("fertilizer")
	_expect_int("three fertilizers count 3", RunState.get_item_count("fertilizer"), 3)
	RunState.remove_item_at(1)
	_expect_int("after removing middle count 2", RunState.get_item_count("fertilizer"), 2)
	_expect_int("count of empty id 0", RunState.get_item_count(""), 0)


# ================================================================ 2) 商店（SHOP_ITEMS 9 项 + 全部购买规则 + HUD 暂停刷新）

func _test_shop() -> void:
	# 真实 HUD 只在商店用例实例化（验证暂停中购买即时刷新）；其余用例用 StubHUD 读取 toast
	_real_hud = HUD_SCENE.instantiate()
	add_child(_real_hud)
	await _shop_catalog()
	await _shop_basic_buys()
	await _shop_full_and_order()
	await _shop_rifle_rules()
	await _shop_locks_and_reset()
	await _shop_hud_pause_refresh()
	if _real_hud != null and is_instance_valid(_real_hud):
		_real_hud.queue_free()
		_real_hud = null
	await get_tree().process_frame
	await get_tree().process_frame


func _shop_catalog() -> void:
	await _case()
	# 9 项、顺序固定
	_expect_int("SHOP_ITEMS has 9 items", RunState.SHOP_ITEMS.size(), 9)
	_expect_bool("SHOP_ITEMS keys order", RunState.SHOP_ITEMS.keys() == SHOP_ORDER, true)
	for id in SHOP_ORDER:
		_expect_bool("SHOP_ITEMS has " + id, RunState.SHOP_ITEMS.has(id), true)
		var item: Dictionary = RunState.SHOP_ITEMS[id]
		var expected: Dictionary = SHOP_EXPECT[id]
		_expect_str("shop name " + id, str(item.get("name", "")), str(expected["name"]))
		_expect_int("shop price " + id, int(item.get("price", -1)), int(expected["price"]))
		_expect_str("shop desc " + id, str(item.get("desc", "")), str(expected["desc"]))
		_expect_str("shop price_text " + id, str(item.get("price_text", "")), str(expected.get("price_text", "")))
		var expected_hint := str(expected.get("lock_hint", ""))
		_expect_str("shop lock_hint field " + id, str(item.get("lock_hint", "")), expected_hint)
		_expect_str("get_shop_item_lock_hint " + id, RunState.get_shop_item_lock_hint(id), expected_hint)
	# 解锁表：草叉/喷壶始终可买；南瓜种子←基础核心；霸主种子←强化核心；其余始终可买
	_expect_bool("pitchfork always unlocked", RunState.is_shop_item_unlocked("pitchfork"), true)
	_expect_bool("watering_can always unlocked", RunState.is_shop_item_unlocked("watering_can"), true)
	_expect_bool("carrot_seed always unlocked", RunState.is_shop_item_unlocked("carrot_seed"), true)
	_expect_bool("pistol always unlocked", RunState.is_shop_item_unlocked("pistol"), true)
	_expect_bool("rifle always unlocked", RunState.is_shop_item_unlocked("rifle"), true)
	_expect_bool("fertilizer always unlocked", RunState.is_shop_item_unlocked("fertilizer"), true)
	_expect_bool("medkit always unlocked", RunState.is_shop_item_unlocked("medkit"), true)
	_expect_bool("pumpkin_seed locked initially", RunState.is_shop_item_unlocked("pumpkin_seed"), false)
	_expect_bool("boss_seed locked initially", RunState.is_shop_item_unlocked("boss_seed"), false)
	_expect_str("pumpkin lock hint", RunState.get_shop_item_lock_hint("pumpkin_seed"), "未解锁：获得基础核心后解锁")
	_expect_str("boss lock hint", RunState.get_shop_item_lock_hint("boss_seed"), "未解锁：获得强化核心后解锁")
	_expect_str("unlocked item lock hint empty", RunState.get_shop_item_lock_hint("pitchfork"), "")
	_expect_str("unknown item lock hint empty", RunState.get_shop_item_lock_hint("banana"), "")
	_expect_str("unknown shop item rejected", RunState.buy_item("banana"), "未知商品")
	_expect_int("unknown buy keeps gold", RunState.gold, 0)


func _shop_basic_buys() -> void:
	# 草叉/喷壶 20 金始终可买：扣钱 + 入第一个空槽 + 自动选中新槽 + emit 一次
	await _case()
	RunState.add_gold(100)
	_inv_emits = 0
	_expect_str("buy pitchfork ok", RunState.buy_item("pitchfork"), "")
	_expect_int("pitchfork costs 20", RunState.gold, 80)
	_expect_slot("bought pitchfork", 0, "pitchfork", -1, -1)
	_expect_int("bought item auto-selected", RunState.get_selected_slot(), 0)
	_expect_int("buy emits inventory_changed once", _inv_emits, 1)
	_inv_emits = 0
	_expect_str("buy watering_can ok", RunState.buy_item("watering_can"), "")
	_expect_int("watering_can costs 20", RunState.gold, 60)
	_expect_slot("bought watering_can", 1, "watering_can", -1, -1)
	_expect_int("watering_can auto-selected", RunState.get_selected_slot(), 1)
	_expect_int("buy emits once (2)", _inv_emits, 1)
	# 可重复购买（不检查已拥有）：再买一把草叉
	_inv_emits = 0
	_expect_str("buy second pitchfork ok", RunState.buy_item("pitchfork"), "")
	_expect_int("second pitchfork costs 20", RunState.gold, 40)
	_expect_slot("second pitchfork", 2, "pitchfork", -1, -1)
	_expect_int("pitchfork count 2 (repeatable)", RunState.get_item_count("pitchfork"), 2)
	_expect_int("second pitchfork auto-selected", RunState.get_selected_slot(), 2)
	_expect_int("buy emits once (3)", _inv_emits, 1)
	# 买手枪：满弹 6、150 金；可重复
	await _case()
	RunState.add_gold(1000)
	_expect_str("buy pistol ok", RunState.buy_item("pistol"), "")
	_expect_int("pistol costs 150", RunState.gold, 850)
	_expect_slot("bought pistol full ammo", 0, "pistol", -1, 6)
	_expect_int("pistol auto-selected", RunState.get_selected_slot(), 0)
	_expect_str("buy second pistol ok", RunState.buy_item("pistol"), "")
	_expect_int("pistol count 2 (not owned-check)", RunState.get_item_count("pistol"), 2)
	_expect_int("second pistol full ammo", _slot_ammo(1), 6)
	_expect_int("two pistols cost 300", RunState.gold, 700)
	_expect_int("second pistol auto-selected 1", RunState.get_selected_slot(), 1)
	# 其余商品价格/入栏：肥料 10、医疗包 30（购买医疗包只是入栏物品，不立即回血）
	await _case()
	RunState.add_gold(1000)
	RunState.hp = 40
	_inv_emits = 0
	_expect_str("buy fertilizer ok", RunState.buy_item("fertilizer"), "")
	_expect_int("fertilizer costs 10", RunState.gold, 990)
	_expect_slot("bought fertilizer", 0, "fertilizer", -1, -1)
	_expect_int("fertilizer auto-selected", RunState.get_selected_slot(), 0)
	_expect_int("fertilizer buy emits once", _inv_emits, 1)
	_inv_emits = 0
	_expect_str("buy medkit ok", RunState.buy_item("medkit"), "")
	_expect_int("medkit costs 30", RunState.gold, 960)
	_expect_slot("bought medkit", 1, "medkit", -1, -1)
	_expect_int("medkit auto-selected", RunState.get_selected_slot(), 1)
	_expect_int("medkit buy emits once", _inv_emits, 1)
	_expect_int("buying medkit does not heal", RunState.hp, 40)
	_expect_int("buying medkit keeps earlier fertilizer", RunState.get_item_count("fertilizer"), 1)
	# 入第一个空槽（前面有物品、中间有空位）
	await _case()
	RunState.add_gold(100)
	RunState.add_item("fertilizer")
	RunState.add_item("fertilizer")
	RunState.add_item("fertilizer")
	RunState.remove_item_at(1)
	RunState.select_slot(4)
	_expect_str("buy into first free slot ok", RunState.buy_item("carrot_seed"), "")
	_expect_slot("new item in first free slot 1", 1, "carrot_seed", -1, -1)
	_expect_int("new item slot auto-selected", RunState.get_selected_slot(), 1)
	_expect_str("slot 2 still fertilizer", _slot_id(2), "fertilizer")
	# 金币不足：文案 + 不扣钱 + 不改库存 + 不 emit
	await _case()
	RunState.add_gold(19)
	_inv_emits = 0
	_expect_str("20-gold item with 19 gold rejected", RunState.buy_item("pitchfork"), "金币不足（需要 20 金）")
	_expect_int("insufficient gold keeps 19", RunState.gold, 19)
	_expect_int("insufficient gold adds nothing", RunState.get_item_count("pitchfork"), 0)
	_expect_int("insufficient gold emits nothing", _inv_emits, 0)
	_expect_int("insufficient gold keeps selection", RunState.get_selected_slot(), 0)
	RunState.add_gold(1)
	_expect_str("buy after reaching 20 gold ok", RunState.buy_item("pitchfork"), "")
	_expect_int("buy leaves 0 gold", RunState.gold, 0)
	_expect_slot("pitchfork bought at 20 gold", 0, "pitchfork", -1, -1)
	# 金币不足文案按价格：手枪 150 / 步枪 300 / 霸主种子 250（解锁后）
	await _case()
	RunState.add_gold(149)
	_expect_str("pistol needs 150", RunState.buy_item("pistol"), "金币不足（需要 150 金）")


func _shop_full_and_order() -> void:
	# 满格拒绝（先满足金币充足）：文案、不扣钱、不 emit、不改库存
	await _case()
	_fill_inventory()
	RunState.add_gold(1000)
	RunState.select_slot(0)
	_inv_emits = 0
	_expect_str("full inventory rejects pitchfork", RunState.buy_item("pitchfork"), "物品栏已满（5/5），无法购买（先丢弃或交付一件物品）")
	_expect_int("full reject keeps gold", RunState.gold, 1000)
	_expect_int("full reject emits nothing", _inv_emits, 0)
	_expect_int("full reject keeps fertilizer 5", RunState.get_item_count("fertilizer"), 5)
	_expect_int("full reject keeps selection", RunState.get_selected_slot(), 0)
	_expect_str("full inventory rejects pistol", RunState.buy_item("pistol"), "物品栏已满（5/5），无法购买（先丢弃或交付一件物品）")
	_expect_int("full reject pistol keeps gold", RunState.gold, 1000)
	# 锁定优先于满格：满格 + 锁定 → lock_hint（不扣钱）
	_expect_str("full + locked shows lock hint", RunState.buy_item("pumpkin_seed"), "未解锁：获得基础核心后解锁")
	_expect_str("full + locked boss shows lock hint", RunState.buy_item("boss_seed"), "未解锁：获得强化核心后解锁")
	_expect_int("locked full buys keep gold", RunState.gold, 1000)

	# 校验顺序：金币 → 非步枪满格（金币不足优先于满格）
	await _case()
	_fill_inventory()
	_inv_emits = 0
	_expect_str("full + no gold shows gold error first", RunState.buy_item("pitchfork"), "金币不足（需要 20 金）")
	_expect_int("order check keeps gold 0", RunState.gold, 0)
	_expect_int("order check emits nothing", _inv_emits, 0)
	# 校验顺序：未知 → 锁定；锁定 → 金币（锁定优先）
	await _case()
	_expect_str("locked + no gold shows lock hint (pumpkin)", RunState.buy_item("pumpkin_seed"), "未解锁：获得基础核心后解锁")
	_expect_str("locked + no gold shows lock hint (boss)", RunState.buy_item("boss_seed"), "未解锁：获得强化核心后解锁")
	# 步枪：无核心 → 核心文案优先于金币不足
	await _case()
	_inv_emits = 0
	_expect_str("rifle without core + no gold shows core error", RunState.buy_item("rifle"), "需要 1 个基础核心（放在物品栏内）才能购买步枪")
	_expect_int("rifle core error keeps gold 0", RunState.gold, 0)
	_expect_int("rifle core error emits nothing", _inv_emits, 0)
	# 步枪：有核心但金币不足 → 金币文案，不消耗核心
	await _case()
	RunState.add_item("base_core", 150)
	_inv_emits = 0
	_expect_str("rifle with core but 0 gold shows gold error", RunState.buy_item("rifle"), "金币不足（需要 300 金）")
	_expect_int("rifle gold error keeps core", RunState.get_item_count("base_core"), 1)
	_expect_int("rifle gold error emits nothing", _inv_emits, 0)
	# 步枪：有核心 + 金币不足 1 → 仍金币文案
	await _case()
	RunState.add_item("base_core", 150)
	RunState.add_gold(299)
	_expect_str("rifle 299 gold rejected", RunState.buy_item("rifle"), "金币不足（需要 300 金）")
	_expect_int("rifle 299 keeps core", RunState.get_item_count("base_core"), 1)
	_expect_int("rifle 299 keeps gold", RunState.gold, 299)
	# 步枪：非步枪商品满格/金币顺序已覆盖；未知商品不 emit、不扣钱
	await _case()
	RunState.add_gold(500)
	_inv_emits = 0
	_expect_str("unknown product rejected", RunState.buy_item("banana"), "未知商品")
	_expect_int("unknown keeps gold", RunState.gold, 500)
	_expect_int("unknown emits nothing", _inv_emits, 0)


func _shop_rifle_rules() -> void:
	# 步枪：消耗 5 格内价值最低的基础核心；新步枪放第一个空槽并自动选中；只消耗 1 个
	await _case()
	RunState.add_gold(300)
	RunState.add_item("base_core", 150)  # slot 0
	RunState.add_item("base_core", 108)  # slot 1  ← 最低
	RunState.add_item("base_core", 132)  # slot 2
	RunState.select_slot(0)
	_inv_emits = 0
	_expect_str("rifle bought with core+gold", RunState.buy_item("rifle"), "")
	_expect_int("rifle costs 300", RunState.gold, 0)
	_expect_int("rifle buy emits once", _inv_emits, 1)
	_expect_int("rifle consumed exactly one core", RunState.get_item_count("base_core"), 2)
	_expect_bool("lowest core 108 consumed", not RunState.get_slot(0).is_empty() and int(RunState.get_slot(0).get("value", -1)) == 150, true)
	_expect_bool("kept core 132", _slot_id(2) == "base_core" and _slot_value(2) == 132, true)
	_expect_int("rifle goes to first free slot (consumed slot 1)", RunState.find_item_slot("rifle"), 1)
	_expect_slot("rifle ammo 30", 1, "rifle", -1, 30)
	_expect_int("rifle auto-selected", RunState.get_selected_slot(), 1)
	_expect_int("slots after rifle", RunState.get_item_count("rifle"), 1)

	# 同值任取：两个 150 → 消耗一个，剩一个 150
	await _case()
	RunState.add_gold(300)
	RunState.add_item("base_core", 150)
	RunState.add_item("base_core", 150)
	_expect_str("rifle with equal-value cores ok", RunState.buy_item("rifle"), "")
	_expect_int("equal-value leaves one core", RunState.get_item_count("base_core"), 1)
	_expect_int("equal-value core still 150", _slot_value(RunState.find_item_slot("base_core")), 150)
	_expect_int("equal-value rifle count 1", RunState.get_item_count("rifle"), 1)

	# 原 5 格全满（含基础核心）也可买：消耗最低核心腾位 → 步枪放该空位
	await _case()
	RunState.add_gold(300)
	RunState.add_item("base_core", 150)  # 0
	RunState.add_item("base_core", 108)  # 1 ← 最低
	RunState.add_item("fertilizer")      # 2
	RunState.add_item("fertilizer")      # 3
	RunState.add_item("fertilizer")      # 4
	RunState.select_slot(4)
	_expect_bool("full inventory before rifle", not RunState.has_free_slot(), true)
	_inv_emits = 0
	_expect_str("rifle bought from full inventory", RunState.buy_item("rifle"), "")
	_expect_int("full rifle consumes lowest core", RunState.get_item_count("base_core"), 1)
	_expect_bool("full rifle kept 150 core", _slot_id(0) == "base_core" and _slot_value(0) == 150, true)
	_expect_str("full rifle lands in freed slot 1", _slot_id(1), "rifle")
	_expect_int("full rifle auto-selected 1", RunState.get_selected_slot(), 1)
	_expect_int("full rifle emits once", _inv_emits, 1)
	_expect_int("full rifle keeps 3 fertilizers", RunState.get_item_count("fertilizer"), 3)
	_expect_int("inventory still full", RunState.get_item_count("rifle") + RunState.get_item_count("base_core") + RunState.get_item_count("fertilizer"), 5)
	_expect_int("full rifle gold", RunState.gold, 0)

	# 步枪不消耗强化核心；只消耗基础核心
	await _case()
	RunState.add_gold(300)
	RunState.add_item("elite_core", 450)  # 0
	RunState.add_item("base_core", 150)   # 1
	_expect_str("rifle with elite+base ok", RunState.buy_item("rifle"), "")
	_expect_int("rifle keeps elite core", RunState.get_item_count("elite_core"), 1)
	_expect_int("rifle kept elite value 450", _slot_value(0), 450)
	_expect_int("rifle consumed base core", RunState.get_item_count("base_core"), 0)
	_expect_int("rifle count 1", RunState.get_item_count("rifle"), 1)
	_expect_str("rifle slot 1", _slot_id(1), "rifle")

	# 可重复购买步枪（不检查已拥有）：三个基础核心 → 三把步枪
	await _case()
	RunState.add_gold(900)
	RunState.add_item("base_core", 150)
	RunState.add_item("base_core", 150)
	RunState.add_item("base_core", 150)
	_expect_str("rifle #1 ok", RunState.buy_item("rifle"), "")
	_expect_int("gold after rifle #1", RunState.gold, 600)
	_expect_str("rifle #2 ok", RunState.buy_item("rifle"), "")
	_expect_int("gold after rifle #2", RunState.gold, 300)
	_expect_str("rifle #3 ok", RunState.buy_item("rifle"), "")
	_expect_int("gold after rifle #3", RunState.gold, 0)
	_expect_int("three rifles", RunState.get_item_count("rifle"), 3)
	_expect_int("cores all consumed", RunState.get_item_count("base_core"), 0)
	_expect_bool("rifles in slots 0..2", _item_ids() == ["rifle", "rifle", "rifle", "", ""], true)
	_expect_int("last rifle selected", RunState.get_selected_slot(), 2)
	# 步枪不要求核心相邻/在选中槽：核心在其他槽也会被消耗；选中槽不变为消耗槽
	await _case()
	RunState.add_gold(300)
	RunState.add_item("pistol")            # 0
	RunState.add_item("fertilizer")        # 1
	RunState.add_item("base_core", 150)    # 2
	RunState.add_item("base_core", 108)    # 3 ← 最低（未选中）
	RunState.select_slot(0)
	_expect_str("rifle consumes non-selected core", RunState.buy_item("rifle"), "")
	_expect_bool("non-selected lowest core 108 consumed; 150 core kept", _slot_id(2) == "base_core" and _slot_value(2) == 150 and RunState.get_item_count("base_core") == 1, true)
	_expect_str("rifle lands in slot 3", _slot_id(3), "rifle")
	_expect_int("rifle selected slot 3", RunState.get_selected_slot(), 3)
	_expect_str("pistol untouched", _slot_id(0), "pistol")


func _shop_locks_and_reset() -> void:
	# 锁定拒绝：不扣钱、不入栏、不 emit、返回 lock_hint 原文
	await _case()
	RunState.add_gold(1000)
	_inv_emits = 0
	_expect_str("pumpkin_seed locked", RunState.buy_item("pumpkin_seed"), "未解锁：获得基础核心后解锁")
	_expect_int("pumpkin lock keeps gold", RunState.gold, 1000)
	_expect_str("boss_seed locked", RunState.buy_item("boss_seed"), "未解锁：获得强化核心后解锁")
	_expect_int("boss lock keeps gold", RunState.gold, 1000)
	_expect_int("locked buys emit nothing", _inv_emits, 0)
	_expect_bool("locked buys add nothing", RunState.get_item_count("pumpkin_seed") == 0 and RunState.get_item_count("boss_seed") == 0, true)

	# 解锁时机：基础核心入栏 → 南瓜种子解锁；强化核心入栏 → 霸主种子解锁
	await _case()
	RunState.add_gold(1000)
	RunState.add_item("base_core", 150)   # 0
	RunState.select_slot(0)
	_expect_bool("pumpkin unlocked after base core", RunState.is_shop_item_unlocked("pumpkin_seed"), true)
	_expect_bool("boss still locked after base core", RunState.is_shop_item_unlocked("boss_seed"), false)
	_inv_emits = 0
	_expect_str("pumpkin_seed buy ok", RunState.buy_item("pumpkin_seed"), "")
	_expect_int("pumpkin_seed costs 30", RunState.gold, 970)
	_expect_slot("bought pumpkin_seed", 1, "pumpkin_seed", -1, -1)
	_expect_int("pumpkin_seed auto-selected", RunState.get_selected_slot(), 1)
	_expect_int("pumpkin buy emits once", _inv_emits, 1)
	RunState.add_item("elite_core", 450)  # 2
	_expect_bool("boss unlocked after elite core", RunState.is_shop_item_unlocked("boss_seed"), true)
	_expect_bool("base core still in inventory after elite add", RunState.get_item_count("base_core"), 1)
	_inv_emits = 0
	_expect_str("boss_seed buy ok", RunState.buy_item("boss_seed"), "")
	_expect_int("boss_seed costs 250", RunState.gold, 720)
	_expect_slot("bought boss_seed", 3, "boss_seed", -1, -1)
	_expect_int("boss_seed auto-selected", RunState.get_selected_slot(), 3)
	_expect_int("boss buy emits once", _inv_emits, 1)
	_expect_int("boss_seed does not consume elite core", RunState.get_item_count("elite_core"), 1)

	# 重置重锁：reset_run 后再次锁定（无核心）
	await _case()
	RunState.add_item("base_core", 150)
	RunState.add_item("elite_core", 450)
	_expect_bool("unlocked before reset (pumpkin)", RunState.is_shop_item_unlocked("pumpkin_seed"), true)
	_expect_bool("unlocked before reset (boss)", RunState.is_shop_item_unlocked("boss_seed"), true)
	RunState.reset_run()
	_expect_bool("reset relocks pumpkin_seed", RunState.is_shop_item_unlocked("pumpkin_seed"), false)
	_expect_bool("reset relocks boss_seed", RunState.is_shop_item_unlocked("boss_seed"), false)
	_expect_str("after reset locked buy returns hint", RunState.buy_item("pumpkin_seed"), "未解锁：获得基础核心后解锁")
	_expect_int("relocked buy keeps gold", RunState.gold, 0)


func _shop_hud_pause_refresh() -> void:
	# 打开商店（暂停）→ 点击购买按钮 → 不恢复暂停/不等帧，HUD 槽位/选中/ItemInfo/金币立即刷新
	await _case()
	RunState.add_gold(100)
	_shop.call("open")
	_expect_bool("shop opens visible", bool(_shop.get("visible")), true)
	_expect_bool("shop open pauses tree", get_tree().paused, true)
	_expect_bool("shop pitchfork unlocked", bool(_shop.call("is_item_locked", "pitchfork")) == false, true)
	var pitchfork_button: Button = _shop.call("get_item_button", "pitchfork") as Button
	_expect_bool("shop has pitchfork button", pitchfork_button != null, true)
	if pitchfork_button != null:
		pitchfork_button.emit_signal("pressed")
	# 暂停中、未等帧：立即检查 HUD
	_expect_int("paused buy deducts gold", RunState.gold, 80)
	_expect_int("paused buy selected slot 0", RunState.get_selected_slot(), 0)
	_expect_slot("paused buy in slot 0", 0, "pitchfork", -1, -1)
	_expect_bool("tree still paused after buy", get_tree().paused, true)
	_expect_str("shop message after buy", str((_shop.get_node("Root/Center/Panel/Margin/VBox/Message") as Label).text), "已购买：草叉")
	_expect_str("shop gold label after buy", str((_shop.get_node("Root/Center/Panel/Margin/VBox/GoldLabel") as Label).text), "金币：80")
	var st1: Dictionary = _real_hud.call("get_item_slot_state", 1)
	_expect_str("hud paused slot1 item_id", str(st1.get("item_id", "")), "pitchfork")
	_expect_str("hud paused slot1 item_name", str(st1.get("item_name", "")), "草叉")
	_expect_bool("hud paused slot1 empty false", bool(st1.get("empty", true)), false)
	_expect_bool("hud paused slot1 selected true", bool(st1.get("selected", false)), true)
	_expect_str("hud paused slot1 style", str(st1.get("style", "")), "selected")
	_expect_str("hud paused slot1 number", str(st1.get("number", "")), "1")
	_expect_bool("hud paused slot1 has_icon", bool(st1.get("has_icon", false)), true)
	_expect_str("hud paused slot1 icon_item", str(st1.get("icon_item", "")), "pitchfork")
	_expect_bool("hud paused slot1 icon_is_fallback false", bool(st1.get("icon_is_fallback", true)), false)
	_expect_bool("hud paused slot1 is_seed false", bool(st1.get("is_seed", true)), false)
	_expect_bool("hud paused slot1 seed badge hidden", bool(st1.get("seed_badge_visible", true)), false)
	_expect_str("hud paused item info", str(_real_hud.call("get_item_info_text")), "当前物品：草叉\n左键：近战攻击")
	_expect_str("hud paused gold label", str((_real_hud.get_node("Root/GoldLabel") as Label).text), "金币 80")
	var st2: Dictionary = _real_hud.call("get_item_slot_state", 2)
	_expect_bool("hud paused slot2 empty", bool(st2.get("empty", false)), true)
	_expect_bool("hud paused slot2 not selected", bool(st2.get("selected", true)), false)
	_expect_str("hud paused slot2 style empty", str(st2.get("style", "")), "empty")
	_expect_str("hud paused slot2 number", str(st2.get("number", "")), "2")
	# 买种子（暂停中）：自动选中、种子角标/图标/ItemInfo 立即刷新
	var seed_button: Button = _shop.call("get_item_button", "carrot_seed") as Button
	_expect_bool("shop has carrot_seed button", seed_button != null, true)
	if seed_button != null:
		seed_button.emit_signal("pressed")
	_expect_int("paused seed buy gold 60", RunState.gold, 60)
	_expect_int("paused seed buy selected 1", RunState.get_selected_slot(), 1)
	_expect_slot("paused seed in slot 1", 1, "carrot_seed", -1, -1)
	var seed_state: Dictionary = _real_hud.call("get_item_slot_state", 2)
	_expect_str("hud seed slot item_id", str(seed_state.get("item_id", "")), "carrot_seed")
	_expect_bool("hud seed slot selected", bool(seed_state.get("selected", false)), true)
	_expect_bool("hud seed slot is_seed", bool(seed_state.get("is_seed", false)), true)
	_expect_bool("hud seed slot badge visible", bool(seed_state.get("seed_badge_visible", false)), true)
	_expect_str("hud seed slot badge text", str(seed_state.get("seed_badge_text", "")), "种")
	_expect_bool("hud seed slot has_icon", bool(seed_state.get("has_icon", false)), true)
	_expect_str("hud seed slot icon_item", str(seed_state.get("icon_item", "")), "carrot_seed")
	_expect_str("hud paused seed item info", str(_real_hud.call("get_item_info_text")), "当前物品：胡萝卜种子\n左键：种植 / 套种胡萝卜")
	var st1_after: Dictionary = _real_hud.call("get_item_slot_state", 1)
	_expect_bool("hud slot1 no longer selected", bool(st1_after.get("selected", true)), false)
	_expect_str("hud slot1 style normal", str(st1_after.get("style", "")), "normal")
	# 暂停中买锁定商品（直接调 _on_buy 绕过 disabled）：只提示解锁条件、不扣钱、不入栏
	var item_count_before := 0
	for i in range(5):
		if not RunState.get_slot(i).is_empty():
			item_count_before += 1
	_shop.call("_on_buy", "boss_seed")
	_expect_str("shop locked buy message", str((_shop.get_node("Root/Center/Panel/Margin/VBox/Message") as Label).text), "未解锁：获得强化核心后解锁")
	_expect_int("shop locked buy keeps gold 60", RunState.gold, 60)
	var item_count_after := 0
	for i in range(5):
		if not RunState.get_slot(i).is_empty():
			item_count_after += 1
	_expect_int("shop locked buy adds nothing", item_count_after, item_count_before)
	_expect_bool("shop still visible after locked buy", bool(_shop.get("visible")), true)
	# 关闭商店：恢复暂停/可见性
	_shop.call("close")
	_expect_bool("shop closes", bool(_shop.get("visible")), false)
	_expect_bool("shop close unpauses", get_tree().paused, false)
	_expect_str("hud after close keeps carrot seed info", str(_real_hud.call("get_item_info_text")), "当前物品：胡萝卜种子\n左键：种植 / 套种胡萝卜")

	# 暂停中买步枪（消耗另一格的基础核心）：HUD 槽位/选中/ItemInfo/金币立即刷新
	await _case()
	RunState.add_gold(400)
	RunState.add_item("base_core", 132)  # 0（价值最低，买步枪被消耗）
	RunState.add_item("fertilizer")      # 1
	RunState.select_slot(1)
	_shop.call("open")
	_expect_bool("rifle shop open pauses", get_tree().paused, true)
	var rifle_button: Button = _shop.call("get_item_button", "rifle") as Button
	_expect_bool("shop has rifle button", rifle_button != null, true)
	if rifle_button != null:
		rifle_button.emit_signal("pressed")
	_expect_int("paused rifle buy gold 100", RunState.gold, 100)
	_expect_slot("paused rifle in freed slot 0", 0, "rifle", -1, 30)
	_expect_int("paused rifle buy selected 0", RunState.get_selected_slot(), 0)
	_expect_int("paused rifle buy consumed core", RunState.get_item_count("base_core"), 0)
	_expect_str("paused rifle keeps fertilizer slot 1", _slot_id(1), "fertilizer")
	var rifle_state: Dictionary = _real_hud.call("get_item_slot_state", 1)
	_expect_str("hud paused rifle slot1 item_id", str(rifle_state.get("item_id", "")), "rifle")
	_expect_bool("hud paused rifle slot1 selected", bool(rifle_state.get("selected", false)), true)
	_expect_str("hud paused rifle item info", str(_real_hud.call("get_item_info_text")), "当前物品：步枪\n左键：射击（15 伤害 / 30 发）")
	_expect_str("hud paused rifle gold label", str((_real_hud.get_node("Root/GoldLabel") as Label).text), "金币 100")
	var fert_state: Dictionary = _real_hud.call("get_item_slot_state", 2)
	_expect_str("hud paused rifle keeps fertilizer slot2", str(fert_state.get("item_id", "")), "fertilizer")
	_expect_bool("hud paused rifle slot2 not selected", bool(fert_state.get("selected", true)), false)
	_expect_bool("tree still paused after rifle buy", get_tree().paused, true)
	_shop.call("close")
	_expect_bool("shop close after rifle unpauses", get_tree().paused, false)

# ================================================================ 3) E 拾取：蘑菇 / CorePickup / ItemPickup（无自动吸附、满格保留、提示/toast 逐字）

func _test_pickups() -> void:
	await _pickup_format_checks()
	await _pickup_mushroom_checks()
	await _pickup_core_checks()
	await _pickup_item_pickup_checks()
	await _pickup_boss_core_checks()


func _pickup_format_checks() -> void:
	await _case()
	_expect_str("pickup prompt mushroom", RunState.format_pickup_prompt("mushroom", 20), "按 E 拾取 蘑菇（价值 20 金）")
	_expect_str("pickup prompt carrot", RunState.format_pickup_prompt("carrot", 45), "按 E 拾取 胡萝卜（价值 45 金）")
	_expect_str("pickup prompt pumpkin", RunState.format_pickup_prompt("pumpkin", 82), "按 E 拾取 南瓜（价值 82 金）")
	_expect_str("pickup prompt base_core", RunState.format_pickup_prompt("base_core", 132), "按 E 拾取 基础核心（价值 132 金）")
	_expect_str("pickup prompt elite_core", RunState.format_pickup_prompt("elite_core", 450), "按 E 拾取 强化核心（价值 450 金）")
	_expect_str("pickup prompt pistol", RunState.format_pickup_prompt("pistol"), "按 E 拾取 手枪")
	_expect_str("pickup prompt pitchfork", RunState.format_pickup_prompt("pitchfork"), "按 E 拾取 草叉")
	_expect_str("pickup prompt boss_seed", RunState.format_pickup_prompt("boss_seed"), "按 E 拾取 霸主种子")
	_expect_str("pickup prompt medkit", RunState.format_pickup_prompt("medkit"), "按 E 拾取 医疗包")
	_expect_str("pickup prompt fertilizer", RunState.format_pickup_prompt("fertilizer"), "按 E 拾取 肥料")
	_expect_str("pickup prompt boss_core", RunState.format_pickup_prompt("boss_core"), "按 E 拾取 霸主核心")
	_expect_str("pickup toast mushroom", RunState.format_pickup_toast("mushroom", 20), "拾取 蘑菇（价值 20 金）")
	_expect_str("pickup toast carrot", RunState.format_pickup_toast("carrot", 45), "拾取 胡萝卜（价值 45 金）")
	_expect_str("pickup toast base_core", RunState.format_pickup_toast("base_core", 132), "拾取 基础核心（价值 132 金）")
	_expect_str("pickup toast pistol", RunState.format_pickup_toast("pistol"), "拾取 手枪")
	_expect_str("pickup toast boss_seed", RunState.format_pickup_toast("boss_seed"), "拾取 霸主种子")
	_expect_str("pickup toast boss_core", RunState.format_pickup_toast("boss_core"), "拾取 霸主核心")
	_expect_str("pickup prompt mushroom default value", RunState.format_pickup_prompt("mushroom"), "按 E 拾取 蘑菇（价值 20 金）")
	_expect_str("pickup prompt base_core default value", RunState.format_pickup_prompt("base_core"), "按 E 拾取 基础核心（价值 150 金）")


func _pickup_mushroom_checks() -> void:
	# 蘑菇：E 拾取入第一空槽、不自动选中、toast 逐字；靠近不按 E 不自动入栏
	await _case()
	RunState.select_slot(2)
	var mushroom := MUSHROOM_SCENE.instantiate() as Node3D
	add_child(mushroom)
	mushroom.global_position = Vector3(0.0, 0.05, 1.2)
	_trash.append(mushroom)
	_expect_bool("mushroom in mushrooms group", mushroom.is_in_group("mushrooms"), true)
	_expect_bool("mushroom in interactables group", mushroom.is_in_group("interactables"), true)
	_expect_bool("mushroom is Interactable", mushroom is Interactable, true)
	_expect_bool("mushroom interaction_range 2.0", is_equal_approx(float(mushroom.get("interaction_range")), 2.0), true)
	_expect_str("mushroom prompt", str(mushroom.call("get_prompt", _player)), "按 E 拾取 蘑菇（价值 20 金）")
	_inv_emits = 0
	for i in range(4):
		await get_tree().physics_frame
	_expect_int("mushroom not auto-picked while near", RunState.get_item_count("mushroom"), 0)
	_expect_bool("mushroom still valid before E", is_instance_valid(mushroom), true)
	_expect_bool("mushroom still in groups before E", mushroom.is_in_group("mushrooms") and mushroom.is_in_group("interactables"), true)
	_expect_int("no inventory emit while hovering mushroom", _inv_emits, 0)
	# E（经 InteractionComponent 选最近可交互对象）
	_interaction.call("try_interact")
	_expect_slot("mushroom picked into first free slot 0", 0, "mushroom", 20, -1)
	_expect_int("mushroom pickup does not auto-select (stays 2)", RunState.get_selected_slot(), 2)
	_expect_str("mushroom pickup toast", _toast(), "拾取 蘑菇（价值 20 金）")
	_expect_int("mushroom pickup emits once", _inv_emits, 1)
	_expect_bool("picked mushroom leaves mushrooms group", mushroom.is_in_group("mushrooms"), false)
	_expect_bool("picked mushroom leaves interactables group", mushroom.is_in_group("interactables"), false)
	await get_tree().process_frame
	await get_tree().process_frame
	_expect_bool("picked mushroom freed", not is_instance_valid(mushroom), true)
	_expect_bool("mushrooms group empty after pickup", get_tree().get_nodes_in_group("mushrooms").is_empty(), true)

	# 满格：E 失败 toast 逐字、实体保留、分组保留、不 emit；腾格后可拾取
	await _case()
	_fill_inventory()
	var full := MUSHROOM_SCENE.instantiate() as Node3D
	add_child(full)
	full.global_position = Vector3(0.0, 0.05, 1.2)
	_trash.append(full)
	_inv_emits = 0
	full.call("interact", _player)
	_expect_str("full mushroom toast", _toast(), MUSHROOM_FULL_TOAST)
	_expect_int("full mushroom pickup adds nothing", RunState.get_item_count("mushroom"), 0)
	_expect_int("full mushroom pickup emits nothing", _inv_emits, 0)
	_expect_bool("full mushroom stays in mushrooms group", full.is_in_group("mushrooms"), true)
	_expect_bool("full mushroom stays in interactables group", full.is_in_group("interactables"), true)
	_expect_bool("full mushroom still valid", is_instance_valid(full), true)
	await get_tree().process_frame
	_expect_bool("full mushroom still valid next frame", is_instance_valid(full), true)
	RunState.remove_item_at(4)  # 腾出 slot 4（未选中，不跳转）
	full.call("interact", _player)
	_expect_slot("mushroom picked after freeing slot 4", 4, "mushroom", 20, -1)
	_expect_str("mushroom pickup toast after free", _toast(), "拾取 蘑菇（价值 20 金）")
	await get_tree().process_frame
	await get_tree().process_frame
	_expect_bool("picked mushroom freed after retry", not is_instance_valid(full), true)


func _pickup_core_checks() -> void:
	# 基础核心：无自动吸附/自动入栏；E 入栏保留价值、置 guide 标记、组清理
	await _case()
	RunState.select_slot(3)
	var core := CORE_PICKUP_SCENE.instantiate() as Node3D
	core.call("setup", 132, "normal")
	add_child(core)
	core.global_position = Vector3(0.6, 0.3, 0.8)
	_trash.append(core)
	_expect_bool("core in cores group", core.is_in_group("cores"), true)
	_expect_bool("core in interactables group", core.is_in_group("interactables"), true)
	_expect_bool("core is Interactable", core is Interactable, true)
	_expect_bool("core interaction_range 2.0", is_equal_approx(float(core.get("interaction_range")), 2.0), true)
	_expect_str("base core prompt", str(core.call("get_prompt", _player)), "按 E 拾取 基础核心（价值 132 金）")
	var core_pos := core.global_position
	_inv_emits = 0
	for i in range(8):
		await get_tree().physics_frame
	# 无自动吸附 / 自动入包：等待若干物理帧后位置不变、仍在原地、物品栏为空、guide 标记不置
	_expect_bool("core position unchanged (no attract)", core.global_position.is_equal_approx(core_pos), true)
	_expect_bool("core stays in cores group (no auto pickup)", core.is_in_group("cores"), true)
	_expect_bool("core stays in interactables group (no auto pickup)", core.is_in_group("interactables"), true)
	_expect_bool("core still valid (no auto pickup)", is_instance_valid(core), true)
	_expect_int("no core auto-added to inventory", RunState.get_item_count("base_core"), 0)
	_expect_bool("no base guide flag from auto pickup", RunState.guide_base_core_obtained, false)
	_expect_int("no inventory emit while hovering core", _inv_emits, 0)
	# E：经 InteractionComponent 拾取
	_interaction.call("try_interact")
	_expect_slot("base core picked with value 132", 0, "base_core", 132, -1)
	_expect_bool("base core sets guide flag", RunState.guide_base_core_obtained, true)
	_expect_int("base core -> guide group 2", RunState.get_guide_group(), 2)
	_expect_int("base core pickup does not auto-select (stays 3)", RunState.get_selected_slot(), 3)
	_expect_str("base core pickup toast", _toast(), "拾取 基础核心（价值 132 金）")
	_expect_int("base core pickup emits once", _inv_emits, 1)
	_expect_bool("picked core leaves cores group", core.is_in_group("cores"), false)
	_expect_bool("picked core leaves interactables group", core.is_in_group("interactables"), false)
	await get_tree().process_frame
	await get_tree().process_frame
	_expect_bool("picked core freed", not is_instance_valid(core), true)
	_expect_bool("cores group empty", get_tree().get_nodes_in_group("cores").is_empty(), true)

	# 强化核心：E 拾取 → elite_core 保留价值 450 + guide 标记（组 3）
	await _case()
	RunState.select_slot(4)
	var elite := CORE_PICKUP_SCENE.instantiate() as Node3D
	elite.call("setup", 450, "elite")
	add_child(elite)
	elite.global_position = Vector3(0.0, 0.3, 1.0)
	_trash.append(elite)
	_expect_str("elite core prompt", str(elite.call("get_prompt", _player)), "按 E 拾取 强化核心（价值 450 金）")
	_inv_emits = 0
	elite.call("interact", _player)
	_expect_slot("elite core picked with value 450", 0, "elite_core", 450, -1)
	_expect_bool("elite core sets guide flag", RunState.guide_elite_core_obtained, true)
	_expect_bool("elite core does not set base flag", RunState.guide_base_core_obtained, false)
	_expect_int("elite core -> guide group 3", RunState.get_guide_group(), 3)
	_expect_int("elite core pickup does not auto-select (stays 4)", RunState.get_selected_slot(), 4)
	_expect_str("elite core pickup toast", _toast(), "拾取 强化核心（价值 450 金）")
	_expect_int("elite core pickup emits once", _inv_emits, 1)
	_expect_bool("picked elite leaves cores/interactables", not elite.is_in_group("cores") and not elite.is_in_group("interactables"), true)
	await get_tree().process_frame
	await get_tree().process_frame
	_expect_bool("picked elite freed", not is_instance_valid(elite), true)

	# 满格：E 失败 toast 逐字、实体保留、不置 guide 标记；腾格后可拾取（价值原样）
	await _case()
	_fill_inventory()
	var full_core := CORE_PICKUP_SCENE.instantiate() as Node3D
	full_core.call("setup", 378, "elite")
	add_child(full_core)
	full_core.global_position = Vector3(0.0, 0.3, 1.2)
	_trash.append(full_core)
	var full_pos := full_core.global_position
	_inv_emits = 0
	full_core.call("interact", _player)
	_expect_str("full core toast", _toast(), "物品栏已满（5/5），无法拾取")
	_expect_int("full core adds nothing", RunState.get_item_count("elite_core"), 0)
	_expect_bool("full core does not set guide flag", RunState.guide_elite_core_obtained, false)
	_expect_int("full core emits nothing", _inv_emits, 0)
	_expect_bool("full core stays in cores/interactables", full_core.is_in_group("cores") and full_core.is_in_group("interactables"), true)
	await get_tree().physics_frame
	_expect_bool("full core still valid and in place", is_instance_valid(full_core) and full_core.global_position.is_equal_approx(full_pos), true)
	RunState.remove_item_at(0)  # 选中槽 0 被移除 → 自动选 1；slot 0 空出
	full_core.call("interact", _player)
	_expect_slot("elite core picked after freeing slot 0", 0, "elite_core", 378, -1)
	_expect_bool("elite guide flag set on retry", RunState.guide_elite_core_obtained, true)
	_expect_str("elite core pickup toast after free", _toast(), "拾取 强化核心（价值 378 金）")
	_expect_int("elite core retry does not auto-select (selected 1)", RunState.get_selected_slot(), 1)
	await get_tree().process_frame
	await get_tree().process_frame
	_expect_bool("full core freed after retry", not is_instance_valid(full_core), true)


func _pickup_item_pickup_checks() -> void:
	# 直接实例化的 ItemPickup：提示/toast、价值/弹药保留、无自动吸附、满格保留、组清理
	await _case()
	RunState.select_slot(2)
	var pistol_pickup := ITEM_PICKUP_SCENE.instantiate() as Node3D
	add_child(pistol_pickup)
	pistol_pickup.global_position = Vector3(0.0, 0.0, 1.0)
	pistol_pickup.call("setup", {"item_id": "pistol", "name": "手枪", "value": -1, "ammo": 3})
	_trash.append(pistol_pickup)
	_expect_bool("item pickup is Node3D", pistol_pickup is Node3D, true)
	_expect_bool("item pickup not CollisionObject3D", not (pistol_pickup is CollisionObject3D), true)
	_expect_bool("item pickup subtree has no collision object", _has_collision_object(pistol_pickup), false)
	_expect_bool("item pickup in item_pickups group", pistol_pickup.is_in_group("item_pickups"), true)
	_expect_bool("item pickup in interactables group", pistol_pickup.is_in_group("interactables"), true)
	_expect_bool("item pickup interaction_range 2.0", is_equal_approx(float(pistol_pickup.get("interaction_range")), 2.0), true)
	_expect_str("item pickup prompt pistol", str(pistol_pickup.call("get_prompt", _player)), "按 E 拾取 手枪")
	_expect_int("item pickup saved ammo 3", int(pistol_pickup.call("get_ammo")), 3)
	_expect_bool("item pickup setup created visual", pistol_pickup.call("get_visual_node") != null, true)
	_inv_emits = 0
	for i in range(5):
		await get_tree().physics_frame
	_expect_int("item pickup not auto-collected", RunState.get_item_count("pistol"), 0)
	_expect_bool("item pickup stays valid/groups before E", is_instance_valid(pistol_pickup) and pistol_pickup.is_in_group("item_pickups") and pistol_pickup.is_in_group("interactables"), true)
	_interaction.call("try_interact")
	_expect_slot("pistol pickup preserves ammo 3", 0, "pistol", -1, 3)
	_expect_int("item pickup does not auto-select (stays 2)", RunState.get_selected_slot(), 2)
	_expect_str("item pickup toast pistol", _toast(), "拾取 手枪")
	_expect_int("item pickup emits once", _inv_emits, 1)
	_expect_bool("picked item pickup leaves groups", not pistol_pickup.is_in_group("item_pickups") and not pistol_pickup.is_in_group("interactables"), true)
	await get_tree().process_frame
	await get_tree().process_frame
	_expect_bool("picked item pickup freed", not is_instance_valid(pistol_pickup), true)

	# 价值保留（carrot 45，非默认）、setup 在入树前调用也工作、提示逐字
	await _case()
	var carrot_pickup := ITEM_PICKUP_SCENE.instantiate() as Node3D
	carrot_pickup.call("setup", {"item_id": "carrot", "name": "胡萝卜", "value": 45, "ammo": -1})
	add_child(carrot_pickup)  # setup 先于入树
	carrot_pickup.global_position = Vector3(0.0, 0.0, 1.0)
	_trash.append(carrot_pickup)
	_expect_str("item pickup prompt carrot with value", str(carrot_pickup.call("get_prompt", _player)), "按 E 拾取 胡萝卜（价值 45 金）")
	_expect_bool("item pickup setup before tree builds visual", carrot_pickup.call("get_visual_node") != null, true)
	carrot_pickup.call("interact", _player)
	_expect_slot("carrot pickup preserves value 45", 0, "carrot", 45, -1)
	_expect_str("item pickup toast carrot", _toast(), "拾取 胡萝卜（价值 45 金）")
	await get_tree().process_frame
	await get_tree().process_frame
	_expect_bool("carrot pickup freed", not is_instance_valid(carrot_pickup), true)

	# 满格：toast、保留、分组保留、不 emit；腾格后再拾取
	await _case()
	_fill_inventory()
	RunState.select_slot(0)
	var mushroom_pickup := ITEM_PICKUP_SCENE.instantiate() as Node3D
	add_child(mushroom_pickup)
	mushroom_pickup.global_position = Vector3(0.0, 0.0, 1.0)
	mushroom_pickup.call("setup", {"item_id": "mushroom", "name": "蘑菇", "value": 20, "ammo": -1})
	_trash.append(mushroom_pickup)
	_expect_str("item pickup prompt mushroom with value", str(mushroom_pickup.call("get_prompt", _player)), "按 E 拾取 蘑菇（价值 20 金）")
	_inv_emits = 0
	mushroom_pickup.call("interact", _player)
	_expect_str("full item pickup toast", _toast(), HUD_PICKUP_FULL_TOAST)
	_expect_int("full item pickup adds nothing", RunState.get_item_count("mushroom"), 0)
	_expect_int("full item pickup emits nothing", _inv_emits, 0)
	_expect_bool("full item pickup stays in groups", mushroom_pickup.is_in_group("item_pickups") and mushroom_pickup.is_in_group("interactables"), true)
	await get_tree().process_frame
	_expect_bool("full item pickup still valid next frame", is_instance_valid(mushroom_pickup), true)
	RunState.remove_item_at(0)  # 移除选中槽 0 → 自动选 1
	mushroom_pickup.call("interact", _player)
	_expect_slot("mushroom pickup after freeing slot 0", 0, "mushroom", 20, -1)
	_expect_int("pickup retry does not auto-select (selected 1)", RunState.get_selected_slot(), 1)
	_expect_str("item pickup toast after free", _toast(), "拾取 蘑菇（价值 20 金）")
	await get_tree().process_frame
	await get_tree().process_frame
	_expect_bool("mushroom pickup freed after retry", not is_instance_valid(mushroom_pickup), true)

	# 暂停中 ItemPickup 不响应（不消耗、不入栏、保留实体）
	await _case()
	var paused_pickup := ITEM_PICKUP_SCENE.instantiate() as Node3D
	add_child(paused_pickup)
	paused_pickup.global_position = Vector3(0.0, 0.0, 1.0)
	paused_pickup.call("setup", {"item_id": "fertilizer", "name": "肥料", "value": -1, "ammo": -1})
	_trash.append(paused_pickup)
	get_tree().paused = true
	paused_pickup.call("interact", _player)
	get_tree().paused = false
	_expect_int("paused item pickup adds nothing", RunState.get_item_count("fertilizer"), 0)
	_expect_bool("paused item pickup stays", is_instance_valid(paused_pickup) and paused_pickup.is_in_group("item_pickups"), true)


# ================================================================ 3c) 霸主核心 ItemPickup（D-026）

func _pickup_boss_core_checks() -> void:
	# E 拾取霸主核心：无价值/无弹药、不自动选中、不推进阶段、toast 逐字；模型模式为 Jewel.glb
	await _case()
	RunState.select_slot(2)
	var boss_pickup := ITEM_PICKUP_SCENE.instantiate() as Node3D
	add_child(boss_pickup)
	boss_pickup.global_position = Vector3(0.0, 0.0, 1.0)
	boss_pickup.call("setup", {"item_id": "boss_core", "name": "霸主核心", "value": -1, "ammo": -1})
	_trash.append(boss_pickup)
	_expect_str("boss_core pickup prompt exact", str(boss_pickup.call("get_prompt", _player)), "按 E 拾取 霸主核心")
	_expect_int("boss_core pickup stores value -1", int(boss_pickup.call("get_value")), -1)
	_expect_int("boss_core pickup stores ammo -1", int(boss_pickup.call("get_ammo")), -1)
	_expect_str("boss_core pickup visual mode model", str(boss_pickup.call("get_visual_mode")), "model")
	_expect_bool("boss_core pickup is not fallback", bool(boss_pickup.call("is_visual_fallback")), false)
	var boss_visual: Node = boss_pickup.call("get_visual_node") as Node
	var boss_model: Node = boss_visual.find_child("Model", true, false) if boss_visual != null else null
	_expect_bool("boss_core pickup Jewel model loaded", boss_model != null and str((boss_model as Node).get_child(0).name).contains("Jewel"), true)
	_inv_emits = 0
	boss_pickup.call("interact", _player)
	_expect_slot("boss_core picked into first free slot 0", 0, "boss_core", -1, -1)
	_expect_int("boss_core pickup does not auto-select (stays 2)", RunState.get_selected_slot(), 2)
	_expect_str("boss_core pickup toast exact", _toast(), "拾取 霸主核心")
	_expect_int("boss_core pickup emits once", _inv_emits, 1)
	_expect_bool("boss_core pickup sets no guide flags", RunState.guide_mushroom_delivered == false and RunState.guide_base_core_obtained == false and RunState.guide_elite_core_obtained == false, true)
	_expect_bool("boss_core pickup leaves groups", not boss_pickup.is_in_group("item_pickups") and not boss_pickup.is_in_group("interactables"), true)
	await get_tree().process_frame
	await get_tree().process_frame
	_expect_bool("boss_core pickup freed", not is_instance_valid(boss_pickup), true)

	# Q 丢弃霸主核心 → ItemPickup 保留 value=-1/ammo=-1；E 拾回 toast 逐字
	await _case()
	RunState.add_item("boss_core")
	RunState.select_slot(0)
	_expect_bool("drop boss_core via Q", bool(_tool.call("debug_drop_item")), true)
	_expect_str("boss_core drop toast exact", _toast(), "丢弃 霸主核心")
	_expect_int("boss_core drop empties inventory", RunState.get_item_count("boss_core"), 0)
	var dropped_boss := _last_pickup()
	_expect_bool("boss_core drop creates ItemPickup", dropped_boss != null, true)
	if dropped_boss != null:
		_trash.append(dropped_boss)
		_expect_str("dropped boss_core item id", str(dropped_boss.call("get_item_id")), "boss_core")
		_expect_int("dropped boss_core value -1", int(dropped_boss.call("get_value")), -1)
		_expect_int("dropped boss_core ammo -1", int(dropped_boss.call("get_ammo")), -1)
		_expect_str("dropped boss_core prompt", str(dropped_boss.call("get_prompt", _player)), "按 E 拾取 霸主核心")
		dropped_boss.call("interact", _player)
		_expect_slot("boss_core picked back with -1/-1", 0, "boss_core", -1, -1)
		_expect_str("picked boss_core toast", _toast(), "拾取 霸主核心")
		await get_tree().process_frame
		await get_tree().process_frame
		_expect_bool("dropped boss_core pickup freed", not is_instance_valid(dropped_boss), true)

	# 满 5 格：E 拾取失败、toast 逐字、实体留在地上且不 emit；腾格后可拾取
	await _case()
	_fill_inventory()
	RunState.select_slot(0)
	var full_pickup := ITEM_PICKUP_SCENE.instantiate() as Node3D
	add_child(full_pickup)
	full_pickup.global_position = Vector3(0.0, 0.0, 1.0)
	full_pickup.call("setup", {"item_id": "boss_core", "name": "霸主核心", "value": -1, "ammo": -1})
	_trash.append(full_pickup)
	_inv_emits = 0
	full_pickup.call("interact", _player)
	_expect_str("full boss_core pickup toast", _toast(), HUD_PICKUP_FULL_TOAST)
	_expect_int("full boss_core pickup adds nothing", RunState.get_item_count("boss_core"), 0)
	_expect_int("full boss_core pickup emits nothing", _inv_emits, 0)
	_expect_bool("full boss_core pickup stays in groups", full_pickup.is_in_group("item_pickups") and full_pickup.is_in_group("interactables"), true)
	await get_tree().process_frame
	_expect_bool("full boss_core pickup still valid next frame", is_instance_valid(full_pickup), true)
	RunState.remove_item_at(0)
	full_pickup.call("interact", _player)
	_expect_int("boss_core picked after freeing a slot", RunState.get_item_count("boss_core"), 1)
	_expect_str("boss_core pickup toast after free", _toast(), "拾取 霸主核心")
	await get_tree().process_frame
	await get_tree().process_frame
	_expect_bool("full boss_core pickup freed after retry", not is_instance_valid(full_pickup), true)


# ================================================================ 3b) MushroomSpawner 避障保留（Level01 短暂实例化）

func _test_spawner_avoidance() -> void:
	await _case()
	var level := LEVEL_SCENE.instantiate() as Node3D
	add_child(level)
	for frame in range(4):
		await get_tree().physics_frame
	_expect_bool("Level01 has no InventoryPanel node", level.get_node_or_null("InventoryPanel") == null and level.find_child("InventoryPanel", true, false) == null, true)
	_expect_bool("Level01 source has no InventoryPanel", FileAccess.get_file_as_string("res://Scenes/World/Level01.tscn").contains("InventoryPanel"), false)
	_expect_bool("Level01 keeps HUD/ShopPanel/ResultPanel", level.get_node_or_null("HUD") != null and level.get_node_or_null("ShopPanel") != null and level.get_node_or_null("ResultPanel") != null, true)
	var spawner := level.get_node_or_null("MushroomSpawner") as Node3D
	_expect_bool("Level01 has MushroomSpawner", spawner != null, true)
	if spawner == null:
		level.queue_free()
		await get_tree().process_frame
		return
	var spawn_y := float(spawner.get("spawn_y"))
	var avoid_radius := float(spawner.get("avoid_radius"))
	var player_radius := float(spawner.get("player_avoid_radius"))
	_expect_int("initial mushrooms spawned (3)", get_tree().get_nodes_in_group("mushrooms").size(), 3)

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

	# 3) 仍有足够空地可刷
	var open_spots := 0
	for ix in range(-13, 14, 2):
		for iz in range(-13, 14, 2):
			if bool(spawner.call("is_spawn_position_free", Vector3(ix, spawn_y, iz))):
				open_spots += 1
	_expect_bool("open spawn spots available (>40)", open_spots > 40, true)

	# 4) 批量随机生成 12 朵后逐朵校验：不落障碍/越界/贴近地块与玩家/彼此过近
	var before := get_tree().get_nodes_in_group("mushrooms").size()
	spawner.call("debug_spawn", 12)
	var spawned := get_tree().get_nodes_in_group("mushrooms")
	_expect_int("debug_spawn added 12 mushrooms", spawned.size() - before, 12)
	var inside_obstacle := 0
	var probe_blocked := 0
	var out_of_bounds := 0
	var near_plot := 0
	var near_player := 0
	var player_node := get_tree().get_first_node_in_group("player") as Node3D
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
			if _point_inside_expanded_box(pos, box, 0.15):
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
		if player_node != null:
			var dp := Vector2(pos.x - player_node.global_position.x, pos.z - player_node.global_position.z).length()
			if dp < player_radius - 0.01:
				near_player += 1
	_expect_int("mushrooms inside any obstacle AABB", inside_obstacle, 0)
	_expect_int("mushrooms blocked by physics probe", probe_blocked, 0)
	_expect_int("mushrooms outside spawn bounds / wrong height", out_of_bounds, 0)
	_expect_int("mushrooms too close to plots", near_plot, 0)
	_expect_int("mushrooms too close to players", near_player, 0)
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

	# 释放 Level01：场景内蘑菇/地块随场景清除，不残留到后续用例
	level.queue_free()
	await get_tree().process_frame
	await get_tree().process_frame
	_expect_bool("mushrooms cleaned up with level", get_tree().get_nodes_in_group("mushrooms").is_empty(), true)
	_expect_bool("boss_plots cleaned up with level", get_tree().get_nodes_in_group("boss_plots").is_empty(), true)
	_expect_bool("Level01 player removed with level", get_tree().get_nodes_in_group("player").size() == 1, true)


# ================================================================ 4) 收获（E）：作物变物品、不加金币、满格拒绝、混种不可收获、E 不只种植、收获物可交付

func _test_harvest() -> void:
	await _harvest_carrot()
	await _harvest_pumpkin_quality()
	await _harvest_full_inventory()
	await _harvest_mixed()
	await _harvest_e_does_not_plant()
	await _harvest_f_deliver()


func _harvest_carrot() -> void:
	await _case()
	RunState.add_gold(7)
	var plot := _new_plot(Vector3(0.0, 0.0, 1.0))
	plot.harvested.connect(_on_plot_harvested)
	_expect_str("plant carrot for harvest", _plant(plot, "carrot_seed"), "种下 胡萝卜（10 秒成熟；5 秒窗口内可早收 45 金，否则变异）")
	plot.call("water_crop")
	_advance_clean(plot, 10.2)
	_expect_int("carrot state MATURE", _plot_state(plot), CropGrowth.State.MATURE)
	_expect_contains("mature carrot prompt", str(plot.call("get_prompt", _player)), "胡萝卜：成熟可收割")
	_expect_contains("mature carrot prompt shows E/value", str(plot.call("get_prompt", _player)), "按 E 收获（价值 45 金）")
	RunState.select_slot(4)
	_inv_emits = 0
	_interaction.call("try_interact")  # E：玩家旁最近可交互对象 = 1.0m 地块
	_expect_slot("carrot harvested into first free slot 0", 0, "carrot", 45, -1)
	_expect_int("harvest does not add gold immediately", RunState.gold, 7)
	_expect_int("harvest does not auto-select (stays 4)", RunState.get_selected_slot(), 4)
	_expect_str("carrot harvest toast", _toast(), "提前收割 胡萝卜：价值 45 金（已放入物品栏）")
	_expect_int("harvest emits inventory_changed once", _inv_emits, 1)
	_expect_int("harvested signal gold 45", _last_harvest_gold, 45)
	_expect_int("harvested signal care 80", _last_harvest_care, 80)
	_expect_int("plot empty after harvest", _plot_state(plot), CropGrowth.State.EMPTY)
	_expect_str("plot prompt resets after harvest", str(plot.call("get_prompt", _player)), "空地：选中种子后按左键种植")
	# 预警期胡萝卜也可早收（固定 45）
	await _case()
	var plot2 := _new_plot(Vector3(0.0, 0.0, 1.0))
	plot2.harvested.connect(_on_plot_harvested)
	_plant(plot2, "carrot_seed")
	plot2.call("water_crop")
	_advance_clean(plot2, 16.0)  # 10s 成熟 + 5s 窗口 → MUTATING
	_expect_int("carrot state MUTATING", _plot_state(plot2), CropGrowth.State.MUTATING)
	_expect_bool("mutating carrot can harvest", _crop(plot2).can_harvest(), true)
	_expect_contains("mutating carrot prompt", str(plot2.call("get_prompt", _player)), "胡萝卜：异变预警")
	plot2.call("interact", _player)
	_expect_slot("mutating carrot harvested value 45", 0, "carrot", 45, -1)
	_expect_str("mutating carrot harvest toast", _toast(), "提前收割 胡萝卜：价值 45 金（已放入物品栏）")
	_expect_int("mutating harvest signal gold 45", _last_harvest_gold, 45)
	_expect_int("mutating carrot plot empty", _plot_state(plot2), CropGrowth.State.EMPTY)


func _harvest_pumpkin_quality() -> void:
	# care 80（浇水/无虫/不施肥）→ 60 × 1.36 = 81.6 → round 82
	await _case()
	var plot := _new_plot(Vector3(0.0, 0.0, 1.0))
	plot.harvested.connect(_on_plot_harvested)
	_plant(plot, "pumpkin_seed")
	plot.call("water_crop")
	_advance_clean(plot, 15.2)
	_expect_int("pumpkin state MATURE", _plot_state(plot), CropGrowth.State.MATURE)
	_expect_int("pumpkin care 80 (water, no pest)", _crop(plot).compute_care_score(), 80)
	_expect_int("pumpkin price 82 at care 80", _crop(plot).get_harvest_price(), 82)
	_expect_contains("mature pumpkin prompt", str(plot.call("get_prompt", _player)), "南瓜：成熟可收获")
	_expect_contains("mature pumpkin prompt shows quality/price", str(plot.call("get_prompt", _player)), "按 E 收获（品质 80，价值 82 金）")
	RunState.select_slot(2)
	_inv_emits = 0
	plot.call("interact", _player)
	_expect_slot("pumpkin harvested value 82", 0, "pumpkin", 82, -1)
	_expect_str("pumpkin harvest toast", _toast(), "收获 南瓜：价值 82 金 · 品质 80（已放入物品栏）")
	_expect_int("pumpkin harvest keeps gold 0", RunState.gold, 0)
	_expect_int("pumpkin harvest does not auto-select", RunState.get_selected_slot(), 2)
	_expect_int("pumpkin harvest emits once", _inv_emits, 1)
	_expect_int("pumpkin harvested signal gold 82", _last_harvest_gold, 82)
	_expect_int("pumpkin harvested signal care 80", _last_harvest_care, 80)
	_expect_int("pumpkin plot empty", _plot_state(plot), CropGrowth.State.EMPTY)

	# D-033：浇水 + 1 次施肥 + 无虫 → care 仍 80；直接收获 82 + 30 = 112；第 2 次施肥失败、不消耗
	await _case()
	var plot2 := _new_plot(Vector3(0.0, 0.0, 1.0))
	plot2.harvested.connect(_on_plot_harvested)
	_plant(plot2, "pumpkin_seed")
	_expect_str("D-033 pumpkin water toast", str(plot2.call("water_crop")), "浇水成功！")
	RunState.add_item("fertilizer")
	RunState.add_item("fertilizer")
	RunState.select_slot(RunState.find_item_slot("fertilizer"))
	_expect_str("D-033 pumpkin fertilize #1", str(plot2.call("fertilize_crop")), "施肥成功！")
	_expect_int("fertilize #1 consumes one", RunState.get_item_count("fertilizer"), 1)
	RunState.select_slot(RunState.find_item_slot("fertilizer"))
	_expect_str("D-033 pumpkin fertilize #2 rejected", str(plot2.call("fertilize_crop")), "施肥已达上限（1/1）")
	_expect_int("D-033 rejected fertilize keeps second fertilizer", RunState.get_item_count("fertilizer"), 1)
	_expect_bool("D-033 rejected fertilize keeps selected fertilizer", RunState.get_selected_item_id() == "fertilizer", true)
	_advance_clean(plot2, 15.2)
	_expect_int("D-033 pumpkin care stays 80 (water+fert, no pest)", _crop(plot2).compute_care_score(), 80)
	_expect_int("D-033 pumpkin price 112 with fertilize", _crop(plot2).get_harvest_price(), 112)
	_expect_contains("D-033 mature pumpkin prompt quality 80 value 112", str(plot2.call("get_prompt", _player)), "按 E 收获（品质 80，价值 112 金）")
	plot2.call("interact", _player)
	_expect_slot("D-033 pumpkin harvested value 112", 0, "pumpkin", 112, -1)
	_expect_str("D-033 pumpkin harvest toast", _toast(), "收获 南瓜：价值 112 金 · 品质 80（已放入物品栏）")
	_expect_int("D-033 harvested signal gold 112", _last_harvest_gold, 112)
	_expect_int("D-033 harvested signal care 80", _last_harvest_care, 80)
	_expect_int("D-033 plot empty after harvest", _plot_state(plot2), CropGrowth.State.EMPTY)


func _harvest_full_inventory() -> void:
	await _case()
	var plot := _new_plot(Vector3(0.0, 0.0, 1.0))
	plot.harvested.connect(_on_plot_harvested)
	_plant(plot, "carrot_seed")
	plot.call("water_crop")
	_advance_clean(plot, 10.4)
	_expect_int("carrot MATURE before full check", _plot_state(plot), CropGrowth.State.MATURE)
	_fill_inventory()
	_expect_bool("inventory full before harvest", not RunState.has_free_slot(), true)
	_inv_emits = 0
	plot.call("interact", _player)
	_expect_str("full inventory harvest toast", _toast(), "物品栏已满（5/5），无法收获（先丢弃或交付一件物品）")
	_expect_int("full harvest keeps crop MATURE", _plot_state(plot), CropGrowth.State.MATURE)
	_expect_bool("full harvest crop still harvestable", _crop(plot).can_harvest(), true)
	_expect_int("full harvest adds no carrot", RunState.get_item_count("carrot"), 0)
	_expect_int("full harvest adds no gold", RunState.gold, 0)
	_expect_int("full harvest emits nothing", _inv_emits, 0)
	_expect_int("full harvest emits no harvested signal", _last_harvest_gold, -1)
	await get_tree().process_frame
	_expect_int("full harvest crop stays MATURE next frame", _plot_state(plot), CropGrowth.State.MATURE)
	# 腾一格后可再收获（作物保持可收获、可重复尝试）
	RunState.remove_item_at(0)
	_expect_bool("free slot after remove", RunState.has_free_slot(), true)
	plot.call("interact", _player)
	_expect_int("retry harvest adds carrot", RunState.get_item_count("carrot"), 1)
	_expect_int("retry harvest carrot value 45", _slot_value(RunState.find_item_slot("carrot")), 45)
	_expect_int("retry harvested signal 45", _last_harvest_gold, 45)
	_expect_int("retry plot empty", _plot_state(plot), CropGrowth.State.EMPTY)
	_expect_str("retry harvest toast", _toast(), "提前收割 胡萝卜：价值 45 金（已放入物品栏）")


func _harvest_mixed() -> void:
	await _case()
	var plot := _new_plot(Vector3(0.0, 0.0, 1.0))
	plot.harvested.connect(_on_plot_harvested)
	_plant(plot, "pumpkin_seed")
	plot.call("water_crop")
	_advance_clean(plot, 5.3)
	_expect_int("pumpkin growing before co-plant", _plot_state(plot), CropGrowth.State.GROWING)
	_expect_str("co-plant carrot", _plant(plot, "carrot_seed"), "套种胡萝卜成功：混种后不可收获，成熟将直接异变为强化萝卜怪")
	_expect_bool("crop co_planted", _crop(plot).co_planted, true)
	_advance_clean(plot, 10.0)  # 总 15.3s → 混种跳过 MATURE 直接 MUTATING
	_expect_int("mixed state MUTATING", _plot_state(plot), CropGrowth.State.MUTATING)
	_expect_bool("mixed can_harvest false", _crop(plot).can_harvest(), false)
	RunState.select_slot(1)
	_inv_emits = 0
	plot.call("interact", _player)
	_expect_str("mixed E toast equals prompt", _toast(), str(plot.call("get_prompt", _player)))
	_expect_contains("mixed E toast mentions 混种", _toast(), "混种（南瓜+胡萝卜）")
	_expect_int("mixed E keeps state MUTATING", _plot_state(plot), CropGrowth.State.MUTATING)
	_expect_int("mixed E adds no crop item", RunState.get_item_count("carrot") + RunState.get_item_count("pumpkin"), 0)
	_expect_int("mixed E emits nothing", _inv_emits, 0)
	_expect_int("mixed E no harvested signal", _last_harvest_gold, -1)


func _harvest_e_does_not_plant() -> void:
	# 空地 + 选中种子按 E：只提示，不种植、不消耗
	await _case()
	var plot := _new_plot(Vector3(0.0, 0.0, 1.0))
	RunState.add_item("carrot_seed")
	RunState.select_slot(0)
	_inv_emits = 0
	_interaction.call("try_interact")  # 玩家旁只有该地块
	_expect_str("E on empty plot toast", _toast(), "空地：选中种子后按左键种植")
	_expect_int("E on empty plot keeps EMPTY", _plot_state(plot), CropGrowth.State.EMPTY)
	_expect_int("E on empty plot keeps seed", RunState.get_item_count("carrot_seed"), 1)
	_expect_int("E on empty plot emits nothing", _inv_emits, 0)
	# 成长中胡萝卜 + 选中种子按 E：不改状态、不套种、不消耗
	_expect_str("plant carrot before E-growing check", str(plot.call("use_seed", "carrot_seed")), "种下 胡萝卜（10 秒成熟；5 秒窗口内可早收 45 金，否则变异）")
	plot.call("water_crop")
	_advance_clean(plot, 5.3)
	_expect_int("carrot growing", _plot_state(plot), CropGrowth.State.GROWING)
	RunState.add_item("carrot_seed")
	RunState.select_slot(RunState.find_item_slot("carrot_seed"))
	_inv_emits = 0
	var growing_prompt := str(plot.call("get_prompt", _player))
	plot.call("interact", _player)
	_expect_str("E on growing carrot toast equals prompt", _toast(), growing_prompt)
	_expect_int("E on growing carrot keeps state", _plot_state(plot), CropGrowth.State.GROWING)
	_expect_int("E on growing carrot keeps seed", RunState.get_item_count("carrot_seed"), 1)
	_expect_int("E on growing carrot emits nothing", _inv_emits, 0)

	# 成长中南瓜 + 选中南瓜种子按 E：同样不种植/不套种/不消耗
	await _case()
	var p2 := _new_plot(Vector3(0.0, 0.0, 1.0))
	_plant(p2, "pumpkin_seed")
	p2.call("water_crop")
	_advance_clean(p2, 5.3)
	_expect_int("pumpkin growing", _plot_state(p2), CropGrowth.State.GROWING)
	RunState.add_item("pumpkin_seed")
	RunState.select_slot(RunState.find_item_slot("pumpkin_seed"))
	_inv_emits = 0
	p2.call("interact", _player)
	_expect_str("E on growing pumpkin toast equals prompt", _toast(), str(p2.call("get_prompt", _player)))
	_expect_int("E on growing pumpkin keeps state", _plot_state(p2), CropGrowth.State.GROWING)
	_expect_bool("E on growing pumpkin does not co-plant", _crop(p2).co_planted, false)
	_expect_int("E on growing pumpkin keeps pumpkin_seed", RunState.get_item_count("pumpkin_seed"), 1)
	_expect_int("E on growing pumpkin emits nothing", _inv_emits, 0)


func _harvest_f_deliver() -> void:
	# 收获物 F 可交付：E 收获胡萝卜（不加金币）→ 选中 → 阿豆旁 F → 加金币；只卖作物不置蘑菇标记
	await _case()
	RunState.guide_met = false
	RunState.guide_auto_shown = false
	_npc.global_position = Vector3(0.0, 0.0, 2.0)
	_npc.call("refresh_state")
	var plot := _new_plot(Vector3(0.0, 0.0, 1.0))
	_plant(plot, "carrot_seed")
	plot.call("water_crop")
	_advance_clean(plot, 10.4)
	_expect_int("carrot mature before harvest", _plot_state(plot), CropGrowth.State.MATURE)
	_interaction.call("try_interact")  # E：最近对象是 1.0m 的地块（阿豆在 2.0m）
	_expect_int("harvested carrot in inventory", RunState.get_item_count("carrot"), 1)
	_expect_int("harvest alone adds no gold", RunState.gold, 0)
	RunState.select_slot(RunState.find_item_slot("carrot"))
	_inv_emits = 0
	_mushroom_emits = 0
	_expect_bool("F delivers harvested carrot", bool(_tool.call("debug_deliver")), true)
	_expect_int("harvested carrot F adds gold 45", RunState.gold, 45)
	_expect_int("harvested carrot F removes item", RunState.get_item_count("carrot"), 0)
	_expect_str("harvested carrot F toast", _toast(), "交付 胡萝卜：+45 金（当前金币 45）")
	_expect_int("harvested carrot F emits inventory_changed once", _inv_emits, 1)
	_expect_bool("carrot delivery does not set mushroom flag", RunState.guide_mushroom_delivered, false)
	_expect_int("carrot delivery emits no mushroom_delivered", _mushroom_emits, 0)
	_expect_bool("carrot delivery keeps guide_met false", RunState.guide_met, false)
	_expect_int("carrot delivery keeps guide group 0", RunState.get_guide_group(), 0)
	_npc.global_position = GUIDE_FAR
	_npc.call("refresh_state")


## D-032：真实 Plot 路径下缺水暂停不消耗物品栏/不产出；浇水后恢复，E 收获仍按 D-025 入栏
func _test_growth_pause_inventory() -> void:
	await _case()
	var plot := _new_plot(Vector3(0.0, 0.0, 1.0))
	_plant(plot, "carrot_seed")
	_advance_clean(plot, 5.1)
	var crop := _crop(plot)
	_expect_int("D-032 dry carrot enters GROWING", _plot_state(plot), CropGrowth.State.GROWING)
	_expect_str("D-032 dry label 缺水暂停", crop.get_state_label(), "缺水暂停")
	_expect_bool("D-032 dry growth_elapsed frozen", is_equal_approx(crop.growth_elapsed, 0.0), true)
	_expect_contains("D-032 dry prompt shows 缺水暂停", str(plot.call("get_prompt", _player)), "缺水暂停")
	var status := str(plot.call("get_crop_status_text"))
	_expect_contains("D-032 dry status shows 缺水暂停", status, "缺水暂停")
	_expect_contains("D-032 dry status keeps 水 0/1 format", status, "水 0/1")
	_expect_contains("D-032 dry status keeps 虫 0 format", status, "虫 0")
	RunState.add_item("fertilizer")
	var before_ids := _item_ids()
	var before_gold := RunState.gold
	var before_emits := _inv_emits
	_advance_clean(plot, 100.0)
	_expect_int("D-032 still GROWING after 100s dry", _plot_state(plot), CropGrowth.State.GROWING)
	_expect_bool("D-032 growth_elapsed still frozen after 100s", is_equal_approx(crop.growth_elapsed, 0.0), true)
	_expect_bool("D-032 pause wait leaves inventory unchanged", _item_ids() == before_ids, true)
	_expect_int("D-032 pause wait emits no inventory change", _inv_emits, before_emits)
	# 真实 E 入口（InteractionComponent → Plot.interact）：只提示、不收获、不改库存/金币/信号
	_inv_emits = 0
	_stub_hud.toast = ""
	_interaction.call("try_interact")
	_expect_str("D-032 E toast equals dry prompt", _toast(), str(plot.call("get_prompt", _player)))
	_expect_bool("D-032 E toast contains 缺水暂停", _toast().contains("缺水暂停"), true)
	_expect_int("D-032 E while dry harvests no carrot", RunState.get_item_count("carrot"), 0)
	_expect_int("D-032 E while dry keeps gold", RunState.gold, before_gold)
	_expect_bool("D-032 E while dry keeps inventory unchanged", _item_ids() == before_ids, true)
	_expect_int("D-032 E while dry emits no inventory change", _inv_emits, 0)
	_expect_bool("D-032 E while dry emits no harvested signal", _last_harvest_gold == -1, true)
	_expect_int("D-032 E while dry keeps crop growing", _plot_state(plot), CropGrowth.State.GROWING)
	# 浇水恢复 → 按剩余 5.0s 成熟 → E 收获入栏（45）
	_expect_str("D-032 water resumes crop", str(plot.call("water_crop")), "浇水成功！")
	_expect_str("D-032 label 成长中 after water", _crop(plot).get_state_label(), "成长中")
	_advance_clean(plot, 4.9)
	_expect_int("D-032 still growing after 4.9s resumed", _plot_state(plot), CropGrowth.State.GROWING)
	_advance_clean(plot, 0.2)
	_expect_int("D-032 mature after remaining 5.0s", _plot_state(plot), CropGrowth.State.MATURE)
	_inv_emits = 0
	_stub_hud.toast = ""
	_interaction.call("try_interact")
	_expect_int("D-032 harvest after resume adds carrot", RunState.get_item_count("carrot"), 1)
	_expect_int("D-032 harvested carrot value 45", _slot_value(RunState.find_item_slot("carrot")), 45)
	_expect_str("D-032 harvest toast unchanged", _toast(), "提前收割 胡萝卜：价值 45 金（已放入物品栏）")
	_expect_int("D-032 plot empty after harvest", _plot_state(plot), CropGrowth.State.EMPTY)
	_expect_int("D-032 harvest emits inventory change once", _inv_emits, 1)


# ================================================================ 5) 左键使用（PlayerTool.debug_use_tool / tool_use）

func _test_use_seeds() -> void:
	# ---- 无地块 / 超出 2.5m 范围：只提示不消耗 ----
	await _case()
	RunState.add_item("carrot_seed")
	RunState.select_slot(0)
	_inv_emits = 0
	_expect_bool("left-click carrot_seed without plot returns true", bool(_tool.call("debug_use_tool")), true)
	_expect_str("no plot seed toast", _toast(), "靠近地块 2.5m 内才能种植")
	_expect_int("no plot keeps seed", RunState.get_item_count("carrot_seed"), 1)
	_expect_int("no plot emits nothing", _inv_emits, 0)
	_expect_int("no plot keeps selection", RunState.get_selected_slot(), 0)

	await _case()
	var far_plot := _new_plot(Vector3(0.0, 0.0, 2.6))
	RunState.add_item("carrot_seed")
	RunState.select_slot(0)
	_inv_emits = 0
	_expect_bool("left-click seed with plot at 2.6m", bool(_tool.call("debug_use_tool")), true)
	_expect_str("plot out of seed range toast", _toast(), "靠近地块 2.5m 内才能种植")
	_expect_int("out-of-range seed kept", RunState.get_item_count("carrot_seed"), 1)
	_expect_int("out-of-range plot still EMPTY", _plot_state(far_plot), CropGrowth.State.EMPTY)
	_expect_int("out-of-range seed emits nothing", _inv_emits, 0)

	# ---- 最近地块 + 成功种植 + 消耗选中种子 + 自动选右侧最近非空槽 ----
	await _case()
	var near_plot := _new_plot(Vector3(0.0, 0.0, 1.2))
	var far_plot2 := _new_plot(Vector3(0.0, 0.0, 2.2))
	RunState.add_item("carrot_seed")   # 0
	RunState.add_item("pumpkin_seed")  # 1
	RunState.add_item("fertilizer")    # 2
	RunState.select_slot(0)
	_inv_emits = 0
	_expect_bool("left-click carrot_seed on plot", bool(_tool.call("debug_use_tool")), true)
	_expect_str("plant carrot toast", _toast(), "种下 胡萝卜（10 秒成熟；5 秒窗口内可早收 45 金，否则变异）")
	_expect_int("nearest plot planted carrot (GERMINATING)", _plot_state(near_plot), CropGrowth.State.GERMINATING)
	_expect_str("nearest plot crop id carrot", _plot_crop_id(near_plot), "carrot")
	_expect_int("farther plot remains EMPTY", _plot_state(far_plot2), CropGrowth.State.EMPTY)
	_expect_int("selected seed consumed", RunState.get_item_count("carrot_seed"), 0)
	_expect_str("slot 0 emptied", _slot_id(0), "")
	_expect_str("slot 1 still pumpkin_seed", _slot_id(1), "pumpkin_seed")
	_expect_str("slot 2 still fertilizer", _slot_id(2), "fertilizer")
	_expect_int("auto-select right non-empty slot 1", RunState.get_selected_slot(), 1)
	_expect_str("auto-selected item is pumpkin_seed", RunState.get_selected_item_id(), "pumpkin_seed")
	_expect_int("plant emits inventory_changed once", _inv_emits, 1)
	# 同一地块（胡萝卜幼苗）用南瓜种子：拒绝不消耗
	_inv_emits = 0
	_expect_bool("left-click pumpkin_seed on young carrot", bool(_tool.call("debug_use_tool")), true)
	_expect_str("pumpkin_seed on young carrot rejected", _toast(), "只能先种南瓜，再在南瓜未成熟时套种胡萝卜")
	_expect_int("young carrot keeps pumpkin_seed", RunState.get_item_count("pumpkin_seed"), 1)
	_expect_int("young carrot keeps selection 1", RunState.get_selected_slot(), 1)
	_expect_int("failed seed use emits nothing", _inv_emits, 0)

	# 空地种南瓜：成功消耗 + toast 逐字 + 自动选下一非空槽
	await _case()
	var p_plot := _new_plot(Vector3(0.0, 0.0, 1.0))
	RunState.add_item("pumpkin_seed")  # 0
	RunState.add_item("carrot_seed")   # 1
	RunState.select_slot(0)
	_inv_emits = 0
	_expect_bool("left-click pumpkin_seed on empty plot", bool(_tool.call("debug_use_tool")), true)
	_expect_str("plant pumpkin toast", _toast(), "种下 南瓜（15 秒成熟；未成熟时选中胡萝卜种子按左键可套种）")
	_expect_int("plot planted pumpkin (GERMINATING)", _plot_state(p_plot), CropGrowth.State.GERMINATING)
	_expect_str("plot crop id pumpkin", _plot_crop_id(p_plot), "pumpkin")
	_expect_int("pumpkin_seed consumed", RunState.get_item_count("pumpkin_seed"), 0)
	_expect_int("auto-select next non-empty slot 1 (carrot_seed)", RunState.get_selected_slot(), 1)
	_expect_str("auto-selected carrot_seed", RunState.get_selected_item_id(), "carrot_seed")
	_expect_int("plant pumpkin emits once", _inv_emits, 1)

	# 唯一物品被消耗且全空：选中停留在原槽
	await _case()
	_new_plot(Vector3(0.0, 0.0, 1.0))
	RunState.add_item("carrot_seed")
	RunState.select_slot(0)
	_inv_emits = 0
	_expect_bool("left-click only seed", bool(_tool.call("debug_use_tool")), true)
	_expect_int("only seed consumed", RunState.get_item_count("carrot_seed"), 0)
	_expect_int("all empty stays at slot 0", RunState.get_selected_slot(), 0)
	_expect_bool("inventory empty after planting only seed", RunState.has_free_slot() and RunState.get_item_count("carrot_seed") == 0, true)
	_expect_int("solo plant emits once", _inv_emits, 1)

	# ---- 套种成功：消耗胡萝卜种子，保留南瓜进度；toast 逐字 ----
	await _case()
	var c_plot := _new_plot(Vector3(0.0, 0.0, 1.0))
	_plant(c_plot, "pumpkin_seed")
	c_plot.call("water_crop")
	_advance_clean(c_plot, 5.3)
	_expect_int("pumpkin GROWING before co-plant", _plot_state(c_plot), CropGrowth.State.GROWING)
	var growth_before := _crop(c_plot).growth_elapsed
	RunState.add_item("carrot_seed")   # 0
	RunState.add_item("fertilizer")    # 1
	RunState.select_slot(0)
	_inv_emits = 0
	_expect_bool("left-click carrot_seed on growing pumpkin", bool(_tool.call("debug_use_tool")), true)
	_expect_str("co-plant toast", _toast(), "套种胡萝卜成功：混种后不可收获，成熟将直接异变为强化萝卜怪")
	_expect_bool("co-planted flag set", _crop(c_plot).co_planted, true)
	_expect_int("co-plant keeps GROWING", _plot_state(c_plot), CropGrowth.State.GROWING)
	_expect_bool("co-plant preserves pumpkin progress", is_equal_approx(_crop(c_plot).growth_elapsed, growth_before), true)
	_expect_int("co-plant consumes carrot_seed", RunState.get_item_count("carrot_seed"), 0)
	_expect_int("co-plant auto-selects slot 1", RunState.get_selected_slot(), 1)
	_expect_int("co-plant emits once", _inv_emits, 1)
	# 混种成长中再按任何种子：拒绝不消耗
	RunState.add_item("carrot_seed")  # 槽 0（第一个空槽）
	RunState.select_slot(0)
	_inv_emits = 0
	_expect_bool("left-click carrot_seed on mixed crop", bool(_tool.call("debug_use_tool")), true)
	_expect_str("seed on mixed crop rejected", _toast(), "现在不能种植")
	_expect_int("mixed crop keeps new carrot_seed", RunState.get_item_count("carrot_seed"), 1)
	_expect_int("mixed reject keeps selection 0", RunState.get_selected_slot(), 0)
	_expect_int("mixed reject emits nothing", _inv_emits, 0)
	# 混种进入预警期仍不能种植
	_advance_clean(c_plot, 10.0)  # 总 15.3 → MUTATING
	_expect_int("mixed crop MUTATING", _plot_state(c_plot), CropGrowth.State.MUTATING)
	_inv_emits = 0
	_expect_bool("left-click carrot_seed on mutating mixed crop", bool(_tool.call("debug_use_tool")), true)
	_expect_str("seed on mutating mixed crop rejected", _toast(), "现在不能种植")
	_expect_int("mutating mixed keeps carrot_seed", RunState.get_item_count("carrot_seed"), 1)
	_expect_int("mutating mixed emits nothing", _inv_emits, 0)

	# ---- 南瓜 + 南瓜种子（成长中）：拒绝不消耗 ----
	await _case()
	var pp_plot := _new_plot(Vector3(0.0, 0.0, 1.0))
	_plant(pp_plot, "pumpkin_seed")
	pp_plot.call("water_crop")
	_advance_clean(pp_plot, 5.3)
	RunState.add_item("pumpkin_seed")
	RunState.select_slot(0)
	_inv_emits = 0
	_expect_bool("left-click pumpkin_seed on growing pumpkin", bool(_tool.call("debug_use_tool")), true)
	_expect_str("pumpkin on pumpkin rejected", _toast(), "南瓜不能叠种南瓜（选中胡萝卜种子按左键可套种）")
	_expect_int("growing pumpkin keeps pumpkin_seed", RunState.get_item_count("pumpkin_seed"), 1)
	_expect_bool("pumpkin on pumpkin does not co-plant", _crop(pp_plot).co_planted, false)
	_expect_int("pumpkin on pumpkin emits nothing", _inv_emits, 0)

	# ---- 南瓜成熟 + 任何种子：拒绝不消耗 ----
	await _case()
	var mp_plot := _new_plot(Vector3(0.0, 0.0, 1.0))
	_plant(mp_plot, "pumpkin_seed")
	mp_plot.call("water_crop")
	_advance_clean(mp_plot, 15.3)
	_expect_int("pumpkin mature", _plot_state(mp_plot), CropGrowth.State.MATURE)
	RunState.add_item("carrot_seed")   # 0
	RunState.add_item("pumpkin_seed")  # 1
	RunState.select_slot(0)
	_inv_emits = 0
	_expect_bool("left-click carrot_seed on mature pumpkin", bool(_tool.call("debug_use_tool")), true)
	_expect_str("carrot_seed on mature pumpkin rejected", _toast(), "南瓜已成熟，按 E 收获")
	_expect_int("mature pumpkin keeps carrot_seed", RunState.get_item_count("carrot_seed"), 1)
	_expect_int("mature pumpkin keeps state", _plot_state(mp_plot), CropGrowth.State.MATURE)
	RunState.select_slot(1)
	_inv_emits = 0
	_expect_bool("left-click pumpkin_seed on mature pumpkin", bool(_tool.call("debug_use_tool")), true)
	_expect_str("pumpkin_seed on mature pumpkin rejected", _toast(), "南瓜已成熟，按 E 收获")
	_expect_int("mature pumpkin keeps pumpkin_seed", RunState.get_item_count("pumpkin_seed"), 1)
	_expect_int("mature pumpkin reject emits nothing", _inv_emits, 0)

	# ---- 胡萝卜成长中/成熟/预警 + 种子：拒绝不消耗 ----
	await _case()
	var cc_plot := _new_plot(Vector3(0.0, 0.0, 1.0))
	_plant(cc_plot, "carrot_seed")
	cc_plot.call("water_crop")
	_advance_clean(cc_plot, 5.3)
	RunState.add_item("carrot_seed")   # 0
	RunState.add_item("pumpkin_seed")  # 1
	RunState.select_slot(0)
	_inv_emits = 0
	_expect_bool("left-click carrot_seed on growing carrot", bool(_tool.call("debug_use_tool")), true)
	_expect_str("carrot on carrot rejected", _toast(), "胡萝卜不能叠种胡萝卜")
	_expect_int("growing carrot keeps carrot_seed", RunState.get_item_count("carrot_seed"), 1)
	RunState.select_slot(1)
	_inv_emits = 0
	_expect_bool("left-click pumpkin_seed on growing carrot", bool(_tool.call("debug_use_tool")), true)
	_expect_str("pumpkin_seed on growing carrot rejected", _toast(), "只能先种南瓜，再在南瓜未成熟时套种胡萝卜")
	_expect_int("growing carrot keeps pumpkin_seed", RunState.get_item_count("pumpkin_seed"), 1)
	_expect_int("growing carrot branch emits nothing", _inv_emits, 0)
	# 成熟胡萝卜
	_advance_clean(cc_plot, 4.9)  # 总 10.2 → MATURE
	_expect_int("carrot mature", _plot_state(cc_plot), CropGrowth.State.MATURE)
	RunState.select_slot(0)
	_inv_emits = 0
	_expect_bool("left-click carrot_seed on mature carrot", bool(_tool.call("debug_use_tool")), true)
	_expect_str("carrot_seed on mature carrot rejected", _toast(), "胡萝卜已成熟，按 E 收获")
	_expect_int("mature carrot keeps carrot_seed", RunState.get_item_count("carrot_seed"), 1)
	_expect_int("mature carrot keeps state", _plot_state(cc_plot), CropGrowth.State.MATURE)
	# 预警期胡萝卜
	_advance_clean(cc_plot, 5.4)  # 总 15.6 → MUTATING
	_expect_int("carrot mutating", _plot_state(cc_plot), CropGrowth.State.MUTATING)
	RunState.select_slot(1)
	_inv_emits = 0
	_expect_bool("left-click pumpkin_seed on mutating carrot", bool(_tool.call("debug_use_tool")), true)
	_expect_str("pumpkin_seed on mutating carrot rejected", _toast(), "胡萝卜已成熟，按 E 收获")
	_expect_int("mutating carrot keeps pumpkin_seed", RunState.get_item_count("pumpkin_seed"), 1)
	_expect_int("mutating carrot keeps state", _plot_state(cc_plot), CropGrowth.State.MUTATING)

	# ---- 普通种子对霸主地：PlayerTool 拒绝；直调 use_seed 一致性/非法种子 ----
	await _case()
	var boss := _new_plot(Vector3(0.0, 0.0, 1.0), true)
	RunState.add_item("carrot_seed")
	RunState.select_slot(0)
	_inv_emits = 0
	_expect_bool("left-click carrot_seed near boss plot", bool(_tool.call("debug_use_tool")), true)
	_expect_str("normal seed on boss plot rejected", _toast(), "霸主南瓜地只能种霸主种子（选中霸主种子按左键）")
	_expect_int("boss plot keeps carrot_seed", RunState.get_item_count("carrot_seed"), 1)
	_expect_str("boss plot still EMPTY prompt", str(boss.call("get_prompt", _player)), "霸主南瓜地：选中霸主种子按左键种下")
	_expect_int("boss plot reject emits nothing", _inv_emits, 0)
	# 直调：普通地块上 boss_seed → 专属拒绝文案、不消耗
	await _case()
	var plain := _new_plot(Vector3(0.0, 0.0, 1.0))
	RunState.add_item("boss_seed")
	RunState.select_slot(0)
	_expect_str("direct use_seed boss_seed on normal plot", str(plain.call("use_seed", "boss_seed")), "霸主种子只能在霸主南瓜地使用（靠近霸主南瓜地后选中按左键）")
	_expect_int("boss_seed kept on normal plot", RunState.get_item_count("boss_seed"), 1)
	_expect_int("normal plot stays EMPTY", _plot_state(plain), CropGrowth.State.EMPTY)
	# 直调：空选中 → 现在不能种植
	await _case()
	var empty_plot := _new_plot(Vector3(0.0, 0.0, 1.0))
	_expect_str("direct use_seed with empty selection", str(empty_plot.call("use_seed", "carrot_seed")), "现在不能种植")
	_expect_int("empty selection use_seed keeps plot EMPTY", _plot_state(empty_plot), CropGrowth.State.EMPTY)
	# 直调：选中胡萝卜种子 + use_seed("pumpkin_seed") 不一致 → 拒绝不消耗（普通地块）
	RunState.add_item("carrot_seed")
	RunState.select_slot(0)
	_expect_str("direct use_seed mismatch on normal plot", str(empty_plot.call("use_seed", "pumpkin_seed")), "现在不能种植")
	_expect_int("normal mismatch keeps carrot_seed", RunState.get_item_count("carrot_seed"), 1)
	_expect_int("normal mismatch keeps EMPTY", _plot_state(empty_plot), CropGrowth.State.EMPTY)


func _test_use_ritual() -> void:
	# ---- 霸主种子：无地块 / 只有普通地块 / 超出范围 ----
	await _case()
	RunState.add_item("boss_seed")
	RunState.select_slot(0)
	_inv_emits = 0
	_expect_bool("left-click boss_seed without any plot", bool(_tool.call("debug_use_tool")), true)
	_expect_str("boss_seed no plot toast", _toast(), "靠近霸主南瓜地 2.5m 内才能使用霸主种子")
	_expect_int("boss_seed kept without plot", RunState.get_item_count("boss_seed"), 1)
	_expect_int("boss_seed no plot emits nothing", _inv_emits, 0)

	await _case()
	var plain := _new_plot(Vector3(0.0, 0.0, 1.0))
	RunState.add_item("boss_seed")
	RunState.select_slot(0)
	_expect_bool("left-click boss_seed near normal plot", bool(_tool.call("debug_use_tool")), true)
	_expect_str("boss_seed with normal plot only toast", _toast(), "霸主种子只能在霸主南瓜地使用（靠近霸主南瓜地后选中按左键）")
	_expect_int("boss_seed kept near normal plot", RunState.get_item_count("boss_seed"), 1)
	_expect_int("normal plot stays EMPTY", _plot_state(plain), CropGrowth.State.EMPTY)

	await _case()
	_new_plot(Vector3(0.0, 0.0, 2.6), true)
	RunState.add_item("boss_seed")
	RunState.select_slot(0)
	_expect_bool("left-click boss_seed with boss plot at 2.6m", bool(_tool.call("debug_use_tool")), true)
	_expect_str("boss plot out of range toast", _toast(), "靠近霸主南瓜地 2.5m 内才能使用霸主种子")
	_expect_int("boss_seed kept out of range", RunState.get_item_count("boss_seed"), 1)

	# ---- 仪式全流程：槽位 [boss_seed, watering_can, fertilizer, elite_core(324), elite_core(450)] ----
	await _case()
	var boss := _new_plot(Vector3(0.0, 0.0, 1.0), true)
	RunState.add_item("boss_seed")        # 0
	RunState.add_item("watering_can")     # 1
	RunState.add_item("fertilizer")       # 2
	RunState.add_item("elite_core", 324)  # 3
	RunState.add_item("elite_core", 450)  # 4
	RunState.select_slot(0)
	_inv_emits = 0
	# E 在 EMPTY 阶段不推进、不消耗
	boss.call("interact", _player)
	_expect_str("boss E at EMPTY toast equals prompt", _toast(), "霸主南瓜地：选中霸主种子按左键种下")
	_expect_int("boss E at EMPTY keeps boss_seed", RunState.get_item_count("boss_seed"), 1)
	_expect_str("boss E at EMPTY keeps prompt", str(boss.call("get_prompt", _player)), "霸主南瓜地：选中霸主种子按左键种下")
	_expect_int("boss E at EMPTY emits nothing", _inv_emits, 0)
	# 左键：种下霸主种子（消耗选中 + 自动选下一非空槽 1）
	_expect_bool("left-click boss_seed on boss plot", bool(_tool.call("debug_use_tool")), true)
	_expect_str("plant boss seed toast", _toast(), "种下霸主种子（仪式 1/3：浇水）")
	_expect_int("boss_seed consumed", RunState.get_item_count("boss_seed"), 0)
	_expect_int("auto-select next non-empty slot 1 (watering_can)", RunState.get_selected_slot(), 1)
	_expect_str("boss prompt PLANTED", str(boss.call("get_prompt", _player)), "养育仪式 1/3：选中喷壶按左键浇水")
	_expect_int("boss plant emits once", _inv_emits, 1)
	# E 在 PLANTED 阶段不推进、不消耗
	_inv_emits = 0
	boss.call("interact", _player)
	_expect_str("boss E at PLANTED toast equals prompt", _toast(), "养育仪式 1/3：选中喷壶按左键浇水")
	_expect_int("boss E at PLANTED keeps watering_can", RunState.get_item_count("watering_can"), 1)
	_expect_str("boss E at PLANTED keeps prompt", str(boss.call("get_prompt", _player)), "养育仪式 1/3：选中喷壶按左键浇水")
	_expect_int("boss E at PLANTED emits nothing", _inv_emits, 0)
	# 左键喷壶：浇水（不消耗喷壶）
	_expect_bool("left-click watering_can on boss plot", bool(_tool.call("debug_use_tool")), true)
	_expect_str("boss water toast", _toast(), "仪式 1/3 完成：已浇水")
	_expect_int("watering_can not consumed by boss water", RunState.get_item_count("watering_can"), 1)
	_expect_int("watering_can stays selected", RunState.get_selected_slot(), 1)
	_expect_str("boss prompt WATERED", str(boss.call("get_prompt", _player)), "养育仪式 2/3：选中肥料按左键施肥")
	_inv_emits = 0
	# 再按一次喷壶：水已足够，不推进
	_expect_bool("left-click watering_can again", bool(_tool.call("debug_use_tool")), true)
	_expect_str("boss water again toast", _toast(), "水已足够")
	_expect_str("boss still WATERED prompt", str(boss.call("get_prompt", _player)), "养育仪式 2/3：选中肥料按左键施肥")
	_expect_int("water again emits nothing", _inv_emits, 0)
	# E 在 WATERED 阶段不推进
	_inv_emits = 0
	boss.call("interact", _player)
	_expect_str("boss E at WATERED keeps prompt", str(boss.call("get_prompt", _player)), "养育仪式 2/3：选中肥料按左键施肥")
	_expect_int("boss E at WATERED keeps fertilizer", RunState.get_item_count("fertilizer"), 1)
	_expect_int("boss E at WATERED emits nothing", _inv_emits, 0)
	# 选中肥料左键：施肥（消耗选中的 1 个肥料，自动选下一非空槽 3）
	RunState.select_slot(2)
	_inv_emits = 0
	_expect_bool("left-click fertilizer on boss plot", bool(_tool.call("debug_use_tool")), true)
	_expect_str("boss fertilize toast", _toast(), "仪式 2/3 完成：已施肥")
	_expect_int("boss fertilize consumes one fertilizer", RunState.get_item_count("fertilizer"), 0)
	_expect_int("auto-select next non-empty slot 3 (elite 324)", RunState.get_selected_slot(), 3)
	_expect_str("boss prompt FERTILIZED", str(boss.call("get_prompt", _player)), "养育仪式 3/3：选中强化核心按左键投喂")
	_expect_int("boss fertilize emits once", _inv_emits, 1)
	# 基础核心不能顶替：左键只提示不消耗；直接 feed 失败；阶段不推进
	RunState.add_item("base_core", 150)  # 槽 0
	RunState.select_slot(0)
	_inv_emits = 0
	_expect_bool("left-click base_core at boss FERTILIZED", bool(_tool.call("debug_use_tool")), true)
	_expect_str("base core left-click toast", _toast(), "基础核心：可购买步枪 / 交给阿豆（F）；霸主仪式需要强化核心")
	_expect_int("base_core not consumed at boss", RunState.get_item_count("base_core"), 1)
	_expect_str("boss still FERTILIZED after base_core click", str(boss.call("get_prompt", _player)), "养育仪式 3/3：选中强化核心按左键投喂")
	_expect_int("base_core click on boss emits nothing", _inv_emits, 0)
	_expect_str("direct feed with base_core selected rejected", str(boss.call("feed_elite_core")), "先选中强化核心按左键投喂")
	_expect_int("failed feed keeps both elite cores", RunState.get_item_count("elite_core"), 2)
	_expect_int("failed feed keeps base_core", RunState.get_item_count("base_core"), 1)
	_expect_str("boss still FERTILIZED after failed feed", str(boss.call("get_prompt", _player)), "养育仪式 3/3：选中强化核心按左键投喂")
	# E 在 FERTILIZED 阶段不推进
	_inv_emits = 0
	boss.call("interact", _player)
	_expect_str("boss E at FERTILIZED keeps prompt", str(boss.call("get_prompt", _player)), "养育仪式 3/3：选中强化核心按左键投喂")
	_expect_int("boss E at FERTILIZED keeps elite cores", RunState.get_item_count("elite_core"), 2)
	_expect_int("boss E at FERTILIZED emits nothing", _inv_emits, 0)
	# 选中槽 3 的强化核心（324）投喂：只消耗选中的那一枚，保留 450
	RunState.select_slot(3)
	_inv_emits = 0
	_expect_bool("left-click selected elite_core on boss plot", bool(_tool.call("debug_use_tool")), true)
	_expect_str("boss feed toast", _toast(), "强化核心投喂完成！霸主南瓜将在 5 秒后破土")
	_expect_int("feed consumes selected elite core (leaves 1)", RunState.get_item_count("elite_core"), 1)
	_expect_bool("feed keeps the other (450) elite core", _slot_id(4) == "elite_core" and _slot_value(4) == 450, true)
	_expect_str("slot 3 emptied after feed", _slot_id(3), "")
	_expect_int("feed auto-selects slot 4 (elite 450)", RunState.get_selected_slot(), 4)
	_expect_str("boss prompt WAITING", str(boss.call("get_prompt", _player)), "仪式完成！霸主南瓜 5.0 秒后破土…")
	_expect_int("feed emits once", _inv_emits, 1)
	# E 在 WAITING 阶段不推进、不消耗
	_inv_emits = 0
	boss.call("interact", _player)
	_expect_str("boss E at WAITING toast equals prompt", _toast(), str(boss.call("get_prompt", _player)))
	_expect_int("boss E at WAITING keeps elite core", RunState.get_item_count("elite_core"), 1)
	_expect_str("boss E at WAITING keeps prompt", str(boss.call("get_prompt", _player)), "仪式完成！霸主南瓜 5.0 秒后破土…")
	_expect_int("boss E at WAITING emits nothing", _inv_emits, 0)
	# WAITING 阶段浇水/施肥直接调用：不需要
	_expect_str("boss water at WAITING", str(boss.call("water_crop")), "现在不需要浇水")
	_expect_str("boss fertilize at WAITING", str(boss.call("fertilize_crop")), "现在不需要施肥")
	# WAITING 阶段再选强化核心左键：阶段不对 → ORDER_HINT，不消耗
	_expect_bool("left-click elite_core at WAITING", bool(_tool.call("debug_use_tool")), true)
	_expect_str("elite core at WAITING rejected", _toast(), "现在不需要投喂强化核心（仪式顺序：霸主种子 → 浇水 → 施肥 → 强化核心）")
	_expect_int("elite core kept at WAITING", RunState.get_item_count("elite_core"), 1)
	# 非 EMPTY 阶段再选霸主种子左键：不需要种下，不消耗
	RunState.add_item("boss_seed")  # 槽 2（第一个空槽）
	RunState.select_slot(2)
	_expect_bool("left-click boss_seed on WAITING boss plot", bool(_tool.call("debug_use_tool")), true)
	_expect_str("boss_seed on non-empty boss plot rejected", _toast(), "现在不需要种下霸主种子")
	_expect_int("boss_seed kept on non-empty boss plot", RunState.get_item_count("boss_seed"), 1)
	_expect_str("boss prompt still WAITING", str(boss.call("get_prompt", _player)), "仪式完成！霸主南瓜 5.0 秒后破土…")

	# ---- 强化核心：无霸主地（无地块 / 只有普通地块）/ 阶段不对：拒绝不消耗 ----
	await _case()
	RunState.add_item("elite_core", 450)
	RunState.select_slot(0)
	_inv_emits = 0
	_expect_bool("left-click elite_core without boss plot", bool(_tool.call("debug_use_tool")), true)
	_expect_str("elite_core no boss plot toast", _toast(), "靠近霸主南瓜地 2.5m 内才能投喂强化核心")
	_expect_int("elite_core kept without boss plot", RunState.get_item_count("elite_core"), 1)
	_expect_int("elite_core no boss plot emits nothing", _inv_emits, 0)

	await _case()
	_new_plot(Vector3(0.0, 0.0, 1.0))  # 只有普通地块
	RunState.add_item("elite_core", 450)
	RunState.select_slot(0)
	_expect_bool("left-click elite_core near normal plot only", bool(_tool.call("debug_use_tool")), true)
	_expect_str("elite_core normal plot only toast", _toast(), "靠近霸主南瓜地 2.5m 内才能投喂强化核心")
	_expect_int("elite_core kept near normal plot", RunState.get_item_count("elite_core"), 1)

	await _case()
	var boss2 := _new_plot(Vector3(0.0, 0.0, 1.0), true)
	RunState.add_item("elite_core", 450)
	RunState.select_slot(0)
	_expect_bool("left-click elite_core at boss EMPTY", bool(_tool.call("debug_use_tool")), true)
	_expect_str("elite_core at EMPTY stage toast", _toast(), "现在不需要投喂强化核心（仪式顺序：霸主种子 → 浇水 → 施肥 → 强化核心）")
	_expect_int("elite_core kept at EMPTY stage", RunState.get_item_count("elite_core"), 1)
	_expect_str("boss stays EMPTY after elite click", str(boss2.call("get_prompt", _player)), "霸主南瓜地：选中霸主种子按左键种下")
	# 直接方法（DevTools/测试路径）：阶段顺序与提示
	_expect_str("boss water at EMPTY", str(boss2.call("water_crop")), "先选中霸主种子按左键种下")
	_expect_str("boss fertilize at EMPTY", str(boss2.call("fertilize_crop")), "先选中霸主种子按左键种下")
	RunState.add_item("boss_seed")  # 槽 1
	RunState.select_slot(RunState.find_item_slot("boss_seed"))
	_expect_str("direct plant_boss_seed", str(boss2.call("plant_boss_seed")), "种下霸主种子（仪式 1/3：浇水）")
	_expect_int("boss_seed consumed by plant_boss_seed", RunState.get_item_count("boss_seed"), 0)
	_expect_str("boss fertilize at PLANTED (before water)", str(boss2.call("fertilize_crop")), "先浇水（选中喷壶按左键）")
	_expect_str("boss prompt after direct plant", str(boss2.call("get_prompt", _player)), "养育仪式 1/3：选中喷壶按左键浇水")
	_expect_str("boss water PLANTED", str(boss2.call("water_crop")), "仪式 1/3 完成：已浇水")
	# WATERED 但没选中肥料 → 现在不能施肥（不消耗/不推进）
	_expect_str("boss fertilize WATERED without fertilizer selected", str(boss2.call("fertilize_crop")), "现在不能施肥")
	_expect_str("boss stays WATERED after failed fertilize", str(boss2.call("get_prompt", _player)), "养育仪式 2/3：选中肥料按左键施肥")
	_expect_str("direct feed at WATERED wrong stage", str(boss2.call("feed_elite_core")), "现在不需要投喂强化核心（仪式顺序：霸主种子 → 浇水 → 施肥 → 强化核心）")
	_expect_int("elite core kept after wrong-stage feed", RunState.get_item_count("elite_core"), 1)


func _test_use_tools() -> void:
	# ---- 喷壶：浇水不消耗、范围 2.0m、最近地块、空地块、水量已够 ----
	await _case()
	var plot := _new_plot(Vector3(0.0, 0.0, 1.0))
	_plant(plot, "carrot_seed")
	var other_plot := _new_plot(Vector3(0.0, 0.0, 1.8))
	RunState.add_item("watering_can")
	RunState.select_slot(0)
	_inv_emits = 0
	_expect_bool("left-click watering_can", bool(_tool.call("debug_use_tool")), true)
	_expect_str("water toast (D-033)", _toast(), "浇水成功！")
	_expect_int("watering_can not consumed", RunState.get_item_count("watering_can"), 1)
	_expect_int("watering can stays selected", RunState.get_selected_slot(), 0)
	_expect_int("nearest plot watered", _crop(plot).water_units, 1)
	_expect_int("other plot not watered", _crop(other_plot).water_units, 0)
	_expect_int("water emits nothing", _inv_emits, 0)
	_expect_bool("left-click watering_can again", bool(_tool.call("debug_use_tool")), true)
	_expect_str("water already enough toast", _toast(), "水量已够（1/1）")
	_expect_int("watering_can kept (enough water)", RunState.get_item_count("watering_can"), 1)
	# 范围 2.0m：地块在 2.3m 外
	await _case()
	_new_plot(Vector3(0.0, 0.0, 2.3))
	RunState.add_item("watering_can")
	RunState.select_slot(0)
	_expect_bool("left-click watering_can with plot at 2.3m", bool(_tool.call("debug_use_tool")), true)
	_expect_str("water out of range toast", _toast(), "靠近地块 2m 内才能浇水")
	_expect_int("watering_can kept out of range", RunState.get_item_count("watering_can"), 1)
	# 走进 2m 内：地块为空 → 地块是空的
	_player.global_position = Vector3(0.0, 0.0, 1.0)
	_expect_bool("left-click watering_can near empty plot", bool(_tool.call("debug_use_tool")), true)
	_expect_str("water empty plot toast", _toast(), "地块是空的，先选中种子按左键种植")
	# 无地块
	await _case()
	RunState.add_item("watering_can")
	RunState.select_slot(0)
	_expect_bool("left-click watering_can without plot", bool(_tool.call("debug_use_tool")), true)
	_expect_str("water no plot toast", _toast(), "靠近地块 2m 内才能浇水")
	_expect_int("watering_can kept without plot", RunState.get_item_count("watering_can"), 1)

	# ---- 肥料：成功才消耗选中的 1 个 + 自动选槽、D-033 每株上限 1、2 次失败不消耗、范围 2.0m ----
	await _case()
	var f_plot := _new_plot(Vector3(0.0, 0.0, 1.0))
	_plant(f_plot, "carrot_seed")
	f_plot.call("water_crop")
	_advance_clean(f_plot, 5.3)
	_expect_int("carrot GROWING for fertilize", _plot_state(f_plot), CropGrowth.State.GROWING)
	RunState.add_item("fertilizer")  # 0
	RunState.add_item("fertilizer")  # 1
	RunState.add_item("fertilizer")  # 2
	RunState.select_slot(0)
	_inv_emits = 0
	_expect_bool("left-click fertilizer #1", bool(_tool.call("debug_use_tool")), true)
	_expect_str("D-033 fertilize #1 toast", _toast(), "施肥成功！")
	_expect_int("fertilizer #1 consumed", RunState.get_item_count("fertilizer"), 2)
	_expect_int("fertilize #1 auto-selects next non-empty slot 1", RunState.get_selected_slot(), 1)
	_expect_int("fertilize #1 crop count", _crop(f_plot).fertilized_count, 1)
	_expect_int("fertilize #1 emits once", _inv_emits, 1)
	_inv_emits = 0
	_expect_bool("left-click fertilizer #2 at max", bool(_tool.call("debug_use_tool")), true)
	_expect_str("D-033 fertilize max toast", _toast(), "施肥已达上限（1/1）")
	_expect_int("D-033 fertilize max keeps fertilizer", RunState.get_item_count("fertilizer"), 2)
	_expect_int("D-033 fertilizer stays selected", RunState.get_selected_slot(), 1)
	_expect_int("fertilize max emits nothing", _inv_emits, 0)
	_expect_int("D-033 fertilize max keeps crop count", _crop(f_plot).fertilized_count, 1)
	# 范围 2.0m：玩家远离 → 靠近作物 2m 内才能施肥，不消耗
	_player.global_position = Vector3(0.0, 0.0, 5.0)
	_inv_emits = 0
	_expect_bool("left-click fertilizer out of range", bool(_tool.call("debug_use_tool")), true)
	_expect_str("fertilize out of range toast", _toast(), "靠近作物 2m 内才能施肥")
	_expect_int("fertilize out of range keeps fertilizer", RunState.get_item_count("fertilizer"), 2)
	_expect_int("fertilize out of range emits nothing", _inv_emits, 0)
	# 空地块：现在不能施肥、不消耗
	await _case()
	_new_plot(Vector3(0.0, 0.0, 1.0))
	RunState.add_item("fertilizer")
	RunState.select_slot(0)
	_expect_bool("left-click fertilizer near empty plot", bool(_tool.call("debug_use_tool")), true)
	_expect_str("fertilize empty plot toast", _toast(), "现在不能施肥")
	_expect_int("fertilize empty keeps fertilizer", RunState.get_item_count("fertilizer"), 1)
	# 直接调用 fertilize_crop：选中不是肥料 → 现在不能施肥且不消耗；选中肥料 → 成功才消耗
	await _case()
	var d_plot := _new_plot(Vector3(0.0, 0.0, 1.0))
	_plant(d_plot, "carrot_seed")
	d_plot.call("water_crop")
	_advance_clean(d_plot, 5.3)
	RunState.add_item("fertilizer")   # 0
	RunState.add_item("carrot_seed")  # 1
	RunState.select_slot(1)  # 选中种子（非肥料）
	_expect_str("direct fertilize_crop without fertilizer selected", str(d_plot.call("fertilize_crop")), "现在不能施肥")
	_expect_int("direct failed fertilize keeps fertilizer", RunState.get_item_count("fertilizer"), 1)
	_expect_int("direct failed fertilize keeps crop count 0", _crop(d_plot).fertilized_count, 0)
	RunState.select_slot(0)  # 选中肥料
	_expect_str("D-033 direct fertilize_crop with fertilizer selected", str(d_plot.call("fertilize_crop")), "施肥成功！")
	_expect_int("direct fertilize consumes fertilizer", RunState.get_item_count("fertilizer"), 0)
	_expect_int("direct fertilize auto-selects slot 1 (carrot_seed)", RunState.get_selected_slot(), 1)
	_expect_int("direct fertilize crop count 1", _crop(d_plot).fertilized_count, 1)

	# ---- 医疗包：消耗选中 1 个、回复 50、上限 100、满血拒绝不消耗、toast 逐字 ----
	await _case()
	RunState.damage(60)  # HP 40
	_expect_int("hp 40 before medkit", RunState.hp, 40)
	RunState.add_item("medkit")     # 0
	RunState.add_item("fertilizer") # 1
	RunState.select_slot(0)
	_inv_emits = 0
	_expect_bool("left-click medkit at hp 40", bool(_tool.call("debug_use_tool")), true)
	_expect_int("medkit heals 50 (hp 90)", RunState.hp, 90)
	_expect_int("medkit consumed", RunState.get_item_count("medkit"), 0)
	_expect_int("medkit auto-selects next non-empty slot 1", RunState.get_selected_slot(), 1)
	_expect_str("medkit use toast", _toast(), "使用 医疗包：回复 50 HP（HP 90/100）")
	_expect_int("medkit use emits once", _inv_emits, 1)
	await _case()
	RunState.damage(20)  # HP 80 → +50 封顶 100
	RunState.add_item("medkit")
	RunState.select_slot(0)
	_expect_bool("left-click medkit at hp 80", bool(_tool.call("debug_use_tool")), true)
	_expect_int("medkit caps hp at 100", RunState.hp, 100)
	_expect_str("medkit cap toast", _toast(), "使用 医疗包：回复 50 HP（HP 100/100）")
	_expect_int("medkit consumed at 80", RunState.get_item_count("medkit"), 0)
	await _case()
	_expect_int("hp full 100", RunState.hp, 100)
	RunState.add_item("medkit")
	RunState.select_slot(0)
	_inv_emits = 0
	_expect_bool("left-click medkit at full hp", bool(_tool.call("debug_use_tool")), true)
	_expect_str("medkit full hp toast", _toast(), "生命值已满，不需要使用医疗包")
	_expect_int("medkit kept at full hp", RunState.get_item_count("medkit"), 1)
	_expect_int("medkit full hp emits nothing", _inv_emits, 0)
	_expect_int("medkit full hp stays selected", RunState.get_selected_slot(), 0)

	# ---- 基础核心 / 作物 / 蘑菇：仅提示用途，不消耗、不改变状态 ----
	await _case()
	RunState.add_item("base_core", 150)  # 0
	RunState.add_item("carrot", 45)      # 1
	RunState.add_item("pumpkin", 82)     # 2
	RunState.add_item("mushroom", 20)    # 3
	RunState.add_item("boss_core")       # 4
	RunState.select_slot(0)
	_inv_emits = 0
	_expect_bool("left-click base_core hint", bool(_tool.call("debug_use_tool")), true)
	_expect_str("base core hint toast", _toast(), "基础核心：可购买步枪 / 交给阿豆（F）；霸主仪式需要强化核心")
	_expect_int("base core hint emits nothing", _inv_emits, 0)
	RunState.select_slot(1)
	_inv_emits = 0
	_expect_bool("left-click carrot hint", bool(_tool.call("debug_use_tool")), true)
	_expect_str("carrot hint toast", _toast(), "胡萝卜：交给阿豆（F）可换取金币")
	_expect_int("carrot hint emits nothing", _inv_emits, 0)
	RunState.select_slot(2)
	_inv_emits = 0
	_expect_bool("left-click pumpkin hint", bool(_tool.call("debug_use_tool")), true)
	_expect_str("pumpkin hint toast", _toast(), "南瓜：交给阿豆（F）可换取金币")
	_expect_int("pumpkin hint emits nothing", _inv_emits, 0)
	RunState.select_slot(3)
	_inv_emits = 0
	_expect_bool("left-click mushroom hint", bool(_tool.call("debug_use_tool")), true)
	_expect_str("mushroom hint toast", _toast(), "蘑菇：交给阿豆（F）可换取金币")
	_expect_int("mushroom hint emits nothing", _inv_emits, 0)
	RunState.select_slot(4)
	_inv_emits = 0
	_expect_bool("left-click boss_core hint", bool(_tool.call("debug_use_tool")), true)
	_expect_str("boss_core hint toast exact", _toast(), "霸主核心：带回阿豆（F）结算")
	_expect_int("boss_core hint emits nothing", _inv_emits, 0)
	_expect_int("boss_core hint keeps item", RunState.get_item_count("boss_core"), 1)
	_expect_bool("hint items all kept", RunState.get_item_count("base_core") == 1 and RunState.get_item_count("carrot") == 1 and RunState.get_item_count("pumpkin") == 1 and RunState.get_item_count("mushroom") == 1, true)
	_expect_int("hint items emit nothing", _inv_emits, 0)

	# ---- 空槽左键：无动作、无提示、不 emit；暂停时左键无效 ----
	await _case()
	RunState.select_slot(2)
	var toast_before := _toast()
	_inv_emits = 0
	_expect_bool("left-click on empty slot returns false", bool(_tool.call("debug_use_tool")), false)
	_expect_str("empty slot left-click shows no toast", _toast(), toast_before)
	_expect_int("empty slot left-click emits nothing", _inv_emits, 0)
	# 暂停：有物品也不生效
	RunState.add_item("medkit")
	RunState.damage(20)
	RunState.select_slot(0)
	toast_before = _toast()
	_inv_emits = 0
	get_tree().paused = true
	_expect_bool("paused left-click returns false", bool(_tool.call("debug_use_tool")), false)
	get_tree().paused = false
	_expect_str("paused left-click shows no toast", _toast(), toast_before)
	_expect_int("paused left-click keeps medkit", RunState.get_item_count("medkit"), 1)
	_expect_int("paused left-click keeps hp 80", RunState.hp, 80)
	_expect_int("paused left-click emits nothing", _inv_emits, 0)

	# ---- 草叉：左键使用不消耗物品 ----
	await _case()
	RunState.add_item("pitchfork")
	RunState.select_slot(0)
	_inv_emits = 0
	_expect_bool("left-click pitchfork", bool(_tool.call("debug_use_tool")), true)
	_expect_int("pitchfork not consumed by use", RunState.get_item_count("pitchfork"), 1)
	_expect_int("pitchfork stays selected", RunState.get_selected_slot(), 0)
	_expect_int("pitchfork use emits nothing", _inv_emits, 0)

# ================================================================ 6) Q 丢弃（3D ItemPickup、数据保留、可拾回、空槽无动作、全物品可丢、场景随附/重置、丢枪取消换弹）

func _test_drop() -> void:
	await _drop_basic()
	await _drop_values_ammo_and_full()
	await _drop_all_item_types()
	await _drop_empty_paused_and_scene_scope()
	await _drop_gun_reload()


func _drop_basic() -> void:
	await _case()
	RunState.add_item("pitchfork")  # 0
	RunState.add_item("pistol")     # 1
	RunState.select_slot(0)
	_inv_emits = 0
	# Q 经 InputMap 动作（PlayerTool._unhandled_input 消费 drop_item）
	_tool.call("_unhandled_input", _action_event("drop_item"))
	_expect_int("Q drop removes pitchfork", RunState.get_item_count("pitchfork"), 0)
	_expect_int("Q drop auto-selects next non-empty slot 1", RunState.get_selected_slot(), 1)
	_expect_str("Q drop keeps pistol in slot 1", _slot_id(1), "pistol")
	_expect_int("Q drop emits inventory_changed once", _inv_emits, 1)
	_expect_str("Q drop toast", _toast(), "丢弃 草叉")
	var pickups := get_tree().get_nodes_in_group("item_pickups")
	_expect_int("Q drop creates one ItemPickup", pickups.size(), 1)
	if pickups.is_empty():
		return
	var pickup := pickups[0] as Node3D
	_trash.append(pickup)
	_expect_bool("ItemPickup is Node3D", pickup is Node3D, true)
	_expect_bool("ItemPickup is not CollisionObject3D", not (pickup is CollisionObject3D), true)
	_expect_bool("ItemPickup has no collision object in subtree", _has_collision_object(pickup), false)
	_expect_bool("ItemPickup in item_pickups group", pickup.is_in_group("item_pickups"), true)
	_expect_bool("ItemPickup in interactables group", pickup.is_in_group("interactables"), true)
	_expect_bool("ItemPickup has interaction_range 2.0", is_equal_approx(float(pickup.get("interaction_range")), 2.0), true)
	_expect_bool("ItemPickup has visual", pickup.call("get_visual_node") != null, true)
	_expect_str("dropped pitchfork item id", str(pickup.call("get_item_id")), "pitchfork")
	_expect_str("dropped pitchfork held name", str(pickup.call("get_held_name")), "草叉")
	_expect_int("dropped pitchfork value -1", int(pickup.call("get_value")), -1)
	_expect_int("dropped pitchfork ammo -1", int(pickup.call("get_ammo")), -1)
	_expect_str("dropped pitchfork prompt", str(pickup.call("get_prompt", _player)), "按 E 拾取 草叉")
	# 落点在玩家前方可达地面：有限、贴地（y≈0）、距玩家 0.5–1.3m
	var drop_pos := pickup.global_position
	_expect_bool("drop position finite", drop_pos.is_finite(), true)
	_expect("drop position on ground y≈0", drop_pos.y, 0.0, 0.05)
	var flat := Vector2(drop_pos.x - _player.global_position.x, drop_pos.z - _player.global_position.z).length()
	_expect_bool("drop position within reach 0.5..1.3m", flat >= 0.5 and flat <= 1.3, true)
	# 拾回：E（经 InteractionComponent）
	_inv_emits = 0
	_interaction.call("try_interact")
	_expect_slot("dropped pitchfork picked back to slot 0", 0, "pitchfork", -1, -1)
	_expect_str("picked pitchfork toast", _toast(), "拾取 草叉")
	_expect_int("picked pitchfork does not auto-select (stays 1)", RunState.get_selected_slot(), 1)
	_expect_int("pickup E emits inventory_changed once", _inv_emits, 1)
	_expect_bool("picked item leaves groups", not pickup.is_in_group("item_pickups") and not pickup.is_in_group("interactables"), true)
	await get_tree().process_frame
	await get_tree().process_frame
	_expect_bool("picked ItemPickup freed", not is_instance_valid(pickup), true)
	_expect_bool("item_pickups group empty after pickup", get_tree().get_nodes_in_group("item_pickups").is_empty(), true)
	_expect_int("inventory holds 2 items after re-pick", RunState.get_item_count("pitchfork") + RunState.get_item_count("pistol"), 2)


func _drop_values_ammo_and_full() -> void:
	# 价值/弹药随物保留：自定义胡萝卜价值 47、蘑菇 20、手枪当前弹药 4；自动选槽循环回绕
	await _case()
	RunState.add_item("carrot", 47)    # 0
	RunState.add_item("mushroom", 20)  # 1
	RunState.add_item("pistol")        # 2
	RunState.set_slot_ammo(2, 4)
	RunState.select_slot(0)
	_inv_emits = 0
	_expect_bool("drop carrot with custom value", bool(_tool.call("debug_drop_item")), true)
	var carrot_pickup := _last_pickup()
	_expect_int("carrot pickup count 1", get_tree().get_nodes_in_group("item_pickups").size(), 1)
	if carrot_pickup == null:
		return
	_trash.append(carrot_pickup)
	_expect_str("dropped carrot item id", str(carrot_pickup.call("get_item_id")), "carrot")
	_expect_int("dropped carrot value 47 kept", int(carrot_pickup.call("get_value")), 47)
	_expect_str("dropped carrot prompt", str(carrot_pickup.call("get_prompt", _player)), "按 E 拾取 胡萝卜（价值 47 金）")
	_expect_int("drop carrot auto-selects next non-empty slot 1", RunState.get_selected_slot(), 1)
	_expect_str("drop toast", _toast(), "丢弃 胡萝卜")
	_expect_int("drop emits inventory_changed once", _inv_emits, 1)
	# 拾回保留价值 47
	carrot_pickup.call("interact", _player)
	_expect_int("picked carrot value 47 preserved", _slot_value(0), 47)
	_expect_str("picked carrot toast", _toast(), "拾取 胡萝卜（价值 47 金）")
	# 蘑菇 20 保留
	RunState.select_slot(1)
	_expect_bool("drop mushroom", bool(_tool.call("debug_drop_item")), true)
	var mushroom_pickup := _last_pickup()
	if mushroom_pickup != null:
		_trash.append(mushroom_pickup)
	_expect_int("dropped mushroom value 20 kept", int(mushroom_pickup.call("get_value")) if mushroom_pickup != null else -1, 20)
	if mushroom_pickup != null:
		mushroom_pickup.call("interact", _player)
	_expect_int("picked mushroom value 20 preserved", _slot_value(1), 20)
	_expect_str("picked mushroom toast", _toast(), "拾取 蘑菇（价值 20 金）")
	# 手枪当前弹药 4 保留；丢弃选中槽 2 → 右侧循环回绕到槽 0（胡萝卜）
	RunState.select_slot(2)
	_expect_int("pistol ammo 4 before drop", _slot_ammo(2), 4)
	_inv_emits = 0
	_expect_bool("drop pistol with ammo 4", bool(_tool.call("debug_drop_item")), true)
	var pistol_pickup := _last_pickup()
	if pistol_pickup != null:
		_trash.append(pistol_pickup)
	_expect_int("dropped pistol ammo 4 kept", int(pistol_pickup.call("get_ammo")) if pistol_pickup != null else -1, 4)
	_expect_str("dropped pistol prompt", str(pistol_pickup.call("get_prompt", _player)) if pistol_pickup != null else "", "按 E 拾取 手枪")
	_expect_int("drop selected slot 2 wraps to slot 0 (carrot)", RunState.get_selected_slot(), 0)
	_expect_str("wrap target is carrot", RunState.get_selected_item_id(), "carrot")
	_expect_int("drop pistol emits once", _inv_emits, 1)
	if pistol_pickup != null:
		pistol_pickup.call("interact", _player)
	await get_tree().process_frame
	await get_tree().process_frame
	_expect_int("picked pistol ammo 4 preserved", _slot_ammo(2), 4)
	_expect_int("picked pistol value -1", _slot_value(2), -1)
	_expect_str("picked pistol toast", _toast(), "拾取 手枪")
	_expect_int("inventory back to 3 items", RunState.get_item_count("carrot") + RunState.get_item_count("mushroom") + RunState.get_item_count("pistol"), 3)

	# 满格时 E 拾取失败：逐字 toast、实体保留、不 emit；腾格后可拾回且价值保留
	await _case()
	RunState.add_item("carrot", 45)
	RunState.select_slot(0)
	_expect_bool("drop carrot for full-inventory test", bool(_tool.call("debug_drop_item")), true)
	var c_pickup := _last_pickup()
	_fill_inventory()
	_expect_bool("inventory full after fill", not RunState.has_free_slot(), true)
	_inv_emits = 0
	_expect_bool("dropped pickup exists for full test", c_pickup != null, true)
	if c_pickup == null:
		return
	_trash.append(c_pickup)
	c_pickup.call("interact", _player)
	_expect_str("dropped pickup full toast", _toast(), HUD_PICKUP_FULL_TOAST)
	_expect_int("dropped pickup full adds nothing", RunState.get_item_count("carrot"), 0)
	_expect_int("dropped pickup full emits nothing", _inv_emits, 0)
	_expect_bool("dropped pickup stays in groups", c_pickup.is_in_group("item_pickups") and c_pickup.is_in_group("interactables"), true)
	await get_tree().process_frame
	_expect_bool("dropped pickup still valid next frame", is_instance_valid(c_pickup), true)
	RunState.remove_item_at(0)
	c_pickup.call("interact", _player)
	_expect_int("dropped carrot picked after freeing slot", RunState.get_item_count("carrot"), 1)
	_expect_int("dropped carrot value 45", _slot_value(RunState.find_item_slot("carrot")), 45)
	await get_tree().process_frame
	await get_tree().process_frame
	_expect_bool("dropped pickup freed after pick", not is_instance_valid(c_pickup), true)
	_expect_str("picked dropped carrot toast", _toast(), "拾取 胡萝卜（价值 45 金）")


func _drop_all_item_types() -> void:
	# 所有 15 类物品都可丢、生成 ItemPickup、可 E 拾回；不堆叠各占一格
	await _case()
	for id in ALL_ITEM_IDS:
		var slot := RunState.add_item(id)
		_expect_int("drop loop add %s" % id, slot, 0)
		RunState.select_slot(0)
		var ok := bool(_tool.call("debug_drop_item"))
		_expect_bool("drop %s ok" % id, ok, true)
		_expect_int("drop %s empties inventory" % id, RunState.get_item_count(id), 0)
		var pickups := get_tree().get_nodes_in_group("item_pickups")
		_expect_int("drop %s creates one pickup" % id, pickups.size(), 1)
		if pickups.is_empty():
			continue
		var pickup := pickups[0] as Node3D
		_expect_str("dropped %s item id" % id, str(pickup.call("get_item_id")), id)
		_expect_bool("dropped %s prompt starts with 按 E 拾取" % id, str(pickup.call("get_prompt", _player)).begins_with("按 E 拾取 "), true)
		pickup.call("interact", _player)
		_expect_int("pick %s back" % id, RunState.get_item_count(id), 1)
		await get_tree().process_frame
		await get_tree().process_frame
		_expect_bool("dropped %s pickup freed after pick" % id, get_tree().get_nodes_in_group("item_pickups").is_empty(), true)
		# 清空物品栏继续下一类
		RunState.remove_item_at(RunState.find_item_slot(id))
		_expect_bool("inventory empty before next drop (%s)" % id, RunState.has_free_slot() and RunState.get_item_count(id) == 0, true)


func _drop_empty_paused_and_scene_scope() -> void:
	# 空槽 Q：无动作、无提示、不 emit、不生成掉落物
	await _case()
	RunState.select_slot(2)
	var toast_before := _toast()
	_inv_emits = 0
	_expect_bool("drop on empty slot returns false", bool(_tool.call("debug_drop_item")), false)
	_expect_str("drop on empty slot shows no toast", _toast(), toast_before)
	_expect_int("drop on empty slot emits nothing", _inv_emits, 0)
	_tool.call("_unhandled_input", _action_event("drop_item"))
	_expect_int("Q on empty slot creates no pickup", get_tree().get_nodes_in_group("item_pickups").size(), 0)
	_expect_int("Q on empty slot adds no items", RunState.get_item_count("pitchfork") + RunState.get_item_count("pistol"), 0)
	_expect_str("Q on empty slot keeps toast", _toast(), toast_before)
	# 暂停：Q 无效
	RunState.add_item("carrot", 45)
	RunState.select_slot(0)
	toast_before = _toast()
	_inv_emits = 0
	get_tree().paused = true
	_expect_bool("paused drop returns false", bool(_tool.call("debug_drop_item")), false)
	_tool.call("_unhandled_input", _action_event("drop_item"))
	get_tree().paused = false
	_expect_int("paused drop keeps carrot", RunState.get_item_count("carrot"), 1)
	_expect_int("paused drop creates no pickup", get_tree().get_nodes_in_group("item_pickups").size(), 0)
	_expect_int("paused drop emits nothing", _inv_emits, 0)
	_expect_str("paused drop keeps toast", _toast(), toast_before)

	# 掉落物属于场景（挂在玩家父节点下，不是 RunState/持久层）；随场景释放一起消失（模拟 R 重载场景）
	await _case()
	var scene_host := Node3D.new()
	scene_host.name = "TempSceneHost"
	add_child(scene_host)
	_player.reparent(scene_host)
	_player.global_position = Vector3.ZERO
	RunState.add_item("mushroom", 20)
	RunState.select_slot(0)
	_expect_bool("drop inside temp scene ok", bool(_tool.call("debug_drop_item")), true)
	var pickups := get_tree().get_nodes_in_group("item_pickups")
	_expect_int("temp scene pickup exists", pickups.size(), 1)
	if not pickups.is_empty():
		var pickup := pickups[0] as Node3D
		_expect_bool("pickup parented to scene host (not persistent)", pickup.get_parent() == scene_host, true)
		# 玩家放回测试根，再释放临时场景：掉落物随场景消失
		_player.reparent(self)
		_player.global_position = Vector3.ZERO
		scene_host.queue_free()
		await get_tree().process_frame
		await get_tree().process_frame
		_expect_bool("pickup freed with its scene", not is_instance_valid(pickup), true)
		_expect_bool("temp host freed", not is_instance_valid(scene_host), true)
	_expect_bool("no pickup persists in test tree", get_tree().get_nodes_in_group("item_pickups").is_empty(), true)
	_expect_int("inventory empty after scene release", RunState.get_item_count("mushroom"), 0)
	# reset_run 清空物品栏；掉落物不是持久数据（场景内实体不因 reset 复活成物品），R 重载场景时清除
	RunState.add_item("carrot", 45)
	RunState.select_slot(0)
	_expect_bool("drop before reset", bool(_tool.call("debug_drop_item")), true)
	_expect_int("pickup exists before reset", get_tree().get_nodes_in_group("item_pickups").size(), 1)
	RunState.reset_run()
	_expect_int("reset clears inventory", RunState.get_item_count("carrot") + RunState.get_item_count("mushroom"), 0)
	_expect_bool("reset leaves dropped pickup in scene (cleared only with scene reload)", get_tree().get_nodes_in_group("item_pickups").size() == 1, true)
	_expect_bool("reset does not restore inventory item", RunState.has_free_slot() and RunState.get_selected_item().is_empty(), true)


func _drop_gun_reload() -> void:
	# 丢枪取消换弹并保留当时弹药；拾回保留弹药；空弹匣左键重新换弹；打 2 发后丢弃保留 4
	await _case()
	RunState.add_item("pistol")  # 0, ammo 6
	RunState.select_slot(0)
	RunState.set_slot_ammo(0, 1)
	_inv_emits = 0
	_expect_bool("pistol fires last bullet", bool(_tool.call("debug_use_tool")), true)
	_expect_int("ammo 0 after last bullet", _slot_ammo(0), 0)
	_expect_bool("reload started on empty magazine", bool(_tool.get("_reloading")), true)
	_expect_int("firing does not emit inventory_changed", _inv_emits, 0)
	_expect_bool("drop pistol during reload", bool(_tool.call("debug_drop_item")), true)
	_expect_bool("drop cancels reload", bool(_tool.get("_reloading")), false)
	_expect_str("drop during reload toast", _toast(), "丢弃 手枪")
	_expect_int("inventory empty after dropping pistol", RunState.get_item_count("pistol"), 0)
	var pickup := _last_pickup()
	_expect_int("reload drop creates pickup", get_tree().get_nodes_in_group("item_pickups").size(), 1)
	if pickup == null:
		return
	_trash.append(pickup)
	_expect_int("dropped pistol keeps ammo 0 at drop time", int(pickup.call("get_ammo")), 0)
	# 快进超过换弹时间：换弹已取消，掉落物弹药不被补满；物品栏里也不会凭空出现枪
	for i in range(3):
		_tool.call("_tick_weapon", 0.6)
	_expect_int("dropped pistol ammo stays 0 after reload time", int(pickup.call("get_ammo")), 0)
	_expect_int("no pistol magically refilled in inventory", RunState.get_item_count("pistol"), 0)
	_expect_bool("still not reloading after drop", bool(_tool.get("_reloading")), false)
	# 拾回：保留弹药 0
	_interaction.call("try_interact")
	_expect_slot("picked pistol keeps ammo 0", 0, "pistol", -1, 0)
	_expect_str("picked pistol toast", _toast(), "拾取 手枪")
	await get_tree().process_frame
	await get_tree().process_frame
	_expect_bool("reload pickup freed", not is_instance_valid(pickup), true)
	# 空弹匣左键：开始换弹；推进换弹时长后回满 6 发
	_inv_emits = 0  # 丢弃/拾取的 emit 已发生；之后开火/换弹阶段不应再 emit
	_tool.call("_tick_weapon", 0.5)  # 清开火间隔
	_expect_bool("left-click empty pistol starts reload", bool(_tool.call("debug_use_tool")), true)
	_expect_bool("reload restarted on empty pistol", bool(_tool.get("_reloading")), true)
	_expect_int("still 0 ammo while reloading", _slot_ammo(0), 0)
	_tool.call("_tick_weapon", 1.3)
	_expect_int("reload completes to full 6", _slot_ammo(0), 6)
	_expect_bool("reload finished", bool(_tool.get("_reloading")), false)
	_expect_int("no inventory emit from firing/reload", _inv_emits, 0)
	# 打出 2 发后丢弃：保留当时弹药 4；拾回后仍 4
	_expect_bool("fire shot 1", bool(_tool.call("debug_use_tool")), true)
	_tool.call("_tick_weapon", 0.3)
	_expect_bool("fire shot 2", bool(_tool.call("debug_use_tool")), true)
	_expect_int("ammo 4 after two shots", _slot_ammo(0), 4)
	_tool.call("_tick_weapon", 0.3)
	_expect_bool("drop pistol with partial ammo", bool(_tool.call("debug_drop_item")), true)
	var partial_pickup := _last_pickup()
	if partial_pickup == null:
		_expect_bool("partial pickup exists", false, true)
		return
	_trash.append(partial_pickup)
	_expect_int("partial-ammo pickup keeps 4", int(partial_pickup.call("get_ammo")), 4)
	partial_pickup.call("interact", _player)
	await get_tree().process_frame
	await get_tree().process_frame
	_expect_str("picked partial pistol slot 0", _slot_id(0), "pistol")
	_expect_int("picked partial pistol ammo 4", _slot_ammo(0), 4)
	_expect_int("partial pickup freed", get_tree().get_nodes_in_group("item_pickups").size(), 0)

# ================================================================ 7) F 交付（阿豆旁直接交付选中可交付物；不暂停/不改鼠标/不开面板）

func _test_deliver() -> void:
	await _deliver_distance_and_guards()
	await _deliver_basic_and_toast()
	await _deliver_empty_and_nondeliverable()
	await _deliver_no_pause_mouse_panels()
	await _deliver_nearby_interactables()
	await _deliver_guide_group_linkage()
	await _deliver_tab_and_inventory_panel_gone()


func _deliver_distance_and_guards() -> void:
	# 距离 2.8m：范围外 F 无动作、无提示、不施肥、不暂停；范围内生效
	await _case()
	RunState.add_item("mushroom", 20)
	RunState.select_slot(0)
	_npc.global_position = Vector3(0.0, 0.0, 2.9)
	_npc.call("refresh_state")
	_expect_bool("guide interaction_range 2.8", is_equal_approx(float(_npc.get("interaction_range")), 2.8), true)
	var toast_before := _toast()
	_inv_emits = 0
	_expect_bool("F out of range returns false (debug)", bool(_tool.call("debug_deliver")), false)
	_tool.call("_unhandled_input", _action_event("deliver"))
	_expect_int("F out of range keeps mushroom", RunState.get_item_count("mushroom"), 1)
	_expect_int("F out of range keeps gold 0", RunState.gold, 0)
	_expect_int("F out of range emits nothing", _inv_emits, 0)
	_expect_str("F out of range shows no toast", _toast(), toast_before)
	_expect_bool("F out of range does not pause", get_tree().paused, false)
	_expect_bool("F out of range does not open shop", bool(_shop.get("visible")), false)
	_expect_bool("F out of range does not set mushroom flag", RunState.guide_mushroom_delivered, false)
	# 进入 2.8m 内（2.75m）：F 生效
	_npc.global_position = Vector3(0.0, 0.0, 2.75)
	_npc.call("refresh_state")
	_inv_emits = 0
	_mushroom_emits = 0
	_expect_bool("F in range returns true (debug)", bool(_tool.call("debug_deliver")), true)
	_expect_int("F in range adds gold 20", RunState.gold, 20)
	_expect_int("F in range removes mushroom", RunState.get_item_count("mushroom"), 0)
	_expect_str("F in range toast", _toast(), "交付 蘑菇：+20 金（当前金币 20）")
	_expect_int("F in range emits once", _inv_emits, 1)
	_expect_bool("F in range sets mushroom flag", RunState.guide_mushroom_delivered, true)
	_expect_int("F in range emits mushroom_delivered once", _mushroom_emits, 1)

	# 暂停时 F 无效（直接调用与动作输入均不生效）
	await _case()
	_npc.global_position = Vector3(0.0, 0.0, 1.5)
	_npc.call("refresh_state")
	RunState.add_item("mushroom", 20)
	RunState.select_slot(0)
	get_tree().paused = true
	_inv_emits = 0
	_expect_bool("paused F returns false", bool(_tool.call("debug_deliver")), false)
	_tool.call("_unhandled_input", _action_event("deliver"))
	get_tree().paused = false
	_expect_int("paused F keeps mushroom", RunState.get_item_count("mushroom"), 1)
	_expect_int("paused F keeps gold 0", RunState.gold, 0)
	_expect_int("paused F emits nothing", _inv_emits, 0)
	_expect_bool("paused F does not set mushroom flag", RunState.guide_mushroom_delivered, false)

	# 阿豆旁（2.0m）有更近的地块（1.0m）且选中肥料：F 仍走交付（不施肥）
	await _case()
	RunState.guide_met = false
	RunState.guide_auto_shown = false
	_npc.global_position = Vector3(0.0, 0.0, 2.0)
	_npc.call("refresh_state")
	var plot := _new_plot(Vector3(0.0, 0.0, 1.0))
	_plant(plot, "carrot_seed")
	plot.call("water_crop")
	_advance_clean(plot, 5.3)
	RunState.add_item("fertilizer")
	RunState.select_slot(RunState.find_item_slot("fertilizer"))
	toast_before = _toast()
	_inv_emits = 0
	_expect_bool("F at guide with plot nearby (fertilizer selected) handled", bool(_tool.call("debug_deliver")), true)
	_expect_str("F non-deliverable toast (not fertilize)", _toast(), "肥料 不能交给阿豆（可交付：基础核心、强化核心、蘑菇、胡萝卜、南瓜、霸主核心）")
	_expect_int("F at guide does not fertilize crop", _crop(plot).fertilized_count, 0)
	_expect_int("F at guide keeps fertilizer", RunState.get_item_count("fertilizer"), 1)
	_expect_int("F at guide emits nothing for non-deliverable", _inv_emits, 0)
	_expect_int("F at guide keeps gold 0", RunState.gold, 0)
	_expect_bool("F at guide with plot does not pause", get_tree().paused, false)
	_npc.global_position = GUIDE_FAR
	_npc.call("refresh_state")

	# 只有地块在旁、阿豆不在范围：F 无动作、不施肥、无提示
	await _case()
	var plot2 := _new_plot(Vector3(0.0, 0.0, 1.0))
	_plant(plot2, "carrot_seed")
	plot2.call("water_crop")
	_advance_clean(plot2, 5.3)
	RunState.add_item("fertilizer")
	RunState.select_slot(0)
	toast_before = _toast()
	_inv_emits = 0
	_expect_bool("F at plot only returns false", bool(_tool.call("debug_deliver")), false)
	_expect_str("F at plot only shows no toast", _toast(), toast_before)
	_expect_int("F at plot only does not fertilize", _crop(plot2).fertilized_count, 0)
	_expect_int("F at plot only keeps fertilizer", RunState.get_item_count("fertilizer"), 1)
	_expect_int("F at plot only emits nothing", _inv_emits, 0)


func _deliver_basic_and_toast() -> void:
	# 只交付选中可交付物；按物品 value 入账；逐字消息；自动选槽；只卖核心/作物不置蘑菇标记、不 emit 蘑菇信号
	await _case()
	RunState.guide_met = false
	RunState.guide_auto_shown = false
	_npc.global_position = Vector3(0.0, 0.0, 2.0)
	_npc.call("refresh_state")
	RunState.add_item("base_core", 132)  # 0
	RunState.add_item("carrot", 45)      # 1
	RunState.add_item("pumpkin", 82)     # 2
	RunState.add_item("elite_core", 450) # 3
	RunState.add_item("mushroom", 20)    # 4（5 格满）
	RunState.select_slot(0)
	_inv_emits = 0
	_mushroom_emits = 0
	_expect_bool("F delivers selected base core", bool(_tool.call("debug_deliver")), true)
	_expect_int("base core adds 132 gold", RunState.gold, 132)
	_expect_int("base core delivered (removed)", RunState.get_item_count("base_core"), 0)
	_expect_int("other 4 items kept", RunState.get_item_count("carrot") + RunState.get_item_count("pumpkin") + RunState.get_item_count("elite_core") + RunState.get_item_count("mushroom"), 4)
	_expect_str("base core delivery toast", _toast(), "交付 基础核心：+132 金（当前金币 132）")
	_expect_int("base core delivery auto-selects slot 1", RunState.get_selected_slot(), 1)
	_expect_int("base core delivery emits once", _inv_emits, 1)
	_expect_bool("core delivery does not set mushroom flag", RunState.guide_mushroom_delivered, false)
	_expect_int("core delivery emits no mushroom signal", _mushroom_emits, 0)
	_expect_int("core delivery keeps guide group 3 (base+elite cores obtained)", RunState.get_guide_group(), 3)
	# 胡萝卜（此时选中槽 1）
	_inv_emits = 0
	_expect_bool("F delivers carrot", bool(_tool.call("debug_deliver")), true)
	_expect_int("carrot adds 45 gold (177)", RunState.gold, 177)
	_expect_str("carrot delivery toast", _toast(), "交付 胡萝卜：+45 金（当前金币 177）")
	_expect_int("carrot delivery auto-selects slot 2", RunState.get_selected_slot(), 2)
	_expect_int("carrot delivery emits once", _inv_emits, 1)
	_expect_bool("carrot delivery keeps mushroom flag false", RunState.guide_mushroom_delivered, false)
	_expect_int("carrot delivery emits no mushroom signal", _mushroom_emits, 0)
	_expect_int("carrot delivery keeps group 3", RunState.get_guide_group(), 3)
	# 南瓜
	_inv_emits = 0
	_expect_bool("F delivers pumpkin", bool(_tool.call("debug_deliver")), true)
	_expect_int("pumpkin adds 82 gold (259)", RunState.gold, 259)
	_expect_str("pumpkin delivery toast", _toast(), "交付 南瓜：+82 金（当前金币 259）")
	_expect_int("pumpkin delivery auto-selects slot 3", RunState.get_selected_slot(), 3)
	_expect_bool("pumpkin delivery keeps mushroom flag false", RunState.guide_mushroom_delivered, false)
	_expect_int("pumpkin delivery emits no mushroom signal", _mushroom_emits, 0)
	# 强化核心
	_inv_emits = 0
	_expect_bool("F delivers elite core", bool(_tool.call("debug_deliver")), true)
	_expect_int("elite core adds 450 gold (709)", RunState.gold, 709)
	_expect_str("elite core delivery toast", _toast(), "交付 强化核心：+450 金（当前金币 709）")
	_expect_int("elite core delivery auto-selects slot 4 (mushroom)", RunState.get_selected_slot(), 4)
	_expect_bool("elite core delivery keeps mushroom flag false", RunState.guide_mushroom_delivered, false)
	_expect_int("elite core delivery emits no mushroom signal", _mushroom_emits, 0)
	_expect_int("elite core delivery keeps group 3", RunState.get_guide_group(), 3)
	_expect_int("inventory now only mushroom", RunState.get_item_count("mushroom"), 1)
	# 在组 3 卖蘑菇：置标记 + emit 蘑菇信号；组不倒退、不自动显示（_group 已是 3）
	_inv_emits = 0
	_expect_bool("F delivers mushroom at group 3", bool(_tool.call("debug_deliver")), true)
	_expect_int("mushroom adds 20 gold (729)", RunState.gold, 729)
	_expect_str("mushroom delivery toast at group 3", _toast(), "交付 蘑菇：+20 金（当前金币 729）")
	_expect_bool("mushroom delivery sets flag", RunState.guide_mushroom_delivered, true)
	_expect_int("mushroom delivery emits mushroom_delivered once", _mushroom_emits, 1)
	_expect_int("mushroom delivery emits inventory_changed once", _inv_emits, 1)
	_expect_int("group stays 3 (highest)", RunState.get_guide_group(), 3)
	_expect_bool("mushroom at higher group does not auto-show bubble", bool(_npc.call("is_bubble_visible")), false)
	_expect_int("inventory empty after mushroom delivery", RunState.get_item_count("mushroom"), 0)
	_expect_bool("mushroom delivery does not pause", get_tree().paused, false)
	_expect_bool("mushroom delivery keeps guide_met false", RunState.guide_met, false)
	_expect_bool("mushroom delivery leaves selection on emptied slot 4 (all empty)", RunState.get_selected_slot() == 4, true)
	_npc.global_position = GUIDE_FAR
	_npc.call("refresh_state")


func _deliver_empty_and_nondeliverable() -> void:
	await _case()
	RunState.guide_met = false
	_npc.global_position = Vector3(0.0, 0.0, 2.0)
	_npc.call("refresh_state")
	# 空槽：提示文案、不改数据、不 emit
	RunState.select_slot(2)
	_inv_emits = 0
	_expect_bool("F on empty slot handled (returns true)", bool(_tool.call("debug_deliver")), true)
	_expect_str("F empty slot toast", _toast(), "请先选中要交付的物品（1-5 选择物品栏）")
	_expect_int("F empty slot keeps gold 0", RunState.gold, 0)
	_expect_int("F empty slot emits nothing", _inv_emits, 0)
	_expect_bool("F empty slot not paused", get_tree().paused, false)
	_expect_bool("F empty slot does not set mushroom flag", RunState.guide_mushroom_delivered, false)
	# 不可交付：草叉（工具）
	RunState.add_item("pitchfork")
	RunState.select_slot(0)
	_inv_emits = 0
	_expect_bool("F on pitchfork handled", bool(_tool.call("debug_deliver")), true)
	_expect_str("F pitchfork toast", _toast(), "草叉 不能交给阿豆（可交付：基础核心、强化核心、蘑菇、胡萝卜、南瓜、霸主核心）")
	_expect_int("F pitchfork keeps tool", RunState.get_item_count("pitchfork"), 1)
	_expect_int("F pitchfork keeps gold 0", RunState.gold, 0)
	_expect_int("F pitchfork emits nothing", _inv_emits, 0)
	# 不可交付：种子
	RunState.add_item("pumpkin_seed")  # 槽 1
	RunState.select_slot(1)
	_inv_emits = 0
	_expect_bool("F on pumpkin_seed handled", bool(_tool.call("debug_deliver")), true)
	_expect_str("F seed toast", _toast(), "南瓜种子 不能交给阿豆（可交付：基础核心、强化核心、蘑菇、胡萝卜、南瓜、霸主核心）")
	_expect_int("F seed keeps seed", RunState.get_item_count("pumpkin_seed"), 1)
	_expect_int("F seed emits nothing", _inv_emits, 0)
	# 不可交付：手枪
	RunState.add_item("pistol")
	RunState.select_slot(2)
	_inv_emits = 0
	_expect_bool("F on pistol handled", bool(_tool.call("debug_deliver")), true)
	_expect_str("F pistol toast", _toast(), "手枪 不能交给阿豆（可交付：基础核心、强化核心、蘑菇、胡萝卜、南瓜、霸主核心）")
	_expect_int("F pistol keeps pistol", RunState.get_item_count("pistol"), 1)
	_expect_int("F pistol emits nothing", _inv_emits, 0)
	# D-026：选中霸主核心但场景缺少 ResultPanel → 专用提示、不消耗核心、不加金币、不暂停
	RunState.add_item("boss_core")
	RunState.select_slot(RunState.find_item_slot("boss_core"))
	_inv_emits = 0
	_stub_hud.toast = ""
	_expect_bool("F boss_core without result panel handled", bool(_tool.call("debug_deliver")), true)
	_expect_str("F boss_core missing result panel toast", _toast(), "结算面板未加载（场景缺少 ResultPanel）")
	_expect_int("F boss_core without panel keeps core", RunState.get_item_count("boss_core"), 1)
	_expect_int("F boss_core without panel keeps gold 0", RunState.gold, 0)
	_expect_int("F boss_core without panel emits inventory_changed nothing", _inv_emits, 0)
	_expect_bool("F boss_core without panel leaves not paused", get_tree().paused == false, true)
	_expect_bool("F boss_core without panel leaves no result_panel group node", get_tree().get_first_node_in_group("result_panel") == null, true)
	_expect_bool("F non-deliverables keep guide_met false", RunState.guide_met, false)
	_expect_int("F non-deliverables keep group 0", RunState.get_guide_group(), 0)
	_npc.global_position = GUIDE_FAR
	_npc.call("refresh_state")


func _deliver_no_pause_mouse_panels() -> void:
	await _case()
	RunState.guide_met = false
	RunState.guide_auto_shown = false
	_npc.global_position = Vector3(0.0, 0.0, 2.0)
	_npc.call("refresh_state")
	RunState.add_item("mushroom", 20)
	RunState.select_slot(0)
	var mouse_before := Input.mouse_mode
	var paused_before := get_tree().paused
	_expect_bool("F pre: not paused", paused_before, false)
	_expect_bool("F pre: shop hidden", bool(_shop.get("visible")), false)
	_inv_emits = 0
	_expect_bool("F delivery handled", bool(_tool.call("debug_deliver")), true)
	_expect_int("F delivery gold 20", RunState.gold, 20)
	_expect_bool("F does not pause tree", get_tree().paused, false)
	_expect_int("F does not change mouse mode", Input.mouse_mode, mouse_before)
	_expect_bool("F does not open shop panel", bool(_shop.get("visible")), false)
	var result_panel := get_tree().get_first_node_in_group("result_panel")
	_expect_bool("F leaves no visible result panel", result_panel == null or not bool(result_panel.get("visible")), true)
	_expect_bool("F leaves no inventory_panel group node", get_tree().get_first_node_in_group("inventory_panel") == null, true)
	_expect_bool("F does not open InventoryPanel scene", ResourceLoader.exists("res://Scenes/UI/InventoryPanel.tscn"), false)
	_expect_bool("F does not require old deliver panel", ResourceLoader.exists("res://Scripts/ui/InventoryPanel.gd"), false)
	# 组 0→1 自动显示是气泡（不暂停、不是面板）
	_expect_bool("F auto-shows guide bubble", bool(_npc.call("is_bubble_visible")), true)
	_expect_bool("F bubble is not a paused panel", get_tree().paused, false)
	_npc.global_position = GUIDE_FAR
	_npc.call("refresh_state")


func _deliver_nearby_interactables() -> void:
	# 附近有更近的交互物（掉落物 / 地块）时，F 仍按与阿豆距离直接交付（不要求阿豆是最近对象），且不消耗它们
	await _case()
	RunState.guide_met = false
	RunState.guide_auto_shown = false
	_npc.global_position = Vector3(0.0, 0.0, 2.0)
	_npc.call("refresh_state")
	var pickup := ITEM_PICKUP_SCENE.instantiate() as Node3D
	add_child(pickup)
	pickup.global_position = Vector3(0.0, 0.0, 0.4)
	pickup.call("setup", {"item_id": "pitchfork", "name": "草叉", "value": -1, "ammo": -1})
	_trash.append(pickup)
	var plot := _new_plot(Vector3(0.0, 0.0, 0.8))
	RunState.add_item("mushroom", 20)
	RunState.select_slot(0)
	_inv_emits = 0
	_mushroom_emits = 0
	_expect_bool("F with closer interactables still delivers", bool(_tool.call("debug_deliver")), true)
	_expect_int("F with closer interactables adds gold 20", RunState.gold, 20)
	_expect_int("F with closer interactables removes mushroom", RunState.get_item_count("mushroom"), 0)
	_expect_str("F with closer interactables toast", _toast(), "交付 蘑菇：+20 金（当前金币 20）")
	_expect_int("F with closer interactables emits once", _inv_emits, 1)
	_expect_bool("nearby pickup not consumed", is_instance_valid(pickup) and pickup.is_in_group("item_pickups"), true)
	_expect_int("nearby plot untouched", _plot_state(plot), CropGrowth.State.EMPTY)
	_expect_bool("mushroom delivered flag set", RunState.guide_mushroom_delivered, true)
	_expect_int("mushroom_delivered emitted once", _mushroom_emits, 1)
	_expect_bool("F with closer interactables does not pause", get_tree().paused, false)
	# 组 0→1 自动显示（在气泡范围内）
	_expect_bool("auto-show bubble active", bool(_npc.call("is_bubble_visible")), true)
	_expect_int("auto-show npc group 1", int(_npc.call("get_current_group")), 1)
	_expect_str("auto-show sentence", str(_npc.call("get_current_sentence")), GROUP1_LINE1)
	_npc.global_position = GUIDE_FAR
	_npc.call("refresh_state")


func _deliver_guide_group_linkage() -> void:
	# A) 组 0→1 自动显示：F（deliver 动作）交付蘑菇 → 范围内 → 自动显示组 1 第 1 句（不暂停、guide_met 仍 false）
	await _case()
	RunState.guide_met = false
	RunState.guide_auto_shown = false
	_npc.global_position = Vector3(0.0, 0.0, 2.0)
	_npc.call("refresh_state")
	_expect_int("linkage start group 0", int(_npc.call("get_current_group")), 0)
	_expect_bool("linkage bubble hidden before delivery", bool(_npc.call("is_bubble_visible")), false)
	_expect_bool("linkage player in bubble range", bool(_npc.call("is_player_in_bubble_range")), true)
	RunState.add_item("mushroom", 20)
	RunState.select_slot(0)
	_inv_emits = 0
	_mushroom_emits = 0
	_tool.call("_unhandled_input", _action_event("deliver"))
	_expect_int("linkage gold 20 after F via deliver action", RunState.gold, 20)
	_expect_str("linkage toast", _toast(), "交付 蘑菇：+20 金（当前金币 20）")
	_expect_bool("linkage mushroom flag set", RunState.guide_mushroom_delivered, true)
	_expect_int("linkage mushroom signal once", _mushroom_emits, 1)
	_expect_int("linkage group 1", RunState.get_guide_group(), 1)
	_expect_bool("linkage auto bubble active", bool(_npc.call("is_bubble_visible")), true)
	_expect_int("linkage npc group 1", int(_npc.call("get_current_group")), 1)
	_expect_int("linkage sentence index 0", int(_npc.call("get_current_sentence_index")), 0)
	_expect_str("linkage sentence is group 1 line 1", str(_npc.call("get_current_sentence")), GROUP1_LINE1)
	_expect_bool("linkage bubble open", bool(_bubble.call("is_open")), true)
	_expect_str("linkage bubble speaker", str(_bubble.call("get_speaker_text")), "阿豆")
	_expect_str("linkage bubble body", str(_bubble.call("get_body_text")), GROUP1_LINE1)
	_expect_str("linkage bubble hint", str(_bubble.call("get_hint_text")), "按 E 继续 ▸")
	_expect_int("linkage guide_group_seen 1", RunState.guide_group_seen, 1)
	_expect_bool("linkage marker hidden while bubble active", bool(_npc.call("is_marker_visible")), false)
	_expect_bool("linkage guide_met still false", RunState.guide_met, false)
	_expect_bool("linkage does not pause", get_tree().paused, false)
	_expect_bool("linkage bubble on screen (headless)", bool(_npc.call("is_bubble_on_screen")), true)
	# 已在组 1 再卖一朵：不重复自动显示、不重置句子
	RunState.add_item("mushroom", 20)
	RunState.select_slot(0)
	_inv_emits = 0
	_mushroom_emits = 0
	_expect_bool("second mushroom F handled", bool(_tool.call("debug_deliver")), true)
	_expect_int("second mushroom gold 40", RunState.gold, 40)
	_expect_int("second mushroom signal once", _mushroom_emits, 1)
	_expect_bool("second mushroom keeps bubble active", bool(_npc.call("is_bubble_visible")), true)
	_expect_int("second mushroom keeps sentence index 0", int(_npc.call("get_current_sentence_index")), 0)
	_expect_str("second mushroom keeps sentence", str(_npc.call("get_current_sentence")), GROUP1_LINE1)
	_expect_int("second mushroom keeps group seen 1", RunState.guide_group_seen, 1)
	_expect_bool("second mushroom keeps guide_met false", RunState.guide_met, false)
	_npc.global_position = GUIDE_FAR
	_npc.call("refresh_state")

	# B) 只卖作物不触发组 1 / 不置蘑菇标记 / 不 emit 蘑菇信号；之后再卖蘑菇才自动显示
	await _case()
	RunState.guide_met = false
	RunState.guide_auto_shown = false
	_npc.global_position = Vector3(0.0, 0.0, 2.0)
	_npc.call("refresh_state")
	RunState.add_item("carrot", 45)   # 0
	RunState.add_item("pumpkin", 82)  # 1
	RunState.select_slot(0)
	_mushroom_emits = 0
	_expect_bool("crop F carrot handled", bool(_tool.call("debug_deliver")), true)
	_expect_int("crop F carrot gold 45", RunState.gold, 45)
	_expect_bool("crop F keeps mushroom flag false", RunState.guide_mushroom_delivered, false)
	_expect_int("crop F emits no mushroom signal", _mushroom_emits, 0)
	_expect_int("crop F keeps group 0", RunState.get_guide_group(), 0)
	_expect_bool("crop F does not auto-show bubble", bool(_npc.call("is_bubble_visible")), false)
	_expect_int("crop F keeps group seen 0", RunState.guide_group_seen, 0)
	_expect_bool("crop F lights unread marker", bool(_npc.call("is_marker_visible")), true)
	RunState.select_slot(1)
	_expect_bool("crop F pumpkin handled", bool(_tool.call("debug_deliver")), true)
	_expect_int("crop F pumpkin gold 127", RunState.gold, 127)
	_expect_bool("crop F pumpkin keeps mushroom flag false", RunState.guide_mushroom_delivered, false)
	_expect_int("crop F pumpkin emits no mushroom signal", _mushroom_emits, 0)
	_expect_int("crop F pumpkin keeps group 0", RunState.get_guide_group(), 0)
	_expect_bool("crop F pumpkin keeps bubble hidden", bool(_npc.call("is_bubble_visible")), false)
	RunState.add_item("mushroom", 20)  # 槽 0（第一个空槽）
	RunState.select_slot(0)
	_mushroom_emits = 0
	_expect_bool("mushroom F after crops handled", bool(_tool.call("debug_deliver")), true)
	_expect_int("mushroom after crops gold 147", RunState.gold, 147)
	_expect_bool("mushroom after crops flag true", RunState.guide_mushroom_delivered, true)
	_expect_int("mushroom after crops signal once", _mushroom_emits, 1)
	_expect_int("mushroom after crops group 1", RunState.get_guide_group(), 1)
	_expect_bool("mushroom after crops auto bubble active", bool(_npc.call("is_bubble_visible")), true)
	_expect_str("mushroom after crops auto sentence", str(_npc.call("get_current_sentence")), GROUP1_LINE1)
	_expect_int("mushroom after crops group seen 1", RunState.guide_group_seen, 1)
	_expect_bool("mushroom after crops guide_met false", RunState.guide_met, false)
	_npc.global_position = GUIDE_FAR
	_npc.call("refresh_state")

	# C) 只卖核心：不置蘑菇标记/不 emit 蘑菇信号；获得核心推进到的组（2/3）不自动显示；之后卖蘑菇也不自动显示
	await _case()
	RunState.guide_met = false
	RunState.guide_auto_shown = false
	_npc.global_position = Vector3(0.0, 0.0, 2.0)
	_npc.call("refresh_state")
	RunState.add_item("base_core", 132)
	_npc.call("refresh_state")
	_expect_int("core linkage synced to group 2", int(_npc.call("get_current_group")), 2)
	RunState.select_slot(0)
	_mushroom_emits = 0
	_expect_bool("base core F handled", bool(_tool.call("debug_deliver")), true)
	_expect_int("base core F gold 132", RunState.gold, 132)
	_expect_bool("base core F keeps mushroom flag false", RunState.guide_mushroom_delivered, false)
	_expect_int("base core F emits no mushroom signal", _mushroom_emits, 0)
	_expect_int("base core F keeps group 2", RunState.get_guide_group(), 2)
	_expect_bool("base core F does not auto-show bubble", bool(_npc.call("is_bubble_visible")), false)
	_expect_int("base core F keeps group seen 0", RunState.guide_group_seen, 0)
	RunState.add_item("elite_core", 450)
	_npc.call("refresh_state")
	_expect_int("elite linkage synced to group 3", int(_npc.call("get_current_group")), 3)
	RunState.select_slot(RunState.find_item_slot("elite_core"))
	_expect_bool("elite core F handled", bool(_tool.call("debug_deliver")), true)
	_expect_int("elite core F gold 582", RunState.gold, 582)
	_expect_bool("elite core F keeps mushroom flag false", RunState.guide_mushroom_delivered, false)
	_expect_int("elite core F emits no mushroom signal", _mushroom_emits, 0)
	_expect_int("elite core F keeps group 3", RunState.get_guide_group(), 3)
	_expect_bool("elite core F does not auto-show bubble", bool(_npc.call("is_bubble_visible")), false)
	_expect_bool("elite core F keeps guide_met false", RunState.guide_met, false)
	RunState.add_item("mushroom", 20)
	RunState.select_slot(RunState.find_item_slot("mushroom"))
	_expect_bool("mushroom F at group 3 handled", bool(_tool.call("debug_deliver")), true)
	_expect_int("mushroom at group 3 gold 602", RunState.gold, 602)
	_expect_bool("mushroom at group 3 flag true", RunState.guide_mushroom_delivered, true)
	_expect_int("mushroom at group 3 signal once", _mushroom_emits, 1)
	_expect_int("mushroom at group 3 group stays 3", RunState.get_guide_group(), 3)
	_expect_bool("mushroom at group 3 does not auto-show", bool(_npc.call("is_bubble_visible")), false)
	_expect_int("mushroom at group 3 group seen still 0", RunState.guide_group_seen, 0)
	_npc.global_position = GUIDE_FAR
	_npc.call("refresh_state")


func _deliver_tab_and_inventory_panel_gone() -> void:
	# Tab 无任何效果（无暂停/无面板/不改物品与选中/不提示/不改鼠标）；InventoryPanel 已删除、无背包
	await _case()
	RunState.add_item("pistol")
	RunState.select_slot(0)
	var toast_before := _toast()
	var inv_before := _item_ids()
	var gold_before := RunState.gold
	var mouse_before := Input.mouse_mode
	Input.parse_input_event(_key_event(KEY_TAB, true))
	await get_tree().process_frame
	Input.parse_input_event(_key_event(KEY_TAB, false))
	await get_tree().process_frame
	_expect_bool("Tab does not pause", get_tree().paused, false)
	_expect_bool("Tab keeps inventory", _item_ids() == inv_before, true)
	_expect_int("Tab keeps gold", RunState.gold, gold_before)
	_expect_int("Tab keeps selection", RunState.get_selected_slot(), 0)
	_expect_bool("Tab opens no shop panel", bool(_shop.get("visible")), false)
	_expect_bool("Tab leaves no inventory_panel group", get_tree().get_first_node_in_group("inventory_panel") == null, true)
	_expect_str("Tab shows no toast", _toast(), toast_before)
	_expect_int("Tab does not change mouse mode", Input.mouse_mode, mouse_before)
	_tool.call("_unhandled_input", _key_event(KEY_TAB, true))
	_expect_bool("Tab via tool input has no effect", get_tree().paused == false and _item_ids() == inv_before, true)
	# InventoryPanel 已删除：场景/脚本/组/Level01 引用/GuideNPC 引用均不存在
	_expect_bool("InventoryPanel scene removed", ResourceLoader.exists("res://Scenes/UI/InventoryPanel.tscn"), false)
	_expect_bool("InventoryPanel script removed", ResourceLoader.exists("res://Scripts/ui/InventoryPanel.gd"), false)
	_expect_bool("no inventory_panel group node", get_tree().get_first_node_in_group("inventory_panel") == null, true)
	_expect_bool("Level01 source has no InventoryPanel", FileAccess.get_file_as_string("res://Scenes/World/Level01.tscn").contains("InventoryPanel"), false)
	_expect_bool("GuideNPC source has no inventory_panel", FileAccess.get_file_as_string("res://Scripts/world/GuideNPC.gd").contains("inventory_panel"), false)
	_expect_bool("GuideNPC source has no InventoryPanel", FileAccess.get_file_as_string("res://Scripts/world/GuideNPC.gd").contains("InventoryPanel"), false)
	_expect_bool("no inventory input action", InputMap.has_action("inventory"), false)
	# 旧交付入口全部删除
	_expect_bool("RunState has no deliver_selected (old)", RunState.has_method("deliver_selected"), false)
	_expect_bool("GuideNPC has no deliver()", _npc.has_method("deliver"), false)
	_expect_bool("GuideNPC has secondary_interact", _npc.has_method("secondary_interact"), true)
	_expect_bool("GuideNPC has no open_deliver", _npc.has_method("open_deliver"), false)
	_expect_bool("GuideNPC has no open (old dialogue menu)", _npc.has_method("open"), false)

# ================================================================ 8) InputMap / 旧 API 清理（运行时 + 静态扫描）

func _test_cleanup() -> void:
	await _cleanup_input_map()
	await _cleanup_runstate_old_api()
	await _cleanup_production_static_scan()
	await _cleanup_components_and_hud()


func _cleanup_input_map() -> void:
	await _case()
	# 新动作/保留动作存在且物理键正确
	_expect_bool("hotbar_1 exists", InputMap.has_action("hotbar_1"), true)
	_expect_bool("hotbar_1 key 1", _action_has_key(InputMap.action_get_events("hotbar_1"), KEY_1), true)
	_expect_bool("hotbar_2 exists", InputMap.has_action("hotbar_2"), true)
	_expect_bool("hotbar_2 key 2", _action_has_key(InputMap.action_get_events("hotbar_2"), KEY_2), true)
	_expect_bool("hotbar_3 exists", InputMap.has_action("hotbar_3"), true)
	_expect_bool("hotbar_3 key 3", _action_has_key(InputMap.action_get_events("hotbar_3"), KEY_3), true)
	_expect_bool("hotbar_4 exists", InputMap.has_action("hotbar_4"), true)
	_expect_bool("hotbar_4 key 4", _action_has_key(InputMap.action_get_events("hotbar_4"), KEY_4), true)
	_expect_bool("hotbar_5 exists", InputMap.has_action("hotbar_5"), true)
	_expect_bool("hotbar_5 key 5", _action_has_key(InputMap.action_get_events("hotbar_5"), KEY_5), true)
	_expect_bool("drop_item exists", InputMap.has_action("drop_item"), true)
	_expect_bool("drop_item key Q", _action_has_key(InputMap.action_get_events("drop_item"), KEY_Q), true)
	_expect_bool("deliver exists", InputMap.has_action("deliver"), true)
	_expect_bool("deliver key F", _action_has_key(InputMap.action_get_events("deliver"), KEY_F), true)
	_expect_bool("interact key E", _action_has_key(InputMap.action_get_events("interact"), KEY_E), true)
	_expect_bool("restart key R", _action_has_key(InputMap.action_get_events("restart"), KEY_R), true)
	_expect_bool("tool_use left mouse", _action_has_mouse_button(InputMap.action_get_events("tool_use"), MOUSE_BUTTON_LEFT), true)
	_expect_bool("drop_item bound to exactly one event", InputMap.action_get_events("drop_item").size(), 1)
	_expect_bool("deliver bound to exactly one event", InputMap.action_get_events("deliver").size(), 1)
	# 旧动作删除：seed_cycle / fertilize / inventory
	for action in OLD_INPUT_ACTIONS:
		_expect_bool("old action removed: " + action, InputMap.has_action(action), false)
	# 所有游戏动作存在且都不绑定 Tab（Tab 无任何功能）
	for action in GAME_ACTIONS:
		_expect_bool("game action exists: " + action, InputMap.has_action(action), true)
		var events: Array = InputMap.action_get_events(action) if InputMap.has_action(action) else []
		_expect_bool("no Tab binding: " + action, _action_has_key(events, KEY_TAB), false)
	# project.godot 输入映射：无旧动作；有新动作定义
	var project_text := FileAccess.get_file_as_string("res://project.godot")
	_expect_bool("project.godot has no seed_cycle", project_text.contains("seed_cycle"), false)
	_expect_bool("project.godot has no fertilize", project_text.contains("fertilize"), false)
	_expect_bool("project.godot has no inventory action", project_text.contains("inventory"), false)
	_expect_bool("project.godot defines drop_item", project_text.contains("drop_item={"), true)
	_expect_bool("project.godot defines deliver", project_text.contains("deliver={"), true)
	_expect_bool("project.godot defines hotbar_5", project_text.contains("hotbar_5={"), true)
	_expect_bool("project.godot keeps hotbar_1..4", project_text.contains("hotbar_1={") and project_text.contains("hotbar_2={") and project_text.contains("hotbar_3={") and project_text.contains("hotbar_4={"), true)
	_expect_bool("project.godot keeps interact/tool_use/restart", project_text.contains("interact={") and project_text.contains("tool_use={") and project_text.contains("restart={"), true)


func _cleanup_runstate_old_api() -> void:
	await _case()
	# 旧字段已删除
	var prop_names: Dictionary = {}
	for prop in RunState.get_property_list():
		prop_names[str(prop.get("name", ""))] = true
	for field in OLD_RUNSTATE_FIELDS:
		_expect_bool("RunState old field removed: " + field, prop_names.has(field), false)
	# 新字段存在
	for field in ["gold", "hp", "run_time", "run_active", "guide_met", "guide_auto_shown", "guide_group_seen", "guide_mushroom_delivered", "guide_base_core_obtained", "guide_elite_core_obtained", "boss_defeated", "boss_result_shown"]:
		_expect_bool("RunState field exists: " + field, prop_names.has(field), true)
	# 旧方法已删除
	var method_names: Dictionary = {}
	for method in RunState.get_method_list():
		method_names[str(method.get("name", ""))] = true
	for old_method in OLD_RUNSTATE_METHODS:
		_expect_bool("RunState old method removed: " + old_method, method_names.has(old_method), false)
	# 新 API 存在
	for new_method in ["get_selected_slot", "select_slot", "get_slot", "get_selected_item", "get_selected_item_id", "get_item_count", "find_item_slot", "has_free_slot", "add_item", "remove_item_at", "deliver_selected_item", "set_slot_ammo", "get_item_name", "is_deliverable", "is_seed_item", "is_valued_item", "get_item_use_hint", "format_pickup_prompt", "format_pickup_toast", "buy_item", "reset_run"]:
		_expect_bool("RunState new method exists: " + new_method, method_names.has(new_method), true)
	# 旧信号已删除；新信号存在
	for old_signal in OLD_RUNSTATE_SIGNALS:
		_expect_bool("RunState old signal removed: " + old_signal, RunState.has_signal(old_signal), false)
	for new_signal in ["inventory_changed", "mushroom_delivered", "health_changed"]:
		_expect_bool("RunState signal exists: " + new_signal, RunState.has_signal(new_signal), true)
	# 旧常量已删除；新常量存在
	var script_obj: Variant = RunState.get_script()
	var consts: Dictionary = script_obj.get_script_constant_map() if script_obj != null else {}
	for old_const in OLD_RUNSTATE_CONSTS:
		_expect_bool("RunState old const removed: " + old_const, consts.has(old_const), false)
	for new_const in ["INVENTORY_SIZE", "ITEM_NAMES", "WEAPON_MAGAZINES", "TOOL_ITEM_IDS", "SEED_ITEM_IDS", "DELIVERABLE_ITEM_IDS", "VALUED_ITEM_DEFAULTS", "MEDKIT_HEAL", "MUSHROOM_PRICE", "SHOP_ITEMS"]:
		_expect_bool("RunState const exists: " + new_const, consts.has(new_const), true)
	# 保留的旧资产/新入口：get_guide_group / has_unread_guide_content 仍在
	for kept in ["CROPS", "MAX_HP"]:
		_expect_bool("RunState kept const: " + kept, consts.has(kept), true)


func _cleanup_production_static_scan() -> void:
	await _case()
	# 生产脚本静态扫描：不得再引用旧 RunState API / 旧 action 字面量 / 旧面板标识
	var script_files: Array[String] = []
	_collect_files("res://Scripts", ".gd", script_files)
	_expect_bool("production scripts scanned (>20)", script_files.size() > 20, true)
	var old_api_hits: Array[String] = []
	var action_hits: Array[String] = []
	var panel_hits: Array[String] = []
	var tab_hits: Array[String] = []
	var old_api_names: Array[String] = []
	for name in OLD_RUNSTATE_METHODS:
		old_api_names.append(name)
	for name in OLD_RUNSTATE_FIELDS:
		old_api_names.append(name)
	for name in OLD_RUNSTATE_CONSTS:
		old_api_names.append(name)
	for name in OLD_RUNSTATE_SIGNALS:
		old_api_names.append(name)
	for path in script_files:
		var text := FileAccess.get_file_as_string(path)
		for old_name in old_api_names:
			if old_name == "deliver_selected":
				# 注意：新方法 deliver_selected_item 含旧名前缀，只查旧调用形态（拆串避免本测试自指）
				var old_prefix := "RunState." + "deliver_selected"
				if text.contains(old_prefix + "(") or text.contains(old_prefix + " ") or text.contains(old_prefix + "["):
					old_api_hits.append(path + " -> " + old_prefix)
				continue
			if text.contains("RunState." + old_name):
				old_api_hits.append(path + " -> RunState." + old_name)
		for literal in OLD_ACTION_LITERALS:
			if text.contains(literal):
				action_hits.append(path + " -> " + literal)
		for panel_literal in ["inventory_panel", "InventoryPanel.tscn", "InventoryPanel.gd"]:
			if text.contains(panel_literal):
				panel_hits.append(path + " -> " + panel_literal)
		if path.ends_with("Scripts/ui/HUD.gd") and text.contains("Tab"):
			tab_hits.append(path)
	_expect_int("production code references to old RunState API", old_api_hits.size(), 0)
	_expect_int("production code old action literals", action_hits.size(), 0)
	_expect_int("production code old panel identifiers", panel_hits.size(), 0)
	_expect_int("HUD source Tab references", tab_hits.size(), 0)
	if not old_api_hits.is_empty():
		print("[m5_inventory_test] old API hits: " + str(old_api_hits))
	if not action_hits.is_empty():
		print("[m5_inventory_test] old action hits: " + str(action_hits))
	if not panel_hits.is_empty():
		print("[m5_inventory_test] old panel hits: " + str(panel_hits))

	# 场景文件静态扫描：无 InventoryPanel / 旧 action 绑定 / Tab 文案
	var scene_files: Array[String] = []
	_collect_files("res://Scenes", ".tscn", scene_files)
	_expect_bool("scene files scanned (>10)", scene_files.size() > 10, true)
	var scene_hits: Array[String] = []
	for path in scene_files:
		var text := FileAccess.get_file_as_string(path)
		for term in ["InventoryPanel", "inventory_panel", "seed_cycle", "fertilize", "\"inventory\"", "Tab "]:
			if text.contains(term):
				scene_hits.append(path + " -> " + term)
	_expect_int("scene files old panel/action/Tab references", scene_hits.size(), 0)
	if not scene_hits.is_empty():
		print("[m5_inventory_test] scene hits: " + str(scene_hits))

	# 当前测试文件自身：不依赖已删除的 InventoryPanel / 旧交付 API
	var self_source := FileAccess.get_file_as_string("res://Tests/m5_inventory_test.gd")
	_expect_bool("test file does not preload InventoryPanel", self_source.contains("preload(\"res://Scenes/UI/InventoryPanel"), false)
	_expect_bool("test file does not load InventoryPanel scene", self_source.contains("load(\"res://Scenes/UI/InventoryPanel"), false)
	_expect_bool("test file does not preload old InventoryPanel script", self_source.contains("preload(\"res://Scripts/ui/InventoryPanel"), false)
	# 旧调用/旧字段在测试自身也不出现（拆串匹配，避免断言字面量自指）
	_expect_bool("test file does not call old deliver_selected( on RunState", self_source.contains("RunState." + "deliver_selected("), false)
	_expect_bool("test file does not access old seed_stock field", self_source.contains("RunState." + "seed_stock"), false)
	_expect_bool("test file references inventory_panel only as absence-check literal", self_source.contains("\"inventory_" + "panel\""), true)


func _cleanup_components_and_hud() -> void:
	await _case()
	# PlayerTool：新调试入口存在；旧次级交互不存在
	_expect_bool("PlayerTool has debug_use_tool", _tool.has_method("debug_use_tool"), true)
	_expect_bool("PlayerTool has debug_drop_item", _tool.has_method("debug_drop_item"), true)
	_expect_bool("PlayerTool has debug_deliver", _tool.has_method("debug_deliver"), true)
	_expect_bool("PlayerTool has no try_secondary_interact", _tool.has_method("try_secondary_interact"), false)
	_expect_bool("InteractionComponent has no try_secondary_interact", _interaction.has_method("try_secondary_interact"), false)
	_expect_bool("InteractionComponent has try_interact (E)", _interaction.has_method("try_interact"), true)
	# PlayerController 不再消费 Q / F / 种子 / 施肥（全部由 PlayerTool 经 InputMap 处理）
	var pc_source := FileAccess.get_file_as_string("res://Scripts/player/PlayerController.gd")
	_expect_bool("PlayerController source has no drop_item", pc_source.contains("drop_item"), false)
	_expect_bool("PlayerController source has no deliver action", pc_source.contains("\"deliver\"") or pc_source.contains("'deliver'"), false)
	_expect_bool("PlayerController source has no seed_cycle", pc_source.contains("seed_cycle"), false)
	_expect_bool("PlayerController source has no fertilize", pc_source.contains("fertilize"), false)
	_expect_bool("PlayerController source has no inventory", pc_source.contains("inventory"), false)
	# InteractionComponent 只负责 E；旧 F 次级交互方法/调用删除
	var ic_source := FileAccess.get_file_as_string("res://Scripts/player/InteractionComponent.gd")
	_expect_bool("InteractionComponent source has no try_secondary_interact func", ic_source.contains("func try_secondary_interact"), false)
	_expect_bool("InteractionComponent source has no interact action hack? keeps E", ic_source.contains("is_action_pressed(\"interact\")"), true)
	# GuideNPC：旧 deliver()/open_deliver/面板互斥清理；_blocking_panel_open 只认 shop/result
	_expect_bool("GuideNPC has no deliver method", _npc.has_method("deliver"), false)
	_expect_bool("GuideNPC has secondary_interact", _npc.has_method("secondary_interact"), true)
	_expect_bool("GuideNPC has no open_deliver", _npc.has_method("open_deliver"), false)
	_expect_bool("GuideNPC has no open (old dialogue menu)", _npc.has_method("open"), false)
	var npc_source := FileAccess.get_file_as_string("res://Scripts/world/GuideNPC.gd")
	_expect_bool("GuideNPC blocking panels are shop/result only", npc_source.contains("[\"shop_panel\", \"result_panel\"]"), true)
	_expect_bool("GuideNPC source has no inventory_panel", npc_source.contains("inventory_panel"), false)
	_expect_bool("GuideNPC source has no InventoryPanel", npc_source.contains("InventoryPanel"), false)
	_expect_bool("GuideNPC source keeps mushroom_delivered connection", npc_source.contains("RunState.mushroom_delivered.connect"), true)
	_expect_bool("GuideNPC source has no deliver_selected( old call", npc_source.contains("deliver_selected("), false)
	# 真实 HUD：5 格 ItemBar / 新 Controls / 无旧节点与旧 API
	_real_hud = HUD_SCENE.instantiate()
	add_child(_real_hud)
	await get_tree().process_frame
	_expect_bool("HUD has no ToolBar", _real_hud.get_node_or_null("Root/ToolBar") == null, true)
	_expect_bool("HUD has no SeedBar", _real_hud.get_node_or_null("Root/SeedBar") == null, true)
	_expect_bool("HUD has ItemBar", _real_hud.get_node_or_null("Root/ItemBar") != null, true)
	_expect_bool("HUD has ItemBar/ItemSlot1..5", _real_hud.get_node_or_null("Root/ItemBar/ItemSlot1") != null and _real_hud.get_node_or_null("Root/ItemBar/ItemSlot5") != null, true)
	_expect_bool("HUD has ItemInfo", _real_hud.get_node_or_null("Root/ItemInfo") != null, true)
	_expect_bool("HUD has no get_tool_slot_state", _real_hud.has_method("get_tool_slot_state"), false)
	_expect_bool("HUD has no get_seed_slot_state", _real_hud.has_method("get_seed_slot_state"), false)
	_expect_bool("HUD has get_item_slot_state", _real_hud.has_method("get_item_slot_state"), true)
	_expect_str("HUD controls text", str(_real_hud.call("get_controls_text")), "WASD 移动 · Shift 冲刺 · Space 跳跃 · E 交互/拾取 · 左键 使用物品 · 1-5 选择物品栏 · Q 丢弃 · F 交付")
	_expect_bool("HUD controls has no Tab", str(_real_hud.call("get_controls_text")).contains("Tab"), false)
	_expect_str("HUD item info empty by default", str(_real_hud.call("get_item_info_text")), "当前物品：空")
	var hud_source := FileAccess.get_file_as_string("res://Scripts/ui/HUD.gd")
	_expect_bool("HUD source has no Tab", hud_source.contains("Tab"), false)
	_expect_bool("HUD source has no inventory_panel", hud_source.contains("inventory_panel"), false)
	var shop_source := FileAccess.get_file_as_string("res://Scripts/ui/ShopPanel.gd")
	_expect_bool("ShopPanel source has no inventory_panel", shop_source.contains("inventory_panel"), false)
	_expect_bool("ShopPanel source has no InventoryPanel", shop_source.contains("InventoryPanel"), false)
	_expect_bool("ShopPanel source has no _inventory_panel_open", shop_source.contains("_inventory_panel_open"), false)
	# 清理真实 HUD
	_real_hud.queue_free()
	_real_hud = null
	await get_tree().process_frame
	await get_tree().process_frame


# ================================================================ 静态/几何辅助

func _collect_files(dir_path: String, suffix: String, out: Array[String]) -> void:
	for file_name in DirAccess.get_files_at(dir_path):
		if file_name.ends_with(suffix):
			out.append(dir_path.path_join(file_name))
	for sub_dir in DirAccess.get_directories_at(dir_path):
		_collect_files(dir_path.path_join(sub_dir), suffix, out)


func _last_pickup() -> Node3D:
	var pickups := get_tree().get_nodes_in_group("item_pickups")
	if pickups.is_empty():
		return null
	return pickups[pickups.size() - 1] as Node3D


## 静态体下所有 CollisionShape3D 的世界空间 AABB 并集（MushroomSpawner 避障校验用）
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


# ================================================================ 断言 helper

func _expect_bool(label: String, actual: bool, expected: bool) -> void:
	var ok := actual == expected
	if not ok:
		_failed = true
	print("[m5_inventory_test] %s %s: %s (expected %s)" % ["OK  " if ok else "FAIL", label, actual, expected])


func _expect_int(label: String, actual: int, expected: int) -> void:
	var ok := actual == expected
	if not ok:
		_failed = true
	print("[m5_inventory_test] %s %s: %d (expected %d)" % ["OK  " if ok else "FAIL", label, actual, expected])


func _expect_str(label: String, actual: String, expected: String) -> void:
	var ok := actual == expected
	if not ok:
		_failed = true
	print("[m5_inventory_test] %s %s: %s (expected %s)" % ["OK  " if ok else "FAIL", label, actual, expected])


func _expect_contains(label: String, actual: String, expected_part: String) -> void:
	var ok := actual.contains(expected_part)
	if not ok:
		_failed = true
	print("[m5_inventory_test] %s %s: \"%s\" contains \"%s\"" % ["OK  " if ok else "FAIL", label, actual, expected_part])


func _expect(label: String, actual: float, expected: float, tolerance: float) -> void:
	var ok := absf(actual - expected) <= tolerance
	if not ok:
		_failed = true
	print("[m5_inventory_test] %s %s: %.3f (expected %.3f +- %.3f)" % ["OK  " if ok else "FAIL", label, actual, expected, tolerance])
