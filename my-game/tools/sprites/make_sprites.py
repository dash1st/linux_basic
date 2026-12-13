"""Generate Sling Guard's pixel-art sprites as PNG files (stdlib only).

Each sprite is an ASCII grid; every character maps to a colour in PALETTE
('.' is transparent). Run from anywhere:

    python tools/sprites/make_sprites.py

Output: assets/sprites/*.png (1 art pixel = 1 texture pixel; the game scales
them up with nearest filtering). Look: design/game-brief.md "Look and references".
"""

import os
import struct
import zlib

# 16-colour fantasy palette (plus transparency).
PALETTE = {
    ".": (0, 0, 0, 0),
    "K": (26, 28, 44, 255),     # outline
    "D": (58, 64, 88, 255),     # dark stone / iron
    "S": (104, 116, 140, 255),  # stone / iron
    "L": (160, 172, 190, 255),  # light stone
    "W": (244, 244, 244, 255),  # white
    "g": (50, 110, 60, 255),    # dark grass
    "G": (78, 150, 74, 255),    # grass
    "l": (130, 190, 80, 255),   # light grass
    "b": (110, 72, 48, 255),    # dark wood / dirt
    "B": (150, 104, 66, 255),   # wood / dirt
    "T": (196, 152, 100, 255),  # tan highlight
    "r": (200, 60, 70, 255),    # red
    "y": (255, 214, 110, 255),  # yellow
    "u": (40, 96, 190, 255),    # slime shade
    "c": (72, 168, 240, 255),   # slime body
    "C": (160, 230, 255, 255),  # slime shine
    # Stage theme ground colours (story-010-random-map-themes).
    "a": (226, 196, 128, 255),  # sand
    "A": (190, 152, 92, 255),   # dark sand
    "n": (234, 242, 250, 255),  # snow
    "N": (190, 208, 232, 255),  # snow shade
    "v": (48, 40, 50, 255),     # dark volcanic rock
    "V": (82, 68, 74, 255),     # volcanic rock
    "e": (120, 108, 108, 255),  # ash
    "o": (240, 124, 44, 255),   # lava glow
    "m": (72, 92, 54, 255),     # swamp moss
    "M": (46, 62, 40, 255),     # dark swamp
    "h": (98, 78, 54, 255),     # mud
    "w": (58, 92, 84, 255),     # murky water
    # Siege zombies (story-030-siege-zombies; design/combat-v4.md §4).
    "z": (138, 170, 110, 255),  # zombie skin
    "Z": (92, 122, 82, 255),    # zombie skin shade
    "x": (128, 36, 52, 255),    # dried blood
    "P": (170, 232, 70, 255),   # poison green
    "q": (96, 84, 120, 255),    # rotten rags
    "Q": (64, 56, 84, 255),     # rotten rags shade
}


def mirror_half(rows):
    """Builds a symmetric sprite from its left half."""
    return [row + row[::-1] for row in rows]


def flip_h(rows):
    return [row[::-1] for row in rows]


def recolor(rows, mapping):
    return ["".join(mapping.get(ch, ch) for ch in row) for row in rows]


SLIME_0 = [
    "....................",
    "........KKKK........",
    "......KKccccKK......",
    ".....KcCCcccccK.....",
    "....KcCWCccccccK....",
    "...KcCCcccccccccK...",
    "..KccccccccccccccK..",
    "..KcccWWccccWWcccK..",
    ".KccccWKccccKWccccK.",
    ".KcccrcccKKcccrcccK.",
    ".KuccccccccccccccuK.",
    ".KuuccccccccccccuuK.",
    ".KuuuuccccccccuuuuK.",
    "..KuuuuuuuuuuuuuuK..",
    "...KKKKKKKKKKKKKK...",
    "....................",
]

SLIME_1 = [
    "....................",
    "....................",
    "........KKKK........",
    "......KKcCCcKK......",
    "....KKcCWCccccKK....",
    "...KcCCcccccccccK...",
    "..KccccccccccccccK..",
    ".KccccWWccccWWccccK.",
    ".KccccWKccccKWccccK.",
    "KccccrcccKKcccrccccK",
    "KuccccccccccccccccuK",
    "KuuccccccccccccccuuK",
    "KuuuuuccccccccuuuuuK",
    ".KuuuuuuuuuuuuuuuuK.",
    ".KKKKKKKKKKKKKKKKKK.",
    "....................",
]

def bob(rows):
    """Second idle frame: the whole sprite one pixel lower (last row must be blank)."""
    if set(rows[-1]) != {"."}:
        raise ValueError("bob() needs a blank last row")
    return ["." * len(rows[0])] + rows[:-1]


# Fast goblin: green skin, red bandana, pointy ears, brown tunic.
GOBLIN_0 = mirror_half([
    "........",
    "......KK",
    ".....Krr",
    "....KrWr",
    "K..KKKKK",
    "KlKGllll",
    ".KlGlyKl",
    "..KGllll",
    "...KGlKK",
    "...KKGlW",
    "..KbBBKK",
    ".KlKBBBB",
    ".KlKBbBB",
    "..KKbbbb",
    "...KlKKK",
    "...KKK..",
    "........",
])

# Shield-bearer: steel helmet behind a big red heater shield facing down (its front).
SHIELD_0 = mirror_half([
    ".........",
    "......KKK",
    ".....KLLL",
    "....KLWLL",
    "....KSLLL",
    "....KKKKK",
    "....KSWKS",
    "..KKKKKKK",
    ".Kyyyyyyy",
    ".Kyrrrrrr",
    ".Kyrrrrry",
    ".Kyrrryyy",
    ".Kyrrrrry",
    "..Kyrrrry",
    "..Kyrrrry",
    "...Kyrrrr",
    "....Kyyyy",
    ".....KKKK",
    ".........",
])

# Golem: blocky grey stone with moss and glowing yellow eyes.
GOLEM_0 = mirror_half([
    "..........",
    "....KKKKKK",
    "...KLLLLSS",
    "...KLSSSSS",
    "...KLSyKSS",
    "...KLSSSSS",
    "...KSSDDDD",
    ".KKKKKKKKK",
    "KLLSKLSSSS",
    "KLSSKSSGGS",
    "KLSSKSSSGS",
    "KSSDKSSSSS",
    "KSSDKSSSSS",
    "KDDDKSDDDD",
    ".KKKKKKKKK",
    ".....KLSK.",
    ".....KSDK.",
    ".....KKKK.",
    "..........",
])

# Big slime: large golden slime; splits into two small golden slimes.
BIG_SLIME_0 = mirror_half([
    "..............",
    "..........KKKK",
    "........KKyyyy",
    "......KKyWWyyy",
    ".....KyWWyyyyy",
    "....KyWyyyyyyy",
    "...KyyWyyyyyyy",
    "..Kyyyyyyyyyyy",
    "..KyyyyyWWWyyy",
    ".KyyyyyyWWKyyy",
    ".KyyyyyyWKKyyy",
    "KTyyyyyyyyyyyy",
    "KTyyyyyyyyyyKr",
    "KTTyyyyyyyyyyy",
    "KTTTyyyyyyyyyy",
    "KbTTTyyyyyyyyy",
    "KbbTTTTyyyyyyy",
    ".KbbbTTTTTTTTT",
    "..KKbbbbbbbbbb",
    "....KKKKKKKKKK",
    "..............",
])

SMALL_SLIME_0 = mirror_half([
    "......",
    "...KKK",
    "..KyWy",
    ".KyWyy",
    ".KyWKy",
    "KTyyyy",
    "KTyyyr",
    "KbTTTT",
    ".KKKKK",
    "......",
])

# Bat: dark wings, red eyes, white fangs. Frame 0 wings up, frame 1 wings down.
BAT_0 = [
    "K....................K",
    "KK.......K..K.......KK",
    "KDK.....KDKKDK.....KDK",
    "KDDK...KDDDDDDK...KDDK",
    "KDSDK.KDDrDDrDDK.KDSDK",
    ".KDSDKDDDDDDDDDDKDSDK.",
    ".KDDSDKDDWDDWDDKDSDDK.",
    "..KDDKKKDDDDDDKKKDDK..",
    "..KDK...KKDDKK...KDK..",
    "...K......KK......K...",
    "......................",
    "......................",
]

BAT_1 = [
    "......................",
    ".........K..K.........",
    "........KDKKDK........",
    ".......KDDDDDDK.......",
    "....KKKDDrDDrDDKKK....",
    "..KKDDKDDDDDDDDKDDKK..",
    ".KDSDDKDDWDDWDDKDDSDK.",
    "KDSDDKKKDDDDDDKKKDDSDK",
    "KDDK.KK.KKDDKK.KK.KDDK",
    "KDK.......KK.......KDK",
    "KK..................KK",
    "......................",
]

# Boss: big horned red demon with yellow eyes and a toothy grin (32x32).
BOSS_0 = mirror_half([
    "................",
    ".KK.............",
    ".KWK............",
    "..KWK...........",
    "..KTWK..........",
    "...KTWK...KKKKKK",
    "...KTTTKKKrrrrrr",
    "....KTTKrrrrrrrr",
    ".....KKrrrrrrrrr",
    ".....KrrrWWrrrrr",
    "....KrrrWrrrrrrr",
    "....KrrKKKKrrrrr",
    "....KrrrKyyKrrrr",
    "....KrrrKyKKrrrr",
    "....KrrrrKKrrrrr",
    "...KbrrrrrKKKKKK",
    "...KbrrrrrKWKWKW",
    "...KbbrrrrKKKKKK",
    "...Kbbrrrrrrrrrr",
    "....Kbbrrrrrrrrr",
    "..KKKKbbrrrrrrrr",
    ".KrrrKbbrrrrrrrr",
    "KrWrrKbbbrrrrrrr",
    "KrrrrKbbbbbrrrrr",
    "KyyyyKKbbbbbbbbb",
    "KrrrrK.KKbbbbbbb",
    ".KKKK...KbbbbKKK",
    "........KbbbbK..",
    "........KbbbbK..",
    ".......KKKKKKK..",
    "................",
    "................",
])


# Fire imp: small red devil with tan horns, a yellow flame tuft and yellow eyes.
IMP_0 = mirror_half([
    "........",
    "......KK",
    ".K...Kyy",
    ".KTK.Kyr",
    "..KTKKKK",
    "...Krrrr",
    "...KryKr",
    "...KrKKr",
    "...KrrKW",
    "....KKrr",
    "..KyKrrr",
    "..KKrrbr",
    "....Krrb",
    "....Krbb",
    "...KrKKK",
    "...KKK..",
    "........",
])

