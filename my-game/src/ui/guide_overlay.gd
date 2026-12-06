class_name GuideOverlay
extends CanvasLayer
## First-run guide (design/combat-v3.md §8, story-025-flow-polish): three cards shown
## one after another — 당겨서 쏘기 (pull to shoot), 속성 상성 (element matchups) and
## 스킬 버튼 (skill buttons) — with 다음 / 시작 and 건너뛰기 (skip all). It keeps
## processing while the tree is paused. Display and input only: Main shows it on the
## first run (SaveData.guide_seen) and remembers it on finished.

## The last card was closed or the guide was skipped.
signal finished

const PANEL_TEXTURE: Texture2D = preload("res://assets/sprites/cartoon/panel.svg")
const CANNON_TEXTURE: Texture2D = preload("res://assets/sprites/cartoon/cannon_barrel.svg")
## Example skill icons on the skill card.
const SKILL_TEXTURES: Array[Texture2D] = [preload("res://assets/sprites/cartoon/active_meteor.svg"),
	preload("res://assets/sprites/cartoon/active_bulwark.svg")]
## Screen pixels per art pixel of the wooden panels and icons.
const PIXEL_SCALE := 4.0
## Palette colours (tools/sprites/make_sprites.py).
const YELLOW := Color(1.0, 0.84, 0.43)
const WHITE := Color(0.96, 0.96, 0.96)
const GREY := Color(0.6, 0.6, 0.66)
const OUTLINE := Color(0.1, 0.11, 0.17)
const DIM_COLOR := Color(0.1, 0.11, 0.17, 0.72)
## Card rect (px), picture area inside it, button size.
const CARD_RECT := Rect2(60.0, 300.0, 600.0, 680.0)
const PICTURE_RECT := Rect2(40.0, 130.0, 520.0, 200.0)
const BUTTON_SIZE := Vector2(250.0, 88.0)
## Korean element names in Element.Type order (FIRE, FROST, SHOCK, PHYSICAL).
const ELEMENT_NAMES: Array[String] = ["불", "얼음", "번개", "물리"]

## Title and body text of each card.
var _steps: Array[Dictionary] = [
	{"title": "당겨서 쏘기", "body": "화면을 누른 채 아래로 당겼다 놓으면 대포가 반대쪽으로 쏩니다. 당긴 채 누르고 있으면 계속 쏘고, 둘레 링이 다 차면 놓아서 강한 한 발! 벽에 튕긴 포탄도 적을 맞힙니다."},
	{"title": "속성 상성", "body": "포탄과 보조 무기에는 속성이 있습니다. 약점을 맞히면 큰 노란 숫자, 저항하면 작은 회색 숫자가 뜹니다."},
	{"title": "스킬 버튼", "body": "아래 양쪽 버튼이 스킬입니다. 차오르면 누르세요. 목표가 필요한 스킬은 누른 뒤 필드를 눌러 떨어뜨립니다."},
]
var _step: int = 0
var _card := Control.new()
var _title: Label
var _body: Label
var _count: Label
var _picture := Control.new()
var _next_label: Label


func _ready() -> void:
	layer = 12
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	var root := Control.new()
	root.size = Vector2(720.0, 1280.0)
	add_child(root)
	var dim := ColorRect.new()
	dim.color = DIM_COLOR
	dim.size = root.size
	root.add_child(dim)
	_card.position = CARD_RECT.position
	_card.size = CARD_RECT.size
	root.add_child(_card)
	UiKit.add_panel(_card, PANEL_TEXTURE, Rect2(Vector2.ZERO, CARD_RECT.size), PIXEL_SCALE)
	_count = UiKit.add_label(_card, "", Rect2(0.0, 16.0, CARD_RECT.size.x, 36.0), 26, GREY, OUTLINE,
		HORIZONTAL_ALIGNMENT_CENTER)
	_title = UiKit.add_label(_card, "", Rect2(0.0, 52.0, CARD_RECT.size.x, 72.0), 52, YELLOW, OUTLINE,
		HORIZONTAL_ALIGNMENT_CENTER)
	_picture.position = PICTURE_RECT.position
	_picture.size = PICTURE_RECT.size
	_picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_picture.draw.connect(_on_picture_draw)
	_card.add_child(_picture)
	_body = UiKit.add_label(_card, "", Rect2(40.0, 340.0, CARD_RECT.size.x - 80.0, 200.0), 30, WHITE, OUTLINE,
		HORIZONTAL_ALIGNMENT_CENTER)
	var skip: Button = UiKit.add_tile(_card, PANEL_TEXTURE, Rect2(Vector2(40.0, 560.0), BUTTON_SIZE), PIXEL_SCALE)
	UiKit.add_label(skip, tr("건너뛰기"), Rect2(Vector2.ZERO, BUTTON_SIZE), 34, WHITE, OUTLINE,
		HORIZONTAL_ALIGNMENT_CENTER)
	skip.pressed.connect(_finish)
	var next: Button = UiKit.add_tile(_card, PANEL_TEXTURE,
		Rect2(Vector2(CARD_RECT.size.x - 40.0 - BUTTON_SIZE.x, 560.0), BUTTON_SIZE), PIXEL_SCALE)
	_next_label = UiKit.add_label(next, "", Rect2(Vector2.ZERO, BUTTON_SIZE), 34, YELLOW, OUTLINE,
		HORIZONTAL_ALIGNMENT_CENTER)
	next.pressed.connect(_on_next_pressed)


