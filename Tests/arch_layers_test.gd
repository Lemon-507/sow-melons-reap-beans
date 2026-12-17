extends Node
## 架构分层守卫（D-008）：实例化实体场景，断言「逻辑 / Visual / 碰撞」三层结构与事件契约。
##
## 运行：powershell -ExecutionPolicy Bypass -File tools/dev.ps1 check `
##          -Scene res://Tests/arch_layers_test.tscn -Frames 120 -NoImport
##
## 迁移新的实体场景后，把它加进对应检查即可自动纳入回归（M2 覆盖 Plot/Monster，M3 扩 Boss/Pest）。
## D-023：阿豆改为 2D 头顶气泡（SpeechBubble）；气泡是非实体 UI（CanvasLayer），不参与三层实体契约，
## 单独用「非实体 UI 守卫」检查（CanvasLayer / 纯 Label 无按钮 / mouse_filter=IGNORE / 无 dialogue_panel 组）。
## D-025：Tab 物品栏/InventoryPanel 全删；阿豆 F 改为直接交付（secondary_interact；旧 deliver() 已删）；
## 核心/蘑菇/掉落物统一为 E 拾取。本测试只做结构/静态契约（拾取行为在 m5_inventory/m3_economy 等覆盖）。
## D-026：蘑菇/基础核心/强化核心/霸主核心模型替换、ViewModel 全 15 item_id 配置、HUD/ItemIcon3D 15 配置、
## GuideNPC 霸主核心 F 交付结算分支与 boss_result_shown 闸门契约。
## D-027：ShopTerminal 接入 Vending Machine 模型（逻辑/Visual/碰撞三层、AABB 归一、朝向、缺失回退）。
## D-030：Boss 招式表/SHIFT/地刺表面/震地/二阶段强化萝卜怪；BossVisual 地刺红圈/Antler/孢子扇形/全地面红区；
## VisualController 新信号；HUD BossWarning；Antler 许可（CREDITS/README/ASSET_LIST/CreditsPanel 19 条）。
## D-032：成长硬暂停（CropGrowth 门槛/标签/查询）、PestVisual（Ladybug 归一 0.30m + 旧红球 fallback + Pest 契约）、
## Credits 19→20（第 20 条 Ladybug）/许可/ASSET_LIST 登记。
## D-033：商店草叉/手枪描述、水肥成功文案、肥料一次性 +30（care 仍 80）、核心死亡位置落点。
## D-037：ViewModel 四件物品（草叉挥舞 / 喷壶前倾 / 肥料袋前倾 / 医疗包向后）的一次性使用动画。

const PLOT_SCENE := preload("res://Scenes/Props/Plot.tscn")
const MONSTER_SCENE := preload("res://Scenes/Props/Monster.tscn")
const BOSS_SCENE := preload("res://Scenes/Props/Boss.tscn")
const BOSS_PLOT_SCENE := preload("res://Scenes/Props/BossPlot.tscn")
const MUSHROOM_SCENE := preload("res://Scenes/Props/Mushroom.tscn")
const PEST_SCENE := preload("res://Scenes/Props/Pest.tscn")
const GUIDE_SCENE := preload("res://Scenes/Props/GuideNPC.tscn")
const SPEECH_BUBBLE_SCENE := preload("res://Scenes/UI/SpeechBubble.tscn")
const COREPICKUP_SCENE := preload("res://Scenes/Props/CorePickup.tscn")
const ITEMPICKUP_SCENE := preload("res://Scenes/Props/ItemPickup.tscn")
const SHOP_TERMINAL_SCENE := preload("res://Scenes/Props/ShopTerminal.tscn")
const PLAYER_SCENE := preload("res://Scenes/Player/Player.tscn")
const HUD_SCENE := preload("res://Scenes/UI/HUD.tscn")
const MAIN_MENU_SCENE := preload("res://Scenes/UI/MainMenu.tscn")
const PAUSE_MENU_SCENE := preload("res://Scenes/UI/PauseMenu.tscn")
const SETTINGS_PANEL_SCENE := preload("res://Scenes/UI/SettingsPanel.tscn")
const CONTROLS_PANEL_SCENE := preload("res://Scenes/UI/ControlsPanel.tscn")
const CREDITS_PANEL_SCENE := preload("res://Scenes/UI/CreditsPanel.tscn")

## D-032：Pest 受击/死亡回调的最小地块桩（验证 Pest.gd 的 HP/分组/回调未被视觉接入改变）
class _PestPlotStub:
	extends Node3D
	var killed_pests: Array = []

	func on_pest_killed(pest: Node) -> void:
		killed_pests.append(pest)


var _failed: bool = false


func _ready() -> void:
	_check_common(PLOT_SCENE, "Plot.tscn")
	_check_plot_contract(PLOT_SCENE)
	_check_common(MONSTER_SCENE, "Monster.tscn")
	_check_monster_contract(MONSTER_SCENE)
	_check_common(BOSS_SCENE, "Boss.tscn")
	_check_boss_contract(BOSS_SCENE)
	_check_boss_plot_contract(BOSS_PLOT_SCENE)
	_check_pest_contract(PEST_SCENE)
	_check_mushroom_contract(MUSHROOM_SCENE)
	_check_core_pickup_contract(COREPICKUP_SCENE)
	_check_item_pickup_contract(ITEMPICKUP_SCENE)
	_check_shop_terminal_contract(SHOP_TERMINAL_SCENE)
	_check_common(GUIDE_SCENE, "GuideNPC.tscn")
	_check_guide_contract(GUIDE_SCENE)
	_check_speech_bubble_contract(SPEECH_BUBBLE_SCENE)
	_check_inventory_panel_removed()
	_check_visual_orientation()
	_check_d026_contracts()
	_check_d029_ui_contracts()
	_check_d029_audio_settings_contracts()
	_check_d030_boss_contract()
	_check_d032_contract()
	_check_d033_contract()
	_check_d037_use_animations()
	print("[arch_layers_test] RESULT: " + ("FAIL" if _failed else "PASS"))
	get_tree().quit(1 if _failed else 0)


## 所有实体共用的三层结构契约
func _check_common(scene: PackedScene, label: String) -> void:
	var entity: Node = scene.instantiate()
	add_child(entity)

	_expect(entity is Node3D, label + " 逻辑根是 Node3D")
	for child_name in ["Visual", "VFXAnchor", "AudioAnchor", "VisualController"]:
		_expect(entity.get_node_or_null(child_name) != null, "%s 有 %s 子节点" % [label, child_name])

	var visual: Node = entity.get_node_or_null("Visual")
	if visual != null:
		_expect(not _has_collision(visual), label + " Visual 层不含碰撞体")
		_expect(visual.get_script() != entity.get_script(), label + " Visual 与逻辑脚本不同")

	var controller: Node = entity.get_node_or_null("VisualController")
	if controller != null and controller.get_script() != null:
		_expect(str(controller.get_script().resource_path).ends_with("VisualController.gd"), label + " VisualController 脚本正确")

	entity.queue_free()


func _check_plot_contract(scene: PackedScene) -> void:
	var plot: Node = scene.instantiate()
	add_child(plot)
	var aim: Node = plot.get_node_or_null("AimArea")
	_expect(aim != null, "Plot.tscn 有 AimArea 碰撞节点")
	if aim != null:
		_expect(aim.collision_layer == 4, "Plot.tscn AimArea 在 layer 4（实际 %d）" % aim.collision_layer)
	_expect(plot.has_method("get_visual_state"), "Plot.tscn 提供只读 get_visual_state()")
	for signal_name in ["crop_state_changed", "crop_progress_changed", "watered", "fertilized", "harvested", "mutated", "monster_killed"]:
		_expect(plot.has_signal(signal_name), "Plot.tscn 有信号 " + signal_name)
	# D-019：双作物视觉根（CarrotRoot / PumpkinRoot）+ 只读状态扩展（crop_id / mixed）
	var visual: Node = plot.get_node_or_null("Visual")
	_expect(visual != null and visual.get_node_or_null("CarrotRoot") != null, "PlotVisual 有 CarrotRoot（胡萝卜根）")
	var pumpkin_root: Node = visual.get_node_or_null("PumpkinRoot") if visual != null else null
	_expect(pumpkin_root != null, "PlotVisual 有 PumpkinRoot（南瓜根）")
	_expect(pumpkin_root != null and pumpkin_root.get_child_count() > 0, "PumpkinRoot 已加载/回退南瓜模型")
	var visual_state: Dictionary = plot.call("get_visual_state")
	_expect(visual_state.has("crop_id") and visual_state.has("mixed"), "Plot get_visual_state 含 crop_id / mixed")
	_expect(str(visual_state.get("crop_id", "x")) == "" and bool(visual_state.get("mixed", true)) == false, "Plot 空地块 crop_id 为空 / mixed=false")
	plot.queue_free()


func _check_monster_contract(scene: PackedScene) -> void:
	var monster: Node = scene.instantiate()
	add_child(monster)
	for signal_name in ["hurt", "died"]:
		_expect(monster.has_signal(signal_name), "Monster.tscn 有信号 " + signal_name)
	_expect(monster.has_method("take_damage"), "Monster.tscn 保留逻辑 API take_damage()")
	_expect(monster.has_method("get_hp"), "Monster.tscn 保留逻辑 API get_hp()")
	# D-019：默认 kind=carrot_monster；STATS 含普通/强化萝卜怪，且已删除瓜怪
	_expect(str(monster.get("kind")) == "carrot_monster", "Monster.tscn 默认 kind=carrot_monster")
	var monster_script := monster.get_script() as GDScript
	var monster_constants: Dictionary = monster_script.get_script_constant_map() if monster_script != null else {}
	var monster_stats: Dictionary = monster_constants.get("STATS", {})
	_expect(
		monster_stats.has("carrot_monster") and monster_stats.has("carrot_monster_elite") and not monster_stats.has("melon_monster"),
		"Monster.STATS 含萝卜怪/强化萝卜怪且无瓜怪"
	)
	monster.queue_free()


func _check_boss_contract(scene: PackedScene) -> void:
	var boss: Node = scene.instantiate()
	add_child(boss)
	for signal_name in ["phase_changed", "exposed_changed", "hurt", "died", "telegraph_requested", "telegraph_cleared", "spikes_telegraph", "spikes_emerged"]:
		_expect(boss.has_signal(signal_name), "Boss.tscn 有信号 " + signal_name)
	_expect(boss.has_method("take_damage"), "Boss.tscn 保留逻辑 API take_damage()")
	_expect(boss.has_method("get_hp"), "Boss.tscn 保留逻辑 API get_hp()")
	_expect(boss.has_method("debug_show_telegraph"), "Boss.tscn 保留调试钩子 debug_show_telegraph()")
	boss.queue_free()


## 霸主南瓜地（D-025：仪式改「选中物品 + 左键」，E 只提示不推进；5s 破土数值不变）
func _check_boss_plot_contract(scene: PackedScene) -> void:
	var plot: Node = scene.instantiate()
	add_child(plot)
	_expect(plot.is_in_group("plots") and plot.is_in_group("boss_plots"), "BossPlot.tscn 加入 plots 与 boss_plots 组")
	var plot_script := plot.get_script() as GDScript
	var constants: Dictionary = plot_script.get_script_constant_map() if plot_script != null else {}
	_expect(is_equal_approx(float(constants.get("EMERGE_DELAY", 0.0)), 5.0), "BossPlot EMERGE_DELAY=5.0s（破土等待数值不变）")
	_expect(str(constants.get("BOSS_DEFEATED_TOAST", "")) == "霸主南瓜被击败！能源够了 —— 拾取霸主核心，回阿豆那里按 F 交付", "BossPlot 击败 toast 逐字（D-026）")
	_expect(str(constants.get("BOSS_CORE_ITEM_ID", "")) == "boss_core", "BossPlot 掉落物 item_id = boss_core（第 15 个物品）")
	for method_name in ["plant_boss_seed", "feed_elite_core", "water_crop", "fertilize_crop", "get_prompt", "interact", "on_boss_defeated", "debug_advance_ritual"]:
		_expect(plot.has_method(method_name), "BossPlot 提供方法 " + method_name + "()")
	_expect(str(plot.call("get_prompt", null)) == "霸主南瓜地：选中霸主种子按左键种下", "BossPlot 空地提示逐字（左键种下，不再按 E）")
	# 静态守卫：旧库存/核心/工具 API 不再被引用；E 的 interact() 只提示、不改仪式/不消耗
	var source := FileAccess.get_file_as_string("res://Scripts/world/BossPlot.gd")
	var old_refs: Array[String] = []
	for token in ["seed_stock", "elite_core_values", "core_values", "consume_elite_core", "consume_seed", "add_elite_core", "select_tool", "select_tool_by_id", "deliver_selected"]:
		if source.contains(token):
			old_refs.append(token)
	_expect(old_refs.is_empty(), "BossPlot.gd 不引用旧 RunState 库存/核心/工具/交付 API（命中：%s）" % str(old_refs))
	var interact_body := _function_body(source, "interact")
	_expect(
		not interact_body.contains("_ritual") and not interact_body.contains("remove_item_at") and not interact_body.contains("add_item"),
		"BossPlot.interact(E) 只提示，不改 _ritual、不消耗物品"
	)
	_expect(source.contains("_boss_core_spawned") and source.contains("_spawn_boss_core_pickup") and source.contains("ITEM_PICKUP_SCENE"), "BossPlot 击败只生成 1 个 boss_core ItemPickup（_boss_core_spawned 幂等守卫）")
	plot.queue_free()


## 害虫是轻量实体：逻辑根 Area3D + Visual 子场景（D-032 PestVisual + Ladybug + 旧红球 fallback）
func _check_pest_contract(scene: PackedScene) -> void:
	var pest: Node = scene.instantiate()
	add_child(pest)
	var ladybug_path := "res://Assets/Models/Props/Pest/Ladybug.glb"
	_expect(pest is Area3D, "Pest.tscn 逻辑根是 Area3D")
	var visual: Node = pest.get_node_or_null("Visual")
	_expect(visual != null, "Pest.tscn 有 Visual 子节点")
	if visual != null:
		_expect(not _has_collision(visual), "Pest.tscn Visual 层不含碰撞体")
	_expect(pest.collision_layer == 2, "Pest.tscn 碰撞在 layer 2（实际 %d）" % pest.collision_layer)
	_expect(pest.has_method("take_damage"), "Pest.tscn 保留逻辑 API take_damage()")
	_expect(pest.has_method("get_aim_plot"), "Pest.tscn 保留瞄准解析 get_aim_plot()")
	# D-032：根/碰撞/数值/组契约不变
	_expect_bool("D-032 Pest hp stays 5", int(pest.get("hp")) == 5, true)
	_expect_float("D-032 Pest _radius stays 0.55", float(pest.get("_radius")), 0.55, 0.0001)
	_expect_float("D-032 Pest _height stays 0.35", float(pest.get("_height")), 0.35, 0.0001)
	_expect_float("D-032 Pest _speed stays 0.8", float(pest.get("_speed")), 0.8, 0.0001)
	var shape_node := pest.get_node_or_null("CollisionShape3D") as CollisionShape3D
	_expect_bool("D-032 Pest keeps CollisionShape3D", shape_node != null, true)
	if shape_node != null:
		_expect_bool("D-032 Pest CollisionShape3D stays SphereShape3D radius 0.18", shape_node.shape is SphereShape3D and is_equal_approx((shape_node.shape as SphereShape3D).radius, 0.18), true)
	_expect_bool("D-032 Pest root keeps collision_mask 0 / monitoring false / monitorable true", pest.collision_mask == 0 and not pest.monitoring and pest.monitorable, true)
	_expect_int("D-032 Pest keeps exactly one CollisionShape3D", pest.find_children("*", "CollisionShape3D", true, false).size(), 1)
	_expect_bool("D-032 Pest.tscn source keeps old fallback Body node", FileAccess.get_file_as_string("res://Scenes/Props/Pest.tscn").contains("[node name=\"Body\" type=\"MeshInstance3D\" parent=\"Visual\"]"), true)
	# D-032：Visual 挂 PestVisual.gd，正常模式加载 Ladybug 并隐藏旧红球
	_expect_bool("D-032 Pest Visual uses PestVisual.gd", visual != null and visual.get_script() != null and str(visual.get_script().resource_path).ends_with("Scripts/view/PestVisual.gd"), true)
	_expect_bool("D-032 Ladybug.glb is present locally", ResourceLoader.exists(ladybug_path), true)
	var visual_script: GDScript = visual.get_script() as GDScript if visual != null else null
	var visual_consts: Dictionary = visual_script.get_script_constant_map() if visual_script != null else {}
	_expect_str("D-032 PestVisual MODEL_PATH constant", str(visual_consts.get("MODEL_PATH", "")), ladybug_path)
	_expect_float("D-032 PestVisual TARGET_SIZE 0.30", float(visual_consts.get("TARGET_SIZE", -1.0)), 0.30, 0.0001)
	if visual != null:
		_expect_bool("D-032 PestVisual exposes read-only queries", visual.has_method("get_visual_mode") and visual.has_method("get_model_path") and visual.has_method("is_visual_fallback") and visual.has_method("_build_visual"), true)
		_expect_bool("D-032 Pest normal mode uses model (not fallback)", str(visual.call("get_visual_mode")) == "model" and str(visual.call("get_model_path")) == ladybug_path and not bool(visual.call("is_visual_fallback")), true)
		var model := visual.get_node_or_null("Model") as Node3D
		var body := visual.get_node_or_null("Body") as MeshInstance3D
		_expect_bool("D-032 Pest Visual/Model exists and has mesh", model != null and model.find_children("*", "MeshInstance3D", true, false).size() >= 1, true)
		_expect_bool("D-032 Pest old red ball Body exists and is hidden in model mode", body != null and body.mesh != null and not body.visible, true)
		if model != null:
			var box := _world_mesh_aabb(model)
			var longest := maxf(box.size.x, maxf(box.size.y, box.size.z))
			_expect_float("D-032 Ladybug merged AABB longest edge ≈ 0.30m", longest, 0.30, 0.01)
			var center := box.position + box.size * 0.5
			var visual_origin := (visual as Node3D).global_position
			_expect_float("D-032 Ladybug AABB center x at Visual origin", center.x, visual_origin.x, 0.002)
			_expect_float("D-032 Ladybug AABB center y at Visual origin", center.y, visual_origin.y, 0.002)
			_expect_float("D-032 Ladybug AABB center z at Visual origin", center.z, visual_origin.z, 0.002)
		# 缺失路径：安全回退旧红球，无残留 Model；再次构建恢复 Ladybug
		visual.call("_build_visual", "res://Assets/Models/Props/Pest/__missing__.glb")
		_expect_bool("D-032 missing Ladybug path falls back safely", str(visual.call("get_visual_mode")) == "fallback" and bool(visual.call("is_visual_fallback")), true)
		_expect_bool("D-032 fallback removes Model and shows old red ball", visual.get_node_or_null("Model") == null and body != null and body.visible, true)
		_expect_str("D-032 fallback get_model_path empty", str(visual.call("get_model_path")), "")
		visual.call("_build_visual")
		_expect_bool("D-032 rebuilding restores model mode and hides Body", str(visual.call("get_visual_mode")) == "model" and visual.get_node_or_null("Model") != null and body != null and not body.visible, true)
		_expect_str("D-032 rebuilt get_model_path Ladybug", str(visual.call("get_model_path")), ladybug_path)
	# 静态守卫：安全加载链 + 视觉层无碰撞/动画；Pest.gd 逻辑函数无模型加载/碰撞改动
	var pest_visual_src := FileAccess.get_file_as_string("res://Scripts/view/PestVisual.gd")
	_expect_bool("D-032 PestVisual source uses ResourceLoader.exists + load + as PackedScene + instantiate", pest_visual_src.contains("ResourceLoader.exists") and pest_visual_src.contains("ResourceLoader.load") and pest_visual_src.contains("as PackedScene") and pest_visual_src.contains("instantiate()"), true)
	_expect_bool("D-032 PestVisual adds no animation/particles/collision body", not pest_visual_src.contains("AnimationPlayer") and not pest_visual_src.contains("GPUParticles3D") and not pest_visual_src.contains("CollisionShape3D") and not pest_visual_src.contains("StaticBody3D"), true)
	var pest_src := FileAccess.get_file_as_string("res://Scripts/world/Pest.gd")
	var pest_logic_region := _function_body(pest_src, "setup") + _function_body(pest_src, "_physics_process") + _function_body(pest_src, "take_damage") + _function_body(pest_src, "get_aim_plot")
	_expect_bool("D-032 Pest.gd logic functions add no model loading/collision", not pest_logic_region.contains("PestVisual") and not pest_logic_region.contains("ResourceLoader") and not pest_logic_region.contains("PackedScene") and not pest_logic_region.contains("CollisionShape"), true)
	_expect_bool("D-032 Pest.gd keeps HP/radius/height/speed source values", pest_src.contains("var hp: int = 5") and pest_src.contains("var _radius: float = 0.55") and pest_src.contains("var _height: float = 0.35") and pest_src.contains("var _speed: float = 0.8"), true)
	# 逻辑行为：真实 Pest 受击 → on_pest_killed 回调仍在（HP 5，5 伤害死亡；不依赖视觉）
	var stub := _PestPlotStub.new()
	add_child(stub)
	var victim: Node = scene.instantiate()
	add_child(victim)
	victim.call("setup", stub, Vector3(2.0, 0.0, 0.0), 0.0)
	_expect_bool("D-032 Pest.setup joins pests group and aims back to plot", victim.is_in_group("pests") and victim.call("get_aim_plot") == stub, true)
	victim.call("take_damage", 4)
	_expect_bool("D-032 Pest survives 4 damage with hp 1 and no callback", int(victim.get("hp")) == 1 and stub.killed_pests.is_empty() and not victim.is_queued_for_deletion(), true)
	victim.call("take_damage", 1)
	_expect_bool("D-032 5th damage kills Pest and calls plot.on_pest_killed", stub.killed_pests.size() == 1 and stub.killed_pests[0] == victim and victim.is_queued_for_deletion(), true)
	stub.queue_free()
	victim.queue_free()
	pest.queue_free()


