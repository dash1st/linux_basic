#!/usr/bin/env python3
"""Sling Guard balance simulator (stdlib only).

Implements: design/combat-v2.md §9 (balance target), story-017-korean-font-balance
criteria 3-5. Reads the real numbers from assets/data/*.tres and the defaults in
src/config/game_config.gd (nothing is hard-copied), then models every wave as a
fluid "hits needed vs hits the player can land" race and prints one table per build.

Usage:
    python tools/balance/sim.py                 # all builds, waves 1-20
    python tools/balance/sim.py --waves 25 --hit-rate 0.6 --build FIRE+tesla
    python tools/balance/sim.py --theme volcano # stage monster weights / element modifiers

Model per wave n (formulas mirror src/waves/wave_plan.gd and src/combat/damage.gd):
    count, speed scale, spawn interval, boss rotation and escorts   -> as WavePlan
    hp_t = base_hp * hp_growth^(n-1)   (bosses: boss_hp_growth when set)
    expected mix = count * weight_t / sum(weight)  over types with first_wave <= n
    hits_t   = ceil(hp_t * (1 - execute) / hit_damage_t)  (/ SHIELD_HIT_FACTOR for shields)
    H        = sum(count_t * hits_t) / targets_per_ball * (1 - sub_weapon_share)
    T        = spawn span + mean travel time (path length / speed) * slow factor
    capacity = T * effective_balls * hit_rate / (cooldown + AIM_OVERHEAD)
    margin   = capacity / H ; leak = max(0, 1 - margin)
    wall damage = leak * sum(count_t * damage_t)   (cumulative; the run falls at wall <= 0)
Boss "hits to kill" = boss HP / (one landed cannon ball incl. riders + sub-weapon chip
accrued per landed ball); W = if the cannon's element were the boss's weakness, N = neutral.

All assumptions below are deliberately explicit; they are the parts a human player
changes. They dominate the result much more than any single data value.
"""
import argparse
import math
import os
import re

# ---------------------------------------------------------------- assumptions
HIT_RATE = 0.70            # fraction of fired balls that land on a monster
AIM_OVERHEAD = 0.35        # s a human needs to re-aim on top of the cooldown
PATH_WINDING = 1.15        # path length / straight distance (map_path_wander)
TARGETS_PHYSICAL = 1.20    # monsters a PHYSICAL ball damages on average (pierce + bounces)
TARGETS_ELEMENT = 1.05     # same for FIRE/FROST/SHOCK balls (no pierce)
TARGETS_PER_BOUNCE = 0.10  # extra targets per Ricochet bounce
MULTISHOT_EFF = 0.60       # an extra multishot ball is worth this many aimed balls
CALIBER_HIT_PER_PX = 0.005 # hit-rate gained per px of ball radius
CROWD = 0.60               # mean extra monsters inside a splash/chain reach
SHIELD_HIT_FACTOR = 0.60   # fraction of balls a shield bearer does not block
SLOWED_SHARE = 0.50        # share of the field slowed by Frostbite at any time
SHATTER_SHARE = 0.60       # share of hits that land on a slowed/frozen target
SIEGE_SHARE_NORMAL = 0.35  # share of hits on normal monsters above the Siege threshold
SIEGE_SHARE_BOSS = 0.50
SUB_HIT_RATE = 0.85
SUB_UPTIME = {"flamethrower": 0.45, "frost_crossbow": 0.75, "tesla_coil": 0.65, "ballista": 0.75}
BURN_UPTIME = 0.5          # share of time a flamethrower target is burning
START_TP = 0               # armory "start TP" levels (fresh profile = 0)

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
FIRE, FROST, SHOCK, PHYSICAL = 0, 1, 2, 3
EL_NAME = {0: "FIRE", 1: "FROST", 2: "SHOCK", 3: "PHYS"}
EXT = re.compile(r'ExtResource\("([^"]+)"\)')


