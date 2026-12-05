class_name Player
extends CharacterBody2D
## 플레이어: 8방향 이동(가속/감속), 체력·피격·무적·사망. 원점 = 발 위치 (y 정렬 기준).
## 그림: 0x72 영웅 스프라이트 (대기/달리기), 바라보는 방향으로 좌우 반전.

signal moved(velocity: Vector2)
signal hp_changed(hp: float, max_hp: float)
signal hurt_taken(amount: float)
signal died

const LAYER_PLAYER := 1 << 1

var config: GameConfig
var stats: PlayerStats
## 마지막으로 바라본 방향 (무기 조준 기본값)
var facing: Vector2 = Vector2.RIGHT
var hp := 100.0
var dead := false

var sprite: AnimatedSprite2D
var lantern: PointLight2D
var _iframes := 0.0
var _knock := Vector2.ZERO


func setup(cfg: GameConfig, s: PlayerStats = null) -> void:
	config = cfg
	stats = s if s != null else PlayerStats.new()
	hp = max_hp()
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	collision_layer = LAYER_PLAYER
	collision_mask = 1

	var shape := CircleShape2D.new()
	shape.radius = cfg.player_radius
	var col := CollisionShape2D.new()
	col.shape = shape
	col.position = Vector2(0, -cfg.player_radius)
	add_child(col)

	var shadow := Sprite2D.new()
	shadow.texture = DungeonFloor._shadow_texture()
	shadow.modulate = Color(0, 0, 0, 0.5)
	shadow.position = Vector2(0, -1)
	add_child(shadow)

	sprite = AnimatedSprite2D.new()
	sprite.sprite_frames = SpriteAtlas.sprite_frames(cfg.player_hero, {
		"idle": cfg.player_hero + "_idle_anim",
		"run": cfg.player_hero + "_run_anim",
	}, 10.0)
	var h := sprite.sprite_frames.get_frame_texture("idle", 0).get_height()
	sprite.offset = Vector2(0, -h / 2.0 + 1)
	sprite.play("idle")
	add_child(sprite)

	lantern = PointLight2D.new()
	lantern.texture = LightTex.radial()
	lantern.color = cfg.player_light_color
	lantern.energy = cfg.player_light_energy
	lantern.texture_scale = cfg.player_light_scale
	lantern.position = Vector2(0, -10)
	add_child(lantern)


func max_hp() -> float:
	return config.player_max_hp + stats.max_hp_bonus


func read_input() -> Vector2:
	return Input.get_vector("move_left", "move_right", "move_up", "move_down")


## 접촉 피해. 무적 시간 중이면 무시.
func hurt(amount: float, from: Vector2 = Vector2.INF) -> void:
	if dead or _iframes > 0.0:
		return
	hp = maxf(0.0, hp - amount)
	_iframes = config.player_iframes
	if from != Vector2.INF:
		_knock = (global_position - from).normalized() * 120.0
	hurt_taken.emit(amount)
	hp_changed.emit(hp, max_hp())
	Fx.damage_number(get_parent(), global_position - Vector2(0, 20), amount, Color("ff5a5a"))
	if hp <= 0.0:
		dead = true
		sprite.play("idle")
		sprite.modulate = Color(0.6, 0.3, 0.3)
		died.emit()


func heal(amount: float) -> void:
	if dead:
		return
	hp = minf(max_hp(), hp + amount)
	hp_changed.emit(hp, max_hp())


func _physics_process(delta: float) -> void:
	if config == null or dead:
		return
	var dir := read_input()
	var top := config.player_max_speed * stats.move_mult
	if dir != Vector2.ZERO:
		facing = dir.normalized()
		velocity = velocity.move_toward(dir * top, config.player_accel * delta)
	else:
		velocity = velocity.move_toward(Vector2.ZERO, config.player_friction * delta)
	var base := velocity
	velocity += _knock
	move_and_slide()
	velocity = base
	_knock = _knock.move_toward(Vector2.ZERO, 900.0 * delta)
	_update_sprite(dir)
	_update_iframes(delta)
	moved.emit(velocity)


func _update_sprite(dir: Vector2) -> void:
	var anim := "run" if dir != Vector2.ZERO else "idle"
	if sprite.animation != anim:
		sprite.play(anim)
	if absf(facing.x) > 0.1:
		sprite.flip_h = facing.x < 0


func _update_iframes(delta: float) -> void:
	if _iframes <= 0.0:
		return
	_iframes -= delta
	# 무적 중 깜빡임
	sprite.visible = _iframes <= 0.0 or int(_iframes * 20.0) % 2 == 0
	if _iframes <= 0.0:
		sprite.visible = true
