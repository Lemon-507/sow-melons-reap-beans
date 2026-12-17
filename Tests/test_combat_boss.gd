extends Node
const TEST := "test_combat_boss"
const LEVEL_SCENE := "res://Scenes/World/Level01.tscn"
const PLOT_OFFSETS := [Vector3(0, 0, 0), Vector3(1.3, 0, 0.6), Vector3(-0.9, 0, 1.2)]
class DummyTarget extends StaticBody3D:
	var hp: int = 100
	var calls: int = 0
	func _init() -> void:
		collision_layer = 1; collision_mask = 0
		var cs := CollisionShape3D.new(); var box := BoxShape3D.new(); box.size = Vector3(0.6, 0.6, 0.6); cs.shape = box; add_child(cs)
	func take_damage(amount: int, _knockback: Vector3 = Vector3.ZERO) -> void: hp -= amount; calls += 1
class PlainWall extends StaticBody3D:
	func _init() -> void:
		collision_layer = 1; collision_mask = 0
		var cs := CollisionShape3D.new(); var box := BoxShape3D.new(); box.size = Vector3(0.6, 0.6, 0.6); cs.shape = box; add_child(cs)
var _checks := 0
var _fails := 0
var _level: Node3D
func _ok(label: String, condition: bool) -> void:
	_checks += 1
	if not condition: _fails += 1
	print("[%s] %s %s" % [TEST, "OK" if condition else "FAIL", label])
func _finish() -> void:
	print("[%s] RESULT: %s (%d checks, %d failed)" % [TEST, "PASS" if _fails == 0 else "FAIL", _checks, _fails]); get_tree().quit(0 if _fails == 0 else 1)
func _ready() -> void: await _run(); _finish()
func _fresh_level() -> void:
	_release_actions()
	if _level != null and is_instance_valid(_level):
		_level.queue_free(); await get_tree().process_frame
	SaveManager.clear_all_saves(); RunState.reset_run(); _level = load(LEVEL_SCENE).instantiate(); add_child(_level)
	for _i in range(2): await get_tree().process_frame
	for _i in range(2): await get_tree().physics_frame
func _controller() -> Level01Controller: return get_tree().get_first_node_in_group("level_controller") as Level01Controller
func _player() -> PlayerController: return _controller().get_player()
func _tool() -> PlayerTool: return _player().get_node("PlayerTool") as PlayerTool
func _hud() -> HUD: return get_tree().get_first_node_in_group("hud") as HUD
func _hud_text() -> String: return _hud().get_toast_text()
func _near(a: float, b: float, eps: float = 0.05) -> bool: return absf(a - b) <= eps
func _select_new(item_id: String, value: int = -1, ammo: int = -1) -> int:
	var slot := RunState.add_item(item_id, value, ammo); RunState.select_slot(slot); return slot
func _send_action(action: String, pressed: bool) -> void:
	if action != "jump":
		if pressed: Input.action_press(action)
		else: Input.action_release(action)
		return
	var event := InputEventAction.new(); event.action = action; event.pressed = pressed; Input.parse_input_event(event)
func _step() -> void:
	await get_tree().physics_frame; await get_tree().physics_frame
func _release_actions() -> void:
	for action in ["move_forward", "move_backward", "move_left", "move_right", "sprint", "jump", "tool_use"]: _send_action(action, false)
func _stand(position_value: Vector3, yaw: float = 0.0, pitch: float = 0.0, wait_frames: int = 2) -> void:
	var player := _player(); player.global_position = position_value; player.rotation.y = yaw; player.set_pitch(pitch); player.velocity = Vector3.ZERO
	for _i in range(wait_frames): await get_tree().physics_frame
func _quiet_spawner() -> void:
	for node in get_tree().get_nodes_in_group("mushrooms"): node.get_parent().remove_child(node); node.queue_free()
	var spawner := _controller().get_node_or_null("../MushroomSpawner") as MushroomSpawner
	if spawner != null: spawner._timer = 9999.0
func _dummy(position_value: Vector3) -> DummyTarget:
	var dummy := DummyTarget.new(); _level.add_child(dummy); dummy.global_position = position_value; return dummy
func _kit_descendants(node: Node) -> Array:
	var result: Array = []
	if node.is_in_group("nature_kit"): result.append(node)
	for child in node.get_children(): result.append_array(_kit_descendants(child))
	return result
func _has_collision_in_subtree(node: Node) -> bool:
	if node is CollisionObject3D or node is CollisionShape3D: return true
	for child in node.get_children():
		if _has_collision_in_subtree(child): return true
	return false
