class_name ShopScreen
extends CanvasLayer
## 떠돌이 상인 상점 화면 (0.19 Phase 3). 잿불(맹세의 화로와 같은 지갑)로 산다. 협동은 각자 자기 지갑.
## 혼자: 나가기(F)를 누르면 닫힘.
## 협동: 한 명이 상인에게 말 걸면 모두 열림(게임도 모두 멈춤). 나가기를 누르면 "기다리는 중"이 되고,
##       모두 나가기를 눌렀거나 AUTO_CLOSE초가 지나면 방장이 "shop_close"를 보내 모두 함께 닫힌다.

signal closed

## 협동: 동료에게 잿불 보내기 (0.19 피드백 — 많이 번 사람이 모자란 사람에게). 한 번에 보내는 양
const GIFTS := [10, 50]

## 협동: 이 초가 지나면 모두 함께 나감 (테스트에서 줄임)
static var auto_close := 40.0
const CARD := Vector2(150, 50)

var bag: ItemBag
var _root: Control
var _wallet: Label
var _status: Label
var _cards: Array[Button] = []
var _leave: Button
var _t := 0.0
var _left := false
## 잿불 받을 동료 번호 (협동)
var gift_to := 0
var _gift_target: Button
var _gift_btns: Array[Button] = []
var _gift_note: Label
## 방장: 나가기를 누른 사람
var _done := {}


func _ready() -> void:
	layer = 12
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false


func _main() -> Main:
	return bag.main


func open() -> void:
	visible = true
	_t = 0.0
	_left = false
	_done.clear()
	_build()
	var m := _main()
	if m.coop != null:
		Net.inst.send(0, "choosing", [true])
		m.coop_update_hold()
	else:
		get_tree().paused = true
	Sfx.play("ring")


func _build() -> void:
	if _root != null:
		_root.queue_free()
	_cards.clear()
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_root)
	var dim := ColorRect.new()
	dim.color = Color(0.03, 0.02, 0.05, 0.86)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.add_child(dim)
	var title := UiKit.label("떠돌이 상인", 16, UiKit.GOLD)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_root.add_child(title)
	UiKit.wide(title, 6.0, 18.0)
	var hint := UiKit.label("\"잿불만 있으면 뭐든 팔지.\"   숫자키·클릭으로 사기", 9, UiKit.DIM)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_root.add_child(hint)
	UiKit.wide(hint, 25.0, 11.0)
	_wallet = UiKit.label("", 11, Color("ffb36b"))
	_wallet.position = Vector2(10, 8)
	_root.add_child(_wallet)
	for i in ItemDefs.ORDER.size():
		var id: String = ItemDefs.ORDER[i]
		var b := Button.new()
		b.position = Vector2(9 + (i % 3) * (CARD.x + 6), 40 + (i / 3) * (CARD.y + 4))
		b.size = CARD
		b.focus_mode = Control.FOCUS_ALL
		b.add_theme_stylebox_override("normal", UiKit.panel_style(ItemDefs.color(id).darkened(0.35)))
		var hover := UiKit.panel_style(Color.WHITE)
		hover.bg_color = Color(0.16, 0.13, 0.2, 0.95)
		b.add_theme_stylebox_override("hover", hover)
		b.add_theme_stylebox_override("focus", hover)
		b.add_theme_stylebox_override("pressed", hover)
		var dis := UiKit.panel_style(Color(0.25, 0.22, 0.28))
		dis.bg_color = Color(0.06, 0.05, 0.07, 0.9)
		b.add_theme_stylebox_override("disabled", dis)
		b.pressed.connect(buy.bind(id))
		var icon := Control.new()
		icon.position = Vector2(4, 9)
		icon.size = Vector2(30, 30)
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		icon.draw.connect(func(): ItemDefs.draw_icon(icon, id, Rect2(Vector2.ZERO, icon.size)))
		b.add_child(icon)
		var name_l := UiKit.label("%d %s" % [i + 1, ItemDefs.title(id)], 9, ItemDefs.color(id))
		name_l.position = Vector2(38, 3)
		name_l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(name_l)
		var price := UiKit.label("잿불 %d" % ItemDefs.price(id), 8, Color("ffb36b"))
		price.position = Vector2(CARD.x - 40, 4)
		price.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(price)
		var desc := UiKit.label(ItemDefs.LIST[id][2], 8, UiKit.TEXT)
		desc.position = Vector2(38, 18)
		desc.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(desc)
		_root.add_child(b)
		_cards.append(b)
	var bar := ItemBag.ItemBar.new()
	bar.bag = bag
	bar.hint = false
	bar.position = Vector2(10, 220)
	bar.size = Vector2(64, 20)
	_root.add_child(bar)
	var bl := UiKit.label("내 아이템 칸", 8, UiKit.DIM)
	bl.position = Vector2(10, 207)
	_root.add_child(bl)
	_leave = Button.new()
	_leave.text = "나가기 (F)"
	UiKit.apply_font(_leave, 11)
	_leave.position = Vector2(370, 216)
	_leave.size = Vector2(100, 24)
	_leave.add_theme_stylebox_override("normal", UiKit.panel_style(UiKit.GOLD))
	_leave.pressed.connect(leave)
	_root.add_child(_leave)
	_status = UiKit.label("", 9, Color("8fe3ff"))
	_status.position = Vector2(90, 222)
	_root.add_child(_status)
	_build_gift()
	_refresh()
	if not _cards.is_empty():
		_cards[0].grab_focus.call_deferred()


