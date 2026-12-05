class_name GameConfig
extends Resource
## 게임 수치는 코드가 아니라 데이터에 둔다. 기본값은 assets/data/game_config.tres.

@export_group("Player")
## 최고 이동 속도 (px/s, 화면 폭 480 기준)
@export var player_max_speed: float = 90.0
## 입력 시 가속 (px/s²)
@export var player_accel: float = 900.0
## 입력 없을 때 감속 (px/s²)
@export var player_friction: float = 1200.0
## 충돌 반경 (px)
@export var player_radius: float = 5.0
## 플레이어 그림 (0x72 이름 접두사: knight_m, wizzard_f, elf_m, lizard_f ...)
@export var player_hero: String = "knight_m"
## 최대 체력
@export var player_max_hp: float = 100.0
## 피격 후 무적 시간 (초)
@export var player_iframes: float = 0.6
## 시작 무기 id (WeaponRegistry)
@export var start_weapon: String = "shield_bash"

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
## 플레이어로부터 생성 거리 (화면 밖, px)
@export var spawn_distance: float = 290.0
## 적끼리 밀어내는 거리·세기
@export var enemy_separation: float = 10.0
@export var enemy_separation_force: float = 60.0

@export_group("Arena")
## 타일 한 칸 크기 (px)
@export var tile_size: int = 16
## 바닥 타일 수 (가로, 세로) — 벽 제외
@export var arena_tiles: Vector2i = Vector2i(80, 60)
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
