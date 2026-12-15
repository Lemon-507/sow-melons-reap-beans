extends Node3D
## 孢子弹幕（M4-S2 二阶段；D-030 提速）：直线飞行，碰到玩家造成 10 伤害后消失。
## 可走位躲避（D-030：速度 7.5 m/s；寿命 3.5s、10 伤害、命中半径 0.7、5 发、散布 (index-2)*0.09 不变）。

const SPEED := 7.5
const LIFETIME := 3.5
const DAMAGE := 10
const HIT_RADIUS := 0.7

var _direction: Vector3 = Vector3.ZERO
var _life: float = LIFETIME
var _player: Node3D = null


func setup(direction: Vector3) -> void:
	_direction = direction.normalized()


func _ready() -> void:
	add_to_group("spores")


func _physics_process(delta: float) -> void:
	_life -= delta
	if _life <= 0.0:
		queue_free()
		return
	global_position += _direction * SPEED * delta
	if _player == null:
		_player = get_tree().get_first_node_in_group("player") as Node3D
	if _player:
		var center := _player.global_position + Vector3(0, 0.9, 0)
		if global_position.distance_to(center) <= HIT_RADIUS:
			if _player.has_method("take_damage"):
				_player.call("take_damage", DAMAGE, Vector3.ZERO)
			queue_free()
