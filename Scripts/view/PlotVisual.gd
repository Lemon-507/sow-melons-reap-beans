extends Node3D
## 地块的视觉子场景（D-008 Visual 层；D-019 双作物 + 混种；纯视觉：无碰撞、无逻辑判定）。
##
## 数据流：逻辑（Plot.gd）只发信号 → VisualController 分发 → 本脚本 on_<event> 回调渲染；
## 同时每帧只读 `owner.get_visual_state()`（crop_id / mixed / state / progress）同步表现。
## **本脚本不修改地块逻辑状态**（动画只读逻辑状态，不反向推进计时/判定）。
## D-019：
## - 胡萝卜根（CarrotRoot，Carrot.glb 四阶段：发芽 0.30 / 成长 0.40→1.0 / 成熟 1.0 / 预警 1.0+抖动泛红）
## - 南瓜根（PumpkinRoot）：运行时加载普通南瓜模型（Assets/Models/Crops/Pumpkin/Pumpkin.glb，
##   归一到成熟高约 0.9m）；资产缺失时回退 BOSS 南瓜 → 程序化占位球（干净 clone 也能启动）
## - 单作只显示对应模型；混种同时显示两株并跟随同一进度缩放；预警阶段双株抖动/泛红；
##   收获 / 异变 / 击杀时隐藏（混种体异变时两株一起消失）。

const STATE_EMPTY := 0
const STATE_GERMINATING := 1
const STATE_GROWING := 2
const STATE_MATURE := 3
const STATE_MUTATING := 4
const STATE_MONSTER := 5

const CARROT_ID := "carrot"
const PUMPKIN_ID := "pumpkin"
## 成熟株高（米）
const CARROT_MATURE_HEIGHT := 0.85
const PUMPKIN_MATURE_HEIGHT := 0.9
## 地块表面高度（Base 盒顶面，米）
const PLOT_SURFACE_Y := 0.10
## 普通南瓜模型（运行时 load；不进 .tscn ext_resource）与回退链
const PUMPKIN_CROP_MODEL := "res://Assets/Models/Crops/Pumpkin/Pumpkin.glb"
const PUMPKIN_BOSS_MODEL := "res://Assets/Models/Boss/Pumpkin/Pumpkin.glb"
## 混种时两株的站位偏移（地块局部 x/z；单作都居中）
const MIXED_CARROT_OFFSET := Vector3(-0.36, 0.0, 0.18)
const MIXED_PUMPKIN_OFFSET := Vector3(0.38, 0.0, -0.10)

var _entity: Node = null
var _roots: Dictionary = {}
var _last_progress := 0.0
var _last_crop_id := ""
var _last_mixed := false


func _ready() -> void:
	_setup_root(CARROT_ID, get_node_or_null("CarrotRoot") as Node3D, CARROT_MATURE_HEIGHT)
	var pumpkin_root := get_node_or_null("PumpkinRoot") as Node3D
	if pumpkin_root != null:
		_create_pumpkin_model(pumpkin_root)
	_setup_root(PUMPKIN_ID, pumpkin_root, PUMPKIN_MATURE_HEIGHT)
	_hide_all()


## 由 VisualController 注入逻辑实体（只读：get_visual_state()）
func visual_setup(owner_entity: Node, _controller: VisualController) -> void:
	_entity = owner_entity
	_sync()


func _process(_delta: float) -> void:
	_sync()


## 阶段切换（逻辑信号）
func on_crop_state_changed(_state: int, _state_label: String = "") -> void:
	_sync()


## 成长进度（逻辑只在作物活跃时逐帧发；用于平滑缩放）
func on_crop_progress_changed(_state: int, progress: float) -> void:
	_last_progress = progress
	_sync()


func on_watered() -> void:
	pass  # M5：水花/动画


func on_fertilized() -> void:
	pass  # M5：施肥特效


func on_harvested(_gold: int = 0, _care: int = 0) -> void:
	_hide_all()


func on_mutated(_monster_kind: String = "", _monster_hp: int = 0) -> void:
	_hide_all()


func on_monster_killed(_core_value: int = 0) -> void:
	_hide_all()


## 读取逻辑层只读状态并刷新视觉（逻辑驱动视觉，不反向）
func _sync() -> void:
	if _entity == null or not _entity.has_method("get_visual_state"):
		return
	var state_info: Dictionary = _entity.call("get_visual_state")
	_apply_state(state_info)


func _apply_state(state_info: Dictionary) -> void:
	var state := int(state_info.get("state", STATE_EMPTY))
	var progress := float(state_info.get("progress", 0.0))
	var crop_id := str(state_info.get("crop_id", ""))
	var mixed := bool(state_info.get("mixed", false))
	_last_progress = progress
	_last_crop_id = crop_id
	_last_mixed = mixed
	if state == STATE_EMPTY or state == STATE_MONSTER:
		_hide_all()
		return
	var factor := 0.0
	match state:
		STATE_GERMINATING:
			factor = 0.30
		STATE_GROWING:
			factor = lerpf(0.40, 1.0, clampf(progress, 0.0, 1.0))
		STATE_MATURE:
			factor = 1.0
		STATE_MUTATING:
			factor = 1.0 + 0.06 * sin(Time.get_ticks_msec() / 90.0)
		_:
			_hide_all()
			return
	var show_carrot := mixed or crop_id == CARROT_ID
	var show_pumpkin := mixed or crop_id == PUMPKIN_ID
	_apply_root(
		CARROT_ID,
		show_carrot,
		factor,
		state,
		MIXED_CARROT_OFFSET if mixed else Vector3.ZERO
	)
	_apply_root(
		PUMPKIN_ID,
		show_pumpkin,
		factor,
		state,
		MIXED_PUMPKIN_OFFSET if mixed else Vector3.ZERO
	)


