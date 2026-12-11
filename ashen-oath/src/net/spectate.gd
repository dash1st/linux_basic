class_name Spectate
extends Node2D
## 협동에서 쓰러져 있는 동안 관전 (0.19): 카메라가 이 점을 따라간다.
## - 이동 키(휴대폰은 왼쪽 막대)나 마우스 왼쪽 끌기로 화면을 자유롭게 움직인다
## - 회피(스페이스 / 휴대폰 회피 버튼)를 누르면 다음 동료를 따라간다
## 동료가 일으켜 주면 Main이 finish()를 불러 다시 내 캐릭터를 따라간다.

static var active := false

const SPEED := 260.0

var main: Main
## 따라가는 동료 (null이면 자유 이동)
var follow: Node2D
var _layer: CanvasLayer
var _label: Label
var _idx := -1


func setup(m: Main) -> void:
	main = m
	active = true
	name = "Spectate"
	global_position = main.player.global_position
	main.camera.target = self
	_layer = CanvasLayer.new()
	_layer.layer = 8
	add_child(_layer)
	_label = UiKit.label("", 10, Color("8fe3ff"))
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_layer.add_child(_label)
	UiKit.place(_label, Vector2(0.5, 1), Vector2(-150, -74), Vector2(300, 14))


func _process(delta: float) -> void:
	var v := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	if v.length() > 0.15:
		follow = null
		global_position += v * SPEED * delta
	elif follow != null and is_instance_valid(follow):
		global_position = follow.global_position
	if Input.is_action_just_pressed("dodge"):
		next_partner()
	_clamp()
	var who := "자유 이동"
	if follow != null and is_instance_valid(follow):
		who = "%s 따라가는 중" % follow.hero.display_name
	_label.text = "관전 (%s) — 이동: 화면 움직이기 · 회피: 다음 동료" % who


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and (event as InputEventMouseMotion).button_mask & MOUSE_BUTTON_MASK_LEFT:
		follow = null
		global_position -= (event as InputEventMouseMotion).relative / maxf(main.camera.zoom.x, 0.1)


## 다음 살아 있는 동료를 따라간다 (없으면 자유 이동)
func next_partner() -> void:
	var ps: Array = main.party.partners().filter(func(p): return p.hp > 0.0)
	if ps.is_empty():
		ps = main.party.partners()
	if ps.is_empty():
		follow = null
		return
	_idx = (_idx + 1) % ps.size()
	follow = ps[_idx]


func on_partner_gone() -> void:
	if follow != null and not is_instance_valid(follow):
		follow = null


func _clamp() -> void:
	var r: Rect2 = main.dungeon.floor_rect()
	global_position = global_position.clamp(r.position, r.end)


func finish() -> void:
	active = false
	if is_instance_valid(main.camera):
		main.camera.target = main.player
	queue_free()


func _exit_tree() -> void:
	active = false
