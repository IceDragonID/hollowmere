"""Bold tool icons (the look from hotbar_study.py), redrawn to fit the game's
16x16 item grid so every item shares one pixel size.

Shapes are authored on a 24x24 design grid, rasterized at 4x (96px), then
resampled to a 14x14 body (majority color per target pixel), and finished
with a top-left bevel, a dark ink outline and a soft shadow.

icon(kind, tier) -> finished 16x16 Img (marked .finished so item_icons
doesn't outline it again). Kinds: Hoe, WateringCan, Axe, Pickaxe, Scythe,
Rod, Pan, MilkPail, Shears, DynamiteStick, DynamiteBundle, BlastingCharge."""
from collections import Counter

from pixel import Img, ramp, tone
from tool_art import TIER_METAL

INK = "#302738"
K = 4  # supersampling of the 24px design grid
G = 24  # design grid size
BODY = 14  # resampled body size inside the 16px icon


# ---------------------------------------------------------------- hi-res drawing helpers (24px coords)

def P(t, pts, c):
    """Filled polygon."""
    pts = [(x * K, y * K) for x, y in pts]
    ys = [p[1] for p in pts]
    for Y in range(max(0, int(min(ys))), min(t.h, int(max(ys)) + 1)):
        yc = Y + 0.5
        xs = []
        for (x1, y1), (x2, y2) in zip(pts, pts[1:] + pts[:1]):
            if min(y1, y2) <= yc < max(y1, y2):
                xs.append(x1 + (yc - y1) * (x2 - x1) / (y2 - y1))
        xs.sort()
        for a, b in zip(xs[::2], xs[1::2]):
            for X in range(max(0, int(a)), min(t.w, int(b) + 1)):
                if a <= X + 0.5 < b:
                    t.set(X, Y, c)


def E(t, cx, cy, rx, ry, c):
    """Filled ellipse (c=None cuts a hole)."""
    for Y in range(max(0, int((cy - ry - 1) * K)), min(t.h, int((cy + ry + 1) * K))):
        for X in range(max(0, int((cx - rx - 1) * K)), min(t.w, int((cx + rx + 1) * K))):
            dx, dy = ((X + 0.5) / K - cx) / rx, ((Y + 0.5) / K - cy) / ry
            if dx * dx + dy * dy <= 1:
                t.set(X, Y, c)


def R(t, x, y, w, h, c):
    for Y in range(int(y * K), int((y + h) * K)):
        for X in range(int(x * K), int((x + w) * K)):
            t.set(X, Y, c)


def H(t, x0, x1, y, c):
    R(t, x0, y, x1 - x0 + 1, 1, c)


def V(t, x, y0, y1, c):
    R(t, x, y0, 1, y1 - y0 + 1, c)


def S(t, x, y, c):
    R(t, x, y, 1, 1, c)


def bar(t, x0, y0, x1, y1, w, c):
    """Straight thick stroke from (x0,y0) to (x1,y1), width w."""
    dx, dy = x1 - x0, y1 - y0
    n = (dx * dx + dy * dy) ** 0.5
    ox, oy = -dy / n * w / 2, dx / n * w / 2
    P(t, [(x0 + ox, y0 + oy), (x1 + ox, y1 + oy), (x1 - ox, y1 - oy), (x0 - ox, y0 - oy)], c)


# ---------------------------------------------------------------- shapes

def handle(t, wood, tier, m):
    """The shared diagonal haft: bottom-left to the head at top-right."""
    P(t, [(2, 19), (14, 6), (17, 8), (5, 22), (2, 22)], wood[1])
    P(t, [(2, 19), (14, 6), (15, 7), (4, 21), (2, 21)], wood[3])
    for x, y in ((4, 19), (5, 18), (6, 17), (8, 15), (9, 14), (10, 13)):
        S(t, x, y, wood[4])
    if tier >= 3:  # metal ferrules on better tools
        P(t, [(4, 17), (5, 16), (8, 18), (7, 19)], m[3])
    if tier >= 4:
        P(t, [(8, 12), (9, 11), (12, 13), (11, 14)], m[3])


