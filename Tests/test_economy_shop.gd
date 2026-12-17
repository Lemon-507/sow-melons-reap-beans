extends Node
## 验收测试 2：商店规则、步枪核心消耗、解锁标记持久化与完整成长闭环。

const TEST := "test_economy_shop"
const LEVEL_SCENE := "res://Scenes/World/Level01.tscn"
const UNLOCKED_TEXTS := [
	"草叉    20 金    —  可以用来对付害虫，也可以用来对付作物",
	"喷壶    20 金    —  给作物浇水，快快长高",
	"胡萝卜种子    20 金    —  在这个星球上，胡萝卜似乎产生了意想不到的变化……",
	"南瓜种子    30 金    —  南瓜一般不会变异，但万一跟胡萝卜种在一起……？",
	"霸主种子    250 金    —  好吧，这是不一般的南瓜",
	"手枪    150 金    —  七步之内，枪又准又快",
	"步枪    300金且物品栏内至少有一个基础核心    —  我建议最终boss前带上这个",
	"肥料    10 金    —  作物施点肥能卖更贵一些",
	"医疗包    30 金    —  紧急状态下使用",
]
const LOCK_PUMPKIN := "未解锁：获得基础核心后解锁"
const LOCK_BOSS := "未解锁：获得强化核心后解锁"
const ERR_FULL := "物品栏已满（5/5），无法购买（先丢弃或交付一件物品）"
const ERR_CORE := "需要 1 个基础核心（放在物品栏内）才能购买步枪"

var _checks := 0
var _fails := 0
var _level: Node3D


func _ok(label: String, condition: bool) -> void:
	_checks += 1
	if condition:
		print("[%s] OK %s" % [TEST, label])
	else:
		_fails += 1
		print("[%s] FAIL %s" % [TEST, label])


func _finish() -> void:
	print("[%s] RESULT: %s (%d checks, %d failed)" % [TEST, "PASS" if _fails == 0 else "FAIL", _checks, _fails])
	get_tree().quit(0 if _fails == 0 else 1)


func _ready() -> void:
	await _run()
	_finish()


func _fresh_level() -> void:
	if _level != null and is_instance_valid(_level):
		_level.queue_free()
		await get_tree().process_frame
	SaveManager.clear_all_saves()
	RunState.reset_run()
	_level = load(LEVEL_SCENE).instantiate()
	add_child(_level)
	await get_tree().process_frame
	await get_tree().process_frame
	await get_tree().physics_frame


func _controller() -> Level01Controller:
	return get_tree().get_first_node_in_group("level_controller") as Level01Controller


func _remove_pests(plot: Plot) -> void:
	for node in get_tree().get_nodes_in_group("pests"):
		if node is Pest and (node as Pest).plot_ref == plot:
			node.get_parent().remove_child(node)
			node.queue_free()
	plot.pest_count = 0


func _teleport(position_value: Vector3) -> void:
	_controller().get_player().global_position = position_value
	await get_tree().physics_frame
	await get_tree().physics_frame


