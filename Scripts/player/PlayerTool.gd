extends Node
class_name PlayerTool
## 手持工具/武器（M3 改版，D-015）
##
## - 左键（tool_use）：草叉近战 / 手枪射击 / 步枪射击 / 喷壶浇水
## - F（fertilize）：D-021 起先交给当前最近可交互对象的次级交互（阿豆旁 = 交付核心/蘑菇），
##   未处理时才靠近作物施肥（D-019：+15 品质/次，每株最多 2 次）
## - 1~4（hotbar_N）：草叉 / 喷壶 / 手枪 / 步枪（手枪需自动售货机购买，步枪需 300 金 + 1 个基础核心）
## - 每帧：相机射线读取瞄准地块状态（水/肥/虫/怪物 HP）推给 HUD；武器弹药显示
##
## 武器参数（D-015/D-017）：手枪 15 伤害/6 发/换弹 1.2s（只能点按）；
## 步枪 15 伤害/30 发/0.2s 开火间隔（可长按连发）；草叉近战 10 伤害 / 2.2m / 0.6s 冷却。

@export var player: CharacterBody3D
@export var camera: Camera3D

## 逻辑 → 视觉层事件（D-008）：武器成功开火后广播，ViewModel 订阅做后坐力（纯视觉）
signal tool_used(tool_id: String)

## 浇水/施肥的靠近判定距离（MVP_SPEC §6.2：2m 内）
const WATER_RANGE := 2.0
## 瞄准信息射线长度
const AIM_RANGE := 6.0
## 瞄准信息只关心地块瞄准层(4)与害虫层(2)
const AIM_MASK := 6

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
var _ammo: Dictionary = {}
var _reloading: bool = false
var _reload_timer: float = 0.0
var _reload_weapon: String = ""
var _fire_timer: float = 0.0
var _melee_timer: float = 0.0


func _ready() -> void:
	_hud = get_tree().get_first_node_in_group("hud")
	for weapon_id in WEAPONS.keys():
		_ammo[weapon_id] = int(WEAPONS[weapon_id]["magazine"])


func _unhandled_input(event: InputEvent) -> void:
	for slot in range(1, RunState.TOOL_SLOTS.size() + 1):
		if event.is_action_pressed("hotbar_%d" % slot):
			if not RunState.select_tool(slot):
				_toast("未拥有该装备（自动售货机购买）")
			return
	if event.is_action_pressed("tool_use"):
		debug_use_tool()
	elif event.is_action_pressed("fertilize"):
		_handle_fertilize_key()


func _physics_process(delta: float) -> void:
	_tick_weapon(delta)
	_auto_fire_if_held()
	_update_aim_info()
	_update_ammo_hud()


## D-017：长按开火（仅 auto=true 的武器；手枪只能点按，走 _unhandled_input 的按下事件）
func _auto_fire_if_held() -> void:
	if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		return
	var tool_id := RunState.current_tool_id
	if not WEAPONS.has(tool_id):
		return
	if not bool(WEAPONS[tool_id].get("auto", false)):
		return
	if Input.is_action_pressed("tool_use"):
		_fire_weapon(tool_id)


## 使用当前工具（左键与自动化截图/测试共用入口）
func debug_use_tool() -> void:
	match RunState.current_tool_id:
		"watering_can":
			_water()
		"pitchfork":
			_melee()
		"pistol":
			_fire_weapon("pistol")
		"rifle":
			_fire_weapon("rifle")
		_:
			_toast("当前工具：%s" % RunState.current_tool_name())


## 施肥（F 键与自动化截图共用入口；D-021：与 F 键走同一优先级——先次级交互，再施肥）
func debug_fertilize() -> void:
	_handle_fertilize_key()


## F 键统一入口（D-021）：先让当前最近可交互对象做次级交互（如阿豆的 F 交付），
## 被处理就结束；否则走原施肥逻辑。站在阿豆旁按 F 不会触发“靠近作物才能施肥”。
func _handle_fertilize_key() -> void:
	if _try_secondary_interact():
		return
	_fertilize()


func _try_secondary_interact() -> bool:
	if player == null:
		return false
	var interaction := player.get_node_or_null("Interaction")
	if interaction != null and interaction.has_method("try_secondary_interact"):
		return bool(interaction.call("try_secondary_interact"))
	return false


