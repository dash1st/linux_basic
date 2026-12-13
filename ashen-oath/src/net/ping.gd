class_name Ping
extends Node2D
## 협동 퀵 핑 (0.18 Phase 2): 위험! / 여기로! / 궁극기 준비! — 말 없이 신호를 보낸다.
## PC 숫자키 1·2·3, 휴대폰은 협동 중에만 오른쪽 가운데에 작은 버튼 3개 (TouchControls에 붙임).
## 내 자리에 마커를 찍고 "ping" [종류, 위치]를 동료에게 보낸다. 받은 쪽: 깜빡이는 마커(LIFE초) + 알림음,
## 화면 밖이면 가장자리 화살표(Main._marker_targets), 미니맵 점. 연타 막기: COOLDOWN초에 한 번.
## Main은 attach()만 부른다.

const KINDS := [["위험!", Color("ff5a5a")], ["여기로!", Color("6fe0ff")], ["궁극기 준비!", Color("ffd34d")]]
const ACTIONS := ["ping_1", "ping_2", "ping_3"]
const LIFE := 4.0
const COOLDOWN := 1.0

var main: Main
## [종류, 위치, 남은 시간, 내 것?]
var markers: Array = []
var sent := 0
var received := 0
var _cd := 0.0
var _t := 0.0


static func attach(m: Main) -> Ping:
	var p := Ping.new()
	p.name = "Ping"
	p.main = m
	p.z_index = 60
	m.fx_layer.add_child(p)
	if m.touch != null:
		for i in 3:
			var b := TouchButton.new(ACTIONS[i], ["!", "→", "R"][i], 10.0)
			m.touch.add_child(b)
			UiKit.place(b, Vector2(1, 0.5), Vector2(-24, -62 + i * 24), Vector2(20, 20))
			m.touch.buttons.append(b)
	return p


func _physics_process(delta: float) -> void:
	_t += delta
	_cd = maxf(0.0, _cd - delta)
	for i in range(markers.size() - 1, -1, -1):
		markers[i][2] -= delta
		if markers[i][2] <= 0.0:
			markers.remove_at(i)
	if main != null and not main.player.dead:
		for i in 3:
			if Input.is_action_just_pressed(ACTIONS[i]):
				send(i)
	queue_redraw()


## 신호 보내기 (쿨타임이면 false)
func send(kind: int) -> bool:
	if _cd > 0.0:
		return false
	_cd = COOLDOWN
	sent += 1
	var pos := main.player.global_position
	_add(kind, pos, true)
	Net.inst.send(0, "ping", [kind, pos])
	return true


## 동료의 신호 받음
func receive(kind: int, pos: Vector2) -> void:
	received += 1
	_add(kind, pos, false)
	Sfx.play("ping")


func _add(kind: int, pos: Vector2, mine: bool) -> void:
	# 같은 사람의 이전 마커는 지운다 (화면이 어지럽지 않게)
	markers = markers.filter(func(mk): return mk[3] != mine)
	markers.append([kind, pos, LIFE, mine])


## 동료가 찍은 마커 (화면 밖 화살표·미니맵용): [위치, 색]
func marker_items() -> Array:
	var out := []
	for mk in markers:
		if not mk[3]:
			out.append([mk[1], KINDS[mk[0]][1]])
	return out


func _draw() -> void:
	var font := UiKit.font_for(9)
	for mk in markers:
		var col: Color = KINDS[mk[0]][1]
		var p: Vector2 = mk[1] - Vector2(0, 8)
		var fade := clampf(float(mk[2]) / 0.6, 0.0, 1.0)
		var a := (0.55 if mk[3] else 1.0) * fade
		var pulse := fmod(_t * 1.6, 1.0)
		draw_arc(p, 6.0 + pulse * 16.0, 0, TAU, 24, Color(col, a * (1.0 - pulse)), 1.0)
		draw_circle(p, 3.0, Color(col, a))
		# 핀 막대 + 글자
		draw_line(p, p - Vector2(0, 14), Color(col, a), 1.0)
		var txt: String = KINDS[mk[0]][0]
		var w := font.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 9).x
		draw_string(font, p - Vector2(w / 2.0, 17), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color(col, a))
