extends Node
class_name PlayerTool
## 手持/使用物品（D-025：5 格实体物品栏 + 选中物品 + 左键）
##
## - 1-5（hotbar_1..5）：RunState.select_slot（空槽也可选；不再提示“未拥有”）
## - 左键（tool_use）：使用当前选中物品：草叉近战 / 喷壶浇水 / 手枪·步枪射击 /
##   胡萝卜·南瓜种子种植或套种 / 霸主种子种下 / 强化核心投喂 / 肥料施肥 / 医疗包回血；
##   基础核心、蘑菇、作物、霸主核心只提示用途（不消耗）
## - Q（drop_item）：丢弃当前选中物品到面前地面（ItemPickup；空槽无动作）
## - F（deliver）：阿豆在 interaction_range（2.8m）内时直接交付当前选中可交付物
##   （不要求阿豆是最近可交互对象；不在范围无动作、不提示、不施肥）
## - 武器参数（D-015/D-017 不变）：手枪 15 伤害/6 发/换弹 1.2s（只能点按）；
##   步枪 15 伤害/30 发/0.2s 开火间隔（可长按连发）；草叉近战 10 伤害 / 2.2m / 0.6s 冷却。
## - 弹药：存在当前槽位 item.ammo 中（新购满弹；丢枪终止该枪换弹并保留当前弹药；重拾保留）。
## - 每物理帧：相机射线读取瞄准地块状态（水/肥/虫/怪物 HP）推给 HUD；更新 AmmoInfo。
##   AmmoInfo 依当前选中枪械更新，选中非枪械/空槽时隐藏。
##
## 三层拆分（D-008）：本脚本只做逻辑/输入与逻辑→HUD；后坐力与物品使用动画等纯视觉由 ViewModel 订阅 tool_used。

@export var player: CharacterBody3D
@export var camera: Camera3D

## 逻辑 → 视觉层事件（D-008）：武器成功开火 / 草叉挥舞 / 成功浇水、施肥、使用医疗包后广播；
## ViewModel 订阅做后坐力与物品使用动画（D-037，纯视觉）
signal tool_used(tool_id: String)

## 浇水/施肥的靠近判定距离（MVP_SPEC §6.2：2m 内）
const WATER_RANGE := 2.0
## 种子/霸主种子/强化核心的靠近判定距离（D-025：沿用旧 E 的 2.5m）
const SEED_RANGE := 2.5
## 瞄准信息射线长度
const AIM_RANGE := 6.0
## 瞄准信息只关心地块瞄准层(4)与害虫层(2)
const AIM_MASK := 6

const ITEM_PICKUP_SCENE := preload("res://Scenes/Props/ItemPickup.tscn")

const WEAPONS := {
	"pistol": {
		"damage": 15,
		"pellets": 1,
		"spread": 0.0,
		"range": 40.0,
		"cooldown": 0.18,
		"magazine": 6,
		"reload": 1.2,
		# D-017：手枪只能点按开火（不允许长按连发）
		"auto": false,
	},
	"rifle": {
		"damage": 15,
		"pellets": 1,
		"spread": 0.0,
		"range": 40.0,
		"cooldown": 0.2,
		"magazine": 30,
		"reload": 1.6,
		# D-017：步枪可长按连发
		"auto": true,
	},
}

## 草叉近战参数（D-015；D-017 伤害 15 → 10）
const MELEE_DAMAGE := 10
const MELEE_RANGE := 2.2
const MELEE_COOLDOWN := 0.6

var _hud: Node = null
var _reloading: bool = false
var _reload_timer: float = 0.0
var _reload_weapon: String = ""
## 正在换弹的武器所在槽位（槽位不压缩；按槽位跟踪，丢枪时取消）
var _reload_slot: int = -1
var _fire_timer: float = 0.0
var _melee_timer: float = 0.0


