extends Interactable
## NPC「阿豆」（D-021 接管交付；D-022 F 打开交付面板；D-023 改为 2D 头顶气泡阶段对话）
##
## D-023 口径：
## - E：只操作气泡/结算（旧对话面板已删除）。气泡隐藏时显示当前组当前句（不前进）；气泡显示中 → 下一句（组内循环回第 1 句）。
##   首次在阿豆旁按 E 置 RunState.guide_met=true（自动首显不算聊过）。不暂停、不改鼠标、不切输入模式。
## - 气泡：2D 头顶投影（SpeechBubble；锚点 BubbleAnchor ~2.3m）；玩家在 bubble_visible_range 内才显示；
##   离开范围 / 自动售货机·物品栏·结算任一暂停面板打开 / 死亡（失败结算）/ 切场景 → 隐藏；不设超时；隐藏不清句子进度。
##   阿豆不在镜头内/相机后方 → 只是投影隐藏（逻辑 active 保留）；此时按 E 不跳过未读句，转向阿豆后自动可见。
## - 自动首显：新进程开局约 0.75s 显示组 0 第 1 句（不暂停、可走开；只发生一次；R 重开不自动显示）。
##   headless 与 --shot 默认跳过；--tutorial 强制；测试可 allow_headless_auto_open=true。
## - 组切换：RunState.get_guide_group() 变化 → 句子进度归 0、隐藏气泡；除“交付面板关闭后组 0→1 且在范围内”
##   自动显示组 1 第 1 句外，其余组切换只亮头顶「!」，等玩家按 E。
## - 头顶「!」（Marker Label3D）：RunState.has_unread_guide_content() 且气泡未显示时可见；
##   自动首显后 guide_met 仍 false → 气泡隐藏/离开后「!」仍亮，直到首次按 E；阶段 4 保持到通关结算打开。
## - 阶段 4（boss_defeated）：E 显示最后一句（提示“按 E 结算 ▸”）；再按 E → 隐藏气泡并打开 ResultPanel（open()；
##   置 boss_result_shown）；ESC 关闭后可重复（E 显示最后一句 → E 再开结算）。
## - F：secondary_interact() → 打开 InventoryPanel 交付模式（D-022 不变）；deliver() 仅兼容/调试。
## 三层拆分（D-008）：逻辑根（本脚本）+ Visual 子场景（Astronaut + AnimationPlayer，无碰撞）+
## 碰撞（StaticBody3D/CollisionShape3D，layer 1）+ 锚点 + VisualController；本脚本不操作 Visual 内部动画/网格。
## 气泡属 UI 层（SpeechBubble，CanvasLayer），本脚本只通过其公开方法更新文本/目标。

## 首次自动显示延迟（秒；仅在全新进程、尚未自动显示/尚未聊过/组 0 时生效）
@export var auto_open_delay: float = 0.75
## 测试用：headless 下也允许自动显示（正常 headless check/测试不自动冒泡）
@export var allow_headless_auto_open: bool = false
## 气泡可见/自动隐藏范围（米；建议 interaction_range 2.8 + 0.8 ≈ 3.6，可导出配置）
@export var bubble_visible_range: float = 3.6

const HINT_CONTINUE := "按 E 继续 ▸"
const HINT_SETTLE := "按 E 结算 ▸"
const PROMPT_NORMAL := "按 E 与%s对话 · 按 F 交付核心/蘑菇"
const PROMPT_CONTINUE := "按 E 继续 · 按 F 交付核心/蘑菇"
const PROMPT_SETTLE := "按 E 结算 · 按 F 交付核心/蘑菇"
const RESULT_PANEL_MISSING_TOAST := "结算面板未加载（场景缺少 ResultPanel）"

