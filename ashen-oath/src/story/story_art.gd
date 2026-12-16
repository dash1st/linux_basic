class_name StoryArt
extends Control
## 0.21 이야기 그림: 코드로 그리는 픽셀 장면 (외부 그림 없음) + 게임 안 영웅·보스 스프라이트를 크게 얹는다.
## scene: "fall" 별이 떨어지는 밤 / "seal" 여섯 기사의 봉인 / "rise" 솟아오르는 던전 / "gate" 던전 문 앞 영웅들
##        "title" 타이틀 배경 / "floor" 층 이야기(floor_key, boss) / "end_ember" "end_dawn" "end_heroes" 엔딩
## 장면은 _t(초)로 움직인다 (재·불티·별 깜빡임·떨어지는 별·가라앉는 던전).

const HERO_SPRITES := ["knight_m", "wizzard_m", "elf_m", "priest", "elf_f", "dwarf_m"]

var scene := "title"
var floor_key := 1
var boss_sprite := "big_demon"
## 엔딩에 세울 영웅 스프라이트 (협동이면 여럿)
var heroes: Array = []
var accent := Color("ff8a3a")
var _t := 0.0
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	clip_contents = true


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


func set_scene(s: String) -> void:
	scene = s
	_t = 0.0
	queue_redraw()


func _draw() -> void:
	match scene:
		"fall": _fall()
		"seal": _seal()
		"rise": _rise()
		"gate": _gate(true)
		"title": _gate(false)
		"floor": _floor()
		"end_ember": _end_ember()
		"end_dawn": _end_dawn()
		"end_heroes": _end_heroes()
		_: _gate(false)


# ─── 장면 ───

## ① 300년 전 밤: 별처럼 떨어지는 잿불, 먼 산과 성
func _fall() -> void:
	var W := size.x
	var H := size.y
	_sky([Color("070814"), Color("141236"), Color("2a1a40"), Color("4a2440")], H * 0.78)
	_stars(70, H * 0.65, 1)
	_mountains(H * 0.62, 26.0, Color("1a1428"), 3)
	_castle(Vector2(W * 0.24, H * 0.66), 1.0, Color("120e1c"))
	_mountains(H * 0.72, 14.0, Color("0e0a16"), 7)
	_ground(H * 0.78, Color("0a0810"))
	# 떨어지는 별: 오른쪽 위 → 가운데 아래 (3.5초 동안), 꼬리
	var k := fmod(_t, 4.5) / 3.5
	var a := Vector2(W * 0.92, H * 0.04)
	var b := Vector2(W * 0.56, H * 0.70)
	var head := a.lerp(b, minf(k, 1.0))
	if k < 1.0:
		for i in 40:
			var p := head - (b - a).normalized() * i * 3.0
			var al := 1.0 - i / 40.0
			var w := 3.0 if i < 10 else 2.0 if i < 24 else 1.0
			draw_rect(Rect2(p.round(), Vector2(w, w)), Color(1.0, 0.5 + 0.4 * al, 0.2 + 0.3 * al, al))
		_glow(head, 18.0, Color(1.0, 0.6, 0.2), 0.9)
		draw_rect(Rect2(head.round() - Vector2(2, 2), Vector2(4, 4)), Color(1, 1, 0.85))
	else:
		# 땅에 닿음: 번쩍
		var f := clampf(1.0 - (k - 1.0) * 1.4, 0.0, 1.0)
		_glow(b, 40.0 + 30.0 * (1.0 - f), Color(1.0, 0.5, 0.15), f)
	# 별이 떨어진 자리: 늘 남는 불빛
	_glow(b, 22.0, Color(1.0, 0.45, 0.15), 0.35 + (0.3 if k >= 1.0 else 0.0))


## ② 여섯 기사가 둘러선 봉인: 땅 밑 동굴, 바닥의 빛 고리와 룬, 가운데 잿불
## 봉인의 기사 여섯: 기사·여기사·두건 마법사·망토 기사·드워프·엘프 (실루엣이 서로 달라 보이게)
const SEAL_KNIGHTS := ["knight_m", "knight_f", "wizzard_m", "dj_caped_knight", "dwarf_m", "elf_f"]