func _run() -> void:
	# --- 初始状态 ---
	RunState.reset_run()
	_ok("initial run state empty", RunState.gold == 0 and RunState.hp == 100 and RunState.selected_slot == 0 and RunState.run_active and RunState.has_empty_slot())
	var initially_empty := true
	for slot in RunState.inventory:
		if slot is Dictionary and not slot.is_empty():
			initially_empty = false
	_ok("all 5 slots empty, no equipment", initially_empty and RunState.find_item_slot("pitchfork") < 0)
	_ok("shop order fixed", RunState.SHOP_ORDER == ["pitchfork", "watering_can", "carrot_seed", "pumpkin_seed", "boss_seed", "pistol", "rifle", "fertilizer", "medkit"])
	_ok("shop prices", RunState.SHOP_PRICES["pitchfork"] == 20 and RunState.SHOP_PRICES["watering_can"] == 20 and RunState.SHOP_PRICES["carrot_seed"] == 20 and RunState.SHOP_PRICES["pumpkin_seed"] == 30 and RunState.SHOP_PRICES["boss_seed"] == 250 and RunState.SHOP_PRICES["pistol"] == 150 and RunState.SHOP_PRICES["rifle"] == 300 and RunState.SHOP_PRICES["fertilizer"] == 10 and RunState.SHOP_PRICES["medkit"] == 30)
	for i in range(UNLOCKED_TEXTS.size()):
		var item_id: String = RunState.SHOP_ORDER[i]
		var expected: String = UNLOCKED_TEXTS[i]
		if item_id == "pumpkin_seed":
			expected += "    · " + LOCK_PUMPKIN
		elif item_id == "boss_seed":
			expected += "    · " + LOCK_BOSS
		_ok("shop text %d (%s)" % [i + 1, item_id], RunState.get_shop_button_text(item_id) == expected)
	_ok("initial locks: pumpkin and boss", RunState.is_item_locked("pumpkin_seed") and RunState.is_item_locked("boss_seed") and not RunState.is_item_locked("pistol"))

	# --- 校验顺序与错误原文 ---
	_ok("unknown item", RunState.buy_item("rocket") == "未知商品")
	_ok("locked checked before gold", RunState.buy_item("pumpkin_seed") == LOCK_PUMPKIN and RunState.buy_item("boss_seed") == LOCK_BOSS)
	_ok("gold insufficient text", RunState.buy_item("pitchfork") == "金币不足（需要 20 金）")
	RunState.reset_run()
	RunState.gold = 1000
	for _i in range(5):
		RunState.add_item("carrot_seed")
	_ok("non-rifle full inventory rejected", RunState.buy_item("pitchfork") == ERR_FULL and RunState.gold == 1000 and RunState.find_item_slot("pitchfork") < 0)
	RunState.reset_run()
	RunState.gold = 300
	for _i in range(5):
		RunState.add_item("medkit")
	_ok("rifle core check before gold/full", RunState.buy_item("rifle") == ERR_CORE and RunState.gold == 300 and RunState.find_item_slot("rifle") < 0)
	RunState.reset_run()
	RunState.gold = 299
	RunState.add_item("base_core", 136)
	_ok("rifle gold check after core check", RunState.buy_item("rifle") == "金币不足（需要 300 金）" and RunState.find_item_slot("base_core") >= 0)

	# --- 步枪消耗最低价值、同值最左；满格也能买；成功自动选中新槽并满弹 ---
	RunState.reset_run()
	RunState.gold = 300
	RunState.inventory = [
		{"item_id": "base_core", "name": "基础核心", "value": 200, "ammo": -1},
		{"item_id": "base_core", "name": "基础核心", "value": 136, "ammo": -1},
		{"item_id": "base_core", "name": "基础核心", "value": 136, "ammo": -1},
		{"item_id": "medkit", "name": "医疗包", "value": -1, "ammo": -1},
		{"item_id": "medkit", "name": "医疗包", "value": -1, "ammo": -1},
	]
	var rifle_result := RunState.buy_item("rifle")
	_ok("rifle bought while inventory was full", rifle_result == "" and RunState.gold == 0)
	_ok("rifle consumed lowest-value leftmost core", str(RunState.inventory[0].get("item_id")) == "base_core" and int(RunState.inventory[0].get("value")) == 200 and str(RunState.inventory[1].get("item_id")) == "rifle" and str(RunState.inventory[2].get("item_id")) == "base_core" and int(RunState.inventory[2].get("value")) == 136)
	_ok("rifle full ammo and auto-selected new slot", int(RunState.inventory[1].get("ammo")) == 30 and RunState.selected_slot == 1)

	# --- 自动选中、满弹、可重复购买、医疗包不回血 ---
	RunState.reset_run()
	RunState.gold = 1000
	_ok("buy pistol selects new slot", RunState.buy_item("pistol") == "" and RunState.selected_slot == 0 and int(RunState.inventory[0].get("ammo")) == 6)
	_ok("buy second pistol selects next slot", RunState.buy_item("pistol") == "" and RunState.selected_slot == 1 and int(RunState.inventory[1].get("ammo")) == 6)
	RunState.hp = 50
	_ok("buying medkit does not heal", RunState.buy_item("medkit") == "" and RunState.hp == 50 and RunState.selected_slot == 2)

	# --- 解锁标记只升不降，reset_run 才清回 ---
	RunState.reset_run()
	var base_slot := RunState.add_item("base_core")
	_ok("obtaining base core unlocks pumpkin", RunState.guide_base_core_obtained and not RunState.is_item_locked("pumpkin_seed"))
	RunState.remove_item_at(base_slot)
	_ok("selling/dropping base core keeps unlock", RunState.guide_base_core_obtained and not RunState.is_item_locked("pumpkin_seed"))
	RunState.reset_run()
	_ok("reset_run relocks pumpkin", not RunState.guide_base_core_obtained and RunState.is_item_locked("pumpkin_seed"))
	RunState.add_item("elite_core")
	_ok("obtaining elite core unlocks boss seed", not RunState.is_item_locked("boss_seed"))
	RunState.reset_run()
	_ok("reset_run relocks boss seed", RunState.is_item_locked("boss_seed"))
	RunState.add_item("base_core", 100)
	RunState.gold = 300
	_ok("buying rifle consumes core but keeps unlock flag", RunState.buy_item("rifle") == "" and RunState.find_item_slot("base_core") < 0 and RunState.find_item_slot("rifle") >= 0 and RunState.guide_base_core_obtained)

	# --- 商店 UI：9 项、锁定态、tooltip、Message、成功音效路径（headless 静默） ---
	await _fresh_level()
	var shop := _level.get_node("ShopPanel") as ShopPanel
	_ok("shop opens", shop.open() and shop.is_open() and get_tree().paused)
	var buy_buttons_ok := true
	for i in range(RunState.SHOP_ORDER.size()):
		var item_id: String = RunState.SHOP_ORDER[i]
		var button := shop.get_buy_button(item_id)
		if button == null or button.text != RunState.get_shop_button_text(item_id) or button.focus_mode != Control.FOCUS_NONE:
			buy_buttons_ok = false
	_ok("shop has 9 dynamic buttons with exact text", buy_buttons_ok and shop.get_node("Root/CenterContainer/Card/VBox").get_child_count() > 9)
	var pumpkin_button := shop.get_buy_button("pumpkin_seed")
	var boss_button := shop.get_buy_button("boss_seed")
	_ok("locked buttons disabled with tooltip and tint", pumpkin_button.disabled and boss_button.disabled and pumpkin_button.tooltip_text == LOCK_PUMPKIN and boss_button.tooltip_text == LOCK_BOSS and pumpkin_button.modulate.is_equal_approx(Color(0.62, 0.64, 0.70, 1.0)))
	RunState.gold = 20
	shop.get_buy_button("pitchfork").emit_signal("pressed")
	_ok("shop purchase message and gold update", shop.get_message_text() == "已购买：草叉" and RunState.gold == 0 and RunState.find_item_slot("pitchfork") >= 0)
	shop.get_buy_button("pitchfork").emit_signal("pressed")
	_ok("shop failure message", shop.get_message_text() == "金币不足（需要 20 金）")
	RunState.guide_base_core_obtained = true
	RunState.guide_elite_core_obtained = true
	shop._refresh()
	_ok("shop refreshes unlocked visuals", not pumpkin_button.disabled and pumpkin_button.modulate.is_equal_approx(Color(1, 1, 1, 1)) and not pumpkin_button.text.contains("未解锁") and not boss_button.disabled)
	shop.close()
	# headless 下 Input.mouse_mode 恒为 VISIBLE，因此这里只验证面板关闭与解除暂停；
	# 鼠标捕获由 PlayerController._ready()/菜单关闭路径设置，在真实窗口中验证。
	_ok("shop close hides and unpauses", not shop.is_open() and not get_tree().paused)

	# --- 端到端闭环：蘑菇→金币→买种/工具→种收→基础核心→南瓜/霸主种子解锁→强化核心 ---
	await _fresh_level()
	var player := _controller().get_player()
	var guide := _level.get_node("Props/GuideNPC") as GuideNPC
	await _teleport(Vector3(-1.8, 0.95, 13.0))
	for _i in range(3):
		var mushroom_slot := RunState.add_item("mushroom", 20)
		RunState.select_slot(mushroom_slot)
		_ok("sell mushroom %d for 20" % (_i + 1), guide.secondary_interact(player))
	_ok("three mushrooms give 60 gold", RunState.gold == 60 and RunState.guide_mushroom_delivered)
	_ok("buy carrot seed / watering can / pitchfork", RunState.buy_item("carrot_seed") == "" and RunState.buy_item("watering_can") == "" and RunState.buy_item("pitchfork") == "" and RunState.gold == 0)
	var plot := _level.get_node("Props/Plot01") as Plot
	await _teleport(plot.global_position + Vector3(0, 0.95, 1.2))
	var tool := player.get_node("PlayerTool") as PlayerTool
	RunState.select_slot(RunState.find_item_slot("carrot_seed"))
	_ok("plant carrot through PlayerTool", tool.debug_use_tool() and plot.state == Plot.State.GERMINATING)
	RunState.select_slot(RunState.find_item_slot("watering_can"))
	_ok("water carrot through PlayerTool", tool.debug_use_tool() and plot.water_units == 1)
	plot.debug_advance(5.05)
	_remove_pests(plot)
	for _step in range(400):
		if plot.state == Plot.State.MONSTER:
			break
		plot.debug_advance(0.05)
	_ok("carrot mutates into monster", plot.state == Plot.State.MONSTER and plot.monster_ref != null)
	var monster := plot.monster_ref as Monster
	monster.take_damage(monster.hp)
	var core_pickup: ItemPickup = null
	for node in get_tree().get_nodes_in_group("cores"):
		if node is ItemPickup and (node as ItemPickup).item_id == "base_core":
			core_pickup = node
	_ok("base core drops with quality value 136", core_pickup != null and core_pickup.value == 136)
	core_pickup.interact(null)
	_ok("picking base core unlocks pumpkin seed", RunState.guide_base_core_obtained and not RunState.is_item_locked("pumpkin_seed") and RunState.find_item_slot("base_core") >= 0)
	await _teleport(Vector3(-1.8, 0.95, 13.0))
	RunState.select_slot(RunState.find_item_slot("base_core"))
	_ok("sell base core keeps unlock", guide.secondary_interact(player) and RunState.gold == 136 and RunState.guide_base_core_obtained)
	_ok("buy pumpkin and carrot seeds", RunState.buy_item("pumpkin_seed") == "" and RunState.buy_item("carrot_seed") == "" and RunState.gold == 86)
	var mixed_plot := _level.get_node("Props/Plot04") as Plot
	await _teleport(mixed_plot.global_position + Vector3(0, 0.95, 1.2))
	RunState.select_slot(RunState.find_item_slot("pumpkin_seed"))
	_ok("plant pumpkin through PlayerTool", tool.debug_use_tool() and mixed_plot.state == Plot.State.GERMINATING and mixed_plot.crop_type == "pumpkin")
	RunState.select_slot(RunState.find_item_slot("watering_can"))
	tool.debug_use_tool()
	mixed_plot.debug_advance(5.05)
	_remove_pests(mixed_plot)
	RunState.select_slot(RunState.find_item_slot("carrot_seed"))
	_ok("co-plant through PlayerTool", mixed_plot.state == Plot.State.GROWING and tool.debug_use_tool() and mixed_plot.mixed)
	for _step in range(600):
		if mixed_plot.state == Plot.State.MONSTER:
			break
		mixed_plot.debug_advance(0.05)
	_ok("mixed plot becomes elite monster", mixed_plot.state == Plot.State.MONSTER and mixed_plot.monster_ref != null and mixed_plot.monster_ref.get("kind") == "carrot_monster_elite")
	var elite := mixed_plot.monster_ref as Monster
	elite.take_damage(elite.hp)
	var elite_core: ItemPickup = null
	for node in get_tree().get_nodes_in_group("cores"):
		if node is ItemPickup and (node as ItemPickup).item_id == "elite_core":
			elite_core = node
	_ok("elite core drops with value 408", elite_core != null and elite_core.value == 408)
	elite_core.interact(null)
	_ok("elite core unlocks boss seed", RunState.guide_elite_core_obtained and not RunState.is_item_locked("boss_seed") and RunState.find_item_slot("elite_core") >= 0)
	var current_shop := _level.get_node("ShopPanel") as ShopPanel
	current_shop._refresh()
	_ok("shop boss seed now unlocked", not current_shop.get_buy_button("boss_seed").disabled and not current_shop.get_buy_button("boss_seed").text.contains("未解锁"))
	SaveManager.clear_all_saves()
