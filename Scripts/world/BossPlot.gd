extends Interactable
## 霸主南瓜地（M4-S1）：霸主种子养育仪式（D-025：全部改为「选中物品 + 左键」，E 只提示/不推进）
##
## 流程（MVP_SPEC §6.3；D-019 投喂物改为强化核心；D-023 击败后延后结算；D-025 改为选中物品 + 左键）：
##   选中霸主种子按左键（plant_boss_seed）→ 选中喷壶按左键（water_crop）
##   → 选中肥料按左键（fertilize_crop）→ 选中强化核心按左键（feed_elite_core）
##   → 5 秒后霸主南瓜破土（两阶段战斗在 M4-S2）。基础核心不能顶替强化核心；E 绝不推进/不消耗。
##   D-026：击败霸主南瓜后不打开 ResultPanel —— 置 boss_defeated、停表，生成恰好 1 个霸主核心
##   ItemPickup（{item_id:"boss_core", name:"霸主核心", value:-1, ammo:-1}），并 toast 引导拾取后
##   回阿豆处按 F 交付；交付由 GuideNPC.secondary_interact 直接打开 ResultPanel（见 GuideNPC.gd）。
## 该脚本挂在 Scenes/Props/BossPlot.tscn 上；普通地块用 Plot.gd。
## 逻辑只发信号；本脚本直接维护占位视觉（种子球）与瞄准碰撞体。

const BOSS_SCENE := preload("res://Scenes/Props/Boss.tscn")
const ITEM_PICKUP_SCENE := preload("res://Scenes/Props/ItemPickup.tscn")
const EMERGE_DELAY := 5.0
const AIM_LAYER := 4
const BOSS_SEED_ID := "boss_seed"
const ELITE_CORE_ID := "elite_core"
const FERTILIZER_ID := "fertilizer"
const BOSS_CORE_ITEM_ID := "boss_core"
const BOSS_CORE_NAME := "霸主核心"
const BOSS_DEFEATED_TOAST := "霸主南瓜被击败！能源够了 —— 拾取霸主核心，回阿豆那里按 F 交付"
const ORDER_HINT := "现在不需要投喂强化核心（仪式顺序：霸主种子 → 浇水 → 施肥 → 强化核心）"

enum Ritual { EMPTY, PLANTED, WATERED, FERTILIZED, WAITING, BOSS }

var _ritual: Ritual = Ritual.EMPTY
var _wait_timer: float = 0.0
var _boss: Node = null
var _seed_visual: MeshInstance3D = null
var _seed_material: StandardMaterial3D = null
## D-026：本次遭遇是否已经生成过霸主核心（防止 on_boss_defeated 被重复调用掉多个核心）
var _boss_core_spawned: bool = false


func _ready() -> void:
	super._ready()
	add_to_group("plots")
	add_to_group("boss_plots")
	_create_visuals()


func _process(delta: float) -> void:
	if _ritual != Ritual.WAITING:
		return
	_wait_timer -= delta
	if _wait_timer <= 0.0:
		_spawn_boss()


func get_prompt(_player: Node) -> String:
	if _boss and is_instance_valid(_boss):
		return "霸主南瓜战进行中（HP %d/%d）" % [int(_boss.call("get_hp")), int(_boss.call("get_max_hp"))]
	match _ritual:
		Ritual.EMPTY:
			return "霸主南瓜地：选中霸主种子按左键种下"
		Ritual.PLANTED:
			return "养育仪式 1/3：选中喷壶按左键浇水"
		Ritual.WATERED:
			return "养育仪式 2/3：选中肥料按左键施肥"
		Ritual.FERTILIZED:
			return "养育仪式 3/3：选中强化核心按左键投喂"
		Ritual.WAITING:
			return "仪式完成！霸主南瓜 %.1f 秒后破土…" % maxf(_wait_timer, 0.0)
		Ritual.BOSS:
			return "霸主南瓜战进行中"
	return ""


## 按 E：绝不改 _ritual、不消耗；只提示当前提示文案（种植/浇水/施肥/投喂全部走左键物品入口）
func interact(_player: Node) -> void:
	show_toast(get_prompt(null))


# ================================================================ 左键物品入口（PlayerTool / DevTools 调用）

## 选中霸主种子按左键：仅 EMPTY 且当前选中 boss_seed 时成功（消耗选中的那枚 → 仪式 1/3）
func plant_boss_seed() -> String:
	if _ritual != Ritual.EMPTY:
		return "现在不需要种下霸主种子"
	if RunState.get_selected_item_id() != BOSS_SEED_ID:
		return "先选中霸主种子按左键种下"
	if RunState.remove_item_at(RunState.get_selected_slot()).is_empty():
		return "先选中霸主种子按左键种下"
	_ritual = Ritual.PLANTED
	_update_visual()
	return "种下霸主种子（仪式 1/3：浇水）"


