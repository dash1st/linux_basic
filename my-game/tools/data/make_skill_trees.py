"""Writes assets/data/constellation.tres: the four main-weapon skill trees of
design/combat-v6-skill-trees.md §2 (replaces make_constellation.py).

    python -P -E tools/data/make_skill_trees.py

Each tree: a free start node, then 5 tiers (BASIC, CORE, HEROES, MASTERY, ULTIMATE).
A skill group is a ranked base skill -> an enhancement (needs the base) -> two variants
(need the enhancement, only one of the two). Ultimates: one of the group "ult".
Layout (map units): tiers run top to bottom TIER_GAP apart; groups sit in columns.
The node order inside a tree is the build code's order: append, never reorder.
"""
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "assets" / "data" / "constellation.tres"

# Must match ConstellationNodeData.Effect / Kind / Region / Tier and Element.Type.
EFFECTS = """NONE DAMAGE RELOAD CALIBER BOUNCE MULTISHOT SUB_DAMAGE SUB_RATE WALL_HP WALL_REGEN
HERO_DAMAGE HERO_HP CRIT GOLD CHARGE CHARGE_POWER STATUS_POWER WEAK_BONUS ELEMENT BURN SPLASH
FIRE_PATCH SLOW FREEZE SHATTER CHAIN STUN STORM BREAKER IMPACT SIEGE SUB_SLOW SUB_PIERCE EMBER
PERMAFROST FLAME_PASS LIGHTNING_ROD MARK FROST_BARRAGE FOCUS_LENS COMMAND GLASS ONE_SHOT ECHO
COMMANDER ARTISAN FUSION BANNER BULWARK HERO_REGEN HELD_BONUS HERO_SKILL_CDR HERO_BLOCK
HERO_MARK BLAST_HEAL RESONANCE""".split()
KINDS = {"start": 0, "small": 1, "notable": 2, "keystone": 3}
REGIONS = """CENTER FROST FROST_CROSSBOW BALLISTA PHYSICAL HEROES WALL SHOCK TESLA FIRE
FLAMETHROWER""".split()
ELEMENTS = {"FIRE": 0, "FROST": 1, "SHOCK": 2, "PHYSICAL": 3}
TIERS = ["BASIC", "CORE", "HEROES", "MASTERY", "ULTIMATE"]
TIER_GAP = 420.0
COLUMN_GAP = 250.0


def s(name, desc, effect, **p):
    """A node spec: (name, description, effect, params)."""
    return (name, desc, effect, p)


def group(key, region, base, ranks, enh, var_a, var_b):
    return {"key": key, "region": region, "base": base, "ranks": ranks,
            "enh": enh, "a": var_a, "b": var_b}


def single(key, region, base, ranks):
    return {"key": key, "region": region, "base": base, "ranks": ranks}


# Shared groups.
def regen_group():
    return group("regen", "HEROES",
                 s("영웅 재생", "영웅 체력이 초당 1%씩 회복 (랭크당)", "HERO_REGEN", amount=0.01), 5,
                 s("응급 처치", "영웅이 받는 피해 -20%", "HERO_HP", amount=0.2),
                 s("철벽 수비", "근접 영웅이 적을 1마리 더 붙잡음", "HERO_BLOCK", count=1),
                 s("전투 함성", "영웅 피해 +25%", "HERO_DAMAGE", amount=0.25))


def hero_singles():
    return [single("hero_arms", "HEROES", s("영웅 무장", "영웅 피해 +8% (랭크당)", "HERO_DAMAGE", amount=0.08), 5),
            single("hero_armor", "HEROES", s("영웅 갑옷", "영웅이 받는 피해 -10% (랭크당)", "HERO_HP", amount=0.1), 3)]


def turret_group():
    return group("turret", "BALLISTA",
                 s("포탑 연계", "보조 무기 피해 +8% (랭크당)", "SUB_DAMAGE", amount=0.08), 5,
                 s("포탑 속사", "보조 무기 공격 속도 +15%", "SUB_RATE", amount=0.15),
                 s("관통 화살", "보조 무기 화살이 적 1명을 더 꿰뚫음", "SUB_PIERCE", count=1),
                 s("서리 화살촉", "보조 무기에 맞은 적이 30% 둔화 (1.5초)", "SUB_SLOW", amount=0.3, duration=1.5))