func _ready() -> void:
	_hud = get_tree().get_first_node_in_group("hud")
	if not RunState.inventory_changed.is_connected(_on_inventory_changed):
		RunState.inventory_changed.connect(_on_inventory_changed)


func _unhandled_input(event: InputEvent) -> void:
	if get_tree().paused:
		return
	for slot in range(1, RunState.INVENTORY_SIZE + 1):
		if event.is_action_pressed("hotbar_%d" % slot):
			# D-025：1-5 选格（空槽也可选；无提示、不消耗）
			RunState.select_slot(slot - 1)
			return
	if event.is_action_pressed("tool_use"):
		debug_use_tool()
	elif event.is_action_pressed("drop_item"):
		debug_drop_item()
	elif event.is_action_pressed("deliver"):
		debug_deliver()


func _physics_process(delta: float) -> void:
	_tick_weapon(delta)
	_auto_fire_if_held()
	_update_aim_info()
	_update_ammo_hud()


## D-017：长按开火（仅 auto=true 的武器；手枪只能点按，走 _unhandled_input 的按下事件）
func _auto_fire_if_held() -> void:
	if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		return
	var item_id := RunState.get_selected_item_id()
	if not WEAPONS.has(item_id):
		return
	if not bool(WEAPONS[item_id].get("auto", false)):
		return
	if Input.is_action_pressed("tool_use"):
		_fire_weapon(item_id)


## 使用当前选中物品（左键与自动化截图/测试共用入口）。空槽/暂停/未知 → false 无动作无提示。
func debug_use_tool() -> bool:
	if get_tree().paused:
		return false
	var item: Dictionary = RunState.get_selected_item()
	if item.is_empty():
		return false
	var item_id := str(item.get("item_id", ""))
	match item_id:
		"pitchfork":
			_melee()
		"watering_can":
			_water()
		"pistol", "rifle":
			_fire_weapon(item_id)
		"carrot_seed", "pumpkin_seed":
			_use_seed(item_id)
		"boss_seed":
			_use_boss_seed()
		"elite_core":
			_use_elite_core()
		"base_core":
			_toast("基础核心：可购买步枪 / 交给阿豆（F）；霸主仪式需要强化核心")
		"carrot", "pumpkin", "mushroom":
			_toast("%s：交给阿豆（F）可换取金币" % RunState.get_item_name(item_id))
		"fertilizer":
			_fertilize()
		"medkit":
			_use_medkit()
		"boss_core":
			_toast("霸主核心：带回阿豆（F）结算")
		_:
			return false
	return true


## Q：丢弃当前选中物品到面前可达地面（生成 3D ItemPickup）；空槽无动作、无提示、不 emit。
func debug_drop_item() -> bool:
	if get_tree().paused or player == null:
		return false
	var slot_index := RunState.get_selected_slot()
	var slot := RunState.get_slot(slot_index)
	if slot.is_empty():
		return false
	var item_name := str(slot.get("name", RunState.get_item_name(str(slot.get("item_id", "")))))
	var drop_position := _find_drop_position()
	# 丢弃枪械 → 终止该槽枪械的换弹进度；拾取后保留当时弹药数
	_cancel_reload_for_slot(slot_index)
	var removed := RunState.remove_item_at(slot_index)
	if removed.is_empty():
		return false
	_spawn_item_pickup(removed, drop_position)
	_toast("丢弃 %s" % item_name)
	return true


## F：阿豆在 interaction_range（2.8m）内时直接交付当前选中物品；不在范围无动作、不提示。
## 不要求阿豆是最近可交互对象（不经过 InteractionComponent 的最近对象判定）。
func debug_deliver() -> bool:
	if get_tree().paused or player == null:
		return false
	var guide := _nearest_guide_in_range()
	if guide == null:
		return false
	if not guide.has_method("secondary_interact"):
		return false
	var handled: Variant = guide.call("secondary_interact", player)
	return handled is bool and bool(handled)


