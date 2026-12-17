extends SceneTree
## 0.20.18 레벨업·서약 카드 글자가 카드 밖으로 나가지 않나: 나올 수 있는 카드를 모두 만들어 실제 배치로 잰다
## (새 무기·무기 강화 모든 레벨·갈래·진화·패시브·반지·서약·회복)

var _fails := 0


func _check(ok: bool, what: String) -> void:
	print(("ok: " if ok else "FAIL: ") + what)
	if not ok:
		_fails += 1


func _initialize() -> void:
	_run.call_deferred()


func _all_cards() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for id: String in Registry.WEAPONS:
		var def: WeaponDef = Registry.WEAPONS[id]
		out.append({kind = "weapon_new", id = id, title = def.display_name, desc = def.description, icon = def.icon, level = 1})
		for lv in range(2, def.max_level + 1):
			var desc := def.level_desc(lv)
			if lv >= def.max_level and Evolutions.LIST.has(id):
				var pd: PassiveDef = Registry.PASSIVES[Evolutions.passive_for(id)]
				desc += " · 최대! %s 있으면 진화" % pd.display_name
			out.append({kind = "weapon_up", id = id, title = def.display_name, desc = desc, icon = def.icon, level = lv})
		if WeaponTree.LIST.has(id):
			for bi in 2:
				var b: Array = WeaponTree.LIST[id][bi]
				out.append({kind = "weapon_branch", id = id, branch = bi, title = "%s: %s" % [def.display_name, b[0]],
					desc = "갈래 %s — %s" % ["AB"[bi], b[1]], icon = def.icon, level = WeaponTree.BRANCH_LEVEL})
		# 0.22 2차 갈래 카드 (가장 긴 설명: "다음 레벨 2차 갈림길 (진화: …)" 붙은 Lv4 카드도)
		if DeepTree.LIST.has(id):
			for bi in 2:
				for di in 2:
					var d: Array = DeepTree.options(id, bi)[di]
					out.append({kind = "weapon_branch", tier = 2, id = id, branch = di, title = "%s: %s" % [def.display_name, d[0]],
						desc = "2차 갈래 — %s" % d[1], icon = def.icon, level = DeepTree.LEVEL})
				if Evolutions.LIST.has(id):
					var e2: Array = Evolutions.LIST[id]
					var v := DeepTree.evo_variant(id, bi)
					out.append({kind = "evolve", id = id, title = v[0], desc = "진화! %s · %s" % [e2[2], v[1]], icon = def.icon, level = 0})
			if Evolutions.LIST.has(id):
				out.append({kind = "weapon_up", id = id, title = def.display_name, icon = def.icon, level = DeepTree.LEVEL - 1,
					desc = def.level_desc(DeepTree.LEVEL - 1) + " · 다음 레벨 2차 갈림길 (진화: %s)" % (Registry.PASSIVES[Evolutions.passive_for(id)] as PassiveDef).display_name})
		if Evolutions.LIST.has(id):
			var e: Array = Evolutions.LIST[id]
			out.append({kind = "evolve", id = id, title = e[1], desc = "진화! " + e[2], icon = Evolutions.icon_for(id, def.icon), level = 0})
	for id: String in Registry.PASSIVES:
		var pd: PassiveDef = Registry.PASSIVES[id]
		out.append({kind = "passive", id = id, title = pd.display_name, desc = pd.desc(), icon = pd.icon, level = pd.max_level})
	for r: Array in Rings.LIST:
		out.append({kind = "ring", id = r[0], title = r[1], desc = r[2], icon = "", texture = ProcArt.ring_texture(r[3]), level = 0})
	for id: String in OathEvent.LIST:
		var o: Array = OathEvent.LIST[id]
		out.append({kind = "oath", id = id, title = o[0], icon = "skull", desc = "손해: %s\n보상: %s\n지키면 잿불 +%d" % [o[1], o[2], OathEvent.EMBERS]})
	out.append({kind = "heal", id = "heal", title = "회복", desc = "체력 30 회복", icon = "flask_big_red", level = 0})
	return out


func _run() -> void:
	var scr := LevelUpScreen.new()
	root.add_child(scr)
	await process_frame
	var cards := _all_cards()
	var bad := []
	var i := 0
	while i < cards.size():
		var batch: Array[Dictionary] = []
		for k in 3:
			if i + k < cards.size():
				batch.append(cards[i + k])
		scr.open(batch, 5)
		for f in 3:
			await process_frame
		for k in batch.size():
			var b: Button = scr._buttons[k]
			var card := b.get_global_rect()
			for l in b.find_children("*", "Label", true, false):
				var lab := l as Label
				var r := lab.get_global_rect()
				# 실제로 그려지는 글 높이 (줄 수 × 줄 높이)
				var lines := lab.get_line_count()
				var h := lines * lab.get_line_height() + maxi(0, lines - 1) * lab.get_theme_constant("line_spacing")
				var text_w := lab.get_theme_font("font").get_string_size(lab.text.split("\n")[0], HORIZONTAL_ALIGNMENT_LEFT, -1, lab.get_theme_font_size("font_size")).x
				var wide := lab.autowrap_mode == TextServer.AUTOWRAP_OFF and text_w > card.size.x - 8.0
				if r.position.x < card.position.x - 0.5 or r.end.x > card.end.x + 0.5 or r.position.y + h > card.end.y - 2.0 or wide:
					bad.append("%s「%s」 %s (글 %dx%d, 카드 %dx%d)" % [batch[k].kind, batch[k].title, lab.text.replace("\n", " / ").left(30),
						text_w, r.position.y + h - card.position.y, card.size.x, card.size.y])
		i += 3
	for s in bad:
		print("  넘침: ", s)
	_check(bad.is_empty(), "카드 %d장 모두 글자가 카드 안 (%d장 넘침)" % [cards.size(), bad.size()])
	print("RESULT: %s (%d fail)" % ["PASS" if _fails == 0 else "FAIL", _fails])
	quit(0 if _fails == 0 else 1)
