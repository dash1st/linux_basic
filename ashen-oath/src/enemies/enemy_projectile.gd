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
## "web" = 거미줄: 맞으면 2초 둔화, 빗나가면 바닥에 거미줄을 남긴다
var kind := ""
## 거미줄을 남길 곳 (Main.floor_layer)
var floor_layer: Node2D
var lifetime := LIFETIME
## 판정 반경 (바위는 크다)
var hit_radius := HIT_RADIUS
## 쏜 적. 바위는 패링하면 이 적에게 되돌아간다
var source: Enemy
## 협동: 방장이 붙인 번호, 손님 화면의 보여주기용(충돌 판정 안 함)
var net_id := 0
var puppet := false

var _life := LIFETIME
var _passed := false
var _hit := {}
var _t := 0.0


func _ready() -> void:
	z_index = 12
	_life = lifetime


func reflect(dir: Vector2, dmg: float) -> void:
	friendly = true
	velocity = dir.normalized() * velocity.length() * 1.8
	damage = dmg
	pierce = 1
	_life = LIFETIME


func _physics_process(delta: float) -> void:
	_t += delta
	if puppet:
		global_position += velocity * delta
		queue_redraw()
		return
	_life -= delta
	global_position += velocity * delta
	if _life <= 0.0 or (dungeon != null and dungeon.is_blocked(global_position + Vector2(0, 6), 0.0)):
		if kind == "web" and not friendly and _life <= 0.0:
			_leave_web()
		_pop()
		return
	if friendly:
		for e in enemies.in_radius(global_position, hit_radius):
			if _hit.has(e):
				continue
			_hit[e] = true
			if kind == "rock" and e.has_method("on_rock_returned"):
				e.on_rock_returned()  # 먼저 기절·약점 노출 → 바위 피해가 그대로 들어간다
			e.take_damage(damage, velocity, 120.0, true)
			pierce -= 1
			if pierce < 0:
				_pop()
				return
	elif not _passed:
		# 협동이면 둘 중 맞는 사람 (enemies.targets)
		var hit_p: Player = null
		var cands: Array = enemies.targets if enemies != null and not enemies.targets.is_empty() else [player]
		for c in cands:
			if c != null and not c.dead and global_position.distance_to(c.body_center()) <= hit_radius:
				hit_p = c
				break
		if hit_p != null:
			var res := hit_p.hurt(damage, global_position, self)
			player = hit_p
			match res:
				Player.Hit.PARRIED:
					pass  # Main이 반사시킴
				Player.Hit.DODGED, Player.Hit.NONE:
					_passed = true  # 피했다 → 그대로 지나감
				_:
					if kind == "web":
						player.slow(2.0)
						Fx.text(get_parent(), player.body_center() - Vector2(0, 16), "거미줄!", Color("e8e2d0"), 10)
					_pop()
	queue_redraw()


func _leave_web() -> void:
	if floor_layer == null:
		return
	var w := WebPatch.new()
	w.position = global_position + Vector2(0, 6)
	w.player = player
	floor_layer.add_child(w)


func _pop() -> void:
	Fx.ring(get_parent(), global_position, 8.0, _color())
	queue_free()


func _color() -> Color:
	if friendly:
		return Color(2.0, 1.6, 0.6)
	if kind == "fire":
		return Color(2.2, 1.0, 0.35)
	if kind == "slash":
		return Color(2.2, 0.45, 0.45)
	return Color(1.7, 1.7, 1.6) if kind == "web" else Color(1.6, 0.6, 2.0)


func _draw() -> void:
	if kind == "rock":
		var rot := _t * 9.0
		draw_circle(Vector2(0, 2), 6.0, Color(0, 0, 0, 0.3))
		draw_circle(Vector2.ZERO, 6.0, Color("6e6676") if not friendly else Color("c9a44a"))
		draw_circle(Vector2.from_angle(rot) * 2.0, 2.5, Color("9a92a3") if not friendly else Color("ffe08a"))
		return
	var c := _color()
	var r := 3.0 + 0.6 * sin(_t * 20.0)
	draw_circle(Vector2.ZERO, r + 2.0, Color(c, 0.3))
	draw_circle(Vector2.ZERO, r, c)
	draw_circle(Vector2.ZERO, r * 0.45, Color(2.5, 2.5, 2.5))
	# 꼬리
	draw_line(Vector2.ZERO, -velocity.normalized() * 7.0, Color(c, 0.5), 2.0)
