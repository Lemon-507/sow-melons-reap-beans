extends Node
## 存档系统（Autoload）：4 个 JSON 槽位、原子写入、完整快照抓取/恢复调度与自动存档。

const SAVE_VERSION := 1
const SAVE_DIR := "user://saves/"
const LEVEL_SCENE := "res://Scenes/World/Level01.tscn"
const AUTO_SLOT := "auto"
const MANUAL_SLOTS := ["manual_1", "manual_2", "manual_3"]
const ALL_SLOTS := ["auto", "manual_1", "manual_2", "manual_3"]
const SLOT_NAMES := {
	"auto": "自动存档",
	"manual_1": "手动存档 1",
	"manual_2": "手动存档 2",
	"manual_3": "手动存档 3",
}
const ERR_WRITE := "保存失败：无法写入存档"
const ERR_READ := "读取失败：存档损坏或版本不兼容"
const MSG_EMPTY := "这个存档是空的"
const MSG_SAVED := "已保存到 %s"
const MSG_NONE := "暂无存档"

const REQUIRED_RUN_KEYS := [
	"gold", "hp", "inventory", "selected_slot", "run_time", "run_active",
	"guide_group_seen", "guide_met", "guide_auto_shown",
	"guide_mushroom_delivered", "guide_base_core_obtained", "guide_elite_core_obtained",
	"boss_defeated", "boss_result_shown",
]
const REQUIRED_SNAPSHOT_KEYS := [
	"run_state", "player", "tool", "plots", "boss_plot", "boss",
	"spawner", "mushrooms", "pickups", "monsters", "pests", "spores", "guide",
]

var _pending_snapshot: Dictionary = {}
var _restoring: bool = false


func is_restoring() -> bool:
	return _restoring


func has_pending_load() -> bool:
	return not _pending_snapshot.is_empty()


func consume_pending_snapshot() -> Dictionary:
	var snapshot := _pending_snapshot
	_pending_snapshot = {}
	return snapshot


func finish_pending_restore() -> void:
	_restoring = false


func slot_file(slot_id: String) -> String:
	return SAVE_DIR + slot_id + ".json"


func slot_exists(slot_id: String) -> bool:
	if not ALL_SLOTS.has(slot_id):
		return false
	return FileAccess.file_exists(slot_file(slot_id))


func has_any_save() -> bool:
	for slot_id in ALL_SLOTS:
		if slot_exists(slot_id):
			return true
	return false


func slot_display_name(slot_id: String) -> String:
	return str(SLOT_NAMES.get(slot_id, slot_id))


func slot_index(slot_id: String) -> int:
	match slot_id:
		"auto":
			return 0
		"manual_1":
			return 1
		"manual_2":
			return 2
		"manual_3":
			return 3
	return -1


func slot_type(slot_id: String) -> String:
	return "auto" if slot_id == AUTO_SLOT else "manual"


func format_summary_text(run_time: float, gold: int) -> String:
	return "用时 %s · 金币 %d" % [RunState.format_time_seconds(int(run_time)), gold]


## 返回槽位展示信息：空槽/合法摘要/损坏摘要。
func get_slot_summary(slot_id: String) -> Dictionary:
	if not ALL_SLOTS.has(slot_id) or not slot_exists(slot_id):
		return {"exists": false, "valid": false, "empty": true, "summary_text": "空", "run_time": 0.0, "gold": 0}
	var read_result := _read_slot_file(slot_id)
	if not bool(read_result.get("ok", false)):
		return {"exists": true, "valid": false, "empty": false, "summary_text": ERR_READ, "run_time": 0.0, "gold": 0}
	var data: Dictionary = read_result["data"]
	var summary: Dictionary = data["summary"]
	var run_time := float(summary.get("run_time", 0.0))
	var gold := int(summary.get("gold", 0))
	return {
		"exists": true,
		"valid": true,
		"empty": false,
		"summary_text": format_summary_text(run_time, gold),
		"run_time": run_time,
		"gold": gold,
	}


## 手动槽保存。成功返回空串，失败返回玩家可读原因。
func save_to_slot(slot_id: String, level_override: Node = null) -> String:
	if not MANUAL_SLOTS.has(slot_id):
		return ERR_WRITE
	var controller := level_override if level_override != null else _find_level_controller()
	if controller == null or not controller.has_method("capture_snapshot"):
		return ERR_WRITE
	var snapshot: Dictionary = controller.capture_snapshot()
	if not _is_valid_snapshot(snapshot):
		return ERR_WRITE
	var data := _make_save_data(slot_id, snapshot)
	if not _write_json_atomic(slot_file(slot_id), data):
		return ERR_WRITE
	return ""


