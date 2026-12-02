"""Generate Sling Guard's retro 8-bit sound effects as WAV files (stdlib only).

Every sound is built from square-wave tones and pitched noise with an
exponential pitch sweep and a linear attack / power-curve release. Output is
16-bit PCM, mono, 22050 Hz. Deterministic: the noise comes from a fixed-seed
LCG, so every run writes identical files. Run from anywhere:

    python tools/audio/make_sfx.py

Output: assets/audio/*.wav (the game plays them through src/audio/sfx.gd;
volumes live in assets/data/game_config.tres). Story: story-007-juice.
"""

import math
import os
import struct
import wave

RATE = 22050
# Peak level of every sound before the in-game volume (headroom against clipping).
PEAK = 0.45
# Pitched noise changes value this many times per cycle of the sweep frequency.
NOISE_STEPS_PER_CYCLE = 8


class Lcg:
    """Tiny deterministic noise source (values in -1..1)."""

    def __init__(self, seed):
        self.state = seed & 0xFFFFFFFF

    def next(self):
        self.state = (1664525 * self.state + 1013904223) & 0xFFFFFFFF
        return self.state / 0x7FFFFFFF - 1.0


def tone(duration, f_start, f_end, duty=0.5, noise_mix=0.0, attack=0.004,
         release_power=1.0, seed=1):
    """One square/noise voice with an exponential pitch sweep f_start -> f_end."""
    count = int(duration * RATE)
    noise = Lcg(seed)
    phase = 0.0
    noise_phase = 0.0
    noise_value = noise.next()
    samples = []
    for i in range(count):
        t = i / count
        freq = f_start * math.pow(f_end / f_start, t)
        phase = (phase + freq / RATE) % 1.0
        noise_phase += freq * NOISE_STEPS_PER_CYCLE / RATE
        if noise_phase >= 1.0:
            noise_phase %= 1.0
            noise_value = noise.next()
        square = 1.0 if phase < duty else -1.0
        envelope = min(1.0, i / max(attack * RATE, 1.0)) * math.pow(1.0 - t, release_power)
        samples.append((square * (1.0 - noise_mix) + noise_value * noise_mix) * envelope)
    return samples


def notes(frequencies, step, last, duty=0.5, release_power=1.5):
    """Arpeggio: each note a short square blip, the last one held longer."""
    out = []
    for i, freq in enumerate(frequencies):
        length = last if i == len(frequencies) - 1 else step
        out.extend(tone(length, freq, freq, duty=duty, release_power=release_power))
    return out


SOUNDS = {
    # Cannon thump: falling square with a puff of noise.
    "shot": tone(0.16, 520.0, 140.0, noise_mix=0.35, seed=11),
    # Stone wall ricochet: short rising thin blip.
    "bounce": tone(0.06, 700.0, 1100.0, duty=0.25),
    # Non-lethal hit: dull noisy knock.
    "hit": tone(0.08, 320.0, 180.0, noise_mix=0.6, seed=23),
    # Enemy pop: noise burst sweeping down.
    "death": tone(0.28, 900.0, 90.0, noise_mix=0.8, release_power=1.5, seed=37),
    # Castle wall damaged: low rumble.
    "wall_damaged": tone(0.32, 140.0, 50.0, noise_mix=0.5, seed=41),
    # Wave clear: rising C major arpeggio.
    "wave_clear": notes([523.25, 659.25, 783.99, 1046.5], 0.08, 0.22, duty=0.25),
    # Card pick: two quick rising notes.
    "card_pick": notes([783.99, 1174.66], 0.06, 0.12, duty=0.25),
    # Game over: slow falling arpeggio.
    "game_over": notes([523.25, 392.0, 329.63, 261.63], 0.18, 0.5, release_power=1.2),
}


def write_wav(path, samples):
    frames = struct.pack("<%dh" % len(samples),
                         *(int(max(-1.0, min(1.0, s * PEAK)) * 32767) for s in samples))
    with wave.open(path, "wb") as out:
        out.setnchannels(1)
        out.setsampwidth(2)
        out.setframerate(RATE)
        out.writeframes(frames)


def main():
    root = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
    out_dir = os.path.join(root, "assets", "audio")
    os.makedirs(out_dir, exist_ok=True)
    for name, samples in SOUNDS.items():
        write_wav(os.path.join(out_dir, name + ".wav"), samples)
        print(f"{name}.wav {len(samples) / RATE:.2f}s")


if __name__ == "__main__":
    main()
