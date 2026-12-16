class_name ProcIcons
## 0.20.5 코드로 그린 16x16 아이콘 (피드백: "힘의 반지인데 왜 도끼 그림?" — 0x72 시트에 반지·장갑·장화·성배 같은
## 그림이 없어 아무 그림이나 쓰던 것들). 이름은 "pi_"로 시작하고, SpriteAtlas.texture("pi_...")로 꺼낸다.
## 다 그린 뒤 겉에 어두운 테두리를 둘러 0x72 그림과 비슷하게 보이게 한다.

const SIZE := 16
const NAMES := [
	"pi_ring_might", "pi_twin_ring", "pi_rosary", "pi_magnet", "pi_charm", "pi_glove", "pi_chalice", "pi_boots",
	"pi_whetstone", "pi_shield", "pi_frost", "pi_halo", "pi_shuriken", "pi_spikes", "pi_trap", "pi_bolt",
	"pi_fireball", "pi_shield_gold", "pi_sun", "pi_halo_gold", "pi_bolt_storm", "pi_crown_ice", "pi_spikes_big",
	"pi_shuriken_dark", "pi_lance_gold", "pi_chain", "pi_chain_gold", "pi_bomb", "pi_acid", "pi_cloud", "pi_bell", "pi_hawk", "pi_coil",
]

const GOLD := Color("d9b44a")
const GOLD_HI := Color("ffe08a")
const GOLD_LO := Color("9a7428")
const STEEL := Color("aab4c4")
const STEEL_HI := Color("e4ecf5")
const STEEL_LO := Color("6a7384")
const OUTLINE := Color("1a1420")

static var _cache := {}


static func has(name: String) -> bool:
	return name.begins_with("pi_") and NAMES.has(name)


static func texture(name: String) -> ImageTexture:
	if not _cache.has(name):
		_cache[name] = ImageTexture.create_from_image(image(name))
	return _cache[name]


static func image(name: String) -> Image:
	var img := Image.create(SIZE, SIZE, false, Image.FORMAT_RGBA8)
	match name:
		"pi_ring_might": _ring(img, Vector2(8, 10.5), Color("ff4a4a"), GOLD, GOLD_HI)
		"pi_twin_ring":
			_ring(img, Vector2(5.5, 10.5), Color("6ab8ff"), STEEL, STEEL_HI, 0.8)
			_ring(img, Vector2(10.5, 9.5), Color("ff6ad0"), GOLD, GOLD_HI, 0.8)
		"pi_rosary": _rosary(img)
		"pi_magnet": _magnet(img)
		"pi_charm": _charm(img)
		"pi_glove": _glove(img)
		"pi_chalice": _chalice(img)
		"pi_boots": _boots(img)
		"pi_whetstone": _whetstone(img)
		"pi_shield": _shield(img, STEEL, STEEL_HI, STEEL_LO, Color("c03a3a"))
		"pi_shield_gold": _shield(img, GOLD, GOLD_HI, GOLD_LO, Color("fff3c4"))
		"pi_frost": _snowflake(img, Color("9fe4ff"), Color("e8fbff"))
		"pi_crown_ice": _crown(img)
		"pi_halo": _halo(img, GOLD, GOLD_HI, false)
		"pi_halo_gold": _halo(img, GOLD_HI, Color.WHITE, true)
		"pi_shuriken": _shuriken(img, STEEL, STEEL_HI, STEEL_LO)
		"pi_shuriken_dark": _shuriken(img, Color("7a4ab0"), Color("c9a8ff"), Color("3a2058"))
		"pi_spikes": _spikes(img, 3)
		"pi_spikes_big": _spikes(img, 5)
		"pi_trap": _trap(img)
		"pi_bolt": _bolt(img, false)
		"pi_bolt_storm": _bolt(img, true)
		"pi_fireball": _fireball(img)
		"pi_sun": _sun(img)
		"pi_lance_gold": _lance(img)
		"pi_chain": _chain(img, GOLD, GOLD_HI, false)
		"pi_chain_gold": _chain(img, GOLD_HI, Color.WHITE, true)
		"pi_bomb": _bomb(img)
		"pi_acid": _acid(img)
		"pi_cloud": _cloud(img)
		"pi_bell": _bell(img)
		"pi_hawk": _hawk(img)
		"pi_coil": _coil(img)
	_outline(img)
	return img


# ─── 그림 ───

