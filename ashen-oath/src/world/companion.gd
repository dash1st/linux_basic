class_name Companion
extends Node2D
## 용병 동료 (0.20.3, Superdark 마법 숲 그림). 용병 야영지에서 잿불로 고용하면 그 층이 끝날 때까지 곁에서 싸운다.
## 맞지 않는다 (지켜 줄 필요 없이 혼자 하는 사람도 함께 싸우는 느낌만). 층이 바뀌면 인사하고 떠난다.
##   엘프 기사 = 가까운 적을 베고 밀어냄 · 레인저 = 화살 (꿰뚫음) · 마법사 = 불덩이 (화상, 넓게 꿰뚫음) · 성직자 = 체력 회복
## 0.20.9: 벽을 뚫고 다니지 않는다 — 막히면 벽을 타고 미끄러지고, 길 찾기(FlowField)가 있으면 따라 돌아간다.
##   1.2초 넘게 갇히거나 3초 넘게 멀리 떨어져 있으면 플레이어 곁 빈자리로 순간이동.
## 피해는 층이 깊을수록 세진다. 각자 화면에서만 (협동이면 고용한 사람 곁에만, 피해는 손님도 방장에게 보내짐)

## [그림, 이름, 하는 일, 값(잿불), 공격 간격, 피해, 사거리]
const KINDS := {
	"knight": ["merc_knight", "엘프 기사", "가까운 적을 베고 밀어낸다", 30, 0.7, 16.0, 30.0],
	"ranger": ["merc_ranger", "레인저", "화살로 꿰뚫는다", 30, 0.8, 10.0, 190.0],
	"wizard": ["merc_wizard", "마법사", "불덩이로 태운다", 40, 1.5, 20.0, 170.0],
	"cleric": ["merc_cleric", "성직자", "3초마다 체력을 돌본다", 40, 3.0, 0.0, 0.0],
}
const ORDER := ["knight", "ranger", "wizard", "cleric"]
const SPEED := 95.0
const STUCK_WARP := 1.2   # 이만큼 못 움직이면 순간이동
const FAR_WARP := 3.0     # 이만큼 멀리 떨어져 있으면 순간이동
const FAR_DIST := 150.0

var kind := "knight"
var main: Main
var _floor := 0
var _cd := 0.6
var _sprite: AnimatedSprite2D
var _slot := Vector2(-22, 6)
var _stuck := 0.0
var _far := 0.0
var _hold := 0.0  # 순간이동 뒤 잠깐 (기사도) 곁에 머문다


static func hire(m: Main, k: String) -> Companion:
	var c := Companion.new()
	c.kind = k
	c.main = m
	c._floor = m.floor_num
	var n := m.actors.get_children().filter(func(x): return x is Companion).size()
	c._slot = [Vector2(-24, 4), Vector2(24, 4), Vector2(-34, -16), Vector2(34, -16)][n % 4] * (1.0 + 0.4 * (n / 4))
	m.actors.add_child(c)
	c.global_position = c.free_spot_near(m.player.global_position)
	return c


## 플레이어 곁 빈자리 (제 자리 → 둘레를 돌며)
func free_spot_near(center: Vector2) -> Vector2:
	var d := main.dungeon
	var q := center + _slot
	if not d.is_blocked(q, 5.0):
		return q
	var base := _slot.angle()
	for r in [20.0, 30.0, 14.0, 42.0]:
		for i in 12:
			q = center + Vector2.from_angle(base + i * TAU / 12.0) * r
			if not d.is_blocked(q, 5.0):
				return q
	return center


## 곁으로 순간이동 (사라진 자리·나타난 자리에 빛)
func warp_to_player() -> void:
	var old := global_position
	global_position = free_spot_near(main.player.global_position)
	_stuck = 0.0
	_far = 0.0
	_hold = 1.0
	Fx.ring(main.fx_layer, old + Vector2(0, -8), 10.0, Color(1.2, 2.0, 1.3), 0.2)
	Fx.ring(main.fx_layer, global_position + Vector2(0, -8), 16.0, Color(1.2, 2.0, 1.3), 0.3)


## 벽에 막히면 x·y 한쪽으로만이라도 (벽 타고 미끄러짐). 실제로 움직인 비율을 돌려준다
func _slide(step: Vector2) -> float:
	var d := main.dungeon
	var want := step.length()
	if want <= 0.0:
		return 1.0
	for s in [step, Vector2(step.x, 0), Vector2(0, step.y)]:
		if s.length() > 0.05 and not d.is_blocked(global_position + s, 4.0):
			global_position += s
			return s.length() / want
	return 0.0


