class_name Merchant
extends Interactable
## 떠돌이 상인 (0.19 Phase 3): 2층부터 층마다 CHANCE 확률로 맵 어딘가에 서 있다. 말 걸면 상점(ShopScreen).
## 협동: 누가 말 걸든 모두의 화면에서 상점이 열린다 (Interactions → CoopSync "it_used"로 모두에게).
## 상점이 닫히면 상인은 연기와 함께 떠난다 (한 층에 한 번).

const CHANCE := 0.5
const MIN_FLOOR := 2

var _used := false
var _t := 0.0
var _sprite: AnimatedSprite2D
var _sign: Label


func _ready() -> void:
	prompt = "떠돌이 상인과 거래"
	_sprite = AnimatedSprite2D.new()
	_sprite.sprite_frames = SpriteAtlas.sprite_frames("npc_merchant", {"idle": "doc_idle_anim"}, 6.0)
	_sprite.play("idle")
	_sprite.position = Vector2(0, -12)
	_sprite.modulate = Color(1.15, 1.0, 0.8)
	add_child(_sprite)
	var pack := Sprite2D.new()
	pack.texture = SpriteAtlas.texture("crate")
	pack.scale = Vector2(0.75, 0.75)
	pack.position = Vector2(12, -6)
	add_child(pack)
	var light := PointLight2D.new()
	light.texture = LightTex.radial()
	light.color = Color(1.0, 0.75, 0.4)
	light.energy = 0.9
	light.texture_scale = 0.4
	light.position = Vector2(0, -14)
	add_child(light)
	_sign = UiKit.label("상점", 8, UiKit.GOLD)
	_sign.position = Vector2(-10, -40)
	add_child(_sign)


func can_use() -> bool:
	return not _used and main != null and main.items != null and not main.items.shop.visible


func interact_by(_me: bool) -> void:
	if _used:
		return
	_used = true
	main.items.shop.closed.connect(_depart, CONNECT_ONE_SHOT)
	main.items.open_shop()


func _depart() -> void:
	if not is_instance_valid(main):
		return
	Fx.death_puff(main.fx_layer, global_position - Vector2(0, 8))
	Fx.text(main.fx_layer, global_position - Vector2(0, 30), "또 보세!", UiKit.GOLD, 8)
	queue_free()


func _process(delta: float) -> void:
	_t += delta
	_sign.position.y = -40 + sin(_t * 3.0) * 1.5
