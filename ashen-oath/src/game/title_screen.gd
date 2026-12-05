class_name TitleScreen
extends Control
## 타이틀: 게임 이름 + 조작법. 아무 키(또는 클릭)나 누르면 시작.

const MAIN_SCENE := "res://src/game/main.tscn"

## [키, 설명]
const CONTROLS := [
	["WASD", "이동 (무기는 자동 공격)"],
	["Space", "구르기 — 잠깐 무적, 적을 통과 3번이면 무기 재발동"],
	["Shift", "공격 직전에 누르면 패링 / 누르고 있으면 막기"],
	["Q", "돌진 — 밀쳐서 기절, 벽에 박으면 2배"],
	["E", "도발 함성 — 밀쳐내고 받는 피해 감소"],
	["R", "성벽 — 분노 게이지가 차면 원형 방벽"],
]
## 터치 기기용 안내
const TOUCH_CONTROLS := [
	["왼쪽", "화면 왼쪽을 끌어 이동 (무기는 자동 공격)"],
	["회피", "구르기 — 잠깐 무적"],
	["패링", "공격 직전에 누르기 / 누르고 있으면 막기"],
	["Q E", "돌진 / 도발 함성"],
	["R", "성벽 — 분노 게이지가 차면"],
]

var _t := 0.0
var _hint: Label
var _started := false


func _ready() -> void:
	RenderingServer.set_default_clear_color(Color("0d0b10"))
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var touch := UiKit.is_touch()

	var hero := TextureRect.new()
	hero.texture = SpriteAtlas.texture("knight_m_idle_anim_f0")
	hero.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	hero.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	add_child(hero)
	UiKit.place(hero, Vector2(0.5, 0), Vector2(-18, 30), Vector2(36, 56))

	var title := UiKit.label("잿빛 던전의 맹세", 24, UiKit.GOLD)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(title)
	UiKit.wide(title, 88.0, 30.0)

	var sub := UiKit.label("방패기사", 10, UiKit.DIM)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(sub)
	UiKit.wide(sub, 118.0, 12.0)

	var rows: Array = TOUCH_CONTROLS if touch else CONTROLS
	for i in rows.size():
		var row: Array = rows[i]
		var k := UiKit.label(row[0], 12, UiKit.GOLD)
		k.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		add_child(k)
		UiKit.place(k, Vector2(0.5, 0), Vector2(-156, 136 + i * 16), Vector2(50, 14))
		var d := UiKit.label(row[1], 12)
		add_child(d)
		UiKit.place(d, Vector2(0.5, 0), Vector2(-96, 136 + i * 16))

	_hint = UiKit.label("화면을 눌러 시작" if touch else "아무 키나 눌러 시작", 12, UiKit.TEXT)
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(_hint)
	UiKit.wide(_hint, 248.0, 14.0)


func _process(delta: float) -> void:
	_t += delta
	_hint.modulate.a = 0.55 + 0.45 * sin(_t * 4.0)


func _input(event: InputEvent) -> void:
	if _started:
		return
	var go := false
	if event is InputEventKey and event.pressed and not event.echo:
		go = true
	elif event is InputEventMouseButton and event.pressed:
		go = true
	elif event is InputEventScreenTouch and event.pressed:
		go = true
	elif event is InputEventJoypadButton and event.pressed:
		go = true
	if go:
		_started = true
		get_tree().change_scene_to_file(MAIN_SCENE)
