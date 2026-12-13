class_name LevelCap
## 0.20.5 만렙 (사용자 요청 "어느 레벨부터는 능력치가 더 오르지 않게"): MAX 레벨이 되면
## - 경험치가 더 쌓이지 않고 레벨업 카드도 없다 (경험치 막대는 가득, "만렙" 표시)
## - 보물 상자는 카드 대신 아이템 하나 (칸이 가득이면 체력 회복) — 반지 상자·서약은 그대로
## - 판 도중 들어와 따라잡기도 MAX까지만
## 0.20.8: 40 → 50. 만렙이어도 무기가 덜 강해졌으면 경험치 막대가 계속 차고, 찰 때마다·보물 상자마다
## **무기 강화 카드**(무기 강화·갈래·진화·빈 칸 새 무기만, 패시브 없음)를 고른다. 무기가 다 강해지면 예전처럼 멈춤

const MAX := 50
const WEAPON_TITLE := "만렙 — 무기 강화"

## 만렙인데 아직 무기 카드가 남아 경험치 막대가 차는 중 (HUD가 읽음)
static var filling := false


static func reached(level: int) -> bool:
	return level >= MAX


## 막 만렙이 됐을 때 한 번
static func announce(m: Main) -> void:
	m.screen_fx.cutin("만렙! Lv %d — 이제 능력치는 더 오르지 않는다" % MAX, UiKit.GOLD, 1.2)


## 만렙에서 들어온 경험치: 무기 카드가 남았으면 막대를 채우고, 찰 때마다 무기 강화 카드 한 장
static func overflow_xp(m: Main, amount: float) -> void:
	filling = m.loadout.has_weapon_upgrade()
	var need := m.config.xp_to_next(m.level)
	if not filling:
		m.xp = 0.0
	else:
		m.xp += amount
		while m.xp >= need and m._bonus_cards < 3:
			m.xp -= need
			m._bonus_cards += 1
			m._bonus_title = WEAPON_TITLE
		m.xp = minf(m.xp, need)
	m.hud.set_xp(m.xp, need, m.level)
	if m._bonus_cards > 0 and not m.level_up.visible:
		m._open_level_up()


## 만렙에 연 보물 상자: 카드 대신 아이템 (가득이면 회복)
static func chest_reward(m: Main) -> void:
	var got: String = m.items.grant_random()
	if got == "":
		m.player.heal(m.player.max_hp() * 0.3)
	Fx.text(m.fx_layer, m.player.body_center() - Vector2(0, 22), ("만렙 — %s 획득" % ItemDefs.title(got)) if got != "" else "만렙 — 체력 회복", UiKit.GOLD)
