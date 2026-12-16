class_name Cellar
extends Node
## 숨은 지하실 (0.20.3). 발판 두 개를 함께 누르면 열리는 사다리로 내려가는 보물방.
## 적이 없고, 보물 상자 CHESTS개 + 바닥 가득 보석. STAY초가 지나면 (또는 사다리로) 원래 층의 같은 자리로 돌아온다.
## 원래 층의 물건(상자·상인 등)은 그대로 보관했다가 되돌린다. 보스방 문이 열린 뒤나 보스 직전엔 못 내려간다.
## 협동: 방장이 내려가면 "cellar", 올라오면 "cellar_up"으로 모두 함께. 지하실 상자는 양쪽이 같은 번호로 만든다.

const STAY := 22.0
const CHESTS := 3
const GEMS := 40
const ID_BASE := 9000

var main: Main
var inside := false
var _moving := false
var _left := 0.0
var _back_pos := Vector2.ZERO
var _stash: Array[Interactable] = []
var _layout := ""
var _spawner_was := true
var _label: Label


static func attach(m: Main) -> Cellar:
	var c := Cellar.new()
	c.name = "Cellar"
	c.main = m
	m.add_child(c)
	return c


## 새 층 (Main._build_floor)
func reset() -> void:
	for it in _stash:
		if is_instance_valid(it):
			it.queue_free()
	_stash.clear()
	inside = false
	_moving = false
	if _label != null:
		_label.queue_free()
		_label = null


func can_move() -> bool:
	if _moving or main.boss_room.inside or main.boss_room.door != null or main.phase != Main.Phase.WAVES:
		return false
	return inside or main.floor_t < main.config.floor_time - STAY - 8.0


func enter() -> void:
	if inside or not can_move():
		return
	_moving = true
	if main.coop != null and not main.is_coop_guest():
		Net.inst.send(0, "cellar", [])
	main.player.input_enabled = false
	await main.screen_fx.fade_out(0.3)
	_build_cellar()
	await main.screen_fx.fade_in(0.3)
	main.player.input_enabled = true
	main.screen_fx.cutin("숨은 지하실", Color("ffe9a8"), 0.6)
	_moving = false


func leave() -> void:
	if not inside or _moving:
		return
	_moving = true
	if main.coop != null and not main.is_coop_guest():
		Net.inst.send(0, "cellar_up", [])
	main.player.input_enabled = false
	await main.screen_fx.fade_out(0.3)
	_restore_floor()
	await main.screen_fx.fade_in(0.3)
	main.player.input_enabled = true
	_moving = false


func _clear_field() -> void:
	main.gems.collect_all()
	main.enemies.clear()
	for c in main.fx_layer.get_children():
		if c is EnemyProjectile:
			c.queue_free()
	for c in main.floor_layer.get_children():
		if c != main.bond:
			c.queue_free()


func _seed() -> int:
	return main.config.arena_seed + main.floor_num * 1000


func _build_cellar() -> void:
	inside = true
	_left = STAY
	_back_pos = main.player.global_position
	_layout = main.dungeon.layout
	_clear_field()
	# 원래 층의 물건은 떼어 두었다가 올라올 때 되돌린다.
	# 0.20.18: 다 쓴 입구(사다리)와 풀린 발판 한 쌍은 되돌리지 않는다 — 올라온 뒤나 도중에 들어온 사람이 헷갈리지 않게
	_stash.clear()
	for it in main.interactions.items:
		if is_instance_valid(it) and not it is Hatch and not (it is PressurePlate and (it as PressurePlate).solved):
			main.actors.remove_child(it)
			_stash.append(it)
		elif is_instance_valid(it):
			it.queue_free()
	main.interactions.items.clear()
	main.interactions.nearest = null
	main.dungeon.rebuild(_seed() + 777, "arena")
	_spawner_was = main.spawner.enabled
	main.spawner.enabled = false
	main.terrain.populate(_seed() + 777)
	main.camera.setup(main.config, main.player, main.dungeon.floor_rect())
	var c := main.dungeon.center()
	main.player.global_position = c + Vector2(0, 60)
	if main.coop != null:
		main.player.global_position += CoopParty.slot(Net.inst.my_id())
	main.player.velocity = Vector2.ZERO
	# 상자와 올라가는 사다리 (번호를 정해 양쪽이 같게)
	main.interactions._placing = true
	var up := Hatch.new()
	up.up = true
	main.interactions._add(up, c + Vector2(0, 90), ID_BASE)
	for i in CHESTS:
		main.interactions._add(Chest.new(), c + Vector2(-50 + 50 * i, 0), ID_BASE + 1 + i)
	main.interactions._placing = false
	var rng := RandomNumberGenerator.new()
	rng.seed = _seed() + 99
	for i in GEMS:
		var q := c + Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(20.0, 110.0)
		if not main.dungeon.is_blocked(q, 4.0):
			main.gems.drop(q, 3.0 + main.floor_num)
	_label = UiKit.label("", 10, Color("ffe9a8"))
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	main.hud.add_child(_label)
	UiKit.place(_label, Vector2(0.5, 0), Vector2(-80, 22), Vector2(160, 12))


func _restore_floor() -> void:
	inside = false
	_clear_field()
	main.interactions.reset_empty()
	main.dungeon.rebuild(_seed(), _layout)
	main.spawner.layout_mult = FloorLayout.SPAWN.get(_layout, 1.0)
	main.terrain.populate(_seed())
	for it in _stash:
		if is_instance_valid(it):
			main.actors.add_child(it)
			main.interactions.items.append(it)
	_stash.clear()
	main.camera.setup(main.config, main.player, main.dungeon.floor_rect())
	main.player.global_position = _back_pos
	main.player.velocity = Vector2.ZERO
	main.player.grant_iframes(1.5)
	main.spawner.enabled = _spawner_was
	if _label != null:
		_label.queue_free()
		_label = null


func _physics_process(delta: float) -> void:
	if not inside or _moving:
		return
	_left -= delta
	if _label != null:
		_label.text = "지하실 · %d초 뒤 올라감" % maxi(0, ceili(_left))
	if _left <= 0.0 and not main.is_coop_guest():
		leave()