## 选中强化核心按左键投喂：仅 FERTILIZED 且当前选中 elite_core 时成功（消耗选中的那一枚 → 等待破土）
func feed_elite_core() -> String:
	if _ritual != Ritual.FERTILIZED:
		return ORDER_HINT
	if RunState.get_selected_item_id() != ELITE_CORE_ID:
		return "先选中强化核心按左键投喂"
	if RunState.remove_item_at(RunState.get_selected_slot()).is_empty():
		return "先选中强化核心按左键投喂"
	_ritual = Ritual.WAITING
	_wait_timer = EMERGE_DELAY
	_update_visual()
	return "强化核心投喂完成！霸主南瓜将在 %.0f 秒后破土" % EMERGE_DELAY


## 喷壶浇水（选中喷壶按左键；仪式第 1 步；不消耗喷壶）
func water_crop() -> String:
	if _ritual == Ritual.PLANTED:
		_ritual = Ritual.WATERED
		_update_visual()
		return "仪式 1/3 完成：已浇水"
	if _ritual == Ritual.EMPTY:
		return "先选中霸主种子按左键种下"
	if _ritual == Ritual.WAITING or _ritual == Ritual.BOSS:
		return "现在不需要浇水"
	return "水已足够"


## 肥料施肥（选中肥料按左键；仪式第 2 步；成功才消耗选中的 1 个肥料）
func fertilize_crop() -> String:
	if _ritual == Ritual.WATERED:
		if RunState.get_selected_item_id() != FERTILIZER_ID:
			return "现在不能施肥"
		if RunState.remove_item_at(RunState.get_selected_slot()).is_empty():
			return "现在不能施肥"
		_ritual = Ritual.FERTILIZED
		_update_visual()
		return "仪式 2/3 完成：已施肥"
	if _ritual == Ritual.PLANTED:
		return "先浇水（选中喷壶按左键）"
	if _ritual == Ritual.EMPTY:
		return "先选中霸主种子按左键种下"
	return "现在不需要施肥"


## 瞄准该地块时 HUD 顶部状态（空/仪式阶段/等待/HP；不含旧按键文案）
func get_crop_status_text() -> String:
	if _boss and is_instance_valid(_boss):
		return "霸主南瓜 · HP %d/%d" % [int(_boss.call("get_hp")), int(_boss.call("get_max_hp"))]
	match _ritual:
		Ritual.EMPTY:
			return "霸主南瓜地 · 空（需要霸主种子）"
		Ritual.PLANTED:
			return "霸主南瓜地 · 仪式 1/3（浇水）"
		Ritual.WATERED:
			return "霸主南瓜地 · 仪式 2/3（施肥）"
		Ritual.FERTILIZED:
			return "霸主南瓜地 · 仪式 3/3（投喂强化核心）"
		Ritual.WAITING:
			return "霸主南瓜地 · 仪式完成，等待破土"
	return "霸主南瓜地"


## 测试/截图用：快进破土等待
func debug_advance_ritual(seconds: float) -> void:
	if _ritual != Ritual.WAITING:
		return
	_wait_timer -= seconds
	if _wait_timer <= 0.0:
		_spawn_boss()


## boss 被击败回调（D-026）：清空地块 + 置 boss_defeated + 停表 + 生成 1 个霸主核心掉落 + 新 toast；
## **不直接打开通关结算** —— 玩家必须 E 拾取霸主核心，回到阿豆旁按 F 交付后才直接显示结算。
## 重复调用不会重复生成核心（_boss_core_spawned 守卫）；R 重开/场景重载由场景释放清空掉落物。
func on_boss_defeated() -> void:
	if _boss_core_spawned:
		return
	_boss_core_spawned = true
	_boss = null
	_ritual = Ritual.EMPTY
	if _seed_visual != null:
		_seed_visual.visible = false
	RunState.boss_defeated = true
	RunState.run_active = false
	_spawn_boss_core_pickup()
	show_toast(BOSS_DEFEATED_TOAST)


## D-026：在霸主地附近、靠玩家一侧的可达地面生成恰好 1 个霸主核心 ItemPickup。
## 没有玩家时退回地块中心；物理射线失败（测试无地面/无物理世界）也退回地块中心，保证流程不丢物品。
func _spawn_boss_core_pickup() -> Node3D:
	if ITEM_PICKUP_SCENE == null:
		return null
	var pickup := ITEM_PICKUP_SCENE.instantiate() as Node3D
	if pickup == null:
		return null
	var host: Node = get_parent()
	if host == null:
		host = get_tree().current_scene
	if host == null:
		pickup.free()
		return null
	pickup.name = "BossCorePickup"
	host.add_child(pickup)
	pickup.global_position = _find_boss_core_drop_position()
	if pickup.has_method("setup"):
		pickup.call("setup", {
			"item_id": BOSS_CORE_ITEM_ID,
			"name": BOSS_CORE_NAME,
			"value": -1,
			"ammo": -1,
		})
	return pickup