FIRE_EL = s("화염탄", "주무기가 화염 속성이 되고 맞은 적이 3초 동안 불탐", "ELEMENT", element="FIRE", burn=(2.0, 3.0))
FROST_EL = s("냉기탄", "주무기가 냉기 속성이 되고 맞은 적을 40% 둔화 (2초)", "ELEMENT", element="FROST", slow=(0.4, 2.0))
SHOCK_EL = s("전격탄", "주무기가 전격 속성이 되고 가까운 적 2명에게 50% 연쇄", "ELEMENT", element="SHOCK",
             chain=(2, 0.5, 140.0))
SHATTER = s("파쇄", "둔화·빙결된 적에게 피해 x1.3", "SHATTER", amount=1.3)
EMBER = s("잿불", "불타는 적에게 주무기 피해 +30%", "EMBER", amount=0.3)
PERMAFROST = s("영구 동토", "둔화·빙결된 적을 처치하면 주변에 그 적 최대 체력 30% 냉기 피해",
               "PERMAFROST", amount=0.3, reach=90.0)
SIEGE = s("공성", "체력 50% 넘는 적에게 피해 x1.4", "SIEGE", amount=1.4, threshold=0.5)
WEAK = s("급소 사냥", "약점 배율 +0.4", "WEAK_BONUS", amount=0.4)
COMMAND = s("엄호 사격", "영웅이 내가 마지막에 맞힌 적을 노리고 그 적에게 피해 +30%", "COMMAND", amount=0.3)
HERO_CDR = s("영웅 숙련", "영웅 스킬 대기 시간 -25%", "HERO_SKILL_CDR", amount=0.25)
GLASS = s("유리 대포", "주무기 피해 +60%. 대신 성벽 최대 체력 -40%", "GLASS", amount=0.6, threshold=0.4)
BANNER = s("영웅의 깃발", "영웅 피해·맷집 +50%. 대신 주무기 재장전 +25%", "BANNER", amount=0.5, threshold=0.25)

