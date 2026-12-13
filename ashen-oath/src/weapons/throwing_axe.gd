class_name ThrowingAxe
extends Weapon
## 도끼 투척: 바라보는 방향으로 회전하는 도끼를 던진다. 닿는 적을 모두 관통.

const RANGE := 200.0


func fire() -> bool:
	var origin := player.body_center()
	if enemies.nearest(origin, RANGE) == null:
		return false
	var n := amount()
	aim = player.facing
	for i in n:
		var spread := 0.0 if n == 1 else lerpf(-0.35, 0.35, float(i) / (n - 1))
		var axe := AxeProjectile.new()
		axe.position = origin
		axe.velocity = player.facing.rotated(spread) * def.stat("speed", level)
		axe.damage = damage()
		axe.radius = area()
		axe.knockback = knockback()
		axe.enemies = enemies
		if has("return"):
			axe.home = player
			axe._life = AxeProjectile.LIFETIME + 0.5
		world.add_child(axe)
	Sfx.play("swing")
	return true


## 회전하며 날아가는 도끼 (관통)
class AxeProjectile extends Sprite2D:
	const LIFETIME := 0.9
	var velocity := Vector2.ZERO
	var damage := 10.0
	var radius := 8.0
	var knockback := 60.0
	var enemies: EnemyManager
	## 협동: 보여 주기만
	var ghost := false
	## 부메랑 갈래: 반쯤 날아가면 이 캐릭터에게 돌아오며 한 번 더 벤다
	var home: Node2D
	var _turned := false
	var _life := LIFETIME
	var _hit := {}

	func _ready() -> void:
		texture = SpriteAtlas.texture("weapon_throwing_axe")
		z_index = 12
		scale = Vector2.ONE * clampf(radius / 8.0, 1.0, 2.0)

	func _physics_process(delta: float) -> void:
		_life -= delta
		if _life <= 0.0:
			queue_free()
			return
		global_position += velocity * delta
		if home != null and is_instance_valid(home):
			if not _turned and _life < LIFETIME * 0.55 + 0.5 - 0.25:
				_turned = true
				_hit.clear()
			if _turned:
				var back := home.global_position - Vector2(0, 8) - global_position
				if back.length() < 8.0:
					queue_free()
					return
				velocity = back.normalized() * 240.0
		else:
			velocity = velocity.move_toward(Vector2.ZERO, 80.0 * delta)
		rotation += 18.0 * delta * signf(velocity.x if velocity.x != 0.0 else 1.0)
		modulate.a = clampf(_life / 0.2, 0.0, 1.0)
		if ghost:
			return
		for e in enemies.in_radius(global_position, radius):
			if _hit.has(e):
				continue
			_hit[e] = true
			RunStats.src = "throwing_axe"
			e.take_damage(damage, velocity, knockback)
