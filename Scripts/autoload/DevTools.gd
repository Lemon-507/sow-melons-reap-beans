extends Node
## 开发工具 Autoload：仅响应命令行用户参数，正常游玩时不做任何事。
##
## 用法（注意：以下参数必须放在引擎参数之后的 `--` 后面）：
##   godot --path . -- --shot=<绝对路径或 res:// 路径> [--shot-frames=60]
##   D-023 截图/调试补充：--tutorial（强制首次自动显示阿豆气泡）、--guide-group=<0..4>（置阶段/解锁标记）、
##   --interact / --interact-count=<n>（触发 E；配合 --guide-group 拍组 1–4 气泡/自动售货机锁定/解锁）。
##   D-024 截图/调试补充：--grant-tools=<id,id>（逐件授予工具/武器）、--grant-seeds=<id>:<n>,...（与 --give-seeds 等价）。
##   D-025/D-026 截图/调试补充（5 格实体物品栏；以下全部仅带 --shot 生效，无 --shot 零副作用）：
##     --grant-items=<item_id[=value],...>  授予任意 15 种 item_id（含 D-026 的 boss_core 霸主核心）；
##                                          value 省略用 RunState 调试默认值（mushroom 20 / carrot 45 / pumpkin 82 /
##                                          base_core 150 / elite_core 450；boss_core 无敌方默认，保存 value=-1）；
##                                          未知项/超 5 格忽略并打印 WARNING，不 push_error、不中断；
##     --select-slot=<1..5>                 选中任意槽（含空槽）；在全部授权与 --seed/--tool 之后最后应用；
##     --drop-item / --deliver-item         第 20 / 16 帧调 PlayerTool.debug_drop_item() / debug_deliver()；
##                                          --deliver-item 选中 boss_core 且在阿豆旁时走新通关流程（直接结算）；
##     --grant-tools / --give-seeds / --grant-seeds / --seed / --tool / --cores / --elite-cores /
##     --boss-seed / --ritual               全部按 5 格物品栏新流程执行；每成功入栏自动选中该槽；
##     --use-tool                           第 14 帧使用当前选中物品（语义随 D-025 变更：选中肥料后按左键即施肥，
##                                          不再有独立的施肥参数）。
##   D-029 菜单外壳/截图补充（仍仅带 --shot 生效）：
##     --keep-menu                          保持 MainMenu 为当前场景，不旁路、不应用开发覆盖；帧计数/截图照常；
##     --open-menu=<pause|settings|controls|credits>
##                                          Level01 帧计数第 8 帧打开 PauseMenu（若未打开）及对应子面板。
##   D-030 Boss 招式重做（仅 --shot 生效；第 16 帧）：
##     --boss-telegraph=<charge|spikes|spores|quake>
##                                          显示对应招式预警（spikes=表面红圈 / quake=全地面红区 + 屏幕中间字幕；
##                                          slam 已删除，未知值只 WARNING 跳过）；
##     --boss-phase2                        调 Boss.debug_enter_phase_two() 走 D-030 转阶段路径
##                                          （SHIFT 1.0s / 召唤 2 只强化萝卜怪 / 重置招式表 / 新 toast）。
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
const HARVEST_ARG := "--harvest"
const CORES_ARG := "--cores="
## D-019 仅测试/截图用：发种子（如 --give-seeds=carrot:3,pumpkin:2）与发强化核心（--elite-cores=1）
const GIVE_SEEDS_ARG := "--give-seeds="
## D-024 仅测试/截图用：--grant-seeds 是 --give-seeds 的别名；--grant-tools 逐件授予工具/武器
const GRANT_SEEDS_ARG := "--grant-seeds="
const GRANT_TOOLS_ARG := "--grant-tools="
const ELITE_CORES_ARG := "--elite-cores="
const BOSS_SEED_ARG := "--boss-seed"
const RITUAL_ARG := "--ritual"
## D-025：按 item_id 授予任意物品（如 --grant-items=pistol,carrot_seed / mushroom=30）
const GRANT_ITEMS_ARG := "--grant-items="
## D-025：选中物品栏槽位 1..5（空槽也可选；在所有授权与 --seed/--tool 之后最后应用）
const SELECT_SLOT_ARG := "--select-slot="
## D-025：第 20 帧丢弃当前选中物品 / 第 16 帧向阿豆交付当前选中物品
const DROP_ITEM_ARG := "--drop-item"
const DELIVER_ITEM_ARG := "--deliver-item"
const BOSS_TELEGRAPH_ARG := "--boss-telegraph="
const BOSS_PHASE2_ARG := "--boss-phase2"
## D-030：--boss-telegraph 支持的招式 kind（旧 slam 已删除；未知值只 WARNING 跳过）
const BOSS_TELEGRAPH_VALUES: Array[String] = ["charge", "spikes", "spores", "quake"]
const RESULT_ARG := "--result"
const FAILURE_ARG := "--failure"
const INTERACT_ARG := "--interact"
## D-023/D-026 调试/截图：--interact-count=<n> 连续触发 n 次 E（隐含 --interact）。
## D-026 起组 4 交付前 E 只显示/轮播最后一句、不打开结算；通关结算需拾取/授予 boss_core 后在阿豆旁 --deliver-item。
const INTERACT_COUNT_ARG := "--interact-count="
## D-021/D-023：--tutorial 强制首次自动显示阿豆气泡（配合 --shot 拍气泡截图；平时自动显示、截图默认跳过）
const TUTORIAL_ARG := "--tutorial"
## D-023 仅调试/截图用：--guide-group=<0..4> 置对应累积阶段/解锁标记（不自动冒泡；配合 --interact 拍气泡/自动售货机状态）。
## D-026：--guide-group=4 只置 boss_defeated/run_active=false 等标记，不生成霸主核心、不自动结算；--result 仍可直开结算。
const GUIDE_GROUP_ARG := "--guide-group="
## D-029：仅 --shot 生效——保持主菜单（不旁路、不应用覆盖）与第 8 帧打开暂停菜单/子面板。
const KEEP_MENU_ARG := "--keep-menu"
const OPEN_MENU_ARG := "--open-menu="
const OPEN_MENU_VALUES: Array[String] = ["pause", "settings", "controls", "credits"]
const DEFAULT_CAPTURE_FRAME := 60
## --cores / --elite-cores 请求数量的安全上限（物品栏只有 5 格，避免异常大数空转）
const MAX_GRANT_COUNT := 99