TREES = {
    "cannon": {
        "name": "대포", "start": "튕기는 포탄을 쏘는 대포의 시작 스킬",
        "tiers": [
            [group("blast", "PHYSICAL", s("포격", "주무기 피해 +6% (랭크당)", "DAMAGE", amount=0.06), 5,
                   s("중탄", "포탄 크기 +6px", "CALIBER", amount=6.0),
                   FIRE_EL,
                   s("충격탄", "맞은 적을 15% 확률로 0.8초 기절", "STUN", chance=0.15, duration=0.8)),
             group("ricochet", "SHOCK", s("도탄", "벽 반사 +1 (랭크당)", "BOUNCE", count=1), 2,
                   s("반사 조준", "치명타 확률 +8%", "CRIT", chance=0.08),
                   s("폭발 반사", "맞으면 주변 60px에 피해 40% 폭발", "SPLASH", reach=60.0, amount=0.4),
                   s("연쇄 반사", "맞으면 가까운 적 2명에게 50% 번개", "CHAIN", count=2, amount=0.5, reach=160.0))],
            [group("reload", "PHYSICAL", s("장전", "주무기 재장전 -5% (랭크당)", "RELOAD", amount=0.05), 5,
                   s("쌍포", "한 번에 포탄 +1", "MULTISHOT", count=1),
                   s("속사 포대", "주무기 재장전 -12%", "RELOAD", amount=0.12),
                   WEAK),
             group("charge", "TESLA", s("충전", "충전 시간 -10% (랭크당)", "CHARGE", amount=0.1), 3,
                   s("충전 강화", "충전 사격 피해 +30%", "CHARGE_POWER", amount=0.3),
                   SIEGE, FROST_EL)],
            [regen_group(),
             group("cover", "HEROES", s("협공", "영웅이 붙잡은 적에게 주무기 피해 +10% (랭크당)", "HELD_BONUS",
                                       amount=0.1), 5,
                   s("엄호 포격", "영웅이 내가 마지막에 맞힌 적을 노리고 그 적에게 피해 +30%", "COMMAND", amount=0.3),
                   s("영웅 표식", "영웅이 때린 적을 3초 표시, 주무기 피해 x1.3", "HERO_MARK", amount=1.3, duration=3.0),
                   HERO_CDR)] + hero_singles(),
            [group("focus", "FIRE", s("화력 집중", "치명타 확률 +4% (랭크당)", "CRIT", chance=0.04), 5,
                   SHATTER, EMBER, PERMAFROST),
             turret_group()],
            [GLASS, s("끝없는 반사", "반사·관통 무제한. 대신 반사·관통할 때마다 피해 -20%", "ECHO", amount=0.2),
             BANNER],
        ],
    },
    "crossbow": {
        "name": "쇠뇌", "start": "빠르게 볼트를 쏘는 쇠뇌의 시작 스킬",
        "tiers": [
            [group("rapid", "PHYSICAL", s("연사", "주무기 재장전 -6% (랭크당)", "RELOAD", amount=0.06), 5,
                   s("다발 사격", "한 번에 볼트 +1", "MULTISHOT", count=1),
                   FIRE_EL, SHOCK_EL),
             group("tips", "BALLISTA", s("날카로운 촉", "주무기 피해 +6% (랭크당)", "DAMAGE", amount=0.06), 5,
                   s("정조준", "치명타 확률 +10%", "CRIT", chance=0.1),
                   WEAK, SIEGE)],
            [group("hunter", "FROST", s("사냥꾼", "치명타 확률 +4% (랭크당)", "CRIT", chance=0.04), 5,
                   s("마비 독", "맞은 적을 12% 확률로 0.6초 기절", "STUN", chance=0.12, duration=0.6),
                   FROST_EL, SHATTER),
             group("aimed", "TESLA", s("충전 사격", "충전 시간 -10% (랭크당)", "CHARGE", amount=0.1), 3,
                   s("관통 일격", "충전 사격 피해 +30%", "CHARGE_POWER", amount=0.3),
                   s("산탄", "한 번에 볼트 +1", "MULTISHOT", count=1),
                   s("밀쳐내기", "맞은 적을 40px 밀어냄", "IMPACT", reach=40.0))],
            [regen_group(),
             group("support", "HEROES", s("지원 사격", "영웅이 붙잡은 적에게 주무기 피해 +10% (랭크당)",
                                         "HELD_BONUS", amount=0.1), 5,
                   s("사냥 표식", "영웅이 때린 적을 3초 표시, 주무기 피해 x1.35", "HERO_MARK", amount=1.35,
                     duration=3.0),
                   COMMAND, HERO_CDR)] + hero_singles(),
            [turret_group(),
             group("elements", "FIRE", s("원소 강화", "화상·둔화·폭발·연쇄 위력 +12% (랭크당)", "STATUS_POWER",
                                        amount=0.12), 5,
                   PERMAFROST, EMBER,
                   s("폭풍", "연쇄 대상 3명, 튈 때마다 번개", "STORM", count=3, amount=0.5, reach=170.0))],
            [s("단 한 발", "주무기 피해 x3. 대신 내 탄이 화면에 하나뿐일 때만 쏠 수 있음", "ONE_SHOT", amount=3.0),
             s("지휘관", "보조 무기 공격 속도 +50%, 보조 칸 +1. 대신 주무기 피해 -30%", "COMMANDER",
               amount=0.5, threshold=0.3),
             BANNER],
        ],
    },
    "mortar": {
        "name": "박격포", "start": "멀리 포탄을 떨어뜨리는 박격포의 시작 스킬",
        "tiers": [
            [group("shell", "PHYSICAL", s("포격", "주무기 피해 +6% (랭크당)", "DAMAGE", amount=0.06), 5,
                   s("확산 폭발", "맞으면 주변 70px에 피해 40% 폭발", "SPLASH", reach=70.0, amount=0.4),
                   s("소이탄", "처치한 자리에 3초 동안 불길", "FIRE_PATCH", amount=3.0, duration=3.0, reach=70.0),
                   FROST_EL),
             group("battery", "WALL", s("장전", "주무기 재장전 -6% (랭크당)", "RELOAD", amount=0.06), 5,
                   s("쌍포", "한 번에 포탄 +1", "MULTISHOT", count=1),
                   s("충격파", "맞은 적을 50px 밀어냄", "IMPACT", reach=50.0),
                   s("기절탄", "맞은 적을 20% 확률로 0.8초 기절", "STUN", chance=0.2, duration=0.8))],
            [group("barrage", "TESLA", s("충전", "충전 시간 -10% (랭크당)", "CHARGE", amount=0.1), 3,
                   s("융단 폭격", "충전 사격 피해 +40%", "CHARGE_POWER", amount=0.4),
                   SIEGE, s("정밀 포격", "치명타 확률 +12%", "CRIT", chance=0.12)),
             group("napalm", "FIRE", s("원소 강화", "화상·둔화·폭발·연쇄 위력 +12% (랭크당)", "STATUS_POWER",
                                      amount=0.12), 5,
                   FIRE_EL, EMBER, SHOCK_EL)],
            [regen_group(),
             group("joint", "HEROES", s("협공 포격", "영웅이 붙잡은 적에게 주무기 피해 +12% (랭크당)", "HELD_BONUS",
                                       amount=0.12), 5,
                   s("의무 포탄", "폭발 범위 안의 영웅이 체력 8% 회복", "BLAST_HEAL", amount=0.08),
                   s("철벽 진지", "근접 영웅이 적을 1마리 더 붙잡음", "HERO_BLOCK", count=1),
                   COMMAND)] + hero_singles(),
            [turret_group(),
             group("focus", "FROST", s("화력 집중", "치명타 확률 +4% (랭크당)", "CRIT", chance=0.04), 5,
                   SHATTER, WEAK, PERMAFROST)],
            [GLASS, s("장인", "충전 시간 절반, 충전 사격 피해 x5. 대신 꾹 눌러 연사 불가", "ARTISAN",
                      amount=5.0, threshold=0.5),
             s("철벽", "성벽이 초당 2% 회복, 맞으면 가까운 적에게 반격. 대신 처치 골드 -50%", "BULWARK",
               amount=0.02, threshold=0.5)],
        ],
    },
    "crystal": {
        "name": "마력 수정", "start": "광선을 쏘는 마력 수정의 시작 스킬",
        "tiers": [
            [group("beam", "SHOCK", s("광선 강화", "주무기 피해 +6% (랭크당)", "DAMAGE", amount=0.06), 5,
                   s("집중", "치명타 확률 +10%", "CRIT", chance=0.1),
                   FIRE_EL, FROST_EL),
             group("lance", "TESLA", s("충전", "충전 시간 -10% (랭크당)", "CHARGE", amount=0.1), 3,
                   s("창 강화", "충전 사격 피해 +40%", "CHARGE_POWER", amount=0.4),
                   SHOCK_EL, SIEGE)],
            [group("arcane", "FIRE", s("원소 강화", "화상·둔화·폭발·연쇄 위력 +12% (랭크당)", "STATUS_POWER",
                                      amount=0.12), 5,
                   SHATTER, EMBER,
                   s("연쇄 광선", "맞으면 가까운 적 2명에게 50% 번개", "CHAIN", count=2, amount=0.5, reach=160.0)),
             group("precision", "FROST", s("정조준", "치명타 확률 +4% (랭크당)", "CRIT", chance=0.04), 5,
                   WEAK,
                   s("마비 광선", "맞은 적을 10% 확률로 0.6초 기절", "STUN", chance=0.1, duration=0.6),
                   s("빙결", "맞은 적을 12% 확률로 1초 얼림", "FREEZE", chance=0.12, duration=1.0))],
            [regen_group(),
             group("resonance", "HEROES", s("공명", "영웅이 붙잡은 적에게 주무기 피해 +10% (랭크당)", "HELD_BONUS",
                                           amount=0.1), 5,
                   s("공명 충전", "영웅이 스킬을 쓰면 수정이 바로 식고 3초간 광선 피해 x1.5", "RESONANCE",
                     amount=3.0),
                   s("영웅 숙련", "영웅 스킬 대기 시간 -30%", "HERO_SKILL_CDR", amount=0.3),
                   s("영웅 표식", "영웅이 때린 적을 3초 표시, 주무기 피해 x1.3", "HERO_MARK", amount=1.3,
                     duration=3.0))] + hero_singles(),
            [turret_group(),
             group("bastion", "WALL", s("성벽 결정", "성벽 최대 체력 +1 (랭크당)", "WALL_HP", count=1), 3,
                   s("재생 결정", "성벽이 초당 최대 체력 0.4% 회복", "WALL_REGEN", amount=0.004),
                   s("전리품", "처치 골드 +20%", "GOLD", amount=0.2),
                   s("집속 렌즈", "발리스타가 있으면 광선이 가까운 적 2명에게 갈라짐", "FOCUS_LENS",
                     count=2, amount=0.35, reach=160.0))],
            [s("원소 융합", "가진 원소 중 적의 약점을 골라 맞힘. 대신 약점 배율 -0.5", "FUSION", amount=0.5),
             s("장인", "충전 시간 절반, 충전 사격 피해 x5. 대신 꾹 눌러 연사 불가", "ARTISAN",
               amount=5.0, threshold=0.5),
             BANNER],
        ],
    },
}