func _tick_weapon(delta: float) -> void:
	if _melee_timer > 0.0:
		_melee_timer = maxf(_melee_timer - delta, 0.0)
	if _fire_timer > 0.0:
		_fire_timer = maxf(_fire_timer - delta, 0.0)
	if _reloading:
		_reload_timer -= delta
		if _reload_timer <= 0.0:
			# 换弹完成：把满弹写回原槽位（槽位仍须是同一把枪；被丢弃/重置则只清状态）
			var slot := RunState.get_slot(_reload_slot)
			if not slot.is_empty() and str(slot.get("item_id", "")) == _reload_weapon:
				RunState.set_slot_ammo(_reload_slot, int(WEAPONS[_reload_weapon]["magazine"]))
			_reloading = false
			_reload_timer = 0.0
			_reload_weapon = ""
			_reload_slot = -1


## 草叉近战：相机前方 2.2m 内单体伤害
func _melee() -> void:
	if _melee_timer > 0.0 or camera == null:
		return
	_melee_timer = MELEE_COOLDOWN
	tool_used.emit("pitchfork")
	var hit := _raycast_dir(-camera.global_basis.z, MELEE_RANGE, false, 0xFFFFFFFF)
	if hit.is_empty():
		return
	var collider: Object = hit.get("collider")
	if collider != null and collider.has_method("take_damage"):
		collider.call("take_damage", MELEE_DAMAGE)


## 开火：仅在当前选中槽就是该武器、且弹药在槽位 item.ammo 中时生效。
func _fire_weapon(weapon_id: String) -> bool:
	if RunState.get_selected_item_id() != weapon_id:
		return false
	var slot_index := RunState.get_selected_slot()
	var slot := RunState.get_slot(slot_index)
	if slot.is_empty():
		return false
	if _reloading or _fire_timer > 0.0:
		return false
	if camera == null:
		return false
	var stats: Dictionary = WEAPONS[weapon_id]
	var ammo := int(slot.get("ammo", 0))
	if ammo <= 0:
		_start_reload(weapon_id, slot_index)
		return false
	var pellets: int = int(stats["pellets"])
	var damage: int = int(stats["damage"])
	var spread: float = float(stats["spread"])
	var weapon_range: float = float(stats["range"])
	var forward := -camera.global_basis.z
	for index in range(pellets):
		var direction := forward
		if spread > 0.0 and index > 0:
			direction = forward.rotated(camera.global_basis.x, randf_range(-spread, spread))
			direction = direction.rotated(camera.global_basis.y, randf_range(-spread, spread))
		var hit := _raycast_dir(direction, weapon_range, false, 0xFFFFFFFF)
		if not hit.is_empty():
			var collider: Object = hit.get("collider")
			if collider and collider.has_method("take_damage"):
				collider.call("take_damage", damage)
	RunState.set_slot_ammo(slot_index, ammo - 1)
	_fire_timer = float(stats["cooldown"])
	Sfx.play_shot()
	tool_used.emit(weapon_id)
	if ammo - 1 <= 0:
		_start_reload(weapon_id, slot_index)
	return true


func _start_reload(weapon_id: String, slot_index: int) -> bool:
	if _reloading or not WEAPONS.has(weapon_id):
		return false
	_reloading = true
	_reload_weapon = weapon_id
	_reload_slot = slot_index
	_reload_timer = float(WEAPONS[weapon_id]["reload"])
	return true


func _cancel_reload_for_slot(slot_index: int) -> void:
	if _reloading and _reload_slot == slot_index:
		_reloading = false
		_reload_timer = 0.0
		_reload_weapon = ""
		_reload_slot = -1


## 物品栏变化（含暂停中购买）：校验换弹槽是否仍有效并即时刷新 AmmoInfo
func _on_inventory_changed() -> void:
	if _reloading:
		var slot := RunState.get_slot(_reload_slot)
		if slot.is_empty() or str(slot.get("item_id", "")) != _reload_weapon:
			_cancel_reload_for_slot(_reload_slot)
	_update_ammo_hud()


