"""16x16 ground, decor and object sprites. Each function returns an Img.
Ground tiles are full and tile seamlessly; decor/objects are transparent."""
import random

from pixel import Img, shade

# Hollowmere palette (original).
GRASS = ["#4c8a3a", "#5f9f45", "#76b653", "#97cd68"]
GRASS_DARK = ["#3d7432", "#4e8a3c", "#629f49", "#7bb85a"]
DIRT = ["#6e4529", "#8a5a35", "#a06c40", "#b9844f"]
PATH = ["#9e7a48", "#b89058", "#c9a66b", "#dcbf86"]
SAND = ["#cfb578", "#e2c98e", "#ecd8a2", "#f6e8bd"]
WATER = ["#2f6db3", "#3f80c6", "#5a99d8", "#8cc0ec"]
DEEP = ["#22528f", "#2c60a2", "#3a72b6", "#5d93cf"]
WOOD = ["#6b4425", "#8c5a32", "#a8703f", "#c08650"]
STONE = ["#4e4e5a", "#74747f", "#96969f", "#babac2"]
LEAF = ["#1e4a26", "#2f6b35", "#3f8a40", "#5aa64c", "#7cc45e"]
BARK = ["#3e2614", "#5a381f", "#77492a", "#946038"]


def speckle(img, rng, colors_counts):
    for color, n in colors_counts:
        for _ in range(n):
            img.set(rng.randrange(16), rng.randrange(16), color)


def grass(seed, pal=GRASS):
    rng = random.Random(seed)
    t = Img(16, 16)
    t.rect(0, 0, 16, 16, pal[1])
    speckle(t, rng, [(pal[2], 9), (pal[0], 5)])
    for _ in range(rng.randint(1, 3)):  # little tufts
        x, y = rng.randrange(1, 15), rng.randrange(3, 16)
        t.set(x, y, pal[0])
        t.set(x - 1, y - 1, pal[2])
        t.set(x + 1, y - 1, pal[2])
        t.set(x, y - 2, pal[3])
    return t


def dirt(seed, pal=DIRT):
    rng = random.Random(seed)
    t = Img(16, 16)
    t.rect(0, 0, 16, 16, pal[1])
    speckle(t, rng, [(pal[2], 11), (pal[0], 7)])
    for _ in range(2):  # pebbles
        x, y = rng.randrange(1, 15), rng.randrange(1, 15)
        t.set(x, y, pal[3])
        t.set(x + 1, y, pal[2])
        t.set(x, y + 1, pal[0])
    return t


def path(seed):
    rng = random.Random(seed)
    t = Img(16, 16)
    t.rect(0, 0, 16, 16, PATH[2])
    speckle(t, rng, [(PATH[1], 13), (PATH[3], 7), (PATH[0], 3)])
    return t


def sand(seed):
    rng = random.Random(seed)
    t = Img(16, 16)
    t.rect(0, 0, 16, 16, SAND[2])
    speckle(t, rng, [(SAND[1], 10), (SAND[3], 7), (SAND[0], 2)])
    # wind ripple
    y = rng.randrange(2, 14)
    x = rng.randrange(0, 8)
    t.hline(x, x + 4, y, SAND[1])
    return t


def water(seed, pal=WATER):
    rng = random.Random(seed)
    t = Img(16, 16)
    t.rect(0, 0, 16, 16, pal[1])
    speckle(t, rng, [(pal[0], 6), (pal[2], 4)])
    for _ in range(2):  # sparkle dashes
        x, y = rng.randrange(0, 13), rng.randrange(1, 15)
        t.hline(x, x + 2, y, pal[2])
        t.set(x + 1, y, pal[3])
    return t


def cobble(seed):
    rng = random.Random(seed)
    t = Img(16, 16)
    t.rect(0, 0, 16, 16, STONE[0])  # mortar
    rows = [(0, 5), (5, 6), (11, 5)]
    for i, (y0, h) in enumerate(rows):
        off = (i * 5 + seed) % 8
        for sx in range(-8, 16, 8):
            x0 = sx + off
            c = STONE[rng.choice([1, 2, 2])]
            for yy in range(y0, y0 + h - 1):
                for xx in range(x0, x0 + 7):
                    t.set(xx % 16, yy, c)
            t.hline(x0 % 16, (x0 % 16) + 5, y0, STONE[3])  # top highlight
            for xx in range(x0, x0 + 7):
                t.set(xx % 16, y0 + h - 2, shade(c, 0.85))
    return t


