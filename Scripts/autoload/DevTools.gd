extends Node
## 开发工具 Autoload：仅响应命令行用户参数，正常游玩时不做任何事。
##
## 用法（注意：以下参数必须放在引擎参数之后的 `--` 后面）：
##   godot --path . -- --shot=<绝对路径或 res:// 路径> [--shot-frames=60]
##   D-023 截图/调试补充：--tutorial（强制首次自动显示阿豆气泡）、--guide-group=<0..4>（置阶段/解锁标记）、
##   --interact / --interact-count=<n>（触发 E；配合 --guide-group 拍组 1–4 气泡/自动售货机锁定/解锁）。
##   D-024 截图/调试补充：--grant-tools=<id,id>（授予手枪/步枪等工具并选中最后一把新工具，可被 --tool 覆盖）、
##   --grant-seeds=<id>:<n>,...（与 --give-seeds 等价；授予后若当前选中种子无库存则自动选中）；
##   均为截图流程（带 --shot）参数，不影响正常玩法。
##
## 截图会在渲染完成后抓取 viewport 并保存为 PNG，然后退出进程。
## 该脚本位于 autoload，便于任何场景/状态复用，不参与玩法逻辑。

const SHOT_ARG := "--shot="
const SHOT_FRAMES_ARG := "--shot-frames="
const SHOT_CAMERA_ARG := "--shot-camera="
const SHOT_PLAYER_POS_ARG := "--player-pos="
const SHOT_PITCH_ARG := "--pitch="
const SHOT_YAW_ARG := "--yaw="
const GROW_PLOTS_ARG := "--grow-plots="
const SEED_ARG := "--seed="
const TOOL_ARG := "--tool="
const USE_TOOL_ARG := "--use-tool"
const FERTILIZE_ARG := "--fertilize"
const HARVEST_ARG := "--harvest"
const CORES_ARG := "--cores="
## D-019 仅测试/截图用：发种子（如 --give-seeds=carrot:3,pumpkin:2）与发强化核心（--elite-cores=1）
const GIVE_SEEDS_ARG := "--give-seeds="
## D-024 仅测试/截图用：--grant-seeds 是 --give-seeds 的别名（HUD 截图用）；--grant-tools 授予并选中工具
const GRANT_SEEDS_ARG := "--grant-seeds="
const GRANT_TOOLS_ARG := "--grant-tools="
const ELITE_CORES_ARG := "--elite-cores="
const BOSS_SEED_ARG := "--boss-seed"
const RITUAL_ARG := "--ritual"
const BOSS_TELEGRAPH_ARG := "--boss-telegraph="
const BOSS_PHASE2_ARG := "--boss-phase2"
const RESULT_ARG := "--result"
const FAILURE_ARG := "--failure"
const INTERACT_ARG := "--interact"
## D-023 调试/截图：--interact-count=<n> 连续触发 n 次 E（如组 4 两次 E：最后一句 → 通关结算；隐含 --interact）
const INTERACT_COUNT_ARG := "--interact-count="
## D-021/D-023：--tutorial 强制首次自动显示阿豆气泡（配合 --shot 拍气泡截图；平时自动显示、截图默认跳过）
const TUTORIAL_ARG := "--tutorial"
## D-023 仅调试/截图用：--guide-group=<0..4> 置对应累积阶段/解锁标记（不自动冒泡；配合 --interact 拍气泡/自动售货机状态）
const GUIDE_GROUP_ARG := "--guide-group="
const DEFAULT_CAPTURE_FRAME := 60

var _shot_path: String = ""
var _shot_camera_path: String = ""
var _player_pos: Vector3 = Vector3.ZERO
var _has_player_pos: bool = false
var _auto_interact: bool = false
var _interact_count: int = 0
var _auto_use_tool: bool = false
var _auto_fertilize: bool = false
var _auto_harvest: bool = false
var _demo_cores: int = 0
var _give_seeds: Dictionary = {}
## D-024：--grant-tools 授予的工具 id 列表（按输入顺序；只接受 RunState.TOOL_SLOTS 内的工具）
var _grant_tools: Array[String] = []
var _elite_cores: int = 0
var _give_boss_seed: bool = false
var _auto_ritual: bool = false
var _boss_telegraph: String = ""
var _force_boss_phase2: bool = false
var _force_tutorial: bool = false
var _guide_group: int = -1
var _show_result: bool = false
var _show_failure: bool = false
var _seed_id: String = ""
var _tool_id: String = ""
var _shot_pitch_deg: float = 0.0
var _has_shot_pitch: bool = false
var _shot_yaw_deg: float = 0.0
var _has_shot_yaw: bool = false
var _pose_player: Node3D = null
var _grow_plots_seconds: float = 0.0
var _capture_frame: int = DEFAULT_CAPTURE_FRAME
var _frame_count: int = 0