## 自动槽：仅由种植/套种/霸主种子/霸主实际召唤成功事件调用。
func auto_save() -> bool:
	if _restoring or not _pending_snapshot.is_empty():
		return false
	var controller := _find_level_controller()
	if controller == null or not controller.has_method("capture_snapshot"):
		return false
	var snapshot: Dictionary = controller.capture_snapshot()
	if not _is_valid_snapshot(snapshot):
		push_warning("[SaveManager] auto save skipped: invalid snapshot")
		return false
	var data := _make_save_data(AUTO_SLOT, snapshot)
	if not _write_json_atomic(slot_file(AUTO_SLOT), data):
		push_warning("[SaveManager] auto save failed: " + ERR_WRITE)
		return false
	return true


## 读取槽位并替换当前单局。成功返回空串；失败不改动当前运行状态。
func load_from_slot(slot_id: String) -> String:
	if not ALL_SLOTS.has(slot_id):
		return ERR_READ
	if not slot_exists(slot_id):
		return MSG_EMPTY
	var read_result := _read_slot_file(slot_id)
	if not bool(read_result.get("ok", false)):
		return str(read_result.get("error", ERR_READ))
	var data: Dictionary = read_result["data"]
	var snapshot: Dictionary = data["snapshot"]
	var controller := _find_level_controller()
	_restoring = true
	if controller != null and controller.has_method("restore_snapshot") and controller.is_inside_tree():
		_close_game_panels_for_load()
		controller.restore_snapshot(snapshot)
		_finish_loading()
		return ""
	# 主菜单或不存在 Level：先登记待恢复快照，载入 Level01 后由控制器恢复。
	_pending_snapshot = snapshot.duplicate(true)
	_close_game_panels_for_load()
	get_tree().paused = false
	var err := get_tree().change_scene_to_file(LEVEL_SCENE)
	if err != OK:
		_pending_snapshot = {}
		_restoring = false
		return ERR_READ
	return ""


func _finish_loading() -> void:
	_restoring = false
	_pending_snapshot = {}
	if get_tree() != null:
		get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _find_level_controller() -> Node:
	if get_tree() == null:
		return null
	var scene := get_tree().current_scene
	if scene != null and scene.has_method("capture_snapshot"):
		return scene
	var controllers := get_tree().get_nodes_in_group("level_controller")
	for controller in controllers:
		if is_instance_valid(controller) and controller.is_inside_tree() and controller.has_method("capture_snapshot"):
			return controller
	if scene != null:
		var director := scene.get_node_or_null("Director")
		if director != null and director.has_method("capture_snapshot"):
			return director
	return null


func _close_game_panels_for_load() -> void:
	if get_tree() == null:
		return
	for group_name in ["save_panel", "result_panel", "shop_panel", "pause_menu"]:
		for node in get_tree().get_nodes_in_group(group_name):
			if node == null or not is_instance_valid(node):
				continue
			if node.has_method("close_for_load"):
				node.call("close_for_load")
			elif node.has_method("close"):
				node.call("close")


func _make_save_data(slot_id: String, snapshot: Dictionary) -> Dictionary:
	var run_data: Dictionary = snapshot["run_state"]
	var run_time := float(run_data.get("run_time", 0.0))
	var gold := int(run_data.get("gold", 0))
	return {
		"version": SAVE_VERSION,
		"slot_type": slot_type(slot_id),
		"slot_index": slot_index(slot_id),
		"saved_at": int(Time.get_unix_time_from_system()),
		"summary": {"run_time": run_time, "gold": gold},
		"snapshot": snapshot,
	}


func _read_slot_file(slot_id: String) -> Dictionary:
	var path := slot_file(slot_id)
	if not FileAccess.file_exists(path):
		return {"ok": false, "error": MSG_EMPTY}
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return {"ok": false, "error": ERR_READ}
	var text := file.get_as_text()
	file.close()
	if text.strip_edges().is_empty():
		return {"ok": false, "error": ERR_READ}
	var json := JSON.new()
	if json.parse(text) != OK:
		return {"ok": false, "error": ERR_READ}
	var parsed: Variant = json.data
	if not (parsed is Dictionary):
		return {"ok": false, "error": ERR_READ}
	if not _validate_save_data(parsed as Dictionary, slot_id):
		return {"ok": false, "error": ERR_READ}
	return {"ok": true, "data": parsed}


