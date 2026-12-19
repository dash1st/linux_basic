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
## 이 층부터 나온다 (1 = 처음부터)
@export var min_floor: int = 1
## 이 난이도부터 나오는 적 (Difficulty: 0 견습 1 맹세 2 악몽 3 지옥 4 심연)
@export var min_difficulty: int = 0
## 그림 색 (석상은 회색 등)
@export var tint: Color = Color.WHITE
## 공격 예고 시간 (초) — 이 동안 붉게 빛나며 멈춘다. 패링·구르기 타이밍
@export var windup: float = 0.35
## 공격 후 다음 공격까지 (초)
@export var attack_cooldown: float = 0.9

@export_group("Ranged")
## 원거리 적: 거리를 두고 투사체를 쏜다 (패링하면 반사)
@export var ranged: bool = false
## 이 거리를 유지하려 한다 (px)
@export var keep_distance: float = 100.0
## 이 거리 안이면 공격 예고 시작 (px)
@export var attack_range: float = 150.0
@export var projectile_speed: float = 110.0
## 쏘는 방식: aimed 한 발 / spread 부채꼴 / burst 연사 / ring 사방 / lob 포물선 폭탄(바닥 예고) / homing 유도
@export var pattern: String = "aimed"
## spread·burst·ring 발 수
@export var shots: int = 1
## spread 한 발 사이 각도
@export var spread_deg: float = 15.0
## 투사체 모양 (EnemyProjectile.kind): "" 마법구 / arrow / bomb / hex / homing
@export var proj_kind: String = ""

## true면 움직이지도 공격하지도 않는다 (알, 성물함)
@export var stationary: bool = false
## 지형지물 (0.19): "barrel" 폭발 통 / "pillar" 금 간 기둥 — 움직이지 않고, 자동 조준에 안 잡히고, 경험치·처치가 없다
@export var prop: String = ""
## 떠다니는 적: 낭떠러지에 떨어지지 않는다
@export var hover: bool = false
## 0.20.13 들고 다니는 것 그림: "sack" = 보물 자루 (보물 고블린)
@export var carry: String = ""
## 0.23 특수기 (EnemySpecials): dash / leap / blink / shield / enrage / burst / howl / heal / snare
@export var special: String = ""

@export_group("Egg")
## > 0이면 알: 움직이지 않고 공격하지 않으며, 이 시간 뒤 hatch_into를 hatch_count마리 낳고 사라진다
@export var hatch_time: float = 0.0
@export var hatch_count: int = 0
@export var hatch_into: EnemyDef

@export_group("Forest")
## 죽으면 이 적으로 split_count마리 갈라진다 (큰 버섯 → 버섯 → 꼬마 버섯, 거대 민달팽이 → 새끼)
@export var split_into: EnemyDef
@export var split_count: int = 0
## 웨이브에서 나올 때 이 적을 pack_count마리 데리고 온다 (놀 감독관)
@export var pack_into: EnemyDef
@export var pack_count: int = 0
## 주변 효과: "haste" = AURA_EVERY초마다 둘레 AURA_RADIUS 안 적을 빠르고 아프게 (놀 주술사)
@export var aura: String = ""
