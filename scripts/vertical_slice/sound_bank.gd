## 需求编号：未提供【桌边末日】第一章基础音效（木质柔软版）
## 功能：集中加载并播放战斗、技能、掉落、Boss、按钮和角色短语音，支持多变体轮换、最小间隔限流和静音。
##
## @author liusai
extends Node

const SFX_DIR := "res://UI/Audio/SFX/"
const POOL_SIZE := 8
const MASTER_TRIM_DB := -9.0

## 每个槽位支持多个文件轮换，缺文件时自动跳过不报错。
const FILES := {
	"hit": ["hit_01.ogg", "hit_02.ogg", "hit_03.ogg"],
	"heavy_swing": ["heavy_swing.ogg"],
	"pipe_toss": ["pipe_toss.ogg"],
	"bandage": ["bandage.ogg"],
	"coin": ["coin.ogg"],
	"boss_slam": ["boss_slam.ogg"],
	"boss_spawn": ["boss_spawn.ogg"],
	"ui_click": ["ui_click.ogg"],
	"loot": ["loot.ogg"],
	# 角色短语音（来自用户家人实录，已做柔和变调与淡入淡出）。
	"player_voice": ["player_voice_01.ogg", "player_voice_02.ogg"],
	"zombie_voice": ["zombie_voice_01.ogg", "zombie_voice_02.ogg", "zombie_voice_03.ogg"],
	"cat_meow": ["cat_meow_01.ogg", "cat_meow_02.ogg"],
}

## 同类音效最小间隔（毫秒），防止桌面挂机连响吵人。
const MIN_INTERVAL_MS := {
	"hit": 120,
	"coin": 500,
	"loot": 350,
	"ui_click": 80,
	"player_voice": 1800,
	"zombie_voice": 900,
	"cat_meow": 12000,
}

## 部分槽位的基础音调倍率。
const BASE_PITCH := {}

var muted := false
var _streams: Dictionary = {}
var _last_played_ms: Dictionary = {}
var _last_variant: Dictionary = {}
var _players: Array[AudioStreamPlayer] = []
var _next_index := 0


## 1. 提前加载所有存在的音效变体。
## 2. 创建一组播放器轮流发声，避免声音互相打断。
func _ready() -> void:
	# 步骤1：每个槽位可以挂多个录音，跳过尚不存在的可选语音文件。
	for key: String in FILES.keys():
		var list: Array[AudioStream] = []
		for file_name: String in FILES[key]:
			var path := SFX_DIR + file_name
			if ResourceLoader.exists(path):
				var stream := load(path) as AudioStream
				if stream != null:
					list.append(stream)
		if not list.is_empty():
			_streams[key] = list
	# 步骤2：准备固定数量的播放器循环使用。
	for i in POOL_SIZE:
		var player := AudioStreamPlayer.new()
		add_child(player)
		_players.append(player)


## 1. 检查静音、素材是否存在和最小间隔限流。
## 2. 轮换不同录音变体，统一压低桌面挂机音量后播放。
func play(sound_name: String, volume_db := -4.0, pitch_jitter := 0.03) -> void:
	# 步骤1：静音、缺文件或间隔太短就直接跳过。
	if muted or not _streams.has(sound_name) or _players.is_empty():
		return
	var now_ms := Time.get_ticks_msec()
	var min_gap := int(MIN_INTERVAL_MS.get(sound_name, 0))
	if min_gap > 0 and now_ms - int(_last_played_ms.get(sound_name, -999999)) < min_gap:
		return
	_last_played_ms[sound_name] = now_ms

	# 步骤2：有多个变体时顺次轮换，避免连续听到完全同一段。
	var list: Array = _streams[sound_name]
	var idx := 0
	if list.size() > 1:
		idx = (int(_last_variant.get(sound_name, -1)) + 1) % list.size()
		_last_variant[sound_name] = idx

	var player := _players[_next_index]
	_next_index = (_next_index + 1) % _players.size()
	player.stream = list[idx]
	player.volume_db = volume_db + MASTER_TRIM_DB
	var base_pitch := float(BASE_PITCH.get(sound_name, 1.0))
	player.pitch_scale = base_pitch + randf_range(-pitch_jitter, pitch_jitter)
	player.play()


## 1. 切换静音状态，返回当前是否静音。
func toggle_mute() -> bool:
	# 步骤1：翻转开关，静音时立刻停掉正在响的音效。
	muted = not muted
	if muted:
		for player: AudioStreamPlayer in _players:
			player.stop()
	return muted
