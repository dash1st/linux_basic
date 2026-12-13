extends SceneTree
## 제미나이가 그린 잿빛 군주 컨셉 시트(production/art/source/ashen_lord_sheet_gemini.webp)에서
## 자세 5개를 잘라 배경을 지우고 게임 크기로 줄여 assets/sprites/bosses/ashen_lord.png (가로 5칸)로 저장.
## 실행: godot --headless --path . -s res://tools/sprites/cut_ashen_lord.gd [-- preview]

const SRC := "res://production/art/source/ashen_lord_sheet_gemini.webp"
const OUT := "res://assets/sprites/bosses/ashen_lord.png"
const BG := Color("262c35")
## 잘라낼 칸 (원본 1344x756 기준): 서 있기, 전투 자세, 날개 내려치기, 포효(숨결), 쓰러짐
const CROPS := {
	"idle": Rect2i(26, 196, 376, 410),
	"ready": Rect2i(376, 366, 244, 258),
	"smash": Rect2i(586, 312, 270, 280),
	"roar": Rect2i(816, 214, 308, 310),
	"dead": Rect2i(1086, 372, 214, 260),
}
const ORDER := ["idle", "ready", "smash", "roar", "dead"]
## 원본에서 몸 높이 ~380px → 게임에서 64px
const SCALE := 0.168
const CELL := Vector2i(64, 72)


func _initialize() -> void:
	var src := Image.load_from_file(SRC)
	src.convert(Image.FORMAT_RGBA8)
	var sheet := Image.create(CELL.x * ORDER.size(), CELL.y, false, Image.FORMAT_RGBA8)
	for i in ORDER.size():
		var cut := src.get_region(CROPS[ORDER[i]])
		_clear_bg(cut)
		var w := maxi(1, roundi(cut.get_width() * SCALE))
		var h := maxi(1, roundi(cut.get_height() * SCALE))
		cut.resize(w, h, Image.INTERPOLATE_LANCZOS)
		_harden(cut)
		_keep_main(cut)
		var used := cut.get_used_rect()
		if used.size == Vector2i.ZERO:
			continue
		cut = cut.get_region(used)
		if cut.get_width() > CELL.x or cut.get_height() > CELL.y:
			var k := minf(float(CELL.x) / cut.get_width(), float(CELL.y) / cut.get_height())
			cut.resize(maxi(1, int(cut.get_width() * k)), maxi(1, int(cut.get_height() * k)), Image.INTERPOLATE_LANCZOS)
			_harden(cut)
		# 발을 칸 바닥에, 가로 가운데
		var at := Vector2i(i * CELL.x + (CELL.x - cut.get_width()) / 2, CELL.y - cut.get_height())
		sheet.blend_rect(cut, Rect2i(Vector2i.ZERO, cut.get_size()), at)
	sheet.save_png(OUT)
	print("saved ", OUT, " ", sheet.get_size())
	if "preview" in OS.get_cmdline_user_args():
		var big := sheet.duplicate()
		var bg := Image.create(big.get_width(), big.get_height(), false, Image.FORMAT_RGBA8)
		bg.fill(Color("8a8f99"))
		bg.blend_rect(big, Rect2i(Vector2i.ZERO, big.get_size()), Vector2i.ZERO)
		bg.resize(bg.get_width() * 6, bg.get_height() * 6, Image.INTERPOLATE_NEAREST)
		bg.save_png(OS.get_cmdline_user_args()[1] if OS.get_cmdline_user_args().size() > 1 else "user://ashen_preview.png")
	quit()


## 테두리에서부터 배경색(어두운 청회색)과 칸 테두리 선을 지운다 (이어진 것만 — 몸 안의 어두운 색은 남김)
func _clear_bg(im: Image) -> void:
	var w := im.get_width()
	var h := im.get_height()
	var seen := PackedByteArray()
	seen.resize(w * h)
	var stack: Array[Vector2i] = []
	for x in w:
		stack.append(Vector2i(x, 0))
		stack.append(Vector2i(x, h - 1))
	for y in h:
		stack.append(Vector2i(0, y))
		stack.append(Vector2i(w - 1, y))
	while not stack.is_empty():
		var p: Vector2i = stack.pop_back()
		if p.x < 0 or p.y < 0 or p.x >= w or p.y >= h:
			continue
		var i := p.y * w + p.x
		if seen[i] == 1:
			continue
		seen[i] = 1
		if not _is_bg(im.get_pixelv(p)):
			continue
		im.set_pixelv(p, Color(0, 0, 0, 0))
		stack.append(p + Vector2i(1, 0))
		stack.append(p + Vector2i(-1, 0))
		stack.append(p + Vector2i(0, 1))
		stack.append(p + Vector2i(0, -1))


func _is_bg(c: Color) -> bool:
	if c.a < 0.1:
		return true
	var d := absf(c.r - BG.r) + absf(c.g - BG.g) + absf(c.b - BG.b)
	if d < 0.09:
		return true
	# 칸 테두리 선·격자: 푸른빛 도는 무채색 (몸은 따뜻한 회색이라 안 걸림)
	return c.b > c.r + 0.015 and absf(c.r - c.g) < 0.05 and c.v < 0.5 and c.s < 0.25


## 가장 큰 덩어리(몸)와 그 둘레 안의 조각만 남긴다 (칸 가장자리로 들어온 옆 자세의 날개·글자 지우기)
func _keep_main(im: Image) -> void:
	var w := im.get_width()
	var h := im.get_height()
	var label := PackedInt32Array()
	label.resize(w * h)
	label.fill(-1)
	var boxes: Array[Rect2i] = []
	var sizes: Array[int] = []
	for i in w * h:
		if label[i] >= 0 or im.get_pixel(i % w, i / w).a < 0.5:
			continue
		var id := boxes.size()
		var box := Rect2i(i % w, i / w, 1, 1)
		var n := 0
		var stack: Array[int] = [i]
		label[i] = id
		while not stack.is_empty():
			var c: int = stack.pop_back()
			n += 1
			var x := c % w
			var y := c / w
			box = box.expand(Vector2i(x, y)).expand(Vector2i(x + 1, y + 1))
			for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1), Vector2i(1, 1), Vector2i(-1, 1), Vector2i(1, -1), Vector2i(-1, -1)]:
				var nx: int = x + d.x
				var ny: int = y + d.y
				if nx < 0 or ny < 0 or nx >= w or ny >= h:
					continue
				var j := ny * w + nx
				if label[j] < 0 and im.get_pixel(nx, ny).a >= 0.5:
					label[j] = id
					stack.append(j)
		boxes.append(box)
		sizes.append(n)
	if boxes.is_empty():
		return
	var main_id := sizes.find(sizes.max())
	var keep_box := boxes[main_id].grow(2)
	for i in w * h:
		var id := label[i]
		if id < 0 or id == main_id:
			continue
		var b := boxes[id]
		var at_edge := b.position.x <= 0 or b.position.y <= 0 or b.end.x >= w
		if at_edge or not keep_box.encloses(b):
			im.set_pixel(i % w, i / w, Color(0, 0, 0, 0))


## 줄인 뒤 반투명 가장자리를 정리 (픽셀 그림처럼 또렷하게)
func _harden(im: Image) -> void:
	for y in im.get_height():
		for x in im.get_width():
			var c := im.get_pixel(x, y)
			if c.a < 0.5:
				im.set_pixel(x, y, Color(0, 0, 0, 0))
			else:
				c.a = 1.0
				im.set_pixel(x, y, c)
