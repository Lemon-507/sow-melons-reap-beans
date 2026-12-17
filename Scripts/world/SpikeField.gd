class_name SpikeField
extends Node3D
## 地刺视觉：Antler 模型 0.12s 冒出 / 0.35s 停留 / 0.18s 缩回，纯视觉无碰撞。

const MODEL_PATH := "res://Assets/Models/Props/Antler/Antler.glb"
const EMERGE_TIME := 0.12
const HOLD_TIME := 0.35
const RETRACT_TIME := 0.18
const HEIGHT := 1.2
const YAWS := [25.0, 105.0, -65.0]

var _age: float = 0.0
var _spike_roots: Array[Node3D] = []


static func spawn_at(parent: Node, points: Array, surfaces: Array = []) -> SpikeField:
	var field := SpikeField.new()
	field.name = "SpikeField"
	field.add_to_group("boss_fx")
	parent.add_child(field)
	for index in range(points.size()):
		var point: Vector3 = points[index]
		var root := Node3D.new()
		root.name = "Spike%d" % index
		field.add_child(root)
		root.global_position = point
		root.scale = Vector3(0.01, 0.01, 0.01)
		var model := ModelUtil.create_model(root, MODEL_PATH, {
			"name": "AntlerModel",
			"target_height": HEIGHT,
			"bottom": true,
			"yaw": float(YAWS[index % YAWS.size()]),
		})
		if model == null:
			var fallback := MeshInstance3D.new()
			var cone := CylinderMesh.new()
			cone.top_radius = 0.02
			cone.bottom_radius = 0.16
			cone.height = HEIGHT
			fallback.mesh = cone
			fallback.material_override = ModelUtil.make_standard_material(Color(0.55, 0.36, 0.2))
			fallback.position = Vector3(0, HEIGHT * 0.5, 0)
			root.add_child(fallback)
		field._spike_roots.append(root)
	return field


func _process(delta: float) -> void:
	_age += delta
	var factor := 1.0
	if _age < EMERGE_TIME:
		factor = _age / EMERGE_TIME
	elif _age <= EMERGE_TIME + HOLD_TIME:
		factor = 1.0
	elif _age <= EMERGE_TIME + HOLD_TIME + RETRACT_TIME:
		factor = 1.0 - (_age - EMERGE_TIME - HOLD_TIME) / RETRACT_TIME
	else:
		queue_free()
		return
	factor = clampf(factor, 0.01, 1.0)
	for root in _spike_roots:
		if is_instance_valid(root):
			# 只缩放高度方向的视觉模型节点。
			root.scale = Vector3(1.0, factor, 1.0)


func get_total_time() -> float:
	return EMERGE_TIME + HOLD_TIME + RETRACT_TIME