## D-023：--tutorial 强制首次自动显示阿豆气泡（配合 --shot 截图；普通运行本来就会自动显示）
func is_tutorial_forced() -> bool:
	return _force_tutorial


## D-023：截图自动化（存在 --shot 且未 --tutorial）→ GuideNPC 跳过自动冒泡，旧截图流程不被挡住
func is_tutorial_suppressed() -> bool:
	return not _shot_path.is_empty() and not _force_tutorial


func _ready() -> void:
	# 自动售货机/物品栏/结算面板会暂停游戏，截图/自动化时必须继续处理
	process_mode = Node.PROCESS_MODE_ALWAYS
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with(SHOT_ARG):
			_shot_path = arg.substr(SHOT_ARG.length())
		elif arg.begins_with(SHOT_FRAMES_ARG):
			_capture_frame = maxi(arg.substr(SHOT_FRAMES_ARG.length()).to_int(), 2)
		elif arg.begins_with(SHOT_CAMERA_ARG):
			_shot_camera_path = arg.substr(SHOT_CAMERA_ARG.length())
		elif arg.begins_with(SHOT_PLAYER_POS_ARG):
			var parts := arg.substr(SHOT_PLAYER_POS_ARG.length()).split(",")
			if parts.size() == 3:
				_player_pos = Vector3(parts[0].to_float(), parts[1].to_float(), parts[2].to_float())
				_has_player_pos = true
		elif arg.begins_with(SHOT_PITCH_ARG):
			_shot_pitch_deg = arg.substr(SHOT_PITCH_ARG.length()).to_float()
			_has_shot_pitch = true
		elif arg.begins_with(SHOT_YAW_ARG):
			_shot_yaw_deg = arg.substr(SHOT_YAW_ARG.length()).to_float()
			_has_shot_yaw = true
		elif arg == INTERACT_ARG:
			_auto_interact = true
		elif arg.begins_with(INTERACT_COUNT_ARG):
			_interact_count = clampi(arg.substr(INTERACT_COUNT_ARG.length()).to_int(), 1, 10)
			_auto_interact = true
		elif arg == USE_TOOL_ARG:
			_auto_use_tool = true
		elif arg == FERTILIZE_ARG:
			_auto_fertilize = true
		elif arg == HARVEST_ARG:
			_auto_harvest = true
		elif arg.begins_with(CORES_ARG):
			_demo_cores = arg.substr(CORES_ARG.length()).to_int()
		elif arg.begins_with(GIVE_SEEDS_ARG) or arg.begins_with(GRANT_SEEDS_ARG):
			# D-024：--grant-seeds 是 --give-seeds 的别名（同一份种子授予逻辑）
			var seeds_raw := arg.substr(GIVE_SEEDS_ARG.length()) if arg.begins_with(GIVE_SEEDS_ARG) else arg.substr(GRANT_SEEDS_ARG.length())
			for part in seeds_raw.split(","):
				var pair := part.split(":")
				if pair.size() == 2 and not pair[0].is_empty():
					_give_seeds[pair[0]] = int(_give_seeds.get(pair[0], 0)) + pair[1].to_int()
		elif arg.begins_with(GRANT_TOOLS_ARG):
			for raw_tool in arg.substr(GRANT_TOOLS_ARG.length()).split(","):
				var tool_id := raw_tool.strip_edges()
				if not tool_id.is_empty() and RunState.TOOL_SLOTS.has(tool_id) and not _grant_tools.has(tool_id):
					_grant_tools.append(tool_id)
		elif arg.begins_with(ELITE_CORES_ARG):
			_elite_cores = maxi(arg.substr(ELITE_CORES_ARG.length()).to_int(), 0)
		elif arg == BOSS_SEED_ARG:
			_give_boss_seed = true
		elif arg == RITUAL_ARG:
			_auto_ritual = true
		elif arg.begins_with(BOSS_TELEGRAPH_ARG):
			_boss_telegraph = arg.substr(BOSS_TELEGRAPH_ARG.length())
		elif arg == BOSS_PHASE2_ARG:
			_force_boss_phase2 = true
		elif arg == RESULT_ARG:
			_show_result = true
		elif arg == FAILURE_ARG:
			_show_failure = true
		elif arg == TUTORIAL_ARG:
			_force_tutorial = true
		elif arg.begins_with(GUIDE_GROUP_ARG):
			_guide_group = clampi(arg.substr(GUIDE_GROUP_ARG.length()).to_int(), -1, 4)
		elif arg.begins_with(SEED_ARG):
			_seed_id = arg.substr(SEED_ARG.length())
		elif arg.begins_with(TOOL_ARG):
			_tool_id = arg.substr(TOOL_ARG.length())
		elif arg.begins_with(GROW_PLOTS_ARG):
			_grow_plots_seconds = arg.substr(GROW_PLOTS_ARG.length()).to_float()
	if _shot_path.is_empty():
		# 未请求截图：保持零开销、零副作用
		set_process(false)
		return
	if not _shot_camera_path.is_empty() or _has_player_pos or _has_shot_pitch or _has_shot_yaw or not _seed_id.is_empty() or not _tool_id.is_empty() or _demo_cores > 0 or not _give_seeds.is_empty() or not _grant_tools.is_empty() or _elite_cores > 0 or _give_boss_seed or _guide_group >= 0:
		# 等主场景加载完后应用截图/调试用的覆盖（不影响正常游玩）
		call_deferred("_apply_dev_overrides")
	print("[dev_tools] screenshot requested: %s (frame %d)" % [_shot_path, _capture_frame])


