extends Node
## 玩家交互组件（M1 框架）
##
## 每物理帧在玩家附近寻找最近的可交互对象，把提示推给 HUD；按 E 触发 interact()。
## 交互对象需继承 Interactable 并自动加入 "interactables" 组。
## 交互规则集中在 interaction_range（每个对象可单独配置），后续 M2 可加视线判定。

## 玩家节点（场景里指向父节点）
@export var player: Node3D

var _current: Interactable = null
var _hud: Node = null


func _ready() -> void:
	_hud = get_tree().get_first_node_in_group("hud")


func _physics_process(_delta: float) -> void:
	if _hud == null:
		_hud = get_tree().get_first_node_in_group("hud")
	# 交互对象可能自我释放（如蘑菇被采集后 queue_free），清掉失效引用
	if not is_instance_valid(_current):
		_current = null

	var best: Interactable = null
	var best_distance := INF
	if player:
		for node in get_tree().get_nodes_in_group("interactables"):
			var interactable := node as Interactable
			if interactable == null or not interactable.can_interact(player):
				continue
			var distance := player.global_position.distance_to(interactable.global_position)
			if distance <= interactable.interaction_range and distance < best_distance:
				best = interactable
				best_distance = distance

	if best != _current:
		_current = best
	if _hud:
		if _current:
			_hud.call("set_prompt", _current.get_prompt(player))
		else:
			_hud.call("set_prompt", "")


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("interact"):
		try_interact()


## 触发当前对象的交互（E 键与自动化截图/测试共用同一入口）
func try_interact() -> void:
	if _current:
		_current.interact(player)