var _marker: Label3D = null
var _speech_bubble: Node = null
var _player: Node3D = null
## 当前对话组（与 RunState.get_guide_group() 同步；变化时重置句子进度并隐藏气泡）
var _group: int = 0
## 当前组内句子索引（0 起；隐藏不清）
var _sentence_index: int = 0
## 气泡是否逻辑显示（= SpeechBubble.visible；headless/离屏时内层内容安全隐藏但逻辑仍为 true）
var _bubble_active: bool = false
## 交付面板：打开时记录当时组号；关闭时若组 0→1 且仍在范围内，自动显示组 1 第 1 句（Q7）
var _inventory_panel: Node = null
var _group_at_inventory_open: int = -1


func _ready() -> void:
	super._ready()
	add_to_group("guide_npc")
	# 暂停（打开自动售货机/物品栏/结算等）时仍需隐藏气泡/刷新「!」；本节点不暂停游戏、不改鼠标
	process_mode = Node.PROCESS_MODE_ALWAYS
	_marker = get_node_or_null("Marker") as Label3D
	_group = RunState.get_guide_group()
	_refresh_marker()
	_ensure_inventory_connection.call_deferred()
	_auto_show_initial.call_deferred()


func _process(_delta: float) -> void:
	refresh_state()


# ================================================================ 基础交互（E / F / 提示）

## HUD 交互提示（InteractionComponent 每物理帧在玩家进入 interaction_range 时读取）
## 只有气泡真正投影在屏幕上时才提示“继续/结算”；背对阿豆（气泡被镜头规则隐藏）时显示正常提示。
func get_prompt(_player: Node) -> String:
	if _is_bubble_effectively_visible():
		if _group == 4 and RunState.boss_defeated:
			return PROMPT_SETTLE
		return PROMPT_CONTINUE
	return PROMPT_NORMAL % TutorialDialogue.GUIDE_NAME


## E：显示当前句 / 下一句 / 阶段 4 打开通关结算。不暂停、不改鼠标。
func interact(_player: Node) -> void:
	if not is_inside_tree():
		return
	# 暂停面板打开期间不响应 E（InteractionComponent 已屏蔽；直接调用也守一下）
	if get_tree().paused or _blocking_panel_open():
		return
	_find_player()
	_find_bubble()
	_sync_group()
	# 第一次在阿豆旁按 E → 记为“聊过”（自动首显不置此标记）
	if not RunState.guide_met:
		RunState.guide_met = true
	# “气泡显示中”以玩家实际能看到气泡为准：背对/阿豆不在镜头内时按 E 不会跳过未读句，
	# 仍按“隐藏时显示当前句”处理（逻辑气泡保持 active，转向阿豆后即可看到当前句）。
	var shown := _is_bubble_effectively_visible()
	if _group == 4 and RunState.boss_defeated and shown:
		# 阶段 4：气泡正显示最后一句时，再按一次 E → 隐藏气泡并打开结算；ESC 关闭后可重复
		if _open_result_panel():
			_set_bubble_active(false)
		_refresh_marker()
		return
	if shown:
		# 显示中：下一句；组内循环
		var count := TutorialDialogue.get_sentence_count(_group)
		if count > 0:
			_sentence_index = wrapi(_sentence_index + 1, 0, count)
		_show_current_sentence()
	else:
		# 隐藏时：显示当前句（不前进）
		_show_current_sentence()
	_refresh_marker()


## F（次级交互，D-022）：打开物品栏交付模式（不直接卖光）；返回 true 表示已处理（PlayerTool 不再走施肥）。
## 无可卖物时不打开面板，toast 提示；找不到 InventoryPanel 时 toast 提示。
func secondary_interact(_player: Node) -> bool:
	if RunState.core_count() + RunState.elite_core_count() + RunState.mushroom_count <= 0:
		show_toast("背包里没有核心或蘑菇（打怪掉核心 / 地上采蘑菇）")
		return true
	var inventory := get_tree().get_first_node_in_group("inventory_panel")
	if inventory == null or not inventory.has_method("open_deliver"):
		show_toast("物品栏面板未加载（场景缺少 InventoryPanel）")
		return true
	var opened := bool(inventory.call("open_deliver"))
	if not opened:
		show_toast("无法打开交付面板（可能有其它面板打开）")
	return true


