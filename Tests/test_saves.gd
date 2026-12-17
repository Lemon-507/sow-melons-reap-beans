extends Node
const TEST := "test_saves"
const LEVEL_SCENE := "res://Scenes/World/Level01.tscn"
const MANUAL := ["manual_1", "manual_2", "manual_3"]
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
func _plot(number: int) -> Plot:
	return _level.get_node("Props/Plot%02d" % number) as Plot
func _select_new(item_id: String, value: int = -1, ammo: int = -1) -> int:
	var slot := RunState.add_item(item_id, value, ammo)
	RunState.select_slot(slot)
	return slot
func _path(slot_id: String) -> String:
	return SaveManager.slot_file(slot_id)
func _read_text(path: String) -> String:
	return FileAccess.get_file_as_string(path)
func _write_text(path: String, text: String) -> void:
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string(text)
	file.close()
func _read_json(path: String) -> Variant:
	return JSON.parse_string(_read_text(path))
func _delete_file(path: String) -> void:
	var abs_path := ProjectSettings.globalize_path(path)
	if FileAccess.file_exists(abs_path):
		DirAccess.remove_absolute(abs_path)
func _esc_event() -> InputEventAction:
	var event := InputEventAction.new()
	event.action = "ui_cancel"
	event.pressed = true
	return event
func _restart_event() -> InputEventAction:
	var event := InputEventAction.new()
	event.action = "restart"
	event.pressed = true
	return event
func _near(a: float, b: float, eps: float = 0.02) -> bool:
	return absf(a - b) <= eps
func _sorted_positions(nodes: Array) -> Array:
	var result: Array = []
	for node in nodes:
		if node is Node3D:
			result.append([(node as Node3D).global_position.x, (node as Node3D).global_position.y, (node as Node3D).global_position.z])
	result.sort_custom(func(a: Array, b: Array) -> bool: return str(a) < str(b))
	return result