## 小蘑菇：轻量拾取物（Area3D 逻辑根 + Visual，碰撞层 2，属于 mushrooms 组）
## D-018：继承 Interactable 接入 E 键交互（加入 interactables 组）；D-025：E 拾取进 5 格物品栏，提示逐字。
func _check_mushroom_contract(scene: PackedScene) -> void:
	var mushroom: Node = scene.instantiate()
	add_child(mushroom)
	_expect(mushroom is Area3D, "Mushroom.tscn 逻辑根是 Area3D")
	var visual: Node = mushroom.get_node_or_null("Visual")
	_expect(visual != null, "Mushroom.tscn 有 Visual 子节点")
	if visual != null:
		_expect(not _has_collision(visual), "Mushroom.tscn Visual 层不含碰撞体")
	_expect(mushroom.collision_layer == 2, "Mushroom.tscn 碰撞在 layer 2（实际 %d）" % mushroom.collision_layer)
	_expect(mushroom.is_in_group("mushrooms"), "Mushroom.tscn 加入 mushrooms 组")
	_expect(mushroom is Interactable, "Mushroom.tscn 继承 Interactable（E 拾取）")
	_expect(mushroom.is_in_group("interactables"), "Mushroom.tscn 加入 interactables 组")
	_expect(is_equal_approx(float(mushroom.get("interaction_range")), 2.0), "Mushroom.tscn 交互距离 2.0（实际 %.2f）" % float(mushroom.get("interaction_range")))
	_expect(not _has_blocking_body(mushroom), "Mushroom.tscn 无物理阻挡体（不阻挡移动）")
	_expect(
		str(mushroom.call("get_prompt", null)) == "按 E 拾取 蘑菇（价值 20 金）",
		"Mushroom.tscn 拾取提示逐字：按 E 拾取 蘑菇（价值 20 金）（实际 \"%s\"）" % str(mushroom.call("get_prompt", null))
	)
	# D-026：旧程序化 Stem/Cap 占位不再是正常外观；Visual 运行时加载 Mushrooms.glb（AABB 归一）
	_expect(mushroom.get_node_or_null("Visual/Stem") == null and mushroom.get_node_or_null("Visual/Cap") == null, "Mushroom.tscn 不再内置旧 Stem/Cap 占位节点")
	if visual != null:
		_expect(visual.get_node_or_null("Model") != null, "Mushroom Visual 运行时载入 Model 枢轴")
	_expect(str(mushroom.call("get_visual_mode")) == "model", "Mushroom 正常环境显示新模型（visual_mode=model）")
	_expect(str(mushroom.call("get_model_path")) == "res://Assets/Models/Items/Mushroom/Mushrooms.glb", "Mushroom 模型路径 = Mushrooms.glb")
	_expect(not bool(mushroom.call("is_visual_fallback")), "Mushroom 正常环境不走 fallback")
	var mushroom_source := FileAccess.get_file_as_string("res://Scripts/world/Mushroom.gd")
	_expect(mushroom_source.contains("_try_load_model") and mushroom_source.contains("_build_fallback_visual") and mushroom_source.contains("_attach_normalized"), "Mushroom.gd 具备模型加载/AABB 归一/程序化回退安全路径")
	_expect(not FileAccess.get_file_as_string("res://Scenes/Props/Mushroom.tscn").contains("Stem") and not FileAccess.get_file_as_string("res://Scenes/Props/Mushroom.tscn").contains("Mesh_cap"), "Mushroom.tscn 源文件已移除旧占位网格/节点")
	mushroom.queue_free()


## 核心掉落物（D-025）：E 拾取进 5 格物品栏；不再自动吸附/自动入包；根仍 Area3D（layer 2、cores 组）
func _check_core_pickup_contract(scene: PackedScene) -> void:
	var core: Node = scene.instantiate()
	add_child(core)
	_expect(core is Area3D, "CorePickup.tscn 逻辑根是 Area3D（拾取用 Area，不阻挡移动）")
	_expect(core.get_node_or_null("CollisionShape3D") is CollisionShape3D, "CorePickup.tscn 保留碰撞形状节点")
	_expect(core is Interactable, "CorePickup.tscn 继承 Interactable（E 拾取）")
	_expect(core.is_in_group("cores"), "CorePickup.tscn 保留 cores 组")
	_expect(core.is_in_group("interactables"), "CorePickup.tscn 加入 interactables 组")
	_expect(core.collision_layer == 2, "CorePickup 碰撞在 layer 2（实际 %d）" % core.collision_layer)
	_expect(is_equal_approx(float(core.get("interaction_range")), 2.0), "CorePickup 交互距离 2.0（实际 %.2f）" % float(core.get("interaction_range")))
	_expect(not _has_blocking_body(core), "CorePickup 无物理阻挡体（不阻挡玩家移动）")
	# setup(value) 语义保留 + 提示用实际价值（基础核心 150 / 强化核心 450）
	core.call("setup", 150)
	_expect(str(core.get("kind")) == "normal" and int(core.get("value")) == 150, "CorePickup setup(150) → 基础核心 value=150/kind=normal")
	_expect(
		str(core.call("get_prompt", null)) == "按 E 拾取 基础核心（价值 150 金）",
		"CorePickup 基础核心拾取提示逐字（实际 \"%s\"）" % str(core.call("get_prompt", null))
	)
	var elite: Node = scene.instantiate()
	add_child(elite)
	elite.call("setup", 450, "elite")
	_expect(str(elite.get("kind")) == "elite" and int(elite.get("value")) == 450, "CorePickup setup(450, \"elite\") 语义保留")
	_expect(
		str(elite.call("get_prompt", null)) == "按 E 拾取 强化核心（价值 450 金）",
		"CorePickup 强化核心拾取提示逐字（实际 \"%s\"）" % str(elite.call("get_prompt", null))
	)
	_expect(elite.is_in_group("cores") and elite.is_in_group("interactables"), "CorePickup 强化核心同样加入 cores/interactables 组")
	# D-026：Visual 新模型（Gem / GemGreen），旧青/橙金球只作为缺失回退；强化视觉约 1.3×
	_expect(core.get_node_or_null("Mesh") == null and core.get_node_or_null("Visual") != null, "CorePickup 场景改为 Visual 节点（旧 Mesh 占位移除）")
	_expect(str(core.call("get_visual_mode")) == "model" and str(core.call("get_model_path")) == "res://Assets/Models/Items/BaseCore/Gem.glb", "CorePickup 基础核心加载 Gem.glb")
	_expect(str(elite.call("get_visual_mode")) == "model" and str(elite.call("get_model_path")) == "res://Assets/Models/Items/EliteCore/GemGreen.glb", "CorePickup 强化核心加载 GemGreen.glb")
	_expect(not bool(core.call("is_visual_fallback")) and not bool(elite.call("is_visual_fallback")), "CorePickup 正常环境不走旧发光球回退")
	var core_script := core.get_script() as GDScript
	var core_consts: Dictionary = core_script.get_script_constant_map() if core_script != null else {}
	_expect(is_equal_approx(float(core_consts.get("ELITE_SCALE", 0.0)), 1.3), "CorePickup ELITE_SCALE=1.3（0.32→0.416，视觉约 1.3×）")
	_expect(is_equal_approx(float(core_consts.get("TARGET_SIZE_NORMAL", 0.0)) * float(core_consts.get("ELITE_SCALE", 0.0)), float(core_consts.get("TARGET_SIZE_ELITE", -1.0))), "CorePickup 强化目标尺寸 = 基础 × ELITE_SCALE")
	_expect(ResourceLoader.exists("res://Assets/Models/Items/BaseCore/Gem.glb") and ResourceLoader.exists("res://Assets/Models/Items/EliteCore/GemGreen.glb"), "CorePickup 两件新核心模型文件存在")
	# 静态守卫：删除自动吸附/自动入包（无 ATTACT/PICKUP 半径常数；_physics_process 只旋转视觉；只有 interact 才入栏/销毁）
	var source := FileAccess.get_file_as_string("res://Scripts/world/CorePickup.gd")
	_expect(source.contains("_try_load_model") and source.contains("_build_fallback_visual") and source.contains("_attach_normalized"), "CorePickup.gd 具备新模型加载/归一/旧球回退路径")
	_expect(not _function_body(source, "_apply_kind_visual").contains("material_override"), "CorePickup 新模型不强行 material_override 旧颜色")
	_expect(not source.contains("ATTRACT_RADIUS") and not source.contains("PICKUP_RADIUS"), "CorePickup.gd 已删除自动吸附常数 ATTRACT_RADIUS/PICKUP_RADIUS")
	var physics_body := _function_body(source, "_physics_process")
	_expect(
		physics_body.contains("rotation.y") and not physics_body.contains("add_item") and not physics_body.contains("global_position") and not physics_body.contains("remove_from_group") and not physics_body.contains("queue_free"),
		"CorePickup._physics_process 只保留视觉旋转（无自动吸附/自动入包/自动消失）"
	)
	var interact_body := _function_body(source, "interact")
	_expect(interact_body.contains("add_item") and interact_body.contains("queue_free"), "CorePickup.interact(E) 是唯一入栏/销毁路径")
	core.queue_free()
	elite.queue_free()


## 掉落物（D-025 新增）：Q 丢弃生成、E 拾回；根 Node3D 无碰撞不阻挡；ItemPickup 另有 item_pickups 组
func _check_item_pickup_contract(scene: PackedScene) -> void:
	_expect(ResourceLoader.exists("res://Scenes/Props/ItemPickup.tscn") and ResourceLoader.exists("res://Scripts/world/ItemPickup.gd"), "ItemPickup 场景与脚本存在")
	var pickup: Node = scene.instantiate()
	_expect(pickup is Node3D, "ItemPickup.tscn 根节点是 Node3D")
	_expect(pickup.get_class() == "Node3D", "ItemPickup.tscn 根类型为 Node3D（实际 %s）" % pickup.get_class())
	_expect(not (pickup is CollisionObject3D), "ItemPickup 场景根 Node3D 无碰撞（不是 CollisionObject3D/Area）")
	_expect(pickup.get_node_or_null("Visual") == null and pickup.get_child_count() == 0, "ItemPickup.tscn 仅根+脚本（Visual 运行时创建）")
	# 场景静态守卫：不预置任何碰撞体/物理体/瞄准辅助（AimArea 等 Area 不算物理阻挡，不在此误判）
	var scene_source := FileAccess.get_file_as_string("res://Scenes/Props/ItemPickup.tscn")
	_expect(
		not scene_source.contains("CollisionShape") and not scene_source.contains("StaticBody") and not scene_source.contains("AimArea") and not scene_source.contains("Area3D"),
		"ItemPickup.tscn 不含碰撞/物理/瞄准辅助节点（仅 Node3D 根+脚本）"
	)
	add_child(pickup)
	_expect(pickup is Interactable, "ItemPickup 继承 Interactable（E 拾取）")
	_expect(pickup.is_in_group("interactables"), "ItemPickup 加入 interactables 组")
	_expect(pickup.is_in_group("item_pickups"), "ItemPickup 加入 item_pickups 组")
	_expect(is_equal_approx(float(pickup.get("interaction_range")), 2.0), "ItemPickup 交互距离 2.0（实际 %.2f）" % float(pickup.get("interaction_range")))
	_expect(not _has_blocking_body(pickup), "ItemPickup setup 前无物理阻挡体（不阻挡移动）")
	# 提示用保存的 value/ammo（不是默认值）
	pickup.call("setup", {"item_id": "mushroom", "name": "蘑菇", "value": 20, "ammo": -1})
	_expect(pickup.get_node_or_null("Visual") != null, "ItemPickup setup 后运行时创建 Visual 子节点")
	_expect(
		str(pickup.call("get_prompt", null)) == "按 E 拾取 蘑菇（价值 20 金）",
		"ItemPickup 可价值物品提示逐字（实际 \"%s\"）" % str(pickup.call("get_prompt", null))
	)
	_expect(not _has_blocking_body(pickup), "ItemPickup setup 后无物理阻挡体（不阻挡移动）")
	pickup.call("setup", {"item_id": "pistol", "name": "手枪", "value": -1, "ammo": 4})
	_expect(
		str(pickup.call("get_prompt", null)) == "按 E 拾取 手枪",
		"ItemPickup 非价值物品提示逐字（不含价值；实际 \"%s\"）" % str(pickup.call("get_prompt", null))
	)
	# D-026：15 个 item_id 全部有非空 GLB 视觉；4 个新模型路径/符号/尺寸配置；霸主核心 value/ammo=-1
	var ip_script := pickup.get_script() as GDScript
	var ip_consts: Dictionary = ip_script.get_script_constant_map() if ip_script != null else {}
	var ip_configs: Dictionary = ip_consts.get("VISUAL_CONFIGS", {})
	_expect_int("ItemPickup VISUAL_CONFIGS has 15 items", ip_configs.size(), 15)
	var ip_new_paths := {
		"mushroom": "res://Assets/Models/Items/Mushroom/Mushrooms.glb",
		"base_core": "res://Assets/Models/Items/BaseCore/Gem.glb",
		"elite_core": "res://Assets/Models/Items/EliteCore/GemGreen.glb",
		"boss_core": "res://Assets/Models/Items/BossCore/Jewel.glb",
	}
	var ip_missing: Array[String] = []
	var ip_empty_paths: Array[String] = []
	var ip_builtin_keys: Array[String] = []
	for item_id in RunState.ITEM_NAMES.keys():
		var cfg: Dictionary = ip_configs.get(item_id, {})
		if cfg.is_empty():
			ip_missing.append(str(item_id))
			continue
		if str(cfg.get("path", "")).is_empty():
			ip_empty_paths.append(str(item_id))
		if cfg.has("builtin"):
			ip_builtin_keys.append(str(item_id))
		_expect_bool("ItemPickup model path exists for " + str(item_id), ResourceLoader.exists(str(cfg.get("path", ""))), true)
	_expect_bool("ItemPickup VISUAL_CONFIGS covers all 15 items (missing %s)" % str(ip_missing), ip_missing.is_empty(), true)
	_expect_bool("ItemPickup has no empty visual paths (empty %s)" % str(ip_empty_paths), ip_empty_paths.is_empty(), true)
	_expect_bool("ItemPickup dropped builtin config keys (found %s)" % str(ip_builtin_keys), ip_builtin_keys.is_empty(), true)
	for new_id in ip_new_paths.keys():
		var new_cfg: Dictionary = ip_configs.get(new_id, {})
		_expect_str("ItemPickup %s model path" % str(new_id), str(new_cfg.get("path", "")), str(ip_new_paths[new_id]))
		_expect_bool("ItemPickup %s symbol non-empty" % str(new_id), not str(new_cfg.get("symbol", "")).is_empty(), true)
		_expect_bool("ItemPickup %s size > 0" % str(new_id), float(new_cfg.get("size", 0.0)) > 0.0, true)
	_expect_bool("ItemPickup boss_core symbol 霸核", str((ip_configs.get("boss_core", {}) as Dictionary).get("symbol", "")) == "霸核", true)
	var ip_base_size := float((ip_configs.get("base_core", {}) as Dictionary).get("size", 0.0))
	var ip_elite_size := float((ip_configs.get("elite_core", {}) as Dictionary).get("size", 0.0))
	_expect_bool("ItemPickup elite_core visually 1.2–1.35× base_core (%.2f)" % (ip_elite_size / maxf(ip_base_size, 0.001)), ip_base_size > 0.0 and ip_elite_size / ip_base_size >= 1.2 and ip_elite_size / ip_base_size <= 1.35, true)
	pickup.call("setup", {"item_id": "boss_core", "name": "霸主核心", "value": -1, "ammo": -1})
	_expect_str("ItemPickup boss_core prompt exact", str(pickup.call("get_prompt", null)), "按 E 拾取 霸主核心")
	_expect_int("ItemPickup boss_core stores value -1", int(pickup.call("get_value")), -1)
	_expect_int("ItemPickup boss_core stores ammo -1", int(pickup.call("get_ammo")), -1)
	_expect_str("ItemPickup boss_core visual mode model", str(pickup.call("get_visual_mode")), "model")
	var boss_pickup_model := pickup.get_node_or_null("Visual/Model")
	_expect_bool("ItemPickup boss_core loads Jewel", boss_pickup_model != null and boss_pickup_model.get_child_count() > 0 and str(boss_pickup_model.get_child(0).name).contains("Jewel"), true)
	var unknown_pickup := scene.instantiate() as Node3D
	add_child(unknown_pickup)
	unknown_pickup.call("setup", {"item_id": "not_a_real_item", "name": "?", "value": -1, "ammo": -1})
	_expect_str("ItemPickup unknown item falls back safely", str(unknown_pickup.call("get_visual_mode")), "fallback")
	_expect_bool("ItemPickup unknown item is_visual_fallback", bool(unknown_pickup.call("is_visual_fallback")), true)
	unknown_pickup.queue_free()
	# 静态守卫：无自动吸附常数/逻辑；E 交互才入栏并销毁；暂停不响应；不创建碰撞/物理体
	var source := FileAccess.get_file_as_string("res://Scripts/world/ItemPickup.gd")
	_expect(not source.contains("_build_builtin") and not source.contains("_build_core_model") and not source.contains("_build_mushroom_model") and not source.contains("\"builtin\""), "ItemPickup.gd 已移除蘑菇/核心内置造型正常路径")
	_expect(not source.contains("ATTRACT_RADIUS") and not source.contains("PICKUP_RADIUS"), "ItemPickup.gd 无自动吸附常数")
	_expect(source.contains("func interact(") and _function_body(source, "interact").contains("add_item") and _function_body(source, "interact").contains("queue_free"), "ItemPickup.interact(E) 才入栏并销毁")
	_expect(_function_body(source, "interact").contains("paused"), "ItemPickup.interact 在暂停时不响应")
	var pickup_process := _function_body(source, "_process")
	_expect(
		pickup_process.contains("rotation.y") and not pickup_process.contains("add_item") and not pickup_process.contains("queue_free") and not pickup_process.contains("remove_from_group"),
		"ItemPickup._process 只旋转视觉（无自动吸附/自动拾取/自动消失）"
	)
	_expect(not source.contains("CollisionShape3D") and not source.contains("StaticBody3D"), "ItemPickup.gd 不创建碰撞体/物理阻挡")
	var ready_body := _function_body(source, "_ready")
	_expect(ready_body.contains("add_to_group(ITEM_PICKUP_GROUP)"), "ItemPickup._ready 加入 item_pickups 组")
	pickup.queue_free()


