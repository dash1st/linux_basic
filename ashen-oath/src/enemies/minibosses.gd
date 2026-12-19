class_name MiniBosses
## 층 중간(miniboss_time)에 나오는 미니보스. 잡으면 반지 상자를 떨군다. 층마다: 1 고블린 족장, 2 그림자 암살자, 3 불꽃 정령.
## 공통: 가까우면 근접 공격(예고 → 패링 가능). 각자 특기 하나.

const LIST := [
	[preload("res://assets/data/enemies/goblin_chief.tres"), "GoblinChief", 1.6],
	[preload("res://assets/data/enemies/shadow_assassin.tres"), "ShadowAssassin", 1.4],
	[preload("res://assets/data/enemies/flame_spirit.tres"), "FlameSpirit", 1.6],
]


static func make(floor_num: int) -> Array:
	var e: Array = LIST[(floor_num - 1) % LIST.size()]
	var b: MiniBoss
	match e[1]:
		"GoblinChief": b = GoblinChief.new()
		"ShadowAssassin": b = ShadowAssassin.new()
		_: b = FlameSpirit.new()
	return [e[0], b, e[2]]


## 미니보스 공통: 쫓아가서 근접 공격 (패링 가능), special()은 각자
class MiniBoss extends Boss:
	var _melee_cd := 0.5
	var _special_cd := 3.0
	var special_every := 7.0

	func _init() -> void:
		is_mini = true

	func reach() -> float:
		return radius + 5.0 + 6.0

	func think(delta: float) -> void:
		if dead or player == null:
			return
		var to := player.global_position - global_position
		var dist := to.length()
		if stun_t > 0.0:
			step(delta, Vector2.ZERO)
			return
		_melee_cd -= delta
		_special_cd -= delta
		var desired := Vector2.ZERO
		if windup_t > 0.0:
			windup_t -= delta
			if windup_t <= 0.0:
				windup_t = 0.0
				if dist <= reach() + 6.0 and not player.dead:
					player.hurt(def.damage * damage_mult, global_position, self)
				_melee_cd = def.attack_cooldown
		elif busy():
			desired = busy_move(delta, to)
		else:
			if dist > reach() - 2.0:
				desired = to.normalized() * def.speed * speed_mult()
			if _special_cd <= 0.0 and not player.dead:
				_special_cd = special_every
				special()
			elif dist <= reach() and _melee_cd <= 0.0 and not player.dead:
				windup_t = def.windup
		step(delta, desired)

	## 특기 중이면 true (그동안 쫓지 않는다)
	func busy() -> bool:
		return false

	func busy_move(_delta: float, _to: Vector2) -> Vector2:
		return Vector2.ZERO

	func special() -> void:
		pass


## 고블린 족장: 돌격 나팔 — 0.8초 예고 뒤 고블린 5마리를 부르고 주변 적을 6초 강화(빠르고 아프게, 붉게 빛남)
class GoblinChief extends MiniBoss:
	func special_kit() -> Dictionary:  # 0.23 특수기
		return {"kinds": ["rain"], "flavor": "폭탄", "color": Color(2.0, 1.2, 0.4)}

	const GOBLIN := preload("res://assets/data/enemies/goblin.tres")
	var _horn_t := 0.0

	func _init() -> void:
		super._init()
		boss_name = "고블린 족장"
		special_every = 8.0

	func busy() -> bool:
		return _horn_t > 0.0

	func busy_move(delta: float, _to: Vector2) -> Vector2:
		_horn_t -= delta
		windup_t = 0.0
		sprite.scale = Vector2(1.0, 1.0 + 0.15 * sin(_horn_t * 30.0)) * _base_scale
		if _horn_t <= 0.0:
			for i in 5:
				var s := manager.spawn(GOBLIN, global_position + Vector2.from_angle(TAU * i / 5.0) * 18.0)
				s.knock = Vector2.from_angle(TAU * i / 5.0) * 80.0
			for e in manager.in_radius(global_position, 90.0):
				e.buff(6.0)
			Fx.ring(world, body_center(), 90.0, Color(2.0, 0.8, 0.5), 0.4)
			Sfx.play("shout")
		return Vector2.ZERO

	func special() -> void:
		_horn_t = 0.8
		Fx.text(world, body_center() - Vector2(0, 20), "돌격!", Color("ff9a5a"))