func _water() -> void:
	var plot := _nearest_plot(WATER_RANGE)
	if plot == null:
		_toast("靠近地块 2m 内才能浇水")
		return
	var result := str(plot.call("water_crop"))
	_toast(result)
	if result == "浇水成功！":
		tool_used.emit("watering_can")


func _fertilize() -> void:
	var plot := _nearest_plot(WATER_RANGE)
	if plot == null:
		_toast("靠近作物 2m 内才能施肥")
		return
	var result := str(plot.call("fertilize_crop"))
	_toast(result)
	if result == "施肥成功！":
		tool_used.emit("fertilizer")


## 普通种子（胡萝卜/南瓜）左键：2.5m 内最近地块（含霸主地）；霸主地拒绝，普通地交给 Plot.use_seed。
func _use_seed(seed_item_id: String) -> void:
	var plot := _nearest_plot(SEED_RANGE)
	if plot == null:
		_toast("靠近地块 2.5m 内才能种植")
		return
	if _is_boss_plot(plot):
		_toast("霸主南瓜地只能种霸主种子（选中霸主种子按左键）")
		return
	if not plot.has_method("use_seed"):
		_toast("靠近地块 2.5m 内才能种植")
		return
	_toast(str(plot.call("use_seed", seed_item_id)))


## 霸主种子左键：2.5m 内最近的霸主南瓜地；没有时按“对普通地 / 完全无地块”给出不同提示。
func _use_boss_seed() -> void:
	var boss_plot := _nearest_boss_plot(SEED_RANGE)
	if boss_plot == null:
		if _nearest_plot(SEED_RANGE) != null:
			_toast("霸主种子只能在霸主南瓜地使用（靠近霸主南瓜地后选中按左键）")
		else:
			_toast("靠近霸主南瓜地 2.5m 内才能使用霸主种子")
		return
	_toast(str(boss_plot.call("plant_boss_seed")))


## 强化核心左键：2.5m 内最近霸主地投喂（只消耗选中的这一枚；由 BossPlot 校验阶段与选中物）
func _use_elite_core() -> void:
	var boss_plot := _nearest_boss_plot(SEED_RANGE)
	if boss_plot == null:
		_toast("靠近霸主南瓜地 2.5m 内才能投喂强化核心")
		return
	_toast(str(boss_plot.call("feed_elite_core")))


## 医疗包左键：满血拒绝不消耗；否则消耗选中的 1 个并回复 50 HP
func _use_medkit() -> void:
	if RunState.hp >= RunState.MAX_HP:
		_toast("生命值已满，不需要使用医疗包")
		return
	if RunState.get_selected_item_id() != "medkit":
		return
	var removed := RunState.remove_item_at(RunState.get_selected_slot())
	if removed.is_empty():
		return
	RunState.heal(RunState.MEDKIT_HEAL)
	_toast("使用 医疗包：回复 50 HP（HP %d/%d）" % [RunState.hp, RunState.MAX_HP])
	tool_used.emit("medkit")


func _update_ammo_hud() -> void:
	if _hud == null:
		_hud = get_tree().get_first_node_in_group("hud")
	if _hud == null:
		return
	var item_id := RunState.get_selected_item_id()
	if not WEAPONS.has(item_id):
		_hud.call("set_ammo_info", "")
		return
	var slot_index := RunState.get_selected_slot()
	var slot := RunState.get_slot(slot_index)
	if slot.is_empty():
		_hud.call("set_ammo_info", "")
		return
	var item_name := RunState.get_item_name(item_id)
	if _reloading and _reload_slot == slot_index and _reload_weapon == item_id:
		_hud.call("set_ammo_info", "%s 换弹中…" % item_name)
	else:
		_hud.call("set_ammo_info", "%s %d/%d" % [
			item_name,
			int(slot.get("ammo", 0)),
			int(WEAPONS[item_id]["magazine"]),
		])


