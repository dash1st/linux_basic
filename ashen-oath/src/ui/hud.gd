class_name Hud
extends CanvasLayer
## M0 디버그 HUD: 조작 안내, 좌표, FPS. F3으로 디버그 정보 토글.

var player: Player
var _hint: Label
var _debug: Label


func setup(p: Player) -> void:
	player = p
	_hint = _make_label(Vector2(6, 252))
	_hint.text = "잿빛 던전의 맹세 · M0  |  WASD/방향키 이동"
	_debug = _make_label(Vector2(6, 4))


func _make_label(pos: Vector2) -> Label:
	var l := Label.new()
	l.position = pos
	l.add_theme_font_size_override("font_size", 12)
	l.add_theme_color_override("font_color", Color("e8e2d0"))
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	l.add_theme_constant_override("outline_size", 2)
	add_child(l)
	return l


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_F3:
		_debug.visible = not _debug.visible


func _process(_delta: float) -> void:
	if player == null or not _debug.visible:
		return
	_debug.text = "x %d  y %d  속도 %d  fps %d" % [
		int(player.global_position.x), int(player.global_position.y),
		int(player.velocity.length()), int(Engine.get_frames_per_second())]
