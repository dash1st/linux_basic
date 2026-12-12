class_name BossDoor
extends Interactable
## 보스방 문 (0x72 문틀 + 문짝). 보스 시간이 되면 나타나고, 들어가면 따로 된 보스방으로 (BossRoom).
## 아무도 안 들어가면 BossRoom이 정한 시간 뒤 저절로 끌려 들어간다.

var _used := false
var _leaf: Sprite2D
var _t := 0.0


func _ready() -> void:
	prompt = "보스방으로 들어가기"
	for part in [["doors_frame_left", Vector2(-24, -16)], ["doors_frame_right", Vector2(24, -16)], ["doors_frame_top", Vector2(0, -40)]]:
		var s := Sprite2D.new()
		s.texture = SpriteAtlas.texture(part[0])
		s.position = part[1]
		add_child(s)
	_leaf = Sprite2D.new()
	_leaf.texture = SpriteAtlas.texture("doors_leaf_closed")
	_leaf.position = Vector2(0, -16)
	add_child(_leaf)
	var light := PointLight2D.new()
	light.texture = LightTex.radial()
	light.color = Color(0.85, 0.35, 1.0)
	light.energy = 1.0
	light.texture_scale = 0.45
	light.position = Vector2(0, -16)
	add_child(light)


func can_use() -> bool:
	return not _used


func interact_by(_me: bool) -> void:
	_used = true
	_leaf.texture = SpriteAtlas.texture("doors_leaf_open")
	Sfx.play("stairs")
	if not main.is_coop_guest():  # 방 이동은 방장(또는 혼자)이 하고 손님에게 알린다
		main.boss_room.enter()


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


func _draw() -> void:
	var a := 0.45 + 0.35 * sin(_t * 5.0)
	draw_set_transform(Vector2(0, -2), 0.0, Vector2(1.0, 0.45))
	draw_arc(Vector2.ZERO, 26.0, 0.0, TAU, 32, Color(1.6, 0.6, 2.0, a), 1.5)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
