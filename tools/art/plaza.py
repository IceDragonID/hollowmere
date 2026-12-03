"""Hollowmere Square: the round paved plaza and its three-tier fountain.

plaza()            192x192 ground decal (12 x 12 tiles): a full circle of
                   fan-laid granite setts inside a dressed kerb, with a rose
                   stone band around the fountain and a darker granite ring.
fountain_frames()  4 frames, 80x64 (5 x 4 tiles): a round basin, two bowls on
                   fluted columns, a jet on top. Water falls in sheets from
                   each bowl, the jet sparkles and ripples spread across the
                   basin; the frames loop.
All original art. Lit from the top-left like the rest of the game."""
import math

from pixel import Img, ramp, tone

# ---------------------------------------------------------------- plaza

GRANITE = ("#b4aea2", "#a8a296", "#bcb6a8", "#aca598")
MORTAR = "#7e786e"
ROSE = ("#c99a88", "#bd8c7a", "#d2a896")
KERB = ramp("#d8d0bc", 5)


def _h(a, b):
    """Small deterministic hash for stone colour variety."""
    return (a * 73856093 ^ b * 19349663) & 0xFFFF


def plaza():
    S = 192
    c = S / 2
    t = Img(S, S)
    for y in range(S):
        for x in range(S):
            dx, dy = x + 0.5 - c, y + 0.5 - c
            r = math.hypot(dx, dy)
            if r > 95.5:
                continue
            ang = math.atan2(dy, dx) % (2 * math.pi)
            if r > 90:  # dressed kerb ring with joints
                seg = int(ang * 95 / 14)
                joint = (ang * 95) % 14 < 1
                col = KERB[3] if r < 92 else KERB[2] if r < 94.5 else KERB[1]
                if dy + dx > 40 and r > 92:
                    col = KERB[1]  # lower-right of the kerb in shade
                if joint:
                    col = KERB[0]
                t.set(x, y, col)
                continue
            if 88.5 < r <= 90:  # shadow line inside the kerb
                t.set(x, y, MORTAR)
                continue
            band = 7
            ring = int(r // band)
            rr = r % band
            circ = 2 * math.pi * (ring + 0.5) * band
            n = max(6, int(circ / 11))  # setts around this ring, ~11 px each
            pos = (ang / (2 * math.pi)) * n + (0.5 if ring % 2 else 0)
            stone = int(pos)
            edge_a = pos - stone
            rose = 42 <= r < 56
            dark = 77 <= r < 84
            pal = ROSE if rose else GRANITE
            if dark:
                pal = ("#8e8a84", "#9a958d", "#86827c")
            arc = edge_a * circ / n  # px from the sett's leading joint
            if rr < 1 or arc < 1:
                col = MORTAR
            else:
                col = pal[_h(ring, stone) % len(pal)]
                if rr < 2:
                    col = tone(col, 0.22)  # lit inner edge
                elif rr > band - 1:
                    col = tone(col, -0.18)
            t.set(x, y, col)
    # a ring of inlaid brass studs between the rose band and the field
    for k in range(32):
        a = k * 2 * math.pi / 32
        x, y = c + math.cos(a) * 59.5, c + math.sin(a) * 59.5
        t.set(int(x), int(y), "#e8c060")
        t.set(int(x) + 1, int(y) + 1, "#a87a30")
    return t


# ---------------------------------------------------------------- fountain

ST = ramp("#d0c8b4", 7)  # stone 0 dark .. 6 light
WA = ramp("#4a9cc8", 7)  # water
FOAM = "#eaf8fc"


def _bowl(t, cx, cy, rx, ry, depth, inner=True):
    """A round stone bowl seen from above-front: rim, water, outer wall."""
    for x in range(int(cx - rx), int(cx + rx) + 1):
        d = (x + 0.5 - cx) / rx
        if abs(d) > 1:
            continue
        bottom = cy + ry * math.sqrt(1 - d * d)
        for y in range(int(cy), int(bottom + depth) + 1):
            k = (x - (cx - rx)) / (2 * rx)
            col = ST[4] if k < 0.35 else ST[3] if k < 0.7 else ST[2]
            if y > bottom + depth - 1.5:
                col = ST[1]
            t.set(x, y, col)
    t.ellipse(cx, cy, rx, ry, ST[5])  # rim top
    t.ellipse(cx - 0.4, cy - 0.3, rx - 0.6, ry - 0.5, ST[6])
    if inner:
        t.ellipse(cx, cy + 0.4, rx - 2.2, ry - 1.4, ST[2])  # inner lip
        t.ellipse(cx, cy + 0.7, rx - 2.8, ry - 1.9, WA[3])
        t.ellipse(cx - 1.5, cy + 0.2, (rx - 2.8) * 0.7, (ry - 1.9) * 0.6, WA[4])


def _column(t, cx, y0, y1, half):
    for y in range(y0, y1 + 1):
        for x in range(cx - half, cx + half + 1):
            k = (x - (cx - half)) / max(1, 2 * half)
            col = ST[5] if k < 0.25 else ST[4] if k < 0.55 else ST[3] if k < 0.8 else ST[1]
            if (x - cx) % 2 == 0 and half >= 3 and 0 < k < 1:
                col = tone(col, -0.12)  # flutes
            t.set(x, y, col)


def _falls(t, cx, cy, rx, ry, y_end, frame, step=3):
    """Sheets of water spilling over a bowl rim down to y_end."""
    for x in range(int(cx - rx) + 1, int(cx + rx)):
        d = (x + 0.5 - cx) / rx
        if abs(d) > 0.96:
            continue
        top = int(cy + ry * math.sqrt(1 - d * d)) + 1
        # the sheet bows outward as it falls
        for y in range(top, y_end + 1):
            fall = (y - top) / max(1, y_end - top)
            xx = int(round(x + (x - cx) * 0.12 * fall))
            band = (y - top - frame * 2 + (x // 4) * 3) % 8
            if band == 0:
                col = FOAM  # bright ribbons slide down the sheet
            elif x % 3 == 0:
                col = WA[6]
            elif x % 3 == 1:
                col = WA[5]
            else:
                col = WA[4]
            if abs(d) > 0.8 and (y + frame) % 2 == 0:
                continue  # the thin edges of the sheet break up
            t.set(xx, y, col)
    for x in range(int(cx - rx), int(cx + rx) + 1, 3):  # splash at the foot
        d = (x + 0.5 - cx) / rx
        if abs(d) <= 1:
            yy = y_end + ((x + frame) % 2)
            t.set(x + (frame % 2), yy, FOAM)


def fountain_frames():
    frames = []
    for f in range(4):
        t = Img(80, 64)
        cx = 40
        # big basin
        _bowl(t, cx, 42, 37, 14, 8)
        # ripples spreading in the basin (radius grows with the frame)
        for ring in range(3):
            rad = 0.35 + ((ring * 4 + f) % 12) / 12 * 0.6
            for a in range(0, 360, 6):
                ar = math.radians(a)
                x = cx + math.cos(ar) * 33 * rad
                y = 43 + math.sin(ar) * 11 * rad
                if (a // 6 + ring + f) % 3 and math.sin(ar) > -0.2:
                    t.set(int(x), int(y), WA[5])
        for i, (x, y) in enumerate(((14, 40), (22, 47), (58, 46), (66, 41), (30, 51), (51, 52))):
            if (i + f) % 3 != 0:
                t.hline(x, x + 1, y, FOAM)  # glints
        # lower column, middle bowl, its falls into the basin
        _column(t, cx, 26, 44, 4)
        t.ellipse(cx, 44, 6, 1.6, WA[2])  # column foot in the water
        _falls(t, cx, 25, 16, 5, 42, f)
        _bowl(t, cx, 25, 16, 5, 3)
        # upper column, top bowl, its falls into the middle bowl
        _column(t, cx, 12, 25, 2)
        _falls(t, cx, 12, 8, 2.6, 25, f + 1)
        _bowl(t, cx, 12, 8, 2.6, 2)
        # the jet: a spout and a spray of droplets that changes each frame
        t.rect(cx - 1, 4, 2, 8, "#d8f2f8")
        t.vline(cx - 1, 4, 11, FOAM)
        t.set(cx, 3, FOAM)
        for k in range(6):
            a = math.radians(-90 + (k - 2.5) * 22)
            for s in range(2):
                dist = 3 + ((f + k + s * 2) % 4) * 1.4
                x = cx + math.cos(a) * dist
                y = 4 + math.sin(a) * dist + dist * dist * 0.08
                t.set(int(x), int(y), FOAM if s == 0 else WA[5])
        t.outline_colored(-1.3)
        frames.append(t)
    return frames


# ---------------------------------------------------------------- cemetery

def gravestone(variant):
    """Weathered headstone on a grassy mound: 0 rounded, 1 peaked, 2 low
    tablet. A carved sprig instead of text, moss at the foot."""
    t = Img(16, 16)
    s = ramp("#a8a8b4", 6)
    t.ellipse(8, 14, 6.5, 1.6, "#4f8a3a")  # mound shadow on the grass
    if variant == 2:
        x0, x1, top = 3, 12, 8
    else:
        x0, x1, top = 4, 11, 3
    for y in range(top, 14):
        for x in range(x0, x1 + 1):
            if variant == 0 and y < top + 3:
                if abs(x - 7.5) > 1.5 + (y - top) * 1.3:
                    continue
            if variant == 1 and y < top + 4:
                if abs(x - 7.5) > 0.5 + (y - top) * 1.0:
                    continue
            c = s[4] if x <= x0 + 1 else s[2] if x >= x1 - 1 else s[3]
            t.set(x, y, c)
    t.hline(x0, x1, 13, s[1])
    cy = top + (4 if variant != 2 else 2)
    t.vline(7, cy, cy + 4, s[1])  # carved sprig
    t.set(6, cy + 1, s[1])
    t.set(8, cy + 2, s[1])
    t.set(6, cy + 3, s[1])
    for x in (x0, x0 + 2, x1 - 1):  # moss
        t.set(x, 13, "#6a9a48")
    t.set(x0 + 1, 12, "#7aaa58")
    t.outline_colored(-1.2)
    return t
