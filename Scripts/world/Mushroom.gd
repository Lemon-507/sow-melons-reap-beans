extends Area3D
## 小蘑菇（M3 改版经济，D-015）：地上随机刷新，靠近自动采集；
## 背包计数（RunState.mushroom_count），到回收站出售每朵 20 金。
## 三层拆分：逻辑根 Area3D（碰撞层 2，可被瞄准/不影响移动）+ Visual 灰盒蘑菇（无碰撞）。

const PICKUP_RADIUS := 1.3

var _player: Node3D = null
var _visual: Node3D = null


func _ready() -> void:
	add_to_group("mushrooms")
	collision_layer = 2
	collision_mask = 0
	monitoring = false
	monitorable = true
	_visual = get_node_or_null("Visual") as Node3D


func _physics_process(delta: float) -> void:
	if _visual != null:
		_visual.rotation.y += delta * 1.5
	if _player == null:
		_player = get_tree().get_first_node_in_group("player") as Node3D
	if _player == null:
		return
	var target := _player.global_position + Vector3(0.0, 0.6, 0.0)
	if global_position.distance_to(target) <= PICKUP_RADIUS:
		RunState.add_mushroom(1)
		var hud := get_tree().get_first_node_in_group("hud")
		if hud and hud.has_method("show_toast"):
			hud.call("show_toast", "采集蘑菇 +1（背包 %d 朵，回收站每朵 %d 金）" % [
				RunState.mushroom_count,
				RunState.MUSHROOM_PRICE,
			])
		queue_free()