def build():
    nodes = []
    for main_id, tree in TREES.items():
        def add(node_id, spec, kind, region, tier, pos, ranks=1, requires="", grp="", cost=1, links=()):
            name, desc, effect, params = spec
            nodes.append({"id": f"{main_id}_{node_id}", "name": name, "desc": desc, "kind": kind,
                          "region": region, "tier": tier, "pos": pos, "ranks": ranks,
                          "requires": f"{main_id}_{requires}" if requires else "", "group": grp,
                          "cost": cost, "effect": effect, "params": dict(params), "main": main_id,
                          "links": [f"{main_id}_{l}" for l in links]})
        add("start", (tree["name"], tree["start"], "NONE", {}), "start", "CENTER", 0, (0.0, -260.0))
        for tier, entries in enumerate(tree["tiers"]):
            y = tier * TIER_GAP
            if tier == 4:
                xs = [(i - (len(entries) - 1) / 2) * COLUMN_GAP for i in range(len(entries))]
                for i, spec in enumerate(entries):
                    add(f"ult_{i}", spec, "keystone", "CENTER", tier, (xs[i], y + 60.0), grp="ult", cost=2)
                continue
            xs = [(i - (len(entries) - 1) / 2) * COLUMN_GAP for i in range(len(entries))]
            for i, g in enumerate(entries):
                key, x = g["key"], xs[i]
                add(key, g["base"], "small", g["region"], tier, (x, y), ranks=g["ranks"])
                if "enh" not in g:
                    continue
                add(f"{key}_enh", g["enh"], "notable", g["region"], tier, (x, y + 120.0),
                    requires=key, links=[key])
                add(f"{key}_a", g["a"], "notable", g["region"], tier, (x - 62.0, y + 250.0),
                    requires=f"{key}_enh", grp=f"{key}_var", links=[f"{key}_enh"])
                add(f"{key}_b", g["b"], "notable", g["region"], tier, (x + 62.0, y + 250.0),
                    requires=f"{key}_enh", grp=f"{key}_var", links=[f"{key}_enh"])
    return nodes