func _apply_dev_overrides() -> void:
	var scene := get_tree().current_scene
	if scene == null:
		push_error("[dev_tools] no current scene, cannot apply dev overrides")
		return
	if not _shot_camera_path.is_empty():
		var camera := scene.get_node_or_null(_shot_camera_path) as Camera3D
		if camera == null:
			push_error("[dev_tools] shot camera not found: " + _shot_camera_path)
		else:
			camera.make_current()
			print("[dev_tools] shot camera switched: " + _shot_camera_path)
	if _has_player_pos:
		var player := get_tree().get_first_node_in_group("player") as Node3D
		if player == null:
			push_error("[dev_tools] player node not found for --player-pos")
		else:
			player.global_position = _player_pos
			print("[dev_tools] player teleported for screenshot: " + str(_player_pos))
	if _has_shot_pitch:
		var pitch_player := get_tree().get_first_node_in_group("player")
		if pitch_player:
			var head := pitch_player.get_node_or_null("Head") as Node3D
			if head:
				head.rotation.x = deg_to_rad(_shot_pitch_deg)
				print("[dev_tools] player pitch set: %.1f deg" % _shot_pitch_deg)
	for seed_id in _give_seeds.keys():
		var grant := int(_give_seeds[seed_id])
		RunState.seed_stock[seed_id] = RunState.seed_count(seed_id) + grant
		print("[dev_tools] seeds granted: %s x%d" % [seed_id, grant])
	if not _give_seeds.is_empty():
		# D-024：授予后若当前选中种子无库存（如只发了南瓜种子），自动选中 Q 循环内第一种有库存的种子
		if RunState.seed_count(RunState.selected_seed_id) <= 0:
			for candidate in RunState.SEED_ORDER:
				if RunState.seed_count(candidate) > 0:
					RunState.selected_seed_id = candidate
					break
		RunState.seed_changed.emit()
	if not _grant_tools.is_empty():
		# D-024：授予工具；自动选中最后一把新获得的工具（若有 --tool 会在下面覆盖）
		var newly_granted: Array[String] = []
		for tool_id in _grant_tools:
			if not RunState.owned_tools.has(tool_id):
				RunState.owned_tools.append(tool_id)
				newly_granted.append(tool_id)
		if not newly_granted.is_empty():
			RunState.current_tool_id = newly_granted[newly_granted.size() - 1]
			RunState.tools_changed.emit()
		print("[dev_tools] tools granted: %s (current=%s)" % [",".join(_grant_tools), RunState.current_tool_id])
	if _elite_cores > 0:
		for index in range(_elite_cores):
			RunState.add_elite_core(450)
		print("[dev_tools] elite cores added: %d" % _elite_cores)
	if not _seed_id.is_empty():
		var seed_ok := RunState.select_seed(_seed_id)
		print("[dev_tools] seed selected: %s (%s)" % [_seed_id, "ok" if seed_ok else "no stock"])
	if not _tool_id.is_empty():
		var tool_ok := RunState.select_tool_by_id(_tool_id)
		print("[dev_tools] tool selected: %s (%s)" % [_tool_id, "ok" if tool_ok else "not owned"])
	if _demo_cores > 0:
		for index in range(_demo_cores):
			RunState.add_core(150)
		print("[dev_tools] demo cores added: %d" % _demo_cores)
	if _give_boss_seed:
		RunState.seed_stock["boss"] = RunState.seed_count("boss") + 1
		# D-023：调试授予霸主种子时顺带置强化核心已获得标记 → 解锁霸主种子
		RunState.guide_elite_core_obtained = true
		# D-024：霸主种子不显示在 HUD 种子栏；仍 emit seed_changed 保持一致（HUD 只认胡萝卜/南瓜）
		RunState.seed_changed.emit()
		print("[dev_tools] boss seed granted (boss_seed unlocked)")
	if _guide_group >= 0:
		_apply_guide_group(_guide_group)


