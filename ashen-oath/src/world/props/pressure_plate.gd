class_name PressurePlate
extends Interactable
## 발판 스위치 (0.20.3, 0x72 button_red/blue). 층마다 Interactions.plate_chance 확률로 빨강·파랑 한 쌍.
## 밟으면 HOLD초 동안 눌려 있다. 둘이 함께 눌리면 숨은 지하실로 가는 사다리(Hatch)가 열린다.
## 혼자면 달려서 HOLD초 안에, 협동이면 둘이 하나씩 밟으면 쉽다. 방장이 판정 (손님은 "plate"로 알림)

const HOLD := 7.0
const STEP := 9.0

var color := "red"
var other: PressurePlate
var down_t := 0.0
var solved := false
var _spr: Sprite2D
var _was_on := false


func _ready() -> void:
	prompt = ""
	_spr = Sprite2D.new()
	_spr.texture = SpriteAtlas.texture("button_%s_up" % color)
	_spr.position = Vector2(0, -2)
	add_child(_spr)



func can_use() -> bool:
	return false  # 밟는 것 (F로 쓰지 않음)


func _physics_process(delta: float) -> void:
	if main == null:
		return
	if down_t > 0.0 and not solved:
		down_t -= delta
		if down_t <= 0.0:
			_show(false)
	var on := main.player.global_position.distance_to(global_position) < STEP and not main.player.dead
	if on and not _was_on and not solved:
		if main.is_coop_guest():
			Net.inst.send(Net.inst.host_id, "plate", [net_id])
			_show(true)
		else:
			press()
	_was_on = on
	queue_redraw()


## 방장·혼자: 눌림. 짝도 눌려 있으면 풀림
func press() -> void:
	if solved:
		return
	down_t = HOLD
	_show(true)
	Sfx.play("ping")
	if main.coop != null and not main.is_coop_guest():
		Net.inst.send(0, "plate", [net_id])
	if other != null and other.down_t > 0.0:
		solved = true
		other.solved = true
		Fx.text(get_parent(), global_position.lerp(other.global_position, 0.5) - Vector2(0, 30), "어딘가 바닥이 열렸다!", Color("ffe9a8"), 9)
		Sfx.play("levelup")
		if not main.is_coop_guest():
			main.interactions._add(Hatch.new(), main.interactions.hatch_spot(global_position.lerp(other.global_position, 0.5)))


## 손님: 방장이 알려 준 눌림 (그림만)
func show_down() -> void:
	down_t = HOLD
	_show(true)


func _show(on: bool) -> void:
	_spr.texture = SpriteAtlas.texture("button_%s_%s" % [color, "down" if on else "up"])


func _draw() -> void:
	# 눌린 동안 남은 시간 고리, 짝이 있는 쪽을 가리키는 점선
	if down_t > 0.0 and not solved:
		draw_arc(Vector2(0, -2), 11.0, -PI / 2, -PI / 2 + TAU * down_t / HOLD, 24, Color(1.0, 0.9, 0.5, 0.8), 1.5)
		if other != null:
			var d := (other.global_position - global_position).normalized()
			for i in 3:
				draw_circle(d * (16.0 + i * 6.0) + Vector2(0, -2), 1.2, Color(1.0, 0.9, 0.5, 0.7 - i * 0.2))