func _update_aim_info() -> void:
	if _hud == null:
		_hud = get_tree().get_first_node_in_group("hud")
	if _hud == null:
		return
	var text := ""
	if camera != null:
		var hit := _raycast_dir(-camera.global_basis.z, AIM_RANGE, false, AIM_MASK)
		if not hit.is_empty():
			var plot_ref := resolve_aim_plot(hit.get("collider"))
			if plot_ref and plot_ref.has_method("get_crop_status_text"):
				text = str(plot_ref.call("get_crop_status_text"))
	_hud.call("set_crop_info", text)


## 从瞄准命中的碰撞体解析出地块（无则返回 null）
## 注意：Object.get_meta(name, null) 在对象没有该 meta 时仍会报错（Godot 把 null 默认值
## 视为“没给默认值”），所以必须先 has_meta 再读；害虫/核心等 layer 2 对象也会被瞄准射线命中。
static func resolve_aim_plot(collider: Variant) -> Node:
	if collider == null or not (collider is Object):
		return null
	var object := collider as Object
	var plot_ref: Variant = null
	if object.has_meta("plot_ref"):
		plot_ref = object.get_meta("plot_ref")
	if plot_ref == null and object.has_method("get_aim_plot"):
		plot_ref = object.call("get_aim_plot")
	if plot_ref is Node:
		return plot_ref as Node
	return null


func _raycast_dir(direction: Vector3, distance: float, areas_only: bool, mask: int) -> Dictionary:
	if player == null or camera == null:
		return {}
	var space := player.get_world_3d().direct_space_state
	var from := camera.global_position
	var to := from + direction * distance
	var query := PhysicsRayQueryParameters3D.create(from, to)
	query.collide_with_areas = true
	query.collide_with_bodies = not areas_only
	query.collision_mask = mask
	return space.intersect_ray(query)


func _nearest_plot(max_range: float) -> Node3D:
	if player == null:
		return null
	var best: Node3D = null
	var best_distance := max_range
	for node in get_tree().get_nodes_in_group("plots"):
		var plot := node as Node3D
		if plot == null:
			continue
		var distance := player.global_position.distance_to(plot.global_position)
		if distance <= best_distance:
			best = plot
			best_distance = distance
	return best


func _nearest_boss_plot(max_range: float) -> Node3D:
	if player == null:
		return null
	var best: Node3D = null
	var best_distance := max_range
	for node in get_tree().get_nodes_in_group("boss_plots"):
		var plot := node as Node3D
		if plot == null:
			continue
		var distance := player.global_position.distance_to(plot.global_position)
		if distance <= best_distance:
			best = plot
			best_distance = distance
	return best


func _is_boss_plot(node: Node) -> bool:
	if node == null:
		return false
	return node.is_in_group("boss_plots") or node.has_method("plant_boss_seed")


## 最近的、在 interaction_range 内的阿豆（guide_npc 组）；不在范围/无 → null
func _nearest_guide_in_range() -> Node3D:
	if player == null:
		return null
	var best: Node3D = null
	var best_distance := INF
	for node in get_tree().get_nodes_in_group("guide_npc"):
		var guide := node as Node3D
		if guide == null:
			continue
		var reach := 2.8
		var raw_reach: Variant = guide.get("interaction_range")
		if raw_reach != null:
			reach = float(raw_reach)
		var distance := player.global_position.distance_to(guide.global_position)
		if distance <= reach and distance < best_distance:
			best = guide
			best_distance = distance
	return best


# ================================================================ Q 丢弃落点 / ItemPickup

