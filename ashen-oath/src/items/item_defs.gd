class_name ItemDefs
## 0.19 Phase 3: 떠돌이 상인이 파는 물건 (잿불로 산다). 아이템 칸(ItemBag)에 넣어 F로 쓴다.
## 주문서(scroll)는 쓰면 화면이 잠깐 멈추고 가운데에 큰 컷인(ScrollCutin)이 나온 뒤 발동한다.

## id → [이름, 가격, 설명, 색, 주문서인가]
const LIST := {
	"potion": ["기력 물약", 15, "체력 50% 회복\n분노 +30%", Color("ff5a6a"), false],
	"bomb": ["폭탄", 20, "앞으로 던지면 1초 뒤\n큰 폭발 + 화상", Color("ffb347"), false],
	"mine": ["지뢰", 20, "발밑에 설치 (3개까지)\n적이 밟으면 폭발", Color("c8c070"), false],
	"s_shield": ["방패 주문서", 35, "나와 곁의 동료\n8초 받는 피해 -60%", Color("8fd8ff"), true],
	"s_spirit": ["정령 소환", 45, "정령 둘이 15초 동안\n곁을 돌며 적을 쏨", Color("b8ff9a"), true],
	"s_fire": ["화염 주문서", 45, "둘레에 불기둥 8개\n큰 피해 + 화상", Color("ff6a3d"), true],
	"s_water": ["수룡 주문서", 50, "바라보는 쪽을 물의 용이\n휩쓸어 밀어내고 느리게", Color("4fb8ff"), true],
	"s_wind": ["바람 주문서", 40, "둘레 적을 앞쪽 한 점으로\n빨아들임 (용암·통 쪽으로!)", Color("d8f0e0"), true],
	"s_time": ["타임 스톱", 70, "5초 동안 모든 적·투사체 정지\n(협동: 모두의 화면)", Color("d0a0ff"), true],
}
const ORDER := ["potion", "bomb", "mine", "s_shield", "s_spirit", "s_fire", "s_water", "s_wind", "s_time"]
## 들고 다닐 수 있는 수: 기력 물약 5개, 나머지 3개 (사용자 요청)
const STACK := 3
const STACK_POTION := 5


static func stack(id: String) -> int:
	return STACK_POTION if id == "potion" else STACK


static func title(id: String) -> String:
	return LIST[id][0]


static func price(id: String) -> int:
	return LIST[id][1]


static func color(id: String) -> Color:
	return LIST[id][3]


static func is_scroll(id: String) -> bool:
	return LIST[id][4]


## 아이콘 그리기 (HUD 칸·상점 카드 공용). r = 그릴 사각형
static func draw_icon(ci: CanvasItem, id: String, r: Rect2) -> void:
	var c := r.get_center()
	var s := minf(r.size.x, r.size.y)
	var col := color(id)
	match id:
		"potion":
			ci.draw_texture_rect(SpriteAtlas.texture("flask_big_red"), Rect2(c - Vector2(s, s) * 0.4, Vector2(s, s) * 0.8), false)
		"bomb":
			ci.draw_circle(c + Vector2(0, s * 0.08), s * 0.3, Color(0.12, 0.12, 0.16))
			ci.draw_circle(c + Vector2(-s * 0.1, -s * 0.02), s * 0.08, Color(0.5, 0.5, 0.6))
			ci.draw_line(c + Vector2(s * 0.12, -s * 0.18), c + Vector2(s * 0.28, -s * 0.36), Color(0.7, 0.55, 0.3), 1.5)
			ci.draw_circle(c + Vector2(s * 0.3, -s * 0.38), s * 0.07, col)
		"mine":
			ci.draw_rect(Rect2(c + Vector2(-s * 0.36, 0), Vector2(s * 0.72, s * 0.2)), Color(0.35, 0.33, 0.28))
			ci.draw_circle(c + Vector2(0, -s * 0.02), s * 0.2, Color(0.5, 0.47, 0.38))
			ci.draw_circle(c + Vector2(0, -s * 0.1), s * 0.07, Color(1.0, 0.3, 0.2))
		_:  # 주문서: 두루마리 + 봉인 색
			var w := s * 0.62
			var h := s * 0.74
			ci.draw_rect(Rect2(c - Vector2(w, h) / 2.0, Vector2(w, h)), Color(0.86, 0.78, 0.6))
			ci.draw_rect(Rect2(c + Vector2(-w / 2.0 - 1, -h / 2.0 - 2), Vector2(w + 2, 3)), Color(0.6, 0.5, 0.35))
			ci.draw_rect(Rect2(c + Vector2(-w / 2.0 - 1, h / 2.0 - 1), Vector2(w + 2, 3)), Color(0.6, 0.5, 0.35))
			for k in 3:
				ci.draw_line(c + Vector2(-w * 0.32, -h * 0.25 + k * h * 0.17), c + Vector2(w * 0.32, -h * 0.25 + k * h * 0.17), Color(0.45, 0.38, 0.3), 1.0)
			ci.draw_circle(c + Vector2(0, h * 0.24), s * 0.12, col)
