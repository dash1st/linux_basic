class_name PartnerPanel
extends Control
## 협동: 왼쪽 위(내 체력 아래) 동료 상태 칸 — 이름·직업·레벨, 체력 막대, 분노 막대, 쓰러짐·카드 고르는 중, 함께 효과.
## 동료 캐릭터 머리 위에도 작은 체력 막대를 붙인다 (HeadBar).

var main: Main
var who: Node2D
var _name: Label
var _hp: ProgressBar
var _hp_text: Label
## 0.20.3: 체력을 0x72 하트 5개로도 (반 칸 = 10%)
var hearts: Array[TextureRect] = []
var _rage: ProgressBar
var _status: Label
var _bond: Label
var _t := 0.0
var _tag := ""
var _id := 0


static func max_hp_of(n: Node2D) -> float:
	if n is ProxyPlayer:
		return (n as ProxyPlayer).remote_max_hp
	return n.max_hp


func setup(m: Main, partner: Node2D, label: String, peer_id: int = 0) -> void:
	main = m
	_id = peer_id
	who = partner
	_tag = label
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size = Vector2(110, 40)
	var bg := Panel.new()
	bg.add_theme_stylebox_override("panel", UiKit.panel_style(Color(partner.hero.color, 0.7)))
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bg.size = Vector2(96, 25)
	add_child(bg)
	_name = UiKit.label("%s %s" % [label, partner.hero.display_name], 8, partner.hero.color)
	_name.position = Vector2(3, 0)
	add_child(_name)
	_hp = UiKit.bar(Color("d94a4a"), Vector2(62, 5))
	_hp.position = Vector2(3, 12)
	add_child(_hp)
	_hp_text = UiKit.label("", 8)
	_hp_text.position = Vector2(67, 8)
	_hp_text.visible = false  # 숫자 대신 하트
	add_child(_hp_text)
	for i in 5:
		var h := TextureRect.new()
		h.texture = SpriteAtlas.texture("ui_heart_full")
		h.stretch_mode = TextureRect.STRETCH_SCALE
		h.size = Vector2(6, 6)
		h.position = Vector2(66 + i * 6, 11)
		h.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(h)
		hearts.append(h)
	_rage = UiKit.bar(Color("ff8a3d"), Vector2(62, 3))
	_rage.max_value = 1.0
	_rage.position = Vector2(3, 19)
	add_child(_rage)
	_status = UiKit.label("", 8, Color("ff6b6b"))
	_status.position = Vector2(3, 25)
	add_child(_status)
	_bond = UiKit.label("", 8, Color("8fe3ff"))
	_bond.position = Vector2(3, 25)
	add_child(_bond)
	var head := HeadBar.new()
	head.who = partner
	partner.add_child(head)


func _process(delta: float) -> void:
	_t += delta
	if who == null or not is_instance_valid(who):
		visible = false
		return
	var mh := maxf(max_hp_of(who), 1.0)
	_hp.max_value = mh
	_hp.value = maxf(who.hp, 0.0)
	_hp_text.text = "%d/%d" % [ceili(maxf(who.hp, 0.0)), roundi(mh)]
	var halves := ceili(clampf(who.hp / mh, 0.0, 1.0) * 10.0)
	for i in 5:
		var k := clampi(halves - i * 2, 0, 2)
		hearts[i].texture = SpriteAtlas.texture(["ui_heart_empty", "ui_heart_half", "ui_heart_full"][k])
	_rage.value = who.net_rage
	_name.text = "%s %s Lv%d" % [_tag, who.hero.display_name, who.net_level]
	var down: bool = who.hp <= 0.0
	var choosing := main.party != null and main.party.choosing.has(_id)
	if down:
		_status.text = "쓰러짐! 가까이 가서 일으켜라" if fmod(_t, 0.8) < 0.55 else ""
	elif choosing:
		_status.text = "카드 고르는 중..."
		_status.add_theme_color_override("font_color", Color("8fe3ff"))
	else:
		_status.text = ""
	if down:
		_status.add_theme_color_override("font_color", Color("ff6b6b"))
	_bond.visible = _status.text == ""
	_bond.text = main.bond.text_with(who) if is_instance_valid(main.bond) else ""


## 동료 머리 위 체력 막대
class HeadBar extends Node2D:
	var who: Node2D

	func _ready() -> void:
		z_index = 30
		position = Vector2(-10, -32)

	func _process(_delta: float) -> void:
		queue_redraw()

	func _draw() -> void:
		if who == null:
			return
		var r := clampf(who.hp / maxf(PartnerPanel.max_hp_of(who), 1.0), 0.0, 1.0)
		draw_rect(Rect2(-1, -1, 22, 4), Color(0, 0, 0, 0.8))
		draw_rect(Rect2(0, 0, 20, 2), Color(0.3, 0.1, 0.1))
		var c := Color("5fd36a") if r > 0.5 else (Color("ffd34d") if r > 0.25 else Color("ff5a5a"))
		draw_rect(Rect2(0, 0, 20 * r, 2), c)
