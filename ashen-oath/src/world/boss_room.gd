class_name BossRoom
extends Node
## 보스방 (0.20.1). 보스 시간이 되면 지금 층에 보스방 문이 열리고, 문으로 들어가면 따로 된 방(FloorLayout "arena")에서 보스와 싸운다.
## 예전엔 보스가 그 자리에서 나와, 벽이 많은 층에선 벽 사이에 끼어 못 움직이는 일이 있었다 (6층 잿빛 군주).
## 방: 모서리를 깎은 팔각형 + 기둥 6개 (해일을 피할 곳), 용암·상자·지형지물 없음. 들어갈 때 바닥의 보석은 한 번에 먹는다.
## 아무도 안 들어가면 auto_wait초 뒤 저절로 끌려 들어간다. 협동: 방장이 들어가면 "boss_room"으로 손님도 같은 방으로.

const DOOR_WAIT := 40.0
## 문이 열린 뒤 저절로 들어가기까지 (테스트는 0 = 바로)
static var auto_wait := DOOR_WAIT
## false면 예전처럼 그 자리에서 보스 (시뮬레이터 등)
static var enabled := true

var main: Main
var door: BossDoor
## 지금 보스방 안
var inside := false
var _wait := 0.0
var _entering := false


static func attach(m: Main) -> BossRoom:
	var r := BossRoom.new()
	r.name = "BossRoom"
	r.main = m
	m.add_child(r)
	return r


## 새 층 (Main._build_floor)
func reset() -> void:
	door = null
	inside = false
	_entering = false


## 보스 시간 (방장·혼자): 플레이어 가까이 문을 연다
func open_door() -> void:
	if door != null or inside or _entering:
		return
	door = BossDoor.new()
	main.interactions._add(door, _door_spot())
	_wait = auto_wait
	main.screen_fx.cutin("보스방 문이 열렸다", Color("e05aff"), 0.8)
	Net.inst.send(0, "cutin", ["보스방 문이 열렸다", Color("e05aff")])
	Sfx.play("boss")
	if _wait <= 0.0:
		_force()


func _physics_process(delta: float) -> void:
	if door == null or inside or _entering or main.is_coop_guest():
		return
	_wait -= delta
	main.hud.boss_timer_label.text = "보스방으로 %d" % maxi(0, ceili(_wait))
	if _wait <= 0.0:
		_force()


## 시간이 다 됐다: 문을 쓴 것처럼
func _force() -> void:
	if is_instance_valid(door) and door.can_use():
		main.screen_fx.cutin("보스방이 끌어당긴다", Color("e05aff"), 0.6)
		if main.coop != null:
			main.coop.request_use(door)
		else:
			door.interact()
	elif not inside:
		enter()


## 문에서 플레이어 쪽으로 70~110px, 막히지 않은 자리
func _door_spot() -> Vector2:
	var p := main.player.global_position
	for i in 48:
		var q := p + Vector2.from_angle(i * 0.9) * (70.0 + (i % 4) * 14.0)
		if not main.dungeon.is_blocked(q, 26.0):
			return q
	return p + Vector2(0, -60)


## 보스방으로 (방장·혼자는 문에서, 손님은 "boss_room"을 받아서)
func enter() -> void:
	if inside or _entering:
		return
	_entering = true
	if main.coop != null and not main.is_coop_guest():
		Net.inst.send(0, "boss_room", [])
	main.player.input_enabled = false
	main.gems.magnet_all()
	await main.screen_fx.fade_out(0.35)
	build()
	await main.screen_fx.fade_in(0.35)
	main.player.input_enabled = true
	_entering = false


## 방을 바꾸고 보스를 세운다 (화면이 어두운 동안)
func build() -> void:
	inside = true
	door = null
	main.gems.collect_all()
	main.enemies.clear()
	for c in main.fx_layer.get_children():
		if c is EnemyProjectile:
			c.queue_free()
	for c in main.floor_layer.get_children():
		if c != main.bond:
			c.queue_free()
	var seed_value := main.config.arena_seed + main.floor_num * 1000 + 555
	main.dungeon.rebuild(seed_value, "arena")
	main.spawner.layout_mult = FloorLayout.SPAWN["arena"]
	main.interactions.reset_empty()
	main.terrain.populate(seed_value)
	main.camera.setup(main.config, main.player, main.dungeon.floor_rect())
	var c := main.dungeon.center()
	main.player.global_position = c + Vector2(0, 110)
	if main.coop != null:
		main.player.global_position += Vector2(-16 + 32 * Net.inst.order().find(Net.inst.my_id()), 0)
	main.player.velocity = Vector2.ZERO
	if not main.is_coop_guest():
		main.start_boss(c - Vector2(0, 70))
