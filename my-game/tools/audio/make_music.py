"""Generate Sling Guard's short looping background music, one per stage theme (stdlib only).

Each loop is 4 bars of 8th notes (32 steps): a square-wave bass on the chord root,
a thin pulse lead walking the theme's scale, a short noise hi-hat on the off-beats
and a pitch-swept kick on beats 1 and 3. Every note ends inside its own step, so the
file loops seamlessly (the importer loops it: edit/loop_mode=2 in the .import file).
Output is 16-bit PCM, mono, 22050 Hz, deterministic (fixed-seed LCG). Run from anywhere:

    python tools/audio/make_music.py

Output: assets/audio/music_<theme>.wav (played by src/audio/music.gd; the theme ->
stream map and the volume live in assets/data/game_config.tres, group "Music").
Story: story-026-feel-fx-music (design/combat-v3.md §9).
"""

import math
import os
import struct
import wave

RATE = 22050
PEAK = 0.6
STEPS = 32
STEPS_PER_BAR = 8

# Per theme: tempo (bpm), root MIDI note, scale (semitones from the root), the chord
# degree of each of the 4 bars, lead pulse duty, lead octave shift, melody seed.
THEMES = {
    "meadow": dict(bpm=120, root=48, scale=[0, 2, 4, 5, 7, 9, 11], bars=[0, 3, 4, 0], duty=0.25, lead_oct=2, seed=11),
    "desert": dict(bpm=104, root=52, scale=[0, 1, 4, 5, 7, 8, 10], bars=[0, 1, 0, 6], duty=0.25, lead_oct=1, seed=23),
    "snowfield": dict(bpm=92, root=45, scale=[0, 2, 3, 5, 7, 8, 10], bars=[0, 5, 2, 6], duty=0.5, lead_oct=2, seed=37),
    "swamp": dict(bpm=96, root=38, scale=[0, 2, 3, 5, 7, 9, 10], bars=[0, 3, 0, 6], duty=0.125, lead_oct=2, seed=41),
    "volcano": dict(bpm=138, root=40, scale=[0, 2, 3, 5, 7, 8, 11], bars=[0, 5, 6, 4], duty=0.25, lead_oct=1, seed=53),
}


class Lcg:
    """Tiny deterministic random source."""

    def __init__(self, seed):
        self.state = seed & 0xFFFFFFFF

    def next(self):
        self.state = (1664525 * self.state + 1013904223) & 0xFFFFFFFF
        return self.state / 0xFFFFFFFF

    def noise(self):
        return self.next() * 2.0 - 1.0


def midi_hz(note):
    return 440.0 * math.pow(2.0, (note - 69) / 12.0)


def scale_note(theme, degree, octave=0):
    scale = theme["scale"]
    octave += degree // len(scale)
    return theme["root"] + scale[degree % len(scale)] + 12 * octave


def add_square(buf, start, length, freq, duty, amp, decay_power):
    phase = 0.0
    attack = int(0.004 * RATE)
    for i in range(length):
        t = i / length
        phase = (phase + freq / RATE) % 1.0
        env = min(1.0, i / max(attack, 1)) * math.pow(1.0 - t, decay_power)
        buf[start + i] += (1.0 if phase < duty else -1.0) * amp * env


def add_noise(buf, start, length, amp, rng):
    for i in range(length):
        buf[start + i] += rng.noise() * amp * math.pow(1.0 - i / length, 3.0)


def add_kick(buf, start, length, amp):
    phase = 0.0
    for i in range(length):
        t = i / length
        freq = 110.0 * math.pow(38.0 / 110.0, t)
        phase += 2.0 * math.pi * freq / RATE
        buf[start + i] += math.sin(phase) * amp * (1.0 - t) ** 2


def melody(theme):
    """Lead degrees per step (None = rest): a random walk on the scale, landing on chord tones."""
    rng = Lcg(theme["seed"])
    degree = theme["bars"][0]
    line = []
    for step in range(STEPS):
        chord = theme["bars"][step // STEPS_PER_BAR]
        if step % STEPS_PER_BAR == 0:
            degree = chord + (2 if rng.next() < 0.5 else 0)
        elif rng.next() < 0.3:
            line.append(None)
            continue
        else:
            degree += int(rng.next() * 5) - 2
            degree = max(chord - 2, min(chord + 6, degree))
        line.append(degree)
    return line


def render(theme):
    step_len = int(RATE * 60.0 / theme["bpm"] / 2.0)
    buf = [0.0] * (step_len * STEPS)
    hats = Lcg(theme["seed"] * 7 + 1)
    lead = melody(theme)
    for step in range(STEPS):
        start = step * step_len
        chord = theme["bars"][step // STEPS_PER_BAR]
        bass = scale_note(theme, chord, 0 if step % 2 == 0 else 1)
        add_square(buf, start, step_len, midi_hz(bass), 0.5, 0.30, 1.2)
        if lead[step] is not None:
            note = scale_note(theme, lead[step], theme["lead_oct"])
            add_square(buf, start, step_len, midi_hz(note), theme["duty"], 0.20, 1.6)
        if step % 2 == 1:
            add_noise(buf, start, step_len // 3, 0.10, hats)
        if step % 4 == 0:
            add_kick(buf, start, step_len, 0.45)
    peak = max(abs(s) for s in buf) or 1.0
    return [s / peak * PEAK for s in buf]


def write_wav(path, samples):
    with wave.open(path, "wb") as out:
        out.setnchannels(1)
        out.setsampwidth(2)
        out.setframerate(RATE)
        out.writeframes(b"".join(struct.pack("<h", int(max(-1.0, min(1.0, s)) * 32767)) for s in samples))


def main():
    out_dir = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "assets", "audio")
    for name, theme in THEMES.items():
        samples = render(theme)
        write_wav(os.path.join(out_dir, f"music_{name}.wav"), samples)
        print(f"music_{name}.wav {len(samples) / RATE:.2f}s")


if __name__ == "__main__":
    main()
