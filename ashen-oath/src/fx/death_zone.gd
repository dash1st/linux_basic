class_name DeathZone
extends Node2D
## 리치의 죽음의 장판: RADIUS 원 전체가 보랏빛으로 차오르고, 빛나는 안전지대(safe, 이 노드 기준 좌표) 3곳만 안전하다.
## DURATION 뒤 원 안·안전지대 밖이면 큰 피해 (패링 불가, 구르기 무적으로는 피할 수 있다). 바닥 층에 붙인다.

const RADIUS := 190.0
const SAFE_RADIUS := 22.0
const DURATION := 2.4

var safe: Array[Vector2] = []
var player: Player
var damage := 40.0
var _t := 0.0
var _done := false


func progress() -> float:
	return clampf(_t / DURATION, 0.0, 1.0)


## 지금 플레이어가 안전한가
func is_safe(world_pos: Vector2) -> bool:
	var local := world_pos - global_position
	if _flat(local).length() > RADIUS:
		return true
	for s in safe:
		if _flat(local - s).length() <= SAFE_RADIUS:
			return true
	return false


## 그림이 위아래로 눌린 타원(0.62)이라 판정도 같게
static func _flat(v: Vector2) -> Vector2:
	return Vector2(v.x, v.y / 0.62)


func _physics_process(delta: float) -> void:
	_t += delta
	if not _done and _t >= DURATION:
		_done = true
		if player != null and not player.dead and not is_safe(player.global_position):
			player.hurt(damage, global_position)
		Fx.ring(get_parent(), global_position, RADIUS * 0.6, Color(1.4, 0.5, 2.0), 0.4)
		Sfx.play("hit_heavy")
	if _t >= DURATION + 0.35:
		queue_free()
	queue_redraw()


func _draw() -> void:
	var k := progress()
	var fire := _done
	var col := Color(1.0, 0.3, 1.6, 0.5 if fire else 0.1 + 0.18 * k)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.62))
	draw_circle(Vector2.ZERO, RADIUS, col)
	draw_arc(Vector2.ZERO, RADIUS, 0.0, TAU, 64, Color(1.4, 0.5, 2.0, 0.8), 1.5)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	var blink := 0.7 + 0.3 * sin(_t * 18.0)
	for s in safe:
		draw_set_transform(s, 0.0, Vector2(1.0, 0.62))
		draw_circle(Vector2.ZERO, SAFE_RADIUS, Color(1.6, 1.5, 0.9, 0.35 * blink))
		draw_arc(Vector2.ZERO, SAFE_RADIUS, 0.0, TAU, 32, Color(2.0, 1.8, 1.0, blink), 1.5)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
