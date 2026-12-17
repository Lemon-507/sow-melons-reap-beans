extends SceneTree
## GLB / 场景导入探针（M2 素材验收工具；headless CLI，只读不修改工程）。
##
## 用法（工程根目录）：
##   tools/engine/godot.exe --headless --path . --script res://tools/probe_glb.gd -- res://Assets/Models/Weapons/AssaultRifle/Assault_Rifle.glb
##   （也可用 tools/dev.ps1 的引擎路径；参数在 `--` 之后）
##
## 输出：资源类型、节点数、网格数/面数、材质名、贴图数、动画数、局部 AABB 尺寸与
##       建议缩放（把最长轴归一到 0.9m，仅作 viewmodel 参考）；退出码 0=可导入/1=失败。

const TARGET_LONGEST_AXIS := 0.9


func _initialize() -> void:
	var path := ""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("res://") or arg.to_lower().ends_with(".glb") or arg.to_lower().ends_with(".gltf") or arg.to_lower().ends_with(".tscn"):
			path = arg
			break
	if path.is_empty():
		print("PROBE FAIL: 缺少资源路径参数（用法：-- res://path/to/model.glb）")
		quit(2)
		return
	if not ResourceLoader.exists(path):
		print("PROBE FAIL: resource not found: ", path)
		quit(1)
		return

	var res: Resource = ResourceLoader.load(path)
	if res == null:
		print("PROBE FAIL: load returned null: ", path)
		quit(1)
		return
	print("PROBE path: ", path)
	print("PROBE class: ", res.get_class())
	if res is PackedScene:
		_probe_scene(res as PackedScene)
	else:
		print("PROBE note: 非 PackedScene（可能是 Mesh/Texture），仅加载成功")
	quit(0)


func _probe_scene(scene: PackedScene) -> void:
	var root: Node = scene.instantiate()
	print("PROBE root: ", root.name, " (", root.get_class(), ") children=", root.get_child_count())

	var mesh_nodes := 0
	var surfaces := 0
	var triangles := 0
	var images := {}
	var materials := []
	var animations := 0
	var aabb := AABB()
	var has_box := false

	var stack: Array[Node] = [root]
	while not stack.is_empty():
		var node: Node = stack.pop_back()
		if node is MeshInstance3D:
			mesh_nodes += 1
			var mi := node as MeshInstance3D
			if mi.mesh != null:
				surfaces += mi.mesh.get_surface_count()
				triangles += _count_triangles(mi.mesh)
				for s in range(mi.mesh.get_surface_count()):
					var mat: Material = mi.mesh.surface_get_material(s)
					if mat == null:
						continue
					var mat_name := str(mat.resource_name)
					if not materials.has(mat_name):
						materials.append(mat_name)
					_merge_images(images, mat)
				var box := mi.get_aabb()
				if not has_box:
					aabb = box
					has_box = true
				else:
					aabb = aabb.merge(box)
		elif node is AnimationPlayer:
			animations += (node as AnimationPlayer).get_animation_list().size()
		for child in node.get_children():
			stack.push_back(child)

	print("PROBE mesh_nodes: ", mesh_nodes)
	print("PROBE surfaces: ", surfaces, "  triangles: ", triangles)
	print("PROBE materials: ", materials.size(), " ", materials)
	print("PROBE textures: ", images.size(), " ", images.keys())
	print("PROBE animations: ", animations)
	if has_box:
		var size := aabb.size
		var longest: float = maxf(size.x, maxf(size.y, size.z))
		print("PROBE local_aabb: pos=", aabb.position, " size=", size)
		print("PROBE suggested_scale(longest->%.2fm): %.6f" % [TARGET_LONGEST_AXIS, TARGET_LONGEST_AXIS / maxf(longest, 0.0001)])
	print("PROBE OK")
	root.free()


func _count_triangles(mesh: Mesh) -> int:
	var total := 0
	for s in range(mesh.get_surface_count()):
		var arrays := mesh.surface_get_arrays(s)
		var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
		if indices.size() > 0:
			total += indices.size() / 3
		else:
			var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			total += verts.size() / 3
	return int(total)


func _merge_images(out: Dictionary, mat: Material) -> void:
	var params := ["albedo_texture", "texture", "normal_texture", "roughness_texture"]
	for param in params:
		if mat is StandardMaterial3D and (mat as StandardMaterial3D).get(param) is Texture2D:
			var tex: Texture2D = (mat as StandardMaterial3D).get(param)
			out[str(tex.resource_path)] = tex.get_width() if tex.get_width() > 0 else "?"
