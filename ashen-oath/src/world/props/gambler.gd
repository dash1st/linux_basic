class_name Gambler
extends Interactable
## 피의 도박 (0.20.8, 사용자 요청): 층마다 CHANCE 확률로 필드 어딘가에 도박사가 있다.
## 말 걸면 주사위 둘을 굴려 잿불(최대 1000)을 주거나 지금 체력을 깎는다(최대 지금 체력의 50%, 죽지는 않음).
## 한 층에 한 번 — 굴리고 나면 떠난다. 상·벌은 굴린 사람만.
## 0.20.13 (사용자 요청) 협동: 한 사람이라도 판을 열면 모두가 낄 수 있다 — 다른 사람 화면에 "굴리기 / 나가기" 창이
## SESSION초 동안 뜨고, 각자 자기 주사위를 한 번 굴린다 (싫으면 나가기). 판이 끝나면 도박사가 떠난다.
## 눈은 층 시드·물건 번호·사람 번호로 정한다. 굴린 결과는 "gamble"로 모두에게 글자로 보인다.

const CHANCE := 0.1
const MIN_FLOOR := 1
const ROLL_TIME := 0.9
## 협동: 판이 열려 있는 시간 (그 안에 굴리거나 나가기)
const SESSION := 15.0
const BLOOD := Color("ff4a4a")
## 테스트: [눈1, 눈2]로 고정
static var forced_dice: Array = []
## 참가 창이 떠 있나 (F가 다른 물건을 쓰지 않게 Interactions가 본다)
static var panel_open := false

## 규칙 (위에서부터 먼저 맞는 것): [이름, 조건 설명, 잿불, 지금 체력 잃는 비율]
const RULES := [
	["천운", "6·6", 1000, 0.0],
	["뱀눈", "1·1", 0, 0.5],
	["쌍둥이 눈", "같은 눈", 300, 0.0],
	["열 끗", "합 10", 200, 0.0],
	["열한 끗", "합 11", 150, 0.0],
	["행운의 7", "합 7", 100, 0.0],
	["본전", "합 8·9", 50, 0.0],
	["피의 대가", "합 3", 0, 0.3],
	["출혈", "합 4~6", 0, 0.15],
]

var _used := false
var _roll_t := -1.0
var _d := [1, 1]
var _me := false
var _t := 0.0
var _npc: NpcSprite
var _sign: Label
var _board: PanelContainer
var _dice: Node2D
## 판이 열린 뒤 지난 시간 (-1 = 아직 안 열림)
var _open_t := -1.0
## 이 화면의 내가 굴렸나 / 나갔나
var _rolled := false
var _left := false
var _join: PanelContainer
var _join_label: Label


## 눈 둘 → RULES 한 줄
static func judge(a: int, b: int) -> Array:
	var s := a + b
	if a == 6 and b == 6: return RULES[0]
	if a == 1 and b == 1: return RULES[1]
	if a == b: return RULES[2]
	if s == 10: return RULES[3]
	if s == 11: return RULES[4]
	if s == 7: return RULES[5]
	if s == 8 or s == 9: return RULES[6]
	if s == 3: return RULES[7]
	return RULES[8]


func _ready() -> void:
	prompt = "피의 도박 (주사위 둘)"
	_npc = NpcSprite.make("npc_captain")
	_npc.modulate = Color(1.0, 0.7, 0.7)
	add_child(_npc)
	_sign = UiKit.label("피의 도박", 8, BLOOD)
	_sign.position = Vector2(-18, -44)
	add_child(_sign)
	var lines := PackedStringArray()
	for r in RULES:
		lines.append("%s %s: %s" % [r[1], r[0], ("잿불 +%d" % r[2]) if r[2] > 0 else "체력 -%d%%" % roundi(r[3] * 100)])
	_board = PanelContainer.new()
	_board.add_theme_stylebox_override("panel", UiKit.panel_style(BLOOD))
	var txt := UiKit.label("피의 도박 — 주사위 둘\n" + "\n".join(lines), 8, UiKit.TEXT)
	_board.add_child(txt)
	_board.position = Vector2(6, 64)  # 화면 왼쪽 고정 (도박사 옆에 두면 안내 글자·벽에 가렸다)
	_board.visible = false
	var layer := CanvasLayer.new()
	layer.layer = 5
	layer.add_child(_board)
	add_child(layer)
	_build_join(layer)
	_dice = Node2D.new()
	_dice.position = Vector2(0, -52)
	_dice.z_index = 60
	_dice.draw.connect(_draw_dice)
	add_child(_dice)


