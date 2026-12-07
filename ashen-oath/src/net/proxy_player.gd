class_name ProxyPlayer
extends Player
## 방장 화면의 손님 캐릭터 대역. 적이 노리고 때릴 수 있는 진짜 Player지만 직접 움직이지 않는다:
## 손님이 보낸 상태(위치·방향·구르기·은신·체력)를 따라가고, 맞으면 피해를 손님에게 보내 손님 쪽에서 회피·패링·막기를 판정한다.

var peer_id := 0
var target := Vector2.ZERO
var remote_rolling := false
var _got := false
var _label: Label
## 상태 칸용: 손님 쪽 최대 체력·레벨·분노 비율
var remote_max_hp := 100.0
var net_level := 1
var net_rage := 0.0


func setup_proxy(cfg: GameConfig, hero_def: HeroDef, id: int, label: String) -> void:
	setup(cfg, PlayerStats.new(), hero_def)
	peer_id = id
	input_enabled = false
	lantern.color = hero_def.color
	lantern.energy = 0.6
	_label = UiKit.label(label, 8, hero_def.color)
	_label.position = Vector2(-20, -40)
	_label.size = Vector2(40, 10)
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(_label)


func _ready() -> void:
	target = global_position


func apply(data: Dictionary) -> void:
	target = data.get("p", target)
	facing = data.get("f", facing)
	remote_rolling = data.get("r", false)
	stealth = data.get("st", false)
	hp = data.get("hp", hp)
	remote_max_hp = data.get("mhp", remote_max_hp)
	net_level = data.get("lv", net_level)
	net_rage = data.get("rg", net_rage)
	dead = hp <= 0.0
	if not _got:
		_got = true
		global_position = target
	var moving: bool = data.get("m", false)
	var anim := "run" if moving or remote_rolling else "idle"
	if sprite.animation != anim:
		sprite.play(anim)
	if absf(facing.x) > 0.1:
		sprite.flip_h = facing.x < 0
	sprite.modulate = Color(0.55, 0.55, 0.6) if dead else (Color(1, 1, 1, 0.45) if stealth else Color.WHITE)


func _physics_process(delta: float) -> void:
	if global_position.distance_to(target) > 80.0:
		global_position = target
	else:
		global_position = global_position.lerp(target, clampf(delta * 15.0, 0.0, 1.0))


func is_rolling() -> bool:
	return remote_rolling


## 맞으면 손님에게 넘긴다. 결과는 손님 쪽에서 정해지므로 여기선 "맞음"으로 둔다
func hurt(amount: float, from: Vector2 = Vector2.INF, attacker: Node = null) -> int:
	if dead:
		return Hit.NONE
	var atk_id := 0
	var proj_id := 0
	if attacker is Enemy:
		atk_id = (attacker as Enemy).net_id
	elif attacker is EnemyProjectile:
		proj_id = CoopSync.proj_net_id(attacker as EnemyProjectile)
	Net.inst.send(peer_id, "hurt", [amount, from, atk_id, proj_id])
	return Hit.TAKEN


func heal(amount: float) -> void:
	Net.inst.send(peer_id, "heal", [amount])
