class_name BgmManager
extends Node
## 배경음악 (0.20.17). 자동 로드 "Bgm" — 장면이 바뀌어도 살아 있어서 타이틀부터 음악이 이어진다.
## 곡: assets/audio/bgm/<이름>.ogg|.mp3|.wav (지금은 tools/audio/gen_bgm.py가 합성한 .wav. 같은 이름으로 .ogg를 넣으면 그걸 먼저 씀)
##
## 어떤 곡을 틀지는 지금 장면을 보고 스스로 고른다 (main.gd를 건드리지 않음):
##   타이틀(대기실·도감·대장간 포함) → lobby / 판 1~3층 → dungeon_early / 4층~ → dungeon_deep / 보스전(Phase.BOSS, 손님도) → boss
##   인트로·엔딩(StoryScreen이 떠 있으면) → story
## 바뀔 때 겹쳐 바꾸기: 보스 들어갈 때 1.0초, 그 밖엔 1.5초.
##
## 분위기 연출 (전용 "Music" 버스의 로우패스 + 음량·음높이):
##   위기(심장박동이 뛰는 중) → -5dB, 1.4kHz 로우패스 (먹먹하게, 심장 소리가 들리게)
##   일시정지·레벨업 선택 등 멈춘 화면 → -3dB, 2.6kHz
##   쓰러짐·결과 화면(패배) → -8dB, 700Hz, 음높이 0.88 (축 늘어짐)
## 소리 끔(Sfx.muted)이면 음악도 끔. 음악이 나오는 동안 Ambience 드론은 MUSIC_DRONE_DROP만큼 작아진다.

const DIR := "res://assets/audio/bgm/"
const TRACKS := ["bgm_lobby", "bgm_dungeon_early", "bgm_dungeon_deep", "bgm_boss", "bgm_story"]
## 곡마다 기본 음량 (dB). 파일은 최고점 -6dBFS로 만들어져 있고, 효과음(-2~-14dB)보다 뒤에 깔리게
const BASE_DB := {"bgm_lobby": -9.0, "bgm_dungeon_early": -11.0, "bgm_dungeon_deep": -11.0, "bgm_boss": -10.0, "bgm_story": -9.0}
const FADE := 1.5
const FADE_BOSS := 1.0
const BUS := "Music"
const OPEN_HZ := 20000.0
## 음악이 나올 때 드론을 이만큼 줄인다 (dB)
const MUSIC_DRONE_DROP := 6.0
## 깊은 층 곡으로 바뀌는 층
const DEEP_FLOOR := 4

static var inst: BgmManager
## 테스트·특수 장면용: 비어 있지 않으면 장면과 상관없이 이 곡 ("none" = 끔)
static var force := ""

var current := ""
var mood := "normal"  ## normal / danger / paused / defeat (테스트가 읽음)
var _players: Array[AudioStreamPlayer] = []
var _active := 0
var _streams := {}
var _lowpass: AudioEffectLowPassFilter
var _cutoff := OPEN_HZ
var _duck := 0.0
var _pitch := 1.0
var _fading := 0.0  ## 겹쳐 바꾸는 중이면 남은 시간 (그동안은 음량을 직접 안 만짐)


func _ready() -> void:
	inst = self
	process_mode = Node.PROCESS_MODE_ALWAYS
	_make_bus()
	for i in 2:
		var p := AudioStreamPlayer.new()
		p.bus = BUS
		# 웹은 기본이 "샘플" 재생(브라우저가 직접 틀기)인데, 그러면 -60dB로 시작한 뒤 겹쳐 키우기가 브라우저에
		# 전달되지 않아 거의 무음이었고 반복·Music 버스 로우패스도 안 먹었다 → 엔진 믹서를 거치는 스트림 재생으로 고정
		# (브라우저에서 출력 크기를 재서 확인: 샘플 0.000 → 스트림 0.06~0.1)
		p.playback_type = AudioServer.PLAYBACK_TYPE_STREAM
		p.volume_db = -80.0
		add_child(p)
		_players.append(p)


func _exit_tree() -> void:
	if inst == self:
		inst = null


func _make_bus() -> void:
	var idx := AudioServer.get_bus_index(BUS)
	if idx < 0:
		AudioServer.add_bus()
		idx = AudioServer.bus_count - 1
		AudioServer.set_bus_name(idx, BUS)
		AudioServer.set_bus_send(idx, "Master")
	for e in AudioServer.get_bus_effect_count(idx):
		if AudioServer.get_bus_effect(idx, e) is AudioEffectLowPassFilter:
			_lowpass = AudioServer.get_bus_effect(idx, e)
	if _lowpass == null:
		_lowpass = AudioEffectLowPassFilter.new()
		_lowpass.cutoff_hz = OPEN_HZ
		AudioServer.add_bus_effect(idx, _lowpass)


