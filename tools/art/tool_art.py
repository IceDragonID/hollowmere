"""Tool icons in five upgrade tiers, all in one consistent pose: the handle
runs diagonally from bottom-left to top-right and the working head sits at
the top-right, so every tool reads at a glance by its silhouette.

tool_icon(kind, tier) -> unfinished 16x16 Img (item_icons adds outline,
drop shadow, shine). Kinds: Hoe, WateringCan, Axe, Pickaxe, Scythe, Rod,
Pan, MilkPail, Shears. Tiers: 1 Basic, 2 Copper, 3 Iron, 4 Gold, 5 Starfall."""
from pixel import Img, ramp, tone

TIER_NAMES = {1: "Basic", 2: "Copper", 3: "Iron", 4: "Gold", 5: "Starfall"}
TIER_METAL = {1: "#8e8c98", 2: "#d27a44", 3: "#d0d4de", 4: "#f2c43a", 5: "#ee7fc0"}
WOOD = ramp("#a8693a", 5)
STARFALL_GRIP = ramp("#6a2a5a", 5)  # deep plum


def _grip(tier):
    return STARFALL_GRIP if tier == 5 else WOOD


def handle(t, x0, y0, x1, y1, tier):
    """2px-thick diagonal handle from (x0, y0) bottom-left to (x1, y1)."""
    g = _grip(tier)
    n = max(abs(x1 - x0), abs(y1 - y0))
    for i in range(n + 1):
        x = round(x0 + (x1 - x0) * i / n)
        y = round(y0 + (y1 - y0) * i / n)
        t.set(x, y, g[3])  # lit side
        t.set(x + 1, y, g[2] if i % 3 else g[1])  # shaded side + grain
        t.set(x + 1, y + 1, g[1])
    t.set(x0, y0, g[0])  # butt end
    t.set(x0 + 1, y0, g[0])


def paint(t, rows, m, edge=None):
    """rows: {y: (x0, x1)} filled with the metal ramp, lit at the top-left."""
    ys = sorted(rows)
    for y in ys:
        x0, x1 = rows[y]
        for x in range(x0, x1 + 1):
            k = (x - x0) / max(1, x1 - x0) * 0.5 + (y - ys[0]) / max(1, ys[-1] - ys[0]) * 0.5
            t.set(x, y, m[4] if k < 0.12 else m[3] if k < 0.4 else m[2] if k < 0.7 else m[1])
    for x, y in edge or []:
        t.set(x, y, m[4])


def poly(t, pts, m, edge=None):
    """Fills a polygon with the metal ramp (lit toward the top-left) and
    brightens the `edge` segment (the cutting edge)."""
    xs = [p[0] for p in pts]
    ys = [p[1] for p in pts]
    for y in range(min(ys), max(ys) + 1):
        for x in range(min(xs), max(xs) + 1):
            inside = False
            j = len(pts) - 1
            for i in range(len(pts)):
                xi, yi = pts[i]
                xj, yj = pts[j]
                if (yi > y + 0.5) != (yj > y + 0.5) and x + 0.5 < (xj - xi) * (y + 0.5 - yi) / (yj - yi) + xi:
                    inside = not inside
                j = i
            if inside:
                k = ((x - min(xs)) + (y - min(ys))) / max(1, (max(xs) - min(xs)) + (max(ys) - min(ys)))
                t.set(x, y, m[3] if k < 0.35 else m[2] if k < 0.65 else m[1])
    if edge:
        (x0, y0), (x1, y1) = edge
        n = max(abs(x1 - x0), abs(y1 - y0), 1)
        for i in range(n + 1):
            t.set(round(x0 + (x1 - x0) * i / n), round(y0 + (y1 - y0) * i / n), m[4])


# ---------------------------------------------------------------- smooth heads
# Heads are regions in polar coordinates around a pivot near the bottom-left
# corner, so they sit perpendicular to the diagonal handle. Each pixel is
# supersampled 4x4 and filled when it is at least half covered, which keeps
# curves clean instead of jagged.
PIVOT = (2.5, 13.5)
import math as _m


def _region(t, inside, shade_fn, sub=4):
    for y in range(16):
        for x in range(16):
            hits = 0
            for sy in range(sub):
                for sx in range(sub):
                    px, py = x + (sx + 0.5) / sub, y + (sy + 0.5) / sub
                    if inside(px, py):
                        hits += 1
            if hits * 2 >= sub * sub:
                t.set(x, y, shade_fn(x + 0.5, y + 0.5))


