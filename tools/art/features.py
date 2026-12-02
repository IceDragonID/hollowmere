"""Multi-tile sprites: tree canopies, big debris, farm buildings, furniture.
Sizes match the feature rects in the map modules (tiles * 16)."""
import math
import random

from pixel import Img, shade
from tiles import LEAF, BARK, STONE, WOOD, WATER

PINE = ["#14402e", "#1f5a44", "#2c7556", "#3f9068", "#5aaa7c"]


def blob(img, circles, ramp, seed, light=(-0.6, -0.8)):
    """Union of circles shaded toward a light direction, with leafy noise."""
    rng = random.Random(seed)
    lx, ly = light
    for y in range(img.h):
        for x in range(img.w):
            best = None
            for cx, cy, r in circles:
                d = math.hypot(x + 0.5 - cx, (y + 0.5 - cy) * 1.1)
                if d <= r and (best is None or d / r < best[0]):
                    best = (d / r, (x + 0.5 - cx) / r, (y + 0.5 - cy) / r)
            if best:
                _, nx, ny = best
                v = -(nx * lx + ny * ly) * 0.9 + rng.uniform(-0.35, 0.35)
                i = 1 if v < -0.45 else 2 if v < 0.15 else 3 if v < 0.6 else 4
                img.set(x, y, ramp[min(i, len(ramp) - 1)])


def tree_top():
    t = Img(48, 32)
    circles = [(24, 14, 13), (12, 17, 10), (36, 17, 10), (17, 22, 9), (31, 22, 9), (24, 7, 9), (15, 10, 7), (33, 10, 7)]
    blob(t, circles, LEAF, 11)
    # trunk peeking out of the bottom center to meet the trunk tile below
    t.rect(21, 27, 6, 5, BARK[2])
    t.vline(21, 27, 31, BARK[1])
    t.vline(26, 27, 31, BARK[1])
    t.outline(LEAF[0])
    return t


def pine_top():
    t = Img(48, 32)
    rng = random.Random(5)
    for layer, (y0, half) in enumerate([(1, 6), (7, 10), (14, 14), (21, 17)]):
        h = 8
        for dy in range(h):
            w = int(half * (dy + 2) / (h + 1))
            for dx in range(-w, w + 1):
                v = -dx / max(1, w) * 0.8 + rng.uniform(-0.3, 0.3) + (0.4 if dy < 2 else 0)
                c = PINE[2] if v < -0.2 else PINE[3] if v < 0.5 else PINE[4]
                if dy == h - 1:
                    c = PINE[1]
                t.set(24 + dx, y0 + dy, c)
        _ = layer
    t.rect(22, 29, 4, 3, BARK[2])
    t.outline(PINE[0])
    return t


def boulder():
    t = Img(32, 32)
    blob(t, [(16, 18, 13), (11, 14, 8), (21, 13, 8)], [STONE[0], STONE[1], STONE[2], STONE[2], STONE[3]], 3)
    # cracks
    for x, y in [(14, 12), (15, 13), (15, 14), (16, 15), (16, 16), (22, 20), (23, 21), (21, 21)]:
        t.set(x, y, STONE[0])
    for x in range(6, 27):
        if t.get(x, 30):
            t.set(x, 30, STONE[1])
    t.outline("#34343e")
    return t


def log():
    t = Img(32, 32)
    t.rect(2, 12, 26, 14, BARK[2])
    for x in range(2, 28):
        t.set(x, 12, BARK[3])
        t.set(x, 25, BARK[1])
    for x in range(4, 26, 5):
        t.hline(x, x + 2, 17 + (x % 3), BARK[1])
        t.hline(x + 1, x + 3, 21 - (x % 2), BARK[3])
    t.ellipse(27, 19, 4, 7, "#c89a62")
    t.ellipse(27, 19, 2.5, 4.5, "#a87a48")
    t.ellipse(27, 19, 1, 2, "#c89a62")
    t.set(10, 11, "#5aa64c")
    t.set(11, 10, "#5aa64c")
    t.outline(BARK[0])
    return t


