class_name Minimap
extends Control
## 오른쪽 위 작은 지도: 바닥 테두리·기둥, 나(흰 점), 동료(직업 색), 보스·미니보스, 계단, 안 연 상자, 적(어두운 빨강).
## 초당 10번만 다시 그린다.

const SIZE := Vector2(64, 48)

var main: Main
var _t := 0.0
var _blink := 0.0


func setup(m: Main) -> void:
	main = m
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = SIZE
	size = SIZE


func _process(delta: float) -> void:
	_blink += delta
	_t -= delta
	if _t <= 0.0:
		_t = 0.1
		queue_redraw()


func _to_map(p: Vector2, r: Rect2) -> Vector2:
	return (p - r.position) / r.size * SIZE


func _draw() -> void:
	if main == null or main.dungeon == null:
		return
	var r := main.dungeon.floor_rect()
	draw_rect(Rect2(Vector2.ZERO, SIZE), Color(0.05, 0.04, 0.07, 0.72))
	draw_rect(Rect2(Vector2.ZERO, SIZE), Color(0.55, 0.5, 0.42, 0.8), false, 1.0)
	draw_texture_rect(main.dungeon.map_texture(), Rect2(Vector2.ZERO, SIZE), false)
	for o in main.dungeon.obstacles:
		var a := _to_map(o.position, r)
		var b := _to_map(o.end, r)
		draw_rect(Rect2(a, (b - a).max(Vector2.ONE)), Color(0.35, 0.32, 0.3, 0.8))
	# 적: 많으면 한 점씩 (보스는 따로)
	for e in main.enemies.enemies:
		if not is_instance_valid(e) or e.dead or e is Boss:
			continue
		draw_rect(Rect2(_to_map(e.global_position, r), Vector2.ONE), Color(0.75, 0.2, 0.2, 0.7))
	# 상자·계단·제단
	for it in main.interactions.items:
		if not is_instance_valid(it):
			continue
		var p := _to_map(it.global_position, r)
		if it is Stairs:
			var on := fmod(_blink, 0.6) < 0.4
			draw_rect(Rect2(p - Vector2(2, 2), Vector2(4, 4)), UiKit.GOLD if on else Color(0.6, 0.5, 0.2))
		elif it is Chest and not (it as Chest).opened:
			draw_rect(Rect2(p - Vector2(1, 1), Vector2(2, 2)), Color("ffd34d"))
		elif it is Merchant and (it as Merchant).waiting():
			draw_rect(Rect2(p - Vector2(1.5, 1.5), Vector2(3, 3)), Color("7dffa0"))
		elif it is BloodAltar and it.can_use():
			draw_rect(Rect2(p - Vector2(1, 1), Vector2(2, 2)), Color("ff5a7a"))
	# 보스·미니보스
	for e in main.enemies.enemies:
		if is_instance_valid(e) and e is Boss and not e.dead and not e.untargetable:
			var mini := (e as Boss).is_mini
			draw_circle(_to_map(e.global_position, r), 2.0 if mini else 3.0, Color("ff9a5a") if mini else Color("e05aff"))
	# 동료가 찍은 핑
	if main.ping != null:
		for item: Array in main.ping.marker_items():
			if fmod(_blink, 0.4) < 0.25:
				draw_rect(Rect2(_to_map(item[0], r) - Vector2(1.5, 1.5), Vector2(3, 3)), item[1])
	# 동료
	for rp in main.remotes.values():
		if is_instance_valid(rp):
			var c: Color = rp.hero.color
			if rp.hp <= 0.0:
				c = Color(0.6, 0.6, 0.65) if fmod(_blink, 0.5) < 0.25 else Color("ff6b6b")
			draw_circle(_to_map(rp.global_position, r), 2.0, Color.BLACK)
			draw_circle(_to_map(rp.global_position, r), 1.5, c)
	# 나
	var me := _to_map(main.player.global_position, r)
	draw_circle(me, 2.0, Color.BLACK)
	draw_circle(me, 1.5, Color.WHITE)
	# 지금 화면에 보이는 범위
	var cam := main.camera
	if cam != null:
		var view := get_viewport_rect().size / cam.zoom
		var c0 := _to_map(cam.get_screen_center_position() - view / 2.0, r)
		var c1 := _to_map(cam.get_screen_center_position() + view / 2.0, r)
		draw_rect(Rect2(c0, c1 - c0), Color(1, 1, 1, 0.25), false, 1.0)