var _shot_path: String = ""
var _shot_camera_path: String = ""
var _player_pos: Vector3 = Vector3.ZERO
var _has_player_pos: bool = false
var _auto_interact: bool = false
var _interact_count: int = 0
var _auto_use_tool: bool = false
var _auto_drop_item: bool = false
var _auto_deliver_item: bool = false
var _auto_harvest: bool = false
var _demo_cores: int = 0
## --give-seeds / --grant-seeds：完整 item_id（carrot_seed/pumpkin_seed/boss_seed）→ 数量（兼容字段）
var _give_seeds: Dictionary = {}
## --grant-tools：按输入顺序记录工具/武器 id（只接受 RunState.TOOL_ITEM_IDS；不 dedup）
var _grant_tools: Array[String] = []
## --grant-items：按输入顺序记录 {item_id, value, bad_value}（value=-1 表示用 RunState 调试默认值）；
## 用无类型 Array 以兼容测试直接注入 "item_id" 字符串或 {item_id, value} 字典
var _grant_items: Array = []
## D-025：全部“授权类”参数（--grant-items/--grant-tools/--give-seeds/--grant-seeds/--cores/--elite-cores/
## --boss-seed）展开后的逐件入栏队列，严格保持 CLI 参数出现顺序；每成功 add 后自动选中该槽。
var _grant_ops: Array[Dictionary] = []
## --select-slot：原始 1..5（0 = 未指定）；应用为 RunState.select_slot(_select_slot - 1)
var _select_slot: int = 0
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
var _keep_menu: bool = false
var _open_menu: String = ""
## 启动时存在开发覆盖但主场景可能是 MainMenu：等 Level01 成为当前场景并 ready 后再应用。
var _pending_overrides: bool = false