static func _ring(img: Image, c: Vector2, gem: Color, band: Color, hi: Color, k: float = 1.0) -> void:
	_ellipse(img, c, Vector2(4.6, 3.6) * k, band)
	_ellipse(img, c + Vector2(0, 0.3), Vector2(2.8, 2.0) * k, Color(0, 0, 0, 0), true)
	_px(img, int(c.x - 3.5 * k), int(c.y - 1), hi)
	_px(img, int(c.x - 2.5 * k), int(c.y - 2.5 * k), hi)
	_ellipse(img, c - Vector2(0, 4.6 * k), Vector2(2.4, 2.1) * k, gem)
	_px(img, int(c.x - 1), int(c.y - 5.5 * k), Color(1, 1, 1, 0.95))


static func _rosary(img: Image) -> void:
	var bead := Color("8a5a3a")
	for i in 10:
		var a := -PI / 2.0 + TAU * i / 10.0
		var p := Vector2(8, 6.5) + Vector2(cos(a) * 5.0, sin(a) * 4.2)
		var col := Color("5ab0ff") if i % 3 == 0 else bead
		_ellipse(img, p, Vector2(1.0, 1.0), col)
	# 아래에 매달린 십자가
	_line(img, Vector2(8, 11), Vector2(8, 15), GOLD, 1)
	_line(img, Vector2(6, 12), Vector2(10, 12), GOLD, 1)
	_px(img, 8, 11, GOLD_HI)


static func _magnet(img: Image) -> void:
	var red := Color("e04040")
	var red_hi := Color("ff8a7a")
	_ellipse(img, Vector2(8, 8), Vector2(6, 6), red)
	_ellipse(img, Vector2(8, 8), Vector2(3, 3), Color(0, 0, 0, 0), true)
	_rect(img, 2, 8, 13, 8, Color(0, 0, 0, 0), true)
	_rect(img, 2, 8, 3, 4, red)
	_rect(img, 11, 8, 3, 4, red)
	_rect(img, 2, 12, 3, 3, STEEL)
	_rect(img, 11, 12, 3, 3, STEEL)
	_px(img, 3, 4, red_hi)
	_px(img, 4, 3, red_hi)
	_px(img, 2, 12, STEEL_HI)
	_px(img, 11, 12, STEEL_HI)


static func _charm(img: Image) -> void:
	_line(img, Vector2(3, 1), Vector2(8, 7), GOLD, 1)
	_line(img, Vector2(13, 1), Vector2(8, 7), GOLD, 1)
	var blue := Color("3a8aff")
	for y in range(7, 15):
		var w := 4 - absi(y - 10)
		w = maxi(w, 0) if y > 10 else mini(y - 6, 3)
		_rect(img, 8 - w, y, w * 2 + 1, 1, blue)
	_px(img, 7, 9, Color("bfe0ff"))
	_px(img, 7, 10, Color("bfe0ff"))
	_px(img, 8, 8, GOLD_HI)


static func _glove(img: Image) -> void:
	var lea := Color("a8743e")
	var lea_hi := Color("d8a868")
	var lea_lo := Color("6e4622")
	_rect(img, 4, 6, 8, 7, lea)
	for i in 4:
		_rect(img, 4 + i * 2, 2 + (1 if i == 0 or i == 3 else 0), 2, 5, lea if i % 2 == 0 else lea_hi)
	_rect(img, 2, 7, 2, 4, lea)  # 엄지
	_rect(img, 3, 12, 10, 3, lea_lo)  # 손목 띠
	_rect(img, 3, 12, 10, 1, GOLD)
	_px(img, 5, 7, lea_hi)
	_px(img, 6, 8, lea_hi)


static func _chalice(img: Image) -> void:
	_ellipse(img, Vector2(8, 5), Vector2(5.2, 3.6), GOLD)
	_rect(img, 3, 1, 11, 4, Color(0, 0, 0, 0), true)
	_ellipse(img, Vector2(8, 4.6), Vector2(4.4, 1.2), Color("c02848"))  # 성수 (붉은 포도주)
	_rect(img, 7, 8, 2, 4, GOLD)
	_ellipse(img, Vector2(8, 13), Vector2(4, 1.6), GOLD)
	_px(img, 4, 6, GOLD_HI)
	_px(img, 5, 7, GOLD_HI)
	_px(img, 7, 9, GOLD_HI)