func _validate_save_data(data: Dictionary, expected_slot: String) -> bool:
	var version_value: Variant = data.get("version", null)
	if not (version_value is int or version_value is float):
		return false
	if int(version_value) != SAVE_VERSION:
		return false
	if str(data.get("slot_type", "")) != slot_type(expected_slot):
		return false
	var idx: Variant = data.get("slot_index", null)
	if not (idx is int or idx is float) or int(idx) != slot_index(expected_slot):
		return false
	var saved_at: Variant = data.get("saved_at", null)
	if not (saved_at is int or saved_at is float):
		return false
	var summary: Variant = data.get("summary", null)
	if not (summary is Dictionary):
		return false
	if not (summary as Dictionary).has("run_time") or not (summary as Dictionary).has("gold"):
		return false
	var snapshot: Variant = data.get("snapshot", null)
	if not (snapshot is Dictionary):
		return false
	return _is_valid_snapshot(snapshot as Dictionary)


func _is_valid_snapshot(snapshot: Dictionary) -> bool:
	for key in REQUIRED_SNAPSHOT_KEYS:
		if not snapshot.has(key):
			return false
	var run_data: Variant = snapshot.get("run_state", null)
	if not (run_data is Dictionary):
		return false
	for key in REQUIRED_RUN_KEYS:
		if not (run_data as Dictionary).has(key):
			return false
	var inventory_value: Variant = (run_data as Dictionary).get("inventory", null)
	if not (inventory_value is Array) or (inventory_value as Array).size() != RunState.INVENTORY_SIZE:
		return false
	if not (snapshot.get("player", null) is Dictionary):
		return false
	if not (snapshot.get("tool", null) is Dictionary):
		return false
	if not (snapshot.get("boss_plot", null) is Dictionary):
		return false
	if not (snapshot.get("spawner", null) is Dictionary):
		return false
	if not (snapshot.get("guide", null) is Dictionary):
		return false
	if not (snapshot.get("boss", null) is Dictionary or snapshot.get("boss", null) == null):
		return false
	for list_key in ["plots", "mushrooms", "pickups", "monsters", "pests", "spores"]:
		var list_value: Variant = snapshot.get(list_key, null)
		if not (list_value is Array):
			return false
	if (snapshot.get("plots", []) as Array).size() != 4:
		return false
	return true


func _write_json_atomic(save_path: String, data: Dictionary) -> bool:
	var abs_dir := ProjectSettings.globalize_path(SAVE_DIR)
	var dir_err := DirAccess.make_dir_recursive_absolute(abs_dir)
	if dir_err != OK and dir_err != ERR_ALREADY_EXISTS:
		return false
	var abs_target := ProjectSettings.globalize_path(save_path)
	var abs_tmp := abs_target + ".tmp"
	var abs_bak := abs_target + ".bak"
	var file := FileAccess.open(abs_tmp, FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(JSON.stringify(data, "  "))
	file.flush()
	file.close()
	var tmp_size := FileAccess.get_file_as_bytes(abs_tmp).size()
	if tmp_size <= 0:
		DirAccess.remove_absolute(abs_tmp)
		return false
	var had_existing := FileAccess.file_exists(abs_target)
	if FileAccess.file_exists(abs_bak):
		DirAccess.remove_absolute(abs_bak)
	if had_existing:
		if DirAccess.rename_absolute(abs_target, abs_bak) != OK:
			DirAccess.remove_absolute(abs_tmp)
			return false
	if DirAccess.rename_absolute(abs_tmp, abs_target) != OK:
		if had_existing:
			DirAccess.rename_absolute(abs_bak, abs_target)
		DirAccess.remove_absolute(abs_tmp)
		return false
	if had_existing and FileAccess.file_exists(abs_bak):
		DirAccess.remove_absolute(abs_bak)
	return true


## 测试辅助：清理 3 个手动槽 + 自动槽（仅删除存档文件，不动设置）。
func clear_all_saves() -> void:
	for slot_id in ALL_SLOTS:
		var abs_path := ProjectSettings.globalize_path(slot_file(slot_id))
		if FileAccess.file_exists(abs_path):
			DirAccess.remove_absolute(abs_path)
