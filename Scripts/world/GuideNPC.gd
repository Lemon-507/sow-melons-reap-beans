extends Interactable
## NPC「阿豆」（D-021 接管交付；D-023 改为 2D 头顶气泡阶段对话；D-025 F 改为直接交付当前选中物品；
## D-026 改为「击败霸主 → 拾取霸主核心 → 在阿豆旁按 F 交付 → 立即显示通关结算」）
##
## D-023/D-025 口径：
## - E：只操作气泡/结算（旧对话面板已删除）。气泡隐藏时显示当前组当前句（不前进）；气泡显示中 → 下一句（组内循环回第 1 句）。
##   首次在阿豆旁按 E 置 RunState.guide_met=true（自动首显不算聊过）。不暂停、不改鼠标、不切输入模式。
## - 气泡：2D 头顶投影（SpeechBubble；锚点 BubbleAnchor ~2.3m）；玩家在 bubble_visible_range 内才显示；
##   离开范围 / 自动售货机·结算任一暂停面板打开 / 死亡（失败结算）/ 切场景 → 隐藏；不设超时；隐藏不清句子进度。
##   阿豆不在镜头内/相机后方 → 只是投影隐藏（逻辑 active 保留）；此时按 E 不跳过未读句，转向阿豆后自动可见。
## - 自动首显：新进程开局约 0.75s 显示组 0 第 1 句（不暂停、可走开；只发生一次；R 重开不自动显示）。
##   headless 与 --shot 默认跳过；--tutorial 强制；测试可 allow_headless_auto_open=true。
## - 组切换：RunState.get_guide_group() 变化 → 句子进度归 0、隐藏气泡；除“交付蘑菇后组 0→1 且在范围内”
##   自动显示组 1 第 1 句外，其余组切换只亮头顶「!」，等玩家按 E。
## - 头顶「!」（Marker Label3D）：RunState.has_unread_guide_content() 且气泡未显示时可见；
##   自动首显后 guide_met 仍 false → 气泡隐藏/离开后「!」仍亮，直到首次按 E；阶段 4 保持到通关结算打开。
## - 阶段 4（boss_defeated）与 D-026 结算闸门：
##   * 交付前（boss_result_shown=false）：E 只显示/轮播最后一句（提示「按 E 继续 ▸」），绝不打开 ResultPanel。
##   * 选中霸主核心（boss_core）时按 F：先确认 ResultPanel 存在（缺失则 toast 且不消耗核心）→ 移除选中的
##     霸主核心（不折金币、不加金币）→ 标组 4 已读、收起气泡 → 立即 ResultPanel.open()（置 boss_result_shown）。
##   * 结算打开后（boss_result_shown=true）：ESC 关闭后提示恢复「按 E 结算 ▸」，E 可重看最后一句，再按 E 重开结算。
##   * 其余金币可交付物（基础/强化核心、蘑菇、胡萝卜、南瓜）仍走 RunState.deliver_selected_item()。
## - F：secondary_interact() 由 PlayerTool 在 ≤ interaction_range 时调用；不检查与阿豆距离。
##   金币交付成功/空槽/不可交付只 toast、不开面板；霸主核心交付直接打开结算（成功后不弹金币 toast）。
## - 组 0→1 自动显示：监听 RunState.mushroom_delivered（交付蘑菇成功时 emit），不再依赖任何面板关闭。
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
const PROMPT_NORMAL := "按 E 与%s对话 · 按 F 交付选中物品"
const PROMPT_CONTINUE := "按 E 继续 · 按 F 交付选中物品"
const PROMPT_SETTLE := "按 E 结算 · 按 F 交付选中物品"
const RESULT_PANEL_MISSING_TOAST := "结算面板未加载（场景缺少 ResultPanel）"
const DELIVER_EMPTY_TOAST := "请先选中要交付的物品（1-5 选择物品栏）"
const DELIVER_NOT_DELIVERABLE_TOAST := "%s 不能交给阿豆（可交付：基础核心、强化核心、蘑菇、胡萝卜、南瓜、霸主核心）"
const BOSS_CORE_ID := "boss_core"