## 掉落地：优先正前方约 0.9–1.2m 可达地面，其次侧边/脚边；贴地并避开墙/掩体。
func _find_drop_position() -> Vector3:
	if player == null:
		return Vector3.ZERO
	var origin := player.global_position
	var forward := -player.global_transform.basis.z
	forward.y = 0.0
	if forward.length() < 0.01:
		forward = Vector3.FORWARD
	forward = forward.normalized()
	var right := forward.cross(Vector3.UP).normalized()
	var candidates: Array[Vector3] = [
		forward * 0.95,
		forward * 1.15,
		forward * 0.65,
		right * 0.8,
		-right * 0.8,
		forward * 0.9 + right * 0.5,
		forward * 0.9 - right * 0.5,
		Vector3.ZERO,
	]
	for offset in candidates:
		var target := origin + offset
		var ground := _reachable_ground_position(target, origin)
		if ground.is_finite():
			return ground
	# 兜底：玩家脚边（不落进墙里，仍可 E 拾取）；CharacterBody 原点约在胶囊中心
	return origin + Vector3(0.0, -0.9, 0.0)


## 在 target 的水平位置找可达地面：视线无阻挡 + 垂直射线贴地 + 落点净空。
## 失败返回 Vector3.INF。
func _reachable_ground_position(target: Vector3, origin: Vector3) -> Vector3:
	var world := player.get_world_3d()
	if world == null:
		return Vector3.INF
	var space := world.direct_space_state
	if space == null:
		return Vector3.INF
	var exclude: Array[RID] = []
	if player is CollisionObject3D:
		exclude.append((player as CollisionObject3D).get_rid())
	# 1) 水平视线：玩家胸口 → 目标上方；有墙/掩体挡着就换候选点
	var eye := origin + Vector3(0.0, 0.5, 0.0)
	var probe := Vector3(target.x, origin.y + 0.5, target.z)
	if eye.distance_to(probe) > 0.05:
		var sight := PhysicsRayQueryParameters3D.create(eye, probe)
		sight.collision_mask = 1
		sight.collide_with_areas = false
		sight.collide_with_bodies = true
		sight.exclude = exclude
		if not space.intersect_ray(sight).is_empty():
			return Vector3.INF
	# 2) 垂直射线贴地（静态障碍层 1）
	var down_from := Vector3(target.x, origin.y + 1.2, target.z)
	var down_to := Vector3(target.x, origin.y - 3.0, target.z)
	var down := PhysicsRayQueryParameters3D.create(down_from, down_to)
	down.collision_mask = 1
	down.collide_with_areas = false
	down.collide_with_bodies = true
	down.exclude = exclude
	var hit := space.intersect_ray(down)
	if hit.is_empty():
		return Vector3.INF
	var floor_pos: Vector3 = hit.get("position", target)
	# 3) 落点净空：球检测（排除玩家自身），避免落进墙体/掩体内部
	var sphere := SphereShape3D.new()
	sphere.radius = 0.22
	var shape_query := PhysicsShapeQueryParameters3D.new()
	shape_query.shape = sphere
	shape_query.transform = Transform3D(Basis.IDENTITY, floor_pos + Vector3(0.0, 0.3, 0.0))
	shape_query.collision_mask = 1
	shape_query.collide_with_bodies = true
	shape_query.collide_with_areas = false
	shape_query.exclude = exclude
	if not space.intersect_shape(shape_query, 4).is_empty():
		return Vector3.INF
	return floor_pos


func _spawn_item_pickup(item: Dictionary, drop_position: Vector3) -> Node3D:
	if item.is_empty() or ITEM_PICKUP_SCENE == null:
		return null
	var pickup := ITEM_PICKUP_SCENE.instantiate() as Node3D
	if pickup == null:
		return null
	var host: Node = player.get_parent() if player != null else get_tree().current_scene
	if host == null:
		host = get_tree().current_scene
	if host == null:
		pickup.free()
		return null
	host.add_child(pickup)
	pickup.global_position = drop_position
	if pickup.has_method("setup"):
		pickup.call("setup", item)
	return pickup


func _toast(text: String) -> void:
	if _hud == null:
		_hud = get_tree().get_first_node_in_group("hud")
	if _hud:
		_hud.call("show_toast", text)
