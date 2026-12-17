class_name PlayerTool
extends Node
## 玩家左键使用物品、1-5 选槽、Q 丢弃与 F 交付。

signal tool_used

const MOUSE_SENSITIVITY_MASK := 0xFFFFFFFF
const RAY_MASK_ALL := 0xFFFFFFFF
const AIM_MASK := 6
const GROUND_MASK := 1

const PITCHFORK_RANGE := 2.2
const PITCHFORK_DAMAGE := 10
const PITCHFORK_COOLDOWN := 0.6
const GUN_RANGE := 40.0
const GUN_DAMAGE := 15
const PISTOL_COOLDOWN := 0.18
const RIFLE_COOLDOWN := 0.2
const PISTOL_RELOAD := 1.2
const RIFLE_RELOAD := 1.6
const WEAPON_NAMES := {"pistol": "手枪", "rifle": "步枪"}

const DROP_DISTANCE := 1.2
const DELIVER_FALLBACK_RANGE := 2.8

var _player: CharacterBody3D
var _camera: Camera3D
var _viewmodel: Node
var _fire_cooldown: float = 0.0
var _reload_slot: int = -1
var _reload_weapon_id: String = ""
var _reload_timer: float = 0.0
var _reload_duration: float = 0.0


func _ready() -> void:
	_player = get_parent() as CharacterBody3D
	if _player != null:
		_camera = _player.get_node_or_null("Head/Camera3D") as Camera3D
		_viewmodel = _player.get_node_or_null("Head/Camera3D/ViewModel")
	if _viewmodel != null and _viewmodel.has_method("on_tool_used"):
		tool_used.connect(_viewmodel.on_tool_used)


func _unhandled_input(event: InputEvent) -> void:
	if get_tree().paused or Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		return
	if event.is_action_pressed("tool_use"):
		try_use_selected()
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("drop_item"):
		try_drop_selected()
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("deliver"):
		try_deliver()
		get_viewport().set_input_as_handled()
		return
	for index in range(RunState.INVENTORY_SIZE):
		if event.is_action_pressed("hotbar_%d" % (index + 1)):
			RunState.select_slot(index)
			get_viewport().set_input_as_handled()
			return


func _physics_process(delta: float) -> void:
	_fire_cooldown = maxf(0.0, _fire_cooldown - delta)
	if _reload_slot >= 0:
		_reload_timer -= delta
		if _reload_timer <= 0.0:
			_finish_reload()
	if _hold_fire_allowed() and not get_tree().paused:
		if RunState.get_selected_item_id() == "rifle" and Input.is_action_pressed("tool_use"):
			_fire_weapon()
	_update_aim_info()


func _hold_fire_allowed() -> bool:
	# 真实窗口中步枪连发要求鼠标已捕获；headless 没有鼠标捕获状态，测试用动作输入驱动。
	if DisplayServer.get_name() == "headless" or OS.has_feature("headless"):
		return true
	return Input.mouse_mode == Input.MOUSE_MODE_CAPTURED


func _finish_reload() -> void:
	var slot_index := _reload_slot
	var weapon_id := _reload_weapon_id
	_reload_slot = -1
	_reload_weapon_id = ""
	_reload_timer = 0.0
	_reload_duration = 0.0
	if slot_index < 0 or slot_index >= RunState.INVENTORY_SIZE or RunState._is_empty_slot(slot_index):
		return
	var slot: Dictionary = RunState.inventory[slot_index]
	if str(slot.get("item_id", "")) != weapon_id:
		return
	slot["ammo"] = int(RunState.WEAPON_MAX_AMMO[weapon_id])
	RunState.inventory_changed.emit()


func _start_reload(slot_index: int, weapon_id: String) -> void:
	if _reload_slot >= 0:
		return
	_reload_slot = slot_index
	_reload_weapon_id = weapon_id
	_reload_duration = PISTOL_RELOAD if weapon_id == "pistol" else RIFLE_RELOAD
	_reload_timer = _reload_duration


func is_reloading() -> bool:
	return _reload_slot >= 0


func is_reloading_selected() -> bool:
	return _reload_slot >= 0 and _reload_slot == RunState.selected_slot


func get_reload_weapon_id() -> String:
	return _reload_weapon_id


