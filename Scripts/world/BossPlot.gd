class_name BossPlot
extends Node3D
## 霸主南瓜地：养育仪式种子球、阶段与 Boss 召唤/击败复位。

enum Ritual { EMPTY, PLANTED, WATERED, FERTILIZED, WAITING, BOSS }

const MODEL_ROOT := "res://Assets/Models/"
const KIT_DIRT_ROW := "res://Assets/Models/Environment/NatureKit/crops_dirtRow.glb"
const KIT_STONE_PATHS := [
	"res://Assets/Models/Environment/NatureKit/stone_smallA.glb",
	"res://Assets/Models/Environment/NatureKit/stone_smallB.glb",
	"res://Assets/Models/Environment/NatureKit/rock_smallA.glb",
	"res://Assets/Models/Environment/NatureKit/rock_smallB.glb",
]
const RITUAL_WAIT_TIME := 5.0
const SEED_BALL_RADIUS := 0.25
const STAGE_SCALES := {1: 0.8, 2: 1.1, 3: 1.4, 4: 1.4}
const STAGE_COLORS := {
	1: Color(0.78, 0.42, 0.12),
	2: Color(0.18, 0.62, 0.92),
	3: Color(0.96, 0.76, 0.16),
	4: Color(1.0, 0.85, 0.28),
}
const DIRT_OFFSETS := [-1.30, -0.43, 0.43, 1.30]
const STONE_COUNT := 8
const STONE_RING_RADIUS := 2.15

var plot_id: String = "boss"
var interaction_range: float = 2.5
var _ritual: int = Ritual.EMPTY
var _wait_timer: float = 0.0
var _boss_core_spawned: bool = false
var _boss: Node3D = null
var _visual_time: float = 0.0
var _seed_ball: MeshInstance3D
var _seed_material: StandardMaterial3D
var _seed_holder: Node3D


func _ready() -> void:
	add_to_group("boss_plots")
	add_to_group("interactables")
	_build_visual_nodes()
	_update_seed_ball()


func _build_visual_nodes() -> void:
	var visual := Node3D.new()
	visual.name = "Visual"
	add_child(visual)
	for offset in DIRT_OFFSETS:
		var row := ModelUtil.create_model(visual, KIT_DIRT_ROW, {
			"name": "BossSoilRow", "scale": 1.0, "bottom": true,
		})
		if row != null:
			row.scale = Vector3(3.5, 1.4, 1.4)
			row.position = Vector3(0.0, 0.0, float(offset))
			ModelUtil.tint_meshes(row, Color(0.32, 0.2, 0.14), 0.55)
			row.add_to_group("nature_kit")
	for index in range(STONE_COUNT):
		var angle := TAU * float(index) / float(STONE_COUNT)
		var stone := ModelUtil.create_model(visual, KIT_STONE_PATHS[index % KIT_STONE_PATHS.size()], {
			"name": "RitualStone",
			"target_longest": 0.62,
			"bottom": true,
			"yaw": float(index) * 37.0,
		})
		if stone != null:
			stone.position = Vector3(cos(angle) * STONE_RING_RADIUS, 0.0, sin(angle) * STONE_RING_RADIUS)
			stone.add_to_group("nature_kit")
	_seed_holder = Node3D.new()
	_seed_holder.name = "SeedBallHolder"
	_seed_holder.position = Vector3(0.0, 0.42, 0.0)
	add_child(_seed_holder)
	_seed_ball = MeshInstance3D.new()
	_seed_ball.name = "SeedBall"
	var sphere := SphereMesh.new()
	sphere.radius = SEED_BALL_RADIUS
	sphere.height = SEED_BALL_RADIUS * 2.0
	sphere.radial_segments = 16
	sphere.rings = 8
	_seed_ball.mesh = sphere
	_seed_material = ModelUtil.make_standard_material(Color(0.78, 0.42, 0.12), Color(0.45, 0.22, 0.05))
	_seed_ball.material_override = _seed_material
	_seed_holder.add_child(_seed_ball)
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
	_visual_time += delta
	if _ritual == Ritual.WAITING:
		_wait_timer -= delta
		if _wait_timer <= 0.0:
			_wait_timer = 0.0
			_spawn_boss(true)
	_update_seed_ball()


