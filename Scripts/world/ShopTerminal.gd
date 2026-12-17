class_name ShopTerminal
extends StaticBody3D
## 自动售货机世界交互：E 打开 ShopPanel（2.5m）。

const MODEL_PATH := "res://Assets/Models/Props/VendingMachine/VendingMachine.glb"
const PROMPT := "自动售货机：按 E 打开（购买种子/武器/补给）"
const MISSING_PANEL := "自动售货机面板未加载（场景缺少 ShopPanel）"

var interaction_range: float = 2.5
var _visual: Node3D


func _ready() -> void:
	add_to_group("interactables")
	collision_layer = 1
	collision_mask = 0
	var shape_node := CollisionShape3D.new()
	shape_node.name = "CollisionShape3D"
	var box := BoxShape3D.new()
	box.size = Vector3(0.8, 2.0, 0.4)
	shape_node.shape = box
	shape_node.position = Vector3(0.0, 1.0, 0.0)
	add_child(shape_node)
	_visual = Node3D.new()
	_visual.name = "Visual"
	add_child(_visual)
	var model := ModelUtil.create_model(_visual, MODEL_PATH, {
		"name": "VendingMachineModel",
		"target_height": 2.0,
		"yaw": 180.0,
		"bottom": true,
	})
	if model == null:
		var box_mesh := MeshInstance3D.new()
		box_mesh.name = "FallbackBox"
		var mesh := BoxMesh.new()
		mesh.size = Vector3(0.8, 2.0, 0.4)
		box_mesh.mesh = mesh
		box_mesh.material_override = ModelUtil.make_standard_material(Color(0.95, 0.78, 0.16))
		box_mesh.position = Vector3(0.0, 1.0, 0.0)
		_visual.add_child(box_mesh)


func get_prompt(_player: Node = null) -> String:
	return PROMPT


func interact(_player: Node = null) -> void:
	if get_tree() == null:
		return
	var panel := get_tree().get_first_node_in_group("shop_panel")
	if panel == null or not panel.has_method("open"):
		_toast(MISSING_PANEL)
		return
	var opened: Variant = panel.call("open")
	if opened is bool and opened:
		Sfx.play_vending()


func _toast(text: String) -> void:
	var level := get_tree().get_first_node_in_group("level_controller") if get_tree() != null else null
	if level != null and level.has_method("toast"):
		level.call("toast", text)
		return
	var hud := get_tree().get_first_node_in_group("hud") if get_tree() != null else null
	if hud != null and hud.has_method("toast"):
		hud.call("toast", text)
