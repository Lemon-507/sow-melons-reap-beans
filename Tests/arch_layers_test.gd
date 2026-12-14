extends Node
## 架构分层守卫（D-008）：实例化实体场景，断言「逻辑 / Visual / 碰撞」三层结构与事件契约。
##
## 运行：powershell -ExecutionPolicy Bypass -File tools/dev.ps1 check `
##          -Scene res://Tests/arch_layers_test.tscn -Frames 120 -NoImport
##
## 迁移新的实体场景后，把它加进对应检查即可自动纳入回归（M2 覆盖 Plot/Monster，M3 扩 Boss/Pest）。

const PLOT_SCENE := preload("res://Scenes/Props/Plot.tscn")
const MONSTER_SCENE := preload("res://Scenes/Props/Monster.tscn")
const BOSS_SCENE := preload("res://Scenes/Props/Boss.tscn")
const MUSHROOM_SCENE := preload("res://Scenes/Props/Mushroom.tscn")
const PEST_SCENE := preload("res://Scenes/Props/Pest.tscn")

var _failed: bool = false


func _ready() -> void:
	_check_common(PLOT_SCENE, "Plot.tscn")
	_check_plot_contract(PLOT_SCENE)
	_check_common(MONSTER_SCENE, "Monster.tscn")
	_check_monster_contract(MONSTER_SCENE)
	_check_common(BOSS_SCENE, "Boss.tscn")
	_check_boss_contract(BOSS_SCENE)
	_check_pest_contract(PEST_SCENE)
	_check_mushroom_contract(MUSHROOM_SCENE)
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
	_expect(monster.has_method("get_hp"), "Monster.tscn 保留逻辑 API get_hp()")
	monster.queue_free()


func _check_boss_contract(scene: PackedScene) -> void:
	var boss: Node = scene.instantiate()
	add_child(boss)
	for signal_name in ["phase_changed", "exposed_changed", "hurt", "died", "telegraph_requested", "telegraph_cleared"]:
		_expect(boss.has_signal(signal_name), "Boss.tscn 有信号 " + signal_name)
	_expect(boss.has_method("take_damage"), "Boss.tscn 保留逻辑 API take_damage()")
	_expect(boss.has_method("get_hp"), "Boss.tscn 保留逻辑 API get_hp()")
	_expect(boss.has_method("debug_show_telegraph"), "Boss.tscn 保留调试钩子 debug_show_telegraph()")
	boss.queue_free()


## 害虫是轻量实体：逻辑根 Area3D + Visual 子场景，不需要 VisualController/锚点
func _check_pest_contract(scene: PackedScene) -> void:
	var pest: Node = scene.instantiate()
	add_child(pest)
	_expect(pest is Area3D, "Pest.tscn 逻辑根是 Area3D")
	var visual: Node = pest.get_node_or_null("Visual")
	_expect(visual != null, "Pest.tscn 有 Visual 子节点")
	if visual != null:
		_expect(not _has_collision(visual), "Pest.tscn Visual 层不含碰撞体")
	_expect(pest.collision_layer == 2, "Pest.tscn 碰撞在 layer 2（实际 %d）" % pest.collision_layer)
	_expect(pest.has_method("take_damage"), "Pest.tscn 保留逻辑 API take_damage()")
	_expect(pest.has_method("get_aim_plot"), "Pest.tscn 保留瞄准解析 get_aim_plot()")
	pest.queue_free()


## 小蘑菇：轻量采集物（Area3D 逻辑根 + Visual，碰撞层 2，属于 mushrooms 组）
## D-018：继承 Interactable 接入 E 键交互（加入 interactables 组，提示含"按 E"）
func _check_mushroom_contract(scene: PackedScene) -> void:
	var mushroom: Node = scene.instantiate()
	add_child(mushroom)
	_expect(mushroom is Area3D, "Mushroom.tscn 逻辑根是 Area3D")
	var visual: Node = mushroom.get_node_or_null("Visual")
	_expect(visual != null, "Mushroom.tscn 有 Visual 子节点")
	if visual != null:
		_expect(not _has_collision(visual), "Mushroom.tscn Visual 层不含碰撞体")
	_expect(mushroom.collision_layer == 2, "Mushroom.tscn 碰撞在 layer 2（实际 %d）" % mushroom.collision_layer)
	_expect(mushroom.is_in_group("mushrooms"), "Mushroom.tscn 加入 mushrooms 组")
	_expect(mushroom is Interactable, "Mushroom.tscn 继承 Interactable（E 交互）")
	_expect(mushroom.is_in_group("interactables"), "Mushroom.tscn 加入 interactables 组")
	_expect(str(mushroom.call("get_prompt", null)).contains("按 E"), "Mushroom.tscn 交互提示含按 E")
	mushroom.queue_free()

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
