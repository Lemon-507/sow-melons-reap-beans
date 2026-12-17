extends Node
const TEST := "test_ui_tutorial"
const LEVEL_SCENE := "res://Scenes/World/Level01.tscn"
const MAIN_BUTTONS := ["开始游戏", "读取存档", "设置", "操作说明", "制作名单", "退出游戏"]
const PAUSE_BUTTONS := ["继续游戏", "存档", "设置", "操作说明", "制作名单", "返回主菜单", "退出游戏"]
const CONTROLS_TEXT := "移动：WASD\n视角：鼠标\n冲刺：Shift\n跳跃：Space\n交互 / 拾取 / 收获：E\n使用选中物品：鼠标左键\n选择物品栏：1-5\n丢弃选中物品：Q\n交付选中物品：F（靠近阿豆）\n暂停 / 关闭面板：ESC\n重开整局（失败 / 通关后）：R\n调试信息：F3"
const HUD_CONTROLS := "WASD 移动 · Shift 冲刺 · Space 跳跃 · E 交互/拾取 · 左键 使用物品 · 1-5 选择物品栏 · Q 丢弃 · F 交付"
const DIALOGS_EXPECTED := [
	["咳……船员！我是阿豆。我们的飞船不小心坠毁了，我们必须重新搜集足够多的能源才能启动飞船！", "这个星球具有特殊的环境，部分作物如果种下之后不及时收割，会发生变异！我们或许可以从这些变异的作物里收集能源……", "先去采点蘑菇给我，我给你钱之后，可以去自动售货机换种子种地。", "最好再买一些防身的东西，比如草叉。"],
	["好了，现在赶紧去自动售货机买点胡萝卜种子吧！", "种下胡萝卜种子后，需要用喷壶给它浇水。如果不这么做，它会停止生长。", "也可以给它施肥，每株作物只能施一次，收获后能多卖 30 金。", "植物周围偶尔会出现害虫，用任意一种武器杀死它！不然植物也会停止生长。", "胡萝卜成熟后可以直接收获，不过我不建议你那么做。或许你可以等它变异后击败它，看看会发生什么！"],
	["是的是的，就是这个！基础核心里面蕴含着宝贵的能源，但还不够……", "自动售货机现在已经解锁了南瓜种子，你赶紧去种一下。它不会变异，但如果在同一块地上先种南瓜再种胡萝卜，或许会发生什么意想不到的事情……", "也可以顺带用这些核心升级一下你的武器哦！"],
	["这个核心蕴藏着远超基础核心的能量，但怎么还是不够，难道……", "霸主种子解锁了，但种下它可能发生一些极度危险的事……", "可事到如今也只能这样了，种下霸主种子，浇水，施肥，然后用强化核心激活它吧！"],
	["干得漂亮，船员！能源够了，我们可以回家了！"],
]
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
func _load_level(force: bool = false, met: bool = false, auto_shown: bool = false) -> void:
	if _level != null and is_instance_valid(_level):
		_level.queue_free()
		await get_tree().process_frame
	RunState.reset_run()
	RunState.guide_met = met
	RunState.guide_auto_shown = auto_shown
	DevTools._force_tutorial = force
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
func _hud() -> HUD:
	return get_tree().get_first_node_in_group("hud") as HUD
func _guide() -> GuideNPC:
	return _level.get_node("Props/GuideNPC") as GuideNPC
func _near(a: float, b: float, eps: float = 0.05) -> bool:
	return absf(a - b) <= eps
func _esc() -> InputEventAction:
	var event := InputEventAction.new()
	event.action = "ui_cancel"
	event.pressed = true
	return event
func _quiet_zone() -> void:
	for node in get_tree().get_nodes_in_group("mushrooms"):
		node.get_parent().remove_child(node)
		node.queue_free()
	var spawner := _controller().get_node_or_null("../MushroomSpawner") as MushroomSpawner
	if spawner != null:
		spawner._timer = 9999.0
func _stand_at_guide(yaw: float = 0.0) -> void:
	var player := _player()
	player.global_position = Vector3(-1.8, 0.95, 13.2)
	player.rotation.y = yaw
	player.set_pitch(0.0)
	player.velocity = Vector3.ZERO
	await get_tree().physics_frame
	await get_tree().physics_frame
	await get_tree().process_frame
func _all_mouse_ignore(node: Node) -> bool:
	if node is Control and (node as Control).mouse_filter != Control.MOUSE_FILTER_IGNORE:
		return false
	for child in node.get_children():
		if not _all_mouse_ignore(child):
			return false
	return true