func get_prompt(_player: Node = null) -> String:
	match _ritual:
		Ritual.EMPTY:
			return "霸主南瓜地：选中霸主种子按左键种下"
		Ritual.PLANTED:
			return "养育仪式 1/3：选中喷壶按左键浇水"
		Ritual.WATERED:
			return "养育仪式 2/3：选中肥料按左键施肥"
		Ritual.FERTILIZED:
			return "养育仪式 3/3：选中强化核心按左键投喂"
		Ritual.WAITING:
			return "仪式完成！霸主南瓜 %.1f 秒后破土…" % maxf(_wait_timer, 0.0)
		Ritual.BOSS:
			if _boss != null and is_instance_valid(_boss):
				return "霸主南瓜战进行中（HP %d/%d）" % [int(_boss.get("hp")), int(_boss.get("max_hp"))]
			return "霸主南瓜战进行中"
	return "霸主南瓜地"


func get_crop_status_text() -> String:
	match _ritual:
		Ritual.EMPTY:
			return "霸主南瓜地 · 空（需要霸主种子）"
		Ritual.PLANTED:
			return "霸主南瓜地 · 仪式 1/3（浇水）"
		Ritual.WATERED:
			return "霸主南瓜地 · 仪式 2/3（施肥）"
		Ritual.FERTILIZED:
			return "霸主南瓜地 · 仪式 3/3（投喂强化核心）"
		Ritual.WAITING:
			return "霸主南瓜地 · 仪式完成，等待破土"
		Ritual.BOSS:
			if _boss != null and is_instance_valid(_boss):
				return "霸主南瓜 · HP %d/%d" % [int(_boss.get("hp")), int(_boss.get("max_hp"))]
			return "霸主南瓜地"
	return "霸主南瓜地"


func interact(player: Node = null) -> void:
	# E 只显示当前步骤，不推进仪式。
	_toast(get_prompt(player))


func plant_boss_seed() -> bool:
	if _ritual != Ritual.EMPTY:
		_toast("现在不需要种下霸主种子")
		return false
	if RunState.get_selected_item_id() != "boss_seed":
		_toast("先选中霸主种子按左键种下")
		return false
	if not RunState.remove_item_at(RunState.selected_slot):
		_toast("先选中霸主种子按左键种下")
		return false
	_ritual = Ritual.PLANTED
	_wait_timer = 0.0
	_toast("种下霸主种子（仪式 1/3：浇水）")
	_update_seed_ball()
	SaveManager.auto_save()
	return true


func water_crop() -> bool:
	if _ritual == Ritual.EMPTY:
		_toast("先选中霸主种子按左键种下")
		return false
	if _ritual == Ritual.PLANTED:
		if RunState.get_selected_item_id() != "watering_can":
			_toast("现在不能浇水")
			return false
		_ritual = Ritual.WATERED
		_toast("仪式 1/3 完成：已浇水")
		_update_seed_ball()
		return true
	_toast("水已足够")
	return false


func fertilize_crop() -> bool:
	if _ritual == Ritual.EMPTY:
		_toast("先选中霸主种子按左键种下")
		return false
	if _ritual == Ritual.PLANTED:
		_toast("先浇水（选中喷壶按左键）")
		return false
	if _ritual > Ritual.WATERED:
		_toast("现在不需要施肥")
		return false
	if RunState.get_selected_item_id() != "fertilizer":
		_toast("现在不能施肥")
		return false
	if not RunState.remove_item_at(RunState.selected_slot):
		_toast("现在不能施肥")
		return false
	_ritual = Ritual.FERTILIZED
	_toast("仪式 2/3 完成：已施肥")
	_update_seed_ball()
	return true