def _polar(px, py):
    dx, dy = px - PIVOT[0], py - PIVOT[1]
    return _m.hypot(dx, dy), _m.degrees(_m.atan2(dy, dx))  # angle: -90 up, 0 right


def slim_handle(t, tier, length=9.5):
    """Wooden shaft from the pivot toward the top-right (-45 deg)."""
    g = _grip(tier)
    def inside(px, py):
        r, a = _polar(px, py)
        # distance from the -45 deg line through the pivot
        dx, dy = px - PIVOT[0], py - PIVOT[1]
        off = (dx + dy) / _m.sqrt(2)
        return abs(off) <= 1.05 and 0.6 <= r <= length
    def shade(px, py):
        dx, dy = px - PIVOT[0], py - PIVOT[1]
        off = (dx + dy) / _m.sqrt(2)
        return g[3] if off < -0.3 else g[2] if off < 0.4 else g[1]
    _region(t, inside, shade)
    t.set(2, 13, g[0])  # butt cap


def metal_shade(m, rmin, rmax):
    """Lit from the top-left: the outer rim is brightest."""
    def shade(px, py):
        r, a = _polar(px, py)
        k = (r - rmin) / max(0.1, rmax - rmin)  # 0 inner -> 1 outer
        lift = -(a + 45) / 90  # toward the upper-left tip gets a touch brighter
        v = k * 0.75 + lift * 0.25
        return m[4] if v > 0.82 else m[3] if v > 0.55 else m[2] if v > 0.28 else m[1]
    return shade


def pickaxe(tier):
    t = Img(16, 16)
    m = ramp(TIER_METAL[tier], 5)
    slim_handle(t, tier, 9.2)
    # crescent head across the handle tip, tapering to two points
    def inside(px, py):
        r, a = _polar(px, py)
        if a < -96 or a > 6:
            return False
        taper = 1 - (abs(a + 45) / 51) ** 2  # 1 in the middle, 0 at the tips
        half = 0.35 + 1.25 * taper
        return abs(r - 10.9) <= half
    _region(t, inside, metal_shade(m, 9.6, 12.2))
    return t


def axe(tier):
    t = Img(16, 16)
    m = ramp(TIER_METAL[tier], 5)
    slim_handle(t, tier, 11.2)
    # blade on the upper-left side of the shaft, flaring toward its edge
    def blade(px, py):
        r, a = _polar(px, py)
        if a < -98 or a > -52:
            return False
        flare = (-52 - a) / 46  # 0 at the shaft, 1 at the cutting edge
        return abs(r - 9.8) <= 1.4 + 1.6 * flare
    def poll(px, py):
        r, a = _polar(px, py)
        return -40 <= a <= -31 and 8.9 <= r <= 10.9
    edge = ramp(TIER_METAL[tier], 5)[4]
    def shade(px, py):
        r, a = _polar(px, py)
        if a < -92:
            return edge  # bright sharpened edge
        return metal_shade(m, 8, 12)(px, py)
    _region(t, lambda x, y: blade(x, y) or poll(x, y), shade)
    return t


def hoe(tier):
    t = Img(16, 16)
    m = ramp(TIER_METAL[tier], 5)
    slim_handle(t, tier, 10.4)
    # long flat blade turned down to the lower-right, square-ended
    def inside(px, py):
        r, a = _polar(px, py)
        return -47 <= a <= -3 and 9.7 <= r <= 13.3
    def shade(px, py):
        r, a = _polar(px, py)
        if a > -8:
            return m[4]  # working edge
        return metal_shade(m, 9.7, 13.3)(px, py)
    _region(t, inside, shade)
    return t


def scythe(tier):
    t = Img(16, 16)
    m = ramp(TIER_METAL[tier], 5)
    slim_handle(t, tier, 11.6)
    g = _grip(tier)
    t.set(5, 11, g[0])  # side grip
    t.set(4, 11, g[2])
    # thin sweeping blade to the upper-left, sharp tip, bright inner edge
    def inside(px, py):
        r, a = _polar(px, py)
        if a < -128 or a > -44:
            return False
        taper = (a + 128) / 84  # 0 at the tip, 1 at the shaft
        return 11.2 - 0.2 <= r <= 11.2 + 0.4 + 1.3 * taper
    def shade(px, py):
        r, a = _polar(px, py)
        return m[4] if r < 11.6 else metal_shade(m, 11.0, 13.0)(px, py)
    _region(t, inside, shade)
    return t


