class_name Longbow
extends Weapon
## 장궁 (레인저 시작 무기): 가장 가까운 적에게 화살 — 적 2명을 꿰뚫는다. 여러 발이면 부채꼴.
## 갈래: 관통 화살(끝까지 꿰뚫음) / 연사(+2발, 패링 성공 시 즉시).

const RANGE := 230.0


func fire() -> bool:
	var t := enemies.nearest(player.body_center(), RANGE)
	if t == null:
		return false
	aim = (t.body_center() - player.body_center()).normalized()
	shoot(world, enemies, player.body_center(), aim, amount(), damage(), knockback(), 99 if has("pierce") else 2, def.stat("speed", level))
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
