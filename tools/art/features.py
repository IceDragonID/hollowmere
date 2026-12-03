"""Multi-tile sprites: tree canopies, big debris, farm buildings, furniture.
Sizes match the feature rects in the map modules (tiles * 16)."""
import math
import random

from pixel import Img, ramp, shade, tone
from tiles import LEAF, BARK, STONE, WOOD, WATER

PINE = ["#14402e", "#1f5a44", "#2c7556", "#3f9068", "#5aaa7c"]


def blob(img, circles, rmp, seed, light=(-0.6, -0.8)):
    """Union of circles shaded toward a light direction (legacy helper)."""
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
                img.set(x, y, rmp[min(i, len(rmp) - 1)])


def sway(img, rows=12, dx=1):
    """Second animation frame: the top `rows` rows nudged sideways."""
    out = Img(img.w, img.h)
    for y in range(img.h):
        out.px[y] = list(img.px[y])
    for y in range(rows):
        row = img.px[y]
        out.px[y] = [None] * dx + row[:-dx] if dx > 0 else row[-dx:] + [None] * -dx
    return out


def _clusters(t, clusters, base, seed):
    """Leafy canopy built from clumps, drawn back-to-front. Each clump:
    dark body, a lit face toward the top-left, bright leaf tips, and a dark
    rim at the bottom-right so overlapping clumps read separately."""
    rng = random.Random(seed)
    rmp = ramp(base, 5)
    rim = tone(rmp[0], -0.5)
    for cx, cy, r in sorted(clusters, key=lambda c: c[1]):
        ry = r * 0.88
        t.ellipse(cx, cy, r, ry, rim)
        t.ellipse(cx - 0.6, cy - 0.6, r - 0.9, ry - 0.9, rmp[1])
        t.ellipse(cx - r * 0.22, cy - ry * 0.25, r * 0.72, ry * 0.66, rmp[2])
        t.ellipse(cx - r * 0.38, cy - ry * 0.42, r * 0.42, ry * 0.38, rmp[3])
        for _ in range(int(r)):  # leaf tips on the lit side
            a = rng.uniform(3.4, 5.4)
            x = int(cx + math.cos(a) * r * rng.uniform(0.3, 0.8))
            y = int(cy + math.sin(a) * ry * rng.uniform(0.3, 0.8))
            t.set(x, y, rmp[4])
            t.set(x + 1, y + 1, rmp[3])
        for _ in range(int(r // 2)):  # dark leaf gaps
            x = int(cx + rng.uniform(-r, r) * 0.6)
            y = int(cy + rng.uniform(0, ry) * 0.7)
            if t.get(x, y):
                t.set(x, y, rmp[0])


def tree_top(base="#4f9e3a", seed=11):
    """Broadleaf canopy, 48x48, sits on the trunk tile below it."""
    t = Img(48, 48)
    rng = random.Random(seed)
    clusters = [(24, 10, 10), (13, 16, 10), (35, 16, 10), (24, 21, 12), (9, 27, 9), (39, 27, 9),
                (17, 32, 11), (31, 32, 11), (24, 38, 10), (24, 28, 12)]
    clusters = [(x + rng.uniform(-1, 1), y + rng.uniform(-1, 1), r) for x, y, r in clusters]
    # trunk + branches visible through the bottom gap
    for y in range(36, 48):
        for x in range(21, 27):
            t.set(x, y, BARK[3] if x < 23 else BARK[2] if x < 25 else BARK[1])
    _clusters(t, clusters, base, seed)
    t.outline_colored(-1.1)
    return t


def maple_top():
    return tree_top("#5aa83e", seed=21)


def pine_top():
    """Tall conifer, 48x64: stacked needle tiers with a lit left side."""
    t = Img(48, 64)
    rng = random.Random(5)
    base = "#2f7a52"
    rmp = ramp(base, 5)
    tiers = [(2, 7, 10), (10, 11, 12), (19, 15, 13), (29, 19, 14), (40, 22, 14)]
    for top, half, h in tiers:
        for dy in range(h):
            w = int(half * (dy + 2) / (h + 1))
            for dx in range(-w, w + 1):
                lit = -dx / max(1, w) * 0.8 + (0.5 if dy < 3 else 0) - (0.6 if dy >= h - 2 else 0)
                f = (lit + 1) / 2 * 4 + rng.uniform(-0.6, 0.6)
                t.set(24 + dx, top + dy, rmp[max(0, min(4, int(f)))])
        # drooping tier edge
        y = top + h - 1
        for dx in range(-half + 1, half, 3):
            t.set(24 + dx, y + 1, rmp[0])
    for y in range(54, 64):
        for x in range(22, 26):
            t.set(x, y, BARK[3] if x < 23 else BARK[2] if x < 25 else BARK[1])
    t.outline_colored(-1.1)
    return t


def bush_large():
    t = Img(32, 32)
    _clusters(t, [(10, 14, 7), (22, 14, 7), (16, 9, 7), (16, 18, 9), (8, 21, 6), (24, 21, 6)], "#3f9440", 31)
    for cx, cy in [(9, 12), (20, 10), (15, 19), (24, 17)]:  # berries
        t.set(cx, cy, "#e0405a")
        t.set(cx + 1, cy, "#ff8aa0")
    t.outline_colored(-1.1)
    return t


def boulder():
    t = Img(32, 32)
    t.sphere(16, 18, 13, 11, STONE[1])
    t.sphere(10, 14, 7, 6, STONE[2])
    for x, y in [(14, 12), (15, 13), (15, 14), (16, 15), (16, 16), (22, 20), (23, 21), (21, 21)]:
        t.set(x, y, STONE[0])
    t.outline_colored(-1.1)
    return t


def log():
    t = Img(32, 32)
    for y in range(12, 26):
        f = (y - 12) / 13
        c = BARK[3] if f < 0.2 else BARK[2] if f < 0.65 else BARK[1]
        t.hline(2, 27, y, c)
    for x in range(4, 26, 5):
        t.hline(x, x + 2, 17 + (x % 3), BARK[1])
        t.hline(x + 1, x + 3, 21 - (x % 2), BARK[3])
    t.sphere(27, 19, 4, 7, "#d8aa70")
    t.sphere(27, 19, 2.4, 4.4, "#b88a52")
    t.sphere(27, 19, 1, 2, "#d8aa70")
    t.set(10, 11, LEAF[3])
    t.set(11, 10, LEAF[4])
    t.outline_colored(-1.1)
    return t


def well():
    t = Img(32, 32)
    stone = STONE[1]
    t.sphere(16, 22, 12, 6, stone)
    t.sphere(16, 21, 8, 3.5, "#1e2a40")
    for x in (5, 26):
        t.rect(x, 4, 2, 17, WOOD[1])
        t.vline(x, 4, 20, WOOD[3])
    for y in range(2, 8):
        inset = (y - 2)
        t.hline(3 + inset // 2, 28 - inset // 2, y, "#a8473a" if y % 2 else "#c0604a")
    t.hline(7, 24, 10, WOOD[0])
    t.vline(16, 10, 16, "#8a8a94")
    t.rect(15, 16, 3, 3, WOOD[2])
    t.outline_colored(-1.1)
    return t


def bench():
    t = Img(32, 16)
    w = ramp("#b8824a", 5)
    t.rect(2, 3, 28, 3, w[2])
    t.hline(2, 29, 3, w[4])
    t.rect(2, 8, 28, 3, w[2])
    t.hline(2, 29, 8, w[3])
    t.hline(2, 29, 10, w[0])
    for x in (4, 26):
        t.rect(x, 11, 2, 4, "#4a4a5a")
    t.outline_colored(-1.1)
    return t


def log_pile():
    t = Img(32, 16)
    for row, (y, xs) in enumerate([(10, (5, 12, 19, 26)), (5, (8, 15, 22))]):
        for x in xs:
            t.sphere(x, y, 3.6, 3.6, "#c8945a")
            t.sphere(x, y, 1.6, 1.6, "#a8703f")
    t.outline_colored(-1.1)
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
    wd = ramp("#8a4e2a", 5)
    t.rect(1, 0, 14, 13, wd[2])
    for x0 in (3, 9):  # recessed panels
        t.rect(x0, 2, 4, 4, wd[1])
        t.rect(x0, 7, 4, 4, wd[1])
        t.hline(x0, x0 + 3, 2, wd[0])
        t.hline(x0, x0 + 3, 7, wd[0])
        t.vline(x0 + 3, 2, 5, wd[3])
        t.vline(x0 + 3, 7, 10, wd[3])
    t.vline(1, 0, 12, wd[3])
    t.vline(14, 0, 12, wd[0])
    t.rect(11, 6, 2, 2, "#f6d04a")
    t.set(11, 6, "#fff6c0")
    stone = ramp("#a8a6b4", 5)
    t.rect(0, 13, 16, 3, stone[2])
    t.hline(0, 15, 13, stone[4])
    t.hline(0, 15, 15, stone[0])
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
    # Arched entrance framing the door tile (x 64..79, the bottom 16 rows),
    # where the Door_Greenhouse sprite stands: white posts, a glazed
    # transom and a fanlight with radiating bars.
    import math as _m
    frame, frame_lo = "#e8e2cc", "#c8c0a8"
    cx, spring = 72, 62
    for y in range(spring - 11, spring + 1):  # arch head
        for x in range(cx - 11, cx + 11):
            d = ((x + 0.5 - cx) ** 2 + (y + 0.5 - spring) ** 2) ** 0.5
            if d <= 10.5:
                t.set(x, y, frame if d > 8.2 else "#b8e4dc")
    for a_ in range(15, 180, 30):  # fanlight bars
        for r in range(2, 9):
            t.set(int(cx + _m.cos(_m.radians(a_)) * r), int(spring - _m.sin(_m.radians(a_)) * r), frame)
    t.rect(62, spring, 2, 96 - spring, frame)  # posts
    t.rect(80, spring, 2, 96 - spring, frame)
    t.vline(63, spring, 95, frame_lo)
    t.vline(81, spring, 95, frame_lo)
    t.rect(64, spring, 16, 80 - spring, "#a8dcd4")  # transom glazing
    t.hline(64, 79, spring, frame)
    t.hline(64, 79, 79, frame)
    t.vline(71, spring, 79, frame)
    t.vline(72, spring, 79, frame_lo)
    t.hline(64, 79, 70, frame)
    t.set(65, spring + 2, "#eef8fb")
    t.set(66, spring + 1, "#eef8fb")
    t.rect(64, 80, 16, 16, "#2c3a36")  # the opening behind the door
    t.outline("#262e2c")
    return t


def shipping_bin():
    """Wooden shipping crate with a slanted lid and iron bands."""
    t = Img(32, 16)
    w = ramp("#b07a44", 5)
    t.rect(1, 5, 30, 10, w[2])
    for y in (8, 11):
        t.hline(1, 30, y, w[1])
        t.hline(1, 30, y + 1, w[3])
    t.rect(0, 1, 32, 5, w[3])  # lid
    t.hline(0, 31, 1, w[4])
    t.hline(0, 31, 5, w[0])
    for x in (5, 26):  # iron bands
        t.rect(x, 1, 2, 14, "#7a7a88")
        t.vline(x, 1, 14, "#a8a8b4")
    t.rect(14, 3, 4, 2, "#e0c050")  # latch
    t.outline_colored(-1.1)
    return t


def bed():
    """Cozy single bed, 32x48: arched headboard with posts, two plump
    pillows, folded sheet, one solid quilt with a soft fold, footboard."""
    t = Img(32, 48)
    wd = ramp("#9a5a30", 5)
    # headboard: posts + arched panel
    for x in (0, 29):
        t.rect(x, 0, 3, 13, wd[2])
        t.vline(x, 0, 12, wd[3])
        t.rect(x, 0, 3, 1, wd[4])
    for y in range(2, 12):
        for x in range(3, 29):
            arch = 2 + int(((x - 16) / 13) ** 2 * 3)
            if y >= arch:
                t.set(x, y, wd[2] if y > arch else wd[3])
    t.hline(3, 28, 11, wd[0])
    # mattress + sheet
    t.rect(2, 12, 28, 32, "#f4eee2")
    t.vline(2, 12, 43, "#ffffff")
    t.vline(29, 12, 43, "#d8d0c0")
    for cx in (9, 23):  # pillows
        t.sphere(cx, 16, 6.2, 3.4, "#ffffff")
        t.hline(cx - 4, cx + 4, 19, "#dcd6ca")
    quilt = ramp("#57889a", 5)
    t.rect(2, 22, 28, 22, quilt[2])
    t.rect(2, 22, 28, 3, "#f4eee2")  # folded-back sheet
    t.hline(2, 29, 25, quilt[4])
    t.hline(2, 29, 26, quilt[3])
    for y in (31, 37):  # gentle quilting lines
        t.hline(4, 27, y, quilt[1])
    t.vline(16, 27, 42, quilt[1])
    t.vline(2, 25, 43, quilt[3])
    t.vline(29, 25, 43, quilt[1])
    # Compass rose stitched into the sea-blue quilt.
    for dy in range(-5, 6):
        width = (5 - abs(dy)) // 2
        t.hline(15 - width, 15 + width, 34 + dy, "#f2dec0")
    t.hline(10, 20, 34, "#f2dec0")
    t.set(15, 34, "#ce944d")
    # footboard
    t.rect(0, 43, 32, 5, wd[2])
    t.hline(0, 31, 43, wd[4])
    t.hline(0, 31, 47, wd[0])
    t.outline_colored(-1.1)
    return t

def tv():
    t = Img(32, 16)
    w = ramp("#8a5a32", 5)
    t.rect(1, 10, 30, 6, w[2])
    t.hline(1, 30, 10, w[4])
    t.rect(4, 12, 10, 3, w[1])
    t.rect(18, 12, 10, 3, w[1])
    t.rect(6, 0, 20, 11, "#3a3a46")
    t.rect(8, 2, 16, 7, "#5a7a8a")
    line_pts = [(9, 3), (10, 3), (11, 3), (9, 4)]
    for x, y in line_pts:
        t.set(x, y, "#a8c8d4")  # screen glare
    t.set(23, 9, "#e04040")
    t.outline_colored(-1.1)
    return t


def table():
    t = Img(32, 32)
    w = ramp("#b07a44", 5)
    t.rect(2, 6, 28, 14, w[3])
    t.hline(2, 29, 6, w[4])
    for y in range(9, 19, 3):
        t.hline(2, 29, y, w[2])
    t.rect(2, 19, 28, 3, w[1])
    for x in (4, 26):
        t.rect(x, 22, 3, 9, w[1])
        t.vline(x, 22, 30, w[2])
    t.sphere(16, 7, 3, 2.4, "#e8eef6")  # vase with flowers
    t.rect(14, 7, 5, 5, "#cfe0f0")
    for x, c in ((14, "#f2587a"), (16, "#ffd25a"), (18, "#b48cf0")):
        t.set(x, 3, c)
        t.vline(x, 4, 6, "#4f9e3a")
    t.outline_colored(-1.1)
    return t


def fountain():
    """Three-quarter view stone fountain: a round basin with a dressed rim and
    a coursed front wall, rippling water, a fluted column and an upper bowl
    that spills a ring of spray. 64x48 (4 x 3 tiles)."""
    t = Img(64, 48)
    st = ramp("#c4bca8", 6)
    wa = ramp("#4a9cc0", 6)
    cx, cy = 32, 27
    # front wall of the basin (seen below the rim)
    for x in range(2, 62):
        dx = (x + 0.5 - cx) / 30
        if abs(dx) > 1:
            continue
        top = cy + round(13 * (1 - dx * dx) ** 0.5)
        for y in range(cy, top + 9):
            c = st[2] if x < 44 else st[1]
            if (y - cy) % 4 == 3:
                c = st[0]  # mortar course
            elif (x + ((y - cy) // 4) * 5) % 10 == 0:
                c = st[1]
            t.set(x, y, c)
        t.set(x, top + 9, st[0])
    # rim: outer stone ring, then water
    t.ellipse(cx, cy, 30, 13, st[3])
    t.ellipse(cx - 0.5, cy - 0.6, 29, 12, st[4])
    t.ellipse(cx, cy + 0.6, 26.5, 10.2, st[1])  # inner lip shadow
    t.ellipse(cx, cy + 1, 25.5, 9.4, wa[2])
    t.ellipse(cx - 2, cy - 0.5, 21, 6.5, wa[3])
    for i, (rx, ry) in enumerate(((18, 6.5), (11, 4))):  # ripple rings
        for a in range(0, 360, 9):
            import math as _m
            x = cx + _m.cos(_m.radians(a)) * rx
            y = cy + 2 + _m.sin(_m.radians(a)) * ry
            if (a // 9 + i) % 3:
                t.set(int(x), int(y), wa[4])
    for x, y in ((14, 25), (19, 23), (44, 24), (48, 27), (22, 32)):  # sparkles
        t.hline(x, x + 1, y, "#e8f8fc")
    # column and its shadow on the water
    t.ellipse(cx + 3, cy + 5, 5, 2, wa[1])
    t.rect(cx - 3, 14, 6, 16, st[3])
    t.vline(cx - 3, 14, 29, st[5])
    t.vline(cx - 1, 15, 29, st[2])  # flutes
    t.vline(cx + 1, 15, 29, st[2])
    t.vline(cx + 2, 14, 29, st[1])
    t.ellipse(cx, 30, 5, 1.6, st[2])  # foot
    # upper bowl
    t.ellipse(cx, 14, 11, 4, st[1])
    t.ellipse(cx, 13, 11, 3.6, st[4])
    t.ellipse(cx, 13.4, 9, 2.4, wa[2])
    t.ellipse(cx - 1, 13, 6, 1.4, wa[4])
    for x in range(cx - 10, cx + 11):  # bowl underside band
        t.set(x, 17 if abs(x - cx) < 9 else 16, st[0])
    # spout and falling water
    t.rect(cx - 1, 5, 2, 8, "#d8f2f8")
    t.set(cx - 1, 4, "#ffffff")
    for dx, y0 in ((-5, 5), (5, 5), (-8, 7), (8, 7)):  # spray arcs
        x = cx + dx
        t.set(x, y0, "#e8f8fc")
        t.set(x + (1 if dx > 0 else -1), y0 + 1, "#c8ecf4")
    for x in (cx - 11, cx + 11):  # curtains of water from the bowl lip
        for y in range(15, 26):
            if (y + x) % 3:
                t.set(x + (1 if x > cx else -1) * ((y - 15) // 5), y, "#b8e4f0")
    t.outline_colored(-1.3)
    return t


def notice_board():
    t = Img(32, 32)
    w = ramp("#9a6a3a", 5)
    for x in (3, 26):
        t.rect(x, 10, 3, 22, w[1])
        t.vline(x, 10, 31, w[3])
    t.rect(1, 1, 30, 4, "#a8473a")  # little roof
    t.hline(1, 30, 1, "#c8604a")
    t.rect(1, 5, 30, 17, w[2])
    t.rect(3, 7, 26, 13, "#c89a62")
    for x, y, c in [(5, 8, "#f6eedc"), (14, 8, "#f6e0b0"), (21, 11, "#fbf6ea"), (8, 13, "#e8d8b8")]:
        t.rect(x, y, 7, 6, c)
        t.set(x + 3, y, "#d0403a")  # pin
        t.hline(x + 1, x + 5, y + 2, "#a8a090")
        t.hline(x + 1, x + 4, y + 4, "#a8a090")
    t.outline_colored(-1.1)
    return t


def window_in():
    """Interior window on the back wall, 16x32: frame, sky, curtains."""
    t = Img(16, 32)
    frame = ramp("#e8d4b0", 5)
    t.rect(1, 4, 14, 20, frame[2])
    glass = ramp("#9ad0f0", 5)
    for y in range(6, 22):
        for x in range(3, 13):
            c = glass[3] if y < 11 else glass[2] if y < 17 else glass[1]
            if (x + y) % 11 in (0, 1) and y < 18:
                c = glass[4]
            t.set(x, y, c)
    t.vline(8, 6, 21, frame[2])
    t.hline(3, 12, 13, frame[2])
    t.rect(0, 22, 16, 3, frame[3])  # sill
    t.hline(0, 15, 24, frame[0])
    cur = ramp("#d0604a", 5)
    for x0 in (1, 12):  # curtains
        t.rect(x0, 3, 3, 18, cur[2])
        t.vline(x0 + 1, 4, 20, cur[3])
    t.rect(0, 2, 16, 2, "#7a4a28")  # rod
    t.outline_colored(-1.1)
    return t


def fireplace():
    """Brick fireplace, 32x48: chimney breast on the wall, hearth on the floor."""
    t = Img(32, 48)
    brick = ramp("#b05a40", 5)
    t.rect(2, 0, 28, 40, brick[2])
    for y in range(0, 40, 4):
        t.hline(2, 29, y + 3, brick[0])
        off = 0 if (y // 4) % 2 == 0 else 4
        for x in range(2 + off, 30, 8):
            t.vline(x, y, y + 2, brick[0])
            t.set(x + 1, y, brick[3])
    t.rect(0, 22, 32, 4, "#8a8a98")  # mantel
    t.hline(0, 31, 22, "#b8b8c4")
    t.rect(7, 27, 18, 13, "#2a1a14")  # firebox
    t.sphere(16, 36, 6, 3.6, "#ff9a2a")
    t.sphere(16, 35, 4, 3, "#ffd24a")
    t.sphere(16, 34, 2, 2, "#fff6c0")
    t.hline(9, 22, 39, "#5a3420")  # logs
    t.rect(0, 40, 32, 8, "#8a8a98")  # stone hearth
    t.hline(0, 31, 40, "#b8b8c4")
    for x in range(0, 32, 8):
        t.vline(x, 41, 47, "#6a6a78")
    t.set(6, 18, "#e8d0a0")  # candle on the mantel
    t.vline(6, 19, 21, "#f4ecdc")
    t.outline_colored(-1.1)
    return t


def painting():
    t = Img(16, 16)
    t.rect(1, 2, 14, 12, "#c89040")
    t.rect(3, 4, 10, 8, "#8ac0e8")
    t.rect(3, 9, 10, 3, "#5aa64c")  # little landscape
    t.sphere(10, 6, 1.4, 1.4, "#ffe070")
    t.set(5, 8, "#3a7a2c")
    t.set(6, 7, "#3a7a2c")
    t.outline_colored(-1.1)
    return t


def rug_large():
    """3x2 woven rug with a border and a diamond motif."""
    t = Img(48, 32)
    red = ramp("#9a3a3e", 5)
    gold = "#e0b050"
    t.rect(1, 1, 46, 30, red[2])
    t.rect(1, 1, 46, 2, gold)
    t.rect(1, 29, 46, 2, gold)
    t.rect(3, 4, 42, 24, red[1])
    t.rect(5, 6, 38, 20, red[2])
    for i in range(9):  # central diamond
        t.hline(24 - i * 2, 23 + i * 2, 7 + i, red[3])
        t.hline(24 - i * 2, 23 + i * 2, 24 - i, red[3])
    t.rect(22, 14, 4, 4, gold)
    for x in range(1, 47, 3):  # fringe
        t.set(x, 0, "#f0e0c0")
        t.set(x, 31, "#f0e0c0")
    return t


def shadow():
    t = Img(12, 4)
    t.ellipse(6, 2, 6, 2, (0, 0, 0, 80))
    return t


__all__ = ["shade"]
