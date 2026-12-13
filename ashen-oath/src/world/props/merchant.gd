class_name Merchant
extends Interactable
## 떠돌이 상인 (0.19 Phase 3): 2층부터 층마다 CHANCE 확률로 서 있다. 말 걸면 상점(ShopScreen).
## 0.20.5 (피드백 "층이 끝나고 나오던 상점이 사라졌다"): 맵이 넓어져 못 찾는 일이 많아, 2층부터 매 층 반드시
## 층 시작 자리 가까이에 서 있게 했다. 미니맵(초록 점)·화면 밖 화살표로도 보이고, 층에 들어오면 "상인이 와 있다" 알림.
## 협동: 누가 말 걸든 모두의 화면에서 상점이 열린다 (Interactions → CoopSync "it_used"로 모두에게).
## 상점이 닫히면 상인은 연기와 함께 떠난다 (한 층에 한 번).

const CHANCE := 1.0
## 층 시작 자리에서 이만큼 떨어진 곳에 선다
const NEAR_START := 64.0
const MIN_FLOOR := 2

var _used := false
var _t := 0.0
var _sprite: NpcSprite
var _sign: Label


func _ready() -> void:
	prompt = "떠돌이 상인과 거래"
	_sprite = NpcSprite.make("npc_trader")  # 0.20.2: NPC 시트의 봇짐 상인 (예전엔 의사 그림)
	_sprite.position = Vector2(0, 2)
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


## 아직 거래 전 (미니맵·화살표 표시용)
func waiting() -> bool:
	return not _used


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