func can_use() -> bool:
	return not _used and main != null


func mark_spent() -> void:
	spent = true
	queue_free()


func interact_by(me: bool) -> void:
	if _used:
		return
	_used = true
	_open_t = 0.0
	_board.visible = false
	if me:
		_roll_mine()
	elif main != null and main.coop != null and not main.player.dead:
		_show_join(true)  # 동료가 판을 열었다: 나도 낄까?


## 내 주사위를 굴린다 (한 번만)
func _roll_mine() -> void:
	if _rolled or _left:
		return
	_rolled = true
	_show_join(false)
	_me = true
	if forced_dice.size() == 2:
		_d = [int(forced_dice[0]), int(forced_dice[1])]
	else:
		var rng := RandomNumberGenerator.new()
		var who := Net.inst.my_id() if Net.inst.active else 0
		rng.seed = main.config.arena_seed + main.floor_num * 1000 + net_id * 977 + who * 7919
		_d = [rng.randi_range(1, 6), rng.randi_range(1, 6)]
	_roll_t = 0.0
	Sfx.play("gem")
	if Net.inst.active:
		Net.inst.send(0, "gamble", [net_id, _d[0], _d[1]])


## 참가 창의 "굴리기" (터치·마우스·F)
func join() -> void:
	if _open_t < 0.0 or _open_t > SESSION:
		return
	_roll_mine()


## 참가 창의 "나가기": 이번 판은 안 한다
func leave() -> void:
	_left = true
	_show_join(false)


## 동료가 굴린 결과 (글자만, 상·벌은 그 사람 화면에서)
func show_remote(who: String, a: int, b: int) -> void:
	var r: Array = judge(a, b)
	var col := Color("ff9a4d") if r[2] > 0 else BLOOD
	var msg := "%s %d·%d %s — %s" % [who, a, b, r[0], ("잿불 +%d" % r[2]) if r[2] > 0 else "체력 -%d%%" % roundi(r[3] * 100)]
	Fx.text(main.fx_layer, global_position - Vector2(0, 78), msg, col, 9)


func _build_join(layer: CanvasLayer) -> void:
	_join = PanelContainer.new()
	_join.add_theme_stylebox_override("panel", UiKit.panel_style(BLOOD))
	var box := VBoxContainer.new()
	_join.add_child(box)
	_join_label = UiKit.label("", 10, UiKit.TEXT)
	_join_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(_join_label)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 8)
	box.add_child(row)
	for k in 2:
		var b := Button.new()
		b.focus_mode = Control.FOCUS_NONE
		UiKit.apply_font(b, 10)
		b.text = ("굴리기" if UiKit.is_touch() else "F 굴리기") if k == 0 else "나가기"
		b.custom_minimum_size = Vector2(64, 18)
		b.add_theme_stylebox_override("normal", UiKit.panel_style(BLOOD if k == 0 else UiKit.BORDER))
		b.add_theme_stylebox_override("hover", UiKit.panel_style(Color.WHITE))
		b.add_theme_stylebox_override("pressed", UiKit.panel_style(Color.WHITE))
		b.pressed.connect(join if k == 0 else leave)
		row.add_child(b)
	_join.visible = false
	layer.add_child(_join)
	UiKit.place(_join, Vector2(0.5, 0), Vector2(-90, 58), Vector2(180, 0))


func _show_join(on: bool) -> void:
	_join.visible = on
	panel_open = on
	if on:
		_board.visible = true


func _exit_tree() -> void:
	if _join != null and _join.visible:
		panel_open = false