# Ice wisp: floating pale-blue flame with a white core and two dark eyes.
WISP_0 = mirror_half([
    "........",
    ".......K",
    "......KC",
    ".....KCW",
    "....KCWW",
    "...KcCCW",
    "..KcCCCC",
    "..KcCKCC",
    ".KccCKCC",
    ".KcccCCC",
    ".KucccCC",
    "..KuccCc",
    "..KuKcuc",
    "...KK.Ku",
    "......KK",
    "........",
])

# Armored beetle: iron shell split down the middle, blue sheen, yellow eyes, legs.
BEETLE_0 = mirror_half([
    "..........",
    "......K...",
    ".......K..",
    "......KKKK",
    ".....KDyKD",
    "....KKKKKK",
    "..KDSLLSSK",
    "KKDScLSSDK",
    ".KDSLcSSDK",
    "KKDSSSSDDK",
    ".KDDSSSDDK",
    "KKDDDSDDDK",
    "..KDDDDDDK",
    "...KKKKKKK",
    "..........",
])

# Ghost: white sheet with hollow eyes, an open mouth and a wavy hem.
GHOST_0 = mirror_half([
    "........",
    ".....KKK",
    "....KWWW",
    "...KWWWW",
    "..KWLWWW",
    "..KWWKKW",
    "..KWWKKW",
    "..KWWWWW",
    ".KLWWWWK",
    ".KLWWWWK",
    ".KLWWWWW",
    ".KLLWWWW",
    ".KLLLWWW",
    ".KLKLLWK",
    ".KK.KLK.",
    "....KK..",
    "........",
])

# Shaman: green goblin in a brown hood and robe, holding a staff with a green orb.
SHAMAN_0 = [
    "................",
    ".KKK............",
    "KlWlK...KKKKK...",
    "KlllK..KBBBBBK..",
    ".KlK..KBBBBBBBK.",
    ".KBK..KBGGGGGBK.",
    ".KBK..KByGGGyBK.",
    ".KBK..KBGGKGGBK.",
    ".KBK..KBGWWWGBK.",
    ".KBK.KBBBBBBBBBK",
    "KGGGKKBTBBlBBTBK",
    ".KBK.KBTBBBBBTBK",
    ".KBK.KBTBBBBBTBK",
    ".KBK.KBBBBBBBBBK",
    ".KBK..KBBBBBBBK.",
    ".KBK..KKbKKKbKK.",
    ".KKK............",
    "................",
]

# Skeleton archer: white skull and ribs, wooden bow held out to the left.
ARCHER_0 = [
    "................",
    ".....KKKKKK.....",
    "....KWWWWWWK....",
    "....KWKWWKWK....",
    "....KWKWWKWK....",
    "....KLWWWWLK....",
    ".....KWKWKK.....",
    "..K...KKKK......",
    ".KBK.KLWWLK.....",
    ".KBLKKWKKWKK....",
    "KB.LWWLWWLWWK...",
    "KB.L.KWKKWK.....",
    ".KBLKKLWWLKK....",
    "..KB..KWKWK.....",
    "...K..KW.KWK....",
    "......KW..WK....",
    ".....KKK..KKK...",
    "................",
]

# Arrow shot by the skeleton archer, pointing down (its flight direction).
ARROW = [
    "W.W",
    "WBW",
    ".B.",
    ".B.",
    ".B.",
    ".B.",
    "KSK",
    ".K.",
]

# Lich boss: gold crown, white skull with cyan eyes, dark tattered robe (32x32).
LICH_0 = mirror_half([
    "................",
    "................",
    ".........K...K.K",
    ".........KyK.KyK",
    ".........KyyKyyy",
    "........Kyyyyyyr",
    ".......KKKKKKKKK",
    "......KDKWWWWWWW",
    ".....KDKWWWWWWWW",
    ".....KDKWWKKKWWW",
    ".....KDKWWKCKWWW",
    ".....KDKWWKKKWWW",
    ".....KDKLWWWWWWK",
    ".....KDKLLWWWWWW",
    "......KDKWKWKWKW",
    "......KDDKKKKKKK",
    ".....KDDDDKDDDDD",
    "....KDDSDDDKDDDD",
    "...KDDSDDDDDDKCC",
    "..KDDSDDDDDDDDKC",
    "..KDSDDDDDDDDDDK",
    ".KWKSDDDDDDDDDDD",
    "KWWKSDDDDDDDDDDD",
    ".KKDSDDDDDDDDDDD",
    "..KDSDDDDDDDDDDD",
    "..KDDSDDDDDDDDDD",
    "..KDDSDDDDDDDDDD",
    "...KDDSDDDDDDDDD",
    "...KDDDSDDDDDDDD",
    "....KDKDDKDDKDDD",
    "....KK.KKK.KKK.K",
    "................",
])

# Iron giant boss: riveted iron hulk with a red visor slit and huge fists (32x32).
GIANT_0 = mirror_half([
    "................",
    "................",
    "..........KKKKKK",
    ".........KLLLLLL",
    ".........KLSSSSS",
    ".........KLKKKKK",
    ".........KLKrrrr",
    ".........KLKKKKK",
    ".........KSSSSSS",
    "...KKKKKKKKKKKKK",
    "..KLLLLKSLLLLLLL",
    "..KLSSSKSLSSSSSS",
    "..KLSySKSLSSySSS",
    "..KSSSSKSLSSSSSS",
    "..KDSSDKSSSSSKKK",
    "..KLSSKKSSSSSKyy",
    "..KLSSKKSSSSSKyy",
    "..KLSSKKSSSSSSKK",
    "..KLSSKKDSSSSSSS",
    "..KLSSKKDDSSSSSS",
    ".KKKKKKKKDDDDDDD",
    "KLLLLLLKKKKKKKKK",
    "KLSSSSSKKLSSSK..",
    "KLSySSSKKLSSSK..",
    "KDSSSSDKKLSSSK..",
    ".KDDDDK.KLSSSK..",
    "..KKKK..KLSSSK..",
    "........KLDDDK..",
    ".......KLLSSSSK.",
    ".......KDDDDDDK.",
    ".......KKKKKKKK.",
    "................",
])


CANNONBALL = [
    "..KKK..",
    ".KLSDK.",
    "KLWSSDK",
    "KSSSSDK",
    "KSSSDDK",
    ".KDDDK.",
    "..KKK..",
]

CANNON_BASE = mirror_half([
    "............",
    "............",
    "....KKKKKKKK",
    "KKKKKTTTTTTT",
    "KBbKKBBBBBBB",
    "KbBKKBBBBBBB",
    "KBbKKbbbbbbb",
    "KbBKKBBBBBBB",
    "KBbKKBBBBBBB",
    "KbBKKbbbbbbb",
    "KBbKKBBBBBBB",
    "KbBKKBBBBBBB",
    "KBbKKbbbbbbb",
    "KbBKKBBBBBBB",
    "KBbKKBBBBBBB",
    "KKKKKbbbbbbb",
    "....KDDDDDDD",
    "....KKKKKKKK",
    "............",
    "............",
])

# Points up; the game rotates it around CANNON_BARREL pivot (4, 18).
CANNON_BARREL = [
    "KKKKKKKK",
    "KSLLSSDK",
    "KDSSSDDK",
    "KKKKKKKK",
    ".KLSSDK.",
    ".KLSSDK.",
    ".KLSSDK.",
    ".KLSSDK.",
    ".KLSSDK.",
    ".KLSSDK.",
    ".KLSSDK.",
    ".KLSSDK.",
    ".KLSSDK.",
    ".KLSSDK.",
    ".KLSSDK.",
    ".KDDDDK.",
    "KSLSSDDK",
    "KSLSSDDK",
    "KSLSSDDK",
    "KDDDDDDK",
    ".KKKKKK.",
    "........",
]

# Main weapons (design/combat-v5-constellation.md §1). Barrels share the cannon barrel's
# size and pivot (4, 18) so the cannon node draws any of them the same way.
CROSSBOW_BARREL = [
    "...KK...",
    "..KWWK..",
    "...KK...",
    "KK.KK.KK",
    "KbKBBKbK",
    ".KbBBbK.",
    "..KBBK..",
    "..KBBK..",
    "..KBBK..",
    "..KBBK..",
    "..KBBK..",
    "..KBBK..",
    "..KBBK..",
    "..KBBK..",
    "..KBBK..",
    "..KbbK..",
    ".KBBBbK.",
    ".KBBBbK.",
    ".KBBBbK.",
    ".KbbbbK.",
    "..KKKK..",
    "........",
]

MORTAR_BARREL = [
    "........",
    "........",
    "........",
    "........",
    "........",
    "........",
    "........",
    "........",
    "KKKKKKKK",
    "KSLLSSDK",
    "KDSSSDDK",
    "KKKKKKKK",
    "KLSSSSDK",
    "KLSSSSDK",
    "KLSSSSDK",
    "KLSSSSDK",
    "KLSSSSDK",
    "KSLSSDDK",
    "KDDDDDDK",
    ".KKKKKK.",
    "........",
    "........",
]

CRYSTAL_BARREL = [
    "...KK...",
    "..KCcK..",
    ".KCWccK.",
    ".KCccuK.",
    "KCCccuuK",
    "KCccccuK",
    ".KCcuuK.",
    "..KcuK..",
    "...KK...",
    "..KDDK..",
    "..KSDK..",
    "..KSDK..",
    "..KSDK..",
    "..KSDK..",
    "..KSDK..",
    "..KSDK..",
    ".KDDDDK.",
    "KSLSSDDK",
    "KSLSSDDK",
    "KDDDDDDK",
    ".KKKKKK.",
    "........",
]

BOLT = [
    ".W.",
    "WyW",
    ".B.",
    ".B.",
    ".B.",
    ".B.",
    ".B.",
    "KyK",
    "y.y",
]

MORTAR_SHELL = [
    "..KKK..",
    ".KDDDK.",
    "KDSLSDK",
    "KrrrrrK",
    "KDSSSDK",
    ".KDDDK.",
    "..KKK..",
]

CANNON_HUB = [
    "...KKKK...",
    ".KKSSSSKK.",
    ".KSLLSSDK.",
    "KSLWLSSSDK",
    "KSLLSSSSDK",
    "KSSSSSSDDK",
    "KSSSSSDDDK",
    ".KSSDDDDK.",
    ".KKDDDDKK.",
    "...KKKK...",
]