func _ready() -> void:
	var k: Array = KINDS[kind]
	_sprite = AnimatedSprite2D.new()
	_sprite.sprite_frames = SpriteAtlas.sprite_frames(k[0], {"idle": k[0] + "_idle_anim", "run": k[0] + "_run_anim"}, 8.0)
	_sprite.play("idle")
	var h := _sprite.sprite_frames.get_frame_texture("idle", 0).get_height()
	_sprite.position = Vector2(0, -h / 2.0 + 2)
	add_child(_sprite)
	var tag := UiKit.label(k[1], 8, Color("b8ffcc"))
	tag.position = Vector2(-16, -h - 6)
	tag.modulate.a = 0.55
	add_child(tag)
	Fx.ring(main.fx_layer, global_position - Vector2(0, 8), 18.0, Color(1.2, 2.0, 1.3), 0.3)


func power() -> float:
	return 1.0 + 0.25 * (main.floor_num - 1)


func _physics_process(delta: float) -> void:
	if main == null or not is_instance_valid(main.player):
		return
	if main.floor_num != _floor:
		leave()
		return
	var k: Array = KINDS[kind]
	var p := main.player
	var target: Enemy = null
	if kind != "cleric":
		target = main.enemies.nearest(p.global_position, 200.0)
	# 기사는 적에게 달려가고, 나머지는 플레이어 곁 자리를 지킨다
	var goal := free_spot_near(p.global_position)  # 제 자리가 벽이면 곁 빈자리
	_hold = maxf(0.0, _hold - delta)
	if kind == "knight" and target != null and _hold <= 0.0:
		goal = target.global_position - (target.global_position - global_position).normalized() * 14.0
	# 오래 멀리 있거나 갇혔으면 곁으로 (계단·방 이동, 벽 너머)
	var gap := global_position.distance_to(p.global_position)
	_far = _far + delta if gap > (FAR_DIST + 60.0 if kind == "knight" else FAR_DIST) else 0.0
	if gap > 300.0 or _far > FAR_WARP or _stuck > STUCK_WARP:
		warp_to_player()
		goal = global_position
	var to := goal - global_position
	if to.length() > 4.0:
		var dir := to.normalized()
		var fl: FlowField = main.enemies.flow
		if fl != null and to.length() > 20.0 and not fl.clear_line(global_position, goal):
			var fd := fl.dir_at(global_position)  # 길 찾기는 가장 가까운 플레이어 쪽 — 벽을 돌아서
			if fd != Vector2.ZERO:
				dir = fd
		var want := minf(SPEED * (1.6 if to.length() > 80.0 else 1.0) * delta, to.length())
		var moved := _slide(dir * want)
		_stuck = maxf(0.0, _stuck - delta) if moved > 0.3 else _stuck + delta
		if absf(dir.x) > 0.2:
			_sprite.flip_h = dir.x < 0.0
	else:
		_stuck = 0.0
	_sprite.play("run" if to.length() > 6.0 else "idle")
	_cd -= delta
	if _cd > 0.0:
		return
	match kind:
		"cleric":
			_cd = k[4]
			if p.hp < p.max_hp() and not p.dead:
				var before := p.hp
				p.heal(p.max_hp() * 0.05 + 1.5)
				HealFx.play(main.fx_layer, global_position, p, p.hp - before)
				# 성직자도 지팡이를 들어 올리듯 빛난다
				Fx.ring(main.fx_layer, global_position + Vector2(0, -10), 12.0, Color(1.2, 2.0, 1.3), 0.3)
				var tw := create_tween()
				_sprite.modulate = Color(1.4, 2.2, 1.5)
				tw.tween_property(_sprite, "modulate", Color.WHITE, 0.4)
		"knight":
			if target != null and target.body_center().distance_to(global_position + Vector2(0, -8)) <= k[6]:
				_cd = k[4]
				_sprite.flip_h = target.global_position.x < global_position.x
				RunStats.src = "ally"
				for e in main.enemies.in_radius(global_position + Vector2(0, -8), k[6]):
					e.take_damage(k[5] * power(), e.global_position - global_position, 60.0)
				Fx.ring(main.fx_layer, global_position + Vector2(0, -8), k[6], Color(1.6, 1.8, 1.2), 0.15)
		_:
			if target != null and target.body_center().distance_to(global_position) <= k[6]:
				_cd = k[4]
				var a := Arrow.new()
				a.enemies = main.enemies
				a.src = "ally"
				a.damage = k[5] * power()
				var dir := (target.body_center() - (global_position + Vector2(0, -8))).normalized()
				a.velocity = dir * (260.0 if kind == "ranger" else 170.0)
				a.life = 0.9 if kind == "ranger" else 1.2
				a.pierce = 1 if kind == "ranger" else 3
				if kind == "wizard":
					a.elem = "fire"
					a.tint = Color(2.0, 0.9, 0.3)
					a.scale = Vector2(1.4, 1.4)
				main.fx_layer.add_child(a)
				a.global_position = global_position + Vector2(0, -8)
				_sprite.flip_h = dir.x < 0.0


func leave() -> void:
	set_physics_process(false)
	if is_instance_valid(main) and is_instance_valid(main.fx_layer):
		Fx.text(main.fx_layer, global_position - Vector2(0, 30), "잘 싸웠소!", Color("b8ffcc"), 8)
	queue_free()