func feed_elite_core() -> bool:
	if _ritual == Ritual.EMPTY:
		_toast("先选中霸主种子按左键种下")
		return false
	if _ritual == Ritual.PLANTED or _ritual == Ritual.WATERED:
		_toast("现在不需要投喂强化核心（仪式顺序：霸主种子 → 浇水 → 施肥 → 强化核心）")
		return false
	if _ritual != Ritual.FERTILIZED:
		_toast("现在不需要投喂强化核心（仪式顺序：霸主种子 → 浇水 → 施肥 → 强化核心）")
		return false
	if RunState.get_selected_item_id() != "elite_core":
		_toast("先选中强化核心按左键投喂")
		return false
	if not RunState.remove_item_at(RunState.selected_slot):
		_toast("先选中强化核心按左键投喂")
		return false
	_ritual = Ritual.WAITING
	_wait_timer = RITUAL_WAIT_TIME
	_toast("强化核心投喂完成！霸主南瓜将在 5 秒后破土")
	_update_seed_ball()
	return true


func debug_advance_ritual(seconds: float) -> void:
	if _ritual != Ritual.WAITING:
		return
	_wait_timer = maxf(0.0, _wait_timer - maxf(seconds, 0.0))
	if _wait_timer <= 0.0:
		_spawn_boss(false)


func _spawn_boss(save_after: bool) -> void:
	if _ritual != Ritual.WAITING:
		return
	_ritual = Ritual.BOSS
	_wait_timer = 0.0
	var spawn_position := global_position + Vector3(0.0, 1.6, 0.0)
	var level := _get_level_controller()
	if level != null and level.has_method("spawn_boss_at"):
		_boss = level.call("spawn_boss_at", self, spawn_position) as Node3D
	else:
		var boss := Boss.new()
		get_parent().add_child(boss)
		boss.global_position = spawn_position
		boss.plot_ref = self
		_boss = boss
	if _boss != null:
		Sfx.play_boss_spawn()
	_toast("霸主南瓜破土！")
	_update_seed_ball()
	if save_after:
		SaveManager.auto_save()


func set_boss_node(boss_node: Node3D) -> void:
	_boss = boss_node
	if _boss != null and is_instance_valid(_boss) and _boss.get("plot_ref") == null:
		_boss.set("plot_ref", self)


func on_boss_defeated(death_position: Vector3) -> void:
	if _boss_core_spawned:
		return
	_boss_core_spawned = true
	_ritual = Ritual.EMPTY
	_wait_timer = 0.0
	_boss = null
	_update_seed_ball()
	RunState.boss_defeated = true
	RunState.run_active = false
	var level := _get_level_controller()
	if level != null and level.has_method("spawn_boss_core_at"):
		level.call("spawn_boss_core_at", death_position)
	_toast("霸主南瓜被击败！能源够了 —— 拾取霸主核心，回阿豆那里按 F 交付")


func reset_core_guard_for_tests() -> void:
	_boss_core_spawned = false


func _update_seed_ball() -> void:
	if _seed_holder == null or _seed_ball == null:
		return
	if _ritual == Ritual.EMPTY or _ritual == Ritual.BOSS:
		_seed_holder.visible = false
		return
	_seed_holder.visible = true
	var stage_key := clampi(_ritual, 1, 4)
	var base_scale: float = float(STAGE_SCALES.get(stage_key, 1.0))
	if _ritual == Ritual.WAITING:
		base_scale += 0.1 * sin(_visual_time * 6.0)
	_seed_holder.scale = Vector3.ONE * base_scale
	var color: Color = STAGE_COLORS.get(stage_key, Color(0.8, 0.6, 0.2))
	_seed_material.albedo_color = color
	_seed_material.emission = color * 0.45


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


func capture_state() -> Dictionary:
	return {
		"ritual": _ritual,
		"wait_timer": _wait_timer,
		"boss_core_spawned": _boss_core_spawned,
	}


func restore_state(data: Dictionary) -> void:
	_ritual = clampi(int(data.get("ritual", Ritual.EMPTY)), 0, Ritual.BOSS)
	_wait_timer = maxf(0.0, float(data.get("wait_timer", 0.0)))
	_boss_core_spawned = bool(data.get("boss_core_spawned", false))
	_boss = null
	_update_seed_ball()
