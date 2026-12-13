class_name FrostOrbit
extends Weapon
## 서리 고리: 얼음 조각 amount개가 플레이어 주위를 돈다. 닿은 적에게 피해 + 둔화.
## 같은 적은 0.5초에 한 번만 맞는다. 쿨타임 = 한 바퀴 시간.

const HIT_GAP := 0.5

var _angle := 0.0
var _touch := {}


func fire() -> bool:
	return true  # 계속 돌기만 한다 (_physics_process에서 판정)


## 눈보라 갈래: 스킬을 쓰면 고리 반경 안 적에게 얼음 파편 폭발 (피해 x2, 둔화)
func trigger_fire() -> void:
	var r := area() + 10.0
	for e in enemies.in_radius(player.global_position, r):
		RunStats.src = "frost_orbit"
		e.take_damage(damage() * 2.0, e.global_position - player.global_position, knockback())
		e.slow_t = maxf(e.slow_t, 1.5)
	Fx.ring(world, player.global_position, r, Color(0.8, 1.6, 2.2), 0.3)
	Sfx.play("hit")


func _physics_process(delta: float) -> void:
	super(delta)
	if player == null or player.dead:
		return
	_angle += TAU / maxf(cooldown(), 0.3) * delta
	for e in _touch.keys():
		_touch[e] -= delta
		if _touch[e] <= 0.0 or not is_instance_valid(e):
			_touch.erase(e)
	var n := amount()
	for i in n:
		var p := _shard_pos(i, n)
		for e in enemies.in_radius(p, 5.0):
			if _touch.has(e):
				continue
			_touch[e] = HIT_GAP
			e.slow_t = maxf(e.slow_t, 1.0)
			RunStats.src = "frost_orbit"
			e.take_damage(damage(), e.body_center() - global_position, knockback())
			if has("freeze") and randf() < 0.25 and not e.is_boss_unit():  # 자동 무기 기절은 보스 제외 (계속 묶이면 패턴이 안 나옴)
				e.stun(0.8)
	queue_redraw()


func _shard_pos(i: int, n: int) -> Vector2:
	return player.global_position - Vector2(0, 6) + Vector2.from_angle(_angle + TAU * i / n) * area()


func _draw() -> void:
	if player == null:
		return
	var n := amount()
	for i in n:
		var p := _shard_pos(i, n) - global_position
		var a := _angle + TAU * i / n
		var f := Vector2.from_angle(a + PI / 2.0) * 4.0
		var s := Vector2.from_angle(a) * 2.0
		draw_colored_polygon(PackedVector2Array([p + f, p + s, p - f, p - s]), Color(0.8, 1.4, 2.2))
		draw_line(p - f, p + f, Color(1.8, 2.0, 2.4), 1.0)