## 自动售货机（D-027：ShopTerminal 接入 Vending Machine 模型）：
## Interactable 逻辑根 + Visual 运行时模型（AABB 高度归一到 2.0m/底部 y=0/朝向出生点）+ 原 Body/Shape 碰撞不变；
## 模型缺失时回退旧黄色长方体；E 仍打开 shop_panel。
func _check_shop_terminal_contract(scene: PackedScene) -> void:
	_expect(ResourceLoader.exists("res://Scenes/Props/ShopTerminal.tscn") and ResourceLoader.exists("res://Scripts/world/ShopTerminal.gd"), "ShopTerminal 场景与脚本存在")
	var shop: Node = scene.instantiate()
	add_child(shop)
	_expect(shop is Interactable, "ShopTerminal 继承 Interactable（E 交互）")
	_expect(shop.is_in_group("interactables"), "ShopTerminal 加入 interactables 组")
	_expect_str(
		"ShopTerminal prompt exact",
		str(shop.call("get_prompt", null)),
		"自动售货机：按 E 打开（购买种子/武器/补给）"
	)
	var visual := shop.get_node_or_null("Visual") as Node3D
	_expect(visual != null, "ShopTerminal.tscn 有 Visual 子节点")
	_expect(visual != null and not _has_collision(visual), "ShopTerminal Visual 层不含碰撞体")
	_expect(shop.get_node_or_null("Visual/Model") != null, "ShopTerminal 正常环境加载 Visual/Model")
	_expect(shop.get_node_or_null("Visual/FallbackBox") == null, "ShopTerminal 正常环境不显示 FallbackBox")
	# 旧占位 Mesh/BoxMesh 已从场景移除；碰撞 Body/Shape 保持原位/原尺寸
	var scene_source := FileAccess.get_file_as_string("res://Scenes/Props/ShopTerminal.tscn")
	_expect(scene_source.contains('name="Visual"') and not scene_source.contains('name="Mesh"') and not scene_source.contains("BoxMesh"), "ShopTerminal.tscn 移除旧 Mesh/BoxMesh 并保留 Visual")
	var body := shop.get_node_or_null("Body") as StaticBody3D
	var shape := shop.get_node_or_null("Body/Shape") as CollisionShape3D
	_expect(body != null and shape != null, "ShopTerminal 保留 Body/Shape 碰撞")
	var box := shape.shape as BoxShape3D if shape != null else null
	_expect(box != null, "ShopTerminal Shape 为 BoxShape3D")
	if box != null:
		_expect(box.size.is_equal_approx(Vector3(0.8, 2.0, 0.4)), "ShopTerminal 碰撞尺寸保持 0.8×2.0×0.4（实际 %s）" % str(box.size))
	if shape != null:
		_expect(shape.position.is_equal_approx(Vector3(0, 1, 0)), "ShopTerminal 碰撞中心保持 y=1")
	_expect(_has_blocking_body(shop), "ShopTerminal 仍是物理阻挡体（Body/Shape）")
	# D-027 模型/常量/归一/朝向
	var constants: Dictionary = {}
	var script := shop.get_script() as GDScript
	if script != null:
		constants = script.get_script_constant_map()
	_expect_str("ShopTerminal MODEL_PATH constant", str(constants.get("MODEL_PATH", "")), "res://Assets/Models/Props/VendingMachine/VendingMachine.glb")
	_expect(absf(float(constants.get("TARGET_HEIGHT", 0.0)) - 2.0) < 0.001, "ShopTerminal TARGET_HEIGHT=2.0")
	_expect(absf(float(constants.get("MODEL_YAW_DEGREES", 999.0)) - 180.0) < 0.01, "ShopTerminal MODEL_YAW_DEGREES=180（背面朝飞船、正面朝 -Z，与玩家初始朝向一致，D-028）")
	_expect_bool("ShopTerminal model file exists", ResourceLoader.exists("res://Assets/Models/Props/VendingMachine/VendingMachine.glb"), true)
	_expect_str("ShopTerminal visual mode model", str(shop.call("get_visual_mode")), "model")
	_expect_str("ShopTerminal loaded model path", str(shop.call("get_model_path")), "res://Assets/Models/Props/VendingMachine/VendingMachine.glb")
	_expect_bool("ShopTerminal is_visual_fallback false", bool(shop.call("is_visual_fallback")), false)
	var model := shop.get_node_or_null("Visual/Model") as Node3D
	_expect(model != null and model.get_child_count() > 0, "ShopTerminal Visual/Model 已实例化模型内容")
	var model_content: Node3D = null
	if model != null and model.get_child_count() > 0:
		model_content = model.get_child(0) as Node3D
	_expect(model_content != null and absf(model_content.rotation_degrees.y - 180.0) < 0.01, "ShopTerminal 模型内容实际朝向 180°（背面朝飞船、正面朝 -Z，D-028）")
	var model_aabb := _world_mesh_aabb(shop)
	_expect(absf(model_aabb.size.y - 2.0) < 0.03, "ShopTerminal 模型 AABB 高度≈2.0m（实际 %.3f）" % model_aabb.size.y)
	_expect(absf(model_aabb.position.y) < 0.03, "ShopTerminal 模型底部贴地 y≈0（实际 %.3f）" % model_aabb.position.y)
	var model_center := model_aabb.position + model_aabb.size * 0.5
	_expect(absf(model_center.x) < 0.05 and absf(model_center.z) < 0.05, "ShopTerminal 模型水平居中原点（实际 x=%.3f z=%.3f）" % [model_center.x, model_center.z])
	_expect(model_aabb.size.x > 1.30 and model_aabb.size.x < 1.40 and model_aabb.size.z > 0.63 and model_aabb.size.z < 0.73, "ShopTerminal 归一后水平包围盒合理（%.3f × %.3f，含 180° 朝向投影）" % [model_aabb.size.x, model_aabb.size.z])
	_expect(shop.find_children("*", "MeshInstance3D", true, false).size() >= 2, "ShopTerminal Vending Machine 含机身与玻璃网格")
	# 模型缺失 → 旧黄盒回退（安全，不报错），再重建恢复模型
	shop.call("_build_visual", "res://Assets/Models/Props/VendingMachine/__d027_missing__.glb")
	_expect_str("ShopTerminal missing model falls back", str(shop.call("get_visual_mode")), "fallback")
	_expect_bool("ShopTerminal fallback flag true", bool(shop.call("is_visual_fallback")), true)
	_expect_str("ShopTerminal fallback loaded path empty", str(shop.call("get_model_path")), "")
	var fallback := shop.get_node_or_null("Visual/FallbackBox") as MeshInstance3D
	_expect(fallback != null and fallback.mesh is BoxMesh, "ShopTerminal 模型缺失时构建 FallbackBox")
	if fallback != null and fallback.mesh is BoxMesh:
		var fallback_mesh := fallback.mesh as BoxMesh
		_expect(fallback_mesh.size.is_equal_approx(Vector3(0.8, 2.0, 0.4)), "ShopTerminal 回退黄盒尺寸 0.8×2.0×0.4")
		_expect(fallback.position.is_equal_approx(Vector3(0, 1, 0)), "ShopTerminal 回退黄盒中心 y=1")
	_expect(visual != null and not _has_collision(visual), "ShopTerminal 回退视觉不含碰撞体")
	shop.call("_build_visual")
	_expect_str("ShopTerminal rebuild model after fallback", str(shop.call("get_visual_mode")), "model")
	var source := FileAccess.get_file_as_string("res://Scripts/world/ShopTerminal.gd")
	_expect(source.contains("_try_load_model") and source.contains("_attach_normalized") and source.contains("_build_fallback_visual"), "ShopTerminal.gd 具备模型加载/AABB 归一/回退安全路径")
	_expect(source.contains("ResourceLoader.exists") and source.contains("ResourceLoader.load") and source.contains("instantiate()"), "ShopTerminal.gd 运行时安全加载模型（exists/load/instantiate）")
	_expect(_function_body(source, "interact").contains("shop_panel"), "ShopTerminal.interact 仍打开 shop_panel")
	shop.queue_free()


## NPC 阿豆（D-021；D-023 改为气泡阶段对话；D-025：F = 直接交付当前选中物品，旧交付面板/deliver() 全删）：
## Interactable 逻辑根 + 交互组 + E 气泡对话 / F 直接交付（secondary_interact）+
## 碰撞 layer 1 + 头顶「!」+ 气泡锚点 BubbleAnchor + 视觉模型
func _check_guide_contract(scene: PackedScene) -> void:
	var guide: Node = scene.instantiate()
	add_child(guide)
	_expect(guide is Interactable, "GuideNPC.tscn 继承 Interactable（E 交互）")
	_expect(guide.is_in_group("interactables"), "GuideNPC.tscn 加入 interactables 组")
	_expect(float(guide.get("interaction_range")) >= 2.5, "GuideNPC.tscn 交互距离约 2.8m")
	_expect(is_equal_approx(float(guide.get("interaction_range")), 2.8), "GuideNPC 交互距离 2.8m（F 交付距离口径不变）")
	var prompt := str(guide.call("get_prompt", null))
	_expect(prompt.contains("按 E") and prompt.contains("按 F 交付选中物品"), "GuideNPC 提示含按 E 与「按 F 交付选中物品」")
	_expect(prompt == "按 E 与阿豆对话 · 按 F 交付选中物品", "GuideNPC 默认提示逐字（实际 \"%s\"）" % prompt)
	_expect(guide.has_method("secondary_interact"), "GuideNPC 提供 F 直接交付 secondary_interact()")
	_expect(not guide.has_method("deliver"), "GuideNPC 旧交付面板入口 deliver() 已删除")
	_expect(not guide.has_method("open_deliver"), "GuideNPC 旧 open_deliver() 已删除")
	# D-025：提示常量逐字（F 直接交付选中物品）；不再有交付面板
	var guide_script := guide.get_script() as GDScript
	var guide_consts: Dictionary = guide_script.get_script_constant_map() if guide_script != null else {}
	_expect(str(guide_consts.get("PROMPT_NORMAL", "")) == "按 E 与%s对话 · 按 F 交付选中物品", "GuideNPC.PROMPT_NORMAL 逐字：按 E 与%s对话 · 按 F 交付选中物品")
	_expect(str(guide_consts.get("PROMPT_CONTINUE", "")) == "按 E 继续 · 按 F 交付选中物品", "GuideNPC.PROMPT_CONTINUE 逐字：按 E 继续 · 按 F 交付选中物品")
	_expect(str(guide_consts.get("PROMPT_SETTLE", "")) == "按 E 结算 · 按 F 交付选中物品", "GuideNPC.PROMPT_SETTLE 逐字：按 E 结算 · 按 F 交付选中物品")
	_expect(str(guide_consts.get("DELIVER_NOT_DELIVERABLE_TOAST", "")) == "%s 不能交给阿豆（可交付：基础核心、强化核心、蘑菇、胡萝卜、南瓜、霸主核心）", "GuideNPC 不可交付列表含霸主核心（D-026）")
	_expect(str(guide_consts.get("RESULT_PANEL_MISSING_TOAST", "")) == "结算面板未加载（场景缺少 ResultPanel）", "GuideNPC 结算面板缺失 toast 逐字")
	_expect(str(guide_consts.get("BOSS_CORE_ID", "")) == "boss_core", "GuideNPC 霸主核心分支常量 boss_core")
	# D-025 静态守卫：无 InventoryPanel/旧交付面板引用；阻挡面板只认 shop_panel/result_panel；组 0→1 由蘑菇交付信号驱动
	var guide_source := FileAccess.get_file_as_string("res://Scripts/world/GuideNPC.gd")
	_expect(not guide_source.contains("InventoryPanel") and not guide_source.contains("inventory_panel"), "GuideNPC.gd 不再引用 InventoryPanel/inventory_panel")
	_expect(not guide_source.contains("open_deliver") and not guide_source.contains("func deliver("), "GuideNPC.gd 不再有旧交付面板入口 open_deliver()/deliver()")
	_expect(guide_source.contains("mushroom_delivered"), "GuideNPC 组 0→1 自动显示监听 RunState.mushroom_delivered")
	var secondary_body := _function_body(guide_source, "secondary_interact")
	_expect(secondary_body.contains("RunState.get_selected_item_id() == BOSS_CORE_ID") and secondary_body.contains("RunState.remove_item_at") and secondary_body.contains("RunState.mark_guide_group_seen(4)") and secondary_body.contains("result_panel.call(\"open\")"), "GuideNPC.secondary_interact 含霸主核心交付→结算分支")
	_expect(secondary_body.find("RunState.get_selected_item_id() == BOSS_CORE_ID") < secondary_body.find("RunState.deliver_selected_item()"), "GuideNPC 霸主核心分支先于金币交付判断")
	_expect(secondary_body.find("RESULT_PANEL_MISSING_TOAST") < secondary_body.find("RunState.remove_item_at"), "GuideNPC ResultPanel 缺失时先 toast、不消耗核心")
	_expect(_function_body(guide_source, "interact").contains("RunState.boss_result_shown") and _function_body(guide_source, "_current_hint").contains("RunState.boss_result_shown"), "GuideNPC E 开结算与组 4 提示均以 boss_result_shown 为闸门")
	var blocking_body := _function_body(guide_source, "_blocking_panel_open")
	_expect(
		blocking_body.contains("shop_panel") and blocking_body.contains("result_panel") and not blocking_body.contains("inventory"),
		"GuideNPC._blocking_panel_open 只检查 shop_panel/result_panel（不再有 inventory 阻挡）"
	)
	_expect(FileAccess.get_file_as_string("res://Scenes/Props/GuideNPC.tscn").contains("按 F 交付选中物品"), "GuideNPC.tscn prompt_text 含「按 F 交付选中物品」")
	_expect(guide.get_node_or_null("Marker") != null, "GuideNPC 有头顶「!」标记 Marker")
	# D-023：气泡锚点（头顶约 2.3m）+ 气泡范围/自动首显配置 + 只读测试接口
	var anchor := guide.get_node_or_null("BubbleAnchor")
	_expect(anchor is Node3D, "GuideNPC 有气泡锚点 BubbleAnchor（Node3D）")
	if anchor is Node3D:
		_expect(absf((anchor as Node3D).position.y - 2.3) <= 0.11, "GuideNPC BubbleAnchor 高度约 2.3m（实际 %.2f）" % (anchor as Node3D).position.y)
	_expect(float(guide.get("bubble_visible_range")) >= 3.4, "GuideNPC 气泡可见范围约 3.6m（≥ interaction_range + 0.8）")
	_expect(absf(float(guide.get("auto_open_delay")) - 0.75) <= 0.06, "GuideNPC 自动首显延迟约 0.75s")
	_expect(not bool(guide.get("allow_headless_auto_open")), "GuideNPC headless 默认不自动冒泡（allow_headless_auto_open=false）")
	for method_name in ["is_bubble_visible", "is_marker_visible", "has_unread_guide_content", "refresh_state"]:
		_expect(guide.has_method(method_name), "GuideNPC 提供只读/调试接口 " + method_name + "()")
	var collision := guide.get_node_or_null("Collision")
	_expect(collision is StaticBody3D and collision.collision_layer == 1, "GuideNPC 碰撞在 layer 1（StaticBody3D）")
	var visual := guide.get_node_or_null("Visual")
	_expect(visual != null and not _has_collision(visual), "GuideNPC Visual 层不含碰撞体")
	_expect(
		visual != null and visual.get_node_or_null("Model") != null and visual.get_node("Model").get_child_count() > 0,
		"GuideNPC Visual 已加载/回退模型"
	)
	guide.queue_free()


## D-023：阿豆 2D 头顶气泡 SpeechBubble —— 非实体 UI 守卫。
## 根 CanvasLayer（低于 HUD）；只含 3 个 Label（名字标/正文/提示），无按钮/输入控件；全部 mouse_filter=IGNORE；
## 不属实体组、不参与三层实体契约；不加入已废弃的 dialogue_panel 组；显示/隐藏不暂停游戏。
func _check_speech_bubble_contract(scene: PackedScene) -> void:
	var bubble: Node = scene.instantiate()
	add_child(bubble)
	_expect(bubble is CanvasLayer, "SpeechBubble.tscn 根节点是 CanvasLayer（UI 层，非 Node3D 实体）")
	_expect(bubble.is_in_group("speech_bubble"), "SpeechBubble 加入 speech_bubble 组")
	_expect(bubble.process_mode == Node.PROCESS_MODE_ALWAYS, "SpeechBubble process_mode=ALWAYS（暂停时也可安全隐藏）")
	_expect(not bool(bubble.visible), "SpeechBubble 默认隐藏")

	# 非实体：不属任何实体组；场景内无 3D/物理/碰撞节点
	var entity_groups := ["interactables", "plots", "boss_plots", "monsters", "boss", "cores", "mushrooms", "item_pickups", "pests", "guide_npc", "player"]
	var entity_group_hits: Array[String] = []
	for group_name in entity_groups:
		if bubble.is_in_group(group_name):
			entity_group_hits.append(group_name)
	_expect(entity_group_hits.is_empty(), "SpeechBubble 不属实体组（命中：%s）" % str(entity_group_hits))
	_expect(not bubble.is_in_group("dialogue_panel"), "SpeechBubble 不在 dialogue_panel 组（旧对话面板已删除）")
	_expect(not FileAccess.file_exists("res://Scenes/UI/DialoguePanel.tscn"), "旧 DialoguePanel.tscn 已删除（不再有 dialogue_panel 组来源）")
	_expect(not FileAccess.file_exists("res://Scripts/ui/DialoguePanel.gd"), "旧 DialoguePanel.gd 已删除")

	# 纯展示控件守卫：只允许 Label/容器/面板；无按钮/输入框/3D/碰撞；恰好 3 个 Label；鼠标全部穿透
	var allowed_control_classes := [
		"Label", "Control", "Panel", "PanelContainer", "VBoxContainer", "HBoxContainer",
		"MarginContainer", "CenterContainer",
	]
	var label_texts: Array[String] = []
	var forbidden_nodes: Array[String] = []
	var non_ignore_controls: Array[String] = []
	var stack: Array[Node] = [bubble]
	while not stack.is_empty():
		var node: Node = stack.pop_back()
		for child in node.get_children():
			stack.append(child)
		if node is Node3D or node is CollisionObject3D or node is CollisionShape3D or node is CollisionPolygon3D:
			forbidden_nodes.append("%s(%s)" % [node.name, node.get_class()])
			continue
		if node is Control:
			var control := node as Control
			if node is BaseButton or not allowed_control_classes.has(node.get_class()):
				forbidden_nodes.append("%s(%s)" % [node.name, node.get_class()])
			if control.mouse_filter != Control.MOUSE_FILTER_IGNORE:
				non_ignore_controls.append(str(node.name))
			if node is Label:
				label_texts.append((node as Label).text)
	_expect(forbidden_nodes.is_empty(), "SpeechBubble 只含纯展示控件（无按钮/输入/3D/碰撞）：%s" % str(forbidden_nodes))
	_expect(label_texts.size() == 3, "SpeechBubble 恰好 3 个 Label（名字标/正文/提示），实际 %d" % label_texts.size())
	_expect(non_ignore_controls.is_empty(), "SpeechBubble 全部 Control mouse_filter=IGNORE：%s" % str(non_ignore_controls))

	# 画布层：低于 HUD，保证气泡不遮 HUD 交互提示
	var hud_scene := load("res://Scenes/UI/HUD.tscn") as PackedScene
	var hud_layer := 10
	if hud_scene != null:
		var hud_node := hud_scene.instantiate()
		if hud_node is CanvasLayer:
			hud_layer = (hud_node as CanvasLayer).layer
		hud_node.free()
	_expect(bubble.layer < hud_layer, "SpeechBubble 画布层低于 HUD（%d < %d）" % [bubble.layer, hud_layer])

	# 公开 API 与安全默认：不暂停、不改鼠标；headless/无相机时内层内容安全隐藏
	for method_name in ["show_bubble", "hide_bubble", "is_open", "get_speaker_text", "get_body_text", "get_hint_text", "is_projected_visible"]:
		_expect(bubble.has_method(method_name), "SpeechBubble 提供 API " + method_name + "()")
	_expect(not bool(bubble.call("is_open")), "SpeechBubble 初始 is_open()=false")
	_expect(str(bubble.call("get_speaker_text")) == "阿豆", "SpeechBubble 名字标默认「阿豆」")
	_expect(str(bubble.call("get_hint_text")).contains("按 E"), "SpeechBubble 默认提示含「按 E」")
	_expect(str(bubble.call("get_body_text")).is_empty(), "SpeechBubble 默认正文为空")
	_expect(not bool(bubble.call("is_projected_visible")), "SpeechBubble headless/无相机时内层隐藏（is_projected_visible=false）")

	var paused_before := get_tree().paused
	bubble.call("show_bubble", "阿豆", "测试正文", "按 E 继续 ▸", null)
	_expect(bool(bubble.call("is_open")), "SpeechBubble show_bubble 后 is_open()=true")
	_expect(str(bubble.call("get_body_text")) == "测试正文", "SpeechBubble show_bubble 正文即时更新")
	_expect(str(bubble.call("get_hint_text")) == "按 E 继续 ▸", "SpeechBubble show_bubble 提示即时更新")
	_expect(not bool(bubble.call("is_projected_visible")), "SpeechBubble 无相机/headless 时不投影（内层内容隐藏）")
	_expect(get_tree().paused == paused_before, "SpeechBubble 显示不暂停游戏")
	bubble.call("hide_bubble")
	_expect(not bool(bubble.call("is_open")), "SpeechBubble hide_bubble 后 is_open()=false")
	_expect(not bool(bubble.call("is_projected_visible")), "SpeechBubble hide_bubble 后内层隐藏")
	bubble.queue_free()


