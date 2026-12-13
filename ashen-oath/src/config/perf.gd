class_name Perf
extends Node
## 저사양 모드와 적 상한 (0.20.4). Main에서 떼어 냄.
## - 저사양 모드: 빛(Light2D) 끄기 + 어둡기를 밝게, 사망 연기·적 그림자 끄기, 피해 숫자 줄이기, 적 상한 LOW_CAP
## - 느린 기기는 판 시작 뒤 잠깐 재 보고 평균 AUTO_FPS 아래면 자동으로 켠다 (한 번 켜거나 끄면 다시 안 바꿈)
## - 협동: 적은 방장 화면에서 계산하므로 상한도 방장이 정한다. 손님 중 한 명이라도 저사양이면 모두 LOW_CAP

## 저사양 모드 적 상한
const LOW_CAP := 100
## 협동 적 상한 (손님 휴대폰은 방장이 보낸 적을 모두 그린다 — PC 방장 상한 220을 그대로 쓰면 휴대폰이 못 버팀)
const COOP_CAP := 150
## 4~6명 협동 적 상한 (사람이 많으면 손님도 많고 주고받는 양도 많다). 0.20.6: 5~6명 130 → 4명부터 120
## (사람 수 체력 배율이 커서 한 마리가 단단하므로 수를 줄여도 할 일은 비슷하다)
const COOP_CAP_BIG := 120
## 자동 켜기 기준 (초당 그림 수)
const AUTO_FPS := 40.0
## 판 시작 후 이만큼 지나서부터 SAMPLE_LEN초 동안 잰다 (불러오기 직후 느린 것은 빼고)
const SAMPLE_START := 6.0
const SAMPLE_LEN := 5.0
## 저사양일 때 어둡기를 이만큼 밝힌다 (빛이 꺼지면 너무 어두워서)
const BRIGHTEN := 0.45

static var inst: Perf

var main: Main
## 처음 상한 (PC 220 / 휴대폰 150)
var base_cap := 0
## 저사양인 손님 번호 → true (방장만)
var party_low := {}
var _t := 0.0
var _frames := 0
var _sample_t := 0.0


static func attach(m: Main) -> Perf:
	var p := Perf.new()
	p.name = "Perf"
	p.main = m
	p.process_mode = Node.PROCESS_MODE_ALWAYS
	m.add_child(p)
	return p


func _ready() -> void:
	inst = self
	base_cap = main.config.max_enemies
	get_tree().node_added.connect(_on_added)
	apply_all()


func _exit_tree() -> void:
	if inst == self:
		inst = null


## 지금 써야 할 적 상한
func cap() -> int:
	var c := base_cap
	if main.coop != null and Net.inst != null and Net.inst.active:
		c = mini(c, COOP_CAP if Net.inst.players.size() <= 3 else COOP_CAP_BIG)
	if Settings.low or not party_low.is_empty():
		c = mini(c, LOW_CAP)
	return c


func refresh_cap() -> void:
	main.config.max_enemies = cap()
	main.enemies.cap = main.config.max_enemies


## 협동이 시작됨 (Main._setup_coop 끝): 상한 다시, 손님이면 내 저사양 여부를 방장에게
func on_coop_ready() -> void:
	refresh_cap()
	_tell_host()


func _tell_host() -> void:
	if main.is_coop_guest() and Net.inst != null and Net.inst.active:
		Net.inst.send(Net.inst.host_id, "lowspec", [Settings.low])


## 방장: 손님이 저사양 모드를 켬/끔
func set_party_low(id: int, on: bool) -> void:
	if on:
		party_low[id] = true
	else:
		party_low.erase(id)
	refresh_cap()


## 게임 밖(타이틀·협동 대기실)에서 켜고 끄는 버튼. 협동 중 일시정지는 세상을 안 멈춰서 싸우다 켜기 어렵다
static func toggle_button(font_size: int = 10) -> Button:
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	UiKit.apply_font(b, font_size)
	b.add_theme_stylebox_override("normal", UiKit.panel_style(Color("8fe3ff") if Settings.low else UiKit.BORDER))
	b.add_theme_stylebox_override("hover", UiKit.panel_style(Color.WHITE))
	b.add_theme_stylebox_override("pressed", UiKit.panel_style(Color.WHITE))
	var upd := func():
		b.text = "저사양 모드: " + ("켬" if Settings.low else "끔")
		b.add_theme_stylebox_override("normal", UiKit.panel_style(Color("8fe3ff") if Settings.low else UiKit.BORDER))
	upd.call()
	b.pressed.connect(func():
		Settings.toggle("low")
		upd.call())
	return b


## 어둡기 색 (저사양이면 밝게)
static func ambient(c: Color) -> Color:
	return c.lerp(Color.WHITE, BRIGHTEN) if Settings.low else c


## 설정이 바뀜: 빛·어둡기·상한을 모두 다시
func apply_all() -> void:
	for n in get_tree().root.find_children("*", "Light2D", true, false):
		(n as Light2D).enabled = not Settings.low
	for e: Enemy in main.enemies.enemies:
		if is_instance_valid(e) and e._shadow != null:
			e._shadow.visible = not Settings.low and e.sprite.visible
	if main._ambient != null:
		var n := main.floor_num if main.floor_num > 0 else 1
		var c: Color = main.config.floor_ambient[mini(n - 1, main.config.floor_ambient.size() - 1)] if not main.config.floor_ambient.is_empty() else main.config.ambient_color
		main._ambient.color = ambient(c)
	refresh_cap()
	_tell_host()


func _on_added(n: Node) -> void:
	if Settings.low and n is Light2D:
		(n as Light2D).enabled = false


## 느린 기기 자동 감지
func _process(delta: float) -> void:
	if Settings.low or Settings.low_decided or DisplayServer.get_name() == "headless" or get_tree().paused:
		return
	_t += delta
	if _t < SAMPLE_START:
		return
	_frames += 1
	_sample_t += delta
	if _sample_t < SAMPLE_LEN:
		return
	var fps := _frames / _sample_t
	_frames = 0
	_sample_t = 0.0
	_t = 0.0
	if fps < AUTO_FPS:
		turn_on_auto(fps)


func turn_on_auto(fps: float) -> void:
	Settings.low_decided = true
	Settings.low = true
	Settings.apply()
	Settings.save()
	if main.hud != null:
		Fx.text(main.fx_layer, main.player.global_position - Vector2(0, 40), "기기가 느려 저사양 모드를 켰어요 (%d fps)" % roundi(fps), Color("8fe3ff"), 10)
		Fx.text(main.fx_layer, main.player.global_position - Vector2(0, 28), "일시정지 메뉴에서 끌 수 있어요", Color("c8c8c8"), 8)