func try_use_selected() -> bool:
	if get_tree().paused:
		return false
	var slot := RunState.get_selected_item()
	if slot.is_empty():
		return false
	var item_id := str(slot.get("item_id", ""))
	match item_id:
		"pitchfork":
			return _use_pitchfork()
		"pistol", "rifle":
			return _fire_weapon()
		"watering_can":
			return _use_watering_can()
		"fertilizer":
			return _use_fertilizer()
		"carrot_seed", "pumpkin_seed":
			return _use_normal_seed(item_id)
		"boss_seed":
			return _use_boss_seed()
		"elite_core":
			return _use_elite_core()
		"medkit":
			return _use_medkit()
		"carrot", "pumpkin", "mushroom":
			_toast("%s：交给阿豆（F）可换取金币" % RunState.get_item_name(item_id))
			return false
		"base_core":
			_toast("基础核心：可购买步枪 / 交给阿豆（F）；霸主仪式需要强化核心")
			return false
		"boss_core":
			_toast("霸主核心：带回阿豆（F）结算")
			return false
	return false


func _use_pitchfork() -> bool:
	if _fire_cooldown > 0.0:
		return false
	_fire_cooldown = PITCHFORK_COOLDOWN
	Sfx.play_pitchfork()
	var hit := _cast_ray(PITCHFORK_RANGE, RAY_MASK_ALL)
	if not hit.is_empty():
		var collider: Object = hit.get("collider")
		if collider != null and collider.has_method("take_damage"):
			collider.call("take_damage", PITCHFORK_DAMAGE)
	tool_used.emit()
	return true


func _fire_weapon() -> bool:
	if _reload_slot >= 0:
		return false
	if _fire_cooldown > 0.0:
		return false
	var item_id := RunState.get_selected_item_id()
	if item_id != "pistol" and item_id != "rifle":
		return false
	var slot_index := RunState.selected_slot
	var slot: Dictionary = RunState.inventory[slot_index]
	var ammo := int(slot.get("ammo", 0))
	if ammo <= 0:
		_start_reload(slot_index, item_id)
		return false
	slot["ammo"] = ammo - 1
	RunState.inventory_changed.emit()
	_fire_cooldown = PISTOL_COOLDOWN if item_id == "pistol" else RIFLE_COOLDOWN
	var hit := _cast_ray(GUN_RANGE, RAY_MASK_ALL)
	if not hit.is_empty():
		var collider: Object = hit.get("collider")
		if collider != null and collider.has_method("take_damage"):
			collider.call("take_damage", GUN_DAMAGE)
	Sfx.play_shot()
	tool_used.emit()
	if ammo - 1 <= 0:
		_start_reload(slot_index, item_id)
	return true


func _cast_ray(distance: float, mask: int) -> Dictionary:
	if _camera == null or _player == null:
		return {}
	var space := _player.get_world_3d().direct_space_state
	if space == null:
		return {}
	var from := _camera.global_position
	var direction := -_camera.global_transform.basis.z
	var query := PhysicsRayQueryParameters3D.create(from, from + direction * distance, mask, [_player.get_rid()])
	query.collide_with_areas = false
	query.collide_with_bodies = true
	return space.intersect_ray(query)


func _update_aim_info() -> void:
	if _camera == null or _player == null or get_tree() == null:
		return
	var hud := get_tree().get_first_node_in_group("hud")
	if hud == null or not hud.has_method("set_crop_info"):
		return
	var from := _camera.global_position
	var direction := -_camera.global_transform.basis.z
	var space := _player.get_world_3d().direct_space_state
	var text := ""
	if space != null:
		var query := PhysicsRayQueryParameters3D.create(from, from + direction * 6.0, AIM_MASK, [_player.get_rid()])
		query.collide_with_areas = true
		query.collide_with_bodies = true
		var hit := space.intersect_ray(query)
		if not hit.is_empty():
			var collider: Object = hit.get("collider")
			if collider != null and collider.has_method("get_aim_plot"):
				var aim_plot: Variant = collider.call("get_aim_plot")
				if aim_plot != null and aim_plot.has_method("get_crop_status_text"):
					text = str(aim_plot.call("get_crop_status_text"))
	hud.call("set_crop_info", text)


func _use_watering_can() -> bool:
	var plot := _nearest_plot(true, 2.0)
	if plot == null:
		_toast("靠近地块 2m 内才能浇水")
		return false
	if not plot.has_method("water_crop"):
		return false
	var ok := bool(plot.call("water_crop"))
	if ok:
		Sfx.play_slime()
		if not plot.is_in_group("boss_plots"):
			tool_used.emit()
	return ok