## D-021 旧“一次卖光”入口：仅保留为兼容/调试用（F 不调用；出售统一走 InventoryPanel → deliver_selected）。
func deliver(_player: Node = null) -> Dictionary:
	var result: Dictionary = RunState.deliver_cores_and_mushrooms()
	var normal_count := int(result.get("normal_count", 0))
	var elite_count := int(result.get("elite_count", 0))
	var mushroom_count := int(result.get("mushroom_count", 0))
	if normal_count <= 0 and elite_count <= 0 and mushroom_count <= 0:
		show_toast("背包里没有核心或蘑菇（打怪掉核心 / 地上采蘑菇）")
		return result
	Sfx.play_recycle()
	show_toast("交付 基础核心 %d + 强化核心 %d + 蘑菇 %d：+%d 金（当前金币 %d）" % [
		normal_count,
		elite_count,
		mushroom_count,
		int(result.get("gold", 0)),
		RunState.gold,
	])
	return result


# ================================================================ 状态同步（组切换 / 范围 / 面板 / 「!」）

## 供测试/调试主动同步（_process 每帧调用）：刷新玩家/气泡引用、组切换、遮挡/范围隐藏、Markers
func refresh_state() -> void:
	if not is_inside_tree():
		return
	_find_player()
	_find_bubble()
	_ensure_inventory_connection()
	_sync_group_and_overlays()
	_refresh_marker()


## 当前组变化时：句子进度归 0、隐藏气泡；不自动显示（组 1 的自动显示只由交付面板关闭触发）
func _sync_group() -> void:
	var current := RunState.get_guide_group()
	if current == _group:
		return
	_group = current
	_sentence_index = 0
	_set_bubble_active(false)


func _sync_group_and_overlays() -> void:
	_sync_group()
	# 交付面板可能已经可见但 opened 信号尚未被记到（例如连接稍晚）：补记打开时组号
	if _inventory_panel != null and is_instance_valid(_inventory_panel) and bool(_inventory_panel.get("visible")):
		if _group_at_inventory_open < 0:
			_group_at_inventory_open = _group
	if _is_blocked():
		# 任意暂停面板（自动售货机/物品栏/交付/结算）或树暂停 → 隐藏并收起气泡（进度保留；关闭后不自动恢复）
		if _bubble_active:
			_set_bubble_active(false)
		return
	# 玩家离开范围 → 隐藏并收起（回来需按 E；进度保留）。
	# 相机遮挡（阿豆不在镜头内/在相机后方）只让气泡“投影隐藏”（逻辑 active 保留）：
	# 此时 E 仍按“隐藏→显示当前句”处理，不会在背对时跳过未读句；转向阿豆后气泡自动可见。
	if _bubble_active and not is_player_in_bubble_range():
		_set_bubble_active(false)


func _is_blocked() -> bool:
	if not is_inside_tree():
		return true
	return get_tree().paused or _blocking_panel_open()


func _blocking_panel_open() -> bool:
	if not is_inside_tree():
		return false
	for group_name in ["shop_panel", "inventory_panel", "result_panel"]:
		var panel := get_tree().get_first_node_in_group(group_name)
		if panel != null and bool(panel.get("visible")):
			return true
	return false


## 头顶「!」：有未读内容且气泡未（在屏幕上）显示（气泡显示中隐藏；其余时候满足条件就显示）
func _refresh_marker() -> void:
	if _marker != null:
		_marker.visible = RunState.has_unread_guide_content() and not _is_bubble_effectively_visible()


## 气泡是否“对玩家可见”（逻辑 active 且阿豆在镜头内；headless/无相机时按 active 处理，便于测试）
func _is_bubble_effectively_visible() -> bool:
	return _bubble_active and is_npc_in_camera_view()


# ================================================================ 气泡显示 / 隐藏