BATTLEMENT = [
    "..KKKKKKKKKKKK..",
    "..KLLLLLLLLLSK..",
    "..KLSSSSSSSSDK..",
    "..KLSSSSSSSSDK..",
    "KKKSDDDDDDDDDKKK",
    "LLLLLLLLLLLLLLLL",
    "LSSSSSSDLSSSSSSD",
    "SSSSSSSDSSSSSSSD",
    "DDDDDDDDDDDDDDDD",
    "SSSDLSSSSSSDLSSS",
    "SSSDSSSSSSSDSSSS",
    "DDDDDDDDDDDDDDDD",
    "LSSSSSSDLSSSSSSD",
    "SSSSSSSDSSSSSSSD",
    "DDDDDDDDDDDDDDDD",
    "KKKKKKKKKKKKKKKK",
]

COURTYARD_FLOOR = [
    "LLLLLLLDLLLLLLLD",
    "LSSSSSSDLSSSSSSD",
    "LSSSSSSDLSSSSSSD",
    "LSSSSSSDLSSSSSSD",
    "LSSSSSSDLSSSSSSD",
    "LSSSSSSDLSSSSSSD",
    "LSSSSSSDLSSSSSSD",
    "DDDDDDDDDDDDDDDD",
    "LLLDLLLLLLLDLLLL",
    "SSSDLSSSSSSDLSSS",
    "SSSDLSSSSSSDLSSS",
    "SSSDLSSSSSSDLSSS",
    "SSSDLSSSSSSDLSSS",
    "SSSDLSSSSSSDLSSS",
    "SSSDLSSSSSSDLSSS",
    "DDDDDDDDDDDDDDDD",
]

WALL_SIDE_LEFT = [
    "DLLK",
    "DSSK",
    "DSSK",
    "KDDK",
] * 4

GRASS_PLAIN = [
    "GGGGGGGGGGGGGGGG",
    "GGGGGGGGGGGGGGGG",
    "GGGGGGGGGGGGGGGG",
    "GGGGGGGGGGGGlGGG",
    "GGGGGGGGGGGGGGGG",
    "GGGGGGGGGGGGGGGG",
    "GGGGGGGGGGGGGGGG",
    "GGGGGGGGGGGGGGGG",
    "GGGGGGGGGGGGGGGG",
    "GGGGGGGGGGGGGGGG",
    "GGGGgGGGGGGGGGGG",
    "GGGGGGGGGGGGGGGG",
    "GGGGGGGGGGGGGGGG",
    "GGGGGGGGGGGGGGGG",
    "GGGGGGGGGGGGGGGG",
    "GGGGGGGGGGGGGGGG",
]

GRASS_A = [
    "GGGGGGGGGGGGGGGG",
    "GGGGGGGGGGGGGGGG",
    "GGgGgGGGGGGGGGGG",
    "GGGgGGGGGGGGGGGG",
    "GGGGGGGGGGGlGGGG",
    "GGGGGGGGGGGGGGGG",
    "GGGGGGGGGGGGGGGG",
    "GGGGGGGGgGgGGGGG",
    "GGGGGGGGGgGGGGGG",
    "GGlGGGGGGGGGGGGG",
    "GGGGGGGGGGGGGGGG",
    "GGGGGGGGGGGGGgGg",
    "GGGGGGGGGGGGGGgG",
    "GGGGGlGGGGGGGGGG",
    "GGGGGGGGGGGGGGGG",
    "GGGGGGGGGGGGGGGG",
]

GRASS_B = [
    "GGGGGGGGGGGGGGGG",
    "GGGGGGGGGlGGGGGG",
    "GGGGGGGGGGGGGGGG",
    "GGGGGGGGGGGGGGGG",
    "GgGgGGGGGGGGGGGG",
    "GGgGGGGGGGGGgGgG",
    "GGGGGGGGGGGGGgGG",
    "GGGGGGlGGGGGGGGG",
    "GGGGGGGGGGGGGGGG",
    "GGGGGGGGGGGGGGGG",
    "GGGGGGGGGGGlGGGG",
    "GGGGgGgGGGGGGGGG",
    "GGGGGgGGGGGGGGGG",
    "GGGGGGGGGGGGGGGG",
    "GlGGGGGGGGGGgGGG",
    "GGGGGGGGGGGGGGGG",
]

DIRT_PATH = [
    "GgBBBBBBBBBBBBgG",
    "GgBBBTBBBBBBBBgG",
    "GGgBBBBBBBbBBBgG",
    "GgBBBBBBBBBBBgGG",
    "GgBBbBBBBBBBBBgG",
    "GgBBBBBBBTTBBBgG",
    "GgBBBBBBBBBBBBgG",
    "GGgBBBBBBBBBBgGG",
    "GgBBBBTBBBBBBBgG",
    "GgBBBBBBBBBbBBgG",
    "GgBBBBBBBBBBBBgG",
    "GgBBbBBBBBBBBgGG",
    "GGgBBBBBBBBBBBgG",
    "GgBBBBBBBTBBBBgG",
    "GgBBBBBBBBBBBBgG",
    "GgBBBBBBBBBBBBgG",
]

FLOWER_WHITE = [
    ".KK.KK.",
    "KWWKWWK",
    ".KWyWK.",
    "KWWKWWK",
    ".KKgKK.",
    "...g...",
    "..gg...",
]

ROCK = [
    "..KKKK..",
    ".KLLSSK.",
    "KLSSSSDK",
    "KSSSSDDK",
    ".KDDDDK.",
    "..KKKK..",
]

TUFT = [
    "...l...",
    ".l.g.l.",
    ".g.g.g.",
    "g.ggg.g",
    ".ggggg.",
]

HEART_FULL = [
    ".KK.KK.",
    "KWrKrrK",
    "KrrrrrK",
    "KrrrrrK",
    ".KrrrK.",
    "..KrK..",
    "...K...",
]

# Wood 9-slice panel for HUD bar and game-over box (patch margin 3).
PANEL = [
    ".KKKKKKKKKK.",
    "KTTTTTTTTTBK",
    "KTbbbbbbbbBK",
    "KTbbbbbbbbBK",
    "KTbbbbbbbbBK",
    "KTbbbbbbbbBK",
    "KTbbbbbbbbBK",
    "KTbbbbbbbbBK",
    "KTbbbbbbbbBK",
    "KTbbbbbbbbBK",
    "KBBBBBBBBBBK",
    ".KKKKKKKKKK.",
]

# Upgrade card icons (16x16, drawn at 6x on the cards).
ICON_BIG_BALL = [
    "................",
    ".....KKKKKK.....",
    "...KKDDDDDDKK...",
    "..KDDDDDDDDDDK..",
    "..KDSLDDDDDDDK..",
    ".KDSWLDDDDDDDDK.",
    ".KDSLSDDDDDDDDK.",
    ".KDDSDDDDDDDDDK.",
    ".KDDDDDDDDDDDDK.",
    ".KDDDDDDDDDDDDK.",
    ".KDDDDDDDDDDDDK.",
    "..KDDDDDDDDDDK..",
    "..KKDDDDDDDDKK..",
    "...KKKDDDDKKK...",
    ".....KKKKKK.....",
    "................",
]

ICON_BOUNCE = [
    "yy............LK",
    "..yy..........LK",
    "....yy........SK",
    "......yy......LK",
    "........yy....LK",
    "..........yy..SK",
    "............y.LK",
    ".............yLK",
    "............y.SK",
    "..........yy..LK",
    "........yy....LK",
    "..KKKyy.......SK",
    ".KDDDK........LK",
    ".KDWDK........LK",
    ".KDDDK........SK",
    "..KKK.........LK",
]

ICON_FAST_RELOAD = [
    "................",
    ".........KKKK...",
    "........KWyyK...",
    ".......KyyyK....",
    "......KyyyK.....",
    ".....KyyyK......",
    "....KyyyyKKKK...",
    "...KyyyyyyyyK...",
    "...KKKKyyyyK....",
    "......KyyyK.....",
    ".....KyyyK......",
    "....KyyyK.......",
    "...KyyK.........",
    "..KyK...........",
    "..KK............",
    "................",
]

ICON_DOUBLE_SHOT = mirror_half([
    "........",
    "..KKK...",
    ".KDDDK..",
    ".KDWDK..",
    ".KDDDK..",
    "..KKK...",
    "...W....",
    "...W....",
    "....W...",
    "....W...",
    ".....W..",
    ".....W..",
    "......W.",
    ".....KKK",
    "....KDDD",
    "....KKKK",
])

ICON_POWER = mirror_half([
    "........",
    ".......y",
    "..y....y",
    "...y..yy",
    "...yy.yr",
    "....yyrr",
    ".yyyyrrr",
    "..yyrrrW",
    "..yyrrrW",
    ".yyyyrrr",
    "....yyrr",
    "...yy.yr",
    "...y..yy",
    "..y....y",
    ".......y",
    "........",
])

ICON_REPAIR = [
    "................",
    "..KKKK....KKKK..",
    ".KWrrrK..KrrrrK.",
    "KWWrrrrKKrrrrrrK",
    "KWrrrrrrrrrrrrrK",
    "KrrrrrrWWrrrrrrK",
    "KrrrrrrWWrrrrrrK",
    ".KrrrWWWWWWrrrK.",
    ".KrrrWWWWWWrrrK.",
    "..KrrrrWWrrrrK..",
    "...KrrrWWrrrK...",
    "....KrrrrrrK....",
    ".....KrrrrK.....",
    "......KrrK......",
    ".......KK.......",
    "................",
]

ICON_MAX_WALL = [
    ".......yy.......",
    "......yyyy......",
    ".....yyyyyy.....",
    ".......yy.......",
    ".......yy.......",
    "KKK.KKKKKKKK.KKK",
    "KLK.KLLLLLLK.KLK",
    "KSKKKSSSSSSKKKSK",
    "KLLLLLLSLLLLLLLK",
    "KSSSSKSSSSSKSSSK",
    "KDDDDKDDDDDKDDDK",
    "KKKKKKKKKKKKKKKK",
    "KLLSLLLLLKLLLLSK",
    "KSSSSKSSSSSSKSSK",
    "KDDDDKDDDDDDKDDK",
    "KKKKKKKKKKKKKKKK",
]

