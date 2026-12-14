extends Node
## M1 移动回归测试（headless 场景级测试）
##
## 运行：powershell -ExecutionPolicy Bypass -File tools/dev.ps1 check `
##          -Scene res://Tests/m1_movement_test.tscn -Frames 600
##
## 断言（对应 MVP_SPEC §5 与用户试玩反馈后的调参）：
##   - 跳高约 1.2m（容差 ±0.15）
##   - 跳跃滞空时间约 0.64s（重力倍率 2.2 + 下落 1.15；容差 ±0.25，防止回退到"太空步"）
##   - 走速 4.5 m/s、冲刺 7.2 m/s（容差 ±0.25 / ±0.3）
## D-023：Level01 不再含 DialoguePanel（改为 SpeechBubble）；headless 下阿豆气泡不自动冒出（0.75s 阈值后仍隐藏）。
## D-025：Tab 物品栏/交付面板整体删除；Level01 不再实例化 InventoryPanel（节点、组与文件均不存在），
##         其余世界布局/移动手感不变。失败时进程退出码为 1，dev.ps1 check 会判 FAIL。

const LEVEL_SCENE := preload("res://Scenes/World/Level01.tscn")
const SETTLE_FRAMES := 30

var _level: Node3D
var _player: CharacterBody3D
var _frames: int = 0
var _phase: int = 0
var _start_y: float = 0.0
var _peak_y: float = -INF
var _airtime: float = 0.0
var _airborne_seen: bool = false
var _speed_sum: float = 0.0
var _speed_samples: int = 0
var _failed: bool = false


func _ready() -> void:
	_level = LEVEL_SCENE.instantiate()
	add_child(_level)
	_player = _level.get_node("Player")
	# D-023：Level01 用 2D 气泡 SpeechBubble 取代旧 DialoguePanel；阿豆仍在场景中
	_expect_true("Level01 has no DialoguePanel", _level.get_node_or_null("DialoguePanel") == null)
	_expect_true("Level01 has SpeechBubble", _level.get_node_or_null("SpeechBubble") != null)
	_expect_true("Level01 keeps GuideNPC", _level.get_node_or_null("Props/GuideNPC") != null)
	# D-025：无背包/无交付面板 —— Level01 不再有 InventoryPanel 节点/组，旧 UI 文件已删除
	_expect_true("Level01 has no InventoryPanel node", _level.get_node_or_null("InventoryPanel") == null)
	_expect_true("Level01 has no inventory_panel group", get_tree().get_first_node_in_group("inventory_panel") == null)
	_expect_true("InventoryPanel.tscn removed", not FileAccess.file_exists("res://Scenes/UI/InventoryPanel.tscn"))
	_expect_true("InventoryPanel.gd removed", not FileAccess.file_exists("res://Scripts/ui/InventoryPanel.gd"))


func _physics_process(delta: float) -> void:
	_frames += 1
	match _phase:
		0:
			# 等玩家落地稳定
			if _frames >= SETTLE_FRAMES and _player.is_on_floor():
				_start_y = _player.global_position.y
				Input.action_press("jump")
				_phase = 1
				_frames = 0
		1:
			# 跳跃：测量最高点与滞空时间
			if _frames == 1:
				Input.action_release("jump")
			_peak_y = maxf(_peak_y, _player.global_position.y)
			if not _player.is_on_floor():
				_airborne_seen = true
				_airtime += delta
			elif _airborne_seen:
				_check("jump_height", _peak_y - _start_y, 1.2, 0.15)
				_check("jump_airtime", _airtime, 0.64, 0.25)
				_phase = 2
				_frames = 0
		2:
			# 走速：向前移动，采集稳定后的水平速度
			if _frames == 1:
				Input.action_press("move_forward")
			if _frames > 10:
				_speed_sum += Vector2(_player.velocity.x, _player.velocity.z).length()
				_speed_samples += 1
			if _frames >= 40:
				_check("walk_speed", _speed_sum / float(_speed_samples), 4.5, 0.25)
				Input.action_press("sprint")
				_speed_sum = 0.0
				_speed_samples = 0
				_phase = 3
				_frames = 0
		3:
			# 冲刺速度
			if _frames > 10:
				_speed_sum += Vector2(_player.velocity.x, _player.velocity.z).length()
				_speed_samples += 1
			if _frames >= 40:
				_check("sprint_speed", _speed_sum / float(_speed_samples), 7.2, 0.3)
				Input.action_release("move_forward")
				Input.action_release("sprint")
				_finish()


func _check(label: String, actual: float, expected: float, tolerance: float) -> void:
	var ok := absf(actual - expected) <= tolerance
	if not ok:
		_failed = true
	print("[m1_test] %s %s = %.3f (expected %.2f ± %.2f)" % [
		"OK  " if ok else "FAIL",
		label,
		actual,
		expected,
		tolerance,
	])


func _finish() -> void:
	# D-023：headless 测试默认不自动冒泡（已跑过 0.75s 阈值仍不应自动显示）；未按 E 时 guide_met 仍为 false
	if DisplayServer.get_name() == "headless":
		var guide := _level.get_node_or_null("Props/GuideNPC")
		_expect_true("headless: GuideNPC present", guide != null)
		if guide != null:
			_expect_true("headless: bubble not auto-shown", not bool(guide.call("is_bubble_visible")))
			_expect_true("headless: marker visible before first E (unread)", bool(guide.call("is_marker_visible")))
		_expect_true("headless: guide_auto_shown stays false", not RunState.guide_auto_shown)
		_expect_true("headless: guide_met stays false", not RunState.guide_met)
	# 清理：Level01 的 Player 在 _ready 里会捕获鼠标；结束统一恢复暂停/鼠标
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	print("[m1_test] RESULT: " + ("FAIL" if _failed else "PASS"))
	get_tree().quit(1 if _failed else 0)


func _expect_true(label: String, actual: bool) -> void:
	if not actual:
		_failed = true
	print("[m1_test] %s %s" % ["OK  " if actual else "FAIL", label])
