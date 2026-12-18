class_name Interactions
extends Node
## 상호작용 물건 관리: 배치, 가장 가까운 것 찾기, 안내 글자, F 입력.
## 배치: 시작할 때 상자 3·함정 2·제단 1 (시드 고정), 엘리트가 죽으면 그 자리에 상자.

const START_CHESTS := 4  # 0.19: 맵이 넓어져 하나 더
const TRAPS := 3  # 0.19: 맵이 넓어져 하나 더
## 처음 상자가 미믹일 확률 (MIMIC_FLOOR층부터). 테스트에서 1 / 0으로 바꿈
static var mimic_chance := 0.15
const MIMIC_FLOOR := 2
## 샘물(푸른 = 회복, 붉은 = 분노)이 나올 확률 (층마다 하나까지)
static var fountain_chance := 0.6
## 사슬에 묶인 사람이 나올 확률 (Captive.MIN_FLOOR층부터, 층마다 하나까지)
static var captive_chance := 0.5
## 0.20.3: 용병 야영지 · 대장장이 · 발판 한 쌍이 나올 확률 (따로 된 rng라 예전 배치는 그대로)
static var merc_chance := 0.4
static var smith_chance := 0.35
static var plate_chance := 0.45
## 상인이 나올 확률 (테스트에서 1 / 0으로 바꿈)
static var merchant_chance := Merchant.CHANCE
## 운명의 주사위(점술사)가 나올 확률 (0.20.8, 테스트에서 1 / 0으로 바꿈)
static var gambler_chance := Gambler.CHANCE

var main: Main
var items: Array[Interactable] = []
## 지금 쓸 수 있는 가장 가까운 것 (없으면 null)
var nearest: Interactable
## F로 물건을 쓴 물리 프레임 (아이템 칸이 같은 F를 또 쓰지 않게)
var used_frame := -1
## 이번 층의 떠돌이 상인 (없으면 null)
var merchant: Merchant
var _label: Label
var _rng := RandomNumberGenerator.new()
var _next_id := 1
## 미믹·샘물은 따로 굴린다 (원래 배치 순서를 바꾸지 않게). 시드는 층 시드에서
var _extra_rng := RandomNumberGenerator.new()
var _rng3 := RandomNumberGenerator.new()
## 0.20.8 도박사 (따로 된 rng라 예전 배치는 그대로)
var _rng4 := RandomNumberGenerator.new()
## 처음 배치 중 (협동: 처음 것은 양쪽이 같은 시드로 만들고, 나중에 생기는 것만 방장이 알린다)
var _placing := false
## 0.20.13 손님: 아직 그 층을 만들기 전에 받은 방장 물건 목록 [층, 줄들]
var _pending_sync: Array = []


func setup(m: Main) -> void:
	main = m
	_rng.seed = m.config.arena_seed + 101
	_extra_rng.seed = m.config.arena_seed + 303
	_rng4.seed = m.config.arena_seed + 707
	_rng3.seed = m.config.arena_seed + 505  # 0.20.4: 빠져 있어 첫 층 용병·대장장이·발판이 방장·손님마다 달랐다
	_label = UiKit.label("", 10, UiKit.GOLD)
	_label.z_index = 70
	_label.visible = false
	m.fx_layer.add_child(_label)
	_place()


## 층을 바꿀 때: 있던 것 모두 지우고 새 시드로 다시 배치
func reset(seed_value: int) -> void:
	for it in items:
		if is_instance_valid(it):
			it.queue_free()
	items.clear()
	nearest = null
	merchant = null
	_next_id = 1
	_rng.seed = seed_value + 101
	_extra_rng.seed = seed_value + 303
	_rng3.seed = seed_value + 505
	_rng4.seed = seed_value + 707
	_place()
	if _pending_sync.size() == 2 and int(_pending_sync[0]) == main.floor_num:
		var rows: Array = _pending_sync[1]
		_pending_sync = []
		apply_sync(main.floor_num, rows)


