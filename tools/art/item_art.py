"""Hand-designed 16x16 item icons, one per item, drawn to look like the real
thing in a simple pixel style (a strawberry is a heart-shaped red berry with
seeds and a leafy cap; corn is a cob of kernels in peeled husks, ...).

DRAW maps item id -> function returning an unfinished Img; item_icons adds
the colored outline, drop shadow and shine. Items missing here fall back to
the generic shape in their `icon = {...}` spec."""
import math

from pixel import Img, ramp, tone

GREEN = "#4f9e3a"
GREEN_D = "#3a7a2c"
GREEN_L = "#7cc45e"


# ---------------------------------------------------------------- helpers

def line(t, x0, y0, x1, y1, c):
    n = max(abs(x1 - x0), abs(y1 - y0), 1)
    for i in range(n + 1):
        t.set(round(x0 + (x1 - x0) * i / n), round(y0 + (y1 - y0) * i / n), c)


def leaf(t, cx, cy, rx, ry, c=GREEN):
    t.sphere(cx, cy, rx, ry, c)


def calyx(t, cx, cy, c=GREEN):
    """Star-shaped green cap (strawberry, tomato, eggplant)."""
    r = ramp(c, 5)
    for dx, dy in [(-3, 0), (-2, -1), (-1, 0), (0, -1), (1, 0), (2, -1), (3, 0), (0, 1), (-2, 1), (2, 1)]:
        t.set(cx + dx, cy + dy, r[2] if dy <= 0 else r[1])
    t.vline(cx, cy - 3, cy - 1, r[1])
    t.set(cx, cy - 3, r[3])


def leaves_top(t, cx, top, c=GREEN, spread=3, n=3):
    """Leafy greens sprouting from a root vegetable."""
    r = ramp(c, 5)
    for i in range(n):
        dx = int((i - (n - 1) / 2) * spread)
        line(t, cx, top + 4, cx + dx, top, r[2])
        t.sphere(cx + dx, top, 1.6, 2.2, c)
        t.set(cx + dx - 1, top - 1, r[3])


def seeds(t, pts, c):
    for x, y in pts:
        t.set(x, y, c)


# ---------------------------------------------------------------- spring crops

def turnip():
    t = Img(16, 16)
    t.sphere(8, 10, 5, 4.5, "#f2eef4")
    t.sphere(8, 8, 5, 2.6, "#a66ac8", mask=lambda x, y: y <= 8)  # purple shoulders
    t.vline(8, 14, 15, "#e8dcd0")
    leaves_top(t, 8, 2, spread=3)
    return t


def radish():
    t = Img(16, 16)
    t.sphere(8, 10, 4, 4, "#e0304a")
    t.vline(8, 14, 15, "#f4ecec")
    t.set(7, 15, "#f4ecec")
    t.set(6, 8, "#ff8a9a")
    leaves_top(t, 8, 2, spread=3)
    return t


def strawberry():
    t = Img(16, 16)
    berry = "#e4283a"
    # heart / cone shape: wide shoulders, rounded point at the bottom
    for y in range(5, 15):
        k = (y - 5) / 9
        half = 5.2 * (1 - k * k * 0.85) if y > 6 else 4.4 + (y - 5) * 0.6
        for x in range(int(8 - half), int(8 + half) + 1):
            lit = -(x - 8) / 6 - (y - 9) / 10
            r = ramp(berry, 5)
            t.set(x, y, r[3] if lit > 0.45 else r[2] if lit > -0.2 else r[1])
    seeds(t, [(5, 8), (8, 7), (11, 8), (6, 10), (9, 10), (12, 10), (7, 12), (10, 12), (8, 14), (5, 11)], "#ffe066")
    calyx(t, 8, 5)
    t.set(6, 7, "#ffb0b8")
    return t


def cauliflower():
    t = Img(16, 16)
    for cx in (3, 13):
        leaf(t, cx, 10, 3, 4.5, GREEN_D)
    leaf(t, 8, 13, 6, 2.5, GREEN)
    for cx, cy in [(6, 7), (10, 7), (8, 6), (5, 9), (11, 9), (8, 9)]:  # bumpy florets
        t.sphere(cx, cy, 2.4, 2.2, "#f6f2e0")
    return t


def potato():
    t = Img(16, 16)
    t.sphere(8, 9, 6, 4.5, "#c89a5a")
    seeds(t, [(5, 8), (9, 7), (11, 10), (7, 11)], "#8a6236")  # eyes
    seeds(t, [(6, 7), (10, 6)], "#e8c890")
    return t


def green_bean():
    t = Img(16, 16)
    for i in range(11):  # gently curved pod, thicker in the middle
        x = 3 + i
        y = 11 - i * 0.55 - math.sin(i / 10 * 3.1) * 1.5
        r = 1.2 + math.sin(i / 10 * 3.1) * 0.9
        t.sphere(x, y, r, r, "#5fb44a")
    for i in (3, 5, 7):
        t.set(3 + i, round(11 - i * 0.55 - math.sin(i / 10 * 3.1) * 1.5) - 1, "#a8dc80")  # beans showing
    line(t, 13, 5, 15, 3, GREEN_D)
    return t


def kale():
    t = Img(16, 16)
    t.vline(8, 11, 15, "#9ac080")
    for cx, cy, rx in [(5, 7, 3.6), (11, 7, 3.6), (8, 5, 3.8), (6, 10, 3), (10, 10, 3)]:
        leaf(t, cx, cy, rx, rx * 0.85, "#2f7a44")
    for x in range(3, 14, 2):  # ruffled edges
        t.set(x, 3 + (x % 3), "#5fae6a")
    line(t, 8, 12, 5, 6, "#9ac080")
    line(t, 8, 12, 11, 6, "#9ac080")
    return t


def garlic():
    t = Img(16, 16)
    t.sphere(8, 10, 5.5, 4.5, "#f4eee4")
    for x in (6, 8, 10):  # cloves
        t.vline(x, 7, 13, "#d8ccbc")
    line(t, 8, 6, 9, 2, "#e8dccc")
    seeds(t, [(6, 15), (8, 15), (10, 15)], "#c8b8a0")
    t.set(7, 8, "#e8c8e0")
    return t


def tulip():
    t = Img(16, 16)
    line(t, 8, 9, 8, 15, GREEN_D)
    leaf(t, 5, 12, 1.6, 3.4, GREEN)
    leaf(t, 11, 12, 1.6, 3.4, GREEN)
    t.sphere(8, 5, 3.6, 4, "#f0406a")
    for x in (6, 8, 10):  # petal tips
        t.set(x, 1, "#f0406a")
    t.vline(8, 2, 7, "#c0204a")
    return t


def blue_iris():
    t = Img(16, 16)
    line(t, 8, 8, 8, 15, GREEN_D)
    leaf(t, 11, 12, 1.4, 3.4, GREEN)
    for cx, cy in [(5, 7), (11, 7), (8, 9)]:  # falls
        t.sphere(cx, cy, 2.6, 2, "#5a6ae8")
    t.sphere(8, 4, 2.2, 3, "#7a8aff")  # standard
    t.set(8, 7, "#ffd84a")
    t.set(5, 7, "#ffffff")
    return t


def rhubarb():
    t = Img(16, 16)
    for x0, x1 in ((4, 7), (7, 9), (10, 11)):  # red stalks fanning up
        line(t, x0, 15, x1, 6, "#d8405a")
        line(t, x0 + 1, 15, x1 + 1, 6, "#a8284a")
    leaf(t, 7, 4, 4, 2.6, "#5aa648")
    leaf(t, 12, 5, 2.6, 2, "#4a9a3e")
    return t


