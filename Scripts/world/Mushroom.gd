class_name Mushroom
extends Area3D
## 场景蘑菇：E 拾取（价值 20），自转视觉，缺失模型时程序化回退。

const MODEL_PATH := "res://Assets/Models/Items/Mushroom/Mushrooms.glb"
const VALUE := 20
const SPIN_SPEED := 1.5
const LONGEST := 0.42

var interaction_range: float = 2.0
var _visual: Node3D


func _ready() -> void:
	add_to_group("mushrooms")
	add_to_group("interactables")
	collision_layer = 2
	collision_mask = 0
	monitoring = false
	var shape := CollisionShape3D.new()
	shape.name = "CollisionShape3D"
	var sphere := SphereShape3D.new()
	sphere.radius = 0.25
	shape.shape = sphere
	add_child(shape)
	_visual = Node3D.new()
	_visual.name = "Visual"
	add_child(_visual)
	var model := ModelUtil.create_model(_visual, MODEL_PATH, {
		"name": "MushroomModel",
		"target_longest": LONGEST,
		"bottom": true,
		"center_all": false,
	})
	if model == null:
		_build_fallback()


func _build_fallback() -> void:
	var stem := MeshInstance3D.new()
	var stem_mesh := CylinderMesh.new()
	stem_mesh.top_radius = 0.045
	stem_mesh.bottom_radius = 0.06
	stem_mesh.height = 0.18
	stem.mesh = stem_mesh
	stem.material_override = ModelUtil.make_standard_material(Color(0.92, 0.9, 0.84))
	stem.position = Vector3(0, 0.09, 0)
	_visual.add_child(stem)
	var cap := ModelUtil.make_sphere_mesh(0.17, Color(0.82, 0.16, 0.12), 0.12)
	cap.name = "Cap"
	cap.position = Vector3(0, 0.2, 0)
	_visual.add_child(cap)


func _process(delta: float) -> void:
	if _visual != null:
		_visual.rotate_y(delta * SPIN_SPEED)


func get_prompt(_player: Node = null) -> String:
	return "按 E 拾取 蘑菇（价值 %d 金）" % VALUE


func interact(_player: Node = null) -> void:
	if not RunState.has_empty_slot():
		_toast("物品栏已满（5/5），无法拾取")
		return
	var slot := RunState.add_item("mushroom", VALUE)
	if slot < 0:
		_toast("物品栏已满（5/5），无法拾取")
		return
	_toast("拾取 蘑菇（价值 %d 金）" % VALUE)
	Sfx.play_recycle()
	queue_free()


func _toast(text: String) -> void:
	if get_tree() == null:
		return
	var hud := get_tree().get_first_node_in_group("hud")
	if hud != null and hud.has_method("toast"):
		hud.call("toast", text)
