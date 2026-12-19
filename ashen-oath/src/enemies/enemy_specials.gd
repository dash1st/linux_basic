class_name EnemySpecials
## 0.23 일반 몬스터 특수기 (사용자 요청 "일반 몬스터들도 특수기를 하나씩 간단한 거 넣어줘").
## EnemyDef.special 한 글자로 고르고, EnemyManager가 매 프레임 tick()을 부른다 (방장만 — 손님 화면은 따라 그린다).
## 모두 짧은 예고(붉게 빛남·바닥 선/원)가 먼저 나온다. 기절·겁먹음 중엔 안 쓴다.
##
##  dash   — 0.5초 바닥 선 예고 → 선을 따라 돌진, 부딪히면 피해 (고블린·늑대인간 계열)
##  leap   — 0.6초 바닥 원 예고 → 그 자리로 뛰어올라 착지 충격 (곰·오우거·거미 새끼)
##  blink  — 사라졌다가 플레이어 둘레(원거리는 먼 쪽)에 나타남 (임프·유령·암살자)
##  shield — 3초 동안 받는 피해 65% 감소, 파랗게 빛남 (해골·골렘·나무 정령)
##  enrage — 체력 40% 아래로 떨어지면 붉어지며 빨라지고 아파짐 (한 번)
##  burst  — 죽으면 0.8초 원 예고 뒤 폭발 (폭탄 고블린·썩은 시체·포자 버섯)
##  howl   — 둘레 동료를 4초 강화 (늑대·놀 감독관)
##  heal   — 둘레 다친 동료 체력 25% 회복 (주술사·사제)
##  snare  — 거미줄·서리 탄 한 발: 맞으면 둔화 (서리 망령·늪 슬라임)

const EVERY := {"dash": 6.0, "leap": 7.0, "blink": 7.0, "shield": 8.0, "howl": 10.0, "heal": 9.0, "snare": 6.0}
const SHIELD_CUT := 0.35
const SHIELD_TIME := 3.0
const HELP_RADIUS := 80.0


## 매 프레임 (EnemyManager, 일반 적만). dist = 노리는 사람까지 거리
static func tick(e: Enemy, delta: float, tgt: Player, m: EnemyManager, dist: float) -> void:
	var kind := e.def.special
	if e.shield_t > 0.0:
		e.shield_t -= delta
	if kind == "immortal":
		e.untargetable = true  # 자동 조준·범위 검색에 안 잡힌다
		if e.life_t > Calamity.WRAITH_LIFE:
			Fx.ring(e.get_parent(), e.body_center(), 10.0, Color(0.6, 0.9, 1.6), 0.4)
			m.remove(e)
		return
	if kind == "enrage":
		if not e.raged and e.hp < e.spawn_hp * 0.4:
			e.raged = true
			e.damage_mult *= 1.3
			Fx.text(e.get_parent(), e.body_center() - Vector2(0, e.radius + 10), "분노!", Color("ff6b6b"), 9)
		return
	if not EVERY.has(kind) or e.stun_t > 0.0 or e.fear_t > 0.0 or tgt == null or tgt.dead:
		return
	if e.special_t < 0.0:
		e.special_t = randf_range(2.0, EVERY[kind])  # 처음엔 조금씩 다르게 (한꺼번에 쓰지 않게)
	e.special_t -= delta
	if e.special_t > 0.0 or e.windup_t > 0.0:
		return
	if not _ready(e, kind, tgt, m, dist):
		e.special_t = 0.5  # 조건이 안 맞으면 조금 뒤 다시
		return
	e.special_t = EVERY[kind] * randf_range(0.85, 1.2)
	match kind:
		"dash":
			_dash(e, tgt, m)
		"leap":
			_leap(e, tgt, m)
		"blink":
			_blink(e, tgt, m)
		"shield":
			e.shield_t = SHIELD_TIME
			Fx.ring(e.get_parent(), e.body_center(), e.radius + 6.0, Color(0.6, 1.2, 2.2), 0.3)
		"howl":
			for o in m.in_radius(e.global_position, HELP_RADIUS):
				if o != e and not (o is Boss):
					o.buff(4.0)
			Fx.ring(e.get_parent(), e.body_center(), HELP_RADIUS * 0.6, Color(1.8, 1.0, 0.4), 0.4)
			Sfx.play("swing")
		"heal":
			for o in m.in_radius(e.global_position, HELP_RADIUS):
				if not (o is Boss) and o.def.prop == "" and o.hp < o.spawn_hp:
					o.hp = minf(o.spawn_hp, o.hp + o.spawn_hp * 0.25)
					Fx.ring(o.get_parent(), o.body_center(), o.radius + 4.0, Color(0.6, 2.0, 0.8), 0.3)
		"snare":
			_snare(e, tgt, m)


## 쓸 만한 때인가
static func _ready(e: Enemy, kind: String, tgt: Player, m: EnemyManager, dist: float) -> bool:
	match kind:
		"dash":
			return dist > 45.0 and dist < 160.0
		"leap":
			return dist > 50.0 and dist < 170.0
		"blink":
			return dist < 55.0 if e.def.ranged else dist > 90.0 and dist < 260.0
		"shield":
			return dist < 130.0
		"howl":
			return dist < 200.0 and m.in_radius(e.global_position, HELP_RADIUS).size() >= 3
		"heal":
			for o in m.in_radius(e.global_position, HELP_RADIUS):
				if not (o is Boss) and o.def.prop == "" and o.hp < o.spawn_hp * 0.75:
					return true
			return false
		"snare":
			return dist < 170.0
	return false


