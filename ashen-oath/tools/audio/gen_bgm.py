"""배경음악(BGM)을 코드로 합성해 assets/audio/bgm/*.wav 로 저장한다 (외부 에셋 없음 → 라이선스 문제 없음).

실행: python tools/audio/gen_bgm.py            # 4곡 모두
      python tools/audio/gen_bgm.py boss       # 한 곡만
표준 라이브러리만 쓴다. 같은 입력이면 매번 같은 소리 (난수 시드 고정).

방향 (잿빛 던전의 맹세에 맞춤): 아기자기한 도트 칩튠이지만 던전은 어둡게 —
  대기실만 따뜻한 장조(모닥불·대장간), 던전은 도리안·화성단음계, 보스는 다단조 오스티나토.
  멜로디는 손으로 쓴 악보(아래 TRACKS)이고, 반주(베이스·아르페지오·북)는 코드 진행에서 만든다.

4채널 (패미컴 느낌):
  lead   — 펄스파(듀티 12.5/25/50%, PolyBLEP로 앨리어싱 줄임) + 짧은 ADSR + 늦게 들어오는 비브라토 + 메아리(3/16박)
  harm   — 펄스파 아르페지오(16분·32분) 또는 엇박 화음 찌르기
  bass   — 4비트 계단 삼각파 (NES 삼각파처럼 16단계)
  drums  — 15비트 LFSR 잡음(스네어·하이햇, 짧은 주기 모드 = 금속성) + 음높이가 떨어지는 사인(킥)

완벽한 반복: 곡 길이 = 마디 × 16 × (16분음표 표본 수)를 정확히 계산하고,
  끝을 넘친 꼬리(음 여운·메아리·필터 상태)는 곡 처음에 더한다 → 마지막 표본 다음이 첫 표본과 그대로 이어진다.
음량: 최고점 -6dBFS(0.5), 2.5kHz 언저리(효과음 몸통)를 조금 비우고 9kHz 위를 깎아 효과음이 묻히지 않게.
"""
import math
import random
import re
import struct
import sys
import wave
from pathlib import Path

RATE = 22050
OUT = Path(__file__).resolve().parents[2] / "assets" / "audio" / "bgm"
PEAK = 0.5  # -6 dBFS

# ---------------------------------------------------------------- 음 이름 → 주파수

NOTE_PC = {"C": 0, "D": 2, "E": 4, "F": 5, "G": 7, "A": 9, "B": 11}


def midi(name):
    m = re.fullmatch(r"([A-G])([#b]?)(-?\d)", name)
    if not m:
        raise ValueError(name)
    pc = NOTE_PC[m.group(1)] + (1 if m.group(2) == "#" else -1 if m.group(2) == "b" else 0)
    return 12 * (int(m.group(3)) + 1) + pc


def hz(m):
    return 440.0 * 2.0 ** ((m - 69) / 12.0)


def parse_line(text):
    """'D5.2 -.1 F5.2 | ...' → [(midi 또는 None, 16분음표 길이)]. '|'는 읽기 편하라고 쓰는 마디 줄"""
    out = []
    for tok in text.replace("|", " ").split():
        name, ln = tok.rsplit(".", 1)
        out.append((None if name == "-" else midi(name), int(ln)))
    return out


CHORD_Q = {"": (0, 4, 7), "m": (0, 3, 7), "dim": (0, 3, 6), "5": (0, 7, 12), "sus4": (0, 5, 7)}


def chord(name):
    """'Bb' 'C#m' 'Gm' → (근음 음높이 0~11, 구성음 간격들)"""
    m = re.fullmatch(r"([A-G])([#b]?)(m|dim|5|sus4)?", name)
    pc = NOTE_PC[m.group(1)] + (1 if m.group(2) == "#" else -1 if m.group(2) == "b" else 0)
    return pc % 12, CHORD_Q[m.group(3) or ""]


# ---------------------------------------------------------------- 소리 만들기

def polyblep(t, dt):
    if t < dt:
        t /= dt
        return t + t - t * t - 1.0
    if t > 1.0 - dt:
        t = (t - 1.0) / dt
        return t * t + t + t + 1.0
    return 0.0