def draw(t, kind, tier):
    m = ramp(TIER_METAL[tier], 5)
    wood = ramp("#a4693f" if tier < 5 else "#69435d", 5)
    if kind == "Pickaxe":
        P(t, [(11, 6), (14, 6), (10, 22), (7, 22)], wood[1])
        P(t, [(11, 7), (13, 7), (9, 21), (8, 21)], wood[3])
        if tier >= 3:
            H(t, 9, 11, 16, m[1])
        if tier >= 4:
            H(t, 8, 10, 19, m[3])
        P(t, [(1, 11), (4, 7), (8, 4), (12, 3), (16, 4), (20, 6), (23, 10), (18, 8), (14, 7), (10, 7), (6, 8)], m[2])
        P(t, [(2, 10), (6, 6), (10, 4), (14, 4), (18, 6), (12, 5), (8, 6)], m[4])
        P(t, [(13, 6), (17, 6), (21, 9), (16, 7), (13, 8)], m[1])
        R(t, 11, 4, 3, 4, m[1])
        H(t, 11, 13, 4, m[3])
    elif kind == "Axe":
        handle(t, wood, tier, m)
        P(t, [(9, 5), (12, 2), (15, 4), (18, 4), (21, 2), (23, 5), (22, 10), (20, 13), (16, 16), (13, 17), (14, 12), (15, 10), (13, 8)], m[2])
        P(t, [(21, 3), (23, 5), (22, 10), (20, 13), (16, 16), (13, 17), (16, 13), (19, 10), (21, 6)], m[4])
        P(t, [(9, 5), (12, 2), (15, 4), (13, 7)], m[1])
        H(t, 14, 17, 5, m[3])
    elif kind == "Hoe":
        handle(t, wood, tier, m)
        P(t, [(12, 6), (14, 3), (17, 3), (19, 5), (19, 10), (17, 10), (17, 6), (15, 5)], m[1])
        H(t, 14, 16, 3, m[4])
        P(t, [(15, 10), (19, 9), (23, 13), (18, 18), (12, 13)], m[2])
        P(t, [(12, 13), (18, 16), (23, 12), (23, 14), (18, 19)], m[4])
    elif kind == "Scythe":
        # A long curved blade sweeping left from the top of the snath: one-sided
        # and hooked at the tip, so it can't be mistaken for a pickaxe.
        handle(t, wood, tier, m)
        P(t, [(17, 7), (14, 2.5), (9, 0.6), (4, 1), (0.5, 3.5), (0, 7.5), (3, 6), (7, 4.6), (12, 5), (15, 8.5)], m[2])
        P(t, [(14, 2.6), (9, 0.8), (4, 1.2), (0.6, 3.6), (0.4, 5.6), (4, 3), (9, 2.6), (13, 4)], m[4])  # honed edge
        P(t, [(0, 7.5), (3, 6), (7, 4.6), (12, 5), (15, 8.5), (12, 6.6), (7, 6.2), (3, 7.4)], m[1])
        R(t, 13.5, 5.5, 3.2, 3.2, m[1])  # socket ring
    elif kind == "WateringCan":
        E(t, 5, 11, 4, 7, m[2])
        E(t, 5, 11, 2, 4, None)
        P(t, [(12, 14), (20, 7), (21, 9), (16, 17), (12, 18)], m[2])
        E(t, 20, 7, 2, 2, m[4])
        R(t, 6, 8, 9, 10, m[2])
        E(t, 10, 18, 5, 2, m[1])
        E(t, 10, 8, 5, 2, m[4])
        E(t, 10, 8, 3, 1, m[0])
        V(t, 7, 11, 17, m[3])
        V(t, 14, 10, 17, m[1])
        H(t, 7, 13, 17, m[0])
        if tier >= 3:
            H(t, 8, 13, 13, m[1])
            H(t, 8, 12, 14, m[3])
    elif kind == "Pan":
        E(t, 12, 14, 10, 6, m[1])
        E(t, 12, 12, 10, 5, m[3])
        E(t, 12, 12, 8, 3, m[0])
        E(t, 12, 13, 5, 2, m[2])
        H(t, 4, 8, 10, m[4])
        for x in range(tier):  # more gold flecks on better pans
            E(t, 10.5 + 2 * x, 12.5 + x % 2, 0.7, 0.7, "#ffe7a1")
    elif kind == "Rod":
        pole = ramp({1: "#ac8349", 2: "#509997", 5: "#c16fa4"}[tier], 5)
        P(t, [(2, 20), (6, 13), (11, 6), (16, 3), (21, 3), (16, 5), (12, 8), (8, 15), (5, 22)], pole[2])
        P(t, [(2, 20), (6, 14), (8, 15), (5, 22)], wood[2])
        E(t, 8, 16, 3, 3, m[0])  # reel
        E(t, 8, 16, 2, 2, m[3])
        bar(t, 20.6, 3, 20.6, 14.5, 1.8, "#d8d0c0")  # line
        E(t, 20.6, 16.5, 2.6, 2.6, "#c8463e")  # bobber
        R(t, 18.2, 16.6, 4.8, 1.8, "#f2e8cc")
    elif kind == "MilkPail":
        m = ramp(TIER_METAL[3], 5)  # one steel pail, no upgrades
        E(t, 12, 9, 8, 8.2, m[0])  # wire bail handle
        E(t, 12, 9, 6.2, 6.4, None)
        P(t, [(4, 9), (20, 9), (18, 20), (15, 22), (8, 21), (6, 19)], m[2])
        E(t, 12, 9, 8, 3, m[4])
        E(t, 12, 9, 6, 2, "#f6f2ea")  # milk inside
        V(t, 8, 12, 17, m[3])
        H(t, 8, 17, 18, m[1])
    elif kind == "Shears":
        # Sheep shears, slightly open: a thick U-shaped spring bow at the
        # bottom-left, two grips, and two broad blades spreading into a V.
        ms = ramp(TIER_METAL[3], 5)
        bow = "#965141"
        E(t, 5, 18, 4.6, 4.6, bow)
        E(t, 5, 18, 2.2, 2.2, None)
        P(t, [(5, 18), (9.6, 13.4), (10.6, 16.4)], None)  # open the U toward the blades
        bar(t, 6.4, 14.2, 11, 10, 3, bow)  # upper grip
        bar(t, 9.6, 17.6, 14, 13.2, 3, "#7a3e32")  # lower grip
        P(t, [(9.6, 8.6), (12.6, 11.4), (21, 1.2), (17.4, 1.4)], ms[3])  # upper blade
        P(t, [(13, 12.2), (15.6, 14.8), (23.6, 8.4), (22.4, 5.6)], ms[2])  # lower blade
        bar(t, 11.2, 9.4, 19, 1.6, 1.2, ms[4])  # edge glint
    elif kind == "DynamiteStick":
        stick(t, 7, 20, 16, 7)
        fuse(t, [(16, 7), (18, 5), (19, 3), (21, 2)])
    elif kind == "DynamiteBundle":
        for x in (6, 11.5, 17):
            R(t, x - 2.5, 7, 5, 14, "#b83e3a")
            R(t, x - 2.5, 7, 1.4, 14, "#ec7262")
            R(t, x + 1.2, 7, 1.3, 14, "#7e2a34")
            E(t, x, 7, 2.5, 1.2, "#f0b8a0")  # paper end cap
        R(t, 3.5, 13, 16, 2.4, "#574353")  # binding strap
        H(t, 4, 19, 13, "#7a6474")
        fuse(t, [(11.5, 6), (12.5, 4), (14.5, 3), (16, 1.5)])
    elif kind == "BlastingCharge":
        crate = ramp("#a86a3a", 5)
        R(t, 2, 12, 20, 10, crate[2])  # crate
        H(t, 2, 21, 12, crate[4])
        H(t, 2, 21, 16, crate[1])
        H(t, 2, 21, 21, crate[0])
        R(t, 3, 17, 18, 2, "#d8b040")  # hazard stripe
        for x in range(4, 20, 4):
            P(t, [(x, 17), (x + 2, 17), (x + 1, 19), (x - 1, 19)], "#3a2a30")
        R(t, 10.8, 4, 2.4, 8, "#8a8c98")  # plunger rod
        R(t, 6, 3, 12, 2.4, "#5a5c68")  # T-handle
        H(t, 6, 17, 3, "#a8aab6")
        bar(t, 21, 14, 23, 8, 1, "#b83e3a")  # firing wire
    else:
        raise KeyError(kind)