func _find_bubble() -> void:
	if not is_inside_tree():
		return
	var found := get_tree().get_first_node_in_group("speech_bubble")
	if found == _speech_bubble:
		return
	_speech_bubble = found
	# 气泡节点可能在 NPC 之后才进树：逻辑上已显示时补推当前文本
	if _speech_bubble != null and _bubble_active:
		_push_bubble_text()
	elif _speech_bubble != null and not _bubble_active and bool(_speech_bubble.get("visible")):
		# 安全兜底：气泡不应在 NPC 逻辑隐藏时仍显示
		_speech_bubble.call("hide_bubble")


func _show_current_sentence() -> void:
	_find_bubble()
	_group = RunState.get_guide_group()
	var count := TutorialDialogue.get_sentence_count(_group)
	if count <= 0:
		return
	_sentence_index = wrapi(_sentence_index, 0, count)
	# 显示任一句 → 该组视为已读（「!」条件：新组第一句被显示后熄灭）
	RunState.mark_guide_group_seen(_group)
	_set_bubble_active(true)


func _set_bubble_active(active: bool) -> void:
	_bubble_active = active
	if active:
		_push_bubble_text()
	elif _speech_bubble != null and is_instance_valid(_speech_bubble):
		_speech_bubble.call("hide_bubble")
	_refresh_marker()


func _push_bubble_text() -> void:
	if _speech_bubble != null and is_instance_valid(_speech_bubble) and _speech_bubble.has_method("show_bubble"):
		_speech_bubble.call("show_bubble", TutorialDialogue.GUIDE_NAME, _current_text(), _current_hint(), self)


func _current_text() -> String:
	return TutorialDialogue.get_sentence(_group, _sentence_index)


func _current_hint() -> String:
	if _group == 4:
		return HINT_SETTLE
	return HINT_CONTINUE


## 阶段 4 第二次 E：打开通关结算（ResultPanel.open 置 boss_result_shown/暂停）；面板缺失时保留气泡并 toast
func _open_result_panel() -> bool:
	var panel := get_tree().get_first_node_in_group("result_panel")
	if panel == null or not panel.has_method("open"):
		show_toast(RESULT_PANEL_MISSING_TOAST)
		return false
	_set_bubble_active(false)
	panel.call("open")
	return true


func _find_player() -> void:
	if not is_inside_tree():
		return
	if _player != null and is_instance_valid(_player) and _player.is_inside_tree():
		return
	_player = get_tree().get_first_node_in_group("player") as Node3D


## 玩家是否在气泡范围内（无 player 节点时视为在范围内，便于单测/隔离实例化；真实关卡总有 Player）
func is_player_in_bubble_range() -> bool:
	_find_player()
	if _player == null or not is_instance_valid(_player):
		return true
	return global_position.distance_to(_player.global_position) <= bubble_visible_range


## NPC 是否在镜头内（与 SpeechBubble 的投影判定一致；headless 或无相机时返回 true，让逻辑/测试可运行）
func is_npc_in_camera_view() -> bool:
	if DisplayServer.get_name() == "headless":
		return true
	if not is_inside_tree():
		return false
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return true
	var anchor_node := get_node_or_null("BubbleAnchor") as Node3D
	var anchor_world := global_position + Vector3(0.0, 2.3, 0.0)
	if anchor_node != null:
		anchor_world = anchor_node.global_position
	var center_world := global_position + Vector3(0.0, 1.0, 0.0)
	if camera.is_position_behind(anchor_world) or camera.is_position_behind(center_world):
		return false
	var view_size := get_viewport().get_visible_rect().size
	if view_size.x <= 0.0 or view_size.y <= 0.0:
		return true
	var center_screen := camera.unproject_position(center_world)
	return Rect2(Vector2.ZERO, view_size).grow(48.0).has_point(center_screen)


# ================================================================ 交付面板联动（Q7：组 0→1 自动首显）

