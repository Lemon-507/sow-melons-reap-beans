extends Node
## 验收测试 3：5 格物品栏、15 种物品、拾取/丢弃、武器换弹与 F 交付/通关分支。

const TEST := "test_inventory_delivery"
const LEVEL_SCENE := "res://Scenes/World/Level01.tscn"
const NAMES := {
	"pitchfork": "草叉", "watering_can": "喷壶", "pistol": "手枪", "rifle": "步枪",
	"carrot_seed": "胡萝卜种子", "pumpkin_seed": "南瓜种子", "boss_seed": "霸主种子",
	"carrot": "胡萝卜", "pumpkin": "南瓜", "mushroom": "蘑菇", "base_core": "基础核心",
	"elite_core": "强化核心", "fertilizer": "肥料", "medkit": "医疗包", "boss_core": "霸主核心",
}
const HINTS := {
	"pitchfork": "左键：近战攻击", "watering_can": "左键：给作物浇水",
	"pistol": "左键：射击（15 伤害 / 6 发）", "rifle": "左键：射击（15 伤害 / 30 发）",
	"carrot_seed": "左键：种植 / 套种胡萝卜", "pumpkin_seed": "左键：种植南瓜",
	"boss_seed": "左键：在霸主南瓜地种下", "fertilizer": "左键：对作物施肥（每株最多 1 次，收获售价 +30）",
	"medkit": "左键：回复 50 HP", "boss_core": "带回阿豆（F）结算",
}
const VALUE_HINTS := {
	"carrot": "价值 45 金 · 交给阿豆（F）", "pumpkin": "价值 82 金 · 交给阿豆（F）",
	"mushroom": "价值 20 金 · 交给阿豆（F）",
	"base_core": "价值 136 金 · 可买步枪 / 交给阿豆（F）",
	"elite_core": "价值 408 金 · 可喂霸主南瓜 / 交给阿豆（F）",
}
const VALUES := {"carrot": 45, "pumpkin": 82, "mushroom": 20, "base_core": 136, "elite_core": 408}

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
	await get_tree().physics_frame


func _controller() -> Level01Controller:
	return get_tree().get_first_node_in_group("level_controller") as Level01Controller


func _player() -> PlayerController:
	return _controller().get_player()


func _tool() -> PlayerTool:
	return _player().get_node("PlayerTool") as PlayerTool


func _hud() -> HUD:
	return get_tree().get_first_node_in_group("hud") as HUD


func _guide() -> GuideNPC:
	return _level.get_node("Props/GuideNPC") as GuideNPC


func _select_new(item_id: String, value: int = -1, ammo: int = -1) -> int:
	var slot := RunState.add_item(item_id, value, ammo)
	RunState.select_slot(slot)
	return slot


func _teleport(position_value: Vector3) -> void:
	_player().global_position = position_value
	await get_tree().physics_frame
	await get_tree().physics_frame


func _remove_pickups() -> void:
	for node in get_tree().get_nodes_in_group("item_pickups"):
		node.get_parent().remove_child(node)
		node.queue_free()


