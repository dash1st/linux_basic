class_name DamageNumbers
extends Node2D
## 피해 숫자를 한 노드가 한꺼번에 그린다 (0.20.7).
## 예전엔 숫자 하나가 Label 하나 — 글자 노드마다 따로 그려 적이 꽉 찬 화면에서 그리기 호출이 100 넘게 늘었다
## (휴대폰 웹에서 악몽·협동 랙의 큰 몫). 이제 숫자가 몇 개든 그리기 한 번.

const LIFE := 0.45
const FADE_DELAY := 0.15
const RISE := 10.0

## [자리, 글자, 색, 크기, 지난 시간, 글꼴]
var _items: Array = []


static func of(parent: Node) -> DamageNumbers:
	var dn: DamageNumbers = parent.get_meta("_dmgnum", null) if parent.has_meta("_dmgnum") else null
	if dn != null and is_instance_valid(dn):
		return dn
	dn = DamageNumbers.new()
	dn.name = "DamageNumbers"
	dn.z_index = 50
	parent.add_child(dn)
	parent.set_meta("_dmgnum", dn)
	return dn


func add(pos: Vector2, text: String, color: Color, size: int) -> void:
	var f := UiKit.font_for(size)
	_items.append([pos, text, color, size, 0.0, f if f != null else ThemeDB.fallback_font])
	set_process(true)


func count() -> int:
	return _items.size()


## 이 색 숫자가 몇 개 떠 있나 (테스트용)
func count_color(colors: Array) -> int:
	var n := 0
	for it: Array in _items:
		if it[2] in colors:
			n += 1
	return n


func _process(delta: float) -> void:
	var i := 0
	while i < _items.size():
		var it: Array = _items[i]
		it[4] += delta
		if it[4] >= LIFE:
			_items.remove_at(i)
			Fx._numbers_alive -= 1
			continue
		i += 1
	if _items.is_empty():
		set_process(false)
	queue_redraw()


func _exit_tree() -> void:
	Fx._numbers_alive -= _items.size()
	_items.clear()


func _draw() -> void:
	for it: Array in _items:
		var t: float = it[4]
		# 예전 Label 트윈과 같게: 0.45초 동안 10px 떠오름(감속), 0.15초 뒤부터 사라짐
		var k := 1.0 - pow(1.0 - t / LIFE, 2.0)
		var size: int = it[3]
		var p: Vector2 = it[0] + Vector2(0, -RISE * k + size)
		var c: Color = it[2]
		c.a = 1.0 - clampf((t - FADE_DELAY) / (LIFE - FADE_DELAY), 0.0, 1.0)
		var f: Font = it[5]
		draw_string_outline(f, p, it[1], HORIZONTAL_ALIGNMENT_LEFT, -1, size, 2, Color(0, 0, 0, c.a))
		draw_string(f, p, it[1], HORIZONTAL_ALIGNMENT_LEFT, -1, size, c)
