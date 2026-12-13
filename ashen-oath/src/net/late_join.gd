class_name LateJoin
## 판 도중 들어온 사람 따라잡기 (0.19 4인 플레이 피드백): 방장이 모두의 평균 레벨을 알려 주면
## 그 레벨까지 한꺼번에 올린다. 카드는 고를 수 있는 것 중 하나씩 자동으로 (모두를 멈추지 않게) —
## 새 무기보다 이미 가진 무기 강화를 먼저 고른다. 체력도 가득.


static func catch_up(main: Main, target: int) -> int:
	target = mini(target, LevelCap.MAX)
	if target <= main.level:
		return 0
	var n := 0
	while main.level < target and n < 40:
		main.level += 1
		n += 1
		var cs: Array[Dictionary] = main.loadout.roll_choices(3)
		if cs.is_empty():
			continue
		var pick: Dictionary = cs[0]
		for c in cs:
			if c.kind == "weapon_up" or c.kind == "weapon_branch":
				pick = c
				break
		main.loadout.apply(pick)
	main.xp = 0.0
	main.hud.set_xp(main.xp, main.config.xp_to_next(main.level), main.level)
	main.player.hp = main.player.max_hp()
	main.screen_fx.cutin("Lv %d까지 따라잡기!" % main.level, Color("8fe3ff"), 1.0)
	Fx.ring(main.fx_layer, main.player.body_center(), 40.0, Color(1.2, 2.0, 2.4), 0.5)
	Sfx.play("levelup")
	return n