# HUD mute toggle (12x12, drawn at 4x): speaker with sound waves / with a red X.
SPEAKER_ON = [
    "....KK......",
    "...KWK...y..",
    "..KWWK....y.",
    "KKWWWK.y..y.",
    "KWWWWK..y..y",
    "KWWWWK..y..y",
    "KWWWWK..y..y",
    "KKWWWK.y..y.",
    "..KWWK....y.",
    "...KWK...y..",
    "....KK......",
    "............",
]

SPEAKER_OFF = [
    "....KK......",
    "...KWK......",
    "..KWWK......",
    "KKWWWK.r...r",
    "KWWWWK..r.r.",
    "KWWWWK...r..",
    "KWWWWK..r.r.",
    "KKWWWK.r...r",
    "..KWWK......",
    "...KWK......",
    "....KK......",
    "............",
]

# HUD pause button (12x12, drawn at 4x): two white bars (story-025-flow-polish).
PAUSE = [
    "............",
    "..KKK..KKK..",
    "..KWK..KWK..",
    "..KWK..KWK..",
    "..KWK..KWK..",
    "..KWK..KWK..",
    "..KWK..KWK..",
    "..KWK..KWK..",
    "..KWK..KWK..",
    "..KWK..KWK..",
    "..KKK..KKK..",
    "............",
]


# --- Stage theme tiles (story-010-random-map-themes) ---------------------------
# Ground tiles are 16x16 speckled fills, path tiles 8x8 (paths are drawn as
# chains of them). The speckle pattern comes from a fixed LCG so every rebuild
# produces identical PNGs.


def speckle(size, base, specks, seed):
    """size x size tile of [base] with (char, count) specks at seeded spots."""
    grid = [[base] * size for _ in range(size)]
    state = seed
    for ch, count in specks:
        for _ in range(count):
            state = (state * 1103515245 + 12345) & 0x7FFFFFFF
            x = state % size
            state = (state * 1103515245 + 12345) & 0x7FFFFFFF
            y = state % size
            grid[y][x] = ch
    return ["".join(row) for row in grid]


def streaks(size, base, ch, rows_at, seed):
    """Ground with short horizontal streaks (dune ripples, cracks) on [rows_at]."""
    grid = [list(row) for row in speckle(size, base, [], seed)]
    state = seed
    for y in rows_at:
        state = (state * 1103515245 + 12345) & 0x7FFFFFFF
        start = state % (size - 5)
        for x in range(start, start + 4 + state % 3):
            grid[y][x] = ch
    return ["".join(row) for row in grid]


THEME_SPRITES = {
    # Meadow keeps grass_* ground and flower/rock/tuft decorations; new dirt trail tiles.
    "path_dirt_a": speckle(8, "B", [("b", 4), ("T", 2)], 11),
    "path_dirt_b": speckle(8, "B", [("b", 3), ("T", 3)], 12),
    # Desert: sand with dune ripples, packed darker sand trail.
    "sand_plain": speckle(16, "a", [("A", 3), ("T", 2)], 21),
    "sand_a": streaks(16, "a", "A", [3, 8, 13], 22),
    "sand_b": streaks(16, "a", "A", [5, 11], 23),
    "path_sand_a": speckle(8, "A", [("T", 4), ("b", 2)], 24),
    "path_sand_b": speckle(8, "A", [("T", 3), ("b", 3)], 25),
    "dry_bush": [
        "..b.b..",
        ".b.bb.b",
        "..bbBb.",
        ".bBbb..",
        "..KbK..",
    ],
    "bones": [
        "WK....KW",
        ".WKKKKW.",
        ".KWWWWK.",
        "WK....KW",
    ],
    "desert_stone": recolor([
        "..KKKK..",
        ".KTTAAK.",
        "KTAAAAbK",
        ".KbbbbK.",
        "..KKKK..",
    ], {}),
    "dune": [
        "....TTT....",
        "..TTaaaAA..",
        ".TaaaaaaAA.",
        "TaaaaaaaaAA",
    ],
    # Snowfield: snow with blue shading, trampled grey-blue trail.
    "snow_plain": speckle(16, "n", [("N", 4), ("W", 3)], 31),
    "snow_a": streaks(16, "n", "N", [4, 10], 32),
    "snow_b": speckle(16, "n", [("N", 8), ("C", 2)], 33),
    "path_snow_a": speckle(8, "N", [("L", 4), ("S", 1)], 34),
    "path_snow_b": speckle(8, "N", [("L", 3), ("n", 3)], 35),
    "snow_rock": [
        "..WWWW..",
        ".WnnnNK.",
        "KSSSSDDK",
        ".KDDDDK.",
        "..KKKK..",
    ],
    "ice_shard": [
        "...K...",
        "..KCK..",
        ".KCcCK.",
        ".KcCcK.",
        "KcCcccK",
        ".KKKKK.",
    ],
    "snow_pine": [
        "...W...",
        "..WgW..",
        ".WgWgW.",
        "..gWg..",
        ".WgggW.",
        "WgWgWgW",
        "...b...",
    ],
    "snow_tuft": [
        ".N...N.",
        "..N.N..",
        "NnnNnnN",
    ],
    # Volcano: dark rock with cracks and glowing lava veins, ash trail.
    "basalt_plain": speckle(16, "v", [("V", 6), ("K", 3)], 41),
    "basalt_a": streaks(16, "v", "K", [2, 9, 14], 42),
    "basalt_b": streaks(16, "v", "o", [6], 43),
    "path_ash_a": speckle(8, "e", [("V", 4), ("L", 1)], 44),
    "path_ash_b": speckle(8, "e", [("V", 3), ("D", 2)], 45),
    "lava_crack": [
        "K.....K",
        ".KoK.Ko",
        "..KoKoK",
        "...Ky..",
    ],
    "ember_stone": [
        "..KKKK..",
        ".KVVVoK.",
        "KVVoVVvK",
        ".KvvvvK.",
        "..KKKK..",
    ],
    "dead_stump": [
        ".K.K.",
        "KbKbK",
        "KbbbK",
        "KbBbK",
        "KKKKK",
    ],
    "smoke_vent": [
        "..e.e..",
        "...e...",
        "..KoK..",
        ".KvovK.",
        "KVvvvVK",
    ],
    # Swamp: murky green ground with water spots, mud trail.
    "swamp_plain": speckle(16, "m", [("M", 6), ("g", 3)], 51),
    "swamp_a": speckle(16, "m", [("w", 7), ("M", 4)], 52),
    "swamp_b": streaks(16, "m", "M", [3, 12], 53),
    "path_mud_a": speckle(8, "h", [("b", 4), ("M", 2)], 54),
    "path_mud_b": speckle(8, "h", [("b", 3), ("w", 2)], 55),
    "reeds": [
        ".l...l.",
        ".G.l.G.",
        ".G.G.G.",
        "GG.G.GG",
        ".gGgGg.",
    ],
    "lily_pad": [
        "..wwww..",
        ".wwGGww.",
        "wwGlGGww",
        ".wwGGww.",
        "..wwww..",
    ],
    "swamp_mushroom": [
        ".KKK.",
        "KrWrK",
        "KKKKK",
        ".KTK.",
        ".KTK.",
    ],
    "swamp_twig": [
        "b.....",
        ".b..b.",
        "..bb..",
        "..b...",
        ".b....",
    ],
}

# Terrain features (story-011): solids centred on their spot, 8x8 patch tiles with a 2-frame shimmer.
BOULDER = [
    "....KKKKKK....",
    "..KKLLLSSSKK..",
    ".KLLWLLSSSSSK.",
    ".KLLLSSSSSSDK.",
    "KLLSSSSSSSSDDK",
    "KLSSSSSSSSDDDK",
    "KSSSSSSSSDDDDK",
    "KSSSSSSSDDDDDK",
    ".KSSSDDDDDDDK.",
    ".KDDDDDDDDDDK.",
    "..KKKKKKKKKK..",
]
TREE = [
    "....KKKKKK....",
    "..KKGlllGGKK..",
    ".KGllllGGGGgK.",
    "KGllGGGGGGGggK",
    "KGlGGGGGGGgggK",
    "KGGGGGGGGggggK",
    "KgGGGGGGgggggK",
    ".KggGGgggggggK",
    "..KgggggggggK.",
    "...KKKKBbKKK..",
    "......KBbK....",
    "......KBbK....",
    ".....KKBbKK...",
    ".....KKKKKK...",
]
PINE = [
    ".....KK.....",
    "....KnGK....",
    "....KGgK....",
    "...KnGGgK...",
    "...KGGggK...",
    "..KnGGGggK..",
    "..KGGGgggK..",
    ".KnGGGGgggK.",
    ".KGGGGggggK.",
    "KnnGGGgggnnK",
    "KKKKKbBKKKKK",
    ".....KbK....",
    ".....KbK....",
    "....KKKKK...",
]
CACTUS = [
    "....KK....",
    "...KlGK...",
    "...KlGK.K.",
    ".K.KlGKKgK",
    "KgKKlGKlgK",
    "KgKKlGlgK.",
    "KglKlGKKK.",
    ".KglGGK...",
    "..KKlGK...",
    "...KlGK...",
    "...KlGK...",
    "..KKAAKK..",
]
DEAD_TREE = [
    "..K.......K...",
    ".KbK..K..KbK..",
    "..KbK.KbKbK...",
    "...KbKbbbK....",
    "....KbbbK.....",
    "....KbBbK..K..",
    ".K..KbBbK.KbK.",
    "KbK.KbBbKKbK..",
    ".KbKKbBbbbK...",
    "..KbbbBbKK....",
    "...KKbBbK.....",
    "....KbBbK.....",
    "....KbBbK.....",
    "...KvvvvvK....",
    "...KKKKKKK....",
]
BARREL = [
    "..KKKKKK..",
    ".KbBBBBbK.",
    "KDDDDDDDDK",
    "KBrrrrrrBK",
    "KBryyyyrBK",
    "KBrrrrrrBK",
    "KDDDDDDDDK",
    "KbBBTBBbbK",
    "KbBBBBBbbK",
    "KDDDDDDDDK",
    ".KbBBBBbK.",
    "..KKKKKK..",
]
CRYSTAL = [
    "...KK...",
    "..KCcK..",
    "..KCcK..",
    ".KCWccK.",
    ".KCccuK.",
    "KCCccuuK",
    "KCccccuK",
    ".KCcuuK.",
    ".KCcuuK.",
    "..KcuK..",
    ".KDSSDK.",
    "KDDSSDDK",
]
TERRAIN_SPRITES = {
    "boulder": BOULDER,
    "boulder_sand": recolor(BOULDER, {"L": "a", "W": "a", "S": "A", "D": "b"}),
    "boulder_snow": recolor(BOULDER, {"L": "n", "W": "n"}),
    "boulder_basalt": recolor(BOULDER, {"L": "e", "W": "o", "S": "V", "D": "v"}),
    "boulder_moss": recolor(BOULDER, {"L": "G", "W": "l"}),
    "tree": TREE,
    "pine": PINE,
    "cactus": CACTUS,
    "dead_tree": DEAD_TREE,
    "barrel": BARREL,
    "crystal_frost": CRYSTAL,
    "crystal_fire": recolor(CRYSTAL, {"C": "y", "c": "o", "u": "r"}),
    "crystal_shock": recolor(CRYSTAL, {"C": "W", "c": "y", "u": "T"}),
    "water_0": streaks(8, "u", "c", [1, 5], 61),
    "water_1": streaks(8, "u", "c", [3, 7], 62),
    "bog_0": streaks(8, "w", "m", [1, 5], 63),
    "bog_1": streaks(8, "w", "m", [3, 6], 64),
    "ice_0": speckle(8, "C", [("W", 3), ("c", 2)], 65),
    "ice_1": speckle(8, "C", [("W", 2), ("c", 3)], 66),
    "lava_0": speckle(8, "o", [("y", 4), ("r", 4)], 67),
    "lava_1": speckle(8, "o", [("y", 3), ("r", 5)], 68),
}