## D-023 调试/截图：置阶段累积标记（0 无；1 卖过蘑菇；2 基础核心；3 强化核心；4 击败 BOSS）
func _apply_guide_group(group: int) -> void:
	if group >= 1:
		RunState.guide_mushroom_delivered = true
	if group >= 2:
		RunState.guide_base_core_obtained = true
	if group >= 3:
		RunState.guide_elite_core_obtained = true
	if group >= 4:
		RunState.boss_defeated = true
		RunState.run_active = false
	print("[dev_tools] guide group debug set: %d (current=%d)" % [group, RunState.get_guide_group()])


## 截图时每帧强制机位姿态：避免鼠标捕获/引擎启动事件把视角转走
func _enforce_shot_pose() -> void:
	if _pose_player == null and _frame_count > 3:
		_pose_player = get_tree().get_first_node_in_group("player") as Node3D
	if _pose_player == null:
		return
	# 截图期间释放鼠标，避免窗口抢鼠标导致视角漂移
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if _has_shot_pitch:
		var head := _pose_player.get_node_or_null("Head") as Node3D
		if head:
			head.rotation.x = deg_to_rad(_shot_pitch_deg)
	if _has_shot_yaw:
		_pose_player.rotation.y = deg_to_rad(_shot_yaw_deg)


