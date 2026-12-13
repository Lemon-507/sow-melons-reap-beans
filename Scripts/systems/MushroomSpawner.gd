extends Node3D
## 蘑菇刷新器（M3 改版经济，D-015）：在场地随机位置定时刷出小蘑菇（采集后回收站卖钱）。
## 逻辑服务节点，无视觉；挂在 Level01 根下。

const MUSHROOM_SCENE := preload("res://Scenes/Props/Mushroom.tscn")

@export var spawn_interval := 8.0
@export var max_alive := 6
@export var area_half_extent := 13.0
@export var spawn_y := 0.05
## 开局保底数量（0 金开局需要启动资金，避免卡死）
@export var initial_count := 3

var _timer := 0.0


func _ready() -> void:
	add_to_group("mushroom_spawner")
	# 延迟到本帧末再生成：避免父节点还在 setup children 时 add_child 失败
	_spawn_initial.call_deferred()
	_timer = spawn_interval


func _spawn_initial() -> void:
	for index in range(initial_count):
		_spawn_one()


func _process(delta: float) -> void:
	_timer -= delta
	if _timer > 0.0:
		return
	_timer = spawn_interval
	if get_tree().get_nodes_in_group("mushrooms").size() < max_alive:
		_spawn_one()


## 截图/测试用：立即刷 N 朵（需在场景树就绪后调用）
func debug_spawn(count: int) -> void:
	for index in range(count):
		_spawn_one()


func _spawn_one() -> void:
	var mushroom := MUSHROOM_SCENE.instantiate() as Node3D
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	# 先设本地坐标再入树（刷新器与蘑菇同父级，父级即 Level01 根，变换为原点）
	mushroom.position = Vector3(
		rng.randf_range(-area_half_extent, area_half_extent),
		spawn_y,
		rng.randf_range(-area_half_extent, area_half_extent)
	)
	get_parent().add_child(mushroom)
