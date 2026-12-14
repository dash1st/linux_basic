extends Skill
## 0.20.12 그림자 사냥꾼 E — 그림자 걸음 + 그림자 폭탄.
##  1) 누르면 duration초 동안 **투명** — 모든 적이 보지 못한다 (쫓지도 공격하지도 못하고, 보스 공격도 닿지 않음). 이동 +value
##  2) 투명한 동안 다시 누를 때마다 그 자리에 **폭탄 설치** (최대 MAX_BOMBS개)
##  3) 다 설치했거나 투명이 끝난 뒤 한 번 더 누르면 **모든 폭탄이 차례로 꽝** (폭탄마다 반경 radius, 큰 피해 × 층 배율)
##     ARM_WAIT초 안에 안 누르면 저절로 터진다. 재사용 대기는 터진 뒤부터. 폭탄을 하나도 안 깔면 투명이 끝날 때 바로 대기
## 한 자리에 여러 개를 겹쳐 깔면 그 자리 피해가 겹친다 — 보스·엘리트 암살용

const MAX_BOMBS := 10
const ARM_WAIT := 8.0
const CHAIN_GAP := 0.06

enum S { IDLE, HIDDEN, ARMED }

var state := S.IDLE
var bombs: Array = []   # ShadowBomb 노드
var _arm_t := 0.0


func ready_to_use() -> bool:
	if kit.player.dead:
		return false
	match state:
		S.HIDDEN:
			return true  # 덜 깔았으면 설치, 다 깔았으면 터뜨리기
		S.ARMED:
			return true
	return cd <= 0.0


## SkillSet.try_use가 부름. 처음 누름·터뜨리기만 true (= 스킬 사용 신호), 폭탄 설치는 false
func use(is_crit: bool) -> bool:
	if not ready_to_use():
		return false
	match state:
		S.IDLE:
			crit = is_crit
			active_t = def.duration
			state = S.HIDDEN
			bombs.clear()
			_hide()
			return true
		S.HIDDEN:
			if bombs.size() < MAX_BOMBS:
				_plant()
				return false
			_detonate()
			return true
		S.ARMED:
			_detonate()
			return true
	return false


## HUD 칸 이름
func current_name() -> String:
	match state:
		S.HIDDEN:
			return "%d/%d" % [bombs.size(), MAX_BOMBS] if bombs.size() < MAX_BOMBS else "폭발"
		S.ARMED:
			return "폭발"
	return def.short_name


func cd_ratio() -> float:
	return 0.0 if state != S.IDLE else super.cd_ratio()


func tick(delta: float) -> void:
	super.tick(delta)
	if state == S.ARMED:
		_arm_t -= delta
		if _arm_t <= 0.0:
			_detonate()


func _hide() -> void:
	var p := kit.player
	p.stealth = true
	p.speed_bonus = 1.0 + def.value
	# 이미 예고 중이던 공격은 모두 놓친다 (보이지 않으니)
	for e in kit.enemies.in_radius(p.body_center(), 400.0):
		e.windup_t = 0.0
	Fx.ring(kit.world, p.body_center(), 18.0, Color(0.5, 0.4, 0.9), 0.3)
	Fx.text(kit.world, p.body_center() - Vector2(0, 22), "사라졌다", Color("b9a2ff"), 9)
	Sfx.play("swing")


func _tick(_delta: float) -> void:
	var p := kit.player
	p.sprite.modulate.a = 0.12 + 0.06 * sin(Time.get_ticks_msec() * 0.02)
	if Engine.get_physics_frames() % 10 == 0:
		Fx.afterimage(kit.world, p.sprite, Color(0.4, 0.3, 0.9, 0.15))


## 투명이 끝남 → 폭탄이 있으면 터뜨리기 대기, 없으면 바로 재사용 대기
func _finish() -> void:
	_unhide()
	if state != S.HIDDEN:
		return
	if bombs.is_empty():
		state = S.IDLE
		cd = cooldown()
	else:
		state = S.ARMED
		_arm_t = ARM_WAIT
		Fx.text(kit.world, kit.player.body_center() - Vector2(0, 22), "E: 폭발!", Color("ff6b9a"), 9)


