class_name StageStatsScreen
extends CanvasLayer
## 층 결과·판 통계 (0.19). 층을 내려간 직후(새 층이 보인 뒤)와 결과 화면의 "통계" 버튼에서 연다.
## - 왼쪽: 받은 능력(패시브 레벨)과 지금 능력치 (피해 +45%, 재사용 -20% ...)
## - 가운데: 무엇으로 얼마나 때렸나 (무기·기술·반지·함정·콤보, 막대) — 처치 수
## - 오른쪽: 이번 층(또는 판) 처치·받은 피해·회복·패링
## - 협동: 아래에 모두를 나란히 비교 (각자 화면이 자기 몫을 세서 "stats"로 나눠 줌)
## 층 결과는 카드 고르기처럼 모두 멈춘다 (한 명이라도 보는 중이면). 협동은 AUTO_CLOSE초 뒤 저절로 닫힘.

signal closed

const AUTO_CLOSE := 15.0
const SRC_NAMES := {"skill": "기술", "ring": "반지", "trap": "함정", "combo": "협동 콤보", "terrain": "지형", "other": "화상·연쇄 등", "item": "아이템"}

## 화면 없는 테스트에서도 열지 (보통은 headless면 건너뜀)
static var force := false

var main: Main
var key := 0
var _root: Control
var _t := 0.0
var _auto := false
var _btn: Button
var _table: Control
var _table_sig := ""


func _ready() -> void:
	layer = 12
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false


static func enabled() -> bool:
	return force or DisplayServer.get_name() != "headless"


static func source_name(m: Main, k: String) -> String:
	if SRC_NAMES.has(k):
		return SRC_NAMES[k]
	if m.loadout != null and m.loadout.weapons.has(k):
		var w: Weapon = m.loadout.weapons[k]
		return "%s Lv%d" % [w.evo_name if w.evolved and w.evo_name != "" else w.def.display_name, w.level]
	if Registry.WEAPONS.has(k):
		return Registry.WEAPONS[k].display_name
	return k


## 능력치 줄 (기본값과 다른 것만)
static func stat_lines(s: PlayerStats) -> Array:
	var out := []
	var pct := func(v: float) -> int: return roundi(v * 100.0)
	if absf(s.damage_mult - 1.0) > 0.001: out.append("피해 %+d%%" % pct.call(s.damage_mult - 1.0))
	if absf(s.cooldown_mult - 1.0) > 0.001: out.append("재사용 -%d%%" % pct.call(1.0 - s.cooldown_mult))
	if absf(s.area_mult - 1.0) > 0.001: out.append("범위 %+d%%" % pct.call(s.area_mult - 1.0))
	if absf(s.move_mult - 1.0) > 0.001: out.append("이동 %+d%%" % pct.call(s.move_mult - 1.0))
	if absf(s.pickup_mult - 1.0) > 0.001: out.append("줍는 거리 %+d%%" % pct.call(s.pickup_mult - 1.0))
	if s.max_hp_bonus > 0.0: out.append("최대 체력 +%d" % roundi(s.max_hp_bonus))
	if s.amount_bonus > 0: out.append("투사체 +%d" % s.amount_bonus)
	if s.armor > 0.0: out.append("방어 %d%%" % pct.call(s.armor))
	if absf(s.rage_mult - 1.0) > 0.001: out.append("분노 %+d%%" % pct.call(s.rage_mult - 1.0))
	if absf(s.heal_mult - 1.0) > 0.001: out.append("받는 회복 %+d%%" % pct.call(s.heal_mult - 1.0))
	if s.parry_bonus > 0.0: out.append("패링 시간 +%.2f초" % s.parry_bonus)
	if s.crit_chance > 0.0: out.append("치명타 %d%%" % pct.call(s.crit_chance))
	if absf(s.xp_mult - 1.0) > 0.001: out.append("경험치 %+d%%" % pct.call(s.xp_mult - 1.0))
	if absf(s.taken_mult - 1.0) > 0.001: out.append("받는 피해 %+d%%" % pct.call(s.taken_mult - 1.0))
	return out


