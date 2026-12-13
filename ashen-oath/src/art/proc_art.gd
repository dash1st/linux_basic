class_name ProcArt
## 0x72 시트에 없는 그림을 코드로 그린다. 픽셀 단위로 Image에 찍어 SpriteFrames로.
## kind: "spider_queen" (48x34, 4프레임), "spiderling" (12x8, 4프레임), "spider_egg" (10x12),
##       "phylactery" (리치의 성물함 12x18, 4프레임 반짝임)
## 애니메이션 이름은 Enemy가 쓰는 "run".

const KINDS := [
	"spider_queen", "spiderling", "spider_egg",
	"phylactery", "barrel", "cracked_pillar",
	"ifrit", "ifrit_rage",
]

static var _cache := {}


static func has(kind: String) -> bool:
	return kind in KINDS


const BODY := Color("2b2233")
const BODY_HI := Color("4a3a58")
const MARK := Color("c8324a")
const EYE := Color("ff4d4d")
const LEG := Color("1d1724")
const EGG := Color("d8d2bf")
const EGG_HI := Color("f4f0e2")
const EGG_VEIN := Color("9c8f74")

# 이프리트 팔레트 (어두운 화산석/그을음 몸체 + 강렬한 화염)
const IFRIT_DARK := Color("241418")
const IFRIT_SKIN := Color("5c1d1c")
const IFRIT_CORE := Color("ff5a1f")
const IFRIT_HOT := Color("ffb703")
const IFRIT_WHITE := Color("fff3b0")
const IFRIT_HORN := Color("3b2329")


static func frames(kind: String) -> SpriteFrames:
	if _cache.has(kind):
		return _cache[kind]
	var sf := SpriteFrames.new()
	sf.remove_animation("default")
	sf.add_animation("run")
	sf.set_animation_loop("run", true)
	match kind:
		"spider_queen":
			sf.set_animation_speed("run", 8.0)
			for f in 4:
				sf.add_frame("run", ImageTexture.create_from_image(_spider(48, 34, f, true)))
		"spiderling":
			sf.set_animation_speed("run", 14.0)
			for f in 4:
				sf.add_frame("run", ImageTexture.create_from_image(_spider(12, 8, f, false)))
		"barrel":
			sf.set_animation_speed("run", 3.0)
			for f in 2:
				sf.add_frame("run", ImageTexture.create_from_image(_barrel(f)))
		"cracked_pillar":
			sf.set_animation_speed("run", 1.0)
			sf.add_frame("run", ImageTexture.create_from_image(_cracked_pillar()))
		"phylactery":
			sf.set_animation_speed("run", 6.0)
			for f in 4:
				sf.add_frame("run", ImageTexture.create_from_image(_phylactery(f)))
		"ifrit":
			# 작은 불 정령 16x16, 4프레임
			sf.set_animation_speed("run", 9.0)
			for f in 4:
				sf.add_frame("run", ImageTexture.create_from_image(_ifrit(16, 16, f, false)))
		"ifrit_rage":
			# 분노 상태 20x20, 6프레임 (더 크게 떨고 불꽃이 높음)
			sf.set_animation_speed("run", 12.0)
			for f in 6:
				sf.add_frame("run", ImageTexture.create_from_image(_ifrit(20, 20, f, true)))
		_:
			sf.set_animation_speed("run", 1.0)
			sf.add_frame("run", ImageTexture.create_from_image(_egg()))
	_cache[kind] = sf
	return sf


