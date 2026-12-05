class_name GameState
## 판과 판 사이에 이어지는 선택 (타이틀에서 고른 직업 등).

static var hero_id := "knight"


static func hero() -> HeroDef:
	return Registry.hero(hero_id)
