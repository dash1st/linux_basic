class_name ItemBag
extends Node
## 아이템 칸 3개 (0.19 Phase 3). 버튼을 늘리지 않으려고 상호작용(F)을 같이 쓴다:
## - 가까이에 쓸 물건(상자·계단·상인…)이 없을 때 F를 짧게 → 지금 칸의 아이템 사용
## - F를 길게(HOLD초) → 다음 칸으로 바꾸기
## 주문서는 화면을 멈추고 컷인을 보여 준 뒤 발동 (협동: 모두 멈추고 모두에게 같은 컷인).
## 상점(ShopScreen)도 여기서 열고 닫는다 (협동: 한 명이 들어가면 모두, 모두 나오거나 40초가 지나면 함께 나옴).

const SLOTS := 3
const HOLD := 0.4

var main: Main
## 칸마다 {id, n} (빈 칸은 빈 사전)
var slots: Array[Dictionary] = [{}, {}, {}]
var cur := 0
var shop: ShopScreen
var _press := -1.0
var _cycled := false
var _casting := false
var _bar: Control


static func attach(m: Main) -> ItemBag:
	var b := ItemBag.new()
	b.name = "ItemBag"
	b.main = m
	m.add_child(b)
	b.shop = ShopScreen.new()
	b.shop.bag = b
	m.add_child(b.shop)
	b._bar = ItemBar.new()
	b._bar.bag = b
	m.hud.add_child(b._bar)
	UiKit.place(b._bar, Vector2(0, 1), Vector2(6, -50), Vector2(64, 20))
	return b


## 게임을 멈추게 하는 내 화면이 떠 있나 (상점·주문서 컷인)
func busy() -> bool:
	return shop.visible or _casting


func is_empty() -> bool:
	for s in slots:
		if not s.is_empty():
			return false
	return true


func count(id: String) -> int:
	var n := 0
	for s in slots:
		if s.get("id", "") == id:
			n += int(s.n)
	return n


## 넣을 수 있나: 들고 다닐 수 있는 수(물약 5·나머지 3) 안이고, 같은 것이 있는 칸이나 빈 칸이 있으면
func can_add(id: String) -> bool:
	if count(id) >= ItemDefs.stack(id):
		return false
	for s in slots:
		if s.get("id", "") == id or s.is_empty():
			return true
	return false


func add(id: String) -> bool:
	if not can_add(id):
		return false
	for s in slots:
		if s.get("id", "") == id:
			s.n = int(s.n) + 1
			return true
	for i in SLOTS:
		if slots[i].is_empty():
			slots[i] = {id = id, n = 1}
			if slots[cur].is_empty():
				cur = i
			return true
	return false


## 반지가 가득 찬 반지 상자 같은 보상: 넣을 수 있는 아이템 하나를 무작위로 (주문서 우선). 못 넣으면 ""
func grant_random() -> String:
	var ok: Array = ItemDefs.ORDER.filter(func(id): return can_add(id))
	if ok.is_empty():
		return ""
	var scrolls: Array = ok.filter(func(id): return ItemDefs.is_scroll(id))
	var pick: String = (scrolls if not scrolls.is_empty() and randf() < 0.7 else ok).pick_random()
	add(pick)
	return pick


func current() -> String:
	return slots[cur].get("id", "")


## 다음 칸 (빈 칸은 건너뜀)
func cycle() -> void:
	for k in range(1, SLOTS + 1):
		var i := (cur + k) % SLOTS
		if not slots[i].is_empty():
			cur = i
			break
	if current() != "":
		Fx.text(main.fx_layer, main.player.global_position - Vector2(0, 30), ItemDefs.title(current()), ItemDefs.color(current()), 8)
		Sfx.play("gem")


## 지금 칸 사용
func use_current() -> bool:
	var id := current()
	if id == "" or _casting or main.player.dead:
		return false
	var s := slots[cur]
	s.n = int(s.n) - 1
	if int(s.n) <= 0:
		slots[cur] = {}
		cycle()
	if ItemDefs.is_scroll(id):
		_cast_scroll(id)
	else:
		ItemEffects.cast(main, id)
	return true


func _cast_scroll(id: String) -> void:
	_casting = true
	if main.coop != null:
		Net.inst.send(0, "bigcut", [id, main.player.hero.display_name if main.player.hero != null else ""])
		Net.inst.send(0, "choosing", [true])
		main.coop_update_hold()
	else:
		get_tree().paused = true
	var c := show_cutin(id, "")
	await c.finished
	_casting = false
	if main.coop != null:
		Net.inst.send(0, "choosing", [false])
		main.coop_update_hold()
	elif not (main.level_up.visible or main.stage_stats.visible or shop.visible or main.game_over.visible):
		get_tree().paused = false
	if is_instance_valid(main) and not main.player.dead:
		ItemEffects.cast(main, id)


func show_cutin(id: String, who: String) -> ScrollCutin:
	var c := ScrollCutin.new()
	c.title = ItemDefs.title(id)
	c.sub = (who + " — " if who != "" else "") + ItemDefs.LIST[id][2].replace("\n", " ")
	c.color = ItemDefs.color(id)
	main.add_child(c)
	return c


func _physics_process(delta: float) -> void:
	if main == null or main.player.dead or not main.player.input_enabled:
		_press = -1.0
		return
	if Input.is_action_just_pressed("interact"):
		var inter := main.interactions
		_press = -1.0
		if inter.nearest == null and inter.used_frame != Engine.get_physics_frames() and not is_empty():
			_press = 0.0
			_cycled = false
	if _press < 0.0:
		return
	if Input.is_action_pressed("interact"):
		_press += delta
		if _press >= HOLD and not _cycled:
			_cycled = true
			cycle()
	else:
		if not _cycled:
			use_current()
		_press = -1.0


# ─── 상점 ───

## 상인에게 말 걸었을 때 (협동이면 모두의 화면에서 불린다)
func open_shop() -> void:
	if shop.visible:
		return
	Meta.settle(main)  # 지금까지 번 잿불을 먼저 받고 (판 끝까지 기다리지 않게)
	shop.open()


## HUD 아이템 칸 (왼쪽 아래, 무기 칸 위)
class ItemBar extends Control:
	var bag: ItemBag
	var hint := true

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _process(_delta: float) -> void:
		visible = bag != null and not bag.is_empty()
		queue_redraw()

	func _draw() -> void:
		for i in ItemBag.SLOTS:
			var r := Rect2(i * 21, 0, 19, 19)
			var sel := i == bag.cur
			draw_rect(r, Color(0.08, 0.06, 0.1, 0.8))
			draw_rect(r, UiKit.GOLD if sel else Color(0.4, 0.36, 0.45), false, 1.0)
			var s: Dictionary = bag.slots[i]
			if s.is_empty():
				continue
			ItemDefs.draw_icon(self, s.id, r.grow(-2))
			if int(s.n) > 1:
				draw_string(UiKit.font_for(8), r.position + Vector2(12, 18), str(s.n), HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color.WHITE)
		if bag._press >= 0.0 and not bag._cycled:
			var k := clampf(bag._press / ItemBag.HOLD, 0.0, 1.0)
			draw_rect(Rect2(bag.cur * 21, 20, 19 * k, 2), UiKit.GOLD)
		if hint and not UiKit.is_touch():
			draw_string(UiKit.font_for(8), Vector2(0, -2), "F 사용 · 길게 바꾸기", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color(0.7, 0.65, 0.75, 0.8))
