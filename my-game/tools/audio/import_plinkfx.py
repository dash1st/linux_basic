"""Copies the game's sound effects out of the plinkfx pack and writes one
AudioStreamRandomizer per sound (its four takes, never the same twice in a row).

plinkfx (https://github.com/maximilianfeix/plinkfx) sounds are CC0. Download
plinkfx-wav-ogg.zip from its latest release, unzip it, then:

    python tools/audio/import_plinkfx.py <unzipped folder>

Writes assets/audio/sfx/<plinkfx name>-<1..4>.ogg and assets/audio/sfx/<sfx key>.tres.
The sfx key is the Sfx constant's value; GameConfig.sfx_streams points at the .tres.
"""
import shutil
import sys
from pathlib import Path

# Sfx key -> plinkfx sound name.
SOUNDS = {
    "shot": "shoot-retro",
    "bounce": "bonk",
    "hit": "enemy-hit",
    "death": "enemy-die",
    "wall_damaged": "hit-heavy",
    "wave_clear": "checkpoint",
    "card_pick": "select",
    "game_over": "game-over",
    "buy": "ka-ching",
    "level_up": "level-up",
    "explosion": "explosion-big",
    "explosion_small": "explosion-small",
    "spell": "spell-cast",
    "fire": "fireball",
    "ice": "ice",
    "lightning": "lightning",
    "heal": "heal",
    "shield": "shield-on",
    "powerup": "powerup",
    "boss": "boss-intro",
    "charged_shot": "grenade-launch",
    "charge_full": "plink",
    "overheat": "power-down",
}
TAKES = 4
OUT = Path(__file__).resolve().parents[2] / "assets" / "audio" / "sfx"


def main() -> None:
    if len(sys.argv) != 2:
        sys.exit(__doc__)
    pack = Path(sys.argv[1])
    OUT.mkdir(parents=True, exist_ok=True)
    for key, name in SOUNDS.items():
        found = sorted(pack.glob(f"*/{name}-1.ogg"))
        if not found:
            sys.exit(f"{name}-1.ogg not found under {pack}")
        folder = found[0].parent
        lines = ['[gd_resource type="AudioStreamRandomizer" load_steps=%d format=3]' % (TAKES + 1), ""]
        for take in range(1, TAKES + 1):
            file = f"{name}-{take}.ogg"
            shutil.copyfile(folder / file, OUT / file)
            lines.append(f'[ext_resource type="AudioStream" path="res://assets/audio/sfx/{file}" id="{take}"]')
        lines += ["", "[resource]", "random_pitch = 1.0", f"streams_count = {TAKES}"]
        for take in range(1, TAKES + 1):
            lines.append(f'stream_{take - 1}/stream = ExtResource("{take}")')
            lines.append(f"stream_{take - 1}/weight = 1.0")
        (OUT / f"{key}.tres").write_text("\n".join(lines) + "\n", encoding="utf-8")
        print(f"{key:16s} <- {folder.name}/{name}")


if __name__ == "__main__":
    main()