func _body(geometry: Node, node_name: String) -> StaticBody3D: return geometry.get_node(node_name) as StaticBody3D
func _run() -> void:
	await _fresh_level()
	var player := _player(); var tool := _tool(); var controller := _controller()
	var geometry := _level.get_node("Geometry")
	var expected := {
		"Ground": [Vector3(0, -0.25, 0), Vector3(30, 0.5, 30)], "WallNorth": [Vector3(0, 0.75, -15.15), Vector3(30.6, 1.5, 0.3)],
		"WallSouth": [Vector3(0, 0.75, 15.15), Vector3(30.6, 1.5, 0.3)], "WallEast": [Vector3(15.15, 0.75, 0), Vector3(0.3, 1.5, 30.6)],
		"WallWest": [Vector3(-15.15, 0.75, 0), Vector3(0.3, 1.5, 30.6)], "CoverG": [Vector3(-3, 0.3, 11), Vector3(1, 0.6, 1)],
		"PlatformA": [Vector3(5, 0.75, -8), Vector3(3, 1.5, 3)], "PlatformB": [Vector3(5, 0.75, 8), Vector3(3, 1.5, 3)],
		"StepA": [Vector3(5, 0.25, -10.25), Vector3(1.5, 0.5, 1.5)], "StepB": [Vector3(5, 0.25, 10.25), Vector3(1.5, 0.5, 1.5)],
	}
	var collision_ok := true; var kit_surfaces_ok := true
	for node_name in expected.keys():
		var body := _body(geometry, str(node_name)); var cs := body.get_node("CollisionShape3D") as CollisionShape3D; var box := cs.shape as BoxShape3D; var data: Array = expected[node_name]
		if body.position.distance_to(data[0]) > 0.001 or box.size.distance_to(data[1]) > 0.001 or cs.position.length() > 0.001: collision_ok = false
		var visual := body.get_node("Visual")
		if _kit_descendants(visual).is_empty(): kit_surfaces_ok = false
		for child in body.get_children():
			if child is MeshInstance3D and (child as MeshInstance3D).visible: kit_surfaces_ok = false
	_ok("all collision boxes/positions/top heights preserved", collision_ok and _near(_body(geometry, "Ground").position.y + 0.25, 0.0) and _near(5.0 + 0.0, 5.0))
	var plots_ok := true
	for plot_name in ["Plot01", "Plot02", "Plot03", "Plot04", "BossPlot"]:
		var prop := _level.get_node("Props/" + plot_name)
		if _kit_descendants(prop.get_node("Visual")).is_empty(): plots_ok = false
	_ok("Ground/Walls/Platforms/Steps/Cover/Plots/BossPlot use Nature Kit visuals", kit_surfaces_ok and plots_ok)
	var kit_nodes := get_tree().get_nodes_in_group("nature_kit")
	var kit_collision_free := kit_nodes.size() > 0 and kit_nodes.size() <= 250
	for node in kit_nodes:
		if _has_collision_in_subtree(node): kit_collision_free = false
	_ok("Kit visuals (%d) have no collision and stay within budget" % kit_nodes.size(), kit_collision_free)
	_ok("static Level01 nodes present", _level.get_node_or_null("Player/Head/Camera3D/ViewModel") != null and _level.get_node_or_null("OverviewCamera") != null and _level.get_node_or_null("WorldEnvironment") != null and _level.get_node_or_null("Sun") != null)
	RunState.reset_run(); await _stand(Vector3(0, 0.95, 6.0)); _send_action("move_forward", true); await _step()
	_ok("walk speed 4.5 m/s", _near(player.get_horizontal_speed(), 4.5, 0.08))
	_send_action("sprint", true); await _step(); _ok("sprint speed 7.2 m/s", _near(player.get_horizontal_speed(), 7.2, 0.08) and player.is_sprinting_now())
	_send_action("move_right", true); await _step(); _ok("diagonal input normalized", _near(player.get_horizontal_speed(), 7.2, 0.08))
	_send_action("sprint", false); _send_action("move_right", false); await _step(); _ok("non-sprint speed returns to 4.5", _near(player.get_horizontal_speed(), 4.5, 0.08))
	_send_action("sprint", true)
	for _i in range(30): await get_tree().physics_frame
	_ok("sprint FOV lerps toward 76", player.camera.fov > 75.0 and player.camera.fov <= 76.01)
	_send_action("sprint", false); _send_action("move_forward", false)
	for _i in range(50): await get_tree().physics_frame
	_ok("FOV returns toward 70", player.camera.fov < 71.0)
	await _stand(Vector3(0, 0.95, 6.0)); var jump_start_y := player.global_position.y
	_send_action("jump", true); await get_tree().physics_frame; _send_action("jump", false)
	var max_y := player.global_position.y; var left_ground := false; var air_frames := 0
	for _i in range(100):
		await get_tree().physics_frame; air_frames += 1; max_y = maxf(max_y, player.global_position.y)
		if not player.is_on_floor(): left_ground = true
		if left_ground and player.is_on_floor(): break
	_ok("jump height about 1.2m (%.2f)" % (max_y - jump_start_y), _near(max_y - jump_start_y, 1.2, 0.12))
	_ok("air time about 0.64s (%.2f)" % (float(air_frames) / 60.0), _near(float(air_frames) / 60.0, 0.64, 0.08))
	await _stand(Vector3(5.9, 2.45, -8.0), 0.0, 0.0, 5); _send_action("move_right", true); var coyote_jumped := false
	for _i in range(60):
		await get_tree().physics_frame
		if not player.is_on_floor() and player.velocity.y <= 0.1:
			_send_action("jump", true); await get_tree().physics_frame; await get_tree().physics_frame
			coyote_jumped = player.velocity.y > 2.0; _send_action("jump", false); break
	_send_action("move_right", false); _ok("coyote jump within 0.1s after leaving platform", coyote_jumped)
	_release_actions(); await _stand(Vector3(0, 0.95, 6.0)); player.global_position = Vector3(0, 3.0, 6.0); player.velocity = Vector3.ZERO
	var buffer_pressed := false; var buffer_released := false; var buffered_jump := false
	for _i in range(90):
		await get_tree().physics_frame
		var gap := player.global_position.y - 0.9
		if not buffer_pressed and gap < 0.40 and player.velocity.y < 0.0:
			_send_action("jump", true); buffer_pressed = true
		elif buffer_pressed and not buffer_released:
			_send_action("jump", false); buffer_released = true
		if buffer_released and player.velocity.y > 2.0:
			buffered_jump = true; break
	_send_action("jump", false); _ok("jump buffer triggers landing jump", buffered_jump)
	_release_actions(); await _stand(Vector3(0, 0.95, 6.0)); RunState.hp = 100; RunState.run_active = true; player._invulnerable_timer = 0.0
	var hit1 := player.take_damage(10, Vector3(1, 0, 0)); var hit2 := player.take_damage(10, Vector3(1, 0, 0))
	_ok("invulnerability blocks repeat hits for 0.35s", hit1 and not hit2 and RunState.hp == 90 and player.is_invulnerable())
	for _i in range(24): await get_tree().physics_frame
	var hit3 := player.take_damage(5); _ok("damage applies again after 0.35s", hit3 and RunState.hp == 85)
	RunState.run_active = false; var hp_locked := RunState.hp; var hit4 := player.take_damage(10); var ignored_when_inactive := not hit4 and RunState.hp == hp_locked
	RunState.run_active = true; RunState.hp = 100; player._invulnerable_timer = 0.0; _ok("run_active=false ignores damage/knockback", ignored_when_inactive)
	RunState.reset_run()
	await _stand(Vector3(0, 0.95, 8.0))
	var used := {"n": 0}
	var used_cb := func() -> void: used["n"] += 1
	tool.tool_used.connect(used_cb)
	_select_new("pitchfork")
	var dummy := _dummy(Vector3(0, 1.6, 7.0))
	await get_tree().physics_frame
	_ok("pitchfork hits nearest target for 10 and emits tool_used", tool.debug_use_tool() and dummy.hp == 90 and dummy.calls == 1 and used["n"] == 1 and _near(tool._fire_cooldown, 0.6))
	_ok("pitchfork cooldown blocks immediate reuse", not tool.debug_use_tool() and dummy.hp == 90)
	tool._physics_process(0.7)
	dummy.global_position = Vector3(0, 1.6, 4.5)
	await get_tree().physics_frame
	_ok("pitchfork miss still emits tool_used (空挥)", tool.debug_use_tool() and dummy.calls == 1 and used["n"] == 2)
	dummy.queue_free()
	await get_tree().process_frame
	RunState.reset_run(); _select_new("pistol"); await _stand(Vector3(0, 0.95, 8.0)); tool._physics_process(0.7)
	var near_dummy := _dummy(Vector3(0, 1.6, 6.0)); var far_dummy := _dummy(Vector3(0, 1.6, 4.0))
	await get_tree().physics_frame
	_ok("pistol ray hits only nearest target for 15", tool.debug_use_tool() and near_dummy.hp == 85 and far_dummy.hp == 100 and int(RunState.inventory[0]["ammo"]) == 5 and _near(tool._fire_cooldown, 0.18))
	tool._physics_process(0.3); var wall := PlainWall.new(); _level.add_child(wall); wall.global_position = Vector3(0, 1.6, 7.0); await get_tree().physics_frame
	_ok("nearest collider without take_damage blocks gun damage", tool.debug_use_tool() and near_dummy.hp == 85 and far_dummy.hp == 100 and int(RunState.inventory[0]["ammo"]) == 4)
	wall.queue_free(); await get_tree().process_frame; near_dummy.global_position = Vector3(0, 1.6, -37.0); far_dummy.global_position = Vector3(5, 1.6, 4.0); await get_tree().physics_frame; tool._physics_process(0.3)
	_ok("pistol range 40m misses beyond", not far_dummy.hp < 100 and tool.debug_use_tool() and near_dummy.hp == 85 and far_dummy.hp == 100)
	near_dummy.queue_free(); far_dummy.queue_free(); await get_tree().process_frame; RunState.reset_run(); _select_new("pistol"); var auto_dummy := _dummy(Vector3(0, 1.6, 5.0)); await _stand(Vector3(0, 0.95, 8.0)); await get_tree().physics_frame
	_send_action("tool_use", true)
	for _i in range(3): tool._physics_process(0.25)
	_send_action("tool_use", false)
	_ok("pistol is semi-auto (holding does not fire)", auto_dummy.hp == 100 and int(RunState.inventory[0]["ammo"]) == 6)
	RunState.reset_run(); _select_new("rifle"); await get_tree().physics_frame
	_send_action("tool_use", true)
	for _i in range(3): tool._physics_process(0.25)
	_send_action("tool_use", false)
	_ok("rifle fires automatically while held", auto_dummy.hp == 55 and int(RunState.inventory[0]["ammo"]) == 27 and _near(tool._fire_cooldown, 0.2))
	auto_dummy.queue_free()
	tool.tool_used.disconnect(used_cb)
	await _fresh_level()
	player = _player(); tool = _tool(); controller = _controller()
	_quiet_spawner()
	RunState.reset_run()
	var carrot := controller.spawn_monster("carrot_monster", null, Vector3(0, 0.8, 5.0), -1)
	await _stand(Vector3(0, 0.95, 9.0))
	await get_tree().physics_frame
	_ok("carrot monster HP 30 and chases at 3.5 m/s", carrot.hp == 30 and carrot.max_hp == 30 and _near(Vector2(carrot.velocity.x, carrot.velocity.z).length(), 3.5, 0.1))
	_ok("carrot monster model faces player", (-carrot.global_transform.basis.z).normalized().dot((player.global_position - carrot.global_position).normalized()) > 0.95)
	player.global_position = carrot.global_position + Vector3(0, 0.1, 1.2)
	player.velocity = Vector3.ZERO; RunState.hp = 100; player._invulnerable_timer = 0.0
	await get_tree().physics_frame
	await get_tree().physics_frame
	_ok("carrot monster melee deals 8 with 1.0s cooldown", RunState.hp == 92 and _near(carrot.attack_cooldown_timer, 1.0, 0.06))
	carrot.queue_free()
	await get_tree().process_frame
	var elite := controller.spawn_monster("carrot_monster_elite", null, Vector3(0, 0.8, 5.0), -1)
	await _stand(Vector3(0, 0.95, 9.0))
	await get_tree().physics_frame
	_ok("elite monster HP 200 and chases at 2.6 m/s", elite.hp == 200 and _near(Vector2(elite.velocity.x, elite.velocity.z).length(), 2.6, 0.1))
	_ok("elite monster model faces player", (-elite.global_transform.basis.z).normalized().dot((player.global_position - elite.global_position).normalized()) > 0.95)
	player.global_position = elite.global_position + Vector3(0, 0.1, 1.2)
	player.velocity = Vector3.ZERO; RunState.hp = 100; player._invulnerable_timer = 0.0
	await get_tree().physics_frame
	await get_tree().physics_frame
	_ok("elite melee deals 20", RunState.hp == 80)
	elite.queue_free()
	await get_tree().process_frame
	var plot1 := _level.get_node("Props/Plot01") as Plot
	plot1.pest_count = 1
	var pest := controller.spawn_pest(plot1, 0.1)
	var pest_hp_ok := pest.hp == 5 and pest.max_hp == 5
	var angle_before := pest.angle
	for _i in range(4):
		await get_tree().physics_frame
	var orbit_radius := Vector2(pest.global_position.x - plot1.global_position.x, pest.global_position.z - plot1.global_position.z).length()
	_ok("pest HP 5 and fixed orbit (r=0.55, w=0.8)", pest_hp_ok and _near(orbit_radius, 0.55, 0.03) and pest.angle > angle_before and _near(Pest.ANGULAR_SPEED, 0.8, 0.001))
	_select_new("pistol")
	await _stand(Vector3(plot1.global_position.x, 0.95, plot1.global_position.z + 1.5))
	player.camera.look_at(pest.global_position, Vector3.UP)
	tool._physics_process(1.0)
	_ok("weapon kills pest and decrements plot count", tool.debug_use_tool() and plot1.pest_count == 0 and _hud_text() == "击杀 1 只害虫（剩余 0）")
	RunState.reset_run()
	await _stand(Vector3(0, 0.95, 6.0))
	player._invulnerable_timer = 0.0; RunState.hp = 100
	var center := player.global_position + Vector3(0, 0.9, 0)
	var spore := SporeProjectile.new()
	_level.add_child(spore)
	spore.setup(center + Vector3(1.2, 0, 0), Vector3.LEFT)
	var spore_speed_ok := _near(spore.velocity.length(), 7.5, 0.001) and _near(SporeProjectile.LIFETIME, 3.5, 0.001) and _near(SporeProjectile.HIT_RADIUS, 0.7, 0.001)
	for _i in range(20):
		await get_tree().physics_frame
		if RunState.hp < 100:
			break
	_ok("spore projectile hits for 10 and self-destructs", spore_speed_ok and RunState.hp == 90 and not is_instance_valid(spore))
	await _fresh_level()
	player = _player(); controller = _controller()
	RunState.reset_run()
	var plot2 := _level.get_node("Props/Plot02") as Plot
	plot2.crop_type = "carrot"; plot2.state = Plot.State.MONSTER; plot2.water_units = 1; plot2.pest_count = 0; plot2.fertilized = true
	var platform_monster := controller.spawn_monster("carrot_monster", plot2, Vector3(5.0, 2.6, 8.0), -1)
	plot2.monster_ref = platform_monster
	platform_monster.take_damage(30)
	var cores_now := get_tree().get_nodes_in_group("cores")
	var core_ok := cores_now.size() == 1
	if core_ok:
		var core := cores_now[0] as ItemPickup
		core_ok = core.item_id == "base_core" and core.value == 166 and _near(core.global_position.x, 5.0, 0.01) and _near(core.global_position.z, 8.0, 0.01) and _near(core.global_position.y, 1.85, 0.05)
	_ok("plot monster drops one core at death xz ground+0.35 (platform 1.5 -> 1.85), value 166", core_ok and plot2.state == Plot.State.EMPTY)
	_ok("core is not auto-collected/gold", RunState.find_item_slot("base_core") < 0 and RunState.gold == 0)
	var cores_before := cores_now.size()
	var summoned := controller.spawn_monster("carrot_monster_elite", null, Vector3(0, 0.8, 5.0), -1)
	summoned.take_damage(999)
	_ok("summoned/plotless elite drops no core", get_tree().get_nodes_in_group("cores").size() == cores_before)
	await _fresh_level()
	player = _player(); tool = _tool(); controller = _controller()
	_quiet_spawner()
	var boss_plot := _level.get_node("Props/BossPlot") as BossPlot
	await _stand(boss_plot.global_position + Vector3(0, 0.95, 1.3))
	var interaction := player.get_node("Interaction") as InteractionComponent
	_ok("E on boss plot only shows prompt", interaction.try_interact() and int(boss_plot.get("_ritual")) == BossPlot.Ritual.EMPTY and _hud_text() == "霸主南瓜地：选中霸主种子按左键种下")
	_select_new("watering_can")
	_ok("watering before planting is rejected", not boss_plot.water_crop() and _hud_text() == "先选中霸主种子按左键种下" and int(boss_plot.get("_ritual")) == 0)
	_select_new("elite_core")
	_ok("feeding before ritual order is rejected without consuming", not boss_plot.feed_elite_core() and RunState.find_item_slot("elite_core") >= 0)
	_select_new("boss_seed")
	var boss_seed_slot := RunState.selected_slot
	_ok("boss seed step 1 plants and consumes", boss_plot.plant_boss_seed() and int(boss_plot.get("_ritual")) == BossPlot.Ritual.PLANTED and RunState._is_empty_slot(boss_seed_slot) and _hud_text() == "种下霸主种子（仪式 1/3：浇水）")
	_select_new("fertilizer")
	var fert_slot := RunState.selected_slot
	_ok("fertilizing before watering rejected without consuming", not boss_plot.fertilize_crop() and _hud_text() == "先浇水（选中喷壶按左键）" and not RunState._is_empty_slot(fert_slot) and int(boss_plot.get("_ritual")) == BossPlot.Ritual.PLANTED)
	RunState.select_slot(RunState.find_item_slot("elite_core"))
	_ok("feeding at PLANTED rejected without consuming", not boss_plot.feed_elite_core() and _hud_text().begins_with("现在不需要投喂强化核心") and RunState.find_item_slot("elite_core") >= 0)
	RunState.select_slot(RunState.find_item_slot("watering_can"))
	var used_before_ritual := {"n": 0}
	var ritual_cb := func() -> void: used_before_ritual["n"] += 1
	tool.tool_used.connect(ritual_cb)
	_ok("ritual water advances to WATERED without tool_used", tool.debug_use_tool() and int(boss_plot.get("_ritual")) == BossPlot.Ritual.WATERED and _hud_text() == "仪式 1/3 完成：已浇水" and used_before_ritual["n"] == 0)
	RunState.select_slot(RunState.find_item_slot("fertilizer"))
	_ok("ritual fertilizer advances to FERTILIZED without tool_used", tool.debug_use_tool() and int(boss_plot.get("_ritual")) == BossPlot.Ritual.FERTILIZED and _hud_text() == "仪式 2/3 完成：已施肥" and used_before_ritual["n"] == 0)
	RunState.select_slot(RunState.find_item_slot("elite_core"))
	_ok("feeding elite core enters WAITING 5.0s", tool.debug_use_tool() and int(boss_plot.get("_ritual")) == BossPlot.Ritual.WAITING and _near(boss_plot._wait_timer, 5.0, 0.01) and _hud_text() == "强化核心投喂完成！霸主南瓜将在 5 秒后破土" and used_before_ritual["n"] == 0)
	tool.tool_used.disconnect(ritual_cb)
	interaction.try_interact()
	_ok("E during WAITING does not skip timer or spawn", int(boss_plot.get("_ritual")) == BossPlot.Ritual.WAITING and get_tree().get_nodes_in_group("boss").is_empty() and _hud_text().begins_with("仪式完成！霸主南瓜"))
	boss_plot._wait_timer = 0.05
	for _i in range(12):
		await get_tree().process_frame
		if not get_tree().get_nodes_in_group("boss").is_empty():
			break
	var boss := get_tree().get_first_node_in_group("boss") as Boss
	_ok("boss spawns at BossPlot + (0,1.6,0) after WAITING", boss != null and int(boss_plot.get("_ritual")) == BossPlot.Ritual.BOSS and _near(boss.global_position.y, 1.6, 0.05) and Vector2(boss.global_position.x - boss_plot.global_position.x, boss.global_position.z - boss_plot.global_position.z).length() < 0.5 and _hud_text() == "霸主南瓜破土！")
	_ok("boss base stats HP 3000, phase 1, CHASE, no sphere aura", boss != null and boss.hp == 3000 and boss.max_hp == 3000 and boss.phase == 1 and boss.state == Boss.STATE_CHASE and _near(boss.state_timer, 1.2, 0.1) and boss.get_node_or_null("Visual/PhaseAura") == null)
	boss.state_timer = 0.01
	await _step()
	_ok("phase1 sequence starts charge with 1.0s telegraph", boss.state == Boss.STATE_TELEGRAPH and boss.attack_kind == "charge" and _near(boss.state_timer, 1.0, 0.05) and boss.attack_index == 1)
	_ok("boss model faces player", (-boss.global_transform.basis.z).dot(boss._charge_dir) > 0.95)
	var charge_dir := boss._charge_dir
	player.global_position = Vector3(boss.global_position.x + charge_dir.x * 1.5, 0.95, boss.global_position.z + charge_dir.z * 1.5)
	player.velocity = Vector3.ZERO; RunState.hp = 100; RunState.run_active = true; player._invulnerable_timer = 0.0
	boss._enter_active(player)
	await _step()
	_ok("charge ACTIVE 0.7s deals 20 + knockback once", _near(boss._active_duration("charge"), 0.7) and RunState.hp == 80 and boss._charge_hit_done and _distance_xz(player, boss) < 2.4)
	boss.attack_kind = "charge"; boss.state = Boss.STATE_ACTIVE; boss.state_timer = 0.7; boss._charge_hit_done = false; boss._charge_dir = Vector3(0, 0, -1)
	player.global_position = Vector3(boss.global_position.x, 2.5, boss.global_position.z - 1.2)
	player.velocity = Vector3.ZERO; RunState.hp = 100; player._invulnerable_timer = 0.0
	await _step()
	_ok("charge skips player with global y > 1.8", RunState.hp == 100 and not boss._charge_hit_done)
	boss.state_timer = 0.01
	await _step()
	_ok("charge ends in 3.0s EXPOSED with toast", boss.state == Boss.STATE_EXPOSED and _near(boss.state_timer, 3.0, 0.05) and _hud_text() == "霸主南瓜核心暴露！伤害 ×3（3.0s）")
	var hp_before := boss.hp
	boss.take_damage(10)
	_ok("EXPOSED damage x3", boss.hp == hp_before - 30 and boss.phase == 1)
	boss.state_timer = 0.01
	await _step()
	_ok("EXPOSED returns to CHASE 1.2s", boss.state == Boss.STATE_CHASE and _near(boss.state_timer, 1.2, 0.05))
	boss.state_timer = 0.01
	await _step()
	_ok("phase1 second attack is spikes", boss.state == Boss.STATE_TELEGRAPH and boss.attack_kind == "spikes" and _near(boss.state_timer, 0.8, 0.05) and boss.attack_index == 2 and _hud_text_boss_warning() == Boss.SPIKES_WARNING)
	var expected_points := true
	for offset in PLOT_OFFSETS:
		var found := false
		for point in boss._spike_points:
			if _near(point.x, player.global_position.x + offset.x, 0.01) and _near(point.z, player.global_position.z + offset.z, 0.01):
				found = true
		if not found:
			expected_points = false
	_ok("spikes points are player xz + three offsets on surface height", boss._spike_points.size() == 3 and expected_points and _near(boss._spike_points[0].y, 0.0, 0.01))
	var spike_point := boss._spike_points[0]
	player.global_position = Vector3(spike_point.x, 0.95, spike_point.z)
	player.velocity = Vector3.ZERO; RunState.hp = 100; player._invulnerable_timer = 0.0
	boss._enter_active(player)
	_ok("spike ACTIVE hits standing player for 15 and spawns antler field", RunState.hp == 85 and _near(boss._active_duration("spikes"), 0.05) and _has_spike_field())
	player.global_position = Vector3(spike_point.x, 1.75, spike_point.z); player.velocity = Vector3(0, 3, 0); RunState.hp = 100; player._invulnerable_timer = 0.0
	boss._judge_spikes(player)
	_ok("jumping does not avoid spikes (surface-based)", RunState.hp == 85)
	player.global_position = Vector3(spike_point.x + 5.0, 0.95, spike_point.z); RunState.hp = 100; player._invulnerable_timer = 0.0
	boss._judge_spikes(player)
	_ok("leaving red circle avoids spikes", RunState.hp == 100)
	boss.state_timer = 0.01
	await _step()
	_ok("spikes end in phase1 EXPOSED 3.0", boss.state == Boss.STATE_EXPOSED and _near(boss.state_timer, 3.0, 0.05))
	boss.state_timer = 0.01
	await _step()
	boss.state_timer = 0.01
	await _step()
	_ok("phase1 loop charge -> spikes -> charge", boss.attack_kind == "charge" and boss.attack_index == 3 and boss.state == Boss.STATE_TELEGRAPH)
	boss.hp = 1460
	boss.take_damage(10)
	var elites := get_tree().get_nodes_in_group("monsters")
	var elites_ok := elites.size() == 2
	for node in elites:
		if node is Monster:
			var mob := node as Monster
			if mob.kind != "carrot_monster_elite" or mob.hp != 200 or mob.max_hp != 200 or mob.plot_ref != null:
				elites_ok = false
	_ok("HP<=1500 enters phase 2 SHIFT 1.0s with exactly 2 summoned elites", boss.phase == 2 and boss.state == Boss.STATE_SHIFT and _near(boss.state_timer, 1.0, 0.05) and boss.attack_index == 0 and elites_ok and _hud_text() == "霸主南瓜进入二阶段：召唤强化萝卜怪 + 地刺 + 孢子弹幕 + 震地！")
	boss.take_damage(10)
	_ok("phase 2 summons only once", get_tree().get_nodes_in_group("monsters").size() == 2 and boss.hp == 1440)
	(elites[0] as Monster).take_damage(999)
	await get_tree().process_frame
	await get_tree().process_frame
	_ok("boss-summoned elite carries no core drop", get_tree().get_nodes_in_group("cores").is_empty() and get_tree().get_nodes_in_group("monsters").size() == 1)
	boss.state_timer = 0.01
	await _step()
	_ok("SHIFT -> CHASE 1.2s", boss.state == Boss.STATE_CHASE and _near(boss.state_timer, 1.2, 0.05))
	boss.state_timer = 0.01
	await _step()
	_ok("phase2 sequence starts spikes", boss.attack_kind == "spikes" and boss.attack_index == 1 and boss.state == Boss.STATE_TELEGRAPH)
	boss._choose_next_attack(player)
	_ok("phase2 second attack is spores (telegraph 0.8s)", boss.attack_kind == "spores" and boss.attack_index == 2 and _near(boss.state_timer, 0.8, 0.05))
	boss._choose_next_attack(player)
	_ok("phase2 third attack is quake (telegraph 3.0s, warning)", boss.attack_kind == "quake" and boss.attack_index == 3 and _near(boss.state_timer, 3.0, 0.05) and _hud_text_boss_warning() == Boss.QUAKE_WARNING)
	boss._start_telegraph("spores")
	boss._enter_active(player)
	var spores := get_tree().get_nodes_in_group("spores")
	_ok("spores ACTIVE spawns 5 projectiles (7.5m/s, 0.7 radius)", boss.attack_kind == "spores" and spores.size() == 5 and all_spores_fast(spores))
	for node in get_tree().get_nodes_in_group("spores"):
		node.queue_free()
	for node in get_tree().get_nodes_in_group("monsters"):
		node.queue_free()
	await get_tree().process_frame
	await get_tree().process_frame
	boss._start_telegraph("quake")
	_ok("quake telegraph 3.0s + HUD warning", boss.state == Boss.STATE_TELEGRAPH and _near(boss.state_timer, 3.0, 0.05) and _hud_text_boss_warning() == Boss.QUAKE_WARNING)
	boss.state_timer = 3.0; boss._update_visuals(0.016); var j0 := boss._visual_root.position.y
	boss.state_timer = 2.0; boss._update_visuals(0.016); var j1 := boss._visual_root.position.y
	boss.state_timer = 1.25; boss._update_visuals(0.016); var j2 := boss._visual_root.position.y
	boss.state_timer = 0.25; boss._update_visuals(0.016); var j3 := boss._visual_root.position.y
	_ok("quake boss jump 0->4m, hold, slam", _near(j0, 0.0) and _near(j1, 4.0) and _near(j2, 4.0) and _near(j3, 2.0, 0.1))
	boss.state_timer = 3.0
	var quake_hp := boss.hp
	boss.take_damage(10)
	_ok("boss still takes x1 damage while jumping", boss.hp == quake_hp - 10)
	player.global_position = Vector3(0, 0.95, 6.0); player.velocity = Vector3.ZERO
	for _i in range(4):
		await get_tree().physics_frame
	RunState.hp = 100; player._invulnerable_timer = 0.0
	boss._judge_quake(player)
	_ok("quake hits grounded player for 50", RunState.hp == 50)
	await _stand(Vector3(5, 2.5, 8.0), 0.0, 0.0, 12)
	RunState.hp = 100; player._invulnerable_timer = 0.0
	boss._judge_quake(player)
	_ok("quake safe on platform (grounded, foot >=1.45)", RunState.hp == 100 and player.is_on_floor())
	player.global_position = Vector3(5, 2.95, 8.0); player.velocity = Vector3(0, 3.0, 0)
	await _step()
	RunState.hp = 100; player._invulnerable_timer = 0.0
	boss._judge_quake(player)
	_ok("jumping/airborne is unsafe for quake", RunState.hp == 50)
	await _stand(Vector3(5, 1.45, 10.25), 0.0, 0.0, 6)
	RunState.hp = 100; player._invulnerable_timer = 0.0
	boss._judge_quake(player)
	_ok("step/low surface is unsafe for quake", RunState.hp == 50 and player.is_on_floor())
	RunState.hp = 100; player._invulnerable_timer = 0.0
	boss._enter_active(player)
	boss.state_timer = 0.01
	await _step()
	_ok("phase2 EXPOSED duration 1.8s", boss.state == Boss.STATE_EXPOSED and boss.state_timer > 1.7 and boss.state_timer <= 1.8)
	boss.hp = 30
	var before_core_count := get_tree().get_nodes_in_group("cores").size()
	boss.take_damage(10)
	await get_tree().process_frame
	var boss_cores := 0
	for node in get_tree().get_nodes_in_group("cores"):
		if node is ItemPickup and (node as ItemPickup).item_id == "boss_core":
			boss_cores += 1
	_ok("boss death: one boss_core at ground+0.35, plot reset, no auto result", boss_cores == 1 and before_core_count == 0 and RunState.boss_defeated and not RunState.run_active and int(boss_plot.get("_ritual")) == BossPlot.Ritual.EMPTY and not (_level.get_node("ResultPanel") as ResultPanel).visible and not get_tree().paused)
	var core_pickup: ItemPickup = null
	for node in get_tree().get_nodes_in_group("cores"):
		if node is ItemPickup and (node as ItemPickup).item_id == "boss_core":
			core_pickup = node
	_ok("boss core values -1/-1", core_pickup != null and core_pickup.value == -1 and core_pickup.ammo == -1)
	var ground_core_y := core_pickup.global_position.y if core_pickup != null else -999.0
	_ok("boss core lands on ground (y=0.35), never at death height", core_pickup != null and _near(ground_core_y, 0.35, 0.05) and _near(float(_controller().call("_ground_height_for_pickup", 4.8, 0.0, 8.0)), 0.35, 0.05))
	boss_plot.on_boss_defeated(Vector3(4.8, 1.6, 0))
	var cores_after_dup := 0
	for node in get_tree().get_nodes_in_group("cores"):
		if node is ItemPickup and (node as ItemPickup).item_id == "boss_core":
			cores_after_dup += 1
	_ok("on_boss_defeated guard prevents duplicate core", cores_after_dup == 1)
	var time_at_boss_death := RunState.run_time
	var hp_after_boss := RunState.hp
	player._invulnerable_timer = 0.0
	player.take_damage(10)
	for _i in range(8):
		await get_tree().process_frame
	_ok("after boss defeat player immune and timer stopped", RunState.hp == hp_after_boss and _near(RunState.run_time, time_at_boss_death, 0.01))
	core_pickup.interact(null)
	RunState.select_slot(RunState.find_item_slot("boss_core"))
	await _stand(Vector3(-1.8, 0.95, 13.0))
	_ok("F delivers boss_core at 阿豆 and opens result", tool.debug_deliver() and get_tree().paused and RunState.boss_result_shown and RunState.find_item_slot("boss_core") < 0 and RunState.guide_group_seen == 4)
	var result_panel := _level.get_node("ResultPanel") as ResultPanel
	_ok("success result texts and rating thresholds", result_panel.visible and (result_panel.get_node("Root/CenterContainer/Card/VBox/TitleLabel") as Label).text == "通关！" and (result_panel.get_node("Root/CenterContainer/Card/VBox/TimeLabel") as Label).text.begins_with("用时：") and (result_panel.get_node("Root/CenterContainer/Card/VBox/HintLabel") as Label).text == "按 R 重开整局 · ESC 暂时关闭")
	RunState.run_time = 360.0; var r_s := RunState.compute_rating()
	RunState.run_time = 361.0; var r_a1 := RunState.compute_rating()
	RunState.run_time = 480.0; var r_a2 := RunState.compute_rating()
	RunState.run_time = 481.0; var r_b1 := RunState.compute_rating()
	RunState.run_time = 720.0; var r_b2 := RunState.compute_rating()
	RunState.run_time = 721.0; var r_c := RunState.compute_rating()
	_ok("rating thresholds 360/480/720", r_s == "S" and r_a1 == "A" and r_a2 == "A" and r_b1 == "B" and r_b2 == "B" and r_c == "C")
	result_panel._input(_esc_event())
	_ok("ESC closes success result, run_active stays false", not result_panel.visible and not get_tree().paused and not RunState.run_active)
	_send_action("move_forward", true)
	for _i in range(3):
		await get_tree().physics_frame
	_send_action("move_forward", false)
	_ok("player can still move after success close", player.get_horizontal_speed() > 1.0)
	await _stand(Vector3(-1.8, 0.95, 13.0), 0.0, 0.0, 3)
	var guide := _level.get_node("Props/GuideNPC") as GuideNPC
	guide.interact(player)
	var bubble := _level.get_node("SpeechBubble") as SpeechBubble
	_ok("after settlement E shows 按 E 结算 hint", bubble.get_hint_text() == "按 E 结算 ▸" and bubble.get_body_text() == GuideNPC.DIALOGS[4][0])
	guide.interact(player)
	_ok("second E at 阿豆 reopens result", result_panel.visible and get_tree().paused)
	result_panel.close()
func _esc_event() -> InputEventAction:
	var event := InputEventAction.new()
	event.action = "ui_cancel"
	event.pressed = true
	return event
func _distance_xz(a: Node3D, b: Node3D) -> float:
	return Vector2(a.global_position.x - b.global_position.x, a.global_position.z - b.global_position.z).length()
func _hud_text_boss_warning() -> String:
	return _hud().get_boss_warning_text()
func _has_spike_field() -> bool:
	for node in get_tree().get_nodes_in_group("boss_fx"):
		if node is SpikeField:
			return true
	return false
func all_spores_fast(spores: Array) -> bool:
	for node in spores:
		if node is SporeProjectile and not _near((node as SporeProjectile).velocity.length(), 7.5, 0.01):
			return false
	return true