## D-023：--tutorial 强制首次自动显示阿豆气泡（配合 --shot 截图；普通运行本来就会自动显示）
func is_tutorial_forced() -> bool:
	return _force_tutorial


## D-023：截图自动化（存在 --shot 且未 --tutorial）→ GuideNPC 跳过自动冒泡，旧截图流程不被挡住
func is_tutorial_suppressed() -> bool:
	return not _shot_path.is_empty() and not _force_tutorial


## D-029：是否处于 --shot 模式（只读查询；MainMenu 旁路与测试使用）。
func is_shot_mode() -> bool:
	return not _shot_path.is_empty()


## D-029：--shot 且未传 --keep-menu 时，允许主菜单自动旁路到 Level01；否则保留菜单。
func should_skip_menu() -> bool:
	return is_shot_mode() and not _keep_menu


func _ready() -> void:
	# 自动售货机/结算面板会暂停游戏，截图/自动化时必须继续处理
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
		elif arg == HARVEST_ARG:
			_auto_harvest = true
		elif arg == DROP_ITEM_ARG:
			_auto_drop_item = true
		elif arg == DELIVER_ITEM_ARG:
			_auto_deliver_item = true
		elif arg.begins_with(CORES_ARG):
			_demo_cores = clampi(arg.substr(CORES_ARG.length()).to_int(), 0, MAX_GRANT_COUNT)
			_append_grant_ops("core", "base_core", 150, _demo_cores)
		elif arg.begins_with(GIVE_SEEDS_ARG) or arg.begins_with(GRANT_SEEDS_ARG):
			# D-025：--grant-seeds 是 --give-seeds 的别名；carrot/pumpkin/boss → *_seed 物品逐件入栏
			var seeds_raw := arg.substr(GIVE_SEEDS_ARG.length()) if arg.begins_with(GIVE_SEEDS_ARG) else arg.substr(GRANT_SEEDS_ARG.length())
			for part in seeds_raw.split(","):
				var pair := part.strip_edges().split(":")
				if pair.size() != 2:
					continue
				var seed_key := _normalize_seed_item_id(pair[0])
				if seed_key.is_empty():
					continue
				var count := clampi(pair[1].strip_edges().to_int(), 0, MAX_GRANT_COUNT)
				if count <= 0:
					continue
				_give_seeds[seed_key] = int(_give_seeds.get(seed_key, 0)) + count
				_append_grant_ops("seed", seed_key, -1, count)
		elif arg.begins_with(GRANT_TOOLS_ARG):
			# D-025：按输入逐件 add（不 dedup；接受 RunState.TOOL_ITEM_IDS 的 4 种）；未知 id 在应用阶段 WARNING 忽略
			for raw_tool in arg.substr(GRANT_TOOLS_ARG.length()).split(","):
				var tool_id := raw_tool.strip_edges()
				if tool_id.is_empty():
					continue
				_grant_tools.append(tool_id)
				_grant_ops.append({"kind": "tool", "item_id": tool_id, "value": -1, "bad_value": false})
		elif arg.begins_with(GRANT_ITEMS_ARG):
			_parse_grant_items(arg.substr(GRANT_ITEMS_ARG.length()))
		elif arg.begins_with(ELITE_CORES_ARG):
			_elite_cores = clampi(arg.substr(ELITE_CORES_ARG.length()).to_int(), 0, MAX_GRANT_COUNT)
			_append_grant_ops("elite_core", "elite_core", 450, _elite_cores)
		elif arg == BOSS_SEED_ARG:
			_give_boss_seed = true
			_grant_ops.append({"kind": "boss_seed", "item_id": "boss_seed", "value": -1, "bad_value": false})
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
		elif arg.begins_with(SELECT_SLOT_ARG):
			_select_slot = arg.substr(SELECT_SLOT_ARG.length()).to_int()
		elif arg == KEEP_MENU_ARG:
			_keep_menu = true
		elif arg.begins_with(OPEN_MENU_ARG):
			_open_menu = arg.substr(OPEN_MENU_ARG.length()).strip_edges()
	if _shot_path.is_empty():
		# 未请求截图：保持零开销、零副作用（不应用覆盖、不触发帧动作、不打印 WARNING）
		set_process(false)
		return
	if not _open_menu.is_empty() and not OPEN_MENU_VALUES.has(_open_menu):
		_dev_warn("--open-menu: unknown panel '%s' (expected pause|settings|controls|credits); skipped" % _open_menu)
		_open_menu = ""
	if not _boss_telegraph.is_empty() and not BOSS_TELEGRAPH_VALUES.has(_boss_telegraph):
		_dev_warn("--boss-telegraph: unknown kind '%s' (expected charge|spikes|spores|quake); skipped" % _boss_telegraph)
		_boss_telegraph = ""
	if not _keep_menu and _has_dev_overrides():
		# 等主场景加载完后应用截图/调试用的覆盖；若当前场景是 MainMenu 则等 Level01 ready（D-029）
		_pending_overrides = true
		call_deferred("_try_apply_pending_overrides")
	print("[dev_tools] screenshot requested: %s (frame %d)" % [_shot_path, _capture_frame])


