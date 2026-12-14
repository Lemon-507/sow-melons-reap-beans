extends Interactable
## 霸主南瓜地（M4-S1）：霸主种子 3 步养育仪式
##
## 流程（MVP_SPEC §6.3；D-019 投喂物改为强化核心；D-023 击败后延后结算）：
##   E 种下霸主种子 → 喷壶浇水 1 格 → F 施肥 1 次 → E 投喂 1 个强化核心
##   → 5 秒后霸主南瓜破土（两阶段战斗在 M4-S2）。基础核心不能顶替强化核心。
##   D-023：击败霸主南瓜后不直接打开 ResultPanel —— 置 boss_defeated、停表、toast 引导回阿豆处；
##   玩家回到阿豆按 E 看最后一句、再按 E 才打开通关结算（ResultPanel.open()）。
## 该脚本挂在 Scenes/Props/boss_plot.tscn 上；普通地块用 plot.gd。

const BOSS_SCENE := preload("res://Scenes/Props/Boss.tscn")
const EMERGE_DELAY := 5.0
const AIM_LAYER := 4

enum Ritual { EMPTY, PLANTED, WATERED, FERTILIZED, WAITING, BOSS }

var _ritual: Ritual = Ritual.EMPTY
var _wait_timer: float = 0.0
var _boss: Node = null
var _seed_visual: MeshInstance3D = null
var _seed_material: StandardMaterial3D = null


func _ready() -> void:
	super._ready()
	add_to_group("plots")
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
			return "霸主南瓜地：按 E 种下霸主种子（持有 %d）" % RunState.seed_count("boss")
		Ritual.PLANTED:
			return "养育仪式 1/3：用喷壶浇水（左键）"
		Ritual.WATERED:
			return "养育仪式 2/3：按 F 施肥"
		Ritual.FERTILIZED:
			return "养育仪式 3/3：按 E 投喂 1 个强化核心（背包 %d）" % RunState.elite_core_count()
		Ritual.WAITING:
			return "仪式完成！霸主南瓜 %.1f 秒后破土…" % maxf(_wait_timer, 0.0)
	return ""


func interact(_player: Node) -> void:
	if _boss and is_instance_valid(_boss):
		show_toast("霸主南瓜战进行中：打它的破绽！")
		return
	match _ritual:
		Ritual.EMPTY:
			if RunState.seed_count("boss") <= 0:
				show_toast("需要霸主种子：自动售货机 250 金购买（获得强化核心后解锁）")
				return
			RunState.seed_stock["boss"] = RunState.seed_count("boss") - 1
			_ritual = Ritual.PLANTED
			_update_visual()
			show_toast("种下霸主种子（仪式 1/3：浇水）")
		Ritual.PLANTED:
			show_toast("先浇水：切喷壶靠近按左键")
		Ritual.WATERED:
			show_toast("先施肥：按 F")
		Ritual.FERTILIZED:
			if not RunState.consume_elite_core():
				show_toast("需要 1 个强化核心（套种南瓜+胡萝卜，击败强化萝卜怪掉落）")
				return
			_ritual = Ritual.WAITING
			_wait_timer = EMERGE_DELAY
			show_toast("强化核心投喂完成！霸主南瓜将在 %.0f 秒后破土" % EMERGE_DELAY)
		Ritual.WAITING:
			show_toast("仪式已完成，等霸主南瓜破土…")
		Ritual.BOSS:
			pass


## 喷壶浇水（玩家工具在 2m 内调用；仪式第 1 步）
func water_crop() -> String:
	if _ritual == Ritual.PLANTED:
		_ritual = Ritual.WATERED
		_update_visual()
		return "仪式 1/3 完成：已浇水"
	if _ritual == Ritual.EMPTY:
		return "先按 E 种下霸主种子"
	if _ritual == Ritual.WAITING or _ritual == Ritual.BOSS:
		return "现在不需要浇水"
	return "水已足够"


## F 施肥（仪式第 2 步）
func fertilize_crop() -> String:
	if _ritual == Ritual.WATERED:
		_ritual = Ritual.FERTILIZED
		_update_visual()
		return "仪式 2/3 完成：已施肥"
	if _ritual == Ritual.PLANTED:
		return "先浇水（喷壶左键）"
	if _ritual == Ritual.EMPTY:
		return "先按 E 种下霸主种子"
	return "现在不需要施肥"


## 瞄准该地块时 HUD 顶部状态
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