# ---------------------------------------------------------------- parsing
def _num(text):
    text = text.strip()
    try:
        return int(text)
    except ValueError:
        return float(text)


def parse_value(text):
    s = text.strip()
    if s.startswith("Dictionary"):
        inner = s[s.index("{") + 1:s.rindex("}")]
        return {k: float(v) for k, v in re.findall(r'&"([^"]+)":\s*(-?\d[\d.]*(?:e-?\d+)?)', inner)}
    if s.startswith("Array[") or s.startswith("Packed"):
        inner = s[s.index("([") + 2:s.rindex("])")] if s.startswith("Array[") \
            else s[s.index("(") + 1:s.rindex(")")]
        if "ExtResource" in inner:
            return [("ext", x) for x in EXT.findall(inner)]
        if "Color" in s or "Vector" in s:
            return s
        return [_num(x) for x in inner.split(",") if x.strip()]
    m = EXT.fullmatch(s)
    if m:
        return ("ext", m.group(1))
    if s.startswith('&"') or s.startswith('"'):
        return s[s.index('"') + 1:-1]
    if s in ("true", "false"):
        return s == "true"
    try:
        return _num(s)
    except ValueError:
        return s


_CACHE = {}


def load_tres(res_path):
    """Fields of the [resource] section; ExtResource values resolve to loaded dicts."""
    path = os.path.join(ROOT, res_path.replace("res://", ""))
    if path in _CACHE:
        return _CACHE[path]
    ext, data, in_res = {}, {"_path": res_path}, False
    with open(path, encoding="utf-8") as f:
        for line in f:
            line = line.rstrip("\n")
            if line.startswith("[ext_resource"):
                p = re.search(r'path="([^"]+)"', line).group(1)
                i = re.search(r'id="([^"]+)"', line).group(1)
                ext[i] = p
            elif line.startswith("[resource]"):
                in_res = True
            elif in_res:
                m = re.match(r"^(\w+) = (.*)$", line)
                if m:
                    try:
                        data[m.group(1)] = parse_value(m.group(2))
                    except (ValueError, IndexError):
                        data[m.group(1)] = m.group(2)  # not needed by the model
    _CACHE[path] = data

    def resolve(v):
        if isinstance(v, tuple) and v[0] == "ext":
            p = ext.get(v[1], "")
            return load_tres(p) if p.endswith(".tres") and "/data/" in p else p
        if isinstance(v, list):
            return [resolve(x) for x in v]
        return v
    for k in list(data):
        data[k] = resolve(data[k])
    return data


def gd_defaults(res_path):
    """Numeric/bool defaults of `@export var name: T = value` lines in a script."""
    out = {}
    with open(os.path.join(ROOT, res_path), encoding="utf-8") as f:
        for line in f:
            m = re.match(r"^@export var (\w+): [\w\[\]., ]+ = (.+)$", line.strip())
            if m:
                try:
                    v = parse_value(m.group(2))
                except (ValueError, IndexError):
                    continue  # non-numeric GDScript expression: not needed by the model
                if isinstance(v, (int, float, bool)):
                    out[m.group(1)] = v
    return out


ENEMY_DEFAULTS = gd_defaults("src/enemies/enemy_data.gd")


def E(d, key):
    return d.get(key, ENEMY_DEFAULTS.get(key, 0))


def load_config():
    cfg = gd_defaults("src/config/game_config.gd")
    cfg.update(load_tres("res://assets/data/game_config.tres"))
    cfg["tech"] = {n["id"]: n for n in cfg["tech_nodes"]}
    cfg["subs"] = {}
    for name in ("flamethrower", "frost_crossbow", "tesla_coil", "ballista"):
        cfg["subs"][name] = load_tres("res://assets/data/sub_weapons/%s.tres" % name)
    cfg["passives"] = {}
    for name in ("critical", "exploit", "execute", "wall_regen", "cooldown", "midas"):
        cfg["passives"][name] = load_tres("res://assets/data/passives/%s.tres" % name)
    cfg["themes"] = {t["id"]: t for t in cfg["stage_themes"]}
    return cfg


