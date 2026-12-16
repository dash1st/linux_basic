class_name Sfx
extends Node
## 효과음 재생기. Main이 하나 만들어 두면 어디서든 Sfx.play("이름")으로 부른다.
## 소리 파일: assets/audio/sfx/*.wav (tools/audio/gen_sfx.py가 합성).
## 같은 소리가 한꺼번에 수십 번 울리지 않게 짧은 간격 제한을 둔다.

const DIR := "res://assets/audio/sfx/"
const VOICES := 14
## 이름: [볼륨 dB, 최소 간격 ms, 음높이 흔들림]
const SOUNDS := {
	"hit": [-12.0, 45, 0.15],
	"hit_heavy": [-4.0, 60, 0.08],
	"swing": [-10.0, 60, 0.1],
	"roll": [-8.0, 80, 0.05],
	"fireball": [-12.0, 70, 0.1],
	"explode": [-10.0, 70, 0.12],
	"gem": [-14.0, 35, 0.1],
	"levelup": [-6.0, 200, 0.0],
	"hurt": [-6.0, 100, 0.05],
	"parry": [-2.0, 60, 0.04],
	"charge": [-5.0, 100, 0.03],
	"shout": [-4.0, 150, 0.03],
	"wall": [-2.0, 200, 0.0],
	"enemy_die": [-13.0, 40, 0.2],
	"boss": [-2.0, 500, 0.0],
	"evolve": [-4.0, 300, 0.0],
	"ring": [-6.0, 200, 0.0],
	"thunder": [-9.0, 90, 0.1],
	"stairs": [-5.0, 300, 0.0],
	"parry_ring": [-9.0, 60, 0.03],
	"parry_thump": [-3.0, 60, 0.05],
	"combo": [-4.0, 150, 0.0],
	"ping": [-6.0, 150, 0.0],
}

static var _inst: Sfx
static var muted := false

var _streams := {}
var _players: Array[AudioStreamPlayer] = []
var _last := {}
var _next := 0


func _ready() -> void:
	_inst = self
	process_mode = Node.PROCESS_MODE_ALWAYS
	for sound_name: String in SOUNDS:
		var path := DIR + sound_name + ".wav"
		if ResourceLoader.exists(path):
			_streams[sound_name] = load(path)
	for i in VOICES:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_players.append(p)


func _exit_tree() -> void:
	if _inst == self:
		_inst = null


static func play(sound_name: String) -> void:
	if _inst == null or muted:
		return
	_inst._play(sound_name)


func _play(sound_name: String) -> void:
	if not _streams.has(sound_name) or Settings.sfx <= 0:
		return
	var spec: Array = SOUNDS[sound_name]
	var now := Time.get_ticks_msec()
	if now - int(_last.get(sound_name, -100000)) < int(spec[1]):
		return
	_last[sound_name] = now
	var p := _players[_next]
	for i in VOICES:
		var c := _players[(_next + i) % VOICES]
		if not c.playing:
			p = c
			break
	_next = (_players.find(p) + 1) % VOICES
	p.stream = _streams[sound_name]
	p.volume_db = spec[0] + Settings.level_db(Settings.sfx)
	var j: float = spec[2]
	p.pitch_scale = randf_range(1.0 - j, 1.0 + j) if j > 0.0 else 1.0
	p.play()
