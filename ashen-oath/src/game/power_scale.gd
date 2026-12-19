class_name PowerScale
## 0.23 전투력 연동 밸런스 (사용자 요청 "만렙이면 견습·맹세는 몬스터가 다가오지도 못한다 — 캐릭터 강함 대비로 맞춰야").
## 예전엔 적 체력이 난이도 × 층 × 시간으로만 정해져서, 만렙·진화 뒤엔 적이 화면에 들어오자마자 녹았다.
##
## 방식 (보정값 없이 스스로 맞춰지는 되먹임):
## - 초당 "들어온 적 체력"(새로 생긴 일반 적의 체력 합)과 초당 "넣은 피해"(넘친 피해 포함, 일반 적만)를 지수 평균으로 잰다
## - 넣은 피해 ÷ 들어온 체력 = 넘침 비율. 난이도마다 허용 넘침(TARGET)보다 크면 새 적의 체력 배율 mult를 천천히 올리고,
##   작아지면 천천히 내린다 (1 밑으로는 안 내려감 = 원래 밸런스보다 쉬워지지 않는다)
## - 레벨 15부터 서서히 켜져 35에 다 켜진다 (초반 밸런스는 그대로)
## - 피해도 조금 오른다 (체력 배율의 1/4) — 닿았을 때 아프게
## 보스: 등장 때 체력에 boss_mult()를 곱하고, 최소 싸움 시간(MIN_BOSS_TIME)보다 빨리 깎이면 넘친 피해를 크게 줄인다 (Boss.pace_scale)
## 협동: 방장만 잰다 (손님 피해도 방장 화면에서 hp가 깎이므로 함께 셈). 손님 화면은 적을 만들지 않는다.

## 난이도별 허용 넘침 (견습은 넉넉히 시원하게, 심연은 빡빡하게)
const TARGET := [5.0, 3.0, 2.0, 1.6, 1.35]
## 난이도별 체력 배율 상한
const CAP := [5.0, 7.0, 9.0, 11.0, 13.0]
## 난이도별 보스 최소 싸움 시간 (초, 만렙 기준 — 레벨 15 밑에선 0, 35에서 다) — 이보다 빨리 깎이면 넘친 피해가 줄어든다
const MIN_BOSS_TIME := [35.0, 50.0, 65.0, 80.0, 95.0]
const LEVEL_ON := 15
const LEVEL_FULL := 35
## 지수 평균 시간 상수 (초)
const TAU := 12.0

static var active := false
static var mult := 1.0
static var level := 1
static var _inflow := 0.0
static var _dealt := 0.0
static var _in_avg := 0.0
static var _out_avg := 0.0
static var _acc := 0.0


static func reset(is_host: bool) -> void:
	active = is_host
	mult = 1.0
	level = 1
	_inflow = 0.0
	_dealt = 0.0
	_in_avg = 0.0
	_out_avg = 0.0
	_acc = 0.0


## 레벨에 따른 켜짐 정도 0~1
static func blend() -> float:
	return clampf(float(level - LEVEL_ON) / float(LEVEL_FULL - LEVEL_ON), 0.0, 1.0)


## 실제로 곱하는 체력 배율 (상한이 레벨 따라 1 → CAP으로 열린다)
static func hp_mult() -> float:
	return mult if active else 1.0


static func dmg_mult() -> float:
	return 1.0 + (hp_mult() - 1.0) * 0.25


static func boss_mult() -> float:
	return 1.0 + (hp_mult() - 1.0) * 0.8


static func min_boss_time() -> float:
	return MIN_BOSS_TIME[clampi(Difficulty.active, 0, MIN_BOSS_TIME.size() - 1)] * blend()


## EnemyManager.spawn: 새 일반 적 체력 (배율 곱하기 전)
static func on_spawn(hp: float) -> void:
	if active:
		_inflow += hp


## Enemy.take_damage: 일반 적에게 들어간 피해 (넘친 만큼 포함)
static func on_hit(amount: float) -> void:
	if active:
		_dealt += amount


## Main이 매 물리 프레임. 1초마다 평균을 갱신하고 배율을 조금씩 옮긴다
static func tick(delta: float, lv: int) -> void:
	level = lv
	if not active:
		return
	_acc += delta
	if _acc < 1.0:
		return
	var a := 1.0 - exp(-_acc / TAU)
	_in_avg = lerpf(_in_avg, _inflow / _acc, a)
	_out_avg = lerpf(_out_avg, _dealt / _acc, a)
	_inflow = 0.0
	_dealt = 0.0
	_acc = 0.0
	if _in_avg < 1.0:
		return
	var d := clampi(Difficulty.active, 0, TARGET.size() - 1)
	# 들어온 체력은 배율 곱하기 전 값이므로, 실제 들어온 체력 = _in_avg * mult
	var ratio := _out_avg / (_in_avg * mult)
	var step := clampf(pow(ratio / TARGET[d], 0.15), 0.93, 1.06)
	mult = clampf(mult * step, 1.0, lerpf(1.0, CAP[d], blend()))