def sweetleaf():
    t = Img(16, 16)
    for cx, cy, a in [(5, 7, 1), (11, 6, -1), (8, 11, 0)]:
        leaf(t, cx, cy, 3, 4.5, "#5aae4a")
        line(t, cx, cy - 3, cx + a, cy + 3, "#3a7a2c")
    return t


# ---------------------------------------------------------------- summer crops

def tomato():
    t = Img(16, 16)
    t.sphere(8, 9.5, 6, 5, "#e83a2a")
    t.vline(5, 7, 12, "#c02a1e")  # lobes
    t.vline(11, 7, 12, "#c02a1e")
    calyx(t, 8, 5)
    t.set(5, 7, "#ffb0a0")
    return t


def melon():
    t = Img(16, 16)
    t.sphere(8, 9, 7, 5.5, "#4a9a3a")
    for x in (3, 6, 9, 12):  # dark stripes
        for y in range(5, 14):
            if t.get(x + (y % 3 == 0), y):
                t.set(x + (y % 3 == 0), y, "#2a6a2a")
    t.set(13, 4, "#6a4a2a")
    t.set(14, 3, GREEN)
    return t


def corn():
    t = Img(16, 16)
    leaf(t, 4, 10, 2.2, 5.5, "#7cbc4a")  # husks
    leaf(t, 12, 10, 2.2, 5.5, "#6aa83e")
    for y in range(2, 14):
        w = 2 if y in (2, 13) else 3
        for x in range(8 - w, 8 + w):
            c = "#f6d24a" if (x + y) % 2 else "#e8b830"
            t.set(x, y, c)
    t.vline(5, 3, 12, "#fff0a0")
    t.vline(7, 14, 15, "#b89a50")  # silk
    return t


def blueberry():
    t = Img(16, 16)
    for cx, cy in [(6, 7), (11, 8), (8, 11), (4, 11)]:
        t.sphere(cx, cy, 2.8, 2.8, "#4a5ad8")
        t.set(cx, cy - 2, "#2a2a6a")  # crown
        t.set(cx - 1, cy - 1, "#9aa8ff")
    leaf(t, 12, 3, 2.6, 1.6)
    return t


def hot_pepper():
    t = Img(16, 16)
    for i in range(10):
        x = 5 + i * 0.7
        y = 5 + i
        t.sphere(x, y, 2.4 - i * 0.18, 1.7, "#e8301e")
    t.set(5, 6, "#ff9a80")
    t.hline(4, 6, 3, GREEN_D)
    line(t, 5, 3, 7, 1, GREEN)
    return t


def wheat():
    t = Img(16, 16)
    for x0, lean in ((5, -1), (8, 0), (11, 1)):
        line(t, x0, 15, x0 + lean, 6, "#c8a040")
        for y in range(1, 7):
            t.set(x0 + lean - 1, y + 1, "#f0cc60")
            t.set(x0 + lean + 1, y, "#e0b850")
            t.set(x0 + lean, y, "#f6dc80")
    t.hline(5, 11, 11, "#a85a3a")  # tie
    return t


def radicchio():
    t = Img(16, 16)
    t.sphere(8, 9, 6, 5.5, "#a8285a")
    for x0, y0, x1, y1 in [(8, 13, 4, 6), (8, 13, 12, 6), (8, 13, 8, 4)]:
        line(t, x0, y0, x1, y1, "#f4e0ec")  # white veins
    return t


def sunflower():
    t = Img(16, 16)
    line(t, 8, 10, 8, 15, GREEN_D)
    leaf(t, 11, 13, 2.4, 1.4)
    for a in range(10):
        ang = a / 10 * math.tau
        t.sphere(8 + math.cos(ang) * 4.2, 6 + math.sin(ang) * 4.2, 1.8, 1.8, "#ffcc20")
    t.sphere(8, 6, 3, 3, "#6a3a1a")
    seeds(t, [(7, 5), (9, 6), (8, 7)], "#3a200e")
    return t


def hops():
    t = Img(16, 16)
    for cx, cy in [(6, 6), (10, 8), (7, 11)]:
        t.sphere(cx, cy, 2.6, 3.4, "#a8d870")
        for dy in (-2, 0, 2):  # overlapping bracts
            t.hline(cx - 1, cx + 1, cy + dy, "#7aae4a")
    line(t, 6, 2, 10, 4, GREEN_D)
    return t


def summer_poppy():
    t = Img(16, 16)
    line(t, 8, 9, 8, 15, GREEN_D)
    for cx, cy in [(5, 5), (11, 5), (5, 9), (11, 9)]:
        t.sphere(cx, cy, 3, 3, "#ff6a2a")
    t.sphere(8, 7, 1.8, 1.8, "#2a1a1a")
    t.set(5, 4, "#ffb080")
    return t


def sunburst():
    t = Img(16, 16)
    t.sphere(8, 9, 6.5, 5.5, "#ffc830")
    for x in (4, 7, 10, 13):
        t.vline(x, 6, 12, "#f0a020")
    seeds(t, [(3, 3), (13, 2), (2, 12)], "#ffffff")  # sparkles
    t.set(12, 4, "#fff6c0")
    return t


# ---------------------------------------------------------------- fall crops

def pumpkin():
    t = Img(16, 16)
    for cx in (4, 8, 12):  # ribbed lobes
        t.sphere(cx, 10, 3.6, 5, "#f0802a")
    t.sphere(8, 10, 3.4, 5, "#ff9a3a")
    t.rect(7, 2, 2, 4, "#6a7a2a")
    t.set(9, 3, GREEN)
    return t


def sunroot():
    t = Img(16, 16)
    for cx, cy, r in [(6, 9, 3.4), (10, 8, 3), (9, 12, 2.6), (12, 11, 2)]:
        t.sphere(cx, cy, r, r * 0.9, "#e0b060")
    seeds(t, [(5, 8), (10, 7), (9, 12)], "#a07a38")
    return t


def eggplant():
    t = Img(16, 16)
    for i in range(8):
        t.sphere(6 + i * 0.6, 6 + i, 2.6 + i * 0.25, 2.6 + i * 0.2, "#6a2a9a")
    t.set(6, 7, "#c8a0f0")
    calyx(t, 6, 4, "#5a9a3a")
    return t


def cranberry():
    t = Img(16, 16)
    for cx, cy in [(5, 7), (10, 6), (7, 11), (12, 11), (4, 12)]:
        t.sphere(cx, cy, 2.4, 2.4, "#c82034")
        t.set(cx - 1, cy - 1, "#ff8a98")
    return t


def bok_choy():
    t = Img(16, 16)
    for x in (6, 8, 10):  # white stalks
        t.rect(x, 9, 2, 6, "#f4f2e4")
        t.vline(x + 1, 9, 14, "#d8d8c4")
    for cx in (5, 8, 11):
        leaf(t, cx, 6, 2.8, 4.5, "#3f9a48")
    return t


def yam():
    t = Img(16, 16)
    for i in range(9):
        t.sphere(4 + i, 9 - i * 0.3, 2.6 + math.sin(i / 8 * 3.1) * 1.4, 2.6 + math.sin(i / 8 * 3.1), "#c0603a")
    seeds(t, [(6, 9), (9, 8), (11, 7)], "#8a4428")
    return t


def beet():
    t = Img(16, 16)
    t.sphere(8, 10, 4.5, 4.2, "#8a1a3a")
    t.vline(8, 14, 15, "#6a1028")
    for dx in (-3, 0, 3):  # red stems, green leaves
        line(t, 8, 6, 8 + dx, 3, "#c02040")
        leaf(t, 8 + dx, 2, 1.6, 1.8)
    t.set(6, 8, "#d8507a")
    return t


