extends Node
## 占位音效播放（MVP_SPEC §3.1：射击 / 受击 / 回收 三个音效，其余静音）
##
## 音频文件由 tools/gen_placeholder_audio.py 生成，M5 换正式音效时替换同名文件即可。
## 用简单播放器池支持重叠播放；headless（Dummy 音频驱动）下调用安全。
## 注意：用运行时 load 而不是 preload —— wav 首次导入完成前 preload 会导致 import 阶段编译失败。

const SHOT_PATH := "res://Assets/Audio/SFX/shot.wav"
const HURT_PATH := "res://Assets/Audio/SFX/hurt.wav"
const RECYCLE_PATH := "res://Assets/Audio/SFX/recycle.wav"
## M2 四件套 #5：Kenney Voiceover Pack (Fighter) CC0 的击杀确认音（占位，M5 再换正式音效）
const KILL_PATH := "res://Assets/Audio/SFX/kill_it.ogg"

const VOICE_COUNT := 6

var _shot: AudioStream = null
var _hurt: AudioStream = null
var _recycle: AudioStream = null
var _kill: AudioStream = null
var _players: Array[AudioStreamPlayer] = []


func _ready() -> void:
	_shot = load(SHOT_PATH) as AudioStream
	_hurt = load(HURT_PATH) as AudioStream
	_recycle = load(RECYCLE_PATH) as AudioStream
	_kill = load(KILL_PATH) as AudioStream
	for index in range(VOICE_COUNT):
		var player := AudioStreamPlayer.new()
		player.bus = "SFX"
		add_child(player)
		_players.append(player)


func play_shot() -> void:
	_play(_shot, -8.0)


func play_hurt() -> void:
	_play(_hurt, -6.0)


func play_recycle() -> void:
	_play(_recycle, -6.0)


## 通用音效名播放（VisualController / 事件映射用；M2 起逐项接入正式音效）
func play_by_name(sound_name: String) -> void:
	match sound_name:
		"shot":
			play_shot()
		"hurt":
			play_hurt()
		"recycle":
			play_recycle()
		"kill_it":
			_play(_kill, -3.0)
		_:
			push_warning("[Sfx] 未知音效名: " + sound_name)


## 停止所有播放并释放流引用（退出时避免 AudioStream 泄漏报错）
func stop_all() -> void:
	for player in _players:
		player.stop()
		player.stream = null


func _exit_tree() -> void:
	stop_all()


func _play(stream: AudioStream, volume_db: float) -> void:
	# headless（测试/CI）没有音频输出，直接跳过，避免退出时播放对象泄漏告警
	if DisplayServer.get_name() == "headless":
		return
	if stream == null:
		return
	for player in _players:
		if not player.playing:
			player.stream = stream
			player.volume_db = volume_db
			player.play()
			return
	if not _players.is_empty():
		_players[0].stream = stream
		_players[0].volume_db = volume_db
		_players[0].play()
