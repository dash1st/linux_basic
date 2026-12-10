"""효과음을 코드로 합성해 assets/audio/sfx/*.wav 로 저장한다 (외부 에셋 없음 → 라이선스 문제 없음).

실행: python tools/audio/gen_sfx.py
표준 라이브러리만 쓴다. 같은 시드라 매번 같은 소리가 나온다.
"""
import math
import random
import struct
import wave
from pathlib import Path

RATE = 22050
OUT = Path(__file__).resolve().parents[2] / "assets" / "audio" / "sfx"
rng = random.Random(7)


def n(sec):
    return int(RATE * sec)


def env(i, total, attack=0.005, curve=3.0):
    """빠른 시작 + 지수 감쇠"""
    t = i / RATE
    a = min(1.0, t / attack) if attack > 0 else 1.0
    return a * (1.0 - i / total) ** curve


def noise():
    return rng.uniform(-1.0, 1.0)


def lowpass(xs, cutoff_fn):
    out, y = [], 0.0
    for i, x in enumerate(xs):
        c = cutoff_fn(i) if callable(cutoff_fn) else cutoff_fn
        k = 1.0 - math.exp(-2.0 * math.pi * c / RATE)
        y += k * (x - y)
        out.append(y)
    return out


def tone(freq_fn, total, wave_fn=math.sin):
    ph, out = 0.0, []
    for i in range(total):
        ph += 2.0 * math.pi * freq_fn(i) / RATE
        out.append(wave_fn(ph))
    return out


def square(ph):
    return 1.0 if math.sin(ph) >= 0 else -1.0


def saw(ph):
    return ((ph / math.pi) % 2.0) - 1.0


def mix(*tracks):
    size = max(len(t) for t in tracks)
    return [sum(t[i] for t in tracks if i < len(t)) for i in range(size)]


def scale(xs, g):
    return [x * g for x in xs]


