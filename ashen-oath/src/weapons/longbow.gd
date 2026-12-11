class_name Longbow
extends Weapon
## 장궁 (레인저 시작 무기): 가장 가까운 적에게 화살 — 적 1명을 더 꿰뚫는다. 여러 발이면 부채꼴.
## 갈래: 관통 화살(4명까지) / 연사(+1발, 패링 성공 시 즉시).

const RANGE := 230.0
## 0.19.5 밸런스: 관통 갈래도 끝까지가 아니라 4명까지 (후반에 너무 셌음)
const PIERCE_BRANCH := 4


func fire() -> bool:
	var t := enemies.nearest(player.body_center(), RANGE)
	if t == null:
		return false
	aim = (t.body_center() - player.body_center()).normalized()
	shoot(world, enemies, player.body_center(), aim, amount(), damage(), knockback(), PIERCE_BRANCH if has("pierce") else 1, def.stat("speed", level))
	Sfx.play("swing")
	return true


static func shoot(w: Node2D, en: EnemyManager, from: Vector2, dir: Vector2, n: int, dmg: float, knock: float, pierce: int, speed: float, ghost := false) -> void:
	for i in n:
		var spread := 0.0 if n == 1 else lerpf(-0.22, 0.22, float(i) / (n - 1))
		var a := Arrow.new()
		a.position = from
		a.velocity = dir.rotated(spread) * speed
		a.damage = dmg
		a.knockback = knock
		a.pierce = pierce
		a.enemies = en
		a.ghost = ghost
		w.add_child(a)