## 작고 화난 이프리트 정령: 흔들리는 불꽃 머리, 찌푸린 눈, 타오르는 주먹/불티 (사용자 제공 그림 코드)
static func _ifrit(w: int, h: int, frame: int, rage: bool) -> Image:
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var s := w / 16.0
	var cx := w * 0.5
	var f6 := frame % 6

	# 화가 나서 부르르 떨리는 미세 진동 (프레임마다 좌우/상하 조금씩)
	var jitter_x := float([-1, 1, -1, 0, 1, 0][f6]) * (0.8 if rage else 0.45) * s
	var bob_y := float([0, -1, -1, 0, -1, 1][f6]) * 0.7 * s

	var head := Vector2(cx + jitter_x, h * 0.44 + bob_y)
	var torso := Vector2(cx + jitter_x * 0.6, h * 0.68 + bob_y * 0.5)

	# 1) 머리 위로 솟구치는 화염 갈기 (프레임마다 불꽃 높이 변화)
	var flame_h := (5.5 if rage else 4.0) + float([0.0, 1.5, 0.5, 2.0, -0.5, 1.0][f6]) * s
	for k: int in [-2, -1, 0, 1, 2]:
		var fx := head.x + k * 1.6 * s
		var local_h := flame_h * (1.0 - absf(float(k)) * 0.22)
		var col := IFRIT_HOT if absi(k) <= 1 else IFRIT_CORE
		_line(img, Vector2(fx, head.y - 1.5 * s), Vector2(fx + k * 0.6 * s, head.y - 1.5 * s - local_h), col, 1)

	# 뿔 (사선으로 뻗어 사나운 실루엣)
	var horn_up := 1.0 if rage else 0.0
	_line(img, head + Vector2(-2.5, -2.0) * s, head + Vector2(-5.0, -4.5 - horn_up) * s, IFRIT_HORN, 1)
	_line(img, head + Vector2(2.5, -2.0) * s, head + Vector2(5.0, -4.5 - horn_up) * s, IFRIT_HORN, 1)

	# 2) 몸통 & 가슴의 뜨거운 균열(코어)
	_ellipse(img, torso, Vector2(3.6, 3.0) * s, IFRIT_SKIN)
	_ellipse(img, torso + Vector2(0, -0.4 * s), Vector2(2.2, 1.8) * s, IFRIT_DARK)
	var core_r := (1.5 if frame % 2 == 0 else 1.0) * s * (1.25 if rage else 1.0)
	_ellipse(img, torso + Vector2(0, -0.4 * s), Vector2(core_r, core_r * 0.8), IFRIT_CORE)
	_px(img, int(torso.x), int(torso.y - 0.4 * s), IFRIT_WHITE)

	# 3) 머리 & 화난 눈 (바깥쪽이 높은 V자 눈썹 느낌)
	_ellipse(img, head, Vector2(3.2, 2.7) * s, IFRIT_SKIN)
	var eye_y := head.y + 0.3 * s
	_px(img, int(head.x - 1.5 * s), int(eye_y), IFRIT_WHITE)
	_px(img, int(head.x - 2.2 * s), int(eye_y - 0.6 * s), IFRIT_CORE)
	_px(img, int(head.x + 1.5 * s), int(eye_y), IFRIT_WHITE)
	_px(img, int(head.x + 2.2 * s), int(eye_y - 0.6 * s), IFRIT_CORE)

	# 분노 상태일 때 입에서 새어 나오는 불씨
	if rage and frame % 2 == 1:
		_px(img, int(head.x), int(head.y + 2.0 * s), IFRIT_HOT)

	# 4) 양팔(불꽃 주먹) — 프레임마다 번갈아 치켜듦
	var arm_lift := (-1.5 if frame % 2 == 0 else 0.5) * s
	var l_hand := torso + Vector2(-4.6, -0.5) * s + Vector2(0, arm_lift)
	var r_hand := torso + Vector2(4.6, -0.5) * s - Vector2(0, arm_lift)
	_line(img, torso + Vector2(-2.8, -0.5) * s, l_hand, IFRIT_SKIN, 1)
	_line(img, torso + Vector2(2.8, -0.5) * s, r_hand, IFRIT_SKIN, 1)
	_ellipse(img, l_hand, Vector2(1.5, 1.5) * s, IFRIT_CORE)
	_ellipse(img, r_hand, Vector2(1.5, 1.5) * s, IFRIT_CORE)
	_px(img, int(l_hand.x), int(l_hand.y), IFRIT_HOT)
	_px(img, int(r_hand.x), int(r_hand.y), IFRIT_HOT)

	# 5) 다리 (발 구르기)
	var l_step := (-1.0 if frame % 2 == 0 else 0.5) * s
	var r_step := (0.5 if frame % 2 == 0 else -1.0) * s
	_line(img, torso + Vector2(-1.6, 2.2) * s, torso + Vector2(-2.2 * s, 4.5 * s + l_step), IFRIT_DARK, 1)
	_line(img, torso + Vector2(1.6, 2.2) * s, torso + Vector2(2.2 * s, 4.5 * s + r_step), IFRIT_DARK, 1)

	# 6) 주변에 튀는 작은 불티
	var sparks: Array[Vector2] = [Vector2(-5.5, -3.0), Vector2(5.5, -2.0), Vector2(-4.5, 2.5), Vector2(5.0, 2.0)]
	for idx in sparks.size():
		if (frame + idx) % 2 == 0:
			var sp := head + sparks[idx] * s
			_px(img, int(sp.x), int(sp.y), IFRIT_WHITE if (frame + idx) % 4 == 0 else IFRIT_HOT)

	return img


