extends Node
## 验收测试 1：种植时间线、硬冻结、浇水/施肥、品质、套种、害虫与蘑菇刷新。

const TEST := "test_farming"
const LEVEL_SCENE := "res://Scenes/World/Level01.tscn"

var _checks: int = 0
var _fails: int = 0
var _level: Node3D


func _ok(label: String, condition: bool) -> void:
	_checks += 1
	if condition:
		print("[%s] OK %s" % [TEST, label])
	else:
		_fails += 1
		print("[%s] FAIL %s" % [TEST, label])


func _near(a: float, b: float, eps: float = 0.12) -> bool:
	return absf(a - b) <= eps


func _finish() -> void:
	var result := "PASS" if _fails == 0 else "FAIL"
	print("[%s] RESULT: %s (%d checks, %d failed)" % [TEST, result, _checks, _fails])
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


func _plot(number: int) -> Plot:
	return _level.get_node("Props/Plot%02d" % number) as Plot


func _select_new(item_id: String, value: int = -1, ammo: int = -1) -> int:
	var slot := RunState.add_item(item_id, value, ammo)
	RunState.select_slot(slot)
	return slot


func _hud_text() -> String:
	var hud := get_tree().get_first_node_in_group("hud") as HUD
	return hud.get_toast_text() if hud != null else ""


func _remove_pests(plot: Plot) -> void:
	for node in get_tree().get_nodes_in_group("pests"):
		if node is Pest and (node as Pest).plot_ref == plot:
			var parent := node.get_parent()
			if parent != null:
				parent.remove_child(node)
			node.queue_free()
	plot.pest_count = 0


func _grow_to_next_state(plot: Plot, max_seconds: float = 25.0) -> float:
	var old_state := plot.state
	var elapsed := 0.0
	while plot.state == old_state and elapsed < max_seconds:
		plot.debug_advance(0.05)
		elapsed += 0.05
	return elapsed


func _grow_to_mature(plot: Plot) -> void:
	if plot.state == Plot.State.GERMINATING:
		plot.debug_advance(5.05)
	if plot.state == Plot.State.GROWING:
		_remove_pests(plot)
	_grow_to_next_state(plot)
	if plot.state == Plot.State.MUTATING:
		plot.debug_advance(0.05)


