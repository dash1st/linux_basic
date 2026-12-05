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
@export var ambient_color: Color = Color(0.55, 0.52, 0.66)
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