func _seal() -> void:
	var W := size.x
	var H := size.y
	_sky([Color("06050a"), Color("120c14"), Color("1c1218")], H)
	_cave_walls(Color("1a1418"), Color("0c0a0e"))
	var c := Vector2(W * 0.5, H * 0.64)
	var rx := W * 0.30
	var ry := H * 0.13
	# 가운데 잿불 구덩이
	_glow(c, 46.0, Color(1.0, 0.4, 0.1), 0.55 + 0.1 * sin(_t * 3.0))
	_ellipse_fill(c, Vector2(20, 7), Color("2a0c06"))
	_ellipse_fill(c, Vector2(10, 3.5), Color(1.0, 0.55, 0.2))
	# 봉인 고리 (금빛, 천천히 돈다)
	_ellipse_line(c, Vector2(rx, ry), Color(1.0, 0.85, 0.4, 0.9), 64)
	_ellipse_line(c, Vector2(rx * 0.78, ry * 0.78), Color(1.0, 0.85, 0.4, 0.5), 48)
	for i in 6:
		var ang := TAU * i / 6.0 + _t * 0.15
		var q := c + Vector2(cos(ang) * rx * 0.78, sin(ang) * ry * 0.78)
		var q2 := c + Vector2(cos(ang + TAU / 3.0) * rx * 0.78, sin(ang + TAU / 3.0) * ry * 0.78)
		draw_line(q.round(), q2.round(), Color(1.0, 0.8, 0.35, 0.45), 1.0)
	# 여섯 기사 (그림자 + 금빛 테두리), 빛기둥
	var order := []
	for i in 6:
		var ang := TAU * i / 6.0 + PI / 2.0
		order.append([sin(ang), ang])
	order.sort_custom(func(x, y): return x[0] < y[0])  # 뒤쪽 기사부터
	for o in order:
		var ang: float = o[1]
		var p := c + Vector2(cos(ang) * rx, sin(ang) * ry)
		var pillar := Color(1.0, 0.9, 0.55, 0.16 + 0.06 * sin(_t * 2.0 + ang))
		draw_rect(Rect2(p.x - 4, 0, 8, p.y - 10), pillar)
		var flip := cos(ang) > 0.0
		# 0.21.1 여섯 기사가 다 같은 모습이던 것 → 저마다 다른 기사 (같은 그림 반복은 점검 11번)
		_hero_sprite(SEAL_KNIGHTS[order.find(o) % SEAL_KNIGHTS.size()], p, 2.0, Color(0.05, 0.04, 0.06), flip, Color(1.0, 0.82, 0.4, 0.9))
	_embers(14, Color(1.0, 0.6, 0.25), 3)


## ③ 300년 뒤: 잿빛 하늘, 땅을 찢고 솟는 던전 탑, 내리는 재
func _rise() -> void:
	var W := size.x
	var H := size.y
	_sky([Color("2a2628"), Color("4a3e3a"), Color("6a5446"), Color("7a5a40")], H * 0.74)
	_mountains(H * 0.60, 20.0, Color("3a3234"), 11)
	# 작은 마을 지붕들
	for i in 7:
		var x := W * (0.06 + i * 0.045)
		var hh := 6.0 + (i * 37 % 5)
		draw_colored_polygon(PackedVector2Array([Vector2(x, H * 0.74), Vector2(x, H * 0.74 - hh), Vector2(x + 6, H * 0.74 - hh - 5), Vector2(x + 12, H * 0.74 - hh), Vector2(x + 12, H * 0.74)]), Color("2a2224"))
	# 솟아오르는 탑 (처음 2초 동안 올라옴, 흔들림)
	var rise := clampf(_t / 2.2, 0.0, 1.0)
	var shake := (1.0 - rise) * sin(_t * 40.0) * 1.5
	var base_y := H * 0.76
	var top_h := H * 0.62 * (0.35 + 0.65 * ease(rise, 0.5))
	_tower(Vector2(W * 0.64 + shake, base_y), top_h, 74.0)
	# 갈라진 땅, 불빛 금
	_ground(base_y, Color("1e1816"))
	for i in 9:
		var x0 := W * 0.64 - 120.0 + i * 30.0
		var pts := PackedVector2Array()
		var y := base_y + 2.0
		var x := x0
		for s in 5:
			pts.append(Vector2(x, y))
			x += 6.0 + (i + s) % 3 * 3.0
			y += 3.0 + (s % 2) * 2.0
		draw_polyline(pts, Color(1.0, 0.45, 0.15, 0.8), 1.0)
	_dust(W * 0.64, base_y, rise)
	_ash(90, Color(0.82, 0.8, 0.78, 0.85), 18.0)


