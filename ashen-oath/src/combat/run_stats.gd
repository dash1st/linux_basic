class_name RunStats
## 판 통계 (0.19): 무엇으로 얼마나 때렸나, 받은 피해·회복. 층이 끝날 때와 판이 끝날 때 StageStatsScreen이 보여 준다.
## 공격하는 쪽이 take_damage 바로 앞에서 src를 정한다 (무기 id / "skill" / "ring" / "trap" / "combo" / "terrain").
## 정하지 않은 피해(화상·연쇄 등)는 "other". 내 화면에서 내가 넣은 피해만 센다 (동료 피해는 동료 화면이 셈).

static var src := ""
## 출처 → 피해 / 처치 (판 전체)
static var dmg := {}
static var kills := {}
static var taken := 0.0
static var healed := 0.0
static var _floor := {}


static func reset() -> void:
	src = ""
	dmg = {}
	kills = {}
	taken = 0.0
	healed = 0.0
	_floor = {}
	begin_floor(0, 0)


## 층 시작: 이 층 몫을 따로 셀 수 있게 지금 값을 기억
static func begin_floor(parries: int, kill_count: int = 0) -> void:
	_floor = {"kills_total": kill_count, "dmg": dmg.duplicate(), "kills": kills.duplicate(), "taken": taken, "healed": healed, "parries": parries}


## Enemy.take_damage가 부름. 한 번 세면 출처를 비운다 (다음 피해는 다음 공격이 다시 정함)
static func dealt(amount: float, killed: bool) -> void:
	var k := src if src != "" else "other"
	src = ""
	if amount <= 0.0:
		return
	dmg[k] = float(dmg.get(k, 0.0)) + amount
	if killed:
		kills[k] = int(kills.get(k, 0)) + 1


## 판 전체(floor_only = false) 또는 이번 층 몫: {dmg: {출처: 피해}, kills: {출처: 수}, taken, healed, parries}
static func snapshot(floor_only: bool, parries: int, kill_count: int = 0) -> Dictionary:
	if not floor_only or _floor.is_empty():
		return {"dmg": dmg.duplicate(), "kills": kills.duplicate(), "taken": taken, "healed": healed, "parries": parries, "kills_total": kill_count}
	var d := {}
	for k in dmg:
		var v := float(dmg[k]) - float(_floor["dmg"].get(k, 0.0))
		if v > 0.5:
			d[k] = v
	var kl := {}
	for k in kills:
		var v := int(kills[k]) - int(_floor["kills"].get(k, 0))
		if v > 0:
			kl[k] = v
	return {"dmg": d, "kills": kl, "taken": taken - float(_floor["taken"]), "healed": healed - float(_floor["healed"]),
		"parries": parries - int(_floor["parries"]), "kills_total": kill_count - int(_floor.get("kills_total", 0))}