static func _boots(img: Image) -> void:
	var lea := Color("4a7a4a")
	var lea_hi := Color("7ab87a")
	_rect(img, 6, 2, 5, 9, lea)
	_rect(img, 6, 10, 8, 3, lea)
	_rect(img, 6, 13, 9, 2, Color("3a2a1e"))  # 밑창
	_rect(img, 6, 2, 5, 1, lea_hi)
	_px(img, 7, 4, lea_hi)
	_px(img, 7, 5, lea_hi)
	# 바람 날개
	var w := Color("e8f4ff")
	_line(img, Vector2(1, 4), Vector2(5, 6), w, 1)
	_line(img, Vector2(1, 7), Vector2(5, 8), w, 1)
	_line(img, Vector2(2, 10), Vector2(5, 10), w, 1)


static func _whetstone(img: Image) -> void:
	var g := Color("8a8a96")
	for i in 9:
		var p := Vector2(3 + i, 12 - i)
		_ellipse(img, p, Vector2(2.2, 2.2), g)
	for i in 8:
		_px(img, 3 + i, 10 - i, Color("c8c8d4"))
	# 불꽃 (날을 갈 때 튀는)
	_px(img, 13, 2, GOLD_HI)
	_px(img, 14, 1, Color.WHITE)
	_px(img, 12, 4, GOLD_HI)
	_px(img, 14, 4, GOLD)


static func _shield(img: Image, base: Color, hi: Color, lo: Color, mark: Color) -> void:
	for y in range(2, 15):
		var half := 6.0 if y < 9 else 6.0 - (y - 8) * 1.0
		if half < 0.5:
			half = 0.5
		_rect(img, int(8 - half), y, int(half * 2), 1, base)
	for y in range(3, 13):
		_px(img, 4 if y < 9 else 4 + (y - 8), y, hi)
	_rect(img, 7, 4, 2, 7, mark)
	_rect(img, 5, 6, 6, 2, mark)
	_rect(img, 2, 2, 12, 1, lo)


static func _snowflake(img: Image, col: Color, hi: Color) -> void:
	var c := Vector2(8, 8)
	for i in 3:
		var a := PI / 2.0 + i * PI / 3.0
		var d := Vector2(cos(a), sin(a)) * 6.5
		_line(img, c - d, c + d, col, 1)
		for s in [-1.0, 1.0]:
			var tip: Vector2 = c + d * 0.6 * s
			var side := Vector2(-d.y, d.x).normalized() * 1.8
			_line(img, tip, tip + d.normalized() * 1.6 * s + side, col, 1)
			_line(img, tip, tip + d.normalized() * 1.6 * s - side, col, 1)
	_ellipse(img, c, Vector2(1.2, 1.2), hi)


static func _crown(img: Image) -> void:
	var ice := Color("8fd8ff")
	var ice_hi := Color("e8fbff")
	_rect(img, 2, 10, 12, 4, ice)
	for i in 3:
		var x := 3 + i * 5
		for y in range(3, 10):
			var w := (y - 3) / 3
			_rect(img, x - w, y, w * 2 + 1, 1, ice)
	_rect(img, 2, 10, 12, 1, ice_hi)
	_px(img, 3, 4, ice_hi)
	_px(img, 8, 4, ice_hi)
	_px(img, 13, 4, ice_hi)
	_px(img, 5, 12, Color("5ab0ff"))
	_px(img, 10, 12, Color("5ab0ff"))


static func _halo(img: Image, col: Color, hi: Color, wings: bool) -> void:
	_ellipse(img, Vector2(8, 6), Vector2(6, 3), col)
	_ellipse(img, Vector2(8, 6), Vector2(4, 1.6), Color(0, 0, 0, 0), true)
	_px(img, 4, 4, hi)
	_px(img, 5, 4, hi)
	# 아래로 내리는 빛
	for i in 3:
		_line(img, Vector2(5 + i * 3, 10), Vector2(5 + i * 3, 14), Color(col, 0.75), 1)
	if wings:
		_line(img, Vector2(1, 9), Vector2(4, 11), hi, 1)
		_line(img, Vector2(15, 9), Vector2(12, 11), hi, 1)
		_line(img, Vector2(1, 11), Vector2(4, 12), hi, 1)
		_line(img, Vector2(15, 11), Vector2(12, 12), hi, 1)