def windowed(t, x, y, w, h):
    t.rect(x - 1, y - 1, w + 2, h + 2, "#5a381f")
    t.rect(x, y, w, h, "#7fb6dc")
    t.rect(x, y, w, 2, "#a8d2ee")
    t.vline(x + w // 2, y, y + h - 1, "#5a381f")
    t.hline(x, x + w - 1, y + h // 2, "#5a381f")
    t.set(x + 1, y + 1, "#ffffff")


def farmhouse():
    W, H = 112, 80
    t = Img(W, H)
    roof = ["#6e2a22", "#8e382c", "#a8473a", "#c0604a"]
    # chimney
    t.rect(82, 2, 10, 16, "#8a8a94")
    t.rect(82, 2, 10, 2, "#5e5e68")
    for y in range(5, 16, 3):
        t.hline(82, 91, y, "#74747e")
    # roof: shingle rows that widen toward the bottom
    for y in range(8, 42):
        inset = max(0, (30 - (y - 8)) // 2)
        row = (y - 8) // 4
        for x in range(inset, W - inset):
            c = roof[2] if ((x + row * 3) // 6) % 2 == 0 else roof[3]
            if (y - 8) % 4 == 3:
                c = roof[1]
            t.set(x, y, c)
    t.hline(15, W - 16, 8, roof[0])
    t.hline(0, W - 1, 41, roof[0])
    t.hline(0, W - 1, 42, "#4a1c16")
    # siding
    for y in range(43, 76):
        c = "#d9b382" if (y - 43) % 4 else "#b8915e"
        t.hline(2, W - 3, y, c)
    for x0 in (0, W - 3):
        t.rect(x0, 43, 3, 33, "#7a5236")
    # foundation
    t.rect(0, 76, W, 4, "#8a8a94")
    for x in range(0, W, 6):
        t.vline(x, 76, 79, "#6a6a74")
    # windows with flower boxes
    for wx in (14, 78):
        windowed(t, wx, 50, 18, 13)
        t.rect(wx - 1, 64, 20, 3, "#8c5a32")
        for fx in range(wx, wx + 18, 3):
            t.set(fx, 63, "#e0506a")
            t.set(fx + 1, 63, "#5aa64c")
    # awning over the door (door sprite is drawn on top at x=48..63)
    t.rect(44, 58, 24, 4, roof[2])
    t.hline(44, 67, 61, roof[0])
    t.rect(46, 62, 20, 2, "#5a381f")
    t.outline("#2e1a10")
    return t


def door():
    t = Img(16, 16)
    t.rect(2, 0, 12, 16, "#7a4a28")
    for x in (5, 8, 11):
        t.vline(x, 1, 15, "#5e381e")
    t.hline(2, 13, 0, "#4a2a14")
    t.rect(10, 8, 2, 2, "#f6d55c")
    t.hline(2, 13, 15, "#8a8a94")
    return t


def greenhouse():
    W, H = 144, 96
    t = Img(W, H)
    rng = random.Random(4)
    frame = "#4e5a58"
    glass, glass_hi, broken = "#9fd4d0", "#c8ecea", "#2c3a36"
    # gable roof
    for y in range(0, 36):
        half = int((y + 1) * 72 / 36)
        for x in range(72 - half, 72 + half):
            t.set(x, y, glass if (x // 12 + y // 9) % 3 else glass_hi)
    for y in range(36, 92):
        t.hline(0, W - 1, y, glass)
    # broken panes and vines
    for _ in range(14):
        px, py = rng.randrange(0, 12) * 12, rng.randrange(3, 8) * 12
        t.rect(px + 1, py + 1, 10, 10, broken)
    for _ in range(40):
        x, y = rng.randrange(W), rng.randrange(30, 92)
        if t.get(x, y):
            t.set(x, y, "#4f8a3a")
            t.set(x, y + 1, "#3f7432")
    # frame grid
    for x in range(0, W, 12):
        for y in range(0, 92):
            if t.get(x, y):
                t.set(x, y, frame)
    for y in range(36, 92, 12):
        t.hline(0, W - 1, y, frame)
    for y in range(36):
        half = int((y + 1) * 72 / 36)
        t.set(72 - half, y, frame)
        t.set(72 + half - 1, y, frame)
    # stone base
    t.rect(0, 88, W, 8, "#7a7a84")
    for x in range(0, W, 8):
        t.vline(x, 88, 95, "#5a5a64")
    t.outline("#262e2c")
    return t


def shipping_bin():
    t = Img(32, 16)
    t.rect(1, 4, 30, 12, WOOD[2])
    for y in (7, 10, 13):
        t.hline(1, 30, y, WOOD[1])
    t.rect(0, 1, 32, 4, WOOD[1])
    t.hline(0, 31, 1, WOOD[3])
    for x in (4, 27):
        t.vline(x, 4, 15, "#8a8a94")
    t.outline("#2e1a10")
    return t


def bed():
    t = Img(32, 48)
    t.rect(0, 0, 32, 10, WOOD[1])
    t.rect(2, 2, 28, 6, WOOD[2])
    t.rect(2, 10, 28, 36, "#f2ecdc")
    t.rect(4, 11, 24, 7, "#ffffff")
    t.hline(4, 27, 17, "#d8d2c4")
    t.rect(2, 19, 28, 27, "#4a72b8")
    for y in range(22, 46, 6):
        for x in range(4, 30, 6):
            t.rect(x, y, 3, 3, "#6a90d0")
    t.hline(2, 29, 19, "#6a90d0")
    t.rect(0, 44, 32, 4, WOOD[1])
    t.vline(0, 0, 47, WOOD[0])
    t.vline(31, 0, 47, WOOD[0])
    t.outline("#2e1a10")
    return t


def tv():
    t = Img(32, 16)
    t.rect(0, 10, 32, 6, WOOD[1])
    t.rect(5, 0, 22, 11, "#3a3a44")
    t.rect(7, 2, 18, 7, "#58707a")
    t.hline(8, 12, 3, "#8aa6b0")
    t.set(8, 4, "#8aa6b0")
    t.outline("#1e1e26")
    return t


def table():
    t = Img(32, 32)
    t.rect(2, 6, 28, 16, WOOD[3])
    t.hline(2, 29, 6, "#d8a46a")
    t.rect(2, 20, 28, 3, WOOD[1])
    for x in (4, 26):
        t.rect(x, 23, 3, 8, WOOD[1])
    t.rect(13, 4, 6, 6, "#e0e6f0")  # vase
    t.set(15, 2, "#e0506a")
    t.set(16, 1, "#f6d55c")
    t.vline(16, 2, 4, "#5aa64c")
    t.outline("#2e1a10")
    return t


def fountain():
    t = Img(64, 48)
    t.ellipse(32, 30, 30, 15, STONE[2])
    t.ellipse(32, 29, 26, 12, WATER[1])
    t.ellipse(30, 26, 14, 5, WATER[2])
    t.rect(28, 6, 8, 22, STONE[3])
    t.rect(28, 6, 2, 22, STONE[2])
    t.ellipse(32, 6, 7, 3, STONE[2])
    for y, x in [(2, 32), (3, 31), (3, 33), (8, 26), (8, 38), (12, 24), (12, 40)]:
        t.set(x, y, WATER[3])
    t.hline(4, 59, 44, STONE[1])
    t.outline("#34343e")
    return t


def notice_board():
    t = Img(32, 32)
    for x in (3, 26):
        t.rect(x, 10, 3, 22, WOOD[1])
    t.rect(1, 2, 30, 20, WOOD[2])
    t.rect(3, 4, 26, 16, "#c89a62")
    for x, y, c in [(5, 6, "#f2ecdc"), (15, 5, "#f6e8bd"), (21, 10, "#f2ecdc"), (8, 12, "#e8d8b0")]:
        t.rect(x, y, 7, 6, c)
        t.set(x + 3, y, "#c0403a")
        t.hline(x + 1, x + 5, y + 3, "#a8a090")
    t.outline("#2e1a10")
    return t


def shadow():
    t = Img(12, 4)
    t.ellipse(6, 2, 6, 2, (0, 0, 0, 80))
    return t


__all__ = ["shade"]
