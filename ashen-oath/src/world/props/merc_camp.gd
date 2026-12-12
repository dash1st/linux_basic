class_name MercCamp
extends Interactable
## 용병 야영지 (0.20.3). 2층부터 층마다 Interactions.merc_chance 확률로. 모닥불 곁의 용병 하나를 잿불로 고용한다.
## 고용하면 그 층 동안 동료(Companion)가 된다. 협동: 사람마다 따로 고용 (내 잿불, 내 곁에)

const MIN_FLOOR := 2

var kind := "knight"
var _hired := false
var _merc: AnimatedSprite2D
var _fire: PointLight2D
var _t := 0.0


func _ready() -> void:
	var k: Array = Companion.KINDS[kind]
	prompt = "%s 고용 · 잿불 %d (%s)" % [k[1], k[3], k[2]]
	_merc = AnimatedSprite2D.new()
	_merc.sprite_frames = SpriteAtlas.sprite_frames(k[0], {"idle": k[0] + "_idle_anim", "run": k[0] + "_run_anim"}, 8.0)
	_merc.play("idle")
	var h := _merc.sprite_frames.get_frame_texture("idle", 0).get_height()
	_merc.position = Vector2(-8, -h / 2.0 + 2)
	add_child(_merc)
	_fire = PointLight2D.new()
	_fire.texture = LightTex.radial()
	_fire.color = Color(1.0, 0.6, 0.3)
	_fire.energy = 1.0
	_fire.texture_scale = 0.45
	_fire.position = Vector2(12, -4)
	add_child(_fire)
	var sign := UiKit.label("용병", 8, Color("b8ffcc"))
	sign.position = Vector2(-14, -h - 8)
	add_child(sign)


func can_use() -> bool:
	return not _hired


func interact_by(me: bool) -> void:
	if not me or _hired:
		return
	var k: Array = Companion.KINDS[kind]
	if not Meta.spend(k[3]):
		Fx.text(get_parent(), global_position - Vector2(0, 36), "잿불이 모자라다 (%d / %d)" % [Meta.embers(), k[3]], Color("ff8a6a"), 8)
		return
	_hired = true
	Sfx.play("levelup")
	Fx.text(get_parent(), global_position - Vector2(0, 40), "%s: 이 층은 함께 싸우겠소" % k[1], Color("b8ffcc"), 8)
	Companion.hire(main, kind).global_position = _merc.global_position + Vector2(0, -_merc.position.y)
	_merc.visible = false


func _process(delta: float) -> void:
	_t += delta
	_fire.energy = 0.9 + sin(_t * 9.0) * 0.12 + sin(_t * 23.0) * 0.06
	queue_redraw()


func _draw() -> void:
	# 모닥불: 장작 + 흔들리는 불꽃
	draw_line(Vector2(6, -1), Vector2(18, -3), Color(0.4, 0.26, 0.15), 2.0)
	draw_line(Vector2(6, -3), Vector2(18, -1), Color(0.35, 0.22, 0.12), 2.0)
	var f := sin(_t * 12.0) * 1.2
	draw_colored_polygon(PackedVector2Array([Vector2(8, -2), Vector2(12 + f, -12), Vector2(16, -2)]), Color(1.0, 0.55, 0.15))
	draw_colored_polygon(PackedVector2Array([Vector2(10, -2), Vector2(12 - f * 0.5, -8), Vector2(14, -2)]), Color(1.0, 0.9, 0.4))