var _marker: Label3D = null
var _speech_bubble: Node = null
var _player: Node3D = null
## 当前对话组（与 RunState.get_guide_group() 同步；变化时重置句子进度并隐藏气泡）
var _group: int = 0
## 当前组内句子索引（0 起；隐藏不清）
var _sentence_index: int = 0
## 气泡是否逻辑显示（= SpeechBubble.visible；headless/离屏时内层内容安全隐藏但逻辑仍为 true）
var _bubble_active: bool = false


func _ready() -> void:
	super._ready()
	add_to_group("guide_npc")
	# 暂停（打开自动售货机/结算等）时仍需隐藏气泡/刷新「!」；本节点不暂停游戏、不改鼠标
	process_mode = Node.PROCESS_MODE_ALWAYS
	_marker = get_node_or_null("Marker") as Label3D
	_group = RunState.get_guide_group()
	_refresh_marker()
	_ensure_mushroom_connection()
	_auto_show_initial.call_deferred()


func _process(_delta: float) -> void:
	refresh_state()


# ================================================================ 基础交互（E / F / 提示）

## HUD 交互提示（InteractionComponent 每物理帧在玩家进入 interaction_range 时读取）
## 只有气泡真正投影在屏幕上时才提示“继续/结算”；背对阿豆（气泡被镜头规则隐藏）时显示正常提示。
func get_prompt(_player: Node) -> String:
	if _is_bubble_effectively_visible():
		if _group == 4 and RunState.boss_defeated:
			return PROMPT_SETTLE if RunState.boss_result_shown else PROMPT_CONTINUE
		return PROMPT_CONTINUE
	return PROMPT_NORMAL % TutorialDialogue.GUIDE_NAME


## E：显示当前句 / 下一句 / 阶段 4 已结算后重开通关结算。不暂停、不改鼠标。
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
	if _group == 4 and RunState.boss_defeated and RunState.boss_result_shown and shown:
		# D-026：只有已经交付过霸主核心（boss_result_shown=true）才允许 E 重新打开结算；
		# 交付前 E 永远只显示/轮播最后一句。ESC 关闭后可重复（E 显示最后一句 → E 再开结算）。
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


## F（D-025/D-026）：直接交付当前选中物品。
## D-026：选中霸主核心时，先确认结算面板，再消耗核心、标组 4 已读、收起气泡并立即打开通关结算。
## 金币可交付物仍调用 RunState.deliver_selected_item()（不打开面板、不暂停、不改鼠标）。
## 暂停或有阻挡面板时返回 false（不动作）；其余情况返回 true（金币交付成功/空槽/不可交付只 toast；boss_core 交付按上面流程）。
## 不检查与阿豆距离、不要求自己是最近可交互对象（由 PlayerTool 的 F 入口判定距离 ≤ interaction_range）。
func secondary_interact(_player: Node) -> bool:
	if not is_inside_tree():
		return false
	if get_tree().paused or _blocking_panel_open():
		return false
	if RunState.get_selected_item_id() == BOSS_CORE_ID:
		_find_bubble()
		var result_panel := get_tree().get_first_node_in_group("result_panel")
		if result_panel == null or not result_panel.has_method("open"):
			# D-026：面板缺失时不消耗核心、不改结算标记，只提示并返回已处理（避免回落金币交付逻辑）。
			show_toast(RESULT_PANEL_MISSING_TOAST)
			return true
		var removed := RunState.remove_item_at(RunState.get_selected_slot())
		if removed.is_empty():
			return true
		# 不折金币、不加金币、不发金币 toast、不触发 mushroom_delivered；组 4 视为已读，气泡收起，直接打开结算。
		RunState.mark_guide_group_seen(4)
		_sync_group()
		_set_bubble_active(false)
		result_panel.call("open")
		_refresh_marker()
		return true
	var result: Dictionary = RunState.deliver_selected_item()
	if bool(result.get("ok", false)):
		Sfx.play_recycle()
		show_toast("交付 %s：+%d 金（当前金币 %d）" % [
			str(result.get("name", "")),
			int(result.get("value", 0)),
			int(result.get("gold_after", RunState.gold)),
		])
		# 非蘑菇可交付物（核心/作物）可能让组号上升：同步组号/收起气泡/刷新「!」；
		# 蘑菇交付的组 0→1 自动显示由 _on_mushroom_delivered 处理（此处 _group 已是 1，不会重复动作）。
		_sync_group()
		_refresh_marker()
		return true
	if str(result.get("reason", "")) == "empty":
		show_toast(DELIVER_EMPTY_TOAST)
		return true
	show_toast(DELIVER_NOT_DELIVERABLE_TOAST % str(result.get("name", "")))
	return true