## ④ / 타이틀: 던전 문, 안에서 새어 나오는 잿불, 내리는 재 (heroes_on = 문 앞 영웅 여섯)
func _gate(heroes_on: bool) -> void:
	var W := size.x
	var H := size.y
	_sky([Color("141016"), Color("241a20"), Color("3a2626"), Color("4a2e24")], H * 0.80)
	_stars(24, H * 0.3, 5)
	_mountains(H * 0.58, 22.0, Color("1e1618"), 13)
	var gc := Vector2(W * 0.5, H * 0.80)
	_gate_arch(gc, 150.0, 120.0)
	_ground(H * 0.80, Color("140e10"))
	# 문에서 바닥으로 번지는 빛
	draw_colored_polygon(PackedVector2Array([gc + Vector2(-26, 0), gc + Vector2(26, 0), gc + Vector2(90, H * 0.2), gc + Vector2(-90, H * 0.2)]), Color(1.0, 0.45, 0.15, 0.18 + 0.04 * sin(_t * 2.5)))
	if heroes_on:
		var n := HERO_SPRITES.size()
		for i in n:
			var x := W * 0.5 + (i - (n - 1) / 2.0) * 34.0
			var y := H * 0.80 + 22.0 + absf(i - (n - 1) / 2.0) * -2.0
			_hero_sprite(HERO_SPRITES[i], Vector2(x, y), 2.0, Color(0.08, 0.06, 0.07), i >= n / 2, Color(1.0, 0.55, 0.25, 0.9))
	_embers(22, Color(1.0, 0.55, 0.2), 4)
	_ash(70, Color(0.75, 0.72, 0.72, 0.7), 14.0)


## 층 이야기 카드: 층 문양 + 보스 그림자
func _floor() -> void:
	var W := size.x
	var H := size.y
	var col := Story.floor_color(floor_key)
	draw_rect(Rect2(Vector2.ZERO, size), Color("0b090d"))
	_glow(Vector2(W * 0.5, H * 0.55), H * 0.9, col, 0.25)
	_emblem(Vector2(W * 0.5, H * 0.52), H * 0.38, floor_key, Color(col, 0.55))
	# 보스: 검은 그림자 + 층 색 테두리, 천천히 숨쉰다
	var tex := _tex(boss_sprite, int(_t * 6.0))
	if tex != null:
		var s := minf(H * 0.7 / tex.get_height(), 3.0)
		s = maxf(1.0, floorf(s))
		var by := H * 0.9 + sin(_t * 2.0) * 1.0
		_sprite_at(tex, Vector2(W * 0.5, by), s, Color(0.62, 0.55, 0.6), false, Color(col, 0.95))
	_ash(26, Color(col, 0.35), 10.0)
	# 테두리
	draw_rect(Rect2(Vector2(0.5, 0.5), size - Vector2.ONE), Color(col, 0.8), false, 1.0)


## 엔딩 ①: 부서진 봉인 고리 위에 떠 있는 불씨 — 줄어들며 하얘지고, 재가 위로 오르며 하얘진다
func _end_ember() -> void:
	var W := size.x
	var H := size.y
	_sky([Color("050407"), Color("0c0a10"), Color("16101a")], H)
	_cave_walls(Color("141016"), Color("0a080c"))
	var floor_c := Vector2(W * 0.5, H * 0.74)
	# 부서진 고리 (조각난 호)
	for i in 12:
		if i % 4 == 3:
			continue
		var a0 := TAU * i / 12.0
		var pts := PackedVector2Array()
		for k in 5:
			var a := a0 + TAU / 12.0 * k / 4.0 * 0.8
			pts.append(floor_c + Vector2(cos(a) * W * 0.22, sin(a) * H * 0.07))
		draw_polyline(pts, Color(1.0, 0.8, 0.4, 0.45), 1.0)
	var shrink := clampf(_t / 3.0, 0.0, 1.0)
	var c := Vector2(W * 0.5, H * 0.46 + sin(_t * 1.5) * 2.0)
	var col := Color(1.0, lerpf(0.45, 0.9, shrink), lerpf(0.15, 0.75, shrink))
	_glow(c, lerpf(80.0, 30.0, shrink), col, 0.8)
	draw_line(c + Vector2(0, 6), floor_c, Color(col, 0.18), 3.0)
	_ellipse_fill(floor_c, Vector2(30, 6), Color(col, 0.15))
	var r := lerpf(7.0, 3.0, shrink)
	_ellipse_fill(c, Vector2(r, r * 1.3), Color(1.0, 0.95, 0.8))
	_ellipse_fill(c + Vector2(0, -r * 0.4), Vector2(r * 0.5, r * 0.6), Color.WHITE)
	# 위로 오르며 하얘지는 재
	for i in 46:
		var x0 := W * 0.2 + _h(i * 1.3) * W * 0.6
		var sp := 8.0 + 14.0 * _h(i * 2.7)
		var y := fposmod(H * 0.8 - _h(i * 3.1) * H - _t * sp, H)
		var whit := clampf(1.0 - y / H, 0.0, 1.0)
		draw_rect(Rect2(Vector2(x0 + sin(_t + i) * 4.0, y).round(), Vector2.ONE), Color(1.0, lerpf(0.45, 1.0, whit), lerpf(0.25, 1.0, whit), 0.85))