## 협동: 맨 아래 줄 "동료에게 잿불 [P2 ▶] [10 보내기] [50 보내기]"
func _build_gift() -> void:
	_gift_btns.clear()
	_gift_target = null
	_gift_note = null
	var ids := _partner_ids()
	if ids.is_empty():
		return
	if not gift_to in ids:
		gift_to = ids[0]
	var l := UiKit.label("동료에게 잿불 보내기", 8, UiKit.DIM)
	l.position = Vector2(10, 250)
	_root.add_child(l)
	_gift_target = _small_btn("", Vector2(104, 246), 70.0)
	_gift_target.pressed.connect(cycle_gift_target)
	for i in GIFTS.size():
		var n: int = GIFTS[i]
		var b := _small_btn("%d 보내기" % n, Vector2(180 + i * 70, 246), 64.0)
		b.pressed.connect(func(): gift(n))
		_gift_btns.append(b)
	_gift_note = UiKit.label("", 8, Color("ffb36b"))
	_gift_note.position = Vector2(322, 250)
	_root.add_child(_gift_note)


func _small_btn(text: String, at: Vector2, w: float) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	UiKit.apply_font(b, 9)
	b.position = at
	b.size = Vector2(w, 18)
	b.add_theme_stylebox_override("normal", UiKit.panel_style(Color("ff9a4d")))
	b.add_theme_stylebox_override("hover", UiKit.panel_style(Color.WHITE))
	b.add_theme_stylebox_override("pressed", UiKit.panel_style(Color.WHITE))
	b.add_theme_color_override("font_color", Color("ffb36b"))
	_root.add_child(b)
	return b


func _partner_ids() -> Array:
	var m := _main()
	if m.coop == null:
		return []
	return Net.inst.order().filter(func(id): return id != Net.inst.my_id() and m.remotes.has(id))


func cycle_gift_target() -> void:
	var ids := _partner_ids()
	if ids.is_empty():
		return
	gift_to = ids[(ids.find(gift_to) + 1) % ids.size()]
	_refresh()


## 잿불 n을 고른 동료에게. 모자라면 false
func gift(n: int) -> bool:
	if not gift_to in _partner_ids() or not Meta.spend(n):
		Sfx.play("hurt")
		return false
	Net.inst.send(gift_to, "gift", [n])
	Sfx.play("gem")
	_gift_note.text = "%s에게 %d 보냄" % [CoopParty.tag(gift_to), n]
	_refresh()
	return true


## 동료가 보낸 잿불 받기
static func receive_gift(m: Main, from_id: int, n: int) -> void:
	Meta.add_embers(n)
	Sfx.play("gem")
	Fx.text(m.fx_layer, m.player.global_position - Vector2(0, 30), "%s가 잿불 %d 보냄!" % [CoopParty.tag(from_id), n], Color("ffb36b"), 10)
	if m.items.shop.visible and m.items.shop._gift_note != null:
		m.items.shop._gift_note.text = "%s에게서 %d 받음" % [CoopParty.tag(from_id), n]
		m.items.shop._refresh()


func _refresh() -> void:
	if _wallet == null:
		return
	_wallet.text = "잿불 %d" % Meta.embers()
	if _gift_target != null:
		var who: Node2D = _main().remotes.get(gift_to)
		_gift_target.text = "%s %s ▶" % [CoopParty.tag(gift_to), who.hero.display_name if who != null and is_instance_valid(who) and who.get("hero") != null else ""]
		for i in _gift_btns.size():
			_gift_btns[i].disabled = Meta.embers() < GIFTS[i]
	for i in _cards.size():
		var id: String = ItemDefs.ORDER[i]
		_cards[i].disabled = _left or Meta.embers() < ItemDefs.price(id) or not bag.can_add(id)


func buy(id: String) -> bool:
	if not visible or _left or not bag.can_add(id) or not Meta.spend(ItemDefs.price(id)):
		Sfx.play("hurt")
		return false
	bag.add(id)
	Sfx.play("gem")
	_refresh()
	return true


func _process(delta: float) -> void:
	if not visible:
		return
	_t += delta
	var m := _main()
	if m.coop == null:
		_status.text = ""
		return
	var left := maxi(0, int(ceil(auto_close - _t)))
	var n := Net.inst.order().size()
	_status.text = ("동료를 기다리는 중... " if _left else "") + "%d초 뒤 모두 나감" % left
	if not m.is_coop_guest():
		if _t >= auto_close or (_done.size() >= n and n > 0):
			close_all()


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event.is_action_pressed("interact"):  # Esc는 일시정지 메뉴 몫
		get_viewport().set_input_as_handled()
		leave()
	elif event is InputEventKey and event.pressed and not event.echo:
		var k: int = (event as InputEventKey).keycode - KEY_1
		if k >= 0 and k < ItemDefs.ORDER.size():
			get_viewport().set_input_as_handled()
			buy(ItemDefs.ORDER[k])


## 나가기: 혼자면 닫고, 협동이면 다 나올 때까지 기다림
func leave() -> void:
	if not visible or _left:
		return
	var m := _main()
	if m.coop == null:
		close()
		return
	_left = true
	_leave.disabled = true
	_refresh()
	if m.is_coop_guest():
		Net.inst.send(Net.inst.host_id, "shop_done", [])
	else:
		mark_done(Net.inst.my_id())


## 방장: 누가 나가기를 눌렀다
func mark_done(id: int) -> void:
	_done[id] = true


## 방장: 모두 함께 닫기
func close_all() -> void:
	Net.inst.send(0, "shop_close", [])
	close()


func close() -> void:
	if not visible:
		return
	visible = false
	if _root != null:
		_root.queue_free()
		_root = null
	_wallet = null
	_cards.clear()
	var m := _main()
	if m.coop != null:
		Net.inst.send(0, "choosing", [false])
		m.coop_update_hold()
	elif not (m.level_up.visible or m.stage_stats.visible):
		get_tree().paused = false
	closed.emit()