def wood_floor(seed):
    rng = random.Random(seed)
    t = Img(16, 16)
    for r in range(4):
        y0 = r * 4
        base = WOOD[rng.choice([2, 2, 3])]
        t.rect(0, y0, 16, 3, base)
        t.hline(0, 15, y0 + 3, WOOD[0])
        j = (r * 7 + seed * 3) % 16
        t.vline(j, y0, y0 + 2, WOOD[1])
        for _ in range(2):
            t.set(rng.randrange(16), y0 + rng.randrange(3), WOOD[1])
    return t


def wall():
    t = Img(16, 16)
    t.rect(0, 0, 16, 16, "#7a5236")
    for x in range(0, 16, 4):
        t.vline(x, 0, 15, "#5e3e26")
        t.vline(x + 1, 0, 15, "#8a6040")
    t.hline(0, 15, 0, "#4a2e1a")
    t.hline(0, 15, 15, "#4a2e1a")
    return t


def bridge():
    t = Img(16, 16)
    for x0 in range(0, 16, 4):
        t.rect(x0, 0, 3, 16, WOOD[2] if x0 % 8 == 0 else WOOD[3])
        t.vline(x0 + 3, 0, 15, WOOD[0])
        t.set(x0 + 1, 2, BARK[0])
        t.set(x0 + 1, 13, BARK[0])
    return t


# ---------------------------------------------------------------- decor

def flowers(seed):
    rng = random.Random(seed)
    t = Img(16, 16)
    petals = [("#f2f0e6", "#f6d55c"), ("#f08cb4", "#ffe28a"), ("#f6d55c", "#d9822b"), ("#9fb6f2", "#ffffff")]
    for _ in range(3):
        x, y = rng.randrange(3, 13), rng.randrange(4, 13)
        p, c = rng.choice(petals)
        t.vline(x, y + 1, y + 3, GRASS[0])
        for dx, dy in [(-1, 0), (1, 0), (0, -1), (0, 1)]:
            t.set(x + dx, y + dy, p)
        t.set(x, y, c)
    return t


def tuft(seed):
    rng = random.Random(seed)
    t = Img(16, 16)
    x0, y0 = rng.randrange(4, 10), rng.randrange(9, 13)
    for i, (dx, h) in enumerate([(0, 4), (2, 6), (4, 5), (6, 3)]):
        c = GRASS[3] if i % 2 else GRASS[2]
        t.vline(x0 + dx, y0 - h + 4, y0 + 3, c)
        t.set(x0 + dx, y0 + 3, GRASS[0])
    return t


def rug():
    t = Img(16, 16)
    t.rect(0, 0, 16, 16, "#a8343a")
    t.hline(0, 15, 1, "#d8a44a")
    t.hline(0, 15, 14, "#d8a44a")
    for i in range(5):  # diamond
        t.hline(7 - i, 8 + i, 3 + i, "#c4504c")
        t.hline(7 - i, 8 + i, 12 - i, "#c4504c")
    t.rect(7, 7, 2, 2, "#d8a44a")
    return t


# ---------------------------------------------------------------- objects (transparent 16x16)

def ground_shadow(t, cx, y, rx):
    for x in range(cx - rx, cx + rx + 1):
        t.set(x, y, (0, 0, 0, 70))


def tree_trunk():
    t = Img(16, 16)
    t.rect(5, 0, 6, 13, BARK[2])
    t.vline(5, 0, 12, BARK[1])
    t.vline(10, 0, 12, BARK[1])
    t.vline(7, 1, 4, BARK[3])
    t.vline(8, 7, 10, BARK[1])
    # roots
    t.hline(3, 12, 12, BARK[2])
    t.hline(2, 4, 13, BARK[1])
    t.hline(11, 13, 13, BARK[1])
    t.outline(BARK[0])
    return t


def rock(seed=0):
    t = Img(16, 16)
    t.ellipse(8, 10, 6.5, 5, STONE[2])
    t.ellipse(7, 8.5, 4, 2.5, STONE[3])
    for x in range(3, 14):
        if t.get(x, 13):
            t.set(x, 13, STONE[1])
            t.set(x, 14, STONE[1]) if t.get(x, 14) else None
    t.set(9, 9, STONE[1])
    t.set(10, 10, STONE[1])
    t.outline(STONE[0])
    return t