## 0.20.20 빛의 사슬: 비스듬히 이어진 고리 셋 (진화하면 빛나는 고리 넷 + 반짝임)
static func _chain(img: Image, col: Color, hi: Color, glow: bool) -> void:
	var n := 4 if glow else 3
	for i in n:
		var t := float(i) / (n - 1)
		var c := Vector2(3.5, 12.5).lerp(Vector2(12.5, 3.5), t)
		var r := Vector2(2.6, 1.8) if i % 2 == 0 else Vector2(1.8, 2.6)
		_ellipse(img, c, r, col)
		_ellipse(img, c, r - Vector2(1.2, 1.2), Color(0, 0, 0, 0), true)
		_px(img, int(c.x - r.x + 0.5), int(c.y - 0.5), hi)
	if glow:
		_px(img, 13, 12, hi)
		_px(img, 2, 3, hi)
		_line(img, Vector2(13, 10), Vector2(13, 14), Color(hi, 0.7), 1)
		_line(img, Vector2(11, 12), Vector2(15, 12), Color(hi, 0.7), 1)


## 0.21.1 화염 플라스크: 둥근 병 + 붉은 띠 + 심지 불꽃 (연금술사 플라스크 셋이 색만 달라 헷갈렸다)
static func _bomb(img: Image) -> void:
	_ellipse(img, Vector2(7.5, 10.0), Vector2(5.0, 4.8), Color("3a3446"))
	_ellipse(img, Vector2(6.0, 8.6), Vector2(1.6, 1.4), Color("6a6478"))
	_line(img, Vector2(3, 10), Vector2(12, 10), Color("d83a2a"), 1)
	_line(img, Vector2(3, 11), Vector2(12, 11), Color("9a2218"), 1)
	_line(img, Vector2(7, 5), Vector2(8, 5), Color("8a7a5a"), 1)
	_line(img, Vector2(8, 4), Vector2(10, 2), Color("c9b28a"), 1)
	_px(img, 11, 1, Color("ffe08a"))
	_px(img, 12, 1, Color("ff8a2a"))
	_px(img, 11, 0, Color("ff8a2a"))
	_px(img, 12, 2, Color("ff5a1a"))


## 0.21.1 부식 장판: 넓은 비커 + 끓는 초록 물 + 위로 뜨는 거품
static func _acid(img: Image) -> void:
	var glass := Color("b8d4c8")
	_line(img, Vector2(3, 5), Vector2(3, 14), glass, 1)
	_line(img, Vector2(12, 5), Vector2(12, 14), glass, 1)
	_line(img, Vector2(3, 14), Vector2(12, 14), glass, 1)
	_line(img, Vector2(2, 5), Vector2(4, 5), glass, 1)
	_line(img, Vector2(11, 5), Vector2(13, 5), glass, 1)
	for y in range(9, 14):
		_line(img, Vector2(4, y), Vector2(11, y), Color("5fd34a") if y > 9 else Color("a8f070"), 1)
	_px(img, 5, 11, Color("d8ffb0"))
	_px(img, 9, 12, Color("d8ffb0"))
	_ellipse(img, Vector2(6.5, 6.5), Vector2(1.2, 1.2), Color("a8f070"))
	_ellipse(img, Vector2(9.5, 3.5), Vector2(1.5, 1.5), Color("7ee35a"))
	_px(img, 8, 1, Color("d8ffb0"))


## 0.21.2 독 연기: 초록 연기 뭉치 + 해골 눈
static func _cloud(img: Image) -> void:
	for c in [Vector2(5, 9), Vector2(10, 8), Vector2(7.5, 6), Vector2(8, 11)]:
		_ellipse(img, c, Vector2(3.6, 3.0), Color("4f9a3a"))
	_ellipse(img, Vector2(7, 6), Vector2(2.2, 1.6), Color("8ad86a"))
	_px(img, 6, 9, Color("1a2a14"))
	_px(img, 9, 9, Color("1a2a14"))
	_line(img, Vector2(6, 11), Vector2(9, 11), Color("2a4a20"), 1)


## 0.21.2 빛의 종
static func _bell(img: Image) -> void:
	_ellipse(img, Vector2(7.5, 6.5), Vector2(3.5, 3.5), GOLD)
	for y in range(7, 12):
		var w := 3.5 + (y - 7) * 0.5
		_line(img, Vector2(7.5 - w, y), Vector2(7.5 + w, y), GOLD if y < 11 else GOLD_LO, 1)
	_line(img, Vector2(5, 5), Vector2(5, 9), GOLD_HI, 1)
	_ellipse(img, Vector2(7.5, 13), Vector2(1.3, 1.3), GOLD_HI)
	_px(img, 7, 2, GOLD_LO)
	_px(img, 8, 2, GOLD_LO)


