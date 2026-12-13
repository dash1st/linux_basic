class_name PassiveDef
extends Resource
## 패시브 데이터. assets/data/passives/*.tres

@export var id: String = ""
@export var display_name: String = ""
## {v}는 한 단계 수치로 바뀐다
@export var description: String = ""
@export var icon: String = "flask_red"
@export var max_level: int = 5
## PlayerStats.apply 이름: damage, cooldown, area, move, pickup, max_hp, amount, armor, rage, regen
@export var stat: String = "damage"
## 한 단계당 수치 (배율은 0.1 = 10%)
@export var per_level: float = 0.1
## 설명에 % 로 보여줄지
@export var percent: bool = true


func desc() -> String:
	var v := ""
	if percent:
		v = "%d%%" % roundi(per_level * 100.0)
	elif is_equal_approx(per_level, roundf(per_level)):
		v = str(roundi(per_level))
	else:
		v = str(snappedf(per_level, 0.01))
	return description.replace("{v}", v)


## 0.20.5: 층 결과 화면용 — lv단계까지 모은 효과 (예: "피해 +30%", "재사용 -16%", "최대 체력 +40")
const STAT_NAMES := {"damage": "피해", "cooldown": "재사용", "area": "범위", "move": "이동", "pickup": "줍는 거리",
	"max_hp": "최대 체력", "amount": "투사체", "armor": "방어", "rage": "분노", "heal": "받는 회복",
	"parry": "패링 시간", "crit": "치명타", "xp": "경험치"}


func total_text(lv: int) -> String:
	var v := per_level * lv
	var nm: String = STAT_NAMES.get(stat, stat)
	if stat == "parry":
		return "%s +%.2f초" % [nm, v]
	if percent:
		var sg := "-" if stat == "cooldown" else "+"
		return "%s %s%d%%" % [nm, sg, roundi(v * 100.0)]
	return "%s +%s" % [nm, str(roundi(v)) if is_equal_approx(v, roundf(v)) else str(snappedf(v, 0.01))]
