extends SceneTree
## 0.20.1 보스방 테스트: 보스 시간 → 문(보스는 아직), 문 → 따로 된 방(팔각형·기둥 6·물건 없음)에서 보스,
## 보스를 잡으면 계단 → 다음 층은 보통 모양, 아무도 안 들어가면 저절로, 6층 잿빛 군주가 움직임,
## 문 없이 그 자리에서 나오는 보스도 벽 안에 생기지 않음 (모든 층 모양)

var _fails := 0
var main: Main
var p: Player


func _initialize() -> void:
	GameState.records_path = "user://test_records_bossroom.cfg"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(GameState.records_path))
	_run.call_deferred()


func _check(cond: bool, msg: String) -> void:
	print(("ok: " if cond else "FAIL: ") + msg)
	if not cond:
		_fails += 1


func _frames(n: int) -> void:
	for i in n:
		await physics_frame


func _until(cond: Callable, max_frames: int) -> bool:
	for i in max_frames:
		if cond.call():
			return true
		if main != null and main.level_up.visible:
			main.level_up._pick(0)  # 레벨업·서약 카드는 첫 장
		await physics_frame
	return cond.call()


func _start() -> void:
	if main != null:
		main.queue_free()
		await _frames(2)
	main = (load("res://src/game/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	await _frames(3)
	p = main.player
	p._iframes = 99999.0
	main.spawner.enabled = false


func _run() -> void:
	BossRoom.auto_wait = 999.0
	await _start()
	main.floor_t = main.config.floor_time
	await _frames(3)
	_check(is_instance_valid(main.boss_room.door) and main.boss == null and main.phase == Main.Phase.WAVES, "보스 시간: 보스방 문이 열리고 보스는 아직")
	_check(main.hud.boss_timer_label.text.begins_with("보스방으로"), "HUD: 보스방으로 남은 초 (%s)" % main.hud.boss_timer_label.text)
	var door := main.boss_room.door
	_check(not main.dungeon.is_blocked(door.global_position, 20.0) and door.global_position.distance_to(p.global_position) < 130.0, "문은 플레이어 가까이, 막히지 않은 자리")
	main.gems.drop(p.global_position + Vector2(300, 0), 5.0)
	var xp_before: float = main.xp
	door.interact()
	var inside := await _until(func(): return main.boss_room.inside and is_instance_valid(main.boss) and p.input_enabled, 240)
	_check(inside and main.dungeon.layout == "arena", "문 → 보스방 (arena)에서 보스")
	_check(main.dungeon.obstacles.size() == 6 and main.dungeon.lava_cells.is_empty(), "보스방: 기둥 6개, 용암 없음")
	_check(main.interactions.items.is_empty() and main.gems.gems.is_empty() and main.xp > xp_before, "보스방엔 물건 없음, 남은 보석은 먹고 들어감")
	_check(is_instance_valid(main.boss) and not main.dungeon.is_blocked(main.boss.global_position, 12.0) and not main.dungeon.is_blocked(p.global_position, 6.0), "보스·플레이어 모두 트인 자리")
	_check(main.enemies.enemies.size() == 1, "들어갈 때 일반 적은 정리 (%d)" % main.enemies.enemies.size())
	var b := main.boss
	b.take_damage(9e9, Vector2.RIGHT, 0.0)
	var cleared := await _until(func(): return main.phase == Main.Phase.CLEARED and main.interactions.items.any(func(it): return it is Stairs), 300)
	_check(cleared, "보스를 잡으면 보스방에 계단")
	main.next_floor()
	var down := await _until(func(): return main.floor_num == 2 and p.input_enabled, 400)
	_check(down and main.dungeon.layout != "arena" and not main.boss_room.inside and main.boss_room.door == null, "다음 층은 보통 모양 (%s)" % main.dungeon.layout)

	# 아무도 안 들어가면 저절로
	BossRoom.auto_wait = 0.5
	main.floor_t = main.config.floor_time
	var auto := await _until(func(): return main.boss_room.inside and is_instance_valid(main.boss), 300)
	_check(auto, "문을 안 써도 시간이 지나면 보스방으로")

	# 6층 잿빛 군주: 보스방에서 움직인다
	BossRoom.auto_wait = 0.0
	await _start()
	main._build_floor(6)
	await _frames(3)
	main.floor_t = main.config.floor_time
	var in6 := await _until(func(): return main.boss_room.inside and is_instance_valid(main.boss) and p.input_enabled, 300)
	_check(in6 and main.boss is AshenLord, "6층: 보스방에서 잿빛 군주")
	if in6:
		var lord := main.boss
		p.global_position = lord.global_position + Vector2(0, 120)
		var from := lord.global_position
		var moved := 0.0
		for i in 360:
			await physics_frame
			moved = maxf(moved, lord.global_position.distance_to(from))
		_check(moved > 20.0, "잿빛 군주가 움직임 (%.0fpx)" % moved)

	# 문 없이 그 자리에서: 모든 층 모양에서 벽 안에 안 생김
	BossRoom.enabled = false
	var bad := 0
	var tries := 0
	for kind in FloorLayout.KINDS:
		for s in 4:
			main.boss_room.reset()
			main.phase = Main.Phase.WAVES
			main.boss = null
			main.enemies.clear()
			main.dungeon.rebuild(9000 + s * 77, kind)
			var c := main.dungeon.center()
			# 벽 가까이 선 플레이어
			p.global_position = c
			for k in 60:
				var q := c + Vector2.from_angle(k * 0.37) * (40.0 + k * 9.0)
				if not main.dungeon.is_blocked(q, 6.0) and main.dungeon.is_blocked(q, 30.0):
					p.global_position = q
					break
			var bb := main.start_boss()
			tries += 1
			if main.dungeon.is_blocked(bb.global_position, 10.0):
				bad += 1
				print("  막힘: %s 시드 %d @ %s" % [kind, s, bb.global_position])
			main.boss = null
			main.hud.show_boss(null)
			main.enemies.clear()
			await _frames(1)
	_check(bad == 0, "그 자리에서 나온 보스도 벽 안에 안 생김 (%d / %d)" % [bad, tries])
	BossRoom.enabled = true
	BossRoom.auto_wait = BossRoom.DOOR_WAIT

	print("RESULT: %s (%d fail)" % ["PASS" if _fails == 0 else "FAIL", _fails])
	quit(0 if _fails == 0 else 1)
