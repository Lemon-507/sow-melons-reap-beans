extends CanvasLayer
## 极简 HUD（M1 占位；完整 HUD 见 MVP_SPEC §12，M2/M3 扩展）
##
## 当前内容：准星、交互提示、占位操作 toast、左上调试行（FPS/移动状态）、
## 左下操作提示。被玩家交互组件通过 "hud" 组调用 set_prompt / show_toast。

@onready var _prompt: Label = $Root/Prompt
@onready var _toast: Label = $Root/Toast
@onready var _debug: Label = $Root/Debug
@onready var _seed_info: Label = $Root/SeedInfo
@onready var _crop_info: Label = $Root/CropInfo
@onready var _hp_bar: ProgressBar = $Root/HPBar
@onready var _hp_text: Label = $Root/HPBar/HPText
@onready var _ammo_info: Label = $Root/AmmoInfo
@onready var _gold_label: Label = $Root/GoldLabel
@onready var _hit_flash: ColorRect = $Root/HitFlash
@onready var _timer_label: Label = $Root/TimerLabel
@onready var _boss_bar: ProgressBar = $Root/BossBar
@onready var _boss_text: Label = $Root/BossBar/BossText

var _toast_timer: float = 0.0
var _flash_timer: float = 0.0
var _last_hp: int = RunState.MAX_HP
var _player: CharacterBody3D = null


func _ready() -> void:
	add_to_group("hud")
	_prompt.visible = false
	_toast.visible = false
	_crop_info.visible = false
	# 调试信息按规格默认隐藏，F3 可切换显示（开发用）
	_debug.visible = false
	RunState.health_changed.connect(_on_health_changed)
	_on_health_changed(RunState.hp, RunState.MAX_HP)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and event.keycode == KEY_F3:
		_debug.visible = not _debug.visible
		get_viewport().set_input_as_handled()


## 受击红闪 + HP 条（M3-S1）
func _on_health_changed(current: int, max_hp: int) -> void:
	if max_hp <= 0:
		return
	_hp_bar.max_value = max_hp
	_hp_bar.value = current
	_hp_text.text = "HP %d/%d" % [current, max_hp]
	if current < _last_hp:
		_flash_timer = 0.25
	_last_hp = current


## 弹药/武器信息（右下）
func set_ammo_info(text: String) -> void:
	_ammo_info.text = text
	_ammo_info.visible = not text.is_empty()


## 霸主南瓜血条（有 boss 时顶部显示）
func _update_boss_bar() -> void:
	var boss := get_tree().get_first_node_in_group("boss")
	if boss and boss.has_method("get_hp"):
		var current: int = int(boss.call("get_hp"))
		var maximum: int = int(boss.call("get_max_hp"))
		_boss_bar.visible = true
		_boss_bar.max_value = maximum
		_boss_bar.value = current
		_boss_text.text = "霸主南瓜 %d/%d" % [current, maximum]
	else:
		_boss_bar.visible = false


func set_prompt(text: String) -> void:
	_prompt.text = text
	_prompt.visible = not text.is_empty()


## 瞄准作物时顶部显示水量/施肥/虫害（M2-S2）
func set_crop_info(text: String) -> void:
	_crop_info.text = text
	_crop_info.visible = not text.is_empty()


func show_toast(text: String) -> void:
	_toast.text = text
	_toast.visible = true
	_toast.modulate.a = 1.0
	_toast_timer = 1.5


func _process(delta: float) -> void:
	# 本局计时（自动售货机暂停时 HUD 不 process，计时自然暂停）+ BOSS 血条
	if RunState.run_active:
		RunState.run_time += delta
	_timer_label.text = "用时 %s" % RunState.format_run_time()
	_update_boss_bar()
	# 受击红闪衰减
	if _flash_timer > 0.0:
		_flash_timer = maxf(_flash_timer - delta, 0.0)
		_hit_flash.color.a = clampf(_flash_timer / 0.25, 0.0, 1.0) * 0.35
	elif _hit_flash.color.a != 0.0:
		_hit_flash.color.a = 0.0

	if _toast_timer > 0.0:
		_toast_timer = maxf(_toast_timer - delta, 0.0)
		_toast.modulate.a = clampf(_toast_timer / 0.4, 0.0, 1.0)
		if _toast_timer <= 0.0:
			_toast.visible = false

	# 调试行：M1 用来验证走/冲刺速度是否达到规格（M5 前会移除或改成可选）
	if _player == null:
		_player = get_tree().get_first_node_in_group("player") as CharacterBody3D
	if _player and _debug and _debug.visible:
		# D-023 健壮性：调试行隐藏时不做读取；测试桩玩家缺少 is_sprinting 时按 false 处理，不抛类型转换错误
		var sprinting: bool = _player.get("is_sprinting") == true
		_debug.text = "FPS %d | %s | %.1f m/s" % [
			Engine.get_frames_per_second(),
			"冲刺" if sprinting else "行走",
			_player.velocity.length(),
		]

	# 底部：当前种子 + 库存 + 货币（M3：金币单独放右下角）
	if _seed_info:
		_seed_info.text = RunState.get_seed_info_text()
	if _gold_label:
		_gold_label.text = "金币 %d" % RunState.gold