SPRITES = {
    "slime_0": SLIME_0,
    "slime_1": SLIME_1,
    "goblin_0": GOBLIN_0,
    "goblin_1": bob(GOBLIN_0),
    "shield_0": SHIELD_0,
    "shield_1": bob(SHIELD_0),
    "golem_0": GOLEM_0,
    "golem_1": bob(GOLEM_0),
    "big_slime_0": BIG_SLIME_0,
    "big_slime_1": bob(BIG_SLIME_0),
    "small_slime_0": SMALL_SLIME_0,
    "small_slime_1": bob(SMALL_SLIME_0),
    "bat_0": BAT_0,
    "bat_1": BAT_1,
    "boss_0": BOSS_0,
    "boss_1": bob(BOSS_0),
    "imp_0": IMP_0,
    "imp_1": bob(IMP_0),
    "wisp_0": WISP_0,
    "wisp_1": bob(WISP_0),
    "beetle_0": BEETLE_0,
    "beetle_1": bob(BEETLE_0),
    "ghost_0": GHOST_0,
    "ghost_1": bob(GHOST_0),
    "shaman_0": SHAMAN_0,
    "shaman_1": bob(SHAMAN_0),
    "archer_0": ARCHER_0,
    "archer_1": bob(ARCHER_0),
    "arrow": ARROW,
    "lich_0": LICH_0,
    "lich_1": bob(LICH_0),
    "giant_0": GIANT_0,
    "giant_1": bob(GIANT_0),
    "cannonball": CANNONBALL,
    "cannon_base": CANNON_BASE,
    "cannon_barrel": CANNON_BARREL,
    "cannon_hub": CANNON_HUB,
    "crossbow_barrel": CROSSBOW_BARREL,
    "mortar_barrel": MORTAR_BARREL,
    "crystal_barrel": CRYSTAL_BARREL,
    "bolt": BOLT,
    "mortar_shell": MORTAR_SHELL,
    "battlement": BATTLEMENT,
    "courtyard_floor": COURTYARD_FLOOR,
    "wall_side_left": WALL_SIDE_LEFT,
    "wall_side_right": flip_h(WALL_SIDE_LEFT),
    "grass_plain": GRASS_PLAIN,
    "grass_a": GRASS_A,
    "grass_b": GRASS_B,
    "dirt_path": DIRT_PATH,
    "flower_white": FLOWER_WHITE,
    "flower_red": recolor(FLOWER_WHITE, {"W": "r"}),
    "rock": ROCK,
    "tuft": TUFT,
    "heart_full": HEART_FULL,
    "heart_empty": recolor(HEART_FULL, {"W": "S", "r": "D"}),
    "panel": PANEL,
    "icon_big_ball": ICON_BIG_BALL,
    "icon_bounce": ICON_BOUNCE,
    "icon_fast_reload": ICON_FAST_RELOAD,
    "icon_double_shot": ICON_DOUBLE_SHOT,
    "icon_power": ICON_POWER,
    "icon_repair": ICON_REPAIR,
    "icon_max_wall": ICON_MAX_WALL,
    "speaker_on": SPEAKER_ON,
    "speaker_off": SPEAKER_OFF,
    "pause": PAUSE,
}
SPRITES.update(THEME_SPRITES)
SPRITES.update(TERRAIN_SPRITES)


# Tech tree icons (story-012-cannon-tech-tree): 12x12 node icons and 7x7 state badges.
TECH_BALL = [
    "............",
    "....KKKK....",
    "..KKxxxxKK..",
    ".KxxxxxxxxK.",
    ".KxWxxxxxxK.",
    "KxWxxxxxxxxK",
    "KxxxxxxxxxxK",
    "KxxxxxxxxxzK",
    ".KxxxxxxxzK.",
    ".KxxxxxxzzK.",
    "..KKzzzzKK..",
    "....KKKK....",
]

ICON_SEARING = [
    ".....r......",
    "....rr......",
    "....ryr..r..",
    "...ryyr..rr.",
    "..ryyyyr.ryr",
    "..ryWyyrryyr",
    ".ryyWWyyryyr",
    ".ryWWWWyyyr.",
    ".ryyWWyyyyr.",
    "..ryyyyyyr..",
    "...rrooorr..",
    "....rrrr....",
]

ICON_BLAST = [
    "y.....y....y",
    ".y...ooo..y.",
    "..y.oyyyo.y.",
    "...oyWWWyo..",
    "..oyWWWWWyo.",
    "yooyWWWWWyoy",
    "..oyWWWWWyo.",
    "...oyWWWyo..",
    "..y.oyyyo.y.",
    ".y...ooo..y.",
    "y.....y....y",
    "............",
]

ICON_INFERNO = [
    "..r....r....",
    ".rr...ryr...",
    ".ryr..ryr.r.",
    "ryyr.ryyr.rr",
    "ryyrrryyyrry",
    "ryWyryyWyryy",
    "ryWWyyWWyyWr",
    ".ryWWyWWWyr.",
    "oooooooooooo",
    "rorororororo",
    "oooooooooooo",
    "............",
]

ICON_FROSTBITE = [
    ".....c......",
    "..c..c..c...",
    "...c.C.c....",
    "....CWC.....",
    "cccCWWWCccc.",
    "....CWC.....",
    "...c.C.c....",
    "..c..c..c...",
    ".....c......",
    "............",
    "..uuuuuuuu..",
    "............",
]

ICON_FREEZE = [
    "............",
    ".KKKKKKKKKK.",
    ".KCCCCCCCcK.",
    ".KCWWCCCCcK.",
    ".KCWCCCCCcK.",
    ".KCCCCCCCcK.",
    ".KCCCCCCCcK.",
    ".KCCCCCCccK.",
    ".KcccccccuK.",
    ".KuuuuuuuuK.",
    ".KKKKKKKKKK.",
    "............",
]

ICON_SHATTER = [
    "..C.....C...",
    "...CC..Cc...",
    "..CWc..cC.C.",
    "...c....cCc.",
    ".C........c.",
    "CWc..yy.....",
    ".c...yy...C.",
    "......cC.Cc.",
    "..Cc..cWC.c.",
    ".CWc...c....",
    "..c....C..C.",
    "............",
]

ICON_CHAIN = [
    "WW....yyyy..",
    "WW...yyyy...",
    "....yyyy....",
    "...yyyy.....",
    "..yyyyyyyy..",
    "......yyy...",
    ".....yyy..WW",
    "....yyy...WW",
    "...yy.......",
    "..yy........",
    ".y........WW",
    "..........WW",
]

ICON_OVERCHARGE = [
    "W.W...yyyy..",
    ".W...yWyy...",
    "W.W.yWyy....",
    "...yWyy.....",
    "..yyyWWyyy..",
    "......yWy...",
    ".....yWy....",
    "....yWy..W.W",
    "...yy.....W.",
    "..yy.....W.W",
    ".y..........",
    "............",
]

ICON_STORM = [
    "...LLLL.....",
    "..LWWWWL.LL.",
    ".LWWWWWWLWL.",
    "LWWWWWWWWWWL",
    "LSSSSSSSSSSL",
    ".LLLLyyLLLL.",
    ".....yy.....",
    "....yy......",
    "...yyyyy....",
    ".....yy.....",
    "....yy......",
    "...y........",
]

ICON_BREAKER = [
    "..KKKKKKKK..",
    ".KLLLLyLLLK.",
    ".KLSSSySSLK.",
    ".KLSSyySSLK.",
    ".KLSSySSSLK.",
    ".KLSyySSSLK.",
    "..KLSySSLK..",
    "..KLySSSLK..",
    "...KLSSLK...",
    "....KLLK....",
    ".....KK.....",
    "............",
]

ICON_IMPACT = [
    ".....WW.....",
    "....WWWW....",
    "...WWWWWW...",
    "..WWWWWWWW..",
    ".....WW.....",
    ".....WW.....",
    "............",
    "...KKKKKK...",
    "..KDSSSSDK..",
    "..KSLLSSSK..",
    "..KDSSSSDK..",
    "...KKKKKK...",
]

ICON_SIEGE = [
    "KKKKKKKKKKK.",
    "KrrrrrrrrDK.",
    "KKKKKKKKKKK.",
    "............",
    "....KKKK....",
    "..KKSSSSKK..",
    ".KSLSSSSSDK.",
    ".KSLSSSSSDK.",
    ".KSSSSSSSDK.",
    ".KSSSSSSDDK.",
    "..KKDDDDKK..",
    "....KKKK....",
]

BADGE_LOCK = [
    "..SSS..",
    ".S...S.",
    ".S...S.",
    "LLLLLLL",
    "LLLKLLL",
    "LLLKLLL",
    "LLLLLLL",
]

BADGE_CROSS = [
    "rr...rr",
    "rrr.rrr",
    ".rrrrr.",
    "..rrr..",
    ".rrrrr.",
    "rrr.rrr",
    "rr...rr",
]

