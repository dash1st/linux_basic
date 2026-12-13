class_name Stairs
extends Interactable
## 보스를 잡으면 나타나는 내려가는 계단. 쓰면 다음 층으로.

var _t := 0.0
var _used := false


func _ready() -> void:
	prompt = "계단 내려가기"
	var s := Sprite2D.new()
	s.texture = SpriteAtlas.texture("floor_stairs")
	s.scale = Vector2(2, 2)
	s.position = Vector2(0, -8)
	add_child(s)
	var light := PointLight2D.new()
	light.texture = LightTex.radial()
	light.color = Color(0.6, 0.85, 1.0)
	light.energy = 0.9
	light.texture_scale = 0.35
	light.position = Vector2(0, -8)
	add_child(light)


func can_use() -> bool:
	return not _used


func interact_by(_me: bool) -> void:
	_used = true
	Sfx.play("stairs")
	if not main.is_coop_guest():  # 층 이동은 방장(또는 혼자)이 하고 손님에게 알린다
		main.next_floor()


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


func _draw() -> void:
	var a := 0.5 + 0.3 * sin(_t * 4.0)
	draw_set_transform(Vector2(0, -8), 0.0, Vector2(1.0, 0.6))
	draw_arc(Vector2.ZERO, 22.0, 0.0, TAU, 32, Color(0.8, 1.3, 2.0, a), 1.5)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