## 보스방: 있던 것 모두 지우고 아무것도 놓지 않는다
func reset_empty() -> void:
	for it in items:
		if is_instance_valid(it):
			it.queue_free()
	items.clear()
	nearest = null
	merchant = null


func _place() -> void:
	_placing = true
	_do_place()
	_placing = false


func _do_place() -> void:
	var m := main
	for i in START_CHESTS:
		var c := spawn_chest(_free_spot(80.0))
		c.mimic = main.floor_num >= MIMIC_FLOOR and _extra_rng.randf() < mimic_chance
	for i in TRAPS:
		var c := _free_spot(120.0, 40.0)
		var trap := SpikeTrap.new()
		_add(trap, c + Vector2(36, 0))
		trap.place_spikes(m.floor_layer, c)
	_add(BloodAltar.new(), _free_spot(90.0))
	# 샘물 (0x72 벽 분수): 쓰면 한 번 회복·분노. 다른 물건 배치 뒤에 따로 굴린다
	if _extra_rng.randf() < fountain_chance:
		var f := Fountain.new()
		f.red = _extra_rng.randf() < 0.4
		_add(f, _free_spot(100.0, 16.0))
	# 떠돌이 상인 (시드로 정해져 협동도 모두 같은 자리에)
	if main.floor_num >= Merchant.MIN_FLOOR and _rng.randf() < merchant_chance:
		merchant = Merchant.new()
		_add(merchant, near_start_spot(Merchant.NEAR_START, 16.0))
	# 사슬에 묶인 사람 (풀어 주면 보답 + 매복). 상인 다음에 (원래 배치 순서를 바꾸지 않게)
	if main.floor_num >= Captive.MIN_FLOOR and _extra_rng.randf() < captive_chance:
		var cp := Captive.new()
		cp.kind = Captive.ORDER[_extra_rng.randi() % Captive.ORDER.size()]
		_add(cp, _free_spot(150.0, 30.0))
	# 0.20.3 용병 야영지 · 대장장이 · 발판 한 쌍
	if main.floor_num >= MercCamp.MIN_FLOOR and _rng3.randf() < merc_chance:
		var mc := MercCamp.new()
		mc.kind = Companion.ORDER[_rng3.randi() % Companion.ORDER.size()]
		_add(mc, _free_spot(120.0, 20.0))
	if main.floor_num >= Blacksmith.MIN_FLOOR and _rng3.randf() < smith_chance:
		_add(Blacksmith.new(), _free_spot(140.0, 20.0))
	if _rng3.randf() < plate_chance:
		var a := PressurePlate.new()
		var b := PressurePlate.new()
		b.color = "blue"
		a.other = b
		b.other = a
		var pa := _free_spot(100.0, 12.0)
		var pb := pa
		for i in 60:
			pb = _free_spot(100.0, 12.0)
			if pb.distance_to(pa) > 140.0 and pb.distance_to(pa) < 260.0:
				break
		_add(a, pa)
		_add(b, pb)
	# 0.20.8 운명의 주사위 점술사 (예전 피의 도박사) (맨 뒤에: 앞선 배치를 바꾸지 않게)
	if main.floor_num >= Gambler.MIN_FLOOR and _rng4.randf() < gambler_chance:
		_add(Gambler.new(), _free_spot(130.0, 20.0))


## 층에 들어왔을 때: 상인이 와 있으면 알림 (0.20.5)
func announce_merchant() -> void:
	if not is_instance_valid(merchant) or not merchant.waiting():
		return
	await get_tree().create_timer(1.0, false).timeout
	if is_instance_valid(merchant) and merchant.waiting() and is_instance_valid(main):
		Fx.text(main.fx_layer, main.player.body_center() - Vector2(0, 30), "떠돌이 상인이 와 있다! (초록 점)", Color("7dffa0"), 9)


