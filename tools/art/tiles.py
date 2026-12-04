"""16x16 ground, decor and object sprites. Each function returns an Img.
Ground tiles are full and tile seamlessly; decor/objects are transparent.

Palettes are hue-shifted ramps (see pixel.ramp): shadows lean cool,
highlights lean warm. Index meaning for the 4-tone lists kept for other
modules: [0] dark, [1] base, [2] light, [3] highlight."""
import random

from pixel import Img, ramp, shade, tone


def _four(base):
    r = ramp(base, 5)
    return [r[1], r[2], r[3], r[4]], r[0]


GRASS, GRASS_DEEP = _four("#5aab3e")
GRASS_DARK, GRASS_DARK_DEEP = _four("#4a953a")
DIRT, DIRT_DEEP = _four("#a8693a")
PATH, PATH_DEEP = _four("#dba660")
SAND, SAND_DEEP = _four("#eed39a")
WATER, WATER_DEEP = _four("#3f8ed8")
DEEP, DEEP_DEEP = _four("#2c64b2")
WOOD, WOOD_DEEP = _four("#b07440")
STONE, STONE_DEEP = _four("#9a98a8")
BARK, BARK_DEEP = _four("#7a4a2a")
BARK = [BARK_DEEP] + BARK[:3]  # old indexing: [0] darkest .. [3] light
LEAF_R = ramp("#4f9e3a", 5)
LEAF = [tone(LEAF_R[0], -0.6)] + LEAF_R[:4]  # [0] outline-dark .. [4] light


def speckle(img, rng, colors_counts):
    for color, n in colors_counts:
        for _ in range(n):
            img.set(rng.randrange(16), rng.randrange(16), color)


def _blade(t, x, y, pal, deep, tall=False):
    """A tiny grass blade: dark root, mid stem, light tip."""
    t.set(x, y, deep)
    t.set(x, y - 1, pal[0])
    if tall:
        t.set(x, y - 2, pal[2])
        t.set(x - 1 if (x + y) % 2 else x + 1, y - 3, pal[3])
    else:
        t.set(x, y - 2, pal[2])


def grass(seed, pal=None, deep=None):
    pal = pal or GRASS
    deep = deep or GRASS_DEEP
    rng = random.Random(seed)
    t = Img(16, 16)
    t.rect(0, 0, 16, 16, pal[1])
    # one soft variation patch (sparse dither)
    cx, cy = rng.randrange(16), rng.randrange(16)
    for y in range(cy - 2, cy + 3):
        for x in range(cx - 3, cx + 4):
            if (x + 2 * y) % 4 == 0:
                t.set(x % 16, y % 16, pal[2] if seed % 2 else shade(pal[1], 0.95))
    # blade strokes
    for _ in range(7):
        x, y = rng.randrange(1, 15), rng.randrange(3, 16)
        _blade(t, x, y, pal, deep, tall=rng.random() < 0.35)
    for _ in range(4):
        t.set(rng.randrange(16), rng.randrange(16), pal[3])
    return t


def dirt(seed, pal=None):
    pal = pal or DIRT
    rng = random.Random(seed)
    t = Img(16, 16)
    t.rect(0, 0, 16, 16, pal[1])
    speckle(t, rng, [(pal[2], 8), (pal[0], 6)])
    for _ in range(3):  # pebbles with light and shadow
        x, y = rng.randrange(1, 14), rng.randrange(1, 14)
        t.set(x, y, STONE[2])
        t.set(x + 1, y, STONE[1])
        t.set(x, y + 1, STONE[0])
        t.set(x + 1, y + 1, DIRT_DEEP)
    if seed % 3 == 0:  # a hairline crack
        x, y = rng.randrange(2, 12), rng.randrange(3, 13)
        for i in range(4):
            t.set(x + i, y + (i % 2), pal[0])
    return t


def path(seed):
    rng = random.Random(seed + 40)
    t = Img(16, 16)
    t.rect(0, 0, 16, 16, PATH[1])
    for _ in range(14):
        x, y = rng.randrange(16), rng.randrange(16)
        if (x + y) % 2 == 0:
            t.set(x, y, PATH[2])
    speckle(t, rng, [(PATH[0], 7), (PATH[3], 3)])
    for _ in range(2):  # embedded little stones
        x, y = rng.randrange(1, 14), rng.randrange(1, 15)
        t.hline(x, x + 1, y, STONE[2])
        t.set(x, y - 1, STONE[3])
        t.hline(x, x + 1, y + 1, PATH_DEEP)
    return t


