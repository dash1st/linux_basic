class_name FallenKnight
extends Boss
## 4층 보스 타락한 기사. 패링 실력을 시험하는 결투 상대.
## - 연속 베기 (가까우면): 0.6 → 0.5 → 0.5초 예고로 세 번 (2위상 네 번). 한 번 패링해도 멈추지 않지만
##   **전부 패링하면 무너져 3초 기절** ("완벽한 패링!"). 중간에 맞으면 연속이 끝난다
## - 돌진 베기: 붉은 띠 0.7초 예고 → 띠를 따라 돌진. 띠 밖으로 피하기 (패링 불가). 2위상은 두 번 연달아
## - 검기: 0.6초 예고 → 붉은 초승달 3발(2위상 5발). 패링하면 되돌아간다

enum S { CHASE, COMBO, COMBO_GAP, DASH_WIND, DASH, WAVE }

const DASH_LEN := 170.0
const DASH_WIDTH := 16.0
const DASH_SPEED := 620.0

var state := S.CHASE
var _state_t := 0.0
var _next := 2.0
var _combo_left := 0
var _combo_total := 0
var _parried := 0
var _dashes_left := 0
var _dash_dir := Vector2.RIGHT
var _dash_hits := {}
var _forced := ""
var _last := ""


func _init() -> void:
	boss_name = "타락한 기사"
	phase2_text = "기사가 맹세를 버렸다!"


func combo_range() -> float:
	return radius + 5.0 + 16.0


func force(pattern: String) -> void:
	_forced = pattern
	_next = 0.0


## 연속 베기 중 패링은 기절 대신 셈한다. 전부 패링하면 크게 무너진다
func stun(seconds: float) -> void:
	if state == S.COMBO or state == S.COMBO_GAP:
		_parried += 1
		knock += (global_position - player.global_position).normalized() * 60.0
		if _parried >= _combo_total:
			_to_chase(1.0)
			super.stun(3.0)
			Fx.text(get_parent(), body_center() - Vector2(0, 24), "완벽한 패링!", Color("bfe3ff"))
			shake_requested.emit(4.0)
		return
	super.stun(seconds)
	if state != S.CHASE:
		_to_chase(0.8)


func think(delta: float) -> void:
	if dead or player == null:
		return
	var to := player.global_position - global_position
	var dist := to.length()
	if stun_t > 0.0:
		step(delta, Vector2.ZERO)
		return
	_state_t -= delta
	var desired := Vector2.ZERO
	match state:
		S.CHASE:
			_next -= delta
			if dist > radius + 10.0:
				desired = to.normalized() * def.speed * speed_mult() * (1.2 if phase >= 2 else 1.0)
			if _forced != "" and _next <= 0.0:
				_start(_forced)
				_forced = ""
			elif _next <= 0.0 and not player.dead:
				if dist <= combo_range() + 10.0 and _last != "combo":
					_start("combo")
				else:
					_start("dash" if randf() < 0.55 else "wave")
		S.COMBO:
			windup_t = maxf(_state_t, 0.0)
			if _state_t <= 0.0:
				windup_t = 0.0
				knock += to.normalized() * 120.0
				var res := Player.Hit.NONE
				if dist <= combo_range() + 8.0 and not player.dead:
					res = player.hurt(def.damage * damage_mult, global_position, self)
				Sfx.play("swing")
				if state != S.COMBO:
					return  # 패링으로 무너졌다
				_combo_left -= 1
				if res == Player.Hit.TAKEN or _combo_left <= 0:
					_to_chase(0.9)
				else:
					state = S.COMBO_GAP
					_state_t = 0.12
		S.COMBO_GAP:
			desired = to.normalized() * def.speed * 1.5
			if _state_t <= 0.0:
				state = S.COMBO
				_state_t = 0.5
		S.DASH_WIND:
			windup_t = maxf(_state_t * def.windup / 0.7, 0.0)
			if _state_t <= 0.0:
				windup_t = 0.0
				state = S.DASH
				_state_t = DASH_LEN / DASH_SPEED
				_dash_hits.clear()
				Sfx.play("charge")
		S.DASH:
			desired = _dash_dir * DASH_SPEED
			for t in targets():
				if not _dash_hits.has(t) and (t.global_position - global_position).length() < radius + 10.0:
					_dash_hits[t] = true
					t.hurt(def.damage * 1.3 * damage_mult, global_position)
			if _state_t <= 0.0:
				_dashes_left -= 1
				if _dashes_left > 0:
					_aim_dash()
				else:
					_to_chase()
		S.WAVE:
			windup_t = maxf(_state_t, 0.0)
			if _state_t <= 0.0:
				windup_t = 0.0
				var n := 3 if phase == 1 else 5
				var aim := (player.body_center() - body_center()).normalized()
				for i in n:
					shoot(aim.rotated(deg_to_rad(14.0) * (i - (n - 1) / 2.0)), def.projectile_speed, def.damage * 0.6 * damage_mult, "slash", 2.5)
				Sfx.play("swing")
				_to_chase()
	step(delta, desired)


func _start(pattern: String) -> void:
	_last = pattern
	match pattern:
		"combo":
			state = S.COMBO
			_state_t = 0.6
			_combo_total = 3 if phase == 1 else 4
			_combo_left = _combo_total
			_parried = 0
		"dash":
			_dashes_left = 1 if phase == 1 else 2
			_aim_dash()
		"wave":
			state = S.WAVE
			_state_t = 0.6
		_:
			_to_chase()


func _aim_dash() -> void:
	state = S.DASH_WIND
	_state_t = 0.7 if _dashes_left > 1 or phase == 1 else 0.6
	_dash_dir = (player.global_position - global_position).normalized()
	var t := Telegraph.line(floor_layer, global_position, _dash_dir, DASH_LEN, _state_t, Color(2.0, 0.35, 0.35))
	t.width = DASH_WIDTH


func _to_chase(delay: float = -1.0) -> void:
	state = S.CHASE
	windup_t = 0.0
	_next = delay if delay >= 0.0 else (1.4 if phase == 1 else 0.9)


func _on_phase2() -> void:
	_next = minf(_next, 0.8)


## 0.23 특수기 (BossSpecials) — 원래 패턴 위에 겹쳐 쓴다
func special_kit() -> Dictionary:
	return {"kinds": ["cross", "hunt", "lanes"], "flavor": "검기", "color": Color(2.0, 0.4, 0.4), "summon": null}