## 층 시작 자리에서 dist쯤 떨어진 트인 곳 (난수 없이 — 협동 양쪽이 같은 자리)
func near_start_spot(dist: float, clearance: float = 14.0) -> Vector2:
	var c := main.dungeon.center()
	for ring in 4:
		for k in 12:
			var q := c + Vector2.from_angle(-PI / 2.0 + k * TAU / 12.0) * (dist + ring * 24.0)
			if main.dungeon.is_blocked(q, clearance):
				continue
			var crowded := false
			for it in items:
				if is_instance_valid(it) and it.position.distance_to(q) < 30.0:
					crowded = true
			if not crowded:
				return q
	return hatch_spot(c + Vector2(0, -dist))


## 사다리 자리: near 가까이 트인 곳
func hatch_spot(near: Vector2) -> Vector2:
	for i in 40:
		var q := near + Vector2.from_angle(i * 1.3) * (i * 3.0)
		if not main.dungeon.is_blocked(q, 14.0):
			return q
	return near


func spawn_stairs(pos: Vector2) -> Stairs:
	var s := Stairs.new()
	_add(s, pos)
	return s


func spawn_ring_chest(pos: Vector2) -> Chest:
	var c := Chest.new()
	c.ring = true
	_add(c, safe_spot(pos))
	return c


func spawn_chest(pos: Vector2) -> Chest:
	var c := Chest.new()
	_add(c, safe_spot(pos))
	return c


## 0.20.13 p가 벽·기둥 안이거나 맵 밖이면 가까운 트인 바닥 (벽 밖에서 죽은 엘리트 상자를 못 열던 것)
func safe_spot(p: Vector2) -> Vector2:
	var d := main.dungeon
	if not d.is_blocked(p, 10.0):
		return p
	var r := d.floor_rect().grow(-24.0)
	var q := Vector2(clampf(p.x, r.position.x, r.end.x), clampf(p.y, r.position.y, r.end.y))
	for i in 160:
		var t := q + Vector2.from_angle(i * 0.9) * (4.0 + i * 2.5)
		if not d.is_blocked(t, 12.0):
			return t
	return d.center()


func _add(it: Interactable, pos: Vector2, id: int = 0) -> void:
	it.setup(main)
	it.position = pos
	it.net_id = id if id != 0 else _next_id
	_next_id = maxi(_next_id, it.net_id) + 1
	main.actors.add_child(it)
	items.append(it)
	# 협동 방장: 판 중에 생긴 것(엘리트 상자·반지 상자·계단)은 손님에게도
	if not _placing and main.coop != null and not main.is_coop_guest():
		Net.inst.send(0, "it_add", [kind_of(it), pos, it.net_id])


## 방장이 알려 만들 수 있는 종류 (그 밖의 것은 시드로 양쪽이 같이 만들어 "")
static func kind_of(it: Interactable) -> String:
	if it is Stairs: return "stairs"
	if it is BossDoor: return "door"
	if it is Hatch: return "hatch"
	if it is Chest: return "ring" if (it as Chest).ring else "chest"
	return ""


## 이미 다 쓴 것인가 (한 번 쓰는 물건). 대장장이는 횟수를 다 썼을 때
static func is_spent(it: Interactable) -> bool:
	if it.spent:
		return true
	for k in ["opened", "freed", "used", "_hired", "_used"]:
		if k in it and bool(it.get(k)):
			return true
	return it is Blacksmith and not it.can_use()


## 0.20.13 협동에서 나갔다 다시 들어온 사람 (사용자 제보 "상자가 보이지만 열리지 않음"):
## 다시 들어온 화면은 층을 시드로 새로 만들어, 방장이 이미 연 상자가 그대로 있고 판 중에 생긴 것(엘리트 상자)은 없었다.
## 방장이 지금 있는 물건 [번호, 종류, 자리, 다 씀]을 보내면 손님은 없는 것을 지우고 빠진 것을 만들고 다 쓴 것은 막는다.
func sync_rows() -> Array:
	var rows := []
	for it in items:
		if is_instance_valid(it) and not it.is_queued_for_deletion():
			rows.append([it.net_id, kind_of(it), it.position, is_spent(it)])
	return rows