## 위에서 비스듬히 본 거미: 뒤쪽 큰 배, 앞쪽 머리가슴, 다리 8개(프레임마다 번갈아 움직임)
static func _spider(w: int, h: int, frame: int, queen: bool) -> Image:
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var s := w / 48.0  # 크기 비율
	var cx := w / 2.0
	var abd := Vector2(cx, h * 0.42)        # 배 중심
	var head := Vector2(cx, h * 0.72)       # 머리가슴 중심
	# 다리: 좌우 4쌍. 관절 = 몸 → 무릎(위로 솟음) → 발
	for side in [-1, 1]:
		for i in 4:
			var phase := (frame + i + (0 if side < 0 else 2)) % 4
			var lift := (1.0 if phase < 2 else -1.0) * 1.5 * s
			var root := head + Vector2(side * 4.0 * s, (i - 1.5) * 2.2 * s)
			var spread := 10.0 + i * 1.5
			var knee := root + Vector2(side * spread * s, (-7.0 + i * 3.0) * s + lift)
			var foot := root + Vector2(side * (spread + 8.0) * s, (2.0 + i * 3.5) * s - lift * 0.5)
			var lw := 2 if queen else 1
			_line(img, root, knee, LEG, lw)
			_line(img, knee, foot, LEG, 1)
	# 배
	_ellipse(img, abd, Vector2(13.0, 11.0) * s, BODY)
	_ellipse(img, abd - Vector2(3, 4) * s, Vector2(6.0, 4.0) * s, BODY_HI)
	if queen:
		# 붉은 모래시계 무늬
		_ellipse(img, abd + Vector2(0, -2) * s, Vector2(3.0, 2.2) * s, MARK)
		_ellipse(img, abd + Vector2(0, 3) * s, Vector2(3.0, 2.2) * s, MARK)
		# 왕관 가시
		for k in [-1, 0, 1]:
			_line(img, head + Vector2(k * 3, -3) * s, head + Vector2(k * 4, -9 - absf(k) * -2) * s, Color("d9b44a"), 1)
	# 머리가슴
	_ellipse(img, head, Vector2(7.0, 5.5) * s, BODY)
	_ellipse(img, head - Vector2(2, 2) * s, Vector2(3.0, 2.0) * s, BODY_HI)
	# 눈 (작은 거미는 2개, 여왕은 6개)
	var eyes := [Vector2(-2, 2), Vector2(2, 2)]
	if queen:
		eyes = [Vector2(-2.5, 2), Vector2(2.5, 2), Vector2(-4.5, 1), Vector2(4.5, 1), Vector2(-1, 3.5), Vector2(1, 3.5)]
	for e: Vector2 in eyes:
		var p := head + e * s
		_px(img, int(p.x), int(p.y), EYE)
	return img


static func _egg() -> Image:
	var img := Image.create(10, 12, false, Image.FORMAT_RGBA8)
	_ellipse(img, Vector2(5, 6.5), Vector2(4.3, 5.3), EGG)
	_ellipse(img, Vector2(4, 4.5), Vector2(1.6, 2.0), EGG_HI)
	_line(img, Vector2(6, 3), Vector2(7, 8), EGG_VEIN, 1)
	_line(img, Vector2(3, 7), Vector2(4, 10), EGG_VEIN, 1)
	return img


## 뼈 받침 위에 떠 있는 보라 수정. 프레임마다 위아래로 1px, 빛 점이 돈다
static func _phylactery(frame: int) -> Image:
	var img := Image.create(12, 18, false, Image.FORMAT_RGBA8)
	var bone := Color("d9d2bd")
	_ellipse(img, Vector2(6, 16), Vector2(5, 1.6), bone)
	_line(img, Vector2(3, 15), Vector2(4, 12), bone, 1)
	_line(img, Vector2(9, 15), Vector2(8, 12), bone, 1)
	var bob := -1 if frame % 2 == 0 else 0
	var top := 1 + bob
	var crystal := Color("8a4fd1")
	var hi := Color("d7b6ff")
	for y in range(top, top + 11):
		var k := float(y - top) / 10.0
		var half := 3.5 * (1.0 - absf(k - 0.45) * 1.6)
		for x in range(int(6 - half), int(6 + half) + 1):
			_px(img, x, y, crystal)
	_line(img, Vector2(5, top + 2), Vector2(5, top + 6), hi, 1)
	var spark: Vector2 = [Vector2(4, 3), Vector2(7, 5), Vector2(6, 8), Vector2(5, 6)][frame]
	_px(img, int(spark.x), int(spark.y) + bob, Color(1, 1, 1))
	return img


