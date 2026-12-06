"""Writes assets/data/constellation.tres: the constellation tree of
design/combat-v5-constellation.md §2 (about 100 stars on a round map).

    python tools/data/make_constellation.py

Layout: a centre ring of 10 stars, 10 regions as spokes (7 stars each, keystone on
the rim for 8 of them), 6 link notables between regions and 4 main-weapon start
stars on the rim. The node order is the build code's bit order: append new stars
at the end, never reorder.
"""
import math
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "assets" / "data" / "constellation.tres"

# Must match ConstellationNodeData.Effect / Kind / Region and Element.Type.
EFFECTS = """NONE DAMAGE RELOAD CALIBER BOUNCE MULTISHOT SUB_DAMAGE SUB_RATE WALL_HP WALL_REGEN
HERO_DAMAGE HERO_HP CRIT GOLD CHARGE CHARGE_POWER STATUS_POWER WEAK_BONUS ELEMENT BURN SPLASH
FIRE_PATCH SLOW FREEZE SHATTER CHAIN STUN STORM BREAKER IMPACT SIEGE SUB_SLOW SUB_PIERCE EMBER
PERMAFROST FLAME_PASS LIGHTNING_ROD MARK FROST_BARRAGE FOCUS_LENS COMMAND GLASS ONE_SHOT ECHO
COMMANDER ARTISAN FUSION BANNER BULWARK""".split()
KINDS = {"start": 0, "small": 1, "notable": 2, "keystone": 3}
REGIONS = """CENTER FROST FROST_CROSSBOW BALLISTA PHYSICAL HEROES WALL SHOCK TESLA FIRE
FLAMETHROWER""".split()
ELEMENTS = {"FIRE": 0, "FROST": 1, "SHOCK": 2, "PHYSICAL": 3}


def small(name, desc, effect, **params):
    return ("small", name, desc, effect, params)


def notable(name, desc, effect, **params):
    return ("notable", name, desc, effect, params)


def keystone(name, desc, effect, **params):
    return ("keystone", name, desc, effect, params)


# Common small stars.
DMG = small("화력", "주무기 피해 +5%", "DAMAGE", amount=0.05)
RLD = small("장전", "주무기 재장전 -4%", "RELOAD", amount=0.04)
SUBD = small("포탑 화력", "보조 무기 피해 +8%", "SUB_DAMAGE", amount=0.08)
SUBR = small("포탑 속사", "보조 무기 공격 속도 +6%", "SUB_RATE", amount=0.06)
STAT = small("원소 강화", "화상·둔화·폭발·연쇄 위력 +15%", "STATUS_POWER", amount=0.15)
CRIT = small("정조준", "치명타 확률 +4%", "CRIT", chance=0.04)
HDMG = small("영웅 무장", "영웅 피해 +8%", "HERO_DAMAGE", amount=0.08)
HHP = small("영웅 갑옷", "영웅이 받는 피해 -10%", "HERO_HP", amount=0.10)
WHP = small("성벽 보강", "성벽 최대 체력 +1", "WALL_HP", count=1)
GOLD = small("전리품", "처치 골드 +8%", "GOLD", amount=0.08)
CHG = small("집중", "충전 시간 -10%", "CHARGE", amount=0.10)