def pulse_note(freq, n, duty, adsr, vib=0.0, vib_delay=0.12, slide_from=None):
    """펄스파 한 음. adsr = (attack, decay, sustain, release) 초. n = 누르고 있는 표본 수 (뒤에 release가 붙음)"""
    a, d, s, r = adsr
    total = n + int(r * RATE)
    out = [0.0] * total
    ph = 0.0
    rel_start_level = None
    for i in range(total):
        t = i / RATE
        f = freq
        if slide_from is not None and t < 0.03:
            f = slide_from + (freq - slide_from) * (t / 0.03)
        if vib > 0.0 and t > vib_delay:
            depth = min(1.0, (t - vib_delay) / 0.15) * vib
            f *= 2.0 ** (depth * math.sin(2 * math.pi * 5.5 * t) / 12.0)
        dt = f / RATE
        ph += dt
        if ph >= 1.0:
            ph -= 1.0
        x = 1.0 if ph < duty else -1.0
        x += polyblep(ph, dt)
        x -= polyblep((ph - duty) % 1.0, dt)
        # 엔벨로프
        if i < n:
            if t < a:
                e = t / a
            elif t < a + d:
                e = 1.0 - (1.0 - s) * (t - a) / d
            else:
                e = s
            rel_start_level = e
        else:
            e = (rel_start_level or s) * (1.0 - (i - n) / max(1, total - n))
        out[i] = x * e
    return out


def tri_note(freq, n, release=0.02):
    """4비트 계단 삼각파 (NES). 음량 조절이 없어 끝만 짧게 줄인다"""
    total = n + int(release * RATE)
    out = [0.0] * total
    ph = 0.0
    for i in range(total):
        ph = (ph + freq / RATE) % 1.0
        tri = 4.0 * abs(ph - 0.5) - 1.0
        x = round(tri * 7.5) / 7.5
        e = 1.0 if i < n else 1.0 - (i - n) / max(1, total - n)
        if i < 40:
            e *= i / 40.0  # 딸깍 방지
        out[i] = x * e
    return out


def lfsr_table(short):
    """15비트 LFSR 잡음 수열. short=True면 짧은 주기(93) → 금속성 하이햇"""
    reg = 1
    tap = 6 if short else 1
    seq = []
    for _ in range(93 if short else 32767):
        bit = (reg ^ (reg >> tap)) & 1
        reg = (reg >> 1) | (bit << 14)
        seq.append(1.0 if reg & 1 else -1.0)
    return seq


NOISE_LONG = lfsr_table(False)
NOISE_SHORT = lfsr_table(True)


def noise_hit(sec, clock_hz, short, curve):
    n = int(sec * RATE)
    seq = NOISE_SHORT if short else NOISE_LONG
    out = []
    pos = 0.0
    for i in range(n):
        pos += clock_hz / RATE
        out.append(seq[int(pos) % len(seq)] * (1.0 - i / n) ** curve)
    return out


def kick():
    n = int(0.16 * RATE)
    out, ph = [], 0.0
    for i in range(n):
        t = i / RATE
        f = 48.0 + 110.0 * math.exp(-t * 38.0)
        ph += 2 * math.pi * f / RATE
        out.append(math.sin(ph) * (1.0 - i / n) ** 2.2)
    return out


def snare():
    body = noise_hit(0.13, 9000, False, 2.6)
    n = len(body)
    tone, ph = [], 0.0
    for i in range(n):
        ph += 2 * math.pi * (190.0 - 60.0 * i / n) / RATE
        tone.append(0.5 * math.sin(ph) * (1.0 - i / n) ** 4)
    return [a + b for a, b in zip(body, tone)]


DRUMS = {
    "k": (kick(), 0.85),
    "s": (snare(), 0.32),
    "h": (noise_hit(0.028, 16000, True, 3.0), 0.12),
    "o": (noise_hit(0.12, 16000, True, 1.6), 0.10),
    "t": (noise_hit(0.06, 6000, False, 3.0), 0.18),  # 필인용 짧은 스네어
}


# ---------------------------------------------------------------- 곡 렌더링

