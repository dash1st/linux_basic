class_name Elements
## 원소술사의 원소: 불(화상) → 얼음(둔화) → 번개(연쇄). 현재 원소는 Enemy.element.

const ORDER := ["fire", "ice", "lightning"]
const NAMES := {"fire": "불", "ice": "얼음", "lightning": "번개"}
const COLORS := {"fire": Color(2.0, 0.9, 0.4), "ice": Color(0.7, 1.3, 2.2), "lightning": Color(1.8, 1.8, 0.8)}


static func color(e: String) -> Color:
	return COLORS.get(e, Color(1.6, 1.4, 1.0))


static func next(e: String) -> String:
	var i := ORDER.find(e)
	return ORDER[(i + 1) % ORDER.size()]
