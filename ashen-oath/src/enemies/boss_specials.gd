class_name BossSpecials
## 0.23 보스 특수기 (사용자 요청 "각 보스마다 특징·기술을 더 강화하고 특수기를 더 만들어야겠어").
## 보스의 원래 행동(상태 기계)은 그대로 두고, 그 위에 **겹쳐서** 쓰는 특수기. Boss.special_tick이 주기마다 하나를 고른다.
## 모든 특수기는 바닥 예고가 먼저 나오고(0.8초 이상), 예고 밖으로 피하거나 구르기(무적)로 넘으면 안 맞는다.
## 2위상·만렙(PowerScale.blend)일수록 자주, 많이. 피해 = 보스 공격력 × 배율.
##
## 종류 (kind):
##  rain     — 플레이어 둘레 원 여러 개 → 폭발 (낙석·잿불 비·역병 비)
##  cross    — 플레이어를 지나는 십자(2위상 X자 추가) 띠 → 폭발
##  hunt     — 플레이어를 따라다니는 원 → 멈춤 → 폭발 (2위상 두 번 연속)
##  nova     — 보스 둘레 큰 원 → 폭발 (멀어지기). 2위상은 바깥 고리 하나 더 (안으로 들어가기)
##  orbs     — 천천히 쫓아오는 유도탄 (패링하면 반사)
##  spiral   — 보스에서 나선으로 도는 탄막
##  lanes    — 평행한 띠 여러 줄이 차례로 터짐 (사이로 빠지기)
##  snare    — 거미줄 탄: 맞으면 둔화 (패링 반사)
##  summon   — 졸개 부르기 (보스마다 정한 적)

## 이름·색: 화면 가운데 컷인으로 이름을 보여 준다 (보스 특수기는 "꼭 봐야 하는" 패턴)
const NAMES := {
	"rain": "%s의 비", "cross": "%s 십자", "hunt": "%s 추격", "nova": "%s 폭발",
	"orbs": "%s 유도탄", "spiral": "%s 나선", "lanes": "%s 줄기", "snare": "%s 그물", "summon": "%s 소환",
}


## 보스가 이번 특수기를 쓴다. flavor = 컷인 앞말(예: "잿불"), col = 예고·폭발 색, summon_def = summon 용
static func run(b: Boss, kind: String, flavor: String, col: Color, summon_def: EnemyDef = null) -> void:
	if b == null or b.dead or b.player == null:
		return
	var strong := b.phase >= 2
	var title: String = str(NAMES.get(kind, "%s")) % flavor
	b.cutin_requested.emit(title, col)
	match kind:
		"rain":
			_rain(b, 5 if not strong else 8, col)
		"cross":
			_cross(b, strong, col)
		"hunt":
			_hunt(b, 2 if strong else 1, col)
		"nova":
			_nova(b, strong, col)
		"orbs":
			_orbs(b, 3 if not strong else 5)
		"spiral":
			_spiral(b, 18 if not strong else 30)
		"lanes":
			_lanes(b, 4 if not strong else 6, col)
		"snare":
			_snare(b, 5 if not strong else 7)
		"summon":
			_summon(b, summon_def, 3 if not strong else 5)


static func _dmg(b: Boss, k: float) -> float:
	return b.def.damage * k * b.damage_mult


static func _wait(b: Boss, t: float) -> bool:
	await b.get_tree().create_timer(t, false).timeout
	return is_instance_valid(b) and not b.dead


## 원(발 기준, 위아래 납작 0.62) 안의 사람에게 피해
static func _hit_circle(b: Boss, p: Vector2, r: float, dmg: float) -> void:
	for t in b.targets():
		var rel: Vector2 = t.global_position - p
		if Vector2(rel.x, rel.y / 0.62).length() <= r:
			t.hurt(dmg, p)


## 띠(from → dir × len, 폭 w) 위의 사람에게 피해
static func _hit_band(b: Boss, from: Vector2, dir: Vector2, len: float, w: float, dmg: float) -> void:
	for t in b.targets():
		var rel: Vector2 = t.global_position - from
		var along := rel.dot(dir)
		if along < 0.0 or along > len:
			continue
		if absf(rel.cross(dir)) <= w * 0.5 + 4.0:
			t.hurt(dmg, from + dir * along)


static func _rain(b: Boss, n: int, col: Color) -> void:
	var center := b.player.global_position
	var spots: Array[Vector2] = [center]
	for i in n - 1:
		spots.append(center + Vector2.from_angle(randf() * TAU) * randf_range(26.0, 90.0))
	var marks := []
	for p in spots:
		marks.append(Telegraph.circle(b.floor_layer, p, 18.0, 1.0, col))
	if not await _wait(b, 1.0):
		return
	for i in spots.size():
		if is_instance_valid(marks[i]):
			marks[i].queue_free()
		Fx.ring(b.world, spots[i], 18.0, col, 0.3)
		_hit_circle(b, spots[i], 18.0, _dmg(b, 0.8))
	Sfx.play("explode")


static func _cross(b: Boss, strong: bool, col: Color) -> void:
	var c := b.player.global_position
	var dirs: Array[Vector2] = [Vector2.RIGHT, Vector2.DOWN]
	if strong:
		dirs.append(Vector2(1, 1).normalized())
		dirs.append(Vector2(1, -1).normalized())
	var len := 260.0
	var w := 16.0
	var marks := []
	for d in dirs:
		var t := Telegraph.line(b.floor_layer, c - d * len * 0.5, d, len, 0.9, col)
		t.width = w
		marks.append(t)
	if not await _wait(b, 0.9):
		return
	for m in marks:
		if is_instance_valid(m):
			m.queue_free()
	for d in dirs:
		_hit_band(b, c - d * len * 0.5, d, len, w, _dmg(b, 1.0))
		Fx.ring(b.world, c, 22.0, col, 0.25)
	Sfx.play("explode")


