class_name Hatch
extends Interactable
## 사다리 (0.20.3, 0x72 floor_ladder). up = false: 발판을 풀면 열리는 숨은 지하실 입구 / up = true: 지하실에서 올라가는 사다리.
## 방장·혼자가 쓰면 모두 함께 (Cellar가 "cellar"/"cellar_up"으로)

var up := false
var _spr: Sprite2D
var _t := 0.0


func _ready() -> void:
	prompt = "사다리 올라가기" if up else "숨은 지하실로 내려가기 (보물)"
	_spr = Sprite2D.new()
	_spr.texture = SpriteAtlas.texture("floor_ladder")
	_spr.position = Vector2(0, -6)
	add_child(_spr)
	var light := PointLight2D.new()
	light.texture = LightTex.radial()
	light.color = Color(1.0, 0.85, 0.5)
	light.energy = 0.8
	light.texture_scale = 0.3
	light.position = Vector2(0, -8)
	add_child(light)
	if not up:
		Fx.ring(main.fx_layer, global_position - Vector2(0, 6), 22.0, Color(2.0, 1.7, 0.8), 0.5)


func can_use() -> bool:
	return main != null and main.cellar.can_move()


func interact_by(_me: bool) -> void:
	if main.is_coop_guest():
		return  # 방장이 "cellar"/"cellar_up"을 보낸다
	if up:
		main.cellar.leave()
	else:
		main.cellar.enter()


func _process(delta: float) -> void:
	_t += delta
	_spr.position.y = -6 + (sin(_t * 3.0) * 0.6 if not up else 0.0)
