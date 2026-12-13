class_name CoopCombo
## 협동 콤보 (0.18 Phase 2): 동료가 남긴 표식이 있는 적을 내가 맞히면 직업 조합마다 다른 콤보가 터진다.
## - 표식: 직업 계열마다 하나 — 방패기사 "충격", 원소술사 "화염"(불·번개)/"냉기"(얼음), 그림자 "그림자", 성직자 "축성".
##   직접 공격(원본 공격 또는 손님이 보낸 공격)을 맞히면 그 적에 MARK_TIME초 붙는다. 화상 같은 지속 피해는 표식을 안 남긴다.
## - 판정은 방장(판을 계산하는 쪽) 화면에서만. 같은 적은 COOLDOWN초 안에 다시 안 터진다. 같은 직업끼리는 콤보 없음.
## - 터지면 "combo" [번호, 위치, 맞은 수]를 손님에게 보내 두 화면 모두 같은 컷인·연출·소리. 일식은 잿불을 둘 다 받는다.
## 혼자 하는 판에서는 아무것도 안 한다.

const MARK_TIME := 4.0
const COOLDOWN := 3.0

## 표식 → 그 표식을 남기는 계열
const MARK_TYPE := {"impact": "physical", "fire": "magic", "ice": "magic", "shadow": "shadow", "holy": "holy"}

## [표식, 때린 계열] → 콤보 번호.  6가지 직업 조합 모두 콤보가 있다 (원소술사+방패기사는 불/얼음 두 가지)
const TABLE := {
	"ice:physical": 0, "fire:physical": 1, "impact:magic": 0,
	"holy:shadow": 2, "shadow:holy": 2,
	"holy:magic": 3, "fire:holy": 3, "ice:holy": 3,
	"impact:holy": 4, "holy:physical": 4,
	"shadow:magic": 5, "fire:shadow": 5, "ice:shadow": 5,
	"impact:shadow": 6, "shadow:physical": 6,
}
## 번호 → [이름, 색, 반경, 피해(층 체력 배율을 곱함)]
const COMBOS := [
	["산산조각", Color("9fe8ff"), 48.0, 34.0],
	["열폭풍", Color("ff8a3d"), 56.0, 28.0],
	["일식", Color("c9a8ff"), 60.0, 12.0],
	["정화의 불꽃", Color("ffe38a"), 52.0, 22.0],
	["심판의 망치", Color("fff3c4"), 50.0, 24.0],
	["저주의 폭발", Color("b06bff"), 54.0, 26.0],
	["그림자 강타", Color("8fa0ff"), 30.0, 46.0],
]

## Main (협동 판에서 Main._setup_coop이 넣음, 아니면 null)
static var main: Node
## 이번 판에 터진 콤보 수 (테스트·기록용)
static var count := 0


## 적이 직접 공격을 맞음 (방장 화면, Enemy.take_damage가 부름). src_hero: 때린 사람 직업 id, elem: 원소술사의 원소
static func on_hit(e: Enemy, src_hero: String, elem: String) -> void:
	if main == null or not is_instance_valid(main):
		return
	var ty := Affinity.type_of(src_hero)
	var now := Time.get_ticks_msec()
	if now >= e.combo_ready:
		for mark: String in e.marks:
			if int(e.marks[mark]) < now or MARK_TYPE[mark] == ty:
				continue
			var key := "%s:%s" % [mark, ty]
			if TABLE.has(key):
				e.marks.erase(mark)
				e.combo_ready = now + int(COOLDOWN * 1000.0)
				trigger(TABLE[key], e.body_center(), e)
				break
	if e.dead:
		return
	e.marks[_mark_of(ty, elem)] = now + int(MARK_TIME * 1000.0)


static func _mark_of(ty: String, elem: String) -> String:
	match ty:
		"physical":
			return "impact"
		"magic":
			return "ice" if elem == "ice" else "fire"
		"shadow":
			return "shadow"
	return "holy"


## 방장: 콤보 효과 적용 + 연출 + 손님에게 알림
static func trigger(idx: int, pos: Vector2, target: Enemy = null) -> void:
	var m: Main = main
	var c: Array = COMBOS[idx]
	var dmg: float = c[3] * maxf(m.enemies.hp_mult, 1.0)
	var hit := 0
	for e: Enemy in m.enemies.in_radius(pos, c[2]):
		if e.dead:
			continue
		hit += 1
		var d := dmg * (2.0 if e == target and idx in [0, 6] else 1.0)
		match idx:
			1:  # 열폭풍: 불길
				e.burn_t = maxf(e.burn_t, 2.5)
			2:  # 일식: 받는 피해 증가
				e.vuln_t = maxf(e.vuln_t, 5.0)
			4:  # 심판의 망치: 기절
				if not e.is_boss_unit():
					e.stun(1.2)
			5:  # 저주의 폭발: 둔화
				e.slow_t = maxf(e.slow_t, 2.5)
			6:  # 그림자 강타: 대상 기절
				if e == target and not e.is_boss_unit():
					e.stun(0.8)
		RunStats.src = "combo"
		e.take_damage(d, e.global_position - pos, 60.0, idx == 6, false)
	if idx == 3:  # 정화의 불꽃: 둘 다 회복
		m.player.heal(8.0)
		m.heal_partner(8.0, -1.0, true)
	if idx == 2:  # 일식: 맞은 적 수만큼 잿불 (둘 다)
		m.combo_embers += hit
	Net.inst.send(0, "combo", [idx, pos, hit])
	show(idx, pos, hit)


## 두 화면 공통 연출 (손님은 CoopSync가 "combo"를 받아 부름)
static func show(idx: int, pos: Vector2, hit: int) -> void:
	var m: Main = main
	if m == null or not is_instance_valid(m):
		return
	count += 1
	var c: Array = COMBOS[idx]
	var col: Color = c[1]
	Fx.ring(m.fx_layer, pos, c[2], Color(col.r * 2.0, col.g * 2.0, col.b * 2.0), 0.35)
	Fx.ring(m.fx_layer, pos, c[2] * 0.55, Color(2.2, 2.2, 2.2), 0.25)
	Fx.text(m.fx_layer, pos - Vector2(0, 26), "%s!" % c[0], col, 12)
	m.screen_fx.cutin("협동 · %s" % c[0], col, 0.5)
	m.camera.shake(3.0)
	Sfx.play("combo")
