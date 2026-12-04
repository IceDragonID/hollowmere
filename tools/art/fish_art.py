"""Phase 8 fishing art, all original to Hollowmere.

Fish icons come from one parametric drawer: a body profile (classic, deep,
slim, torpedo, long, eel, flat, ...), a back/belly two-tone with a highlight,
a pattern (bars, spots, lateral line, scales...), fins and a tail shape, plus
per-species extras (whiskers, bills, sails, glow spots). Every fish has its
own look in FISH so they read apart at 16x16.

Also: crabs, shrimp and friends, trash, bait tins, tackle, the crab pot
(item + water tiles), the bobber and the minigame's fish / treasure icons."""
import math

from pixel import Img, ramp, tone, shade, hexc

import item_icons

C = 8  # body centerline row


def _lerp_profile(points, t):
    for i in range(len(points) - 1):
        t0, u0, d0 = points[i]
        t1, u1, d1 = points[i + 1]
        if t0 <= t <= t1:
            k = (t - t0) / (t1 - t0) if t1 > t0 else 0
            k = k * k * (3 - 2 * k)
            return u0 + (u1 - u0) * k, d0 + (d1 - d0) * k
    return points[-1][1], points[-1][2]


PROFILES = {
    "classic": [(0, 0.8, 0.8), (0.14, 2.5, 2.2), (0.38, 3.5, 3.1), (0.68, 2.6, 2.2), (0.9, 1.2, 1.0), (1, 0.9, 0.8)],
    "deep": [(0, 1.2, 1.0), (0.14, 3.6, 3.0), (0.42, 5.0, 4.2), (0.72, 3.6, 3.0), (0.92, 1.4, 1.2), (1, 1.0, 1.0)],
    "slim": [(0, 0.7, 0.6), (0.16, 1.8, 1.6), (0.42, 2.4, 2.1), (0.78, 1.5, 1.3), (1, 0.7, 0.6)],
    "torpedo": [(0, 1.0, 1.0), (0.15, 2.9, 2.6), (0.45, 3.8, 3.5), (0.8, 2.0, 1.8), (1, 0.6, 0.6)],
    "long": [(0, 0.5, 0.6), (0.1, 1.3, 1.3), (0.3, 1.9, 1.9), (0.72, 2.1, 1.9), (0.92, 1.5, 1.3), (1, 0.8, 0.8)],
    "cat": [(0, 1.6, 1.4), (0.12, 2.8, 2.6), (0.35, 3.1, 2.9), (0.7, 2.3, 2.0), (0.92, 1.4, 1.2), (1, 1.1, 1.0)],
    "stout": [(0, 1.4, 1.2), (0.16, 3.0, 2.8), (0.45, 3.6, 3.4), (0.75, 2.4, 2.2), (1, 1.2, 1.0)],
}


def _body_mask(spec):
    """{(x, y): v} for body pixels, v = 0 at the back .. 1 at the belly, and
    the centerline per column."""
    shape = spec.get("shape", "classic")
    x0, x1 = spec.get("x0", 1), spec.get("x1", 12)
    prof = PROFILES.get(shape, PROFILES["classic"])
    scale = spec.get("height", 1.0)
    mask = {}
    center = {}
    for x in range(x0, x1 + 1):
        t = (x - x0) / max(1, x1 - x0)
        up, dn = _lerp_profile(prof, t)
        up *= scale
        dn *= scale
        cy = C + spec.get("tilt", 0) * (t - 0.5)
        if shape == "eel":
            cy = C + 1 + math.sin(t * math.pi * 1.6 + 0.3) * 2.2 - t * 1.5
            up = dn = 1.25 if t < 0.8 else max(0.45, 1.25 - (t - 0.8) * 4)
            if t < 0.08:
                up = dn = 0.9
        center[x] = cy
        for y in range(0, 16):
            yc = y + 0.5
            if cy - up <= yc <= cy + dn:
                v = (yc - (cy - up)) / max(0.1, up + dn)
                mask[(x, y)] = v
    return mask, center


def _fill_body(t, spec, mask):
    back = ramp(spec["back"], 5)
    belly = ramp(spec["belly"], 5)
    split = spec.get("split", 0.55)
    for (x, y), v in mask.items():
        if v < 0.18:
            c = back[1]
        elif v < 0.36:
            c = back[3] if (x + y) % 2 == 0 and v < 0.26 else back[2]
        elif v < split:
            c = back[2] if v < split - 0.08 else (belly[2] if (x + y) % 2 else back[2])
        elif v < 0.85:
            c = belly[3] if v < split + 0.15 else belly[2]
        else:
            c = belly[1]
        if spec.get("translucent"):
            c = hexc(c, 200)
        t.set(x, y, c)


def _pattern(t, spec, mask, center):
    kind = spec.get("pattern")
    if not kind:
        return
    pc = spec.get("pc", tone(spec["back"], -0.8))
    x0, x1 = spec.get("x0", 1), spec.get("x1", 12)
    for (x, y), v in mask.items():
        tt = (x - x0) / max(1, x1 - x0)
        if tt < 0.2 or tt > 0.95:
            continue
        hit = False
        if kind == "bars":  # vertical bands down the back
            hit = (x - x0) % 3 == 0 and v < 0.7
        elif kind == "wide_bars":
            hit = (x - x0) % 4 in (0, 1) and v < 0.75
        elif kind == "spots":
            hit = (x * 7 + y * 13) % 9 == 0 and 0.12 < v < 0.75
        elif kind == "spots_red":
            if (x * 5 + y * 11) % 8 == 0 and 0.15 < v < 0.7:
                t.set(x, y, "#e84a3a" if (x + y) % 2 else "#f0c040")
            continue
        elif kind == "lateral":
            hit = abs(y + 0.5 - center[x]) < 0.6
        elif kind == "lateral_wide":
            hit = abs(y + 0.5 - (center[x] - 0.2)) < 1.0
        elif kind == "scales":
            hit = (x + (y % 2)) % 2 == 0 and 0.15 < v < 0.8 and (y % 2 == 0)
        elif kind == "wavy":
            hit = v < 0.42 and ((x + int(math.sin(y) * 2)) % 3 == 0)
        elif kind == "speckle":
            hit = (x * 3 + y * 7) % 5 == 0 and v < 0.85
        elif kind == "blotch":
            hit = abs(y + 0.5 - center[x]) < 1.0 and (x - x0) % 3 != 2
        elif kind == "koi":
            if ((x - 4) ** 2 + (y - 6) ** 2 < 5) or ((x - 8) ** 2 + (y - 7) ** 2 < 4 and v < 0.6):
                t.set(x, y, "#e8401e" if (x + y) % 5 else "#c8301a")
            elif (x - 10) ** 2 + (y - 6) ** 2 < 2:
                t.set(x, y, "#1e1a22")
            continue
        elif kind == "rainbow":
            band = ["#f06a6a", "#f0c040", "#6ad06a", "#4aa8f0", "#a87af0"]
            i = int(v * 5)
            if 0 <= i < 5:
                t.set(x, y, band[i])
            continue
        if hit:
            t.set(x, y, pc)


