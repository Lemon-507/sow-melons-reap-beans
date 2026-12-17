class_name GuideNPC
extends StaticBody3D
## 阿豆：对话气泡、教学组推进、自动首显、E 对话与 F 交付/结算。

const MODEL_PATH := "res://Assets/Models/Characters/Astronaut/Astronaut.glb"
const INTERACT_RANGE := 2.8
const BUBBLE_RANGE := 3.6
const AUTO_FIRST_DELAY := 0.75
const AUTO_RETRY_INTERVAL := 0.25
const HINT_CONTINUE := "按 E 继续 ▸"
const HINT_SETTLE := "按 E 结算 ▸"
const SPEAKER := "阿豆"
const ALERT_POSITION_Y := 2.3

const DIALOGS := [
	[
		"咳……船员！我是阿豆。我们的飞船不小心坠毁了，我们必须重新搜集足够多的能源才能启动飞船！",
		"这个星球具有特殊的环境，部分作物如果种下之后不及时收割，会发生变异！我们或许可以从这些变异的作物里收集能源……",
		"先去采点蘑菇给我，我给你钱之后，可以去自动售货机换种子种地。",
		"最好再买一些防身的东西，比如草叉。",
	],
	[
		"好了，现在赶紧去自动售货机买点胡萝卜种子吧！",
		"种下胡萝卜种子后，需要用喷壶给它浇水。如果不这么做，它会停止生长。",
		"也可以给它施肥，每株作物只能施一次，收获后能多卖 30 金。",
		"植物周围偶尔会出现害虫，用任意一种武器杀死它！不然植物也会停止生长。",
		"胡萝卜成熟后可以直接收获，不过我不建议你那么做。或许你可以等它变异后击败它，看看会发生什么！",
	],
	[
		"是的是的，就是这个！基础核心里面蕴含着宝贵的能源，但还不够……",
		"自动售货机现在已经解锁了南瓜种子，你赶紧去种一下。它不会变异，但如果在同一块地上先种南瓜再种胡萝卜，或许会发生什么意想不到的事情……",
		"也可以顺带用这些核心升级一下你的武器哦！",
	],
	[
		"这个核心蕴藏着远超基础核心的能量，但怎么还是不够，难道……",
		"霸主种子解锁了，但种下它可能发生一些极度危险的事……",
		"可事到如今也只能这样了，种下霸主种子，浇水，施肥，然后用强化核心激活它吧！",
	],
	[
		"干得漂亮，船员！能源够了，我们可以回家了！",
	],
]

var interaction_range: float = INTERACT_RANGE
var bubble_range: float = BUBBLE_RANGE
var face_target: Vector3 = Vector3(0.0, 0.0, 13.0)

var _visual: Node3D
var _bubble_anchor: Node3D
var _alert_label: Label3D
var _active: bool = false
var _line_index: int = 0
var _group: int = 0
var _last_known_group: int = 0
var _auto_pending: bool = false
var _auto_elapsed: float = 0.0
var _next_auto_attempt: float = AUTO_FIRST_DELAY
var _bubble: SpeechBubble = null


