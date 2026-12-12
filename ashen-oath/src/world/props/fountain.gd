class_name Fountain
extends Interactable
## 샘물 (0x72 벽 분수 그림: 위·물줄기·물받이 3칸): 한 번 쓰면 마른다.
## 푸른 샘 = 체력 HEAL_PCT 회복, 붉은 샘 = 분노 RAGE_PCT 채움. 협동이면 쓴 사람만 받는다 (층마다 하나까지).

const HEAL_PCT := 0.35
const RAGE_PCT := 0.5

var red := false
var used := false
var _water: AnimatedSprite2D
var _basin: AnimatedSprite2D
var _light: PointLight2D


func _ready() -> void:
	prompt = "붉은 샘 마시기 → 분노" if red else "푸른 샘 마시기 → 회복"
	var c := "red" if red else "blue"
	var top := Sprite2D.new()
	top.texture = SpriteAtlas.texture("wall_fountain_top_1")
	top.position = Vector2(0, -40)
	add_child(top)
	_water = AnimatedSprite2D.new()
	_water.sprite_frames = SpriteAtlas.sprite_frames("fountain_mid_" + c, {"run": "wall_fountain_mid_%s_anim" % c}, 8.0)
	_water.position = Vector2(0, -24)
	_water.play("run")
	add_child(_water)
	_basin = AnimatedSprite2D.new()
	_basin.sprite_frames = SpriteAtlas.sprite_frames("fountain_basin_" + c, {"run": "wall_fountain_basin_%s_anim" % c}, 8.0)
	_basin.position = Vector2(0, -8)
	_basin.play("run")
	add_child(_basin)
	_light = PointLight2D.new()
	_light.texture = LightTex.radial()
	_light.color = Color(1.0, 0.35, 0.3) if red else Color(0.35, 0.6, 1.0)
	_light.energy = 0.7
	_light.texture_scale = 0.3
	_light.position = Vector2(0, -16)
	add_child(_light)


func can_use() -> bool:
	return not used


func interact_by(me: bool) -> void:
	used = true
	_water.stop()
	_basin.stop()
	_water.modulate = Color(0.45, 0.45, 0.5)
	_basin.modulate = Color(0.45, 0.45, 0.5)
	_light.energy = 0.0
	Fx.ring(get_parent(), global_position - Vector2(0, 10), 22.0, _light.color * 2.0, 0.35)
	Sfx.play("gem")
	if not me or main == null:
		return
	var p := main.player
	if red:
		main.skills.add_rage(main.config.rage_max * RAGE_PCT)
		Fx.text(get_parent(), p.body_center() - Vector2(0, 22), "분노 +%d%%" % int(RAGE_PCT * 100), Color("ff7a6a"))
	else:
		p.heal(p.max_hp() * HEAL_PCT)
		Fx.text(get_parent(), p.body_center() - Vector2(0, 22), "체력 회복", Color("8fd8ff"))
