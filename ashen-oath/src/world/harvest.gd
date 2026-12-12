class_name Harvest
extends Node
## 수확제 (0.20.3, 0x72 pumpkin_dude). 층마다 CHANCE 확률(10월엔 OCTOBER)로 웨이브 중 한 번, 호박 머리 COUNT마리가
## 둘레에서 몰려온다. 빠르지만 약하고 경험치가 많다 (짧은 잔치). 방장·혼자만 만든다 (적은 방장 것)

const CHANCE := 0.15
const OCTOBER := 0.6
const COUNT := 14

## 테스트용: 1 = 반드시, 0 = 절대
static var force := -1

var main: Main
var _floor := -1
var _when := -1.0
var _rng := RandomNumberGenerator.new()


static func attach(m: Main) -> Harvest:
	var h := Harvest.new()
	h.name = "Harvest"
	h.main = m
	m.add_child(h)
	return h


static func chance() -> float:
	return OCTOBER if Time.get_date_dict_from_system().month == 10 else CHANCE


func _physics_process(_delta: float) -> void:
	if main == null or main.is_coop_guest():
		return
	if main.floor_num != _floor:
		_floor = main.floor_num
		_rng.randomize()
		var roll := _rng.randf() < chance() if force < 0 else force == 1
		_when = _rng.randf_range(50.0, main.config.floor_time - 60.0) if roll else -1.0
	if _when >= 0.0 and main.floor_t >= _when and main.phase == Main.Phase.WAVES and not main.cellar.inside and main.boss_room.door == null:
		_when = -1.0
		start()


func start() -> void:
	var def: EnemyDef = load("res://assets/data/enemies/pumpkin_dude.tres")
	var pp := main.player.global_position
	var n := 0
	for i in COUNT * 3:
		if n >= COUNT:
			break
		var q := pp + Vector2.from_angle(TAU * i / COUNT + _rng.randf() * 0.3) * _rng.randf_range(150.0, 190.0)
		if main.dungeon.floor_rect().grow(-12.0).has_point(q) and not main.dungeon.is_blocked(q, 6.0):
			if not main.enemies.full():
				main.enemies.spawn(def, q)
			n += 1
	main.screen_fx.cutin("수확제! 호박 머리 떼", Color("ff9a3d"), 0.7)
	if main.coop != null:
		Net.inst.send(0, "cutin", ["수확제! 호박 머리 떼", Color("ff9a3d")])
	Sfx.play("boss")