class Song:
    def __init__(self, bpm, bars):
        self.bpm = bpm
        self.bars = bars
        self.step = RATE * 60.0 / bpm / 4.0  # 16분음표 표본 수 (소수)
        self.length = int(round(self.step * 16 * bars))
        self.tracks = {k: [0.0] * self.length for k in ("lead", "harm", "bass", "drums")}

    def pos(self, step16):
        return int(round(step16 * self.step))

    def add(self, track, start, xs, gain):
        buf = self.tracks[track]
        L = self.length
        for i, x in enumerate(xs):
            buf[(start + i) % L] += x * gain  # 끝을 넘친 꼬리는 처음으로 → 이음매 없음


def circular(xs, fn):
    """필터·메아리처럼 상태가 있는 처리를 두 바퀴 돌리고 둘째 바퀴만 쓴다 → 이음매에서도 상태가 이어짐"""
    y = fn(xs + xs)
    return y[len(xs):]


def echo(xs, delay, fb, mix):
    def run(buf):
        out = list(buf)
        for i in range(delay, len(out)):
            out[i] += out[i - delay] * fb
        return [a * (1 - mix) + b * mix for a, b in zip(buf, out)]
    return circular(xs, run)


def one_pole_lp(xs, cutoff):
    k = 1.0 - math.exp(-2.0 * math.pi * cutoff / RATE)

    def run(buf):
        y, out = 0.0, []
        for x in buf:
            y += k * (x - y)
            out.append(y)
        return out
    return circular(xs, run)


def one_pole_hp(xs, cutoff):
    lp = one_pole_lp(xs, cutoff)
    return [a - b for a, b in zip(xs, lp)]


def mid_dip(xs, center=2500.0, amount=0.25):
    """효과음 몸통(2~3kHz)을 살짝 비움: 그 대역만 뽑아 조금 뺀다"""
    band = one_pole_lp(one_pole_hp(xs, center * 0.7), center * 1.4)
    return [a - amount * b for a, b in zip(xs, band)]