## 맞을 수 있는 사람들 (혼자면 targets가 비어 있다)
static func _people(m: EnemyManager) -> Array:
	return m.targets if m.targets.size() > 1 else [m.player]


static func _alive(e) -> bool:  # 기다리는 사이 지워졌을 수 있어 형 없이
	return is_instance_valid(e) and not e.dead


static func _dash(e: Enemy, tgt: Player, m: EnemyManager) -> void:
	var dir := (tgt.global_position - e.global_position).normalized()
	var len := minf(e.global_position.distance_to(tgt.global_position) + 40.0, 170.0)
	var t := Telegraph.line(m.floor_layer, e.global_position, dir, len, 0.5, Color(2.0, 0.5, 0.4))
	t.width = e.radius * 2.0 + 4.0
	e.windup_t = 0.5
	await e.get_tree().create_timer(0.5, false).timeout
	if not _alive(e) or e.stun_t > 0.0:
		return
	e.knock = dir * len * 4.5  # 넉백 속도로 미끄러지듯 돌진 (벽에 막히면 멈춤)
	var hit := false
	for i in 12:
		await e.get_tree().physics_frame
		if not _alive(e):
			return
		for p in _people(m):
			if is_instance_valid(p) and not p.dead and not hit and p.global_position.distance_to(e.global_position) <= e.radius + 9.0:
				p.hurt(e.def.damage * e.damage_mult * 1.2, e.global_position, e)
				hit = true


static func _leap(e: Enemy, tgt: Player, m: EnemyManager) -> void:
	var to := tgt.global_position
	if m.dungeon != null and m.dungeon.is_blocked(to, e.radius):
		return
	var mark := Telegraph.circle(m.floor_layer, to, 20.0, 0.6, Color(2.0, 0.5, 0.4))
	e.windup_t = 0.6
	await e.get_tree().create_timer(0.6, false).timeout
	if is_instance_valid(mark):
		mark.queue_free()
	if not _alive(e) or e.stun_t > 0.0:
		return
	e.global_position = to
	Fx.ring(e.get_parent(), to, 20.0, Color(1.8, 1.2, 0.7), 0.3)
	for p in _people(m):
		if is_instance_valid(p) and not p.dead:
			var rel: Vector2 = p.global_position - to
			if Vector2(rel.x, rel.y / 0.62).length() <= 20.0:
				p.hurt(e.def.damage * e.damage_mult, to, e)
	Sfx.play("explode")


static func _blink(e: Enemy, tgt: Player, m: EnemyManager) -> void:
	var far := e.def.ranged
	var spot := e.global_position
	for i in 10:
		var r := randf_range(110.0, 150.0) if far else randf_range(34.0, 50.0)
		var p := tgt.global_position + Vector2.from_angle(randf() * TAU) * r
		if m.dungeon == null or not m.dungeon.is_blocked(p, e.radius + 2.0):
			spot = p
			break
	if spot == e.global_position:
		return
	Fx.ring(e.get_parent(), e.body_center(), e.radius + 6.0, Color(1.2, 0.6, 2.0), 0.25)
	e.global_position = spot
	e.windup_t = 0.0
	e.attack_cd = maxf(e.attack_cd, 0.5)  # 나타나자마자 때리지는 않게
	Fx.ring(e.get_parent(), e.body_center(), e.radius + 6.0, Color(1.2, 0.6, 2.0), 0.25)


static func _snare(e: Enemy, tgt: Player, m: EnemyManager) -> void:
	var dir := (tgt.body_center() - e.body_center()).normalized()
	Telegraph.line(m.floor_layer, e.body_center(), dir, 150.0, 0.45)
	e.windup_t = 0.45
	await e.get_tree().create_timer(0.45, false).timeout
	if not _alive(e) or e.stun_t > 0.0:
		return
	var b := EnemyProjectile.new()
	b.position = e.body_center()
	b.velocity = dir * 120.0
	b.damage = e.def.damage * e.damage_mult * 0.5
	b.kind = "web"
	b.player = tgt
	b.enemies = m
	b.dungeon = m.dungeon
	b.source = e
	m.world.add_child(b)


## EnemyManager._on_died: burst — 죽은 자리에 원 예고 뒤 폭발 (방장만)
static func on_death(e: Enemy, m: EnemyManager) -> void:
	if e.def.special != "burst" or m.puppet or m.floor_layer == null:
		return
	var p := e.global_position
	var dmg := e.def.damage * e.damage_mult * 1.1
	var mark := Telegraph.circle(m.floor_layer, p, 22.0, 0.8, Color(2.0, 0.9, 0.3))
	await m.get_tree().create_timer(0.8, false).timeout
	if not is_instance_valid(m):
		return
	if is_instance_valid(mark):
		mark.queue_free()
	Fx.ring(m.actors, p, 22.0, Color(2.2, 0.9, 0.3), 0.3)
	for t in _people(m):
		if is_instance_valid(t) and not t.dead:
			var rel: Vector2 = t.global_position - p
			if Vector2(rel.x, rel.y / 0.62).length() <= 22.0:
				t.hurt(dmg, p)
	Sfx.play("explode")
