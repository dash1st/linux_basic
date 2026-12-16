class_name AimedSkill
extends Skill
## 0.20.19 레인저 조준 기술 공통 (Q 관통 저격·E 그물 화살):
##  - 키를 누르고 있으면 활을 당긴다 — 아주 느리게 걸으며 방향키(조이스틱)로 조준선을 돌린다
##  - 조준선 앞 CONE 안에 적이 있으면 조준선이 그 적에게 달라붙는다 (보스·정예·묶인/표식 적이 먼저)
##  - 떼면 발사. 오래 당길수록(CHARGE_FULL초까지) 세다. 짧게 톡 누르면 달라붙은 적에게 약하게 바로
##  - 너무 오래 쥐고 있으면(AUTO_FIRE초) 저절로 발사
## 하위 클래스는 _fire(aim, ratio)를 구현한다.

const CHARGE_FULL := 0.8
const AUTO_FIRE := 2.5
const CONE := 0.35  ## 약 20°
const AIM_MOVE := 0.3  ## 당기는 동안 이동 속도 배율

## 테스트용: true면 키를 누르고 있는 것으로 본다
var hold_override := false
## 조준선이 달라붙는 거리
var aim_range := 300.0
var target: Enemy = null
var _charge := 0.0
var _dir := Vector2.RIGHT
var _line: AimLine


func _activate() -> void:
	_charge = 0.0
	active_t = AUTO_FIRE + 1.0
	var p := kit.player
	_dir = p.facing.normalized() if p.facing != Vector2.ZERO else Vector2.RIGHT
	target = _snap(origin(), _dir)
	_line = AimLine.new()
	_line.skill = self
	kit.world.add_child(_line)
	Sfx.play("roll")


func _tick(delta: float) -> void:
	_charge += delta
	var p := kit.player
	p.aim_move = AIM_MOVE
	if p.facing != Vector2.ZERO:
		_dir = p.facing.normalized()
	target = _snap(origin(), _dir)
	if _charge >= CHARGE_FULL and _charge - delta < CHARGE_FULL:
		Fx.ring(kit.world, origin(), 9.0, Color(2.0, 1.8, 0.9), 0.18)  # 꽉 당겼다
		Sfx.play("ping")
	if p.dead or not _holding() or _charge >= AUTO_FIRE:
		_release()


func _finish() -> void:
	_end_aim()
	target = null


## 조준을 끝낸다 (조준선 걷기·걸음 원래대로)
func _end_aim() -> void:
	if kit != null and kit.player != null:
		kit.player.aim_move = 1.0
	if _line != null and is_instance_valid(_line):
		_line.queue_free()
	_line = null


## 활 시위 위치 (몸통 가운데)
func origin() -> Vector2:
	return kit.player.body_center()


## 0~1 당긴 정도
func charge_ratio() -> float:
	return clampf(_charge / CHARGE_FULL, 0.0, 1.0)


## 지금 조준 방향 (달라붙은 적이 있으면 그쪽)
func aim_dir() -> Vector2:
	if target != null and is_instance_valid(target) and not target.dead:
		var to := target.body_center() - origin()
		if to.length() > 1.0:
			return to.normalized()
	return _dir


func _holding() -> bool:
	if hold_override:
		return true
	var i := kit.skills.find(self)
	if not kit.player.input_enabled or i < 0 or i >= SkillSet.SLOT_ACTIONS.size():
		return false
	return Input.is_action_pressed(SkillSet.SLOT_ACTIONS[i])


func _release() -> void:
	if kit.player.dead:
		active_t = 0.0
		return
	active_t = 0.0  # Skill.tick이 이어서 _finish() — 발사 뒤에도 이어지는 기술은 _fire()에서 active_t를 다시 정한다
	_fire(aim_dir(), charge_ratio())
	if active_t > 0.0:
		_end_aim()  # 이어지는 기술: 조준선만 걷는다


## 발사 (하위 클래스)
func _fire(_aim: Vector2, _ratio: float) -> void:
	pass