## 폭발 통 12x14: 나무통 + 붉은 띠 + 해골 표시, 심지 불꽃이 깜박임
static func _barrel(frame: int) -> Image:
	var img := Image.create(12, 14, false, Image.FORMAT_RGBA8)
	var wood := Color("7a4a2a")
	var wood_hi := Color("a8693c")
	var dark := Color("4a2a18")
	for y in range(2, 14):
		var bulge := 4.0 + 1.2 * sin(PI * (y - 2) / 11.0)
		for x in range(int(6 - bulge), int(6 + bulge) + 1):
			_px(img, x, y, wood)
	for y in range(3, 13):
		_px(img, 3, y, wood_hi)
		_px(img, 8, y, dark)
	for x in 12:
		_px(img, x, 5, Color("b8322a"))
		_px(img, x, 10, Color("b8322a"))
	_ellipse(img, Vector2(6, 2.5), Vector2(4.2, 1.6), Color("5a3520"))
	# 해골 표시
	_px(img, 5, 7, Color("e8e0c8"))
	_px(img, 6, 7, Color("e8e0c8"))
	_px(img, 5, 8, Color("e8e0c8"))
	_px(img, 6, 8, Color("e8e0c8"))
	# 심지
	_px(img, 6, 1, Color("2a2a2a"))
	_px(img, 6, 0, Color("ffd34d") if frame == 0 else Color("ff7a30"))
	return img


## 금 간 기둥 16x40: 돌기둥에 금 (때리면 쓰러진다)
static func _cracked_pillar() -> Image:
	var img := Image.create(16, 40, false, Image.FORMAT_RGBA8)
	var stone := Color("6c6878")
	var hi := Color("8d8a9a")
	var lo := Color("4a4656")
	for y in range(0, 40):
		var half := 6 if y > 4 and y < 36 else 7
		for x in range(8 - half, 8 + half):
			_px(img, x, y, stone)
		_px(img, 8 - half, y, hi)
		_px(img, 8 + half - 1, y, lo)
	for x in range(1, 15):
		_px(img, x, 4, lo)
		_px(img, x, 36, lo)
	var crack := Color("1f1b26")
	_line(img, Vector2(9, 6), Vector2(6, 14), crack, 1)
	_line(img, Vector2(6, 14), Vector2(10, 22), crack, 1)
	_line(img, Vector2(10, 22), Vector2(7, 30), crack, 1)
	_line(img, Vector2(10, 22), Vector2(12, 25), crack, 1)
	_line(img, Vector2(6, 14), Vector2(4, 17), crack, 1)
	return img


## 반지 아이콘 12x12 (금테 + 보석 색), 색별 캐시
static func ring_texture(gem: Color) -> ImageTexture:
	var key := "ring_" + gem.to_html()
	if _cache.has(key):
		return _cache[key]
	var img := Image.create(12, 12, false, Image.FORMAT_RGBA8)
	var gold := Color("d9b44a")
	var gold_hi := Color("ffe08a")
	for a in 40:
		var ang := TAU * a / 40.0
		var p := Vector2(6, 7.2) + Vector2(cos(ang) * 4.2, sin(ang) * 3.4)
		_px(img, int(p.x), int(p.y), gold)
	_px(img, 3, 6, gold_hi)
	_px(img, 4, 5, gold_hi)
	_ellipse(img, Vector2(6, 3.2), Vector2(2.2, 2.0), gem)
	_px(img, 5, 2, Color(1, 1, 1, 0.9))
	var t := ImageTexture.create_from_image(img)
	_cache[key] = t
	return t


static func _px(img: Image, x: int, y: int, c: Color) -> void:
	if x >= 0 and y >= 0 and x < img.get_width() and y < img.get_height():
		img.set_pixel(x, y, c)


static func _ellipse(img: Image, c: Vector2, r: Vector2, col: Color) -> void:
	for y in range(floori(c.y - r.y), ceili(c.y + r.y) + 1):
		for x in range(floori(c.x - r.x), ceili(c.x + r.x) + 1):
			var d := pow((x + 0.5 - c.x) / maxf(r.x, 0.5), 2) + pow((y + 0.5 - c.y) / maxf(r.y, 0.5), 2)
			if d <= 1.0:
				_px(img, x, y, col)


static func _line(img: Image, a: Vector2, b: Vector2, col: Color, width: int) -> void:
	var n := int(maxf(absf(b.x - a.x), absf(b.y - a.y))) + 1
	for i in n + 1:
		var p := a.lerp(b, float(i) / n)
		_px(img, int(p.x), int(p.y), col)
		if width > 1:
			_px(img, int(p.x) + 1, int(p.y), col)
