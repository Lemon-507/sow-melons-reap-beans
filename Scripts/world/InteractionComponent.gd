class_name InteractionComponent
extends Node
## E 交互：每物理帧选择最近的可用交互对象并更新 HUD 提示。

var current_target: Node = null
var current_prompt: String = ""


func _physics_process(_delta: float) -> void:
	if get_tree().paused:
		return
	var player := get_parent()
	var target := _find_best_target(player)
	current_target = target
	var prompt := ""
	if target != null and target.has_method("get_prompt"):
		prompt = str(target.call("get_prompt", player))
	if prompt != current_prompt:
		current_prompt = prompt
	_update_hud_prompt(current_prompt)


func _unhandled_input(event: InputEvent) -> void:
	if get_tree().paused:
		return
	if event.is_action_pressed("interact"):
		try_interact()


func try_interact() -> bool:
	if get_tree().paused:
		return false
	var player := get_parent()
	var target := _find_best_target(player)
	if target == null or not target.has_method("interact"):
		return false
	current_target = target
	target.call("interact", player)
	return true


func _find_best_target(player: Node) -> Node:
	var best: Node = null
	var best_distance := INF
	if player is not Node3D:
		return null
	var player_pos: Vector3 = (player as Node3D).global_position
	for candidate in get_tree().get_nodes_in_group("interactables"):
		if candidate == null or not is_instance_valid(candidate) or not (candidate is Node3D):
			continue
		if candidate.has_method("can_interact") and not bool(candidate.call("can_interact")):
			continue
		var range_value := 2.0
		var range_property: Variant = candidate.get("interaction_range")
		if range_property != null:
			range_value = float(range_property)
		var distance := (candidate as Node3D).global_position.distance_to(player_pos)
		if distance <= range_value and distance < best_distance:
			best = candidate
			best_distance = distance
	return best


func _update_hud_prompt(text: String) -> void:
	if get_tree() == null:
		return
	var hud := get_tree().get_first_node_in_group("hud")
	if hud != null and hud.has_method("set_prompt"):
		hud.call("set_prompt", text)