def _tail(t, spec, center):
    x1 = spec.get("x1", 12)
    cy = center[x1]
    fin = ramp(spec.get("fin", tone(spec["back"], -0.2)), 5)
    kind = spec.get("tail", "fork")
    size = spec.get("tailsize", 1.0)
    cyi = int(cy)
    if kind == "fork":
        n = int(3 * size) + 1
        for i in range(1, n + 1):
            spread = i * 1.1
            for y in range(int(cy - spread), int(cy + spread) + 1):
                inner = abs(y + 0.5 - cy) < (i - 1.3) * 0.75  # the notch
                if not inner:
                    t.set(x1 + i, y, fin[3] if y < cy else fin[2])
    elif kind == "round":
        t.ellipse(x1 + 2, cy, 2.2 * size, 2.6 * size, fin[2])
        t.vline(x1 + 1, cyi - 1, cyi + 1, fin[1])
    elif kind == "fan":  # long flowing tail
        for i in range(1, int(4 * size) + 1):
            spread = 1 + i * 0.9
            for y in range(int(cy - spread), int(cy + spread) + 1):
                c = fin[3] if (y + i) % 3 == 0 else fin[2]
                t.set(x1 + i, y, c)
    elif kind == "lunate":  # tuna/marlin crescent
        for i in range(1, 4):
            for s in (-1, 1):
                for k in range(i):
                    t.set(x1 + i, int(cy + s * (1 + k + i * 0.4)), fin[2])
        t.set(x1 + 1, cyi, fin[1])
    elif kind == "shark":  # long upper lobe (sturgeon)
        for i in range(1, 4):
            t.set(x1 + i, int(cy - i), fin[2])
            t.set(x1 + i, int(cy - i + 1), fin[3])
        t.set(x1 + 1, cyi + 1, fin[2])
    elif kind == "none" and spec.get("shape") == "eel":
        t.set(x1 + 1, cyi, fin[2])
        t.set(x1 + 1, cyi - 1, fin[3])
    elif kind == "square":
        t.rect(x1 + 1, cyi - 2, 2, 5, fin[2])
        t.vline(x1 + 3, cyi - 3, cyi + 3, fin[3])