## D-029：是否存在需要延迟到游戏场景应用的开发覆盖（与旧 _ready 条件保持一致）。
func _has_dev_overrides() -> bool:
	return not _shot_camera_path.is_empty() or _has_player_pos or _has_shot_pitch or _has_shot_yaw or not _seed_id.is_empty() or not _tool_id.is_empty() or _demo_cores > 0 or not _give_seeds.is_empty() or not _grant_tools.is_empty() or not _grant_items.is_empty() or _elite_cores > 0 or _give_boss_seed or _guide_group >= 0 or _select_slot > 0 or not _grant_ops.is_empty()


## D-029：主菜单等待期间不应用覆盖/不打印覆盖相关 ERROR；Level01 成为当前场景并 ready 后再应用。
func _try_apply_pending_overrides() -> void:
	if not _pending_overrides:
		return
	if _keep_menu:
		_pending_overrides = false
		return
	var scene := get_tree().current_scene
	if scene == null or not scene.is_node_ready() or scene.is_in_group("main_menu"):
		return
	_pending_overrides = false
	_apply_dev_overrides()


## 追加 n 件相同物品的授权操作（保持 CLI 顺序；n ≤ 0 不追加）
func _append_grant_ops(kind: String, item_id: String, value: int, count: int) -> void:
	for _index in range(maxi(count, 0)):
		_grant_ops.append({"kind": kind, "item_id": item_id, "value": value, "bad_value": false})


## 解析 --grant-items=<item_id[=value],...>；只拆分不校验（校验/警告在应用阶段，保证无 --shot 时零副作用）
func _parse_grant_items(raw_list: String) -> void:
	for raw_entry in raw_list.split(","):
		var entry := _parse_item_grant_entry(raw_entry)
		if entry.is_empty():
			continue
		_grant_items.append(entry)
		_grant_ops.append({
			"kind": "item",
			"item_id": entry["item_id"],
			"value": entry["value"],
			"bad_value": entry["bad_value"],
		})


func _parse_item_grant_entry(raw_entry: String) -> Dictionary:
	var text := raw_entry.strip_edges()
	if text.is_empty():
		return {}
	var pair := text.split("=", true, 1)
	var item_id := pair[0].strip_edges()
	if item_id.is_empty():
		return {}
	var value := -1
	var bad_value := false
	if pair.size() == 2:
		var value_text := pair[1].strip_edges()
		if value_text.is_valid_int():
			value = value_text.to_int()
		elif not value_text.is_empty():
			bad_value = true
	return {"item_id": item_id, "value": value, "bad_value": bad_value}