def sand(seed):
    """Soft dry sand: fine grain, a few darker and lighter flecks, and on one
    variant a faint wind ripple. Calm enough to tile over a whole beach."""
    rng = random.Random(seed + 7)
    t = Img(16, 16)
    t.rect(0, 0, 16, 16, SAND[1])
    speckle(t, rng, [(SAND[2], 6), (SAND[0], 2), (SAND[3], 2)])
    if seed == 1:  # one gentle ripple, light over shadow
        y0 = rng.randrange(5, 11)
        for x in range(3, 12):
            y = y0 + (1 if 5 <= x <= 8 else 0)
            t.set(x, y, tone(SAND[1], -0.18))
            t.set(x, y - 1, tone(SAND[1], 0.18))
    return t


def water(seed, pal=WATER):
    return water_frames(seed, pal)[0]


def water_frames(seed, pal=WATER, n=3):
    """Animated water: darker wave troughs and light crests that drift."""
    rng = random.Random(seed)
    base = Img(16, 16)
    base.rect(0, 0, 16, 16, pal[1])
    for _ in range(10):
        x, y = rng.randrange(16), rng.randrange(16)
        if (x + y) % 2 == 0:
            base.set(x, y, shade(pal[1], 0.93))
    waves = [(rng.randrange(16), rng.randrange(1, 15), rng.randrange(3, 6)) for _ in range(3)]
    frames = []
    for k in range(n):
        t = Img(16, 16)
        for y in range(16):
            t.px[y] = list(base.px[y])
        for i, (x, y, ln) in enumerate(waves):
            xx = x + k * 2 + i
            for dx in range(ln):
                t.set((xx + dx) % 16, y, pal[0])  # trough
                t.set((xx + dx) % 16, y - 1, pal[2])  # crest
            t.set((xx + ln // 2) % 16, y - 1, pal[3])
        frames.append(t)
    return frames


def cobble(seed):
    rng = random.Random(seed + 3)
    t = Img(16, 16)
    t.rect(0, 0, 16, 16, STONE_DEEP)  # mortar
    rows = [(0, 5), (5, 6), (11, 5)]
    for i, (y0, h) in enumerate(rows):
        off = (i * 5 + seed * 3) % 8
        for sx in range(-8, 16, 8):
            x0 = sx + off
            col = rng.choice([STONE[1], STONE[1], STONE[2], shade(STONE[1], 0.96)])
            for yy in range(y0, y0 + h - 1):
                for xx in range(x0, x0 + 7):
                    corner = (xx in (x0, x0 + 6)) and (yy in (y0, y0 + h - 2))
                    if not corner:
                        t.set(xx % 16, yy, col)
            for xx in range(x0 + 1, x0 + 6):
                t.set(xx % 16, y0, STONE[3])  # lit top edge
                t.set(xx % 16, y0 + h - 2, STONE[0])  # shaded bottom
            t.set((x0 + 6) % 16, y0 + 1, STONE[0])
    return t


def wood_floor(seed):
    """Warm golden floorboards running left-right. Each 4 px board keeps the
    same tone across tiles so boards read as long planks; only some tiles
    carry an end joint, so joints fall every few tiles, never in a grid."""
    rng = random.Random(seed * 7 + 1)
    fl = ramp("#c98a44", 7)
    t = Img(16, 16)
    tones = (fl[3], tone(fl[3], 0.1), tone(fl[3], -0.06), tone(fl[3], 0.05))
    for r in range(4):
        y0 = r * 4
        base = tones[r]
        t.rect(0, y0, 16, 3, base)
        t.hline(0, 15, y0, tone(base, 0.18))  # lit plank edge
        t.hline(0, 15, y0 + 3, fl[1])  # gap between boards
        for _ in range(2):  # long grain streaks
            gx = rng.randrange(16)
            t.hline(gx, min(15, gx + rng.randrange(4, 9)), y0 + 1 + rng.randrange(2), tone(base, -0.12))
        if (r * 3 + seed) % 4 == 0:  # an end joint in this board on this tile
            seam = 3 + (r * 5 + seed * 7) % 10
            t.vline(seam, y0, y0 + 2, fl[1])
            t.vline(seam + 1, y0, y0 + 2, tone(base, 0.22))
            t.set(seam - 2, y0 + 1, fl[2])  # nail heads
            t.set(seam + 3, y0 + 1, fl[2])
    return t


def _panel(top_trim, baseboard):
    """Interior wall: warm vertical planks; optional top trim / baseboard."""
    wd = ramp("#b8743a", 5)
    t = Img(16, 16)
    for x in range(16):
        plank = (x // 4) % 2
        c = wd[2] if plank else tone(wd[2], 0.1)
        if x % 4 == 0:
            c = wd[1]  # groove
        if x % 4 == 1:
            c = tone(c, 0.25)
        t.vline(x, 0, 15, c)
    if top_trim:
        t.rect(0, 0, 16, 3, wd[3])
        t.hline(0, 15, 0, wd[4])
        t.hline(0, 15, 3, wd[0])
    if baseboard:
        t.rect(0, 12, 16, 4, wd[1])
        t.hline(0, 15, 12, wd[3])
        t.hline(0, 15, 15, wd[0])
    return t


def wall():
    """Upper interior back wall (with crown trim)."""
    return _panel(True, False)


def wall_base():
    """Lower interior back wall (with baseboard)."""
    return _panel(False, True)


def wall_top():
    return wall_top_piece(15)


def wall_top_piece(mask):
    """Top of an interior wall seen from above, joining its neighbours
    (N=1 E=2 S=4 W=8): a dark oak cap whose grain runs along the wall, a lit
    lip on open north/west sides and a shaded drop on open south/east sides,
    so the border reads as one continuous wall around the room."""
    t = Img(16, 16)
    beam = ramp("#5a3420", 6)
    t.rect(0, 0, 16, 16, beam[2])
    vertical = (mask & (1 | 4)) and not (mask & (2 | 8))
    for i in range(0, 16, 4):  # grain along the run of the wall
        if vertical:
            t.vline(i + 1, 0, 15, beam[3])
            t.vline(i + 3, 0, 15, beam[1])
        else:
            t.hline(0, 15, i + 1, beam[3])
            t.hline(0, 15, i + 3, beam[1])
    if not mask & 1:  # open north: lit lip
        t.hline(0, 15, 0, beam[5])
        t.hline(0, 15, 1, beam[4])
    if not mask & 8:  # open west: lit lip
        t.vline(0, 0, 15, beam[5])
        t.vline(1, 0, 15, beam[4])
    if not mask & 4:  # open south: the wall's dark front edge
        t.hline(0, 15, 14, beam[0])
        t.hline(0, 15, 15, tone(beam[0], -0.4))
    if not mask & 2:  # open east: shaded side
        t.vline(14, 0, 15, beam[0])
        t.vline(15, 0, 15, tone(beam[0], -0.4))
    return t


def wall_shadow():
    """Decor over the floor row under a wall: soft contact shadow."""
    t = Img(16, 16)
    for y, a in ((0, 110), (1, 80), (2, 50), (3, 25)):
        t.hline(0, 15, y, (40, 20, 10, a))
    return t


def door_mat():
    t = Img(16, 16)
    m = ramp("#a85a3a", 5)
    t.rect(1, 4, 14, 9, m[2])
    t.rect(2, 5, 12, 7, m[1])
    for x in range(3, 13, 2):
        t.vline(x, 6, 10, m[3])
    t.outline_colored(-1.0)
    return t


def potted_plant():
    t = Img(16, 16)
    t.rect(4, 10, 8, 5, "#b85a3a")
    t.hline(3, 12, 10, "#d8784e")
    t.hline(4, 11, 14, "#7a3a26")
    for cx, cy, r in [(5, 6, 3), (11, 6, 3), (8, 4, 3.4), (8, 8, 3)]:
        t.sphere(cx, cy, r, r * 0.9, "#4f9e3a")
    t.outline_colored(-1.0)
    return t


def floor_lamp():
    t = Img(16, 16)
    t.vline(8, 5, 14, "#5a5a6a")
    t.hline(5, 11, 14, "#4a4a5a")
    for y in range(0, 6):  # fabric shade
        w = 2 + y // 2
        t.hline(8 - w, 8 + w, y, "#f2dca0" if y < 4 else "#e0c080")
    t.hline(5, 11, 5, "#c8a060")
    t.outline_colored(-1.0)
    return t


def chair():
    t = Img(16, 16)
    wd = ramp("#9a5a30", 5)
    t.rect(4, 1, 8, 7, wd[2])  # backrest
    for x in (5, 8, 10):
        t.vline(x, 2, 6, wd[1])
    t.rect(3, 8, 10, 3, wd[3])  # seat
    t.hline(3, 12, 8, wd[4])
    for x in (4, 11):
        t.vline(x, 11, 15, wd[1])
    t.outline_colored(-1.0)
    return t


def bridge():
    return bridge_piece(15)


def bridge_piece(mask):
    """Plank deck that joins its neighbours (N=1 E=2 S=4 W=8): boards run
    left-right; open sides get a stringer beam, the open south side a deep
    fascia that casts a shadow, and open corners a post."""
    t = Img(16, 16)
    for r in range(4):
        y0 = r * 4
        base = WOOD[2] if r % 2 else tone(WOOD[2], 0.08)
        t.rect(0, y0, 16, 3, base)
        t.hline(0, 15, y0, tone(base, 0.22))
        t.hline(0, 15, y0 + 3, WOOD_DEEP)
        if (r + mask) % 3 == 0:  # an end joint now and then
            jx = 4 + (r * 5 + mask * 3) % 8
            t.vline(jx, y0, y0 + 2, WOOD_DEEP)
            t.set(jx - 1, y0 + 1, tone(base, -0.25))
            t.set(jx + 1, y0 + 1, tone(base, -0.25))
    beam, beam_hi, beam_lo = tone(WOOD[1], -0.15), tone(WOOD[2], 0.3), tone(WOOD[0], -0.35)
    if not mask & 1:  # north edge
        t.hline(0, 15, 0, beam_hi)
        t.hline(0, 15, 1, beam)
    if not mask & 4:  # south fascia and its shadow
        t.hline(0, 15, 13, beam)
        t.hline(0, 15, 14, beam_lo)
        t.hline(0, 15, 15, beam_lo)
    if not mask & 8:  # west stringer
        t.vline(0, 0, 15, beam_hi)
        t.vline(1, 0, 15, beam)
    if not mask & 2:  # east stringer
        t.vline(14, 0, 15, beam)
        t.vline(15, 0, 15, beam_lo)
    for ox, oy, need in ((0, 0, 1 | 8), (13, 0, 1 | 2), (0, 12, 4 | 8), (13, 12, 4 | 2)):
        if not mask & need & (1 | 4) and not mask & need & (2 | 8):  # open corner: post
            t.rect(ox, oy, 3, 4, beam)
            t.hline(ox, ox + 2, oy, beam_hi)
            t.vline(ox + 2, oy + 1, oy + 3, beam_lo)
    return t


def cliff(seed):
    """Rock face for cliff bands (solid). Lip and foot shadow come from
    Edge_Cliff overlays. Rounded rock masses, darker toward the base."""
    rng = random.Random(seed + 90)
    t = Img(16, 16)
    t.rect(0, 0, 16, 16, tone("#7a6658", -0.4))
    # rock masses: wrap horizontally so the band tiles seamlessly
    for _ in range(7):
        cx, cy = rng.uniform(0, 16), rng.uniform(1, 15)
        rx, ry = rng.uniform(3, 5.5), rng.uniform(2.5, 4)
        base = "#8e7866" if cy < 9 else "#7a6658"
        for off in (-16, 0, 16):
            t.sphere(cx + off, cy, rx, ry, base, mask=lambda x, y: 0 <= x < 16 and 0 <= y < 16)
    for _ in range(4):  # cracks
        x, y = rng.randrange(16), rng.randrange(2, 14)
        t.set(x, y, tone("#5a4a40", -0.8))
        t.set(x, y + 1, tone("#5a4a40", -0.8))
    return t


# ---------------------------------------------------------------- decor (transparent)

def flowers(seed):
    rng = random.Random(seed)
    t = Img(16, 16)
    petals = [("#fbf6ee", "#f6d55c"), ("#f590bc", "#ffe28a"), ("#ffd25a", "#e07a2a"), ("#a8b8ff", "#ffffff"), ("#ff8a6a", "#ffe0a0")]
    for _ in range(3):
        x, y = rng.randrange(3, 13), rng.randrange(4, 12)
        p, c = rng.choice(petals)
        t.vline(x, y + 1, y + 3, GRASS[0])
        t.set(x + 1, y + 2, GRASS[2])  # leaf
        for dx, dy in [(-1, 0), (1, 0), (0, -1), (0, 1)]:
            t.set(x + dx, y + dy, p)
        t.set(x - 1, y - 1, tone(p, -0.3))
        t.set(x, y, c)
    t.outline_colored(-0.8)
    return t


def tuft(seed):
    rng = random.Random(seed)
    t = Img(16, 16)
    x0, y0 = rng.randrange(4, 9), rng.randrange(10, 13)
    for i, (dx, h, lean) in enumerate([(0, 4, -1), (2, 6, 0), (4, 5, 1), (6, 3, 1), (3, 7, 0)]):
        for k in range(h):
            x = x0 + dx + (lean if k > h // 2 else 0)
            t.set(x, y0 + 3 - k, GRASS[3] if k == h - 1 else GRASS[2] if k > 1 else GRASS[0])
    t.outline_colored(-0.9)
    return t


def tall_grass(seed):
    """Dense grass clump (decor; Phase 7 scythes it for fiber/hay)."""
    rng = random.Random(seed + 5)
    t = Img(16, 16)
    for _ in range(9):
        x = rng.randrange(2, 14)
        h = rng.randrange(6, 11)
        lean = rng.choice([-1, 0, 1])
        for k in range(h):
            xx = x + (lean if k > h * 0.6 else 0)
            t.set(xx, 15 - k, GRASS[3] if k >= h - 1 else GRASS[2] if k > h // 2 else GRASS[1] if k > 1 else GRASS[0])
    t.outline_colored(-1.1)
    return t


def pebbles(seed):
    rng = random.Random(seed + 2)
    t = Img(16, 16)
    for _ in range(3):
        x, y = rng.randrange(3, 12), rng.randrange(5, 13)
        t.sphere(x, y, 1.8, 1.4, STONE[1])
    t.outline_colored(-1.0)
    return t


def mushrooms(seed):
    t = Img(16, 16)
    for x, y, c in [(6, 10, "#d8503a"), (10, 12, "#e8b070")]:
        t.rect(x - 1, y, 2, 3, "#f4ecd8")
        t.sphere(x - 0.5, y, 2.6, 1.8, c)
        t.set(x - 1, y - 1, "#ffffff")
    t.outline_colored(-1.0)
    return t


def stepping_stone(seed):
    """Two flat sandstone pavers set flush into the grass: a lit top edge, a
    thin sunken shadow below and a few flecks. Flat and warm-toned so it never
    reads as a breakable (round, grey) rock."""
    rng = random.Random(seed + 91)
    top, mid, dark, deep = "#e2d4b4", "#cdbb96", "#a8946e", "#5f7a3a"
    t = Img(16, 16)
    for cx, cy, rx, ry in ((6.5, 5.0, 5.2, 3.2), (10.5, 12.0, 4.0, 2.6)):
        t.ellipse(cx, cy + 0.8, rx, ry, deep)  # sunken rim into the turf
        t.ellipse(cx, cy, rx, ry, mid)
        t.ellipse(cx - 0.6, cy - 0.7, rx - 1.2, ry - 1.1, top)
    for _ in range(5):
        x, y = rng.randrange(2, 14), rng.randrange(4, 14)
        if t.get(x, y) and t.get(x, y)[3] and t.get(x, y)[:3] != (95, 122, 58):
            t.set(x, y, dark)
    return t


def rug():
    t = Img(16, 16)
    red = ramp("#b23a44", 5)
    t.rect(0, 0, 16, 16, red[2])
    t.hline(0, 15, 1, "#e8b450")
    t.hline(0, 15, 14, "#e8b450")
    for i in range(5):
        t.hline(7 - i, 8 + i, 3 + i, red[3])
        t.hline(7 - i, 8 + i, 12 - i, red[3])
    for i in range(3):
        t.hline(7 - i, 8 + i, 5 + i, red[1])
        t.hline(7 - i, 8 + i, 10 - i, red[1])
    t.rect(7, 7, 2, 2, "#e8b450")
    return t


# ---------------------------------------------------------------- objects (transparent 16x16)

def ground_shadow(t, cx, cy, rx, ry=1.6):
    """Soft shadow ellipse under an object (only where the sprite is empty)."""
    for y in range(int(cy - ry) - 1, int(cy + ry) + 2):
        for x in range(int(cx - rx) - 1, int(cx + rx) + 2):
            dx, dy = (x + 0.5 - cx) / rx, (y + 0.5 - cy) / ry
            if dx * dx + dy * dy <= 1 and t.get(x, y) is None:
                t.set(x, y, (20, 30, 10, 70))


def _bark_column(t, x0, x1, y0, y1):
    for y in range(y0, y1 + 1):
        for x in range(x0, x1 + 1):
            f = (x - x0) / max(1, x1 - x0)
            c = BARK[3] if f < 0.25 else BARK[2] if f < 0.6 else BARK[1]
            t.set(x, y, c)
    for y in range(y0 + 1, y1, 3):  # bark grooves
        t.set(x0 + 2, y, BARK[1])
        t.set(x0 + 3, y + 1, BARK[1])


def tree_trunk():
    t = Img(16, 16)
    # same column split as the trunk at the bottom of the canopies (x 21..26)
    # so tile and canopy join without a seam
    for y in range(0, 13):
        for x in range(5, 11):
            t.set(x, y, BARK[3] if x < 7 else BARK[2] if x < 9 else BARK[1])
    # roots flaring into the ground
    for x, y, c in [(3, 12, BARK[2]), (4, 12, BARK[2]), (11, 12, BARK[1]), (12, 12, BARK[1]),
                    (2, 13, BARK[1]), (3, 13, BARK[2]), (12, 13, BARK[1]), (13, 13, BARK[0]),
                    (5, 13, BARK[2]), (10, 13, BARK[1])]:
        t.set(x, y, c)
    t.outline_colored(-1.0)
    ground_shadow(t, 8, 14.5, 7, 1.8)
    return t


def rock(seed=0):
    t = Img(16, 16)
    t.sphere(8, 10, 6.5, 5, STONE[1])
    t.set(10, 9, STONE[0])
    t.set(11, 10, STONE[0])
    t.set(6, 7, STONE[3])
    t.outline_colored(-1.0)
    ground_shadow(t, 8, 14.6, 6.5, 1.4)
    return t


def weed(seed=0):
    t = Img(16, 16)
    leaf = "#4f9e3a"
    for cx, cy, rx, ry in [(5, 10, 3.5, 2.5), (11, 10, 3.5, 2.5), (8, 6.5, 2.5, 4), (8, 12, 4, 2.5)]:
        t.sphere(cx, cy, rx, ry, leaf)
    t.vline(8, 7, 12, LEAF[1])
    t.outline_colored(-1.0)
    ground_shadow(t, 8, 15, 5, 1.1)
    return t


def stump():
    t = Img(16, 16)
    _bark_column(t, 3, 12, 7, 13)
    t.sphere(8, 7, 5, 2.5, "#d8aa70")
    for r, c in [(3, "#b88a52"), (1.6, "#d8aa70")]:
        for a in range(24):
            import math
            x = 8 + math.cos(a / 24 * 6.283) * r
            y = 7 + math.sin(a / 24 * 6.283) * r * 0.5
            t.set(int(x), int(y), c)
    t.hline(1, 3, 13, BARK[1])
    t.hline(12, 14, 13, BARK[0])
    t.outline_colored(-1.0)
    ground_shadow(t, 8, 14.6, 7, 1.4)
    return t


def twig():
    t = Img(16, 16)
    for i in range(9):
        t.set(3 + i, 12 - i // 2, BARK[3])
        t.set(3 + i, 13 - i // 2, BARK[1])
    for i in range(6):
        t.set(6 + i, 9 + i // 2, BARK[2])
    t.set(9, 8, BARK[3])
    t.set(9, 7, LEAF[3])
    t.set(10, 7, LEAF[4])
    t.outline_colored(-1.0)
    return t


def fence():
    t = Img(16, 16)
    w = ramp("#c8945a", 5)
    for y in (6, 11):
        t.hline(0, 15, y, w[3])
        t.hline(0, 15, y + 1, w[1])
    for x in (3, 11):
        t.rect(x, 3, 3, 12, w[2])
        t.vline(x, 3, 14, w[3])
        t.vline(x + 2, 3, 14, w[1])
        t.set(x + 1, 2, w[3])
    t.outline_colored(-1.0)
    return t


def stone_fence():
    t = Img(16, 16)
    for y0, off in ((5, 0), (9, 4)):
        for x0 in range(-4 + off, 16, 8):
            for x in range(x0, x0 + 7):
                for y in range(y0, y0 + 4):
                    if 0 <= x < 16:
                        t.set(x, y, STONE[2] if y == y0 else STONE[0] if y == y0 + 3 else STONE[1])
    t.outline_colored(-1.0)
    return t


# Connecting fences. mask bits: N=1, E=2, S=4, W=8 = which neighbors are the
# same fence. Every piece has a post (or pier) in the middle; arms reach the
# tile edges so neighbors join seamlessly.

def fence_piece(mask):
    """Wooden post-and-rail fence piece for one neighbor mask."""
    t = Img(16, 16)
    w = ramp("#c8945a", 5)
    n, e, s_, west = mask & 1, mask & 2, mask & 4, mask & 8
    if n:  # rail running back toward the fence behind
        t.rect(7, 0, 2, 5, w[2])
        t.vline(7, 0, 4, w[3])
    if s_:  # rail coming forward to the next post
        t.rect(7, 11, 2, 5, w[2])
        t.vline(7, 11, 15, w[3])
    for y in (6, 11):  # side rails
        x0 = 0 if west else 7
        x1 = 15 if e else 8
        if west or e:
            t.hline(x0, x1, y, w[3])
            t.hline(x0, x1, y + 1, w[1])
    t.rect(6, 3, 4, 12, w[2])  # the post
    t.vline(6, 3, 14, w[3])
    t.vline(9, 3, 14, w[1])
    t.hline(6, 9, 3, w[4])  # sawn top
    t.set(7, 2, w[3])
    t.set(8, 2, w[2])
    t.outline_colored(-1.0)
    return t


def stone_fence_piece(mask):
    """Low dry-stone wall piece: light cap on top, brick face in front."""
    t = Img(16, 16)
    n, e, s_, west = mask & 1, mask & 2, mask & 4, mask & 8
    cap = ramp("#9a96a2", 5)
    x0 = 0 if west else 3
    x1 = 15 if e else 12
    # front face under the cap (hidden where the wall continues toward the viewer)
    for y in range(9, 14):
        for x in range(x0, x1 + 1):
            if s_ and 3 <= x <= 12:
                continue
            row = (y - 9) // 2
            seam = (x + (4 if row % 2 else 0)) % 6 == 0
            t.set(x, y, STONE[0] if seam or y == 13 else STONE[1] if y % 2 else STONE[2])
    # cap: center block plus arms
    rects = [(3, 3, 12, 8)]
    if n:
        rects.append((3, 0, 12, 3))
    if s_:
        rects.append((3, 8, 12, 15))
    if e:
        rects.append((12, 3, 15, 8))
    if west:
        rects.append((0, 3, 3, 8))
    for ax0, ay0, ax1, ay1 in rects:
        for y in range(ay0, ay1 + 1):
            for x in range(ax0, ax1 + 1):
                # fieldstones on a 4x3 offset grid: mortar seams, lit top-left
                bx, by = (x + (2 if (y // 3) % 2 else 0)) % 4, y % 3
                if bx == 3 or by == 2:
                    c = cap[0]
                elif bx == 0 and by == 0:
                    c = cap[4]
                elif by == 0 or bx == 0:
                    c = cap[3]
                else:
                    c = cap[2]
                t.set(x, y, c)
    t.outline_colored(-1.0)
    return t


def bush():
    t = Img(16, 16)
    leaf = "#3f9440"
    for cx, cy, r in [(5, 10, 4), (11, 10, 4), (8, 6.5, 4.5), (8, 11, 4.5)]:
        t.sphere(cx, cy, r, r * 0.85, leaf)
    for x, y in [(6, 5), (9, 4), (4, 8)]:
        t.set(x, y, LEAF[4])
    t.outline_colored(-1.0)
    ground_shadow(t, 8, 15, 6.5, 1.2)
    return t


def hedge():
    """Trimmed hedge block that connects to its neighbors."""
    t = Img(16, 16)
    leaf = ramp("#3a8a3e", 5)
    t.rect(0, 3, 16, 12, leaf[2])
    t.rect(0, 3, 16, 2, leaf[3])
    t.hline(0, 15, 3, leaf[4])
    t.rect(0, 12, 16, 3, leaf[1])
    rng = random.Random(4)
    for _ in range(14):
        t.set(rng.randrange(16), rng.randrange(5, 12), leaf[rng.choice([1, 3])])
    t.hline(0, 15, 2, tone(leaf[0], -0.6))
    t.hline(0, 15, 15, tone(leaf[0], -0.6))
    return t


def sign():
    t = Img(16, 16)
    w = ramp("#c8945a", 5)
    t.rect(7, 9, 2, 6, w[1])
    t.rect(2, 3, 12, 7, w[2])
    t.hline(2, 13, 3, w[4])
    t.hline(2, 13, 9, w[0])
    t.hline(4, 11, 5, w[0])
    t.hline(4, 9, 7, w[0])
    t.outline_colored(-1.0)
    return t


def lamp():
    t = Img(16, 16)
    iron = ramp("#4a4a5a", 5)
    t.rect(7, 6, 2, 9, iron[2])
    t.vline(7, 6, 14, iron[3])
    t.hline(5, 10, 14, iron[1])
    t.rect(5, 1, 6, 5, "#ffd870")
    t.rect(6, 2, 4, 3, "#fff6c8")
    t.hline(4, 11, 0, iron[2])
    t.hline(5, 10, 6, iron[1])
    t.vline(5, 1, 5, iron[2])
    t.vline(10, 1, 5, iron[2])
    t.outline_colored(-1.0)
    return t


def mailbox():
    t = Img(16, 16)
    red = ramp("#d04a40", 5)
    t.rect(7, 8, 2, 7, WOOD[1])
    t.rect(3, 3, 10, 6, red[2])
    t.hline(4, 11, 2, red[3])
    t.hline(3, 12, 3, red[3])
    t.hline(3, 12, 8, red[0])
    t.rect(4, 4, 2, 3, red[4])
    t.vline(12, 1, 5, "#f6d55c")
    t.set(13, 1, "#f6d55c")
    t.outline_colored(-1.0)
    return t


def shell():
    t = Img(16, 16)
    t.sphere(8, 10, 4, 3, "#f8cfc0")
    for x in (6, 8, 10):
        t.vline(x, 8, 12, "#e0a490")
    t.hline(7, 9, 13, "#e0a490")
    t.outline_colored(-1.0)
    return t


def crate():
    t = Img(16, 16)
    w = ramp("#b8824a", 5)
    t.rect(2, 3, 12, 12, w[2])
    t.rect(2, 3, 12, 2, w[3])
    for x in (2, 13):
        t.vline(x, 3, 14, w[1])
    t.hline(2, 13, 14, w[0])
    for i in range(10):
        t.set(3 + i, 5 + i * 9 // 10, w[1])
    t.outline_colored(-1.0)
    ground_shadow(t, 8, 15.2, 6.5, 1.0)
    return t


def barrel():
    t = Img(16, 16)
    w = ramp("#a0643a", 5)
    t.sphere(8, 9, 5, 6, "#a0643a", light=(-0.9, 0))
    for y in (5, 12):
        t.hline(3, 12, y, "#6a6a78")
    t.sphere(8, 3.5, 4, 1.4, w[3])
    t.outline_colored(-1.0)
    ground_shadow(t, 8, 15.2, 6, 1.0)
    return t


def planter():
    t = Img(16, 16)
    t.rect(3, 10, 10, 5, "#b85a3a")
    t.hline(3, 12, 10, "#d8784e")
    t.hline(3, 12, 14, "#7a3a26")
    for cx, c in [(5, "#f58aa8"), (8, "#ffd25a"), (11, "#a8b8ff")]:
        t.sphere(cx, 7, 2, 2, c)
        t.vline(cx, 8, 9, GRASS[0])
    t.sphere(6.5, 9, 3, 1.4, "#4f9e3a")
    t.sphere(10, 9, 3, 1.4, "#4f9e3a")
    t.outline_colored(-1.0)
    return t