func _process(_delta: float) -> void:
	_frame_count += 1
	if _has_shot_pitch or _has_shot_yaw:
		_enforce_shot_pose()
	# 自动交互（仅截图/自动化用）：等玩家靠近对象后触发一次 E
	if _auto_interact and _frame_count == 10:
		_auto_interact = false
		var player := get_tree().get_first_node_in_group("player")
		if player:
			var interaction := player.get_node_or_null("Interaction")
			if interaction and interaction.has_method("try_interact"):
				var times := maxi(_interact_count, 1)
				for _index in range(times):
					if get_tree().paused:
						break
					interaction.call("try_interact")
				print("[dev_tools] auto interact triggered x%d" % times)
	if _grow_plots_seconds > 0.0 and _frame_count == 12:
		# 快进所有地块作物（截图验收各生长阶段用）
		var seconds := _grow_plots_seconds
		_grow_plots_seconds = 0.0
		for plot in get_tree().get_nodes_in_group("plots"):
			if plot.has_method("debug_advance"):
				plot.call("debug_advance", seconds)
		print("[dev_tools] plots advanced: %.1fs" % seconds)
	if _auto_ritual and _frame_count == 12:
		# 自动完成 boss 养育仪式并快进到破土（截图验收用；D-019 仪式第 3 步需 1 个强化核心）
		_auto_ritual = false
		if RunState.elite_core_count() <= 0:
			RunState.add_elite_core(450)
			print("[dev_tools] auto ritual: elite core granted")
		for plot in get_tree().get_nodes_in_group("plots"):
			if plot.has_method("debug_advance_ritual"):
				plot.call("interact", null)
				plot.call("water_crop")
				plot.call("fertilize_crop")
				plot.call("interact", null)
				plot.call("debug_advance_ritual", 5.1)
				print("[dev_tools] boss ritual auto-completed")
	if (_boss_telegraph != "" or _force_boss_phase2) and _frame_count == 16:
		# 截图用：显示 boss 招式预警 / 强制二阶段
		for node in get_tree().get_nodes_in_group("boss"):
			if _boss_telegraph != "" and node.has_method("debug_show_telegraph"):
				node.call("debug_show_telegraph", _boss_telegraph)
				print("[dev_tools] boss telegraph shown: " + _boss_telegraph)
			if _force_boss_phase2 and node.has_method("debug_enter_phase_two"):
				node.call("debug_enter_phase_two")
				print("[dev_tools] boss forced to phase two")
		_boss_telegraph = ""
		_force_boss_phase2 = false
	if _show_result and _frame_count == 18:
		# 截图用：显示通关结算面板（示例用时 02:03）
		_show_result = false
		RunState.run_time = 123.0
		var panel := get_tree().get_first_node_in_group("result_panel")
		if panel and panel.has_method("open"):
			panel.call("open")
			print("[dev_tools] result panel opened")
	if _show_failure and _frame_count == 18:
		# 截图用：显示失败结算面板（示例用时 02:03）
		_show_failure = false
		RunState.run_time = 123.0
		var fail_panel := get_tree().get_first_node_in_group("result_panel")
		if fail_panel and fail_panel.has_method("open_failure"):
			fail_panel.call("open_failure")
			print("[dev_tools] failure panel opened")
	if _auto_use_tool and _frame_count == 14:
		_auto_use_tool = false
		var tool_player := get_tree().get_first_node_in_group("player")
		if tool_player:
			var tool_node := tool_player.get_node_or_null("PlayerTool")
			if tool_node and tool_node.has_method("debug_use_tool"):
				tool_node.call("debug_use_tool")
				print("[dev_tools] auto tool use triggered")
	if _auto_fertilize and _frame_count == 16:
		# 自动施肥（截图验收用）
		_auto_fertilize = false
		var fert_player := get_tree().get_first_node_in_group("player")
		if fert_player:
			var fert_node := fert_player.get_node_or_null("PlayerTool")
			if fert_node and fert_node.has_method("debug_fertilize"):
				fert_node.call("debug_fertilize")
				print("[dev_tools] auto fertilize triggered")
	if _auto_harvest and _frame_count == 18:
		# 自动再按一次 E（提前收割/查看怪物，截图验收用）
		_auto_harvest = false
		var harvest_player := get_tree().get_first_node_in_group("player")
		if harvest_player:
			var interaction := harvest_player.get_node_or_null("Interaction")
			if interaction and interaction.has_method("try_interact"):
				interaction.call("try_interact")
				print("[dev_tools] auto harvest interact triggered")
	if _frame_count < _capture_frame:
		return
	set_process(false)
	_capture()


func _capture() -> void:
	# 等待当前帧完整绘制后再读 viewport，否则拿到的是空/上一帧纹理
	await RenderingServer.frame_post_draw
	var image: Image = get_viewport().get_texture().get_image()
	if image == null:
		push_error("[dev_tools] viewport image is null; cannot save screenshot")
		get_tree().quit(1)
		return
	var target := _global_path(_shot_path)
	var dir_error := DirAccess.make_dir_recursive_absolute(target.get_base_dir())
	if dir_error != OK and dir_error != ERR_ALREADY_EXISTS:
		push_error("[dev_tools] cannot create screenshot dir: %s (error %d)" % [target.get_base_dir(), dir_error])
		get_tree().quit(1)
		return
	var save_error := image.save_png(target)
	if save_error != OK:
		push_error("[dev_tools] failed to save screenshot: %s (error %d)" % [target, save_error])
		get_tree().quit(1)
		return
	print("[dev_tools] screenshot saved: %s (%dx%d)" % [target, image.get_width(), image.get_height()])
	await _quit_clean(0)


## 退出前停掉音效并等一小段真实时间，避免 AudioStream 播放对象泄漏告警（截图偶发）
func _quit_clean(code: int) -> void:
	var sfx := get_node_or_null("/root/Sfx")
	if sfx and sfx.has_method("stop_all"):
		sfx.call("stop_all")
	await get_tree().process_frame
	await get_tree().create_timer(0.15).timeout
	get_tree().quit(code)


func _global_path(path: String) -> String:
	if path.begins_with("res://") or path.begins_with("user://"):
		return ProjectSettings.globalize_path(path)
	return path
