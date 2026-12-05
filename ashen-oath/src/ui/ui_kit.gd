class_name UiKit
## UI 공통 색·라벨·패널 만들기.

const TEXT := Color("e8e2d0")
const DIM := Color("9b93a6")
const GOLD := Color("ffd36b")
const PANEL := Color(0.08, 0.07, 0.1, 0.92)
const BORDER := Color("6b5a7e")


## 크기별 픽셀 폰트: 8 이하 갈무리7, 10 이하 갈무리9, 그 이상 갈무리11 (기본 테마).
## 픽셀 폰트는 제 크기에서만 또렷하므로 8 / 10 / 12 / 24 처럼 맞춰 쓴다.
const FONT_7 := preload("res://assets/fonts/galmuri/Galmuri7.ttf")
const FONT_9 := preload("res://assets/fonts/galmuri/Galmuri9.ttf")


static func font_for(size: int) -> Font:
	if size <= 8:
		return FONT_7
	if size <= 10:
		return FONT_9
	return null


static func apply_font(c: Control, size: int) -> void:
	var f := font_for(size)
	if f != null:
		c.add_theme_font_override("font", f)
	c.add_theme_font_size_override("font_size", size)


static func label(text: String, size: int = 12, color: Color = TEXT) -> Label:
	var l := Label.new()
	l.text = text
	apply_font(l, size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	l.add_theme_constant_override("outline_size", 2)
	return l


static func panel_style(border: Color = BORDER) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = PANEL
	s.border_color = border
	s.set_border_width_all(1)
	s.set_corner_radius_all(2)
	s.set_content_margin_all(6)
	return s


## 가로 막대 (체력·경험치)
static func bar(fill: Color, size: Vector2) -> ProgressBar:
	var b := ProgressBar.new()
	b.show_percentage = false
	b.custom_minimum_size = size
	b.size = size
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0, 0, 0, 0.6)
	bg.border_color = Color(0, 0, 0, 0.9)
	bg.set_border_width_all(1)
	var fg := StyleBoxFlat.new()
	fg.bg_color = fill
	b.add_theme_stylebox_override("background", bg)
	b.add_theme_stylebox_override("fill", fg)
	return b


## 화면 비율이 달라도(모바일 와이드) 제자리에 오도록 기준점(anchor)에 붙인다.
## anchor: (0,0)=왼쪽 위, (1,1)=오른쪽 아래, (0.5,0)=가운데 위. pos는 기준점에서의 위치.
static func place(c: Control, anchor: Vector2, pos: Vector2, size: Vector2 = Vector2.ZERO) -> void:
	c.anchor_left = anchor.x
	c.anchor_right = anchor.x
	c.anchor_top = anchor.y
	c.anchor_bottom = anchor.y
	c.offset_left = pos.x
	c.offset_top = pos.y
	c.offset_right = pos.x + size.x
	c.offset_bottom = pos.y + size.y


## 화면 가로 전체 폭, 위에서 y (가운데 정렬 글자용)
static func wide(c: Control, y: float, h: float = 14.0) -> void:
	c.anchor_left = 0.0
	c.anchor_right = 1.0
	c.anchor_top = 0.0
	c.anchor_bottom = 0.0
	c.offset_left = 0.0
	c.offset_right = 0.0
	c.offset_top = y
	c.offset_bottom = y + h


## 터치 화면 기기인가 (휴대폰·태블릿). --touch 인자로 PC에서도 켤 수 있다.
static func is_touch() -> bool:
	if OS.get_cmdline_user_args().has("--touch"):
		return true
	if OS.has_feature("mobile") or OS.has_feature("web_android") or OS.has_feature("web_ios"):
		return true
	# 웹 브라우저: 터치 화면이 있으면 (휴대폰·태블릿)
	return OS.has_feature("web") and DisplayServer.is_touchscreen_available()