## 떨어질 자리 미리 보기 (던지거나 놓는 기술용, 없으면 Vector2.INF)
func preview_point() -> Vector2:
	return Vector2.INF


## 미리 보기 원의 반경
func preview_radius() -> float:
	return 0.0


## 조준 중인가 (발사 뒤에도 이어지는 기술은 false)
func aiming() -> bool:
	return is_active() and _line != null


## 조준선 앞 부채꼴 안에서 가장 노릴 만한 적
func _snap(from: Vector2, dir: Vector2) -> Enemy:
	var best: Enemy = null
	var best_s := -INF
	for e in kit.enemies.in_radius(from, aim_range):
		if e.dead or e.untargetable or e.def.prop != "":
			continue
		var to := e.body_center() - from
		var d := to.length()
		if d < 4.0:
			continue
		var ang := absf(dir.angle_to(to))
		if ang > CONE:
			continue
		var s := priority(e) * 100.0 - ang * 80.0 - d * 0.06
		if s > best_s:
			best_s = s
			best = e
	return best


## 노릴 만한 정도: 보스 3, 정예 2, 묶이거나 표식(약점 노출)된 적 1, 보통 0
static func priority(e: Enemy) -> float:
	if e.is_boss_unit():
		return 3.0
	if e.elite:
		return 2.0
	if e.stun_t > 0.0 or e.vuln_t > 0.0:
		return 1.0
	return 0.0


## 약점: 묶였거나 표식(약점 노출)된 적 — 저격이 치명타로 들어간다
static func weak(e: Enemy) -> bool:
	return e.stun_t > 0.0 or e.vuln_t > 0.0


## 조준선: 당긴 만큼 밝아지고, 달라붙은 적엔 과녁
class AimLine extends Node2D:
	var skill: AimedSkill
	var _t := 0.0

	func _ready() -> void:
		z_index = 30

	func _process(delta: float) -> void:
		_t += delta
		queue_redraw()

	func _draw() -> void:
		if skill == null or skill.kit == null:
			return
		var from := skill.origin()
		var dir := skill.aim_dir()
		var c := skill.charge_ratio()
		var full := c >= 1.0
		var tgt := skill.target
		var length := skill.aim_range
		if tgt != null and is_instance_valid(tgt) and not tgt.dead:
			length = from.distance_to(tgt.body_center())
		var spot := skill.preview_point()
		if spot != Vector2.INF:
			length = from.distance_to(spot)
			if length > 1.0:
				dir = from.direction_to(spot)
		var col := Color(1.0, 0.95, 0.75, 0.35 + 0.45 * c)
		if full:
			col = Color(2.0, 1.7, 0.7, 0.8 + 0.2 * sin(_t * 20.0))
		# 점선 조준선 (당길수록 촘촘해진다)
		var step := lerpf(14.0, 8.0, c)
		var d := 10.0
		while d < length:
			draw_line(from + dir * d, from + dir * minf(d + step * 0.55, length), col, 1.0)
			d += step
		# 떨어질 자리 (던지거나 놓는 기술)
		if spot != Vector2.INF:
			var pr := skill.preview_radius()
			draw_arc(spot, pr, _t * 1.5, _t * 1.5 + TAU, 32, Color(col, 0.55), 1.0)
			draw_circle(spot, 1.5, col)
		# 당긴 정도: 몸 둘레 호
		draw_arc(from, 11.0, -PI / 2.0, -PI / 2.0 + TAU * c, 20, Color(col, 0.9), 1.5)
		# 과녁
		if tgt != null and is_instance_valid(tgt) and not tgt.dead:
			var at := tgt.body_center()
			var r := tgt.radius + 5.0 + (1.0 - c) * 4.0
			var tc := Color(2.0, 0.6, 0.4, 0.9) if AimedSkill.weak(tgt) else Color(2.0, 1.6, 0.6, 0.9)
			draw_arc(at, r, 0, TAU, 20, tc, 1.0)
			for k in 4:
				var v := Vector2.from_angle(PI / 4.0 + k * PI / 2.0)
				draw_line(at + v * (r - 2.0), at + v * (r + 3.0), tc, 1.0)