func apply_sync(fl: int, rows: Array) -> void:
	if fl != main.floor_num:
		_pending_sync = [fl, rows]  # 층을 다 만든 뒤(reset) 맞춘다
		return
	var want := {}
	for r: Array in rows:
		want[int(r[0])] = r
	for i in range(items.size() - 1, -1, -1):
		var it := items[i]
		if not is_instance_valid(it):
			items.remove_at(i)
		elif not want.has(it.net_id):
			it.queue_free()
			items.remove_at(i)
	for r: Array in rows:
		var it := find_id(int(r[0]))
		if it == null and String(r[1]) != "":
			spawn_kind(String(r[1]), r[2], int(r[0]))
			it = find_id(int(r[0]))
		if it != null and bool(r[3]):
			it.mark_spent()
	if nearest != null and (not is_instance_valid(nearest) or nearest.spent):
		nearest = null


## 손님: 방장이 알린 물건 만들기
func spawn_kind(kind: String, pos: Vector2, id: int) -> void:
	var it: Interactable
	match kind:
		"stairs": it = Stairs.new()
		"door": it = BossDoor.new()
		"hatch": it = Hatch.new()
		"ring":
			it = Chest.new()
			(it as Chest).ring = true
		_: it = Chest.new()
	_add(it, pos, id)


func find_id(id: int) -> Interactable:
	for it in items:
		if is_instance_valid(it) and it.net_id == id:
			return it
	return null


## 장애물이 없고 플레이어 시작점에서 min_dist 이상 떨어진 바닥 위 점
func _free_spot(min_dist: float, clearance: float = 14.0) -> Vector2:
	var r := main.dungeon.floor_rect().grow(-32.0)
	for i in 200:
		var p := Vector2(_rng.randf_range(r.position.x, r.end.x), _rng.randf_range(r.position.y, r.end.y))
		if p.distance_to(main.dungeon.center()) < min_dist:
			continue
		if main.dungeon.is_blocked(p, clearance):
			continue
		var crowded := false
		for it in items:
			if is_instance_valid(it) and it.position.distance_to(p) < 60.0:
				crowded = true
		if not crowded:
			return p
	return main.dungeon.center() + Vector2(min_dist, 0)


func _physics_process(_delta: float) -> void:
	if main == null or main.player.dead:
		nearest = null
		_label.visible = false
		return
	var pp := main.player.global_position
	nearest = null
	var best := Interactable.USE_RANGE
	# 사라진 것(열고 나서 지워진 상자 등)은 번호로 뺀다.
	# 전에는 items.erase(지워진 것)를 불렀는데, 타입이 정해진 배열은 지워진 객체를 비교하지 못해
	# 매 프레임 오류만 내고 빼지 못했다 → 상자를 열수록 오류가 쌓여 웹에서 게임이 멈춘 듯 느려짐.
	for i in range(items.size() - 1, -1, -1):
		if not is_instance_valid(items[i]) or items[i].is_queued_for_deletion():
			items.remove_at(i)
	for it: Interactable in items:
		var d: float = it.global_position.distance_to(pp)
		if d <= best and not it.spent and it.can_use():
			best = d
			nearest = it
	_label.visible = nearest != null
	if nearest != null:
		var key := "" if UiKit.is_touch() else "F  "
		_label.text = key + nearest.prompt
		_label.position = nearest.global_position + Vector2(-_label.size.x / 2.0, -44)
		if main.player.input_enabled and Input.is_action_just_pressed("interact") and not Gambler.panel_open:
			use_nearest()


func use_nearest() -> bool:
	if nearest == null or nearest.spent or not nearest.can_use():
		return false
	var it := nearest
	nearest = null
	used_frame = Engine.get_physics_frames()
	if main.coop != null:
		main.coop.request_use(it)
	else:
		it.interact()
	return true
