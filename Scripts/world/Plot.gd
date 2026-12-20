class_name Plot
extends Node3D
## 普通地块：胡萝卜/南瓜生长时间线、水/肥/害虫、品质与收获、变异怪物与核心掉落。

enum State { EMPTY, GERMINATING, GROWING, MATURE, MUTATING, MONSTER }

const MODEL_ROOT := "res://Assets/Models/"
const WATER_COOLDOWN := 5.0
const FERTILIZE_VALUE_BONUS := 30
const MATURE_WINDOW := 5.0
const MUTATION_WARNING := 5.0
const GROWTH_STEP := 0.05
const ELITE_KIND := "carrot_monster_elite"
const ELITE_HP := 200
const ELITE_BASE_RECYCLE_PRICE := 300
const CARROT_BASE_RECYCLE_PRICE := 100
const CROP_DATA := {
	"carrot": {
		"price": 20, "grow_time": 10.0, "germination": 5.0, "growth_time": 5.0,
		"water_required": 1, "fertilize_max": 1, "early_harvest_price": 45,
		"monster_kind": "carrot_monster", "monster_hp": 30,
		"base_recycle_price": 100, "co_plant_partner_id": "",
	},
	"pumpkin": {
		"price": 30, "grow_time": 15.0, "germination": 5.0, "growth_time": 10.0,
		"water_required": 1, "fertilize_max": 1, "early_harvest_price": 60,
		"monster_kind": "", "monster_hp": 0,
		"base_recycle_price": 0, "co_plant_partner_id": "carrot",
	},
}
const STATE_LABELS := {
	0: "空地", 1: "发芽中", 2: "成长中", 3: "成熟可收割", 4: "异变预警", 5: "怪物",
}
const KIT_DIRT_ROW := "res://Assets/Models/Environment/NatureKit/crops_dirtRow.glb"
const KIT_DIRT_OFFSETS := [-1.30, -0.43, 0.43, 1.30]

var plot_id: String = ""
var interaction_range: float = 2.5
var state: int = State.EMPTY
var crop_type: String = ""
var mixed: bool = false
var state_time: float = 0.0
var growth_elapsed: float = 0.0
var water_units: int = 0
var water_cooldown: float = 0.0
var fertilized: bool = false
var pest_count: int = 0
var monster_ref: Node3D = null

var _visual: Node3D
var _plot_visual: Node3D
var _crop_key: String = ""
var _crop_models: Array[Node3D] = []
var _mutation_tinted: bool = false


func setup(new_plot_id: String) -> void:
	plot_id = new_plot_id


func _ready() -> void:
	add_to_group("plots")
	add_to_group("interactables")
	_build_visual_nodes()
	_update_visual()


func _build_visual_nodes() -> void:
	_visual = Node3D.new()
	_visual.name = "Visual"
	add_child(_visual)
	for offset in KIT_DIRT_OFFSETS:
		var row := ModelUtil.create_model(_visual, KIT_DIRT_ROW, {
			"name": "SoilRow",
			"scale": 1.0,
			"bottom": true,
		})
		if row != null:
			row.scale = Vector3(3.5, 1.4, 1.4)
			row.position = Vector3(0.0, 0.0, float(offset))
			row.add_to_group("nature_kit")
	_plot_visual = Node3D.new()
	_plot_visual.name = "PlotVisual"
	add_child(_plot_visual)
	var aim := PlotAimArea.new()
	aim.name = "AimArea"
	aim.plot_ref = self
	aim.collision_layer = 4
	aim.collision_mask = 0
	aim.monitoring = false
	var shape_node := CollisionShape3D.new()
	shape_node.name = "CollisionShape3D"
	var box := BoxShape3D.new()
	box.size = Vector3(3.4, 1.5, 3.4)
	shape_node.shape = box
	shape_node.position = Vector3(0.0, 0.75, 0.0)
	aim.add_child(shape_node)
	add_child(aim)


func _process(delta: float) -> void:
	_advance(delta)
	_update_visual()


func _physics_process(_delta: float) -> void:
	pass


func _advance(delta: float) -> void:
	water_cooldown = maxf(0.0, water_cooldown - delta)
	if state == State.EMPTY or state == State.MONSTER:
		return
	state_time += delta
	match state:
		State.GERMINATING:
			if state_time >= _germination_time():
				_enter_growing()
		State.GROWING:
			if water_units >= _water_required() and pest_count <= 0:
				growth_elapsed += delta
				if growth_elapsed >= _growth_time():
					_enter_after_growth()
		State.MATURE:
			if crop_type == "carrot" and not mixed and state_time >= MATURE_WINDOW:
				state = State.MUTATING
				state_time = 0.0
		State.MUTATING:
			if state_time >= MUTATION_WARNING:
				_spawn_monster()


