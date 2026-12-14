extends Interactable
## 霸主南瓜地（M4-S1）：霸主种子 3 步养育仪式（D-025：全部改为「选中物品 + 左键」，E 只提示/不推进）
##
## 流程（MVP_SPEC §6.3；D-019 投喂物改为强化核心；D-023 击败后延后结算；D-025 改为选中物品 + 左键）：
##   选中霸主种子按左键（plant_boss_seed）→ 选中喷壶按左键（water_crop）
##   → 选中肥料按左键（fertilize_crop）→ 选中强化核心按左键（feed_elite_core）
##   → 5 秒后霸主南瓜破土（两阶段战斗在 M4-S2）。基础核心不能顶替强化核心；E 绝不推进/不消耗。
##   D-023：击败霸主南瓜后不直接打开 ResultPanel —— 置 boss_defeated、停表、toast 引导回阿豆处；
##   玩家回到阿豆按 E 看最后一句、再按 E 才打开通关结算（ResultPanel.open()）。
## 该脚本挂在 Scenes/Props/BossPlot.tscn 上；普通地块用 Plot.gd。
## 逻辑只发信号；本脚本直接维护占位视觉（种子球）与瞄准碰撞体。

const BOSS_SCENE := preload("res://Scenes/Props/Boss.tscn")
const EMERGE_DELAY := 5.0
const AIM_LAYER := 4
const BOSS_SEED_ID := "boss_seed"
const ELITE_CORE_ID := "elite_core"
const FERTILIZER_ID := "fertilizer"
const ORDER_HINT := "现在不需要投喂强化核心（仪式顺序：霸主种子 → 浇水 → 施肥 → 强化核心）"

enum Ritual { EMPTY, PLANTED, WATERED, FERTILIZED, WAITING, BOSS }

var _ritual: Ritual = Ritual.EMPTY
var _wait_timer: float = 0.0
var _boss: Node = null
var _seed_visual: MeshInstance3D = null
var _seed_material: StandardMaterial3D = null


func _ready() -> void:
	super._ready()
	add_to_group("plots")
	add_to_group("boss_plots")
	_create_visuals()


func _process(delta: float) -> void:
	if _ritual != Ritual.WAITING:
		return
	_wait_timer -= delta
	if _wait_timer <= 0.0:
		_spawn_boss()


func get_prompt(_player: Node) -> String:
	if _boss and is_instance_valid(_boss):
		return "霸主南瓜战进行中（HP %d/%d）" % [int(_boss.call("get_hp")), int(_boss.call("get_max_hp"))]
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
			return "霸主南瓜战进行中"
	return ""


## 按 E：绝不改 _ritual、不消耗；只提示当前提示文案（种植/浇水/施肥/投喂全部走左键物品入口）
func interact(_player: Node) -> void:
	show_toast(get_prompt(null))


# ================================================================ 左键物品入口（PlayerTool / DevTools 调用）

## 选中霸主种子按左键：仅 EMPTY 且当前选中 boss_seed 时成功（消耗选中的那枚 → 仪式 1/3）
func plant_boss_seed() -> String:
	if _ritual != Ritual.EMPTY:
		return "现在不需要种下霸主种子"
	if RunState.get_selected_item_id() != BOSS_SEED_ID:
		return "先选中霸主种子按左键种下"
	if RunState.remove_item_at(RunState.get_selected_slot()).is_empty():
		return "先选中霸主种子按左键种下"
	_ritual = Ritual.PLANTED
	_update_visual()
	return "种下霸主种子（仪式 1/3：浇水）"


## 选中强化核心按左键投喂：仅 FERTILIZED 且当前选中 elite_core 时成功（消耗选中的那一枚 → 等待破土）
func feed_elite_core() -> String:
	if _ritual != Ritual.FERTILIZED:
		return ORDER_HINT
	if RunState.get_selected_item_id() != ELITE_CORE_ID:
		return "先选中强化核心按左键投喂"
	if RunState.remove_item_at(RunState.get_selected_slot()).is_empty():
		return "先选中强化核心按左键投喂"
	_ritual = Ritual.WAITING
	_wait_timer = EMERGE_DELAY
	_update_visual()
	return "强化核心投喂完成！霸主南瓜将在 %.0f 秒后破土" % EMERGE_DELAY


## 喷壶浇水（选中喷壶按左键；仪式第 1 步；不消耗喷壶）
func water_crop() -> String:
	if _ritual == Ritual.PLANTED:
		_ritual = Ritual.WATERED
		_update_visual()
		return "仪式 1/3 完成：已浇水"
	if _ritual == Ritual.EMPTY:
		return "先选中霸主种子按左键种下"
	if _ritual == Ritual.WAITING or _ritual == Ritual.BOSS:
		return "现在不需要浇水"
	return "水已足够"


