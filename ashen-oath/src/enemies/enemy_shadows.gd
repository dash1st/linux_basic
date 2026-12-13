class_name EnemyShadows
extends Node2D
## 적 그림자를 한 노드가 한꺼번에 그린다 (0.20.7).
## 예전엔 적마다 그림자 Sprite2D — 그림자 그림과 적 그림이 번갈아 나와 적 하나에 그리기 호출이 하나 더 들었다
## (적 120마리면 +120). 이제 그림자는 모두 그리기 한 번, 적보다 아래(Actors 바로 앞)에.

## 적 쪽에 남겨 두는 그림자 정보 (예전 Sprite2D와 같은 이름: visible·scale·modulate·position)
class Info:
	var visible := true
	var scale := Vector2.ONE
	var modulate := Color(0, 0, 0, 0.45)
	var position := Vector2(0, -1)

var manager: EnemyManager
var _tex: Texture2D


func _ready() -> void:
	_tex = DungeonFloor._shadow_texture()


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	if manager == null:
		return
	var base := _tex.get_size()
	for e: Enemy in manager.enemies:
		if not is_instance_valid(e) or not e.visible or e._shadow == null or not e._shadow.visible:
			continue
		var sh: Info = e._shadow
		var size := base * sh.scale
		var c := sh.modulate
		c.a *= e.modulate.a
		if c.a <= 0.01:
			continue
		draw_texture_rect(_tex, Rect2(e.global_position + sh.position - size / 2.0, size), false, c)
