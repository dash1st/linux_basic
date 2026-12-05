class_name WaveSpawner
extends Node
## 시간이 지날수록 더 많이, 더 센 적을 화면 밖에서 만든다.

const DEFS := [
	preload("res://assets/data/enemies/goblin.tres"),
	preload("res://assets/data/enemies/skeleton.tres"),
	preload("res://assets/data/enemies/orc_warrior.tres"),
]

var config: GameConfig
var manager: EnemyManager
var dungeon: DungeonFloor
var player: Player
## 경과 시간 (Main이 넣어줌)
var elapsed := 0.0
var enabled := true

var _budget := 0.0
var _rng := RandomNumberGenerator.new()


func setup(cfg: GameConfig, m: EnemyManager, d: DungeonFloor, p: Player) -> void:
	config = cfg
	manager = m
	dungeon = d
	player = p
	_rng.randomize()


func _physics_process(delta: float) -> void:
	if not enabled:
		return
	_budget += config.spawn_rate(elapsed) * delta
	while _budget >= 1.0:
		_budget -= 1.0
		if manager.count() >= config.max_enemies:
			_budget = 0.0
			break
		spawn_one()


func pick_def() -> EnemyDef:
	var pool: Array[EnemyDef] = []
	var total := 0.0
	for d: EnemyDef in DEFS:
		if elapsed >= d.appear_after:
			pool.append(d)
			total += d.weight
	var r := _rng.randf() * total
	for d in pool:
		r -= d.weight
		if r <= 0.0:
			return d
	return pool[0]


func spawn_one() -> Enemy:
	var pos := find_spawn_point()
	if pos == Vector2.INF:
		return null
	return manager.spawn(pick_def(), pos)


## 플레이어 둘레 spawn_distance의 원 위, 바닥 안·장애물 밖인 점. 못 찾으면 INF.
func find_spawn_point() -> Vector2:
	var floor_r := dungeon.floor_rect().grow(-8.0)
	for i in 12:
		var a := _rng.randf() * TAU
		var p := player.global_position + Vector2.from_angle(a) * config.spawn_distance
		p.x = clampf(p.x, floor_r.position.x, floor_r.end.x)
		p.y = clampf(p.y, floor_r.position.y, floor_r.end.y)
		if p.distance_to(player.global_position) < config.spawn_distance * 0.6:
			continue  # 벽에 눌려 너무 가까워지면 다시
		if dungeon.is_blocked(p):
			continue
		return p
	return Vector2.INF
