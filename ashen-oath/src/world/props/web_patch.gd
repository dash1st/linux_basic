class_name WebPatch
extends Node2D
## 바닥에 남은 거미줄: 위에 있으면 플레이어가 느려진다. 구르기·점멸은 영향 없음. LIFETIME 뒤 사라짐.

const LIFETIME := 7.0
const RADIUS := 16.0

var player: Player
var _life := LIFETIME
var _rot := 0.0


func _ready() -> void:
	_rot = randf() * TAU
	# 협동: 남는 장판은 이 화면의 내 캐릭터만 판정 (손님은 자기 화면 복사본이 판정)
	if Enemy.manager != null and Enemy.manager.targets.size() > 1 and not Enemy.manager.puppet:
		player = Enemy.manager.player


func _physics_process(delta: float) -> void:
	_life -= delta
	if _life <= 0.0:
		queue_free()
		return
	if player != null and not player.dead and player.global_position.distance_to(global_position) <= RADIUS:
		player.slow(0.15)
	modulate.a = clampf(_life / 1.0, 0.0, 1.0)


func _draw() -> void:
	var c := Color(0.92, 0.9, 0.85, 0.55)
	draw_set_transform(Vector2.ZERO, _rot, Vector2(1.0, 0.65))
	for i in 6:
		draw_line(Vector2.ZERO, Vector2.from_angle(TAU * i / 6.0) * RADIUS, c, 1.0)
	for k in [0.35, 0.65, 0.95]:
		var pts := PackedVector2Array()
		for i in 7:
			pts.append(Vector2.from_angle(TAU * i / 6.0) * RADIUS * k)
		draw_polyline(pts, c, 1.0)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
