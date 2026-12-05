class_name Player
extends CharacterBody2D
## 플레이어 이동. 8방향 + 가속/감속. 원점 = 발 위치 (y 정렬 기준).
## 그림: 0x72 영웅 스프라이트 (대기/달리기), 바라보는 방향으로 좌우 반전.

signal moved(velocity: Vector2)

var config: GameConfig
## 마지막으로 바라본 방향 (스킬 조준 기본값으로 쓸 예정)
var facing: Vector2 = Vector2.DOWN

var sprite: AnimatedSprite2D
var lantern: PointLight2D


func setup(cfg: GameConfig) -> void:
	config = cfg
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING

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
	sprite.centered = true
	# 영웅 그림(16x28)의 발끝이 원점에 오도록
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


func read_input() -> Vector2:
	return Input.get_vector("move_left", "move_right", "move_up", "move_down")


func _physics_process(delta: float) -> void:
	if config == null:
		return
	var dir := read_input()
	if dir != Vector2.ZERO:
		facing = dir.normalized()
		velocity = velocity.move_toward(dir * config.player_max_speed, config.player_accel * delta)
	else:
		velocity = velocity.move_toward(Vector2.ZERO, config.player_friction * delta)
	move_and_slide()
	_update_sprite(dir)
	moved.emit(velocity)


func _update_sprite(dir: Vector2) -> void:
	var anim := "run" if dir != Vector2.ZERO else "idle"
	if sprite.animation != anim:
		sprite.play(anim)
	if absf(facing.x) > 0.1:
		sprite.flip_h = facing.x < 0
