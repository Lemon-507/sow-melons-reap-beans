extends Node
class_name VisualController
## 逻辑层 → 视觉 / 音频层的通用桥（D-008，M2 三层拆分脚手架）
##
## 约定（BOOTSTRAP §4）：
## - 逻辑实体脚本**只发信号**，禁止直接操作动画 / VFX / 音频节点；
## - 视觉只读逻辑状态，不能反向推进逻辑（动画不得影响计时/判定）；
## - 本组件挂在实体根下，自动发现 `Visual` / `VFXAnchor` / `AudioAnchor` 并订阅实体信号，
##   把事件分发到：① Visual 子场景的同名回调 `on_<event>`；② AnimationPlayer（event_animations）；
##   ③ VFX 场景（event_vfx）；④ Sfx autoload（event_sfx）。
##
## 用法：
##   1. 实体场景根节点挂逻辑脚本，子节点按契约放 Visual / CollisionShape3D / AimArea / VFXAnchor / AudioAnchor；
##   2. 加一个 Node 子节点挂本脚本（name 建议 "VisualController"）；
##   3. 视觉表现逻辑写 Visual 场景脚本里的 `on_<event>(...)`，或在本组件的 event_* 映射里配置；
##   4. 新增实体时用 `Tests/arch_layers_test` 同款结构断言兜底。

## 逻辑实体允许向视觉层广播的事件名（实体有同名信号才会被订阅）
const EVENT_SIGNALS: Array[StringName] = [
	&"state_changed",
	&"crop_state_changed",
	&"crop_progress_changed",
	&"hurt",
	&"died",
	&"watered",
	&"fertilized",
	&"harvested",
	&"mutated",
	&"monster_killed",
	&"exposed",
	&"exposed_changed",
	&"phase_changed",
	&"spawned",
	&"telegraph_requested",
	&"telegraph_cleared",
	## D-030：地刺按表面点预警 / 破土冒出（Antler 视觉）
	&"spikes_telegraph",
	&"spikes_emerged",
]

## 逻辑实体根（默认父节点）
@export var entity: Node
## Visual 子场景根（默认自动找 "Visual"）
@export var visual: Node
## 动画播放器（默认在 Visual 下找 "AnimationPlayer"）
@export var animation_player: AnimationPlayer
## VFX 挂点（默认自动找 "VFXAnchor"）
@export var vfx_anchor: Node3D
## 音频挂点（默认自动找 "AudioAnchor"）
@export var audio_anchor: Node3D
## 事件 → 动画名（Dictionary[String, String]）
@export var event_animations: Dictionary = {}
## 事件 → PackedScene（Instance 到 VFXAnchor）
@export var event_vfx: Dictionary = {}
## 事件 → Sfx.play_by_name 的音效名（如 "shot" / "hurt" / "recycle"）
@export var event_sfx: Dictionary = {}


func _ready() -> void:
	if entity == null:
		entity = get_parent()
	if entity == null:
		return
	if visual == null:
		visual = entity.get_node_or_null("Visual")
	if animation_player == null and visual != null:
		animation_player = visual.get_node_or_null("AnimationPlayer") as AnimationPlayer
	if vfx_anchor == null:
		vfx_anchor = entity.get_node_or_null("VFXAnchor") as Node3D
	if audio_anchor == null:
		audio_anchor = entity.get_node_or_null("AudioAnchor") as Node3D
	# 视觉子场景初始化（只传引用，不传逻辑控制权）
	if visual != null and visual.has_method("visual_setup"):
		visual.call("visual_setup", entity, self)
	for signal_name in EVENT_SIGNALS:
		if entity.has_signal(signal_name):
			_connect_entity_signal(signal_name)


## 按信号参数个数选择固定的回调形态（GDScript 无变长参数，避免 bind 位置错乱）
func _connect_entity_signal(signal_name: StringName) -> void:
	var arg_count := 0
	for info in entity.get_signal_list():
		if StringName(info["name"]) == signal_name:
			arg_count = (info["args"] as Array).size()
			break
	var event_key := String(signal_name)
	match arg_count:
		0:
			entity.connect(signal_name, _on_event_0.bind(event_key))
		1:
			entity.connect(signal_name, _on_event_1.bind(event_key))
		2:
			entity.connect(signal_name, _on_event_2.bind(event_key))
		3:
			entity.connect(signal_name, _on_event_3.bind(event_key))
		_:
			push_warning("[VisualController] 不支持 %d 参数的信号: %s" % [arg_count, signal_name])


func _on_event_0(event_key: String) -> void:
	_dispatch(event_key, [])


func _on_event_1(arg_a: Variant, event_key: String) -> void:
	_dispatch(event_key, [arg_a])


func _on_event_2(arg_a: Variant, arg_b: Variant, event_key: String) -> void:
	_dispatch(event_key, [arg_a, arg_b])


func _on_event_3(arg_a: Variant, arg_b: Variant, arg_c: Variant, event_key: String) -> void:
	_dispatch(event_key, [arg_a, arg_b, arg_c])


## 统一事件分发入口
func _dispatch(event_key: String, args: Array) -> void:
	if visual != null:
		var handler := "on_" + event_key
		if visual.has_method(handler):
			visual.callv(handler, args)
	if animation_player != null:
		var animation: Variant = event_animations.get(event_key, null)
		if animation is String or animation is StringName:
			play_animation(StringName(animation))
	if event_vfx.has(event_key):
		var vfx_scene: Variant = event_vfx.get(event_key)
		if vfx_scene is PackedScene:
			spawn_vfx(vfx_scene as PackedScene)
	if event_sfx.has(event_key):
		play_sfx(String(event_sfx.get(event_key, "")))


## 播动画（不存在时忽略，避免视觉资源未就绪时报错）
func play_animation(animation_name: StringName) -> void:
	if animation_player != null and animation_player.has_animation(animation_name):
		animation_player.play(animation_name)


## 在 VFXAnchor 生成一个一次性特效场景
func spawn_vfx(vfx_scene: PackedScene) -> Node:
	if vfx_scene == null:
		return null
	var anchor: Node3D = vfx_anchor
	if anchor == null:
		anchor = entity as Node3D
	if anchor == null:
		return null
	var instance: Node = vfx_scene.instantiate()
	anchor.add_child(instance)
	return instance


## 走 Sfx autoload 的通用音效名（headless 下 Sfx 自动静音）
func play_sfx(sound_name: String) -> void:
	if sound_name.is_empty():
		return
	var sfx := get_node_or_null("/root/Sfx")
	if sfx != null and sfx.has_method("play_by_name"):
		sfx.call("play_by_name", sound_name)
