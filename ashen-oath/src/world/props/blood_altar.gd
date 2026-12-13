class_name BloodAltar
extends Interactable
## 피의 제단: 체력 COST를 바치면 분노 게이지가 가득 찬다. 재사용 대기 COOLDOWN초.
## 체력이 모자라면(COST 이하) 못 쓴다.

const COST := 25.0
const COOLDOWN := 45.0

var cd := 0.0
var _gem: Sprite2D
var _t := 0.0


func _ready() -> void:
	prompt = "체력 %d 바치기 → 분노 가득" % int(COST)
	var base := Sprite2D.new()
	base.texture = SpriteAtlas.texture("column")
	base.modulate = Color(1.0, 0.55, 0.55)
	base.scale = Vector2(1.0, 0.5)
	base.position = Vector2(0, -12)
	add_child(base)
	_gem = Sprite2D.new()
	_gem.texture = SpriteAtlas.texture("flask_big_red")
	add_child(_gem)
	var light := PointLight2D.new()
	light.texture = LightTex.radial()
	light.color = Color(1.0, 0.3, 0.3)
	light.energy = 0.8
	light.texture_scale = 0.3
	light.position = Vector2(0, -26)
	add_child(light)


func can_use() -> bool:
	return cd <= 0.0 and main != null and main.player.hp > COST and not main.skills.rage_full()


func interact_by(me: bool) -> void:
	cd = COOLDOWN
	if me:
		var p := main.player
		p.hp -= COST
		p.hp_changed.emit(p.hp, p.max_hp())
		Fx.damage_number(p.get_parent(), p.global_position - Vector2(0, 20), COST, Color("ff5a5a"))
		main.skills.add_rage(main.config.rage_max * 10.0)
		main.screen_fx.flash(Color(1, 0.2, 0.2, 0.4), 0.2)
	Fx.ring(get_parent(), global_position - Vector2(0, 20), 24.0, Color(2.0, 0.5, 0.4), 0.35)
	Sfx.play("shout")


func _process(delta: float) -> void:
	_t += delta
	cd = maxf(0.0, cd - delta)
	_gem.position = Vector2(0, -32 + sin(_t * 3.0) * 2.0)
	_gem.modulate = Color(1.6, 1.0, 1.0) if cd <= 0.0 else Color(0.4, 0.4, 0.4)