## 肥料施肥（选中肥料按左键；仪式第 2 步；成功才消耗选中的 1 个肥料）
func fertilize_crop() -> String:
	if _ritual == Ritual.WATERED:
		if RunState.get_selected_item_id() != FERTILIZER_ID:
			return "现在不能施肥"
		if RunState.remove_item_at(RunState.get_selected_slot()).is_empty():
			return "现在不能施肥"
		_ritual = Ritual.FERTILIZED
		_update_visual()
		return "仪式 2/3 完成：已施肥"
	if _ritual == Ritual.PLANTED:
		return "先浇水（选中喷壶按左键）"
	if _ritual == Ritual.EMPTY:
		return "先选中霸主种子按左键种下"
	return "现在不需要施肥"


## 瞄准该地块时 HUD 顶部状态（空/仪式阶段/等待/HP；不含旧按键文案）
func get_crop_status_text() -> String:
	if _boss and is_instance_valid(_boss):
		return "霸主南瓜 · HP %d/%d" % [int(_boss.call("get_hp")), int(_boss.call("get_max_hp"))]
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
	return "霸主南瓜地"


## 测试/截图用：快进破土等待
func debug_advance_ritual(seconds: float) -> void:
	if _ritual != Ritual.WAITING:
		return
	_wait_timer -= seconds
	if _wait_timer <= 0.0:
		_spawn_boss()


## boss 被击败回调（D-023 修改）：清空地块 + 置 boss_defeated + 停表 + toast 引导回阿豆；
## **不直接打开通关结算** —— 回阿豆处按 E 看最后一句，再按 E 才打开 ResultPanel（Q11）。
func on_boss_defeated() -> void:
	_boss = null
	_ritual = Ritual.EMPTY
	_seed_visual.visible = false
	RunState.boss_defeated = true
	RunState.run_active = false
	show_toast("霸主南瓜被击败！能源够了 —— 回阿豆那里按 E 结算吧")


func _spawn_boss() -> void:
	if _ritual != Ritual.WAITING:
		return
	_ritual = Ritual.BOSS
	_seed_visual.visible = false
	var boss := BOSS_SCENE.instantiate()
	get_parent().add_child(boss)
	boss.global_position = global_position + Vector3(0.0, 1.6, 0.0)
	boss.call("setup", self)
	_boss = boss
	show_toast("霸主南瓜破土！")


func _create_visuals() -> void:
	# 仪式进度占位：一颗会变大的种子球
	_seed_material = StandardMaterial3D.new()
	_seed_material.albedo_color = Color(0.55, 0.35, 0.15, 1)
	var sphere := SphereMesh.new()
	sphere.radius = 0.25
	sphere.height = 0.5
	_seed_visual = MeshInstance3D.new()
	_seed_visual.mesh = sphere
	_seed_visual.material_override = _seed_material
	_seed_visual.position = Vector3(0.0, 0.25, 0.0)
	_seed_visual.visible = false
	add_child(_seed_visual)

	# 瞄准信息碰撞体（layer 4，带 plot_ref meta）
	var shape := BoxShape3D.new()
	shape.size = Vector3(3, 0.6, 3)
	var collision := CollisionShape3D.new()
	collision.shape = shape
	var aim_body := StaticBody3D.new()
	aim_body.collision_layer = AIM_LAYER
	aim_body.collision_mask = 0
	aim_body.position = Vector3(0.0, 0.3, 0.0)
	aim_body.set_meta("plot_ref", self)
	aim_body.add_child(collision)
	add_child(aim_body)


func _update_visual() -> void:
	if _seed_visual == null:
		return
	match _ritual:
		Ritual.EMPTY, Ritual.BOSS:
			_seed_visual.visible = false
		Ritual.PLANTED:
			_seed_visual.visible = true
			_seed_visual.scale = Vector3.ONE * 0.8
			_seed_material.albedo_color = Color(0.55, 0.35, 0.15, 1)
		Ritual.WATERED:
			_seed_visual.visible = true
			_seed_visual.scale = Vector3.ONE * 1.1
			_seed_material.albedo_color = Color(0.4, 0.6, 0.2, 1)
		Ritual.FERTILIZED:
			_seed_visual.visible = true
			_seed_visual.scale = Vector3.ONE * 1.4
			_seed_material.albedo_color = Color(0.3, 0.75, 0.25, 1)
		Ritual.WAITING:
			_seed_visual.visible = true
			_seed_visual.scale = Vector3.ONE * (1.4 + 0.1 * sin(Time.get_ticks_msec() / 120.0))
			_seed_material.albedo_color = Color(0.85, 0.4, 0.2, 1)