## 음악이 들리는 중이면 Ambience가 드론을 줄인다
static func drone_drop() -> float:
	if inst == null or inst.current == "" or Sfx.muted:
		return 0.0
	return MUSIC_DRONE_DROP


func stream_for(track: String) -> AudioStream:
	if _streams.has(track):
		return _streams[track]
	var s: AudioStream = null
	for ext in [".ogg", ".mp3", ".wav"]:
		if ResourceLoader.exists(DIR + track + ext):
			s = load(DIR + track + ext)
			break
	if s is AudioStreamWAV:
		var w := (s as AudioStreamWAV)
		if w.loop_mode == AudioStreamWAV.LOOP_DISABLED:  # .import에서 반복을 안 켰을 때 대비
			w = w.duplicate()
			w.loop_mode = AudioStreamWAV.LOOP_FORWARD
			w.loop_begin = 0
			w.loop_end = int(round(w.get_length() * w.mix_rate))
			s = w
	elif s is AudioStreamOggVorbis:
		(s as AudioStreamOggVorbis).loop = true
	elif s is AudioStreamMP3:
		(s as AudioStreamMP3).loop = true
	_streams[track] = s
	return s


## 지금 장면에 맞는 곡 이름 ("" = 음악 없음)
func wanted() -> String:
	if force != "":
		return "" if force == "none" else force
	# 0.21.1 인트로·엔딩 같은 이야기 화면이 떠 있으면 이야기 곡 (점검 7번: 엔딩에도 보스 곡이 흘렀다)
	if get_tree().get_first_node_in_group(StoryScreen.GROUP) != null:
		return "bgm_story"
	var scene := get_tree().current_scene
	if scene is TitleScreen:
		return "bgm_lobby"
	if scene is Main:
		var m := scene as Main
		if m.phase == Main.Phase.BOSS:
			return "bgm_boss"
		return "bgm_dungeon_deep" if m.floor_num >= DEEP_FLOOR else "bgm_dungeon_early"
	return ""


func play(track: String, fade: float = FADE) -> void:
	if track == current:
		return
	current = track
	var old := _players[_active]
	_active = 1 - _active
	var nw := _players[_active]
	var tw := create_tween().set_parallel()
	tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	_fading = fade
	if track != "":
		nw.stream = stream_for(track)
		nw.volume_db = -60.0
		nw.pitch_scale = _pitch
		if nw.stream != null:
			nw.play()
			tw.tween_property(nw, "volume_db", _target_db(), fade)
	tw.tween_property(old, "volume_db", -80.0, fade)
	tw.chain().tween_callback(func():
		if old != _players[_active]:
			old.stop())


func _target_db() -> float:
	if Sfx.muted or current == "" or Settings.music <= 0:
		return -80.0
	return float(BASE_DB.get(current, -10.0)) + _duck + Settings.level_db(Settings.music)


func _process(delta: float) -> void:
	var w := wanted()
	if w != current:
		play(w, FADE_BOSS if w == "bgm_boss" else FADE)
	_update_mood()
	# 분위기: 부드럽게 따라감
	var target_cut := OPEN_HZ
	var target_duck := 0.0
	var target_pitch := 1.0
	match mood:
		"danger":
			target_cut = 1400.0
			target_duck = -5.0
		"paused":
			target_cut = 2600.0
			target_duck = -3.0
		"defeat":
			target_cut = 700.0
			target_duck = -8.0
			target_pitch = 0.88
	var k := 1.0 - exp(-delta * 4.0)
	_cutoff = exp(lerpf(log(_cutoff), log(target_cut), k))  # 주파수는 로그로 움직여야 자연스럽다
	_duck = lerpf(_duck, target_duck, k)
	_pitch = lerpf(_pitch, target_pitch, 1.0 - exp(-delta * 1.5))
	if _lowpass != null:
		_lowpass.cutoff_hz = _cutoff
	var p := _players[_active]
	p.pitch_scale = _pitch
	if _fading > 0.0:
		_fading -= delta
	elif p.playing or current != "":
		p.volume_db = _target_db()
		if not p.playing and p.stream != null and not Sfx.muted:
			p.play()


func _update_mood() -> void:
	var scene := get_tree().current_scene
	mood = "normal"
	if scene is Main:
		var m := scene as Main
		if m.player != null and is_instance_valid(m.player) and m.player.dead \
				or (m.game_over != null and m.game_over.visible and not m.won):
			mood = "defeat"
		elif get_tree().paused:
			mood = "paused"
		elif m.ambience != null and m.ambience.heartbeat_on:
			mood = "danger"
	elif get_tree().paused:
		mood = "paused"
