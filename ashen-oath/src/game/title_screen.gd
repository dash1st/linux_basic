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

var _t := 0.0
var _hint: Label
var _started := false


func _ready() -> void:
	RenderingServer.set_default_clear_color(Color("0d0b10"))
	size = Vector2(480, 270)

	var hero := TextureRect.new()
	hero.texture = SpriteAtlas.texture("knight_m_idle_anim_f0")
	hero.position = Vector2(222, 30)
	hero.size = Vector2(36, 56)
	hero.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	hero.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	add_child(hero)

	var title := UiKit.label("잿빛 던전의 맹세", 24, UiKit.GOLD)
	title.position = Vector2(0, 88)
	title.size = Vector2(480, 30)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(title)

	var sub := UiKit.label("방패기사", 12, UiKit.DIM)
	sub.position = Vector2(0, 116)
	sub.size = Vector2(480, 14)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(sub)

	for i in CONTROLS.size():
		var row: Array = CONTROLS[i]
		var k := UiKit.label(row[0], 12, UiKit.GOLD)
		k.position = Vector2(84, 140 + i * 15)
		k.size = Vector2(50, 14)
		k.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		add_child(k)
		var d := UiKit.label(row[1], 12)
		d.position = Vector2(144, 140 + i * 15)
		add_child(d)

	_hint = UiKit.label("아무 키나 눌러 시작", 12, UiKit.TEXT)
	_hint.position = Vector2(0, 248)
	_hint.size = Vector2(480, 14)
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(_hint)


func _process(delta: float) -> void:
	_t += delta
	_hint.modulate.a = 0.55 + 0.45 * sin(_t * 4.0)


func _unhandled_input(event: InputEvent) -> void:
	if _started:
		return
	var go := false
	if event is InputEventKey and event.pressed and not event.echo:
		go = true
	elif event is InputEventMouseButton and event.pressed:
		go = true
	elif event is InputEventJoypadButton and event.pressed:
		go = true
	if go:
		_started = true
		get_tree().change_scene_to_file(MAIN_SCENE)