func _enter_growing() -> void:
	state = State.GROWING
	state_time = 0.0
	growth_elapsed = 0.0
	# 进入 GROWING 瞬间掷一次虫害：0.2 概率出现 1 只。
	var pests := 0
	if randf() <= 0.4:
		pests = randi_range(0, 1)
	if pests > 0:
		pest_count = pests
		var level := _get_level_controller()
		if level != null and level.has_method("spawn_pest"):
			level.call("spawn_pest", self, randf_range(0.0, TAU))
		_toast("发现虫害：%d 只（用手枪射击清除）" % pest_count)


func _enter_after_growth() -> void:
	if crop_type == "carrot" and not mixed:
		state = State.MATURE
		state_time = 0.0
	elif crop_type == "pumpkin" and mixed:
		state = State.MUTATING
		state_time = 0.0
	else:
		state = State.MATURE
		state_time = 0.0


func _spawn_monster() -> void:
	var kind_value := ELITE_KIND if mixed else "carrot_monster"
	var hp_value := ELITE_HP if mixed else 30
	state = State.MONSTER
	state_time = 0.0
	var level := _get_level_controller()
	var spawn_position := global_position + Vector3(0.0, 0.8, 0.0)
	if level != null and level.has_method("spawn_monster"):
		monster_ref = level.call("spawn_monster", kind_value, self, spawn_position, hp_value) as Node3D
	else:
		var monster := Monster.new()
		monster.setup(kind_value, self)
		add_child(monster)
		monster.global_position = spawn_position
		monster_ref = monster
	if mixed:
		_toast("变异了！强化萝卜怪出现（HP %d，用武器击败；掉落强化核心）" % ELITE_HP)
	else:
		_toast("变异了！萝卜怪出现（HP %d，用武器击败）" % 30)


func debug_advance(seconds: float) -> void:
	if seconds <= 0.0:
		return
	var remaining := seconds
	while remaining > 0.0001:
		var step := minf(GROWTH_STEP, remaining)
		_advance(step)
		remaining -= step
	_update_visual()


# ---------------------------------------------------------------- 种植

func plant_seed(seed_id: String) -> bool:
	if seed_id != "carrot_seed" and seed_id != "pumpkin_seed":
		return false
	if state == State.EMPTY:
		if not _has_item(seed_id):
			return false
		if not _consume_item(seed_id):
			return false
		if seed_id == "carrot_seed":
			_plant_crop("carrot")
			_toast("种下 胡萝卜（10 秒成熟；5 秒窗口内可早收 45 金，否则变异）")
		else:
			_plant_crop("pumpkin")
			_toast("种下 南瓜（15 秒成熟；未成熟时选中胡萝卜种子按左键可套种）")
		_autosave_after_plant()
		_update_visual()
		return true
	if state == State.MONSTER:
		_toast("现在不能种植")
		return false
	if seed_id == "carrot_seed":
		if mixed:
			_toast("现在不能套种（南瓜成熟后不可套种）")
			return false
		if crop_type == "carrot":
			if state == State.MATURE or state == State.MUTATING:
				_toast("胡萝卜已成熟，按 E 收获")
			else:
				_toast("胡萝卜不能叠种胡萝卜")
			return false
		if crop_type == "pumpkin":
			if state == State.GERMINATING or state == State.GROWING:
				if not _has_item(seed_id) or not _consume_item(seed_id):
					return false
				mixed = true
				_crop_key = ""  # 强制重建双株视觉
				_toast("套种胡萝卜成功：混种后不可收获，成熟将直接异变为强化萝卜怪")
				_autosave_after_plant()
				_update_visual()
				return true
			_toast("现在不能套种（南瓜成熟后不可套种）")
			return false
		_toast("现在不能种植")
		return false
	# pumpkin_seed 种在已有作物的地块上
	if mixed:
		_toast("现在不能种植")
		return false
	if crop_type == "pumpkin":
		if state == State.MATURE:
			_toast("南瓜已成熟，按 E 收获")
		else:
			_toast("南瓜不能叠种南瓜（选中胡萝卜种子按左键可套种）")
		return false
	if crop_type == "carrot":
		_toast("只能先种南瓜，再在南瓜未成熟时套种胡萝卜")
		return false
	_toast("现在不能种植")
	return false


