class_name ModelUtil
extends RefCounted
## 运行时安全加载模型、AABB 计算与归一（只做缩放/旋转/材质染色，不改素材文件）。

static func load_scene(path: String) -> PackedScene:
	if path.is_empty() or not ResourceLoader.exists(path):
		return null
	var res: Resource = ResourceLoader.load(path)
	if res is PackedScene:
		return res as PackedScene
	return null


static func instantiate_model(path: String) -> Node3D:
	var scene := load_scene(path)
	if scene == null:
		return null
	var node: Node = scene.instantiate()
	if node is Node3D:
		return node as Node3D
	if node != null:
		node.free()
	return null


static func visible_aabb(root: Node3D) -> Dictionary:
	var state := {"valid": false, "aabb": AABB()}
	_accumulate_aabb(root, Transform3D.IDENTITY, state, true)
	return state


static func _accumulate_aabb(node: Node, parent_xform: Transform3D, state: Dictionary, is_root: bool) -> void:
	var xform := parent_xform
	if node is Node3D:
		if is_root:
			xform = parent_xform * (node as Node3D).transform
		else:
			xform = parent_xform * (node as Node3D).transform
	if node is MeshInstance3D:
		var mi := node as MeshInstance3D
		if mi.mesh != null:
			var box := mi.get_aabb()
			var world_box := _transform_aabb(box, xform)
			if bool(state["valid"]):
				state["aabb"] = (state["aabb"] as AABB).merge(world_box)
			else:
				state["aabb"] = world_box
				state["valid"] = true
	for child in node.get_children():
		_accumulate_aabb(child, xform, state, false)


static func _transform_aabb(box: AABB, xform: Transform3D) -> AABB:
	var corners := [
		box.position,
		box.position + Vector3(box.size.x, 0, 0),
		box.position + Vector3(0, box.size.y, 0),
		box.position + Vector3(0, 0, box.size.z),
		box.position + Vector3(box.size.x, box.size.y, 0),
		box.position + Vector3(box.size.x, 0, box.size.z),
		box.position + Vector3(0, box.size.y, box.size.z),
		box.end,
	]
	var first: Vector3 = xform * corners[0]
	var min_v := first
	var max_v := first
	for i in range(1, corners.size()):
		var p: Vector3 = xform * (corners[i] as Vector3)
		min_v = Vector3(minf(min_v.x, p.x), minf(min_v.y, p.y), minf(min_v.z, p.z))
		max_v = Vector3(maxf(max_v.x, p.x), maxf(max_v.y, p.y), maxf(max_v.z, p.z))
	return AABB(min_v, max_v - min_v)


static func freeze_animations(root: Node) -> void:
	if root is AnimationPlayer:
		(root as AnimationPlayer).speed_scale = 0.0
	for child in root.get_children():
		freeze_animations(child)


static func find_animation_player(root: Node) -> AnimationPlayer:
	if root is AnimationPlayer:
		return root as AnimationPlayer
	for child in root.get_children():
		var found := find_animation_player(child)
		if found != null:
			return found
	return null


## 通用模型构建：opts 支持 name / scale / target_longest / target_height /
## yaw / pitch / roll / bottom / center_all。失败返回 null。
static func create_model(parent: Node, path: String, opts: Dictionary = {}) -> Node3D:
	var model := instantiate_model(path)
	if model == null:
		return null
	var outer := Node3D.new()
	outer.name = str(opts.get("name", "VisualModel"))
	var pivot := Node3D.new()
	pivot.name = "ModelPivot"
	outer.add_child(pivot)
	pivot.add_child(model)
	freeze_animations(model)
	var measured := visible_aabb(model)
	var ok := bool(measured.get("valid", false))
	if not ok:
		outer.free()
		return null
	var box: AABB = measured["aabb"]
	var scale_factor := 1.0
	if opts.has("scale"):
		scale_factor = float(opts["scale"])
	elif opts.has("target_longest"):
		var longest := maxf(box.size.x, maxf(box.size.y, box.size.z))
		if longest <= 0.00001:
			outer.free()
			return null
		scale_factor = float(opts["target_longest"]) / longest
	elif opts.has("target_height"):
		if box.size.y <= 0.00001:
			outer.free()
			return null
		scale_factor = float(opts["target_height"]) / box.size.y
	pivot.scale = Vector3.ONE * scale_factor
	var center := box.get_center()
	if bool(opts.get("center_all", false)):
		pivot.position = -center * scale_factor
	elif bool(opts.get("bottom", true)):
		pivot.position = -Vector3(center.x, box.position.y, center.z) * scale_factor
	else:
		pivot.position = -Vector3(center.x, 0.0, center.z) * scale_factor
	outer.rotation_degrees = Vector3(
		float(opts.get("pitch", 0.0)),
		float(opts.get("yaw", 0.0)),
		float(opts.get("roll", 0.0))
	)
	outer.set_meta("model_path", path)
	parent.add_child(outer)
	return outer


