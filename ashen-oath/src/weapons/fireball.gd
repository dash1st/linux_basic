class_name Fireball
extends Node2D
## 화염구 투사체. 적과 닿거나 수명이 끝나면 폭발.

const HIT_RADIUS := 4.0
const LIFETIME := 1.6

var velocity := Vector2.ZERO
var damage := 10.0
var radius := 18.0
var knockback := 0.0
var enemies: EnemyManager
## 협동: 상대 공격을 보여 주기만 (피해 없음)
var ghost := false
## 화염 장판 갈래: 터진 자리에 2초 불길
var leave_pool := false

var _t := 0.0
var _light: PointLight2D


func _ready() -> void:
	z_index = 12
	_light = PointLight2D.new()
	_light.texture = LightTex.radial()
	_light.color = Color("ff8a3d")
	_light.energy = 0.8
	_light.texture_scale = 0.18
	add_child(_light)


func _physics_process(delta: float) -> void:
	_t += delta
	position += velocity * delta
	if _t >= LIFETIME:
		queue_free()
		return
	if not enemies.in_radius(global_position, HIT_RADIUS).is_empty():
		explode()
		return
	queue_redraw()


func explode() -> void:
	if not ghost:
		for e in enemies.in_radius(global_position, radius):
			RunStats.src = "fireball"
			e.take_damage(damage, e.body_center() - global_position, knockback)
		Sfx.play("explode")
	Fx.ring(get_parent(), global_position, radius, Color("ff9a4a"), 0.22)
	if leave_pool:
		var p := HolyWater.Pool.new()
		p.position = global_position
		p.radius = radius
		p.damage = damage * 0.3
		p.heal = 0.0
		p.life = 2.0
		p.tint = Color(2.0, 0.9, 0.3)
		p.ghost = ghost
		p.enemies = enemies
		get_parent().add_child(p)
	queue_free()


func _draw() -> void:
	var back := -velocity.normalized()
	# 꼬리
	for i in 3:
		draw_circle(back * (3.0 + i * 3.0), 2.5 - i * 0.7, Color(1.0, 0.45, 0.1, 0.5 - i * 0.15))
	draw_circle(Vector2.ZERO, 3.5, Color("ff6a1f"))
	draw_circle(Vector2.ZERO, 2.0, Color("ffe08a"))
