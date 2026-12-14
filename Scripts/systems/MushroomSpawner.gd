extends Node3D
## 蘑菇刷新器（M3 改版经济，D-015；D-018 起生成点避障）：在场地随机位置定时刷出小蘑菇（采后交给阿豆换钱，D-021）。
## 逻辑服务节点，无视觉；挂在 Level01 根下。
##
## D-018：生成点必须避开场景障碍（静态碰撞层 1 的物理形状探测）与其他可交互物/玩家，
## 避免刷进掩体、高台、围墙等障碍内部而无法靠近采集；刷新节奏（8s）、上限（6）、
## 开局数量（3）与回收价（20 金/朵）均不变。

const MUSHROOM_SCENE := preload("res://Scenes/Props/Mushroom.tscn")
## 场景障碍碰撞层：Level01/Geometry 的地面、围墙、掩体、高台、台阶都是 layer 1 的 StaticBody3D
const OBSTACLE_MASK := 1
## 需避让的组：地块（含 boss 地块）/ 可交互站 / 其他蘑菇，用水平距离判定
const AVOID_GROUPS := ["plots", "interactables", "mushrooms"]

@export var spawn_interval := 8.0
@export var max_alive := 6
@export var area_half_extent := 13.0
@export var spawn_y := 0.05
## 开局保底数量（0 金开局需要启动资金，避免卡死）
@export var initial_count := 3
## 障碍探测球半径（m）：以生成点上方 clearance_radius 处为球心，球底略高于地面（不误判地面）
@export var clearance_radius := 0.45
## 与地块 / 自动售货机 / 阿豆 / 其他蘑菇的最小水平间距（m）
@export var avoid_radius := 2.0
## 与玩家的最小水平间距（m），避免蘑菇直接刷在玩家脚下
@export var player_avoid_radius := 2.5
## 单次生成最多尝试的随机候选点数（全部失败则本次跳过，不刷入障碍）
@export var max_attempts := 40

var _timer := 0.0
## 首帧物理空间可能尚未包含全部静态碰撞体，延迟 2 个物理帧再生成开局蘑菇
var _initial_countdown := 2
var _rng := RandomNumberGenerator.new()
var _probe_shape: SphereShape3D = null


func _ready() -> void:
	add_to_group("mushroom_spawner")
	_rng.randomize()
	_probe_shape = SphereShape3D.new()
	_probe_shape.radius = clearance_radius
	_timer = spawn_interval


func _physics_process(delta: float) -> void:
	if _initial_countdown > 0:
		_initial_countdown -= 1
		if _initial_countdown == 0:
			_spawn_initial()
		return
	_timer -= delta
	if _timer > 0.0:
		return
	_timer = spawn_interval
	if get_tree().get_nodes_in_group("mushrooms").size() < max_alive:
		_spawn_one()


func _spawn_initial() -> void:
	for index in range(initial_count):
		_spawn_one()


## 截图/测试用：立即刷 N 朵（需在场景树/物理空间就绪后调用）
func debug_spawn(count: int) -> void:
	for index in range(count):
		_spawn_one()


## 在场地内随机挑一个合法生成点（返回父节点本地坐标）；尝试 max_attempts 次仍失败返回 Vector3.INF
func _pick_spawn_position() -> Vector3:
	for attempt in range(max_attempts):
		var local_pos := Vector3(
			_rng.randf_range(-area_half_extent, area_half_extent),
			spawn_y,
			_rng.randf_range(-area_half_extent, area_half_extent)
		)
		if is_spawn_position_free(_local_to_world(local_pos)):
			return local_pos
	return Vector3.INF


## 生成一朵；无合法位置时返回 null（本次不刷）
func _spawn_one() -> Node3D:
	var local_pos := _pick_spawn_position()
	if not local_pos.is_finite():
		return null
	var mushroom := MUSHROOM_SCENE.instantiate() as Node3D
	if mushroom == null:
		return null
	# 先设本地坐标再入树（蘑菇与刷新器同父级：当前即 Level01 根，变换为原点）
	mushroom.position = local_pos
	var host := get_parent()
	if host == null:
		mushroom.free()
		return null
	host.add_child(mushroom)
	return mushroom


## 生成点是否合法：不在障碍里，且远离地块/可交互站/其他蘑菇/玩家
func is_spawn_position_free(world_pos: Vector3) -> bool:
	if is_spawn_position_blocked(world_pos):
		return false
	for group_name in AVOID_GROUPS:
		if _is_near_group(world_pos, group_name, avoid_radius):
			return false
	if _is_near_group(world_pos, "player", player_avoid_radius):
		return false
	return true


## 障碍探测：生成点上方 clearance_radius 处的球是否与 layer 1 的物理障碍重叠
## 球心 = 生成点 + (0, clearance_radius, 0)：spawn_y=0.05 时球底 y=0.05，地面顶面 y=0 不会被误判
func is_spawn_position_blocked(world_pos: Vector3) -> bool:
	if not is_inside_tree():
		return false
	var space := get_world_3d().direct_space_state
	if space == null:
		return false
	if _probe_shape == null:
		_probe_shape = SphereShape3D.new()
		_probe_shape.radius = clearance_radius
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = _probe_shape
	query.transform = Transform3D(Basis.IDENTITY, world_pos + Vector3(0.0, clearance_radius, 0.0))
	query.collision_mask = OBSTACLE_MASK
	query.collide_with_bodies = true
	query.collide_with_areas = false
	var hits := space.intersect_shape(query, 8)
	return not hits.is_empty()


func _is_near_group(world_pos: Vector3, group_name: String, radius: float) -> bool:
	for node in get_tree().get_nodes_in_group(group_name):
		var target := node as Node3D
		if target == null:
			continue
		var offset := target.global_position - world_pos
		if Vector2(offset.x, offset.z).length() <= radius:
			return true
	return false


## 本地坐标 → 世界坐标（蘑菇挂在刷新器的父节点下，因此换算用父节点的全局变换）
func _local_to_world(local_pos: Vector3) -> Vector3:
	var host := get_parent() as Node3D
	if host != null:
		return host.global_transform * local_pos
	return local_pos