## 엔딩 ②: 새벽, 가라앉는 던전, 재 대신 눈(빛)
func _end_dawn() -> void:
	var W := size.x
	var H := size.y
	_sky([Color("2a3a6a"), Color("6a6a9a"), Color("e0a080"), Color("ffd08a")], H * 0.72)
	_glow(Vector2(W * 0.5, H * 0.72), 90.0, Color(1.0, 0.85, 0.5), 0.6)
	_ellipse_fill(Vector2(W * 0.5, H * 0.72), Vector2(22, 22), Color(1.0, 0.92, 0.7))
	_mountains(H * 0.66, 18.0, Color("4a4a6a"), 17)
	var sink := clampf(_t / 4.0, 0.0, 1.0)
	var base_y := H * 0.74
	_tower(Vector2(W * 0.3, base_y), H * 0.5 * (1.0 - 0.7 * sink), 54.0, true)
	_ground(base_y, Color("2a3a2a"))
	# 풀싹
	for i in 40:
		var x := fmod(i * 61.7, W)
		var y := base_y + 3.0 + fmod(i * 23.3, H - base_y - 6.0)
		if fmod(_t * 0.5 + i * 0.1, 1.0) < 0.5 + sink * 0.5:
			draw_rect(Rect2(Vector2(x, y).round(), Vector2(1, 2)), Color("6ac05a"))
	_dust(W * 0.3, base_y, 1.0 - sink)
	_ash(60, Color(1.0, 1.0, 0.95, 0.85), 9.0)


## 엔딩 ③: 언덕 위 영웅(들), 빛줄기
func _end_heroes() -> void:
	var W := size.x
	var H := size.y
	_sky([Color("3a5a9a"), Color("8aa0d0"), Color("f0c8a0")], H * 0.78)
	var o := Vector2(W * 0.5, -H * 0.35)
	for i in 9:
		var a := PI / 2.0 + (i - 4) * 0.13 + sin(_t * 0.4 + i) * 0.015
		var w := 0.025 + 0.015 * _h(i)
		draw_colored_polygon(PackedVector2Array([o, o + Vector2.from_angle(a - w) * H * 1.6, o + Vector2.from_angle(a + w) * H * 1.6]), Color(1.0, 0.95, 0.8, 0.06 + 0.03 * sin(_t + i)))
	_mountains(H * 0.70, 14.0, Color("5a6a8a"), 19)
	# 언덕
	var hill := PackedVector2Array()
	for i in 33:
		var x := W * i / 32.0
		hill.append(Vector2(x, H * 0.78 - 26.0 * exp(-pow((x - W * 0.5) / (W * 0.28), 2.0))))
	hill.append(Vector2(W, H))
	hill.append(Vector2(0, H))
	draw_colored_polygon(hill, Color("3a5a3a"))
	var list: Array = heroes if not heroes.is_empty() else ["knight_m"]
	var n := list.size()
	for i in n:
		var x := W * 0.5 + (i - (n - 1) / 2.0) * 30.0
		var y := H * 0.78 - 26.0 * exp(-pow((x - W * 0.5) / (W * 0.28), 2.0)) + 1.0
		_hero_sprite(String(list[i]), Vector2(x, y), 3.0, Color.WHITE, i < n / 2.0 - 0.1, Color(1.0, 0.95, 0.8, 0.6))
	_ash(50, Color(1.0, 1.0, 1.0, 0.8), 8.0)


# ─── 그리기 도구 ───

## 하늘: 색 정류장 사이를 잘게 나눈 띠 + 띠 경계 점무늬 (픽셀 그림 느낌의 부드러운 그러데이션)
func _sky(cols: Array, bottom: float) -> void:
	var n := cols.size()
	draw_rect(Rect2(Vector2.ZERO, size), cols[n - 1])
	var bands := 18
	var bh := ceilf(bottom / bands)
	var prev: Color = cols[0]
	for i in bands:
		var k := float(i) / (bands - 1) * (n - 1)
		var j := mini(int(k), n - 2)
		var col: Color = (cols[j] as Color).lerp(cols[j + 1], k - j)
		var y := i * bh
		draw_rect(Rect2(0, y, size.x, bh + 1.0), col)
		if i > 0:
			for x in range(0, int(size.x), 2):
				draw_rect(Rect2(x + (i % 2), y, 1, 1), prev)
		prev = col


