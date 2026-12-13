class_name Tutorial
extends CanvasLayer
## 처음 하는 사람을 위한 한 번뿐인 안내. 상황이 처음 생길 때 화면 아래에 4초 띄운다.
## 본 안내는 GameState.records_path의 [tutorial]에 기록 (다시 안 나옴).

const SHOW_TIME := 4.0
## id → [키보드 문구, 터치 문구]
const HINTS := {
	"move": ["WASD로 이동 — 무기는 알아서 공격한다", "화면 왼쪽을 끌어 이동 — 무기는 알아서 공격한다"],
	"windup": ["적이 붉게 빛나면 공격 직전! 그때 Shift = 패링 (기절)", "적이 붉게 빛나면 공격 직전! 그때 패링 = 기절"],
	"hurt": ["Space = 회피 (잠깐 무적). 공격을 흘려라", "회피 버튼 = 잠깐 무적. 공격을 흘려라"],
	"rage": ["분노가 가득! R = 궁극기", "분노가 가득! R = 궁극기"],
	"boss": ["보스의 공격은 바닥에 미리 보인다 — 표시를 피하라", "보스의 공격은 바닥에 미리 보인다 — 표시를 피하라"],
	"levelup": ["카드를 골라 강해진다. 최대 레벨 무기 + 짝 패시브 = 진화", "카드를 골라 강해진다. 최대 레벨 무기 + 짝 패시브 = 진화"],
}

var main: Main
var current := ""
var _label: Label
var _panel: Panel
var _t := 0.0
var _queue: Array[String] = []
var _seen := {}


func _ready() -> void:
	layer = 6
	process_mode = Node.PROCESS_MODE_ALWAYS
	_panel = Panel.new()
	_panel.add_theme_stylebox_override("panel", UiKit.panel_style(UiKit.GOLD))
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.visible = false
	add_child(_panel)
	_label = UiKit.label("", 10, UiKit.TEXT)
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_panel.add_child(_label)
	var cfg := ConfigFile.new()
	cfg.load(GameState.records_path)
	for id in HINTS:
		_seen[id] = cfg.get_value("tutorial", id, false)


func seen(id: String) -> bool:
	return _seen.get(id, false)


## 처음이면 보여 준다 (이미 보고 있으면 줄 세움)
func show_once(id: String) -> void:
	if seen(id) or id == current or id in _queue:
		return
	_queue.append(id)


func _process(delta: float) -> void:
	if current != "":
		_t -= delta
		_panel.modulate.a = clampf(_t / 0.4, 0.0, 1.0)
		if _t <= 0.0:
			current = ""
			_panel.visible = false
	if current == "" and not _queue.is_empty():
		_show(_queue.pop_front())
	if main != null and not main.player.dead and not get_tree().paused:
		_watch()


func _show(id: String) -> void:
	current = id
	_t = SHOW_TIME
	_seen[id] = true
	var cfg := ConfigFile.new()
	cfg.load(GameState.records_path)
	cfg.set_value("tutorial", id, true)
	cfg.save(GameState.records_path)
	_label.text = HINTS[id][1 if UiKit.is_touch() else 0]
	var w := _label.get_minimum_size().x + 16.0
	UiKit.place(_panel, Vector2(0.5, 1), Vector2(-w / 2.0, -70), Vector2(w, 18))
	_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_label.offset_top = 2
	_panel.visible = true
	_panel.modulate.a = 1.0


## 상황 감시 (가벼운 것만)
func _watch() -> void:
	if not seen("move") and main.elapsed > 0.5:
		show_once("move")
	if not seen("windup"):
		for e in main.enemies.in_radius(main.player.body_center(), 40.0):
			if e.windup_t > 0.0:
				show_once("windup")
				break
	if not seen("hurt") and main.player.hp < main.player.max_hp() * 0.7:
		show_once("hurt")
	if not seen("rage") and main.skills.rage_full():
		show_once("rage")
	if not seen("boss") and main.boss != null:
		show_once("boss")
	if not seen("levelup") and main.level >= 2:
		show_once("levelup")
