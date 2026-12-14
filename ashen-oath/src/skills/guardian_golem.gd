class_name GuardianGolem
extends Node2D
## 0.20.11 원소술사 E(대지) — 수호 골렘. 술사 곁에 서서 어그로를 모두 가져간다.
##  - 화면 안의 적(보스 빼고)은 술사가 아니라 골렘에게 다가가 골렘을 때린다 (원거리 적은 골렘을 쏜다)
##  - 골렘이 GUARD_DIST 안에 있으면 술사에게 오는 공격은 모두 골렘이 대신 맞는다 (보스 공격·투사체 포함)
##  - 아주 느리다 (SPEED). 술사가 멀리 달아나면 지켜 주지 못한다. 대신 몸이 단단하고 내려치기가 세다
## 협동: 동료 화면엔 remote 복사본 (적을 끌고 맞기는 하지만 피해는 주지 않음 — 피해는 주인 화면에서만)

const SPEED := 24.0
const BODY := 13.0          # 적이 멈춰 서는 몸 반경
const AGGRO := 300.0        # 이 안의 적은 골렘을 노린다 (화면 반 폭쯤)
const GUARD_DIST := 150.0   # 술사가 이 안에 있으면 공격을 대신 맞는다
const REACH := 30.0
const SLAM_EVERY := 1.5
const SLAM_WINDUP := 0.35

## 이 화면의 살아 있는 골렘들
static var all: Array = []

var owner_p: Node2D
var remote := false
var max_hp := 400.0
var hp := 400.0
var life := 18.0
var damage := 40.0
var slam_r := 36.0
var crit := false
var dead := false

var _mgr: EnemyManager
var _main: Node
var _floor := 0
var _cd := 0.8
var _windup := 0.0
var _flash := 0.0
var _sprite: AnimatedSprite2D
var _slot := Vector2(26, 2)
var _life0 := 18.0


static func summon(owner: Node2D, mgr: EnemyManager, hp_: float, dmg: float, secs: float, is_remote: bool) -> GuardianGolem:
	for g in all.duplicate():  # 한 사람당 하나 — 새로 부르면 먼저 것은 부서진다
		if is_instance_valid(g) and g.owner_p == owner:
			g.crumble(false)
	var g := GuardianGolem.new()
	g.owner_p = owner
	g._mgr = mgr
	g.max_hp = hp_
	g.hp = hp_
	g.damage = dmg
	g.life = secs
	g.remote = is_remote
	var parent: Node = mgr.actors if mgr != null and is_instance_valid(mgr.actors) else owner.get_parent()
	parent.add_child(g)
	g.global_position = g._spot_near(owner.global_position + Vector2(owner.facing.x if "facing" in owner else 1.0, 0.0).normalized() * 26.0)
	return g


static func clear_all() -> void:
	for g in all.duplicate():
		if is_instance_valid(g):
			g.queue_free()
	all.clear()


## pos에서 가장 가까운 골렘 (max_d 안, 없으면 null)
static func nearest_to(pos: Vector2, max_d: float) -> GuardianGolem:
	var best: GuardianGolem = null
	var bd := max_d * max_d
	for g in all:
		if not is_instance_valid(g) or g.dead:
			continue
		var d: float = (g.global_position as Vector2).distance_squared_to(pos)
		if d < bd:
			bd = d
			best = g
	return best


## p를 지켜 주는 골렘 (p의 골렘이 곁에 있을 때)
static func guard_for(p: Node2D) -> GuardianGolem:
	for g in all:
		if is_instance_valid(g) and not g.dead and g.owner_p == p and (g.global_position as Vector2).distance_to(p.global_position) <= GUARD_DIST:
			return g
	return null


## 투사체가 닿은 골렘 (몸통 둘레)
static func hit_at(p: Vector2, r: float) -> GuardianGolem:
	for g in all:
		if is_instance_valid(g) and not g.dead and g.body_center().distance_to(p) <= BODY + r:
			return g
	return null