## 0~1 고른 난수 (자리마다 같은 값 — 줄무늬가 안 생기게)
static func _h(i: float) -> float:
	var v := sin(i * 12.9898 + 78.233) * 43758.5453
	return v - floorf(v)


func _stars(n: int, max_y: float, seed_value: int) -> void:
	for i in n:
		var p := Vector2(_h(i * 1.9 + seed_value * 7.0) * size.x, _h(i * 3.3 + seed_value) * max_y)
		var tw := 0.5 + 0.5 * sin(_t * (1.0 + 2.0 * _h(i + 0.5)) + i)
		draw_rect(Rect2(p.round(), Vector2.ONE), Color(1, 1, 0.9, 0.3 + 0.6 * tw))


func _mountains(base: float, amp: float, col: Color, seed_value: int) -> void:
	_rng.seed = seed_value * 104729
	var pts := PackedVector2Array([Vector2(0, size.y)])
	var x := 0.0
	var y := base - _rng.randf() * amp
	while x <= size.x + 8.0:
		pts.append(Vector2(x, y))
		x += 6.0 + _rng.randf() * 10.0
		y = clampf(y + _rng.randf_range(-amp * 0.4, amp * 0.4), base - amp, base)
	pts.append(Vector2(size.x, size.y))
	draw_colored_polygon(pts, col)


func _ground(y: float, col: Color) -> void:
	draw_rect(Rect2(0, y, size.x, size.y - y), col)


func _castle(foot: Vector2, s: float, col: Color) -> void:
	draw_rect(Rect2(foot + Vector2(-20, -14) * s, Vector2(40, 14) * s), col)
	for tx in [-22.0, -4.0, 14.0]:
		draw_rect(Rect2(foot + Vector2(tx, -26) * s, Vector2(8, 26) * s), col)
		for k in 2:
			draw_rect(Rect2(foot + Vector2(tx + k * 5, -29) * s, Vector2(3, 3) * s), col)
	draw_rect(Rect2(foot + Vector2(-1, -10) * s, Vector2(2, 3) * s), Color(1.0, 0.8, 0.4, 0.8))


## 던전 탑: 돌 벽돌 + 불빛 금 (calm = 엔딩의 식은 탑)
func _tower(foot: Vector2, h: float, w: float, calm: bool = false) -> void:
	var stone := Color("3a2e2e") if not calm else Color("5a5866")
	var dark := Color("241c1e") if not calm else Color("3a3a48")
	var pts := PackedVector2Array([foot + Vector2(-w * 0.5, 0), foot + Vector2(-w * 0.36, -h), foot + Vector2(-w * 0.12, -h - 14), foot + Vector2(0, -h - 4), foot + Vector2(w * 0.14, -h - 18), foot + Vector2(w * 0.38, -h), foot + Vector2(w * 0.5, 0)])
	draw_colored_polygon(pts, stone)
	# 벽돌 줄
	var rows := int(h / 8.0)
	for r in rows:
		var y := foot.y - r * 8.0 - 8.0
		var k := (foot.y - y) / h
		var half := lerpf(w * 0.5, w * 0.37, k)
		draw_line(Vector2(foot.x - half, y), Vector2(foot.x + half, y), dark, 1.0)
		var off := 0.0 if r % 2 == 0 else 6.0
		var x := foot.x - half + off
		while x < foot.x + half:
			draw_line(Vector2(x, y), Vector2(x, y + 8.0), dark, 1.0)
			x += 12.0
	if not calm:
		# 불빛 창문과 금
		for i in 5:
			var y := foot.y - h * (0.2 + i * 0.15)
			var x := foot.x + (i % 2 * 2 - 1) * w * 0.12
			draw_rect(Rect2(Vector2(x - 2, y - 4).round(), Vector2(4, 6)), Color(1.0, 0.5 + 0.2 * sin(_t * 3.0 + i), 0.15))
		var crack := PackedVector2Array()
		for i in 8:
			crack.append(foot + Vector2(sin(i * 1.7) * w * 0.15, -h * i / 8.0))
		draw_polyline(crack, Color(1.0, 0.4, 0.1, 0.7 + 0.2 * sin(_t * 4.0)), 1.0)
		_glow(foot + Vector2(0, -h - 6), 20.0, Color(1.0, 0.4, 0.1), 0.35)