## D-025：Tab 物品栏/交付面板整体删除 —— InventoryPanel 场景/脚本不存在；Level01 不再实例化它；无 autoload。
func _check_inventory_panel_removed() -> void:
	_expect(not FileAccess.file_exists("res://Scenes/UI/InventoryPanel.tscn"), "旧 Scenes/UI/InventoryPanel.tscn 已删除")
	_expect(not FileAccess.file_exists("res://Scripts/ui/InventoryPanel.gd"), "旧 Scripts/ui/InventoryPanel.gd 已删除")
	_expect(not FileAccess.file_exists("res://Scripts/ui/InventoryPanel.gd.uid"), "旧 InventoryPanel.gd.uid 已删除")
	_expect(not ProjectSettings.has_setting("autoload/InventoryPanel"), "project.godot 无 InventoryPanel autoload")
	var level_source := FileAccess.get_file_as_string("res://Scenes/World/Level01.tscn")
	_expect(
		not level_source.contains("InventoryPanel") and not level_source.contains("inventory_panel"),
		"Level01.tscn 不再实例化/引用 InventoryPanel"
	)
	# 世界/玩家侧重构后不得再引用 InventoryPanel 或旧交付面板（HUD/商店由 UI owner 测试覆盖）
	for path in ["res://Scripts/world/GuideNPC.gd", "res://Scripts/world/Plot.gd", "res://Scripts/world/BossPlot.gd", "res://Scripts/player/PlayerTool.gd", "res://Scripts/player/InteractionComponent.gd"]:
		if not FileAccess.file_exists(path):
			continue
		var source := FileAccess.get_file_as_string(path)
		_expect(
			not source.contains("InventoryPanel") and not source.contains("inventory_panel") and not source.contains("open_deliver"),
			path.get_file() + " 不再引用 InventoryPanel/open_deliver"
		)


## D-020 视觉朝向守卫：逻辑根 -Z 为正面；各模型正面须经包装层转到 -Z（不改模型文件/逻辑）。
## 4 向 yaw 探针实测：Pistol 枪口=局部 +X；CarrotCharacter 脸=局部 +X；Pumpkin 脸=局部 +Z。
func _check_visual_orientation() -> void:
	# 1) 手枪 viewmodel：枪口局部 +X → yaw +90 指向 -Z（-90 会让枪口朝向玩家）
	var vm_script := load("res://Scripts/player/ViewModel.gd") as GDScript
	var constants: Dictionary = vm_script.get_script_constant_map() if vm_script != null else {}
	var tool_models: Dictionary = constants.get("TOOL_MODELS", {})
	var pistol: Dictionary = tool_models.get("pistol", {})
	_expect(is_equal_approx(float(pistol.get("yaw", 0.0)), 90.0), "ViewModel 手枪 yaw=+90（枪口朝前，D-020）")

	# 2) 萝卜怪：CarrotCharacter 脸在局部 +X → MonsterVisual 的 Model 包装层 yaw +90
	var monster := MONSTER_SCENE.instantiate()
	add_child(monster)
	var monster_model := monster.get_node_or_null("Visual/Model") as Node3D
	_expect(
		monster_model != null and absf(monster_model.rotation_degrees.y - 90.0) < 0.01,
		"MonsterVisual Model yaw=+90（萝卜怪面向玩家，D-020）"
	)
	monster.queue_free()

	# 3) BOSS 霸主南瓜：Pumpkin 脸在局部 +Z → BossVisual.model_yaw_degrees=180（逻辑根 -Z 朝向玩家）
	var boss := BOSS_SCENE.instantiate()
	add_child(boss)
	var boss_visual := boss.get_node_or_null("Visual")
	var boss_yaw := float(boss_visual.get("model_yaw_degrees")) if boss_visual != null else -1.0
	_expect(is_equal_approx(boss_yaw, 180.0), "BossVisual model_yaw=180（霸主南瓜表情对准玩家，D-020）")
	boss.queue_free()


## D-026：ViewModel 扩展到全部 15 个 item_id（模型路径/朝向/缩放/位置配置 + 实际切换 + 纯视觉守卫）；
## ItemIcon3D 15 配置与 HUD boss_core 3D 图标接线。
func _check_d026_contracts() -> void:
	var vm_script := load("res://Scripts/player/ViewModel.gd") as GDScript
	var vm_consts: Dictionary = vm_script.get_script_constant_map() if vm_script != null else {}
	var models: Dictionary = vm_consts.get("TOOL_MODELS", {})
	var expected_paths := {
		"pitchfork": "res://Assets/Models/Weapons/Pitchfork/Pitchfork.glb",
		"watering_can": "res://Assets/Models/Weapons/WateringCan/WaterCan.glb",
		"pistol": "res://Assets/Models/Weapons/Pistol/Pistol.glb",
		"rifle": "res://Assets/Models/Weapons/AssaultRifle/Assault_Rifle.glb",
		"carrot_seed": "res://Assets/Models/Crops/Carrot/Carrot.glb",
		"pumpkin_seed": "res://Assets/Models/Crops/Pumpkin/Pumpkin.glb",
		"boss_seed": "res://Assets/Models/Boss/Pumpkin/Pumpkin.glb",
		"carrot": "res://Assets/Models/Crops/Carrot/Carrot.glb",
		"pumpkin": "res://Assets/Models/Crops/Pumpkin/Pumpkin.glb",
		"mushroom": "res://Assets/Models/Items/Mushroom/Mushrooms.glb",
		"base_core": "res://Assets/Models/Items/BaseCore/Gem.glb",
		"elite_core": "res://Assets/Models/Items/EliteCore/GemGreen.glb",
		"boss_core": "res://Assets/Models/Items/BossCore/Jewel.glb",
		"fertilizer": "res://Assets/Models/Items/Fertilizer/FertilizerBag.glb",
		"medkit": "res://Assets/Models/Items/Medkit/FirstAidKit.glb",
	}
	_expect_int("ViewModel TOOL_MODELS has 15 item ids", models.size(), 15)
	var vm_missing: Array[String] = []
	for item_id in RunState.ITEM_NAMES.keys():
		var cfg: Dictionary = models.get(item_id, {})
		if cfg.is_empty():
			vm_missing.append(str(item_id))
			continue
		_expect_str("ViewModel %s model path" % str(item_id), str(cfg.get("path", "")), str(expected_paths.get(item_id, "?")))
		_expect_bool("ViewModel %s model file exists" % str(item_id), ResourceLoader.exists(str(cfg.get("path", ""))), true)
		if RunState.TOOL_ITEM_IDS.has(item_id):
			_expect_bool("ViewModel tool %s keeps recoil key" % str(item_id), cfg.has("recoil") and cfg.has("scale"), true)
		else:
			for field in ["scale", "normalize", "yaw", "pitch", "roll", "center", "target_center", "offset", "recoil"]:
				_expect_bool("ViewModel non-tool %s has field %s" % [str(item_id), str(field)], cfg.has(field), true)
			_expect_bool("ViewModel non-tool %s uses center placement" % str(item_id), bool(cfg.get("center", false)), true)
			_expect_bool("ViewModel non-tool %s recoil=false" % str(item_id), bool(cfg.get("recoil", true)), false)
			_expect_bool("ViewModel non-tool %s normalize target > 0" % str(item_id), float(cfg.get("normalize", 0.0)) > 0.0, true)
	_expect_bool("ViewModel TOOL_MODELS covers all 15 items (missing %s)" % str(vm_missing), vm_missing.is_empty(), true)
	var vm_source := FileAccess.get_file_as_string("res://Scripts/player/ViewModel.gd")
	_expect_bool("ViewModel is read-only pure visual", vm_source.contains("RunState.get_selected_item_id()") and not vm_source.contains("RunState.add_item") and not vm_source.contains("RunState.remove_item") and not vm_source.contains("RunState.select_slot") and not vm_source.contains("RunState.deliver_selected_item") and not vm_source.contains("RunState.buy_item") and not vm_source.contains("tool_used.emit"), true)

	# 实际切换：每个 item_id 都显示对应模型；挂点下同时只有 1 个模型；空槽/未知隐藏
	var player := PLAYER_SCENE.instantiate() as Node3D
	add_child(player)
	var vm: Node = player.get_node("Head/Camera3D/ViewModel")
	var mount: Node = vm.get_node("Mount")
	var switch_failures: Array[String] = []
	for item_id in RunState.ITEM_NAMES.keys():
		RunState.reset_run()
		RunState.add_item(str(item_id))
		RunState.select_slot(0)
		vm.call("_process", 0.0)
		var shown_model := vm.call("get_displayed_model") as Node3D
		var cfg: Dictionary = models.get(str(item_id), {})
		var shows_ok := str(vm.call("get_current_item_id")) == str(item_id) and bool(vm.call("is_model_visible")) and shown_model != null and shown_model.get_parent() == mount and mount.get_child_count() == 1 and shown_model.find_children("*", "MeshInstance3D", true, false).size() > 0 and bool(vm.call("is_recoil_enabled")) == bool(cfg.get("recoil", false))
		if not shows_ok:
			switch_failures.append(str(item_id))
	_expect_bool("ViewModel displays exactly one model for all 15 item ids (failed: %s)" % str(switch_failures), switch_failures.is_empty(), true)
	RunState.reset_run()
	vm.call("_process", 0.0)
	_expect_bool("ViewModel hides on empty selection", vm.call("get_displayed_model") == null and mount.get_child_count() == 0 and not bool(vm.call("is_model_visible")), true)
	vm.call("_switch_tool", "not_a_real_item")
	_expect_bool("ViewModel hides on unknown item", vm.call("get_displayed_model") == null and mount.get_child_count() == 0 and not bool(vm.call("is_model_visible")), true)
	_expect_bool("ViewModel unknown config empty", (vm.call("get_config", "not_a_real_item") as Dictionary).is_empty(), true)
	player.queue_free()

	# ItemIcon3D 15 配置：4 个新模型路径/符号，全部非空路径存在
	var icon_script := load("res://Scripts/ui/ItemIcon3D.gd") as GDScript
	var icon_consts: Dictionary = icon_script.get_script_constant_map() if icon_script != null else {}
	var icon_configs: Dictionary = icon_consts.get("ITEM_CONFIGS", {})
	_expect_int("ItemIcon3D ITEM_CONFIGS has 15 item ids", icon_configs.size(), 15)
	var icon_missing: Array[String] = []
	for new_id in ["mushroom", "base_core", "elite_core", "boss_core"]:
		var cfg: Dictionary = icon_configs.get(new_id, {})
		if cfg.is_empty() or str(cfg.get("path", "")) != str(expected_paths[new_id]):
			icon_missing.append(str(new_id))
		_expect_bool("ItemIcon3D %s path exists" % str(new_id), ResourceLoader.exists(str(cfg.get("path", ""))), true)
	_expect_bool("ItemIcon3D brand-new 4 model paths match expected (bad: %s)" % str(icon_missing), icon_missing.is_empty(), true)
	_expect_bool("ItemIcon3D mushroom/base_core/elite_core/boss_core symbols preserved", str((icon_configs.get("mushroom", {}) as Dictionary).get("symbol", "")) == "菇" and str((icon_configs.get("base_core", {}) as Dictionary).get("symbol", "")) == "核" and str((icon_configs.get("elite_core", {}) as Dictionary).get("symbol", "")) == "强" and str((icon_configs.get("boss_core", {}) as Dictionary).get("symbol", "")) == "霸核", true)

	# HUD 接线：layer 10 + 5 槽 + 霸主核心 3D 图标（Jewel，不 fallback）
	var hud := HUD_SCENE.instantiate() as CanvasLayer
	add_child(hud)
	RunState.reset_run()
	_expect_bool("HUD layer 10 preserved", hud.layer == 10, true)
	_expect_bool("HUD 5 slot panels preserved", hud.get_node_or_null("Root/ItemBar/ItemSlot1") != null and hud.get_node_or_null("Root/ItemBar/ItemSlot5") != null, true)
	_expect_int("HUD add boss_core slot 0", RunState.add_item("boss_core"), 0)
	var boss_icon := hud.get_node_or_null("Root/ItemBar/ItemSlot1/Icon")
	_expect_bool("HUD creates 3D boss_core icon", boss_icon != null, true)
	if boss_icon != null:
		_expect_str("HUD boss_core icon item id", str(boss_icon.call("get_item_id")), "boss_core")
		_expect_bool("HUD boss_core icon not fallback", bool(boss_icon.call("is_fallback")), false)
		_expect_str("HUD boss_core icon model path", str(boss_icon.call("get_model_path")), "res://Assets/Models/Items/BossCore/Jewel.glb")
		_expect_int("HUD boss_core icon one SubViewport", boss_icon.find_children("*", "SubViewport", true, false).size(), 1)
	_expect_int("HUD one boss_core icon uses exactly one SubViewport", hud.find_children("*", "SubViewport", true, false).size(), 1)
	hud.queue_free()
	RunState.reset_run()


func _has_collision(node: Node) -> bool:
	if node == null:
		return false
	if node is CollisionShape3D or node is CollisionPolygon3D or node is CollisionObject3D:
		return true
	for child in node.get_children():
		if _has_collision(child):
			return true
	return false


## 仅物理阻挡体（StaticBody3D/RigidBody3D/CharacterBody3D）算“阻挡移动”；
## Area3D（拾取用 Area、瞄准辅助 AimArea 等）不算物理阻挡 —— 检查“非阻挡”时不要误判。
func _has_blocking_body(node: Node) -> bool:
	if node == null:
		return false
	if node is StaticBody3D or node is RigidBody3D or node is CharacterBody3D:
		return true
	for child in node.get_children():
		if _has_blocking_body(child):
			return true
	return false


## 统计子树中所有 MeshInstance3D 的世界空间合并 AABB（含节点变换；用于验证模型归一/贴地/居中）。
func _world_mesh_aabb(root: Node3D) -> AABB:
	var min_v := Vector3(INF, INF, INF)
	var max_v := Vector3(-INF, -INF, -INF)
	var found := false
	var stack: Array = [root]
	while not stack.is_empty():
		var node: Node = stack.pop_back()
		if node is MeshInstance3D:
			var mi := node as MeshInstance3D
			if mi.mesh != null:
				var box: AABB = mi.global_transform * mi.get_aabb()
				min_v = Vector3(minf(min_v.x, box.position.x), minf(min_v.y, box.position.y), minf(min_v.z, box.position.z))
				max_v = Vector3(maxf(max_v.x, box.end.x), maxf(max_v.y, box.end.y), maxf(max_v.z, box.end.z))
				found = true
		for child in node.get_children():
			stack.append(child)
	if not found:
		return AABB()
	return AABB(min_v, max_v - min_v)


## 截取 GDScript 源码中某个顶层函数的函数体（直到下一个顶层 func 之前），供静态契约守卫使用。
func _function_body(source: String, func_name: String) -> String:
	var body := ""
	var inside := false
	for line in source.split("\n"):
		if line.begins_with("func "):
			inside = line.begins_with("func %s(" % func_name)
			continue
		if inside:
			body += line + "\n"
	return body


func _expect(condition: bool, label: String) -> void:
	if not condition:
		_failed = true
	print("[arch_layers_test] %s %s" % ["OK  " if condition else "FAIL", label])


func _expect_bool(label: String, actual: bool, expected: bool) -> void:
	_expect(actual == expected, "%s: %s (expected %s)" % [label, str(actual), str(expected)])


func _expect_int(label: String, actual: int, expected: int) -> void:
	_expect(actual == expected, "%s: %d (expected %d)" % [label, actual, expected])


func _expect_str(label: String, actual: String, expected: String) -> void:
	_expect(actual == expected, "%s: %s (expected %s)" % [label, actual, expected])


func _expect_float(label: String, actual: float, expected: float, tolerance: float) -> void:
	_expect(absf(actual - expected) <= tolerance, "%s: %.5f (expected %.5f ± %.5f)" % [label, actual, expected, tolerance])


# ================================================================ D-029 M5 游戏外壳 / 设置 / 音频 / 启动契约

