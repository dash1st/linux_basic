class_name StoryDirector
extends Node
## 0.21 판 안의 이야기 연출 (main.gd를 키우지 않게 따로): 층이 바뀌면 층 이야기 카드(StoryBanner),
## 층 보스가 처음 나오면 보스 한 마디, 정복하면 엔딩(StoryScreen). 화면 없는 테스트(headless)에선 엔딩을 건너뛴다.

## 카드를 띄우기 전 기다림: 층 이름 컷인(약 1초)이 다 사라진 뒤에 (1층 시작에 컷인·카드·안내가 한꺼번에 떠 붐볐다 — 점검 5번)
const DELAY := 1.8

## 테스트용: headless에서도 연출 (-1 자동, 1 켬, 0 끔)
static var force := -1

var main: Main
var _floor := -1
var _boss: Node = null
var _wait := -1.0
var banner: StoryBanner


static func attach(m: Main) -> StoryDirector:
	var d := StoryDirector.new()
	d.name = "StoryDirector"
	d.main = m
	m.add_child(d)
	return d


## 엔딩 같은 긴 연출을 할까 (화면 없는 테스트에선 안 함)
static func cinematic() -> bool:
	if force >= 0:
		return force == 1
	return DisplayServer.get_name() != "headless"


func _process(delta: float) -> void:
	if main == null or main.player == null:
		return
	if main.floor_num != _floor:
		_floor = main.floor_num
		_wait = DELAY
	if _wait >= 0.0:
		_wait -= delta
		if _wait < 0.0 and main.phase == Main.Phase.WAVES:
			banner = StoryBanner.show_floor(main)
	if main.boss != _boss:
		_boss = main.boss
		if _boss != null and is_instance_valid(_boss):
			StoryBanner.boss_quote(main, _boss as Node2D)


## 정복 엔딩 (판이 멈춘 채로). 다 보면 돌아온다
func ending() -> void:
	if not cinematic():
		return
	var coop := main.coop != null
	var sprites: Array = [main.player.hero.sprite]
	if main.party != null:
		for p in main.party.partners():
			if is_instance_valid(p) and p.get("hero") != null:
				sprites.append(p.hero.sprite)
	var trial := main.trial and not coop
	if trial:  # 여섯 맹세: 엔딩 마지막 장에 여섯 직업이 함께 선다
		sprites = [main.player.hero.sprite]
		for id in TitleScreen.HERO_ORDER:
			if id != main.player.hero.id:
				sprites.append(Registry.hero(id).sprite)
	var pages: Array = (Story.ENDING_COOP if coop else Story.ENDING_TRIAL if trial else Story.ENDING_SOLO).duplicate(true)
	var last: Array = pages[pages.size() - 1]
	if last[1] == "":
		last[1] = Story.EPILOGUE.get(main.player.hero.id, "")
	var s := StoryScreen.play(main, pages, sprites)
	Story.mark("ending_coop" if coop else "ending_trial" if trial else "ending_solo")
	await s.finished