func _plant_crop(new_crop_type: String) -> void:
	crop_type = new_crop_type
	mixed = false
	state = State.GERMINATING
	state_time = 0.0
	growth_elapsed = 0.0
	water_units = 0
	water_cooldown = 0.0
	fertilized = false
	pest_count = 0
	monster_ref = null
	_crop_key = ""
	_mutation_tinted = false


func _autosave_after_plant() -> void:
	if is_inside_tree():
		SaveManager.auto_save()


# ---------------------------------------------------------------- 浇水 / 施肥

func water_crop() -> bool:
	if state == State.EMPTY:
		_toast("地块是空的，先选中种子按左键种植")
		return false
	if state != State.GERMINATING and state != State.GROWING:
		_toast("现在不能浇水")
		return false
	var required := _water_required()
	if water_units >= required:
		_toast("水量已够（%d/%d）" % [water_units, required])
		return false
	if water_cooldown > 0.0:
		_toast("浇水冷却中：还需 %.1f 秒" % water_cooldown)
		return false
	water_units = required
	water_cooldown = WATER_COOLDOWN
	_toast("浇水成功！")
	return true


func fertilize_crop() -> bool:
	if state == State.EMPTY or state == State.MONSTER:
		_toast("现在不能施肥")
		return false
	var limit := _fertilize_max()
	if int(fertilized) >= limit:
		_toast("施肥已达上限（%d/%d）" % [int(fertilized), limit])
		return false
	if not _has_item("fertilizer") or not _consume_item("fertilizer"):
		_toast("现在不能施肥")
		return false
	fertilized = true
	_toast("施肥成功！")
	return true


# ---------------------------------------------------------------- E 交互与收获

func get_prompt(_player: Node = null) -> String:
	if state == State.EMPTY:
		return "空地：选中种子后按左键种植"
	var progress := _progress_percent()
	if mixed:
		if state == State.MONSTER:
			return "混种（南瓜+胡萝卜）：强化萝卜怪 HP %d（用武器击败）" % _monster_hp()
		if state == State.GERMINATING or state == State.GROWING:
			return "混种（南瓜+胡萝卜）：%s %d%%  成熟将异变为强化萝卜怪（不可采收）" % [_state_label(), progress]
		if state == State.MUTATING:
			return "混种（南瓜+胡萝卜）：异变预警 %d%%  强化萝卜怪即将出现（不可采收）" % progress
		return "混种（南瓜+胡萝卜）"
	if crop_type == "carrot":
		if state == State.MONSTER:
			return "胡萝卜：萝卜怪 HP %d（用武器击败）" % _monster_hp()
		if state == State.MATURE:
			return "胡萝卜：成熟可收割 %d%%  按 E 收获（价值 %d 金）" % [progress, 45 + (FERTILIZE_VALUE_BONUS if fertilized else 0)]
		if state == State.MUTATING:
			return "胡萝卜：异变预警 %d%%  按 E 收获（价值 %d 金）" % [progress, 45 + (FERTILIZE_VALUE_BONUS if fertilized else 0)]
		return "胡萝卜：%s %d%%（成熟后按 E 收获）" % [_state_label(), progress]
	if crop_type == "pumpkin":
		if state == State.GERMINATING or state == State.GROWING:
			if RunState.get_selected_item_id() == "carrot_seed":
				return "南瓜：%s %d%%  左键套种胡萝卜" % [_state_label(), progress]
			return "南瓜：%s %d%%  选中胡萝卜种子按左键可套种" % [_state_label(), progress]
		if state == State.MATURE:
			return "南瓜：成熟可收获 %d%%  按 E 收获（品质 %d，价值 %d 金）" % [progress, int(round(care())), _pumpkin_value()]
		return "南瓜：%s" % _state_label()
	return "空地：选中种子后按左键种植"