func _check_d029_ui_contracts() -> void:
	var project_text := FileAccess.get_file_as_string("res://project.godot")
	_expect_bool("D-029 project main scene is MainMenu", project_text.contains("run/main_scene=\"res://Scenes/UI/MainMenu.tscn\""), true)
	_expect_bool("D-029 project registers GameSettings autoload", project_text.contains("GameSettings=\"*res://Scripts/autoload/GameSettings.gd\""), true)
	_expect_bool("D-029 GameSettings autoload exists", get_node_or_null("/root/GameSettings") != null, true)

	# ---- MainMenu ----
	var main_menu: Node = MAIN_MENU_SCENE.instantiate()
	add_child(main_menu)
	_expect_bool("D-029 MainMenu is CanvasLayer", main_menu is CanvasLayer, true)
	if main_menu is CanvasLayer:
		_expect_int("D-029 MainMenu layer 40", (main_menu as CanvasLayer).layer, 40)
	_expect_bool("D-029 MainMenu group main_menu", main_menu.is_in_group("main_menu"), true)
	_expect_str("D-029 MainMenu title exact", _node_text_at(main_menu, "Root/Title"), "Sow Melons, Reap Beans!")
	var main_buttons := {
		"StartButton": "开始游戏",
		"SettingsButton": "设置",
		"ControlsButton": "操作说明",
		"CreditsButton": "制作名单",
		"QuitButton": "退出游戏",
	}
	for button_name in main_buttons.keys():
		_expect_str("D-029 MainMenu %s text" % str(button_name), _node_text_at(main_menu, "Root/Buttons/" + str(button_name)), str(main_buttons[button_name]))
	var main_connections := {
		"StartButton": "start_game",
		"SettingsButton": "open_settings",
		"ControlsButton": "open_controls",
		"CreditsButton": "open_credits",
		"QuitButton": "quit_game",
	}
	for button_name in main_connections.keys():
		_expect_bool("D-029 MainMenu %s connected" % str(button_name), _button_connected(main_menu, str(button_name), str(main_connections[button_name])), true)
	for panel_name in ["SettingsPanel", "ControlsPanel", "CreditsPanel"]:
		var subpanel := main_menu.get_node_or_null("Root/" + panel_name)
		_expect_bool("D-029 MainMenu %s exists" % panel_name, subpanel != null, true)
		_expect_bool("D-029 MainMenu %s hidden initially" % panel_name, subpanel != null and not subpanel.visible, true)
	var main_src := FileAccess.get_file_as_string("res://Scripts/ui/MainMenu.gd")
	_expect_bool("D-029 MainMenu start resets run", main_src.contains("RunState.reset_run()"), true)
	_expect_bool("D-029 MainMenu start unpauses", main_src.contains("get_tree().paused = false"), true)
	_expect_bool("D-029 MainMenu start targets Level01", main_src.contains("res://Scenes/World/Level01.tscn"), true)
	_expect_bool("D-029 MainMenu auto-skip guarded by current_scene==self", main_src.contains("get_tree().current_scene == self") and main_src.contains("should_skip_menu"), true)
	_expect_bool("D-029 MainMenu ESC closes subpanels via handled guard", main_src.contains("_handle_escape_pressed") and main_src.contains("is_subpanel_open"), true)
	remove_child(main_menu)
	main_menu.free()

	# ---- PauseMenu ----
	var pause_menu: Node = PAUSE_MENU_SCENE.instantiate()
	add_child(pause_menu)
	_expect_bool("D-029 PauseMenu is CanvasLayer", pause_menu is CanvasLayer, true)
	if pause_menu is CanvasLayer:
		_expect_int("D-029 PauseMenu layer 40", (pause_menu as CanvasLayer).layer, 40)
	_expect_bool("D-029 PauseMenu group pause_menu", pause_menu.is_in_group("pause_menu"), true)
	_expect_int("D-029 PauseMenu process_mode ALWAYS", pause_menu.process_mode, Node.PROCESS_MODE_ALWAYS)
	_expect_bool("D-029 PauseMenu initially hidden", not pause_menu.visible, true)
	_expect_str("D-029 PauseMenu title exact", _node_text_at(pause_menu, "Root/Title"), "已暂停")
	_expect_str("D-029 PauseMenu hint exact", _node_text_at(pause_menu, "Root/Hint"), "按 ESC 继续")
	var pause_buttons := {
		"ResumeButton": "继续游戏",
		"SettingsButton": "设置",
		"ControlsButton": "操作说明",
		"CreditsButton": "制作名单",
		"MainMenuButton": "返回主菜单",
		"QuitButton": "退出游戏",
	}
	for button_name in pause_buttons.keys():
		_expect_str("D-029 PauseMenu %s text" % str(button_name), _node_text_at(pause_menu, "Root/Buttons/" + str(button_name)), str(pause_buttons[button_name]))
	var pause_connections := {
		"ResumeButton": "close",
		"SettingsButton": "open_settings",
		"ControlsButton": "open_controls",
		"CreditsButton": "open_credits",
		"MainMenuButton": "return_to_main_menu",
		"QuitButton": "quit_game",
	}
	for button_name in pause_connections.keys():
		_expect_bool("D-029 PauseMenu %s connected" % str(button_name), _button_connected(pause_menu, str(button_name), str(pause_connections[button_name])), true)
	for panel_name in ["SettingsPanel", "ControlsPanel", "CreditsPanel"]:
		var subpanel := pause_menu.get_node_or_null("Root/" + panel_name)
		_expect_bool("D-029 PauseMenu %s exists" % panel_name, subpanel != null, true)
		_expect_bool("D-029 PauseMenu %s hidden initially" % panel_name, subpanel != null and not subpanel.visible, true)
	var pause_src := FileAccess.get_file_as_string("res://Scripts/ui/PauseMenu.gd")
	_expect_bool("D-029 PauseMenu return-to-main-menu resets run and targets MainMenu", pause_src.contains("RunState.reset_run()") and pause_src.contains("res://Scenes/UI/MainMenu.tscn"), true)
	_expect_bool("D-029 PauseMenu ESC priority checks shop_panel/result_panel", pause_src.contains("shop_panel") and pause_src.contains("result_panel") and pause_src.contains("get_tree().paused"), true)
	remove_child(pause_menu)
	pause_menu.free()

	# ---- Shared panels ----
	var settings_panel: Node = SETTINGS_PANEL_SCENE.instantiate()
	add_child(settings_panel)
	_expect_bool("D-029 SettingsPanel is Control", settings_panel is Control, true)
	_expect_bool("D-029 SettingsPanel hidden initially", not settings_panel.visible, true)
	_expect_bool("D-029 SettingsPanel mouse_filter STOP", settings_panel is Control and (settings_panel as Control).mouse_filter == Control.MOUSE_FILTER_STOP, true)
	_expect_str("D-029 SettingsPanel title", _find_text(settings_panel, "Title"), "设置")
	for node_name in ["Title", "MasterSlider", "MasterValue", "MusicSlider", "MusicValue", "SfxSlider", "SfxValue", "FullscreenToggle", "ResetButton", "BackButton"]:
		_expect_bool("D-029 SettingsPanel has %s" % node_name, settings_panel.find_child(node_name, true, false) != null, true)
	_expect_str("D-029 SettingsPanel FullscreenToggle text", _find_text(settings_panel, "FullscreenToggle"), "全屏")
	_expect_str("D-029 SettingsPanel ResetButton text", _find_text(settings_panel, "ResetButton"), "恢复默认")
	_expect_str("D-029 SettingsPanel BackButton text", _find_text(settings_panel, "BackButton"), "返回")
	for slider_name in ["MasterSlider", "MusicSlider", "SfxSlider"]:
		var slider := settings_panel.find_child(slider_name, true, false) as HSlider
		_expect_bool("D-029 %s range 0..100 step 1" % slider_name, slider != null and is_equal_approx(slider.min_value, 0.0) and is_equal_approx(slider.max_value, 100.0) and is_equal_approx(slider.step, 1.0), true)
	_expect_bool("D-029 SettingsPanel BackButton connected close", _button_connected(settings_panel, "BackButton", "close"), true)
	remove_child(settings_panel)
	settings_panel.free()

	var controls_panel: Node = CONTROLS_PANEL_SCENE.instantiate()
	add_child(controls_panel)
	_expect_bool("D-029 ControlsPanel is Control", controls_panel is Control, true)
	_expect_bool("D-029 ControlsPanel hidden initially", not controls_panel.visible, true)
	_expect_bool("D-029 ControlsPanel mouse_filter STOP", controls_panel is Control and (controls_panel as Control).mouse_filter == Control.MOUSE_FILTER_STOP, true)
	_expect_str("D-029 ControlsPanel title", _find_text(controls_panel, "Title"), "操作说明")
	for node_name in ["Title", "ControlsText", "BackButton"]:
		_expect_bool("D-029 ControlsPanel has %s" % node_name, controls_panel.find_child(node_name, true, false) != null, true)
	_expect_str("D-029 ControlsPanel BackButton text", _find_text(controls_panel, "BackButton"), "返回")
	_expect_bool("D-029 ControlsPanel BackButton connected close", _button_connected(controls_panel, "BackButton", "close"), true)
	remove_child(controls_panel)
	controls_panel.free()

	var credits_panel: Node = CREDITS_PANEL_SCENE.instantiate()
	add_child(credits_panel)
	_expect_bool("D-029 CreditsPanel is Control", credits_panel is Control, true)
	_expect_bool("D-029 CreditsPanel hidden initially", not credits_panel.visible, true)
	_expect_bool("D-029 CreditsPanel mouse_filter STOP", credits_panel is Control and (credits_panel as Control).mouse_filter == Control.MOUSE_FILTER_STOP, true)
	_expect_str("D-029 CreditsPanel title", _find_text(credits_panel, "Title"), "制作名单")
	for node_name in ["Title", "CreditsText", "BackButton"]:
		_expect_bool("D-029 CreditsPanel has %s" % node_name, credits_panel.find_child(node_name, true, false) != null, true)
	_expect_str("D-029 CreditsPanel BackButton text", _find_text(credits_panel, "BackButton"), "返回")
	_expect_bool("D-029 CreditsPanel BackButton connected close", _button_connected(credits_panel, "BackButton", "close"), true)
	var credits_text := _find_text(credits_panel, "CreditsText")
	var required_credits := _required_credits_from_credits_md()
	_expect_int("D-029/D-030/D-032 CREDITS.md required attribution count", required_credits.size(), 20)
	for index in range(required_credits.size()):
		_expect_bool("D-029/D-030/D-032 CreditsText contains required attribution %d" % (index + 1), credits_text.contains(required_credits[index]), true)
	remove_child(credits_panel)
	credits_panel.free()

	# ---- Existing UI layers unchanged ----
	var layers := {
		"res://Scenes/UI/HUD.tscn": 10,
		"res://Scenes/UI/ShopPanel.tscn": 20,
		"res://Scenes/UI/ResultPanel.tscn": 30,
		"res://Scenes/UI/SpeechBubble.tscn": 9,
	}
	for scene_path in layers.keys():
		var scene_source := FileAccess.get_file_as_string(str(scene_path))
		_expect_bool("D-029 %s keeps layer %d" % [str(scene_path), int(layers[scene_path])], scene_source.contains("layer = %d" % int(layers[scene_path])), true)

	var level_source := FileAccess.get_file_as_string("res://Scenes/World/Level01.tscn")
	_expect_bool("D-029 Level01.tscn instances PauseMenu", level_source.contains("res://Scenes/UI/PauseMenu.tscn") and level_source.contains("[node name=\"PauseMenu\" parent=\".\" instance=ExtResource"), true)

	# ---- PlayerController / DevTools / dev.ps1 ----
	var player_source := FileAccess.get_file_as_string("res://Scripts/player/PlayerController.gd")
	_expect_bool("D-029 PlayerController drops temporary ESC mouse toggle", not player_source.contains("is_action_pressed(\"ui_cancel\")") and not player_source.contains("临时开发用"), true)
	var devtools := get_node_or_null("/root/DevTools")
	_expect_bool("D-029 DevTools exposes new menu APIs", devtools != null and devtools.has_method("is_shot_mode") and devtools.has_method("should_skip_menu"), true)
	var devtools_source := FileAccess.get_file_as_string("res://Scripts/autoload/DevTools.gd")
	for marker in ["func is_shot_mode(", "func should_skip_menu(", "const KEEP_MENU_ARG := \"--keep-menu\"", "const OPEN_MENU_ARG := \"--open-menu=\"", "--keep-menu", "--open-menu=", "_has_dev_overrides", "_try_apply_pending_overrides", "_open_pause_menu_panel", "_frame_count == 8", "scene.is_in_group(\"main_menu\")"]:
		_expect_bool("D-029 DevTools source contains " + marker, devtools_source.contains(marker), true)
	var dev_ps1 := FileAccess.get_file_as_string("res://tools/dev.ps1")
	for marker in ["[switch]$KeepMenu", "[string]$OpenMenu", ".PARAMETER KeepMenu", ".PARAMETER OpenMenu", "--keep-menu", "--open-menu=", "-KeepMenu:$KeepMenu", "-OpenMenu $OpenMenu"]:
		_expect_bool("D-029 dev.ps1 exposes " + marker, dev_ps1.contains(marker), true)


func _check_d029_audio_settings_contracts() -> void:
	_expect_bool("D-029 default_bus_layout.tres exists", FileAccess.file_exists("res://default_bus_layout.tres"), true)
	_expect_int("D-029 audio bus count", AudioServer.get_bus_count(), 3)
	_expect_str("D-029 bus 0 Master", str(AudioServer.get_bus_name(0)), "Master")
	_expect_str("D-029 bus 1 Music", str(AudioServer.get_bus_name(1)), "Music")
	_expect_str("D-029 bus 2 SFX", str(AudioServer.get_bus_name(2)), "SFX")
	_expect_str("D-029 Music send Master", str(AudioServer.get_bus_send(1)), "Master")
	_expect_str("D-029 SFX send Master", str(AudioServer.get_bus_send(2)), "Master")

	var sfx := get_node_or_null("/root/Sfx")
	_expect_bool("D-029 Sfx autoload exists", sfx != null, true)
	if sfx != null:
		var players: Array = sfx.get("_players")
		_expect_int("D-029 Sfx player pool count", players.size(), 6)
		var all_on_sfx := true
		for player in players:
			if player == null or not (player is AudioStreamPlayer) or (player as AudioStreamPlayer).bus != "SFX":
				all_on_sfx = false
		_expect_bool("D-029 Sfx players all routed to SFX", all_on_sfx, true)
		for placeholder_var in ["_shot", "_hurt", "_recycle", "_kill"]:
			_expect_bool("D-029 placeholder Sfx loaded: " + placeholder_var, sfx.get(placeholder_var) != null, true)

	var game_settings := get_node_or_null("/root/GameSettings")
	_expect_bool("D-029 GameSettings autoload exists", game_settings != null, true)
	if game_settings != null:
		var api_ok := true
		for method_name in ["get_volume_linear", "set_volume_linear", "get_fullscreen", "set_fullscreen", "reset_to_defaults", "load_settings", "save_settings"]:
			if not game_settings.has_method(method_name):
				api_ok = false
		_expect_bool("D-029 GameSettings fixed API present", api_ok, true)
		game_settings.call("reset_to_defaults")
		_expect_float("D-029 default Master 1.0", float(game_settings.call("get_volume_linear", "Master")), 1.0, 0.0001)
		_expect_float("D-029 default Music 1.0", float(game_settings.call("get_volume_linear", "Music")), 1.0, 0.0001)
		_expect_float("D-029 default SFX 1.0", float(game_settings.call("get_volume_linear", "SFX")), 1.0, 0.0001)
		_expect_bool("D-029 default fullscreen false", bool(game_settings.call("get_fullscreen")), false)
		game_settings.call("set_volume_linear", "Master", 0.5)
		game_settings.call("set_volume_linear", "Music", -1.0)
		game_settings.call("set_volume_linear", "SFX", 2.0)
		_expect_float("D-029 Master 0.5 stored", float(game_settings.call("get_volume_linear", "Master")), 0.5, 0.0001)
		_expect_float("D-029 Master bus dB matches", AudioServer.get_bus_volume_db(0), linear_to_db(0.5), 0.001)
		_expect_float("D-029 Music -1 clamped to 0", float(game_settings.call("get_volume_linear", "Music")), 0.0, 0.0001)
		_expect_float("D-029 Music bus 0 uses safe clamp", AudioServer.get_bus_volume_db(1), linear_to_db(0.0001), 0.001)
		_expect_float("D-029 SFX 2 clamped to 1", float(game_settings.call("get_volume_linear", "SFX")), 1.0, 0.0001)
		_expect_float("D-029 SFX bus dB 0", AudioServer.get_bus_volume_db(2), 0.0, 0.001)
		_expect_bool("D-029 settings file saved", FileAccess.file_exists("user://settings.cfg"), true)
		var config := ConfigFile.new()
		_expect_bool("D-029 settings file readable", config.load("user://settings.cfg") == OK, true)
		_expect_float("D-029 settings file master", float(config.get_value("audio", "master", -1.0)), 0.5, 0.0001)
		_expect_float("D-029 settings file music", float(config.get_value("audio", "music", -9.0)), 0.0, 0.0001)
		_expect_float("D-029 settings file sfx", float(config.get_value("audio", "sfx", -9.0)), 1.0, 0.0001)
		game_settings.call("set_fullscreen", true)
		_expect_bool("D-029 fullscreen preference true", bool(game_settings.call("get_fullscreen")), true)
		game_settings.call("set_fullscreen", false)
		_expect_bool("D-029 fullscreen preference false", bool(game_settings.call("get_fullscreen")), false)
		game_settings.call("reset_to_defaults")
		_expect_float("D-029 reset Master 1.0", float(game_settings.call("get_volume_linear", "Master")), 1.0, 0.0001)
		_expect_float("D-029 reset Music 1.0", float(game_settings.call("get_volume_linear", "Music")), 1.0, 0.0001)
		_expect_float("D-029 reset SFX 1.0", float(game_settings.call("get_volume_linear", "SFX")), 1.0, 0.0001)
		_expect_bool("D-029 reset fullscreen false", bool(game_settings.call("get_fullscreen")), false)
		_expect_float("D-029 reset Master bus dB 0", AudioServer.get_bus_volume_db(0), 0.0, 0.001)
		var removed := DirAccess.remove_absolute(ProjectSettings.globalize_path("user://settings.cfg"))
		_expect_bool("D-029 test settings file cleaned", removed == OK and not FileAccess.file_exists("user://settings.cfg"), true)


func _node_text_at(scope: Node, path: String) -> String:
	var node := scope.get_node_or_null(path)
	if node is Label or node is Button:
		return str(node.get("text"))
	return ""


func _find_text(scope: Node, node_name: String) -> String:
	var node := scope.find_child(node_name, true, false)
	if node is Label or node is Button:
		return str(node.get("text"))
	return ""


func _button_connected(scope: Node, button_name: String, method_name: String) -> bool:
	var button := scope.find_child(button_name, true, false) as Button
	return button != null and button.pressed.is_connected(Callable(scope, method_name))


func _required_credits_from_credits_md() -> Array[String]:
	var entries: Array[String] = []
	var in_section := false
	var text := FileAccess.get_file_as_string("res://Assets/Licenses/CREDITS.md")
	for raw_line in text.split("\n"):
		var line := raw_line.strip_edges()
		if line.begins_with("## 必须展示的署名"):
			in_section = true
			continue
		if not in_section:
			continue
		if line.begins_with("## "):
			break
		if not line.begins_with(">"):
			continue
		var content := line.substr(1).strip_edges()
		if content.is_empty():
			continue
		if content.begins_with("https://") and not entries.is_empty() and entries[entries.size() - 1].ends_with("—"):
			entries[entries.size() - 1] = entries[entries.size() - 1] + "\n" + content
		else:
			entries.append(content)
	return entries

# ================================================================ D-030 Boss 招式重做 / 地刺 Antler / HUD BossWarning / 许可契约

