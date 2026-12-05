class_name PassiveDef
extends Resource
## 패시브 데이터. assets/data/passives/*.tres

@export var id: String = ""
@export var display_name: String = ""
## {v}는 한 단계 수치로 바뀐다
@export var description: String = ""
@export var icon: String = "flask_red"
@export var max_level: int = 5
## PlayerStats.apply 이름: damage, cooldown, area, move, pickup, max_hp, amount
@export var stat: String = "damage"
## 한 단계당 수치 (배율은 0.1 = 10%)
@export var per_level: float = 0.1
## 설명에 % 로 보여줄지
@export var percent: bool = true


func desc() -> String:
	var v := ("%d%%" % roundi(per_level * 100.0)) if percent else str(roundi(per_level))
	return description.replace("{v}", v)