func get_crop_status_text() -> String:
	if state == State.EMPTY:
		return "空地"
	var head := "胡萝卜"
	if mixed:
		head = "混种（南瓜+胡萝卜）"
	elif crop_type == "pumpkin":
		head = "南瓜"
	if state == State.MONSTER:
		var mob_name := "强化萝卜怪" if mixed else "萝卜怪"
		return "%s · %s · HP %d" % [head, mob_name, _monster_hp()]
	var text := "%s · %s %d%% · 水 %d/%d · 肥 %d/%d · 虫 %d" % [
		head, _state_label(), _progress_percent(),
		water_units, _water_required(), int(fertilized), _fertilize_max(), pest_count,
	]
	if mixed and state == State.GROWING:
		text += " · 成熟将异变为强化萝卜怪（不可采收）"
	elif mixed and state == State.MUTATING:
		text += " · 不可采收（即将出现强化萝卜怪）"
	elif not mixed and crop_type == "pumpkin" and state == State.MATURE:
		text += " · 可收获（品质 %d，价值 %d 金）" % [int(round(care())), _pumpkin_value()]
	return text


func interact(_player: Node = null) -> void:
	if can_harvest():
		_harvest()
	elif mixed:
		_toast("混种中不可采收")
	else:
		_toast("现在不能采收")


func can_harvest() -> bool:
	if mixed or state == State.MONSTER or state == State.EMPTY:
		return false
	if crop_type == "carrot":
		return state == State.MATURE or state == State.MUTATING
	if crop_type == "pumpkin":
		return state == State.MATURE
	return false


func _harvest() -> bool:
	if not can_harvest():
		return false
	if not RunState.has_empty_slot():
		_toast("物品栏已满（5/5），无法收获（先丢弃或交付一件物品）")
		return false
	var item_id := "carrot" if crop_type == "carrot" else "pumpkin"
	var value := 45 + (FERTILIZE_VALUE_BONUS if fertilized else 0)
	if item_id == "pumpkin":
		value = _pumpkin_value()
	var quality := int(round(care()))
	var slot := RunState.add_item(item_id, value)
	if slot < 0:
		_toast("物品栏已满（5/5），无法收获（先丢弃或交付一件物品）")
		return false
	if item_id == "carrot":
		_toast("提前收割 胡萝卜：价值 %d 金（已放入物品栏）" % value)
	else:
		_toast("收获 南瓜：价值 %d 金 · 品质 %d（已放入物品栏）" % [value, quality])
	_reset_to_empty()
	return true


func on_pest_killed(_pest: Node = null) -> void:
	pest_count = maxi(0, pest_count - 1)
	_toast("击杀 1 只害虫（剩余 %d）" % pest_count)


func on_monster_died(monster: Node) -> void:
	if monster == null or not is_instance_valid(monster):
		return
	var kind_value := str(monster.get("kind"))
	var quality := int(round(care()))
	var base_value := CARROT_BASE_RECYCLE_PRICE
	if kind_value == ELITE_KIND or mixed:
		base_value = ELITE_BASE_RECYCLE_PRICE
	var multiplier := quality_multiplier(care())
	var value := int(round(float(base_value) * multiplier)) + (FERTILIZE_VALUE_BONUS if fertilized else 0)
	var level := _get_level_controller()
	if level != null and level.has_method("spawn_core_pickup"):
		level.call("spawn_core_pickup", kind_value, value, (monster as Node3D).global_position)
	if kind_value == ELITE_KIND:
		_toast("强化萝卜怪被击败！掉落强化核心（价值 %d 金 · 品质 %d）" % [value, quality])
	else:
		_toast("萝卜怪被击败！掉落基础核心（价值 %d 金 · 品质 %d）" % [value, quality])
	_reset_to_empty()


func _reset_to_empty() -> void:
	state = State.EMPTY
	crop_type = ""
	mixed = false
	state_time = 0.0
	growth_elapsed = 0.0
	water_units = 0
	water_cooldown = 0.0
	fertilized = false
	pest_count = 0
	monster_ref = null
	_mutation_tinted = false
	_free_pests()
	_update_visual()


func _free_pests() -> void:
	if get_tree() == null:
		return
	for pest in get_tree().get_nodes_in_group("pests"):
		if pest != null and is_instance_valid(pest) and pest.get("plot_ref") == self:
			pest.queue_free()


# ---------------------------------------------------------------- 品质与数值

func water_required() -> int:
	return _water_required()


func _water_required() -> int:
	return int((CROP_DATA[crop_type] as Dictionary).get("water_required", 1)) if crop_type != "" else 1


func _fertilize_max() -> int:
	return int((CROP_DATA[crop_type] as Dictionary).get("fertilize_max", 1)) if crop_type != "" else 1


func _germination_time() -> float:
	if crop_type == "":
		return 5.0
	return float((CROP_DATA[crop_type] as Dictionary).get("germination", 5.0))