func _use_fertilizer() -> bool:
	var plot := _nearest_plot(true, 2.0)
	if plot == null:
		_toast("靠近作物 2m 内才能施肥")
		return false
	if not plot.has_method("fertilize_crop"):
		return false
	var ok := bool(plot.call("fertilize_crop"))
	if ok:
		Sfx.play_slime()
		if not plot.is_in_group("boss_plots"):
			tool_used.emit()
	return ok


func _use_normal_seed(seed_id: String) -> bool:
	if seed_id == "pumpkin_seed" and not RunState.guide_base_core_obtained:
		_toast(RunState.get_shop_lock_hint("pumpkin_seed"))
		return false
	var plot := _nearest_plot(false, 2.5)
	if plot == null:
		if _nearest_plot(true, 2.5) != null:
			_toast("现在不能种植")
		else:
			_toast("靠近地块 2.5m 内才能种植")
		return false
	if not plot.has_method("plant_seed"):
		return false
	var ok := bool(plot.call("plant_seed", seed_id))
	if ok:
		Sfx.play_plant()
	return ok


func _use_boss_seed() -> bool:
	if not RunState.guide_elite_core_obtained:
		_toast(RunState.get_shop_lock_hint("boss_seed"))
		return false
	var boss_plot := _nearest_boss_plot(2.5)
	if boss_plot != null:
		if not boss_plot.has_method("plant_boss_seed"):
			return false
		var ok := bool(boss_plot.call("plant_boss_seed"))
		if ok:
			Sfx.play_plant()
		return ok
	if _nearest_plot(false, 2.5) != null:
		_toast("霸主种子只能在霸主南瓜地使用（靠近霸主南瓜地后选中按左键）")
	else:
		_toast("靠近霸主南瓜地 2.5m 内才能使用霸主种子")
	return false


func _use_elite_core() -> bool:
	var boss_plot := _nearest_boss_plot(2.5)
	if boss_plot == null:
		_toast("靠近霸主南瓜地 2.5m 内才能投喂强化核心")
		return false
	if not boss_plot.has_method("feed_elite_core"):
		return false
	return bool(boss_plot.call("feed_elite_core"))


func _use_medkit() -> bool:
	if RunState.hp >= RunState.MAX_HP:
		_toast("生命值已满，不需要使用医疗包")
		return false
	RunState.remove_item_at(RunState.selected_slot)
	RunState.heal(50)
	_toast("使用 医疗包：回复 50 HP（HP %d/%d）" % [RunState.hp, RunState.MAX_HP])
	tool_used.emit()
	return true


func _nearest_plot(include_boss: bool, max_range: float) -> Node:
	var groups := ["plots"]
	if include_boss:
		groups.append("boss_plots")
	return _nearest_in_groups(groups, max_range)


func _nearest_boss_plot(max_range: float) -> Node:
	return _nearest_in_groups(["boss_plots"], max_range)


func _nearest_in_groups(groups: Array, max_range: float) -> Node:
	if _player == null:
		return null
	var best: Node = null
	var best_distance := INF
	for group_name in groups:
		for node in get_tree().get_nodes_in_group(group_name):
			if node == null or not is_instance_valid(node) or not (node is Node3D):
				continue
			var distance := (node as Node3D).global_position.distance_to(_player.global_position)
			if distance <= max_range and distance < best_distance:
				best = node
				best_distance = distance
	return best


func try_drop_selected() -> bool:
	if get_tree().paused:
		return false
	if RunState._is_empty_slot(RunState.selected_slot):
		return false
	var slot_index := RunState.selected_slot
	var slot: Dictionary = RunState.inventory[slot_index]
	var item_id := str(slot.get("item_id", ""))
	var value := int(slot.get("value", -1))
	var ammo := int(slot.get("ammo", -1))
	var item_name := RunState.get_item_name(item_id)
	if _reload_slot == slot_index:
		_reload_slot = -1
		_reload_weapon_id = ""
		_reload_timer = 0.0
		_reload_duration = 0.0
	RunState.remove_item_at(slot_index)
	var drop_position := _compute_drop_position()
	var level := _get_level_controller()
	if level != null and level.has_method("spawn_item_pickup"):
		level.call("spawn_item_pickup", item_id, value, ammo, drop_position, true)
	elif is_instance_valid(_player):
		var pickup := ItemPickup.new()
		pickup.setup_data(item_id, value, ammo)
		pickup.position = drop_position
		_player.get_parent().add_child(pickup)
	_toast("丢弃 %s" % item_name)
	return true


