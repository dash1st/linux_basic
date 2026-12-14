class_name SmokeLeap
extends Node2D
## 0.20.14 연금술사 회피 — 연막 도약: 구르기(도약) 하면 떠난 자리에 연막 플라스크가 터진다.
## 연막(RADIUS) 안의 적은 CONFUSE초 동안 나를 놓쳐 연막 밖으로 흩어진다 (겁먹음). 연막은 LIFE초 남고,
## 그동안 들어오는 적도 헤맨다. 보스는 안 걸린다.
## 협동: "alch" ["smoke", 자리] — 손님 화면 적은 shove로 방장에게 보냄, 동료 화면엔 연막 모습.

const RADIUS := 42.0
const LIFE := 2.2
const CONFUSE := 1.5
const SCAN := 0.4

var enemies: EnemyManager
## 이 화면 적에게 효과를 거나 (모습만이면 false)
var affect := true
var _t := 0.0
var _scan := 0.0
var _hit := {}


static func attach(m: Node) -> void:
	if m.player == null or m.player.hero == null or m.player.hero.id != "alchemist":
		return
	var p: Player = m.player
	p.rolled.connect(func():
		var at := p.global_position
		spawn(m.fx_layer if "fx_layer" in m else m, m.enemies, at, true)
		if Net.inst != null and Net.inst.active:
			Net.inst.send(0, "alch", ["smoke", at]))


static func spawn(world: Node2D, mgr: EnemyManager, at: Vector2, do_affect: bool) -> SmokeLeap:
	var s := SmokeLeap.new()
	s.position = at
	s.enemies = mgr
	s.affect = do_affect
	world.add_child(s)
	return s


func _ready() -> void:
	z_index = 10
	Fx.death_puff(get_parent(), global_position)
	Sfx.play("roll")


func _physics_process(delta: float) -> void:
	_t += delta
	if _t >= LIFE:
		queue_free()
		return
	_scan -= delta
	if affect and enemies != null and _scan <= 0.0:
		_scan = SCAN
		for e in enemies.in_radius(global_position, RADIUS):
			if e.dead or e.is_boss_unit() or _hit.get(e.get_instance_id(), -9.0) > _t - CONFUSE:
				continue
			_hit[e.get_instance_id()] = _t
			var out := e.global_position - global_position
			if out == Vector2.ZERO:
				out = Vector2.RIGHT.rotated(randf() * TAU)
			e.shove(out.normalized() * 70.0, CONFUSE, global_position)
			Fx.text(get_parent(), e.body_center() - Vector2(0, 12), "?", Color("c8e6c0"), 9)
	queue_redraw()


func _draw() -> void:
	var fade := clampf((LIFE - _t) / 0.6, 0.0, 1.0) * clampf(_t / 0.12, 0.0, 1.0)
	for i in 9:
		var a := TAU * i / 9.0 + _t * 0.5
		var d := RADIUS * (0.35 + 0.3 * sin(i * 1.7 + _t))
		draw_circle(Vector2.from_angle(a) * d, RADIUS * 0.42, Color(0.62, 0.72, 0.6, 0.22 * fade))
	draw_circle(Vector2.ZERO, RADIUS * 0.5, Color(0.7, 0.8, 0.68, 0.25 * fade))