func _check_d030_boss_contract() -> void:
	var boss_src := FileAccess.get_file_as_string("res://Scripts/world/Boss.gd")
	var visual_src := FileAccess.get_file_as_string("res://Scripts/view/BossVisual.gd")
	var monster_src := FileAccess.get_file_as_string("res://Scripts/world/Monster.gd")
	var devtools_src := FileAccess.get_file_as_string("res://Scripts/autoload/DevTools.gd")
	var boss_script: GDScript = load("res://Scripts/world/Boss.gd") as GDScript
	var boss_consts: Dictionary = boss_script.get_script_constant_map()
	var antler_attribution := "Antler by Poly by Google [CC-BY] (https://creativecommons.org/licenses/by/3.0/) via Poly Pizza (https://poly.pizza/m/bZJwq9J1glX)"

	# ---- VisualController 新事件 ----
	var controller_script: GDScript = load("res://Scripts/view/VisualController.gd") as GDScript
	var event_signals: Array = controller_script.get_script_constant_map().get("EVENT_SIGNALS", [])
	_expect_bool("D-030 VisualController EVENT_SIGNALS includes spikes_telegraph", event_signals.has(&"spikes_telegraph"), true)
	_expect_bool("D-030 VisualController EVENT_SIGNALS includes spikes_emerged", event_signals.has(&"spikes_emerged"), true)
	_expect_bool("D-030 VisualController keeps telegraph_requested/telegraph_cleared", event_signals.has(&"telegraph_requested") and event_signals.has(&"telegraph_cleared"), true)

	# ---- Boss 逻辑常量 / 信号 / 方法 ----
	var boss: Node = BOSS_SCENE.instantiate()
	add_child(boss)
	_expect_bool("D-030 Boss exposes spikes_telegraph signal", boss.has_signal("spikes_telegraph"), true)
	_expect_bool("D-030 Boss exposes spikes_emerged signal", boss.has_signal("spikes_emerged"), true)
	for method_name in ["_spike_damage", "_floor_height_at", "_quake_damage", "_enter_phase_two", "_summon_phase_two_elites", "debug_enter_phase_two", "debug_show_telegraph", "get_state_name", "get_spike_points", "get_pending_attack"]:
		_expect_bool("D-030 Boss method exists: " + method_name, boss.has_method(method_name), true)
	_expect_bool("D-030 Boss state list includes SHIFT", boss_src.contains("[\"CHASE\", \"TELEGRAPH\", \"ACTIVE\", \"EXPOSED\", \"SHIFT\"]"), true)

	var p1: Array = boss_consts.get("ATTACKS_P1", [])
	var p2: Array = boss_consts.get("ATTACKS_P2", [])
	_expect_bool("D-030 ATTACKS_P1 = [charge, spikes]", p1.size() == 2 and str(p1[0]) == "charge" and str(p1[1]) == "spikes" and not p1.has("slam"), true)
	_expect_bool("D-030 ATTACKS_P2 = [spikes, spores, quake]", p2.size() == 3 and str(p2[0]) == "spikes" and str(p2[1]) == "spores" and str(p2[2]) == "quake", true)
	var telegraph: Dictionary = boss_consts.get("TELEGRAPH_TIME", {})
	_expect_bool("D-030 TELEGRAPH_TIME = charge 1.0 / spikes 0.8 / spores 0.8 / quake 3.0 (no slam)", telegraph.size() == 4 and absf(float(telegraph.get("charge", -1.0)) - 1.0) <= 0.0001 and absf(float(telegraph.get("spikes", -1.0)) - 0.8) <= 0.0001 and absf(float(telegraph.get("spores", -1.0)) - 0.8) <= 0.0001 and absf(float(telegraph.get("quake", -1.0)) - 3.0) <= 0.0001 and not telegraph.has("slam"), true)
	var active_time: Dictionary = boss_consts.get("ACTIVE_TIME", {})
	_expect_bool("D-030 ACTIVE_TIME = charge 0.7 / spikes 0.1 / spores 0.1 / quake 0.1 (no slam)", active_time.size() == 4 and absf(float(active_time.get("charge", -1.0)) - 0.7) <= 0.0001 and absf(float(active_time.get("spikes", -1.0)) - 0.1) <= 0.0001 and absf(float(active_time.get("spores", -1.0)) - 0.1) <= 0.0001 and absf(float(active_time.get("quake", -1.0)) - 0.1) <= 0.0001 and not active_time.has("slam"), true)
	_expect_float("D-030 PHASE_SHIFT_TIME 1.0", float(boss_consts.get("PHASE_SHIFT_TIME", -1.0)), 1.0, 0.0001)
	_expect_float("D-030 QUAKE_JUMP_HEIGHT 4.0", float(boss_consts.get("QUAKE_JUMP_HEIGHT", -1.0)), 4.0, 0.0001)
	_expect_int("D-030 QUAKE_DAMAGE 50", int(boss_consts.get("QUAKE_DAMAGE", -1)), 50)
	_expect_str("D-030 QUAKE_WARNING_TEXT exact", str(boss_consts.get("QUAKE_WARNING_TEXT", "")), "霸主南瓜高高跃起 —— 登上高台躲避震地！")
	_expect_str("D-030 PHASE_TWO_TOAST exact", str(boss_consts.get("PHASE_TWO_TOAST", "")), "霸主南瓜进入二阶段：召唤强化萝卜怪 + 地刺 + 孢子弹幕 + 震地！")
	_expect_int("D-030 MAX_HP kept 3000", int(boss_consts.get("MAX_HP", -1)), 3000)
	_expect_int("D-030 EXPOSED_DAMAGE_MULTIPLIER kept 3", int(boss_consts.get("EXPOSED_DAMAGE_MULTIPLIER", -1)), 3)
	_expect_float("D-030 PHASE_TWO_RATIO kept 0.5", float(boss_consts.get("PHASE_TWO_RATIO", -1.0)), 0.5, 0.0001)
	_expect_float("D-030 CHASE_TIME kept 1.2", float(boss_consts.get("CHASE_TIME", -1.0)), 1.2, 0.0001)
	_expect_float("D-030 PHASE_ONE_EXPOSE kept 3.0", float(boss_consts.get("PHASE_ONE_EXPOSE", -1.0)), 3.0, 0.0001)
	_expect_float("D-030 PHASE_TWO_EXPOSE kept 1.8", float(boss_consts.get("PHASE_TWO_EXPOSE", -1.0)), 1.8, 0.0001)
	_expect_float("D-030 SPEED kept 1.6", float(boss_consts.get("SPEED", -1.0)), 1.6, 0.0001)
	_expect_float("D-030 CHARGE_SPEED kept 15.0", float(boss_consts.get("CHARGE_SPEED", -1.0)), 15.0, 0.0001)
	_expect_float("D-030 CHARGE_RANGE_HIT kept 2.4", float(boss_consts.get("CHARGE_RANGE_HIT", -1.0)), 2.4, 0.0001)
	var offsets: Array = boss_consts.get("SPIKE_OFFSETS", [])
	_expect_bool("D-030 SPIKE_OFFSETS = (0,0,0)/(1.3,0,0.6)/(-0.9,0,1.2)", offsets.size() == 3 and (offsets[0] as Vector3).is_equal_approx(Vector3(0, 0, 0)) and (offsets[1] as Vector3).is_equal_approx(Vector3(1.3, 0, 0.6)) and (offsets[2] as Vector3).is_equal_approx(Vector3(-0.9, 0, 1.2)), true)
	_expect_float("D-030 SPIKE_HIT_RADIUS 1.2", float(boss_consts.get("SPIKE_HIT_RADIUS", -1.0)), 1.2, 0.0001)
	_expect_int("D-030 SPIKE_DAMAGE 15", int(boss_consts.get("SPIKE_DAMAGE", -1)), 15)
	_expect_float("D-030 SPIKE_SURFACE_TOLERANCE 0.25", float(boss_consts.get("SPIKE_SURFACE_TOLERANCE", -1.0)), 0.25, 0.0001)
	_expect_float("D-030 QUAKE_SAFE_HEIGHT = 1.5 - 0.05", float(boss_consts.get("QUAKE_SAFE_HEIGHT", -1.0)), 1.45, 0.0001)
	_expect_str("D-030 PHASE_TWO_MONSTER_KIND elite", str(boss_consts.get("PHASE_TWO_MONSTER_KIND", "")), "carrot_monster_elite")
	_expect_int("D-030 PHASE_TWO_MONSTER_HP 200", int(boss_consts.get("PHASE_TWO_MONSTER_HP", -1)), 200)

	# ---- Boss 源码契约 ----
	_expect_bool("D-030 Boss.gd source drops slam", not boss_src.contains("\"slam\"") and not boss_src.contains("_slam_damage"), true)
	var begin_telegraph := _function_body(boss_src, "_begin_telegraph")
	_expect_bool("D-030 _begin_telegraph emits spikes_telegraph(points)", begin_telegraph.contains("spikes_telegraph.emit(_spike_points)"), true)
	_expect_bool("D-030 _begin_telegraph shows HUD warning for spikes/quake", begin_telegraph.contains("_show_hud_warning(SPIKE_WARNING_TEXT, float(TELEGRAPH_TIME[\"spikes\"]))") and begin_telegraph.contains("_show_hud_warning(QUAKE_WARNING_TEXT, float(TELEGRAPH_TIME[\"quake\"]))"), true)
	_expect_bool("D-030 _begin_telegraph clears old HUD warning first", begin_telegraph.find("_clear_hud_warning()") < begin_telegraph.find("_show_hud_warning("), true)
	_expect_bool("D-030 _begin_telegraph records quake ground y", begin_telegraph.contains("_quake_ground_y = global_position.y"), true)
	var begin_active := _function_body(boss_src, "_begin_active")
	_expect_bool("D-030 _begin_active dispatches spikes/spores/quake and no slam", not begin_active.contains("slam") and begin_active.contains("\"spikes\"") and begin_active.contains("\"spores\"") and begin_active.contains("\"quake\""), true)
	_expect_bool("D-030 _begin_active restores quake ground y", begin_active.contains("global_position.y = _quake_ground_y"), true)
	var spike_damage := _function_body(boss_src, "_spike_damage")
	_expect_bool("D-030 _spike_damage emits spikes_emerged(points)", spike_damage.contains("spikes_emerged.emit(_spike_points)"), true)
	_expect_bool("D-030 _spike_damage uses SPIKE_HIT_RADIUS + SPIKE_SURFACE_TOLERANCE + SPIKE_DAMAGE", spike_damage.contains("SPIKE_HIT_RADIUS") and spike_damage.contains("SPIKE_SURFACE_TOLERANCE") and spike_damage.contains("SPIKE_DAMAGE"), true)
	_expect_bool("D-030 _spike_damage drops old jump immunity (airborne_height)", not spike_damage.contains("airborne_height"), true)
	_expect_bool("D-030 _spike_damage uses _floor_height_at(player) not player y", spike_damage.contains("_floor_height_at(_player.global_position.x, _player.global_position.z)") and not spike_damage.contains("_player.global_position.y"), true)
	var floor_fn := _function_body(boss_src, "_floor_height_at")
	_expect_bool("D-030 _floor_height_at raycast mask 1 / no areas / fallback 0.0", floor_fn.contains("collision_mask = 1") and floor_fn.contains("collide_with_areas = false") and floor_fn.contains("return 0.0") and floor_fn.contains("intersect_ray"), true)
	var excludes_fn := _function_body(boss_src, "_floor_ray_excludes")
	_expect_bool("D-030 floor ray excludes boss/player/monsters", excludes_fn.contains("get_rid()") and excludes_fn.contains("\"monsters\"") and excludes_fn.contains("_player"), true)
	var quake_damage_fn := _function_body(boss_src, "_quake_damage")
	_expect_bool("D-030 _quake_damage requires is_on_floor + QUAKE_SAFE_HEIGHT", quake_damage_fn.contains("is_on_floor") and quake_damage_fn.contains("QUAKE_SAFE_HEIGHT") and quake_damage_fn.contains("_floor_height_at"), true)
	_expect_bool("D-030 _quake_damage calls take_damage(QUAKE_DAMAGE, Vector3.ZERO)", quake_damage_fn.contains("take_damage") and quake_damage_fn.contains("QUAKE_DAMAGE") and quake_damage_fn.contains("Vector3.ZERO"), true)
	_expect_bool("D-030 Boss.gd never touches player invulnerability (_invulnerable)", not boss_src.contains("_invulnerable"), true)
	var jump_fn := _function_body(boss_src, "_quake_jump_height")
	_expect_bool("D-030 quake jump rises to QUAKE_JUMP_HEIGHT and falls back to 0", jump_fn.contains("QUAKE_JUMP_HEIGHT") and jump_fn.contains("QUAKE_RISE_TIME") and jump_fn.contains("QUAKE_HANG_END_TIME"), true)
	var take_damage_fn := _function_body(boss_src, "take_damage")
	_expect_bool("D-030 take_damage dies before phase transition on lethal hit", take_damage_fn.find("_die()") >= 0 and take_damage_fn.find("_enter_phase_two()") >= 0 and take_damage_fn.find("_die()") < take_damage_fn.find("_enter_phase_two()") and take_damage_fn.find("if hp <= 0:") < take_damage_fn.find("_die()"), true)
	var phase_two_fn := _function_body(boss_src, "_enter_phase_two")
	_expect_bool("D-030 _enter_phase_two resets attack index/pending/spike points", phase_two_fn.contains("_attack_index = 0") and phase_two_fn.contains("_pending = \"\"") and phase_two_fn.contains("_spike_points.clear()"), true)
	_expect_bool("D-030 _enter_phase_two enters SHIFT with PHASE_SHIFT_TIME", phase_two_fn.contains("State.SHIFT") and phase_two_fn.contains("PHASE_SHIFT_TIME"), true)
	_expect_bool("D-030 _enter_phase_two cleans telegraphs/HUD warning/exposure", phase_two_fn.contains("telegraph_cleared.emit()") and phase_two_fn.contains("_clear_hud_warning()") and phase_two_fn.contains("exposed_changed.emit(false)"), true)
	_expect_bool("D-030 _enter_phase_two summons elites + shows new toast", phase_two_fn.contains("_summon_phase_two_elites()") and phase_two_fn.contains("PHASE_TWO_TOAST"), true)
	var summon_fn := _function_body(boss_src, "_summon_phase_two_elites")
	_expect_bool("D-030 elite summon guarded once (_summoned_phase_two)", summon_fn.find("_summoned_phase_two") >= 0 and summon_fn.find("if _summoned_phase_two:") >= 0, true)
	_expect_bool("D-030 elite summon uses PHASE_TWO_MONSTER_KIND + PHASE_TWO_MONSTER_HP + no plot", summon_fn.contains("PHASE_TWO_MONSTER_KIND") and summon_fn.contains("PHASE_TWO_MONSTER_HP") and summon_fn.contains("null)"), true)
	var die_fn := _function_body(boss_src, "_die")
	_expect_bool("D-030 _die clears telegraphs and HUD warning", die_fn.contains("telegraph_cleared.emit()") and die_fn.contains("_clear_hud_warning()"), true)
	_expect_bool("D-030 Boss HUD warning helpers guard has_method", boss_src.contains("has_method(\"show_boss_warning\")") and boss_src.contains("has_method(\"clear_boss_warning\")"), true)
	var spawn_spores_fn := _function_body(boss_src, "_spawn_spores")
	_expect_bool("D-030 _spawn_spores keeps 5 spores and (index-2)*0.09 spread", spawn_spores_fn.contains("range(5)") and spawn_spores_fn.contains("(index - 2) * 0.09"), true)
	_expect_bool("D-030 BossSpike helper present (_compute_spike_points)", _function_body(boss_src, "_compute_spike_points").contains("_floor_height_at(x, z)"), true)

	# ---- BossVisual 契约 ----
	var visual := boss.get_node_or_null("Visual")
	_expect_bool("D-030 BossVisual found", visual != null, true)
	if visual != null:
		_expect_bool("D-030 BossVisual has on_spikes_telegraph", visual.has_method("on_spikes_telegraph"), true)
		_expect_bool("D-030 BossVisual has on_spikes_emerged", visual.has_method("on_spikes_emerged"), true)
		for method_name in ["_spawn_antler", "_try_load_antler", "_get_antler_scene", "_show_quake_warning", "_show_spore_fan"]:
			_expect_bool("D-030 BossVisual method exists: " + method_name, visual.has_method(method_name), true)
		var visual_script := visual.get_script() as GDScript
		var visual_consts: Dictionary = visual_script.get_script_constant_map()
		_expect_str("D-030 ANTLER_PATH constant", str(visual_consts.get("ANTLER_PATH", "")), "res://Assets/Models/Props/Antler/Antler.glb")
		_expect_float("D-030 ANTLER_TARGET_HEIGHT 1.2", float(visual_consts.get("ANTLER_TARGET_HEIGHT", -1.0)), 1.2, 0.0001)
		_expect_float("D-030 SPIKE_WARNING_RADIUS 1.3", float(visual_consts.get("SPIKE_WARNING_RADIUS", -1.0)), 1.3, 0.0001)
		_expect_int("D-030 SPORE_WARNING_COUNT 5", int(visual_consts.get("SPORE_WARNING_COUNT", -1)), 5)
		_expect_float("D-030 SPORE_WARNING_SPREAD 0.09", float(visual_consts.get("SPORE_WARNING_SPREAD", -1.0)), 0.09, 0.0001)
		_expect_bool("D-030 Antler emerge time 0.10-0.15s", float(visual_consts.get("ANTLER_EMERGE_TIME", -1.0)) >= 0.10 and float(visual_consts.get("ANTLER_EMERGE_TIME", -1.0)) <= 0.15, true)
		_expect_bool("D-030 Antler hold time 0.3-0.4s", float(visual_consts.get("ANTLER_HOLD_TIME", -1.0)) >= 0.3 and float(visual_consts.get("ANTLER_HOLD_TIME", -1.0)) <= 0.4, true)
		_expect_bool("D-030 Antler total life < 1.0s", float(visual_consts.get("ANTLER_TOTAL_LIFE", 9.0)) < 1.0, true)
		_expect_bool("D-030 BossVisual source drops slam branch", not visual_src.contains("\"slam\""), true)
		var telegraph_fn := _function_body(visual_src, "on_telegraph_requested")
		_expect_bool("D-030 on_telegraph_requested handles charge/spores/quake only", telegraph_fn.contains("\"charge\"") and telegraph_fn.contains("\"spores\"") and telegraph_fn.contains("\"quake\"") and not telegraph_fn.contains("\"spikes\"") and not telegraph_fn.contains("slam"), true)
		var loader_fn := _function_body(visual_src, "_try_load_antler")
		_expect_bool("D-030 Antler loader uses ResourceLoader.exists + load + PackedScene + null fallback", loader_fn.contains("ResourceLoader.exists(path)") and loader_fn.contains("ResourceLoader.load(path)") and loader_fn.contains("as PackedScene") and loader_fn.contains("return null"), true)
		var spawn_antler_fn := _function_body(visual_src, "_spawn_antler")
		_expect_bool("D-030 _spawn_antler normalizes to ANTLER_TARGET_HEIGHT + tween + queue_free", spawn_antler_fn.contains("ANTLER_TARGET_HEIGHT") and spawn_antler_fn.contains("create_tween()") and spawn_antler_fn.contains("queue_free"), true)
		var spikes_telegraph_fn := _function_body(visual_src, "on_spikes_telegraph")
		_expect_bool("D-030 on_spikes_telegraph shows circles at points", spikes_telegraph_fn.contains("_show_circle(") and spikes_telegraph_fn.contains("SPIKE_WARNING_RADIUS"), true)
		var spikes_emerged_fn := _function_body(visual_src, "on_spikes_emerged")
		_expect_bool("D-030 on_spikes_emerged hides circles + spawns Antler per point", spikes_emerged_fn.contains("visible = false") and spikes_emerged_fn.contains("_spawn_antler("), true)
		var quake_visual_fn := _function_body(visual_src, "_show_quake_warning")
		_expect_bool("D-030 quake warning paints ground red and marks platforms safe", quake_visual_fn.contains("_warning_material") and quake_visual_fn.contains("_safe_material") and quake_visual_fn.contains("QUAKE_WALKABLE_SURFACE_MIN") and quake_visual_fn.contains("QuakeGroundWarning"), true)
		_expect_bool("D-030 spore fan draws 5 strips", _function_body(visual_src, "_show_spore_fan").contains("SPORE_WARNING_SPREAD") and visual_src.contains("for index in range(SPORE_WARNING_COUNT)"), true)
		_expect_bool("D-030 visual controller connected spikes signals", boss.get_signal_connection_list("spikes_telegraph").size() >= 1 and boss.get_signal_connection_list("spikes_emerged").size() >= 1, true)

		# 行为：debug_show_telegraph("spikes") → spikes_telegraph 经 VisualController → 按表面点显示 3 个红圈
		boss.call("debug_show_telegraph", "spikes")
		var circles: Array = visual.get("_circles")
		_expect_int("D-030 spike telegraph shows 3 red circles via VisualController", circles.size(), 3)
		var circles_ok := circles.size() == 3
		for circle in circles:
			var circle_node := circle as MeshInstance3D
			if circle_node == null or not circle_node.visible or absf(circle_node.scale.x - 1.3) > 0.001:
				circles_ok = false
		_expect_bool("D-030 red circles visible with radius 1.3 at surface y+0.03", circles_ok, true)
		if circles.size() == 3:
			var spike_points: Array = boss.call("get_spike_points")
			var surface_y := (spike_points[0] as Vector3).y if spike_points.size() > 0 else 0.0
			_expect_float("D-030 red circle y = surface point y + 0.03", (circles[0] as Node3D).global_position.y, surface_y + 0.03, 0.001)
		visual.call("on_telegraph_cleared")
		var circles_hidden := true
		for circle in circles:
			if (circle as MeshInstance3D).visible:
				circles_hidden = false
		_expect_bool("D-030 telegraph_cleared hides spike circles", circles_hidden, true)

		# 行为：Antler 已在工作区（本地素材）时冒出 3 个；缺失路径时安全回退不生成
		var antler_points: Array = [Vector3(0.0, 0.0, 0.0), Vector3(1.3, 0.0, 0.6), Vector3(-0.9, 0.0, 1.2)]
		if ResourceLoader.exists("res://Assets/Models/Props/Antler/Antler.glb"):
			_expect_bool("D-030 Antler scene loads from ANTLER_PATH", bool(visual.call("has_antler_scene")), true)
			visual.call("on_spikes_emerged", antler_points)
			var holders: Array = []
			for child in visual.get_children():
				if child is Node3D and bool(child.get_meta("antler_spike", false)):
					holders.append(child)
			_expect_int("D-030 spikes_emerged spawns 3 AntlerSpike holders", holders.size(), 3)
			if holders.size() == 3:
				var holder0 := holders[0] as Node3D
				_expect_bool("D-030 Antler holder is top_level world-anchored at surface", holder0.top_level and holder0.global_position.is_equal_approx(Vector3(0.0, 0.0, 0.0)), true)
				_expect_bool("D-030 Antler holder 2 at second spike surface", (holders[1] as Node3D).global_position.is_equal_approx(Vector3(1.3, 0.0, 0.6)) and (holders[2] as Node3D).global_position.is_equal_approx(Vector3(-0.9, 0.0, 1.2)), true)
				var model := holder0.get_child(0) as Node3D if holder0.get_child_count() > 0 else null
				_expect_bool("D-030 Antler holder contains model instance", model != null, true)
				if model != null:
					var box: AABB = visual.call("_aabb_in_space", model, holder0)
					_expect_float("D-030 Antler AABB normalized height 1.2m", box.size.y, 1.2, 0.01)
					_expect_bool("D-030 Antler starts buried below its surface before emerge tween", box.position.y + box.size.y <= 0.001, true)
		else:
			print("[arch_layers_test]   note: Antler.glb not present locally; fallback-only checks run")
		visual.call("debug_set_antler_path", "res://Assets/Models/Props/Antler/__missing_for_test__.glb")
		_expect_bool("D-030 Antler missing path -> has_antler_scene false", bool(visual.call("has_antler_scene")), false)
		var count_before := 0
		for child in visual.get_children():
			if child is Node3D and bool(child.get_meta("antler_spike", false)):
				count_before += 1
		visual.call("on_spikes_emerged", antler_points)
		var count_after := 0
		for child in visual.get_children():
			if child is Node3D and bool(child.get_meta("antler_spike", false)):
				count_after += 1
		_expect_int("D-030 missing Antler model spawns no Antler (safe fallback)", count_after, count_before)
		visual.call("debug_set_antler_path", "")
		# 震地预警视觉：debug_show_telegraph("quake") 不移动 Boss，并生成全地面红区容器（测试场景无 StaticBody 时为空但无错）
		var y_before := (boss as Node3D).global_position.y
		boss.call("debug_show_telegraph", "quake")
		_expect_float("D-030 debug quake telegraph does not move boss", (boss as Node3D).global_position.y, y_before, 0.0001)
		visual.call("on_telegraph_cleared")
	remove_child(boss)
	boss.free()

	# ---- HUD BossWarning 契约 ----
	var hud := HUD_SCENE.instantiate() as CanvasLayer
	add_child(hud)
	_expect_int("D-030 HUD layer stays 10", hud.layer, 10)
	var warning := hud.get_node_or_null("Root/BossWarning") as Label
	_expect_bool("D-030 HUD has Root/BossWarning Label", warning != null, true)
	_expect_bool("D-030 HUD exposes show_boss_warning", hud.has_method("show_boss_warning"), true)
	_expect_bool("D-030 HUD exposes clear_boss_warning", hud.has_method("clear_boss_warning"), true)
	if warning != null:
		_expect_bool("D-030 BossWarning hidden by default", not warning.visible, true)
		_expect_bool("D-030 BossWarning mouse_filter IGNORE", warning.mouse_filter == Control.MOUSE_FILTER_IGNORE, true)
		_expect_bool("D-030 BossWarning anchored to screen center", is_equal_approx(warning.anchor_left, 0.5) and is_equal_approx(warning.anchor_right, 0.5) and is_equal_approx(warning.anchor_top, 0.5) and is_equal_approx(warning.anchor_bottom, 0.5), true)
		_expect_bool("D-030 BossWarning sits above center (no crosshair/Toast overlap)", warning.offset_top < -60.0 and warning.offset_bottom <= -40.0, true)
		_expect_bool("D-030 BossWarning horizontally centered text", warning.horizontal_alignment == HORIZONTAL_ALIGNMENT_CENTER and warning.vertical_alignment == VERTICAL_ALIGNMENT_CENTER, true)
		_expect_int("D-030 BossWarning font size 26", warning.get_theme_font_size("font_size"), 26)
		_expect_bool("D-030 BossWarning has outline", warning.get_theme_constant("outline_size") >= 1, true)
		_expect_bool("D-030 BossWarning mouse_filter IGNORE in source", FileAccess.get_file_as_string("res://Scenes/UI/HUD.tscn").contains("[node name=\"BossWarning\" type=\"Label\" parent=\"Root\"]"), true)
	for path in ["Root/Crosshair", "Root/Toast", "Root/Prompt", "Root/ItemBar", "Root/ItemInfo", "Root/Controls", "Root/BossBar", "Root/HPBar", "Root/HitFlash", "Root/TimerLabel", "Root/Debug"]:
		_expect_bool("D-030 HUD keeps original node " + path, hud.get_node_or_null(path) != null, true)
	_expect_str("D-030 HUD Controls row unchanged", (hud.get_node("Root/Controls") as Label).text, "WASD 移动 · Shift 冲刺 · Space 跳跃 · E 交互/拾取 · 左键 使用物品 · 1-5 选择物品栏 · Q 丢弃 · F 交付")
	var mouse_offenders: Array[String] = []
	for node in hud.find_children("*", "Control", true, false):
		if (node as Control).mouse_filter != Control.MOUSE_FILTER_IGNORE:
			mouse_offenders.append(str(node.name))
	_expect_bool("D-030 all HUD Controls mouse_filter IGNORE " + ",".join(mouse_offenders), mouse_offenders.is_empty(), true)
	_expect_bool("D-030 HUD contains no BaseButton", hud.find_children("*", "BaseButton", true, false).is_empty(), true)
	if warning != null:
		hud.call("show_boss_warning", "字幕A", 3.0)
		_expect_bool("D-030 show_boss_warning shows text", warning.visible and warning.text == "字幕A", true)
		hud.call("show_toast", "toastB")
		_expect_bool("D-030 show_toast does not hide/override BossWarning", warning.visible and warning.text == "字幕A", true)
		hud.call("_process", 1.5)
		_expect_bool("D-030 BossWarning still visible after 1.5s of 3.0s", warning.visible, true)
		hud.call("_process", 1.4)
		_expect_bool("D-030 BossWarning still visible after 2.9s of 3.0s", warning.visible, true)
		hud.call("_process", 0.2)
		_expect_bool("D-030 BossWarning hidden after 3.0s elapsed", warning.visible, false)
		hud.call("show_boss_warning", "字幕C", 3.0)
		hud.call("clear_boss_warning")
		_expect_bool("D-030 clear_boss_warning hides immediately", warning.visible, false)
		_expect_str("D-030 clear_boss_warning clears text", warning.text, "")
	_expect_bool("D-030 BossWarning never pauses the tree", get_tree().paused == false, true)
	remove_child(hud)
	hud.free()

	# ---- 怪物近战垂直容差 / 孢子弹幕 ----
	var monster_script: GDScript = load("res://Scripts/world/Monster.gd") as GDScript
	var monster_consts: Dictionary = monster_script.get_script_constant_map()
	_expect_float("D-030 Monster MELEE_VERTICAL_TOLERANCE 1.0", float(monster_consts.get("MELEE_VERTICAL_TOLERANCE", -1.0)), 1.0, 0.0001)
	var monster_physics := _function_body(monster_src, "_physics_process")
	_expect_bool("D-030 Monster melee checks vertical gap before take_damage", monster_physics.contains("absf(_player.global_position.y - global_position.y)") and monster_physics.contains("vertical_gap <= MELEE_VERTICAL_TOLERANCE") and monster_physics.find("vertical_gap") < monster_physics.find("take_damage"), true)
	_expect_bool("D-030 Monster melee still requires horizontal distance + cooldown", monster_physics.contains("distance <= attack_range") and monster_physics.contains("_attack_timer <= 0.0"), true)
	var elite_stats: Dictionary = (monster_consts.get("STATS", {}) as Dictionary).get("carrot_monster_elite", {})
	_expect_bool("D-030 elite stats unchanged (20 / 2.6 / 1.5 / 1.0)", int(elite_stats.get("damage", -1)) == 20 and absf(float(elite_stats.get("speed", -1.0)) - 2.6) <= 0.0001 and absf(float(elite_stats.get("attack_range", -1.0)) - 1.5) <= 0.0001 and absf(float(elite_stats.get("attack_cooldown", -1.0)) - 1.0) <= 0.0001, true)
	var spore_script: GDScript = load("res://Scripts/world/SporeProjectile.gd") as GDScript
	var spore_consts: Dictionary = spore_script.get_script_constant_map()
	_expect_float("D-030 SporeProjectile SPEED 7.5", float(spore_consts.get("SPEED", -1.0)), 7.5, 0.0001)
	_expect_float("D-030 SporeProjectile LIFETIME 3.5", float(spore_consts.get("LIFETIME", -1.0)), 3.5, 0.0001)
	_expect_int("D-030 SporeProjectile DAMAGE 10", int(spore_consts.get("DAMAGE", -1)), 10)
	_expect_float("D-030 SporeProjectile HIT_RADIUS 0.7", float(spore_consts.get("HIT_RADIUS", -1.0)), 0.7, 0.0001)

	# ---- DevTools --boss-telegraph 新 kind ----
	var devtools_script: GDScript = load("res://Scripts/autoload/DevTools.gd") as GDScript
	var dt_consts: Dictionary = devtools_script.get_script_constant_map()
	var telegraph_values: Array = dt_consts.get("BOSS_TELEGRAPH_VALUES", [])
	_expect_bool("D-030 DevTools BOSS_TELEGRAPH_VALUES = charge/spikes/spores/quake", telegraph_values.size() == 4 and telegraph_values.has("charge") and telegraph_values.has("spikes") and telegraph_values.has("spores") and telegraph_values.has("quake") and not telegraph_values.has("slam"), true)
	_expect_bool("D-030 DevTools drops slam kind from source", not devtools_src.contains("\"slam\""), true)
	_expect_bool("D-030 DevTools --boss-phase2 still calls debug_enter_phase_two", devtools_src.contains("node.call(\"debug_enter_phase_two\")"), true)
	_expect_bool("D-030 DevTools validates unknown boss-telegraph kinds with warning", devtools_src.contains("--boss-telegraph: unknown kind"), true)

	# ---- Antler 许可：CREDITS / README / ASSET_LIST / 游戏内 Credits（D-032 起 20 条，Antler 仍第 19） ----
	var required_credits := _required_credits_from_credits_md()
	_expect_int("D-030/D-032 CREDITS.md required attribution count 20", required_credits.size(), 20)
	var nineteenth_required := required_credits[18] if required_credits.size() > 18 else ""
	_expect_str("D-030 CREDITS.md 19th required attribution is still Antler", nineteenth_required, antler_attribution)
	var credits_md := FileAccess.get_file_as_string("res://Assets/Licenses/CREDITS.md")
	_expect_bool("D-030 CREDITS.md registers Antler.glb row with CC-BY 3.0", credits_md.contains("| **Antler.glb**") and credits_md.contains("https://poly.pizza/m/bZJwq9J1glX") and credits_md.contains("**CC-BY 3.0**（必须署名"), true)
	_expect_bool("D-030 CREDITS.md notes Antler is CC-BY not Public domain", credits_md.contains("不适用于本素材"), true)
	_expect_bool("D-030 CREDITS.md credits Antler usage as 地刺", credits_md.contains("**地刺** 一二阶段世界视觉"), true)
	var credits_panel: Node = CREDITS_PANEL_SCENE.instantiate()
	add_child(credits_panel)
	var credits_text := _find_text(credits_panel, "CreditsText")
	_expect_bool("D-030 CreditsPanel contains Antler attribution (19th)", credits_text.contains(antler_attribution), true)
	_expect_bool("D-030/D-032 CreditsPanel header says 20 attributions", credits_text.contains("全部 20 条必须展示署名"), true)
	var credits_panel_src := FileAccess.get_file_as_string("res://Scripts/ui/CreditsPanel.gd")
	_expect_bool("D-030/D-032 CreditsPanel source holds 20-entry header incl. Antler", credits_panel_src.contains("全部 20 条必须展示署名") and credits_panel_src.contains(antler_attribution), true)
	_expect_bool("D-030/D-032 CreditsPanel source drops 19/18-entry headers", not credits_panel_src.contains("全部 19 条必须展示署名") and not credits_panel_src.contains("全部 18 条必须展示署名"), true)
	remove_child(credits_panel)
	credits_panel.free()
	var readme_text := FileAccess.get_file_as_string("res://README.md")
	_expect_bool("D-030 README includes Antler attribution verbatim", readme_text.contains(antler_attribution), true)
	_expect_bool("D-030 README credits Antler as CC-BY 3.0 地刺", readme_text.contains("Antler（Poly by Google，地刺）"), true)
	var asset_list_text := FileAccess.get_file_as_string("res://docs/ASSET_LIST.md")
	_expect_bool("D-030 ASSET_LIST registers Antler.glb with probe data", asset_list_text.contains("`Antler.glb`") and asset_list_text.contains("bZJwq9J1glX") and asset_list_text.contains("424 tris") and asset_list_text.contains("1.2m"), true)
	_expect_bool("D-030 ASSET_LIST marks Antler as CC-BY 3.0 must-attribute", asset_list_text.contains("Poly by Google / CC-BY 3.0（必须署名）"), true)