func _ready() -> void:
	add_to_group("guide_npc")
	add_to_group("interactables")
	collision_layer = 1
	collision_mask = 0
	var shape_node := CollisionShape3D.new()
	shape_node.name = "CollisionShape3D"
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.38
	capsule.height = 1.9
	shape_node.shape = capsule
	shape_node.position = Vector3(0.0, 0.95, 0.0)
	add_child(shape_node)
	_build_visual()
	_bubble_anchor = Node3D.new()
	_bubble_anchor.name = "BubbleAnchor"
	_bubble_anchor.position = Vector3(0.0, ALERT_POSITION_Y, 0.0)
	add_child(_bubble_anchor)
	_alert_label = Label3D.new()
	_alert_label.name = "AlertLabel"
	_alert_label.text = "!"
	_alert_label.font_size = 96
	_alert_label.pixel_size = 0.0045
	_alert_label.outline_size = 18
	_alert_label.outline_modulate = Color(0.15, 0.08, 0.02, 1.0)
	_alert_label.modulate = Color(1.0, 0.82, 0.25, 1.0)
	_alert_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_alert_label.no_depth_test = true
	_alert_label.position = Vector3(0.0, ALERT_POSITION_Y, 0.0)
	add_child(_alert_label)
	_group = RunState.get_guide_group()
	_last_known_group = _group
	_line_index = 0
	_active = false
	if not RunState.mushroom_delivered.is_connected(_on_mushroom_delivered):
		RunState.mushroom_delivered.connect(_on_mushroom_delivered)
	if RunState.guide_auto_shown == false:
		_auto_pending = true
		_auto_elapsed = 0.0
		if DevTools.is_tutorial_forced():
			_next_auto_attempt = 0.0
		elif _auto_display_allowed():
			_next_auto_attempt = AUTO_FIRST_DELAY
		else:
			_auto_pending = false
	_face_target(face_target)
	_update_alert_label()


func _build_visual() -> void:
	_visual = Node3D.new()
	_visual.name = "Visual"
	add_child(_visual)
	var model := ModelUtil.create_model(_visual, MODEL_PATH, {
		"name": "AstronautModel",
		"target_height": 1.85,
		"yaw": 180.0,
		"bottom": true,
	})
	if model == null:
		_build_fallback()
		return
	_hide_pistol_meshes(model)
	var anim_player := ModelUtil.find_animation_player(model)
	if anim_player != null:
		for anim_name in anim_player.get_animation_list():
			if "idle" in str(anim_name).to_lower():
				anim_player.play(anim_name)
				anim_player.seek(0.1, true)
				anim_player.pause()
				break


func _build_fallback() -> void:
	var body := MeshInstance3D.new()
	body.name = "FallbackBody"
	var capsule_mesh := CapsuleMesh.new()
	capsule_mesh.radius = 0.32
	capsule_mesh.height = 1.7
	body.mesh = capsule_mesh
	body.material_override = ModelUtil.make_standard_material(Color(0.62, 0.66, 0.72))
	body.position = Vector3(0.0, 0.85, 0.0)
	_visual.add_child(body)


func _hide_pistol_meshes(node: Node) -> void:
	if node is MeshInstance3D and "pistol" in str(node.name).to_lower():
		(node as MeshInstance3D).visible = false
	if node is Node3D and "pistol" in str(node.name).to_lower() and not "pistol" in str(node.get_parent().name).to_lower():
		(node as Node3D).visible = false
	for child in node.get_children():
		_hide_pistol_meshes(child)


func _face_target(target: Vector3) -> void:
	face_target = target
	if not is_inside_tree():
		return
	var flat_target := Vector3(target.x, global_position.y, target.z)
	if flat_target.distance_to(global_position) > 0.01:
		look_at(flat_target, Vector3.UP)


# ---------------------------------------------------------------- 进程与显隐

func _process(delta: float) -> void:
	_sync_group()
	if _auto_pending:
		_auto_elapsed += delta
		if RunState.guide_met or RunState.guide_auto_shown or RunState.get_guide_group() != 0:
			_auto_pending = false
		elif _auto_elapsed >= _next_auto_attempt:
			if _try_auto_initial():
				_auto_pending = false
			else:
				_next_auto_attempt += AUTO_RETRY_INTERVAL
	var player := _get_player()
	if _active:
		if player == null or _horizontal_or_3d_distance(player) > BUBBLE_RANGE or _blocking_ui_visible() or get_tree().paused:
			_deactivate()
	_update_alert_label()


func _sync_group() -> void:
	var current := RunState.get_guide_group()
	if current != _last_known_group:
		if _active:
			_deactivate()
		_group = current
		_line_index = 0
		_last_known_group = current
		if current != 0:
			_auto_pending = false
	elif current != _group:
		_group = current
		_line_index = 0


