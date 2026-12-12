class_name Companion
extends Node2D
## 용병 동료 (0.20.3, Superdark 마법 숲 그림). 용병 야영지에서 잿불로 고용하면 그 층이 끝날 때까지 곁에서 싸운다.
## 맞지 않는다 (지켜 줄 필요 없이 혼자 하는 사람도 함께 싸우는 느낌만). 층이 바뀌면 인사하고 떠난다.
##   엘프 기사 = 가까운 적을 베고 밀어냄 · 레인저 = 화살 (꿰뚫음) · 마법사 = 불덩이 (화상, 넓게 꿰뚫음) · 성직자 = 체력 회복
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

var kind := "knight"
var main: Main
var _floor := 0
var _cd := 0.6
var _sprite: AnimatedSprite2D
var _slot := Vector2(-22, 6)


static func hire(m: Main, k: String) -> Companion:
	var c := Companion.new()
	c.kind = k
	c.main = m
	c._floor = m.floor_num
	var n := m.actors.get_children().filter(func(x): return x is Companion).size()
	c._slot = [Vector2(-24, 4), Vector2(24, 4), Vector2(-34, -16), Vector2(34, -16)][n % 4] * (1.0 + 0.4 * (n / 4))
	m.actors.add_child(c)
	c.global_position = m.player.global_position + c._slot
	return c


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
	var goal := p.global_position + _slot
	if kind == "knight" and target != null:
		goal = target.global_position - (target.global_position - global_position).normalized() * 14.0
	var to := goal - global_position
	if to.length() > 260.0:
		global_position = goal  # 너무 멀어지면 (계단·방 이동) 곁으로
	elif to.length() > 4.0:
		var step := to.normalized() * minf(SPEED * (1.6 if to.length() > 80.0 else 1.0) * delta, to.length())
		if not main.dungeon.is_blocked(global_position + step, 4.0) or to.length() > 120.0:
			global_position += step
		_sprite.flip_h = to.x < 0.0
	_sprite.play("run" if to.length() > 6.0 else "idle")
	_cd -= delta
	if _cd > 0.0:
		return
	match kind:
		"cleric":
			_cd = k[4]
			if p.hp < p.max_hp() and not p.dead:
				p.heal(p.max_hp() * 0.04 + 1.0)
				Fx.ring(main.fx_layer, p.body_center(), 12.0, Color(1.2, 1.9, 1.4), 0.25)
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
