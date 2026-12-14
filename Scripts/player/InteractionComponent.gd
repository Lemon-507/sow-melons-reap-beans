extends Node
## 玩家交互组件（M1 框架；D-021 增加次级交互）
##
## 每物理帧在玩家附近寻找最近的可交互对象，把提示推给 HUD；按 E 触发 interact()。
## 交互对象需继承 Interactable 并自动加入 "interactables" 组。
## 交互规则集中在 interaction_range（每个对象可单独配置），后续 M2 可加视线判定。
## D-021：F 键（PlayerTool 的 fertilize）会先调用 try_secondary_interact()：
##   当前最近可交互对象若实现 secondary_interact()（如阿豆的 F 交付），则交给它处理并返回 true；
##   否则返回 false，由 PlayerTool 继续走原施肥逻辑。为将来其它“次级交互”保留通用接口。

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

	var best := _find_best()

	if best != _current:
		_current = best
	if _hud:
		if _current:
			_hud.call("set_prompt", _current.get_prompt(player))
		else:
			_hud.call("set_prompt", "")


## 当前离玩家最近、且在交互范围内的可交互对象（无则 null）
func _find_best() -> Interactable:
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
	return best


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("interact"):
		try_interact()


## 触发当前对象的交互（E 键与自动化截图/测试共用同一入口）
func try_interact() -> void:
	if get_tree().paused:
		return
	_current = _find_best()
	if _current:
		_current.interact(player)


## D-021：F 键次级交互（先用最新目标；当前最近对象实现了 secondary_interact 就调用并返回 true，
## 否则返回 false 让 PlayerTool 继续施肥）。E 与 F 共用同一“最近目标”，HUD 提示与按键行为一致。
func try_secondary_interact() -> bool:
	if get_tree().paused:
		return false
	_current = _find_best()
	if _current != null and _current.has_method("secondary_interact"):
		var handled: Variant = _current.call("secondary_interact", player)
		return handled is bool and bool(handled)
	return false