def watering_can(tier):
    t = Img(16, 16)
    m = ramp(TIER_METAL[tier], 5)
    t.rect(2, 7, 9, 7, m[2])  # body
    t.rect(2, 7, 9, 2, m[3])
    t.vline(2, 7, 13, m[4])
    t.vline(10, 8, 13, m[1])
    t.hline(2, 10, 13, m[0])
    t.hline(3, 9, 10, m[1])  # band
    for i in range(5):  # spout rising to the right
        t.set(11 + i, 11 - i, m[2])
        t.set(11 + i, 12 - i, m[1])
    t.rect(14, 5, 2, 2, m[3])  # rose
    for x, y in [(3, 6), (4, 4), (5, 3), (6, 3), (7, 3), (8, 4), (9, 6)]:  # carry handle
        t.set(x, y, m[1])
    t.set(5, 4, m[3])
    return t


def rod(tier):
    t = Img(16, 16)
    pole = {1: "#cfa84a", 2: "#5a9a9a", 5: TIER_METAL[5]}.get(tier, "#cfa84a")
    p = ramp(pole, 5)
    for i in range(13):  # long pole, nodes every few pixels on bamboo
        x, y = 1 + i, 14 - i
        t.set(x, y, p[3] if (i % 4 or tier > 1) else p[1])
        t.set(x + 1, y, p[1])
    t.rect(2, 11, 2, 3, "#5a3a22")  # cork grip
    t.set(4, 10, "#c8c8d0")  # reel
    t.set(5, 10, "#9a9aa8")
    t.set(4, 11, "#9a9aa8")
    for y in range(2, 12):  # line hanging from the tip
        t.set(15, y, (232, 238, 246, 200))
    t.set(15, 12, "#e04040")  # bobber
    t.set(15, 13, "#ffffff")
    return t


def pan(tier):
    """Gold pan (shallow dish) for panning rivers. Tiers 1-5."""
    t = Img(16, 16)
    m = ramp(TIER_METAL[tier] if tier > 1 else "#b8783a", 5)
    t.sphere(8, 9, 7, 4, m[2])
    t.sphere(8, 8.5, 5, 2.6, m[0])  # inside of the dish
    t.sphere(8, 9.5, 3, 1.4, m[1])
    t.hline(2, 13, 6, m[4])  # lit rim
    t.set(9, 9, "#ffe070")  # a fleck of gold
    return t


def milk_pail():
    t = Img(16, 16)
    m = ramp("#a8a8b4", 5)
    for y in range(5, 15):  # bucket narrowing to the bottom
        w = 5 - (y - 5) // 4
        t.hline(8 - w, 7 + w, y, m[2] if y > 6 else m[3])
        t.set(8 - w, y, m[4])
        t.set(7 + w, y, m[1])
    t.hline(3, 12, 5, m[4])
    t.hline(4, 11, 8, m[1])  # bands
    t.hline(5, 10, 12, m[1])
    for x, y in [(3, 4), (4, 2), (6, 1), (9, 1), (11, 2), (12, 4)]:  # wire handle
        t.set(x, y, m[0])
    return t


def shears():
    t = Img(16, 16)
    m = ramp("#c8ccd8", 5)
    poly(t, [(7, 8), (15, 0), (15, 2), (9, 10)], m, edge=((9, 10), (15, 2)))  # closed blades
    for i in range(6):
        t.set(9 + i, 7 - i, m[1])  # the line between the two blades
    t.rect(7, 8, 2, 2, "#5a5a68")  # pivot screw
    for cx, cy in ((4, 9), (7, 13)):  # finger loops
        for a in range(12):
            import math
            t.set(round(cx + math.cos(a / 12 * 6.283) * 2.2), round(cy + math.sin(a / 12 * 6.283) * 2.2), "#c84a3a")
    return t


KINDS = {"Hoe": hoe, "WateringCan": watering_can, "Axe": axe, "Pickaxe": pickaxe, "Scythe": scythe, "Rod": rod, "Pan": pan}


def tool_icon(kind, tier=1):
    """Item icons use the bold style (tool_bold.py); the older drawings below
    stay available for anything that still wants the slim look."""
    import tool_bold
    return tool_bold.icon(kind, tier)


def slim_tool_icon(kind, tier=1):
    if kind == "MilkPail":
        return milk_pail()
    if kind == "Shears":
        return shears()
    return KINDS[kind](tier)
