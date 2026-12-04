class_name UiKit
extends RefCounted
## Small static builders for the code-built overlays (pause menu, first-run guide):
## wooden pixel panels, flat buttons on a panel and outlined Galmuri labels (the
## project theme's font). No state.
## Implements: story-025-flow-polish (design/combat-v3.md §8).


## A wooden NinePatch panel at [param rect] in [param parent], drawn at [param pixel_scale].
static func add_panel(parent: Control, texture: Texture2D, rect: Rect2, pixel_scale: float) -> NinePatchRect:
	var panel := NinePatchRect.new()
	panel.texture = texture
	panel.patch_margin_left = 3
	panel.patch_margin_top = 3
	panel.patch_margin_right = 3
	panel.patch_margin_bottom = 3
	panel.position = rect.position
	panel.size = rect.size / pixel_scale
	panel.scale = Vector2(pixel_scale, pixel_scale)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(panel)
	return panel


## A flat button at [param rect] in [param parent] with a wooden panel behind its content.
static func add_tile(parent: Control, texture: Texture2D, rect: Rect2, pixel_scale: float) -> Button:
	var button := Button.new()
	button.flat = true
	button.focus_mode = Control.FOCUS_NONE
	button.position = rect.position
	button.size = rect.size
	add_panel(button, texture, Rect2(Vector2.ZERO, rect.size), pixel_scale)
	parent.add_child(button)
	return button


## An outlined label at [param rect] in [param parent] (ignores the mouse).
static func add_label(parent: Control, text: String, rect: Rect2, font_size: int, color: Color,
		outline: Color, align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var label := Label.new()
	label.text = text
	label.position = rect.position
	label.size = rect.size
	label.horizontal_alignment = align
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_color_override(&"font_color", color)
	label.add_theme_color_override(&"font_outline_color", outline)
	label.add_theme_constant_override(&"outline_size", maxi(font_size / 4, 1))
	label.add_theme_font_size_override(&"font_size", font_size)
	parent.add_child(label)
	return label