## 던전 문: 돌 아치 + 안쪽 잿불 빛
func _gate_arch(foot: Vector2, w: float, h: float) -> void:
	var stone := Color("3a3032")
	var dark := Color("221a1c")
	draw_rect(Rect2(foot + Vector2(-w * 0.5, -h), Vector2(w, h)), stone)
	# 위 톱니
	for i in int(w / 14.0) + 1:
		draw_rect(Rect2(foot + Vector2(-w * 0.5 + i * 14.0, -h - 8), Vector2(8, 8)), stone)
	# 벽돌
	for r in int(h / 8.0):
		var y := foot.y - h + r * 8.0
		draw_line(Vector2(foot.x - w * 0.5, y), Vector2(foot.x + w * 0.5, y), dark, 1.0)
		var x := foot.x - w * 0.5 + (0.0 if r % 2 == 0 else 7.0)
		while x < foot.x + w * 0.5:
			draw_line(Vector2(x, y), Vector2(x, y + 8.0), dark, 1.0)
			x += 14.0
	# 아치 구멍
	var ow := w * 0.36
	var oh := h * 0.72
	var hole := PackedVector2Array()
	hole.append(foot + Vector2(-ow * 0.5, 0))
	for i in 13:
		var a := PI + PI * i / 12.0
		hole.append(foot + Vector2(cos(a) * ow * 0.5, -oh + ow * 0.5 + sin(a) * ow * 0.5))
	hole.append(foot + Vector2(ow * 0.5, 0))
	draw_colored_polygon(hole, Color("1a0806"))
	var inner := Color(1.0, 0.42, 0.12, 0.55 + 0.12 * sin(_t * 2.2))
	_glow(foot + Vector2(0, -oh * 0.35), ow * 0.9, Color(1.0, 0.45, 0.12), 0.5)
	draw_colored_polygon(hole, Color(inner, 0.35))
	draw_polyline(hole, Color("5a4a44"), 2.0)
	# 문 위 맹세 문양 (여섯 점 고리)
	var em := foot + Vector2(0, -oh - 10)
	_ellipse_line(em, Vector2(7, 7), Color(1.0, 0.8, 0.35, 0.9), 16)
	for i in 6:
		var a := TAU * i / 6.0 - PI / 2.0
		draw_rect(Rect2((em + Vector2.from_angle(a) * 7.0).round() - Vector2.ONE * 0.5, Vector2(2, 2)), Color(1.0, 0.85, 0.4))
	# 횃불 둘
	for sx in [-1.0, 1.0]:
		var tp := foot + Vector2(sx * (ow * 0.5 + 16.0), -oh * 0.55)
		draw_rect(Rect2(tp + Vector2(-1, 0), Vector2(2, 8)), Color("4a3020"))
		_glow(tp, 14.0, Color(1.0, 0.6, 0.2), 0.5 + 0.15 * sin(_t * 9.0 + sx))
		draw_rect(Rect2(tp + Vector2(-1, -4 - sin(_t * 12.0 + sx)), Vector2(3, 4)), Color(1.0, 0.75, 0.3))


func _cave_walls(col: Color, dark: Color) -> void:
	_rng.seed = 424242
	var top := PackedVector2Array([Vector2(0, 0)])
	var x := 0.0
	while x <= size.x + 10.0:
		top.append(Vector2(x, 14.0 + _rng.randf() * 26.0))
		x += 10.0 + _rng.randf() * 14.0
	top.append(Vector2(size.x, 0))
	draw_colored_polygon(top, dark)
	for sx in [0.0, 1.0]:
		var side := PackedVector2Array()
		var edge := 0.0 if sx == 0.0 else size.x
		side.append(Vector2(edge, 0))
		for i in 12:
			var y := size.y * i / 11.0
			var d := 30.0 + _rng.randf() * 26.0
			side.append(Vector2(edge + (d if sx == 0.0 else -d), y))
		side.append(Vector2(edge, size.y))
		draw_colored_polygon(side, col)
	_ground(size.y * 0.84, dark)


