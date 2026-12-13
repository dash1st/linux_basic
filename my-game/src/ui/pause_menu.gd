class_name PauseMenu
extends CanvasLayer
## Pause overlay (design/combat-v3.md §8, story-025-flow-polish): dimmed field, a wooden
## panel titled 일시정지 and two buttons, 계속하기 (resume) and 그만하기 (end the run and
## see the result). It keeps processing while the tree is paused. Display and input
## only: it emits resume_requested / quit_requested and Main pauses and resumes.

## 계속하기 was tapped.
signal resume_requested
## 그만하기 was tapped.
signal quit_requested

const PANEL_TEXTURE: Texture2D = preload("res://assets/sprites/cartoon/panel.svg")
## Screen pixels per art pixel of the wooden panels.
const PIXEL_SCALE := 4.0
## Palette colours (tools/sprites/make_sprites.py).
const YELLOW := Color(1.0, 0.84, 0.43)
const WHITE := Color(0.96, 0.96, 0.96)
const OUTLINE := Color(0.1, 0.11, 0.17)
const DIM_COLOR := Color(0.1, 0.11, 0.17, 0.7)
## Panel rect (px) and button size.
const PANEL_RECT := Rect2(120.0, 420.0, 480.0, 400.0)
const BUTTON_SIZE := Vector2(360.0, 92.0)


func _ready() -> void:
	layer = 11
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	var root := Control.new()
	root.size = Vector2(720.0, 1280.0)
	add_child(root)
	var dim := ColorRect.new()
	dim.color = DIM_COLOR
	dim.size = root.size
	root.add_child(dim)
	UiKit.add_panel(root, PANEL_TEXTURE, PANEL_RECT, PIXEL_SCALE)
	UiKit.add_label(root, tr("일시정지"), Rect2(PANEL_RECT.position + Vector2(0.0, 24.0),
		Vector2(PANEL_RECT.size.x, 80.0)), 56, YELLOW, OUTLINE, HORIZONTAL_ALIGNMENT_CENTER)
	var x: float = PANEL_RECT.position.x + (PANEL_RECT.size.x - BUTTON_SIZE.x) * 0.5
	var resume: Button = UiKit.add_tile(root, PANEL_TEXTURE, Rect2(Vector2(x, PANEL_RECT.position.y + 140.0),
		BUTTON_SIZE), PIXEL_SCALE)
	UiKit.add_label(resume, tr("계속하기"), Rect2(Vector2.ZERO, BUTTON_SIZE), 40, YELLOW, OUTLINE,
		HORIZONTAL_ALIGNMENT_CENTER)
	resume.pressed.connect(_on_resume_pressed)
	var quit: Button = UiKit.add_tile(root, PANEL_TEXTURE, Rect2(Vector2(x, PANEL_RECT.position.y + 260.0),
		BUTTON_SIZE), PIXEL_SCALE)
	UiKit.add_label(quit, tr("그만하기"), Rect2(Vector2.ZERO, BUTTON_SIZE), 40, WHITE, OUTLINE,
		HORIZONTAL_ALIGNMENT_CENTER)
	quit.pressed.connect(_on_quit_pressed)


## Shows the menu.
func open() -> void:
	visible = true


## True while the menu is up.
func is_open() -> bool:
	return visible


func _on_resume_pressed() -> void:
	visible = false
	resume_requested.emit()


func _on_quit_pressed() -> void:
	visible = false
	quit_requested.emit()