## 种子短名（carrot/pumpkin/boss）→ 完整 item_id；完整 item_id 原样返回；空串保持空
func _normalize_seed_item_id(raw: String) -> String:
	var key := raw.strip_edges()
	match key:
		"carrot":
			return "carrot_seed"
		"pumpkin":
			return "pumpkin_seed"
		"boss":
			return "boss_seed"
	return key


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
	# D-025 执行顺序：全部授权类参数（CLI 顺序）→ --seed → --tool → --select-slot（最后）→ --guide-group
	_apply_grants()
	if not _seed_id.is_empty():
		_apply_seed_selection(_seed_id)
	if not _tool_id.is_empty():
		_apply_tool_selection(_tool_id)
	if _select_slot > 0:
		_apply_select_slot(_select_slot)
	if _guide_group >= 0:
		_apply_guide_group(_guide_group)


## 应用全部授权。优先用解析期收集的 _grant_ops（严格 CLI 顺序）；若为空（测试直接改字段），
## 则从兼容字段按固定顺序派生，便于测试逐字段注入后调用 _apply_dev_overrides()。
func _apply_grants() -> void:
	var ops := _collect_grant_ops()
	for op in ops:
		_apply_grant_op(op)


func _collect_grant_ops() -> Array[Dictionary]:
	if not _grant_ops.is_empty():
		return _grant_ops
	var ops: Array[Dictionary] = []
	for entry in _grant_items:
		if entry is Dictionary:
			ops.append({
				"kind": "item",
				"item_id": str(entry.get("item_id", "")),
				"value": int(entry.get("value", -1)),
				"bad_value": bool(entry.get("bad_value", false)),
			})
		elif entry is String:
			ops.append({"kind": "item", "item_id": entry, "value": -1, "bad_value": false})
	for raw_seed in _give_seeds.keys():
		var seed_id := _normalize_seed_item_id(str(raw_seed))
		var count := clampi(int(_give_seeds[raw_seed]), 0, MAX_GRANT_COUNT)
		for _index in range(count):
			ops.append({"kind": "seed", "item_id": seed_id, "value": -1, "bad_value": false})
	for tool_id in _grant_tools:
		ops.append({"kind": "tool", "item_id": tool_id, "value": -1, "bad_value": false})
	for _index in range(clampi(_elite_cores, 0, MAX_GRANT_COUNT)):
		ops.append({"kind": "elite_core", "item_id": "elite_core", "value": 450, "bad_value": false})
	for _index in range(clampi(_demo_cores, 0, MAX_GRANT_COUNT)):
		ops.append({"kind": "core", "item_id": "base_core", "value": 150, "bad_value": false})
	if _give_boss_seed:
		ops.append({"kind": "boss_seed", "item_id": "boss_seed", "value": -1, "bad_value": false})
	return ops


## 执行一件授权：校验来源允许的 item_id → RunState.add_item → 成功即自动选中该槽；
## 未知 item / 栏满 / value 非整数只 WARNING（不 push_error、不中断后续授权）。
func _apply_grant_op(op: Dictionary) -> void:
	var kind := str(op.get("kind", "item"))
	var item_id := str(op.get("item_id", ""))
	var value := int(op.get("value", -1))
	match kind:
		"item":
			if not RunState.ITEM_NAMES.has(item_id):
				_dev_warn("--grant-items: unknown item '%s' ignored" % item_id)
				return
			if bool(op.get("bad_value", false)):
				_dev_warn("--grant-items: invalid value for '%s' ignored (using default)" % item_id)
				value = -1
		"tool":
			if not RunState.TOOL_ITEM_IDS.has(item_id):
				_dev_warn("--grant-tools: unknown tool '%s' ignored" % item_id)
				return
			value = -1
		"seed":
			if not RunState.SEED_ITEM_IDS.has(item_id):
				_dev_warn("--give-seeds/--grant-seeds: unknown seed '%s' ignored" % item_id)
				return
			value = -1
		"core":
			item_id = "base_core"
			value = 150
		"elite_core":
			item_id = "elite_core"
			value = 450
		"boss_seed":
			item_id = "boss_seed"
			value = -1
		_:
			return
	var unlock_boss := kind == "boss_seed"
	if unlock_boss:
		# D-023 保留：调试授予霸主种子时顺带置强化核心已获得标记 → 解锁霸主种子
		RunState.guide_elite_core_obtained = true
	var slot := _dev_add_item(item_id, value)
	if slot < 0:
		_dev_warn("inventory full (5/5), '%s' not granted" % item_id)
		if unlock_boss:
			print("[dev_tools] boss seed granted (boss_seed unlocked)")
		return
	if unlock_boss:
		print("[dev_tools] boss seed granted (boss_seed unlocked)")
	else:
		print("[dev_tools] granted: %s -> slot %d" % [item_id, slot + 1])


