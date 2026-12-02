"""Plant drawing toolkit: shaped leaves at any angle, stems, soil mounds and
small fruits. Shapes are supersampled (3x3 per pixel, filled when half
covered) so curves stay clean at 16x16. Used by farming.py and later by
forage, bushes and trees."""
import math

from pixel import ramp, tone

LEAF = "#58a83e"
STEM = "#3f8a2e"
SOIL = ramp("#7a4a2a", 5)
LIGHT = (-0.6, -0.8)  # light comes from the upper-left


def _cover(inside, x, y, sub=3):
    hits = 0
    for sy in range(sub):
        for sx in range(sub):
            if inside(x + (sx + 0.5) / sub, y + (sy + 0.5) / sub):
                hits += 1
    return hits * 2 >= sub * sub


def leaf(t, bx, by, length, width, angle, color=LEAF, vein=True):
    """A pointed leaf from base (bx, by) toward `angle` degrees
    (-90 = straight up). Lit half, shaded half, midrib, bright tip."""
    r = ramp(color, 5)
    a = math.radians(angle)
    ux, uy = math.cos(a), math.sin(a)  # along the leaf
    px, py = -uy, ux  # across the leaf
    lit_side = 1 if (px * LIGHT[0] + py * LIGHT[1]) > 0 else -1

    def coords(x, y):
        dx, dy = x - bx, y - by
        return dx * ux + dy * uy, dx * px + dy * py

    def inside(x, y):
        u, v = coords(x, y)
        if u < 0 or u > length:
            return False
        return abs(v) <= width / 2 * math.sin(math.pi * u / length) ** 0.75

    x0, x1 = int(min(bx, bx + ux * length) - width - 1), int(max(bx, bx + ux * length) + width + 2)
    y0, y1 = int(min(by, by + uy * length) - width - 1), int(max(by, by + uy * length) + width + 2)
    for y in range(y0, y1):
        for x in range(x0, x1):
            if _cover(inside, x, y):
                u, v = coords(x + 0.5, y + 0.5)
                c = r[3] if v * lit_side > 0.2 else r[2] if v * lit_side > -0.4 else r[1]
                if vein and abs(v) < 0.45 and 0.15 * length < u < 0.85 * length:
                    c = r[1] if c != r[1] else r[0]
                if u > 0.82 * length:
                    c = r[3]
                t.set(x, y, c)


def stem(t, x0, y0, x1, y1, color=STEM):
    n = max(abs(x1 - x0), abs(y1 - y0), 1)
    r = ramp(color, 5)
    for i in range(n + 1):
        x = round(x0 + (x1 - x0) * i / n)
        y = round(y0 + (y1 - y0) * i / n)
        t.set(x, y, r[2])
        if x1 == x0:
            t.set(x + 1, y, r[1]) if i % 2 == 0 and False else None


def mound(t, cx=8, base=14, w=5):
    """Soil mound the plant grows out of."""
    for y in range(base - 2, base + 1):
        half = w - (base - y) * 1.6
        for x in range(int(cx - half), int(cx + half) + 1):
            t.set(x, y, SOIL[3] if y == base - 2 else SOIL[2] if y < base else SOIL[1])


def berry(t, x, y, rad, color):
    t.sphere(x, y, rad, rad, color)
    t.set(int(x - rad * 0.4), int(y - rad * 0.4), tone(color, 0.85))


def tomato(t, x, y, rad, color):
    t.sphere(x, y, rad, rad * 0.9, color)
    t.set(int(x), int(y - rad), STEM)
    t.set(int(x) - 1, int(y - rad), STEM)
    t.set(int(x) + 1, int(y - rad), STEM)
    t.set(int(x - rad * 0.4), int(y - rad * 0.3), tone(color, 0.85))


def strawberry(t, x, y):
    """3-4px wide heart-shaped berry with seeds and a green cap."""
    red = ramp("#e4283a", 5)
    rows = [(x - 1.5, x + 1.5), (x - 2, x + 2), (x - 1.5, x + 1.5), (x - 1, x + 1), (x - 0.4, x + 0.4)]
    for i, (a, b) in enumerate(rows):
        for xx in range(round(a), round(b) + 1):
            t.set(xx, y + i, red[3] if xx < x and i < 2 else red[2])
    t.set(round(x) - 1, y + 1, "#ffe066")
    t.set(round(x) + 1, y + 2, "#ffe066")
    t.hline(round(x) - 1, round(x) + 1, y - 1, STEM)


def hanging_pod(t, x, y, length, color, width=1.2):
    """Pepper / bean / eggplant hanging down from (x, y)."""
    for i in range(length):
        w = width * (1 - (i / length) ** 2 * 0.5)
        t.sphere(x + (0.3 if i > length / 2 else 0), y + i, w, 0.9, color)
    t.set(round(x), y - 1, STEM)