func _try_auto_initial() -> bool:
	if RunState.guide_auto_shown or RunState.guide_met or RunState.get_guide_group() != 0:
		return false
	var player := _get_player()
	if player == null:
		return false
	if _horizontal_or_3d_distance(player) > BUBBLE_RANGE:
		return false
	if _blocking_ui_visible() or get_tree().paused:
		return false
	RunState.guide_auto_shown = true
	_group = 0
	_line_index = 0
	_display_line(0)
	return true


func _auto_display_allowed() -> bool:
	if DevTools.is_tutorial_forced():
		return true
	if DevTools.is_tutorial_suppressed():
		return false
	if DisplayServer.get_name() == "headless" or OS.has_feature("headless"):
		return false
	return true


func _on_mushroom_delivered() -> void:
	var old_group := _last_known_group
	var new_group := RunState.get_guide_group()
	if new_group != old_group:
		if _active:
			_deactivate()
		_group = new_group
		_line_index = 0
		_last_known_group = new_group
		if old_group == 0 and new_group == 1:
			_auto_pending = false
			if not _blocking_ui_visible() and not get_tree().paused:
				var player := _get_player()
				if player != null and _horizontal_or_3d_distance(player) <= BUBBLE_RANGE:
					_display_line(0)
	_update_alert_label()


func on_blocking_ui_opened() -> void:
	if _active:
		_deactivate()
	_update_alert_label()


func _deactivate() -> void:
	_active = false
	if _bubble == null:
		_bubble = _get_bubble()
	if _bubble != null:
		_bubble.hide_bubble()
	_update_alert_label()


func _display_line(index: int) -> void:
	var lines: Array = DIALOGS[clampi(_group, 0, DIALOGS.size() - 1)]
	_line_index = posmod(index, lines.size())
	_bubble = _get_bubble()
	if _bubble == null:
		return
	_active = true
	_bubble.show_bubble(str(lines[_line_index]), _hint_text(), self)
	Sfx.play_dialogue()
	# 显示任一句就把该组标记已读。
	RunState.guide_group_seen = maxi(RunState.guide_group_seen, _group)
	_update_alert_label()


func _hint_text() -> String:
	if _group == 4 and RunState.boss_result_shown:
		return HINT_SETTLE
	return HINT_CONTINUE


func _update_alert_label() -> void:
	if _alert_label == null:
		return
	var show_alert := false
	if not (RunState.boss_defeated and RunState.boss_result_shown):
		show_alert = (not RunState.guide_met) or (_group > RunState.guide_group_seen) or (RunState.boss_defeated and not RunState.boss_result_shown)
	if _is_bubble_effectively_visible():
		show_alert = false
	_alert_label.visible = show_alert


# ---------------------------------------------------------------- 交互

func interact(player: Node = null) -> void:
	_sync_group()
	if RunState.boss_defeated and RunState.boss_result_shown and _group == 4 and _is_bubble_effectively_visible():
		_deactivate()
		var result_panel := get_tree().get_first_node_in_group("result_panel")
		if result_panel != null and result_panel.has_method("open"):
			result_panel.call("open")
		return
	var advance := _is_bubble_effectively_visible()
	RunState.guide_met = true
	_auto_pending = false
	_auto_elapsed = 0.0
	if advance:
		_line_index = (_line_index + 1) % _line_count(_group)
	_display_line(_line_index)
	if player != null and player is Node3D:
		face_target = Vector3((player as Node3D).global_position.x, 0.0, (player as Node3D).global_position.z)
		_face_target(face_target)


func get_prompt(_player: Node = null) -> String:
	if _is_bubble_effectively_visible():
		if _group == 4 and RunState.boss_result_shown:
			return "按 E 结算 · 按 F 交付选中物品"
		return "按 E 继续 · 按 F 交付选中物品"
	return "按 E 与阿豆对话 · 按 F 交付选中物品"


