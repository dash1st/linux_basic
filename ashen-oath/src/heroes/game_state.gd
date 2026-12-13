class_name GameState
## 판과 판 사이에 이어지는 것: 타이틀에서 고른 직업, 직업별 최고 기록 (user://records.cfg).

static var hero_id := "knight"
## 테스트는 다른 파일을 쓴다 (실제 기록을 건드리지 않게)
static var records_path := "user://records.cfg"


static func hero() -> HeroDef:
	return Registry.hero(hero_id).skinned(alt_skin(hero_id))


## 직업마다 고른 모습 (기록 파일 [skin])
static func alt_skin(id: String) -> bool:
	var cfg := ConfigFile.new()
	cfg.load(records_path)
	return bool(cfg.get_value("skin", id, false))


static func set_alt_skin(id: String, alt: bool) -> void:
	var cfg := ConfigFile.new()
	cfg.load(records_path)
	cfg.set_value("skin", id, alt)
	cfg.save(records_path)


## 협동에 보내는 직업 글자: "knight" 또는 다른 모습이면 "knight/alt" (중계 서버는 글자만 저장)
static func net_hero() -> String:
	return hero_id + ("/alt" if alt_skin(hero_id) and Registry.hero(hero_id).alt_sprite != "" else "") + "@%d" % Difficulty.selected()


## 협동 직업 글자 → 직업 (모습까지)
static func hero_from_net(s: String) -> HeroDef:
	var parts := Difficulty.strip_net(s).split("/")
	return Registry.hero(parts[0]).skinned(parts.size() > 1 and parts[1] == "alt")


## 직업 하나의 기록: best_floor, cleared(bool), best_time(초, 가장 깊이 간 판 기준), runs, wins
static func record(id: String) -> Dictionary:
	var cfg := ConfigFile.new()
	cfg.load(records_path)
	return {
		"best_floor": cfg.get_value(id, "best_floor", 0),
		"cleared": cfg.get_value(id, "cleared", false),
		"best_time": cfg.get_value(id, "best_time", 0.0),
		"runs": cfg.get_value(id, "runs", 0),
		"wins": cfg.get_value(id, "wins", 0),
	}


## 판 결과(Main._result)를 기록한다. 최고 기록을 넘었으면 true
## 순서: 깊이 간 층 > 정복 여부 > (정복이면 짧은 시간, 아니면 오래 버틴 시간)
## count_run = false면 판 수·정복 수는 세지 않는다 (무한 모드에서 쓰러진 것 = 이미 센 판)
## count_win: 이긴 판 수를 셀지 (0.20.8: 잿불 부활 뒤 이기면 판 수는 안 세고 이긴 수만). -1 = count_run과 같게
static func submit(id: String, r: Dictionary, count_run: bool = true, count_win: int = -1) -> bool:
	var cfg := ConfigFile.new()
	cfg.load(records_path)
	var old := record(id)
	var fl: int = r.get("floor", 1)
	var won: bool = r.get("victory", false)
	var t: float = r.get("time", 0.0)
	var better := false
	if old["runs"] == 0 or fl > old["best_floor"]:
		better = true
	elif fl == old["best_floor"]:
		if won and not old["cleared"]:
			better = true
		elif won == old["cleared"]:
			better = t < old["best_time"] if won else t > old["best_time"]
	if count_run:
		cfg.set_value(id, "runs", old["runs"] + 1)
	if (count_run if count_win < 0 else count_win == 1) and won:
		cfg.set_value(id, "wins", old["wins"] + 1)
	if better:
		cfg.set_value(id, "best_floor", fl)
		cfg.set_value(id, "cleared", won)
		cfg.set_value(id, "best_time", t)
	cfg.save(records_path)
	return better


## 타이틀 카드용 한 줄 ("기록 없음" / "최고 2층 · 12:34" / "정복 3회 · 최단 15:20")
static func record_text(id: String) -> String:
	var r := record(id)
	if r["runs"] == 0:
		return "기록 없음"
	var t: float = r["best_time"]
	var ts := "%d:%02d" % [int(t) / 60, int(t) % 60]
	if r["cleared"]:
		if r["best_floor"] > (load("res://assets/data/game_config.tres") as GameConfig).final_floor:
			return "정복 %d회 · 최고 %d층" % [r["wins"], r["best_floor"]]
		return "정복 %d회 · 최단 %s" % [r["wins"], ts]
	return "최고 %d층 · %s" % [r["best_floor"], ts]
