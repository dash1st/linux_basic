class_name Gambler
extends Interactable
## 피의 도박 (0.20.8, 사용자 요청): 층마다 CHANCE 확률로 필드 어딘가에 도박사가 있다.
## 말 걸면 주사위 둘을 굴려 잿불(최대 1000)을 주거나 지금 체력을 깎는다(최대 지금 체력의 50%, 죽지는 않음).
## 한 층에 한 번 — 굴리고 나면 떠난다. 협동: 굴리는 모습·결과는 모두에게 보이고 상·벌은 굴린 사람만.
## 눈은 층 시드·물건 번호로 정해 모든 화면이 같은 눈을 본다.

const CHANCE := 0.1
const MIN_FLOOR := 1
const ROLL_TIME := 0.9
const BLOOD := Color("ff4a4a")
## 테스트: [눈1, 눈2]로 고정
static var forced_dice: Array = []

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
	_dice = Node2D.new()
	_dice.position = Vector2(0, -52)
	_dice.z_index = 60
	_dice.draw.connect(_draw_dice)
	add_child(_dice)


func can_use() -> bool:
	return not _used and main != null


func interact_by(me: bool) -> void:
	if _used:
		return
	_used = true
	_me = me
	if forced_dice.size() == 2:
		_d = [int(forced_dice[0]), int(forced_dice[1])]
	else:
		var rng := RandomNumberGenerator.new()
		rng.seed = main.config.arena_seed + main.floor_num * 1000 + net_id * 977
		_d = [rng.randi_range(1, 6), rng.randi_range(1, 6)]
	_roll_t = 0.0
	_board.visible = false
	Sfx.play("gem")


func _process(delta: float) -> void:
	_t += delta
	_sign.position.y = -44 + sin(_t * 3.0) * 1.5
	if not _used:
		_board.visible = main != null and main.interactions != null and main.interactions.nearest == self
		_sign.visible = not _board.visible  # 안내 글자("F 피의 도박")와 겹치지 않게
		return
	if _roll_t < 0.0:
		return
	var before := _roll_t
	_roll_t += delta
	_dice.queue_redraw()
	if before < ROLL_TIME and _roll_t >= ROLL_TIME:
		_resolve()
	if _roll_t >= ROLL_TIME + 1.6:
		_roll_t = -1.0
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
