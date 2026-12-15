extends SceneTree
## 0.20.16 크레딧·라이선스 화면: 타이틀에서 열고 닫기, 그림 작가·OFL 전문·Godot 라이선스가 다 들어 있나, 뒤로 가기로 닫힘

var _fails := 0


func _check(ok: bool, what: String) -> void:
	print(("ok: " if ok else "FAIL: ") + what)
	if not ok:
		_fails += 1


func _initialize() -> void:
	GameState.records_path = "user://test_records_credits.cfg"
	RunSave.path = "user://test_run_credits.cfg"
	_run.call_deferred()


func _all_text(n: Node) -> String:
	var out := ""
	if n is Label:
		out += (n as Label).text + "\n"
	for c in n.get_children():
		out += _all_text(c)
	return out


func _run() -> void:
	var ofl := CreditsScreen.ofl_text()
	_check(ofl.contains("SIL OPEN FONT LICENSE") and ofl.contains("quiple"), "OFL 전문을 읽음 (%d자)" % ofl.length())
	var g := CreditsScreen.godot_text()
	_check(g.contains("Godot Engine contributors") and g.contains("Permission is hereby granted"), "Godot 라이선스 글")
	_check(g.contains("FreeType") and g.contains("Expat"), "서드파티 구성요소와 라이선스 전문 (%d자)" % g.length())
	var cfg := ConfigFile.new()
	cfg.load("res://export_presets.cfg")
	for i in 3:
		_check(str(cfg.get_value("preset.%d" % i, "include_filter", "")).contains("OFL.txt"), "내보내기 %d에 OFL.txt 포함" % i)

	var title: TitleScreen = (load("res://src/game/title.tscn") as PackedScene).instantiate()
	root.add_child(title)
	current_scene = title
	for i in 3:
		await process_frame
	_check(title.find_child("CreditsButton", true, false) != null, "타이틀에 크레딧 버튼")
	var t0 := Time.get_ticks_msec()
	title.open_credits()
	await process_frame
	await process_frame
	var cr: CreditsScreen = title._credits
	_check(cr != null, "크레딧 열림 (%d ms)" % (Time.get_ticks_msec() - t0))
	var txt := _all_text(cr)
	for who in ["0x72", "Superdark", "AnriTool", "Dajeki", "gelezo43", "Galmuri", "Godot Engine"]:
		_check(txt.contains(who), "크레딧에 " + who)
	_check(txt.contains("Reserved Font Name") and txt.contains("FreeType"), "화면에 OFL·서드파티 전문")
	_check(cr._scroll.get_v_scroll_bar().max_value > cr._scroll.size.y * 5, "길어서 넘겨 볼 수 있음")
	_check(not root.get_node("PlatformSetup").back_quits(title), "크레딧이 열려 있으면 뒤로 가기로 종료 안 함")
	root.get_node("PlatformSetup")._notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	for i in 4:
		await process_frame
	_check(title._credits == null, "뒤로 가기 = 크레딧 닫기")
	_check(root.get_node("PlatformSetup").back_quits(title), "닫은 뒤엔 다시 뒤로 = 종료")
	title.queue_free()
	await process_frame
	print("RESULT: %s (%d fail)" % ["PASS" if _fails == 0 else "FAIL", _fails])
	quit(0 if _fails == 0 else 1)