def save(name, xs, gain=0.9, fade_end=True):
    peak = max(1e-6, max(abs(x) for x in xs))
    xs = [x / peak * gain for x in xs]
    # 끝 2ms 페이드 (딸깍 방지). 반복 재생용(드론)은 끝과 처음이 이어져야 하므로 안 함
    fade = n(0.002) if fade_end else 0
    for i in range(fade):
        xs[-1 - i] *= i / fade
    OUT.mkdir(parents=True, exist_ok=True)
    with wave.open(str(OUT / f"{name}.wav"), "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(RATE)
        w.writeframes(b"".join(struct.pack("<h", int(max(-1, min(1, x)) * 32767)) for x in xs))
    print(f"{name}.wav  {len(xs) / RATE:.2f}s")


def hit():
    t = n(0.07)
    body = [math.sin(2 * math.pi * (220 - 120 * i / t) * i / RATE) * env(i, t, 0.001, 2) for i in range(t)]
    crack = lowpass([noise() * env(i, t, 0.0, 6) for i in range(t)], 3000)
    return mix(body, scale(crack, 1.4))


def hit_heavy():
    t = n(0.18)
    thump = tone(lambda i: 140 - 90 * i / t, t)
    thump = [x * env(i, t, 0.002, 2.5) for i, x in enumerate(thump)]
    crunch = lowpass([noise() * env(i, t, 0.0, 4) for i in range(t)], 1800)
    return mix(thump, scale(crunch, 1.2))


def whoosh(sec, f0, f1, curve=1.5):
    t = n(sec)
    xs = [noise() * math.sin(math.pi * i / t) ** curve for i in range(t)]
    return lowpass(xs, lambda i: f0 + (f1 - f0) * i / t)


def swing():
    return whoosh(0.13, 600, 2600)


def roll():
    return whoosh(0.2, 300, 1200, 1.0)


def fireball():
    t = n(0.22)
    w = whoosh(0.22, 400, 1500)
    hum = [math.sin(2 * math.pi * 90 * i / RATE) * env(i, t, 0.02, 1.5) * 0.4 for i in range(t)]
    return mix(w, hum)


def explode():
    t = n(0.4)
    xs = [noise() * env(i, t, 0.002, 2.2) for i in range(t)]
    rumble = lowpass(xs, lambda i: 2400 * (1 - i / t) + 150)
    boom = [math.sin(2 * math.pi * (80 - 40 * i / t) * i / RATE) * env(i, t, 0.003, 2) for i in range(t)]
    return mix(rumble, scale(boom, 0.8))


def gem():
    t = n(0.07)
    return [math.sin(2 * math.pi * (1300 + 900 * i / t) * i / RATE) * env(i, t, 0.002, 1.5) for i in range(t)]


def levelup():
    notes = [523.25, 659.25, 783.99, 1046.5]
    out = []
    for k, f in enumerate(notes):
        t = n(0.09 if k < 3 else 0.3)
        out += [
            (0.6 * square(2 * math.pi * f * i / RATE) + 0.4 * math.sin(2 * math.pi * f * 2 * i / RATE))
            * env(i, t, 0.003, 1.2) * 0.6
            for i in range(t)
        ]
    return lowpass(out, 5000)


def hurt():
    t = n(0.16)
    xs = tone(lambda i: 320 - 180 * i / t, t, square)
    xs = [x * env(i, t, 0.002, 1.5) for i, x in enumerate(xs)]
    return lowpass(mix(xs, [noise() * 0.3 * env(i, t, 0, 4) for i in range(t)]), 2500)


def parry():
    """금속 방패 부딪힘: 비정수 배음 사인들 + 날카로운 딸깍"""
    t = n(0.55)
    partials = [(1180, 1.0, 2.5), (1795, 0.7, 3.0), (2630, 0.5, 4.0), (3410, 0.35, 5.0), (590, 0.4, 2.0)]
    tracks = []
    for f, a, c in partials:
        tracks.append([a * math.sin(2 * math.pi * f * i / RATE) * env(i, t, 0.0005, c) for i in range(t)])
    click = lowpass([noise() * (1 - i / n(0.015)) if i < n(0.015) else 0.0 for i in range(t)], 6000)
    return mix(*tracks, scale(click, 2.0))


def charge():
    t = n(0.28)
    w = whoosh(0.28, 200, 2000, 0.8)
    rumble = [math.sin(2 * math.pi * (60 + 40 * i / t) * i / RATE) * math.sin(math.pi * i / t) * 0.6 for i in range(t)]
    return mix(w, rumble)


def shout():
    t = n(0.45)
    f = lambda i: 150 + 25 * math.sin(2 * math.pi * 7 * i / RATE) + 30 * math.sin(math.pi * i / t)
    voice = tone(f, t, saw)
    voice = [x * env(i, t, 0.03, 1.2) for i, x in enumerate(voice)]
    voice = lowpass(voice, 1100)
    breath = lowpass([noise() * 0.25 * env(i, t, 0.02, 1.5) for i in range(t)], 2000)
    return mix(voice, breath)


def wall():
    t = n(0.7)
    boom = [math.sin(2 * math.pi * (70 - 30 * i / t) * i / RATE) * env(i, t, 0.004, 1.8) for i in range(t)]
    ring = [0.35 * math.sin(2 * math.pi * 880 * i / RATE) * env(i, t, 0.002, 3) for i in range(t)]
    ring2 = [0.25 * math.sin(2 * math.pi * 1320 * i / RATE) * env(i, t, 0.002, 4) for i in range(t)]
    grit = lowpass([noise() * env(i, t, 0.0, 5) for i in range(t)], 900)
    return mix(boom, ring, ring2, scale(grit, 0.8))


def enemy_die():
    t = n(0.12)
    pop = lowpass([noise() * env(i, t, 0.0, 3) for i in range(t)], lambda i: 3000 * (1 - i / t) + 200)
    tonal = [math.sin(2 * math.pi * (300 - 200 * i / t) * i / RATE) * env(i, t, 0.001, 2) * 0.6 for i in range(t)]
    return mix(pop, tonal)


def boss():
    """보스 등장: 낮게 떨리는 으르렁 + 거친 숨"""
    t = n(1.2)
    growl = tone(lambda i: 55 + 6 * math.sin(2 * math.pi * 7 * i / RATE) - 15 * i / t, t, saw)
    growl = [x * math.sin(math.pi * i / t) ** 0.6 for i, x in enumerate(growl)]
    growl = lowpass(growl, 700)
    rasp = lowpass([noise() * 0.5 * math.sin(math.pi * i / t) for i in range(t)], 500)
    return mix(growl, rasp)


def evolve():
    """무기 진화: 올라가는 화음 + 반짝임"""
    notes = [392.0, 523.25, 659.25, 783.99, 1046.5]
    out = []
    for k, f in enumerate(notes):
        t = n(0.07 if k < 4 else 0.55)
        out += [
            (math.sin(2 * math.pi * f * i / RATE) + 0.5 * math.sin(2 * math.pi * f * 1.5 * i / RATE)
             + 0.3 * math.sin(2 * math.pi * f * 2 * i / RATE)) * env(i, t, 0.003, 1.0 if k < 4 else 1.6)
            for i in range(t)
        ]
    t = len(out)
    sparkle = [0.25 * math.sin(2 * math.pi * 2600 * i / RATE) * (0.5 + 0.5 * math.sin(2 * math.pi * 18 * i / RATE)) * env(i, t, 0.05, 2)
               for i in range(t)]
    return mix(out, sparkle)


def ring():
    """반지: 종소리 (비정수배 배음)"""
    t = n(0.7)
    parts = [(1180, 1.0, 2.0), (1820, 0.6, 3.0), (2650, 0.4, 4.0), (3410, 0.2, 5.0)]
    return mix(*[[a * math.sin(2 * math.pi * f * i / RATE) * env(i, t, 0.001, c) for i in range(t)] for f, a, c in parts])


def thunder():
    """낙뢰: 날카로운 갈라짐 + 낮은 울림"""
    t = n(0.6)
    crack = lowpass([noise() * env(i, t, 0.0, 9) for i in range(t)], 6000)
    rumble = lowpass([noise() * env(i, t, 0.01, 1.6) for i in range(t)], 260)
    return mix(scale(crack, 1.3), scale(rumble, 1.6))


def stairs():
    """계단: 내려가는 네 음"""
    notes = [783.99, 659.25, 523.25, 392.0]
    out = []
    for k, f in enumerate(notes):
        t = n(0.11 if k < 3 else 0.35)
        out += [(0.7 * math.sin(2 * math.pi * f * i / RATE) + 0.3 * square(2 * math.pi * f * i / RATE)) * env(i, t, 0.003, 1.3)
                for i in range(t)]
    return lowpass(out, 3500)


def parry_ring():
    """패링 공명: 오래 울리는 높은 금속 종소리 (비정수 배음, 느린 감쇠, 살짝 맥놀이)"""
    t = n(1.1)
    partials = [(2093, 1.0, 1.6), (2101, 0.8, 1.6), (3320, 0.45, 2.2), (4710, 0.3, 3.0), (6050, 0.15, 4.0)]
    return mix(*[[a * math.sin(2 * math.pi * f * i / RATE) * env(i, t, 0.001, c) for i in range(t)]
                 for f, a, c in partials])


def parry_thump():
    """패링 저음 타격: 아래로 떨어지는 사인 + 짧은 저역 잡음"""
    t = n(0.35)
    body = tone(lambda i: 110.0 * (1.0 - 0.55 * i / t), t)
    body = [x * env(i, t, 0.002, 2.5) for i, x in enumerate(body)]
    punch = lowpass([noise() * env(i, n(0.05), 0.0, 4) if i < n(0.05) else 0.0 for i in range(t)], 500)
    return mix(scale(body, 1.0), scale(punch, 1.4))


def drone(base, partials, breath):
    """8초 반복 드론: 모든 주파수가 1/8Hz의 배수라 끝과 처음이 이어진다. 느린 숨(진폭 흔들림) + 걸러진 바람 소리"""
    t = n(8.0)
    out = [0.0] * t
    for mult, amp in partials:
        f = round(base * mult * 8) / 8.0
        for i in range(t):
            out[i] += amp * math.sin(2 * math.pi * f * i / RATE)
    for i in range(t):
        out[i] *= 1.0 + breath * math.sin(2 * math.pi * (1 / 8.0) * i / RATE)
    # 바람: t+0.5초 만큼 만들고 처음 0.5초에 끝 너머 0.5초를 겹친다 → 마지막 표본 다음이 처음 표본과 이어진다
    k = n(0.5)
    w = lowpass([noise() for _ in range(t + k)], 180)
    w = [w[i] * (i / k) + w[t + i] * (1 - i / k) if i < k else w[i] for i in range(t)]
    return [o + 0.35 * x for o, x in zip(out, w)]


def amb_low():
    return drone(55.0, [(1, 1.0), (1.5, 0.35), (2, 0.25), (2.01, 0.2)], 0.25)


def amb_mid():
    return drone(73.5, [(1, 1.0), (1.189, 0.3), (2, 0.3), (3, 0.12)], 0.3)


def amb_dark():
    return drone(49.0, [(1, 1.0), (1.414, 0.4), (2, 0.2), (2.83, 0.15)], 0.35)


def heartbeat():
    """심장박동 한 번 (쿵-쿵)"""
    t = n(0.6)
    def beat(start, amp):
        out = [0.0] * t
        s0 = n(start)
        for i in range(n(0.18)):
            if s0 + i < t:
                out[s0 + i] = amp * math.sin(2 * math.pi * (60 - 25 * i / n(0.18)) * i / RATE) * env(i, n(0.18), 0.004, 2.0)
        return out
    return lowpass(mix(beat(0.0, 1.0), beat(0.22, 0.7)), 300)


def combo():
    """협동 콤보: 두 음이 위로 겹쳐 올라가는 화음 + 폭발 잡음"""
    t = n(0.7)
    a = tone(lambda i: 392.0 * (1 + 0.5 * min(1.0, i / n(0.12))), t)
    b = tone(lambda i: 587.3 * (1 + 0.5 * min(1.0, i / n(0.12))), t, square)
    boom = lowpass([noise() * env(i, t, 0.0, 5) for i in range(t)], 900)
    return mix([x * env(i, t, 0.004, 2.0) for i, x in enumerate(a)],
               [0.35 * x * env(i, t, 0.004, 2.5) for i, x in enumerate(b)], scale(boom, 1.2))


def ping():
    """핑: 맑은 두 번 울림"""
    out = []
    for f in (1318.5, 1760.0):
        t = n(0.12)
        out += [math.sin(2 * math.pi * f * i / RATE) * env(i, t, 0.002, 1.5) for i in range(t)]
    return out


SOUNDS = {
    "hit": (hit, 0.7), "hit_heavy": (hit_heavy, 0.9), "swing": (swing, 0.6), "roll": (roll, 0.6),
    "fireball": (fireball, 0.6), "explode": (explode, 0.8), "gem": (gem, 0.5), "levelup": (levelup, 0.8),
    "hurt": (hurt, 0.8), "parry": (parry, 0.95), "charge": (charge, 0.8), "shout": (shout, 0.85),
    "wall": (wall, 0.95), "enemy_die": (enemy_die, 0.6),
    # 아래는 나중에 추가 (위 순서를 바꾸지 않아야 기존 소리가 그대로 나온다)
    "boss": (boss, 0.95), "evolve": (evolve, 0.8), "ring": (ring, 0.7), "thunder": (thunder, 0.85),
    "stairs": (stairs, 0.75),
    "parry_ring": (parry_ring, 0.7), "parry_thump": (parry_thump, 0.95),
    "amb_low": (amb_low, 0.8), "amb_mid": (amb_mid, 0.8), "amb_dark": (amb_dark, 0.8), "heartbeat": (heartbeat, 0.95),
    "combo": (combo, 0.9), "ping": (ping, 0.7),
}
LOOPS = {"amb_low", "amb_mid", "amb_dark"}

if __name__ == "__main__":
    for name, (fn, gain) in SOUNDS.items():
        save(name, fn(), gain, fade_end=name not in LOOPS)
