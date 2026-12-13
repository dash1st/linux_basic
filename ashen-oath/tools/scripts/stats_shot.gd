extends SceneTree
## 0.19 화면 확인 (창 모드): 층 결과 화면 (협동 4명 비교표 포함, 동료 3명 몫은 꾸며 넣음)
## godot --path . -s res://tools/scripts/stats_shot.gd -- <png>


func _initialize() -> void:
	_run.call_deferred()


func _save(path: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path(path))
	print("saved ", path)


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	GameState.hero_id = "elementalist"
	var main: Main = (load("res://src/game/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	for i in 3:
		await physics_frame
	main.spawner.enabled = false
	for w in main.loadout.weapons.values():
		(w as Weapon).set_physics_process(false)
	main.loadout.add_weapon("lightning")
	for id in ["might", "might", "might", "focus", "focus", "armor", "sage_book"]:
		main.loadout.apply({"kind": "passive", "id": id})
	var sources := {main.loadout.weapons.keys()[0]: 1840.0, "lightning": 960.0, "skill": 610.0, "ring": 220.0, "other": 140.0}
	for k in sources:
		RunStats.dmg[k] = sources[k]
	RunStats.kills = {main.loadout.weapons.keys()[0]: 96, "lightning": 41, "skill": 22}
	RunStats.taken = 184.0
	RunStats.healed = 62.0
	main.kills = 171
	main.parries = 9
	main.level = 14
	# 동료 3명 (꾸밈)
	main.party = CoopParty.new()
	main.add_child(main.party)
	main.party.setup(main)
	Net.inst.players = {1: {"hero": "elementalist"}, 2: {"hero": "knight"}, 3: {"hero": "cleric"}, 4: {"hero": "shadow"}}
	var fake := [["P1 방패기사", "knight", 13, 3120, 140, 260, 12, 14, "방패 밀치기 Lv6"], ["P3 성직자", "cleric", 12, 1460, 61, 120, 410, 4, "성스러운 오라 Lv5"],
		["P4 그림자 사냥꾼", "shadow", 14, 4010, 188, 205, 30, 6, "단검 Lv7"]]
	for i in fake.size():
		var f: Array = fake[i]
		main.party.summaries[[2, 3, 4][i]] = {1: {"name": f[0], "color": Registry.hero(f[1]).color.to_html(), "lv": f[2], "dmg": f[3], "kills": f[4],
			"taken": f[5], "healed": f[6], "parries": f[7], "src": [[f[8], f[3] * 0.6, 0]], "passives": [], "stats": []}}
	main.stage_stats.open_floor(1, StageStatsScreen.summary(main, false))
	for i in 10:
		await process_frame
	await _save(a[0] if a.size() > 0 else "res://production/qa/evidence/stats_019.png")
	quit()