func _run() -> void:
	# --- 害虫生成概率（无 Level 时不会生成实体，直接统计 200 次进入 GROWING 的掷骰）---
	seed(24680)
	var probe := Plot.new()
	add_child(probe)
	await get_tree().process_frame
	var pest_ones := 0
	var pest_invalid := 0
	for _i in range(200):
		probe.crop_type = "carrot"
		probe.state = Plot.State.GERMINATING
		probe.state_time = 0.0
		probe.growth_elapsed = 0.0
		probe.pest_count = 0
		probe.mixed = false
		probe._enter_growing()
		if probe.pest_count == 1:
			pest_ones += 1
		elif probe.pest_count != 0:
			pest_invalid += 1
	_ok("pest roll is 0 or 1 only", pest_invalid == 0)
	_ok("pest probability about 0.2 (ones=%d/200)" % pest_ones, pest_ones >= 20 and pest_ones <= 62)
	probe.queue_free()
	await get_tree().process_frame

	# --- 胡萝卜完整时间线：5s 发芽 → 5s 成长 → 5s 可收 → 5s 预警 → 20s 怪物 ---
	await _fresh_level()
	var plot := _plot(1)
	_select_new("carrot_seed")
	_ok("carrot planted", plot.plant_seed("carrot_seed"))
	_ok("seed consumed on success", RunState.find_item_slot("carrot_seed") == -1)
	_ok("state GERMINATING", plot.state == Plot.State.GERMINATING)
	plot.water_crop()
	_ok("watering during germination succeeds", plot.water_units == 1 and _near(plot.water_cooldown, 5.0))
	_ok("germ toast", _hud_text() == "浇水成功！")
	_ok("full water blocks before cooldown", not plot.water_crop() and _hud_text() == "水量已够（1/1）")
	plot.debug_advance(4.9)
	_ok("still germinating at 4.9s", plot.state == Plot.State.GERMINATING)
	plot.debug_advance(0.15)
	_ok("growing at about 5s", plot.state == Plot.State.GROWING)
	_remove_pests(plot)
	var pre_growth := plot.growth_elapsed
	var dt_grow := _grow_to_next_state(plot)
	_ok("growing takes ~5s (%.2f)" % dt_grow, _near(dt_grow + pre_growth, 5.0, 0.15))
	_ok("carrot mature at ~10s", plot.state == Plot.State.MATURE and plot.can_harvest())
	_ok("carrot mature prompt", plot.get_prompt().contains("成熟可收割 100%") and plot.get_prompt().contains("价值 45 金"))
	_ok("care 80, multiplier 1.36", _near(plot.care(), 80.0, 0.01) and _near(Plot.quality_multiplier(plot.care()), 1.36, 0.001))
	var dt_mature := _grow_to_next_state(plot)
	_ok("mature window ~5s (%.2f)" % dt_mature, _near(dt_mature, 5.0, 0.15) and plot.state == Plot.State.MUTATING)
	_ok("mutating is still harvestable", plot.can_harvest() and plot.get_prompt().contains("异变预警"))
	var dt_mut := _grow_to_next_state(plot)
	_ok("mutation warning ~5s (%.2f)" % dt_mut, _near(dt_mut, 5.0, 0.15) and plot.state == Plot.State.MONSTER)
	_ok("carrot monster spawned HP 30", plot.monster_ref != null and plot.monster_ref.get("kind") == "carrot_monster" and plot.monster_ref.get("hp") == 30)
	_ok("monster sits at plot + (0,0.8,0)", plot.monster_ref != null and plot.monster_ref.global_position.distance_to(plot.global_position + Vector3(0, 0.8, 0)) < 0.25)

	# --- 收获：满格拒绝、不自动选中、不加金币、肥料价值 ---
	await _fresh_level()
	plot = _plot(2)
	RunState.add_item("mushroom", 20)
	RunState.select_slot(0)
	_select_new("carrot_seed")
	plot.plant_seed("carrot_seed")
	plot.water_crop()
	_grow_to_mature(plot)
	_ok("no-fertilizer carrot mature", plot.state == Plot.State.MATURE)
	for _i in range(4):
		RunState.add_item("mushroom", 20)
	_ok("inventory full before harvest", not RunState.has_empty_slot())
	var gold_before := RunState.gold
	plot.interact(null)
	_ok("full inventory rejects harvest", plot.state == Plot.State.MATURE and plot.can_harvest())
	_ok("full harvest toast", _hud_text() == "物品栏已满（5/5），无法收获（先丢弃或交付一件物品）")
	RunState.remove_item_at(4)
	RunState.remove_item_at(3)
	RunState.remove_item_at(2)
	RunState.remove_item_at(1)
	var selected_before := RunState.selected_slot
	var plot_visual := plot.get_node("PlotVisual") as Node3D
	var crop_children_before := plot_visual.get_child_count()
	plot.interact(null)
	_ok("harvest goes to inventory", RunState.find_item_slot("carrot") >= 0)
	_ok("E harvest does not auto-select", RunState.selected_slot == selected_before)
	_ok("harvest adds no gold", RunState.gold == gold_before)
	var carrot_slot := RunState.find_item_slot("carrot")
	_ok("carrot value 45", carrot_slot >= 0 and int(RunState.inventory[carrot_slot]["value"]) == 45)
	_ok("carrot harvest toast", _hud_text() == "提前收割 胡萝卜：价值 45 金（已放入物品栏）")
	_ok("plot reset after harvest", plot.state == Plot.State.EMPTY and plot.crop_type == "")
	_ok("harvest immediately clears crop model", crop_children_before > 0 and plot_visual.get_child_count() == 0)

	# 施肥胡萝卜 75 金；每株限 1 次；空地与怪物不可施肥
	_select_new("carrot_seed")
	plot.plant_seed("carrot_seed")
	plot.water_crop()
	_grow_to_mature(plot)
	_select_new("fertilizer")
	_ok("fertilize carrot succeeds and consumes", plot.fertilize_crop() and RunState.find_item_slot("fertilizer") == -1)
	_ok("fertilize toast", _hud_text() == "施肥成功！")
	_ok("fertilizer does not change care", _near(plot.care(), 80.0, 0.01) and plot.fertilized)
	_select_new("fertilizer")
	_ok("second fertilizer rejected without consuming", not plot.fertilize_crop() and _hud_text() == "施肥已达上限（1/1）" and RunState.find_item_slot("fertilizer") >= 0)
	_ok("fertilized carrot mature prompt shows 75", plot.get_prompt().contains("成熟可收割 100%") and plot.get_prompt().contains("价值 75 金"))
	plot.state = Plot.State.MUTATING
	plot.state_time = 1.0
	_ok("fertilized carrot warning prompt shows 75", plot.get_prompt().contains("异变预警") and plot.get_prompt().contains("价值 75 金"))
	plot.interact(null)
	var carrot_75 := false
	for slot_value in RunState.inventory:
		if slot_value is Dictionary and str(slot_value.get("item_id", "")) == "carrot" and int(slot_value.get("value", -1)) == 75:
			carrot_75 = true
	_ok("fertilized carrot value 75", carrot_75)
	_ok("fertilized carrot harvest toast 75", _hud_text() == "提前收割 胡萝卜：价值 75 金（已放入物品栏）")
	plot.interact(null)
	_ok("empty plot rejects fertilizer", not plot.fertilize_crop() and _hud_text() == "现在不能施肥")

	# 南瓜：15s 后永久成熟；82 / 施肥 112；品质显示 80
	plot = _plot(4)
	_select_new("pumpkin_seed")
	_ok("pumpkin planted", plot.plant_seed("pumpkin_seed"))
	plot.water_crop()
	plot.debug_advance(5.05)
	_remove_pests(plot)
	var dt_pumpkin := _grow_to_next_state(plot)
	_ok("pumpkin grows ~10s after germination (%.2f)" % dt_pumpkin, _near(dt_pumpkin, 10.0, 0.2) and plot.state == Plot.State.MATURE)
	_select_new("fertilizer")
	plot.fertilize_crop()
	plot.debug_advance(12.0)
	_ok("pumpkin mature stays forever", plot.state == Plot.State.MATURE and plot.can_harvest())
	_ok("pumpkin prompt quality/value", plot.get_prompt().contains("成熟可收获 100%") and plot.get_prompt().contains("品质 80") and plot.get_prompt().contains("价值 112 金"))
	var gold_p := RunState.gold
	plot.interact(null)
	var pumpkin_slot := RunState.find_item_slot("pumpkin")
	_ok("fertilized pumpkin value 112", pumpkin_slot >= 0 and int(RunState.inventory[pumpkin_slot]["value"]) == 112)
	_ok("pumpkin harvest does not add gold directly", RunState.gold == gold_p)
	_ok("pumpkin harvest toast", _hud_text().contains("收获 南瓜：价值 112 金 · 品质 80"))

	# --- 成长硬冻结、状态标签、浇水冷却 ---
	await _fresh_level()
	plot = _plot(1)
	_select_new("carrot_seed")
	plot.plant_seed("carrot_seed")
	plot.debug_advance(5.05)
	_remove_pests(plot)
	_ok("dry plot enters growing", plot.state == Plot.State.GROWING)
	plot.debug_advance(2.0)
	_ok("growth frozen when dry", _near(plot.growth_elapsed, 0.0, 0.01) and plot._state_label() == "缺水暂停")
	_ok("watering grows again", plot.water_crop() and plot._state_label() == "成长中")
	plot.debug_advance(1.0)
	_ok("growth resumes after water", plot.growth_elapsed > 0.8)
	_ok("full water intercepts", not plot.water_crop() and _hud_text() == "水量已够（1/1）")
	plot.water_units = 0
	_ok("cooldown blocks watering", not plot.water_crop() and _hud_text().begins_with("浇水冷却中：还需 "))
	plot.water_units = 1
	var pest := _controller().spawn_pest(plot, 0.0)
	plot.pest_count = 1
	var growth_at_pest := plot.growth_elapsed
	plot.debug_advance(1.0)
	_ok("pest freezes growth", _near(plot.growth_elapsed, growth_at_pest, 0.01) and plot._state_label() == "虫害暂停")
	plot.water_units = 0
	_ok("combined pause label", plot._state_label() == "缺水+虫害暂停")
	plot.water_units = 1
	_ok("pest HP 5", pest.hp == 5 and pest.max_hp == 5)
	pest.take_damage(5)
	_ok("killing last pest resumes growth", plot.pest_count == 0 and _hud_text() == "击杀 1 只害虫（剩余 0）")
	plot.debug_advance(0.2)
	_ok("growth resumed after last pest", plot.growth_elapsed > growth_at_pest)

	# --- 套种：仅南瓜发芽/成长可套；不可收；强化怪与强化核心 ---
	await _fresh_level()
	plot = _plot(4)
	_select_new("pumpkin_seed")
	plot.plant_seed("pumpkin_seed")
	plot.water_crop()
	plot.debug_advance(5.05)
	_remove_pests(plot)
	_select_new("carrot_seed")
	var growth_before_co := plot.growth_elapsed
	_ok("co-plant succeeds during pumpkin growth", plot.plant_seed("carrot_seed"))
	_ok("co-plant consumes carrot seed", RunState.find_item_slot("carrot_seed") == -1)
	_ok("co-plant keeps state/progress", plot.mixed and plot.state == Plot.State.GROWING and _near(plot.growth_elapsed, growth_before_co, 0.01))
	_ok("co-plant toast", _hud_text() == "套种胡萝卜成功：混种后不可收获，成熟将直接异变为强化萝卜怪")
	_select_new("carrot_seed")
	_ok("no additional seed on mixed plot", not plot.plant_seed("carrot_seed") and RunState.find_item_slot("carrot_seed") >= 0)
	var co_transition := _grow_to_next_state(plot)
	_ok("mixed uses pumpkin progress (~10s growth, %.2f)" % co_transition, _near(co_transition, 10.0 - growth_before_co, 0.15))
	_ok("mixed reaches mutation warning without harvestable stage", plot.state == Plot.State.MUTATING and not plot.can_harvest())
	plot.debug_advance(5.05)
	_ok("mixed becomes elite monster", plot.state == Plot.State.MONSTER and plot.monster_ref != null and plot.monster_ref.get("kind") == "carrot_monster_elite" and plot.monster_ref.get("hp") == 200)
	plot.interact(null)
	_ok("mixed cannot be harvested", not plot.can_harvest() and plot.state == Plot.State.MONSTER)
	var elite := plot.monster_ref as Monster
	elite.take_damage(200)
	var cores := get_tree().get_nodes_in_group("cores")
	_ok("elite drops exactly one elite core", cores.size() == 1 and (cores[0] as ItemPickup).item_id == "elite_core")
	_ok("elite core value 408 at care 80", cores.size() == 1 and (cores[0] as ItemPickup).value == 408)
	_ok("elite core sits at ground+0.35", cores.size() == 1 and _near((cores[0] as Node3D).global_position.y, 0.35, 0.05))
	_ok("elite kill toast", _hud_text().begins_with("强化萝卜怪被击败！掉落强化核心（价值 408 金 · 品质 80）"))
	_ok("plot reset after monster death", plot.state == Plot.State.EMPTY)

	# 套种/叠种错误与成熟南瓜不可套种
	await _fresh_level()
	plot = _plot(3)
	_select_new("carrot_seed")
	plot.plant_seed("carrot_seed")
	_select_new("carrot_seed")
	_ok("carrot cannot stack carrot", not plot.plant_seed("carrot_seed") and _hud_text() == "胡萝卜不能叠种胡萝卜")
	_select_new("pumpkin_seed")
	_ok("pumpkin cannot follow carrot", not plot.plant_seed("pumpkin_seed") and _hud_text() == "只能先种南瓜，再在南瓜未成熟时套种胡萝卜")
	plot = _plot(1)
	_select_new("pumpkin_seed")
	plot.plant_seed("pumpkin_seed")
	_select_new("pumpkin_seed")
	_ok("pumpkin cannot stack pumpkin", not plot.plant_seed("pumpkin_seed") and _hud_text() == "南瓜不能叠种南瓜（选中胡萝卜种子按左键可套种）")
	plot.water_crop()
	_grow_to_mature(plot)
	_select_new("carrot_seed")
	_ok("mature pumpkin rejects co-plant", not plot.plant_seed("carrot_seed") and _hud_text() == "现在不能套种（南瓜成熟后不可套种）")

	# --- 蘑菇刷新：初始 3、每 8s 尝试 1、上限 6、避障与距离规则 ---
	await _fresh_level()
	var mushrooms := get_tree().get_nodes_in_group("mushrooms")
	_ok("initial 3 mushrooms spawn", mushrooms.size() == 3)
	var spawner := _controller().get_node("../MushroomSpawner") as MushroomSpawner
	spawner._physics_process(8.0)
	_ok("8s respawn adds one", get_tree().get_nodes_in_group("mushrooms").size() == 4)
	spawner._physics_process(8.0)
	spawner._physics_process(8.0)
	_ok("mushroom cap reaches 6", get_tree().get_nodes_in_group("mushrooms").size() == 6)
	spawner._physics_process(8.0)
	_ok("cap prevents further spawn", get_tree().get_nodes_in_group("mushrooms").size() == 6)
	var spacing_ok := true
	var range_ok := true
	var player := _controller().get_player()
	var fresh := get_tree().get_nodes_in_group("mushrooms")
	for i in range(fresh.size()):
		var m := fresh[i] as Node3D
		if absf(m.global_position.x) > 13.01 or absf(m.global_position.z) > 13.01 or not _near(m.global_position.y, 0.05, 0.001):
			range_ok = false
		for group_name in ["plots", "interactables", "mushrooms"]:
			for other in get_tree().get_nodes_in_group(group_name):
				if other == m or not (other is Node3D):
					continue
				if (other as Node3D).global_position.distance_to(m.global_position) <= 2.0:
					spacing_ok = false
		if Vector2(m.global_position.x - player.global_position.x, m.global_position.z - player.global_position.z).length() <= 2.5:
			spacing_ok = false
	_ok("mushroom positions within local +-13, y=0.05", range_ok)
	_ok("mushrooms respect >2.0m spacing from plots/interactables/mushrooms and >2.5m player", spacing_ok)

	# 读档为空地也必须清掉旧作物模型
	await _fresh_level()
	plot = _plot(2)
	_select_new("carrot_seed")
	plot.plant_seed("carrot_seed")
	plot_visual = plot.get_node("PlotVisual") as Node3D
	var restore_children_before := plot_visual.get_child_count()
	plot.restore_state({"plot_id": plot.plot_id, "crop_type": "", "mixed": false, "state": Plot.State.EMPTY, "state_time": 0.0, "growth_elapsed": 0.0, "water_units": 0, "water_cooldown": 0.0, "fertilized": false, "pest_count": 0})
	_ok("restoring an empty plot clears stale crop model", restore_children_before > 0 and plot_visual.get_child_count() == 0)