## 그림자 암살자: 사라졌다가 플레이어 뒤에 나타나 찌른다 — 나타날 자리에 보라 원 0.7초 예고 → 나타나 0.45초 예고 → 찌르기(패링 가능)
class ShadowAssassin extends MiniBoss:
	func special_kit() -> Dictionary:  # 0.23 특수기
		return {"kinds": ["hunt"], "flavor": "그림자", "color": Color(1.2, 0.5, 2.0)}

	var _gone_t := 0.0
	var _mark: Telegraph

	func _init() -> void:
		super._init()
		boss_name = "그림자 암살자"
		special_every = 4.5

	func busy() -> bool:
		return _gone_t > 0.0

	func busy_move(delta: float, _to: Vector2) -> Vector2:
		_gone_t -= delta
		if _gone_t <= 0.0:
			var pos := global_position
			if is_instance_valid(_mark):
				pos = _mark.global_position
				_mark.queue_free()
			global_position = pos
			untargetable = false
			sprite.visible = true
			_shadow.visible = true
			Fx.ring(world, body_center(), 12.0, Color(0.8, 0.5, 1.8), 0.25)
			windup_t = 0.45  # 바로 찌르기 예고
		return Vector2.ZERO

	func special() -> void:
		var behind := player.global_position - player.facing.normalized() * 22.0
		if dungeon != null and dungeon.is_blocked(behind, 6.0):
			behind = player.global_position + player.facing.normalized() * 22.0
		_gone_t = 0.7
		untargetable = true
		sprite.visible = false
		_shadow.visible = false
		Fx.ring(world, body_center(), 12.0, Color(0.8, 0.5, 1.8), 0.25)
		_mark = Telegraph.circle(floor_layer, behind, 10.0, 0.7, Color(1.2, 0.6, 2.0))


## 불꽃 정령: 0.6초 예고 뒤 사방 불꽃 8발(패링 반사). 죽으면 둘로 갈라진다(2번까지, 작아지고 약해짐)
class FlameSpirit extends MiniBoss:
	func special_kit() -> Dictionary:  # 0.23 특수기
		return {"kinds": ["spiral"], "flavor": "불꽃", "color": Color(2.2, 0.8, 0.3)}

	var gen := 0
	var _cast_t := 0.0

	func _init() -> void:
		super._init()
		boss_name = "불꽃 정령"
		special_every = 3.5

	func busy() -> bool:
		return _cast_t > 0.0

	func busy_move(delta: float, _to: Vector2) -> Vector2:
		_cast_t -= delta
		windup_t = 0.0
		sprite.modulate = Color(2.6, 1.4, 0.6)
		if _cast_t <= 0.0:
			var n := 8 - gen * 2
			var off := randf() * TAU
			for i in n:
				var b := EnemyProjectile.new()
				b.kind = "fire"
				b.position = body_center()
				b.velocity = Vector2.from_angle(off + TAU * i / n) * def.projectile_speed
				b.damage = def.damage * 0.7 * damage_mult
				b.player = player
				b.enemies = manager
				b.dungeon = dungeon
				world.add_child(b)
			Sfx.play("fireball")
		return Vector2.ZERO

	func special() -> void:
		_cast_t = 0.6

	## 갈라지기: Main이 미니보스가 죽은 뒤 부른다
	func split() -> Array[FlameSpirit]:
		var out: Array[FlameSpirit] = []
		if gen >= 2:
			return out
		for i in 2:
			var c := FlameSpirit.new()
			c.gen = gen + 1
			manager.spawn(def, global_position + Vector2(-10 + i * 20, 0), c)
			c.setup_boss(manager, player, world, floor_layer, dungeon)
			c.hp = spawn_hp * 0.45
			c.spawn_hp = c.hp
			c.max_hp_value = c.hp
			c.resize(_base_scale * 0.75)
			c.knock = Vector2(-1 + i * 2, 0) * 120.0
			c._special_cd = 1.5 + i
			out.append(c)
		Fx.ring(world, body_center(), 20.0, Color(2.2, 1.0, 0.35), 0.3)
		return out
