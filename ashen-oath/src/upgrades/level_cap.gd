class_name LevelCap
## 0.20.5 만렙 (사용자 요청 "어느 레벨부터는 능력치가 더 오르지 않게"): MAX 레벨이 되면
## - 경험치가 더 쌓이지 않고 레벨업 카드도 없다 (경험치 막대는 가득, "만렙" 표시)
## - 보물 상자는 카드 대신 아이템 하나 (칸이 가득이면 체력 회복) — 반지 상자·서약은 그대로
## - 판 도중 들어와 따라잡기도 MAX까지만

const MAX := 40


static func reached(level: int) -> bool:
	return level >= MAX


## 막 만렙이 됐을 때 한 번
static func announce(m: Main) -> void:
	m.screen_fx.cutin("만렙! Lv %d — 이제 능력치는 더 오르지 않는다" % MAX, UiKit.GOLD, 1.2)


## 만렙에 연 보물 상자: 카드 대신 아이템 (가득이면 회복)
static func chest_reward(m: Main) -> void:
	var got: String = m.items.grant_random()
	if got == "":
		m.player.heal(m.player.max_hp() * 0.3)
	Fx.text(m.fx_layer, m.player.body_center() - Vector2(0, 22), ("만렙 — %s 획득" % ItemDefs.title(got)) if got != "" else "만렙 — 체력 회복", UiKit.GOLD)