func _unhide() -> void:
	var p := kit.player
	p.stealth = false
	p.speed_bonus = 1.0
	p.sprite.modulate.a = 1.0


func bomb_damage() -> float:
	var fl := 1
	if kit.main != null and "floor_num" in kit.main:
		fl = int(kit.main.floor_num)
	return dmg() * (1.0 + 0.3 * (fl - 1))


func _plant() -> void:
	var p := kit.player
	var b := ShadowBomb.new()
	b.index = bombs.size() + 1
	var parent: Node = kit.enemies.floor_layer if kit.enemies.floor_layer != null and is_instance_valid(kit.enemies.floor_layer) else kit.world
	parent.add_child(b)
	b.global_position = p.global_position
	bombs.append(b)
	Sfx.play("ping")
	if bombs.size() >= MAX_BOMBS:
		Fx.text(kit.world, p.body_center() - Vector2(0, 22), "다 깔았다 — E: 폭발!", Color("ff6b9a"), 9)


func _detonate() -> void:
	if state == S.HIDDEN:
		active_t = 0.0
		_unhide()
	state = S.IDLE
	cd = cooldown()
	var list := bombs.filter(func(b): return is_instance_valid(b))
	bombs.clear()
	if list.is_empty():
		return
	kit.screen_fx.flash(Color(1.6, 0.5, 1.2, 0.35), 0.2)
	kit.time_fx.hitstop(0.06)
	var dmg_each := bomb_damage()
	var r := area()
	for i in list.size():
		var b: ShadowBomb = list[i]
		b.boom_in(i * CHAIN_GAP, r, dmg_each, crit, kit)


class ShadowBomb extends Node2D:
	var index := 1
	var _t := 0.0
	var _boom := -1.0
	var _r := 60.0
	var _dmg := 100.0
	var _crit := false
	var _kit: SkillSet

	func boom_in(secs: float, r: float, d: float, c: bool, k: SkillSet) -> void:
		_boom = secs
		_r = r
		_dmg = d
		_crit = c
		_kit = k

	func _process(delta: float) -> void:
		_t += delta
		if _boom >= 0.0:
			_boom -= delta
			if _boom < 0.0:
				_explode()
				return
		queue_redraw()

	func _explode() -> void:
		var c := global_position - Vector2(0, 6)
		for e in _kit.enemies.in_radius(c, _r):
			RunStats.src = "skill"
			e.take_damage(_dmg, e.body_center() - c, 40.0, _crit)  # 덜 밀어 겹쳐 깐 폭탄이 한 놈에게 다 들어가게
		RunStats.src = ""
		var fx := _kit.world
		Fx.ring(fx, c, _r, Color(1.8, 0.5, 1.6), 0.35)
		Fx.ring(fx, c, _r * 0.55, Color(2.2, 1.2, 2.0), 0.25)
		Fx.death_puff(fx, c)
		_kit.camera.shake(3.5)
		Sfx.play("explode")
		queue_free()

	func _draw() -> void:
		# 바닥에 붙은 그림자 폭탄: 보랏빛 몸통 + 깜빡이는 붉은 불
		var blink := 0.5 + 0.5 * sin(_t * (8.0 if _boom < 0.0 else 30.0))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.5))
		draw_circle(Vector2.ZERO, 7.0, Color(0.4, 0.2, 0.8, 0.35))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		draw_circle(Vector2(0, -3), 3.5, Color(0.25, 0.15, 0.4))
		draw_arc(Vector2(0, -3), 3.5, 0, TAU, 12, Color(0.8, 0.6, 1.6), 1.0)
		draw_circle(Vector2(0, -7), 1.3, Color(2.2, 0.4 + 0.8 * blink, 0.5, 0.6 + 0.4 * blink))