def fmt(value):
    return repr(value) if isinstance(value, float) else str(value)


def write(nodes):
    lines = [f'[gd_resource type="Resource" script_class="ConstellationData" load_steps={len(nodes) + 3} format=3]',
             "",
             '[ext_resource type="Script" path="res://src/tech/constellation_data.gd" id="data_script"]',
             '[ext_resource type="Script" path="res://src/tech/constellation_node_data.gd" id="node_script"]',
             ""]
    for node in nodes:
        p = node["params"]
        lines.append(f'[sub_resource type="Resource" id="n_{node["id"]}"]')
        lines.append('script = ExtResource("node_script")')
        lines.append(f'id = &"{node["id"]}"')
        lines.append(f'display_name = "{node["name"]}"')
        lines.append(f'description = "{node["desc"]}"')
        lines.append(f'kind = {KINDS[node["kind"]]}')
        lines.append(f'region = {REGIONS.index(node["region"])}')
        lines.append(f'position = Vector2({node["pos"][0]:.1f}, {node["pos"][1]:.1f})')
        links = ", ".join(f'&"{l}"' for l in node["links"])
        lines.append(f'links = Array[StringName]([{links}])')
        if node["kind"] == "start":
            lines.append(f'start_main = &"{node["main"]}"')
        lines.append(f'cost = {node["cost"]}')
        lines.append(f'tree_main = &"{node["main"]}"')
        lines.append(f'tier = {node["tier"]}')
        lines.append(f'max_rank = {node["ranks"]}')
        if node["requires"]:
            lines.append(f'requires = &"{node["requires"]}"')
        if node["group"]:
            lines.append(f'group = &"{node["main"]}_{node["group"]}"')
        lines.append(f'effect = {EFFECTS.index(node["effect"])}')
        if "element" in p:
            lines.append(f'element = {ELEMENTS[p["element"]]}')
        if "slow" in p:
            p["threshold"], p["duration"] = p["slow"]
        if "burn" in p:
            p["threshold"], p["duration"] = p["burn"]
        if "chain" in p:
            p["count"], p["threshold"], p["reach"] = p["chain"]
        for field in ("amount", "count", "chance", "duration", "reach", "threshold"):
            if field in p:
                lines.append(f"{field} = {fmt(p[field])}")
        lines.append("")
    refs = ", ".join(f'SubResource("n_{n["id"]}")' for n in nodes)
    lines += ["[resource]", 'script = ExtResource("data_script")',
              f'nodes = Array[ExtResource("node_script")]([{refs}])', ""]
    OUT.write_text("\n".join(lines), encoding="utf-8")


def main():
    nodes = build()
    write(nodes)
    for main_id in TREES:
        tree = [n for n in nodes if n["main"] == main_id]
        total = sum(n["ranks"] * n["cost"] for n in tree if n["kind"] != "start" and not n["group"])
        total += sum(n["cost"] for n in tree if n["group"] and n["id"].endswith("_a"))
        total += 2
        print(f"{main_id}: {len(tree)} nodes, about {total} TP to fill one path")
    print(f"{len(nodes)} nodes -> {OUT.relative_to(ROOT)}")


if __name__ == "__main__":
    main()
