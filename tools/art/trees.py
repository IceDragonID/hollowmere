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
    "Fig": ("#6a3a6a", 1.8, "drop"),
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


def fruit_top(kind, n):
    """Fruit-tree canopy: rounder and lighter than an oak, pale bark, with
    3*n fruit hanging on its lit side."""
    t = Img(48, 48)
    rng = random.Random(len(kind) * 7)
    for y in range(34, 48):
        for x in range(22, 26):
            t.set(x, y, "#c09468" if x < 23 else "#a07448" if x < 25 else "#7a5434")
    clusters = [(24, 11, 10), (13, 17, 9), (35, 17, 9), (24, 22, 12), (11, 27, 8), (37, 27, 8),
                (18, 32, 9), (30, 32, 9), (24, 30, 11)]
    clusters = [(x + rng.uniform(-0.8, 0.8), y + rng.uniform(-0.8, 0.8), r) for x, y, r in clusters]
    features._clusters(t, clusters, FAMILY_LEAF["Fruit"], len(kind) * 13)
    color, r, shape = FRUIT[kind]
    for x, y in FRUIT_SPOTS[: 3 * n]:
        _fruit(t, x, y, color, r, shape)
    t.outline_colored(-1.1)
    return t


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
    for kind in FRUIT:
        for n in range(4):
            img = fruit_top(kind, n)
            name = f"FruitTop_{kind}" + (f"_{n}" if n else "")
            yield name, [img, features.sway(img, 16)], "frames"
