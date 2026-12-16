class_name Ambience
extends Node
## 배경 소리 (0.18, 배경음악 대신): 층마다 다른 저음 드론을 반복 + 위기(체력 30% 아래) 때 심장박동.
## 드론 3종(amb_low·amb_mid·amb_dark, 8초, tools/audio/gen_sfx.py)을 층마다 고르고 음높이를 조금씩 낮춘다.
## 층이 바뀌면 1초 동안 겹쳐 바꾼다. 소리 끔(Sfx.muted)을 따른다. Main이 하나 만들고 set_floor()만 부른다.

const DIR := "res://assets/audio/sfx/"
## 층 → [드론, 음높이]
const FLOORS := [["amb_low", 1.0], ["amb_mid", 1.0], ["amb_dark", 1.0], ["amb_low", 0.92], ["amb_mid", 0.9],
	["amb_dark", 0.88], ["amb_dark", 0.8]]
const DRONE_DB := -20.0
const HEART_DB := -6.0
## 이 체력 비율 아래면 심장박동 (낮을수록 빨라짐)
const DANGER := 0.3

var player: Player
var heartbeat_on := false
var beats := 0
var current := ""
var _drones: Array[AudioStreamPlayer] = []
var _active := 0
var _heart: AudioStreamPlayer
var _heart_t := 0.0
var _streams := {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for i in 2:
		var d := AudioStreamPlayer.new()
		d.volume_db = -80.0
		add_child(d)
		_drones.append(d)
	_heart = AudioStreamPlayer.new()
	_heart.volume_db = HEART_DB
	add_child(_heart)
	_heart.stream = _load("heartbeat", false)


func _load(sound_name: String, loop: bool) -> AudioStream:
	if _streams.has(sound_name):
		return _streams[sound_name]
	var path := DIR + sound_name + ".wav"
	if not ResourceLoader.exists(path):
		return null
	var s: AudioStreamWAV = (load(path) as AudioStreamWAV).duplicate()
	if loop:
		s.loop_mode = AudioStreamWAV.LOOP_FORWARD
		s.loop_begin = 0
		s.loop_end = int(s.get_length() * s.mix_rate)
	_streams[sound_name] = s
	return s


## 층 n(1부터)의 드론으로 1초 동안 겹쳐 바꾼다
func set_floor(n: int) -> void:
	var spec: Array = FLOORS[clampi(n - 1, 0, FLOORS.size() - 1)]
	var key := "%s@%.2f" % [spec[0], spec[1]]
	if key == current:
		return
	current = key
	var old := _drones[_active]
	_active = 1 - _active
	var nw := _drones[_active]
	nw.stream = _load(spec[0], true)
	nw.pitch_scale = spec[1]
	nw.volume_db = -60.0
	if nw.stream != null:
		nw.play()
	var tw := create_tween().set_parallel()
	tw.tween_property(nw, "volume_db", _drone_db(), 1.0)
	tw.tween_property(old, "volume_db", -80.0, 1.0)
	tw.chain().tween_callback(old.stop)


func _drone_db() -> float:
	return -80.0 if Sfx.muted or Settings.sfx <= 0 else DRONE_DB - BgmManager.drone_drop() + Settings.level_db(Settings.sfx)  # 배경음악이 나오면 드론은 뒤로 (0.20.17)


func _process(delta: float) -> void:
	# 소리 끔/켬 따라가기
	var d := _drones[_active]
	if d.playing and not get_tree().paused:
		var target := _drone_db()
		if absf(d.volume_db - target) > 1.0 and (Sfx.muted or d.volume_db < -70.0):
			d.volume_db = target
	# 심장박동
	heartbeat_on = player != null and is_instance_valid(player) and not player.dead and not get_tree().paused \
		and player.hp < player.max_hp() * DANGER
	if not heartbeat_on:
		_heart_t = 0.0
		return
	_heart_t -= delta
	if _heart_t <= 0.0:
		var r := clampf(player.hp / (player.max_hp() * DANGER), 0.0, 1.0)
		_heart_t = lerpf(0.55, 1.0, r)  # 위험할수록 빠르게
		beats += 1
		if not Sfx.muted and _heart.stream != null:
			_heart.play()
