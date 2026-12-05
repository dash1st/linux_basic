class_name Enemy
extends CharacterBody2D
## 적 한 마리. 이동 결정은 EnemyManager가 한꺼번에 하고, 여기서는 상태·그림·피격만 다룬다.
## 원점 = 발 위치. 충돌 레이어 3(적), 마스크 1(벽·장애물)만 → 플레이어·다른 적은 통과.

signal died(enemy: Enemy)

const LAYER_ENEMY := 1 << 2

var def: EnemyDef
var hp: float
var knock := Vector2.ZERO
var dead := false
var sprite: AnimatedSprite2D

var _flash := 0.0


func setup(d: EnemyDef) -> void:
	def = d
	hp = d.max_hp
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	collision_layer = LAYER_ENEMY
	collision_mask = 1

	var shape := CircleShape2D.new()
	shape.radius = d.radius
	var col := CollisionShape2D.new()
	col.shape = shape
	col.position = Vector2(0, -d.radius)
	add_child(col)

	var shadow := Sprite2D.new()
	shadow.texture = DungeonFloor._shadow_texture()
	shadow.modulate = Color(0, 0, 0, 0.45)
	shadow.position = Vector2(0, -1)
	shadow.scale = Vector2.ONE * (d.radius / 5.0)
	add_child(shadow)

	sprite = AnimatedSprite2D.new()
	sprite.sprite_frames = SpriteAtlas.sprite_frames("enemy_" + d.sprite, {"run": d.sprite + "_run_anim"}, 9.0)
	var h := sprite.sprite_frames.get_frame_texture("run", 0).get_height()
	sprite.offset = Vector2(0, -h / 2.0 + 1)
	sprite.play("run")
	sprite.frame = randi() % 4
	add_child(sprite)


## 몸통 가운데 (피격·투사체 판정용)
func body_center() -> Vector2:
	return global_position - Vector2(0, def.radius + 2)


func take_damage(amount: float, knock_dir: Vector2 = Vector2.ZERO, knock_force: float = 0.0) -> void:
	if dead:
		return
	hp -= amount
	_flash = 0.08
	sprite.modulate = Color(4, 4, 4)
	if knock_force > 0.0:
		knock += knock_dir.normalized() * knock_force / def.mass
	Fx.damage_number(get_parent(), body_center(), amount)
	if hp <= 0.0:
		dead = true
		died.emit(self)


## EnemyManager가 매 물리 프레임 부른다.
func step(delta: float, desired: Vector2) -> void:
	velocity = desired + knock
	knock = knock.move_toward(Vector2.ZERO, 600.0 * delta)
	move_and_slide()
	if absf(desired.x) > 1.0:
		sprite.flip_h = desired.x < 0
	if _flash > 0.0:
		_flash -= delta
		if _flash <= 0.0:
			sprite.modulate = Color.WHITE