def weed(seed=0):
    t = Img(16, 16)
    # four drooping leaves around a darker heart
    for cx, cy, rx, ry in [(5, 10, 3.5, 2.5), (11, 10, 3.5, 2.5), (8, 7, 2.5, 4), (8, 12, 4, 2.5)]:
        t.ellipse(cx, cy, rx, ry, LEAF[3])
    for cx, cy in [(4, 9), (12, 9), (8, 5)]:
        t.set(cx, cy, LEAF[4])
        t.set(cx + 1, cy, LEAF[4])
    t.vline(8, 7, 12, LEAF[1])
    t.hline(6, 10, 10, LEAF[2])
    t.outline(LEAF[0])
    return t


def stump():
    t = Img(16, 16)
    t.rect(3, 7, 10, 7, BARK[2])
    t.vline(3, 7, 13, BARK[1])
    t.vline(12, 7, 13, BARK[1])
    t.vline(6, 9, 13, BARK[1])
    t.ellipse(8, 7, 5, 2.5, "#c89a62")
    t.ellipse(8, 7, 3, 1.5, "#a87a48")
    t.set(8, 7, "#c89a62")
    t.hline(1, 3, 13, BARK[1])
    t.hline(12, 14, 13, BARK[1])
    t.outline(BARK[0])
    return t


def twig():
    t = Img(16, 16)
    for i in range(9):
        t.set(3 + i, 12 - i // 2, BARK[3])
    for i in range(6):
        t.set(6 + i, 9 + i // 2, BARK[2])
    t.set(9, 8, BARK[3])
    t.set(9, 7, LEAF[3])
    t.outline(BARK[0])
    return t


def fence():
    t = Img(16, 16)
    c, d = "#c89a62", "#8c6238"
    t.rect(0, 6, 16, 2, c)
    t.rect(0, 11, 16, 2, c)
    t.hline(0, 15, 7, d)
    t.hline(0, 15, 12, d)
    for x in (3, 11):
        t.rect(x, 3, 3, 12, c)
        t.vline(x + 2, 3, 14, d)
        t.set(x + 1, 3, "#e0b880")
    t.outline("#4a3018")
    return t


def bush():
    t = Img(16, 16)
    for cx, cy, r in [(5, 9, 4), (11, 9, 4), (8, 6, 5), (8, 11, 5)]:
        t.ellipse(cx, cy, r, r * 0.85, LEAF[2])
    for cx, cy in [(6, 5), (9, 4), (4, 8)]:
        t.ellipse(cx, cy, 2, 1.5, LEAF[3])
    t.set(7, 4, LEAF[4])
    t.hline(4, 12, 14, LEAF[1])
    t.outline(LEAF[0])
    return t


def sign():
    t = Img(16, 16)
    t.rect(7, 9, 2, 6, WOOD[1])
    t.rect(2, 3, 12, 7, "#c89a62")
    t.hline(2, 13, 9, "#8c6238")
    t.hline(4, 11, 5, "#6b4425")
    t.hline(4, 9, 7, "#6b4425")
    t.outline("#3e2614")
    return t


def lamp():
    t = Img(16, 16)
    t.rect(7, 6, 2, 9, "#3a3a44")
    t.hline(5, 10, 14, "#3a3a44")
    t.rect(5, 1, 6, 5, "#f6d870")
    t.rect(6, 2, 4, 3, "#fff2b0")
    t.hline(4, 11, 0, "#3a3a44")
    t.hline(5, 10, 6, "#3a3a44")
    t.outline("#1e1e26")
    return t


def mailbox():
    t = Img(16, 16)
    t.rect(7, 8, 2, 7, WOOD[1])
    t.rect(3, 3, 10, 6, "#c0403a")
    t.hline(4, 11, 2, "#c0403a")
    t.hline(3, 12, 8, "#902a28")
    t.rect(4, 4, 2, 3, "#e06a5a")
    t.vline(12, 1, 5, "#f6d55c")  # flag
    t.set(13, 1, "#f6d55c")
    t.outline("#3e1a14")
    return t


def shell():
    t = Img(16, 16)
    t.ellipse(8, 10, 4, 3, "#f6d2c4")
    for x in (6, 8, 10):
        t.vline(x, 8, 12, "#e0a890")
    t.hline(7, 9, 13, "#e0a890")
    t.outline("#9a6656")
    return t