func _growth_time() -> float:
	if crop_type == "":
		return 0.0
	return float((CROP_DATA[crop_type] as Dictionary).get("growth_time", 0.0))


func care() -> float:
	var value := 40.0
	if water_units >= _water_required():
		value += 20.0
	if pest_count <= 0:
		value += 20.0
	return clampf(value, 0.0, 100.0)


static func quality_multiplier(care_value: float) -> float:
	return 0.8 + clampf(care_value, 0.0, 100.0) / 100.0 * 0.7


func _pumpkin_value() -> int:
	var value := int(round(60.0 * quality_multiplier(care())))
	if fertilized:
		value += FERTILIZE_VALUE_BONUS
	return value


func _state_label() -> String:
	if state == State.GROWING:
		var no_water := water_units < _water_required()
		var has_pests := pest_count > 0
		if no_water and has_pests:
			return "缺水+虫害暂停"
		if no_water:
			return "缺水暂停"
		if has_pests:
			return "虫害暂停"
		return "成长中"
	return str(STATE_LABELS.get(state, "未知"))


func _progress_percent() -> int:
	var progress := 0.0
	match state:
		State.GERMINATING:
			progress = state_time / maxf(_germination_time(), 0.001)
		State.GROWING:
			progress = growth_elapsed / maxf(_growth_time(), 0.001)
		State.MATURE:
			progress = 1.0
		State.MUTATING:
			progress = state_time / MUTATION_WARNING
		State.MONSTER:
			progress = 1.0
		_:
			progress = 0.0
	return clampi(int(round(progress * 100.0)), 0, 100)


func _monster_hp() -> int:
	if monster_ref != null and is_instance_valid(monster_ref):
		return int(monster_ref.get("hp"))
	return ELITE_HP if mixed else 30


func _stage_factor() -> float:
	match state:
		State.GERMINATING:
			return 0.30
		State.GROWING:
			var ratio := clampf(growth_elapsed / maxf(_growth_time(), 0.001), 0.0, 1.0)
			return lerpf(0.40, 1.0, ratio)
		State.MATURE:
			return 1.0
		State.MUTATING:
			return 1.0 + 0.06 * sin(state_time * 8.0)
	return 1.0


# ---------------------------------------------------------------- 视觉（只读逻辑）

func _desired_crop_key() -> String:
	if state == State.EMPTY or state == State.MONSTER or crop_type == "":
		return ""
	if mixed:
		return "mixed"
	return crop_type


func _update_visual() -> void:
	if _plot_visual == null:
		return
	var desired := _desired_crop_key()
	# 空地必须清掉残留模型；即使 _crop_key 已被重置（例如读档恢复空地）也不能跳过。
	if desired != _crop_key or (desired == "" and _plot_visual.get_child_count() > 0):
		_rebuild_crop_models(desired)
	_crop_key = desired
	if desired == "":
		return
	var factor := _stage_factor()
	for model in _crop_models:
		if is_instance_valid(model):
			model.scale = Vector3.ONE * factor
	if state == State.MUTATING and not _mutation_tinted:
		_mutation_tinted = true
		for model in _crop_models:
			if is_instance_valid(model):
				ModelUtil.tint_meshes(model, Color(1.0, 0.2, 0.15), 0.55)


func _rebuild_crop_models(key: String) -> void:
	for child in _plot_visual.get_children():
		child.free()
	_crop_models.clear()
	_mutation_tinted = false
	if key == "":
		return
	if key == "carrot":
		_add_carrot_model(Vector3.ZERO)
	elif key == "pumpkin":
		_add_pumpkin_model(Vector3.ZERO)
	elif key == "mixed":
		_add_carrot_model(Vector3(-0.36, 0.0, 0.18))
		_add_pumpkin_model(Vector3(0.38, 0.0, -0.10))


func _add_carrot_model(offset: Vector3) -> void:
	var model := ModelUtil.create_model(_plot_visual, MODEL_ROOT + "Crops/Carrot/Carrot.glb", {
		"name": "CarrotModel", "target_height": 0.85, "bottom": true, "center_all": false,
	})
	if model == null:
		model = _build_fallback_carrot()
		_plot_visual.add_child(model)
	model.position = offset
	_crop_models.append(model)