func secondary_interact(player: Node = null) -> bool:
	if get_tree().paused or _blocking_ui_visible():
		return false
	if player != null and player is Node3D:
		if (player as Node3D).global_position.distance_to(global_position) > interaction_range:
			return false
	var slot_index := RunState.selected_slot
	if not RunState.has_empty_slot():
		# 满格也可以交付/结算；这里仅在空槽位检查。
		pass
	if RunState._is_empty_slot(slot_index):
		_toast("请先选中要交付的物品（1-5 选择物品栏）")
		return false
	var slot: Dictionary = RunState.inventory[slot_index]
	var item_id := str(slot.get("item_id", ""))
	var item_name := RunState.get_item_name(item_id)
	if item_id == "boss_core":
		var result_panel := get_tree().get_first_node_in_group("result_panel")
		if result_panel == null or not result_panel.has_method("open"):
			_toast("结算面板未加载（场景缺少 ResultPanel）")
			return false
		if not RunState.remove_item_at(slot_index):
			return false
		RunState.guide_met = true
		RunState.boss_result_shown = true
		RunState.guide_group_seen = 4
		_deactivate()
		result_panel.call("open")
		return true
	if not RunState.DELIVERABLE_ITEM_IDS.has(item_id):
		_toast("%s 不能交给阿豆（可交付：基础核心、强化核心、蘑菇、胡萝卜、南瓜、霸主核心）" % item_name)
		return false
	var value := int(slot.get("value", -1))
	if value < 0:
		value = RunState.value_default(item_id)
	if not RunState.remove_item_at(slot_index):
		return false
	RunState.add_gold(value)
	_toast("交付 %s：+%d 金（当前金币 %d）" % [item_name, value, RunState.gold])
	Sfx.play_recycle()
	if item_id == "mushroom":
		RunState.guide_mushroom_delivered = true
		RunState.mushroom_delivered.emit()
	return true


func capture_state() -> Dictionary:
	return {"group": _group, "line_index": _line_index}


func restore_state(data: Dictionary) -> void:
	_state_cancel_auto()
	if _active:
		_deactivate()
	_group = RunState.get_guide_group()
	_last_known_group = _group
	var saved_group := int(data.get("group", _group))
	if saved_group == _group:
		_line_index = int(data.get("line_index", 0))
	else:
		_line_index = 0
	_auto_pending = false
	_update_alert_label()


func _state_cancel_auto() -> void:
	_auto_pending = false


# ---------------------------------------------------------------- 工具

func _line_count(group: int) -> int:
	return (DIALOGS[clampi(group, 0, DIALOGS.size() - 1)] as Array).size()


func _is_bubble_effectively_visible() -> bool:
	if not _active:
		return false
	if get_tree() == null or get_tree().paused:
		return false
	if _blocking_ui_visible():
		return false
	var player := _get_player()
	if player == null or _horizontal_or_3d_distance(player) > BUBBLE_RANGE:
		return false
	if _bubble == null:
		_bubble = _get_bubble()
	if _bubble == null:
		return false
	return _bubble.is_view_valid_now()


func _blocking_ui_visible() -> bool:
	if get_tree() == null:
		return true
	for group_name in ["shop_panel", "result_panel", "pause_menu", "save_panel"]:
		for node in get_tree().get_nodes_in_group(group_name):
			if node is CanvasLayer and (node as CanvasLayer).visible:
				return true
	return false


func _get_bubble() -> SpeechBubble:
	if get_tree() == null:
		return null
	return get_tree().get_first_node_in_group("speech_bubble") as SpeechBubble


func _get_player() -> Node3D:
	if get_tree() == null:
		return null
	return get_tree().get_first_node_in_group("player") as Node3D


func _horizontal_or_3d_distance(player: Node3D) -> float:
	return player.global_position.distance_to(global_position)


func _toast(text: String) -> void:
	if get_tree() == null or text.is_empty():
		return
	var level := get_tree().get_first_node_in_group("level_controller")
	if level != null and level.has_method("toast"):
		level.call("toast", text)
		return
	var hud := get_tree().get_first_node_in_group("hud")
	if hud != null and hud.has_method("toast"):
		hud.call("toast", text)
