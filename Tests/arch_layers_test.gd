extends Node
## 架构分层守卫（M2 脚手架，D-008）：实例化实体场景，断言「逻辑 / Visual / 碰撞」三层结构与事件契约。
##
## 运行：powershell -ExecutionPolicy Bypass -File tools/dev.ps1 check `
##          -Scene res://Tests/arch_layers_test.tscn -Frames 120 -NoImport
##
## 迁移新的实体场景后，把它加进对应检查列表即可自动纳入回归（M2/M3 逐步覆盖怪物/BOSS/道具）。

const PLOT_SCENE := preload("res://Scenes/Props/Plot.tscn")
const MONSTER_SCENE := preload("res://Scenes/Props/Monster.tscn")

var _failed: bool = false


func _ready() -> void:
	_check_common(PLOT_SCENE, "Plot.tscn")
	_check_plot_contract(PLOT_SCENE)
	_check_common(MONSTER_SCENE, "Monster.tscn")
	_check_monster_contract(MONSTER_SCENE)
	print("[arch_layers_test] RESULT: " + ("FAIL" if _failed else "PASS"))
	get_tree().quit(1 if _failed else 0)


## 所有实体共用的三层结构契约
func _check_common(scene: PackedScene, label: String) -> void:
	var entity: Node = scene.instantiate()
	add_child(entity)

	_expect(entity is Node3D, label + " 逻辑根是 Node3D")
	for child_name in ["Visual", "VFXAnchor", "AudioAnchor", "VisualController"]:
		_expect(entity.get_node_or_null(child_name) != null, "%s 有 %s 子节点" % [label, child_name])

	var visual: Node = entity.get_node_or_null("Visual")
	if visual != null:
		_expect(not _has_collision(visual), label + " Visual 层不含碰撞体")
		_expect(visual.get_script() != entity.get_script(), label + " Visual 与逻辑脚本不同")

	var controller: Node = entity.get_node_or_null("VisualController")
	if controller != null and controller.get_script() != null:
		_expect(str(controller.get_script().resource_path).ends_with("VisualController.gd"), label + " VisualController 脚本正确")

	if label.begins_with("Monster"):
		_expect(entity.has_method("get_hp"), label + " 保留逻辑 API get_hp()")
	entity.queue_free()


func _check_plot_contract(scene: PackedScene) -> void:
	var plot: Node = scene.instantiate()
	add_child(plot)
	var aim: Node = plot.get_node_or_null("AimArea")
	_expect(aim != null, "Plot.tscn 有 AimArea 碰撞节点")
	if aim != null:
		_expect(aim.collision_layer == 4, "Plot.tscn AimArea 在 layer 4（实际 %d）" % aim.collision_layer)
	_expect(plot.has_method("get_visual_state"), "Plot.tscn 提供只读 get_visual_state()")
	for signal_name in ["crop_state_changed", "crop_progress_changed", "watered", "fertilized", "harvested", "mutated", "monster_killed"]:
		_expect(plot.has_signal(signal_name), "Plot.tscn 有信号 " + signal_name)
	plot.queue_free()


func _check_monster_contract(scene: PackedScene) -> void:
	var monster: Node = scene.instantiate()
	add_child(monster)
	for signal_name in ["hurt", "died"]:
		_expect(monster.has_signal(signal_name), "Monster.tscn 有信号 " + signal_name)
	_expect(monster.has_method("take_damage"), "Monster.tscn 保留逻辑 API take_damage()")
	monster.queue_free()


func _has_collision(node: Node) -> bool:
	if node == null:
		return false
	if node is CollisionShape3D or node is CollisionPolygon3D or node is CollisionObject3D:
		return true
	for child in node.get_children():
		if _has_collision(child):
			return true
	return false


func _expect(condition: bool, label: String) -> void:
	if not condition:
		_failed = true
	print("[arch_layers_test] %s %s" % ["OK  " if condition else "FAIL", label])
