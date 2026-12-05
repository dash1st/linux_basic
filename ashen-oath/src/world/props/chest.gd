class_name Chest
extends Interactable
## 보물 상자: 열면 카드 한 장(레벨업과 같은 선택지). 한 번만.

var opened := false
var _sprite: AnimatedSprite2D


func _ready() -> void:
	prompt = "상자 열기"
	_sprite = AnimatedSprite2D.new()
	_sprite.sprite_frames = SpriteAtlas.sprite_frames("chest", {"open": "chest_full_open_anim"}, 12.0)
	_sprite.sprite_frames.set_animation_loop("open", false)
	_sprite.position = Vector2(0, -8)
	_sprite.frame = 0
	add_child(_sprite)
	var light := PointLight2D.new()
	light.texture = LightTex.radial()
	light.color = Color(1.0, 0.85, 0.4)
	light.energy = 0.6
	light.texture_scale = 0.25
	light.position = Vector2(0, -8)
	add_child(light)


func can_use() -> bool:
	return not opened


func interact() -> void:
	opened = true
	_sprite.play("open")
	Fx.ring(get_parent(), global_position - Vector2(0, 8), 18.0, Color(2.0, 1.7, 0.7), 0.3)
	Sfx.play("levelup")
	await get_tree().create_timer(0.25).timeout
	if is_instance_valid(main):
		main.grant_bonus_card("보물 상자!")
	var tw := create_tween()
	tw.tween_interval(1.5)
	tw.tween_property(self, "modulate:a", 0.0, 0.5)
	tw.tween_callback(queue_free)