## 층 문양: 바깥 고리 + 층마다 다른 가운데 그림
func _emblem(c: Vector2, r: float, key: int, col: Color) -> void:
	_ellipse_line(c, Vector2(r, r), col, 48)
	_ellipse_line(c, Vector2(r * 0.86, r * 0.86), Color(col, col.a * 0.6), 40)
	for i in 6:
		var a := TAU * i / 6.0 - PI / 2.0 + _t * 0.1
		var lit := i < key or key == 7
		_ellipse_fill(c + Vector2.from_angle(a) * r * 0.93, Vector2(2, 2), col if lit else Color(col, 0.25))
	var g := r * 0.5
	match key:
		1:  # 거미줄
			for i in 8:
				draw_line(c, c + Vector2.from_angle(TAU * i / 8.0) * g, col, 1.0)
			for k in 3:
				_ellipse_line(c, Vector2.ONE * g * (k + 1) / 3.0, col, 8)
		2:  # 돌 룬 (네모 안 마름모)
			draw_rect(Rect2(c - Vector2.ONE * g * 0.7, Vector2.ONE * g * 1.4), col, false, 1.0)
			draw_polyline(PackedVector2Array([c + Vector2(0, -g), c + Vector2(g, 0), c + Vector2(0, g), c + Vector2(-g, 0), c + Vector2(0, -g)]), col, 1.0)
		3:  # 해골 눈
			_ellipse_line(c + Vector2(0, -g * 0.1), Vector2(g * 0.7, g * 0.65), col, 20)
			_ellipse_fill(c + Vector2(-g * 0.28, -g * 0.15), Vector2(g * 0.16, g * 0.16), col)
			_ellipse_fill(c + Vector2(g * 0.28, -g * 0.15), Vector2(g * 0.16, g * 0.16), col)
			draw_line(c + Vector2(-g * 0.3, g * 0.45), c + Vector2(g * 0.3, g * 0.45), col, 1.0)
		4:  # 부러진 칼
			draw_line(c + Vector2(0, g), c + Vector2(0, -g * 0.2), col, 2.0)
			draw_line(c + Vector2(2, -g * 0.35), c + Vector2(4, -g), col, 2.0)
			draw_line(c + Vector2(-g * 0.4, g * 0.45), c + Vector2(g * 0.4, g * 0.45), col, 2.0)
		5:  # 물방울 (썩은 생명)
			var drop := PackedVector2Array()
			for i in 17:
				var a := PI * 2.0 * i / 16.0
				var rr := g * 0.6 * (1.0 - 0.45 * maxf(0.0, -sin(a)))
				drop.append(c + Vector2(cos(a) * rr, -sin(a) * rr * 1.3 + g * 0.1))
			drop[4] = c + Vector2(0, -g)
			draw_polyline(drop, col, 1.0)
		6:  # 불꽃
			var fl := PackedVector2Array([c + Vector2(-g * 0.5, g * 0.6), c + Vector2(-g * 0.6, 0), c + Vector2(-g * 0.2, -g * 0.4), c + Vector2(0, -g), c + Vector2(g * 0.2, -g * 0.3), c + Vector2(g * 0.6, -g * 0.1), c + Vector2(g * 0.5, g * 0.6), c + Vector2(-g * 0.5, g * 0.6)])
			draw_polyline(fl, col, 1.0)
		7:  # 저울
			draw_line(c + Vector2(0, -g), c + Vector2(0, g), col, 1.0)
			draw_line(c + Vector2(-g, -g * 0.5), c + Vector2(g, -g * 0.5), col, 1.0)
			for sx in [-1.0, 1.0]:
				_ellipse_line(c + Vector2(sx * g, 0), Vector2(g * 0.3, g * 0.12), col, 12)
		_:  # 깊은 아래: 나선
			var sp := PackedVector2Array()
			for i in 40:
				var a := i * 0.4 + _t
				sp.append(c + Vector2.from_angle(a) * g * i / 40.0)
			draw_polyline(sp, col, 1.0)


## 아래로 내리는 재 (자리마다 고른 난수 + 시간)
func _ash(n: int, col: Color, speed: float) -> void:
	for i in n:
		var x0 := _h(i * 1.31) * size.x
		var y0 := _h(i * 2.17 + 5.0) * size.y
		var sp := speed * (0.6 + 0.8 * _h(i * 3.7 + 1.0))
		var y := fmod(y0 + _t * sp, size.y + 4.0) - 2.0
		var x := fposmod(x0 + sin(_t * 0.8 + i) * 6.0 + _t * sp * 0.3, size.x)
		var big := _h(i * 5.3) < 0.2
		draw_rect(Rect2(Vector2(x, y).round(), Vector2(2, 2) if big else Vector2.ONE), col)


## 위로 오르는 불티
func _embers(n: int, col: Color, seed_value: int) -> void:
	for i in n:
		var x0 := _h(i * 1.7 + seed_value * 31.0) * size.x
		var sp := 8.0 + 12.0 * _h(i * 4.1 + seed_value)
		var y := size.y - fmod(_h(i * 2.9 + seed_value) * size.y + _t * sp, size.y)
		var x := x0 + sin(_t * 1.3 + i) * 5.0
		var a := clampf(y / size.y, 0.0, 1.0)
		draw_rect(Rect2(Vector2(x, y).round(), Vector2.ONE), Color(col, a * (0.5 + 0.5 * sin(_t * 6.0 + i))))