## Shows the first card.
func open() -> void:
	_step = 0
	visible = true
	_show_step()


## True while the guide is up.
func is_open() -> bool:
	return visible


## Card shown now (0-based; debug and capture).
func get_step() -> int:
	return _step


## Moves to the next card, or finishes after the last one.
func next_step() -> void:
	_on_next_pressed()


func _show_step() -> void:
	var step: Dictionary = _steps[_step]
	_count.text = "%d / %d" % [_step + 1, _steps.size()]
	_title.text = tr(step["title"])
	_body.text = tr(step["body"])
	_next_label.text = tr("시작") if _step == _steps.size() - 1 else tr("다음")
	_picture.queue_redraw()


func _on_next_pressed() -> void:
	if _step >= _steps.size() - 1:
		_finish()
		return
	_step += 1
	_show_step()


func _finish() -> void:
	if not visible:
		return
	visible = false
	finished.emit()


## The card's picture: a pulled-back cannon with its aim arrow, the four element
## colours with their names, or the two skill buttons.
func _on_picture_draw() -> void:
	var size: Vector2 = PICTURE_RECT.size
	var center: Vector2 = size * 0.5
	var font: Font = ThemeDB.fallback_font if _title.get_theme_font(&"font") == null else _title.get_theme_font(&"font")
	match _step:
		0:
			var barrel: Vector2 = Art.size(CANNON_TEXTURE) * PIXEL_SCALE
			_picture.draw_texture_rect(CANNON_TEXTURE, Rect2(center - barrel * 0.5 + Vector2(0.0, 30.0), barrel), false)
			# Pull (down) and the shot (up), as dotted pixel lines.
			for i: int in 6:
				_picture.draw_rect(Rect2(center + Vector2(90.0, 20.0 + i * 14.0), Vector2(8.0, 8.0)), GREY)
				_picture.draw_rect(Rect2(center + Vector2(-4.0, -20.0 - i * 16.0), Vector2(8.0, 8.0)), YELLOW)
			_picture.draw_rect(Rect2(center + Vector2(82.0, 104.0), Vector2(24.0, 24.0)), WHITE)
		1:
			var chip := Vector2(100.0, 100.0)
			for i: int in ELEMENT_NAMES.size():
				var at := Vector2(20.0 + i * 128.0, 20.0)
				_picture.draw_rect(Rect2(at - Vector2(4.0, 4.0), chip + Vector2(8.0, 8.0)), OUTLINE)
				_picture.draw_rect(Rect2(at, chip), Element.COLORS[i as Element.Type])
				_picture.draw_string_outline(font, at + Vector2(0.0, chip.y + 52.0), tr(ELEMENT_NAMES[i]),
					HORIZONTAL_ALIGNMENT_CENTER, chip.x, 30, 8, OUTLINE)
				_picture.draw_string(font, at + Vector2(0.0, chip.y + 52.0), tr(ELEMENT_NAMES[i]),
					HORIZONTAL_ALIGNMENT_CENTER, chip.x, 30, WHITE)
		2:
			var button := Vector2(120.0, 120.0)
			for i: int in 2:
				var at := Vector2(40.0 + i * (size.x - 80.0 - button.x), 40.0)
				_picture.draw_rect(Rect2(at - Vector2(6.0, 6.0), button + Vector2(12.0, 12.0)), OUTLINE)
				_picture.draw_rect(Rect2(at, button), Color8(58, 64, 88))
				_picture.draw_rect(Rect2(at + Vector2(0.0, button.y * 0.4), Vector2(button.x, button.y * 0.6)),
					Color8(255, 214, 110, 140))
				_picture.draw_texture_rect(SKILL_TEXTURES[i], Rect2(at + button * 0.2, button * 0.6), false)
			_picture.draw_rect(Rect2(center + Vector2(-12.0, -12.0), Vector2(24.0, 24.0)), WHITE)