def stick(t, x0, y0, x1, y1):
    """One red paper-wrapped stick with a cream band and a lighter end cap."""
    bar(t, x0, y0, x1, y1, 5.2, "#b83e3a")
    bar(t, x0 - 1.3, y0 - 1, x1 - 1.3, y1 - 1, 1.6, "#ec7262")  # lit side
    bar(t, x0 + 1.4, y0 + 1.2, x1 + 1.4, y1 + 1.2, 1.4, "#7e2a34")  # shade side
    mx, my = (x0 + x1) / 2, (y0 + y1) / 2
    bar(t, mx - 0.9, my + 1, mx + 0.9, my - 1, 6, "#efe0b8")  # paper label band
    E(t, x1, y1, 2.4, 2.4, "#f0b8a0")  # end cap


def fuse(t, pts):
    for (ax, ay), (bx, by) in zip(pts, pts[1:]):
        bar(t, ax, ay, bx, by, 1.9, "#e0d2a8")
    sx, sy = pts[-1]
    for dx, dy in ((0, -2.6), (2.6, 0), (0, 2.6), (-2.6, 0)):  # spark
        bar(t, sx, sy, sx + dx, sy + dy, 1.8, "#ff9a30")
    E(t, sx, sy, 1.5, 1.5, "#fff4b0")


# ---------------------------------------------------------------- resample + finish

def resample(hi):
    """96x96 -> 14x14 body: majority color per footprint, empty if mostly empty."""
    out = Img(16, 16)
    step = G * K / BODY
    for j in range(BODY):
        for i in range(BODY):
            x0, x1 = int(i * step), int((i + 1) * step)
            y0, y1 = int(j * step), int((j + 1) * step)
            cnt = Counter()
            total = 0
            for Y in range(y0, y1):
                for X in range(x0, x1):
                    total += 1
                    p = hi.px[Y][X]
                    if p is not None:
                        cnt[p] += 1
            filled = sum(cnt.values())
            if filled >= total * 0.42:
                out.px[j + 1][i + 1] = cnt.most_common(1)[0][0]
    return out


def icon(kind, tier=1):
    hi = Img(G * K, G * K)
    draw(hi, kind, tier)
    t = resample(hi)
    filled = set(t.filled())
    for x, y in filled:  # bevel the exposed top-left edges
        if (x, y - 1) not in filled and (x + 1, y) in filled:
            t.set(x, y, tone(t.get(x, y), 0.35))
    t.outline(INK)
    t.drop_shadow(1, 1, 45)
    t.finished = True
    return t
