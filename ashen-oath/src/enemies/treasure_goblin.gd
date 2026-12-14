class_name TreasureGoblin
extends Node
## 보물 고블린 (0.20.13, 사용자 요청): 보물 자루를 메고 우리를 피해 도망 다니는 고블린.
## - 층마다 CHANCE 확률로 층 시간 APPEAR 사이에 한 마리 (혼자 / 협동 방장만 만든다, 손님은 꼭두각시로 본다)
## - 공격하지 않고 가장 가까운 사람에게서 먼 쪽(막히지 않은 쪽)으로 도망. 기절하면 멈춘다
## - LIFE초 안에 못 잡으면 도망쳐 사라진다
## - 잡으면: 잿불, 상점 아이템 ITEMS개, 경험치 보석, RING_CHANCE 확률로 여기서만 나오는 "도둑의 반지"
##   (반지 3칸과 따로 끼는 4번째 반지. 이미 있으면 아이템 하나 더). 협동이면 모두가 각자 받는다

const DEF := preload("res://assets/data/enemies/treasure_goblin.tres")
const APPEAR := Vector2(25.0, 70.0)
const LIFE := 32.0
const MIN_DIST := 170.0
const ITEMS := 2
const RING_CHANCE := 0.35
const GOLD := Color("ffcf4a")
## 테스트에서 1 / 0으로 바꿈
static var chance := 0.4
## 테스트: 반지 확률 고정 (-1 = RING_CHANCE)
static var forced_ring := -1.0

var main: Main
var goblin: Enemy
var _floor := -1
var _at := -1.0
var _think := 0.0
var _rng := RandomNumberGenerator.new()


static func attach(m: Main) -> TreasureGoblin:
	var t := TreasureGoblin.new()
	t.name = "TreasureGoblin"
	t.main = m
	m.add_child(t)
	m.enemies.enemy_killed.connect(t._on_killed)
	return t


func _physics_process(delta: float) -> void:
	if main == null or main.is_coop_guest():
		return
	if main.floor_num != _floor:
		_new_floor()
	if _at >= 0.0 and main.floor_t >= _at and main.phase == Main.Phase.WAVES and not main.boss_room.inside and not main.cellar.inside:
		_at = -1.0
		spawn()
	if goblin == null:
		return
	if not is_instance_valid(goblin) or goblin.dead:
		goblin = null
		return
	_think -= delta
	if _think <= 0.0:
		_think = 0.2
		_flee()
	if goblin.life_t >= LIFE:
		escape()


func _new_floor() -> void:
	_floor = main.floor_num
	goblin = null
	_rng.seed = main.config.arena_seed + _floor * 31337
	_at = _rng.randf_range(APPEAR.x, APPEAR.y) if _rng.randf() < chance else -1.0


## 플레이어에게서 떨어진 트인 곳에 한 마리
func spawn(at: Vector2 = Vector2.INF) -> Enemy:
	var pos := at
	if pos == Vector2.INF:
		pos = main.spawner.find_spawn_point()
		if pos == Vector2.INF:
			return null
		var pp := main.player.global_position
		if pos.distance_to(pp) < MIN_DIST:
			pos = pp + (pos - pp).normalized() * MIN_DIST
		pos = main.interactions.safe_spot(pos)
	goblin = main.enemies.spawn(DEF, pos)
	goblin.hp *= 1.0 + 0.3 * (main.floor_num - 1)
	goblin.spawn_hp = goblin.hp
	_think = 0.0
	announce(main, "보물 고블린이 나타났다! 잡으면 보물 (금빛 점)")
	if main.coop != null:
		Net.inst.send(0, "tgob", ["spawn"])
	return goblin


## 가장 가까운 사람에게서 먼 쪽 중 막히지 않은 쪽으로 (겁먹음으로 달린다 — 공격하지 않음)
func _flee() -> void:
	var g := goblin
	var players: Array = []
	for p in main.enemies.targets:
		if is_instance_valid(p) and not p.dead:
			players.append(p.global_position)
	if players.is_empty():
		players.append(main.player.global_position)
	var best := Vector2.ZERO
	var best_s := -INF
	for k in 12:
		var dir := Vector2.from_angle(k * TAU / 12.0)
		var q := g.global_position + dir * 34.0
		if main.dungeon.is_blocked(q, 8.0):
			continue
		var s := INF
		for pp: Vector2 in players:
			s = minf(s, q.distance_to(pp))
		s += _rng.randf() * 6.0
		if s > best_s:
			best_s = s
			best = dir
	if best == Vector2.ZERO:
		return
	g.fear_t = 0.5
	g.fear_from = g.global_position - best * 20.0
	g.windup_t = 0.0