# Region order clockwise from the top (36° apart). Each region: ring star, then
# slots a (300), b/c (390, ∓55), d/e (480, ∓55), f (570), g (660), keystone (770).
REGION_SPECS = [
    ("FROST", small("냉기 조준", "치명타 확률 +3%", "CRIT", chance=0.03), [
        DMG, STAT, RLD,
        notable("냉기탄", "주무기가 냉기 속성이 되고 맞은 적을 40% 둔화 (2초)", "ELEMENT",
                element="FROST", slow=(0.4, 2.0)),
        small("빙결", "맞은 적을 10% 확률로 1초 얼림", "FREEZE", chance=0.10, duration=1.0),
        small("파쇄", "둔화·빙결된 적에게 피해 x1.3", "SHATTER", amount=1.3),
        notable("영구 동토", "둔화·빙결된 적을 처치하면 주변 80px에 그 적 최대 체력 30% 냉기 피해",
                "PERMAFROST", amount=0.3, reach=80.0),
    ], keystone("원소 융합", "가진 모든 원소 중 적의 약점을 골라 맞힘. 대신 약점 배율 -0.5",
                "FUSION", amount=0.5)),
    ("FROST_CROSSBOW", small("포탑 정비", "보조 무기 피해 +6%", "SUB_DAMAGE", amount=0.06), [
        SUBD, SUBR, SUBD,
        notable("서리 화살촉", "보조 무기에 맞은 적이 30% 둔화 (1.5초)", "SUB_SLOW",
                amount=0.3, duration=1.5),
        SUBR, SUBD,
        notable("눈보라", "주무기에 맞은 적을 20% 확률로 1.2초 얼림", "FREEZE",
                chance=0.20, duration=1.2),
    ], None),
    ("BALLISTA", small("예리함", "치명타 확률 +3%", "CRIT", chance=0.03), [
        SUBD, CRIT, SUBR,
        notable("관통 화살", "보조 무기 화살이 적 1명을 더 꿰뚫음", "SUB_PIERCE", count=1),
        small("공성", "체력 50% 넘는 적에게 피해 x1.3", "SIEGE", amount=1.3, threshold=0.5),
        DMG,
        notable("급소 사냥", "약점 배율 +0.4", "WEAK_BONUS", amount=0.4),
    ], keystone("단 한 발", "주무기 피해 x3. 대신 내 탄이 화면에 하나뿐일 때만 쏠 수 있음",
                "ONE_SHOT", amount=3.0)),
    ("PHYSICAL", small("단련", "주무기 피해 +5%", "DAMAGE", amount=0.05), [
        small("화력", "주무기 피해 +6%", "DAMAGE", amount=0.06),
        small("대구경", "탄 크기 +3px", "CALIBER", amount=3.0),
        small("도탄", "벽 반사 +1 (대포)", "BOUNCE", count=1),
        notable("중포탄", "주무기가 물리 속성이 되고 피해 +10%, 탄 크기 +2px", "ELEMENT",
                element="PHYSICAL", amount=0.10, reach=2.0),
        small("철갑", "물리 공격이 물리 저항을 무시", "BREAKER"),
        small("충격", "맞은 적을 30px 밀어냄", "IMPACT", reach=30.0),
        notable("쌍포", "한 번에 쏘는 탄 +1", "MULTISHOT", count=1),
    ], keystone("끝없는 반사", "반사·관통 무제한. 대신 반사·관통할 때마다 피해 -10%",
                "ECHO", amount=0.10)),
    ("HEROES", small("영웅 훈련", "영웅 피해 +6%", "HERO_DAMAGE", amount=0.06), [
        HDMG, HHP, HDMG,
        notable("용병 대장", "영웅 피해 +25%", "HERO_DAMAGE", amount=0.25),
        HHP, GOLD,
        notable("불굴", "영웅이 받는 피해 -30%", "HERO_HP", amount=0.30),
    ], keystone("영웅의 깃발", "영웅 피해·맷집 +50%. 대신 주무기 재장전 +30%",
                "BANNER", amount=0.5, threshold=0.3)),
    ("WALL", small("돌쌓기", "성벽 최대 체력 +1", "WALL_HP", count=1), [
        WHP, small("보수", "성벽이 초당 최대 체력 0.4% 회복", "WALL_REGEN", amount=0.004), WHP,
        notable("보수 공병", "성벽이 초당 최대 체력 1% 회복", "WALL_REGEN", amount=0.01),
        WHP, GOLD,
        notable("성벽 증축", "성벽 최대 체력 +4", "WALL_HP", count=4),
    ], keystone("철벽", "성벽이 초당 2% 회복, 맞으면 가까운 적에게 반격. 대신 처치 골드 -50%",
                "BULWARK", amount=0.02, threshold=0.5)),
    ("SHOCK", small("정전기", "충전 시간 -8%", "CHARGE", amount=0.08), [
        DMG, STAT, RLD,
        notable("전격탄", "주무기가 전격 속성이 되고 맞으면 가까운 적 2명에게 50% 연쇄", "ELEMENT",
                element="SHOCK", chain=(2, 0.5, 120.0)),
        small("과충전", "맞은 적을 10% 확률로 0.8초 기절", "STUN", chance=0.10, duration=0.8),
        CHG,
        notable("폭풍", "연쇄 대상 4명, 벽에 튈 때마다 번개", "STORM", count=4, amount=0.5, reach=120.0),
    ], keystone("장인", "충전 시간 절반, 충전 사격 피해 x5. 대신 꾹 눌러 연사 불가",
                "ARTISAN", amount=5.0, threshold=0.5)),
    ("TESLA", small("포탑 가속", "보조 무기 공격 속도 +5%", "SUB_RATE", amount=0.05), [
        SUBD, SUBR, SUBD,
        notable("고속 충전", "보조 무기 공격 속도 +15%", "SUB_RATE", amount=0.15),
        SUBR,
        small("응축", "충전 사격 피해 +30%", "CHARGE_POWER", amount=0.3),
        notable("공명", "보조 무기 피해 +25%", "SUB_DAMAGE", amount=0.25),
    ], keystone("지휘관", "보조 무기 공격 속도 +50%, 보조 칸 +1. 대신 주무기 피해 -30%",
                "COMMANDER", amount=0.5, threshold=0.3)),
    ("FIRE", small("불씨", "주무기 피해 +5%", "DAMAGE", amount=0.05), [
        DMG, STAT, RLD,
        notable("화염탄", "주무기가 화염 속성이 되고 맞은 적이 3초 동안 불탐", "ELEMENT",
                element="FIRE", burn=(2.0, 3.0)),
        small("폭발", "맞은 곳 55px에 피해 40% 화염 폭발", "SPLASH", amount=0.4, reach=55.0),
        small("불바다", "처치한 자리에 3초 동안 불길", "FIRE_PATCH", amount=2.0, duration=3.0, reach=40.0),
        notable("잿불 탄두", "불타는 적에게 주무기 피해 +25%", "EMBER", amount=0.25),
    ], keystone("유리 대포", "주무기 피해 +60%. 대신 성벽 최대 체력 -40%",
                "GLASS", amount=0.6, threshold=0.4)),
    ("FLAMETHROWER", small("연료", "주무기 재장전 -4%", "RELOAD", amount=0.04), [
        SUBD, SUBR, SUBD,
        notable("광역 화염", "보조 무기 피해 +20%", "SUB_DAMAGE", amount=0.20),
        WHP, SUBR,
        notable("연료 탱크", "보조 무기 공격 속도 +15%", "SUB_RATE", amount=0.15),
    ], None),
]

