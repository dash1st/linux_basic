class_name EnemyProjectile
extends Node2D
## 적 투사체 (주술사의 마법탄). 플레이어에게 닿으면 피해.
## 패링하면 reflect()로 방향을 바꿔 아군 탄이 되어 적을 관통(1회) — Main이 부른다.
## 구르기·무적 중이면 그냥 지나간다. 성벽(궁극기)에 막히면 사라진다.

const HIT_RADIUS := 6.0
const LIFETIME := 3.0

var velocity := Vector2.ZERO
var damage := 8.0
var player: Player
var enemies: EnemyManager
var dungeon: DungeonFloor
## true면 반사된 아군 탄
var friendly := false
var pierce := 1

var _life := LIFETIME
var _passed := false
var _hit := {}
var _t := 0.0


func _ready() -> void:
	z_index = 12


func reflect(dir: Vector2, dmg: float) -> void:
	friendly = true
	velocity = dir.normalized() * velocity.length() * 1.8
	damage = dmg
	pierce = 1
	_life = LIFETIME


func _physics_process(delta: float) -> void:
	_t += delta
	_life -= delta
	global_position += velocity * delta
	if _life <= 0.0 or (dungeon != null and dungeon.is_blocked(global_position + Vector2(0, 6), 0.0)):
		_pop()
		return
	if friendly:
		for e in enemies.in_radius(global_position, HIT_RADIUS):
			if _hit.has(e):
				continue
			_hit[e] = true
			e.take_damage(damage, velocity, 120.0, true)
			pierce -= 1
			if pierce < 0:
				_pop()
				return
	elif not _passed and player != null and not player.dead:
		if global_position.distance_to(player.body_center()) <= HIT_RADIUS:
			var res := player.hurt(damage, global_position, self)
			match res:
				Player.Hit.PARRIED:
					pass  # Main이 반사시킴
				Player.Hit.DODGED, Player.Hit.NONE:
					_passed = true  # 피했다 → 그대로 지나감
				_:
					_pop()
	queue_redraw()


func _pop() -> void:
	Fx.ring(get_parent(), global_position, 8.0, _color())
	queue_free()


func _color() -> Color:
	return Color(2.0, 1.6, 0.6) if friendly else Color(1.6, 0.6, 2.0)


func _draw() -> void:
	var c := _color()
	var r := 3.0 + 0.6 * sin(_t * 20.0)
	draw_circle(Vector2.ZERO, r + 2.0, Color(c, 0.3))
	draw_circle(Vector2.ZERO, r, c)
	draw_circle(Vector2.ZERO, r * 0.45, Color(2.5, 2.5, 2.5))
	# 꼬리
	draw_line(Vector2.ZERO, -velocity.normalized() * 7.0, Color(c, 0.5), 2.0)
