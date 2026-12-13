class_name Arrow
extends Node2D
## 레인저 화살 (0.19 Phase 4): 곧게 날아가며 pierce명까지 꿰뚫는다. ghost = 협동 상대 화면용 (그림만).

var velocity := Vector2.ZERO
var damage := 10.0
var knockback := 40.0
var pierce := 2
var crit := false
var src := "longbow"
## 맞으면 붙일 속성 ("fire" 화상 등)
var elem := ""
var enemies: EnemyManager
var ghost := false
var life := 0.75
var tint := Color(1.6, 1.5, 1.1)
var _hit := {}


func _ready() -> void:
	z_index = 12
	rotation = velocity.angle()


func _physics_process(delta: float) -> void:
	life -= delta
	global_position += velocity * delta
	if life <= 0.0:
		queue_free()
		return
	if enemies == null:
		return
	for e in enemies.in_radius(global_position, 5.0):
		if _hit.has(e):
			continue
		_hit[e] = true
		if not ghost:
			RunStats.src = src
			Enemy.element = elem
			e.take_damage(damage, velocity, knockback, crit)
			Enemy.element = ""
		pierce -= 1
		if pierce < 0:
			queue_free()
			return


func _process(_d: float) -> void:
	queue_redraw()


func _draw() -> void:
	draw_line(Vector2(-7, 0), Vector2(4, 0), Color(0.75, 0.55, 0.35), 1.0)
	draw_colored_polygon(PackedVector2Array([Vector2(7, 0), Vector2(3, -2), Vector2(3, 2)]), tint)
	draw_line(Vector2(-8, -1.5), Vector2(-6, 0), Color(0.9, 0.9, 0.85), 1.0)
	draw_line(Vector2(-8, 1.5), Vector2(-6, 0), Color(0.9, 0.9, 0.85), 1.0)