## 먼지 구름 (솟는·가라앉는 탑 발치)
func _dust(cx: float, y: float, k: float) -> void:
	if k <= 0.01:
		return
	for i in 14:
		var x := cx + (i - 7) * 9.0 + sin(_t * 2.0 + i) * 3.0
		var r := (5.0 + fmod(i * 3.7, 6.0)) * k
		_ellipse_fill(Vector2(x, y - r * 0.3), Vector2(r, r * 0.6), Color(0.5, 0.45, 0.42, 0.5 * k))


## 부드러운 빛 (겹친 원)
func _glow(c: Vector2, r: float, col: Color, strength: float) -> void:
	for i in 6:
		var k := 1.0 - i / 6.0
		draw_circle(c, r * k, Color(col.r, col.g, col.b, strength * 0.12))


func _ellipse_fill(c: Vector2, r: Vector2, col: Color) -> void:
	if r.x < 0.5 or r.y < 0.5:
		return
	var pts := PackedVector2Array()
	for i in 20:
		var a := TAU * i / 20.0
		pts.append(c + Vector2(cos(a) * r.x, sin(a) * r.y))
	draw_colored_polygon(pts, col)


func _ellipse_line(c: Vector2, r: Vector2, col: Color, seg: int) -> void:
	var pts := PackedVector2Array()
	for i in seg + 1:
		var a := TAU * i / seg
		pts.append(c + Vector2(cos(a) * r.x, sin(a) * r.y))
	draw_polyline(pts, col, 1.0)


## 스프라이트 한 장 (이름 + 프레임). 없으면 null
static func _tex(sprite: String, frame: int) -> Texture2D:
	if ProcArt.has(sprite):
		var sf := ProcArt.frames(sprite)
		return sf.get_frame_texture("run", frame % sf.get_frame_count("run"))
	for anim in ["_idle_anim", "_anim", "_run_anim"]:
		var names := SpriteAtlas.frame_names(sprite + anim)
		if not names.is_empty():
			return SpriteAtlas.texture(names[frame % names.size()])
	return null


func _hero_sprite(sprite: String, foot: Vector2, s: float, mod: Color, flip: bool, rim: Color) -> void:
	var tex := _tex(sprite, int(_t * 6.0))
	if tex != null:
		_sprite_at(tex, foot, s, mod, flip, rim)


## 발 위치 기준으로 스프라이트 (rim = 뒤에서 비치는 빛 테두리, 한 색으로 칠한 그림을 둘레에 찍음)
func _sprite_at(tex: Texture2D, foot: Vector2, s: float, mod: Color, flip: bool, rim: Color) -> void:
	var sz := tex.get_size()
	var sx := -s if flip else s
	if rim.a > 0.0:
		var solid := _solid(tex)
		if solid != null:
			for o in [Vector2(-1, 0), Vector2(1, 0), Vector2(0, -1), Vector2(0, 1)]:
				draw_set_transform(foot.round() + o, 0.0, Vector2(sx, s))
				draw_texture(solid, Vector2(-sz.x / 2.0, -sz.y), rim)
	draw_set_transform(foot.round(), 0.0, Vector2(sx, s))
	if mod.v < 0.15 and mod.a > 0.0:
		var solid2 := _solid(tex)
		draw_texture(solid2 if solid2 != null else tex, Vector2(-sz.x / 2.0, -sz.y), mod)
	else:
		draw_texture(tex, Vector2(-sz.x / 2.0, -sz.y), mod)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


static var _solids := {}


## 흰색 한 색 그림 (알파만 남김) — modulate로 아무 색 실루엣·테두리
static func _solid(tex: Texture2D) -> Texture2D:
	var key := tex.get_instance_id()
	if _solids.has(key):
		return _solids[key]
	var img := tex.get_image()
	if img == null:
		_solids[key] = null
		return null
	img = img.duplicate()
	if img.is_compressed():
		img.decompress()
	img.convert(Image.FORMAT_RGBA8)
	for y in img.get_height():
		for x in img.get_width():
			var a := img.get_pixel(x, y).a
			img.set_pixel(x, y, Color(1, 1, 1, 1.0 if a > 0.3 else 0.0))
	var t := ImageTexture.create_from_image(img)
	_solids[key] = t
	return t
