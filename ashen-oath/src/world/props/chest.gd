class_name Chest
extends Interactable
## 보물 상자: 열면 카드 한 장(레벨업과 같은 선택지). 한 번만.

var opened := false
## 반지 상자 (미니보스): 보랏빛, 열면 반지 고르기
var ring := false
## 미믹 (2층부터 처음 상자 중 일부, Interactions가 시드로 정함): 겉모습은 같고, 열면 이빨을 드러내고 적이 된다.
## 쓰러뜨리면 그 자리에 진짜 상자가 떨어진다 (협동: 적과 상자는 방장이 만들고 손님에게 알림)
var mimic := false
const MIMIC := preload("res://assets/data/enemies/mimic.tres")
var _sprite: AnimatedSprite2D


func _ready() -> void:
	prompt = "반지 상자 열기" if ring else "상자 열기"
	_sprite = AnimatedSprite2D.new()
	_sprite.sprite_frames = SpriteAtlas.sprite_frames("chest", {"open": "chest_full_open_anim", "bite": "chest_mimic_open_anim", "empty": "chest_empty_open_anim"}, 12.0)
	_sprite.sprite_frames.set_animation_loop("bite", false)
	_sprite.sprite_frames.set_animation_loop("open", false)
	_sprite.position = Vector2(0, -8)
	_sprite.frame = 0
	add_child(_sprite)
	var light := PointLight2D.new()
	light.texture = LightTex.radial()
	light.color = Color(0.8, 0.5, 1.0) if ring else Color(1.0, 0.85, 0.4)
	if ring:
		_sprite.modulate = Color(1.1, 0.8, 1.5)
	light.energy = 0.6
	light.texture_scale = 0.25
	light.position = Vector2(0, -8)
	add_child(light)


func can_use() -> bool:
	return not opened


func mark_spent() -> void:
	spent = true
	opened = true
	queue_free()


func interact_by(me: bool) -> void:
	opened = true
	if mimic:
		_bite(me)
		return
	_sprite.play("open")
	Fx.ring(get_parent(), global_position - Vector2(0, 8), 18.0, Color(2.0, 1.7, 0.7), 0.3)
	Sfx.play("levelup")
	await get_tree().create_timer(0.25).timeout
	if is_instance_valid(main) and me:
		if ring:
			main.grant_ring_choice()
		else:
			main.grant_bonus_card("보물 상자!")
	# 0.20.2: 꺼낸 뒤엔 빈 상자로 잠시 남는다 (어디를 열었는지 보이게)
	if is_instance_valid(_sprite):
		_sprite.play("empty")
		_sprite.frame = _sprite.sprite_frames.get_frame_count("empty") - 1
		_sprite.pause()
		_sprite.modulate = Color(0.75, 0.72, 0.78)
	var tw := create_tween()
	tw.tween_interval(5.0)
	tw.tween_property(self, "modulate:a", 0.0, 0.5)
	tw.tween_callback(queue_free)


## 0.20.5: 미믹을 연 사람은 무조건 최대 체력의 이만큼을 물린다
const MIMIC_BITE := 0.1


## 미믹이 깨어남: 이빨 그림 → 상자는 사라지고 미믹(적)이 나온다. 층이 깊을수록 단단하다.
## 연 사람(me)은 무조건 최대 체력 10%를 물린다 (막기·구르기·방어와 상관없이, 쓰러지지는 않음)
func _bite(me: bool = false) -> void:
	_sprite.play("bite")
	Sfx.play("swing")
	Fx.text(get_parent(), global_position - Vector2(0, 26), "미믹이다!", Color("ff6a5a"), 11)
	if me and is_instance_valid(main) and main.player != null:
		main.player.lose_hp_pct(MIMIC_BITE)
		main.camera.shake(3.0)
	await get_tree().create_timer(0.45).timeout
	if not is_instance_valid(main):
		return
	if not main.is_coop_guest():
		var e := main.enemies.spawn(MIMIC, global_position)
		e.hp = MIMIC.max_hp * (1.0 + 0.45 * (main.floor_num - 1))
		e.spawn_hp = e.hp
		var at := global_position
		var ints := main.interactions
		main.enemies.enemy_killed.connect(func(dead: Enemy) -> void:
			if dead == e and is_instance_valid(ints):
				ints.spawn_chest(at), CONNECT_DEFERRED)
	queue_free()
