class_name GameConfig
extends Resource
## 게임 수치는 코드가 아니라 데이터에 둔다. 기본값은 assets/data/game_config.tres.

@export_group("Player")
## 직업마다 다른 값(체력·속도·그림·시작 무기·구르기·패링 판정)은 HeroDef (assets/data/heroes/*.tres)
## 입력 시 가속 (px/s²)
@export var player_accel: float = 900.0
## 입력 없을 때 감속 (px/s²)
@export var player_friction: float = 1200.0
## 충돌 반경 (px)
@export var player_radius: float = 5.0
## 피격 후 무적 시간 (초)
@export var player_iframes: float = 0.6

@export_group("Actions")
## 구르기로 적을 통과한 횟수가 이만큼 쌓이면 자동 무기 하나 즉시 재발동
@export var roll_stack_needed: int = 3
## 패링 헛손질 뒤 다시 패링할 수 없는 시간
@export var parry_whiff_lock: float = 0.4
## 패링당한 적 기절 시간
@export var parry_stun: float = 1.5
## 패링 성공: 화면 정지(실제 초) → 슬로우모션(실제 초, 배율)
@export var parry_hitstop: float = 0.06
@export var parry_slowmo: float = 0.5
@export var parry_slowmo_scale: float = 0.3
## 패링 직후 이 시간(실제 초) 안에 쓰는 스킬: 확정 치명타 + 범위 증가
@export var parry_combo_window: float = 0.6
@export var crit_mult: float = 2.0
@export var parry_combo_area: float = 0.3
## 막기(패링 키 누르고 있기): 정면 피해 감소율, 이동 속도 배율
@export var block_reduction: float = 0.6
@export var block_move_mult: float = 0.5
## 패링으로 반사한 투사체 피해 배율 (원래 피해 기준)
@export var reflect_damage_mult: float = 3.0
## 패링 손맛 (0.18): 줌 펀치 배율·시간(실제 초), 충격파 반경·기절·미는 힘 (일반 적만 — 보스·미니보스 제외)
@export var parry_zoom: float = 1.08
@export var parry_zoom_time: float = 0.15
@export var parry_shock_radius: float = 90.0
@export var parry_shock_stun: float = 0.5
@export var parry_shock_force: float = 260.0
## 터치 화면(휴대폰)에서 패링 판정 시간 보정
@export var touch_parry_bonus: float = 0.05
## 선입력: 구르기·패링을 못 쓰는 순간 누르면 이 시간(초) 안에 가능해지는 즉시 실행
## 0.18 패링 뒤 상성 불리 무시 시간 (초)
@export var affinity_break_time: float = 3.0
@export var input_buffer: float = 0.12

@export_group("Rage")
## 분노 게이지 (궁극기). 가득 차면 R
@export var rage_max: float = 100.0
@export var rage_per_kill: float = 0.6
@export var rage_per_parry: float = 15.0
## 받은 피해 1당 분노
@export var rage_per_damage: float = 0.5
## 체력 비율이 이 이하이면 분노 충전 배율 ("궁지")
@export var rage_low_hp: float = 0.3
@export var rage_low_hp_mult: float = 2.0

@export_group("Progression")
## 경험치 보석 자동 흡수 거리 (px)
@export var pickup_range: float = 36.0
## 흡수 중인 보석 속도 (px/s)
@export var gem_magnet_speed: float = 240.0
## 레벨 L → L+1 필요 경험치 = xp_base * L^xp_exponent
@export var xp_base: float = 5.0
@export var xp_exponent: float = 1.35
## 무기 칸 수
@export var weapon_slots: int = 6

@export_group("Waves")
## 초당 생성 수: 시작 → spawn_ramp_seconds 뒤 최대
@export var spawn_rate_start: float = 1.0
@export var spawn_rate_end: float = 7.0
@export var spawn_ramp_seconds: float = 360.0
## 동시에 살아 있는 적 상한
@export var max_enemies: int = 220
## 터치 기기(휴대폰)에서의 상한 — 휴대폰 CPU는 PC보다 3~5배 느리다
@export var max_enemies_touch: int = 150
## 플레이어로부터 생성 거리 (화면 밖, px). 와이드 휴대폰(21:9, 가로 630)에서도 안 보이게 330
@export var spawn_distance: float = 330.0
## 적끼리 밀어내는 거리·세기
@export var enemy_separation: float = 10.0
@export var enemy_separation_force: float = 60.0

