extends Area3D
## 害虫（M2）：绕着作物缓慢绕圈，HP 5，被武器命中扣血，死亡后通知地块。
##
## 由 plot.gd 动态创建；D-032：世界视觉改由 Visual（PestVisual.gd）加载 Ladybug.glb，
## 旧红球 Visual/Body 仅作模型缺失回退；本脚本的战斗/绕圈/瞄准/碰撞逻辑不变。

var hp: int = 5
var plot: Node = null

var _center: Vector3 = Vector3.ZERO
var _angle: float = 0.0
var _radius: float = 0.55
var _height: float = 0.35
var _speed: float = 0.8


## 由地块在 add_child 之后调用
func setup(target_plot: Node, center_global: Vector3, start_angle: float) -> void:
	plot = target_plot
	_center = center_global
	_angle = start_angle
	add_to_group("pests")
	global_position = _center + Vector3(cos(_angle) * _radius, _height, sin(_angle) * _radius)


func _physics_process(delta: float) -> void:
	_angle += _speed * delta
	global_position = _center + Vector3(cos(_angle) * _radius, _height, sin(_angle) * _radius)


## 武器命中的唯一入口（玩家工具/测试共用）
func take_damage(amount: int) -> void:
	hp -= amount
	if hp <= 0:
		if plot and plot.has_method("on_pest_killed"):
			plot.call("on_pest_killed", self)
		queue_free()


## 瞄准害虫时也能显示对应地块的作物信息
func get_aim_plot() -> Node:
	return plot