def render(spec):
    song = Song(spec["bpm"], sum(len(sec["chords"]) for sec in spec["sections"]))
    rng = random.Random(spec["seed"])
    bar0 = 0
    for sec in spec["sections"]:
        chords = sec["chords"]
        # ---- lead
        if sec.get("lead"):
            step = bar0 * 16
            prev = None
            shift = sec.get("lead_shift", 0)
            for m, ln in parse_line(sec["lead"]):
                if m is not None:
                    m += shift
                    n = int(ln * song.step * sec.get("legato", 0.85))
                    slide = hz(prev) if (sec.get("slide") and prev is not None and ln >= 4 and abs(m - prev) <= 5) else None
                    xs = pulse_note(hz(m), n, sec.get("duty", 0.25), spec["lead_adsr"],
                                    vib=0.25 if ln >= 4 else 0.0, slide_from=slide)
                    song.add("lead", song.pos(step), xs, 1.0)
                    prev = m
                step += ln
            assert step == (bar0 + len(chords)) * 16, f"{spec['name']} 멜로디 길이 {step - bar0 * 16} != {len(chords) * 16}"
        # ---- 반주: 마디마다 코드
        for b, ch in enumerate(chords):
            root, ivs = chord(ch)
            s0 = (bar0 + b) * 16
            base = 12 * 3 + root  # 베이스 = 2~3옥타브
            if base > 12 * 3 + 7:
                base -= 12
            # 베이스
            step = s0
            for iv, ln in spec["bass"]:
                f = hz(base + iv)
                song.add("bass", song.pos(step), tri_note(f, int(ln * song.step * 0.9)), 1.0)
                step += ln
            # 화음: 아르페지오 또는 찌르기
            mode = sec.get("harm", "stab")
            top = 12 * 5 + root  # 화음은 4~5옥타브 근처
            if top > 12 * 5 + 4:
                top -= 12
            tones = [top + iv for iv in ivs] + [top + 12]
            if mode == "arp16" or mode == "arp32":
                div = 1 if mode == "arp16" else 0.5
                order = tones + tones[-2:0:-1]  # 위로 갔다 내려옴
                k = 0
                t = 0.0
                while t < 16:
                    m = order[k % len(order)]
                    xs = pulse_note(hz(m), int(div * song.step * 0.8), 0.125, (0.002, 0.04, 0.5, 0.01))
                    song.add("harm", song.pos(s0 + t), xs, 1.0)
                    k += 1
                    t += div
            elif mode == "stab":
                for st in spec.get("stab_steps", (2, 6, 10, 14)):
                    for m in tones[:3]:
                        xs = pulse_note(hz(m), int(song.step * 0.9), 0.25, (0.002, 0.06, 0.0, 0.02))
                        song.add("harm", song.pos(s0 + st), xs, 0.55)
            elif mode == "power":
                for st in range(0, 16, 2):
                    for m in (top - 12, top - 5):
                        xs = pulse_note(hz(m), int(song.step * 1.5), 0.5, (0.002, 0.05, 0.3, 0.02))
                        song.add("harm", song.pos(s0 + st), xs, 0.5 if st % 4 == 0 else 0.35)
            # 북
            pat = sec.get("drums", spec["drums"])
            fill = sec.get("fill") and b == len(chords) - 1
            for inst, line in pat.items():
                if fill and inst in ("s", "h"):
                    continue
                for st, c in enumerate(line):
                    if c != ".":
                        xs, g = DRUMS[inst]
                        acc = 1.0 if c == "X" or st % 4 == 0 else 0.75
                        song.add("drums", song.pos(s0 + st), xs, g * acc * rng.uniform(0.92, 1.0))
            if fill:  # 마지막 마디 뒤 절반: 스네어 연타
                for st in range(8, 16):
                    xs, g = DRUMS["t"]
                    song.add("drums", song.pos(s0 + st), xs, g * (0.6 + 0.4 * (st - 8) / 7))
        bar0 += len(chords)

    # ---- 섞기
    lead = echo(song.tracks["lead"], int(song.step * 3), 0.28, 0.22)
    mix = spec["mix"]
    out = [mix["lead"] * a + mix["harm"] * b + mix["bass"] * c + mix["drums"] * d
           for a, b, c, d in zip(lead, song.tracks["harm"], song.tracks["bass"], song.tracks["drums"])]
    out = one_pole_hp(out, 35.0)
    out = mid_dip(out)
    out = one_pole_lp(out, 9000.0)
    peak = max(1e-6, max(abs(x) for x in out))
    return [x / peak * PEAK for x in out], song


