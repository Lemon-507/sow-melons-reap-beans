extends Interactable
## 核心掉落物（M3-S1；D-019 区分基础 / 强化；D-023 术语统一；D-025 改为 E 拾取实体物品）：
## - 基础核心 kind="normal"：萝卜怪掉落（基础 100）；拾取后作为 1 件物品进 5 格物品栏（步枪门槛 / 交给阿豆换钱）
## - 强化核心 kind="elite"：强化萝卜怪掉落（基础 300）；拾取后作为 1 件物品进 5 格物品栏（霸主南瓜仪式 / 交给阿豆换钱）
## 根仍为 Area3D（layer 2、不阻挡移动），继承 Interactable 加入 interactables 组；interaction_range = 2.0 在 tscn 配置。
## 满格/失败：toast「物品栏已满（5/5），无法拾取」、保持原地；成功：RunState.add_item（置 guide 标记）+ toast + 音效 + 移出分组 + queue_free。
## 正式表现（发光/音效差异化）留 M5 打磨；当前用颜色/大小区分（青=基础，橙金=强化）。

const KIND_NORMAL := "normal"
const KIND_ELITE := "elite"
## 基础核心外观（青）
const NORMAL_COLOR := Color(0.3, 0.95, 0.95, 1)
const NORMAL_EMISSION := Color(0.2, 0.9, 0.9, 1)
## 强化核心外观（橙金）
const ELITE_COLOR := Color(1.0, 0.62, 0.12, 1)
const ELITE_EMISSION := Color(1.0, 0.45, 0.05, 1)
const ELITE_SCALE := 1.35
const FULL_TOAST := "物品栏已满（5/5），无法拾取"

var _mesh: MeshInstance3D = null
## 核心价值（掉落时由地块按品质算好，拾取后进物品栏）
var value: int = 0
## 核心类型："normal"（默认，兼容旧调用）/ "elite"
var kind: String = KIND_NORMAL
## 是否已成功拾取（只在成功后置 true；失败/满格保持 false，可再次尝试）
var _collected: bool = false


## 由地块在 add_child 前/后调用：setup(value) 默认基础核心；setup(value, "elite") 强化核心
func setup(core_value: int, core_kind: String = KIND_NORMAL) -> void:
	value = maxi(core_value, 0)
	kind = KIND_ELITE if core_kind == KIND_ELITE else KIND_NORMAL
	if is_inside_tree():
		_apply_kind_visual()


func _ready() -> void:
	super._ready()
	add_to_group("cores")
	# 根节点仍是 Area3D（脚本基类是 Interactable/Node3D，这里用动态属性设置物理层，避免静态类型不识别）
	set("collision_layer", 2)
	set("collision_mask", 0)
	set("monitoring", false)
	set("monitorable", true)
	_mesh = get_node_or_null("Mesh") as MeshInstance3D
	_apply_kind_visual()


## 视觉区分：基础=青色小球；强化=更大橙金球（只改视觉）
func _apply_kind_visual() -> void:
	if _mesh == null:
		return
	var material := StandardMaterial3D.new()
	material.emission_enabled = true
	if kind == KIND_ELITE:
		material.albedo_color = ELITE_COLOR
		material.emission = ELITE_EMISSION
		material.emission_energy_multiplier = 2.6
		_mesh.scale = Vector3.ONE * ELITE_SCALE
	else:
		material.albedo_color = NORMAL_COLOR
		material.emission = NORMAL_EMISSION
		material.emission_energy_multiplier = 2.0
		_mesh.scale = Vector3.ONE
	_mesh.material_override = material


## 物理帧只保留视觉旋转（D-025：拾取走 E 交互；不再自动入包）
func _physics_process(delta: float) -> void:
	if _mesh != null:
		_mesh.rotation.y += delta * 2.0


func _pickup_item_id() -> String:
	return "elite_core" if kind == KIND_ELITE else "base_core"


## HUD 交互提示：按 E 拾取 基础核心（价值 %d 金） / 按 E 拾取 强化核心（价值 %d 金）
func get_prompt(_player: Node) -> String:
	return RunState.format_pickup_prompt(_pickup_item_id(), value)


## 按 E 拾取：成功才入物品栏并移除实体；满格/失败保持原地；成功前不置永久 picked 标志
func interact(_player: Node) -> void:
	if _collected:
		return
	if get_tree().paused:
		return
	var item_id := _pickup_item_id()
	var slot := RunState.add_item(item_id, value)
	if slot < 0:
		show_toast(FULL_TOAST)
		return
	_collected = true
	show_toast(RunState.format_pickup_toast(item_id, value))
	Sfx.play_recycle()
	remove_from_group("cores")
	remove_from_group("interactables")
	queue_free()
