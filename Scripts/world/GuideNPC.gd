extends Interactable
## NPC「阿豆」（D-021）：
## - E = 对话（首次进入自动开场；之后打开主题菜单重读；开头 3 页 → 主题菜单；ESC 可跳过/关闭）。
## - F = 交付：一次卖光普通核心 + 强化核心 + 蘑菇（取代旧回收站，沿用 RunState 结算 API）。
## - 头顶「!」在 guide_met=false 时显示，首次打开对话后隐藏；首次自动开场延迟约 0.75s。
## 三层拆分（D-008）：逻辑根（本脚本）+ Visual 子场景（Astronaut + AnimationPlayer，无碰撞）+
## 碰撞（StaticBody3D/CollisionShape3D，layer 1，防穿模/蘑菇避障）+ 锚点 + VisualController。
## 逻辑不直接操作 Visual 内部动画节点；玩家 E/F 的按键分发由 InteractionComponent / PlayerTool 负责。

## 自动开场延迟（秒；首次进入 Level01 且尚未见过阿豆时）
@export var auto_open_delay: float = 0.75
## 测试用：headless 下也允许自动开场（正常 headless 测试/check 不弹，避免暂停干扰）
@export var allow_headless_auto_open: bool = false

var _marker: Label3D = null


func _ready() -> void:
	super._ready()
	add_to_group("guide_npc")
	_marker = get_node_or_null("Marker") as Label3D
	_refresh_marker()
	_connect_panel_signals.call_deferred()
	_auto_open.call_deferred()


func _process(_delta: float) -> void:
	_refresh_marker()


func _refresh_marker() -> void:
	if _marker != null:
		_marker.visible = not RunState.guide_met


## HUD 交互提示（由 InteractionComponent 在玩家进入 interaction_range 时读取）
func get_prompt(_player: Node) -> String:
	return "按 E 与%s对话 · 按 F 交付核心/蘑菇" % TutorialDialogue.GUIDE_NAME


## E：打开对话（首次 = 开场 3 页；之后 = 主题菜单，可重读）
func interact(_player: Node) -> void:
	var panel := get_tree().get_first_node_in_group("dialogue_panel")
	if panel == null or not panel.has_method("open"):
		show_toast("对话面板未加载（场景缺少 DialoguePanel）")
		return
	panel.call("open", not RunState.guide_met)
	_refresh_marker()


## F（次级交互）：交付核心与蘑菇；返回 true 表示已处理（PlayerTool 不再走施肥）
func secondary_interact(_player: Node) -> bool:
	deliver()
	return true


## 一次卖光背包里的普通核心 + 强化核心 + 蘑菇（沿用 RunState 结算 API；无货时只提示不报错）
func deliver(_player: Node = null) -> Dictionary:
	var result: Dictionary = RunState.deliver_cores_and_mushrooms()
	var normal_count := int(result.get("normal_count", 0))
	var elite_count := int(result.get("elite_count", 0))
	var mushroom_count := int(result.get("mushroom_count", 0))
	if normal_count <= 0 and elite_count <= 0 and mushroom_count <= 0:
		show_toast("背包里没有核心或蘑菇（打怪掉核心 / 地上采蘑菇）")
		return result
	Sfx.play_recycle()
	show_toast("交付 普通核心 %d + 强化核心 %d + 蘑菇 %d：+%d 金（当前金币 %d）" % [
		normal_count,
		elite_count,
		mushroom_count,
		int(result.get("gold", 0)),
		RunState.gold,
	])
	return result


## 自动开场：guide_met=false 且场景里有 DialoguePanel 时打开开场对话（只首次；结果/失败面板打开时不弹）。
## 自动化保护：headless（check/测试）与 --shot 截图默认不弹（除非 --tutorial 强制或测试显式允许）。
func _auto_open() -> void:
	var forced := _is_tutorial_forced()
	var delay := 0.0 if forced else auto_open_delay
	if delay > 0.0:
		await get_tree().create_timer(delay).timeout
	else:
		await get_tree().process_frame
	for _attempt in range(8):
		if not is_inside_tree() or RunState.guide_met:
			return
		if get_tree().paused:
			# 例如玩家抢先打开了商店：稍后再试（不抢焦点）
			await get_tree().create_timer(0.25).timeout
			continue
		if _should_skip_auto_open() or _result_panel_open():
			return
		if not is_inside_tree():
			return
		var panel := get_tree().get_first_node_in_group("dialogue_panel")
		if panel == null or not panel.has_method("open"):
			return
		var was_opened := bool(panel.call("open", true))
		_refresh_marker()
		if was_opened:
			print("[guide_npc] 首次自动开场：DialoguePanel 已打开")
		return


## 对话面板可能在本 NPC 之后才进树（Level01 中 DialoguePanel 在 UI 段）：deferred 连接它的 opened 信号，
## 这样即使对话把游戏暂停（NPC 的 _process 停止），「!」也会在首次打开对话时立刻隐藏。
func _connect_panel_signals() -> void:
	if not is_inside_tree():
		return
	var panel := get_tree().get_first_node_in_group("dialogue_panel")
	if panel != null and panel.has_signal("opened") and not panel.is_connected("opened", _on_dialogue_opened):
		panel.connect("opened", _on_dialogue_opened)


func _on_dialogue_opened() -> void:
	_refresh_marker()


func _should_skip_auto_open() -> bool:
	if DisplayServer.get_name() == "headless" and not allow_headless_auto_open:
		return true
	var devtools := get_node_or_null("/root/DevTools")
	if devtools != null and devtools.has_method("is_tutorial_suppressed") and bool(devtools.call("is_tutorial_suppressed")):
		return true
	return false


func _is_tutorial_forced() -> bool:
	var devtools := get_node_or_null("/root/DevTools")
	if devtools != null and devtools.has_method("is_tutorial_forced"):
		return bool(devtools.call("is_tutorial_forced"))
	return false


func _result_panel_open() -> bool:
	var panel := get_tree().get_first_node_in_group("result_panel")
	return panel != null and bool(panel.get("visible"))