func _tick_weapon(delta: float) -> void:
	if _melee_timer > 0.0:
		_melee_timer = maxf(_melee_timer - delta, 0.0)
	if _fire_timer > 0.0:
		_fire_timer = maxf(_fire_timer - delta, 0.0)
	if _reloading:
		_reload_timer -= delta
		if _reload_timer <= 0.0:
			_reloading = false
			_ammo[_reload_weapon] = int(WEAPONS[_reload_weapon]["magazine"])


## 草叉近战（D-015 初始武器）：相机前方 2.2m 内单体伤害
func _melee() -> void:
	if _melee_timer > 0.0:
		return
	_melee_timer = MELEE_COOLDOWN
	var hit := _raycast_dir(-camera.global_basis.z, MELEE_RANGE, false, 0xFFFFFFFF)
	if hit.is_empty():
		return
	var collider: Object = hit.get("collider")
	if collider != null and collider.has_method("take_damage"):
		collider.call("take_damage", MELEE_DAMAGE)
		tool_used.emit("pitchfork")


func _fire_weapon(weapon_id: String) -> void:
	if not RunState.owned_tools.has(weapon_id):
		return
	if _reloading or _fire_timer > 0.0:
		return
	var stats: Dictionary = WEAPONS[weapon_id]
	if int(_ammo.get(weapon_id, 0)) <= 0:
		_start_reload(weapon_id)
		return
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
	_ammo[weapon_id] = int(_ammo[weapon_id]) - 1
	_fire_timer = float(stats["cooldown"])
	Sfx.play_shot()
	tool_used.emit(weapon_id)
	if int(_ammo[weapon_id]) <= 0:
		_start_reload(weapon_id)


func _start_reload(weapon_id: String) -> void:
	if _reloading:
		return
	_reloading = true
	_reload_weapon = weapon_id
	_reload_timer = float(WEAPONS[weapon_id]["reload"])


func _water() -> void:
	var plot := _nearest_plot(WATER_RANGE)
	if plot == null:
		_toast("靠近地块 2m 内才能浇水")
		return
	_toast(str(plot.call("water_crop")))


func _fertilize() -> void:
	var plot := _nearest_plot(WATER_RANGE)
	if plot == null:
		_toast("靠近作物 2m 内才能施肥")
		return
	_toast(str(plot.call("fertilize_crop")))


func _update_ammo_hud() -> void:
	if _hud == null:
		return
	var tool_id := RunState.current_tool_id
	if not WEAPONS.has(tool_id):
		_hud.call("set_ammo_info", "")
		return
	if _reloading and _reload_weapon == tool_id:
		_hud.call("set_ammo_info", "%s 换弹中…" % RunState.current_tool_name())
	else:
		_hud.call("set_ammo_info", "%s %d/%d" % [
			RunState.current_tool_name(),
			int(_ammo.get(tool_id, 0)),
			int(WEAPONS[tool_id]["magazine"]),
		])


func _update_aim_info() -> void:
	if _hud == null:
		_hud = get_tree().get_first_node_in_group("hud")
	if _hud == null:
		return
	var text := ""
	var hit := _raycast_dir(-camera.global_basis.z, AIM_RANGE, false, AIM_MASK)
	if not hit.is_empty():
		var plot_ref := resolve_aim_plot(hit.get("collider"))
		if plot_ref and plot_ref.has_method("get_crop_status_text"):
			text = str(plot_ref.call("get_crop_status_text"))
	_hud.call("set_crop_info", text)


## 从瞄准命中的碰撞体解析出地块（无则返回 null）
## 注意：Object.get_meta(name, null) 在对象没有该 meta 时仍会报错（Godot 把 null 默认值
## 视为“没给默认值”），所以必须先 has_meta 再读；害虫/回收核心等 layer 2 对象也会被瞄准射线命中。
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


func _nearest_plot(max_range: float) -> Node:
	var best: Node = null
	var best_distance := max_range
	for node in get_tree().get_nodes_in_group("plots"):
		var plot := node as Node3D
		if plot == null:
			continue
		var distance := player.global_position.distance_to(plot.global_position)
		if distance <= best_distance:
			best = node
			best_distance = distance
	return best


func _toast(text: String) -> void:
	if _hud:
		_hud.call("show_toast", text)