## 0.21.2 사냥매: 날개를 편 갈색 매
static func _hawk(img: Image) -> void:
	var b := Color("8a5a32")
	_tri(img, Vector2(1, 5), Vector2(7, 7), Vector2(6, 10), b.darkened(0.15))
	_tri(img, Vector2(14, 5), Vector2(8, 7), Vector2(9, 10), b)
	_ellipse(img, Vector2(7.5, 9), Vector2(2, 3), b.lightened(0.15))
	_ellipse(img, Vector2(7.5, 5.5), Vector2(1.6, 1.6), Color("e8dcc0"))
	_px(img, 8, 5, Color("1a1420"))
	_px(img, 7, 7, Color("facb3e"))
	_line(img, Vector2(6, 12), Vector2(9, 12), b.darkened(0.3), 1)


## 0.21.2 번개 코일: 구리 기둥 + 감긴 줄 + 위 구슬
static func _coil(img: Image) -> void:
	_line(img, Vector2(4, 14), Vector2(11, 14), Color("5a5050"), 1)
	_line(img, Vector2(7, 5), Vector2(7, 13), Color("b07a40"), 2)
	for y in [7, 9, 11]:
		_line(img, Vector2(5, y), Vector2(10, y - 1), Color("f0b060"), 1)
	_ellipse(img, Vector2(7.5, 3.5), Vector2(2.2, 2.2), Color("8fd0ff"))
	_px(img, 7, 3, Color.WHITE)
	_px(img, 11, 2, Color("c8ecff"))
	_px(img, 3, 3, Color("c8ecff"))


static func _shuriken(img: Image, col: Color, hi: Color, lo: Color) -> void:
	var c := Vector2(7.5, 7.5)
	for i in 4:
		var a := i * PI / 2.0 + PI / 4.0
		var dir := Vector2(cos(a), sin(a))
		var side := Vector2(-dir.y, dir.x)
		var tip := c + dir * 7.4
		var b1 := c + side * 3.0 - dir * 0.5
		var b2 := c - side * 1.0
		_tri(img, tip, b1, b2, col)
		_line(img, c, tip, hi, 1)
	_ellipse(img, c, Vector2(1.6, 1.6), lo)


static func _tri(img: Image, a: Vector2, b: Vector2, c: Vector2, col: Color) -> void:
	for y in SIZE:
		for x in SIZE:
			var p := Vector2(x + 0.5, y + 0.5)
			var d1 := (p - b).cross(a - b)
			var d2 := (p - c).cross(b - c)
			var d3 := (p - a).cross(c - a)
			if not ((d1 < 0 or d2 < 0 or d3 < 0) and (d1 > 0 or d2 > 0 or d3 > 0)):
				_px(img, x, y, col)


static func _spikes(img: Image, n: int) -> void:
	var dark := Color("4a2070")
	var mid := Color("8a4ac8")
	var hi := Color("d0a8ff")
	_rect(img, 1, 13, 14, 2, Color("2a1a38"))
	for i in n:
		var x := 2.0 + (12.0 * i / maxf(n - 1, 1))
		var h := 11.0 if i % 2 == 0 else 8.0
		for y in int(h):
			var w := int((y + 1) * 1.6 / h * 1.5)
			_rect(img, int(x) - w, 13 - y, w * 2 + 1, 1, mid if y < h * 0.6 else dark)
		_px(img, int(x), int(13 - h + 1), hi)


static func _trap(img: Image) -> void:
	_ellipse(img, Vector2(8, 12), Vector2(6.5, 2.4), STEEL_LO)
	for side in [-1, 1]:
		for i in 6:
			var a := PI + i * PI / 5.0
			var p := Vector2(8, 10) + Vector2(cos(a) * 6.0, sin(a) * 5.0 * 0.9)
			if side == 1:
				p = Vector2(8, 10) + Vector2(cos(a) * 6.0, -sin(a) * 1.0 + 2.0)
			_px(img, int(p.x), int(p.y), STEEL)
	# 이빨
	for i in 5:
		var x := 4 + i * 2
		_line(img, Vector2(x, 7), Vector2(x, 9), STEEL_HI, 1)
	_line(img, Vector2(2, 9), Vector2(14, 9), STEEL, 1)
	_ellipse(img, Vector2(8, 12), Vector2(1.5, 1.0), Color("c03a3a"))


