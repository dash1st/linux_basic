class_name UiIcons
## 작은 픽셀 아이콘 (코드로 찍음). 0.20.16: 타이틀의 소리 켬/끔·크레딧 버튼을 글자 대신 아이콘으로.
##   icon_button(): 16x16 네모 버튼 + 가운데 아이콘. 글자 설명은 tooltip_text (PC는 마우스 올리면 보임)

const SOUND_ON := [
	"....#......",
	"...##...#..",
	"..###.#..#.",
	"#####..#.#.",
	"#####..#.#.",
	"#####..#.#.",
	"..###.#..#.",
	"...##...#..",
	"....#......",
]
const SOUND_OFF := [
	"....#......",
	"...##......",
	"..###.#...#",
	"#####..#.#.",
	"#####...#..",
	"#####..#.#.",
	"..###.#...#",
	"...##......",
	"....#......",
]
const INFO := [
	"..#####..",
	".#.....#.",
	"#...#...#",
	"#.......#",
	"#...#...#",
	"#...#...#",
	"#...#...#",
	".#.....#.",
	"..#####..",
]

static var _cache := {}


## 글자 그림 → 텍스처 ('#'가 칠한 칸)
static func texture(rows: Array, col: Color = UiKit.TEXT) -> Texture2D:
	var key := str(rows.hash()) + col.to_html()
	if _cache.has(key):
		return _cache[key]
	var img := Image.create(rows[0].length(), rows.size(), false, Image.FORMAT_RGBA8)
	for y in rows.size():
		var r: String = rows[y]
		for x in r.length():
			if r[x] == "#":
				img.set_pixel(x, y, col)
	var tex := ImageTexture.create_from_image(img)
	_cache[key] = tex
	return tex


static func icon_button(rows: Array, tip: String, col: Color = UiKit.TEXT) -> Button:
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.icon = texture(rows, col)
	b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.tooltip_text = tip
	b.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	b.add_theme_stylebox_override("normal", UiKit.panel_style())
	b.add_theme_stylebox_override("hover", UiKit.panel_style(Color.WHITE))
	b.add_theme_stylebox_override("pressed", UiKit.panel_style(Color.WHITE))
	return b