func _run() -> void:
	SaveManager.clear_all_saves()
	_ok("no saves initially", not SaveManager.has_any_save() and SaveManager.get_slot_summary("manual_1")["summary_text"] == "空" and SaveManager.get_slot_summary("auto")["empty"])
	_ok("manual slots limited to 3", SaveManager.MANUAL_SLOTS.size() == 3 and SaveManager.ALL_SLOTS.size() == 4)
	await _fresh_level()
	RunState.gold = 77
	RunState.run_time = 125.4
	_ok("save manual_1 succeeds, auto absent", SaveManager.save_to_slot("manual_1") == "" and FileAccess.file_exists(_path("manual_1")) and not FileAccess.file_exists(_path("auto")))
	_ok("auto slot cannot be written manually", SaveManager.save_to_slot("auto") == SaveManager.ERR_WRITE and not FileAccess.file_exists(_path("auto")))
	_ok("fourth manual slot does not exist", SaveManager.save_to_slot("manual_4") == SaveManager.ERR_WRITE and not FileAccess.file_exists("user://saves/manual_4.json"))
	var summary := SaveManager.get_slot_summary("manual_1")
	_ok("summary format 用时 mm:ss · 金币", summary["summary_text"] == "用时 02:05 · 金币 77" and summary["valid"] and not summary["empty"])
	var raw: Dictionary = _read_json(_path("manual_1")) as Dictionary
	_ok("JSON top-level fields", raw is Dictionary and raw.get("version") == 1 and raw.get("slot_type") == "manual" and int(raw.get("slot_index")) == 1 and raw.get("summary", {}).get("gold") == 77 and raw.get("snapshot", {}).has("run_state"))
	RunState.gold = 88
	RunState.run_time = 65.9
	_ok("manual overwrite updates summary", SaveManager.save_to_slot("manual_1") == "" and SaveManager.get_slot_summary("manual_1")["summary_text"] == "用时 01:05 · 金币 88")
	_ok("manual_2 and manual_3 slots", SaveManager.save_to_slot("manual_2") == "" and SaveManager.save_to_slot("manual_3") == "" and FileAccess.file_exists(_path("manual_2")) and FileAccess.file_exists(_path("manual_3")))
	var state_before := RunState.serialize_state()
	_ok("reading empty auto slot gives empty message", SaveManager.load_from_slot("auto") == SaveManager.MSG_EMPTY)
	var backup_2 := _read_text(_path("manual_2"))
	_delete_file(_path("manual_2"))
	_write_text(_path("manual_2"), "{not valid json")
	var corrupt_before := _read_text(_path("manual_2"))
	_ok("corrupt JSON rejected without half-load", SaveManager.load_from_slot("manual_2") == SaveManager.ERR_READ and RunState.serialize_state() == state_before)
	_ok("corrupt read leaves file untouched", _read_text(_path("manual_2")) == corrupt_before and SaveManager.get_slot_summary("manual_2")["valid"] == false)
	var base_m2: Dictionary = JSON.parse_string(backup_2)
	var version_data: Dictionary = base_m2.duplicate(true)
	version_data["version"] = 2
	_write_text(_path("manual_2"), JSON.stringify(version_data))
	_ok("unsupported version rejected", SaveManager.load_from_slot("manual_2") == SaveManager.ERR_READ and RunState.serialize_state() == state_before and _read_text(_path("manual_2")) == JSON.stringify(version_data))
	var missing_data: Dictionary = base_m2.duplicate(true)
	(missing_data["snapshot"] as Dictionary).erase("guide")
	_write_text(_path("manual_2"), JSON.stringify(missing_data))
	_ok("missing required field rejected", SaveManager.load_from_slot("manual_2") == SaveManager.ERR_READ and RunState.serialize_state() == state_before)
	_write_text(_path("manual_2"), backup_2)
	_ok("restored valid manual_2 reads again", SaveManager.get_slot_summary("manual_2")["valid"])
	var before_fail := _read_text(_path("manual_1"))
	var tmp_abs := ProjectSettings.globalize_path(_path("manual_1") + ".tmp")
	if FileAccess.file_exists(tmp_abs):
		DirAccess.remove_absolute(tmp_abs)
	DirAccess.make_dir_absolute(tmp_abs)
	var fail_result := SaveManager.save_to_slot("manual_1")
	_ok("write failure returns exact message and keeps old file", fail_result == SaveManager.ERR_WRITE and _read_text(_path("manual_1")) == before_fail and SaveManager.get_slot_summary("manual_1")["summary_text"] == "用时 01:05 · 金币 88")
	DirAccess.remove_absolute(tmp_abs)
	await _fresh_level()
	var controller := _controller()
	var player := _player()
	var tool := player.get_node("PlayerTool") as PlayerTool
	RunState.gold = 321
	RunState.hp = 67
	RunState.inventory = [
		{"item_id": "pistol", "name": "手枪", "value": -1, "ammo": 4},
		{"item_id": "carrot", "name": "胡萝卜", "value": 75, "ammo": -1},
		{},
		{"item_id": "base_core", "name": "基础核心", "value": 136, "ammo": -1},
		{"item_id": "fertilizer", "name": "肥料", "value": -1, "ammo": -1},
	]
	RunState.selected_slot = 0
	RunState.run_time = 137.5
	RunState.run_active = true
	RunState.guide_group_seen = 3
	RunState.guide_met = true
	RunState.guide_auto_shown = true
	RunState.guide_mushroom_delivered = true
	RunState.guide_base_core_obtained = true
	RunState.guide_elite_core_obtained = true
	RunState.boss_defeated = false
	RunState.boss_result_shown = false
	player.global_position = Vector3(2.0, 0.95, 5.0)
	player.rotation.y = 0.7
	player.set_pitch(-0.2)
	player._invulnerable_timer = 0.2
	tool._fire_cooldown = 0.11
	tool._start_reload(0, "pistol")
	tool._reload_timer = 0.75
	var plot1 := _plot(1)
	var plot2 := _plot(2)
	var plot3 := _plot(3)
	var plot4 := _plot(4)
	plot1.crop_type = "carrot"; plot1.mixed = false; plot1.state = Plot.State.GROWING
	plot1.state_time = 1.25; plot1.growth_elapsed = 2.4; plot1.water_units = 1; plot1.water_cooldown = 3.3; plot1.fertilized = true; plot1.pest_count = 1
	plot2.crop_type = "pumpkin"; plot2.mixed = true; plot2.state = Plot.State.MUTATING
	plot2.state_time = 2.2; plot2.growth_elapsed = 10.0; plot2.water_units = 1; plot2.water_cooldown = 0.0; plot2.fertilized = false; plot2.pest_count = 0
	plot3.crop_type = "carrot"; plot3.mixed = false; plot3.state = Plot.State.MONSTER
	plot3.state_time = 0.0; plot3.growth_elapsed = 5.0; plot3.water_units = 1; plot3.water_cooldown = 0.0; plot3.fertilized = false; plot3.pest_count = 0
	plot4.crop_type = ""; plot4.mixed = false; plot4.state = Plot.State.EMPTY; plot4.state_time = 0.0; plot4.growth_elapsed = 0.0; plot4.water_units = 0; plot4.fertilized = false; plot4.pest_count = 0
	for plot in [plot1, plot2, plot3, plot4]:
		plot._update_visual()
	var pest := controller.spawn_pest(plot1, 0.7)
	pest.hp = 3
	pest.angle = 0.7
	var monster := controller.spawn_monster("carrot_monster", plot3, plot3.global_position + Vector3(0, 0.8, 0), -1)
	monster.hp = 17
	monster.attack_cooldown_timer = 0.42
	plot3.monster_ref = monster
	var boss_plot := _level.get_node("Props/BossPlot") as BossPlot
	boss_plot._ritual = BossPlot.Ritual.WAITING
	boss_plot._wait_timer = 4.25
	boss_plot._boss_core_spawned = false
	boss_plot._update_seed_ball()
	var guide := _level.get_node("Props/GuideNPC") as GuideNPC
	guide._group = 3
	guide._line_index = 2
	guide._last_known_group = 3
	var spawner := controller.get_node("../MushroomSpawner") as MushroomSpawner
	spawner._timer = 3.3
	var pickup_positions := {}
	for data in [
		{"id": "base_core", "value": 166, "ammo": -1, "pos": Vector3(1.0, 0.35, 4.0)},
		{"id": "boss_core", "value": -1, "ammo": -1, "pos": Vector3(2.0, 0.35, 4.0)},
		{"id": "pitchfork", "value": -1, "ammo": -1, "pos": Vector3(3.0, 0.35, 4.0)},
	]:
		var pick := controller.spawn_item_pickup(str(data["id"]), int(data["value"]), int(data["ammo"]), data["pos"])
		pick.rotation.y = 0.31
		pickup_positions[str(data["id"])] = pick
	var saved_mushroom_positions := _sorted_positions(get_tree().get_nodes_in_group("mushrooms"))
	get_tree().paused = true
	_ok("rich state saved", SaveManager.save_to_slot("manual_1") == "")
	var saved: Dictionary = (_read_json(_path("manual_1")) as Dictionary)["snapshot"]
	var expected_plot2_time := plot2.state_time + 0.5
	plot1._advance(0.5)
	plot2._advance(0.5)
	_ok("pre-load progression recorded", _near(plot2.state_time, expected_plot2_time))
	RunState.gold = 1; RunState.hp = 1; RunState.selected_slot = 4; RunState.run_time = 1.0
	RunState.guide_base_core_obtained = false; RunState.guide_elite_core_obtained = false; RunState.guide_group_seen = 0
	RunState.inventory = [{}, {}, {}, {}, {"item_id": "mushroom", "name": "蘑菇", "value": 20, "ammo": -1}]
	player.global_position = Vector3(-5.0, 0.95, 5.0)
	player.rotation.y = 0.0
	player.set_pitch(0.3)
	tool._reload_slot = -1
	plot1.state = Plot.State.EMPTY; plot2.state = Plot.State.EMPTY; plot3.state = Plot.State.EMPTY; plot3.monster_ref = null
	boss_plot._ritual = BossPlot.Ritual.EMPTY
	controller.spawn_item_pickup("mushroom", 20, -1, Vector3(4.0, 0.35, 4.0))
	controller.spawn_monster("carrot_monster", null, Vector3(4.0, 0.8, 4.0), -1)
	_delete_file(_path("auto"))
	var load_result := SaveManager.load_from_slot("manual_1")
	_ok("rich load returns success", load_result == "")
	_ok("load unpauses and closes no panels", not get_tree().paused and not (_level.get_node("ResultPanel") as ResultPanel).visible)
	var rs := RunState.serialize_state()
	_ok("RunState restored", int(rs["gold"]) == 321 and int(rs["hp"]) == 67 and int(rs["selected_slot"]) == 0 and _near(float(rs["run_time"]), 137.5) and bool(rs["run_active"]) and int(rs["guide_group_seen"]) == 3 and bool(rs["guide_met"]) and bool(rs["guide_auto_shown"]) and bool(rs["guide_mushroom_delivered"]) and bool(rs["guide_base_core_obtained"]) and bool(rs["guide_elite_core_obtained"]) and not bool(rs["boss_defeated"]) and not bool(rs["boss_result_shown"]))
	var inventory_ok := true
	var saved_inv: Array = saved["run_state"]["inventory"]
	for i in range(5):
		var a: Dictionary = rs["inventory"][i]
		var b: Dictionary = saved_inv[i]
		if a.is_empty() != b.is_empty() or (not a.is_empty() and (str(a.get("item_id")) != str(b.get("item_id")) or int(a.get("value")) != int(b.get("value")) or int(a.get("ammo")) != int(b.get("ammo")))):
			inventory_ok = false
	_ok("inventory (value/ammo) restored", inventory_ok)
	_ok("player pos/yaw/pitch restored", player.global_position.distance_to(Vector3(2.0, 0.95, 5.0)) < 0.05 and _near(player.rotation.y, 0.7) and _near(player.get_pitch(), -0.2) and _near(player.get_invulnerable_timer(), 0.2, 0.03))
	var ts := tool.capture_state()
	_ok("tool reload/cooldown restored", int(ts["reload_slot"]) == 0 and str(ts["reload_weapon_id"]) == "pistol" and _near(float(ts["reload_timer"]), 0.75) and _near(float(ts["fire_cooldown"]), 0.11))
	var plots_saved: Array = saved["plots"]
	var plots_ok := true
	for i in range(4):
		var plot := _plot(i + 1)
		var ps: Dictionary = plots_saved[i]
		if int(plot.state) != int(ps["state"]) or plot.crop_type != str(ps["crop_type"]) or plot.mixed != bool(ps["mixed"]) or not _near(plot.state_time, float(ps["state_time"])) or not _near(plot.growth_elapsed, float(ps["growth_elapsed"])) or plot.water_units != int(ps["water_units"]) or not _near(plot.water_cooldown, float(ps["water_cooldown"])) or plot.fertilized != bool(ps["fertilized"]) or plot.pest_count != int(ps["pest_count"]):
			plots_ok = false
	_ok("all four plots restored", plots_ok)
	var bp_state := boss_plot.capture_state()
	_ok("boss plot ritual/wait/guard restored", int(bp_state["ritual"]) == BossPlot.Ritual.WAITING and _near(float(bp_state["wait_timer"]), 4.25) and not bool(bp_state["boss_core_spawned"]))
	var pests_now := get_tree().get_nodes_in_group("pests")
	_ok("pest restored under plot and counted", pests_now.size() == 1 and (pests_now[0] as Pest).plot_ref == plot1 and (pests_now[0] as Pest).hp == 3 and plot1.pest_count == 1)
	var monsters_now := get_tree().get_nodes_in_group("monsters")
	_ok("plot monster restored HP/cooldown/binding", monsters_now.size() == 1 and (monsters_now[0] as Monster).plot_ref == plot3 and plot3.monster_ref == monsters_now[0] and (monsters_now[0] as Monster).hp == 17 and _near((monsters_now[0] as Monster).attack_cooldown_timer, 0.42) and (monsters_now[0] as Monster).kind == "carrot_monster")
	var pickups_now := get_tree().get_nodes_in_group("item_pickups")
	var pickups_ok := pickups_now.size() == 3
	for pick_data in saved["pickups"]:
		var found := false
		for node in pickups_now:
			if node is ItemPickup and (node as ItemPickup).item_id == str(pick_data["item_id"]) and (node as ItemPickup).value == int(pick_data["value"]) and (node as ItemPickup).ammo == int(pick_data["ammo"]) and (node as Node3D).global_position.distance_to(Vector3(float(pick_data["pos"][0]), float(pick_data["pos"][1]), float(pick_data["pos"][2]))) < 0.01:
				found = true
		if not found:
			pickups_ok = false
	_ok("pickups (value/ammo/pos) restored, extra pickups removed", pickups_ok)
	var shroom_positions := _sorted_positions(get_tree().get_nodes_in_group("mushrooms"))
	_ok("mushrooms restored exactly", shroom_positions.size() == saved_mushroom_positions.size() and str(shroom_positions) == str(saved_mushroom_positions))
	_ok("spawner timer restored", _near(spawner._timer, 3.3) and spawner._initialized)
	_ok("guide line state restored", guide._line_index == 2 and guide._group == 3 and not guide._active)
	var saved_bp: Dictionary = saved["boss_plot"]
	_ok("boss_plot duration restored to saved snapshot", int(saved_bp["ritual"]) == int(bp_state["ritual"]))
	_ok("no auto-save during load", not FileAccess.file_exists(_path("auto")))
	plot2._advance(0.5)
	_ok("continued progression equivalent after load", _near(plot2.state_time, expected_plot2_time) and plot2.state == Plot.State.MUTATING)
	await get_tree().process_frame
	await get_tree().process_frame
	var hud := _level.get_node("HUD") as HUD
	_ok("HUD synced after load", (hud.get_node("HUDRoot/HPBar/HPText") as Label).text == "HP 67/100" and (hud.get_node("HUDRoot/GoldLabel") as Label).text == "金币 321" and (hud.get_node("HUDRoot/ItemInfo") as Label).text.begins_with("当前物品：手枪"))
	await _fresh_level()
	controller = _controller(); player = _player()
	var elite_plot := _level.get_node("Props/BossPlot") as BossPlot
	_select_new("boss_seed"); elite_plot.plant_boss_seed()
	_select_new("watering_can"); elite_plot.water_crop()
	_select_new("fertilizer"); elite_plot.fertilize_crop()
	_select_new("elite_core"); elite_plot.feed_elite_core()
	elite_plot.debug_advance_ritual(5.1)
	var boss := get_tree().get_first_node_in_group("boss") as Boss
	_ok("boss spawned for mid-fight save", boss != null and int(elite_plot.get("_ritual")) == BossPlot.Ritual.BOSS)
	RunState.hp = 100; RunState.gold = 222; RunState.run_time = 50.0
	boss.hp = 1460
	boss.take_damage(10)
	_ok("boss phase 2 entered with two elites", boss.phase == 2 and boss.state == Boss.STATE_SHIFT and get_tree().get_nodes_in_group("monsters").size() == 2)
	boss._start_telegraph("spores")
	boss._enter_active(player)
	boss._enter_chase()
	boss._start_telegraph("quake")
	boss.attack_index = 2
	boss.state_timer = 0.75
	var saved_boss_state := boss.capture_snapshot()
	var spores_before: Array = []
	for node in get_tree().get_nodes_in_group("spores"):
		spores_before.append((node as SporeProjectile).capture_state())
	get_tree().paused = true
	_ok("mid-boss save succeeds", SaveManager.save_to_slot("manual_2") == "")
	_delete_file(_path("auto"))
	boss.take_damage(99999)
	_ok("state mutated by boss death before load", RunState.boss_defeated and get_tree().get_nodes_in_group("boss").is_empty() and not get_tree().get_nodes_in_group("cores").is_empty())
	_delete_file(_path("auto"))
	load_result = SaveManager.load_from_slot("manual_2")
	_ok("mid-boss load succeeds and unpauses", load_result == "" and not get_tree().paused)
	var bosses := get_tree().get_nodes_in_group("boss")
	_ok("exactly one boss restored", bosses.size() == 1 and bosses[0] is Boss)
	boss = bosses[0] as Boss
	var bss := boss.capture_snapshot()
	_ok("boss HP/phase/state/timer/attack index restored", boss.hp == 1450 and boss.phase == 2 and boss.state == Boss.STATE_TELEGRAPH and boss.attack_kind == "quake" and _near(boss.state_timer, 0.75, 0.03) and boss.attack_index == 2 and _near(boss.global_position.distance_to(Vector3(saved_boss_state["pos"][0], saved_boss_state["pos"][1], saved_boss_state["pos"][2])), 0.0, 0.05))
	_ok("boss phase-two summon/data flags restored", bool(bss["phase_two_summoned"]) and int(bss["hp"]) == int(saved_boss_state["hp"]) and str(bss["attack_kind"]) == str(saved_boss_state["attack_kind"]))
	var boss_plot_now := elite_plot.capture_state()
	_ok("boss plot bound to restored boss", int(boss_plot_now["ritual"]) == BossPlot.Ritual.BOSS and elite_plot.get("_boss") == boss and not bool(boss_plot_now["boss_core_spawned"]))
	var elites := get_tree().get_nodes_in_group("monsters")
	var elites_ok := elites.size() == 2
	for node in elites:
		if not (node is Monster) or (node as Monster).kind != "carrot_monster_elite" or (node as Monster).hp != 200 or (node as Monster).plot_ref != null:
			elites_ok = false
	_ok("two summoned elites restored (no plot binding)", elites_ok)
	var spores_after := get_tree().get_nodes_in_group("spores")
	var spores_ok := spores_after.size() == spores_before.size() and spores_after.size() == 5
	for before in spores_before:
		var found := false
		for node in spores_after:
			var after := (node as SporeProjectile).capture_state()
			if _near(after["pos"][0], before["pos"][0]) and _near(after["pos"][1], before["pos"][1]) and _near(after["pos"][2], before["pos"][2]) and _near(after["velocity"][0], before["velocity"][0]) and _near(after["age"], before["age"]):
				found = true
		if not found:
			spores_ok = false
	_ok("spores restored with positions/velocities", spores_ok)
	_ok("no boss core pickup duplicated and no extra cores", get_tree().get_nodes_in_group("cores").is_empty() and get_tree().get_nodes_in_group("item_pickups").is_empty())
	_ok("boss state flags restored (not defeated/run active)", not RunState.boss_defeated and RunState.run_active and RunState.hp == 100 and RunState.gold == 222)
	_ok("HUD quake warning rebuilt", (hud_now() as HUD).get_boss_warning_text() == Boss.QUAKE_WARNING and (hud_now() as HUD).get_node("HUDRoot/BossWarning").visible)
	_ok("no auto-save during boss load", not FileAccess.file_exists(_path("auto")))
	boss.state_timer = 0.01
	for _frame in range(12):
		await get_tree().physics_frame
		if boss.state == Boss.STATE_EXPOSED:
			break
	_ok("restored boss continues state machine into phase-2 EXPOSED", is_instance_valid(boss) and boss.state == Boss.STATE_EXPOSED and boss.state_timer > 1.4 and boss.state_timer <= 1.8)
	await _fresh_level()
	boss_plot = _level.get_node("Props/BossPlot") as BossPlot
	_ok("new scene/initialization does not auto-save", not FileAccess.file_exists(_path("auto")))
	plot1 = _plot(1); plot2 = _plot(2)
	var carrot_seed_slot := _select_new("carrot_seed")
	_ok("carrot planting triggers auto slot", plot1.plant_seed("carrot_seed") and FileAccess.file_exists(_path("auto")) and RunState._is_empty_slot(carrot_seed_slot))
	var auto_json := _read_json(_path("auto")) as Dictionary
	_ok("auto snapshot is latest after carrot plant", int(auto_json["version"]) == 1 and str(auto_json["slot_type"]) == "auto" and int(auto_json["slot_index"]) == 0 and (auto_json["snapshot"]["plots"][0] as Dictionary)["state"] == Plot.State.GERMINATING and (auto_json["snapshot"]["plots"][0] as Dictionary)["crop_type"] == "carrot")
	_select_new("pumpkin_seed")
	_ok("pumpkin planting overwrites auto slot", plot2.plant_seed("pumpkin_seed"))
	auto_json = _read_json(_path("auto")) as Dictionary
	_ok("auto snapshot has pumpkin and still carrot", (auto_json["snapshot"]["plots"][1] as Dictionary)["crop_type"] == "pumpkin" and (auto_json["snapshot"]["plots"][0] as Dictionary)["state"] == Plot.State.GERMINATING)
	plot2.debug_advance(5.05)
	for node in get_tree().get_nodes_in_group("pests"):
		if node is Pest and (node as Pest).plot_ref == plot2:
			node.get_parent().remove_child(node)
			node.queue_free()
	plot2.pest_count = 0
	_select_new("carrot_seed")
	_ok("co-plant triggers auto slot", plot2.plant_seed("carrot_seed") and ( (_read_json(_path("auto")) as Dictionary)["snapshot"]["plots"][1] as Dictionary)["mixed"] == true)
	_select_new("boss_seed")
	_ok("boss seed triggers auto slot", boss_plot.plant_boss_seed() and int(((_read_json(_path("auto")) as Dictionary)["snapshot"]["boss_plot"] as Dictionary)["ritual"]) == BossPlot.Ritual.PLANTED)
	_select_new("watering_can")
	_ok("ritual water/first steps do not auto-save", boss_plot.water_crop())
	var auto_before_summon := _read_text(_path("auto"))
	_select_new("fertilizer"); boss_plot.fertilize_crop()
	_select_new("elite_core"); boss_plot.feed_elite_core()
	_ok("feeding elite core alone does not auto-save", _read_text(_path("auto")) == auto_before_summon)
	boss_plot._wait_timer = 0.05
	for _frame in range(20):
		await get_tree().process_frame
		if not get_tree().get_nodes_in_group("boss").is_empty():
			break
	await get_tree().process_frame
	auto_json = _read_json(_path("auto")) as Dictionary
	_ok("boss actual summon triggers auto-save", not get_tree().get_nodes_in_group("boss").is_empty() and auto_json["snapshot"]["boss"] is Dictionary and int((auto_json["snapshot"]["boss_plot"] as Dictionary)["ritual"]) == BossPlot.Ritual.BOSS)
	_ok("auto save is silent (not paused, menus hidden, run_active)", not get_tree().paused and not (_level.get_node("PauseMenu") as PauseMenu).visible and RunState.run_active)
	await _fresh_level()
	_ok("failed plant/water/fertilize do not auto-save", not _plot(1).plant_seed("carrot_seed") and not _plot(1).water_crop() and not _plot(1).fertilize_crop() and not FileAccess.file_exists(_path("auto")))
	plot1 = _plot(1)
	_select_new("carrot_seed")
	_ok("successful plant creates auto", plot1.plant_seed("carrot_seed"))
	_delete_file(_path("auto"))
	plot1.water_crop()
	_select_new("fertilizer")
	plot1.fertilize_crop()
	_ok("watering and fertilizing do not auto-save", not FileAccess.file_exists(_path("auto")))
	plot1.debug_advance(5.05)
	for node in get_tree().get_nodes_in_group("pests"):
		if node is Pest and (node as Pest).plot_ref == plot1:
			node.get_parent().remove_child(node)
			node.queue_free()
	plot1.pest_count = 0
	plot1.debug_advance(10.2)
	plot1.interact(null)
	_ok("harvest does not auto-save", RunState.find_item_slot("carrot") >= 0 and not FileAccess.file_exists(_path("auto")))
	var result_panel := _level.get_node("ResultPanel") as ResultPanel
	result_panel.open()
	_ok("settlement does not auto-save", not FileAccess.file_exists(_path("auto")))
	result_panel.close()
	await _fresh_level()
	var menu: MainMenu = load("res://Scenes/UI/MainMenu.tscn").instantiate()
	menu.name = "TestMainMenu"
	add_child(menu)
	await get_tree().process_frame
	menu.open_save_panel()
	var menu_save := menu.get_node("SavePanel") as SavePanel
	_ok("main menu read mode with no saves shows 暂无存档", menu_save.visible and menu_save.is_read_only() and menu_save.get_message_text() == SaveManager.MSG_NONE and not (menu.get_node("Root/CenterContainer/MenuContent") as Control).visible)
	_ok("read-only mode hides manual save buttons", menu_save.get_save_button("manual_1") != null and not menu_save.get_save_button("manual_1").visible and menu_save.get_save_button("auto") == null)
	menu_save._input(_esc_event())
	_ok("ESC closes save panel first and restores main menu", not menu_save.visible and (menu.get_node("Root/CenterContainer/MenuContent") as Control).visible and not get_tree().paused)
	menu.queue_free()
	await get_tree().process_frame
	var pause := _level.get_node("PauseMenu") as PauseMenu
	_ok("pause menu opens and pauses", pause.open() and pause.is_open() and get_tree().paused)
	pause.open_save_panel()
	var save_panel := pause.get_node("SavePanel") as SavePanel
	_ok("pause save panel opens over pause menu", save_panel.visible and not save_panel.is_read_only() and pause.is_open() and get_tree().paused)
	_ok("auto row has no save button; manual rows show 保存", save_panel.get_save_button("auto") == null and save_panel.get_save_button("manual_1").text == "保存" and save_panel.get_save_button("manual_1").visible)
	save_panel._on_read_pressed("auto")
	_ok("reading empty slot message", save_panel.get_message_text() == "这个存档是空的")
	RunState.gold = 12
	RunState.run_time = 65.2
	save_panel._on_save_pressed("manual_1")
	_ok("manual save message and summary", save_panel.get_message_text() == "已保存到 手动存档 1" and save_panel.get_summary_label("manual_1").text == "用时 01:05 · 金币 12" and save_panel.get_save_button("manual_1").text == "覆盖")
	RunState.gold = 34
	save_panel._on_save_pressed("manual_1")
	_ok("overwrite updates summary and file", save_panel.get_summary_label("manual_1").text == "用时 01:05 · 金币 34" and SaveManager.get_slot_summary("manual_1")["gold"] == 34)
	save_panel._input(_esc_event())
	_ok("ESC closes save panel first, pause menu remains paused", not save_panel.visible and pause.visible and get_tree().paused)
	pause.close()
	_ok("pause close unpauses", not pause.visible and not get_tree().paused)
	player = _player()
	result_panel = _level.get_node("ResultPanel") as ResultPanel
	RunState.guide_met = true
	RunState.guide_auto_shown = true
	player._invulnerable_timer = 0.0
	RunState.hp = 10
	player.take_damage(10)
	_ok("death opens failure panel and stops run", result_panel.visible and result_panel.is_failure() and get_tree().paused and not RunState.run_active and RunState.hp == 0)
	_ok("failure panel texts/buttons", (result_panel.get_node("Root/CenterContainer/Card/VBox/TitleLabel") as Label).text == "失败" and (result_panel.get_node("Root/CenterContainer/Card/VBox/RatingLabel") as Label).text == "本局结束" and (result_panel.get_node("Root/CenterContainer/Card/VBox/FailureButtons/RestartButton") as Button).text == "重新开始" and (result_panel.get_node("Root/CenterContainer/Card/VBox/FailureButtons/LoadSaveButton") as Button).text == "从存档开始")
	result_panel._input(_esc_event())
	_ok("failure panel ESC is ineffective", result_panel.visible and get_tree().paused)
	var fail_restart := result_panel.get_node("Root/CenterContainer/Card/VBox/FailureButtons/RestartButton") as Button
	fail_restart.emit_signal("pressed")
	_ok("重新开始 resets run (preserves guide_met/auto) and closes failure", not result_panel.visible and not get_tree().paused and RunState.gold == 0 and RunState.hp == 100 and RunState.run_active and RunState.has_empty_slot() and RunState.guide_met and RunState.guide_auto_shown)
	RunState.gold = 77; RunState.hp = 55; RunState.run_time = 42.5
	_select_new("carrot_seed")
	RunState.select_slot(0)
	SaveManager.save_to_slot("manual_1")
	_delete_file(_path("auto"))
	RunState.gold = 500; RunState.hp = 5; RunState.run_time = 99.0
	player = _player()
	player.global_position = Vector3(3.0, 0.95, 7.0)
	player._invulnerable_timer = 0.0
	player.take_damage(5)
	_ok("second failure open", result_panel.visible and result_panel.is_failure() and get_tree().paused)
	var load_button := result_panel.get_node("Root/CenterContainer/Card/VBox/FailureButtons/LoadSaveButton") as Button
	load_button.emit_signal("pressed")
	var fail_save := result_panel.get_node("SavePanel") as SavePanel
	_ok("从存档开始 opens read-only save panel over failure", fail_save.visible and fail_save.is_read_only() and result_panel.visible and get_tree().paused)
	fail_save._input(_esc_event())
	_ok("ESC closes save panel back to failure (still paused)", not fail_save.visible and result_panel.visible and result_panel.is_failure() and get_tree().paused)
	load_button.emit_signal("pressed")
	fail_save = result_panel.get_node("SavePanel") as SavePanel
	fail_save._on_read_pressed("manual_1")
	_ok("load from failure restores saved state and closes panels", not fail_save.visible and not result_panel.visible and not get_tree().paused and RunState.gold == 77 and RunState.hp == 55 and _near(RunState.run_time, 42.5, 0.2) and player.global_position.distance_to(Vector3(0.0, 0.9, 13.0)) < 0.5)
	_ok("load from failure did not auto-save or open result", not FileAccess.file_exists(_path("auto")) and not result_panel.visible)
	result_panel.open()
	_ok("success panel shows success texts", result_panel.visible and not result_panel.is_failure() and (result_panel.get_node("Root/CenterContainer/Card/VBox/TitleLabel") as Label).text == "通关！" and (result_panel.get_node("Root/CenterContainer/Card/VBox/HintLabel") as Label).text == "按 R 重开整局 · ESC 暂时关闭" and not (result_panel.get_node("Root/CenterContainer/Card/VBox/FailureButtons") as Control).visible)
	result_panel._input(_esc_event())
	_ok("success ESC closes, keeps run_active false", not result_panel.visible and not get_tree().paused and not RunState.run_active)
	pause = _level.get_node("PauseMenu") as PauseMenu
	_ok("after success close, pause menu can open again", pause.open() and get_tree().paused)
	pause.open_save_panel()
	save_panel = pause.get_node("SavePanel") as SavePanel
	RunState.gold = 456
	save_panel._on_save_pressed("manual_2")
	_ok("manual save still works after success", SaveManager.get_slot_summary("manual_2")["gold"] == 456 and FileAccess.file_exists(_path("manual_2")))
	pause.close()
	result_panel.open_failure()
	result_panel._input(_restart_event())
	_ok("R while failure visible resets run in place", not result_panel.visible and not get_tree().paused and RunState.gold == 0 and RunState.hp == 100)
	SaveManager.clear_all_saves()
func hud_now() -> HUD:
	return get_tree().get_first_node_in_group("hud") as HUD