def save(name, xs):
    OUT.mkdir(parents=True, exist_ok=True)
    with wave.open(str(OUT / f"{name}.wav"), "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(RATE)
        w.writeframes(b"".join(struct.pack("<h", int(max(-1.0, min(1.0, x)) * 32767)) for x in xs))


# ---------------------------------------------------------------- 악보

TRACKS = {}

# 1) 대기실·정비: 따뜻한 F장조, 통통 튀는 짧은 펄스(마림바·플럭), 120 BPM, 16마디
TRACKS["bgm_lobby"] = {
    "name": "bgm_lobby", "bpm": 120, "seed": 11,
    "lead_adsr": (0.003, 0.18, 0.25, 0.06),  # 짧게 튀는 플럭
    "bass": [(0, 4), (7, 4), (12, 2), (7, 2), (0, 4)],
    "drums": {"k": "x.......x.......", "s": "....x.......x...", "h": "..x...x...x...x."},
    "mix": {"lead": 0.34, "harm": 0.16, "bass": 0.30, "drums": 0.32},
    "stab_steps": (2, 6, 10, 14),
    "sections": [
        {"chords": ["F", "C", "Dm", "Bb", "F", "C", "Bb", "C"], "duty": 0.25, "harm": "stab",
         "lead": "A5.2 C6.2 A5.2 F5.2 G5.4 A5.4 | G5.2 E5.2 C5.4 -.4 E5.2 G5.2 | F5.2 A5.2 D6.4 C6.2 A5.2 F5.4 | "
                 "D5.6 F5.2 Bb5.4 A5.2 G5.2 | A5.2 C6.2 A5.2 F5.2 C6.4 F6.4 | E6.2 D6.2 C6.2 G5.2 E5.4 G5.4 | "
                 "F5.2 G5.2 Bb5.2 D6.2 C6.4 Bb5.2 A5.2 | G5.8 -.4 C5.2 E5.2"},
        {"chords": ["Dm", "Bb", "F", "C", "Dm", "Bb", "Gm", "C"], "duty": 0.125, "harm": "arp16",
         "lead": "F5.4 E5.2 D5.2 A5.4 F5.4 | G5.4 F5.2 D5.2 Bb5.8 | A5.2 G5.2 F5.2 A5.2 C6.4 A5.4 | G5.6 E5.2 C5.8 | "
                 "D6.2 C6.2 A5.2 F5.2 D6.4 F6.4 | F6.2 E6.2 D6.2 Bb5.2 F5.8 | G5.2 Bb5.2 D6.2 G6.2 F6.4 E6.4 | C6.8 -.4 G5.4",
         "fill": True},
    ],
}

# 2) 1~3층: D 도리안, 명랑하고 쫀득한 탐험·전투, 136 BPM, 32마디 (A A' B A")
_EARLY_A = ("D5.2 -.1 D5.1 F5.2 A5.2 G5.2 F5.2 E5.2 F5.2 | E5.2 -.1 E5.1 G5.2 C6.2 B5.2 G5.2 E5.4 | "
            "D5.2 G5.2 B5.2 D6.2 B5.2 G5.2 A5.4 | F5.6 E5.2 D5.8 | A5.2 -.1 A5.1 C6.2 A5.2 G5.2 F5.2 G5.2 A5.2 | "
            "G5.2 -.1 G5.1 E5.2 C5.2 E5.2 G5.2 C6.4 | Bb5.3 A5.3 G5.2 F5.2 G5.2 A5.4 | C#6.4 A5.4 E5.4 C#5.4")
_EARLY_AC = ["Dm", "C", "G", "Dm", "Dm", "C", "Bb", "A"]
TRACKS["bgm_dungeon_early"] = {
    "name": "bgm_dungeon_early", "bpm": 136, "seed": 22,
    "lead_adsr": (0.004, 0.10, 0.55, 0.05),
    "bass": [(0, 2), (12, 2), (0, 2), (12, 2), (0, 2), (12, 2), (7, 2), (10, 2)],
    "drums": {"k": "x.....x...x.....", "s": "....x.......x...", "h": "x.x.x.x.x.x.x.x."},
    "mix": {"lead": 0.32, "harm": 0.13, "bass": 0.32, "drums": 0.34},
    "sections": [
        {"chords": _EARLY_AC, "duty": 0.25, "harm": "stab", "lead": _EARLY_A},
        {"chords": _EARLY_AC, "duty": 0.5, "harm": "arp16", "lead": _EARLY_A, "lead_shift": 0, "fill": True},
        {"chords": ["Bb", "C", "Dm", "Dm", "Bb", "C", "A", "A"], "duty": 0.125, "harm": "arp16", "slide": True,
         "legato": 0.95,
         "drums": {"k": "x.......x.......", "s": "....x.......x...", "h": "x.x.x.x.x.x.x.x.", "o": "......x.......x."},
         "lead": "D6.6 C6.2 Bb5.4 F5.4 | E6.6 D6.2 C6.4 G5.4 | F6.4 E6.2 D6.2 A5.4 D6.4 | C6.2 D6.2 E6.2 F6.2 E6.4 D6.4 | "
                 "D6.6 C6.2 Bb5.4 D6.4 | G6.4 F6.2 E6.2 C6.4 E6.4 | E6.4 C#6.4 A5.4 G5.4 | A5.2 B5.2 C#6.2 E6.2 A6.8"},
        {"chords": _EARLY_AC, "duty": 0.25, "harm": "arp16", "lead": _EARLY_A, "lead_shift": 12, "fill": True,
         "drums": {"k": "x.....x...x.....", "s": "....x.......x...", "h": "xxx.xxx.xxx.xxx."}},
    ],
}

# 3) 4~7층 심층부: E 화성단음계, 긴장·속도감, 32분 아르페지오, 144 BPM, 32마디
_DEEP_A = ("E5.2 G5.2 B5.2 E6.2 D#6.2 B5.2 G5.2 B5.2 | C6.3 B5.3 A5.2 G5.2 E5.2 G5.4 | "
           "A5.2 C6.2 E6.2 A6.2 G6.2 E6.2 C6.2 E6.2 | D#6.4 F#6.4 B5.8 | E6.2 -.2 E6.2 D6.2 B5.2 G5.2 A5.2 B5.2 | "
           "C6.4 E6.4 G6.4 F#6.2 E6.2 | F#6.2 E6.2 D6.2 A5.2 F#5.4 A5.4 | B5.4 D#6.4 F#6.4 A6.4")
_DEEP_AC = ["Em", "C", "Am", "B", "Em", "C", "D", "B"]
TRACKS["bgm_dungeon_deep"] = {
    "name": "bgm_dungeon_deep", "bpm": 144, "seed": 33,
    "lead_adsr": (0.003, 0.08, 0.5, 0.04),
    "bass": [(0, 2), (0, 2), (12, 2), (0, 2), (0, 2), (12, 2), (0, 2), (7, 2)],
    "drums": {"k": "x...x...x...x...", "s": "....x.......x..x", "h": "xxxxxxxxxxxxxxxx"},
    "mix": {"lead": 0.30, "harm": 0.15, "bass": 0.34, "drums": 0.34},
    "sections": [
        {"chords": _DEEP_AC, "duty": 0.125, "harm": "arp32", "lead": _DEEP_A, "lead_shift": -12,
         "drums": {"k": "x...x...x...x...", "h": "x.x.x.x.x.x.x.x."}},
        {"chords": _DEEP_AC, "duty": 0.25, "harm": "arp32", "lead": _DEEP_A, "fill": True},
        {"chords": ["C", "D", "Em", "Em", "C", "D", "B", "B"], "duty": 0.5, "harm": "arp32", "slide": True, "legato": 0.95,
         "lead": "G6.6 E6.2 C6.8 | A6.6 F#6.2 D6.8 | B6.4 G6.4 E6.4 B5.4 | C6.2 B5.2 A5.2 G5.2 F#5.2 G5.2 A5.2 B5.2 | "
                 "E6.6 G6.2 E6.8 | F#6.6 A6.2 D6.8 | D#6.4 F#6.4 A6.4 F#6.4 | B6.8 A6.2 F#6.2 D#6.4", "lead_shift": -12},
        {"chords": _DEEP_AC, "duty": 0.25, "harm": "arp32", "lead": _DEEP_A, "fill": True,
         "drums": {"k": "x...x...x.x.x...", "s": "....x.......x..x", "h": "xxxxxxxxxxxxxxxx", "o": "..x...x...x...x."}},
    ],
}

# 4) 보스전: C 단조, 16분 베이스 오스티나토 + 웅장한 점음표 리드, 152 BPM, 32마디
_BOSS_A = ("C6.3 C6.1 G5.2 C6.2 Eb6.4 D6.2 C6.2 | G6.6 F6.2 Eb6.4 D6.4 | C6.3 C6.1 Ab5.2 C6.2 Eb6.4 F6.2 Eb6.2 | "
           "C6.8 -.4 Bb5.2 C6.2 | Ab6.3 G6.1 F6.2 C6.2 F6.4 G6.2 Ab6.2 | G6.4 F6.4 Eb6.4 C6.4 | "
           "B5.3 D6.1 G6.4 F6.2 D6.2 B5.4 | G5.2 B5.2 D6.2 F6.2 G6.8")
_BOSS_AC = ["Cm", "Cm", "Ab", "Ab", "Fm", "Fm", "G", "G"]
TRACKS["bgm_boss"] = {
    "name": "bgm_boss", "bpm": 152, "seed": 44,
    "lead_adsr": (0.003, 0.07, 0.6, 0.04),
    "bass": [(0, 1), (0, 1), (12, 1), (0, 1), (0, 1), (12, 1), (0, 1), (10, 1),
             (0, 1), (0, 1), (12, 1), (0, 1), (7, 1), (0, 1), (12, 1), (7, 1)],
    "drums": {"k": "x.x...x.x.x...x.", "s": "....x.......x...", "h": "x.x.x.x.x.x.x.x."},
    "mix": {"lead": 0.31, "harm": 0.14, "bass": 0.33, "drums": 0.36},
    "sections": [
        {"chords": _BOSS_AC, "duty": 0.5, "harm": "power", "lead": _BOSS_A, "lead_shift": -12},
        {"chords": _BOSS_AC, "duty": 0.25, "harm": "power", "lead": _BOSS_A, "fill": True},
        {"chords": ["Ab", "Bb", "Cm", "Cm", "Ab", "Bb", "G", "G"], "duty": 0.125, "harm": "arp32", "slide": True,
         "legato": 0.95, "lead_shift": -12,
         "drums": {"k": "x.x.x.x.x.x.x.x.", "s": "....x.......x...", "h": "xxxxxxxxxxxxxxxx"},
         "lead": "Eb6.6 C6.2 Ab5.4 C6.4 | F6.6 D6.2 Bb5.4 D6.4 | G6.4 Eb6.4 C6.4 G6.4 | Ab6.2 G6.2 F6.2 Eb6.2 D6.2 Eb6.2 F6.2 G6.2 | "
                 "C7.6 Bb6.2 Ab6.4 Eb6.4 | D7.6 C7.2 Bb6.4 F6.4 | B6.4 G6.4 D6.4 B5.4 | D6.2 F6.2 G6.2 B6.2 D7.8"},
        {"chords": _BOSS_AC, "duty": 0.25, "harm": "power", "lead": _BOSS_A, "fill": True,
         "drums": {"k": "x.x.x.x.x.x.x.x.", "s": "....x.......x.x.", "h": "xxxxxxxxxxxxxxxx", "o": "..x...x...x...x."}},
    ],
}


# 5) 이야기(인트로·엔딩, 0.21.1): A 단조 → 끝에서 밝게, 느린 76 BPM, 북 없이 부드러운 아르페지오 + 긴 리드, 16마디
_NO_DRUMS = {"k": "................"}
TRACKS["bgm_story"] = {
    "name": "bgm_story", "bpm": 76, "seed": 55,
    "lead_adsr": (0.05, 0.35, 0.55, 0.35),  # 천천히 부풀었다 길게 사라짐
    "bass": [(0, 8), (7, 8)],
    "drums": _NO_DRUMS,
    "mix": {"lead": 0.36, "harm": 0.12, "bass": 0.24, "drums": 0.0},
    "sections": [
        {"chords": ["Am", "F", "C", "G", "Am", "F", "Dm", "E"], "duty": 0.25, "harm": "arp16", "legato": 0.95,
         "lead": "E5.8 A5.4 B5.4 | C6.8 A5.4 F5.4 | G5.12 E5.4 | D5.8 G5.4 B5.4 | "
                 "C6.6 B5.2 A5.8 | A5.4 C6.4 F6.8 | E6.4 D6.4 C6.4 A5.4 | B5.12 -.4"},
        {"chords": ["F", "G", "Em", "Am", "F", "G", "C", "E"], "duty": 0.5, "harm": "arp16", "legato": 0.95, "slide": True,
         "lead": "A5.8 C6.8 | B5.8 D6.8 | E6.8 G6.4 E6.4 | C6.16 | "
                 "F6.6 E6.2 C6.8 | D6.6 C6.2 B5.8 | C6.4 E6.4 G6.8 | Ab5.8 B5.4 E6.4"},
    ],
}


if __name__ == "__main__":
    names = sys.argv[1:] or list(TRACKS)
    for name in names:
        xs, song = render(TRACKS[name])
        save(name, xs)
        seam = abs(xs[-1] - xs[0])
        rms = math.sqrt(sum(x * x for x in xs) / len(xs))
        print(f"{name}.wav  {song.bpm} BPM · {song.bars}마디 · {len(xs) / RATE:.2f}s · {len(xs)}표본 "
              f"(16분 {song.step:.3f}) · RMS {20 * math.log10(rms):.1f} dBFS · 이음매 차이 {seam:.4f}")
