class_name OathTrial
extends Node
## 0.21.1 혼자서도 진짜 엔딩 (점검 13번: 진엔딩이 협동 전용이었다).
## 여섯 직업으로 모두 정복하면 (혼자든 협동이든 그 직업 기록에 정복이 있으면) "여섯 맹세"를 모은 것 → 그다음 혼자 판에서 6층 보스를 쓰러뜨리면
## 맹세의 자리(7층)로 가는 계단이 열린다. WAIT초 안에 내려가지 않으면 평소처럼 정복.
## 7층은 균형의 심판자. 혼자일 땐 안 통하는 모습에도 여섯 맹세의 메아리가 대신 쳐서 ECHO배로 들어간다 (Arbiter.echo).
## 이기면 엔딩 ENDING_TRIAL ("모은 여섯 맹세 — 진짜 끝").

const WAIT := 15.0
const ECHO := 0.6
## 혼자 7층 보스: [적 정의, 스크립트, 체력 배율] — 협동(2.0)보다 낮게
static var FINAL := [preload("res://assets/data/enemies/arbiter.tres"), Arbiter, 1.3]
## 테스트용: 0 이상이면 모은 맹세 수를 이 값으로
static var force_count := -1

var main: Main
var _t := WAIT
var _floor := 0


## 정복한 직업 수 (0~6)
static func count() -> int:
	if force_count >= 0:
		return force_count
	var n := 0
	for id in TitleScreen.HERO_ORDER:
		if GameState.record(id)["cleared"]:
			n += 1
	return n


static func unlocked() -> bool:
	return count() >= TitleScreen.HERO_ORDER.size()


## 결과 화면 한 줄: 혼자 정복했을 때 진행 상황 (다 모았으면 안내)
static func result_line(r: Dictionary) -> String:
	if not r.get("victory", false) or r.get("coop", false) or r.get("endless", false):
		return ""
	var n := count()
	if n >= TitleScreen.HERO_ORDER.size():
		return "여섯 맹세를 모았다 — 6층 보스 뒤 계단이 맹세의 자리로 이어진다"
	return "모은 맹세 %d/%d — 여섯 직업으로 모두 정복하면 맹세의 자리가 열린다" % [n, TitleScreen.HERO_ORDER.size()]


## 6층 보스를 쓰러뜨린 직후 main이 부른다. 7층 길을 열었으면 true (그러면 main은 바로 이기지 않는다)
static func offer(m: Main, spot: Vector2) -> bool:
	if m.coop != null or m.trial or m.endless or m.floor_num != m.config.final_floor or not unlocked():
		return false
	m.trial = true
	Arbiter.echo = true
	m.interactions.spawn_stairs.call_deferred(spot)
	Fx.text(m.fx_layer, spot - Vector2(0, 30), "맹세의 자리로 — %d초 안에 내려가지 않으면 정복" % int(WAIT), Color("ffe98a"))
	m.screen_fx.cutin("여섯 맹세가 길을 연다", Color("ffe98a"), 1.4)
	var o := OathTrial.new()
	o.main = m
	o._floor = m.floor_num
	m.add_child(o)
	return true


func _process(delta: float) -> void:
	if main == null or not is_instance_valid(main) or main.floor_num != _floor or main.won:
		queue_free()
		return
	_t -= delta
	if _t <= 0.0:
		# 내려가지 않았다 → 평소 정복 (7층 길은 닫힘)
		main.trial = false
		Arbiter.echo = false
		queue_free()
		main._win()
