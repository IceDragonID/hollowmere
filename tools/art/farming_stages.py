"""Crop growth-stage drawers (stage 0 seeds .. 4 ready to harvest), built
with the plants toolkit: shaped leaves with a vein and a lit side, soil
mounds, and small realistic fruit. One drawer per growth habit."""
import math

from pixel import Img, ramp, tone
import item_art
import plants


def seeds():
    t = Img(16, 16)
    plants.mound(t, 8, 14, 5)
    for x, y in ((6, 12), (10, 12), (8, 13)):  # planting holes
        t.set(x, y, "#3a2414")
    t.set(7, 11, "#f0e0b0")  # a couple of seeds showing
    t.set(10, 11, "#f0e0b0")
    return t


def sprout(h=16):
    t = Img(16, h)
    b = h - 2
    plants.mound(t, 8, b, 4)
    plants.stem(t, 8, b - 2, 8, b - 5)
    plants.leaf(t, 8, b - 5, 4, 2.6, -150, "#7cc45e", vein=False)
    plants.leaf(t, 8, b - 5, 4, 2.6, -30, "#7cc45e", vein=False)
    return t


def rosette(t, cx, base, n, length, width, spread=110, color=plants.LEAF):
    """Leaves fanning out from one point (root crops, greens)."""
    for i in range(n):
        a = -90 + (i - (n - 1) / 2) / max(1, n - 1) * spread
        plants.leaf(t, cx, base, length, width, a, color)


def root_stage(cid, stage, main, accent):
    if stage == 0:
        return seeds()
    if stage == 1:
        return sprout()
    t = Img(16, 16)
    plants.mound(t, 8, 15, 5)
    if stage == 4:  # the root's shoulders poking out of the soil
        t.sphere(8, 13, 4.2, 2.8, main)
        t.set(6, 12, tone(main, 0.8))
        t.set(7, 11, tone(main, 0.6))
    if stage == 2:
        rosette(t, 8, 12, 3, 6, 3.2, 120)
    else:
        rosette(t, 8, 12, 5, 9, 3.8, 140)
    return t


def head(main):
    t = Img(16, 16)
    rosette(t, 8, 13, 6, 7, 4.2, 170)
    t.sphere(8, 9, 4, 3.4, main)
    return t


def leafy_stage(cid, stage, main, accent):
    if stage == 0:
        return seeds()
    if stage == 1:
        return sprout()
    if stage == 4:
        return item_art.DRAW[cid]() if cid in item_art.DRAW else head(main)
    t = Img(16, 16)
    plants.mound(t, 8, 15, 5)
    if stage == 2:
        rosette(t, 8, 13, 4, 5, 3.4, 150)
    else:
        rosette(t, 8, 13, 6, 7, 4.2, 170)
        rosette(t, 8, 12, 3, 4, 3, 90, "#7cc45e")  # paler heart of new leaves
    return t


def flower_stage(cid, stage, main, accent):
    if stage == 0:
        return seeds()
    if stage == 1:
        return sprout()
    if stage == 4:
        return item_art.DRAW[cid]()
    t = Img(16, 16)
    plants.mound(t, 8, 15, 4)
    top = 9 if stage == 2 else 5
    plants.stem(t, 8, 13, 8, top)
    plants.leaf(t, 8, 13, 6, 2.8, -125)
    plants.leaf(t, 8, 12, 6, 2.8, -55)
    if stage == 3:  # closed bud with a hint of petal color
        plants.leaf(t, 8, top + 1, 4, 3, -90, "#6fb04a", vein=False)
        t.set(8, top - 2, main)
        t.set(7, top - 1, tone(main, -0.3))
    return t


FRUIT_SPOTS = [(5, 7), (11, 6), (8, 10), (4, 11), (12, 11)]


def fruit(t, cid, x, y, main):
    if cid == "Strawberry":
        plants.strawberry(t, x, y - 1)
    elif cid == "Tomato":
        plants.tomato(t, x, y, 2.2, main)
    elif cid in ("HotPepper", "Eggplant"):
        plants.hanging_pod(t, x, y - 2, 5 if cid == "Eggplant" else 4, main, 1.6 if cid == "Eggplant" else 1.1)
    elif cid == "Sweetleaf":
        plants.leaf(t, x, y + 1, 4, 2.6, -70, "#a8e080", vein=False)
    else:
        for dx, dy in ((0, 0), (1.6, 0.8), (-0.4, 1.8)):  # small clusters of berries
            plants.berry(t, x + dx, y + dy, 1.2, main)