static func _hunt(b: Boss, times: int, col: Color) -> void:
	for k in times:
		var mark := Telegraph.circle(b.floor_layer, b.player.global_position, 28.0, 2.0, col)
		mark.follow = b.player
		mark.tracking = true
		if not await _wait(b, 1.3):
			if is_instance_valid(mark):
				mark.queue_free()
			return
		if not is_instance_valid(mark):
			return
		mark.lock(0.6)
		var p := mark.global_position
		if not await _wait(b, 0.6):
			return
		if is_instance_valid(mark):
			mark.queue_free()
		Fx.ring(b.world, p, 28.0, col, 0.35)
		_hit_circle(b, p, 28.0, _dmg(b, 1.2))
		Sfx.play("explode")


static func _nova(b: Boss, strong: bool, col: Color) -> void:
	var c := b.global_position
	var inner := 70.0
	var mark := Telegraph.circle(b.floor_layer, c, inner, 1.2, col)
	if not await _wait(b, 1.2):
		return
	if is_instance_valid(mark):
		mark.queue_free()
	Fx.ring(b.world, c, inner, col, 0.4)
	_hit_circle(b, c, inner, _dmg(b, 1.3))
	Sfx.play("explode")
	if not strong:
		return
	# 바깥 고리: 70~150 사이가 터진다 → 이번엔 안으로
	var ring := Telegraph.circle(b.floor_layer, c, 150.0, 1.0, col)
	if not await _wait(b, 1.0):
		return
	if is_instance_valid(ring):
		ring.queue_free()
	Fx.ring(b.world, c, 150.0, col, 0.4)
	for t in b.targets():
		var rel: Vector2 = t.global_position - c
		var d := Vector2(rel.x, rel.y / 0.62).length()
		if d > inner and d <= 150.0:
			t.hurt(_dmg(b, 1.1), c)
	Sfx.play("explode")


static func _proj(b: Boss, dir: Vector2, speed: float, dmg: float, kind: String = "") -> EnemyProjectile:
	var p := EnemyProjectile.new()
	p.position = b.body_center()
	p.velocity = dir * speed
	p.damage = dmg
	p.kind = kind
	p.player = b.player
	p.enemies = b.manager
	p.dungeon = b.dungeon
	p.source = b
	b.world.add_child(p)
	return p


static func _orbs(b: Boss, n: int) -> void:
	if not await _wait(b, 0.6):
		return
	var aim := (b.player.body_center() - b.body_center()).normalized()
	for i in n:
		var p := _proj(b, aim.rotated(deg_to_rad(28.0) * (i - (n - 1) / 2.0)), 70.0, _dmg(b, 0.7), "homing")
		p.homing = 1.6
		p.lifetime = 5.0
	Sfx.play("fireball")


static func _spiral(b: Boss, n: int) -> void:
	var off := randf() * TAU
	for i in n:
		if not await _wait(b, 0.07):
			return
		_proj(b, Vector2.from_angle(off + i * 0.37), 95.0, _dmg(b, 0.5))
		_proj(b, Vector2.from_angle(off + i * 0.37 + PI), 95.0, _dmg(b, 0.5))
		if i % 4 == 0:
			Sfx.play("fireball")


static func _lanes(b: Boss, n: int, col: Color) -> void:
	var c := b.player.global_position
	var horizontal := randf() < 0.5
	var d := Vector2.RIGHT if horizontal else Vector2.DOWN
	var side := Vector2.DOWN if horizontal else Vector2.RIGHT
	var len := 300.0
	var w := 18.0
	var gap := 40.0
	var lanes: Array[Vector2] = []
	for i in n:
		lanes.append(c + side * gap * (i - n / 2) - d * len * 0.5)  # 한 줄은 꼭 플레이어 위 (가만히 있으면 맞음)
	# 짝수 줄 먼저, 홀수 줄 나중 → 사이로 옮겨 다니기
	for pass_i in 2:
		var marks := []
		var now: Array[Vector2] = []
		for i in lanes.size():
			if i % 2 == pass_i:
				var t := Telegraph.line(b.floor_layer, lanes[i], d, len, 0.85, col)
				t.width = w
				marks.append(t)
				now.append(lanes[i])
		if not await _wait(b, 0.85):
			return
		for m in marks:
			if is_instance_valid(m):
				m.queue_free()
		for from in now:
			_hit_band(b, from, d, len, w, _dmg(b, 0.9))
		Sfx.play("explode")


static func _snare(b: Boss, n: int) -> void:
	var aim := (b.player.body_center() - b.body_center()).normalized()
	for i in n:
		var d := aim.rotated(deg_to_rad(14.0) * (i - (n - 1) / 2.0))
		Telegraph.line(b.floor_layer, b.body_center(), d, 150.0, 0.7)
	if not await _wait(b, 0.7):
		return
	for i in n:
		var d := aim.rotated(deg_to_rad(14.0) * (i - (n - 1) / 2.0))
		_proj(b, d, 120.0, _dmg(b, 0.4), "web")
	Sfx.play("swing")


static func _summon(b: Boss, def: EnemyDef, n: int) -> void:
	if def == null or b.manager == null:
		return
	var spots: Array[Vector2] = []
	for i in n:
		spots.append(b.free_spot(b.player.global_position, 50.0, 110.0))
	var marks := []
	for p in spots:
		marks.append(Telegraph.circle(b.floor_layer, p, 10.0, 0.8, Color(1.4, 0.6, 2.0)))
	if not await _wait(b, 0.8):
		return
	for i in spots.size():
		if is_instance_valid(marks[i]):
			marks[i].queue_free()
		if not b.manager.full():
			b.manager.spawn(def, spots[i])