## 落点：靠玩家一侧、离地块约 1.6–2.4m（玩家更靠近该点时 HUD 显示「按 E 拾取 霸主核心」而不是地块提示）；
## 优先落在地块与玩家之间；玩家极近时落在玩家外侧一点。逐候选射线贴地并检查净空。
func _find_boss_core_drop_position() -> Vector3:
	var origin := global_position
	var player := get_tree().get_first_node_in_group("player") as Node3D
	if player == null or not is_instance_valid(player):
		return origin
	var to_player := player.global_position - origin
	to_player.y = 0.0
	var player_distance := to_player.length()
	var direction := Vector3.ZERO
	if player_distance >= 0.05:
		direction = to_player / player_distance
	else:
		direction = -player.global_transform.basis.z
		direction.y = 0.0
		if direction.length() < 0.01:
			direction = Vector3.FORWARD
		direction = direction.normalized()
	var primary_radius := clampf(player_distance - 0.8, 1.6, 2.4)
	if player_distance < 1.2:
		primary_radius = clampf(player_distance + 0.35, 0.35, 1.2)
	var radii: Array[float] = [primary_radius, 2.0, 1.6, 0.8]
	for angle_deg in [0.0, -25.0, 25.0, -50.0, 50.0]:
		var candidate_dir := direction.rotated(Vector3.UP, deg_to_rad(angle_deg))
		for radius in radii:
			var target := origin + candidate_dir * radius
			var ground := _ground_position_at(target, origin)
			if ground.is_finite():
				return ground
	# 射线全部失败（无地面/无物理世界/极端位置）：退回地块中心，保证核心不会丢失。
	return origin


## 在 target 的水平位置找静态地面（层 1），排除玩家，并检查落点 0.3m 高度球体净空。
## 失败返回 Vector3.INF。
func _ground_position_at(target: Vector3, origin: Vector3) -> Vector3:
	if not is_inside_tree():
		return Vector3.INF
	var world := get_world_3d()
	if world == null:
		return Vector3.INF
	var space := world.direct_space_state
	if space == null:
		return Vector3.INF
	var exclude: Array[RID] = []
	var player := get_tree().get_first_node_in_group("player")
	if player is CollisionObject3D:
		exclude.append((player as CollisionObject3D).get_rid())
	var down_from := Vector3(target.x, origin.y + 3.0, target.z)
	var down_to := Vector3(target.x, origin.y - 2.0, target.z)
	var down := PhysicsRayQueryParameters3D.create(down_from, down_to)
	down.collision_mask = 1
	down.collide_with_areas = false
	down.collide_with_bodies = true
	down.exclude = exclude
	var hit := space.intersect_ray(down)
	if hit.is_empty():
		return Vector3.INF
	var floor_pos: Vector3 = hit.get("position", target)
	if absf(floor_pos.y - origin.y) > 1.25:
		return Vector3.INF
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


func _spawn_boss() -> void:
	if _ritual != Ritual.WAITING:
		return
	_ritual = Ritual.BOSS
	_seed_visual.visible = false
	var boss := BOSS_SCENE.instantiate()
	get_parent().add_child(boss)
	boss.global_position = global_position + Vector3(0.0, 1.6, 0.0)
	boss.call("setup", self)
	_boss = boss
	show_toast("霸主南瓜破土！")


func _create_visuals() -> void:
	# 仪式进度占位：一颗会变大的种子球
	_seed_material = StandardMaterial3D.new()
	_seed_material.albedo_color = Color(0.55, 0.35, 0.15, 1)
	var sphere := SphereMesh.new()
	sphere.radius = 0.25
	sphere.height = 0.5
	_seed_visual = MeshInstance3D.new()
	_seed_visual.mesh = sphere
	_seed_visual.material_override = _seed_material
	_seed_visual.position = Vector3(0.0, 0.25, 0.0)
	_seed_visual.visible = false
	add_child(_seed_visual)

	# 瞄准信息碰撞体（layer 4，带 plot_ref meta）
	var shape := BoxShape3D.new()
	shape.size = Vector3(3, 0.6, 3)
	var collision := CollisionShape3D.new()
	collision.shape = shape
	var aim_body := StaticBody3D.new()
	aim_body.collision_layer = AIM_LAYER
	aim_body.collision_mask = 0
	aim_body.position = Vector3(0.0, 0.3, 0.0)
	aim_body.set_meta("plot_ref", self)
	aim_body.add_child(collision)
	add_child(aim_body)


func _update_visual() -> void:
	if _seed_visual == null:
		return
	match _ritual:
		Ritual.EMPTY, Ritual.BOSS:
			_seed_visual.visible = false
		Ritual.PLANTED:
			_seed_visual.visible = true
			_seed_visual.scale = Vector3.ONE * 0.8
			_seed_material.albedo_color = Color(0.55, 0.35, 0.15, 1)
		Ritual.WATERED:
			_seed_visual.visible = true
			_seed_visual.scale = Vector3.ONE * 1.1
			_seed_material.albedo_color = Color(0.4, 0.6, 0.2, 1)
		Ritual.FERTILIZED:
			_seed_visual.visible = true
			_seed_visual.scale = Vector3.ONE * 1.4
			_seed_material.albedo_color = Color(0.3, 0.75, 0.25, 1)
		Ritual.WAITING:
			_seed_visual.visible = true
			_seed_visual.scale = Vector3.ONE * (1.4 + 0.1 * sin(Time.get_ticks_msec() / 120.0))
			_seed_material.albedo_color = Color(0.85, 0.4, 0.2, 1)