def bush_stage(cid, stage, main, accent):
    if stage == 0:
        return seeds()
    if stage == 1:
        return sprout()
    t = Img(16, 16)
    plants.mound(t, 8, 15, 5)
    leaf_c = "#6fbf5a" if cid == "Sweetleaf" else plants.LEAF
    if stage == 2:
        plants.stem(t, 8, 13, 8, 9)
        for a in (-150, -110, -70, -30):
            plants.leaf(t, 8, 10, 5, 3, a, leaf_c)
        return t
    plants.stem(t, 8, 13, 8, 8)
    # a rounded bush: leaves spread wide from several points on the stem
    for (bx, by), a in zip([(7, 13), (9, 13), (6, 11), (10, 11), (7, 9), (9, 9), (8, 8)], [-165, -15, -140, -40, -115, -65, -90]):
        plants.leaf(t, bx, by, 5.5, 4, a, leaf_c)
    if stage == 3:
        for x, y in ((5, 7), (11, 6), (9, 10)):  # white blossoms before the fruit
            t.set(x, y, "#fbf6ee")
            t.set(x, y - 1, "#fff6c0")
    if stage == 4:
        n = 5 if cid in ("Blueberry", "Cranberry", "Frostberry", "CoffeeBean") else 3
        for x, y in FRUIT_SPOTS[:n]:
            fruit(t, cid, x, y, main)
    return t


def vine_stage(cid, stage, main, accent):
    if stage == 0:
        return seeds()
    if stage == 1:
        return sprout()
    t = Img(16, 16)
    reach = 5 if stage == 2 else 7
    for sgn in (-1, 1):  # runners creeping along the ground
        for i in range(reach):
            t.set(8 + sgn * i, 13 + (1 if i % 3 == 1 else 0), plants.STEM)
        plants.leaf(t, 8 + sgn * (reach - 1), 13, 4, 3.4, -90 + sgn * 40)
    plants.leaf(t, 8, 13, 6, 4.4, -90)
    plants.leaf(t, 7, 12, 5, 3.6, -130)
    if stage == 3:
        for x, y in ((4, 11), (12, 12)):  # yellow blossoms
            t.set(x, y, "#ffd24a")
            t.set(x + 1, y, "#ffe890")
    if stage == 4:
        t.paste(item_art.DRAW[cid](), 0, 2)
    return t


