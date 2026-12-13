class_name DaggerWeapon
extends Weapon
## 단검: 바라보는 방향으로 빠른 단검을 연달아 던진다 (한 명만 맞힘).

const GAP := 0.07

var _queue := 0
var _gap_t := 0.0


func fire() -> bool:
	_queue = amount()
	aim = player.facing
	_gap_t = 0.0
	return true


func _physics_process(delta: float) -> void:
	super(delta)
	if _queue <= 0 or player == null or player.dead:
		return
	_gap_t -= delta
	if _gap_t > 0.0:
		return
	_gap_t = GAP
	_queue -= 1
	var k := Knife.new()
	k.position = player.body_center()
	k.velocity = player.facing.rotated(randf_range(-0.08, 0.08)) * def.stat("speed", level)
	k.damage = damage()
	k.knockback = knockback()
	k.enemies = enemies
	k.pierce = 3 if has("pierce") else 0
	world.add_child(k)
	Sfx.play("swing")


class Knife extends Sprite2D:
	var velocity := Vector2.ZERO
	var damage := 6.0
	var knockback := 30.0
	var enemies: EnemyManager
	## 협동: 보여 주기만 (적에 닿으면 사라지기만)
	var ghost := false
	## 관통 단검 갈래: 더 꿰뚫을 수 있는 적 수
	var pierce := 0
	var _hit := {}
	var _life := 0.7

	func _ready() -> void:
		texture = SpriteAtlas.texture("weapon_knife")
		rotation = velocity.angle() + PI / 2.0
		z_index = 12

	func _physics_process(delta: float) -> void:
		_life -= delta
		global_position += velocity * delta
		if _life <= 0.0:
			queue_free()
			return
		for e in enemies.in_radius(global_position, 4.0):
			if _hit.has(e):
				continue
			_hit[e] = true
			if not ghost:
				RunStats.src = "dagger"
				e.take_damage(damage, velocity, knockback)
			if pierce <= 0:
				queue_free()
				return
			pierce -= 1