## 내 몫 요약 (다른 화면에 보낼 수 있게 기본 값만)
static func summary(m: Main, floor_only: bool) -> Dictionary:
	var snap := RunStats.snapshot(floor_only, m.parries, m.kills)
	var src := []
	var total := 0.0
	for k in snap["dmg"]:
		total += float(snap["dmg"][k])
		src.append([source_name(m, k), roundi(snap["dmg"][k]), int(snap["kills"].get(k, 0))])
	src.sort_custom(func(a, b): return a[1] > b[1])
	var pas := []
	if m.loadout != null:
		for id in m.loadout.passives:
			var pd: PassiveDef = Registry.PASSIVES.get(id)
			var lv := int(m.loadout.passives[id])
			pas.append([pd.display_name if pd != null else str(id), lv, pd.total_text(lv) if pd != null else ""])
	var tag := ""
	if Net.inst.active:
		tag = "P%d " % (Net.inst.order().find(Net.inst.my_id()) + 1)
	return {"name": tag + m.player.hero.display_name, "color": m.player.hero.color.to_html(), "lv": m.level,
		"dmg": roundi(total), "kills": int(snap["kills_total"]), "taken": roundi(snap["taken"]), "healed": roundi(snap["healed"]),
		"parries": int(snap["parries"]), "src": src.slice(0, 7), "passives": pas, "stats": stat_lines(m.stats)}


## 층 결과 (floor_n층을 막 끝냄). mine: summary(main, true)를 층을 옮기기 전에 떠 둔 것
func open_floor(floor_n: int, mine: Dictionary) -> void:
	key = floor_n
	_build("%d층 결과" % floor_n, mine, "이번 층")
	_auto = Net.inst.active
	if main.coop != null:
		Net.inst.send(0, "choosing", [true])
		main.coop_update_hold()
	else:
		main.get_tree().paused = true


## 판 통계 (결과 화면 위에)
func open_run(mine: Dictionary) -> void:
	key = 0
	_build("이번 판 통계", mine, "판 전체")
	_auto = false


func _build(title: String, mine: Dictionary, scope: String) -> void:
	if _root != null:
		_root.queue_free()
	_t = 0.0
	_table_sig = ""
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_root)
	var dim := ColorRect.new()
	dim.color = Color(0.02, 0.03, 0.06, 0.88)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.add_child(dim)
	var head := UiKit.label(title, 16, UiKit.GOLD)
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_root.add_child(head)
	UiKit.wide(head, 6.0, 18.0)

	# 왼쪽: 받은 능력 (0.20.5 피드백 "수치가 궁금하다": 패시브마다 모은 효과를 옆에) + 지금 능력치 합계
	var left := _panel(Vector2(-236, 28), Vector2(150, 144), "받은 능력", Color("c9a8ff"))
	var y := 15.0
	if mine["passives"].is_empty():
		_line(left, "(없음)", y, UiKit.DIM)
		y += 9.0
	for p in mine["passives"]:
		_line(left, "%s %d" % [p[0], p[1]], y, UiKit.TEXT)
		if p.size() > 2 and str(p[2]) != "":
			var v := _line(left, str(p[2]), y, Color("8fe3ff"))
			v.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			v.size.x = 140.0
		y += 9.0
	# 합계 (직업·맹세의 화로·반지까지 모두 더한 값) — 자리가 남는 만큼
	var sl: Array = mine["stats"]
	if not sl.is_empty() and y <= 124.0:
		y += 2.0
		_line(left, "합계", y, UiKit.DIM)
		y += 9.0
	for i in sl.size():
		if y > 134.0:
			break
		_line(left, sl[i], y, Color("ffd98a"), (i % 2) * 72.0)
		if i % 2 == 1:
			y += 9.0

	# 가운데: 무기별 피해
	var mid := _panel(Vector2(-80, 28), Vector2(170, 144), "무엇으로 때렸나", Color("ff9a4d"))
	var src: Array = mine["src"]
	var top := 1.0
	for s in src:
		top = maxf(top, float(s[1]))
	y = 16.0
	if src.is_empty():
		_line(mid, "(아직 없음)", y, UiKit.DIM)
	for s in src:
		_line(mid, str(s[0]), y, UiKit.TEXT)
		var kills := ("  %d처치" % s[2]) if int(s[2]) > 0 else ""
		var num := _line(mid, "%d%s" % [s[1], kills], y, UiKit.DIM)
		num.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		num.size.x = 160.0
		var bar := ColorRect.new()
		bar.color = Color(1.0, 0.6, 0.3, 0.75)
		bar.position = Vector2(5, y + 10)
		bar.size = Vector2(maxf(1.0, 158.0 * float(s[1]) / top), 2)
		mid.add_child(bar)
		y += 17.0

	# 오른쪽: 요약
	var right := _panel(Vector2(96, 28), Vector2(140, 144), scope, Color("7dffa0"))
	var rows := [["넣은 피해", str(mine["dmg"])], ["처치", str(mine["kills"])], ["받은 피해", str(mine["taken"])],
		["회복", str(mine["healed"])], ["패링", str(mine["parries"])], ["레벨", str(mine["lv"])]]
	for i in rows.size():
		_line(right, rows[i][0], 18.0 + i * 14.0, UiKit.DIM)
		var v := _line(right, rows[i][1], 18.0 + i * 14.0, UiKit.TEXT)
		v.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		v.size.x = 130.0

	# 협동 비교표 (받는 대로 채워짐)
	_table = Control.new()
	_root.add_child(_table)
	UiKit.place(_table, Vector2(0.5, 0), Vector2(-236, 176), Vector2(472, 64))
	_mine_cache = mine

	var touch := UiKit.is_touch()
	_btn = Button.new()
	_btn.text = "계속" if touch else "계속 (F)"
	UiKit.apply_font(_btn, 12)
	_btn.add_theme_stylebox_override("normal", UiKit.panel_style(UiKit.GOLD))
	_btn.add_theme_stylebox_override("hover", UiKit.panel_style(Color.WHITE))
	_btn.add_theme_stylebox_override("pressed", UiKit.panel_style(Color.WHITE))
	_btn.add_theme_stylebox_override("focus", UiKit.panel_style(Color.WHITE))
	_btn.pressed.connect(close)
	_root.add_child(_btn)
	UiKit.place(_btn, Vector2(0.5, 1), Vector2(-50, -26), Vector2(100, 22))
	visible = true
	_refresh_table()


