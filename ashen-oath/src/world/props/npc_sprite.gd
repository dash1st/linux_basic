class_name NpcSprite
extends Sprite2D
## NPC 시트 한 칸 (움직이는 그림이 없음) → 숨 쉬듯 위아래로 살짝 늘었다 줄었다. 발이 원점.

var _t := 0.0


static func make(name: String) -> NpcSprite:
	var s := NpcSprite.new()
	s.texture = SpriteAtlas.texture(name + "_f0")
	s.centered = false
	s.offset = Vector2(-s.texture.get_width() / 2.0, -s.texture.get_height())
	s._t = randf() * TAU
	return s


func _process(delta: float) -> void:
	_t += delta
	scale = Vector2(1.0 - sin(_t * 2.6) * 0.02, 1.0 + sin(_t * 2.6) * 0.035)
