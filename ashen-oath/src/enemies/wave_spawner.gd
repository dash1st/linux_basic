class_name WaveSpawner
extends Node
## 시간이 지날수록 더 많이, 더 센 적을 화면 밖에서 만든다.
## elite_start초부터 elite_interval마다 엘리트 한 마리 (그때 나올 수 있는 가장 센 근접 적).

signal elite_spawned(enemy: Enemy)

const DEFS := [
	preload("res://assets/data/enemies/goblin.tres"),
	preload("res://assets/data/enemies/skeleton.tres"),
	preload("res://assets/data/enemies/orc_warrior.tres"),
	preload("res://assets/data/enemies/orc_shaman.tres"),
	preload("res://assets/data/enemies/imp.tres"),
	preload("res://assets/data/enemies/big_zombie.tres"),
	preload("res://assets/data/enemies/skeleton_archer.tres"),
	preload("res://assets/data/enemies/goblin_bomber.tres"),
	preload("res://assets/data/enemies/dark_mage.tres"),
	preload("res://assets/data/enemies/hex_priest.tres"),
	preload("res://assets/data/enemies/lizard_hunter.tres"),
	# 0.19.9: 0x72 확장 그림 (Dajeki 시트)
	preload("res://assets/data/enemies/wolf.tres"),
	preload("res://assets/data/enemies/ghost.tres"),
	preload("res://assets/data/enemies/gnoll.tres"),
	preload("res://assets/data/enemies/werewolf.tres"),
	preload("res://assets/data/enemies/cave_bear.tres"),
	# 0.19.10: 0x72 시트에 있었지만 안 쓰던 적
	preload("res://assets/data/enemies/mud_blob.tres"),
	preload("res://assets/data/enemies/swamp_slime.tres"),
	preload("res://assets/data/enemies/giant_slug.tres"),
	preload("res://assets/data/enemies/frost_wight.tres"),
	# 0.20 난이도 전용 (min_difficulty): 악몽 · 지옥 · 심연
	preload("res://assets/data/enemies/blood_skeleton.tres"),
	preload("res://assets/data/enemies/chort.tres"),
	preload("res://assets/data/enemies/spore_shroom.tres"),
	preload("res://assets/data/enemies/ogre.tres"),
	preload("res://assets/data/enemies/red_fiend.tres"),
	preload("res://assets/data/enemies/orc_brute.tres"),
	preload("res://assets/data/enemies/fallen_angel.tres"),
	preload("res://assets/data/enemies/gold_golem.tres"),
	preload("res://assets/data/enemies/twin_blade.tres"),
	# 0.20.2 숲의 무리 (꼬마 버섯·새끼 민달팽이는 갈라질 때만)
	preload("res://assets/data/enemies/shroom_normal.tres"),
	preload("res://assets/data/enemies/shroom_large.tres"),
	preload("res://assets/data/enemies/gnoll_brute.tres"),
	preload("res://assets/data/enemies/gnoll_scout.tres"),
	preload("res://assets/data/enemies/gnoll_shaman.tres"),
	preload("res://assets/data/enemies/gnoll_overseer.tres"),
	preload("res://assets/data/enemies/forest_ent.tres"),
	preload("res://assets/data/enemies/forest_centaur.tres"),
	preload("res://assets/data/enemies/dark_cleric.tres"),
]

var config: GameConfig
var manager: EnemyManager
var dungeon: DungeonFloor
var player: Player
## 경과 시간 (Main이 넣어줌)
var elapsed := 0.0
var enabled := true
## 지금 층 (EnemyDef.min_floor 거름)
var floor_num := 1
## 생성 속도 배율 (보스전 중 줄임), 엘리트 등장 여부
var rate_mult := 1.0
var elites := true
## 협동 인원 배율 (사람이 늘면 더 많이) — 층이 바뀌어도 유지
var party_mult := 1.0
## 협동 인원 체력 배율 (CoopParty.scale_for)
var party_hp := 1.0
## 층 모양 배율 (꾸불꾸불한 층은 적이 오는 길이 좁아 쉬워서 더 많이, FloorLayout.SPAWN)
var layout_mult := 1.0