# ================================================================ D-032 成长硬暂停 + Ladybug 害虫视觉 + Credits 20 + 许可

func _check_d032_contract() -> void:
	var antler_attribution := "Antler by Poly by Google [CC-BY] (https://creativecommons.org/licenses/by/3.0/) via Poly Pizza (https://poly.pizza/m/bZJwq9J1glX)"
	var ladybug_attribution := "Ladybug by Poly by Google [CC-BY] (https://creativecommons.org/licenses/by/3.0/) via Poly Pizza (https://poly.pizza/m/0k_YwE0g_C9)"

	# ---- CropGrowth.gd：删除旧 ×1.5 惩罚字段/兜底，GROWING 门槛在 growth_elapsed += delta 之前 ----
	var growth_src := FileAccess.get_file_as_string("res://Scripts/systems/CropGrowth.gd")
	var legacy_field := "water_penalty" + "_applied"
	_expect_bool("D-032 CropGrowth drops old water penalty field", not growth_src.contains(legacy_field), true)
	_expect_bool("D-032 CropGrowth drops ×1.5 time fallback", not growth_src.contains("×1.5") and not growth_src.contains("*= 1.5") and not growth_src.contains("growth_total *="), true)
	_expect_bool("D-032 CropGrowth exposes is_growth_paused()", growth_src.contains("func is_growth_paused() -> bool:"), true)
	_expect_bool("D-032 CropGrowth exposes all three pause labels", growth_src.contains("缺水暂停") and growth_src.contains("虫害暂停") and growth_src.contains("缺水+虫害暂停"), true)
	var tick_body := _function_body(growth_src, "tick")
	_expect_bool("D-032 CropGrowth GROWING gate checks water and pests before growth_elapsed", tick_body.contains("if water_units < data.water_required or pest_count > 0:") and tick_body.contains("growth_elapsed += delta") and tick_body.find("if water_units < data.water_required or pest_count > 0:") < tick_body.find("growth_elapsed += delta"), true)
	_expect_bool("D-032 CropGrowth GROWING gate returns early with no time fallback", tick_body.contains("return") and not tick_body.contains("water_penalty") and not tick_body.contains("1.5"), true)
	_expect_bool("D-032 CropGrowth watered_ok still set at maturity", tick_body.contains("watered_ok = true") and tick_body.contains("_enter_after_growth()"), true)
	var care_body := _function_body(growth_src, "compute_care_score")
	_expect_bool("D-032/D-033 CropGrowth care formula keeps water/pest terms and drops legacy penalty/fertilizer", care_body.contains("if water_units >= data.water_required:") and care_body.contains("score += 20") and care_body.contains("if pest_count <= 0:") and not care_body.contains("water_penalty") and not care_body.contains("FERTILIZE_BONUS") and not care_body.contains("FERTILIZE_BONUS_CAP") and not care_body.contains("fertilized_count"), true)

	# ---- CropGrowth 行为：标签四态与 is_growth_paused 同判定 ----
	var carrot_tres := load("res://Resources/Crops/carrot.tres") as CropData
	var g := CropGrowth.new()
	g.plant(carrot_tres)
	g.tick(5.1)
	_expect_str("D-032 dry growing label", g.get_state_label(), "缺水暂停")
	_expect_bool("D-032 dry is_growth_paused", g.is_growth_paused(), true)
	g.water()
	_expect_str("D-032 watered growing label", g.get_state_label(), "成长中")
	_expect_bool("D-032 watered not paused", not g.is_growth_paused(), true)
	g.add_pests(1)
	_expect_str("D-032 pest-only growing label", g.get_state_label(), "虫害暂停")
	_expect_bool("D-032 pest-only is_growth_paused", g.is_growth_paused(), true)
	var g2 := CropGrowth.new()
	g2.plant(carrot_tres)
	g2.tick(5.1)
	g2.add_pests(1)
	_expect_str("D-032 both paused growing label", g2.get_state_label(), "缺水+虫害暂停")
	_expect_bool("D-032 both is_growth_paused", g2.is_growth_paused(), true)
	g2.water()
	_expect_str("D-032 double gate water only leaves 虫害暂停", g2.get_state_label(), "虫害暂停")
	g2.remove_pest()
	_expect_str("D-032 double gate resolved becomes 成长中", g2.get_state_label(), "成长中")
	_expect_bool("D-032 double gate resolved not paused", not g2.is_growth_paused(), true)
	var g3 := CropGrowth.new()
	_expect_bool("D-032 empty crop not paused", not g3.is_growth_paused(), true)
	g3.plant(carrot_tres)
	_expect_str("D-032 germinating label unchanged", g3.get_state_label(), "发芽中")
	_expect_bool("D-032 germinating not paused", not g3.is_growth_paused(), true)

	# ---- Credits / 许可：20 条，第 19 条仍 Antler、第 20 条 Ladybug ----
	var required_credits := _required_credits_from_credits_md()
	_expect_int("D-032 CREDITS.md required attribution count 20", required_credits.size(), 20)
	_expect_str("D-032 19th required attribution still Antler", required_credits[18] if required_credits.size() > 18 else "", antler_attribution)
	_expect_str("D-032 20th required attribution is Ladybug", required_credits[19] if required_credits.size() > 19 else "", ladybug_attribution)
	var credits_md := FileAccess.get_file_as_string("res://Assets/Licenses/CREDITS.md")
	_expect_bool("D-032 CREDITS.md registers Ladybug.glb row", credits_md.contains("Ladybug.glb") and credits_md.contains("https://poly.pizza/m/0k_YwE0g_C9") and credits_md.contains("**CC-BY 3.0**（必须署名") and credits_md.contains("2026-12-15") and credits_md.contains("Assets/Models/Props/Pest/"), true)
	_expect_bool("D-032 CREDITS.md credits Ladybug as 害虫 PestVisual + 0.30m + fallback", credits_md.contains("**害虫**") and credits_md.contains("PestVisual") and credits_md.contains("0.30m") and credits_md.contains("fallback"), true)
	_expect_bool("D-032 CREDITS.md Ladybug probe data recorded (760 tris, materials, texture, 0 animations, AABB)", credits_md.contains("760 tris") and credits_md.contains("lambert2SG") and credits_md.contains("ladyBugTxt") and credits_md.contains("0 动画") and credits_md.contains("1.398"), true)
	_expect_bool("D-032 CREDITS.md completeness notes D-032 single exception and current 20", credits_md.contains("D-032") and credits_md.contains("单项例外") and credits_md.contains("当前完整署名数 20"), true)
	_expect_bool("D-032 CREDITS.md keeps D-030 Antler row and history", credits_md.contains("Antler.glb") and credits_md.contains("bZJwq9J1glX") and credits_md.contains("SOURCE.txt 第 11 行"), true)
	_expect_bool("D-032 CREDITS.md marks Ladybug SOURCE line 12 CC-BY and keeps attribution", credits_md.contains("SOURCE.txt 第 12 行") and credits_md.contains(ladybug_attribution), true)

	var panel: Node = CREDITS_PANEL_SCENE.instantiate()
	add_child(panel)
	var panel_text := _find_text(panel, "CreditsText")
	_expect_bool("D-032 CreditsPanel contains Ladybug attribution", panel_text.contains(ladybug_attribution), true)
	_expect_bool("D-032 CreditsPanel header exact 20", panel_text.begins_with("素材与致谢（Assets/Licenses/CREDITS.md · 全部 20 条必须展示署名）\n\n"), true)
	var panel_entries_found := 0
	for index in range(required_credits.size()):
		if panel_text.contains(required_credits[index]):
			panel_entries_found += 1
	_expect_int("D-032 CreditsPanel contains all 20 required attributions", panel_entries_found, 20)
	_expect_bool("D-032 CreditsPanel keeps Antler as 19th and Ladybug as 20th", panel_text.contains(antler_attribution) and panel_text.contains(ladybug_attribution), true)
	var panel_src := FileAccess.get_file_as_string("res://Scripts/ui/CreditsPanel.gd")
	_expect_bool("D-032 CreditsPanel source holds 20-entry header", panel_src.contains("const CREDITS_HEADER := \"素材与致谢（Assets/Licenses/CREDITS.md · 全部 20 条必须展示署名）\""), true)
	_expect_bool("D-032 CreditsPanel source holds Ladybug 20th entry verbatim", panel_src.contains("\"" + ladybug_attribution + "\","), true)
	_expect_bool("D-032 CreditsPanel source drops 19/18-entry headers", not panel_src.contains("全部 19 条必须展示署名") and not panel_src.contains("全部 18 条必须展示署名"), true)
	_expect_bool("D-032 CreditsPanel source comments/counts updated to 20", panel_src.contains("20 条") and not panel_src.contains("的 19 条") and not panel_src.contains("18 条逐字"), true)
	remove_child(panel)
	panel.free()

	# ---- README / ASSET_LIST 现行表述 ----
	var readme_text := FileAccess.get_file_as_string("res://README.md")
	_expect_bool("D-032 README includes Ladybug attribution verbatim", readme_text.contains(ladybug_attribution), true)
	_expect_bool("D-032 README lists Ladybug（Poly by Google，害虫）", readme_text.contains("Ladybug（Poly by Google，害虫）"), true)
	_expect_bool("D-032 README current credits count is 20", readme_text.contains("全部 20 条必须展示署名") and readme_text.contains("当前制作名单 20 条"), true)
	_expect_bool("D-032 README keeps Antler attribution and D-030 credit", readme_text.contains(antler_attribution), true)
	var asset_list_text := FileAccess.get_file_as_string("res://docs/ASSET_LIST.md")
	_expect_bool("D-032 ASSET_LIST registers Ladybug.glb with source/probe/path/fallback", asset_list_text.contains("Ladybug.glb") and asset_list_text.contains("0k_YwE0g_C9") and asset_list_text.contains("760 tris") and asset_list_text.contains("0.30m") and asset_list_text.contains("Assets/Models/Props/Pest/") and asset_list_text.contains("fallback"), true)
	_expect_bool("D-032 ASSET_LIST records Ladybug CC-BY 3.0 must-attribute", asset_list_text.contains("Poly by Google / CC-BY 3.0（必须署名）"), true)
	_expect_bool("D-032 ASSET_LIST marks P1 pest model as D-032 integrated", asset_list_text.contains("D-032 已接入"), true)
	_expect_bool("D-032 ASSET_LIST drops current 'Pest 保持灰盒红球' P1 wording", not asset_list_text.contains("Pest 保持灰盒红球"), true)
	_expect_bool("D-032 ASSET_LIST explains D-032 single exception vs D-028", asset_list_text.contains("单项例外") and asset_list_text.contains("D-028") and asset_list_text.contains("环境套件") and asset_list_text.contains("HDRI"), true)
	_expect_bool("D-032 ASSET_LIST keeps Antler registration", asset_list_text.contains("Antler.glb") and asset_list_text.contains("bZJwq9J1glX") and asset_list_text.contains("424 tris"), true)
	# 现行架构文档同步
	var arch_text := FileAccess.get_file_as_string("res://docs/ARCH_LAYERS.md")
	_expect_bool("D-032 ARCH_LAYERS Pest row now PestVisual + Ladybug + fallback", arch_text.contains("PestVisual") and arch_text.contains("Ladybug") and arch_text.contains("fallback"), true)
	_expect_bool("D-032 ARCH_LAYERS current Credits count 20", arch_text.contains("20 条"), true)


