class_name MushroomSpawner
extends Node3D
## 蘑菇刷新：就绪后第 2 个物理帧生成 3 朵；之后每 8s 在 <6 朵时尝试 1 朵。

const INITIAL_COUNT := 3
const MAX_COUNT := 6
const RESPAWN_INTERVAL := 8.0
const SPAWN_RANGE := 13.0
const SPAWN_Y := 0.05
const MIN_DISTANCE_TO_PLOTS_AND_INTERACTABLES := 2.0
const MIN_DISTANCE_TO_PLAYER := 2.5
const OBSTACLE_RADIUS := 0.45
const MAX_ATTEMPTS := 40

var _initialized: bool = false
var _initial_frames: int = 2
var _timer: float = RESPAWN_INTERVAL
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	add_to_group("mushroom_spawner")
	_rng.randomize()


func _physics_process(delta: float) -> void:
	if not _initialized:
		_initial_frames -= 1
		if _initial_frames <= 0:
			for _index in range(INITIAL_COUNT):
				_try_spawn_one()
			_initialized = true
			_timer = RESPAWN_INTERVAL
		return
	_timer -= delta
	if _timer <= 0.0:
		_timer = RESPAWN_INTERVAL
		if get_tree().get_nodes_in_group("mushrooms").size() < MAX_COUNT:
			_try_spawn_one()


func spawn_mushroom_at(world_position: Vector3) -> Mushroom:
	var mushroom := Mushroom.new()
	mushroom.name = "Mushroom"
	add_child(mushroom)
	mushroom.global_position = world_position
	return mushroom


func _try_spawn_one() -> bool:
	for _attempt in range(MAX_ATTEMPTS):
		var candidate := _random_candidate()
		if _is_candidate_valid(candidate):
			spawn_mushroom_at(candidate)
			return true
	return false


func _random_candidate() -> Vector3:
	var parent := get_parent()
	var origin := Vector3.ZERO
	if parent is Node3D:
		origin = (parent as Node3D).global_position
	var x := _rng.randf_range(-SPAWN_RANGE, SPAWN_RANGE)
	var z := _rng.randf_range(-SPAWN_RANGE, SPAWN_RANGE)
	return origin + Vector3(x, SPAWN_Y, z)


func _is_candidate_valid(candidate: Vector3) -> bool:
	if get_tree() == null:
		return false
	var candidate_2d := Vector2(candidate.x, candidate.z)
	for group_name in ["plots", "interactables", "mushrooms"]:
		for node in get_tree().get_nodes_in_group(group_name):
			if node == null or not is_instance_valid(node) or not (node is Node3D):
				continue
			var pos: Vector3 = (node as Node3D).global_position
			if Vector2(pos.x, pos.z).distance_to(candidate_2d) <= MIN_DISTANCE_TO_PLOTS_AND_INTERACTABLES:
				return false
	for player in get_tree().get_nodes_in_group("player"):
		if player is Node3D:
			var ppos: Vector3 = (player as Node3D).global_position
			if Vector2(ppos.x, ppos.z).distance_to(candidate_2d) <= MIN_DISTANCE_TO_PLAYER:
				return false
	# 层 1 障碍重叠检测（半径 0.45 球，中心 y+0.45）。
	var world := get_world_3d()
	if world == null:
		return false
	var space := world.direct_space_state
	if space == null:
		return false
	var shape := SphereShape3D.new()
	shape.radius = OBSTACLE_RADIUS
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = shape
	query.transform = Transform3D(Basis.IDENTITY, candidate + Vector3(0, 0.45, 0))
	query.collision_mask = 1
	query.collide_with_bodies = true
	query.collide_with_areas = false
	var hits := space.intersect_shape(query, 1)
	return hits.is_empty()


func capture_state() -> Dictionary:
	return {
		"initialized": _initialized,
		"initial_frames": _initial_frames,
		"timer": _timer,
	}


func restore_state(data: Dictionary) -> void:
	_initialized = bool(data.get("initialized", true))
	_initial_frames = maxi(0, int(data.get("initial_frames", 0)))
	_timer = maxf(0.0, float(data.get("timer", RESPAWN_INTERVAL)))
	if _initialized:
		_initial_frames = 0