## 시간 안에 못 잡음: 연기와 함께 사라진다
func escape() -> void:
	if goblin == null or not is_instance_valid(goblin):
		return
	Fx.death_puff(main.fx_layer, goblin.body_center())
	main.enemies.remove(goblin)
	goblin = null
	announce(main, "보물 고블린이 도망쳤다…")
	if main.coop != null:
		Net.inst.send(0, "tgob", ["escape"])


func _on_killed(e: Enemy) -> void:
	if e.def != DEF or main.is_coop_guest():
		return
	goblin = null
	var at := e.body_center()
	loot(main, at)
	if main.coop != null:
		Net.inst.send(0, "tgob", ["loot", at])


## 동료 화면에서 온 소식 (협동 손님)
static func on_net(m: Main, args: Array) -> void:
	match str(args[0]):
		"spawn": announce(m, "보물 고블린이 나타났다! 잡으면 보물 (금빛 점)")
		"escape": announce(m, "보물 고블린이 도망쳤다…")
		"loot": loot(m, args[1])


static func announce(m: Main, msg: String) -> void:
	m.screen_fx.cutin(msg, GOLD, 1.0)


## 보물 쏟기 (내 몫): 잿불 · 상점 아이템 · 경험치 보석 · 도둑의 반지 (확률)
static func loot(m: Main, at: Vector2) -> Dictionary:
	var out := {"embers": 30 + 15 * m.floor_num, "items": [], "ring": false}
	Meta.add_embers(out.embers)
	var n := ITEMS
	var rc := RING_CHANCE if forced_ring < 0.0 else forced_ring
	if not m.rings.has(Rings.SPECIAL[0]) and randf() < rc:
		m.rings.add(Rings.SPECIAL[0])
		out.ring = true
	elif m.rings.has(Rings.SPECIAL[0]):
		n += 1
	for i in n:
		var got := m.items.grant_random()
		if got != "":
			out.items.append(got)
	if m.coop == null:
		for i in 6:
			m.gems.drop(at + Vector2.from_angle(i * TAU / 6.0) * 10.0, 4.0)
	Fx.ring(m.fx_layer, at, 34.0, Color(2.2, 1.8, 0.6), 0.5)
	for i in 10:
		Fx.text(m.fx_layer, at + Vector2(randf_range(-20, 20), randf_range(-26, -6)), "★", GOLD, 8)
	Sfx.play("levelup")
	m.camera.shake(3.0)
	var names := PackedStringArray()
	for id: String in out.items:
		names.append(ItemDefs.title(id))
	var msg := "보물 자루! 잿불 +%d" % out.embers
	if not names.is_empty():
		msg += " · " + ", ".join(names)
	if out.ring:
		m.screen_fx.cutin("도둑의 반지! (4번째 반지 칸)", GOLD, 1.6)
	Fx.text(m.fx_layer, at - Vector2(0, 30), msg, GOLD, 9)
	return out


## 고블린 등에 멘 보물 자루 (흔들리는 금빛)
class SackFx extends Node2D:
	var _t := 0.0

	func _ready() -> void:
		z_index = 1
		position = Vector2(-4, -11)

	func _process(delta: float) -> void:
		_t += delta
		var e := get_parent() as Enemy
		if e != null and e.sprite != null:
			position.x = 4.0 if e.sprite.flip_h else -4.0
		position.y = -11.0 + sin(_t * 14.0) * 0.8
		queue_redraw()

	func _draw() -> void:
		draw_circle(Vector2(0, 0), 5.0, Color(0.55, 0.36, 0.18))
		draw_circle(Vector2(-1, -1), 3.5, Color(0.68, 0.46, 0.24))
		draw_rect(Rect2(-2, -6, 4, 2), Color(0.4, 0.25, 0.12))
		var g := 0.6 + 0.4 * sin(_t * 6.0)
		draw_circle(Vector2(1.5, -5.5), 1.4, Color(2.0, 1.7, 0.5, g))
		draw_circle(Vector2(-2.0, -5.0), 1.0, Color(2.0, 1.7, 0.5, g * 0.8))
