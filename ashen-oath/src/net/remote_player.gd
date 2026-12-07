class_name RemotePlayer
extends Node2D
## 다른 사람의 캐릭터 (보여 주기만). 받은 상태(위치·방향·움직임·구르기)를 부드럽게 따라간다.
## 원점 = 발 위치 → actors(y 정렬)에 둔다.

var peer_id := 0
var hero: HeroDef
var sprite: AnimatedSprite2D
var target := Vector2.ZERO
var facing := Vector2.RIGHT
var moving := false
var rolling := false
var hp := 1.0
var max_hp := 1.0
## 상태 칸용: 레벨, 분노 비율(0~1)
var net_level := 1
var net_rage := 0.0
var _label: Label
var _got := false


func setup(id: int, hero_def: HeroDef, label: String) -> void:
	peer_id = id
	hero = hero_def
	var shadow := Sprite2D.new()
	shadow.texture = DungeonFloor._shadow_texture()
	shadow.modulate = Color(0, 0, 0, 0.5)
	shadow.position = Vector2(0, -1)
	add_child(shadow)
	sprite = AnimatedSprite2D.new()
	sprite.sprite_frames = SpriteAtlas.sprite_frames(hero.sprite, {
		"idle": hero.sprite + "_idle_anim",
		"run": hero.sprite + "_run_anim",
	}, 10.0)
	var h := sprite.sprite_frames.get_frame_texture("idle", 0).get_height()
	sprite.position = Vector2(0, -h / 2.0 + 1)
	sprite.play("idle")
	add_child(sprite)
	var light := PointLight2D.new()
	light.texture = LightTex.radial()
	light.color = hero.color
	light.energy = 0.6
	light.texture_scale = 0.45
	light.position = Vector2(0, -10)
	add_child(light)
	_label = UiKit.label(label, 8, hero.color)
	_label.position = Vector2(-20, -h - 12)
	_label.size = Vector2(40, 10)
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(_label)


func _ready() -> void:
	# 자리를 정한 뒤(add_child 전 position 지정) 그 자리를 목표로 — 상태를 받기 전엔 (0,0)으로 끌려가던 버그
	target = position


## Net으로 받은 상태
func apply(data: Dictionary) -> void:
	target = data.get("p", target)
	facing = data.get("f", facing)
	moving = data.get("m", false)
	rolling = data.get("r", false)
	hp = data.get("hp", hp)
	max_hp = data.get("mhp", max_hp)
	net_level = data.get("lv", net_level)
	net_rage = data.get("rg", net_rage)
	if not _got:
		_got = true
		position = target  # 첫 상태는 바로 그 자리로


func _process(delta: float) -> void:
	# 받은 자리로 부드럽게 (멀리 떨어지면 바로)
	if position.distance_to(target) > 80.0:
		position = target
	else:
		position = position.lerp(target, clampf(delta * 15.0, 0.0, 1.0))
	var anim := "run" if moving or rolling else "idle"
	if sprite.animation != anim:
		sprite.play(anim)
	if absf(facing.x) > 0.1:
		sprite.flip_h = facing.x < 0
	sprite.rotation = (sprite.rotation + delta * 20.0) if rolling and hero.roll_spin else 0.0
	sprite.modulate = Color(0.6, 0.6, 0.65) if hp <= 0.0 else Color.WHITE