## 入栏一件并自动选中该槽（返回槽位 0..4；失败 -1）。
func _dev_add_item(item_id: String, value: int = -1, ammo: int = -1) -> int:
	var slot := RunState.add_item(item_id, value, ammo)
	if slot >= 0:
		RunState.select_slot(slot)
	return slot


## --seed：选中第一个对应种子槽（carrot/pumpkin/boss 或完整 item_id）；没有则不改选中
func _apply_seed_selection(raw_id: String) -> void:
	var item_id := _normalize_seed_item_id(raw_id)
	if not RunState.SEED_ITEM_IDS.has(item_id):
		_dev_warn("--seed: unknown seed '%s' ignored" % raw_id)
		return
	var slot := RunState.find_item_slot(item_id)
	if slot < 0:
		print("[dev_tools] seed selected: %s (no stock)" % item_id)
		return
	RunState.select_slot(slot)
	print("[dev_tools] seed selected: %s (slot %d)" % [item_id, slot + 1])


## --tool：选中第一个对应工具/武器槽；没有则不改选中
func _apply_tool_selection(raw_id: String) -> void:
	var item_id := raw_id.strip_edges()
	if not RunState.TOOL_ITEM_IDS.has(item_id):
		_dev_warn("--tool: unknown tool '%s' ignored" % item_id)
		return
	var slot := RunState.find_item_slot(item_id)
	if slot < 0:
		print("[dev_tools] tool selected: %s (not carried)" % item_id)
		return
	RunState.select_slot(slot)
	print("[dev_tools] tool selected: %s (slot %d)" % [item_id, slot + 1])


## --select-slot=<1..5>：空槽也可选（最后应用，覆盖 --seed/--tool 与自动选中）
func _apply_select_slot(raw_slot: int) -> void:
	if raw_slot < 1 or raw_slot > RunState.INVENTORY_SIZE:
		_dev_warn("--select-slot: invalid slot %d (expected 1..5) ignored" % raw_slot)
		return
	RunState.select_slot(raw_slot - 1)
	print("[dev_tools] slot selected: %d" % raw_slot)


func _dev_warn(message: String) -> void:
	push_warning("[dev_tools] " + message)


## D-023/D-026 调试/截图：置阶段累积标记（0 无；1 卖过蘑菇；2 基础核心；3 强化核心；4 击败 BOSS）。
## 只改 RunState 标记，不生成霸主核心、不打开 ResultPanel、不置 boss_result_shown。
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


## D-029：第 8 帧打开 PauseMenu（若未打开）并打开对应子面板；无 pause_menu/未知值只 WARNING 跳过。
func _open_pause_menu_panel(panel_name: String) -> void:
	if not OPEN_MENU_VALUES.has(panel_name):
		_dev_warn("--open-menu: unknown panel '%s' (expected pause|settings|controls|credits); skipped" % panel_name)
		return
	var pause_menu := get_tree().get_first_node_in_group("pause_menu")
	if pause_menu == null:
		_dev_warn("--open-menu: pause_menu not found; skipped")
		return
	if not bool(pause_menu.call("is_open")):
		pause_menu.call("open")
	if not bool(pause_menu.call("is_open")):
		_dev_warn("--open-menu: pause menu refused to open; skipped")
		return
	if panel_name != "pause":
		var method := "open_" + panel_name
		if not pause_menu.has_method(method):
			_dev_warn("--open-menu: pause menu lacks method '%s'; skipped" % method)
			return
		pause_menu.call(method)
	print("[dev_tools] pause menu panel opened: " + panel_name)


