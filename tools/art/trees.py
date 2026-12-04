"""Phase 7 world art: trees as they grow, felled stumps, tappers, fruit-tree
canopies carrying fruit, the mahogany canopy, artifact spots and berry
bushes. Canopies are 48x48 (3x3 tiles, sitting on the trunk tile) with a
second sway frame like the other trees; everything else is a 16x16 tile."""
import math
import random

from pixel import Img, ramp, tone
from tiles import BARK, ground_shadow, _bark_column, bush
import features
import plants

FAMILY_LEAF = {
    "Oak": "#4f9e3a",
    "Maple": "#5aa83e",
    "Pine": "#2f7a52",
    "Mahogany": "#3c7a36",
    "Fruit": "#5cae48",
}

# Fruit trees: (fruit color, fruit radius, shape)
FRUIT = {
    "Cherry": ("#c81e32", 1.3, "pair"),
    "Apricot": ("#f0a040", 1.8, "round"),
    "Peach": ("#f49a80", 2.0, "round"),
    "Orange": ("#f08a20", 2.0, "round"),
    "Fig": ("#9a4c9a", 1.8, "drop"),
    "Apple": ("#d83a2a", 2.0, "round"),
    "Pomegranate": ("#b0203a", 2.1, "crown"),
    "Plum": ("#6a3a9a", 1.8, "round"),
}

# Where fruit hangs on the canopy (lit front first); 3 per fruit level.
FRUIT_SPOTS = [(16, 24), (30, 22), (23, 32), (11, 31), (35, 30), (24, 15), (18, 37), (31, 37), (38, 21)]


# ---------------------------------------------------------------- growth stages

def _mound(t, w=4):
    plants.mound(t, 8, 14, w)