# ================================================================ D-033 商店文本 / 水肥成功文本 / 肥料一次性 +30 / 核心死亡位置落点

func _check_d033_contract() -> void:
	# ---- 商店文本与物品提示（逐字） ----
	var run_state_src := FileAccess.get_file_as_string("res://Scripts/autoload/RunState.gd")
	_expect_bool("D-033 pitchfork desc verbatim in RunState", run_state_src.contains("\"pitchfork\": {\"name\": \"草叉\", \"price\": 20, \"desc\": \"可以用来对付害虫，也可以用来对付作物\"}"), true)
	_expect_bool("D-033 pistol desc verbatim in RunState", run_state_src.contains("\"pistol\": {\"name\": \"手枪\", \"price\": 150, \"desc\": \"七步之内，枪又准又快\"}"), true)
	_expect_str("D-033 RunState pitchfork desc value", str(RunState.SHOP_ITEMS["pitchfork"]["desc"]), "可以用来对付害虫，也可以用来对付作物")
	_expect_str("D-033 RunState pistol desc value", str(RunState.SHOP_ITEMS["pistol"]["desc"]), "七步之内，枪又准又快")
	_expect_bool("D-033 old shop descriptions removed from RunState", not run_state_src.contains("反正是用来对付作物的") and not run_state_src.contains("七步之内，枪有准又快"), true)
	_expect_str("D-033 fertilizer use hint verbatim", RunState.get_item_use_hint("fertilizer"), "左键：对作物施肥（每株最多 1 次，收获售价 +30）")
	_expect_bool("D-033 old fertilizer hint removed from RunState", not run_state_src.contains("+15 品质，每株最多 2 次"), true)
	_expect_str("D-033 adou group1 line3 verbatim", TutorialDialogue.get_sentence(1, 2), "也可以给它施肥，每株作物只能施一次，收获后能多卖 30 金。")
	_expect_str("D-033 adou sentence counts unchanged", "%d/%d/%d/%d/%d" % [TutorialDialogue.get_sentence_count(0), TutorialDialogue.get_sentence_count(1), TutorialDialogue.get_sentence_count(2), TutorialDialogue.get_sentence_count(3), TutorialDialogue.get_sentence_count(4)], "4/5/3/3/1")
	_expect_int("D-033 adou total lines 16", TutorialDialogue.get_sentence_count(0) + TutorialDialogue.get_sentence_count(1) + TutorialDialogue.get_sentence_count(2) + TutorialDialogue.get_sentence_count(3) + TutorialDialogue.get_sentence_count(4), 16)

	# ---- 资源/数据：fertilize_max = 1 ----
	var carrot_data := load("res://Resources/Crops/carrot.tres") as CropData
	var pumpkin_data := load("res://Resources/Crops/pumpkin.tres") as CropData
	_expect_int("D-033 CropData default fertilize_max 1", CropData.new().fertilize_max, 1)
	_expect_int("D-033 carrot.tres fertilize_max 1", carrot_data.fertilize_max, 1)
	_expect_int("D-033 pumpkin.tres fertilize_max 1", pumpkin_data.fertilize_max, 1)

	# ---- CropGrowth：删除旧肥料品质常量/加成，新增最终值 +30；品质倍率不变 ----
	var growth_src := FileAccess.get_file_as_string("res://Scripts/systems/CropGrowth.gd")
	_expect_bool("D-033 CropGrowth drops old fertilizer quality constants", not growth_src.contains("const FERTILIZE_BONUS :=") and not growth_src.contains("FERTILIZE_BONUS_CAP"), true)
	_expect_bool("D-033 CropGrowth adds FERTILIZE_VALUE_BONUS 30", growth_src.contains("const FERTILIZE_VALUE_BONUS := 30"), true)
	_expect_int("D-033 CropGrowth FERTILIZE_VALUE_BONUS value", CropGrowth.FERTILIZE_VALUE_BONUS, 30)
	var care_body := _function_body(growth_src, "compute_care_score")
	_expect_bool("D-033 CropGrowth care keeps base 40 + water 20 + no-pest 20 only", care_body.contains("var score := 40") and care_body.contains("if water_units >= data.water_required:") and care_body.contains("if pest_count <= 0:") and not care_body.contains("fertiliz"), true)
	_expect_bool("D-033 quality_multiplier formula unchanged", growth_src.contains("return 0.8 + clampf(float(score), 0.0, 100.0) / 100.0 * 0.7"), true)
	var price_body := _function_body(growth_src, "get_harvest_price")
	_expect_bool("D-033 get_harvest_price adds +30 after base/quality price", price_body.contains("quality_multiplier(care_score)") and price_body.contains("if fertilized_count > 0:") and price_body.contains("FERTILIZE_VALUE_BONUS") and price_body.find("quality_multiplier(care_score)") < price_body.find("FERTILIZE_VALUE_BONUS"), true)
	var harvest_body := _function_body(growth_src, "harvest_early")
	_expect_bool("D-033 harvest_early adds +30 after base/quality price", harvest_body.contains("if data.harvest_uses_quality:") and harvest_body.contains("if fertilized_count > 0:") and harvest_body.contains("FERTILIZE_VALUE_BONUS") and harvest_body.find("quality_multiplier(care_score)") < harvest_body.find("FERTILIZE_VALUE_BONUS"), true)
	var fertilize_body := _function_body(growth_src, "fertilize")
	_expect_bool("D-033 CropGrowth.fertilize keeps fertilize_max guard and count sharing", fertilize_body.contains("if fertilized_count >= data.fertilize_max:") and fertilize_body.contains("fertilized_count += 1") and fertilize_body.contains("state == State.MONSTER"), true)

	# 行为：care 80；一次性；直接收获 45/75、82/112；第 2 次失败
	var cg := CropGrowth.new()
	cg.plant(carrot_data)
	cg.tick(5.1)
	cg.water()
	_expect_int("D-033 carrot care water/no pest 80", cg.compute_care_score(), 80)
	_expect_bool("D-033 carrot first fertilize ok", cg.fertilize(), true)
	_expect_int("D-033 carrot care stays 80 after fertilize", cg.compute_care_score(), 80)
	_expect_bool("D-033 carrot second fertilize rejected", cg.fertilize(), false)
	_expect_int("D-033 carrot fertilized_count stays 1", cg.fertilized_count, 1)
	cg.tick(4.9)
	cg.tick(0.2)
	_expect_str("D-033 carrot state mature", cg.get_state_label(), "成熟可收割")
	_expect_int("D-033 fertilized carrot harvest price 75", cg.get_harvest_price(), 75)
	_expect_int("D-033 fertilized carrot harvest_early 75", cg.harvest_early(), 75)
	var cg_plain := CropGrowth.new()
	cg_plain.plant(carrot_data)
	cg_plain.tick(5.1)
	cg_plain.water()
	cg_plain.tick(4.9)
	cg_plain.tick(0.2)
	_expect_int("D-033 unfertilized carrot harvest price 45", cg_plain.get_harvest_price(), 45)
	_expect_int("D-033 unfertilized carrot harvest_early 45", cg_plain.harvest_early(), 45)
	var pg := CropGrowth.new()
	pg.plant(pumpkin_data)
	pg.tick(5.1)
	pg.water()
	_expect_int("D-033 pumpkin care 80", pg.compute_care_score(), 80)
	pg.tick(9.9)
	pg.tick(0.2)
	_expect_int("D-033 unfertilized pumpkin price 82", pg.get_harvest_price(), 82)
	pg.fertilize()
	_expect_int("D-033 pumpkin care stays 80 with fertilize", pg.compute_care_score(), 80)
	_expect_int("D-033 fertilized pumpkin harvest price 112", pg.get_harvest_price(), 112)
	_expect_int("D-033 fertilized pumpkin harvest_early 112", pg.harvest_early(), 112)
	_expect_int("D-033 unfertilized mixed core base 300", pumpkin_data.co_plant_base_recycle_price, 300)
	_expect_int("D-033 RunState core value care80 base 136", RunState.core_value(100, 80), 136)
	_expect_int("D-033 RunState core value care80 elite 408", RunState.core_value(300, 80), 408)
	_expect_int("D-033 fertilized base core final 166", RunState.core_value(100, 80) + CropGrowth.FERTILIZE_VALUE_BONUS, 166)
	_expect_int("D-033 fertilized elite core final 438", RunState.core_value(300, 80) + CropGrowth.FERTILIZE_VALUE_BONUS, 438)

	# ---- Plot：成功文本、核心 +30、死亡位置落点（删除田地中心落点） ----
	var plot_src := FileAccess.get_file_as_string("res://Scripts/world/Plot.gd")
	_expect_bool("D-033 Plot water success text verbatim", plot_src.contains("return \"浇水成功！\""), true)
	_expect_bool("D-033 Plot fertilize success text verbatim", plot_src.contains("return \"施肥成功！\""), true)
	_expect_bool("D-033 Plot drops old water/fertilize success texts", not plot_src.contains("浇水 +1 格") and not plot_src.contains("施肥 +15 品质"), true)
	_expect_bool("D-033 Plot fertilize limit text unchanged format", plot_src.contains("return \"施肥已达上限（%d/%d）\" % [_crop.fertilized_count, _crop.data.fertilize_max]"), true)
	var kill_body := _function_body(plot_src, "on_monster_killed")
	_expect_bool("D-033 Plot on_monster_killed records death position before reset", kill_body.find("_monster_death_position(monster)") >= 0 and kill_body.find("_monster_death_position(monster)") < kill_body.find("_crop.reset_after_monster()"), true)
	_expect_bool("D-033 Plot on_monster_killed adds +30 final core value only when fertilized", kill_body.contains("if _crop.fertilized_count > 0:") and kill_body.contains("CropGrowth.FERTILIZE_VALUE_BONUS") and kill_body.contains("RunState.core_value(base_price, care)"), true)
	_expect_bool("D-033 Plot on_monster_killed drops old field-center core position", not plot_src.contains("core.global_position = global_position + Vector3(0.0, 0.35, 0.0)"), true)
	_expect_bool("D-033 Plot on_monster_killed drops old core placement expression", kill_body.find("_core_drop_position(death_position") >= 0 and not kill_body.contains("global_position + Vector3"), true)
	var drop_body := _function_body(plot_src, "_core_drop_position")
	_expect_bool("D-033 Plot core drop ray uses layer 1 bodies, ignores areas, excludes player/monsters/boss", drop_body.contains("collision_mask = 1") and drop_body.contains("collide_with_areas = false") and drop_body.contains("collide_with_bodies = true") and drop_body.contains("_core_drop_ray_excludes"), true)
	_expect_bool("D-033 Plot core drop hit adds 0.35 on ground, keeps death xz", drop_body.contains("hit_position.y + 0.35") and drop_body.contains("Vector3(death_position.x, hit_position.y + 0.35, death_position.z)") and drop_body.contains("Vector3(death_position.x, death_position.y + 0.35, death_position.z)"), true)
	var exclude_body := _function_body(plot_src, "_core_drop_ray_excludes")
	_expect_bool("D-033 Plot drop ray excludes player/monsters/boss", exclude_body.contains("\"player\"") and exclude_body.contains("\"monsters\"") and exclude_body.contains("\"boss\""), true)
	_expect_bool("D-033 Plot on_monster_killed uses death position for core", _function_body(plot_src, "on_monster_killed").contains("_monster_death_position(monster)"), true)

	# ---- Boss / BossPlot：传入死亡位置、按死亡 xz 落地、旧玩家侧路径删除、boss_core 仍 -1 ----
	var boss_src := FileAccess.get_file_as_string("res://Scripts/world/Boss.gd")
	var die_body := _function_body(boss_src, "_die")
	_expect_bool("D-033 Boss._die passes death position to plot", die_body.contains("plot.call(\"on_boss_defeated\", global_position)"), true)
	var boss_plot_src := FileAccess.get_file_as_string("res://Scripts/world/BossPlot.gd")
	_expect_bool("D-033 BossPlot on_boss_defeated accepts death_position default INF", boss_plot_src.contains("func on_boss_defeated(death_position: Vector3 = Vector3.INF) -> void:"), true)
	_expect_bool("D-033 BossPlot resolves death position with _boss fallback", boss_plot_src.contains("func _resolve_boss_death_position(") and boss_plot_src.contains("death_position.is_finite()") and boss_plot_src.contains("(_boss as Node3D).global_position"), true)
	_expect_bool("D-033 BossPlot old player-side drop logic removed", not boss_plot_src.contains("_find_boss_core_drop_position") and not boss_plot_src.contains("_ground_position_at(") and not boss_plot_src.contains("player.global_position - origin"), true)
	_expect_bool("D-033 BossPlot uses death-xz ground drop", boss_plot_src.contains("func _boss_core_drop_position(death_position: Vector3) -> Vector3:") and boss_plot_src.contains("_boss_core_drop_position(_boss_death_position)") and boss_plot_src.contains("collision_mask = 1") and boss_plot_src.contains("collide_with_areas = false"), true)
	_expect_bool("D-033 BossPlot drop ray excludes player/monsters/boss", _function_body(boss_plot_src, "_boss_core_ray_excludes").contains("\"player\"") and _function_body(boss_plot_src, "_boss_core_ray_excludes").contains("\"monsters\"") and _function_body(boss_plot_src, "_boss_core_ray_excludes").contains("\"boss\""), true)
	_expect_bool("D-033 BossPlot boss_core stays value -1 and no fertilizer bonus", boss_plot_src.contains("\"value\": -1") and boss_plot_src.contains("\"ammo\": -1") and not boss_plot_src.contains("FERTILIZE_VALUE_BONUS"), true)
	var boss_plot_probe: Node = BOSS_PLOT_SCENE.instantiate()
	_expect_bool("D-033 BossPlot no old _find_boss_core_drop_position method", not boss_plot_probe.has_method("_find_boss_core_drop_position"), true)
	_expect_bool("D-033 BossPlot has death-xz drop method", boss_plot_probe.has_method("_boss_core_drop_position"), true)
	boss_plot_probe.free()
	var tutorial_src := FileAccess.get_file_as_string("res://Scripts/systems/TutorialDialogue.gd")
	_expect_bool("D-033 TutorialDialogue old line removed", not tutorial_src.contains("提高它的品质，这样能卖更多钱"), true)


## D-037：ViewModel 四件物品的一次性使用动画（纯视觉；不改玩法状态）。
func _check_d037_use_animations() -> void:
	var vm_script := load("res://Scripts/player/ViewModel.gd") as GDScript
	var constants: Dictionary = vm_script.get_script_constant_map() if vm_script != null else {}
	var animations: Dictionary = constants.get("USE_ANIMATIONS", {})
	var tool_models: Dictionary = constants.get("TOOL_MODELS", {})
	var animated_ids: Array[String] = ["pitchfork", "watering_can", "fertilizer", "medkit"]
	var configs_ok := animations.size() == animated_ids.size()
	for item_id in animated_ids:
		var config: Dictionary = animations.get(item_id, {})
		var duration := float(config.get("duration", 0.0))
		var rotation: Vector3 = config.get("rotation_degrees", Vector3.ZERO)
		var offset: Vector3 = config.get("offset", Vector3.ZERO)
		configs_ok = configs_ok and duration > 0.0 and duration <= 0.40 and (rotation.length() > 0.0 or offset.length() > 0.0)
		if item_id == "pitchfork":
			var pitchfork: Dictionary = tool_models.get("pitchfork", {})
			configs_ok = configs_ok and absf(duration - 0.4) <= 0.001 and rotation.length() < 0.001 and offset.z <= -0.20 and absf(float(pitchfork.get("yaw", 0.0)) - 180.0) < 0.001 and absf(float(pitchfork.get("pitch", 999.0))) < 0.001
		elif item_id == "medkit":
			configs_ok = configs_ok and rotation.x > 0.0 and offset.z > 0.0
		else:
			configs_ok = configs_ok and duration <= 0.35
			configs_ok = configs_ok and rotation.x < 0.0 and offset.z < 0.0
	_expect_bool("D-037 use animation configs cover four tools with directional poses (pitchfork 0.4s forward thrust)", configs_ok, true)

	var tool_src := FileAccess.get_file_as_string("res://Scripts/player/PlayerTool.gd")
	var emits_ok := tool_src.contains("tool_used.emit(\"pitchfork\")") and tool_src.contains("tool_used.emit(\"watering_can\")") and tool_src.contains("tool_used.emit(\"fertilizer\")") and tool_src.contains("tool_used.emit(\"medkit\")")
	_expect_bool("D-037 PlayerTool emits tool_used for pitchfork/watering_can/fertilizer/medkit", emits_ok, true)

	RunState.reset_run()
	var player := PLAYER_SCENE.instantiate() as Node3D
	add_child(player)
	var vm := player.get_node("Head/Camera3D/ViewModel") as Node3D
	var mount := vm.get_node("Mount") as Node3D
	var runtime_failures: Array[String] = []
	for item_id in animated_ids:
		RunState.reset_run()
		RunState.add_item(item_id)
		RunState.select_slot(0)
		vm.call("_process", 0.0)
		var pivot: Vector3 = (tool_models.get(item_id, {}) as Dictionary).get("target_center", Vector3.ZERO)
		var duration := float((animations.get(item_id, {}) as Dictionary).get("duration", 0.25))
		vm.call("_on_tool_used", item_id)
		vm.call("_process", duration * 0.5)
		var center_now: Vector3 = mount.transform * pivot
		var direction_ok := true
		if item_id == "pitchfork":
			direction_ok = mount.rotation.length() < 0.001 and (pivot.z - center_now.z) > 0.20
		elif item_id == "medkit":
			direction_ok = mount.rotation.x > 0.0 and center_now.z > pivot.z
		else:
			direction_ok = mount.rotation.x < 0.0 and center_now.z < pivot.z
		var moved_ok := false
		if item_id == "pitchfork":
			moved_ok = (center_now - pivot).length() > 0.20
		else:
			moved_ok = mount.rotation.length() > 0.01 and (center_now - pivot).length() > 0.001
		var active_ok := bool(vm.call("is_use_animation_active"))
		vm.call("_process", duration + 0.1)
		var settled_ok := not bool(vm.call("is_use_animation_active")) and mount.transform.is_equal_approx(Transform3D.IDENTITY)
		if not (direction_ok and moved_ok and active_ok and settled_ok):
			runtime_failures.append("%s(dir=%s moved=%s active=%s settled=%s)" % [item_id, str(direction_ok), str(moved_ok), str(active_ok), str(settled_ok)])
	_expect_bool("D-037 all four tools animate visibly and settle back (failed: %s)" % str(runtime_failures), runtime_failures.is_empty(), true)

	RunState.reset_run()
	RunState.add_item("medkit")
	RunState.add_item("pitchfork")
	RunState.select_slot(0)
	vm.call("_process", 0.0)
	vm.call("_on_tool_used", "medkit")
	RunState.remove_item_at(0)
	vm.call("_process", 0.05)
	var deferred_ok := str(vm.call("get_current_item_id")) == "medkit" and bool(vm.call("is_use_animation_active")) and RunState.get_selected_item_id() == "pitchfork"
	vm.call("_process", 0.5)
	var switched_ok := str(vm.call("get_current_item_id")) == "pitchfork" and not bool(vm.call("is_use_animation_active"))
	_expect_bool("D-037 consumed-item animation plays before switching to auto-selected item", deferred_ok and switched_ok, true)

	player.queue_free()
	RunState.reset_run()
