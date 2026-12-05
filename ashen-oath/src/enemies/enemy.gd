class_name Enemy
extends CharacterBody2D
## 적 한 마리. 이동 결정은 EnemyManager가 한꺼번에 하고, 여기서는 상태·그림·피격만 다룬다.
## 원점 = 발 위치. 충돌 레이어 3(적), 마스크 1(벽·장애물)만 → 플레이어·다른 적은 통과.
## 공격: 가까이 붙으면 windup초 동안 붉게 빛나며 멈춘 뒤 친다 (패링·구르기 타이밍).

signal died(enemy: Enemy)

const LAYER_ENEMY := 1 << 2
const WINDUP_COLOR := Color(2.2, 0.7, 0.55)
const STUN_COLOR := Color(0.65, 0.7, 1.3)

var def: EnemyDef
var hp: float
var knock := Vector2.ZERO
var dead := false
var sprite: AnimatedSprite2D

## 기절 남은 시간 (움직이지도 공격하지도 못함)
var stun_t := 0.0
## 공격 예고 남은 시간 (>0이면 예고 중)
var windup_t := 0.0
## 다음 공격까지
var attack_cd := 0.0
## 벽에 부딪히면 받을 추가 피해 (돌진에 밀려날 때 설정)
var slam_damage := 0.0

var _flash := 0.0
var _sprite_y := 0.0


func setup(d: EnemyDef) -> void:
	def = d
	hp = d.max_hp
	attack_cd = randf_range(0.0, 0.3)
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
	_sprite_y = -h / 2.0 + 1
	sprite.position = Vector2(0, _sprite_y)
	sprite.play("run")
	sprite.frame = randi() % 4
	add_child(sprite)


## 몸통 가운데 (피격·투사체 판정용)
func body_center() -> Vector2:
	return global_position - Vector2(0, def.radius + 2)


func take_damage(amount: float, knock_dir: Vector2 = Vector2.ZERO, knock_force: float = 0.0, crit: bool = false) -> void:
	if dead:
		return
	hp -= amount
	_flash = 0.08
	if knock_force > 0.0:
		knock += knock_dir.normalized() * knock_force / def.mass
	Fx.damage_number(get_parent(), body_center(), amount, Color("ffd34d") if crit else Color("fff3c4"), crit)
	Sfx.play("hit_heavy" if crit else "hit")
	if hp <= 0.0:
		dead = true
		died.emit(self)


## 기절: 예고 중이던 공격도 취소된다
func stun(seconds: float) -> void:
	stun_t = maxf(stun_t, seconds)
	windup_t = 0.0


func is_winding_up() -> bool:
	return windup_t > 0.0


## EnemyManager가 매 물리 프레임 부른다.
func step(delta: float, desired: Vector2) -> void:
	velocity = desired + knock
	var fast := knock.length() > 60.0
	knock = knock.move_toward(Vector2.ZERO, 600.0 * delta)
	move_and_slide()
	# 돌진에 밀려 벽·기둥에 부딪힘
	if slam_damage > 0.0:
		if fast and get_slide_collision_count() > 0:
			var dmg := slam_damage
			slam_damage = 0.0
			knock = Vector2.ZERO
			Fx.ring(get_parent(), body_center(), 14.0, Color(1.6, 1.3, 0.8))
			take_damage(dmg, Vector2.ZERO, 0.0, true)
		elif not fast:
			slam_damage = 0.0
	if absf(desired.x) > 1.0:
		sprite.flip_h = desired.x < 0
	if stun_t > 0.0:
		stun_t -= delta
	_update_visual(delta)


func _update_visual(delta: float) -> void:
	var c := Color.WHITE
	var squash := Vector2.ONE
	sprite.speed_scale = 1.0
	if stun_t > 0.0:
		c = STUN_COLOR
		sprite.speed_scale = 0.0
	elif windup_t > 0.0:
		# 예고: 붉게 깜빡이며 웅크린다
		var k := 1.0 - windup_t / maxf(def.windup, 0.01)
		c = Color.WHITE.lerp(WINDUP_COLOR, 0.5 + 0.5 * k)
		squash = Vector2(1.0 + 0.15 * k, 1.0 - 0.12 * k)
		sprite.speed_scale = 0.0
	if _flash > 0.0:
		_flash -= delta
		c = Color(4, 4, 4)
	sprite.modulate = c
	sprite.scale = squash