func _compute_drop_position() -> Vector3:
	if _player == null:
		return Vector3.ZERO
	var forward := -_player.global_transform.basis.z
	if _camera != null:
		forward = -_camera.global_transform.basis.z
	forward.y = 0.0
	if forward.length() < 0.001:
		forward = Vector3.FORWARD
	forward = forward.normalized()
	var target := _player.global_position + forward * DROP_DISTANCE
	var ground_y := _find_ground_y(target.x, target.z)
	return Vector3(target.x, ground_y + 0.02, target.z)


func _find_ground_y(x: float, z: float) -> float:
	if _player == null:
		return 0.0
	var space := _player.get_world_3d().direct_space_state
	if space == null:
		return maxf(0.0, _player.global_position.y - 0.9)
	var excludes: Array[RID] = []
	if _player is CollisionObject3D:
		excludes.append((_player as CollisionObject3D).get_rid())
	for node in get_tree().get_nodes_in_group("monsters"):
		if node is CollisionObject3D:
			excludes.append((node as CollisionObject3D).get_rid())
	for node in get_tree().get_nodes_in_group("boss"):
		if node is CollisionObject3D:
			excludes.append((node as CollisionObject3D).get_rid())
	var query := PhysicsRayQueryParameters3D.create(Vector3(x, 20.0, z), Vector3(x, -5.0, z), GROUND_MASK, excludes)
	query.collide_with_areas = false
	query.collide_with_bodies = true
	var hit := space.intersect_ray(query)
	if hit.is_empty():
		return maxf(0.0, _player.global_position.y - 0.9)
	return float((hit["position"] as Vector3).y)


func try_deliver() -> bool:
	if get_tree().paused:
		return false
	if _is_panel_blocking_delivery():
		return false
	var guide := _nearest_guide()
	if guide == null:
		return false
	if guide.has_method("secondary_interact"):
		guide.call("secondary_interact", _player)
		return true
	return false


func _nearest_guide() -> Node:
	if _player == null:
		return null
	var best: Node = null
	var best_distance := INF
	for node in get_tree().get_nodes_in_group("guide_npc"):
		if node == null or not is_instance_valid(node) or not (node is Node3D):
			continue
		var range_property: Variant = node.get("interaction_range")
		var max_range := float(range_property) if range_property != null else DELIVER_FALLBACK_RANGE
		var distance := (node as Node3D).global_position.distance_to(_player.global_position)
		if distance <= max_range and distance < best_distance:
			best = node
			best_distance = distance
	return best


func _is_panel_blocking_delivery() -> bool:
	if get_tree().paused:
		return true
	for group_name in ["shop_panel", "result_panel", "save_panel"]:
		for node in get_tree().get_nodes_in_group(group_name):
			if node is CanvasLayer and (node as CanvasLayer).visible:
				return true
			if node is Control and (node as Control).visible:
				return true
			if node is Node and not (node is CanvasLayer) and not (node is Control) and node.get("visible") == true:
				return true
	return false


func _get_level_controller() -> Node:
	if get_tree() == null:
		return null
	return get_tree().get_first_node_in_group("level_controller")


func _toast(text: String) -> void:
	if text.is_empty():
		return
	var hud := get_tree().get_first_node_in_group("hud") if get_tree() != null else null
	if hud != null and hud.has_method("toast"):
		hud.call("toast", text)


func debug_use_tool() -> bool:
	return try_use_selected()


func debug_drop_item() -> bool:
	return try_drop_selected()


func debug_deliver() -> bool:
	return try_deliver()


func capture_state() -> Dictionary:
	return {
		"fire_cooldown": _fire_cooldown,
		"reload_slot": _reload_slot,
		"reload_weapon_id": _reload_weapon_id,
		"reload_timer": _reload_timer,
		"reload_duration": _reload_duration,
	}


func restore_state(data: Dictionary) -> void:
	_fire_cooldown = maxf(0.0, float(data.get("fire_cooldown", 0.0)))
	_reload_slot = clampi(int(data.get("reload_slot", -1)), -1, RunState.INVENTORY_SIZE - 1)
	_reload_weapon_id = str(data.get("reload_weapon_id", ""))
	_reload_timer = maxf(0.0, float(data.get("reload_timer", 0.0)))
	_reload_duration = maxf(0.0, float(data.get("reload_duration", 0.0)))
	if _reload_slot < 0 or not RunState.WEAPON_MAX_AMMO.has(_reload_weapon_id):
		_reload_slot = -1
		_reload_weapon_id = ""
		_reload_timer = 0.0
		_reload_duration = 0.0
