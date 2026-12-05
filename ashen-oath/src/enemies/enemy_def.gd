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
## 공격 피해 (가까이 붙으면 예고 동작 뒤 공격)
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
## 공격 예고 시간 (초) — 이 동안 붉게 빛나며 멈춘다. 패링·구르기 타이밍
@export var windup: float = 0.35
## 공격 후 다음 공격까지 (초)
@export var attack_cooldown: float = 0.9