# Link notables between neighbouring regions i and i+1 (index of i); the others get
# a direct edge. Starts sit on the rim at the same gaps.
LINKS = {
    0: notable("서리 포격", "박격포 폭발이 얼음을 남겨 둔화, 서리 쇠뇌가 둔화된 적에게 x1.5",
               "FROST_BARRAGE", amount=0.4, duration=2.0),
    2: notable("표적 지정", "발리스타에 맞은 적 표시 (3초). 표시된 적에게 주무기 피해 x2",
               "MARK", amount=2.0, duration=3.0),
    4: notable("지휘 사격", "영웅이 내 탄이 마지막으로 맞힌 적을 공격, 그 적에게 영웅 피해 +25%",
               "COMMAND", amount=0.25),
    6: notable("피뢰침", "충전 사격에 맞은 적에게 테슬라가 3초 동안 매초 번개", "LIGHTNING_ROD",
               duration=3.0),
    8: notable("불꽃 통과", "화염방사기 불길을 지난 탄이 화염탄이 되어 불태움", "FLAME_PASS",
               amount=2.0, duration=3.0),
}
FOCUS_LENS = notable("집속 렌즈", "발리스타가 있으면 수정 빛줄기가 가까운 적 2명에게 갈라짐",
                     "FOCUS_LENS", count=2, amount=0.35, reach=160.0)
STARTS = {0: "mortar", 2: "crossbow", 6: "crystal", 8: "cannon"}
START_NAMES = {"cannon": "대포", "crossbow": "쇠뇌", "mortar": "박격포", "crystal": "마력 수정"}

