"""Phase 4 farm equipment: sprinklers (4 tiers), scarecrows (regular +
3 rare), fertilizer bags (6), and the crow that steals crops.

World objects are Obj_<Name> (scarecrows are 16x32); item icons are
Item_<Name> (16x16, finished by item_icons)."""
import math

from pixel import Img, ramp, tone

SPRINKLERS = {
    "Sprinkler": ("#a8a6b4", "Basic"),
    "QualitySprinkler": ("#d89a3a", "Quality"),
    "DeluxeSprinkler": ("#cfd6e4", "Deluxe"),
    "StarfallSprinkler": ("#ee7fc0", "Starfall"),
}
DROP = (143, 208, 255, 190)  # translucent, so outlines skip it


def sprinkler(metal, kind):
    """A small irrigation device: stone base, metal riser, a head that gets
    fancier per tier, and a few water droplets."""
    t = Img(16, 16)
    m = ramp(metal, 5)
    stone = ramp("#8a8896", 5)
    t.sphere(8, 13, 6, 2.4, "#8a8896")  # stone base pad
    t.hline(3, 12, 12, stone[4])
    t.rect(7, 7, 2, 6, m[2])  # riser pipe
    t.vline(7, 7, 12, m[4])
    t.hline(6, 9, 11, m[1])  # collar
    if kind == "Basic":
        t.sphere(8, 6, 2.8, 2, metal)  # small dome cap with a spray hole
        t.set(8, 5, m[0])
        drops = [(4, 4), (12, 4), (3, 7), (13, 7)]
    elif kind == "Quality":
        t.sphere(8, 6, 4.4, 1.8, metal)  # wide brass disk
        t.sphere(8, 5, 2, 1.4, m[3])  # raised center
        for x in (4, 12):
            t.set(x, 6, m[0])  # nozzles on the rim
        t.set(6, 7, m[0])
        t.set(10, 7, m[0])
        drops = [(2, 5), (14, 5), (2, 8), (14, 8), (6, 2), (10, 2)]
    elif kind == "Deluxe":
        t.sphere(8, 6, 3.6, 1.8, metal)  # chrome disk
        t.hline(1, 15, 5, m[3])  # spinning arm across the top
        t.hline(1, 15, 6, m[1])
        t.set(1, 5, m[0])
        t.set(15, 5, m[0])
        t.sphere(8, 5, 1.4, 1.2, "#4aa8f0")  # blue gauge
        t.set(7, 4, "#c8ecff")
        drops = [(0, 3), (15, 3), (2, 9), (14, 9), (5, 2), (11, 2), (8, 1)]
    else:  # Starfall: a rose-pink crystal set in a ring
        t.sphere(8, 7, 3.8, 1.6, m[1])
        for y in range(1, 8):  # faceted crystal
            w = 2.6 - abs(y - 4) * 0.7
            for x in range(round(8 - w), round(8 + w) + 1):
                t.set(x, y, m[4] if x < 8 and y < 4 else m[3] if x <= 8 else m[2])
        t.set(7, 2, "#ffffff")
        drops = [(1, 3), (15, 3), (0, 8), (15, 8), (4, 0), (12, 0), (2, 11), (14, 11)]
    t.drops = drops  # added after outlining so droplets stay soft
    return t


def add_drops(t):
    for x, y in getattr(t, "drops", []):
        if t.get(x, y) is None:
            t.set(x, y, DROP)
    return t


def scarecrow(kind):
    """16x32 scarecrow on a post. kind: Regular, Pumpkin, Knight, Bird."""
    t = Img(16, 32)
    wood = ramp("#8a5a32", 5)
    t.rect(7, 10, 2, 21, wood[2])
    t.vline(7, 10, 30, wood[3])
    t.rect(1, 13, 14, 2, wood[2])  # crossbar
    shirt = {"Regular": "#c0503a", "Pumpkin": "#5a6a9a", "Knight": "#8a8a98", "Bird": "#4a8a5a"}[kind]
    t.rect(3, 13, 10, 8, shirt)  # coat
    t.rect(3, 13, 10, 2, tone(shirt, 0.4))
    t.vline(8, 15, 20, tone(shirt, -0.6))
    for x in (2, 13):  # straw cuffs
        t.set(x, 15, "#e8c860")
        t.set(x, 16, "#d8b040")
    t.hline(4, 11, 21, "#e8c860")  # straw hem
    if kind == "Pumpkin":
        t.sphere(8, 8, 4.6, 4, "#f0802a")
        t.set(6, 7, "#3a1a0a")
        t.set(10, 7, "#3a1a0a")
        t.hline(6, 10, 10, "#3a1a0a")
        t.rect(7, 2, 2, 3, "#5a7a2a")
    elif kind == "Knight":
        t.sphere(8, 8, 4.2, 4.4, "#c8c8d4")
        t.hline(5, 11, 8, "#3a3a48")  # visor slit
        t.rect(7, 1, 2, 4, "#d04a40")  # plume
    else:
        t.sphere(8, 8, 4, 4, "#e8d8b0")  # burlap head
        t.set(6, 7, "#3a2a20")
        t.set(10, 7, "#3a2a20")
        t.hline(6, 10, 10, "#8a6a48")
        hat = "#c8a050" if kind == "Regular" else "#2a2a3a"
        t.sphere(8, 4.5, 6, 1.6, hat)  # hat brim
        t.rect(5, 1, 6, 4, hat)
        if kind == "Bird":
            t.sphere(12, 12, 1.8, 1.4, "#3a3a48")  # a bird perched on the arm
            t.set(14, 12, "#f0a030")
    return t