var _mine_cache := {}


func _panel(pos: Vector2, sz: Vector2, title: String, col: Color) -> Panel:
	var p := Panel.new()
	p.add_theme_stylebox_override("panel", UiKit.panel_style(Color(col, 0.6)))
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(p)
	UiKit.place(p, Vector2(0.5, 0), pos, sz)
	var h := UiKit.label(title, 10, col)
	h.position = Vector2(5, 2)
	p.add_child(h)
	return p


func _line(parent: Control, text: String, y: float, col: Color, x: float = 0.0) -> Label:
	var l := UiKit.label(text, 8, col)
	l.position = Vector2(5 + x, y)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(l)
	return l


## 협동: 나 + 받은 동료 요약을 한 줄씩
func _refresh_table() -> void:
	if _table == null or main == null or main.party == null:
		return
	var all := [_mine_cache]
	for id in Net.inst.order():
		if id == Net.inst.my_id():
			continue
		var got: Dictionary = main.party.summaries.get(id, {})
		if got.has(key):
			all.append(got[key])
	var sig := str(all.size())
	if sig == _table_sig:
		return
	_table_sig = sig
	for c in _table.get_children():
		c.queue_free()
	var cols := [["", 0], ["피해", 130], ["처치", 190], ["받은 피해", 236], ["회복", 300], ["패링", 346], ["가장 센 공격", 388]]
	for c in cols:
		var h := UiKit.label(c[0], 8, UiKit.DIM)
		h.position = Vector2(c[1], 0)
		_table.add_child(h)
	for i in all.size():
		var s: Dictionary = all[i]
		var best: String = s["src"][0][0] if not s["src"].is_empty() else "-"
		var vals := [s["name"] + " Lv%d" % s["lv"], str(s["dmg"]), str(s["kills"]), str(s["taken"]), str(s["healed"]), str(s["parries"]), best]
		for j in cols.size():
			var l := UiKit.label(vals[j], 8, Color(s["color"]) if j == 0 else UiKit.TEXT)
			l.position = Vector2(cols[j][1], 11 + i * 11)
			_table.add_child(l)


func _process(delta: float) -> void:
	if not visible:
		return
	_t += delta
	_refresh_table()
	if _auto:
		var left := ceili(AUTO_CLOSE - _t)
		_btn.text = "계속 (%d)" % left
		if _t >= AUTO_CLOSE:
			close()


func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("interact"):
		get_viewport().set_input_as_handled()
		close()


func close() -> void:
	if not visible:
		return
	visible = false
	if _root != null:
		_root.queue_free()
		_root = null
	_table = null
	if key > 0 and main != null:
		if main.coop != null:
			Net.inst.send(0, "choosing", [false])
			main.coop_update_hold()
		else:
			main.get_tree().paused = false
	closed.emit()
