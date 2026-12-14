extends Skill
## 0.20.12 그림자 사냥꾼 Q — 집중난사 (옛 칼날 폭풍을 바꿈). duration초 동안 **가진 무기 모두**를 바라보는 쪽 한 줄로 쏟아붓는다.
## 조준은 사람 몫: 쏘는 동안에도 이동 방향(바라보는 쪽)을 따라 줄기가 돈다 — 잘못 겨누면 허공에 다 날아간다.
## 무기 하나마다 줄기 하나 (RATE초마다 한 발, 그 무기 그림). 한 발 피해 = def.damage + 그 무기 피해 × WEAPON_SHARE.
## 쏘는 동안 이동 -SLOW. 꿰뚫지 않음 (한 놈에게 몰아주기)

const RATE := 0.07
const WEAPON_SHARE := 0.5
const SPREAD_DEG := 5.0
const SLOW := 0.35
const SHOT_SPEED := 430.0
const SHOT_LIFE := 0.55

var _timer := 0.0
var _streams: Array = []   # [아이콘 이름, 한 발 피해]


func _activate() -> void:
	_streams.clear()
	var lo = kit.main.loadout if kit.main != null and "loadout" in kit.main else null
	if lo != null:
		for w in lo.weapons.values():
			if not is_instance_valid(w):
				continue
			var icon: String = w.def.icon
			if "evolved" in w and w.evolved:
				icon = Evolutions.icon_for(w.def.id, w.def.icon)
			_streams.append([icon, dmg() + w.damage() * WEAPON_SHARE])
	if _streams.is_empty():
		_streams.append(["weapon_knife", dmg()])
	_timer = 0.0
	kit.player.stats.move_mult -= SLOW
	Fx.text(kit.world, kit.player.body_center() - Vector2(0, 22), "집중난사 ×%d" % _streams.size(), Color("d9ccff"), 9)
	Sfx.play("charge")


func _tick(delta: float) -> void:
	_timer -= delta
	while _timer <= 0.0:
		_timer += RATE
		_volley()


func _volley() -> void:
	var p := kit.player
	var aim := p.facing.normalized() if p.facing != Vector2.ZERO else Vector2.RIGHT
	var n := _streams.size()
	var from := p.body_center() + aim * 6.0
	for i in n:
		var s: Array = _streams[i]
		var b := Shot.new()
		var a := aim.angle() + deg_to_rad(randf_range(-SPREAD_DEG, SPREAD_DEG))
		b.velocity = Vector2.from_angle(a) * SHOT_SPEED * randf_range(0.92, 1.08)
		b.position = from + aim.orthogonal() * (i - (n - 1) / 2.0) * 3.0
		b.damage = s[1]
		b.crit = crit
		b.icon = s[0]
		b.enemies = kit.enemies
		b.dungeon = kit.dungeon
		kit.world.add_child(b)
	# 총구 불꽃: 겨눈 쪽으로 짧은 빛줄기
	Fx.bolt(kit.world, from, from + aim * 26.0, Color(1.6, 1.3, 2.4))
	if Engine.get_physics_frames() % 4 == 0:
		Sfx.play("swing")
	kit.camera.shake(0.6)


func _finish() -> void:
	kit.player.stats.move_mult += SLOW


class Shot extends Node2D:
	var velocity := Vector2.ZERO
	var damage := 10.0
	var crit := false
	var icon := "weapon_knife"
	var enemies: EnemyManager
	var dungeon: DungeonFloor
	var _life := SHOT_LIFE
	var _tex: Texture2D

	func _ready() -> void:
		z_index = 12
		rotation = velocity.angle()
		if SpriteAtlas.has(icon):
			_tex = SpriteAtlas.texture(icon)

	func _physics_process(delta: float) -> void:
		_life -= delta
		global_position += velocity * delta
		if _life <= 0.0 or (dungeon != null and dungeon.is_wall(global_position + Vector2(0, 6))):
			queue_free()
			return
		var hits := enemies.in_radius(global_position, 5.0)
		if not hits.is_empty():
			var e: Enemy = hits[0]
			RunStats.src = "skill"
			e.take_damage(damage, velocity, 25.0, crit)
			RunStats.src = ""
			Fx.ring(get_parent(), global_position, 4.0, Color(1.6, 1.4, 2.0), 0.08)
			queue_free()
			return
		queue_redraw()

	func _draw() -> void:
		draw_line(Vector2(-26, 0), Vector2(-4, 0), Color(1.0, 0.8, 2.0, 0.35), 3.0)
		draw_line(Vector2(-16, 0), Vector2(-2, 0), Color(1.8, 1.6, 2.4, 0.8), 1.0)
		if _tex != null:
			var sz := _tex.get_size() * 0.95
			draw_set_transform(Vector2.ZERO, PI / 4.0, Vector2.ONE)  # 아이콘은 대개 비스듬히 그려져 있어 앞을 보게
			draw_texture_rect(_tex, Rect2(-sz / 2.0, sz), false)
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		else:
			draw_line(Vector2(-4, 0), Vector2(5, 0), Color(1.8, 1.8, 2.0), 2.0)