func _ready() -> void:
	all.append(self)
	_life0 = maxf(life, 0.1)
	_main = _mgr.get_parent() if _mgr != null else null
	if _main != null and "floor_num" in _main:
		_floor = int(_main.floor_num)
	_sprite = AnimatedSprite2D.new()
	_sprite.sprite_frames = SpriteAtlas.sprite_frames("forest_golem", {"idle": "forest_golem_idle_anim", "run": "forest_golem_run_anim"}, 6.0)
	_sprite.play("idle")
	_sprite.position = Vector2(0, -17)
	_sprite.modulate = Color(0.85, 1.15, 0.8)
	add_child(_sprite)
	var tag := UiKit.label("골렘", 8, Color("c8e6a0"))
	tag.position = Vector2(-10, -50)
	tag.modulate.a = 0.6
	add_child(tag)
	# 땅에서 솟아오르는 모습
	_sprite.scale = Vector2(1.3, 0.2)
	create_tween().tween_property(_sprite, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	var fx := _fx_parent()
	Fx.ring(fx, global_position, 30.0, Color(1.3, 1.1, 0.6), 0.4)
	Fx.ring(fx, global_position, 18.0, Color(0.9, 1.6, 0.7), 0.3)


func _exit_tree() -> void:
	all.erase(self)


func body_center() -> Vector2:
	return global_position - Vector2(0, 16)


func _fx_parent() -> Node:
	if _main != null and "fx_layer" in _main and is_instance_valid(_main.fx_layer):
		return _main.fx_layer
	return get_parent()


func _spot_near(p: Vector2) -> Vector2:
	var d: DungeonFloor = _mgr.dungeon if _mgr != null else null
	if d == null or not d.is_blocked(p, 8.0):
		return p
	for r in [16.0, 28.0, 40.0]:
		for i in 12:
			var q: Vector2 = p + Vector2.from_angle(i * TAU / 12.0) * r
			if not d.is_blocked(q, 8.0):
				return q
	return owner_p.global_position if is_instance_valid(owner_p) else p


## 적 공격을 맞는다 (방장·혼자 화면, 또는 술사가 대신 맞게 넘긴 피해)
func hurt(amount: float) -> void:
	if dead:
		return
	hp -= amount
	_flash = 0.08
	Fx.damage_number(_fx_parent(), body_center() - Vector2(0, 6), amount, Color("b8b8a0"))
	if hp <= 0.0:
		crumble(true)


func crumble(loud: bool) -> void:
	if dead:
		return
	dead = true
	all.erase(self)
	var fx := _fx_parent()
	if loud:
		Fx.ring(fx, body_center(), 26.0, Color(1.2, 1.0, 0.6), 0.4)
		Fx.death_puff(fx, body_center())
		Fx.text(fx, body_center() - Vector2(0, 24), "골렘이 무너졌다", Color("c8b890"), 9)
	var tw := create_tween()
	tw.tween_property(_sprite, "scale", Vector2(1.4, 0.1), 0.3)
	tw.parallel().tween_property(_sprite, "modulate:a", 0.0, 0.3)
	tw.tween_callback(queue_free)


func _physics_process(delta: float) -> void:
	if dead:
		return
	if not is_instance_valid(owner_p) or (_main != null and "floor_num" in _main and int(_main.floor_num) != _floor):
		crumble(false)
		return
	life -= delta
	if life <= 0.0:
		crumble(true)
		return
	_flash = maxf(0.0, _flash - delta)
	queue_redraw()
	# 내려치기 예고 중이면 멈춰 있다
	if _windup > 0.0:
		_windup -= delta
		_sprite.modulate = Color(1.6, 1.4, 0.8)
		if _windup <= 0.0:
			_slam()
		return
	_sprite.modulate = Color(4, 4, 4) if _flash > 0.0 else Color(0.85, 1.15, 0.8)
	var target: Enemy = _mgr.nearest(global_position, 70.0) if _mgr != null else null
	var goal: Vector2 = owner_p.global_position + _slot
	if target != null:
		goal = target.global_position - (target.global_position - global_position).normalized() * (BODY + target.radius)
	# 너무 멀어지면(계단·순간이동) 곁으로 — 평소엔 느려서 따라가지 못하는 게 약점
	if global_position.distance_to(owner_p.global_position) > 420.0:
		global_position = _spot_near(owner_p.global_position + _slot)
	var to := goal - global_position
	if to.length() > 3.0:
		var step := to.normalized() * minf(SPEED * delta, to.length())
		_move(step)
		if absf(step.x) > 0.05:
			_sprite.flip_h = step.x < 0.0
		_sprite.play("run")
	else:
		_sprite.play("idle")
	_cd -= delta
	if _cd <= 0.0 and target != null and target.body_center().distance_to(body_center()) <= REACH + target.radius:
		_windup = SLAM_WINDUP
		_cd = SLAM_EVERY
		_sprite.flip_h = target.global_position.x < global_position.x


func _move(step: Vector2) -> void:
	var d: DungeonFloor = _mgr.dungeon if _mgr != null else null
	if d == null:
		global_position += step
		return
	for s in [step, Vector2(step.x, 0), Vector2(0, step.y)]:
		if s.length() > 0.01 and not d.is_blocked(global_position + s, 7.0):
			global_position += s
			return


## 앞으로 내려치기: 둘레 slam_r 안의 적에게 큰 피해·밀침·잠깐 기절 (remote면 모습만)
func _slam() -> void:
	var front := global_position + Vector2(-10.0 if _sprite.flip_h else 10.0, -6.0)
	var fx := _fx_parent()
	Fx.ring(fx, front, slam_r, Color(1.5, 1.2, 0.6), 0.3)
	Fx.ring(fx, front, slam_r * 0.5, Color(1.8, 1.5, 0.9), 0.2)
	var tw := create_tween()
	tw.tween_property(_sprite, "scale", Vector2(1.25, 0.8), 0.06)
	tw.tween_property(_sprite, "scale", Vector2.ONE, 0.18)
	Sfx.play("hit_heavy")
	if _main != null and "camera" in _main and _main.camera != null:
		_main.camera.shake(2.5)
	if remote or _mgr == null:
		return
	for e in _mgr.in_radius(front, slam_r):
		RunStats.src = "skill"
		e.take_damage(damage, e.global_position - global_position, 260.0, crit)
		if not e.dead and not e.is_boss_unit():
			e.stun(0.5)
	RunStats.src = ""


func _draw() -> void:
	# 발밑 대지 문양 + 체력 막대
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.45))
	draw_arc(Vector2.ZERO, 16.0, 0, TAU, 20, Color(0.9, 1.4, 0.6, 0.55), 1.0)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	var w := 28.0
	var y := -42.0
	draw_rect(Rect2(-w / 2.0, y, w, 3.0), Color(0, 0, 0, 0.6))
	draw_rect(Rect2(-w / 2.0, y, w * clampf(hp / max_hp, 0.0, 1.0), 3.0), Color("9bd65a"))
	draw_rect(Rect2(-w / 2.0, y + 3.0, w * clampf(life / _life0, 0.0, 1.0), 1.0), Color(0.9, 0.9, 0.7, 0.6))
