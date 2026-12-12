class_name Blacksmith
extends Interactable
## 떠돌이 대장장이 (0.20.3, NPC 시트). 3층부터 층마다 Interactions.smith_chance 확률로.
## 잿불을 내면 모든 무기를 담금질: 피해 +10% (이 판 동안). 한 번 들를 때 3번까지, 값은 30 → 45 → 65.
## 협동: 사람마다 따로 (내 잿불, 내 무기)

const MIN_FLOOR := 3
const PRICES := [30, 45, 65]
const BONUS := 0.1

var _uses := 0
var _npc: NpcSprite
var _t := 0.0
var _spark := 0.0


func _ready() -> void:
	_npc = NpcSprite.make("npc_blacksmith")
	_npc.position = Vector2(-6, 2)
	add_child(_npc)
	var light := PointLight2D.new()
	light.texture = LightTex.radial()
	light.color = Color(1.0, 0.55, 0.25)
	light.energy = 0.9
	light.texture_scale = 0.4
	light.position = Vector2(10, -6)
	add_child(light)
	var sign := UiKit.label("대장간", 8, Color("ffb36b"))
	sign.position = Vector2(-16, -42)
	add_child(sign)
	_update_prompt()


func _update_prompt() -> void:
	if _uses < PRICES.size():
		prompt = "무기 담금질: 모든 무기 피해 +10%% · 잿불 %d (%d/%d)" % [PRICES[_uses], _uses, PRICES.size()]


func can_use() -> bool:
	return _uses < PRICES.size()


func interact_by(me: bool) -> void:
	if not me or _uses >= PRICES.size():
		return
	if not Meta.spend(PRICES[_uses]):
		Fx.text(get_parent(), global_position - Vector2(0, 36), "잿불이 모자라다 (%d / %d)" % [Meta.embers(), PRICES[_uses]], Color("ff8a6a"), 8)
		return
	_uses += 1
	main.loadout.stats.apply("damage", BONUS)
	main.loadout.changed.emit()
	_spark = 0.4
	Sfx.play("parry")
	Fx.ring(get_parent(), global_position + Vector2(10, -8), 16.0, Color(2.0, 1.4, 0.6), 0.25)
	Fx.text(get_parent(), main.player.body_center() - Vector2(0, 24), "무기 피해 +10%% (담금질 %d)" % _uses, Color("ffb36b"))
	_update_prompt()
	if _uses >= PRICES.size():
		Fx.text(get_parent(), global_position - Vector2(0, 50), "더 벼릴 게 없구먼!", Color("ffb36b"), 8)


func _process(delta: float) -> void:
	_t += delta
	_spark = maxf(0.0, _spark - delta)
	queue_redraw()


func _draw() -> void:
	# 모루
	draw_rect(Rect2(4, -8, 14, 4), Color(0.42, 0.42, 0.48))
	draw_rect(Rect2(8, -4, 6, 4), Color(0.3, 0.3, 0.35))
	draw_rect(Rect2(6, 0, 10, 2), Color(0.25, 0.25, 0.3))
	if _spark > 0.0 or fmod(_t, 1.6) < 0.12:
		for i in 4:
			var a := -PI / 2 + (i - 1.5) * 0.5
			draw_line(Vector2(11, -9), Vector2(11, -9) + Vector2.from_angle(a) * (4.0 + i), Color(1.0, 0.8, 0.3), 1.0)
