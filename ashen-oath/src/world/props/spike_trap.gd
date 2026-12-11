class_name SpikeTrap
extends Interactable
## 가시 함정: 레버(이 노드)를 당기면 옆 3x3 바닥에서 가시가 솟아 위에 있는 적에게 계속 피해.
## 적을 끌어들인 뒤 발동하는 용도. 플레이어는 다치지 않는다.

const ACTIVE_TIME := 3.0
const COOLDOWN := 15.0
const TICK := 0.4
const DAMAGE := 18.0

## 가시 바닥 중심 (월드 좌표)과 반경
var area_center := Vector2.ZERO
var area_size := 48.0
var cd := 0.0
var active_t := 0.0
var _tick := 0.0
var _lever: Sprite2D
var _spikes: SpikeField


func _ready() -> void:
	prompt = "함정 발동"
	_lever = Sprite2D.new()
	_lever.texture = SpriteAtlas.texture("lever_left")
	_lever.position = Vector2(0, -8)
	add_child(_lever)


## 가시 그림은 바닥 층(floor_layer)에 따로 둔다 (캐릭터 아래에 그려지게)
func place_spikes(floor_layer: Node2D, center: Vector2) -> void:
	area_center = center
	_spikes = SpikeField.new()
	_spikes.position = center
	_spikes.size = area_size
	floor_layer.add_child(_spikes)


func can_use() -> bool:
	return cd <= 0.0 and active_t <= 0.0


func interact_by(_me: bool) -> void:
	active_t = ACTIVE_TIME
	cd = COOLDOWN
	_tick = 0.0
	_lever.texture = SpriteAtlas.texture("lever_right")
	_spikes.up = true
	Sfx.play("hit_heavy")


func _physics_process(delta: float) -> void:
	cd = maxf(0.0, cd - delta)
	if active_t <= 0.0:
		return
	active_t -= delta
	_tick -= delta
	if _tick <= 0.0 and not main.enemies.puppet:  # 손님 화면은 가시만 보여 주고 피해는 방장 화면에서
		_tick = TICK
		var half := area_size / 2.0
		var r := Rect2(area_center - Vector2(half, half), Vector2(area_size, area_size))
		for e in main.enemies.enemies.duplicate():
			if r.has_point(e.global_position):
				RunStats.src = "trap"
				e.take_damage(DAMAGE, Vector2.ZERO, 0.0)
	if active_t <= 0.0:
		_spikes.up = false
		_lever.texture = SpriteAtlas.texture("lever_left")


## 3x3 가시 타일 (내려가 있으면 어둡게)
class SpikeField extends Node2D:
	var size := 48.0
	var up := false
	var _frame := 0.0

	func _process(delta: float) -> void:
		_frame = minf(3.0, _frame + delta * 20.0) if up else maxf(0.0, _frame - delta * 12.0)
		queue_redraw()

	func _draw() -> void:
		var tex := SpriteAtlas.texture("floor_spikes_anim_f%d" % int(_frame))
		var n := int(size / 16.0)
		var o := -Vector2(size, size) / 2.0
		for y in n:
			for x in n:
				draw_texture(tex, o + Vector2(x, y) * 16.0)
		if up:
			draw_rect(Rect2(o, Vector2(size, size)), Color(1.6, 0.4, 0.3, 0.15))