static func _bolt(img: Image, storm: bool) -> void:
	var y0 := 1
	if storm:
		_ellipse(img, Vector2(6, 3), Vector2(4, 2.4), Color("6a7090"))
		_ellipse(img, Vector2(10, 3.4), Vector2(4.5, 2.4), Color("8a90b0"))
		y0 = 5
	var col := Color("ffe14a")
	var pts := [Vector2(10, y0), Vector2(5, 8 + y0 / 3), Vector2(9, 8 + y0 / 3), Vector2(5, 15)]
	for i in pts.size() - 1:
		_line(img, pts[i], pts[i + 1], col, 2)
	_px(img, 9, y0 + 1, Color.WHITE)
	_px(img, 7, 8, Color.WHITE)


static func _fireball(img: Image) -> void:
	for i in 5:
		_ellipse(img, Vector2(4 + i * 0.6, 12 - i * 0.6) - Vector2(i * 0.4, -i * 0.4), Vector2(1.2, 1.2), Color(1.0, 0.45, 0.1, 0.8))
	_ellipse(img, Vector2(9.5, 6.5), Vector2(4.2, 4.2), Color("ff6a1f"))
	_ellipse(img, Vector2(10, 6), Vector2(2.4, 2.4), Color("ffb347"))
	_ellipse(img, Vector2(10.5, 5.5), Vector2(1.1, 1.1), Color("fff3c4"))


static func _sun(img: Image) -> void:
	for i in 8:
		var a := i * TAU / 8.0
		_line(img, Vector2(8, 8) + Vector2(cos(a), sin(a)) * 5.0, Vector2(8, 8) + Vector2(cos(a), sin(a)) * 7.2, Color("ffb347"), 1)
	_ellipse(img, Vector2(8, 8), Vector2(4.4, 4.4), Color("ff7a1f"))
	_ellipse(img, Vector2(8, 8), Vector2(2.8, 2.8), Color("ffd34d"))
	_ellipse(img, Vector2(7.4, 7.4), Vector2(1.2, 1.2), Color("fffbe0"))


static func _lance(img: Image) -> void:
	_line(img, Vector2(2, 14), Vector2(11, 5), GOLD, 1)
	_line(img, Vector2(3, 14), Vector2(12, 5), GOLD_LO, 1)
	for t in 4:
		_line(img, Vector2(10 - t * 0.2, 6 + t * 0.2), Vector2(15, 1), STEEL_HI if t < 2 else STEEL, 1)
	# 날개 장식
	_line(img, Vector2(9, 8), Vector2(6, 6), Color.WHITE, 1)
	_line(img, Vector2(9, 8), Vector2(11, 11), Color.WHITE, 1)
	_px(img, 5, 5, Color.WHITE)
	_px(img, 12, 12, Color.WHITE)


# ─── 도우미 ───

static func _px(img: Image, x: int, y: int, c: Color) -> void:
	if x >= 0 and y >= 0 and x < SIZE and y < SIZE:
		img.set_pixel(x, y, c)


static func _rect(img: Image, x: int, y: int, w: int, h: int, c: Color, clear: bool = false) -> void:
	for yy in range(y, y + h):
		for xx in range(x, x + w):
			if clear:
				_px(img, xx, yy, Color(0, 0, 0, 0))
			else:
				_px(img, xx, yy, c)


static func _ellipse(img: Image, c: Vector2, r: Vector2, col: Color, clear: bool = false) -> void:
	for y in range(floori(c.y - r.y), ceili(c.y + r.y) + 1):
		for x in range(floori(c.x - r.x), ceili(c.x + r.x) + 1):
			var d := pow((x + 0.5 - c.x) / maxf(r.x, 0.5), 2) + pow((y + 0.5 - c.y) / maxf(r.y, 0.5), 2)
			if d <= 1.0:
				_px(img, x, y, Color(0, 0, 0, 0) if clear else col)


static func _line(img: Image, a: Vector2, b: Vector2, col: Color, width: int) -> void:
	var n := int(maxf(absf(b.x - a.x), absf(b.y - a.y))) + 1
	for i in n + 1:
		var p := a.lerp(b, float(i) / n)
		_px(img, int(p.x), int(p.y), col)
		if width > 1:
			_px(img, int(p.x) + 1, int(p.y), col)


## 그린 것 둘레에 어두운 테두리 1칸
static func _outline(img: Image) -> void:
	var src := img.duplicate() as Image
	for y in SIZE:
		for x in SIZE:
			if src.get_pixel(x, y).a > 0.1:
				continue
			for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var q: Vector2i = Vector2i(x, y) + d
				if q.x >= 0 and q.y >= 0 and q.x < SIZE and q.y < SIZE and src.get_pixel(q.x, q.y).a > 0.5:
					img.set_pixel(x, y, OUTLINE)
					break
