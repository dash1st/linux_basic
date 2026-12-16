class_name ArbiterHud
extends Control
## 균형의 심판자 정보 칸 (0.18 Phase 2): 보스 막대 아래 — 지금 모습(종족 색)·안 통하는 직업·봉인 막대·모습 남은 시간·심판 경고.
## 내 직업이 막히는 모습이면 "내 공격 무효!"를 깜빡인다.
## 방장(또는 혼자)은 Main.boss(Arbiter)에서, 손님은 방장 상태 전송에 붙어 온 정보(CoopSync.arb_info)에서 읽는다.
## 심판자가 없으면 숨는다. Main은 attach()만 부른다.

const W := 150.0

var main: Main
var _t := 0.0
## 테스트용: 마지막으로 그린 정보 [모습 번호, 봉인, 남은 시간, 심판]
var shown: Array = []
var _label: Label


static func attach(m: Main) -> ArbiterHud:
	var h := ArbiterHud.new()
	h.name = "ArbiterHud"
	h.main = m
	m.hud.add_child(h)
	UiKit.place(h, Vector2(0.5, 0), Vector2(-W / 2.0, 40), Vector2(W, 24))
	return h


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_label = UiKit.label("", 9)
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.size = Vector2(W, 12)
	add_child(_label)


func info() -> Array:
	if main == null:
		return []
	if is_instance_valid(main.boss) and main.boss is Arbiter and not main.boss.dead:
		return (main.boss as Arbiter).info()
	if main.coop != null and not Net.inst.is_host():
		return main.coop.arb_info
	return []


func my_blocked() -> bool:
	return shown.size() >= 4 and Affinity.type_of(main.player.hero.id) == Arbiter.immune_for(Arbiter.ASPECTS[int(shown[0])])


func _process(delta: float) -> void:
	_t += delta
	shown = info()
	visible = shown.size() >= 4
	if not visible:
		return
	var race: String = Arbiter.ASPECTS[int(shown[0])]
	var imm := Arbiter.immune_for(race)
	if float(shown[3]) > 0.0:
		_label.text = "심판 예고! 봉인을 깨라"
		_label.add_theme_color_override("font_color", Color("ff5a5a") if fmod(_t, 0.4) < 0.2 else Color("ffe98a"))
	elif my_blocked() and Arbiter.echo:  # 0.21.1 혼자 맹세의 시련
		_label.text = "%s의 모습 — 내 공격 약해짐 · 맹세의 메아리" % Affinity.RACE_NAMES[race]
		_label.add_theme_color_override("font_color", Color("ffe98a"))
	elif my_blocked():
		_label.text = "%s의 모습 — 내 공격 무효! 동료가 맡는다" % Affinity.RACE_NAMES[race]
		_label.add_theme_color_override("font_color", Color("ff6b6b") if fmod(_t, 0.6) < 0.35 else Color("bfb8d0"))
	else:
		_label.text = "%s의 모습 — %s 안 통함" % [Affinity.RACE_NAMES[race], Affinity.TYPE_NAMES[imm]]
		_label.add_theme_color_override("font_color", Affinity.RACE_COLORS[race])
	queue_redraw()


func _draw() -> void:
	if shown.size() < 4:
		return
	var col: Color = Affinity.RACE_COLORS[Arbiter.ASPECTS[int(shown[0])]]
	var y := 13.0
	draw_rect(Rect2(0, y, W, 6), Color(0, 0, 0, 0.75))
	draw_rect(Rect2(1, y + 1, (W - 2) * float(shown[1]), 4), Color("ffe98a") if float(shown[3]) <= 0.0 else Color("ff5a5a"))
	draw_rect(Rect2(1, y + 7, (W - 2) * float(shown[2]), 2), col)