## 将模型所有 StandardMaterial3D 表面按比例混入指定颜色（运行时覆盖材质）。
static func tint_meshes(root: Node, color: Color, amount: float) -> void:
	# headless（dummy 渲染器）下覆盖材质在释放时会产生引擎噪声；纯视觉染色直接跳过。
	if DisplayServer.get_name() == "headless" or OS.has_feature("headless"):
		return
	if root is MeshInstance3D:
		var mi := root as MeshInstance3D
		if mi.mesh != null:
			for surface in range(mi.mesh.get_surface_count()):
				var mat: Material = mi.get_active_material(surface)
				if mat is StandardMaterial3D:
					var dup := (mat as StandardMaterial3D).duplicate() as StandardMaterial3D
					dup.albedo_color = dup.albedo_color.lerp(color, clampf(amount, 0.0, 1.0))
					mi.set_surface_override_material(surface, dup)
	for child in root.get_children():
		tint_meshes(child, color, amount)


## 收集可安全染色的材质副本（每个 Mesh 独立，避免改到共享资源）。
## 返回的条目供 apply_tint_materials 反复设置基础色/受击闪色；headless 下跳过。
static func collect_tint_materials(root: Node) -> Array[Dictionary]:
	var entries: Array[Dictionary] = []
	if DisplayServer.get_name() == "headless" or OS.has_feature("headless"):
		return entries
	_collect_tint_materials(root, entries)
	return entries


static func _collect_tint_materials(node: Node, entries: Array[Dictionary]) -> void:
	if node is MeshInstance3D:
		var mi := node as MeshInstance3D
		if mi.material_override is StandardMaterial3D:
			var override_dup := (mi.material_override as StandardMaterial3D).duplicate(true) as StandardMaterial3D
			mi.material_override = override_dup
			entries.append({"material": override_dup, "base": override_dup.albedo_color})
		elif mi.mesh != null:
			for surface in range(mi.mesh.get_surface_count()):
				var active := mi.get_active_material(surface)
				if active is StandardMaterial3D:
					var dup := (active as StandardMaterial3D).duplicate(true) as StandardMaterial3D
					mi.set_surface_override_material(surface, dup)
					entries.append({"material": dup, "base": dup.albedo_color})
	for child in node.get_children():
		_collect_tint_materials(child, entries)


## strength<=0 时恢复基础色，否则把基础色向 tint 混合。
static func apply_tint_materials(entries: Array[Dictionary], tint: Color, strength: float) -> void:
	var amount := clampf(strength, 0.0, 1.0)
	for entry in entries:
		var material: StandardMaterial3D = entry["material"]
		var base: Color = entry["base"]
		material.albedo_color = base if amount <= 0.0 else base.lerp(tint, amount)


static func make_standard_material(color: Color, emission: Color = Color(0, 0, 0), roughness: float = 0.8) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = roughness
	if emission != Color(0, 0, 0):
		mat.emission_enabled = true
		mat.emission = emission
		mat.emission_energy_multiplier = 1.4
	return mat


static func make_sphere_mesh(radius: float, color: Color, height: float = -1.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = height if height > 0.0 else radius * 2.0
	mi.mesh = mesh
	mi.material_override = make_standard_material(color, color * 0.35)
	return mi