func _process(delta: float) -> void:
	_t += delta
	_sign.position.y = -44 + sin(_t * 3.0) * 1.5
	if not _used:
		_board.visible = main != null and main.interactions != null and main.interactions.nearest == self
		_sign.visible = not _board.visible  # 안내 글자("F 피의 도박")와 겹치지 않게
		return
	_open_t += delta
	if _join.visible:
		_join_label.text = "동료가 피의 도박 판을 열었다! (%d)\n주사위 둘 — 하기 싫으면 나가기" % ceili(SESSION - _open_t)
		if main.player.dead or _open_t >= SESSION:
			leave()
		elif main.player.input_enabled and Input.is_action_just_pressed("interact"):
			join()
	_board.visible = _join.visible
	if _roll_t >= 0.0:
		var before := _roll_t
		_roll_t += delta
		_dice.queue_redraw()
		if before < ROLL_TIME and _roll_t >= ROLL_TIME:
			_resolve()
		if _roll_t >= ROLL_TIME + 1.6:
			_roll_t = -1.0
			_dice.queue_redraw()
	# 떠남: 혼자면 굴리고 나서, 협동이면 판이 끝나고 (굴리는 중이면 끝까지 보여 준 뒤)
	var solo := main == null or main.coop == null
	var over := (_rolled or _left) if solo else _open_t >= SESSION
	if over and _roll_t < 0.0 and not _join.visible:
		if is_instance_valid(main):
			Fx.death_puff(main.fx_layer, global_position - Vector2(0, 8))
		queue_free()


## 결과: 굴린 사람만 상·벌 (다른 화면엔 글자만)
func _resolve() -> void:
	var r: Array = judge(_d[0], _d[1])
	var col := Color("ff9a4d") if r[2] > 0 else BLOOD
	var msg := "%s — %s" % [r[0], ("잿불 +%d" % r[2]) if r[2] > 0 else "체력 -%d%%" % roundi(r[3] * 100)]
	Fx.text(main.fx_layer, global_position - Vector2(0, 66), msg, col, 10)
	if not _me:
		return
	_me = false
	if r[2] > 0:
		Meta.add_embers(r[2])
		main.screen_fx.cutin("피의 도박: %s! 잿불 +%d" % [r[0], r[2]], col, 1.0)
		Sfx.play("levelup")
	elif r[3] > 0.0 and not main.player.dead:
		apply_blood(main.player, r[3])
		main.screen_fx.flash(Color(0.8, 0, 0, 0.5), 0.3)
		main.screen_fx.cutin("피의 도박: %s… 체력 -%d%%" % [r[0], roundi(r[3] * 100)], col, 1.0)
		main.camera.shake(3.0)


## 지금 체력의 frac만큼 잃는다 (lose_hp_pct는 최대 체력 기준이라 바꿔 넘김, 죽지 않음)
static func apply_blood(p: Player, frac: float) -> float:
	return p.lose_hp_pct(p.hp * frac / maxf(p.max_hp(), 1.0))


func _draw_dice() -> void:
	if _roll_t < 0.0:
		return
	var rolling := _roll_t < ROLL_TIME
	for i in 2:
		var v: int = (randi() % 6 + 1) if rolling else _d[i]
		var o := Vector2(-11 + i * 12, 0) + (Vector2(randf_range(-1, 1), randf_range(-1, 1)) if rolling else Vector2.ZERO)
		_dice.draw_rect(Rect2(o, Vector2(10, 10)), Color(0.95, 0.92, 0.85))
		_dice.draw_rect(Rect2(o, Vector2(10, 10)), Color(0.3, 0.05, 0.05), false, 1.0)
		var pc := BLOOD if v == 1 else Color(0.15, 0.1, 0.1)
		for pp in _pips(v):
			_dice.draw_rect(Rect2(o + pp - Vector2(1, 1), Vector2(2, 2)), pc)


static func _pips(v: int) -> Array:
	var l := 2.5
	var m := 5.0
	var h := 7.5
	match v:
		1: return [Vector2(m, m)]
		2: return [Vector2(l, l), Vector2(h, h)]
		3: return [Vector2(l, l), Vector2(m, m), Vector2(h, h)]
		4: return [Vector2(l, l), Vector2(h, l), Vector2(l, h), Vector2(h, h)]
		5: return [Vector2(l, l), Vector2(h, l), Vector2(m, m), Vector2(l, h), Vector2(h, h)]
		_: return [Vector2(l, l), Vector2(h, l), Vector2(l, m), Vector2(h, m), Vector2(l, h), Vector2(h, h)]