BADGE_CHECK = [
    "......l",
    ".....ll",
    "l...ll.",
    "ll.ll..",
    ".lll...",
    "..l....",
    ".......",
]

BADGE_PLUS = [
    "..yyy..",
    "..yyy..",
    "yyyyyyy",
    "yyyyyyy",
    "yyyyyyy",
    "..yyy..",
    "..yyy..",
]

TECH_SPRITES = {
    "tech_fire_shells": recolor(TECH_BALL, {"x": "o", "z": "r", "W": "y"}),
    "tech_searing": ICON_SEARING,
    "tech_blast": ICON_BLAST,
    "tech_inferno": ICON_INFERNO,
    "tech_frost_shells": recolor(TECH_BALL, {"x": "c", "z": "u"}),
    "tech_frostbite": ICON_FROSTBITE,
    "tech_freeze": ICON_FREEZE,
    "tech_shatter": ICON_SHATTER,
    "tech_shock_shells": recolor(TECH_BALL, {"x": "y", "z": "T"}),
    "tech_chain": ICON_CHAIN,
    "tech_overcharge": ICON_OVERCHARGE,
    "tech_storm": ICON_STORM,
    "tech_heavy_shells": recolor(TECH_BALL, {"x": "S", "z": "D", "W": "L"}),
    "tech_breaker": ICON_BREAKER,
    "tech_impact": ICON_IMPACT,
    "tech_siege": ICON_SIEGE,
    "badge_lock": BADGE_LOCK,
    "badge_cross": BADGE_CROSS,
    "badge_check": BADGE_CHECK,
    "badge_plus": BADGE_PLUS,
}
SPRITES.update(TECH_SPRITES)

# Sub-weapons (story-013-sub-weapons-cards): 16x16 turrets pointing up (the game
# rotates them toward their target), the slot pedestal, bolts and flame particles.
# The firing pose is the turret one pixel lower (recoil); card icons reuse the turrets.
TURRET_FLAMER = [
    "......KKKK......",
    "......KoyK......",
    "......KDSK......",
    "......KDSK......",
    ".....KKDSKK.....",
    "....KDDDSSSK....",
    "...KKKKKKKKKK...",
    "..KrrrroorrrrK..",
    "..KrrooyyoorrK..",
    "..KroyyWWyyorK..",
    "..KroyyWWyyorK..",
    "..KrrooyyoorrK..",
    "..KDrrooorrrDK..",
    "...KDDDDDDDDK...",
    "....KKKKKKKK....",
    "................",
]

TURRET_CROSSBOW = [
    "................",
    ".......KK.......",
    "......KCWK......",
    "......KccK......",
    "..KK..KbbK..KK..",
    ".KTBK.KbbK.KBTK.",
    "KTBBBKKbbKKBBBTK",
    "KBK.KBBBBBBK.KBK",
    "KWK..KBbbBK..KWK",
    ".KWK.KBbbBK.KWK.",
    "..KWKKBbbBKKWK..",
    "...KKKBbbBKKK...",
    "......KbbK......",
    "......KBBK......",
    ".......KK.......",
    "................",
]

TURRET_TESLA = [
    "................",
    "......KKKK......",
    ".....KCyyCK.....",
    "....KyWWyyyK....",
    "....KyWyyyTK....",
    ".....KyyyTK.....",
    "......KSSK......",
    ".....KTbbTK.....",
    ".....KSSSSK.....",
    ".....KTbbTK.....",
    ".....KSSSSK.....",
    "....KKTbbTKK....",
    "...KDDSSSSDDK...",
    "...KDDDDDDDDK...",
    "....KKKKKKKK....",
    "................",
]

TURRET_BALLISTA = [
    ".......KK.......",
    "......KLLK......",
    "......KSSK......",
    ".KKK..KBBK..KKK.",
    "KbBBKKKBBKKKBBbK",
    "KBK.KBBBBBBK.KBK",
    "KBK..KTBBTK..KBK",
    "KLK..KBBBBK..KLK",
    ".KLK.KbBBbK.KLK.",
    "..KLKKbBBbKKLK..",
    "...KKKbBBbKKK...",
    "......KBBK......",
    "......KbbK......",
    ".....KDDDDK.....",
    ".....KKKKKK.....",
    "................",
]

PEDESTAL = [
    "..KKKKKKKKKKKK..",
    ".KLLLLLLLLLLLSK.",
    ".KLSSSSSSSSSSDK.",
    "KKKKKKKKKKKKKKKK",
    "KLSSSSDLSSSSSSDK",
    "KSSSSSDSSSSSSSDK",
    "KDDDDDDDDDDDDDDK",
    ".KKKKKKKKKKKKKK.",
]

FROST_BOLT = [
    ".W.",
    "KCK",
    "KcK",
    ".u.",
    ".u.",
    ".u.",
    "KCK",
    "C.C",
]

BALLISTA_BOLT = [
    ".L.",
    "KLK",
    "KSK",
    ".b.",
    ".B.",
    ".B.",
    ".B.",
    ".B.",
    ".B.",
    ".b.",
    "rBr",
    "r.r",
]

FLAME_0 = [
    ".oo.",
    "oyyo",
    "oyWo",
    ".oo.",
]

FLAME_1 = [
    ".rr.",
    "roor",
    "rorr",
    ".rr.",
]

SUB_WEAPON_SPRITES = {
    "turret_flamer": TURRET_FLAMER,
    "turret_flamer_fire": bob(TURRET_FLAMER),
    "turret_crossbow": TURRET_CROSSBOW,
    "turret_crossbow_fire": bob(TURRET_CROSSBOW),
    "turret_tesla": TURRET_TESLA,
    "turret_tesla_fire": bob(TURRET_TESLA),
    "turret_ballista": TURRET_BALLISTA,
    "turret_ballista_fire": bob(TURRET_BALLISTA),
    "pedestal": PEDESTAL,
    "frost_bolt": FROST_BOLT,
    "ballista_bolt": BALLISTA_BOLT,
    "flame_0": FLAME_0,
    "flame_1": FLAME_1,
    "icon_flamer": TURRET_FLAMER,
    "icon_crossbow": TURRET_CROSSBOW,
    "icon_tesla": TURRET_TESLA,
    "icon_ballista": TURRET_BALLISTA,
}
SPRITES.update(SUB_WEAPON_SPRITES)


# Passive skill icons, 16x16 (story-014-passives; design/combat-v2.md §5).
def disc_icon(bands):
    """A 16x16 disc: bands are (outer radius, char) pairs from the outside in."""
    rows = []
    for y in range(16):
        row = ""
        for x in range(16):
            d = ((x - 7.5) ** 2 + (y - 7.5) ** 2) ** 0.5
            ch = "."
            for radius, band in bands:
                if d <= radius:
                    ch = band
            row += ch
        rows.append(row)
    return rows


ICON_PASSIVE_REGEN = mirror_half([
    "........",
    "..KKKK..",
    ".KGGGGK.",
    "KGllGGGK",
    "KGlGGGGG",
    "KGGGGGGW",
    "KGGGGGGW",
    ".KGGGWWW",
    ".KGGGWWW",
    "..KGGGGW",
    "...KGGGW",
    "....KGGG",
    ".....KGG",
    "......KG",
    ".......K",
    "........",
])

ICON_PASSIVE_CRITICAL = mirror_half([
    "........",
    ".......K",
    "..K...Ky",
    "..KyK.Ky",
    "...Kyyyo",
    "...Kyooo",
    "..Kyooyy",
    "KKyooyyW",
    "KyyooyWW",
    "..Kyooyy",
    "...Kyooo",
    "...Kyyyo",
    "..KyK.Ky",
    "..K...Ky",
    ".......K",
    "........",
])

ICON_PASSIVE_EXPLOIT = disc_icon([(7.6, "K"), (6.6, "r"), (5.2, "W"), (3.8, "r"), (2.2, "y")])

ICON_PASSIVE_EXECUTE = mirror_half([
    "........",
    "....KKKK",
    "...KWWWW",
    "..KWWWWW",
    "..KWWWWW",
    "..KWKKKW",
    "..KWKKKW",
    "..KLKKKW",
    "..KLWWWW",
    "...KLWWW",
    "....KWWK",
    "....KWKW",
    "....KWKW",
    ".....KKK",
    "........",
    "........",
])

ICON_PASSIVE_COOLDOWN = mirror_half([
    "........",
    "..KKKKKK",
    "..KTTTTT",
    "...KcccC",
    "...KCccc",
    "....KCcc",
    ".....Kcc",
    "......Kc",
    "......Kc",
    ".....K.c",
    "....K..c",
    "...K..cc",
    "...KcCcc",
    "..KTTTTT",
    "..KKKKKK",
    "........",
])

ICON_PASSIVE_MIDAS = [
    row[:6] + ("TT" if 3 <= y <= 12 else row[6:8]) + row[8:]
    for y, row in enumerate(disc_icon([(7.6, "K"), (6.6, "T"), (5.6, "y")]))
]

PASSIVE_SPRITES = {
    "passive_wall_regen": ICON_PASSIVE_REGEN,
    "passive_critical": ICON_PASSIVE_CRITICAL,
    "passive_exploit": ICON_PASSIVE_EXPLOIT,
    "passive_execute": ICON_PASSIVE_EXECUTE,
    "passive_cooldown": ICON_PASSIVE_COOLDOWN,
    "passive_midas": ICON_PASSIVE_MIDAS,
}
SPRITES.update(PASSIVE_SPRITES)

# Active skills (story-015-active-skills): 16x16 icons drawn at 4x on the skill
# bar buttons, and the 32x32 bevelled button they sit on.
ICON_ACTIVE_METEOR = [
    "................",
    "............yy..",
    "..........yyoy..",
    "........yyoory..",
    "......yyoorry...",
    ".....yoorrry....",
    "....KKKKrry.....",
    "...KVVoeKy......",
    "..KVooeVVK......",
    "..KVeVVVVK......",
    "..KVVVVvVK......",
    "..KVVvVVVK......",
    "...KVVVVK.......",
    "....KKKK........",
    "................",
    "................",
]

ICON_ACTIVE_BULWARK = mirror_half([
    "........",
    "..KKKKKK",
    ".KLLLLLL",
    ".KLSSSSS",
    ".KLSyyyy",
    ".KLSyrrr",
    ".KLSyrrr",
    ".KLSyrrr",
    ".KLSyrrr",
    "..KLSyrr",
    "..KLSyrr",
    "...KLSyr",
    "....KLSy",
    ".....KLS",
    "......KK",
    "........",
])

