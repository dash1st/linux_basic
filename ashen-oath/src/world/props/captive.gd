class_name Captive
extends Interactable
## 사슬에 묶인 사람 (0.20.2, NPC 시트). 2층부터 층마다 Interactions.captive_chance 확률로 하나.
## 풀어 주면 사람마다 다른 보답을 하고 떠난다. 대신 숨어 있던 적이 덮친다 (매복, 방장·혼자만 만듦).
##   마을 사람 = 아이템 하나 · 공주 = 반지 상자 · 왕 = 잿불 · 주교 = 분노 가득 · 수녀 = 체력 가득
## 협동: 보답은 풀어 준 사람만 (반지 상자는 모두가 볼 수 있게 방장이 놓음)

const MIN_FLOOR := 2
const AMBUSH := 5
## [그림, 이름, 고마움 말, 보답 설명]
const KINDS := {
	"villager": ["npc_villager", "마을 사람", "살았다…! 이거라도 받아요", "아이템"],
	"villager_f": ["npc_villager_f", "마을 아낙", "고마워요! 가진 건 이것뿐이라", "아이템"],
	"princess": ["npc_princess", "공주", "용사님! 왕실의 반지를 드릴게요", "반지 상자"],
	"king": ["npc_king", "왕", "짐의 목숨값이다. 잿불을 받아라", "잿불 +60"],
	"bishop": ["npc_bishop", "주교", "맹세의 불길이 그대와 함께하길", "분노 가득"],
	"nun": ["npc_nun", "수녀", "상처를 돌봐 드릴게요", "체력 가득"],
}
const ORDER := ["villager", "villager_f", "villager", "nun", "bishop", "princess", "king"]

var kind := "villager"
var freed := false
var _npc: NpcSprite
var _t := 0.0
var _cry_t := 2.0


func _ready() -> void:
	var k: Array = KINDS[kind]
	prompt = "%s 풀어 주기 → %s (매복 주의)" % [k[1], k[3]]
	_npc = NpcSprite.make(k[0])
	_npc.modulate = Color(0.8, 0.78, 0.85)
	add_child(_npc)


func can_use() -> bool:
	return not freed


func interact_by(me: bool) -> void:
	if freed:
		return
	freed = true
	var k: Array = KINDS[kind]
	_npc.modulate = Color.WHITE
	queue_redraw()
	Sfx.play("levelup")
	Fx.text(get_parent(), global_position - Vector2(0, 44), k[2], Color("ffe9a8"), 9)
	if me and main != null:
		var p := main.player
		match kind:
			"princess":
				pass  # 반지 상자는 아래에서 방장이
			"king":
				main.combo_embers += 60  # 판이 끝날 때 잿불에 더해짐
				Fx.text(get_parent(), p.body_center() - Vector2(0, 24), "잿불 +60", Color("ffb36b"))
			"bishop":
				main.skills.add_rage(main.config.rage_max)
				Fx.text(get_parent(), p.body_center() - Vector2(0, 24), "분노 가득", Color("ff7a6a"))
			"nun":
				p.heal(p.max_hp())
				Fx.text(get_parent(), p.body_center() - Vector2(0, 24), "체력 가득", Color("8fd8ff"))
			_:
				var got := main.items.grant_random()
				Fx.text(get_parent(), p.body_center() - Vector2(0, 24), ItemDefs.title(got) if got != "" else "체력 회복", Color("d9b4ff"))
				if got == "":
					p.heal(30.0)
	if main != null and not main.is_coop_guest():
		if kind == "princess":
			main.interactions.spawn_ring_chest.call_deferred(global_position + Vector2(22, 0))
		_ambush.call_deferred()
	_leave()


## 숨어 있던 적 AMBUSH마리가 둘레에서 덮친다 (지금 웨이브에서 나올 수 있는 적)
func _ambush() -> void:
	if main == null or not is_instance_valid(main):
		return
	Fx.text(get_parent(), global_position - Vector2(0, 58), "매복이다!", Color("ff6a5a"), 10)
	for i in AMBUSH:
		var q := global_position + Vector2.from_angle(TAU * i / AMBUSH + 0.4) * 70.0
		if not main.dungeon.is_blocked(q, 6.0):
			if not main.enemies.full():
				main.enemies.spawn(main.spawner.pick_def(), q)


## 고마워하고 깡충 뛰어 사라진다
func _leave() -> void:
	var tw := create_tween()
	tw.tween_property(_npc, "position:y", -10.0, 0.18).set_ease(Tween.EASE_OUT)
	tw.tween_property(_npc, "position:y", 0.0, 0.18).set_ease(Tween.EASE_IN)
	tw.tween_interval(1.2)
	tw.tween_property(_npc, "modulate:a", 0.0, 0.8)
	tw.tween_callback(queue_free)


func _process(delta: float) -> void:
	if freed:
		return
	_t += delta
	_cry_t -= delta
	# 가까이 오면 가끔 도와 달라고 외친다
	if _cry_t <= 0.0 and main != null and main.player.global_position.distance_to(global_position) < 200.0:
		_cry_t = 5.0
		Fx.text(get_parent(), global_position - Vector2(0, 40), "살려 주세요!", Color("e9e4f0"), 8)
	queue_redraw()


func _draw() -> void:
	if freed:
		return
	# 사슬: 양옆 말뚝에서 몸통으로
	var chain := Color(0.62, 0.6, 0.66)
	for side in [-1.0, 1.0]:
		var post := Vector2(side * 14.0, -2.0)
		draw_rect(Rect2(post + Vector2(-1.5, -14), Vector2(3, 14)), Color(0.35, 0.28, 0.22))
		var to := Vector2(side * 4.0, -14.0)
		for i in 5:
			var p: Vector2 = post.lerp(to, i / 4.0) + Vector2(0, -8.0 - sin(i / 4.0 * PI) * -2.0)
			draw_circle(p, 1.2, chain)
