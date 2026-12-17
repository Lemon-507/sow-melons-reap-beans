extends Node
## 音效池（Autoload）：6 个 SFX 总线播放器，headless 下跳过真实播放。

const POOL_SIZE := 6
const STREAM_PATHS := {
	"shot": "res://Assets/Audio/SFX/shot.wav",
	"hurt": "res://Assets/Audio/SFX/hurt.wav",
	"recycle": "res://Assets/Audio/SFX/recycle.wav",
	"kill_it": "res://Assets/Audio/SFX/kill_it.ogg",
	"footstep": "res://Assets/Audio/SFX/footstep_grass_000.ogg",
	"plant": "res://Assets/Audio/SFX/footstep_wood_003.ogg",
	"pitchfork": "res://Assets/Audio/SFX/impactPlank_medium_003.ogg",
	"slime": "res://Assets/Audio/SFX/slime_000.ogg",
	"dialogue": "res://Assets/Audio/SFX/impactGlass_light_000.ogg",
	"vending": "res://Assets/Audio/SFX/impactMetal_light_000.ogg",
	"boss_spawn": "res://Assets/Audio/SFX/explosionCrunch_004.ogg",
	"boss_spikes": "res://Assets/Audio/SFX/forceField_000.ogg",
	"boss_charge": "res://Assets/Audio/SFX/laserLarge_000.ogg",
	"boss_spores": "res://Assets/Audio/SFX/laserRetro_004.ogg",
	"boss_quake": "res://Assets/Audio/SFX/explosionCrunch_002.ogg",
}
const VOLUME_DB := {
	"shot": -8.0,
	"hurt": -6.0,
	"recycle": -6.0,
	"kill_it": -3.0,
	"footstep": -16.0,
	"plant": -9.0,
	"pitchfork": -7.0,
	"slime": -9.0,
	"dialogue": -9.0,
	"vending": -8.0,
	"boss_spawn": -3.0,
	"boss_spikes": -5.0,
	"boss_charge": -4.0,
	"boss_spores": -6.0,
	"boss_quake": -2.0,
}

var _players: Array[AudioStreamPlayer] = []
var _streams: Dictionary = {}
var _next_index: int = 0
var _headless: bool = false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_headless = DisplayServer.get_name() == "headless" or OS.has_feature("headless")
	for _index in range(POOL_SIZE):
		var player := AudioStreamPlayer.new()
		player.name = "Player%d" % (_index + 1)
		player.bus = "SFX"
		add_child(player)
		_players.append(player)
	for key in STREAM_PATHS.keys():
		var path: String = STREAM_PATHS[key]
		if ResourceLoader.exists(path):
			var res: Resource = ResourceLoader.load(path)
			if res is AudioStream:
				_streams[key] = res


func _exit_tree() -> void:
	stop_all()


func _play(key: String) -> void:
	if _headless or not _streams.has(key):
		return
	var stream: AudioStream = _streams[key]
	var player := _pick_player()
	player.stream = stream
	player.volume_db = float(VOLUME_DB.get(key, 0.0))
	player.play()


func _pick_player() -> AudioStreamPlayer:
	for player in _players:
		if not player.playing:
			return player
	# 池满时抢占 0 号播放器。
	return _players[0]


func play_shot() -> void:
	_play("shot")


func play_hurt() -> void:
	_play("hurt")


func play_recycle() -> void:
	_play("recycle")


func play_kill_it() -> void:
	_play("kill_it")


func play_kill() -> void:
	_play("kill_it")


func play_footstep() -> void:
	_play("footstep")


func play_plant() -> void:
	_play("plant")


func play_pitchfork() -> void:
	_play("pitchfork")


func play_slime() -> void:
	_play("slime")


func play_dialogue() -> void:
	_play("dialogue")


func play_vending() -> void:
	_play("vending")


func play_boss_spawn() -> void:
	_play("boss_spawn")


func play_boss_spikes() -> void:
	_play("boss_spikes")


func play_boss_charge() -> void:
	_play("boss_charge")


func play_boss_spores() -> void:
	_play("boss_spores")


func play_boss_quake() -> void:
	_play("boss_quake")


func play_by_name(sound_name: String) -> void:
	if not STREAM_PATHS.has(sound_name):
		push_warning("[Sfx] unknown sound name: %s" % sound_name)
		return
	_play(sound_name)


func stop_all() -> void:
	for player in _players:
		if is_instance_valid(player):
			player.stop()