# ---------------------------------------------------------------- game formulas
def wave_hp(cfg, enemy, wave, boss=False):
    growth = cfg["hp_growth"]
    if boss and cfg.get("boss_hp_growth", 0) > 0:
        growth = cfg["boss_hp_growth"]
    return E(enemy, "base_hp") * growth ** (max(wave, 1) - 1)


def enemy_count(cfg, wave):
    opening = cfg["opening_enemy_counts"]
    if 1 <= wave <= len(opening):
        return opening[wave - 1]
    return min(cfg["wave_count_base"] + math.floor(cfg["wave_count_growth"] * (wave - 1)),
               cfg["wave_count_max"])


def speed_scale(cfg, wave):
    return min(1 + cfg["wave_speed_growth"] * (wave - 1), cfg["wave_speed_scale_max"])


def spawn_interval(cfg, wave):
    return max(cfg["spawn_interval"] - cfg["spawn_interval_decay"] * (wave - 1), cfg["spawn_interval_min"])


def is_boss_wave(cfg, wave):
    k = cfg["boss_wave_interval"]
    return k > 0 and wave >= k and wave % k == 0


def boss_for(cfg, wave):
    if not is_boss_wave(cfg, wave):
        return None
    bosses = cfg["boss_types"]
    return bosses[(wave // cfg["boss_wave_interval"] - 1) % len(bosses)]


def type_weight(enemy, theme):
    w = E(enemy, "weight")
    if theme:
        w *= theme.get("monster_weight_multipliers", {}).get(enemy["id"], 1.0)
        mults = theme.get("weakness_weight_multipliers", [])
        for el in E(enemy, "weaknesses") or []:
            if el < len(mults):
                w *= mults[el]
    return w


def matchup(cfg, element, enemy, ignore_resist=False, weak_bonus=0.0):
    r = 1.0
    if element in (E(enemy, "weaknesses") or []):
        r *= cfg["weak_multiplier"] + weak_bonus
    if element in (E(enemy, "resistances") or []) and not ignore_resist:
        r *= cfg["resist_multiplier"]
    return r


def wave_mix(cfg, wave, theme):
    """[(enemy, expected count, is_boss)] for the wave."""
    count = enemy_count(cfg, wave)
    mix = []
    boss = boss_for(cfg, wave)
    if boss:
        count = math.floor(count * cfg["boss_wave_escort_ratio"])
        mix.append((boss, 1.0, True))
    types = [e for e in cfg["enemy_types"] if E(e, "first_wave") <= wave and type_weight(e, theme) > 0]
    total = sum(type_weight(e, theme) for e in types)
    for e in types:
        mix.append((e, count * type_weight(e, theme) / total, False))
    return mix


# ---------------------------------------------------------------- builds
class Build:
    def __init__(self, name, tech, cards):
        self.name, self.tech_order, self.card_order = name, tech, cards


CORE = ["power", "reload", "power", "multishot", "power", "reload", "power", "power",
        "caliber", "ricochet", "multishot", "reload", "caliber", "caliber", "ricochet"]
BRANCH = {
    "FIRE": ["fire_shells", "searing", "power", "power", "power", "reload", "inferno"],
    "FROST": ["frost_shells", "frostbite", "power", "power", "power", "reload", "shatter"],
    "SHOCK": ["shock_shells", "chain", "power", "power", "power", "reload", "storm"],
    "HEAVY": ["heavy_shells", "breaker", "power", "power", "power", "reload", "siege"],
}
PASSIVE_CARDS = ["exploit", "critical", "exploit", "critical", "exploit", "wall_regen",
                 "critical", "wall_regen", "execute", "execute", "execute", "wall_regen"]


def make_builds():
    builds = [Build("none", [], []), Build("core", CORE, PASSIVE_CARDS)]
    cover = {"FIRE": "tesla_coil", "FROST": "flamethrower", "SHOCK": "flamethrower",
             "HEAVY": "flamethrower", "core": "frost_crossbow"}
    for b in ("FIRE", "FROST", "SHOCK", "HEAVY"):
        builds.append(Build(b, BRANCH[b] + CORE, PASSIVE_CARDS))
    for b in ("core", "FIRE", "FROST", "SHOCK", "HEAVY"):
        sub = cover[b]
        cards = ["sub:" + sub] + ["sub:" + sub, "exploit", "sub:" + sub, "critical", "sub:" + sub,
                                  "exploit", "sub:" + sub] + PASSIVE_CARDS[2:]
        tech = CORE if b == "core" else BRANCH[b] + CORE
        builds.append(Build("%s+%s" % (b, sub.split("_")[0]), tech, cards))
    return builds


class RunState:
    def __init__(self, cfg, build):
        self.cfg, self.build = cfg, build
        self.levels, self.subs, self.passives = {}, {}, {}
        self.points, self.tech_i, self.card_i = START_TP, 0, 0

    def before_wave(self, wave):
        cfg = self.cfg
        if wave > 1:
            prev_boss = is_boss_wave(cfg, wave - 1)
            self.points += cfg["tech_points_per_boss_wave"] if prev_boss else cfg["tech_points_per_wave"]
            if self.card_i < len(self.build.card_order):
                self._take_card(self.build.card_order[self.card_i])
                self.card_i += 1
        while self.tech_i < len(self.build.tech_order):
            node = cfg["tech"][self.build.tech_order[self.tech_i]]
            if self.levels.get(node["id"], 0) >= node.get("max_level", 1):
                self.tech_i += 1
                continue
            if self.points < node.get("cost", 1):
                break
            self.points -= node.get("cost", 1)
            self.levels[node["id"]] = self.levels.get(node["id"], 0) + 1
            self.tech_i += 1

    def _take_card(self, card):
        if card.startswith("sub:"):
            sub = card[4:]
            self.subs[sub] = min(self.subs.get(sub, 0) + 1, self.cfg["subs"][sub]["max_level"])
        else:
            values = self.cfg["passives"][card]["values"]
            self.passives[card] = min(self.passives.get(card, 0) + 1, len(values))

    def passive(self, name):
        lv = self.passives.get(name, 0)
        return self.cfg["passives"][name]["values"][lv - 1] if lv else 0.0

    def cannon(self):
        """Derived cannon stats, mirroring RunStats._recompute (riders as plain numbers)."""
        cfg = self.cfg
        s = dict(frac=0.0, cut=0.0, radius=cfg["ball_radius"], bounces=cfg["max_bounces"],
                 balls=cfg["balls_per_shot"], element=cfg["ball_element"], burn=0.0, burn_dur=0.0,
                 splash=0.0, patch=0.0, slow=0.0, freeze=0.0, shatter=1.0, chain=0, chain_ratio=0.0,
                 storm=False, stun=0.0, breaker=False, knock=0.0, siege=1.0)
        for nid, lv in self.levels.items():
            n = cfg["tech"][nid]
            eff, amt = n.get("effect", 0), n.get("amount", 0.0)
            if eff == 0: s["frac"] += amt * lv
            elif eff == 1: s["cut"] += amt * lv
            elif eff == 2: s["radius"] += amt * lv
            elif eff == 3: s["bounces"] += n.get("count", 0) * lv
            elif eff == 4: s["balls"] += n.get("count", 0) * lv
            elif eff == 5:
                s["element"] = n.get("element", PHYSICAL); s["frac"] += amt; s["radius"] += n.get("reach", 0.0)
            elif eff == 6: s["burn"], s["burn_dur"] = amt, n.get("duration", 0.0)
            elif eff == 7: s["splash"] = amt
            elif eff == 8: s["patch"] = amt
            elif eff == 9: s["slow"] = amt
            elif eff == 10: s["freeze"] = n.get("chance", 0.0) * n.get("duration", 0.0)
            elif eff == 11: s["shatter"] = amt
            elif eff == 12:
                s["chain"] = max(s["chain"], n.get("count", 0)); s["chain_ratio"] = amt
            elif eff == 13: s["stun"] = n.get("chance", 0.0) * n.get("duration", 0.0)
            elif eff == 14:
                s["storm"] = True; s["chain"] = max(s["chain"], n.get("count", 0))
                s["chain_ratio"] = s["chain_ratio"] or amt
            elif eff == 15: s["breaker"] = True
            elif eff == 16: s["knock"] = n.get("reach", 0.0)
            elif eff == 17: s["siege"] = amt
        s["radius"] = min(s["radius"], cfg["ball_radius_max"])
        s["damage"] = cfg["ball_damage"] * (1 + s["frac"])
        s["cooldown"] = max(cfg["shot_cooldown"] * max(1 - s["cut"], 0), cfg["shot_cooldown_min"])
        s["period"] = s["cooldown"] + AIM_OVERHEAD
        s["hit_rate"] = min(0.95, HIT_RATE + (s["radius"] - cfg["ball_radius"]) * CALIBER_HIT_PER_PX)
        s["balls_eff"] = 1 + (s["balls"] - 1) * MULTISHOT_EFF
        base_t = TARGETS_PHYSICAL if s["element"] == PHYSICAL else TARGETS_ELEMENT
        s["targets"] = (base_t + TARGETS_PER_BOUNCE * (s["bounces"] - cfg["max_bounces"])
                        + s["splash"] * CROWD + s["chain"] * s["chain_ratio"] * CROWD
                        + (0.2 if s["storm"] else 0.0) + (0.1 if s["patch"] else 0.0))
        s["time_mult"] = (1 / (1 - s["slow"] * SLOWED_SHARE)) * (1 + s["freeze"] * 0.3) \
            * (1 + s["stun"] * 0.3) * (1 + s["knock"] / 400.0)
        s["crit"] = 1 + self.passive("critical") * (cfg["crit_multiplier"] - 1)
        s["weak_bonus"] = self.passive("exploit")
        s["execute"] = self.passive("execute")
        s["shots_per_s"] = s["balls_eff"] * s["hit_rate"] / s["period"]
        return s

    def hit_damage(self, s, enemy, env, boss=False, force_mult=None):
        cfg = self.cfg
        m = force_mult if force_mult is not None else \
            matchup(cfg, s["element"], enemy, s["breaker"] and s["element"] == PHYSICAL, s["weak_bonus"])
        shatter = 1 + (s["shatter"] - 1) * (SHATTER_SHARE if s["slow"] or s["freeze"] else 0.15)
        siege_share = SIEGE_SHARE_BOSS if boss else SIEGE_SHARE_NORMAL
        siege = 1 + (s["siege"] - 1) * siege_share
        dmg = s["damage"] * m * env.get(s["element"], 1.0) * s["crit"] * shatter * siege
        if s["burn"] > 0:
            fm = force_mult if force_mult is not None else matchup(cfg, FIRE, enemy, False, s["weak_bonus"])
            dmg += s["burn"] / cfg["burn_tick_interval"] * min(s["burn_dur"], s["period"]) * fm
        return dmg

    def sub_dps(self, enemy, env):
        cfg, total = self.cfg, 0.0
        for name, lv in self.subs.items():
            w = cfg["subs"][name]
            i = lv - 1
            el = w.get("element", PHYSICAL)
            dps = w["damage"][i] / w["fire_interval"][i] * SUB_HIT_RATE * SUB_UPTIME[name]
            if name == "tesla_coil":
                dps *= 1 + w["chain_count"][i] * w.get("chain_ratio", 0.5) * CROWD
            elif name == "ballista":
                dps *= 1 + (w["pierce"][i] - 1) * 0.3
            elif name == "flamethrower":
                dps = dps * (1 + CROWD) + w["status_potency"][i] / cfg["burn_tick_interval"] * BURN_UPTIME * SUB_UPTIME[name]
            m = matchup(cfg, el, enemy, False, self.passive("exploit"))
            total += dps * m * env.get(el, 1.0) * (1 + self.passive("critical") * (cfg["crit_multiplier"] - 1))
        return total

    def sub_slow(self):
        lv = self.subs.get("frost_crossbow", 0)
        if not lv:
            return 1.0
        p = self.cfg["subs"]["frost_crossbow"]["status_potency"][lv - 1]
        return 1 / (1 - p * SUB_UPTIME["frost_crossbow"] * 0.5)


def simulate(cfg, build, waves, theme_id=None, verbose=True):
    theme = cfg["themes"].get(theme_id) if theme_id else None
    env = {i: v for i, v in enumerate(theme.get("element_damage_multipliers", []))} if theme else {}
    run = RunState(cfg, build)
    wall_max = cfg["wall_max_health"]
    wall = float(wall_max)
    path_len = (cfg["wall_line_y"] + cfg["spawn_margin"] + 40) * PATH_WINDING
    rows, fell = [], None
    for wave in range(1, waves + 1):
        run.before_wave(wave)
        s = run.cannon()
        mix = wave_mix(cfg, wave, theme)
        n_mon = sum(c for _, c, _ in mix)
        raw_hp = hits = dmg_in = travel = sub = 0.0
        for e, c, is_boss in mix:
            hp = wave_hp(cfg, e, wave, is_boss)
            hd = run.hit_damage(s, e, env, is_boss)
            need = math.ceil(hp * (1 - (0 if is_boss else s["execute"])) / hd - 1e-9)
            if E(e, "shielded"):
                need /= SHIELD_HIT_FACTOR
            extra_hp = 0.0
            child = E(e, "split_into")
            if isinstance(child, dict) and E(e, "split_count"):
                chp = wave_hp(cfg, child, wave)
                need += E(e, "split_count") * math.ceil(chp / run.hit_damage(s, child, env) - 1e-9)
                extra_hp = E(e, "split_count") * chp
            hits += c * need
            raw_hp += c * (hp + extra_hp)
            sub += c * (hp + extra_hp) * run.sub_dps(e, env)  # HP-weighted sub dps
            dmg_in += c * E(e, "damage")
            travel += c * path_len / (E(e, "speed") * speed_scale(cfg, wave))
        sub_dps = sub / raw_hp if raw_hp else 0.0
        t_avail = (n_mon - 1) * spawn_interval(cfg, wave) + travel / n_mon * s["time_mult"] * run.sub_slow()
        sub_share = min(0.9, sub_dps * t_avail / raw_hp)
        need_hits = hits / s["targets"] * (1 - sub_share)
        capacity = t_avail * s["shots_per_s"]
        margin = capacity / need_hits if need_hits else 99
        leak = max(0.0, 1 - margin)
        taken = leak * dmg_in
        lv = run.passives.get("wall_regen", 0)
        if lv and taken > 0:
            p = cfg["passives"]["wall_regen"]
            taken = max(0.0, taken - p["values"][lv - 1] * t_avail / p["intervals"][lv - 1])
        wall -= taken
        avg_hp = raw_hp / n_mon
        neutral_hits = avg_hp / cfg["ball_damage"]
        c_dps = s["shots_per_s"] * s["targets"] * (sum(c * run.hit_damage(s, e, env, b) for e, c, b in mix) / n_mon)
        boss = boss_for(cfg, wave)
        boss_txt = ""
        if boss:
            bh = wave_hp(cfg, boss, wave, True)
            chip = run.sub_dps(boss, env) / s["shots_per_s"]
            per = lambda m: run.hit_damage(s, boss, env, True, m) + chip
            weak_m = cfg["weak_multiplier"] + s["weak_bonus"]
            actual = run.hit_damage(s, boss, env, True) + chip
            boss_txt = "%-10s hp%5.0f W%5.1f N%5.1f act%5.1f" % (boss["id"], bh, bh / per(weak_m), bh / per(1.0), bh / actual)
        rows.append((wave, n_mon, raw_hp, avg_hp, neutral_hits, t_avail, c_dps, sub_dps, margin, taken, wall, boss_txt))
        if wall <= 0 and fell is None:
            fell = wave
    if verbose:
        print("\n== build %-16s theme=%s  el=%s dmg=%.1f cd=%.2f balls=%d (end of run)" %
              (build.name, theme_id or "-", EL_NAME[s["element"]], s["damage"], s["cooldown"], s["balls"]))
        print(" wv  mon  totHP  avgHP nHit  Tavail  cDPS  sDPS margin wallDmg wall  boss(hits: W=weak N=neutral act=this build)")
        for r in rows:
            print("%3d %4.1f %6.0f %6.1f %4.1f %7.1f %5.1f %5.1f %6.2f %7.2f %5.1f  %s" % r)
        print(" -> falls at wave %s" % (fell if fell else ">%d" % waves))
    return fell, rows


def main():
    global HIT_RATE, AIM_OVERHEAD
    ap = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    ap.add_argument("--waves", type=int, default=20)
    ap.add_argument("--theme", default=None)
    ap.add_argument("--build", default=None, help="only this build name")
    ap.add_argument("--hit-rate", type=float, default=HIT_RATE)
    ap.add_argument("--aim", type=float, default=AIM_OVERHEAD)
    ap.add_argument("--summary", action="store_true", help="one line per build only")
    ap.add_argument("--set", action="append", default=[], metavar="KEY=VALUE",
                    help="what-if override of a GameConfig value, or <enemy_id>.base_hp=VALUE")
    a = ap.parse_args()
    HIT_RATE, AIM_OVERHEAD = a.hit_rate, a.aim
    cfg = load_config()
    for item in a.set:
        key, value = item.split("=", 1)
        if "." in key:
            enemy_id, field = key.split(".", 1)
            for e in cfg["enemy_types"] + cfg["boss_types"]:
                if e["id"] == enemy_id:
                    e[field] = _num(value)
        else:
            cfg[key] = _num(value)
    print("hp_growth=%s boss_hp_growth=%s count=%s+%s*(n-1) max %s interval=%s-%s*(n-1) min %s wall=%s dmg=%s cd=%s" % (
        cfg["hp_growth"], cfg.get("boss_hp_growth", "-"), cfg["wave_count_base"], cfg["wave_count_growth"],
        cfg["wave_count_max"], cfg["spawn_interval"], cfg["spawn_interval_decay"], cfg["spawn_interval_min"],
        cfg["wall_max_health"], cfg["ball_damage"], cfg["shot_cooldown"]))
    print("assumptions: hit_rate=%.2f aim_overhead=%.2fs winding=%.2f crowd=%.2f" % (HIT_RATE, AIM_OVERHEAD, PATH_WINDING, CROWD))
    summary = []
    for b in make_builds():
        if a.build and b.name != a.build:
            continue
        fell, rows = simulate(cfg, b, a.waves, a.theme, verbose=not a.summary)
        bosses = " | ".join("w%d %s" % (r[0], r[11]) for r in rows if r[11])
        summary.append("%-16s falls %-5s %s" % (b.name, fell or (">%d" % a.waves), bosses))
    print("\n== summary (boss hits: W=weak N=neutral act=this build's element)")
    for line in summary:
        print(line)


if __name__ == "__main__":
    main()
