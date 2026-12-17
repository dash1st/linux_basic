class_name StoryBanner
extends CanvasLayer
## 0.21 층 이야기 카드: 층에 들어설 때 화면 위쪽에 잠깐 (판은 멈추지 않음, 누르기 막지 않음).
## 왼쪽 그림(층 문양 + 보스 그림자) · 오른쪽 "N층 · 봉인 이름" + 두 줄. 처음 본 층은 길게, 본 적 있으면 짧게.
## 보스가 나오면 boss_quote()로 보스 한 마디.

const LONG := 5.5
const SHORT := 3.0
const SIZE := Vector2(300, 74)

var key := 1
var floor_num := 1
var boss := "big_demon"
var hold := LONG
var _panel: Control


static func show_floor(main: Main) -> StoryBanner:
	var coop := Story.together(main)
	var b := StoryBanner.new()
	b.floor_num = main.floor_num
	b.key = Story.floor_key(main.floor_num, coop)
	b.boss = Story.boss_sprite(main.floor_num, coop)
	var seen_key := "floor_%d" % b.key
	b.hold = SHORT if Story.seen(seen_key) else LONG
	Story.mark(seen_key)
	main.add_child(b)
	return b


## 보스 첫 등장 한 마디: 말풍선처럼 보스 머리 위를 따라다니며 QUOTE초 (떠오르는 글은 1초 남짓이라 읽기 어려웠다 — 점검 6번)
static func boss_quote(main: Main, boss_node: Node2D) -> BossQuote:
	var key := Story.floor_key(main.floor_num, Story.together(main))
	var line: String = Story.floor_info(key)[2]
	if line == "" or boss_node == null:
		return null
	var q := BossQuote.new()
	q.boss = boss_node
	q.text = "「%s」" % line
	q.color = Story.floor_color(key).lightened(0.35)
	main.fx_layer.add_child(q)
	return q


class BossQuote extends Node2D:
	const LIFE := 2.0  # 4초는 길다는 의견 (0.21.3)
	var boss: Node2D
	var text := ""
	var color := Color.WHITE
	var _t := 0.0
	var _label: Label

	func _ready() -> void:
		z_index = 70
		_label = UiKit.label(text, 9, color)
		_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_label.size = Vector2(240, 12)
		_label.position = Vector2(-120, 0)
		var bg := ColorRect.new()
		bg.color = Color(0.02, 0.01, 0.03, 0.7)
		var w := minf(240.0, text.length() * 9.0 + 10.0)
		bg.size = Vector2(w, 14)
		bg.position = Vector2(-w / 2.0, -1)
		add_child(bg)
		add_child(_label)
		_follow()

	func _process(delta: float) -> void:
		_t += delta
		_follow()
		modulate.a = clampf(minf(_t / 0.25, (LIFE - _t) / 0.5), 0.0, 1.0)
		if _t >= LIFE or boss == null or not is_instance_valid(boss):
			queue_free()

	func _follow() -> void:
		if boss != null and is_instance_valid(boss):
			var top := 40.0
			if boss.has_method("body_center"):
				top = maxf(30.0, (boss.global_position.y - boss.body_center().y) * 2.0 + 14.0)
			global_position = (boss.global_position - Vector2(0, top)).round()


func _ready() -> void:
	layer = 40
	var info := Story.floor_info(key)
	var col := Story.floor_color(key)
	_panel = Control.new()
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.anchor_left = 0.5
	_panel.anchor_right = 0.5
	_panel.offset_left = -SIZE.x / 2.0
	_panel.offset_right = SIZE.x / 2.0
	_panel.offset_top = 22.0
	_panel.offset_bottom = 22.0 + SIZE.y
	add_child(_panel)
	var bg := ColorRect.new()
	bg.color = Color(0.03, 0.025, 0.04, 0.88)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_panel.add_child(bg)
	var art := StoryArt.new()
	art.scene = "floor"
	art.floor_key = key
	art.boss_sprite = boss
	art.position = Vector2.ZERO
	art.size = Vector2(SIZE.y, SIZE.y)
	_panel.add_child(art)
	var head := UiKit.label("%d층 · %s" % [floor_num, info[0]], 12, col.lightened(0.2))
	head.position = Vector2(SIZE.y + 8, 6)
	_panel.add_child(head)
	var body := UiKit.label(info[1], 9, UiKit.TEXT)
	body.position = Vector2(SIZE.y + 8, 26)
	body.size = Vector2(SIZE.x - SIZE.y - 14, 44)
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_panel.add_child(body)
	var edge := ColorRect.new()
	edge.color = Color(col, 0.7)
	edge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	edge.anchor_right = 1.0
	edge.anchor_top = 1.0
	edge.anchor_bottom = 1.0
	edge.offset_top = -1.0
	_panel.add_child(edge)
	_panel.modulate.a = 0.0
	var tw := create_tween()
	tw.tween_property(_panel, "modulate:a", 1.0, 0.35)
	tw.tween_interval(hold)
	tw.tween_property(_panel, "modulate:a", 0.0, 0.6)
	tw.tween_callback(queue_free)
