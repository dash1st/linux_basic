class_name GemField
extends Node2D
## 경험치 보석 전부를 한 노드에서 관리·그린다 (수백 개여도 가볍게).
## 흡수 범위 안에 들어오면 플레이어 쪽으로 빨려 들어간다.

signal collected(xp: float)

const COLLECT_DIST := 6.0

var config: GameConfig
var player: Player
var stats: PlayerStats

## 각 보석: [위치 Vector2, 경험치 float, 흡수중 bool]
var gems: Array = []
var _t := 0.0


func setup(cfg: GameConfig, p: Player, s: PlayerStats) -> void:
	config = cfg
	player = p
	stats = s


func drop(pos: Vector2, xp: float) -> void:
	gems.append([pos + Vector2(randf_range(-3, 3), randf_range(-3, 3)), xp, false])


## 바닥의 보석 전부 플레이어에게 끌려온다 (보스 처치)
func magnet_all() -> void:
	for g: Array in gems:
		g[2] = true


## 남은 보석을 한 번에 먹는다 (보스방으로 넘어갈 때)
func collect_all() -> void:
	var total := 0.0
	for g: Array in gems:
		total += g[1]
	gems.clear()
	if total > 0.0:
		collected.emit(total)
	queue_redraw()


func clear() -> void:
	gems.clear()
	queue_redraw()


func pickup_range() -> float:
	return config.pickup_range * stats.pickup_mult


func _physics_process(delta: float) -> void:
	if player == null or player.dead:
		return
	_t += delta
	var target := player.global_position - Vector2(0, 6)
	var r2 := pickup_range() * pickup_range()
	var i := gems.size() - 1
	while i >= 0:
		var g: Array = gems[i]
		var d2: float = (g[0] as Vector2).distance_squared_to(target)
		if not g[2] and d2 <= r2:
			g[2] = true
		if g[2]:
			g[0] = (g[0] as Vector2).move_toward(target, config.gem_magnet_speed * delta)
			if (g[0] as Vector2).distance_to(target) <= COLLECT_DIST:
				collected.emit(g[1])
				Sfx.play("gem")
				gems.remove_at(i)
		i -= 1
	queue_redraw()


func _draw() -> void:
	var bob := sin(_t * 5.0)
	for g: Array in gems:
		var p: Vector2 = g[0] + Vector2(0, bob)
		var xp: float = g[1]
		# 조명으로 어두워지므로 1보다 밝게 그려 눈에 띄게 한다
		var c := Color(0.6, 1.5, 2.0) if xp < 2.0 else (Color(0.8, 2.0, 0.8) if xp < 5.0 else Color(2.0, 0.8, 1.7))
		var s := 3.5 if xp < 5.0 else 4.5
		var pts := PackedVector2Array([p + Vector2(0, -s), p + Vector2(s * 0.75, 0), p + Vector2(0, s), p + Vector2(-s * 0.75, 0)])
		draw_colored_polygon(pts, c)
		draw_line(p + Vector2(0, -s), p + Vector2(-s * 0.75, 0), Color(2, 2, 2), 1.0)
