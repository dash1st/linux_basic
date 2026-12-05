class_name EnemyDef
extends Resource
## 적 한 종류의 데이터. assets/data/enemies/*.tres

@export var id: String = ""
@export var display_name: String = ""
## 0x72 스프라이트 접두사 (예: goblin → goblin_run_anim)
@export var sprite: String = "goblin"
@export var max_hp: float = 10.0
## 이동 속도 (px/s)
@export var speed: float = 45.0
## 접촉 피해
@export var damage: float = 5.0
## 떨어뜨리는 경험치
@export var xp: float = 1.0
## 충돌·피격 반경 (px)
@export var radius: float = 5.0
## 넉백 저항 (1 = 기본, 클수록 덜 밀림)
@export var mass: float = 1.0
## 등장 시작 시간 (초)
@export var appear_after: float = 0.0
## 등장 가중치
@export var weight: float = 1.0
