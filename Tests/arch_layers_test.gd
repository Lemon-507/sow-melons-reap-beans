extends Node
## 架构分层守卫（D-008）：实例化实体场景，断言「逻辑 / Visual / 碰撞」三层结构与事件契约。
##
## 运行：powershell -ExecutionPolicy Bypass -File tools/dev.ps1 check `
##          -Scene res://Tests/arch_layers_test.tscn -Frames 120 -NoImport
##
## 迁移新的实体场景后，把它加进对应检查即可自动纳入回归（M2 覆盖 Plot/Monster，M3 扩 Boss/Pest）。
## D-023：阿豆改为 2D 头顶气泡（SpeechBubble）；气泡是非实体 UI（CanvasLayer），不参与三层实体契约，
## 单独用「非实体 UI 守卫」检查（CanvasLayer / 纯 Label 无按钮 / mouse_filter=IGNORE / 无 dialogue_panel 组）。

const PLOT_SCENE := preload("res://Scenes/Props/Plot.tscn")
const MONSTER_SCENE := preload("res://Scenes/Props/Monster.tscn")
const BOSS_SCENE := preload("res://Scenes/Props/Boss.tscn")
const MUSHROOM_SCENE := preload("res://Scenes/Props/Mushroom.tscn")
const PEST_SCENE := preload("res://Scenes/Props/Pest.tscn")
const GUIDE_SCENE := preload("res://Scenes/Props/GuideNPC.tscn")
const SPEECH_BUBBLE_SCENE := preload("res://Scenes/UI/SpeechBubble.tscn")

var _failed: bool = false


func _ready() -> void:
	_check_common(PLOT_SCENE, "Plot.tscn")
	_check_plot_contract(PLOT_SCENE)
	_check_common(MONSTER_SCENE, "Monster.tscn")
	_check_monster_contract(MONSTER_SCENE)
	_check_common(BOSS_SCENE, "Boss.tscn")
	_check_boss_contract(BOSS_SCENE)
	_check_pest_contract(PEST_SCENE)
	_check_mushroom_contract(MUSHROOM_SCENE)
	_check_common(GUIDE_SCENE, "GuideNPC.tscn")
	_check_guide_contract(GUIDE_SCENE)
	_check_speech_bubble_contract(SPEECH_BUBBLE_SCENE)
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


## 小蘑菇：轻量采集物（Area3D 逻辑根 + Visual，碰撞层 2，属于 mushrooms 组）
## D-018：继承 Interactable 接入 E 键交互（加入 interactables 组，提示含"按 E"）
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
	_expect(mushroom is Interactable, "Mushroom.tscn 继承 Interactable（E 交互）")
	_expect(mushroom.is_in_group("interactables"), "Mushroom.tscn 加入 interactables 组")
	_expect(str(mushroom.call("get_prompt", null)).contains("按 E"), "Mushroom.tscn 交互提示含按 E")
	mushroom.queue_free()

## NPC 阿豆（D-021；D-023 改为气泡阶段对话）：Interactable 逻辑根 + 交互组 + E 气泡对话 / F 交付 +
## 碰撞 layer 1 + 头顶「!」+ 气泡锚点 BubbleAnchor + 视觉模型
func _check_guide_contract(scene: PackedScene) -> void:
	var guide: Node = scene.instantiate()
	add_child(guide)
	_expect(guide is Interactable, "GuideNPC.tscn 继承 Interactable（E 交互）")
	_expect(guide.is_in_group("interactables"), "GuideNPC.tscn 加入 interactables 组")
	_expect(float(guide.get("interaction_range")) >= 2.5, "GuideNPC.tscn 交互距离约 2.8m")
	var prompt := str(guide.call("get_prompt", null))
	_expect(prompt.contains("按 E") and prompt.contains("按 F"), "GuideNPC 提示含按 E 与按 F")
	_expect(guide.has_method("secondary_interact"), "GuideNPC 提供 F 次级交互 secondary_interact()")
	_expect(guide.has_method("deliver"), "GuideNPC 提供交付 API deliver()")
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
	var entity_groups := ["interactables", "plots", "monsters", "boss", "cores", "mushrooms", "pests", "guide_npc", "player"]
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


func _expect(condition: bool, label: String) -> void:
	if not condition:
		_failed = true
	print("[arch_layers_test] %s %s" % ["OK  " if condition else "FAIL", label])