func _process(_delta: float) -> void:
	# D-029：--shot 默认启动流程：MainMenu 等待 Level01。等待期间不计数、不应用覆盖、不打印覆盖 ERROR。
	if is_shot_mode() and not _keep_menu:
		var scene := get_tree().current_scene
		if scene == null or not scene.is_node_ready() or scene.is_in_group("main_menu"):
			return
	if _pending_overrides:
		if _keep_menu:
			_pending_overrides = false
		else:
			_try_apply_pending_overrides()
			if _pending_overrides:
				return
	_frame_count += 1
	if _has_shot_pitch or _has_shot_yaw:
		_enforce_shot_pose()
	if not _open_menu.is_empty() and _frame_count == 8:
		var requested_panel := _open_menu
		_open_menu = ""
		_open_pause_menu_panel(requested_panel)
	# 自动交互（仅截图/自动化用）：等玩家靠近对象后触发一次 E（第 10 帧）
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
		# D-025：自动完成霸主养育仪式并快进到破土（5 格物品栏新流程；缺件补到空槽，补不进则警告跳过）
		_auto_ritual = false
		_run_auto_ritual()
	if _auto_use_tool and _frame_count == 14:
		# D-025：--use-tool = 使用当前选中物品（草叉/喷壶/种子/枪械/肥料/医疗包…）
		_auto_use_tool = false
		_call_player_tool("debug_use_tool", "auto tool use triggered")
	if _auto_deliver_item and _frame_count == 16:
		# D-025：F 交付当前选中物品（阿豆需在 interaction_range 内，由 PlayerTool.debug_deliver 判定）
		_auto_deliver_item = false
		_call_player_tool("debug_deliver", "auto deliver item triggered")
	if (_boss_telegraph != "" or _force_boss_phase2) and _frame_count == 16:
		# 截图用：显示 boss 招式预警（D-030：charge/spikes/spores/quake）/ 强制二阶段（新转阶段路径）
		if _boss_telegraph != "" and not BOSS_TELEGRAPH_VALUES.has(_boss_telegraph):
			_dev_warn("--boss-telegraph: unknown kind '%s' (expected charge|spikes|spores|quake); skipped" % _boss_telegraph)
			_boss_telegraph = ""
		for node in get_tree().get_nodes_in_group("boss"):
			if _boss_telegraph != "" and node.has_method("debug_show_telegraph"):
				node.call("debug_show_telegraph", _boss_telegraph)
				print("[dev_tools] boss telegraph shown: " + _boss_telegraph)
			if _force_boss_phase2 and node.has_method("debug_enter_phase_two"):
				node.call("debug_enter_phase_two")
				print("[dev_tools] boss forced to phase two")
		_boss_telegraph = ""
		_force_boss_phase2 = false
	if _auto_harvest and _frame_count == 18:
		# 自动再按一次 E（提前收割/查看怪物，截图验收用）
		_auto_harvest = false
		var harvest_player := get_tree().get_first_node_in_group("player")
		if harvest_player:
			var interaction := harvest_player.get_node_or_null("Interaction")
			if interaction and interaction.has_method("try_interact"):
				interaction.call("try_interact")
				print("[dev_tools] auto harvest interact triggered")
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
	if _auto_drop_item and _frame_count == 20:
		# D-025：Q 丢弃当前选中物品（生成 ItemPickup）
		_auto_drop_item = false
		_call_player_tool("debug_drop_item", "auto drop item triggered")
	if _frame_count < _capture_frame:
		return
	set_process(false)
	_capture()


## 调玩家节点下 PlayerTool 的 debug_* 方法；缺失/返回 false 只打印 no-op，不报错
func _call_player_tool(method: String, label: String) -> void:
	var player := get_tree().get_first_node_in_group("player")
	if player == null:
		print("[dev_tools] %s (no player)" % label)
		return
	var tool_node := player.get_node_or_null("PlayerTool")
	if tool_node == null or not tool_node.has_method(method):
		print("[dev_tools] %s (PlayerTool.%s unavailable)" % [label, method])
		return
	var result: Variant = tool_node.call(method)
	var outcome := "triggered"
	if result is bool:
		outcome = "ok" if bool(result) else "no-op"
	print("[dev_tools] %s (%s)" % [label, outcome])


# ================================================================ D-025 --ritual 新物品流程

