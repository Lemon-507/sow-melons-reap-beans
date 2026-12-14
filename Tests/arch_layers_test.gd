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
	_check_common(GUIDE_SCENE, "GuideNPC.tscn")
	_check_guide_contract(GUIDE_SCENE)
	_check_speech_bubble_contract(SPEECH_BUBBLE_SCENE)
	_check_inventory_panel_removed()
	_check_visual_orientation()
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
	for signal_name in ["phase_changed", "exposed_changed", "hurt", "died", "telegraph_requested", "telegraph_cleared"]:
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
	plot.queue_free()


## 害虫是轻量实体：逻辑根 Area3D + Visual 子场景，不需要 VisualController/锚点
func _check_pest_contract(scene: PackedScene) -> void:
	var pest: Node = scene.instantiate()
	add_child(pest)
	_expect(pest is Area3D, "Pest.tscn 逻辑根是 Area3D")
	var visual: Node = pest.get_node_or_null("Visual")
	_expect(visual != null, "Pest.tscn 有 Visual 子节点")
	if visual != null:
		_expect(not _has_collision(visual), "Pest.tscn Visual 层不含碰撞体")
	_expect(pest.collision_layer == 2, "Pest.tscn 碰撞在 layer 2（实际 %d）" % pest.collision_layer)
	_expect(pest.has_method("take_damage"), "Pest.tscn 保留逻辑 API take_damage()")
	_expect(pest.has_method("get_aim_plot"), "Pest.tscn 保留瞄准解析 get_aim_plot()")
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
	# 静态守卫：删除自动吸附/自动入包（无 ATTACT/PICKUP 半径常数；_physics_process 只旋转视觉；只有 interact 才入栏/销毁）
	var source := FileAccess.get_file_as_string("res://Scripts/world/CorePickup.gd")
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
	# 静态守卫：无自动吸附常数/逻辑；E 交互才入栏并销毁；暂停不响应；不创建碰撞/物理体
	var source := FileAccess.get_file_as_string("res://Scripts/world/ItemPickup.gd")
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
	# D-025 静态守卫：无 InventoryPanel/旧交付面板引用；阻挡面板只认 shop_panel/result_panel；组 0→1 由蘑菇交付信号驱动
	var guide_source := FileAccess.get_file_as_string("res://Scripts/world/GuideNPC.gd")
	_expect(not guide_source.contains("InventoryPanel") and not guide_source.contains("inventory_panel"), "GuideNPC.gd 不再引用 InventoryPanel/inventory_panel")
	_expect(not guide_source.contains("open_deliver") and not guide_source.contains("func deliver("), "GuideNPC.gd 不再有旧交付面板入口 open_deliver()/deliver()")
	_expect(guide_source.contains("mushroom_delivered"), "GuideNPC 组 0→1 自动显示监听 RunState.mushroom_delivered")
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