func _run() -> void:
	SaveManager.clear_all_saves()
	var saved_volumes := {"master": GameSettings.get_volume_linear("master"), "music": GameSettings.get_volume_linear("music"), "sfx": GameSettings.get_volume_linear("sfx")}
	var saved_fullscreen := GameSettings.is_fullscreen()
	RunState.reset_run()
	RunState.gold = 123; RunState.hp = 12; RunState.add_item("carrot"); RunState.select_slot(0); RunState.run_time = 99.0; RunState.run_active = false
	RunState.guide_met = true; RunState.guide_auto_shown = true; RunState.guide_base_core_obtained = true; RunState.guide_group_seen = 2; RunState.guide_mushroom_delivered = true
	RunState.guide_elite_core_obtained = true; RunState.boss_defeated = true; RunState.boss_result_shown = true
	var sig := {"h": 0, "i": 0}
	var h_cb := func(_c: int, _m: int) -> void: sig["h"] += 1
	var i_cb := func() -> void: sig["i"] += 1
	RunState.health_changed.connect(h_cb); RunState.inventory_changed.connect(i_cb)
	RunState.reset_run()
	RunState.health_changed.disconnect(h_cb); RunState.inventory_changed.disconnect(i_cb)
	_ok("reset_run clears run/guide progress, preserves guide_met/auto_shown", RunState.gold == 0 and RunState.hp == 100 and RunState.selected_slot == 0 and RunState.run_time == 0.0 and RunState.run_active and RunState.has_empty_slot() and not RunState.guide_mushroom_delivered and not RunState.guide_base_core_obtained and not RunState.guide_elite_core_obtained and RunState.guide_group_seen == 0 and not RunState.boss_defeated and not RunState.boss_result_shown and RunState.guide_met and RunState.guide_auto_shown and sig["h"] == 1 and sig["i"] == 1)
	var rating_ok := true
	for pair in [[0.0, "S"], [360.9, "S"], [361.0, "A"], [480.0, "A"], [481.0, "B"], [720.0, "B"], [721.0, "C"]]:
		RunState.run_time = float(pair[0])
		if RunState.compute_rating() != str(pair[1]):
			rating_ok = false
	RunState.reset_run()
	_ok("rating thresholds 360/480/720 and mm:ss formatting", rating_ok and RunState.format_time_seconds(125) == "02:05" and RunState.format_time_seconds(5) == "00:05")
	var menu: MainMenu = load("res://Scenes/UI/MainMenu.tscn").instantiate()
	add_child(menu)
	await get_tree().process_frame
	var main_box := menu.get_node("Root/CenterContainer/MenuContent/ButtonBox")
	var main_texts: Array = []
	var main_connected := true
	for button in main_box.get_children():
		main_texts.append((button as Button).text)
		if (button as Button).pressed.get_connections().is_empty():
			main_connected = false
	var main_title := menu.get_node("Root/CenterContainer/MenuContent/TitleLabel") as Label
	var main_content := menu.get_node("Root/CenterContainer/MenuContent") as Control
	_ok("main menu layer 40, group, 6 buttons and connected signals", menu.layer == 40 and menu.is_in_group("main_menu") and main_texts == MAIN_BUTTONS and main_connected)
	_ok("main title text/size and 6 buttons min height 56", main_title.text == "Sow Melons, Reap Beans!" and main_title.get_theme_font_size("font_size") == 62 and (main_box.get_child(0) as Button).custom_minimum_size.y == 56.0 and (main_box.get_child(0) as Button).get_theme_font_size("font_size") == 24)
	menu.open_settings()
	var main_settings := menu.get_node("Root/SettingsPanel") as SettingsPanel
	_ok("main subpanel hides title/buttons", main_settings.visible and not main_content.visible)
	menu._unhandled_input(_esc())
	_ok("main ESC closes subpanel and restores title/buttons", not main_settings.visible and main_content.visible)
	menu.open_save_panel()
	var menu_save := menu.get_node("SavePanel") as SavePanel
	_ok("main save panel read-only and hides title/buttons", menu_save.visible and menu_save.is_read_only() and not main_content.visible and menu_save.get_message_text() == SaveManager.MSG_NONE)
	menu_save._input(_esc())
	_ok("save panel consumes ESC before main menu handling", not menu_save.visible and main_content.visible and not get_tree().paused)
	RunState.gold = 55; RunState.guide_met = true; RunState.guide_auto_shown = true
	var request := {"path": ""}
	var scene_cb := func(path: String) -> void: request["path"] = path
	menu.scene_change_requested.connect(scene_cb)
	menu._start_game(false)
	_ok("start game resets run, unpauses and requests Level01", request["path"] == LEVEL_SCENE and RunState.gold == 0 and RunState.run_active and not get_tree().paused and RunState.guide_met and RunState.guide_auto_shown)
	menu.queue_free()
	await get_tree().process_frame
	await _load_level(false, false, true)
	var pause := _level.get_node("PauseMenu") as PauseMenu
	var pause_title := pause.get_node("Root/CenterContainer/MenuContent/TitleLabel") as Label
	var pause_hint := pause.get_node("Root/CenterContainer/MenuContent/PauseHint") as Label
	var pause_box := pause.get_node("Root/CenterContainer/MenuContent/ButtonBox")
	var pause_texts: Array = []
	var pause_connected := true
	for button in pause_box.get_children():
		pause_texts.append((button as Button).text)
		if (button as Button).pressed.get_connections().is_empty():
			pause_connected = false
	_ok("pause layer 40/ALWAYS, 7 buttons, title/hint", pause.layer == 40 and pause.is_in_group("pause_menu") and pause.process_mode == Node.PROCESS_MODE_ALWAYS and pause_texts == PAUSE_BUTTONS and pause_connected and pause_title.text == "已暂停" and pause_hint.text == "按 ESC 继续" and (pause_box.get_child(0) as Button).custom_minimum_size.y == 52.0)
	_ok("pause opens and pauses", pause.open() and pause.is_open() and get_tree().paused)
	_ok("pause refuses double open", not pause.open())
	var pause_content := pause.get_node("Root/CenterContainer/MenuContent") as Control
	var settings_panel := pause.get_node("Root/SettingsPanel") as SettingsPanel
	var controls_panel := pause.get_node("Root/ControlsPanel") as ControlsPanel
	var credits_panel := pause.get_node("Root/CreditsPanel") as CreditsPanel
	pause.open_controls()
	_ok("pause controls panel hides menu content; ESC closes only panel", controls_panel.visible and not pause_content.visible and (controls_panel.find_child("BodyLabel", true, false) as Label).text == CONTROLS_TEXT and ControlsPanel.LINES.size() == 12)
	pause._unhandled_input(_esc())
	_ok("pause stays open after closing controls", not controls_panel.visible and pause.visible and pause_content.visible and get_tree().paused)
	pause.open_credits()
	var credits_text := credits_panel.get_credits_text()
	var credits_ok := CreditsPanel.ENTRIES.size() == 22 and credits_text == CreditsPanel.build_credits_text() and credits_text.begins_with(CreditsPanel.HEADER) and credits_text.contains("Nature Kit by Kenney (www.kenney.nl) — CC0 1.0 — https://kenney.nl/assets/nature-kit（环境套件）") and credits_text.contains("Impact Sounds (1.0) & Sci-Fi Sounds (1.0) by Kenney Vleugels (Kenney.nl) — CC0 1.0")
	for entry in CreditsPanel.ENTRIES:
		if not credits_text.contains(entry):
			credits_ok = false
	_ok("credits show all 22 TEXTS entries (incl. Nature Kit and audio packs) with 420px scroll", credits_ok and FileAccess.get_file_as_string("res://Assets/Licenses/CREDITS.md").contains("Nature Kit by Kenney") and FileAccess.get_file_as_string("res://Assets/Licenses/CREDITS.md").contains("Kenney Impact Sounds") and (credits_panel.find_child("ScrollContainer", true, false) as ScrollContainer).custom_minimum_size.y == 420.0 and (credits_panel.find_child("CreditsText", true, false) as Label).get_theme_font_size("font_size") == 14)
	(credits_panel.find_child("BackButton", true, false) as Button).emit_signal("pressed")
	_ok("credits back restores pause content", not credits_panel.visible and pause_content.visible)
	pause.open_settings()
	_ok("pause settings panel hides menu content", settings_panel.visible and not pause_content.visible)
	var slider_master := settings_panel.find_child("Slider_Master", true, false) as HSlider
	var slider_music := settings_panel.find_child("Slider_Music", true, false) as HSlider
	var slider_sfx := settings_panel.find_child("Slider_Sfx", true, false) as HSlider
	_ok("settings title and 3 sliders 0..100 step 1", (settings_panel.find_child("TitleLabel", true, false) as Label).text == "设置" and slider_master.min_value == 0.0 and slider_master.max_value == 100.0 and slider_master.step == 1.0 and slider_music.value == 100.0 and slider_sfx.value == 100.0)
	GameSettings.reset_to_defaults()
	var invalid_cfg := ConfigFile.new()
	invalid_cfg.set_value("audio", "master", "abc"); invalid_cfg.set_value("audio", "music", 2.5); invalid_cfg.set_value("audio", "sfx", -1.0); invalid_cfg.set_value("display", "fullscreen", "yes")
	invalid_cfg.save("user://settings.cfg")
	GameSettings.load_settings()
	_ok("invalid/non-finite/missing settings fall back and clamp", GameSettings.get_volume_linear("master") == 1.0 and GameSettings.get_volume_linear("music") == 1.0 and GameSettings.get_volume_linear("sfx") == 0.0 and not GameSettings.is_fullscreen())
	GameSettings.set_volume_linear("music", NAN)
	_ok("non-finite volume resets to default", GameSettings.get_volume_linear("music") == 1.0)
	GameSettings.reset_to_defaults(); settings_panel.refresh()
	slider_master.value = 37.0
	var cfg_now := ConfigFile.new(); cfg_now.load("user://settings.cfg")
	_ok("slider writes GameSettings, bus dB, label and settings.cfg", GameSettings.get_volume_percent("master") == 37 and (settings_panel.find_child("Label_Master", true, false) as Label).text == "主音量：37%" and _near(AudioServer.get_bus_volume_db(AudioServer.get_bus_index("Master")), linear_to_db(0.37), 0.01) and _near(float(cfg_now.get_value("audio", "master")), 0.37, 0.001))
	GameSettings.set_volume_linear("sfx", 0.0); GameSettings.set_volume_linear("music", 5.0)
	var cfg_two := ConfigFile.new(); cfg_two.load("user://settings.cfg")
	_ok("volume clamps 0..1 and silent 0 uses finite -80dB floor", GameSettings.get_volume_linear("sfx") == 0.0 and is_finite(AudioServer.get_bus_volume_db(AudioServer.get_bus_index("SFX"))) and GameSettings.get_volume_linear("music") == 1.0 and _near(float(cfg_two.get_value("audio", "sfx")), 0.0, 0.001))
	var window_mode_before := DisplayServer.window_get_mode()
	GameSettings.set_fullscreen(true)
	var cfg_three := ConfigFile.new(); cfg_three.load("user://settings.cfg")
	_ok("headless fullscreen only stores preference, no window switch", GameSettings.is_fullscreen() and cfg_three.get_value("display", "fullscreen") == true and DisplayServer.window_get_mode() == window_mode_before)
	(settings_panel.find_child("ResetButton", true, false) as Button).emit_signal("pressed")
	_ok("settings reset restores defaults (labels 100%, fullscreen off, cfg)", slider_master.value == 100.0 and (settings_panel.find_child("Label_Music", true, false) as Label).text == "音乐音量：100%" and not GameSettings.is_fullscreen() and GameSettings.get_volume_linear("sfx") == 1.0)
	(settings_panel.find_child("BackButton", true, false) as Button).emit_signal("pressed")
	_ok("settings back restores pause content", not settings_panel.visible and pause_content.visible and pause.visible)
	pause.open_save_panel()
	var save_panel := pause.get_node("SavePanel") as SavePanel
	_ok("save panel opens above pause while paused", save_panel.visible and pause.visible and get_tree().paused)
	save_panel._input(_esc())
	_ok("save panel ESC closes first, pause remains", not save_panel.visible and pause.visible and get_tree().paused and pause_content.visible)
	pause.close()
	var shop := _level.get_node("ShopPanel") as ShopPanel
	var result_panel := _level.get_node("ResultPanel") as ResultPanel
	_ok("shop opens, shop blocks pause", shop.open() and get_tree().paused and not pause.open())
	shop.close()
	_ok("pause blocks shop while paused", pause.open() and not shop.open())
	pause.close()
	result_panel.open_failure()
	_ok("result failure blocks pause/shop", result_panel.visible and not pause.open() and not shop.open())
	result_panel._input(_esc())
	_ok("failure ESC does not close", result_panel.visible and get_tree().paused)
	result_panel.close()
	pause.open()
	RunState.gold = 88; RunState.guide_met = true; RunState.guide_auto_shown = true
	var back_request := {"path": ""}
	var back_cb := func(path: String) -> void: back_request["path"] = path
	pause.scene_change_requested.connect(back_cb)
	pause._return_to_main_menu(false)
	_ok("return to main menu resets, unpauses, mouse visible, requests MainMenu", back_request["path"] == "res://Scenes/UI/MainMenu.tscn" and RunState.gold == 0 and not get_tree().paused and not pause.visible and Input.mouse_mode == Input.MOUSE_MODE_VISIBLE and RunState.guide_met and RunState.guide_auto_shown)
	RunState.reset_run()
	shop.open()
	var shop_ok := shop.is_open() and get_tree().paused and shop.get_buy_button("pitchfork") != null
	for item_id in RunState.SHOP_ORDER:
		var button := shop.get_buy_button(item_id)
		if button == null or button.text != RunState.get_shop_button_text(item_id) or button.focus_mode != Control.FOCUS_NONE:
			shop_ok = false
	_ok("shop UI: 9 dynamic buttons/text/focus NONE, locked pumpkin disabled", shop_ok and shop.get_buy_button("pumpkin_seed").disabled and shop.get_buy_button("pumpkin_seed").tooltip_text == "未解锁：获得基础核心后解锁")
	RunState.gold = 20
	shop.get_buy_button("pitchfork").emit_signal("pressed")
	_ok("shop purchase message 已购买 and gold refresh", shop.get_message_text() == "已购买：草叉" and RunState.gold == 0 and RunState.find_item_slot("pitchfork") >= 0)
	shop.get_buy_button("pitchfork").emit_signal("pressed")
	_ok("shop failure message exact", shop.get_message_text() == "金币不足（需要 20 金）")
	shop.close()
	_ok("shop closes and unpauses", not shop.is_open() and not get_tree().paused)
	result_panel.open()
	_ok("success result texts, buttons hidden, pauses", result_panel.visible and not result_panel.is_failure() and (result_panel.get_node("Root/CenterContainer/Card/VBox/TitleLabel") as Label).text == "通关！" and (result_panel.get_node("Root/CenterContainer/Card/VBox/HintLabel") as Label).text == "按 R 重开整局 · ESC 暂时关闭" and not (result_panel.get_node("Root/CenterContainer/Card/VBox/FailureButtons") as Control).visible and get_tree().paused)
	result_panel._input(_esc())
	_ok("success ESC closes and unpauses, run_active false", not result_panel.visible and not get_tree().paused and not RunState.run_active)
	RunState.reset_run()
	await get_tree().process_frame
	var hud := _hud()
	var hud_root := hud.get_node("HUDRoot")
	var paths_ok := true
	for node_path in ["HPBar", "HPBar/HPText", "TimerLabel", "DebugLabel", "BossBar", "BossBar/BossText", "Crosshair", "AmmoInfo", "GoldLabel", "Prompt", "Toast", "BossWarning", "CropInfo", "ItemBar", "ItemInfo", "Controls"]:
		if hud_root.get_node_or_null(str(node_path)) == null:
			paths_ok = false
	_ok("HUD all required controls present", paths_ok and (hud_root.get_node("Controls") as Label).text == HUD_CONTROLS and hud.layer == 10 and hud.is_in_group("hud"))
	var bar := hud_root.get_node("ItemBar") as HBoxContainer
	var slots_ok := bar.get_child_count() == 5 and (bar.get_node("ItemSlot1") as Panel).custom_minimum_size == Vector2(92, 92)
	for i in range(5):
		var panel := bar.get_node("ItemSlot%d" % (i + 1)) as Panel
		if (panel.get_node("SlotNumber") as Label).text != str(i + 1) or (panel.get_node("SeedBadge") as Label).text != "种":
			slots_ok = false
	_ok("HUD 5 item slots 92x92 with numbers and seed badge labels", slots_ok)
	var sel_style := (bar.get_node("ItemSlot1") as Panel).get_theme_stylebox("panel") as StyleBoxFlat
	var empty_style := (bar.get_node("ItemSlot2") as Panel).get_theme_stylebox("panel") as StyleBoxFlat
	_ok("HUD slot selection style (gold border/brown bg) vs empty style", sel_style.border_color.is_equal_approx(Color(1.0, 0.88, 0.4, 1.0)) and sel_style.bg_color.is_equal_approx(Color(0.17, 0.15, 0.10, 0.96)) and empty_style.bg_color.is_equal_approx(Color(0.04, 0.048, 0.064, 0.78)) and not empty_style.border_color.is_equal_approx(sel_style.border_color))
	var all_items_info_ok := RunState.ITEM_NAMES.size() == 15
	for item_id in RunState.ITEM_NAMES.keys():
		RunState.reset_run()
		var item_slot := RunState.add_item(str(item_id))
		RunState.select_slot(item_slot)
		var info := (hud_root.get_node("ItemInfo") as Label).text
		if item_slot < 0 or info != RunState.get_slot_info_text() or not info.begins_with("当前物品：%s\n" % RunState.get_item_name(str(item_id))) or (info.split("\n")[1] as String).is_empty():
			all_items_info_ok = false
	RunState.reset_run()
	_ok("HUD ItemInfo for all 15 item ids + empty text", all_items_info_ok and (hud_root.get_node("ItemInfo") as Label).text == "当前物品：空")
	var badge_ok := true
	for seed_id in ["carrot_seed", "pumpkin_seed", "boss_seed", "pitchfork"]:
		RunState.reset_run()
		RunState.select_slot(RunState.add_item(seed_id))
		if (bar.get_node("ItemSlot1/SeedBadge") as Label).visible != ["carrot_seed", "pumpkin_seed", "boss_seed"].has(seed_id):
			badge_ok = false
	_ok("seed badge only for three seeds", badge_ok)
	RunState.reset_run(); RunState.select_slot(RunState.add_item("carrot_seed"))
	var icon := bar.get_node_or_null("ItemSlot1/ItemIcon3D") as ItemIcon3D
	var icon_vp := icon.get_node_or_null("IconViewport") as SubViewport if icon != null else null
	_ok("slot 3D icon lazily creates 256x256 transparent own-world viewport", icon != null and icon_vp != null and icon_vp.size == Vector2i(256, 256) and icon_vp.transparent_bg and icon_vp.own_world_3d and icon_vp.msaa_3d == Viewport.MSAA_4X and icon_vp.render_target_update_mode == SubViewport.UPDATE_ONCE)
	RunState.reset_run()
	_ok("empty slot removes 3D icon", bar.get_node_or_null("ItemSlot1/ItemIcon3D") == null)
	RunState.add_item("pistol"); RunState.select_slot(0)
	await get_tree().process_frame
	await get_tree().process_frame
	var ammo_ok := (hud_root.get_node("AmmoInfo") as Label).visible and (hud_root.get_node("AmmoInfo") as Label).text == "手枪 6/6"
	RunState.add_item("rifle"); RunState.select_slot(1)
	await get_tree().process_frame
	await get_tree().process_frame
	ammo_ok = ammo_ok and (hud_root.get_node("AmmoInfo") as Label).text == "步枪 30/30"
	RunState.select_slot(0)
	var tool := _player().get_node("PlayerTool") as PlayerTool
	tool._start_reload(0, "pistol")
	await get_tree().process_frame
	await get_tree().process_frame
	ammo_ok = ammo_ok and (hud_root.get_node("AmmoInfo") as Label).text == "手枪 换弹中…"
	_ok("HUD ammo text for pistol/rifle/reloading", ammo_ok)
	tool._physics_process(2.0)
	RunState.reset_run(); RunState.gold = 234
	await get_tree().process_frame
	await get_tree().process_frame
	_ok("HUD gold label 金币 %d", (hud_root.get_node("GoldLabel") as Label).text == "金币 234")
	_quiet_zone()
	var boss_plot := _level.get_node("Props/BossPlot") as BossPlot
	var fake_boss := _controller().spawn_boss_at(boss_plot, boss_plot.global_position + Vector3(0, 1.6, 0))
	await get_tree().process_frame
	await get_tree().process_frame
	_ok("HUD BossBar appears with 霸主南瓜 %d/%d", (hud_root.get_node("BossBar") as Control).visible and (hud_root.get_node("BossBar/BossText") as Label).text == "霸主南瓜 3000/3000")
	fake_boss.queue_free()
	await get_tree().process_frame
	await get_tree().process_frame
	_ok("HUD BossBar hides without boss", not (hud_root.get_node("BossBar") as Control).visible)
	hud.toast("测试提示")
	var toast_ok := (hud_root.get_node("Toast") as Label).visible and (hud_root.get_node("Toast") as Label).text == "测试提示"
	hud._update_toast(1.2)
	toast_ok = toast_ok and (hud_root.get_node("Toast") as Label).modulate.a < 1.0 and (hud_root.get_node("Toast") as Label).modulate.a > 0.0
	hud._update_toast(0.4)
	_ok("HUD toast 1.5s with final 0.4s fade", toast_ok and not (hud_root.get_node("Toast") as Label).visible)
	hud.show_boss_warning("警告文本", 0.5)
	var warning_ok := (hud_root.get_node("BossWarning") as Label).visible and (hud_root.get_node("BossWarning") as Label).text == "警告文本"
	hud._update_boss_warning(0.6)
	_ok("HUD boss warning hides and clears text on timeout", warning_ok and not (hud_root.get_node("BossWarning") as Label).visible and (hud_root.get_node("BossWarning") as Label).text == "")
	RunState.reset_run(); RunState.damage(10)
	hud._update_hit_flash(0.0)
	var flash_ok := (hud_root.get_node("HitFlash") as ColorRect).color.a > 0.3 and (hud_root.get_node("HPBar/HPText") as Label).text == "HP 90/100"
	hud._update_hit_flash(0.3)
	_ok("HUD hit flash 0.25s and HP text", flash_ok and (hud_root.get_node("HitFlash") as ColorRect).color.a == 0.0)
	RunState.reset_run(); RunState.run_time = 65.2; RunState.run_active = true
	await get_tree().process_frame
	await get_tree().process_frame
	var timer_ok := (hud_root.get_node("TimerLabel") as Label).text.begins_with("用时 01:05")
	RunState.run_active = false
	var stopped_at := RunState.run_time
	for _i in range(3):
		await get_tree().process_frame
	timer_ok = timer_ok and _near(RunState.run_time, stopped_at, 0.001)
	RunState.run_active = true
	get_tree().paused = true
	var paused_at := RunState.run_time
	hud._process(0.5)
	var paused_ok := _near(RunState.run_time, paused_at, 0.001)
	get_tree().paused = false
	_ok("HUD timer only runs while run_active and unpaused", timer_ok and paused_ok)
	var key_event := InputEventKey.new(); key_event.physical_keycode = KEY_F3; key_event.keycode = KEY_F3; key_event.pressed = true
	_ok("HUD F3 debug label hidden by default", not (hud_root.get_node("DebugLabel") as Label).visible)
	hud._input(key_event)
	hud._update_debug_label()
	var debug_text := (hud_root.get_node("DebugLabel") as Label).text
	hud._input(key_event)
	_ok("HUD F3 toggles debug line", debug_text.begins_with("FPS ") and (debug_text.contains("行走") or debug_text.contains("冲刺")) and debug_text.ends_with(" m/s") and not (hud_root.get_node("DebugLabel") as Label).visible)
	hud.set_prompt("提示"); var prompt_ok := (hud_root.get_node("Prompt") as Label).visible
	hud.set_prompt(""); prompt_ok = prompt_ok and not (hud_root.get_node("Prompt") as Label).visible
	_ok("HUD prompt show/hide and all HUD controls ignore mouse", prompt_ok and _all_mouse_ignore(hud_root))
	RunState.reset_run(); var aim_plot := _level.get_node("Props/Plot01") as Plot; RunState.select_slot(RunState.add_item("carrot_seed")); aim_plot.plant_seed("carrot_seed")
	var aim_player := _player(); aim_player.global_position = aim_plot.global_position + Vector3(0, 0.95, 1.5); aim_player.rotation.y = 0.0; aim_player.set_pitch(-0.5); aim_player.velocity = Vector3.ZERO
	for _i in range(3): await get_tree().physics_frame
	var aimed := (hud_root.get_node("CropInfo") as Label).text
	aim_player.rotation.y = PI; aim_player.set_pitch(0.0)
	for _i in range(3): await get_tree().physics_frame
	_ok("HUD CropInfo follows aim ray (mask 6) and clears when off target", aimed.begins_with("胡萝卜 · ") and (hud_root.get_node("CropInfo") as Label).text == "")
	_ok("guide dialog data: 5 groups, 16 exact sentences, group names", str(GuideNPC.DIALOGS) == str(DIALOGS_EXPECTED) and RunState.GUIDE_GROUP_NAMES == ["阶段 1「落地」· 初见", "阶段 1「落地」· 交付蘑菇后", "阶段 2「变异与套种」", "阶段 3「霸主计划」", "阶段 4「通关后」"] and GuideNPC.AUTO_FIRST_DELAY == 0.75 and GuideNPC.AUTO_RETRY_INTERVAL == 0.25)
	RunState.reset_run()
	_ok("guide group priority", RunState.get_guide_group() == 0)
	RunState.guide_mushroom_delivered = true; var g1 := RunState.get_guide_group() == 1
	RunState.guide_base_core_obtained = true; var g2 := RunState.get_guide_group() == 2
	RunState.guide_elite_core_obtained = true; var g3 := RunState.get_guide_group() == 3
	RunState.boss_defeated = true; var g4 := RunState.get_guide_group() == 4
	_ok("guide group priority 4>3>2>1>0", g1 and g2 and g3 and g4)
	await _load_level(false, false, false)
	var guide := _guide()
	_quiet_zone()
	var alert_label := guide.get_node("AlertLabel") as Label3D
	_ok("headless skips auto first bubble, leaves ! visible", not RunState.guide_auto_shown and not RunState.guide_met and not guide._active and not guide._auto_pending and alert_label.visible and not DevTools.is_tutorial_forced())
	_ok("DevTools tutorial/menu hooks exist", DevTools.has_method("is_tutorial_suppressed") and DevTools.has_method("is_tutorial_forced") and DevTools.has_method("should_skip_menu"))
	RunState.guide_auto_shown = false; guide._auto_pending = true; guide._auto_elapsed = 0.0; guide._next_auto_attempt = 0.75
	_player().global_position = Vector3(0, 0.95, 28.0)
	guide._process(0.5)
	var auto_timing_ok := guide._auto_pending and not RunState.guide_auto_shown
	guide._process(0.3)
	auto_timing_ok = auto_timing_ok and guide._auto_pending and not RunState.guide_auto_shown and _near(guide._next_auto_attempt, 1.0, 0.001)
	_player().global_position = Vector3(-1.8, 0.95, 13.2)
	guide._process(0.25)
	_ok("auto first display starts at 0.75s, retries at +0.25s, sets auto_shown not guide_met", auto_timing_ok and not guide._auto_pending and RunState.guide_auto_shown and not RunState.guide_met and guide._active and _bubble_body() == DIALOGS_EXPECTED[0][0])
	await _load_level(false, false, true)
	guide = _guide(); alert_label = guide.get_node("AlertLabel") as Label3D
	_quiet_zone()
	await _stand_at_guide()
	var interaction := _player().get_node("Interaction") as InteractionComponent
	var prompt_label := _hud().get_node("HUDRoot/Prompt") as Label
	var prompt_text := await _wait_prompt()
	_ok("near 阿豆 prompt without bubble", prompt_text == "按 E 与阿豆对话 · 按 F 交付选中物品")
	guide.interact(_player())
	_ok("first E shows line 1, sets guide_met, marks group seen, alert hidden", guide._active and RunState.guide_met and RunState.guide_group_seen == 0 and (guide._line_index == 0) and _bubble_body() == DIALOGS_EXPECTED[0][0] and _bubble_hint() == "按 E 继续 ▸" and guide._is_bubble_effectively_visible() and not alert_label.visible)
	prompt_text = await _wait_prompt()
	_ok("prompt with effective bubble", prompt_label.text == prompt_text and prompt_text == "按 E 继续 · 按 F 交付选中物品")
	guide.interact(_player())
	_ok("E while bubble visible advances to line 2", _bubble_body() == DIALOGS_EXPECTED[0][1] and guide._line_index == 1)
	_player().global_position = Vector3(-1.8, 0.95, 18.0)
	await get_tree().process_frame
	await get_tree().process_frame
	_ok("leaving 3.6m hides bubble but keeps line index", not guide._active and not _visible_bubble() and guide._line_index == 1)
	await _stand_at_guide()
	_ok("bubble does not auto-restore after returning", not guide._active)
	guide.interact(_player())
	_ok("E when not visible shows current line without advancing", guide._line_index == 1 and _bubble_body() == DIALOGS_EXPECTED[0][1])
	guide.interact(_player())
	_ok("E advances once visible again", guide._line_index == 2 and _bubble_body() == DIALOGS_EXPECTED[0][2])
	_player().rotation.y = PI
	await get_tree().process_frame
	await get_tree().process_frame
	_ok("facing away hides projection but keeps bubble logically active", guide._active and not guide._is_bubble_effectively_visible())
	var line_before_turn := guide._line_index
	guide.interact(_player())
	_ok("E while off-camera does not advance", guide._line_index == line_before_turn)
	_player().rotation.y = 0.0
	await get_tree().process_frame
	await get_tree().process_frame
	await _stand_at_guide()
	pause = _level.get_node("PauseMenu") as PauseMenu
	pause.open()
	_ok("pause hides active bubble and keeps line index", not guide._active and pause.visible and get_tree().paused)
	pause.close()
	await get_tree().process_frame
	_ok("bubble does not auto-restore after pause", not guide._active)
	guide.interact(_player())
	guide.interact(_player())
	RunState.guide_base_core_obtained = true
	await get_tree().process_frame
	await get_tree().process_frame
	_ok("group switch hides bubble and resets line index", guide._group == 2 and guide._line_index == 0 and not guide._active and guide._active == false)
	RunState.reset_run(); RunState.guide_met = false; RunState.guide_auto_shown = true; guide._deactivate(); guide._sync_group(); guide._update_alert_label()
	var alert_ok := alert_label.visible
	RunState.guide_met = true; guide._update_alert_label(); alert_ok = alert_ok and not alert_label.visible
	RunState.guide_base_core_obtained = true; guide._sync_group(); guide._update_alert_label(); alert_ok = alert_ok and alert_label.visible and guide._group == 2
	RunState.guide_group_seen = 2; guide._update_alert_label(); alert_ok = alert_ok and not alert_label.visible
	RunState.boss_defeated = true; RunState.guide_group_seen = 4; guide._sync_group(); guide._update_alert_label(); alert_ok = alert_ok and alert_label.visible and guide._group == 4
	RunState.boss_result_shown = true; guide._update_alert_label(); alert_ok = alert_ok and not alert_label.visible
	_ok("alert ! rules: unmet/unseen group/boss before settlement/after settlement", alert_ok)
	await _load_level(false, true, true)
	guide = _guide(); _quiet_zone(); await _stand_at_guide()
	RunState.add_item("mushroom", 20); RunState.select_slot(0)
	guide.secondary_interact(_player())
	_ok("group 0->1 auto-shows group 1 line 1 and marks seen", RunState.guide_mushroom_delivered and guide._group == 1 and guide._active and _bubble_body() == DIALOGS_EXPECTED[1][0] and _bubble_hint() == "按 E 继续 ▸" and RunState.guide_group_seen == 1)
	guide._deactivate()
	RunState.add_item("mushroom", 20); RunState.select_slot(RunState.find_item_slot("mushroom"))
	guide.secondary_interact(_player())
	_ok("group0->1 auto display only happens once", guide._group == 1 and not guide._active and RunState.gold == 40)
	DevTools._force_tutorial = false
	await _load_level(true, false, false)
	guide = _guide(); _quiet_zone()
	_ok("--tutorial forces immediate auto first bubble without setting guide_met", RunState.guide_auto_shown and not RunState.guide_met and guide._active and _bubble_body() == DIALOGS_EXPECTED[0][0])
	await _stand_at_guide()
	await get_tree().process_frame
	await get_tree().process_frame
	_ok("auto bubble hides ! when projected on camera", guide._is_bubble_effectively_visible() and not (guide.get_node("AlertLabel") as Label3D).visible)
	DevTools._force_tutorial = false
	await _load_level(false, false, true)
	guide = _guide()
	_ok("auto first display only once per process (guide_auto_shown preserved)", not guide._auto_pending and not guide._active and RunState.guide_auto_shown)
	RunState.guide_elite_core_obtained = true; RunState.boss_defeated = true; RunState.boss_result_shown = false; RunState.guide_met = true
	_quiet_zone(); await _stand_at_guide()
	guide._sync_group()
	result_panel = _level.get_node("ResultPanel") as ResultPanel
	guide.interact(_player())
	var r1_ok := guide._group == 4 and _bubble_body() == DIALOGS_EXPECTED[4][0] and _bubble_hint() == "按 E 继续 ▸" and not result_panel.visible
	guide.interact(_player())
	_ok("group 4 before boss_result_shown: E only cycles last line, never opens result", r1_ok and _bubble_hint() == "按 E 继续 ▸" and not result_panel.visible)
	RunState.boss_result_shown = true
	guide._deactivate()
	guide.interact(_player())
	var hint_ok := _bubble_hint() == "按 E 结算 ▸" and _bubble_body() == DIALOGS_EXPECTED[4][0]
	guide.interact(_player())
	_ok("after settlement E shows 按 E 结算 hint, next E reopens result", hint_ok and result_panel.visible and get_tree().paused)
	result_panel._input(_esc())
	_ok("success panel ESC closes again", not result_panel.visible and not get_tree().paused)
	DevTools._force_tutorial = false
	_ok("15 SFX streams loaded incl. new footstep/plant/pitchfork/slime/dialogue/vending/boss sounds", Sfx._streams.size() == 15 and Sfx.has_method("play_footstep") and Sfx.has_method("play_plant") and Sfx.has_method("play_pitchfork") and Sfx.has_method("play_slime") and Sfx.has_method("play_dialogue") and Sfx.has_method("play_vending") and Sfx.has_method("play_boss_spawn") and Sfx.has_method("play_boss_spikes") and Sfx.has_method("play_boss_charge") and Sfx.has_method("play_boss_spores") and Sfx.has_method("play_boss_quake"))
	GameSettings.set_volume_linear("master", float(saved_volumes["master"])); GameSettings.set_volume_linear("music", float(saved_volumes["music"])); GameSettings.set_volume_linear("sfx", float(saved_volumes["sfx"])); GameSettings.set_fullscreen(saved_fullscreen)
	SaveManager.clear_all_saves()
func _wait_prompt() -> String:
	await get_tree().physics_frame
	await get_tree().physics_frame
	return (_hud().get_node("HUDRoot/Prompt") as Label).text
func _bubble_body() -> String:
	return (_level.get_node("SpeechBubble") as SpeechBubble).get_body_text()
func _bubble_hint() -> String:
	return (_level.get_node("SpeechBubble") as SpeechBubble).get_hint_text()
func _visible_bubble() -> bool:
	return (_level.get_node("SpeechBubble") as SpeechBubble).visible