func _add_pumpkin_model(offset: Vector3) -> void:
	var model := ModelUtil.create_model(_plot_visual, MODEL_ROOT + "Crops/Pumpkin/Pumpkin.glb", {
		"name": "PumpkinModel", "target_height": 0.9, "bottom": true, "center_all": false,
	})
	if model == null:
		model = _build_fallback_pumpkin()
		_plot_visual.add_child(model)
	model.position = offset
	_crop_models.append(model)


func _build_fallback_carrot() -> Node3D:
	var root := Node3D.new()
	root.name = "CarrotModel"
	var body := MeshInstance3D.new()
	var cone := CylinderMesh.new()
	cone.top_radius = 0.03
	cone.bottom_radius = 0.14
	cone.height = 0.55
	cone.radial_segments = 10
	body.mesh = cone
	body.material_override = ModelUtil.make_standard_material(Color(1.0, 0.45, 0.1))
	body.position = Vector3(0, 0.3, 0)
	root.add_child(body)
	var leaves := MeshInstance3D.new()
	var leaf_mesh := SphereMesh.new()
	leaf_mesh.radius = 0.12
	leaf_mesh.height = 0.3
	leaves.mesh = leaf_mesh
	leaves.material_override = ModelUtil.make_standard_material(Color(0.18, 0.62, 0.2))
	leaves.position = Vector3(0, 0.7, 0)
	root.add_child(leaves)
	return root


func _build_fallback_pumpkin() -> Node3D:
	var root := Node3D.new()
	root.name = "PumpkinModel"
	var body := ModelUtil.make_sphere_mesh(0.41, Color(0.95, 0.5, 0.12), 0.58)
	body.position = Vector3(0, 0.29, 0)
	root.add_child(body)
	var stem := MeshInstance3D.new()
	var stem_mesh := CylinderMesh.new()
	stem_mesh.top_radius = 0.035
	stem_mesh.bottom_radius = 0.055
	stem_mesh.height = 0.16
	stem.mesh = stem_mesh
	stem.material_override = ModelUtil.make_standard_material(Color(0.2, 0.45, 0.16))
	stem.position = Vector3(0, 0.64, 0)
	root.add_child(stem)
	return root


# ---------------------------------------------------------------- 工具方法

func _selected_is(item_id: String) -> bool:
	return RunState.get_selected_item_id() == item_id


func _has_item(item_id: String) -> bool:
	if _selected_is(item_id):
		return true
	return RunState.find_item_slot(item_id) >= 0


func _consume_item(item_id: String) -> bool:
	if _selected_is(item_id):
		return RunState.remove_item_at(RunState.selected_slot)
	var slot := RunState.find_item_slot(item_id)
	if slot < 0:
		return false
	return RunState.remove_item_at(slot)


func _get_level_controller() -> Node:
	if get_tree() == null:
		return null
	return get_tree().get_first_node_in_group("level_controller")


func _toast(text: String) -> void:
	if text.is_empty() or get_tree() == null:
		return
	var level := _get_level_controller()
	if level != null and level.has_method("toast"):
		level.call("toast", text)
		return
	var hud := get_tree().get_first_node_in_group("hud")
	if hud != null and hud.has_method("toast"):
		hud.call("toast", text)


# ---------------------------------------------------------------- 快照

func capture_state() -> Dictionary:
	return {
		"plot_id": plot_id,
		"crop_type": crop_type,
		"mixed": mixed,
		"state": state,
		"state_time": state_time,
		"growth_elapsed": growth_elapsed,
		"water_units": water_units,
		"water_cooldown": water_cooldown,
		"fertilized": fertilized,
		"pest_count": pest_count,
	}


func restore_state(data: Dictionary) -> void:
	plot_id = str(data.get("plot_id", plot_id))
	crop_type = str(data.get("crop_type", ""))
	if crop_type != "carrot" and crop_type != "pumpkin":
		crop_type = ""
	mixed = bool(data.get("mixed", false))
	state = clampi(int(data.get("state", State.EMPTY)), 0, State.MONSTER)
	state_time = maxf(0.0, float(data.get("state_time", 0.0)))
	growth_elapsed = maxf(0.0, float(data.get("growth_elapsed", 0.0)))
	water_units = clampi(int(data.get("water_units", 0)), 0, 1)
	water_cooldown = maxf(0.0, float(data.get("water_cooldown", 0.0)))
	fertilized = bool(data.get("fertilized", false))
	pest_count = maxi(0, int(data.get("pest_count", 0)))
	monster_ref = null
	_crop_key = ""
	_mutation_tinted = false
	_update_visual()