var _budget := 0.0
var _next_elite := -1.0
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
	if _next_elite < 0.0:
		_next_elite = config.elite_start
	if elites and elapsed >= _next_elite:
		_next_elite = elapsed + config.elite_interval
		spawn_elite()
	_budget += config.spawn_rate(elapsed) * rate_mult * delta
	while _budget >= 1.0:
		_budget -= 1.0
		if manager.count() >= (manager.cap if manager.cap > 0 else config.max_enemies):
			_budget = 0.0
			break
		spawn_one()


## 새 층: 엘리트 시계·쌓인 생성량 초기화
func reset(start_elapsed: float) -> void:
	elapsed = start_elapsed
	_budget = 0.0
	_next_elite = start_elapsed + config.elite_start
	rate_mult = party_mult * layout_mult
	elites = true
	enabled = true


func pick_def() -> EnemyDef:
	var pool: Array[EnemyDef] = []
	var total := 0.0
	for d: EnemyDef in DEFS:
		if elapsed >= d.appear_after and floor_num >= d.min_floor and Difficulty.active >= d.min_difficulty:
			pool.append(d)
			total += d.weight
	var r := _rng.randf() * total
	for d in pool:
		r -= d.weight
		if r <= 0.0:
			return d
	return pool[0]


func spawn_elite() -> Enemy:
	var best: EnemyDef = null
	for d: EnemyDef in DEFS:
		if d.ranged or elapsed < d.appear_after or floor_num < d.min_floor or Difficulty.active < d.min_difficulty:
			continue
		if best == null or d.max_hp > best.max_hp:
			best = d
	var pos := find_spawn_point()
	if best == null or pos == Vector2.INF or manager.full():
		return null
	var e := manager.spawn(best, pos)
	e.make_elite(config.elite_hp_mult, config.elite_damage_mult, config.elite_size)
	elite_spawned.emit(e)
	return e


func spawn_one() -> Enemy:
	var pos := find_spawn_point()
	if pos == Vector2.INF:
		return null
	var d := pick_def()
	var e := manager.spawn(d, pos)
	# 무리 (놀 감독관): 둘레에 졸개를 데리고 온다
	if d.pack_into != null:
		for i in d.pack_count:
			var q := pos + Vector2.from_angle(TAU * i / d.pack_count) * 18.0
			if not dungeon.is_blocked(q, 6.0) and not manager.full():
				manager.spawn(d.pack_into, q)
	return e


## 플레이어 둘레 spawn_distance의 원 위, 바닥 안·장애물 밖인 점. 못 찾으면 INF.
func find_spawn_point() -> Vector2:
	var floor_r := dungeon.floor_rect().grow(-8.0)
	# 협동: 둘 중 한 사람 둘레에 번갈아 (예전엔 방장 둘레에만 생겨 적이 늘 방장 쪽으로 몰렸다)
	var center := player
	var alive: Array = manager.targets.filter(func(t): return is_instance_valid(t) and not t.dead) if manager != null else []
	if alive.size() > 1:
		center = alive[_rng.randi() % alive.size()]
	# 벽이 많은 층은 원 위의 점이 막혀 있기 쉬워 (예전엔 12번 실패하면 그 적은 안 생김 → 꾸불꾸불한 층이 쉬웠음)
	# 더 여러 번, 반지름도 조금씩 바꿔 가며 찾는다
	for i in 40:
		var a := _rng.randf() * TAU
		var p := center.global_position + Vector2.from_angle(a) * config.spawn_distance * (1.0 if i < 12 else _rng.randf_range(0.75, 1.35))
		p.x = clampf(p.x, floor_r.position.x, floor_r.end.x)
		p.y = clampf(p.y, floor_r.position.y, floor_r.end.y)
		if p.distance_to(player.global_position) < config.spawn_distance * 0.6 or alive.any(func(t): return p.distance_to(t.global_position) < config.spawn_distance * 0.6):
			continue  # 벽에 눌려 너무 가까워지면 다시 (협동이면 둘 다에게서)
		if dungeon.is_blocked(p):
			continue
		return p
	return Vector2.INF