func _run() -> void:
	# --- 5 格、空槽可选、仅在变化时 emit ---
	RunState.reset_run()
	var inv_counter := {"n": 0}
	var inv_cb := func() -> void: inv_counter["n"] += 1
	RunState.inventory_changed.connect(inv_cb)
	_ok("select valid empty slot returns true and emits once", RunState.select_slot(2) and inv_counter["n"] == 1 and RunState.selected_slot == 2)
	_ok("select same slot returns true without emitting", RunState.select_slot(2) and inv_counter["n"] == 1)
	_ok("invalid select returns false", not RunState.select_slot(-1) and not RunState.select_slot(5) and inv_counter["n"] == 1)
	inv_counter["n"] = 0
	var first_slot := RunState.add_item("carrot")
	_ok("add_item fills first empty slot, emits once, no auto-select", first_slot == 0 and inv_counter["n"] == 1 and RunState.selected_slot == 2 and int(RunState.inventory[0]["value"]) == 45)
	var full_ok := true
	for _i in range(4):
		if RunState.add_item("mushroom") < 0:
			full_ok = false
	inv_counter["n"] = 0
	_ok("full inventory and unknown ids return -1 without emitting", full_ok and RunState.add_item("mushroom") == -1 and RunState.add_item("nope") == -1 and inv_counter["n"] == 0)
	# 去除选中非空槽 / 非选中槽
	RunState.reset_run()
	RunState.inventory = [{"item_id": "carrot", "name": "胡萝卜", "value": 45, "ammo": -1}, {}, {"item_id": "pumpkin", "name": "南瓜", "value": 82, "ammo": -1}, {}, {"item_id": "mushroom", "name": "蘑菇", "value": 20, "ammo": -1}]
	RunState.select_slot(0)
	RunState.remove_item_at(2)
	_ok("removing non-selected slot keeps selection", RunState.selected_slot == 0 and RunState._is_empty_slot(2))
	RunState.remove_item_at(0)
	_ok("removing selected slot selects next non-empty circular", RunState.selected_slot == 4 and RunState._is_empty_slot(0))
	RunState.remove_item_at(4)
	_ok("all-empty keeps selected slot", RunState.selected_slot == 4 and RunState._is_empty_slot(4) and not RunState.remove_item_at(4))
	# 默认值、弹药 clamp、boss_core 恒 -1/-1
	RunState.reset_run()
	RunState.add_item("mushroom")
	RunState.add_item("carrot")
	RunState.add_item("pumpkin")
	RunState.add_item("base_core")
	_ok("default value items", int(RunState.inventory[0]["value"]) == 20 and int(RunState.inventory[1]["value"]) == 45 and int(RunState.inventory[2]["value"]) == 82 and int(RunState.inventory[3]["value"]) == 150 and RunState.guide_base_core_obtained)
	RunState.reset_run()
	RunState.add_item("elite_core")
	RunState.add_item("pistol", -1, 99)
	RunState.add_item("rifle", -1, -1)
	RunState.add_item("pitchfork")
	RunState.add_item("boss_core", 999, 99)
	_ok("elite default value and obtain flag", int(RunState.inventory[0]["value"]) == 450 and RunState.guide_elite_core_obtained)
	_ok("weapon ammo defaults/clamps", int(RunState.inventory[1]["ammo"]) == 6 and int(RunState.inventory[2]["ammo"]) == 30 and int(RunState.inventory[3]["ammo"]) == -1)
	_ok("boss_core always value/ammo -1", int(RunState.inventory[4]["value"]) == -1 and int(RunState.inventory[4]["ammo"]) == -1)
	RunState.inventory_changed.disconnect(inv_cb)

	# --- 15 种物品名称/提示/可用路径 ---
	_ok("15 known item ids", RunState.ITEM_NAMES.size() == 15)
	var all_items_ok := true
	for item_id in NAMES.keys():
		RunState.reset_run()
		var value := int(VALUES.get(item_id, -1))
		var slot := RunState.add_item(item_id, value)
		RunState.select_slot(slot)
		var expected_hint := str(HINTS.get(item_id, VALUE_HINTS.get(item_id, "")))
		var expected_name: String = NAMES[item_id]
		var info := RunState.get_slot_info_text()
		if slot != 0 or RunState.get_item_name(item_id) != expected_name or RunState.get_item_use_line(item_id, value) != expected_hint or info != "当前物品：%s\n%s" % [expected_name, expected_hint]:
			all_items_ok = false
			print("[%s] detail item %s -> %s" % [TEST, item_id, info])
	_ok("all 15 item names and use hints", all_items_ok)
	RunState.reset_run()
	_ok("empty slot info text", RunState.get_slot_info_text() == "当前物品：空")

	# --- 拾取：距离、提示、成功/满格、核心标记、蘑菇 ---
	await _fresh_level()
	var player := _player()
	var pickup := _controller().spawn_item_pickup("base_core", 136, -1, Vector3(0.0, 0.05, 11.8))
	_ok("base core pickup prompt", pickup.get_prompt() == "按 E 拾取 基础核心（价值 136 金）")
	await get_tree().physics_frame
	await get_tree().physics_frame
	_ok("E picks up nearest pickup", (_player().get_node("Interaction") as InteractionComponent).try_interact() and RunState.find_item_slot("base_core") >= 0)
	_ok("base core pickup toast/flag", _hud().get_toast_text() == "拾取 基础核心（价值 136 金）" and RunState.guide_base_core_obtained and _select_slot_value("base_core") == 136)
	await get_tree().process_frame
	_ok("picked entity is freed", not is_instance_valid(pickup))
	for _i in range(4):
		RunState.add_item("mushroom")
	_remove_pickups()
	pickup = _controller().spawn_item_pickup("base_core", 136, -1, Vector3(0.0, 0.05, 11.8))
	await get_tree().physics_frame
	await get_tree().physics_frame
	(_player().get_node("Interaction") as InteractionComponent).try_interact()
	_ok("full inventory does not consume pickup", _hud().get_toast_text() == "物品栏已满（5/5），无法拾取" and is_instance_valid(pickup) and pickup.is_inside_tree())
	remove_child_cleanup(pickup)
	RunState.reset_run()
	var spawner := _controller().get_node("../MushroomSpawner") as MushroomSpawner
	var shroom := spawner.spawn_mushroom_at(Vector3(0.0, 0.05, 11.8))
	await get_tree().physics_frame
	await get_tree().physics_frame
	_ok("mushroom prompt and pickup value 20", shroom.get_prompt() == "按 E 拾取 蘑菇（价值 20 金）" and (_player().get_node("Interaction") as InteractionComponent).try_interact() and RunState.find_item_slot("mushroom") >= 0 and _select_slot_value("mushroom") == 20)
	RunState.reset_run()
	var elite_pickup := _controller().spawn_item_pickup("elite_core", 408, -1, Vector3(0.0, 0.05, 11.8))
	_ok("elite core prompt", elite_pickup.get_prompt() == "按 E 拾取 强化核心（价值 408 金）")
	elite_pickup.interact(null)
	_ok("elite core pickup value 408 and flag", RunState.find_item_slot("elite_core") >= 0 and _select_slot_value("elite_core") == 408 and RunState.guide_elite_core_obtained)
	RunState.reset_run()
	RunState.select_slot(1)
	var boss_pickup := _controller().spawn_item_pickup("boss_core", -1, -1, Vector3(0.0, 0.05, 11.8))
	_ok("boss core prompt", boss_pickup.get_prompt() == "按 E 拾取 霸主核心")
	boss_pickup.interact(null)
	_ok("boss core pickup keeps -1/-1 and no auto-select", RunState.find_item_slot("boss_core") == 0 and int(RunState.inventory[0]["value"]) == -1 and int(RunState.inventory[0]["ammo"]) == -1 and RunState.selected_slot == 1)

	# --- Q 丢弃保留 value/ammo；空槽无动作；重新拾取 ---
	await _fresh_level()
	RunState.gold = 0
	await _teleport(Vector3(0.0, 0.95, 6.0))
	_remove_pickups()
	_remove_mushrooms()
	_hud().clear_toast()
	RunState.select_slot(0)
	_ok("Q on empty slot is silent", not _tool().debug_drop_item() and _hud().get_toast_text() == "" and get_tree().get_nodes_in_group("item_pickups").is_empty())
	_select_new("carrot", 75)
	RunState.select_slot(RunState.find_item_slot("carrot"))
	_ok("Q drops carrot with value", _tool().debug_drop_item() and _hud().get_toast_text() == "丢弃 胡萝卜" and RunState.find_item_slot("carrot") < 0)
	var dropped: ItemPickup = null
	for node in get_tree().get_nodes_in_group("item_pickups"):
		if node is ItemPickup and (node as ItemPickup).item_id == "carrot":
			dropped = node
	_ok("dropped pickup keeps value 75", dropped != null and dropped.value == 75 and dropped.ammo == -1)
	await get_tree().physics_frame
	await get_tree().physics_frame
	(_player().get_node("Interaction") as InteractionComponent).try_interact()
	_ok("dropped item can be picked up again with value", RunState.find_item_slot("carrot") >= 0 and _select_slot_value("carrot") == 75)
	# 弹药保留与各槽独立
	RunState.reset_run()
	var p1 := _select_new("pistol", -1, 2)
	RunState.add_item("pistol", -1, 3)
	RunState.select_slot(0)
	_tool()._physics_process(1.0)
	_ok("pistol fires once and stores ammo per slot", _tool().debug_use_tool() and int(RunState.inventory[0]["ammo"]) == 1 and int(RunState.inventory[1]["ammo"]) == 3)
	RunState.select_slot(1)
	_tool()._physics_process(1.0)
	_ok("second pistol uses its own ammo", _tool().debug_use_tool() and int(RunState.inventory[1]["ammo"]) == 2 and int(RunState.inventory[0]["ammo"]) == 1)
	RunState.select_slot(0)
	RunState.inventory[0]["ammo"] = 1
	_tool()._physics_process(1.0)
	_tool().debug_use_tool()
	_ok("empty shot starts reload with 1.2s", _tool().is_reloading() and _tool().get_reload_weapon_id() == "pistol" and is_equal_approx(float(_tool().get("_reload_duration")), 1.2))
	RunState.select_slot(1)
	_ok("all guns blocked while reloading", not _tool().debug_use_tool() and int(RunState.inventory[1]["ammo"]) == 2)
	_tool()._physics_process(2.0)
	_ok("reload finishes into original slot even after switching", not _tool().is_reloading() and int(RunState.inventory[0]["ammo"]) == 6 and int(RunState.inventory[1]["ammo"]) == 2)
	RunState.select_slot(0)
	RunState.inventory[0]["ammo"] = 0
	RunState.select_slot(1)
	RunState.select_slot(0)
	_ok("empty gun starts reload", not _tool().debug_use_tool() and _tool().is_reloading())
	_ok("Q on reloading slot cancels reload", _tool().debug_drop_item() and not _tool().is_reloading())
	var dropped_gun: ItemPickup = null
	for node in get_tree().get_nodes_in_group("item_pickups"):
		if node is ItemPickup and (node as ItemPickup).item_id == "pistol":
			dropped_gun = node
	_ok("dropped weapon keeps value/ammo", dropped_gun != null and dropped_gun.ammo == 0 and dropped_gun.value == -1)

	# --- F 通用交付：5 类、错误原文、信号、选中跳转、2.8m 距离 ---
	await _fresh_level()
	player = _player()
	await _teleport(Vector3(-1.8, 0.95, 13.0))
	var guide := _guide()
	var mushroom_signals := {"n": 0}
	var mushroom_cb := func() -> void: mushroom_signals["n"] += 1
	RunState.mushroom_delivered.connect(mushroom_cb)
	var mushroom_flag_ok := false
	for item_id in ["base_core", "elite_core", "mushroom", "carrot", "pumpkin"]:
		RunState.reset_run()
		var value := int(VALUES[item_id])
		var slot := _select_new(item_id, value)
		_ok("deliver %s value %d" % [item_id, value], guide.secondary_interact(player) and RunState.gold == value and RunState._is_empty_slot(slot))
		_ok("deliver %s toast" % item_id, _hud().get_toast_text() == "交付 %s：+%d 金（当前金币 %d）" % [NAMES[item_id], value, value])
		if item_id == "mushroom":
			mushroom_flag_ok = RunState.guide_mushroom_delivered
	_ok("mushroom delivery signal and flag", mushroom_flag_ok and mushroom_signals["n"] == 1)
	RunState.mushroom_delivered.disconnect(mushroom_cb)
	# 选中槽移除后跳至下一非空槽
	RunState.reset_run()
	RunState.add_item("carrot", 45)
	RunState.add_item("mushroom", 20)
	RunState.select_slot(0)
	_ok("delivery selects next non-empty slot", guide.secondary_interact(player) and RunState.selected_slot == 1)
	# 空槽与不可交付
	RunState.reset_run()
	RunState.select_slot(3)
	_ok("empty slot delivery message", not guide.secondary_interact(player) and _hud().get_toast_text() == "请先选中要交付的物品（1-5 选择物品栏）")
	_select_new("pitchfork")
	_ok("non-deliverable message", not guide.secondary_interact(player) and _hud().get_toast_text() == "草叉 不能交给阿豆（可交付：基础核心、强化核心、蘑菇、胡萝卜、南瓜、霸主核心）" and RunState.find_item_slot("pitchfork") >= 0)
	# 2.8m 距离限制（PlayerTool F 只找范围最近的阿豆）
	RunState.reset_run()
	_select_new("mushroom", 20)
	await _teleport(Vector3(3.0, 0.95, 13.0))
	_ok("F out of range is silent", not _tool().debug_deliver() and RunState.gold == 0 and RunState.find_item_slot("mushroom") >= 0)
	await _teleport(Vector3(-1.8, 0.95, 13.0))
	_ok("F in range delivers through PlayerTool", _tool().debug_deliver() and RunState.gold == 20 and RunState.find_item_slot("mushroom") < 0)

	# --- boss_core 仅走阿豆特殊结算分支 ---
	await _fresh_level()
	guide = _guide()
	var result_panel := _level.get_node("ResultPanel") as ResultPanel
	player = _player()
	await _teleport(Vector3(-1.8, 0.95, 13.0))
	RunState.guide_elite_core_obtained = true
	_select_new("boss_core")
	result_panel.remove_from_group("result_panel")
	var gold_before := RunState.gold
	_ok("boss_core missing ResultPanel does not consume", not guide.secondary_interact(player) and _hud().get_toast_text() == "结算面板未加载（场景缺少 ResultPanel）" and RunState.find_item_slot("boss_core") >= 0)
	result_panel.add_to_group("result_panel")
	RunState.guide_group_seen = 0
	_ok("boss_core delivery opens success panel", guide.secondary_interact(player) and RunState.find_item_slot("boss_core") < 0 and RunState.gold == gold_before and result_panel.visible and get_tree().paused)
	_ok("boss_core marks result shown and group 4 seen", RunState.boss_result_shown and RunState.guide_group_seen == 4 and not result_panel.is_failure())
	_ok("success title/hint", (result_panel.get_node("Root/CenterContainer/Card/VBox/TitleLabel") as Label).text == "通关！" and (result_panel.get_node("Root/CenterContainer/Card/VBox/HintLabel") as Label).text == "按 R 重开整局 · ESC 暂时关闭")
	result_panel.close()


func _select_slot_value(item_id: String) -> int:
	var slot := RunState.find_item_slot(item_id)
	if slot < 0:
		return -999
	return int((RunState.inventory[slot] as Dictionary).get("value", -999))


func remove_child_cleanup(node: Node) -> void:
	if node != null and is_instance_valid(node):
		var parent := node.get_parent()
		if parent != null:
			parent.remove_child(node)
		node.queue_free()


func _remove_mushrooms() -> void:
	for node in get_tree().get_nodes_in_group("mushrooms"):
		node.get_parent().remove_child(node)
		node.queue_free()
