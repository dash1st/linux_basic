class_name Story
## 0.21 이야기 (design/story.md). 인트로·층 이야기·보스 한 마디·엔딩 글과 "본 적 있나" 기록.
## 그림 장면 이름은 StoryArt.draw_scene이 그린다.

## 인트로 4장 [장면, 글]
const INTRO := [
	["fall", "300년 전, 하늘에서 꺼지지 않는 불씨가 떨어졌다.\n닿는 것은 모두 재가 되었다. 사람들은 그것을 잿불이라 불렀다."],
	["seal", "맹세의 기사단은 잿불을 땅 밑 깊이 묻고 여섯 겹 봉인으로 덮었다.\n\"혼자서는 지키지 못한다 — 함께 맹세한다.\""],
	["rise", "300년이 지나 봉인이 하나씩 풀렸다.\n던전이 땅을 찢고 솟아오르고, 하늘에서 잿빛 눈이 내린다."],
	["gate", "기사단은 사라졌다. 맹세만 남았다.\n맹세를 다시 잇는 자만이 아래로 내려갈 수 있다."],
]

## 층 이야기 [봉인 이름, 들어설 때 글, 보스 한 마디]  (7 = 협동 심판자, 8~ 무한)
const FLOORS := {
	1: ["실의 봉인", "첫째 봉인. 기사단은 실로 문을 꿰매었다.\n실이 검게 탔다.", "실을 끊는 자는 실에 감긴다"],
	2: ["돌의 봉인", "둘째 봉인. 돌은 명령을 잊지 않는다.\n명령이 바뀌었을 뿐.", "…… (룬이 붉게 울린다)"],
	3: ["혼의 봉인", "셋째 봉인. 영원히 지키겠다던 자가\n영원히 남았다.", "300년을 지켰다. 이제 내가 열 차례다"],
	4: ["맹세의 봉인", "넷째 봉인. 맹세를 처음 깬 자가\n여기 있다.", "맹세는 무겁다. 그래서 내려놓았다"],
	5: ["생명의 봉인", "다섯째 봉인. 사람들이 살던 곳이다.\n지금도 살아 있다 — 다른 모습으로.", "우리는… 하나가… 되었다…"],
	6: ["불의 봉인", "마지막 봉인. 처음 맹세한 자의 갑옷이\n불타고 있다.", "맹세란 재가 되기 전의 약속일 뿐"],
	7: ["맹세의 자리", "봉인 아래, 맹세가 기다린다.\n함께 맹세한 자들인가?", "하나의 힘으로는 나를 깨지 못한다"],
}
const DEEP := ["끝없는 아래", "봉인 아래에도 아래가 있었다.", "……"]

## 층 문양 색 (카드 테두리·보스 그림자 빛)
const FLOOR_COLORS := {
	1: Color("b9a6ff"), 2: Color("ff7a4a"), 3: Color("7ae0ff"), 4: Color("e0c060"),
	5: Color("9adf5a"), 6: Color("ff5a2a"), 7: Color("ffffff"),
}

## 보스 그림 (스프라이트 이름) — 층 이야기 카드에 그림자로
const BOSS_SPRITES := {
	1: "spider_queen", 2: "forest_golem", 3: "lich_boss", 4: "dj_caped_knight",
	5: "forest_troll", 6: "big_demon", 7: "forest_guardian",
}

## 엔딩 [장면, 글]
const ENDING_SOLO := [
	["end_ember", "잿빛 군주가 무너지자, 잿불은 손바닥만 한 불씨로 줄어들었다.\n뜨겁지 않았다. 처음으로."],
	["end_dawn", "던전이 천천히 땅속으로 가라앉는다.\n잿빛 눈이 그치고, 300년 만에 새벽이 왔다."],
	["end_heroes", ""],  # 글은 직업 한 줄 (EPILOGUE)
]
const ENDING_COOP := [
	["end_ember", "균형의 심판자가 무릎을 꿇었다.\n\"혼자서는 지키지 못한다 — 함께 맹세한다.\" 첫 맹세가 이루어졌다."],
	["end_dawn", "불씨는 나뉘어 하나씩 꺼졌다.\n재가 내리던 하늘에서, 이제 빛이 내린다."],
	["end_heroes", "함께한 맹세 — 진짜 끝"],
]