def tall_stage(cid, stage, main, accent):
    t = Img(16, 32)
    if stage == 0:
        t.paste(seeds(), 0, 16)
        return t
    if stage == 1:
        t.paste(sprout(), 0, 16)
        return t
    h = {2: 12, 3: 22, 4: 26}[stage]
    base = 30
    plants.mound(t, 8, 31, 4)
    if cid == "Rhubarb":
        stalk = "#d8405a" if stage == 4 else "#9ac070"
        for x0, lean in ((6, -2), (8, 0), (10, 2)):
            plants.stem(t, x0, base, x0 + lean, base - h // 2, stalk)
            plants.stem(t, x0 + 1, base, x0 + 1 + lean, base - h // 2, tone(stalk, -0.3))
        plants.leaf(t, 8, base - h // 2, 8, 7, -90, "#5aa648")
        plants.leaf(t, 7, base - h // 2 + 1, 6, 5, -150, "#4a9a3e")
        return t
    dry = cid == "Wheat" and stage == 4
    stalk = "#d8b050" if dry else plants.STEM
    xs = (6, 8, 10) if cid == "Wheat" else (8,)
    for x0 in xs:
        lean = (x0 - 8) // 2
        plants.stem(t, x0, base, x0 + lean, base - h, stalk)
    for i, y in enumerate(range(base - 3, base - h + 2, -4)):  # long blade leaves
        side = -1 if i % 2 else 1
        plants.leaf(t, 8, y, 7, 2.6, -90 + side * 55, "#d8b050" if dry else plants.LEAF, vein=not dry)
    top = base - h
    if stage == 4:
        if cid == "Corn":
            for y, side in ((base - 11, 1), (base - 17, -1)):
                plants.leaf(t, 8 + side, y + 3, 5, 3.4, -90 + side * 20, "#8ac058", vein=False)  # husk
                t.sphere(8 + side * 2.2, y, 1.4, 2.6, main)  # cob peeking out
                t.set(8 + side * 2, y - 3, "#e8d080")  # silk
            plants.stem(t, 8, top, 8, top - 3, "#e8d080")  # tassel
            t.set(7, top - 2, "#e8d080")
            t.set(9, top - 2, "#e8d080")
        elif cid == "Wheat":
            for x0 in xs:
                lean = (x0 - 8) // 2
                for k in range(4):  # grain heads
                    t.set(x0 + lean - 1, top + k, main)
                    t.set(x0 + lean, top + k, tone(main, 0.4))
                    t.set(x0 + lean + 1, top + k + 1, tone(main, -0.3))
        elif cid == "Amaranth":
            for k in range(7):
                t.sphere(8 + math.sin(k / 2) * 2, top + k, 2.2 - k * 0.12, 1.4, main)
        elif cid == "Sunflower":
            for a in range(12):
                plants.leaf(t, 8, top + 3, 4.5, 2.4, a * 30, "#ffc820", vein=False)
            t.sphere(8, top + 3, 2.6, 2.6, "#6a3a1a")
            t.set(7, top + 2, "#8a5a2a")
    elif stage == 3 and cid in ("Corn", "Sunflower"):
        plants.leaf(t, 8, top + 3, 4, 3, -90, "#8ac058", vein=False)  # bud
    return t


def trellis_frame(t):
    wood = ramp("#b07a48", 5)
    for x in (2, 12):  # posts with caps
        t.rect(x, 3, 2, 29, wood[2])
        t.vline(x, 3, 31, wood[3])
        t.rect(x - 1, 2, 4, 2, wood[1])
    for y in (9, 17, 25):  # rails
        t.hline(2, 13, y, wood[3])
        t.hline(2, 13, y + 1, wood[1])


def trellis_stage(cid, stage, main, accent):
    t = Img(16, 32)
    trellis_frame(t)
    plants.mound(t, 8, 31, 4)
    if stage == 0:
        t.paste(seeds(), 0, 16)
        return t
    if stage == 1:
        t.paste(sprout(), 0, 16)
        return t
    top = {2: 20, 3: 7, 4: 5}[stage]
    for y in range(29, top, -1):  # vine winding up the trellis
        x = 8 + round(math.sin(y / 3) * 3)
        t.set(x, y, "#4a8a32")
        if y % 4 == 0:
            plants.leaf(t, x, y, 4, 3.2, -90 + (50 if (y // 4) % 2 else -50))
    if stage == 4:
        for x, y in [(5, 12), (10, 16), (6, 21), (11, 9)]:
            if cid == "Grape":
                for dx, dy in ((0, 0), (-1, 1), (1, 1), (0, 2), (-0.5, 3)):
                    plants.berry(t, x + dx * 1.3, y + dy * 1.2, 0.9, main)
            elif cid == "Hops":
                t.sphere(x, y, 1.6, 2.4, main)
                t.hline(x - 1, x + 1, y, tone(main, -0.3))
            else:  # bean pods: paler than the leaves so they stand out
                plants.hanging_pod(t, x, y, 6, "#b8e08a", 1.0)
                t.set(x, y + 2, "#e8f8c8")
    return t


# Wild seeds (Phase 7): a scruffy clump of mixed leaves that ends up full of
# the season's little wildflowers.
WILD_BLOOMS = {
    "WildSpring": ("#f6d84a", "#f08ab4"),
    "WildSummer": ("#e05028", "#e090d8"),
    "WildFall": ("#d8803a", "#b07a40"),
    "WildWinter": ("#e8f0ff", "#a070e0"),
}


def wild_stage(cid, stage, main, accent):
    if stage == 0:
        return seeds()
    if stage == 1:
        return sprout()
    t = Img(16, 16)
    plants.mound(t, 8, 14, 5)
    n = 3 + stage
    for i in range(n):  # leaves fanning out, mixed shapes
        ang = -150 + i * (120 / max(1, n - 1))
        length = 3.5 + stage * 0.9 + (i % 2)
        plants.leaf(t, 8, 12, length, 2.0 if i % 2 else 2.6, ang, "#6aa84a" if i % 2 else "#4f9e3a", vein=stage > 2)
    if stage >= 3:
        a, b = WILD_BLOOMS.get(cid, ("#f6d84a", "#f08ab4"))
        spots = [(5, 5), (11, 4), (8, 3), (3, 8), (13, 8)]
        for j, (x, y) in enumerate(spots[: 2 if stage == 3 else 5]):
            c = a if j % 2 == 0 else b
            if stage == 3:  # buds
                t.set(x, y, tone(c, -0.3))
            else:
                for dx, dy in ((0, -1), (-1, 0), (1, 0), (0, 1)):
                    t.set(x + dx, y + dy, c)
                t.set(x, y, "#fff2b0")
    return t


DRAWERS = {"root": root_stage, "leafy": leafy_stage, "flower": flower_stage, "bush": bush_stage,
           "vine": vine_stage, "tall": tall_stage, "trellis": trellis_stage, "wild": wild_stage}
