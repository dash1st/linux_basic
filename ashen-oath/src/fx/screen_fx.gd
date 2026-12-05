class_name ScreenFx
extends CanvasLayer
## 화면 전체 연출: 번쩍임, 가장자리 색(비네트), 가운데 큰 글자(컷인).

var _flash: ColorRect
var _vignette: TextureRect
var _cutin: Label
var _fade: ColorRect
var _flash_tw: Tween
var _vig_tw: Tween
var _cut_tw: Tween


func _ready() -> void:
	layer = 5
	process_mode = Node.PROCESS_MODE_ALWAYS
	_vignette = TextureRect.new()
	_vignette.texture = _vignette_texture()
	_vignette.stretch_mode = TextureRect.STRETCH_SCALE
	_vignette.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_vignette.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_vignette.modulate.a = 0.0
	add_child(_vignette)
	_vignette.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	_flash = ColorRect.new()
	_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_flash.color = Color(1, 1, 1, 0)
	add_child(_flash)
	_flash.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	_fade = ColorRect.new()
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fade.color = Color(0, 0, 0, 0)
	add_child(_fade)
	_fade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	_cutin = UiKit.label("", 24, UiKit.GOLD)
	_cutin.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_cutin.visible = false
	add_child(_cutin)
	UiKit.wide(_cutin, 100.0, 30.0)


func flash(color: Color = Color.WHITE, duration: float = 0.12) -> void:
	if _flash_tw:
		_flash_tw.kill()
	_flash.color = color
	_flash_tw = create_tween().set_ignore_time_scale()
	_flash_tw.tween_property(_flash, "color:a", 0.0, duration)


## 가장자리를 color로 물들였다가 hold초 뒤 서서히 걷힌다
func vignette(color: Color, hold: float, fade: float = 0.4) -> void:
	if _vig_tw:
		_vig_tw.kill()
	_vignette.self_modulate = Color(color.r, color.g, color.b)
	_vig_tw = create_tween().set_ignore_time_scale()
	_vig_tw.tween_property(_vignette, "modulate:a", color.a, 0.1)
	_vig_tw.tween_interval(hold)
	_vig_tw.tween_property(_vignette, "modulate:a", 0.0, fade)


## 화면을 검게 (층 이동). await 가능
func fade_out(time: float) -> void:
	var tw := create_tween().set_ignore_time_scale()
	tw.tween_property(_fade, "color:a", 1.0, time)
	await tw.finished


func fade_in(time: float) -> void:
	var tw := create_tween().set_ignore_time_scale()
	tw.tween_property(_fade, "color:a", 0.0, time)
	await tw.finished


func cutin(text: String, color: Color = UiKit.GOLD, duration: float = 0.5) -> void:
	if _cut_tw:
		_cut_tw.kill()
	_cutin.text = text
	_cutin.add_theme_color_override("font_color", color)
	_cutin.visible = true
	_cutin.modulate.a = 1.0
	_cutin.pivot_offset = _cutin.size / 2.0
	_cutin.scale = Vector2(1.8, 1.8)
	_cut_tw = create_tween().set_ignore_time_scale()
	_cut_tw.tween_property(_cutin, "scale", Vector2.ONE, 0.12).set_trans(Tween.TRANS_BACK)
	_cut_tw.tween_interval(duration)
	_cut_tw.tween_property(_cutin, "modulate:a", 0.0, 0.2)
	_cut_tw.tween_callback(func(): _cutin.visible = false)


static func _vignette_texture() -> GradientTexture2D:
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 0))
	g.set_color(1, Color(1, 1, 1, 0.85))
	g.set_offset(0, 0.55)
	var t := GradientTexture2D.new()
	t.gradient = g
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(1.05, 0.5)
	t.width = 128
	t.height = 72
	return t