def grape():
    t = Img(16, 16)
    rows = [(4, (5, 8, 11)), (7, (6, 9, 12)), (10, (7, 10)), (13, (8,))]
    for y, xs in rows:
        for x in xs:
            t.sphere(x, y, 1.9, 1.9, "#7a3ab0")
            t.set(x - 1, y - 1, "#c89af0")
    line(t, 9, 1, 9, 3, "#6a4a2a")
    leaf(t, 13, 2, 2.4, 1.6)
    return t


def artichoke():
    t = Img(16, 16)
    t.vline(8, 13, 15, "#6a9a5a")
    for row, (y, w) in enumerate([(4, 2), (6, 3), (8, 4), (10, 5), (12, 4)]):
        for x in range(8 - w, 8 + w + 1, 2):
            t.sphere(x, y, 1.6, 1.8, "#6a9a5a" if row % 2 else "#88b878")
    return t


def fairy_bloom():
    t = Img(16, 16)
    line(t, 8, 9, 8, 15, GREEN_D)
    for a in range(5):
        ang = a / 5 * math.tau - 1.57
        t.sphere(8 + math.cos(ang) * 3.4, 6 + math.sin(ang) * 3.4, 2.2, 2.2, "#d8b0ff")
    t.sphere(8, 6, 1.4, 1.4, "#fff6c0")
    seeds(t, [(2, 2), (14, 4), (3, 11)], "#ffffff")  # sparkles
    return t


def amaranth():
    t = Img(16, 16)
    line(t, 8, 15, 8, 8, GREEN_D)
    for i in range(7):  # drooping crimson plume
        t.sphere(8 + math.sin(i / 2) * 2, 2 + i, 2.2 - i * 0.12, 1.4, "#c0284e")
    leaf(t, 11, 12, 2.4, 1.4)
    return t


# ---------------------------------------------------------------- winter + special

def frostberry():
    t = Img(16, 16)
    for cx, cy in [(6, 7), (11, 8), (8, 11)]:
        t.sphere(cx, cy, 2.8, 2.8, "#7ac8f0")
        t.set(cx - 1, cy - 1, "#ffffff")
    leaf(t, 9, 3, 2.4, 1.4, "#5a9a7a")
    seeds(t, [(3, 3), (13, 13)], "#e8f8ff")
    return t


def ice_lettuce():
    t = Img(16, 16)
    for cx, cy, r in [(5, 9, 4), (11, 9, 4), (8, 7, 4.5), (8, 11, 4)]:
        t.sphere(cx, cy, r, r * 0.85, "#a8e8c8")
    line(t, 8, 12, 8, 5, "#e8fff4")
    return t


def moonpetal():
    t = Img(16, 16)
    line(t, 8, 9, 8, 15, "#5a8a9a")
    for a in range(6):
        ang = a / 6 * math.tau
        t.sphere(8 + math.cos(ang) * 3.6, 6 + math.sin(ang) * 3.6, 2, 2, "#e8eeff")
    t.sphere(8, 6, 2, 2, "#8aa0ff")
    seeds(t, [(2, 3), (14, 2), (13, 11)], "#cfe0ff")
    return t


def coffee_bean():
    t = Img(16, 16)
    for cx, cy in [(6, 8), (10, 9)]:
        t.sphere(cx, cy, 3, 4, "#7a4424")
        line(t, cx, cy - 3, cx, cy + 3, "#3a1e10")
    return t


def eldervine():
    t = Img(16, 16)
    t.sphere(8, 9, 5, 5.5, "#3ab0a0")
    for y in range(5, 14, 2):
        t.set(6 + (y % 4), y, "#1e7a6a")
    leaf(t, 11, 3, 2.6, 1.6, "#5a8a4a")
    t.set(6, 6, "#a8f0e4")
    return t


# ---------------------------------------------------------------- forage

def wild_leek():
    t = Img(16, 16)
    for x, top in ((6, 2), (9, 3), (12, 5)):
        line(t, x - 3, 15, x, top, "#7cc45e")
    t.sphere(4, 13, 2.2, 2, "#f4f0e4")
    return t


def dandelion():
    t = Img(16, 16)
    line(t, 8, 8, 8, 15, GREEN_D)
    leaf(t, 5, 13, 2.6, 1.2)
    for a in range(12):
        ang = a / 12 * math.tau
        t.set(round(8 + math.cos(ang) * 3.5), round(5 + math.sin(ang) * 3.5), "#ffd820")
    t.sphere(8, 5, 2.8, 2.8, "#ffe040")
    return t


def morel():
    t = Img(16, 16)
    t.rect(7, 11, 3, 4, "#f0e4cc")
    for y in range(2, 12):  # conical honeycomb cap
        w = 1 + (y - 2) * 0.45
        for x in range(int(8.5 - w), int(8.5 + w) + 1):
            t.set(x, y, "#b08050" if (x + y) % 3 else "#6a4424")
    return t


def salmonberry():
    t = Img(16, 16)
    for cx, cy in [(6, 7), (10, 7), (8, 9), (6, 11), (10, 11), (8, 5), (8, 12)]:
        t.sphere(cx, cy, 1.8, 1.8, "#ff8a5a")
    calyx(t, 8, 3)
    return t


def spring_onion():
    t = Img(16, 16)
    for x, top, lean in ((7, 1, -1), (8, 2, 0), (9, 1, 1)):  # long green tops
        line(t, x, 11, x + lean, top, "#6fbc50")
    line(t, 8, 11, 8, 3, "#4f9e3a")
    t.sphere(8, 12.5, 2.4, 2.2, "#f6f2ea")
    t.set(7, 12, "#ffffff")
    seeds(t, [(7, 15), (8, 15), (9, 15)], "#d8ccbc")  # roots
    return t


def fiddlehead():
    t = Img(16, 16)
    line(t, 8, 15, 8, 8, "#4f9e3a")
    for a in range(16):  # spiral
        r = 4.5 - a * 0.25
        ang = a * 0.6
        t.set(round(8 + math.cos(ang) * r), round(6 + math.sin(ang) * r), "#5fb04a")
    t.sphere(8, 6, 1.4, 1.4, "#3a8a2a")
    return t


def sweet_pea():
    t = Img(16, 16)
    line(t, 4, 15, 9, 6, GREEN_D)
    for cx, cy, c in [(6, 6, "#f080c8"), (11, 5, "#e8a0f0"), (10, 10, "#f080c8")]:
        t.sphere(cx, cy, 2.6, 2.2, c)
        t.set(cx, cy + 1, "#ffffff")
    return t


def spice_berry():
    t = Img(16, 16)
    for cx, cy in [(6, 9), (10, 10)]:
        t.sphere(cx, cy, 3, 3, "#e8402a")
        t.set(cx - 1, cy - 1, "#ffb090")
    leaf(t, 8, 4, 3.2, 1.6)
    return t


def wild_plum():
    t = Img(16, 16)
    t.sphere(8, 9, 5, 5.5, "#6a2a8a")
    t.vline(8, 5, 13, "#4a1a6a")
    t.set(6, 6, "#c8a0e8")
    line(t, 8, 4, 9, 1, "#6a4a2a")
    leaf(t, 11, 2, 2.2, 1.4)
    return t


def hazelnut():
    t = Img(16, 16)
    t.sphere(8, 10, 4.5, 4.5, "#a8703a")
    t.set(6, 8, "#d8a868")
    for x in range(3, 14, 2):  # ragged husk
        t.set(x, 4 + (x % 3), GREEN)
    leaf(t, 8, 5, 5, 1.8)
    return t