func _ensure_inventory_connection() -> void:
	if not is_inside_tree():
		return
	var inventory := get_tree().get_first_node_in_group("inventory_panel")
	if inventory == null or inventory == _inventory_panel:
		return
	_inventory_panel = inventory
	if _inventory_panel.has_signal("opened") and not _inventory_panel.is_connected("opened", _on_inventory_opened):
		_inventory_panel.connect("opened", _on_inventory_opened)
	if _inventory_panel.has_signal("closed") and not _inventory_panel.is_connected("closed", _on_inventory_closed):
		_inventory_panel.connect("closed", _on_inventory_closed)


func _on_inventory_opened() -> void:
	# 交付/查看面板打开：记录当时组号，并立即收起气泡（暂停面板期间隐藏）
	_group_at_inventory_open = RunState.get_guide_group()
	_sync_group()
	if _bubble_active:
		_set_bubble_active(false)
	_refresh_marker()


func _on_inventory_closed() -> void:
	if not is_inside_tree():
		return
	var current := RunState.get_guide_group()
	if current != _group:
		_group = current
		_sentence_index = 0
		_set_bubble_active(false)
	# Q7：交付面板关闭后，若组 0→1 且玩家仍在阿豆旁、无任何暂停/面板 → 自动显示组 1 第 1 句；
	# 不在范围或面板打开 → 不显示，只亮「!」。其他路径的组切换不自动显示。
	if current == 1 and _group_at_inventory_open == 0 and RunState.guide_mushroom_delivered and not _is_blocked() and is_player_in_bubble_range():
		_group = 1
		_sentence_index = 0
		_show_current_sentence()
	else:
		_refresh_marker()


# ================================================================ 首次自动显示

## 首次自动显示：新进程开局约 0.75s 显示组 0 第 1 句（只发生一次；不暂停、不改鼠标、不置 guide_met）。
## 保护：headless（check/测试）与 --shot 截图默认跳过；--tutorial 强制（delay 0）；allow_headless_auto_open 供测试。
## 若到点时被暂停面板/距离挡住则等待条件满足（组已变/已聊过/已显示过则放弃）。
func _auto_show_initial() -> void:
	if RunState.guide_auto_shown:
		return
	if _should_skip_auto_open():
		return
	# 先等一帧，确保 Level01 的 Player / SpeechBubble / InventoryPanel 都已进树
	await get_tree().process_frame
	if not is_inside_tree():
		return
	var forced := _is_tutorial_forced()
	var delay := 0.0 if forced else auto_open_delay
	if delay > 0.0:
		await get_tree().create_timer(delay).timeout
	while is_inside_tree():
		if RunState.guide_auto_shown:
			return
		if RunState.guide_met:
			return
		if RunState.get_guide_group() != 0:
			return
		_sync_group()
		if not _is_blocked() and is_player_in_bubble_range():
			if not _bubble_active:
				_sentence_index = 0
				_show_current_sentence()
			else:
				_push_bubble_text()
			RunState.guide_auto_shown = true
			_refresh_marker()
			print("[guide_npc] 首次自动显示（组 0 第 1 句，不暂停；guide_met 仍为 %s）" % str(RunState.guide_met))
			return
		await get_tree().create_timer(0.25).timeout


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


# ================================================================ 只读/调试接口（测试与截图工具用）

## 逻辑气泡是否打开（headless 测试用；真实窗口下还受镜头投影影响）
func is_bubble_visible() -> bool:
	return _bubble_active


## 气泡当前是否对玩家可见（逻辑打开且阿豆在镜头内；headless/无相机时等同 is_bubble_visible）
func is_bubble_on_screen() -> bool:
	return _is_bubble_effectively_visible()


func is_marker_visible() -> bool:
	return _marker != null and _marker.visible


func has_unread_guide_content() -> bool:
	return RunState.has_unread_guide_content()


func get_current_group() -> int:
	return _group


func get_current_sentence_index() -> int:
	return _sentence_index


func get_current_sentence() -> String:
	return _current_text()


func get_bubble_hint() -> String:
	return _current_hint()


func is_bubble_range_configured() -> bool:
	return bubble_visible_range >= interaction_range