## 对每个霸主地执行仪式：按当前阶段补齐缺少的霸主种子/喷壶/肥料/强化核心到空槽（已有则直接选中），
## 按选中物品依次调用 plant_boss_seed() → water_crop() → fertilize_crop() → feed_elite_core()，
## 最后 debug_advance_ritual(5.1)。某件补不进（背包已满）时跳过对应步骤并打印 WARNING，不 push_error。
func _run_auto_ritual() -> void:
	var targets := _boss_plot_targets()
	if targets.is_empty():
		_dev_warn("--ritual: no boss plot found, skipped")
		return
	for plot in targets:
		_run_auto_ritual_on(plot)


func _run_auto_ritual_on(plot: Node) -> void:
	var stage := _boss_ritual_stage(plot)
	var steps: Array[Dictionary] = []
	if stage == -1 or stage == 0:
		steps.append({"item_id": "boss_seed", "method": "plant_boss_seed"})
	if stage == -1 or stage <= 1:
		steps.append({"item_id": "watering_can", "method": "water_crop"})
	if stage == -1 or stage <= 2:
		steps.append({"item_id": "fertilizer", "method": "fertilize_crop"})
	if stage == -1 or stage <= 3:
		steps.append({"item_id": "elite_core", "method": "feed_elite_core"})
	var skipped: Array[String] = []
	for step in steps:
		var item_id := str(step["item_id"])
		var method := str(step["method"])
		if not _ritual_prepare_item(item_id, method, skipped):
			continue
		_ritual_call_plot(plot, method)
	if plot.has_method("debug_advance_ritual"):
		plot.call("debug_advance_ritual", 5.1)
	if steps.is_empty():
		print("[dev_tools] boss ritual: no missing ritual steps, advance only")
	elif skipped.is_empty():
		print("[dev_tools] boss ritual auto-completed")
	else:
		print("[dev_tools] boss ritual auto-skipped: %s" % ",".join(skipped))


## 读取霸主地当前仪式阶段（BossPlot._ritual：0 EMPTY / 1 PLANTED / 2 WATERED / 3 FERTILIZED /
## 4 WAITING / 5 BOSS）；读不到（非 BossPlot / 字段改名）返回 -1，按“四步依次尝试”的通用流程处理。
func _boss_ritual_stage(plot: Node) -> int:
	if plot == null:
		return -1
	var raw: Variant = plot.get("_ritual")
	if raw is int or raw is float:
		return int(raw)
	return -1


func _boss_plot_targets() -> Array[Node]:
	var targets: Array[Node] = []
	for node in get_tree().get_nodes_in_group("boss_plots"):
		if node != null:
			targets.append(node)
	if targets.is_empty():
		# 兼容：BossPlot 尚未加入 boss_plots 组时，回退到 plots 组中带仪式方法的节点
		for node in get_tree().get_nodes_in_group("plots"):
			if node != null and node.has_method("plant_boss_seed") and node.has_method("debug_advance_ritual"):
				targets.append(node)
	return targets


## 确保仪式所需物品在栏内（已有 → 选中第一个；没有 → 尝试加入空槽并选中）。
## 补不进（5 格全满）→ 记录跳过的步骤并打印 WARNING，返回 false（调用方跳过该步）。
func _ritual_prepare_item(item_id: String, method: String, skipped: Array[String]) -> bool:
	var slot := RunState.find_item_slot(item_id)
	if slot < 0:
		slot = RunState.add_item(item_id)
		if slot < 0:
			skipped.append(method)
			_dev_warn("--ritual: inventory full (5/5), cannot add '%s'; skipping %s" % [item_id, method])
			return false
		print("[dev_tools] --ritual: granted %s -> slot %d" % [item_id, slot + 1])
	RunState.select_slot(slot)
	return true


func _ritual_call_plot(plot: Node, method: String) -> void:
	if not plot.has_method(method):
		_dev_warn("--ritual: boss plot lacks method '%s', skipped" % method)
		return
	var result: Variant = plot.call(method)
	print("[dev_tools] ritual %s -> %s" % [method, str(result)])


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