def chanterelle():
    t = Img(16, 16)
    for y in range(5, 15):  # trumpet
        w = 1 + (14 - y) * 0.6 if y > 5 else 6
        for x in range(int(8 - w), int(8 + w) + 1):
            t.set(x, y, "#f6b83a" if y > 6 else "#ffd070")
    for x in range(4, 13, 2):
        t.vline(x, 7, 10, "#e0982a")
    return t


def blackberry():
    t = Img(16, 16)
    for cx, cy in [(6, 7), (10, 7), (8, 9), (6, 11), (10, 11), (8, 5), (8, 13)]:
        t.sphere(cx, cy, 1.9, 1.9, "#2a1a40")
        t.set(cx - 1, cy - 1, "#8a7ab0")
    calyx(t, 8, 3)
    return t


def common_mushroom():
    t = Img(16, 16)
    t.rect(6, 9, 4, 6, "#f4ecdc")
    t.vline(9, 9, 14, "#d8ccbc")
    t.sphere(8, 7, 6, 3.6, "#b07a4a", mask=lambda x, y: y <= 8)
    t.hline(2, 13, 8, "#8a5a32")
    return t


def snow_yam():
    t = Img(16, 16)
    t.sphere(8, 10, 6, 4, "#d8c8e8")
    t.sphere(8, 7, 5, 2, "#ffffff", mask=lambda x, y: y <= 8)  # snow on top
    return t


def winter_root():
    t = Img(16, 16)
    t.sphere(8, 8, 4, 4.5, "#a07a48")
    line(t, 8, 12, 6, 15, "#7a5a30")
    line(t, 9, 12, 11, 15, "#7a5a30")
    return t


def holly():
    t = Img(16, 16)
    for cx, cy, a in [(5, 7, 1), (11, 7, -1)]:
        leaf(t, cx, cy, 4, 2.4, "#2f7a3a")
        for x in range(cx - 3, cx + 4, 2):  # spiky edge
            t.set(x, cy - 3, "#2f7a3a")
    for cx, cy in [(7, 11), (9, 11), (8, 13)]:
        t.sphere(cx, cy, 1.6, 1.6, "#e0283a")
    return t


def crystal_fruit():
    t = Img(16, 16)
    pts = [(8, 1), (13, 6), (11, 14), (5, 14), (3, 6)]
    for y in range(16):
        for x in range(16):
            # inside the pentagon -> faceted shading by sector
            inside = all((pts[(i + 1) % 5][0] - pts[i][0]) * (y - pts[i][1]) - (pts[(i + 1) % 5][1] - pts[i][1]) * (x - pts[i][0]) >= 0 for i in range(5))
            if inside:
                t.set(x, y, "#c8f0ff" if x < 8 and y < 8 else "#8ad0f0" if x < 8 else "#6ab0e0")
    line(t, 8, 1, 8, 14, "#ffffff")
    return t


def crocus():
    t = Img(16, 16)
    line(t, 8, 9, 8, 15, GREEN_D)
    leaf(t, 6, 13, 1, 3)
    for cx in (6, 8, 10):
        t.sphere(cx, 6, 1.8, 4, "#a060e0")
    t.set(8, 4, "#ffd84a")
    return t


def clam():
    t = Img(16, 16)
    t.sphere(8, 9, 6, 4.5, "#d8c4a4")
    for i, x in enumerate(range(4, 13, 2)):
        line(t, 8, 13, x, 5 + abs(2 - i), "#a8906a")
    return t


def cockle():
    t = Img(16, 16)
    t.sphere(8, 8, 5.5, 5.5, "#f0d0a0")
    for x in range(4, 13, 2):
        t.vline(x, 4, 13, "#c89a68")
    t.rect(6, 13, 4, 2, "#c89a68")
    return t


def mussel():
    t = Img(16, 16)
    for i in range(9):
        t.sphere(4 + i, 12 - i, 1.8 + i * 0.22, 1.6 + i * 0.2, "#2a2a4a")
    line(t, 4, 12, 12, 4, "#5a5a8a")
    return t


def oyster():
    t = Img(16, 16)
    t.sphere(8, 9, 6.5, 5, "#a8a898")
    t.sphere(8, 9, 4, 3, "#f0ecf4")  # pearly inside
    t.sphere(8, 9, 1.2, 1.2, "#ffffff")
    return t


def coral():
    t = Img(16, 16)
    for x0, top in ((4, 5), (8, 2), (12, 6)):
        line(t, 8, 15, x0, top, "#f0705a")
        line(t, 8, 15, x0 + 1, top + 1, "#d04a3a")
        t.sphere(x0, top, 1.4, 1.4, "#ffa090")
    return t


def sea_urchin():
    t = Img(16, 16)
    for a in range(16):
        ang = a / 16 * math.tau
        line(t, 8, 9, round(8 + math.cos(ang) * 7), round(9 + math.sin(ang) * 6), "#4a1a5a")
    t.sphere(8, 9, 4, 3.6, "#7a3a8a")
    return t


def rainbow_shell():
    t = Img(16, 16)
    t.sphere(8, 8, 6, 5.5, "#f8d0e8")
    cols = ["#ff8ab0", "#ffd070", "#8ae0a0", "#80c0ff", "#c890ff"]
    for i, x in enumerate(range(4, 13, 2)):
        t.vline(x, 4, 12, cols[i])
    t.rect(6, 13, 4, 2, "#e0a8c8")
    return t


def nautilus():
    t = Img(16, 16)
    t.sphere(8, 9, 6, 5.5, "#f4e4c8")
    for a in range(20):  # spiral stripes
        r = 5.5 - a * 0.26
        ang = a * 0.55
        t.set(round(8 + math.cos(ang) * r), round(9 + math.sin(ang) * r * 0.9), "#c0703a")
    return t


def cactus_fruit():
    t = Img(16, 16)
    t.sphere(8, 9, 5, 5.5, "#e0406a")
    seeds(t, [(6, 7), (10, 8), (8, 11), (5, 11), (11, 12)], "#ffe0a0")  # spine tufts
    leaf(t, 8, 3, 2.6, 1.4, "#5aa64c")
    return t


def coconut():
    t = Img(16, 16)
    t.sphere(8, 9, 6, 5.5, "#7a5030")
    for y in range(5, 14, 2):  # husk fibers
        t.hline(4, 12, y, "#5a3820")
    seeds(t, [(6, 8), (9, 8), (8, 10)], "#2a1a10")  # eyes
    return t


def desert_rose():
    t = Img(16, 16)
    for cx, cy, r in [(5, 10, 3.4), (11, 10, 3.4), (8, 7, 3.6), (8, 11, 3)]:
        t.sphere(cx, cy, r, r * 0.6, "#e8b898")
    return t


# ---------------------------------------------------------------- resources

def wood():
    t = Img(16, 16)
    for cx, cy in [(5, 11), (11, 11), (8, 6)]:  # stacked logs, ends facing us
        t.sphere(cx, cy, 3.4, 3.4, "#a8703f")
        t.sphere(cx, cy, 2.2, 2.2, "#e0b47a")
        t.sphere(cx, cy, 0.9, 0.9, "#a8703f")
    return t


def hardwood():
    t = Img(16, 16)
    for y in range(6, 13):
        t.hline(1, 12, y, "#6a3a1e" if y < 9 else "#4a2a14")
    t.sphere(13, 9.5, 2.6, 3.6, "#c8945a")
    t.sphere(13, 9.5, 1.4, 2, "#8a5a32")
    return t


def stone():
    t = Img(16, 16)
    t.sphere(8, 10, 6, 4.5, "#9a98a8")
    t.sphere(6, 8, 3, 2, "#b8b6c4")
    return t