## 0.21.1 혼자 맹세의 시련으로 심판자를 이겼을 때 (OathTrial)
const ENDING_TRIAL := [
	["end_ember", "균형의 심판자가 무릎을 꿇었다.\n혼자 내려왔지만 혼자가 아니었다 — 여섯 맹세가 함께 쳤다."],
	["end_dawn", "불씨는 여섯으로 나뉘어 하나씩 꺼졌다.\n재가 내리던 하늘에서, 이제 빛이 내린다."],
	["end_heroes", "모은 여섯 맹세 — 진짜 끝"],
]

## 0.21.1 영웅 사연 (design/story.md 3절) — 도감 "영웅 · 사연" 칸 (점검 14번: 사연이 게임 안에 안 보였다)
const BACKSTORY := {
	"knight": "맹세의 기사단 마지막 후예. 녹슨 방패 하나와 \"끝까지 막는다\"는 집안의 맹세만 남았다.",
	"elementalist": "잿불을 연구하다 탑에서 쫓겨난 마법사. 불을 끄려면 불을 알아야 한다.",
	"shadow": "기사단이 버린 첩자 가문의 후손. 맹세 대신 계약으로 움직이지만, 이번 계약은 스스로 맺었다.",
	"cleric": "봉인을 지켜 온 잿빛 수도원의 마지막 사제. 빛의 요정과의 오래된 약속을 이어받았다.",
	"ranger": "고향 숲이 하룻밤 새 재가 되었다. 숲을 태운 것을 끝까지 쫓는다.",
	"alchemist": "지하 광산의 동족이 잿불에 삼켜졌다. 잿불로 현자의 돌을 만들 수 있다는 소문도… 반쯤은 믿는다.",
}

## 0.21.1 도감 보스 칸 → 층 이야기 번호 (봉인 이름·한 마디를 보여 줌, 점검 15번)
const BOSS_FLOOR := {
	"spider_queen": 1, "stone_golem": 2, "lich": 3, "fallen_knight": 4, "plague_giant": 5, "ashen_lord": 6, "arbiter": 7,
}

## 직업마다 엔딩 마지막 한 줄
const EPILOGUE := {
	"knight": "방패기사는 불씨를 방패 뒤에 품었다. 집안의 맹세는 끝나지 않는다 — 이제 그가 봉인이다.",
	"elementalist": "원소술사는 불씨를 오래 들여다보았다. 불을 끄는 법을 알았다. 다시 켜는 법도.",
	"shadow": "그림자 사냥꾼은 보수를 받지 않았다. 스스로 맺은 계약은, 처음으로 끝까지 지켜졌다.",
	"cleric": "성직자는 요정과 함께 수도원의 종을 울렸다. 300년 만에 맑은 소리였다.",
	"ranger": "엘프 레인저는 재 속에서 새싹 하나를 찾았다. 숲은 다시 자랄 것이다.",
	"alchemist": "드워프 연금술사는 불씨를 병에 담았다. 현자의 돌은 못 만들었지만 — 동족의 무덤에 불을 밝혔다.",
}

const DEFEAT_LINE := "맹세는 재가 되지 않는다. 맹세의 화로가 남은 잿불을 거둔다."

## 테스트·짧은 화면용: 기록을 안 남김
static var no_save := false


## 함께 맹세한 판인가 (협동, 또는 혼자 맹세의 시련) — 7층 이야기·진엔딩
static func together(m: Main) -> bool:
	return m.coop != null or m.trial


## 층 이야기 번호: 1~6, 협동(또는 맹세의 시련) 7층 = 7, 그 밖(무한) = 0
static func floor_key(n: int, coop: bool) -> int:
	if n >= 1 and n <= 6:
		return n
	if n == 7 and coop:
		return 7
	return 0


static func floor_info(key: int) -> Array:
	return FLOORS.get(key, DEEP)


static func floor_color(key: int) -> Color:
	return FLOOR_COLORS.get(key, Color("c9b98a"))


## 무한 층은 처음 보스부터 다시 돌아오므로 그 보스 그림
static func boss_sprite(n: int, coop: bool) -> String:
	var k := floor_key(n, coop)
	if k == 0:
		k = ((n - 1 - (1 if coop else 0)) % 6) + 1
	return BOSS_SPRITES[k]


## 본 적 있나 (기록 파일 [story])
static func seen(key: String) -> bool:
	var cfg := ConfigFile.new()
	cfg.load(GameState.records_path)
	return bool(cfg.get_value("story", key, false))


static func mark(key: String) -> void:
	if no_save:
		return
	var cfg := ConfigFile.new()
	cfg.load(GameState.records_path)
	cfg.set_value("story", key, true)
	cfg.save(GameState.records_path)