func _apply_root(root_id: String, visible_in_scene: bool, factor: float, state: int, offset: Vector3) -> void:
	var info: Dictionary = _roots.get(root_id, {})
	if info.is_empty():
		return
	var root: Node3D = info["root"]
	root.visible = visible_in_scene
	if not visible_in_scene:
		return
	var mature_scale := float(info["mature_scale"])
	var min_y := float(info["min_y"])
	var scale_value := mature_scale * factor
	root.scale = Vector3.ONE * scale_value
	# 模型原点不一定在脚底：按根局部包围盒最低点把“脚底”对齐地块表面
	root.position = Vector3(offset.x, PLOT_SURFACE_Y - min_y * scale_value, offset.z)
	if state == STATE_MUTATING:
		_apply_tint(info["tinted"], info["base_colors"], Color(1.0, 0.2, 0.15))
	else:
		_apply_tint(info["tinted"], info["base_colors"], Color.WHITE)


func _hide_all() -> void:
	for root_id in _roots.keys():
		var info: Dictionary = _roots[root_id]
		var root: Node3D = info["root"]
		root.visible = false


## 记录一个作物根：复制材质（避免多地块共享染色）、测包围盒并归一成熟株高
func _setup_root(root_id: String, root: Node3D, target_height: float) -> void:
	if root == null:
		return
	var collected := _collect(root)
	var tinted: Array = collected["tinted"]
	var base_colors: Array = collected["base_colors"]
	var box := AABB()
	var has_box := false
	var inverse := root.global_transform.affine_inverse()
	var stack: Array[Node] = [root]
	while not stack.is_empty():
		var node: Node = stack.pop_back()
		if node is MeshInstance3D:
			var mi := node as MeshInstance3D
			if mi.mesh != null:
				var local_box: AABB = inverse * mi.global_transform * mi.mesh.get_aabb()
				if not has_box:
					box = local_box
					has_box = true
				else:
					box = box.merge(local_box)
		for child in node.get_children():
			stack.append(child)
	var mature_scale := 1.0
	var min_y := 0.0
	if has_box and box.size.y > 0.0001:
		mature_scale = target_height / box.size.y
		min_y = box.position.y
	_roots[root_id] = {
		"root": root,
		"tinted": tinted,
		"base_colors": base_colors,
		"mature_scale": mature_scale,
		"min_y": min_y,
	}


## 运行时加载普通南瓜模型：普通南瓜 → BOSS 南瓜 → 程序化占位球（干净 clone 无 Assets 也安全）
func _create_pumpkin_model(root: Node3D) -> void:
	var model: Node3D = null
	for path in [PUMPKIN_CROP_MODEL, PUMPKIN_BOSS_MODEL]:
		if not ResourceLoader.exists(path):
			continue
		var scene := load(path) as PackedScene
		if scene == null:
			continue
		model = scene.instantiate() as Node3D
		if model != null:
			break
	if model == null:
		model = _make_placeholder_pumpkin()
	root.add_child(model)


## 资产缺失回退：橙色扁球 + 绿梗（纯程序化，不依赖任何外部文件）
func _make_placeholder_pumpkin() -> Node3D:
	var holder := Node3D.new()
	holder.name = "PlaceholderPumpkin"
	var body := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = 0.42
	sphere.height = 0.72
	var body_material := StandardMaterial3D.new()
	body_material.albedo_color = Color(0.9, 0.45, 0.12, 1.0)
	body_material.roughness = 0.8
	sphere.material = body_material
	body.mesh = sphere
	body.position = Vector3(0.0, 0.36, 0.0)
	holder.add_child(body)
	var stem := MeshInstance3D.new()
	var cylinder := CylinderMesh.new()
	cylinder.top_radius = 0.05
	cylinder.bottom_radius = 0.08
	cylinder.height = 0.22
	var stem_material := StandardMaterial3D.new()
	stem_material.albedo_color = Color(0.25, 0.5, 0.18, 1.0)
	stem_material.roughness = 0.8
	cylinder.material = stem_material
	stem.mesh = cylinder
	stem.position = Vector3(0.0, 0.78, 0.0)
	holder.add_child(stem)
	return holder


## 递归收集模型网格表面并复制材质（避免多地块共享材质互相染色）
func _collect(root: Node) -> Dictionary:
	var tinted: Array = []
	var base_colors: Array = []
	_collect_into(root, tinted, base_colors)
	return {"tinted": tinted, "base_colors": base_colors}


func _collect_into(node: Node, tinted: Array, base_colors: Array) -> void:
	for child in node.get_children():
		if child is MeshInstance3D:
			var mi := child as MeshInstance3D
			if mi.mesh != null:
				for surface in range(mi.mesh.get_surface_count()):
					var active := mi.get_active_material(surface)
					if active is StandardMaterial3D:
						var dup := (active as StandardMaterial3D).duplicate(true) as StandardMaterial3D
						mi.set_surface_override_material(surface, dup)
						tinted.append({"mesh": mi, "material": dup})
						base_colors.append(dup.albedo_color)
		_collect_into(child, tinted, base_colors)


func _apply_tint(tinted: Array, base_colors: Array, tint: Color) -> void:
	for index in range(tinted.size()):
		var entry: Dictionary = tinted[index]
		var material: StandardMaterial3D = entry["material"]
		var base: Color = base_colors[index]
		material.albedo_color = base if tint == Color.WHITE else base.lerp(tint, 0.55)