def fiber():
    t = Img(16, 16)
    for x, lean in ((5, -2), (7, -1), (9, 1), (11, 2)):
        line(t, 8, 9, x + lean, 1, "#8ac058")
        line(t, 8, 9, x + lean // 2, 15, "#6a9a40")
    t.hline(6, 10, 9, "#c8a060")
    t.hline(6, 10, 10, "#a8803a")
    return t


def sap():
    t = Img(16, 16)
    t.sphere(8, 10, 4.2, 4.2, "#e0a030")
    for i in range(5):
        t.hline(8 - i // 2, 8 + i // 2, 3 + i, "#e0a030")
    t.set(6, 8, "#fff0b0")
    return t


def clay():
    t = Img(16, 16)
    t.sphere(8, 10, 6, 4.2, "#c47a52")
    t.sphere(6, 8, 3, 2.4, "#d89070")
    return t


def coal():
    t = Img(16, 16)
    for cx, cy, r in [(6, 10, 3.6), (10, 9, 3.4), (8, 6, 2.8)]:
        t.sphere(cx, cy, r, r * 0.85, "#3a3a48")
    seeds(t, [(5, 8), (9, 7), (11, 9)], "#8a8aa0")  # glints
    return t


def ore(color):
    def draw():
        t = Img(16, 16)
        t.sphere(8, 9, 6, 5, "#7a7884")
        for x, y in [(5, 7), (9, 6), (10, 10), (6, 11), (12, 8)]:
            t.sphere(x, y, 1.4, 1.2, color)
        return t
    return draw


def bar(color):
    def draw():
        t = Img(16, 16)
        r = ramp(color, 5)
        for y in range(6, 12):  # ingot with a lit top face
            inset = max(0, 8 - y) if y < 8 else 0
            t.hline(2 + inset, 13 - inset, y, r[3] if y < 8 else r[2] if y < 10 else r[1])
        t.hline(4, 11, 6, r[4])
        t.hline(2, 13, 11, r[0])
        return t
    return draw


def battery():
    t = Img(16, 16)
    t.rect(4, 3, 8, 12, "#3a3a48")
    t.rect(5, 4, 6, 10, "#5ad0f0")
    t.rect(6, 1, 4, 2, "#a0a0aa")
    line(t, 9, 5, 7, 9, "#fff6a0")
    line(t, 7, 9, 9, 9, "#fff6a0")
    line(t, 9, 9, 7, 13, "#fff6a0")
    return t


def acorn():
    t = Img(16, 16)
    t.sphere(8, 10, 4, 4.5, "#c08048")
    t.sphere(8, 6, 4.6, 2.4, "#7a5030", mask=lambda x, y: y <= 7)
    t.vline(8, 2, 4, "#5a3820")
    return t


def maple_seed():
    t = Img(16, 16)
    for sgn in (-1, 1):
        for i in range(6):
            t.sphere(8 + sgn * (1 + i), 8 - i * 0.8, 1.6, 2.2, "#d8904a")
    t.sphere(7, 10, 1.6, 1.6, "#8a5a32")
    t.sphere(9, 10, 1.6, 1.6, "#8a5a32")
    return t


def pine_cone():
    t = Img(16, 16)
    for y in range(2, 15):
        w = 1 + math.sin((y - 1) / 14 * 3.1) * 4
        for x in range(int(8 - w), int(8 + w) + 1):
            t.set(x, y, "#9a6a3a" if (x + y * 2) % 4 else "#6a4424")
    return t


# ---------------------------------------------------------------- gear

def straw_hat():
    t = Img(16, 16)
    t.sphere(8, 11, 7, 2.6, "#e8c870")
    t.sphere(8, 7, 4, 3.6, "#f0d488", mask=lambda x, y: y <= 9)
    t.hline(4, 12, 9, "#c0303a")
    return t


def farm_shirt():
    t = Img(16, 16)
    t.rect(4, 4, 8, 10, "#3a8fa0")
    t.rect(1, 4, 3, 5, "#3a8fa0")
    t.rect(12, 4, 3, 5, "#3a8fa0")
    t.hline(6, 9, 4, "#2a6a78")
    seeds(t, [(8, 7), (8, 10)], "#f0f0f0")
    return t


def overalls():
    t = Img(16, 16)
    t.rect(4, 6, 8, 3, "#4a5a8a")
    t.rect(4, 9, 3, 6, "#4a5a8a")
    t.rect(9, 9, 3, 6, "#4a5a8a")
    t.rect(5, 2, 6, 4, "#5a6a9a")
    seeds(t, [(5, 2), (10, 2)], "#f0c840")  # buttons
    return t


def work_boots():
    t = Img(16, 16)
    for x0 in (2, 9):
        t.rect(x0, 3, 4, 8, "#7a4a28")
        t.rect(x0, 9, 6, 3, "#7a4a28")
        t.hline(x0, x0 + 5, 12, "#3a2414")
        seeds(t, [(x0 + 1, 5), (x0 + 1, 7)], "#e8d8b8")
    return t


def glow_ring():
    t = Img(16, 16)
    band = ramp("#f0c840", 5)
    for y in range(16):
        for x in range(16):
            d = ((x + 0.5 - 8) / 5.2) ** 2 + ((y + 0.5 - 11) / 3.6) ** 2
            inner = ((x + 0.5 - 8) / 3.2) ** 2 + ((y + 0.5 - 11) / 1.8) ** 2
            if d <= 1 and inner > 1:
                t.set(x, y, band[3] if y < 10 else band[2] if y < 13 else band[1])
    t.sphere(8, 6, 2.6, 2.6, "#fff27a")  # glowing gem
    t.set(7, 5, "#ffffff")
    seeds(t, [(3, 4), (13, 3)], "#fff6c0")
    return t


# ---------------------------------------------------------------- shop food and medicine (Phase 5)

def coffee():
    """A white mug of black coffee with a curl of steam."""
    t = Img(16, 16)
    m = ramp("#f0ece4", 5)
    t.rect(3, 6, 8, 8, m[2])
    t.vline(3, 6, 13, m[4])
    t.vline(10, 6, 13, m[0])
    t.hline(4, 9, 13, m[1])
    for y in (8, 9, 10, 11):  # handle
        t.set(12, y, m[1])
    t.set(11, 8, m[1])
    t.set(11, 11, m[1])
    t.ellipse(7, 6.4, 3.6, 1.2, "#5a3420")  # coffee surface
    t.set(5, 6, "#8a5a38")
    for i, (x, y) in enumerate(((6, 4), (7, 3), (6, 2), (8, 4), (9, 3), (8, 1))):
        t.set(x, y, "#e8e8f0" if i % 2 else "#c8c8d8")
    return t


def bread():
    """A golden crusty loaf with scored cuts on top."""
    t = Img(16, 16)
    t.sphere(8, 9, 6.5, 4, "#d89a50")
    t.hline(3, 13, 12, "#a86a30")
    for x0 in (5, 8, 11):  # score marks
        t.set(x0, 7, "#f4d498")
        t.set(x0 - 1, 8, "#f4d498")
    t.set(5, 6, "#fbe6b8")
    return t


def garden_salad():
    """A wooden bowl heaped with greens, tomato and carrot."""
    t = Img(16, 16)
    t.sphere(8, 7.5, 6, 3, "#5aa648")
    for x, y, c in ((5, 6, "#7cc45e"), (9, 5, "#7cc45e"), (11, 7, "#3f8a3a"), (7, 7, "#e8402a"),
                    (10, 6, "#e8402a"), (6, 5, "#f08a2a"), (12, 6, "#f08a2a")):
        t.set(x, y, c)
        t.set(x + 1, y, tone(c, -0.3) if isinstance(c, str) else c)
    w = ramp("#a8703f", 5)
    for y in range(8, 13):
        half = 6 - (y - 8) * 0.9
        t.hline(round(8 - half), round(8 + half) - 1, y, w[2] if y < 11 else w[1])
    t.hline(2, 13, 8, w[4])
    return t


def energy_tonic():
    """A corked green glass bottle that glows faintly."""
    t = Img(16, 16)
    g = ramp("#4ac86a", 5)
    t.rect(7, 1, 2, 3, "#a8703f")  # cork
    t.rect(6, 4, 4, 2, g[3])  # neck
    t.sphere(8, 10, 4.5, 4.5, g[2])
    t.ellipse(8, 11, 3.4, 2.6, g[3])
    t.vline(6, 7, 12, g[4])
    t.set(6, 8, "#e8fff0")
    t.hline(5, 11, 9, "#f4f0dc")  # label
    t.hline(5, 11, 10, "#f4f0dc")
    t.set(8, 9, "#d04a3a")
    t.set(8, 10, "#d04a3a")
    return t


def medicine():
    """A small white vial with a red band and cap."""
    t = Img(16, 16)
    t.rect(5, 2, 6, 3, "#d04a3a")  # cap
    t.hline(5, 10, 2, "#f07a6a")
    t.rect(5, 5, 6, 9, "#f4f2ec")
    t.vline(5, 5, 13, "#ffffff")
    t.vline(10, 5, 13, "#c8c4bc")
    t.hline(5, 10, 13, "#c8c4bc")
    t.rect(5, 8, 6, 2, "#d04a3a")  # band
    t.set(7, 8, "#ffffff")
    t.set(8, 9, "#ffffff")
    return t


# ---------------------------------------------------------------- tree fruit (Phase 7)

def cherry():
    t = Img(16, 16)
    line(t, 8, 2, 5, 9, "#5a7a2a")  # two stems from one twig
    line(t, 8, 2, 11, 9, "#5a7a2a")
    leaf(t, 10, 3, 2.6, 1.4)
    for cx in (5, 11):
        t.sphere(cx, 11, 3, 3, "#c81e32")
        t.set(cx - 1, 10, "#ffb0b8")
    return t


def apricot():
    t = Img(16, 16)
    t.sphere(8, 9.5, 5.5, 5, "#f0a040")
    t.sphere(6, 8, 2.6, 2.4, "#f8c070")
    line(t, 9, 5, 10, 12, "#d88020")  # seam
    t.set(8, 4, "#6a4a2a")
    leaf(t, 10, 3, 2.4, 1.3)
    return t


def peach():
    t = Img(16, 16)
    t.sphere(8, 9.5, 5.8, 5.4, "#f4a080")
    t.sphere(10, 10, 3, 3, "#e8606a")  # rosy blush
    line(t, 8, 5, 7, 13, "#d8786a")
    t.set(5, 7, "#ffe0d0")
    leaf(t, 5, 3, 2.8, 1.4)
    t.set(8, 4, "#6a4a2a")
    return t


def orange():
    t = Img(16, 16)
    t.sphere(8, 9, 5.8, 5.6, "#f08a20")
    for x, y in ((6, 7), (9, 6), (11, 9), (7, 11), (10, 12), (5, 10)):  # dimpled peel
        t.set(x, y, "#d87010")
    t.set(6, 6, "#ffd090")
    t.set(8, 3, "#5a8a2a")
    leaf(t, 10, 3, 2.6, 1.3)
    return t


def fig():
    t = Img(16, 16)
    for y in range(4, 15):  # teardrop: narrow neck, round bottom
        w = 1.2 + (y - 4) * 0.55 if y < 11 else 5.2 - (y - 11) * 0.9
        for x in range(int(8 - w), int(8 + w) + 1):
            t.set(x, y, "#6a3a6a" if x < 9 else "#4e2a52")
    t.sphere(6.5, 10, 2, 2.4, "#8a5a8a")
    t.vline(8, 2, 4, "#6a8a3a")
    t.set(9, 12, "#c87a6a")  # a split showing pink inside
    t.set(9, 13, "#c87a6a")
    return t


def apple():
    t = Img(16, 16)
    t.sphere(6, 9.5, 4.2, 5, "#d83a2a")
    t.sphere(10, 9.5, 4.2, 5, "#c02a20")
    t.set(8, 5, "#8a1a14")  # dip at the top
    t.set(5, 7, "#ffb0a0")
    t.set(4, 8, "#ff8a7a")
    line(t, 8, 5, 9, 2, "#6a4a2a")
    leaf(t, 11, 3, 2.6, 1.3)
    return t


def pomegranate():
    t = Img(16, 16)
    t.sphere(8, 9.5, 5.8, 5.4, "#b0203a")
    t.sphere(6, 8, 2.4, 2.2, "#d8506a")
    for x in (6, 8, 10):  # the little crown
        t.set(x, 3, "#8a1428")
        t.set(x, 4, "#9a1a30")
    t.hline(6, 10, 4, "#9a1a30")
    return t


def plum():
    t = Img(16, 16)
    t.sphere(8, 9.5, 5, 5.6, "#6a3a9a")
    t.vline(9, 5, 14, "#4a2470")
    t.set(6, 7, "#b090e0")
    t.set(6, 8, "#9070c8")
    line(t, 8, 4, 8, 2, "#6a4a2a")
    leaf(t, 11, 3, 2.4, 1.3)
    return t


def fruit_sapling(color):
    """A young tree with a burlap-wrapped root ball and one fruit on it."""
    def draw():
        t = Img(16, 16)
        t.sphere(8, 12.5, 4, 2.8, "#c8a070")  # burlap
        t.hline(5, 11, 12, "#a07848")
        line(t, 8, 10, 8, 3, "#8a5a32")
        line(t, 8, 6, 11, 4, "#8a5a32")
        leaf(t, 6, 4, 2.6, 1.6)
        leaf(t, 11, 3, 2.4, 1.4)
        leaf(t, 9, 7, 2.2, 1.3, GREEN_L)
        t.sphere(5.5, 7.5, 1.4, 1.4, color)
        return t
    return draw


def mahogany_seed():
    t = Img(16, 16)
    t.sphere(8, 9, 4.5, 5.5, "#8a3a28")  # woody pod
    line(t, 8, 4, 8, 14, "#5a2418")
    t.set(6, 7, "#c07050")
    t.set(6, 8, "#a8503a")
    line(t, 8, 4, 10, 1, "#6a4a2a")
    return t


def tapper_icon():
    t = Img(16, 16)
    t.rect(2, 1, 4, 14, "#8a5a32")  # a slice of trunk
    t.vline(2, 1, 14, "#a8703f")
    t.hline(6, 8, 4, "#8a8a94")  # spout
    t.set(8, 5, "#e8a030")
    for y in range(7, 14):  # bucket
        for x in range(6, 14):
            t.set(x, y, "#b07a42" if x < 9 else "#9a6a36" if x < 12 else "#8a5a2e")
    t.hline(6, 13, 9, "#5a5a64")
    t.hline(6, 13, 12, "#5a5a64")
    t.hline(6, 13, 7, "#6b4425")
    return t


def jar(fill, label, lid="#a8703f"):
    def draw():
        t = Img(16, 16)
        t.rect(5, 2, 6, 2, lid)  # lid
        t.hline(5, 10, 2, tone(lid, 0.4))
        for y in range(4, 15):  # glass jar
            w = 4 if y > 4 else 3
            for x in range(8 - w, 8 + w):
                t.set(x, y, fill)
        t.vline(5, 5, 13, tone(fill, 0.6))  # glass shine
        t.vline(10, 5, 13, tone(fill, -0.5))
        t.rect(5, 8, 6, 3, label)  # paper label
        t.hline(6, 9, 9, tone(label, -0.4))
        return t
    return draw


def birch_seed():
    # a papery birch nutlet: tiny seed with two broad translucent wings
    t = Img(16, 16)
    for sgn in (-1, 1):
        t.sphere(8 + sgn * 3.4, 8, 3.2, 4.2, "#e8dcb0")
        t.sphere(8 + sgn * 3.6, 7.4, 2.2, 3, "#f6eed0")
        t.vline(8 + sgn * 5, 6, 10, "#c8b888")
    t.sphere(8, 8.5, 1.8, 3, "#8a6a40")
    t.set(8, 7, "#b89060")
    t.vline(8, 3, 5, "#6a4a2a")
    return t


def willow_catkin():
    # a soft silver-green catkin hanging from a twig
    t = Img(16, 16)
    line(t, 3, 2, 12, 4, "#6a4a2a")
    for i in range(9):
        y = 4 + i
        x = 9 - i * 0.25
        t.sphere(x, y, 2.4 - abs(i - 4) * 0.18, 1.1, "#9ab07a" if i % 2 else "#c4d0a0")
    for (x, y) in ((7, 6), (9, 8), (7, 10), (8, 12)):
        t.set(x, y, "#eef0d8")
    t.set(11, 4, "#8aa860")
    t.set(12, 5, "#8aa860")
    return t


def blossom_samara():
    # paired maple keys blushed pink, a blossom on the stem
    t = Img(16, 16)
    for sgn in (-1, 1):
        for i in range(6):
            t.sphere(8 + sgn * (1 + i), 9 - i * 0.9, 1.5, 2.1, "#e8a8b8" if i < 4 else "#f6cbd0")
    t.sphere(7, 10.5, 1.5, 1.5, "#9a5a5a")
    t.sphere(9, 10.5, 1.5, 1.5, "#9a5a5a")
    line(t, 8, 11, 8, 14, "#6a4a3a")
    for (dx, dy) in ((0, -1), (-1, 0), (1, 0), (0, 1)):
        t.set(8 + dx, 3 + dy, "#f6cbbe")
    t.set(8, 3, "#e8c050")
    return t


def cedar_cone():
    # a small upright barrel cone with blue-green needles behind
    t = Img(16, 16)
    for i in range(5):
        line(t, 3 + i * 2, 15, 1 + i * 3, 9, "#47746a")
    for y in range(4, 14):
        w = 3.2 if 6 <= y <= 11 else 2.4
        for x in range(int(8 - w), int(8 + w) + 1):
            t.set(x, y, "#a07048" if (x + y) % 3 else "#704a2c")
    t.hline(6, 9, 4, "#c09068")
    t.vline(6, 6, 11, "#b88458")
    return t


def bottle(fill, cork="#a8703f"):
    def draw():
        t = Img(16, 16)
        t.rect(7, 1, 2, 2, cork)
        t.rect(7, 3, 2, 3, tone(fill, 0.5))  # neck
        for y in range(6, 15):
            w = 3 if y > 6 else 2
            for x in range(8 - w, 8 + w):
                t.set(x, y, fill)
        t.vline(6, 7, 13, tone(fill, 0.6))
        t.vline(10, 7, 13, tone(fill, -0.5))
        t.hline(5, 10, 14, tone(fill, -0.6))
        t.rect(6, 9, 4, 3, "#ece0c0")  # label
        t.hline(7, 8, 10, "#47746a")
        return t
    return draw


# ---------------------------------------------------------------- artifacts (Phase 7)

def arrowhead():
    t = Img(16, 16)
    for y in range(2, 13):  # leaf-shaped flint point
        w = (y - 2) * 0.55 if y < 9 else 3.8 - (y - 9) * 1.1
        for x in range(int(8 - w), int(8 + w) + 1):
            t.set(x, y, "#9a9488" if (x + y) % 3 else "#7a7468")
    t.rect(7, 13, 3, 2, "#5a5448")  # notched tang
    t.set(7, 5, "#c8c2b4")
    t.set(6, 8, "#c8c2b4")
    return t


def founder_coin():
    t = Img(16, 16)
    t.sphere(8, 8, 6, 6, "#d8b050")
    t.ellipse(8, 8, 4.2, 4.2, "#b08a30")
    t.ellipse(8, 8, 3.4, 3.4, "#d8b050")
    for x, y in ((8, 5), (6, 7), (10, 7), (7, 10), (9, 10), (8, 8)):  # worn seal
        t.set(x, y, "#9a7420")
    t.set(5, 4, "#fff0b0")
    return t


def clay_tablet():
    t = Img(16, 16)
    t.rect(3, 2, 10, 13, "#c08a60")
    t.vline(3, 2, 14, "#d8a478")
    t.hline(3, 12, 14, "#8a5a3a")
    t.set(12, 2, None)  # a broken corner
    t.set(11, 2, None)
    t.set(12, 3, None)
    for y in (4, 7, 10, 12):  # pressed marks
        for x in range(5, 11, 2):
            t.set(x, y, "#8a5a3a")
            t.set(x + 1, y - 1 if y < 12 else y, "#8a5a3a")
    return t


def bone_flute():
    t = Img(16, 16)
    line(t, 3, 13, 12, 3, "#ece4d0")
    line(t, 4, 13, 13, 3, "#d8ccb0")
    line(t, 3, 12, 12, 2, "#f8f2e4")
    t.sphere(3, 13, 1.6, 1.6, "#e8dcc4")  # knobbly ends
    t.sphere(12.5, 2.5, 1.5, 1.5, "#e8dcc4")
    for x, y in ((6, 9), (8, 7), (10, 5)):  # finger holes
        t.set(x, y, "#5a4a3a")
    return t


def amphora():
    t = Img(16, 16)
    for y in range(3, 15):  # narrow neck, round belly, pointed foot
        w = 1.5 if y < 6 else 1.5 + (y - 6) * 1.1 if y < 9 else 4.8 - (y - 9) * 0.75
        for x in range(int(8 - w), int(8 + w) + 1):
            t.set(x, y, "#c8743a" if x < 9 else "#a85a2a")
    t.hline(6, 10, 2, "#b0602a")  # rim
    for sx in (5, 11):  # handles
        t.set(sx, 4, "#a85a2a")
        t.set(sx, 5, "#a85a2a")
        t.set(sx + (1 if sx < 8 else -1), 6, "#a85a2a")
    t.hline(5, 11, 9, "#3a2a1a")  # painted band
    t.set(10, 6, None)  # the chip
    t.set(10, 7, None)
    t.set(9, 6, None)
    return t


def moss_idol():
    t = Img(16, 16)
    t.sphere(8, 5, 3.4, 3.2, "#8a8a80")  # head
    t.rect(5, 8, 6, 6, "#7a7a70")  # body
    t.hline(4, 11, 14, "#5a5a50")  # base
    t.set(7, 5, "#3a3a34")
    t.set(9, 5, "#3a3a34")
    t.hline(7, 9, 7, "#4a4a40")  # a small smile
    for x, y in ((5, 3), (6, 2), (10, 9), (5, 11), (9, 12), (11, 4)):  # moss
        t.set(x, y, "#6a9a4a")
    t.set(6, 3, "#8aba5a")
    return t


def leaf_fossil():
    t = Img(16, 16)
    t.sphere(8, 8.5, 6.4, 5.4, "#b8b098")
    t.sphere(6, 6.5, 3, 2.4, "#ccc4ac")
    # a pressed leaf: dark outline, pale blade, midrib and side veins
    for i in range(9):
        cx, cy = 4.5 + i * 0.85, 12 - i * 0.85
        w = math.sin((i + 0.5) / 9 * math.pi) * 2.4
        t.ellipse(cx, cy, w + 0.6, w + 0.6, "#6a6450")
    for i in range(9):
        cx, cy = 4.5 + i * 0.85, 12 - i * 0.85
        w = math.sin((i + 0.5) / 9 * math.pi) * 2.4
        t.ellipse(cx, cy, w, w, "#d8d0b8")
    line(t, 4, 13, 12, 4, "#6a6450")
    for i in range(3):
        x, y = 6 + i * 2, 11 - i * 2
        t.set(x - 1, y - 1, "#8a8470")
        t.set(x + 1, y + 1, "#8a8470")
    return t


def rusty_spoon():
    t = Img(16, 16)
    t.sphere(5, 5, 3, 3.6, "#a86a40")  # bowl
    t.sphere(4.5, 4.5, 1.6, 2, "#c88a58")
    line(t, 7, 7, 13, 14, "#8a5030")  # handle
    line(t, 7, 8, 12, 14, "#a86a40")
    for x, y in ((6, 6), (10, 11), (3, 6)):  # rust spots
        t.set(x, y, "#7a3a1a")
    return t


def sea_glass():
    t = Img(16, 16)
    for cx, cy, r, c in ((6, 9, 3.6, "#8ad8c8"), (11, 7, 2.8, "#a8e0f0"), (9, 12, 2.4, "#b8e8b0")):
        t.sphere(cx, cy, r, r * 0.8, c)
        t.set(int(cx - r / 2), int(cy - r / 3), "#f0fffa")
    return t


def rag_doll():
    t = Img(16, 16)
    t.sphere(8, 4.5, 2.8, 2.8, "#e8c8a8")  # cloth head
    t.hline(6, 10, 2, "#a8502a")  # yarn hair
    t.set(5, 3, "#a8502a")
    t.set(11, 3, "#a8502a")
    t.set(7, 4, "#3a2a2a")  # button eyes
    t.set(9, 4, "#3a2a2a")
    t.rect(5, 7, 6, 5, "#d89a7a")  # dress
    t.set(7, 9, "#7a4a3a")  # a patch
    t.set(8, 9, "#7a4a3a")
    t.hline(4, 4, 8, "#e8c8a8")
    t.set(3, 8, "#e8c8a8")  # arms
    t.set(12, 8, "#e8c8a8")
    t.set(6, 12, "#e8c8a8")  # legs
    t.set(6, 13, "#e8c8a8")
    t.set(9, 12, "#e8c8a8")
    t.set(9, 13, "#e8c8a8")
    return t


DRAW = {
    "Turnip": turnip, "Radish": radish, "Strawberry": strawberry, "Cauliflower": cauliflower, "Potato": potato,
    "GreenBean": green_bean, "Kale": kale, "Garlic": garlic, "Tulip": tulip, "BlueIris": blue_iris,
    "Rhubarb": rhubarb, "Sweetleaf": sweetleaf, "Tomato": tomato, "Melon": melon, "Corn": corn,
    "Blueberry": blueberry, "HotPepper": hot_pepper, "Wheat": wheat, "Radicchio": radicchio, "Sunflower": sunflower,
    "Hops": hops, "SummerPoppy": summer_poppy, "Sunburst": sunburst, "Pumpkin": pumpkin, "Sunroot": sunroot,
    "Eggplant": eggplant, "Cranberry": cranberry, "BokChoy": bok_choy, "Yam": yam, "Beet": beet, "Grape": grape,
    "Artichoke": artichoke, "FairyBloom": fairy_bloom, "Amaranth": amaranth, "Frostberry": frostberry,
    "IceLettuce": ice_lettuce, "Moonpetal": moonpetal, "CoffeeBean": coffee_bean, "Eldervine": eldervine,
    "WildLeek": wild_leek, "Dandelion": dandelion, "Morel": morel, "Salmonberry": salmonberry,
    "SpringOnion": spring_onion, "Fiddlehead": fiddlehead, "SweetPea": sweet_pea, "SpiceBerry": spice_berry,
    "WildPlum": wild_plum, "Hazelnut": hazelnut, "Chanterelle": chanterelle, "Blackberry": blackberry,
    "CommonMushroom": common_mushroom, "SnowYam": snow_yam, "WinterRoot": winter_root, "Holly": holly,
    "CrystalFruit": crystal_fruit, "Crocus": crocus, "Clam": clam, "Cockle": cockle, "Mussel": mussel,
    "Oyster": oyster, "Coral": coral, "SeaUrchin": sea_urchin, "RainbowShell": rainbow_shell,
    "NautilusShell": nautilus, "CactusFruit": cactus_fruit, "Coconut": coconut, "DesertRose": desert_rose,
    "Wood": wood, "Hardwood": hardwood, "Stone": stone, "Fiber": fiber, "Sap": sap, "Clay": clay, "Coal": coal,
    "CopperOre": ore("#e0884a"), "IronOre": ore("#e8dcd4"), "GoldOre": ore("#ffd040"), "StarfallOre": ore("#f590cc"),
    "CopperBar": bar("#d8804a"), "IronBar": bar("#c8c8d4"), "GoldBar": bar("#f8d048"), "StarfallBar": bar("#ee7fc0"),
    "BatteryCell": battery, "Acorn": acorn, "MapleSeed": maple_seed, "PineCone": pine_cone,
    "StrawHat": straw_hat, "FarmShirt": farm_shirt, "Overalls": overalls, "WorkBoots": work_boots, "GlowRing": glow_ring,
    "Coffee": coffee, "Bread": bread, "GardenSalad": garden_salad, "EnergyTonic": energy_tonic, "Medicine": medicine,
    "Cherry": cherry, "Apricot": apricot, "Peach": peach, "Orange": orange, "Fig": fig, "Apple": apple,
    "Pomegranate": pomegranate, "Plum": plum,
    "CherrySapling": fruit_sapling("#c81e32"), "ApricotSapling": fruit_sapling("#f0a040"),
    "PeachSapling": fruit_sapling("#f4a080"), "OrangeSapling": fruit_sapling("#f08a20"),
    "FigSapling": fruit_sapling("#6a3a6a"), "AppleSapling": fruit_sapling("#d83a2a"),
    "PomegranateSapling": fruit_sapling("#b0203a"), "PlumSapling": fruit_sapling("#6a3a9a"),
    "MahoganySeed": mahogany_seed, "Tapper": tapper_icon,
    "BirchSeed": birch_seed, "WillowCatkin": willow_catkin, "BlossomSamara": blossom_samara, "CedarCone": cedar_cone,
    "BirchSyrup": jar("#a8401e", "#f0e4c8"), "WillowBalm": jar("#9ab878", "#f4ecd4", "#6a8a5a"),
    "BlossomNectar": jar("#f0a0b4", "#fff4e8", "#c06a80"), "CedarOil": bottle("#d8a040"),
    "MapleSyrup": jar("#c8781e", "#f0e4c8"), "OakResin": jar("#e0a838", "#e8dcc0"), "PineTar": jar("#2a1e18", "#d8e0c8", "#5a5a64"),
    "Arrowhead": arrowhead, "FounderCoin": founder_coin, "ClayTablet": clay_tablet, "BoneFlute": bone_flute,
    "ChippedAmphora": amphora, "MossIdol": moss_idol, "LeafFossil": leaf_fossil, "RustySpoon": rusty_spoon,
    "SeaGlass": sea_glass, "RagDoll": rag_doll,
}