## 엘리트: 처음 등장 시각, 이후 간격 (초), 체력·피해·크기 배율
@export var elite_start: float = 90.0
@export var elite_interval: float = 60.0
@export var elite_hp_mult: float = 10.0
@export var elite_damage_mult: float = 1.5
@export var elite_size: float = 1.5
## 엘리트 처치 시 체력 회복
@export var elite_heal: float = 15.0

@export_group("Floors")
## 층마다 이만큼 버티면 보스 등장 (초)
@export var floor_time: float = 240.0
## 층마다 이 시각에 미니보스 (반지 상자를 떨굼)
@export var miniboss_time: float = 120.0
## 마지막 층 (이 층 보스를 잡으면 승리)
@export var final_floor: int = 6
## 층이 오를 때마다 적 체력·피해 증가 비율 (2층 = 1 + 값)
## 모든 층 적 체력·공격 기본 배율 (0.17 난이도 상향)
@export var enemy_hp_base: float = 1.45
@export var enemy_dmg_base: float = 1.35
@export var floor_hp_scale: float = 0.6
@export var floor_dmg_scale: float = 0.25
## 층이 오를 때마다 웨이브를 이만큼 앞당긴다 (초) — 센 적이 일찍 나옴
@export var floor_wave_head_start: float = 100.0
## 보스전 중 일반 적 생성 배율
@export var boss_spawn_mult: float = 0.3
## 다음 층으로 내려갈 때 체력 회복 (최대 체력 비율)
@export var floor_heal: float = 0.3
## 층별 어둡기 색 (없으면 ambient_color)
@export var floor_ambient: Array[Color] = [Color(0.66, 0.62, 0.76), Color(0.55, 0.62, 0.78), Color(0.74, 0.55, 0.58), Color(0.7, 0.5, 0.52), Color(0.55, 0.68, 0.5), Color(0.78, 0.55, 0.42), Color(0.82, 0.78, 0.62)]

@export_group("Arena")
## 타일 한 칸 크기 (px)
@export var tile_size: int = 16
## 바닥 타일 수 (가로, 세로) — 벽 제외
@export var arena_tiles: Vector2i = Vector2i(100, 76)
## 기둥 개수 (장애물)
@export var pillar_count: int = 14
## 나무 상자 개수 (장애물)
@export var crate_count: int = 18
## 맵 생성 시드 (같은 시드면 같은 맵)
@export var arena_seed: int = 7

@export_group("Lighting")
## 전체 어둡기 (CanvasModulate). 흰색이면 조명 효과 없음
@export var ambient_color: Color = Color(0.66, 0.62, 0.76)
## 플레이어 주변 등불 세기·크기
@export var player_light_energy: float = 1.0
@export var player_light_scale: float = 0.6
@export var player_light_color: Color = Color(1.0, 0.86, 0.66)
## 벽 장식(깃발·분수) 조명 세기·크기
@export var wall_light_energy: float = 0.8
@export var wall_light_scale: float = 0.4

@export_group("Camera")
## 카메라 추적 부드러움 (클수록 빨리 따라감)
@export var camera_smoothing: float = 8.0
## 이동 방향으로 카메라를 미리 보내는 거리 (px)
@export var camera_lookahead: float = 24.0
## 피격 시 화면 흔들림 (px)
@export var hurt_shake: float = 3.0


## 레벨 level에서 다음 레벨까지 필요한 경험치
func xp_to_next(level: int) -> float:
	return ceilf(xp_base * pow(float(level), xp_exponent))


## 경과 시간 t초의 초당 적 생성 수
func spawn_rate(t: float) -> float:
	return lerpf(spawn_rate_start, spawn_rate_end, clampf(t / spawn_ramp_seconds, 0.0, 1.0))