# ================================================================ 状态同步（组切换 / 范围 / 面板 / 「!」）

## 供测试/调试主动同步（_process 每帧调用）：刷新玩家/气泡引用、组切换、遮挡/范围隐藏、Markers
func refresh_state() -> void:
	if not is_inside_tree():
		return
	_find_player()
	_find_bubble()
	_ensure_mushroom_connection()
	_sync_group_and_overlays()
	_refresh_marker()


## 当前组变化时：句子进度归 0、隐藏气泡；不自动显示（组 1 的自动显示只由蘑菇交付信号触发）
func _sync_group() -> void:
	var current := RunState.get_guide_group()
	if current == _group:
		return
	_group = current
	_sentence_index = 0
	_set_bubble_active(false)


func _sync_group_and_overlays() -> void:
	_sync_group()
	if _is_blocked():
		# 任意暂停面板（自动售货机/结算）或树暂停 → 隐藏并收起气泡（进度保留；关闭后不自动恢复）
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
	for group_name in ["shop_panel", "result_panel"]:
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
		# D-026：组 4 的“结算”提示必须以 boss_result_shown 为闸门；交付前显示“继续”。
		return HINT_SETTLE if RunState.boss_result_shown else HINT_CONTINUE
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


# ================================================================ 蘑菇交付联动（组 0→1 自动首显；D-025）

## 连接 RunState.mushroom_delivered（防重复连接）；RunState 是 autoload，连接在 GuideNPC 释放时自动断开
func _ensure_mushroom_connection() -> void:
	if not is_inside_tree():
		return
	if not RunState.mushroom_delivered.is_connected(_on_mushroom_delivered):
		RunState.mushroom_delivered.connect(_on_mushroom_delivered)


## 交付蘑菇成功（RunState.deliver_selected_item 置 guide_mushroom_delivered 并 emit）：
## - 此前 _group == 0 且当前组为 1、未被暂停/面板挡住、玩家在气泡范围内 → 自动显示组 1 第 1 句
##   （_show_current_sentence 置已读并让气泡逻辑 active；阿豆不在镜头内仍只做投影隐藏；guide_met 保持 false）。
## - 否则：组变化则同步组、句子归 0、收气泡；只按未读条件亮「!」（在范围但被挡/不在范围不显示）。
## - _group 已是 1 时再次卖蘑菇不重复自动显示；只卖核心/作物不 emit 该信号（不进入这里）。
func _on_mushroom_delivered() -> void:
	if not is_inside_tree():
		return
	var current := RunState.get_guide_group()
	if _group == 0 and current == 1 and not _is_blocked() and is_player_in_bubble_range():
		_group = 1
		_sentence_index = 0
		_show_current_sentence()
		return
	if current != _group:
		_group = current
		_sentence_index = 0
		_set_bubble_active(false)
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
	# 先等一帧，确保 Level01 的 Player / SpeechBubble 都已进树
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