ICON_ACTIVE_BLIZZARD = [
    "................",
    ".......CC.......",
    "..C...CWWC...C..",
    "...C...CC...C...",
    "....C..CC..C....",
    ".C...C.CC.C...C.",
    "..CC..CCCC..CC..",
    ".CWWCCCWWCCCWWC.",
    ".CWWCCCWWCCCWWC.",
    "..CC..CCCC..CC..",
    ".C...C.CC.C...C.",
    "....C..CC..C....",
    "...C...CC...C...",
    "..C...CWWC...C..",
    ".......CC.......",
    "................",
]

ICON_ACTIVE_THUNDER = [
    "................",
    "........KKKKK...",
    ".......KyyyyK...",
    "......KyyyyK....",
    ".....KyyyyK.....",
    "....KyyyyK......",
    "...KyyyyyKKKK...",
    "..KyyyyyyyyyK...",
    "..KKKKKyyyyK....",
    "......KyyyK.....",
    ".....KyyyK......",
    "....KyyWK.......",
    "....KyWK........",
    "...KyWK.........",
    "...KWK..........",
    "...KK...........",
]


def bevel_button(size):
    """Square button face: rounded outline, light top-left and dark bottom-right bevel, dark centre."""
    rows = []
    last = size - 1
    for y in range(size):
        row = ""
        for x in range(size):
            corner = (x in (0, last)) and (y in (0, last))
            if corner:
                row += "."
            elif x in (0, last) or y in (0, last):
                row += "K"
            elif x in (1, 2) or y in (1, 2):
                row += "D" if (x >= last - 2 or y >= last - 2) else "L"
            elif x >= last - 2 or y >= last - 2:
                row += "D"
            else:
                row += "K"
        rows.append(row)
    return rows


ACTIVE_SPRITES = {
    "active_meteor": ICON_ACTIVE_METEOR,
    "active_bulwark": ICON_ACTIVE_BULWARK,
    "active_blizzard": ICON_ACTIVE_BLIZZARD,
    "active_thunder": ICON_ACTIVE_THUNDER,
    "skill_button": bevel_button(32),
}
SPRITES.update(ACTIVE_SPRITES)


# Gold and armory sprites (story-016-gold-armory; design/combat-v2.md §7).
COIN = [
    "..KKKK..",
    ".KyyyyK.",
    "KyWyyyTK",
    "KyWyTyTK",
    "KyyyTyTK",
    "KyyyyTTK",
    ".KTTTTK.",
    "..KKKK..",
]

ICON_ARMORY_TP = [
    ".......KK.......",
    "......KyyK......",
    "......KyyK......",
    ".....KyWyyK.....",
    "KKKKKKyWyyKKKKKK",
    "KyyyyyWyyyyyyyTK",
    ".KyyyWyyyyyyyTK.",
    "..KyyyyyyyyyTK..",
    "...KyyyyyyyTK...",
    "...KyyyyyyyTK...",
    "..KyyyyTTyyyTK..",
    "..KyyyTKKTyyTK..",
    ".KyyyTK..KTyyTK.",
    ".KyyTK....KTyTK.",
    "KyTKK......KKTK.",
    "KKK..........KK.",
]

ARMORY_SPRITES = {
    "coin": COIN,
    "armory_tp": ICON_ARMORY_TP,
    # Gold gain: the coin at twice the size, so it reads as "more gold" next to the counter coin.
    "armory_gold": ["".join(ch * 2 for ch in row) for row in COIN for _ in range(2)],
}
SPRITES.update(ARMORY_SPRITES)


# Heroes (story-024-heroes; design/combat-v3.md §7): knight (steel helm, blue tabard),
# ranger (green hood, brown cloak), mage (blue pointed hat, white beard).
HERO_KNIGHT_0 = mirror_half([
    "........",
    ".....KKK",
    "....KLWL",
    "....KLLL",
    "....KSKK",
    "....KSTK",
    "....KKSS",
    "..KKSKcc",
    ".KSSKccc",
    ".KLSKcyy",
    ".KSSKccc",
    "..KKKuuu",
    "....KSSK",
    "....KDDK",
    "....KKKK",
    "........",
    "........",
])

HERO_RANGER_0 = mirror_half([
    "........",
    "......KK",
    ".....KGG",
    "....KGGG",
    "....KGTT",
    "....KGKT",
    "....KGTT",
    "...KGGKK",
    "..KbGGGG",
    ".KbBBGyG",
    "..KbBBBB",
    "..KbBBBB",
    "....KBBK",
    "....KbbK",
    "....KKKK",
    "........",
    "........",
])

HERO_MAGE_0 = mirror_half([
    ".......K",
    "......Ku",
    "......Ku",
    ".....Kuy",
    "....Kuuu",
    "..KKKKKK",
    "....KTTT",
    "....KTKT",
    "....KWWW",
    "...KuKWW",
    "..Kuuucu",
    "..Kuuuuu",
    "..Kucuuu",
    "...Kuuuu",
    "...KKKKK",
    "........",
    "........",
])


# v4 heroes (design/combat-v4.md §5): rogue (dark hood, yellow eyes, daggers), frost archer
# (white-blue hood and cloak), storm shaman (horned purple hood, lightning staff), cleric
# (white robe, gold trim, red cross).
HERO_ROGUE_0 = mirror_half([
    "........",
    "......KK",
    ".....KDD",
    "....KDDD",
    "....KDKy",
    "....KDDT",
    "....KKDD",
    "...KDDKK",
    "..KLKDDD",
    ".KLKDDbD",
    "..KKDDDD",
    "...KDDDD",
    "....KDDK",
    "....KbbK",
    "....KKKK",
    "........",
    "........",
])

HERO_FROST_0 = mirror_half([
    "........",
    "......KK",
    ".....KNN",
    "....KNCC",
    "....KNTT",
    "....KNKT",
    "....KNTT",
    "...KNNKK",
    "..KbNccc",
    ".KbKcCWc",
    "..KbcccN",
    "..KbcccN",
    "....KccK",
    "....KuuK",
    "....KKKK",
    "........",
    "........",
])

HERO_SHAMAN_0 = mirror_half([
    "...K....",
    "...KK.KK",
    "....KKQQ",
    "....KQQQ",
    "....KQTT",
    "....KQKT",
    "....KQTT",
    "..KyKQQQ",
    "..KyKqqq",
    ".KyKqqyq",
    "..KBKqqq",
    "..KBKqqq",
    "..KBKqqK",
    "....KQQK",
    "....KKKK",
    "........",
    "........",
])

HERO_CLERIC_0 = mirror_half([
    "........",
    "......KK",
    ".....KWW",
    "....KWTT",
    "....KWKT",
    "....KWTT",
    "....KKWW",
    "...KWWWr",
    "..KyKWrr",
    ".KyyKWWr",
    "..KyKWWW",
    "...KWWWy",
    "...KWWWW",
    "....KyyK",
    "....KKKK",
    "........",
    "........",
])

HERO_SPRITES = {}
for _name, _rows in (("knight", HERO_KNIGHT_0), ("ranger", HERO_RANGER_0), ("mage", HERO_MAGE_0),
                     ("rogue", HERO_ROGUE_0), ("frost_archer", HERO_FROST_0),
                     ("storm_shaman", HERO_SHAMAN_0), ("cleric", HERO_CLERIC_0)):
    HERO_SPRITES["hero_%s_0" % _name] = _rows
    HERO_SPRITES["hero_%s_1" % _name] = bob(_rows)
SPRITES.update(HERO_SPRITES)



# Siege zombies (story-030-siege-zombies; design/combat-v4.md §4): pale green skin,
# purple rags, hollow eyes. Creatures bob; the two wheeled engines turn their wheels.
def paint(rows, x, y, block):
    """Copy of rows with block's non-'.' pixels drawn with its top-left at (x, y)."""
    out = [list(row) for row in rows]
    for dy, line in enumerate(block):
        for dx, ch in enumerate(line):
            if ch != ".":
                out[y + dy][x + dx] = ch
    return ["".join(row) for row in out]


def spin(rows, y0, y1):
    """Second frame of a wheeled engine: swaps the wheel spoke shades in rows y0..y1."""
    return [recolor([row], {"D": "L", "L": "D"})[0] if y0 <= i <= y1 else row
            for i, row in enumerate(rows)]


ZOMBIE_0 = mirror_half([
    "........",
    "....KKKK",
    "...KZzzz",
    "...Kzzzz",
    "...KzKKz",
    "...KzzzZ",
    "...KZzKK",
    "....KZZZ",
    "..KKqqqq",
    ".KzKqQqq",
    "KzKKqqqx",
    "KZK.KqQq",
    ".K..KqqQ",
    "....KQQK",
    "....KZK.",
    "....KZK.",
    "...KKKK.",
    "........",
])

THROWER_0 = mirror_half([
    "........",
    ".....KKK",
    "....KLLL",
    "...KLSSS",
    "...KSSSD",
    ".KK.KKKK",
    "KzK.KZZZ",
    "KzK.Kzzz",
    "KzKKzKKz",
    ".KzKzzzz",
    "..KKZKKK",
    "...KqqqQ",
    "...KqqQq",
    "...KqqqQ",
    "....KQKK",
    "....KZK.",
    "...KKKK.",
    "........",
])

SPITTER_0 = mirror_half([
    "........",
    "....KKKK",
    "...KZzzz",
    "..KzzKPz",
    "..KzzzzZ",
    "...KzKKK",
    "...KzKPP",
    "....KKKP",
    ".KK.KqPP",
    "KzKKqPPP",
    "KZKqPPyP",
    ".KKqPPPP",
    "...KqPPP",
    "....KqqK",
    "....KZK.",
    "....KZK.",
    "...KKKK.",
    "........",
])

BOMBER_0 = paint(mirror_half([
    "........",
    "........",
    "........",
    "....KKKK",
    "...KZzzz",
    "...KzKKz",
    "...KzrKz",
    "....KZZK",
    "..KKKKKK",
    ".KzKrrrr",
    ".KzKrxrr",
    ".KzKrrrr",
    "..KKrxrr",
    "...KKKKK",
    "....KZK.",
    "....KZK.",
    "...KKKK.",
    "........",
]), 9, 0, [".y.", "yKy", ".K.", ".K."])