SLOTS = [(300, 0), (390, -55), (390, 55), (480, -55), (480, 55), (570, 0), (660, 0)]
SLOT_EDGES = [(0, 1), (0, 2), (1, 3), (2, 4), (3, 5), (4, 5), (5, 6)]


def polar(angle_deg, dist, offset=0.0):
    a = math.radians(angle_deg)
    radial = (math.sin(a), -math.cos(a))
    tangent = (math.cos(a), math.sin(a))
    return (radial[0] * dist + tangent[0] * offset, radial[1] * dist + tangent[1] * offset)


def main():
    nodes = []  # dicts
    index = {}

    def add(node_id, spec, region, pos, kind=None, start_main=""):
        k, name, desc, effect, params = spec
        node = {"id": node_id, "kind": kind or k, "name": name, "desc": desc, "effect": effect,
                "params": dict(params), "region": region, "pos": pos, "links": [],
                "start_main": start_main}
        index[node_id] = node
        nodes.append(node)
        return node

    def link(a, b):
        if b not in index[a]["links"]:
            index[a]["links"].append(b)
            index[b]["links"].append(a)

    count = len(REGION_SPECS)
    for i, (region, ring_spec, slots, ks) in enumerate(REGION_SPECS):
        angle = i * 360 / count
        key = region.lower()
        add(f"{key}_ring", ring_spec, "CENTER", polar(angle, 170))
        for s, spec in enumerate(slots):
            dist, off = SLOTS[s]
            add(f"{key}_{'abcdefg'[s]}", spec, region, polar(angle, dist, off))
        link(f"{key}_ring", f"{key}_a")
        for a, b in SLOT_EDGES:
            link(f"{key}_{'abcdefg'[a]}", f"{key}_{'abcdefg'[b]}")
        if ks is not None:
            add(f"{key}_key", ks, region, polar(angle, 770))
            link(f"{key}_g", f"{key}_key")
    for i in range(count):
        here = REGION_SPECS[i][0].lower()
        there = REGION_SPECS[(i + 1) % count][0].lower()
        link(f"{here}_ring", f"{there}_ring")
        mid = (i + 0.5) * 360 / count
        if i in LINKS:
            node_id = f"link_{LINKS[i][3].lower()}"
            add(node_id, LINKS[i], "CENTER", polar(mid, 500))
            link(node_id, f"{here}_e")
            link(node_id, f"{there}_d")
        else:
            link(f"{here}_e", f"{there}_d")
    add("link_focus_lens", FOCUS_LENS, "CENTER", polar(1.5 * 360 / count, 235))
    link("link_focus_lens", "frost_crossbow_ring")
    link("link_focus_lens", "ballista_ring")
    for i, main_id in STARTS.items():
        here = REGION_SPECS[i][0].lower()
        there = REGION_SPECS[(i + 1) % count][0].lower()
        mid = (i + 0.5) * 360 / count
        spec = ("start", START_NAMES[main_id], f"{START_NAMES[main_id]}의 시작점", "NONE", {})
        node_id = f"start_{main_id}"
        add(node_id, spec, "CENTER", polar(mid, 740), start_main=main_id)
        link(node_id, f"{here}_f")
        link(node_id, f"{there}_f")
    write(nodes)
    kinds = {}
    for node in nodes:
        kinds[node["kind"]] = kinds.get(node["kind"], 0) + 1
    print(f"{len(nodes)} stars {kinds} -> {OUT.relative_to(ROOT)}")


def fmt(value):
    if isinstance(value, float):
        return repr(value)
    return str(value)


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
        if node["start_main"]:
            lines.append(f'start_main = &"{node["start_main"]}"')
        lines.append(f'cost = {2 if node["kind"] == "keystone" else 1}')
        lines.append(f'effect = {EFFECTS.index(node["effect"])}')
        if "element" in p:
            lines.append(f'element = {ELEMENTS[p["element"]]}')
        # Element stars carry their rider in the generic fields.
        if "slow" in p:
            p["amount"], p["duration"] = p.get("amount", 0.0), p["slow"][1]
            p["threshold"] = p["slow"][0]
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


if __name__ == "__main__":
    main()