def _seed_marker(t, family):
    """What shows in the mound: the seed itself, half buried."""
    if family == "Oak":
        t.sphere(8, 11.5, 1.6, 1.8, "#c08048")
        t.hline(7, 9, 10, "#7a5030")
    elif family == "Maple":
        for i in range(3):
            t.set(6 + i, 11 - i // 2, "#d8904a")
            t.set(10 - i, 11 - i // 2, "#d8904a")
        t.set(8, 12, "#8a5a32")
    elif family == "Pine":
        for y in range(9, 13):
            w = 1 if y in (9, 12) else 2
            for x in range(8 - w + 1, 8 + w):
                t.set(x, y, "#9a6a3a" if (x + y) % 2 else "#6a4424")
    elif family == "Mahogany":
        t.sphere(8, 11.5, 1.8, 1.6, "#8a3a28")
        t.set(7, 11, "#c07050")
    else:  # fruit sapling: a little stake in fresh earth
        t.vline(8, 7, 12, "#8a5a32")
        t.set(8, 7, "#a8703f")
        plants.leaf(t, 8, 8, 2.6, 1.6, -40, "#7cc45e", vein=False)


def _young_conifer(t, base, top, height, half):
    rmp = ramp(base, 5)
    for dy in range(height):
        w = int(half * (dy + 1) / height + 0.5)
        for dx in range(-w, w + 1):
            lit = -dx / max(1, w)
            i = 3 if lit > 0.3 else 2 if lit > -0.3 else 1
            if dy == height - 1:
                i = max(0, i - 1)
            t.set(8 + dx, top + dy, rmp[i])
    for dy in range(2, height, 3):  # tier edges
        w = int(half * (dy + 1) / height + 0.5)
        t.set(8 - w, top + dy, rmp[0])
        t.set(8 + w, top + dy, rmp[0])


def _leaf_ball(t, cx, cy, r, base, seed):
    """A small round canopy made of a few lit clumps."""
    rng = random.Random(seed)
    rmp = ramp(base, 5)
    clumps = [(cx - r * 0.45, cy + r * 0.2, r * 0.62), (cx + r * 0.45, cy + r * 0.2, r * 0.62), (cx, cy - r * 0.3, r * 0.68)]
    for x, y, rr in sorted(clumps, key=lambda c: c[1]):
        t.ellipse(x, y, rr, rr * 0.9, rmp[1])
        t.ellipse(x - 0.5, y - 0.5, rr * 0.7, rr * 0.62, rmp[2])
        t.ellipse(x - rr * 0.35, y - rr * 0.35, rr * 0.35, rr * 0.3, rmp[3])
    for _ in range(int(r)):
        a = rng.uniform(3.6, 5.2)
        t.set(int(cx + math.cos(a) * r * 0.6), int(cy + math.sin(a) * r * 0.6), rmp[4])


def tree_stage(family, stage):
    """Tree_<family>_<stage>: 0 seed, 1 sprout, 2 sapling, 3 young tree."""
    t = Img(16, 16)
    leaf = FAMILY_LEAF[family]
    if stage == 0:
        _mound(t, 4)
        _seed_marker(t, family)
    elif stage == 1:
        _mound(t, 3)
        if family == "Pine":
            _young_conifer(t, leaf, 7, 6, 2)
            t.vline(8, 12, 13, BARK[2])
        else:
            plants.stem(t, 8, 13, 8, 8, BARK[2] if family == "Fruit" else "#5a8a3a")
            plants.leaf(t, 8, 9, 4, 2.4, -150, tone(leaf, 0.3), vein=False)
            plants.leaf(t, 8, 8, 4, 2.4, -30, tone(leaf, 0.3), vein=False)
    elif stage == 2:
        _mound(t, 3)
        t.vline(8, 7, 13, BARK[2])
        t.set(7, 13, BARK[1])
        if family == "Pine":
            _young_conifer(t, leaf, 2, 10, 4)
        else:
            _leaf_ball(t, 8, 6, 4.2, leaf, sum(map(ord, family)) % 97)
            if family == "Maple":
                t.set(6, 4, "#e08a3a")
                t.set(10, 6, "#e08a3a")
    else:  # young tree, fills the tile
        _bark_column(t, 7, 9, 9, 14)
        t.set(6, 14, BARK[2])
        t.set(10, 14, BARK[1])
        if family == "Pine":
            _young_conifer(t, leaf, 0, 12, 6)
        else:
            _leaf_ball(t, 8, 5.5, 6.2, leaf, sum(map(ord, family)) % 89)
            if family == "Maple":
                for x, y in ((4, 4), (11, 3), (9, 8)):
                    t.set(x, y, "#e08a3a")
            if family == "Fruit":
                for x, y in ((5, 6), (10, 4), (9, 8)):
                    t.set(x, y, "#f6f0e8")  # first blossom
    t.outline_colored(-1.0)
    ground_shadow(t, 8, 14.6, 5 if stage < 3 else 6, 1.3)
    return t


# ---------------------------------------------------------------- stump

def tree_stump():
    """A freshly felled trunk: roots, a short bark collar and a pale cut top
    with growth rings."""
    t = Img(16, 16)
    _bark_column(t, 4, 11, 6, 12)
    for x, y, c in [(2, 12, BARK[2]), (3, 12, BARK[2]), (12, 12, BARK[1]), (13, 12, BARK[1]),
                    (1, 13, BARK[1]), (2, 13, BARK[2]), (13, 13, BARK[1]), (14, 13, BARK[0]),
                    (4, 13, BARK[2]), (11, 13, BARK[1])]:
        t.set(x, y, c)
    t.ellipse(8, 6, 4.6, 2.3, "#e2b880")  # cut face
    for r, c in ((3.0, "#c89a5e"), (1.4, "#c89a5e")):
        for a in range(28):
            ang = a / 28 * math.tau
            t.set(int(8 + math.cos(ang) * r), int(6 + math.sin(ang) * r * 0.5), c)
    t.set(8, 6, "#a87840")
    t.hline(5, 10, 4, "#f0d0a0")  # lit rim
    t.outline_colored(-1.0)
    ground_shadow(t, 8, 14.6, 7, 1.4)
    return t


# ---------------------------------------------------------------- tapper

def tapper(ready):
    """A spout driven into the trunk and a small wooden bucket hanging from
    it. When full, amber brims over the lip and a drop catches the light."""
    t = Img(16, 16)
    t.hline(7, 9, 4, "#8a8a94")  # metal spout
    t.set(9, 5, "#6a6a74")
    t.set(7, 4, "#c8c8d0")
    # bucket
    for y in range(6, 12):
        w = 3 if y < 11 else 2
        for x in range(8 - w, 8 + w + 1):
            c = "#b07a42" if x < 7 else "#8a5a2e" if x > 9 else "#9a6a36"
            t.set(x, y, c)
    for y in (7, 10):  # iron hoops
        t.hline(5, 11, y, "#5a5a64")
        t.set(5, y, "#8a8a94")
    t.hline(5, 11, 6, "#6b4425")  # rim
    t.set(4, 5, "#6a6a74")  # handle
    t.set(12, 5, "#6a6a74")
    if ready:
        t.hline(6, 10, 6, "#e8a030")
        t.set(7, 6, "#ffe090")
        t.set(11, 7, "#e8a030")  # drip down the side
        t.set(11, 8, "#c87818")
        t.set(8, 5, "#ffd060")
    else:
        t.set(9, 6, "#e8a030")  # a drop forming at the spout
    t.outline_colored(-1.0)
    return t


# ---------------------------------------------------------------- artifact spot

def artifact_spot(frame):
    """A small patch of turned earth with three worms poking up and
    wiggling. Dark soil and pale pink worms so it reads at a glance."""
    t = Img(16, 16)
    rng = random.Random(4)
    for y in range(10, 15):
        for x in range(3, 14):
            dx, dy = (x + 0.5 - 8) / 5.0, (y + 0.5 - 12.5) / 2.3
            if dx * dx + dy * dy <= 1:
                t.set(x, y, "#5a3a20" if rng.random() < 0.55 else "#7a4e2c")
    for x, y in ((4, 11), (11, 13), (7, 14)):  # crumbs
        t.set(x, y, "#9a6a3c")
    worms = [(5, 12), (8, 11), (11, 12)]
    sway = [(-1, -1, 0), (0, 0, 0), (1, 1, 0)]
    for i, (x, y) in enumerate(worms):
        a, b, _ = sway[(frame + i) % 3]
        h = 4 if i == 1 else 3
        pts = [(x, y), (x, y - 1), (x + a, y - 2), (x + b + a, y - 3)][:h]
        for j, (px, py) in enumerate(pts):
            t.set(px, py, "#f2a8a8" if j < h - 1 else "#ffd0c8")
            t.set(px + 1, py, "#c46a72")  # shaded side
    t.outline_colored(-0.9)
    return t


# ---------------------------------------------------------------- berry bushes

def berry_bush(color, seed):
    t = bush()
    rng = random.Random(seed)
    hi = tone(color, 0.6)
    spots = [(4, 8), (7, 6), (10, 7), (12, 10), (5, 11), (9, 10), (8, 12), (11, 13), (3, 10)]
    rng.shuffle(spots)
    for x, y in spots[:7]:
        t.set(x, y, color)
        t.set(x + 1, y, tone(color, -0.4))
        t.set(x, y - 1, hi)
    return t


# ---------------------------------------------------------------- canopies

def mahogany_top():
    """A broad, flat-topped canopy in deep green over a red-brown trunk."""
    t = Img(48, 48)
    rng = random.Random(41)
    red_bark = ["#3a1a12", "#5a2a1c", "#7a3a26", "#9a5034"]
    for y in range(34, 48):
        for x in range(21, 27):
            t.set(x, y, red_bark[3] if x < 23 else red_bark[2] if x < 25 else red_bark[1])
    for y in range(28, 36):  # two big limbs into the crown
        t.set(21 - (y - 28) // 2, y, red_bark[2])
        t.set(27 + (y - 28) // 2, y, red_bark[1])
    clusters = [(11, 18, 8), (24, 14, 10), (37, 18, 8), (17, 24, 9), (31, 24, 9), (8, 28, 6),
                (40, 28, 6), (24, 27, 10), (15, 34, 6), (33, 34, 6), (24, 35, 7)]
    clusters = [(x + rng.uniform(-0.8, 0.8), y + rng.uniform(-0.8, 0.8), r) for x, y, r in clusters]
    features._clusters(t, clusters, FAMILY_LEAF["Mahogany"], 41)
    t.outline_colored(-1.1)
    return t


def _fruit(t, x, y, color, r, shape):
    hi = tone(color, 0.7)
    dark = tone(color, -0.5)
    rim = tone(color, -0.85)
    r += 0.3
    if shape != "pair":  # a dark rim so fruit stands out from the leaves
        t.ellipse(x, y + (0.6 if shape == "drop" else 0), r + 0.9, (r + 0.9) * (1.15 if shape == "drop" else 1), rim)
    if shape == "pair":
        t.vline(x + 1, y - 3, y - 1, "#6a4a2a")
        for ox in (-1, 2):
            t.sphere(x + ox, y + 0.5, r, r, color)
            t.set(x + ox - 1, y, hi)
        return
    if shape == "drop":
        t.sphere(x, y + 0.6, r, r * 1.15, color)
        t.set(x, y - 1, dark)
        t.set(x - 1, y, hi)
        return
    t.sphere(x, y, r, r, color)
    t.set(int(x - r * 0.4), int(y - r * 0.4), hi)
    t.set(int(x + r * 0.5), int(y + r * 0.5), dark)
    if shape == "crown":
        t.set(x, int(y - r) - 1, dark)
    else:
        t.set(x, int(y - r), "#6a4a2a")  # stem nub


# Fruit trees: each species has its own silhouette - a few rounded leaf
# puffs on visible branching limbs - its own leaf and bark colours, and its
# fruit drawn large so you can count how many are ready (1, 2 or 3).
#   leaf, bark (light, mid, dark), puffs (cx, cy, rx, ry), limbs, fruit spots
FRUIT_LOOK = {
    "Cherry": ("#7ea068", ("#8a5644", "#6a3e30", "#4a281e"),
               [(13, 21, 7, 5), (21, 12, 8, 6), (33, 13, 8, 6), (38, 23, 7, 5), (25, 21, 7, 5)],
               [(24, 33, 14, 22), (24, 33, 21, 14), (24, 31, 33, 15), (25, 32, 38, 24)],
               [(12, 28), (37, 30), (31, 21)]),
    "Apricot": ("#a8b850", ("#8a6040", "#6e4a30", "#4e3420"),
                [(12, 22, 7, 5), (20, 13, 8, 6), (32, 12, 8, 6), (37, 22, 7, 5), (24, 22, 7, 5)],
                [(24, 33, 12, 23), (24, 33, 20, 14), (24, 31, 32, 13), (25, 32, 37, 23)],
                [(11, 28), (33, 18), (37, 28)]),
    "Peach": ("#6a9c78", ("#8a5a44", "#6c4232", "#4c2c20"),
              [(11, 21, 7, 4), (19, 11, 7, 4), (32, 10, 7, 4), (37, 21, 7, 4)],
              [(24, 34, 11, 22), (24, 34, 19, 12), (24, 32, 32, 11), (25, 33, 37, 22)],
              [(12, 26), (31, 15), (37, 26)]),
    "Orange": ("#3e8c5c", ("#7c6448", "#5e4a34", "#3e3022"),
               [(24, 10, 9, 7), (14, 17, 8, 7), (34, 17, 8, 7), (11, 27, 7, 6), (37, 27, 7, 6),
                (19, 27, 8, 6), (30, 27, 8, 6), (24, 20, 9, 7)],
               [(24, 34, 18, 26), (24, 34, 30, 26)],
               [(12, 31), (33, 13), (35, 32)]),
    "Fig": ("#86a66a", ("#b4a892", "#968a76", "#6c6252"),
            [(10, 22, 6, 5), (18, 11, 7, 5), (31, 11, 7, 5), (39, 21, 6, 4)],
            [(24, 34, 10, 23), (24, 34, 18, 12), (24, 31, 31, 12), (25, 32, 39, 22), (17, 26, 9, 27)],
            [(9, 29), (19, 18), (39, 27)]),
    "Apple": ("#9cba50", ("#8a5e3c", "#6c462c", "#4c301e"),
              [(16, 13, 8, 6), (30, 12, 9, 6), (12, 22, 8, 6), (36, 22, 8, 6), (24, 23, 9, 6), (24, 15, 8, 6)],
              [(24, 34, 14, 25), (24, 34, 34, 25)],
              [(11, 27), (31, 17), (36, 28)]),
    "Pomegranate": ("#6e9c52", ("#8a5c40", "#6c442e", "#4c2e1e"),
                    [(12, 22, 6, 4), (18, 13, 6, 5), (28, 10, 6, 5), (36, 17, 6, 4), (25, 21, 6, 4)],
                    [(24, 34, 12, 23), (24, 34, 18, 14), (24, 32, 28, 11), (25, 32, 36, 18), (24, 30, 25, 22)],
                    [(11, 28), (28, 17), (37, 24)]),
    "Plum": ("#5a948a", ("#6c4c48", "#523836", "#382624"),
             [(17, 14, 7, 6), (29, 10, 8, 6), (36, 19, 7, 6), (13, 25, 6, 5), (26, 21, 8, 6)],
             [(24, 34, 14, 26), (24, 34, 17, 15), (24, 31, 29, 11), (25, 32, 36, 20)],
             [(12, 30), (33, 15), (37, 27)]),
}


def _limb(t, x0, y0, x1, y1, bark, width=2):
    """A branch, thick at the base and thinning toward the puff."""
    light, mid, dark = bark
    n = max(abs(x1 - x0), abs(y1 - y0), 1)
    for k in range(n + 1):
        x = round(x0 + (x1 - x0) * k / n)
        y = round(y0 + (y1 - y0) * k / n)
        w = width if k < n * 0.6 else 1
        t.set(x, y, mid)
        if w > 1:
            t.set(x + 1, y, dark)
            t.set(x - 1, y, light) if k < n * 0.3 else None


def _puff(t, cx, cy, rx, ry, rmp, rng):
    """A rounded leaf clump: dark underside, mid body, lit top-left, and a few
    leaf-curl marks."""
    t.ellipse(cx, cy, rx, ry, rmp[0])
    t.ellipse(cx - 0.4, cy - 0.6, rx - 0.8, ry - 0.9, rmp[1])
    t.ellipse(cx - rx * 0.2, cy - ry * 0.28, rx * 0.72, ry * 0.62, rmp[2])
    t.ellipse(cx - rx * 0.35, cy - ry * 0.45, rx * 0.36, ry * 0.3, rmp[3])
    for _ in range(max(2, int(rx * ry / 12))):  # leaf curls
        x = int(cx + rng.uniform(-rx, rx) * 0.6)
        y = int(cy + rng.uniform(-ry, ry) * 0.5)
        if t.get(x, y) and t.get(x + 1, y):
            t.set(x, y, rmp[1])
            t.set(x + 1, y - 1, rmp[1])
    t.set(int(cx - rx * 0.45), int(cy - ry * 0.6), rmp[4])


def _big_fruit(t, kind, x, y):
    color, _, shape = FRUIT[kind]
    rim = tone(color, -0.8)
    hi = tone(color, 0.65)
    dark = tone(color, -0.35)
    if shape == "pair":  # two cherries on joined stems
        for ox in (-2, 2):
            t.set(x + ox // 2, y - 3, "#5a3a22")
            t.set(x + ox // 2 * 2 // 2, y - 2, "#5a3a22")
        t.set(x, y - 4, "#5a3a22")
        for ox in (-2, 2):
            t.ellipse(x + ox, y + 0.5, 2.6, 2.6, rim)
            t.ellipse(x + ox, y + 0.5, 1.8, 1.8, color)
            t.set(x + ox - 1, y, hi)
        return
    if shape == "drop":  # figs and the like: long, narrow at the stem
        t.ellipse(x, y + 0.5, 2.6, 3.8, rim)
        t.ellipse(x, y + 0.5, 1.8, 3.0, color)
        t.vline(x + 1, y, y + 3, dark)
        t.set(x - 1, y - 1, hi)
        t.set(x, y - 3, "#5a6a32")
        return
    rx, ry = (2.5, 3.2) if kind == "Plum" else (3.0, 3.0)
    t.ellipse(x, y, rx + 0.9, ry + 0.9, rim)
    t.ellipse(x, y, rx, ry, color)
    t.ellipse(x + 0.6, y + 0.7, rx * 0.6, ry * 0.6, dark)
    t.ellipse(x - 0.3, y - 0.2, rx * 0.55, ry * 0.55, color)
    t.set(x - 1, y - 1, hi)
    t.set(x - 2, y, hi)
    if shape == "crown":  # pomegranate's frilled calyx at the bottom
        for dx in (-1, 0, 1):
            t.set(x + dx, y + 4, rim)
        t.set(x - 1, y + 5, rim)
        t.set(x + 1, y + 5, rim)
    elif kind == "Apple":
        t.vline(x, y - 4, y - 3, "#5a3a22")
        t.set(x + 1, y - 4, "#6a9c3a")
    elif kind == "Peach":
        t.vline(x + 1, y - 2, y + 2, dark)  # the cleft
    else:
        t.set(x, y - 4, "#5a6a32")


def fruit_top(kind, n):
    """Fruit-tree canopy, 48x48, carrying n fruit (0..3)."""
    t = Img(48, 48)
    rng = random.Random(len(kind) * 7 + ord(kind[0]))
    leaf, bark, puffs, limbs, spots = FRUIT_LOOK[kind]
    d = 7  # crowns sit low so the trunk stays short
    puffs = [(x, y + d, rx, ry) for x, y, rx, ry in puffs]
    limbs = [(a, b + d, c, e + d) for a, b, c, e in limbs]
    spots = [(x, y + d) for x, y in spots]
    rmp = ramp(leaf, 5)
    light, mid, dark = bark
    for y in range(33 + d, 48):  # trunk
        for x in range(22, 26):
            t.set(x, y, light if x < 23 else mid if x < 25 else dark)
    for x0, y0, x1, y1 in limbs:
        _limb(t, x0, y0, x1, y1, bark)
    for cx, cy, rx, ry in sorted(puffs, key=lambda p: p[1]):
        _puff(t, cx, cy, rx, ry, rmp, rng)
    t.outline_colored(-1.1)
    for x, y in spots[:n]:
        _big_fruit(t, kind, x, y)
    return t


# ---------------------------------------------------------------- new wild species

def birch_top():
    """Silver birch: a tall, airy crown of small yellow-green clumps over a
    white trunk with dark marks."""
    t = Img(48, 48)
    rng = random.Random(77)
    white = ("#f2efe2", "#d6d2c2", "#a8a496")
    for y in range(26, 48):
        for x in range(22, 26):
            f = (x - 22) / 3
            t.set(x, y, white[0] if f < 0.3 else white[1] if f < 0.7 else white[2])
    for y, x0 in [(29, 22), (33, 24), (37, 22), (41, 23), (45, 24)]:
        t.set(x0, y, "#3a3632")
        t.set(x0 + 1, y, "#3a3632")
    for i in range(7):  # slender branches
        t.set(21 - i // 2, 26 - i, "#8a8478")
        t.set(26 + i // 2, 24 - i, "#6a665c")
    clusters = [(24, 6, 6), (17, 10, 6), (31, 10, 6), (24, 13, 7), (13, 17, 6), (35, 17, 6),
                (20, 19, 7), (29, 19, 7), (16, 25, 6), (32, 25, 6), (24, 25, 7), (24, 31, 5)]
    clusters = [(x + rng.uniform(-1, 1), y + rng.uniform(-0.8, 0.8), r) for x, y, r in clusters]
    features._clusters(t, clusters, "#8cbc4a", 77)
    for _ in range(14):  # gaps of sky through the airy crown
        x, y = rng.randint(12, 36), rng.randint(6, 28)
        if t.get(x, y):
            t.set(x, y, None)
    t.outline_colored(-1.1)
    return t


def willow_top():
    """River willow: a soft dome with long curtains of leaves hanging down."""
    t = Img(48, 48)
    rng = random.Random(55)
    rmp = ramp("#6c9e48", 5)
    for y in range(30, 48):
        for x in range(21, 27):
            t.set(x, y, BARK[3] if x < 23 else BARK[2] if x < 25 else BARK[1])
    # back curtain (darker), then the dome, then the front curtain
    for x in range(5, 44, 2):
        top = 14 + int(abs(x - 24) * 0.25)
        end = 34 + rng.randint(-3, 5) - int(abs(x - 24) * 0.1)
        for y in range(top, end):
            t.set(x, y, rmp[1] if (y + x) % 5 else rmp[0])
    clusters = [(24, 9, 10), (13, 14, 9), (35, 14, 9), (24, 17, 11), (8, 21, 7), (40, 21, 7)]
    features._clusters(t, clusters, "#6c9e48", 55)
    for x in range(4, 45, 2):
        if 21 <= x <= 26 and x % 4:
            continue  # let the trunk show through the middle
        top = 18 + int(abs(x - 24) * 0.3)
        end = 38 + rng.randint(-4, 5) - int(abs(x - 24) * 0.15)
        for y in range(top, end):
            c = rmp[3] if (y - top) % 4 == 0 else rmp[2]
            t.set(x, y, c)
            if (y - top) % 4 == 2:
                t.set(x + 1, y, rmp[4])
        t.set(x, end, rmp[1])
    t.outline_colored(-1.1)
    return t


def blossom_top():
    """Blossom maple: a maple crown covered in pink flowers."""
    t = Img(48, 48)
    rng = random.Random(91)
    for y in range(36, 48):
        for x in range(21, 27):
            t.set(x, y, "#8a5a50" if x < 23 else "#6a4038" if x < 25 else "#4a2c28")  # matches TreeTrunk_Blossom
    clusters = [(24, 10, 10), (13, 16, 10), (35, 16, 10), (24, 21, 12), (9, 27, 9), (39, 27, 9),
                (17, 32, 11), (31, 32, 11), (24, 38, 9), (24, 28, 12)]
    clusters = [(x + rng.uniform(-1, 1), y + rng.uniform(-1, 1), r) for x, y, r in clusters]
    features._clusters(t, clusters, "#e08aa6", 91)
    for _ in range(40):  # open flowers and a few green leaves showing through
        x, y = rng.randint(4, 44), rng.randint(2, 40)
        if t.get(x, y):
            if rng.random() < 0.75:
                t.set(x, y, "#fff0f2")
                if t.get(x + 1, y):
                    t.set(x + 1, y, "#f8c8d4")
            else:
                t.set(x, y, "#6a9a48")
    t.outline_colored(-1.1)
    return t


def cedar_top():
    """Wind cedar: dark, layered shelves of needles swept to one side, each
    shelf fed by a visible limb, over a red-brown trunk. 48x64 like the pine."""
    t = Img(48, 64)
    rng = random.Random(63)
    rmp = ramp("#2c6a5c", 5)
    red = ("#a8644a", "#84482f", "#5c301e")
    for y in range(8, 64):
        for x in range(22, 26):
            f = (x - 22) / 3
            t.set(x, y, red[0] if f < 0.3 else red[1] if f < 0.7 else red[2])
    shelves = [(26, 8, 8, 5), (20, 15, 13, 6), (29, 23, 15, 6), (19, 31, 17, 6), (28, 40, 18, 7), (23, 49, 19, 6)]
    for cx, cy, rw, rh in shelves:  # limb from the trunk out under the shelf
        side = 1 if cx > 24 else -1
        for i in range(abs(cx - 24) + rw // 2):
            t.set(24 + side * i, cy + rh - 2 - i // 6, red[1])
    for cx, cy, rw, rh in shelves:
        for y in range(cy - rh, cy + rh + 1):
            for x in range(cx - rw, cx + rw + 1):
                dx, dy = (x + 0.5 - cx) / rw, (y + 0.5 - cy) / rh
                # flat top, ragged drooping underside
                if dy < 0 and dx * dx + (dy * 1.4) ** 2 > 1:
                    continue
                if dy >= 0 and dx * dx + dy * dy > 1 - rng.uniform(0, 0.25):
                    continue
                lit = -dx * 0.6 - dy * 0.9 + rng.uniform(-0.45, 0.45)
                c = rmp[0] if dy > 0.5 else rmp[1] if lit < -0.2 else rmp[2] if lit < 0.35 else rmp[3] if lit < 0.8 else rmp[4]
                t.set(x, y, c)
        for x in range(cx - rw + 1, cx + rw, 2):  # needle fringe hanging off the shelf
            if t.get(x, cy + rh - 1):
                t.set(x, cy + rh, rmp[0] if x % 4 else rmp[1])
    t.outline_colored(-1.1)
    return t


# ---------------------------------------------------------------- trunk tiles

def trunk_tile(bark, marks=None, roots=None, x0=6, x1=9):
    """A 16x16 trunk tile in a species' own bark (light, mid, dark). Its
    columns line up exactly with the trunk drawn at the bottom of the canopy
    (canopy x 22..25 -> tile x 6..9) so the tree reads as one piece."""
    light, mid, dark = bark
    roots = roots or mid
    t = Img(16, 16)
    for y in range(0, 13):
        for x in range(x0, x1 + 1):
            f = (x - x0) / max(1, x1 - x0)
            t.set(x, y, light if f < 0.3 else mid if f < 0.7 else dark)
    for x, y, c in [(x0 - 1, 11, light), (x0 - 2, 12, roots), (x0 - 1, 12, light), (x1 + 1, 11, dark),
                    (x1 + 1, 12, dark), (x1 + 2, 12, dark), (x0 - 3, 13, dark), (x0 - 2, 13, roots),
                    (x0, 13, roots), (x1, 13, dark), (x1 + 2, 13, dark), (x1 + 3, 13, dark)]:
        t.set(x, y, c)
    for x, y in marks or []:
        t.set(x, y, "#3a3632")
        t.set(x + 1, y, "#3a3632")
    t.outline_colored(-1.0)
    ground_shadow(t, 8, 14.5, 7, 1.8)
    return t


TRUNKS = {
    "TreeTrunk_Birch": (("#f2efe2", "#d6d2c2", "#a8a496"), [(6, 2), (8, 5), (6, 8), (7, 11)], "#c8c4b4"),
    "TreeTrunk_Cedar": (("#a8644a", "#84482f", "#5c301e"), None, None),
    "TreeTrunk_Pine": ((BARK[3], BARK[2], BARK[1]), None, None),
    "TreeTrunk_Blossom": (("#8a5a50", "#6a4038", "#4a2c28"), None, None),
    "TreeTrunk_Mahogany": (("#9a5034", "#7a3a26", "#5a2a1c"), None, None),
}
for _kind, _look in FRUIT_LOOK.items():
    TRUNKS["TreeTrunk_" + _kind] = (_look[1], None, None)


def all_trees():
    """Yields (spriteId, [images], kind) for the build."""
    for fam in FAMILY_LEAF:
        for stage in range(4):
            yield f"Tree_{fam}_{stage}", [tree_stage(fam, stage)], "still"
    yield "TreeStump", [tree_stump()], "still"
    yield "Tapper", [tapper(False)], "still"
    yield "TapperReady", [tapper(True)], "still"
    yield "ArtifactSpot", [artifact_spot(f) for f in range(3)], "frames"
    yield "Bush_Salmonberry", [berry_bush("#ff8a5a", 3)], "still"
    yield "Bush_Blackberry", [berry_bush("#3a2050", 5)], "still"
    m = mahogany_top()
    yield "MahoganyTop", [m, features.sway(m, 16)], "frames"
    for name, img in (("BirchTop", birch_top()), ("WillowTop", willow_top()), ("BlossomTop", blossom_top())):
        yield name, [img, features.sway(img, 16)], "frames"
    c = cedar_top()
    yield "CedarTop", [c, features.sway(c, 14)], "frames"
    for name, (bark, marks, roots) in TRUNKS.items():
        wide = name in ("TreeTrunk_Blossom", "TreeTrunk_Mahogany")  # those canopies draw a 6-wide trunk
        yield name, [trunk_tile(bark, marks, roots, *((5, 10) if wide else (6, 9)))], "still"
    for kind in FRUIT:
        for n in range(4):
            img = fruit_top(kind, n)
            name = f"FruitTop_{kind}" + (f"_{n}" if n else "")
            yield name, [img, features.sway(img, 16)], "frames"