SHIELD_ZOMBIE_0 = mirror_half([
    ".........",
    ".....KKKK",
    "....KZzzz",
    "....KzKKz",
    "....KzzzZ",
    "....KZKKK",
    ".KKKKKKKK",
    "KbBBBBBBB",
    "KbBTBBbBB",
    "KbBBBBbBB",
    "KbSSSSSSS",
    "KbBBBBbBB",
    "KbBTBBbBB",
    "KbBBBBbBB",
    ".KKKKKKKK",
    ".....KZK.",
    "....KKKK.",
    ".........",
])

# Battering ram: iron-plated roof over a log cart, iron-capped log poking out front.
RAM_0 = mirror_half([
    "..............",
    "..........KKKK",
    "........KKSSSS",
    "......KKSLSSSS",
    "....KKSLSSSDSS",
    "..KKSLSSSSSDSS",
    ".KSLSSSSSSSDSS",
    ".KDDDDDDDDDDDD",
    ".KbBBBBBBBKbTT",
    ".KbBTBBBBBKbTT",
    ".KbBBBBBBBKbTb",
    "KKKKKKKKBBKbTT",
    "KDLDK.KbBBKbTT",
    "KLDLK.KbBBKbTb",
    "KDLDK.KKKKKbTT",
    "KKKKK.....KSSS",
    "..........KSLS",
    "...........KSS",
    "............KK",
    "..............",
])

# Siege ballista: wide bow arms and string over a wooden carriage, red-fletched bolt
# pointing down the middle, wheels at the sides.
BALLISTA_0 = mirror_half([
    "............KK",
    "KKK........KrS",
    "KBBKK......KrS",
    ".KBBBKKK....KS",
    "..KKBBBBKKKKKS",
    "...LKKBBBBBBBS",
    "....L.KKKKKKbS",
    ".....L....KbBS",
    "......L...KbBS",
    ".......L.KbBBS",
    "........LKbBBS",
    "..KKKKKKKKKKKS",
    ".KbBBBBBBBBBBS",
    ".KbBTBBBBBBBBS",
    ".KbBBBBBBBBBBS",
    "KKKKKKKKKKKKKL",
    "KDLDK......KLW",
    "KLDLK.......KL",
    "KDLDK........K",
    "KKKKK.........",
    "..............",
])

# Splitting brute: huge stitched zombie (splits into three zombies).
BRUTE_0 = mirror_half([
    "..............",
    "..........KKKK",
    "........KKZzzz",
    ".......KZzzzzz",
    ".......KzzKKzz",
    ".......KzzKrzz",
    ".......KZzzzzz",
    "........KZzKKK",
    "....KKKKKKZZZZ",
    "...KzzzKqqqqqq",
    "..KzzzzKqqqqQq",
    ".KzzzZKzzzzzzz",
    ".KzzZKzzzzzzzz",
    ".KzZKZzzzzxKxz",
    "KzzKZzzzzzzKzz",
    "KzZKZzzzzzxKxz",
    "KZZKZzzzzzzKzz",
    "KzzKZZzzzzzzzz",
    ".KKKKZZZZZZZZZ",
    ".....KqqqqqqqQ",
    ".....KqQqqqqQq",
    ".....KqqqKKKKK",
    ".....KZzzK....",
    ".....KZzzK....",
    "....KZzzzK....",
    "....KKKKKK....",
    "..............",
])

# Warlock: hooded zombie in purple robes with a staff topped by a cyan shield orb.
WARLOCK_0 = paint(mirror_half([
    ".........",
    "......KKK",
    ".....KQqq",
    "....KQqqq",
    "....KqZzz",
    "....KqzKz",
    "....KqzzZ",
    "...KQqKKK",
    "..KQqqqqq",
    "..KqqyqqQ",
    "..KqqqqqQ",
    "..KqQqqqq",
    "..KqqqqqQ",
    "...KqqqqQ",
    "...KQqqqq",
    "...KKKKKK",
    ".........",
]), 0, 1, [".K.", "KCK", "KcK", ".K.", ".B.", ".B.", ".B.", ".B.", ".B.", ".B.", ".B.", ".B.", ".B.", ".K."])

# Enemy shots: catapult rock, poison glob (drips trail up), siege bolt (points down).
ZOMBIE_ROCK = [
    ".KKKK.",
    "KLLSSK",
    "KLSSDK",
    "KSSDDK",
    "KSDDDK",
    ".KKKK.",
]

POISON_GLOB = [
    ".P.",
    "...",
    ".P.",
    "KPK",
    "PyP",
    "KPK",
]

SIEGE_BOLT = [
    "KrK",
    "rSr",
    ".S.",
    ".S.",
    ".S.",
    ".S.",
    ".S.",
    "KSK",
    "KLK",
    ".W.",
]

ZOMBIE_SPRITES = {"zombie_rock": ZOMBIE_ROCK, "poison_glob": POISON_GLOB, "siege_bolt": SIEGE_BOLT}
for _name, _rows in (("zombie", ZOMBIE_0), ("zombie_thrower", THROWER_0),
                     ("zombie_spitter", SPITTER_0), ("zombie_bomber", BOMBER_0),
                     ("zombie_shield", SHIELD_ZOMBIE_0), ("zombie_brute", BRUTE_0),
                     ("zombie_warlock", WARLOCK_0)):
    ZOMBIE_SPRITES["%s_0" % _name] = _rows
    ZOMBIE_SPRITES["%s_1" % _name] = bob(_rows)
ZOMBIE_SPRITES["zombie_ram_0"] = RAM_0
ZOMBIE_SPRITES["zombie_ram_1"] = spin(RAM_0, 12, 14)
ZOMBIE_SPRITES["zombie_ballista_0"] = BALLISTA_0
ZOMBIE_SPRITES["zombie_ballista_1"] = spin(BALLISTA_0, 16, 18)
SPRITES.update(ZOMBIE_SPRITES)


# Shop item icons (story-029-shop-items; design/combat-v4.md §3).
ITEM_SPRITES = {
    "item_nuke": [
        "........yW..",
        ".......y.y..",
        "......KK....",
        "....KKDDKK..",
        "...KDDDDDDK.",
        "..KDSDDDDDDK",
        "..KSDDrrDDDK",
        "..KDDrrrrDDK",
        "..KDDDrrDDDK",
        "..KDDDDDDDDK",
        "...KDDDDDDK.",
        "....KKKKKK..",
    ],
    "item_blizzard": [
        ".....CC.....",
        "..C..CC..C..",
        "...C.CC.C...",
        "....CWWC....",
        "CC..WCCW..CC",
        "CCCCCWWCCCCC",
        "CCCCCWWCCCCC",
        "CC..WCCW..CC",
        "....CWWC....",
        "...C.CC.C...",
        "..C..CC..C..",
        ".....CC.....",
    ],
    "item_firewall": [
        "..o....o....",
        "..oo..ooo.o.",
        ".oyo..oyo.oo",
        ".oyoo.oyooyo",
        "ooyyooyyooyo",
        "oyyyyoyyyoyy",
        "oyWyyyyWyyyy",
        "ryyWyyyyWyyr",
        "rryyyyyyyyrr",
        "rrrrrrrrrrrr",
        "KbbKbbKbbKbb",
        "KKKKKKKKKKKK",
    ],
    "item_storm": [
        "...LLLL.....",
        "..LWWWWLLL..",
        ".LWWWWWWWWL.",
        "LSSSSSSSSSSL",
        ".SSSyySSSSS.",
        ".....yy.....",
        "....yy......",
        "...yyyyy....",
        ".....yy.....",
        "....yy......",
        "...yy.......",
        "...y........",
    ],
    "item_time_slow": [
        "KKKKKKKKKKKK",
        "KBBBBBBBBBBK",
        ".KCCCCCCCCK.",
        "..KyyyyyyK..",
        "...KyyyyK...",
        "....KyyK....",
        "....KCCK....",
        "...KCyyCK...",
        "..KCyyyyCK..",
        ".KyyyyyyyyK.",
        "KBBBBBBBBBBK",
        "KKKKKKKKKKKK",
    ],
    "item_repair": [
        "....KKKK....",
        "....KllK....",
        "....KlGK....",
        "KKKKKlGKKKKK",
        "KlllllGllllK",
        "KlGGGGGGGGGK",
        "KKKKKlGKKKKK",
        "....KlGK....",
        "....KlGK....",
        "....KKKK....",
        "..SSSSSSSS..",
        "..LLLLLLLL..",
    ],
    "item_mines": [
        "............",
        ".....rr.....",
        ".....rr.....",
        "....KKKK....",
        "..KKSSSSKK..",
        ".KSLLSSSSSK.",
        "KSLSSSSSSDSK",
        "KDSSSSSSSDDK",
        ".KDDDDDDDDK.",
        "..KKKKKKKK..",
        "............",
        "............",
    ],
    "item_barrage": [
        "....KK......",
        "...KDDK.....",
        "...KSDK..KK.",
        "....KK..KDDK",
        ".KK..y..KSDK",
        "KDDK.y...KK.",
        "KSDK.y....y.",
        ".KK..y....y.",
        "..y..yy...y.",
        "..y...y...yy",
        "..yy..y....y",
        "...y.......y",
    ],
}
SPRITES.update(ITEM_SPRITES)

def png_bytes(rows):
    """Encodes an ASCII grid as an RGBA PNG."""
    width = len(rows[0])
    raw = bytearray()
    for y, row in enumerate(rows):
        if len(row) != width:
            raise ValueError(f"row {y} has width {len(row)}, expected {width}: {row!r}")
        raw.append(0)  # filter type: none
        for ch in row:
            raw.extend(PALETTE[ch])

    def chunk(tag, data):
        body = tag + data
        return struct.pack(">I", len(data)) + body + struct.pack(">I", zlib.crc32(body) & 0xFFFFFFFF)

    header = struct.pack(">IIBBBBB", width, len(rows), 8, 6, 0, 0, 0)
    return (b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", header)
            + chunk(b"IDAT", zlib.compress(bytes(raw), 9)) + chunk(b"IEND", b""))


def main():
    root = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
    out_dir = os.path.join(root, "assets", "sprites")
    os.makedirs(out_dir, exist_ok=True)
    for name, rows in SPRITES.items():
        try:
            data = png_bytes(rows)
        except ValueError as err:
            raise SystemExit(f"{name}: {err}")
        with open(os.path.join(out_dir, name + ".png"), "wb") as f:
            f.write(data)
        print(f"{name}.png {len(rows[0])}x{len(rows)}")


if __name__ == "__main__":
    main()