FERTILIZERS = {
    "BasicFertilizer": ("#a8743a", "leaf"),
    "QualityFertilizer": ("#d8a030", "leaves"),
    "PremiumFertilizer": ("#e8c040", "star"),
    "SpeedGro": ("#3a9ae0", "bolt"),
    "RapidGro": ("#8a5ae0", "bolts"),
    "MoistureMulch": ("#3a9a8a", "drop"),
}


def fertilizer_bag(color, mark):
    """Burlap sack tied at the top with a printed label."""
    t = Img(16, 16)
    sack = ramp("#d8c098", 5)
    t.sphere(8, 10.5, 5.6, 4.8, "#d8c098")
    t.rect(5, 3, 6, 4, sack[2])  # gathered neck
    for x in (6, 8, 10):
        t.vline(x, 3, 5, sack[1])
    t.hline(5, 10, 6, "#8a5a32")  # twine
    t.set(11, 6, "#8a5a32")
    t.set(12, 7, "#8a5a32")
    lab = ramp(color, 5)
    t.rect(4, 8, 8, 6, lab[2])  # label
    t.hline(4, 11, 8, lab[4])
    t.hline(4, 11, 13, lab[0])
    w = "#fbf6ea"
    if mark in ("leaf", "leaves"):
        t.set(7, 11, w)
        t.set(8, 10, w)
        t.set(9, 9, w)
        if mark == "leaves":
            t.set(6, 10, w)
            t.set(10, 11, w)
    elif mark == "star":
        for x, y in ((8, 9), (7, 10), (8, 10), (9, 10), (8, 11), (6, 10), (10, 10), (7, 12), (9, 12)):
            t.set(x, y, w)
    elif mark in ("bolt", "bolts"):
        for x, y in ((9, 9), (8, 10), (7, 10), (8, 11), (7, 12)):
            t.set(x - (1 if mark == "bolts" else 0), y, w)
            if mark == "bolts":
                t.set(x + 2, y, w)
    elif mark == "drop":
        t.set(8, 9, w)
        t.hline(7, 9, 10, w)
        t.hline(7, 9, 11, w)
        t.set(8, 12, w)
    return t


def crow(frame):
    """16x16 crow: frame 0 hopping/pecking, frame 1 wings up."""
    t = Img(16, 16)
    body = "#2a2a3a"
    t.sphere(8, 10, 4.2, 3, body)
    t.sphere(12, 7.5, 2.2, 2, body)  # head
    t.set(12, 7, "#ffffff")
    t.set(14, 8, "#f0a030")  # beak
    t.set(15, 8, "#f0a030")
    t.hline(6, 7, 13, "#f0a030")  # feet
    if frame == 1:
        for i in range(5):
            t.set(5 + i, 6 - i // 2, body)
            t.set(5 + i, 5 - i // 2, "#4a4a62")
    else:
        t.sphere(7, 9, 3, 1.6, "#4a4a62")
    t.outline_colored(-1.0)
    return t


def objects():
    """World objects: (spriteId, Img)."""
    for name, (metal, kind) in SPRINKLERS.items():
        img = sprinkler(metal, kind)
        img.outline_colored(-1.0)
        yield f"Obj_{name}", add_drops(img)
    for kind in ("Regular", "Pumpkin", "Knight", "Bird"):
        img = scarecrow(kind)
        img.outline_colored(-1.0)
        yield f"Obj_Scarecrow{'' if kind == 'Regular' else kind}", img
    yield "Crow", crow(0)
    yield "CrowFly", crow(1)


def icons():
    """Unfinished 16x16 item icons: (itemId, Img)."""
    for name, (metal, kind) in SPRINKLERS.items():
        yield name, sprinkler(metal, kind)
    for kind in ("Regular", "Pumpkin", "Knight", "Bird"):
        full = scarecrow(kind)
        small = Img(16, 16)  # icon: the top half (head + coat), nudged down
        for y in range(16):
            for x in range(16):
                p = full.get(x, y + 2)
                if p:
                    small.set(x, y, p)
        yield f"Scarecrow{'' if kind == 'Regular' else kind}", small
    for name, (color, mark) in FERTILIZERS.items():
        yield name, fertilizer_bag(color, mark)