def _fins(t, spec, mask, center):
    x0, x1 = spec.get("x0", 1), spec.get("x1", 12)
    fin = ramp(spec.get("fin", tone(spec["back"], -0.2)), 5)
    top = {}
    bot = {}
    for (x, y) in mask:
        top[x] = min(top.get(x, 99), y)
        bot[x] = max(bot.get(x, -1), y)
    L = x1 - x0
    dorsal = spec.get("dorsal", "soft")
    if dorsal == "sail":
        for x in range(x0 + int(L * 0.15), x0 + int(L * 0.75)):
            h = 4 - abs(x - (x0 + L * 0.35)) * 0.45
            for k in range(1, max(1, int(h)) + 1):
                t.set(x, top[x] - k, fin[2] if (x + k) % 3 else fin[3])
    elif dorsal == "spiny":
        for x in range(x0 + int(L * 0.3), x0 + int(L * 0.7)):
            t.set(x, top[x] - 1, fin[2])
            if x % 2 == 0:
                t.set(x, top[x] - 2, fin[3])
    elif dorsal == "soft":
        a, b = x0 + int(L * 0.38), x0 + int(L * 0.62)
        for x in range(a, b + 1):
            h = 2 if a < x < b - 1 else 1
            for k in range(1, h + 1):
                t.set(x, top[x] - k, fin[2] if k == 1 else fin[3])
    elif dorsal == "long":  # eels, loaches
        for x in range(x0 + int(L * 0.3), x1 + 1):
            t.set(x, top[x] - 1, fin[2] if x % 2 else fin[3])
    elif dorsal == "finlets":
        a = x0 + int(L * 0.32)
        t.set(a, top[a] - 1, fin[2])
        t.set(a + 1, top[a + 1] - 1, fin[2])
        t.set(a + 1, top[a + 1] - 2, fin[3])
        for x in range(x0 + int(L * 0.7), x1, 2):
            t.set(x, top[x] - 1, fin[3])
            t.set(x, bot[x] + 1, fin[3])
    # anal fin
    if spec.get("anal", True) and spec.get("shape") != "eel":
        a = x0 + int(L * 0.66)
        t.set(a, bot[a] + 1, fin[2])
        t.set(a + 1, bot[a + 1] + 1, fin[1])
    # pectoral fin, behind the gill
    px = x0 + max(3, int(L * 0.3))
    py = int(center[px] + 1)
    if spec.get("wings"):
        for i in range(5):
            t.set(px + i, py + 1 + i // 2, fin[3] if i % 2 else fin[2])
            t.set(px + i, py + 2 + i // 2, fin[2])
    else:
        t.set(px, py, fin[3])
        t.set(px + 1, py + 1, fin[2])


def _head(t, spec, mask, center):
    x0 = spec.get("x0", 1)
    eye = spec.get("eye", "#1a1620")
    ex = x0 + spec.get("eyex", 2)
    ey = int(center[ex] - 1)
    gill = tone(spec["belly"], -0.7)
    if spec.get("gill", True) and spec.get("shape") != "eel":
        gx = x0 + spec.get("eyex", 2) + 2
        for (x, y), v in mask.items():
            if x == gx and 0.2 < v < 0.8:
                t.set(x, y, tone(spec["back"], -0.5) if v < 0.5 else gill)
    if spec.get("bigeye"):
        t.set(ex, ey, "#f4f0d8")
        t.set(ex + 1, ey, "#f4f0d8")
        t.set(ex, ey + 1, eye)
        t.set(ex + 1, ey + 1, "#f4f0d8")
    else:
        t.set(ex, ey, eye)
        t.set(ex + 1, ey, spec.get("iris", "#f0ecd8"))
    # mouth
    t.set(x0, int(center[x0] + 0.5), tone(spec["back"], -0.9))
    if spec.get("whiskers"):
        wc = spec.get("whiskers")
        cy = int(center[x0])
        for i in range(3):
            t.set(x0 - 1 + 0 * i, cy + 1 + i, wc)
        t.set(x0 + 1, cy + 2, wc)
        t.set(x0 + 1, cy + 3, wc)
        t.set(x0, cy + 4, wc)
    if spec.get("bill"):
        cy = int(center[x0])
        for i in range(1, spec["bill"] + 1):
            t.set(x0 - i, cy, tone(spec["back"], -0.3))
    if spec.get("cheek"):
        t.set(ex + 1, ey + 2, spec["cheek"])
        t.set(ex + 2, ey + 2, spec["cheek"])
        t.set(ex + 1, ey + 3, spec["cheek"])
    if spec.get("earspot"):
        t.set(ex + 2, ey + 1, spec["earspot"])
        t.set(ex + 3, ey + 1, spec["earspot"])


def _extras(t, spec, mask, center):
    if spec.get("glow"):
        for (x, y), v in mask.items():
            if (x * 7 + y * 3) % 11 == 0 and 0.2 < v < 0.7:
                t.set(x, y, spec["glow"])
    if spec.get("plates"):
        top = {}
        for (x, y) in mask:
            top[x] = min(top.get(x, 99), y)
        for x in sorted(top)[2:-2:2]:
            t.set(x, top[x], spec["plates"])
            t.set(x, int(center[x]), spec["plates"])
    if spec.get("sparkle"):
        for x, y in ((5, 6), (9, 8), (7, 10)):
            if (x, y) in mask:
                t.set(x, y, "#fffbe0")
    if spec.get("scar"):
        for i in range(3):
            t.set(6 + i, 6 + i, "#c8b8a8")
    if spec.get("crown"):
        x0 = spec.get("x0", 1)
        for i, dy in enumerate((0, -1, 0, -1)):
            t.set(x0 + 2 + i, int(center[x0 + 2]) - 4 + dy, "#f0c840")


def fish(spec):
    t = Img(16, 16)
    mask, center = _body_mask(spec)
    _tail(t, spec, center)
    _fins(t, spec, mask, center)
    _fill_body(t, spec, mask)
    _pattern(t, spec, mask, center)
    _head(t, spec, mask, center)
    _extras(t, spec, mask, center)
    return t


# ---------------------------------------------------------------- special bodies

def flatfish(body, spots, fin):
    """Flounder/halibut from above: an oval with a fringe and both eyes on top."""
    t = Img(16, 16)
    fr = ramp(fin, 5)
    t.ellipse(7.5, 8, 6.8, 4.6, fr[2])
    for x in range(1, 14, 2):
        t.set(x, 3, fr[3])
        t.set(x + 1, 12, fr[3])
    t.sphere(7.5, 8, 5.6, 3.6, body)
    for x, y in ((5, 7), (8, 9), (10, 6), (6, 10), (11, 9), (4, 9)):
        t.set(x, y, spots)
    # tail
    t.rect(13, 7, 2, 3, fr[2])
    t.vline(15, 6, 10, fr[3])
    # eyes, side by side on the upper side
    for ex in (3, 5):
        t.set(ex, 6, "#f4f0d8")
        t.set(ex, 7, "#1a1620")
    t.set(2, 9, tone(body, -0.8))
    return t


def ray(body, spots):
    t = Img(16, 16)
    r = ramp(body, 5)
    for y in range(2, 14):
        w = 6.5 - abs(y - 7.5) * 1.05
        for x in range(int(7 - w), int(7 + w) + 1):
            t.set(x, y, r[3] if y < 6 else r[2])
    t.sphere(7, 7.5, 3, 3, body)
    for x, y in ((4, 6), (10, 8), (6, 10), (9, 5), (3, 8), (11, 7)):
        t.set(x, y, spots)
    for i in range(6):  # whip tail
        t.set(9 + i, 11 + i // 2, r[1])
    t.set(6, 4, "#1a1620")
    t.set(8, 4, "#1a1620")
    return t


def puffer(body, spots, spike):
    t = Img(16, 16)
    for a in range(0, 360, 30):
        x = 7.5 + math.cos(math.radians(a)) * 6.2
        y = 8 + math.sin(math.radians(a)) * 5.8
        t.set(int(x), int(y), spike)
    t.sphere(7.5, 8, 5.4, 5.0, body)
    t.ellipse(7.5, 10.5, 3.8, 2, tone(body, 0.7))
    for x, y in ((5, 5), (8, 4), (10, 6), (6, 7), (9, 8), (4, 9)):
        t.set(x, y, spots)
    t.rect(13, 6, 2, 4, tone(body, -0.3))
    t.set(4, 6, "#f4f0d8")
    t.set(4, 7, "#1a1620")
    t.set(2, 8, "#a04020")
    t.set(2, 9, "#a04020")
    return t


def octopus():
    t = Img(16, 16)
    body = "#c8506a"
    r = ramp(body, 5)
    for i, x in enumerate((3, 5, 7, 9, 11, 13)):  # curling arms
        for k in range(5):
            xx = x + int(math.sin(k * 0.9 + i) * 1.3) - 1
            t.set(xx, 9 + k, r[2] if k % 2 else r[1])
        t.set(x - 1 + (1 if i % 2 else -1), 14, r[3])
    t.sphere(8, 6, 4.8, 4.6, body)
    t.set(6, 7, "#f8e0a0")
    t.set(10, 7, "#f8e0a0")
    t.set(6, 8, "#1a1620")
    t.set(10, 8, "#1a1620")
    for x, y in ((7, 3), (9, 4), (6, 5)):
        t.set(x, y, tone(body, 0.8))
    return t


def squid():
    t = Img(16, 16)
    body = "#e8d8e0"
    r = ramp(body, 5)
    for y in range(2, 10):  # mantle, point up
        w = min(3.2, 0.9 + (y - 2) * 0.55)
        for x in range(int(8 - w), int(8 + w) + 1):
            t.set(x, y, r[3] if x < 8 else r[2])
    t.set(5, 3, r[2])  # fins at the tip
    t.set(4, 4, r[2])
    t.set(11, 3, r[2])
    t.set(12, 4, r[2])
    for i, x in enumerate((5, 6, 8, 10, 11)):
        for k in range(4 + (i % 2) * 2):
            t.set(x + (k // 3) * (1 if x > 8 else -1), 10 + k, r[1] if k % 2 else r[2])
    for x, y in ((7, 4), (9, 6), (7, 7), (9, 3)):
        t.set(x, y, "#d88aa0")
    t.set(6, 9, "#1a1620")
    t.set(10, 9, "#1a1620")
    return t


# ---------------------------------------------------------------- every fish

FISH = {
    # ocean
    "SilverSardine": dict(shape="slim", back="#4a7aa0", belly="#e4ecf4", fin="#a0b8c8", pattern="spots", pc="#2a4a6a", x0=2, x1=11),
    "TidalHerring": dict(shape="slim", back="#3a6a7a", belly="#dce8e4", fin="#88a8b0", pattern="lateral", pc="#e8f4f8"),
    "RedSnapper": dict(shape="classic", back="#d0403a", belly="#f6aa98", fin="#e8604e", dorsal="spiny", height=1.1),
    "SaltflatFlounder": "flounder",
    "MoonEel": dict(shape="eel", back="#7a80a8", belly="#e4e8f4", fin="#a8b0d0", dorsal="long", x0=1, x1=14, tail="none", glow="#f4f8ff"),
    "SeaBream": dict(shape="deep", back="#8a98a8", belly="#eef0f4", fin="#d07080", height=0.85, dorsal="spiny"),
    "Tuna": dict(shape="torpedo", back="#24385a", belly="#dadee6", fin="#f0c040", dorsal="finlets", tail="lunate", pattern="lateral", pc="#5a7aa8"),
    "Octopus": "octopus",
    "Squid": "squid",
    "Halibut": "halibut",
    "StripedMackerel": dict(shape="slim", back="#3a8a6a", belly="#eef4ec", fin="#7ab098", pattern="wavy", pc="#173a2c", height=1.15, dorsal="finlets"),
    "Bloatpuff": "puffer",
    "Driftray": "ray",
    "Coralfin": dict(shape="deep", back="#ff7040", belly="#ffb080", fin="#ffb040", pattern="wide_bars", pc="#fff4e4", tail="round", height=0.9, dorsal="soft"),
    # river
    "BrookTrout": dict(shape="classic", back="#5a6e3a", belly="#f4a874", fin="#e07050", pattern="spots_red"),
    "Sunfish": dict(shape="deep", back="#4a8a6a", belly="#f4c440", fin="#6aa080", pattern="bars", pc="#2f6a4c", tail="round", earspot="#1e2a3a", height=0.95, dorsal="spiny"),
    "Pike": dict(shape="long", back="#4a6a3a", belly="#e4ecc4", fin="#b07a40", pattern="spots", pc="#d0e098", x0=0, x1=12, dorsal="none", tail="fork"),
    "SmallmouthBass": dict(shape="classic", back="#8a6a3a", belly="#ecdcac", fin="#a08050", pattern="bars", pc="#5a3e1e", dorsal="spiny", tail="square"),
    "RiverShad": dict(shape="slim", back="#6a8aa0", belly="#f4f4f4", fin="#a8c0d0", earspot="#2a3a4a", height=1.2),
    "Catfish": dict(shape="cat", back="#5a5048", belly="#cabca4", fin="#6a5e52", tail="round", whiskers="#3a302a", eyex=3, gill=False, dorsal="soft"),
    "Glassfin": dict(shape="slim", back="#a8e0e8", belly="#eafcfe", fin="#d0f4f8", pattern="lateral", pc="#5aa0b4", translucent=True, height=1.2),
    "Walleye": dict(shape="classic", back="#8a8040", belly="#f2f2da", fin="#a89a58", pattern="wide_bars", pc="#5a5228", bigeye=True, dorsal="spiny", height=0.9),
    "Silverdace": dict(shape="slim", back="#8a9ab0", belly="#f6f8fa", fin="#c0ccd8", pattern="lateral", pc="#5a6a80"),
    "DawnTrout": dict(shape="classic", back="#7a7a9a", belly="#f8d6cc", fin="#d0a0b0", pattern="lateral_wide", pc="#f08898", height=0.95),
    "RiffleDarter": dict(shape="slim", back="#c88a3a", belly="#f2e2b4", fin="#3a7ab0", pattern="bars", pc="#3a6aa8", x0=2, x1=11, dorsal="spiny"),
    "Shiner": dict(shape="slim", back="#9ab0c8", belly="#f8fbff", fin="#d8e4f0", pattern="lateral", pc="#f0f8ff", x0=2, x1=11, height=0.9),
    # lake
    "Carp": dict(shape="deep", back="#8a6a2a", belly="#ecca74", fin="#a07a3a", pattern="scales", pc="#6a4e1a", whiskers="#6a4e1a", height=0.85, tail="fork"),
    "Perch": dict(shape="classic", back="#6a8a2a", belly="#f2e4a4", fin="#e47030", pattern="wide_bars", pc="#3a5014", dorsal="spiny", height=1.05),
    "LakeBass": dict(shape="classic", back="#4a6a3a", belly="#eaeac4", fin="#6a8050", pattern="blotch", pc="#2a3e20", dorsal="spiny", height=1.1),
    "Sturgeon": dict(shape="long", back="#6a6a6a", belly="#dad6ce", fin="#7a7a7a", plates="#e8e4dc", x0=0, x1=12, tail="shark", whiskers="#5a5a5a", dorsal="none"),
    "Duskwhisker": dict(shape="cat", back="#4a3a5a", belly="#aa9ab4", fin="#6a5a7a", tail="round", whiskers="#2a1e36", eyex=3, gill=False, glow="#d8b0f0"),
    "Bluecheek": dict(shape="deep", back="#3a6a5a", belly="#ecdc84", fin="#4a8a7a", cheek="#3a8ad8", tail="round", height=0.9, dorsal="spiny"),
    "LanternChar": dict(shape="classic", back="#3a4a5a", belly="#f2a454", fin="#e08040", glow="#ffe68a", pattern="spots", pc="#ffe68a"),
    "GhostMinnow": dict(shape="slim", back="#c8c4e4", belly="#f4f4fa", fin="#e4e0f4", translucent=True, pattern="lateral", pc="#a8a0d0", x0=2, x1=11),
    # pond
    "Goldscale": dict(shape="deep", back="#f0a020", belly="#ffe48a", fin="#ffb848", pattern="scales", pc="#d07a10", tail="fan", tailsize=0.9, x1=11, height=0.85),
    "PondLoach": dict(shape="eel", back="#a08a5a", belly="#e4d8b4", fin="#b8a070", pattern="speckle", pc="#5a4a2a", dorsal="long", whiskers="#6a5a3a", x0=1, x1=14, tail="none"),
    "Mudgill": dict(shape="stout", back="#6a5a3a", belly="#aa9a72", fin="#7a6a4a", pattern="speckle", pc="#3e3220", tail="round", whiskers="#4a3e28"),
    "ReedMinnow": dict(shape="slim", back="#8aa860", belly="#eaf2ca", fin="#b0c890", pattern="lateral", pc="#4a6a3a", x0=2, x1=11),
    # swamp
    "Bogfin": dict(shape="stout", back="#4a5a2a", belly="#8a9a4a", fin="#6a7a3a", pattern="spots", pc="#26301a", tail="round", dorsal="spiny"),
    "Murkeel": dict(shape="eel", back="#3a3a2a", belly="#6e6e4e", fin="#4e4e3a", dorsal="long", x0=1, x1=14, tail="none"),
    "SwampGar": dict(shape="long", back="#6a7a4a", belly="#dcdcb4", fin="#8a7a4a", pattern="spots", pc="#33401e", bill=1, x0=1, x1=12, tail="round", dorsal="none"),
    "Lilyback": dict(shape="deep", back="#4a9a5a", belly="#f2f2d4", fin="#f0a0c0", pattern="spots", pc="#2e6e3a", tail="round", height=0.85, earspot="#f07aa8"),
    # mines
    "CaveGudgeon": dict(shape="classic", back="#a8a098", belly="#e4dcd4", fin="#c8c0b8", eye="#d8d0c8", iris="#b8b0a8", height=0.9),
    "IcePip": dict(shape="slim", back="#8ac8ec", belly="#f2faff", fin="#e4f8ff", pattern="lateral", pc="#ffffff", sparkle=True, x0=2, x1=11),
    "Emberfin": dict(shape="classic", back="#c03a1a", belly="#ffb040", fin="#ffd040", tail="fan", glow="#ffe060", x1=11, dorsal="sail"),
    # sky
    "Cloudfin": dict(shape="deep", back="#c8dcf8", belly="#ffffff", fin="#a8c8f0", tail="fan", wings=True, height=0.85, x1=11),
    "Skyglider": dict(shape="slim", back="#4a7ad0", belly="#eef4ff", fin="#a8c8f8", wings=True, pattern="lateral", pc="#88b0f0"),
    "PrismTetra": dict(shape="slim", back="#6a6ab0", belly="#f4f0ff", fin="#d0c8f8", pattern="rainbow", x0=2, x1=11, height=1.1),
    # legendary
    "LeviathanKoi": dict(shape="deep", back="#f4eee8", belly="#fffaf4", fin="#f8d8c8", pattern="koi", tail="fan", whiskers="#f0c840", crown=True, height=0.85, x1=11),
    "SunscaleMarlin": dict(shape="torpedo", back="#2a4a8a", belly="#f2e2a2", fin="#ffb020", dorsal="sail", bill=2, x0=2, x1=12, tail="lunate", pattern="bars", pc="#5a8ad0"),
    "OldGrizzle": dict(shape="cat", back="#5a4a3a", belly="#b8a890", fin="#4a3a2e", tail="round", whiskers="#d8d0c4", eyex=3, gill=False, scar=True, height=1.1),
    "FrostmawSturgeon": dict(shape="long", back="#90b8d8", belly="#eef6fc", fin="#b8d8f0", plates="#ffffff", x0=0, x1=12, tail="shark", whiskers="#6a90b0", sparkle=True, dorsal="none"),
    "GildedCavefish": dict(shape="classic", back="#e0b030", belly="#fff0a4", fin="#ffd860", sparkle=True, eye="#a07a1a", iris="#f8e8a0", tail="fan", x1=11, dorsal="sail"),
}

SPECIAL = {
    "flounder": lambda: flatfish("#a8905e", "#6a5030", "#c8b07e"),
    "halibut": lambda: flatfish("#6e6452", "#a89a80", "#8a7e66"),
    "octopus": octopus,
    "squid": squid,
    "puffer": lambda: puffer("#e8d080", "#8a6a30", "#7a5a28"),
    "ray": lambda: ray("#6a7a8a", "#c8d4e0"),
}


def fish_icon(fish_id):
    spec = FISH.get(fish_id)
    if spec is None:
        spec = dict(shape="classic", back="#6a8aa0", belly="#e8ecf0")
    if isinstance(spec, str):
        return SPECIAL[spec]()
    return fish(spec)


# ---------------------------------------------------------------- crustaceans and shells

def crab(body="#d8402a"):
    t = Img(16, 16)
    r = ramp(body, 5)
    for i, x in enumerate((3, 4, 11, 12)):  # legs
        for k in range(3):
            t.set(x + (-1 if x < 8 else 1) * (k // 2), 10 + k + (i % 2), r[1])
    t.sphere(7.5, 9, 4.6, 3.2, body)
    for s in (-1, 1):  # claws on arms
        cx = 7.5 + s * 5.2
        t.set(int(7.5 + s * 3.4), 6, r[2])
        t.sphere(cx, 4.5, 1.8, 1.6, body)
        t.set(int(cx + s * 0.5), 3, None)
    for x in (6, 9):
        t.vline(x, 5, 6, "#3a1e18")
        t.set(x, 4, "#1a1216")
    t.hline(6, 9, 10, r[1])
    return t


def shrimp():
    t = Img(16, 16)
    body = "#f49a84"
    r = ramp(body, 5)
    pts = [(4, 5), (6, 4), (8, 4), (10, 5), (11, 7), (11, 9), (10, 11), (8, 12), (6, 12)]
    for i, (x, y) in enumerate(pts):
        t.ellipse(x, y, 1.8 - i * 0.08, 1.8 - i * 0.08, r[3] if i % 2 else r[2])
    for i, (x, y) in enumerate(pts[1:7]):
        t.set(x - 1, y + 1 if y < 8 else y, r[1])
    t.set(4, 13, r[2])  # tail fan
    t.set(5, 13, r[3])
    t.set(4, 12, r[2])
    t.set(3, 5, "#1a1216")
    for i in range(4):  # feelers
        t.set(2 - i // 2, 4 - i, "#c86a5a")
    for x in (7, 8, 9):
        t.set(x, 7, "#c86a5a")
    return t


def lobster(body="#b8301e", small=False):
    t = Img(16, 16)
    r = ramp(body, 5)
    top = 4 if not small else 5
    for y in range(top, 13):  # body segments
        w = 1.8 if y < 9 else 1.4
        for x in range(int(8 - w), int(8 + w) + 1):
            t.set(x, y, r[3] if (y % 2 == 0) else r[2])
    t.rect(6, 13, 5, 1, r[2])  # tail fan
    t.set(5, 14, r[3])
    t.set(8, 14, r[3])
    t.set(10, 14, r[3])
    for s in (-1, 1):
        t.set(8 + s * 2, top + 1, r[1])
        t.set(8 + s * 3, top, r[1])
        cx = 8 + s * (4 if not small else 3.4)
        t.sphere(cx, top - 1.5, 1.9 if not small else 1.4, 2.2 if not small else 1.6, body)
        t.set(int(cx), top - 3, None)
        for k in range(3):
            t.set(8 + s * 2, top + 3 + k * 2, r[1])
            t.set(8 + s * 3, top + 4 + k * 2, r[1])
    t.set(7, top, "#1a1216")
    t.set(9, top, "#1a1216")
    return t


def snail(shell="#a86a3a", body="#c8b8a0", small=False):
    t = Img(16, 16)
    k = 0.75 if small else 1.0
    if not small:
        t.rect(2, 11, 11, 2, body)
        t.set(2, 10, body)
        t.set(1, 9, body)
        t.set(3, 9, body)
        t.set(1, 8, "#3a2a20")
        t.set(3, 8, "#3a2a20")
    t.sphere(8.5, 8 if not small else 8.5, 4.6 * k, 4.4 * k, shell)
    sc = tone(shell, -0.8)
    cx, cy = 8.5, 8 if not small else 8.5
    for i in range(22):
        a = i * 0.55
        rr = (4 - i * 0.17) * k
        if rr > 0.4:
            t.set(int(cx + math.cos(a) * rr), int(cy + math.sin(a) * rr), sc)
    t.set(7, 6, tone(shell, 0.8))
    return t


def periwinkle():
    t = Img(16, 16)
    t.sphere(8, 8.5, 4.2, 4.6, "#6a7e96")
    for i in range(20):  # tall spiral
        a = i * 0.7
        rr = 3.6 - i * 0.16
        if rr > 0.4:
            t.set(int(8 + math.cos(a) * rr), int(8.5 + math.sin(a) * rr * 1.1), "#34405a")
    t.set(6, 6, "#c8d8ec")
    t.ellipse(8, 12, 1.6, 1.2, "#e8dcc8")  # pearly opening
    return t


# ---------------------------------------------------------------- trash and pickups

def soggy_pamphlet():
    t = Img(16, 16)
    paper = ramp("#d8d0b4", 5)
    for y in range(3, 14):
        sag = 1 if 6 < y < 10 else 0
        t.hline(3 + sag, 12 - sag, y, paper[2] if y % 3 else paper[3])
    t.vline(8, 3, 13, paper[1])  # fold
    for y in (5, 7, 11):
        t.hline(4, 7, y, "#8a90a8")
        t.hline(9, 11, y, "#8a90a8")
    t.rect(9, 8, 3, 2, "#a8b0c0")  # runny ink blot
    t.set(4, 13, "#88b0d0")
    t.set(12, 4, "#88b0d0")
    return t


def old_boot():
    t = Img(16, 16)
    leather = ramp("#6a4a2e", 5)
    t.rect(5, 2, 5, 9, leather[2])
    t.vline(5, 2, 10, leather[3])
    t.rect(3, 9, 10, 4, leather[2])
    t.hline(3, 12, 13, leather[0])  # sole
    t.hline(4, 12, 12, leather[1])
    t.hline(5, 9, 2, leather[3])
    for y in (4, 6, 8):  # laces
        t.set(6, y, "#d8c8a0")
        t.set(8, y, "#d8c8a0")
    t.set(11, 10, "#4aa0c8")  # water trickling out
    t.set(12, 11, "#6ac0e0")
    t.set(3, 12, None)
    return t


def tangled_line():
    t = Img(16, 16)
    c = "#e8e8dc"
    for a in range(0, 360, 12):
        for cx, cy, r in ((6, 7, 3.6), (9, 9, 3.2), (7.5, 9.5, 2.2)):
            x = cx + math.cos(math.radians(a)) * r
            y = cy + math.sin(math.radians(a * 1.3)) * r * 0.9
            t.set(int(x), int(y), c if a % 24 else "#b8b8a8")
    t.set(12, 12, "#9a9aa4")  # an old hook
    t.set(13, 11, "#9a9aa4")
    t.set(13, 13, "#9a9aa4")
    return t


def cracked_bottle():
    t = Img(16, 16)
    g = ramp("#4a9a6a", 5)
    t.rect(7, 2, 2, 3, g[2])
    t.set(7, 1, "#a87a4a")
    t.set(8, 1, "#a87a4a")
    t.sphere(8, 9.5, 3.6, 4.6, "#4a9a6a")
    t.vline(6, 6, 12, g[4])  # shine
    t.set(9, 6, "#e8fff0")
    for x, y in ((10, 8), (9, 9), (10, 10), (9, 11)):  # crack
        t.set(x, y, "#e8fff0")
    return t


def driftwood():
    t = Img(16, 16)
    w = ramp("#c8b8a0", 5)
    for i in range(12):
        x, y = 2 + i, 11 - int(i * 0.55)
        t.set(x, y, w[2])
        t.set(x, y + 1, w[1])
        t.set(x, y - 1, w[3])
    t.set(6, 7, w[2])  # a stub of a branch
    t.set(6, 6, w[3])
    t.set(5, 5, w[3])
    for x in (4, 8, 11):
        t.set(x, 10 - int((x - 2) * 0.55), w[1])
    return t


def seaweed():
    t = Img(16, 16)
    g = ramp("#3a7a3a", 5)
    for k, x0 in enumerate((5, 8, 11)):
        for y in range(3 + k, 14):
            x = x0 + int(math.sin(y * 0.8 + k) * 1.2)
            t.set(x, y, g[2 + (y % 2)])
            if y % 3 == 0:
                t.set(x + 1, y, g[3])
    return t


def green_algae():
    t = Img(16, 16)
    t.sphere(8, 9.5, 5, 3.6, "#6ab03a")
    for x, y in ((5, 8), (9, 7), (11, 10), (7, 11)):
        t.set(x, y, "#a8e070")
    t.set(4, 12, "#4a8a2a")
    t.set(12, 12, "#4a8a2a")
    return t


# ---------------------------------------------------------------- bait

def bait_tin(fill):
    """A little open tin; `fill(t)` draws what's inside."""
    t = Img(16, 16)
    tin = ramp("#a8acb4", 5)
    t.rect(2, 8, 12, 5, tin[2])
    t.hline(2, 13, 8, tin[4])
    t.hline(2, 13, 12, tin[1])
    t.vline(2, 8, 12, tin[3])
    t.rect(3, 6, 10, 2, "#4a3020")  # soil
    fill(t)
    t.rect(4, 10, 8, 2, "#d8b060")  # label
    t.hline(5, 10, 10, "#b88a40")
    return t


def _worms(t):
    for x, y, c in ((4, 5, "#e08a7a"), (5, 4, "#e08a7a"), (6, 5, "#e08a7a"), (9, 4, "#d07868"), (10, 5, "#d07868"),
                    (11, 4, "#d07868"), (7, 3, "#e8a090"), (8, 4, "#e8a090")):
        t.set(x, y, c)


def _wild(t):
    _worms(t)
    t.set(6, 3, "#3a5a2a")  # a cricket
    t.set(5, 2, "#3a5a2a")
    t.set(11, 3, "#7a4a2a")  # a grub
    t.set(12, 3, "#e8d8b0")


def _glimmer(t):
    _worms(t)
    for x, y in ((5, 3), (10, 3), (8, 2)):
        t.set(x, y, "#fff4a0")
    t.set(8, 1, "#ffffff")


# ---------------------------------------------------------------- tackle

def spinner():
    t = Img(16, 16)
    t.vline(8, 1, 11, "#c8c8d0")  # wire
    t.set(8, 0, "#9a9aa4")
    t.sphere(6, 5, 2.6, 3.6, "#f0c850")  # spoon blade
    t.set(5, 3, "#fff4c0")
    t.set(5, 4, "#fff4c0")
    t.rect(7, 8, 3, 2, "#e04a3a")  # bead
    t.vline(8, 11, 13, "#9a9aa4")  # hook
    t.set(9, 14, "#9a9aa4")
    t.set(10, 13, "#9a9aa4")
    t.set(10, 12, "#9a9aa4")
    return t


def bobber_icon(top, bottom, band=None):
    t = Img(16, 16)
    t.vline(8, 1, 3, "#e8e8dc")
    t.sphere(8, 6, 4, 3.2, top, mask=lambda x, y: y <= 7)
    t.sphere(8, 9, 4, 3.4, bottom, mask=lambda x, y: y >= 7)
    if band:
        t.hline(4, 12, 7, band)
    t.vline(8, 12, 14, "#8a8a8a")
    return t


def trap_bobber():
    t = bobber_icon("#e06030", "#f4e8d8", "#4a3020")
    for x in (5, 8, 11):  # little cage
        t.vline(x, 5, 10, "#6a6a70")
    return t


def cork_bobber():
    t = Img(16, 16)
    t.vline(8, 1, 3, "#e8e8dc")
    t.sphere(8, 8, 3.6, 4.8, "#c8985a")
    for x, y in ((7, 6), (9, 9), (6, 10), (10, 6), (8, 11)):
        t.set(x, y, "#8a6030")
    t.vline(8, 13, 14, "#8a8a8a")
    return t


def lead_bobber():
    t = Img(16, 16)
    t.vline(8, 1, 4, "#e8e8dc")
    t.sphere(8, 9, 3.6, 4.2, "#6a6e78")
    t.set(6, 7, "#b0b4c0")
    t.set(7, 6, "#b0b4c0")
    t.hline(6, 10, 13, "#4a4e58")
    return t


def barbed_hook():
    t = Img(16, 16)
    c, d = "#c8ccd8", "#7a7e8a"
    t.rect(8, 1, 2, 2, d)  # eye
    t.set(8, 1, None)
    t.vline(9, 3, 11, c)
    for x, y in ((8, 12), (7, 13), (6, 13), (5, 12), (4, 11), (4, 10), (4, 9)):
        t.set(x, y, c)
    t.set(5, 9, d)  # barb
    t.set(5, 10, d)
    t.vline(10, 4, 10, d)
    return t


def curiosity_lure():
    t = Img(16, 16)
    body = dict(shape="classic", back="#e04aa0", belly="#ffe060", fin="#40c8e0", pattern="rainbow", x0=1, x1=10, height=0.8)
    f = fish(body)
    t.paste(f, 1, 0)
    t.set(13, 9, "#c8c8d0")  # treble hook under
    t.vline(8, 11, 13, "#c8c8d0")
    t.set(7, 14, "#c8c8d0")
    t.set(9, 14, "#c8c8d0")
    return t


# ---------------------------------------------------------------- crab pot

def crab_pot_item():
    t = Img(16, 16)
    wood = ramp("#9a6a3a", 5)
    t.rect(2, 5, 12, 9, wood[2])
    for x in range(2, 14, 3):  # slats
        t.vline(x, 5, 13, wood[1])
    t.hline(2, 13, 5, wood[3])
    t.hline(2, 13, 9, wood[1])
    t.hline(2, 13, 13, wood[0])
    for x in range(4, 13, 2):  # netting
        for y in range(6, 13, 2):
            t.set(x, y, "#d8d0b8" if (x + y) % 4 == 0 else wood[2])
    t.vline(8, 1, 4, "#d8c8a0")  # rope and float
    t.sphere(8, 2, 1.8, 1.6, "#e05a3a")
    return t


def _water_ring(t):
    for x in range(1, 15):
        if x % 3:
            t.set(x, 14, (220, 240, 255, 170))
    t.set(0, 13, (220, 240, 255, 120))
    t.set(15, 13, (220, 240, 255, 120))


def crab_pot_tile(full):
    """The pot half sunk in the water, its rope float bobbing beside it."""
    t = Img(16, 16)
    wood = ramp("#8a5e34", 5)
    t.rect(2, 7, 12, 7, wood[2])
    for x in range(2, 14, 3):
        t.vline(x, 7, 13, wood[1])
    t.hline(2, 13, 7, wood[3])
    t.hline(2, 13, 10, wood[1])
    for x in range(4, 13, 2):
        t.set(x, 8, "#d8d0b8")
        t.set(x + 1, 12, "#d8d0b8")
    # waterline: the lower rows sit under a wash of blue
    for y in range(11, 14):
        for x in range(2, 14):
            p = t.get(x, y)
            if p:
                t.set(x, y, (int(p[0] * 0.55 + 40), int(p[1] * 0.6 + 70), int(p[2] * 0.6 + 100), 255))
    _water_ring(t)
    t.vline(12, 4, 6, "#d8c8a0")
    t.sphere(12, 3, 1.8, 1.6, "#e05a3a" if not full else "#f0c040")
    if full:
        # a claw poking out the top and a happy little splash
        t.sphere(6, 6, 1.6, 1.4, "#d8402a")
        t.set(5, 4, "#d8402a")
        t.set(7, 4, "#d8402a")
        t.set(9, 5, "#ffffff")
        t.set(3, 5, "#ffffff")
    return t


# ---------------------------------------------------------------- minigame bits

def bobber_sprite():
    t = Img(8, 8)
    t.sphere(4, 3, 2.6, 2.2, "#e0402e", mask=lambda x, y: y <= 3)
    t.sphere(4, 4.5, 2.6, 2.2, "#f4f0e4", mask=lambda x, y: y >= 4)
    t.set(4, 0, "#f0f0e8")
    t.set(3, 2, "#ff9a80")
    return t


def ui_fish():
    return fish(dict(shape="classic", back="#5a9a4a", belly="#d8f0a0", fin="#88c070", x0=1, x1=11, height=0.95))


def ui_treasure():
    t = Img(16, 16)
    wood = ramp("#a8703f", 5)
    t.rect(2, 7, 12, 7, wood[2])
    t.rect(2, 4, 12, 4, wood[3])
    t.hline(3, 12, 3, wood[3])
    t.hline(2, 13, 7, "#e8b838")
    t.vline(2, 4, 13, "#c8962a")
    t.vline(13, 4, 13, "#c8962a")
    t.rect(7, 7, 2, 3, "#f8d850")
    t.set(7, 8, "#3a2a1a")
    t.set(4, 2, "#fffbe0")  # glint
    t.set(11, 2, "#fffbe0")
    return t


# ---------------------------------------------------------------- yields

ITEMS = {
    "Crab": lambda: crab(), "Shrimp": shrimp, "Lobster": lambda: lobster(),
    "Crayfish": lambda: lobster("#9a4a2a", True), "Snail": lambda: snail(), "Periwinkle": periwinkle,
    "SoggyPamphlet": soggy_pamphlet, "OldBoot": old_boot, "TangledLine": tangled_line,
    "CrackedBottle": cracked_bottle, "Driftwood": driftwood, "Seaweed": seaweed, "GreenAlgae": green_algae,
    "Bait": lambda: bait_tin(_worms), "WildBait": lambda: bait_tin(_wild), "GlimmerBait": lambda: bait_tin(_glimmer),
    "Spinner": spinner, "TrapBobber": trap_bobber, "CorkBobber": cork_bobber, "LeadBobber": lead_bobber,
    "BarbedHook": barbed_hook, "CuriosityLure": curiosity_lure, "CrabPot": crab_pot_item,
}


def fish_ids(root):
    import os
    import re
    path = os.path.join(root, "src", "shared", "Fish.luau")
    with open(path, encoding="utf8") as f:
        return re.findall(r'\{ id = "(\w+)", name = "', f.read())


def all_fishing(root):
    """Yields (spriteId, Img) for the build."""
    for fid in fish_ids(root):
        yield "Item_" + fid, item_icons._finish(fish_icon(fid))
    for name, fn in ITEMS.items():
        yield "Item_" + name, item_icons._finish(fn())
    yield "CrabPot", crab_pot_tile(False)
    yield "CrabPotFull", crab_pot_tile(True)
    yield "Bobber", bobber_sprite()
    yield "UI_FishIcon", item_icons._finish(ui_fish())
    yield "UI_Treasure", item_icons._finish(ui_treasure())
