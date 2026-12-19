class_name BindQTE
extends Control
## 0.23 사슬 속박 퍼즐 (사용자 요청 "특정 몬스터를 만나면 제시된 랜덤 패턴키를 풀어야 한다던가").
## 사슬 망자(EnemyDef.special = "bind")에게 맞으면 제자리에 묶이고(Player.bound_t), 화면 아래에 랜덤 화살표 COUNT개가 뜬다.
## 이동 입력(방향키·WASD·패드·휴대폰 조이스틱)을 한 번씩 튕겨 차례대로 맞추면 풀린다.
## - 맞으면 다음 칸, 틀리면 처음부터 (빨갛게 흔들림)
## - 다 맞히면 "탈출!" + 둘레 적을 밀쳐 냄. 빨리 풀수록 좋다 (묶인 동안 적이 계속 때린다)
## - TIME 안에 못 풀면 최대 체력 15%를 잃고 풀림 (쓰러뜨리지는 않음)
## - 풀린 뒤 GRACE초 동안은 다시 묶이지 않는다

const TIME := 3.6
const GRACE := 4.0
const DIRS := [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]

var main: Main
var seq: Array[Vector2] = []
var done := 0
var left := 0.0
var _prev := Vector2.ZERO
var _shake := 0.0
var _grace := 0.0
var active := false


static func attach(m: Main) -> BindQTE:
	var q := BindQTE.new()
	q.name = "BindQTE"
	q.main = m
	q.set_anchors_preset(Control.PRESET_FULL_RECT)
	q.mouse_filter = Control.MOUSE_FILTER_IGNORE
	m.hud.add_child(q)
	m.player.bind_requested.connect(q.start)
	return q


## 묶기 시작 (Player.bind_requested). 이미 묶였거나 막 풀렸으면 무시
func start(_by: Node = null) -> void:
	if active or _grace > 0.0 or main.player.dead:
		return
	var n := 4 + mini(int(Calamity.cap_minutes()), 3)  # 만렙에서 오래 버틸수록 길어진다 (최대 7)
	seq.clear()
	for i in n:
		seq.append(DIRS.pick_random())
	done = 0
	left = TIME + 0.25 * (n - 4)
	_prev = main.player.read_input().normalized().round() if main.player.read_input().length() > 0.5 else Vector2.ZERO
	active = true
	main.player.bound_t = left + 0.1
	main.screen_fx.cutin("사슬에 묶였다! 화살표대로 움직여라", Color("c79bff"), 0.5)
	Sfx.play("hurt")
	queue_redraw()


func _process(delta: float) -> void:
	if _grace > 0.0:
		_grace -= delta
	if not active:
		return
	var p := main.player
	if p.dead:
		_end(false, true)
		return
	_shake = maxf(0.0, _shake - delta)
	left -= delta
	p.bound_t = maxf(p.bound_t, 0.1)
	var v := p.read_input()
	var now := Vector2.ZERO
	if v.length() > 0.55:
		now = Vector2(signf(v.x), 0.0) if absf(v.x) >= absf(v.y) else Vector2(0.0, signf(v.y))
	if now != Vector2.ZERO and now != _prev:
		if now == seq[done]:
			done += 1
			Sfx.play("gem")
			if done >= seq.size():
				_end(true)
				return
		else:
			done = 0
			_shake = 0.25
			Sfx.play("hit")
	_prev = now
	if left <= 0.0:
		_end(false)
		return
	queue_redraw()


func _end(ok: bool, silent: bool = false) -> void:
	active = false
	_grace = GRACE
	var p := main.player
	p.bound_t = 0.0
	queue_redraw()
	if silent:
		return
	if ok:
		Fx.text(main.fx_layer, p.body_center() - Vector2(0, 22), "탈출!", Color("c79bff"), 11)
		Fx.ring(main.fx_layer, p.body_center(), 46.0, Color(1.4, 0.8, 2.2), 0.35)
		for e in main.enemies.in_radius(p.global_position, 60.0):
			if not (e is Boss):
				e.knock = (e.global_position - p.global_position).normalized() * 260.0
				e.stun_t = maxf(e.stun_t, 0.6)
		Sfx.play("explode")
	else:
		p.lose_hp_pct(0.15)
		Fx.text(main.fx_layer, p.body_center() - Vector2(0, 22), "사슬에 조였다", Color("ff6b6b"), 10)


func _draw() -> void:
	if not active:
		return
	var vp := get_viewport_rect().size
	var cell := 22.0
	var w := cell * seq.size() + 16.0
	var off := Vector2(sin(_shake * 80.0) * 4.0 * signf(_shake), 0.0)
	var origin := Vector2((vp.x - w) * 0.5, vp.y * 0.68) + off
	draw_rect(Rect2(origin, Vector2(w, cell + 22.0)), Color(0.05, 0.03, 0.1, 0.82))
	draw_rect(Rect2(origin, Vector2(w, cell + 22.0)), Color(0.78, 0.6, 1.0), false, 1.0)
	for i in seq.size():
		var c := origin + Vector2(8.0 + cell * i + cell * 0.5, 8.0 + cell * 0.5)
		var col := Color(0.55, 1.0, 0.6) if i < done else (Color(1.0, 0.95, 0.6) if i == done else Color(0.7, 0.65, 0.8))
		if _shake > 0.0 and i == 0:
			col = Color(1.0, 0.4, 0.4)
		_arrow(c, seq[i], cell * 0.36, col)
	# 남은 시간 막대
	var total := TIME + 0.25 * (seq.size() - 4)
	var k := clampf(left / total, 0.0, 1.0)
	draw_rect(Rect2(origin + Vector2(6, cell + 14.0), Vector2((w - 12.0) * k, 3.0)), Color(1.0, 0.45, 0.4) if k < 0.35 else Color(0.78, 0.6, 1.0))


func _arrow(c: Vector2, d: Vector2, s: float, col: Color) -> void:
	var side := Vector2(-d.y, d.x)
	var tip := c + d * s
	var back := c - d * s
	draw_colored_polygon(PackedVector2Array([tip, c + side * s * 0.9, c + side * s * 0.35, back + side * s * 0.35, back - side * s * 0.35, c - side * s * 0.35, c - side * s * 0.9]), col)
