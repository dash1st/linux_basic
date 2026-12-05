class_name SkillDef
extends Resource
## 액티브 스킬 하나의 데이터. assets/data/skills/*.tres
## 칸 의미는 스킬마다 조금씩 다르다 — 각 스킬 스크립트 주석 참고.

@export var id: String = ""
@export var display_name: String = ""
## HUD 칸에 보일 짧은 이름 (2글자)
@export var short_name: String = ""
@export_multiline var description: String = ""
## 재사용 대기 (초). 궁극기는 0 (분노 게이지로 사용)
@export var cooldown: float = 6.0
@export var damage: float = 10.0
## 범위 반경 (px)
@export var radius: float = 20.0
## 지속 시간 (초)
@export var duration: float = 0.2
## 이동 속도 (px/s, 돌진 등)
@export var speed: float = 0.0
## 밀어내는 힘
@export var knockback: float = 150.0
## 적 기절 시간 (초)
@export var stun: float = 0.0
## 스킬별 추가 수치 (돌진: 벽꿍 피해 배율, 함성: 받는 피해 감소율)
@export var value: float = 0.0
