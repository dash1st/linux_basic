class_name HeroDef
extends Resource
## 직업 하나의 데이터. assets/data/heroes/*.tres
## 스킬은 skill_defs[i](수치) + skill_scripts[i](동작) 짝으로, 0 = Q, 1 = E, 2 = R(궁극기).

@export var id: String = ""
@export var display_name: String = ""
@export_multiline var description: String = ""
## 0x72 그림 접두사 (knight_m, wizzard_m ...)
@export var sprite: String = "knight_m"
## 다른 모습 (0x72 시트의 여성·다른 종족 그림). 타이틀에서 초상화를 누르거나 T로 바꾼다. 빈 값 = 하나뿐
@export var alt_sprite: String = ""
## 직업 색 (타이틀 카드·궁극기 비네트)
@export var color: Color = Color("ffd36b")

@export_group("Stats")
@export var max_hp: float = 100.0
## 최고 이동 속도 (px/s)
@export var max_speed: float = 90.0
## 시작 무기 id (Registry.WEAPONS)
@export var start_weapon: String = "shield_bash"
## 패링 판정 시간 (초)
@export var parry_window: float = 0.2

@export_group("Dodge")
## 회피: 속도(px/s)·시간·무적·재충전(초)·충전 수. spin이면 한 바퀴 구르기, 아니면 점멸(잔상만)
@export var dodge_name: String = "구르기"
@export var roll_speed: float = 230.0
@export var roll_time: float = 0.28
@export var roll_iframes: float = 0.3
@export var roll_cooldown: float = 1.2
@export var roll_charges: int = 1
@export var roll_spin: bool = true
## 받는 피해 배율 (0.19.5: 방패기사 0.85 — 앞에서 버티는 직업)
@export var damage_taken: float = 1.0

@export_group("Skills")
@export var skill_defs: Array = []
@export var skill_scripts: Array = []


## 다른 모습을 입힌 복사본 (alt = false거나 다른 모습이 없으면 그대로)
func skinned(alt: bool) -> HeroDef:
	if not alt or alt_sprite == "":
		return self
	var h := duplicate() as HeroDef
	h.sprite = alt_sprite
	return h
