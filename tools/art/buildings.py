"""Building fronts drawn at their exact map footprint (tiles * 16), with a
framed doorway at the door column for the separate Door sprite.

Each facade is built from the same parts so the town reads as one place:
a hip roof of overlapping shingle or slate courses lit from the top-left,
a painted fascia with a soft shadow under the eave, a wall material
(clapboard, boards, brick, stone, timber frame or logs), sash windows that
are never covered, a door frame with a fanlight, a stone foundation, plus
the details that give each building its character (SPECS below). All
designs are original to Hollowmere."""
import random

from pixel import Img, ramp, shade, tone

# ---------------------------------------------------------------- sign icons (10x8)


def _icon(kind):
    t = Img(10, 8)
    if kind == "sprout":
        t.vline(5, 3, 7, "#4f8a3a")
        t.sphere(3, 3, 2, 1.5, "#7cc45e")
        t.sphere(7, 2, 2, 1.5, "#7cc45e")
    elif kind == "mug":
        t.rect(2, 1, 5, 7, "#e0a040")
        t.rect(2, 1, 5, 2, "#fff6e0")
        t.vline(7, 3, 5, "#8a5a32")
        t.set(8, 4, "#8a5a32")
    elif kind == "anvil":
        t.rect(1, 2, 8, 2, "#6a6a78")
        t.rect(3, 4, 4, 2, "#5a5a68")
        t.rect(2, 6, 6, 2, "#3a3a48")
        t.set(0, 2, "#6a6a78")
    elif kind == "heart":
        for x, y in [(2, 1), (3, 1), (6, 1), (7, 1)]:
            t.set(x, y, "#e8506a")
        t.rect(1, 2, 8, 2, "#e8506a")
        t.rect(2, 4, 6, 1, "#e8506a")
        t.rect(3, 5, 4, 1, "#e8506a")
        t.rect(4, 6, 2, 1, "#e8506a")
        t.set(2, 2, "#ffb0c0")
    elif kind == "star":
        t.vline(4, 0, 7, "#f6c840")
        t.hline(1, 8, 3, "#f6c840")
        t.rect(3, 2, 3, 4, "#f6c840")
        t.set(2, 6, "#f6c840")
        t.set(6, 6, "#f6c840")
    elif kind == "book":
        t.rect(1, 1, 8, 6, "#7a3a9a")
        t.vline(5, 1, 6, "#f0e4c4")
        t.rect(2, 2, 2, 1, "#f0e4c4")
    elif kind == "saw":
        t.rect(1, 2, 7, 3, "#d0d0d8")
        for x in range(1, 8, 2):
            t.set(x, 5, "#d0d0d8")
        t.rect(8, 1, 2, 4, "#8c5a32")
    elif kind == "cow":
        t.rect(2, 2, 6, 5, "#f4f0e8")
        t.rect(3, 3, 2, 2, "#3a2a20")
        t.rect(3, 6, 4, 2, "#f0a8a0")
        t.set(1, 2, "#c8b090")
        t.set(8, 2, "#c8b090")
    elif kind == "fish":
        t.sphere(4, 4, 3.6, 2.2, "#5aa2e8")
        t.hline(2, 6, 5, "#bfe0f4")  # pale belly
        for dy in (-2, -1, 0, 1, 2):  # forked tail
            t.set(8 + (abs(dy) + 1) // 2, 4 + dy, "#3a7ac0")
        t.set(8, 4, "#3a7ac0")
        t.set(2, 3, "#1a1a28")
    return t


# ---------------------------------------------------------------- shop signs

# 3x5 capitals: each digit is one row, bits 4/2/1 = left/middle/right pixel.
SIGN_LETTERS = dict(zip("ABCDEFGHIJKLMNOPQRSTUVWXYZ", (
    "25755", "65656", "34443", "65556", "74647", "74644", "34553", "55755",
    "72227", "11152", "55655", "44447", "57555", "65555", "25552", "65644",
    "25573", "65655", "34216", "72222", "55557", "55552", "55575", "55255",
    "55222", "71247")))
# Letters that need more than 3 columns to read correctly.
WIDE = {
    "M": ("10001", "11011", "10101", "10001", "10001"),
    "N": ("1001", "1101", "1011", "1001", "1001"),
    "W": ("10001", "10001", "10101", "11011", "10001"),
}


def glyph(ch):
    """Rows of '0'/'1' for one capital."""
    if ch in WIDE:
        return WIDE[ch]
    return tuple(format(int(d), "03b") for d in SIGN_LETTERS[ch])


SHOP_NAMES = {"Shop_Hall": "HALL", "Shop_Seeds": "SEEDS", "Shop_Inn": "INN",
              "Shop_Forge": "FORGE", "Shop_Clinic": "CLINIC", "Shop_Library": "LIBRARY",
              "Shop_Ranch": "RANCH", "Shop_Tackle": "TACKLE", "Shop_Carpentry": "CARPENTRY"}


def text_width(word):
    return sum(len(glyph(c)[0]) + 1 for c in word) - 1


def sign_width(word):
    return 13 + text_width(word) + 4


def painted_sign(t, cx, y, word, badge):
    """A framed painted board: badge icon on the left, the shop name in
    crisp 3x5 capitals. 12 px tall including its dark frame."""
    width = sign_width(word)
    x = cx - width // 2
    t.rect(x - 1, y - 1, width + 2, 12, "#47372e")
    t.rect(x, y, width, 10, "#f4dfaf")
    t.hline(x, x + width - 1, y, "#fff1cb")
    t.hline(x, x + width - 1, y + 9, "#ae875a")
    t.vline(x + width - 1, y, y + 9, "#d6b98a")
    t.paste(_icon(badge), x + 1, y + 1)
    cx0 = x + 13
    for ch in word:
        rows = glyph(ch)
        for row, bits in enumerate(rows):
            for col, b in enumerate(bits):
                if b == "1":
                    t.set(cx0 + col, y + 2 + row, "#392d29")
        cx0 += len(rows[0]) + 1


# ---------------------------------------------------------------- roof

def roof(t, W, top, eave, base, ridge_inset, style="shingle"):
    """Front plane of a hip roof from the ridge (top) to the eave, inside
    x 1..W-2. Rows of overlapping tabs: each course is lit along its top,
    darkens toward the butt edge that overhangs the course below, and the
    tabs are offset by half a tab from course to course. A small per-tab
    tone change keeps it from looking like brickwork."""
    r = ramp(base, 7)
    h = eave - top
    ch, tw = (3, 6) if style == "slate" else (4, 7)
    for y in range(top, eave + 1):
        k = (y - top) / max(1, h)
        inset = 1 + round(ridge_inset * (1 - k))
        x0, x1 = inset, W - 2 - inset
        course, cy = divmod(y - top, ch)
        off = (course % 2) * (tw // 2)
        for x in range(x0, x1 + 1):
            tab, tx = divmod(x + off, tw)
            vary = ((tab * 73856093) ^ (course * 19349663)) % 9
            base_i = 4 if vary > 1 else 3
            if cy == 0:
                i = base_i + 1  # lit top of the course
            elif cy == ch - 1:
                i = 1  # shadowed butt edge
            else:
                i = base_i
            if tx == 0 and cy == ch - 2:
                i = 2  # the gap between two tabs
            if style == "scallop" and cy == ch - 2 and tx in (1, tw - 1):
                i = 2  # rounded tab corners
            if k < 0.25 and cy != ch - 1:
                i += 1  # sky-lit upper courses
            t.set(x, y, r[max(0, min(6, i))])
        if inset > 1:  # hip edges
            t.set(x0, y, r[6])
            t.set(x0 + 1, y, r[5])
            t.set(x1, y, r[0])
            t.set(x1 - 1, y, r[1])
    rx0, rx1 = 1 + ridge_inset, W - 2 - ridge_inset
    t.hline(rx0, rx1, top, r[0])  # ridge cap
    t.hline(rx0, rx1, top + 1, r[5])
    return r


def fascia(t, W, eave, trim):
    """Painted fascia board along the eave."""
    t.hline(1, W - 2, eave, trim)
    t.hline(1, W - 2, eave + 1, tone(trim, -0.55))


def gable(t, cx, half, top, bottom, wall_base, roof_ramp, trim, vent="round"):
    """Front-facing gable: clapboard triangle, bargeboards, a roof edge
    riding the slopes and an attic window."""
    w = ramp(wall_base, 5)
    for y in range(top, bottom + 1):
        hw = round(half * (y - top) / max(1, bottom - top))
        for x in range(cx - hw, cx + hw + 1):
            row = (y - top) % 3
            t.set(x, y, w[3] if row == 0 else w[1] if row == 2 else w[2])
        for d, c in ((0, trim), (1, tone(trim, -0.45)), (2, roof_ramp[3]), (3, roof_ramp[1])):
            t.set(cx - hw - d, y, c if d != 1 else trim)
            t.set(cx + hw + d, y, c)
    t.set(cx, top - 1, trim)  # finial
    t.set(cx, top - 2, tone(trim, -0.3))
    wy = top + (bottom - top) * 3 // 5
    if vent == "round" and bottom - top >= 12:
        t.ellipse(cx + 0.5, wy + 0.5, 3.6, 3.6, trim)
        t.ellipse(cx + 0.5, wy + 0.5, 2.6, 2.6, "#7fb8d8")
        t.set(cx - 1, wy - 1, "#e8f6fb")
        t.hline(cx - 2, cx + 3, wy, trim)
        t.vline(cx, wy - 2, wy + 3, trim)
    elif vent == "rose" and bottom - top >= 16:  # rose window
        t.ellipse(cx + 0.5, wy + 0.5, 5.6, 5.6, trim)
        t.ellipse(cx + 0.5, wy + 0.5, 4.6, 4.6, "#6a5aa0")
        for a in range(0, 360, 45):
            import math as _m
            for r in (1.5, 2.5, 3.5):
                t.set(round(cx + 0.5 + _m.cos(_m.radians(a)) * r - 0.5), round(wy + 0.5 + _m.sin(_m.radians(a)) * r - 0.5), trim)
        for x, y, c in ((-2, -2, "#e8c060"), (2, -2, "#5aa0c8"), (-2, 2, "#c86a6a"), (2, 2, "#6ab070")):
            t.set(cx + x, wy + y, c)
        t.set(cx, wy, "#f8e8a0")
    elif vent == "loft" and bottom - top >= 14:  # hayloft door
        t.rect(cx - 5, wy - 4, 11, 10, trim)
        t.rect(cx - 4, wy - 3, 9, 8, "#7a3a2a")
        for i in range(9):
            t.set(cx - 4 + i, wy - 3 + i * 7 // 8, trim)
            t.set(cx + 4 - i, wy - 3 + i * 7 // 8, trim)
    elif bottom - top >= 9:  # louvred vent
        for yy in range(wy - 2, wy + 3, 2):
            t.hline(cx - 2, cx + 2, yy, tone(wall_base, -0.5))


def dormer(t, cx, base_y, wall_base, roof_ramp, trim, glass="#7fb8d8"):
    """A small dormer standing on the roof: window box with a gabled cap."""
    t.rect(cx - 6, base_y - 9, 13, 10, trim)
    t.rect(cx - 5, base_y - 8, 11, 8, wall_base)
    window(t, cx - 3, base_y - 7, 7, 6, trim, glass, sill=False)
    for y in range(base_y - 16, base_y - 8):
        hw = (y - (base_y - 16)) + 1
        for x in range(cx - hw, cx + hw + 1):
            t.set(x, y, roof_ramp[4] if x < cx else roof_ramp[3])
        t.set(cx - hw, y, roof_ramp[5])
        t.set(cx + hw, y, roof_ramp[1])
    t.hline(cx - 8, cx + 8, base_y - 9, trim)


def chimney(t, x, top, bottom, w=7, flashing=None):
    """Brick stack rising out of the roof, with a stone cap and a strip of
    lead flashing where it meets the shingles."""
    b = ramp("#a85a44", 5)
    t.rect(x, top + 2, w, bottom - top - 1, b[2])
    for y in range(top + 3, bottom + 1):
        if (y - top) % 3 == 0:
            t.hline(x, x + w - 1, y, "#d8c0a8")
        else:
            off = 0 if ((y - top) // 3) % 2 else 2
            for xx in range(x + off, x + w, 4):
                t.set(xx, y, "#d8c0a8")
    t.vline(x, top + 2, bottom, b[3])
    t.vline(x + w - 1, top + 2, bottom, b[0])
    t.rect(x - 1, top, w + 2, 2, "#8a8696")  # stone cap
    t.hline(x - 1, x + w, top, "#bcbac6")
    t.hline(x - 1, x + w, bottom, flashing or "#6a6a74")
    t.hline(x - 1, x + w, bottom + 1, "#4a4a54")


# ---------------------------------------------------------------- walls

def wall(t, x0, y0, x1, y1, kind, base, rng, trim=None):
    w = ramp(base, 5)
    t.rect(x0, y0, x1 - x0 + 1, y1 - y0 + 1, w[2])
    if kind == "siding":  # horizontal clapboards, 4 px each
        for y in range(y0, y1 + 1):
            r = (y - y0) % 4
            t.hline(x0, x1, y, (w[3], w[2], w[2], w[1])[r])
    elif kind == "board":  # vertical boards with battens
        for x in range(x0, x1 + 1):
            r = (x - x0) % 6
            t.vline(x, y0, y1, (w[3], w[2], w[2], w[2], w[1], w[0])[r])
        for x in range(x0 + 2, x1, 6):
            for y in (y0 + 3, y1 - 3):
                t.set(x, y, w[4])
    elif kind == "brick":  # running bond
        mortar = tone(base, 0.75)
        for y in range(y0, y1 + 1):
            r = (y - y0) % 3
            if r == 2:
                t.hline(x0, x1, y, mortar)
                continue
            off = 0 if ((y - y0) // 3) % 2 == 0 else 4
            for x in range(x0, x1 + 1):
                brick = (x - x0 + off) // 8
                if (x - x0 + off) % 8 == 7:
                    t.set(x, y, mortar)
                else:
                    v = (brick * 7 + (y - y0) // 3 * 3) % 5
                    c = w[3] if r == 0 and v != 1 else w[2] if v != 1 else w[1]
                    t.set(x, y, c)
    elif kind == "stone":  # coursed rubble with lit top-left edges
        mortar = tone(base, -0.7)
        y = y0
        while y <= y1:
            hgt = rng.choice((5, 6, 6, 7))
            x = x0 - rng.randrange(0, 6)
            while x <= x1:
                bw = rng.randrange(7, 13)
                shade_i = rng.choice((2, 2, 3, 1))
                for yy in range(y, min(y1, y + hgt - 2) + 1):
                    for xx in range(max(x0, x), min(x1, x + bw - 2) + 1):
                        c = w[shade_i]
                        if yy == y or xx == x:
                            c = w[min(4, shade_i + 1)]
                        if yy == y + hgt - 2 or xx == x + bw - 2:
                            c = w[max(0, shade_i - 1)]
                        t.set(xx, yy, c)
                for yy in range(y, min(y1, y + hgt - 1) + 1):
                    if x0 <= x + bw - 1 <= x1:
                        t.set(x + bw - 1, yy, mortar)
                x += bw
            if y + hgt - 1 <= y1:
                t.hline(x0, x1, y + hgt - 1, mortar)
            y += hgt
    elif kind == "timber":  # pale plaster between dark oak beams
        oak = ramp("#5a3a26", 5)
        t.rect(x0, y0, x1 - x0 + 1, y1 - y0 + 1, w[3])
        for x in range(x0, x1 + 1, 3):
            for y in range(y0, y1 + 1, 4):
                if (x * 7 + y * 3) % 5 == 0:
                    t.set(x, y, w[2])  # plaster texture
        for y in (y0, y0 + 1, y1 - 1, y1):
            t.hline(x0, x1, y, oak[2] if y in (y0, y1 - 1) else oak[1])
        mid = (y0 + y1) // 2
        t.hline(x0, x1, mid, oak[2])
        t.hline(x0, x1, mid + 1, oak[1])
        posts = list(range(x0, x1 + 1, 16)) + [x1 - 1]
        for px in posts:
            t.rect(px, y0, 2, y1 - y0 + 1, oak[2])
            t.vline(px, y0, y1, oak[3])
    elif kind == "log":  # round logs with chinking and end caps
        for y in range(y0, y1 + 1):
            r = (y - y0) % 5
            t.hline(x0, x1, y, (w[4], w[3], w[2], w[1], "#e8d8b0")[r])
        for y in range(y0, y1 - 2, 5):
            for cx in (x0 + 2, x1 - 2):
                t.ellipse(cx + 0.5, y + 2, 2.6, 2.2, w[1])
                t.ellipse(cx + 0.5, y + 2, 1.6, 1.3, "#e0bc84")
                t.set(cx, y + 2, w[1])
    if trim and kind in ("siding", "board"):  # corner boards
        for x in (x0, x0 + 1):
            t.vline(x, y0, y1, trim)
        for x in (x1 - 1, x1):
            t.vline(x, y0, y1, tone(trim, -0.25))


def eave_shadow(t, W, y, depth=3):
    for i in range(depth):
        for x in range(1, W - 1):
            p = t.get(x, y + i)
            if p:
                t.set(x, y + i, tone(p, -0.55 + i * 0.17))


def foundation(t, W, H, stone="#9a98a8"):
    s = ramp(stone, 5)
    t.rect(1, H - 5, W - 2, 4, s[2])
    t.hline(1, W - 2, H - 5, s[4])
    t.hline(1, W - 2, H - 2, s[0])
    for x in range(3, W - 2, 9):
        t.vline(x, H - 4, H - 3, s[1])
        t.vline(x + 4, H - 4, H - 3, s[3])


# ---------------------------------------------------------------- windows and doors

def window(t, x, y, w, h, trim, glass="#7fb8d8", shutters=None, box=None, awning=None,
           arch=False, sill=True):
    """Framed sash window. Glass runs light at the top to deeper at the
    bottom, with a diagonal reflection and a cross of glazing bars."""
    g = ramp(glass, 5)
    if arch:  # semicircular head above the sash, trim then glass
        hw = (w + 1) / 2
        for yy in range(y - 4, y):
            for xx in range(x - 1, x + w + 1):
                dxa = (xx + 0.5 - (x + w / 2)) / (hw + 0.5)
                dya = (yy + 0.5 - y) / 4.2
                if dxa * dxa + dya * dya <= 1:
                    t.set(xx, yy, trim)
                dxa = (xx + 0.5 - (x + w / 2)) / (hw - 0.6)
                dya = (yy + 0.5 - y) / 3.0
                if x <= xx < x + w and dxa * dxa + dya * dya <= 1:
                    t.set(xx, yy, g[4])
        t.set(x + w // 2, y - 4, tone(trim, -0.25))  # keystone
    t.rect(x - 1, y - 1, w + 2, h + 2, trim)
    for yy in range(h):
        c = g[4] if yy < h * 0.25 else g[3] if yy < h * 0.6 else g[2]
        t.hline(x, x + w - 1, y + yy, c)
    for i in range(min(3, w // 3)):  # two short reflection glints, top-left pane
        t.set(x + 1 + i, y + 2 - i, "#eef8fb")
    if h >= 8:
        t.set(x + 1, y + 4, "#eef8fb")
        t.set(x + 2, y + 3, "#eef8fb")
    if w >= 7:
        t.vline(x + w // 2, y, y + h - 1, trim)
    if h >= 8:
        t.hline(x, x + w - 1, y + h // 2, trim)
    if not arch:
        t.hline(x, x + w - 1, y, tone(trim, -0.35))  # inner shadow under the head
    if shutters:
        sh = ramp(shutters, 5)
        for sx in (x - 4, x + w + 1):
            t.rect(sx, y - 1, 3, h + 2, sh[2])
            t.vline(sx, y - 1, y + h, sh[3])
            t.vline(sx + 2, y - 1, y + h, sh[1])
            for yy in range(y, y + h, 2):
                t.hline(sx, sx + 2, yy, sh[1])
    if sill:
        t.hline(x - 2, x + w + 1, y + h + 1, tone(trim, 0.2))
    if box:
        bx = ramp("#8a5a34", 5)
        t.rect(x - 1, y + h + 2, w + 2, 3, bx[2])
        t.hline(x - 1, x + w, y + h + 2, bx[3])
        t.hline(x - 1, x + w, y + h + 4, bx[0])
        for i, xx in enumerate(range(x, x + w, 2)):
            t.set(xx, y + h + 1, box[i % len(box)])
            t.set(xx + 1, y + h + 1, "#4f9a3a")
            t.set(xx + 1, y + h, "#6ab84a" if i % 2 else box[(i + 1) % len(box)])
    if awning:
        a, b = awning
        top = y - 7
        for yy in range(top, y - 2):
            for xx in range(x - 3, x + w + 3):
                c = a if ((xx - x + 3) // 3) % 2 == 0 else b
                t.set(xx, yy, tone(c, 0.25) if yy == top else c)
        for xx in range(x - 3, x + w + 3):  # scalloped hem
            if (xx - x + 3) % 3 != 2:
                c = a if ((xx - x + 3) // 3) % 2 == 0 else b
                t.set(xx, y - 2, tone(c, -0.3))


def door_frame(t, dx, H, trim, transom=True, hood=None):
    """Frames the door tile (the Door sprite fills x dx..dx+15, the bottom
    16 rows): posts, a lintel, a glazed fanlight and an optional hood."""
    t.rect(dx, H - 17, 16, 13, "#3a2a26")  # opening (covered by the door)
    for px in (dx - 2, dx + 16):
        t.rect(px, H - 21, 2, 17, trim)
        t.vline(px + 1, H - 21, H - 5, tone(trim, -0.3))
    t.rect(dx - 3, H - 22, 22, 2, trim)
    t.hline(dx - 3, dx + 18, H - 22, tone(trim, 0.3))
    if transom:
        t.rect(dx, H - 20, 16, 3, "#9cd0e0")
        t.hline(dx, dx + 15, H - 20, "#d8f0f6")
        for xx in range(dx + 3, dx + 16, 4):
            t.vline(xx, H - 20, H - 18, trim)
    if hood:  # a little gabled canopy over the door
        for i in range(5):
            t.hline(dx - 4 + i, dx + 19 - i, H - 23 - i, hood[2] if i else hood[0])
        t.hline(dx - 4, dx + 19, H - 23, hood[1])


def lantern(t, x, y):
    t.hline(x, x + 3, y, "#3a3640")  # bracket
    t.rect(x + 1, y + 1, 3, 5, "#3a3640")
    t.rect(x + 2, y + 2, 1, 3, "#ffd97a")
    t.set(x + 2, y + 2, "#fff4c8")
    t.hline(x + 1, x + 3, y + 6, "#5a5462")


def place_windows(zone, count, ww, gap):
    """x positions for `count` windows of width ww centred in zone (a, b)."""
    a, b = zone
    span = count * ww + (count - 1) * gap
    start = a + (b - a + 1 - span) // 2
    return [start + i * (ww + gap) for i in range(count)]


# ---------------------------------------------------------------- the facade

def building(name, wt, ht, door, spec):
    W, H = wt * 16, ht * 16
    t = Img(W, H)
    rng = random.Random(sum(map(ord, name)))
    trim = spec.get("trim", "#f4ecdc")
    eave = spec.get("eave", round(H * 0.42))
    wall_top = eave + 2
    dx = door * 16

    # roof (chimney first so the roof overlaps its foot)
    ridge = spec.get("ridge", min(W // 5, eave - 6))
    roof_top = spec.get("roof_top", 9 if "chimney" in spec else 3)
    rr = roof(t, W, roof_top, eave, spec["roof"], ridge, spec.get("roof_style", "shingle"))
    if spec.get("side_gable"):  # bargeboards down both ends of a side-gabled roof
        for x0 in (1, W - 3):
            t.vline(x0, roof_top, eave, trim)
            t.vline(x0 + 1, roof_top, eave, tone(trim, -0.4))
    if "chimney" in spec:  # rises from the ridge, never past the roof's edge
        cw = spec.get("chimney_w", 7)
        cx = max(1 + ridge + 3, min(W - 2 - ridge - cw - 3, spec["chimney"]))
        chimney(t, cx, 0, roof_top + 4, cw, rr[1])
    # walls
    wall(t, 2, wall_top, W - 3, H - 5, spec["wall_kind"], spec["wall"], rng,
         trim=trim if spec.get("corners", True) else None)
    fascia(t, W, eave, trim)
    eave_shadow(t, W, eave + 2)
    foundation(t, W, H, spec.get("stone", "#9a98a8"))

    # gable and dormers sit on the roof
    gx = spec.get("gable")
    if gx is not None:
        cx = dx + 8 if gx == "door" else gx
        half = spec.get("gable_half", 15)
        gable(t, cx, half, spec.get("gable_top", 4), eave - 1, spec.get("gable_wall", spec["wall"]),
              rr, trim, spec.get("vent", "round"))
    for cx in spec.get("dormers", ()):
        dormer(t, cx, eave - 3, spec.get("gable_wall", spec["wall"]), rr, trim, spec.get("glass", "#7fb8d8"))
    if "extras_roof" in spec:
        spec["extras_roof"](t, W, H, eave, rr, trim)

    if "extras_back" in spec:
        spec["extras_back"](t, W, H, dx, wall_top, trim, rng)
    # door, sign and windows
    door_frame(t, dx, H, trim, transom=spec.get("transom", True),
               hood=rr[1:4] if spec.get("hood") else None)
    sign = SHOP_NAMES.get(name)
    sl, sr = dx - 4, dx + 20
    if sign:
        sw = sign_width(sign)
        sy = wall_top + 2
        painted_sign(t, dx + 8, sy, sign, spec["icon"])
        sl, sr = min(sl, dx + 8 - sw // 2 - 2), max(sr, dx + 8 - sw // 2 + sw + 1)
    ww, wh = spec.get("win", (12, 12))
    shut = spec.get("shutters")
    pad = 4 if shut else 1
    wy = spec.get("win_y", wall_top + 6)
    zones = [(5 + pad, sl - 3 - pad), (sr + 3 + pad, W - 6 - pad)]
    if spec.get("skip_right"):
        zones = zones[:1]
    if spec.get("skip_left"):
        zones = zones[1:]
    plans = []
    for zone in zones:
        room = zone[1] - zone[0] + 1
        n = max(0, min(spec.get("max_win", 2), (room + 6 + pad * 2) // (ww + 6 + pad * 2)))
        zw, zshut = ww, shut
        if n == 0 and room + 2 * pad >= 8:  # a slim window fits where a full one can't
            n, zshut = 1, None
            zw = min(ww, room + 2 * pad - 2)
            zone = (zone[0] - pad, zone[1] + pad)
        plans.append([zone, n, zw, zshut])
    if len(plans) == 2 and not spec.get("asymmetric"):  # both sides match
        n = min(p[1] for p in plans)
        zw = min(p[2] for p in plans)
        zshut = shut if all(p[3] for p in plans) else None
        for p in plans:
            if p[3] and not zshut:
                p[0] = (p[0][0] - pad, p[0][1] + pad)
            p[1:] = [n, zw, zshut]
    for zone, n, zw, zshut in plans:
        for x in place_windows(zone, n, zw, 6 + pad * 2):
            window(t, x, wy, zw, wh, trim, spec.get("glass", "#7fb8d8"), zshut, spec.get("box"),
                   spec.get("awning"), spec.get("arch", False))
    if spec.get("lanterns"):
        lantern(t, dx - 7, H - 24)
        lantern(t, dx + 19, H - 24)
    if "extras" in spec:
        spec["extras"](t, W, H, dx, wall_top, trim, rng)
    t.outline_colored(-1.0)
    return name, t


def forge_yard():
    """A planted anvil and a stave-built quench tub, in a 3 by 2 tile bay."""
    t = Img(48,32)
    t.ellipse(22,27,20,3,"#776e66")
    # Banded oak stump, end grain visible under the anvil foot.
    t.rect(10,16,15,11,"#78563b")
    t.ellipse(17,26,8,3,"#604736")
    t.ellipse(17,16,8,3,"#af8456")
    for x in (12,17,22):
        t.vline(x,19,26,"#9a7050")
    t.rect(9,22,17,2,"#565458")
    # Long horn, broad table, narrow waist and flared feet.
    for y,(left,right) in enumerate(((2,29),(3,29),(5,28),(7,26),(10,25),(13,23),
                                     (14,22),(14,21),(13,22),(12,23),(10,25))):
        t.hline(left,right,5+y,"#444751" if y>2 else "#76818b")
    t.hline(2,29,5,"#c5ced0")
    t.hline(10,25,15,"#93989b")
    t.hline(13,20,11,"#69717b")
    # An ember-coloured workpiece rests on the face.
    t.hline(17,25,4,"#b86d45")
    t.hline(18,22,4,"#f6be70")
    t.rect(32,18,13,8,"#855f43")
    t.ellipse(38,26,6,2,"#624e40")
    for x in (33,37,42): t.vline(x,20,25,"#ad865d")
    t.rect(32,23,13,2,"#5b6262")
    t.ellipse(38,18,7,4,"#c1966d")
    t.ellipse(38,18,5,2,"#587e80")
    t.hline(36,39,17,"#b2cfbf")
    return t


# ---------------------------------------------------------------- per-building details

def _planters(t, W, H, dx, wall_top, trim, rng):
    """Farmhouse: sunflowers in wooden planter boxes either side of the door."""
    wd = ramp("#8a5a34", 5)
    for x0, x1 in ((6, dx - 7), (dx + 23, W - 7)):
        for x in range(x0 + 3, x1 - 1, 8):  # stalks and heads
            top = H - 20 - (x * 7) % 3
            t.vline(x, top + 3, H - 9, "#4f8a3a")
            t.set(x + 1, top + 7, "#6ab84a")
            t.set(x - 1, top + 9, "#6ab84a")
            t.ellipse(x + 0.5, top + 1.5, 2.4, 2.4, "#f2b82a")
            t.ellipse(x + 0.5, top + 1.5, 1.2, 1.2, "#7a4a1a")
            t.set(x - 1, top, "#ffe27a")
        t.rect(x0, H - 10, x1 - x0 + 1, 5, wd[2])
        t.hline(x0, x1, H - 10, wd[4])
        t.hline(x0, x1, H - 6, wd[0])
        for x in range(x0 + 4, x1, 6):
            t.vline(x, H - 9, H - 7, wd[1])


def _seed_trays(t, W, H, dx, wall_top, trim, rng):
    wd = ramp("#a8784a", 5)
    for x0 in (dx - 14, dx + 22):
        t.rect(x0, H - 10, 10, 5, wd[2])
        t.hline(x0, x0 + 9, H - 10, wd[4])
        t.hline(x0, x0 + 9, H - 7, wd[1])
        for x in range(x0 + 1, x0 + 9, 2):
            t.set(x, H - 11, "#6ab84a")
            t.set(x + 1, H - 12, "#8ad060")
            t.set(x, H - 12, "#4f9a3a")


def _barrel(t, x, y):
    b = ramp("#8a5a34", 5)
    t.rect(x, y, 7, 9, b[2])
    t.vline(x, y, y + 8, b[3])
    t.vline(x + 6, y, y + 8, b[0])
    for yy in (y + 1, y + 7):
        t.hline(x, x + 6, yy, "#5a5662")
    t.ellipse(x + 3.5, y, 3.5, 1.2, b[1])


def _forge_extras(t, W, H, dx, wall_top, trim, rng):
    _barrel(t, W - 14, H - 14)
    t.ellipse(W - 10.5, H - 14, 2.5, 0.9, "#5a8ab0")  # water in the quench barrel


def _pot_plant(t, x, base_y):
    """A terracotta pot with a rim and a leafy herb, 7 px wide."""
    pot = ramp("#c0684a", 5)
    for i, y in enumerate(range(base_y - 5, base_y)):  # tapered pot
        t.hline(x + (i > 2), x + 6 - (i > 2), y, pot[3] if i == 0 else pot[2])
        t.set(x + 6 - (i > 2), y, pot[1])
    t.hline(x - 1, x + 7, base_y - 6, pot[4])  # rim
    t.hline(x - 1, x + 7, base_y - 5, pot[1])
    leaf = ramp("#5aa648", 5)
    for lx, ly, c in ((1, -8, 3), (3, -10, 4), (5, -8, 2), (2, -7, 2), (4, -7, 1), (3, -8, 3),
                      (0, -7, 1), (6, -7, 1), (2, -9, 3), (4, -9, 4), (3, -11, 4)):
        t.set(x + lx, base_y + ly, leaf[c])


def _herb_pots(t, W, H, dx, wall_top, trim, rng):
    for x in (dx - 11, dx + 20):
        _pot_plant(t, x, H - 5)


def _clock_tower(t, W, H, eave, rr, trim):
    cx = W // 2
    br = ramp("#c87a5a", 5)
    t.rect(cx - 8, 8, 16, 18, br[2])  # tower
    t.vline(cx - 8, 8, 25, br[3])
    t.vline(cx + 7, 8, 25, br[0])
    t.hline(cx - 8, cx + 7, 25, br[0])
    t.rect(cx - 9, 7, 18, 2, trim)
    for i in range(7):  # pyramid cap
        t.hline(cx - 9 + i, cx + 8 - i, 6 - i, rr[4] if i < 6 else rr[0])
        t.set(cx - 9 + i, 6 - i, rr[6])
        t.set(cx + 8 - i, 6 - i, rr[1])
    t.ellipse(cx, 16.5, 6, 6, trim)  # clock
    t.ellipse(cx, 16.5, 5, 5, "#fbf3dc")
    for a, b in ((0, -4), (4, 0), (0, 4), (-4, 0)):
        t.set(cx + a, 16 + b, "#5a4a3a")
    t.vline(cx, 13, 16, "#2a2230")  # hands at ten past
    t.hline(cx, cx + 2, 16, "#2a2230")


def _library_extras(t, W, H, dx, wall_top, trim, rng):
    for px in (dx - 7, dx + 21):  # stone pilasters
        top = wall_top + 16
        t.rect(px, top, 3, H - top - 5, "#e4dccb")
        t.vline(px, top, H - 6, "#f6f0e2")
        t.vline(px + 2, top, H - 6, "#b4aa98")
        t.rect(px - 1, top - 2, 5, 2, "#f6f0e2")
        t.hline(px - 1, px + 3, top - 2, "#ffffff")


def _barn_doors(t, x0, x1, H, top, trim, wood):
    """Big sliding workshop doors with X braces and a hanging rail."""
    w = ramp(wood, 5)
    t.hline(x0 - 2, x1 + 2, top - 2, "#4a4652")
    t.rect(x0 - 1, top - 1, x1 - x0 + 3, H - 4 - top + 1, trim)
    t.rect(x0, top, x1 - x0 + 1, H - 5 - top + 1, w[2])
    for x in range(x0, x1 + 1, 3):
        t.vline(x, top, H - 5, w[1])
    mid = (x0 + x1) // 2
    t.vline(mid, top, H - 5, trim)
    for a, b in ((x0, mid - 1), (mid + 1, x1)):
        n = b - a
        hgt = H - 5 - top
        for i in range(n + 1):
            y1 = top + i * hgt // max(1, n)
            t.set(a + i, y1, trim)
            t.set(b - i, y1, trim)
        t.hline(a, b, top + hgt // 2, trim)


def _log_stack(t, x0, base_y, cols=4, rows=3):
    """Cut logs stacked in a pyramid, end grain facing out."""
    lw = ramp("#c89a62", 5)
    bark = ramp("#6a4428", 5)
    for r in range(rows):
        n = cols - r
        y = base_y - 3 - r * 5
        for c in range(n):
            x = x0 + r * 3 + c * 6 + 3
            t.ellipse(x, y, 3.2, 2.8, bark[1])
            t.ellipse(x - 0.3, y - 0.3, 2.4, 2.0, lw[3])
            t.ellipse(x, y, 1.2, 1.0, lw[1])  # growth ring
            t.set(int(x) - 1, int(y) - 1, lw[4])


def _carpentry_extras(t, W, H, dx, wall_top, trim, rng):
    _barn_doors(t, 7, dx - 10, H, wall_top + 17, trim, "#8a5a34")
    _log_stack(t, W - 32, H - 4)


def _ranch_extras(t, W, H, dx, wall_top, trim, rng):
    _barn_doors(t, 8, dx - 18, H, wall_top + 8, trim, "#a83a2e")
    t.rect(W - 22, H - 12, 12, 7, "#e0c060")  # hay bale
    for y in (H - 12, H - 9):
        t.hline(W - 22, W - 11, y, "#c8a040")
    t.vline(W - 16, H - 12, H - 6, "#8a6a2a")


def _tackle_extras(t, W, H, dx, wall_top, trim, rng):
    # life ring on the wall right of the door: white with four red bands
    cx, cy = dx + 26, wall_top + 18
    for y in range(cy - 5, cy + 6):
        for x in range(cx - 5, cx + 6):
            d = ((x - cx) ** 2 + (y - cy) ** 2) ** 0.5
            if 2.2 <= d <= 4.8:
                band = abs(x - cx) <= 1 or abs(y - cy) <= 1
                c = "#d04a3a" if band else "#f6f2e6"
                if d > 4.0 and not band:
                    c = "#c8c4b8"
                t.set(x, y, c)
    # coiled rope by the step
    rope = ramp("#c8a068", 5)
    t.ellipse(dx - 7, H - 7, 4.5, 2.4, rope[1])
    t.ellipse(dx - 7, H - 7.5, 3.6, 1.8, rope[3])
    t.ellipse(dx - 7, H - 7.5, 2, 0.9, rope[1])
    t.set(dx - 10, H - 8, rope[4])
    # a crate of the day's catch
    cr = ramp("#a8784a", 5)
    t.rect(dx + 21, H - 11, 11, 6, cr[2])
    t.hline(dx + 21, dx + 31, H - 11, cr[4])
    t.hline(dx + 21, dx + 31, H - 8, cr[1])
    t.vline(dx + 21, H - 11, H - 6, cr[3])
    t.vline(dx + 31, H - 11, H - 6, cr[0])
    for x in (dx + 23, dx + 27):  # fish heads and tails poking out
        t.hline(x, x + 3, H - 12, "#8ab8d8")
        t.set(x, H - 12, "#4a7aa8")
        t.set(x + 3, H - 13, "#c0dcec")


def _house_porch(t, W, H, dx, wall_top, trim, rng):
    t.rect(dx - 4, H - 5, 24, 2, "#b8a890")  # stone stoop
    t.hline(dx - 4, dx + 19, H - 5, "#dcd0bc")


def _conservatory(t, W, H, dx, wall_top, trim, rng):
    """Seed shop: a glass growing-house built onto the left of the shop."""
    x0, y0 = 4, wall_top + 3
    x1 = dx + 8 - sign_width("SEEDS") // 2 - 4
    t.rect(x0 - 1, y0 - 1, x1 - x0 + 3, H - 5 - y0 + 1, "#ffffff")
    for y in range(y0, H - 5):
        for x in range(x0, x1 + 1):
            c = "#b8e0d4" if y < y0 + 6 else "#94cbbd" if y < H - 16 else "#7ab8a6"
            if (x - x0) % 6 == 5 or (y - y0) % 8 == 7:
                c = "#ffffff"  # glazing bars
            t.set(x, y, c)
    for i in range(5):  # sheen
        t.set(x0 + 1 + i, y0 + 6 - i, "#e8f8f2")
    for x in range(x0 + 2, x1 - 1, 4):  # seedlings and pots behind the glass
        t.rect(x, H - 9, 3, 3, "#c06a4a")
        t.set(x + 1, H - 10, "#5aa648")
        t.set(x, H - 11, "#7ac860")
        t.set(x + 2, H - 11, "#7ac860")
    t.hline(x0 - 1, x1 + 1, H - 6, "#e8e8e0")
    t.vline(x1 + 1, y0 - 1, H - 6, "#c8d0cc")  # shaded right frame


def _furnace(t, W, H, dx, wall_top, trim, rng):
    """Forge: a brick-arched furnace mouth in the right wall. Inside, a raised
    stone hearth with a bed of glowing coals and tongues of flame; the
    inner arch catches the firelight."""
    import math as _m
    cx, spring, base = W - 22, wall_top + 18, H - 5
    br = ramp("#a85a44", 5)
    outer, inner = 11, 8
    for y in range(spring - outer, base):  # brick surround and dark mouth
        for x in range(cx - outer, cx + outer + 1):
            dxx, dyy = x + 0.5 - (cx + 0.5), y + 0.5 - spring
            r = (dxx * dxx + (min(0, dyy)) ** 2) ** 0.5
            if dyy < 0 and r > outer:
                continue
            if abs(dxx) > outer:
                continue
            if (dyy < 0 and r <= inner) or (dyy >= 0 and abs(dxx) <= inner):
                glow = max(0.0, 1 - (base - y) / 20)
                t.set(x, y, "#5a2a1a" if glow > 0.55 else "#3a1e18" if glow > 0.25 else "#24140f")
                continue
            if dyy < 0:  # voussoirs follow the curve
                ang = _m.atan2(-dyy, dxx)
                c = br[3] if int(ang / 0.33) % 2 else br[2]
                if r > outer - 1:
                    c = br[1]
            else:
                c = br[2] if ((y - spring) // 3 + (x > cx)) % 2 else br[3]
                if (y - spring) % 3 == 2:
                    c = "#d8c0a8"
            t.set(x, y, c)
    t.set(cx, spring - outer, "#d8c0a8")  # keystone
    t.set(cx + 1, spring - outer, "#d8c0a8")
    st = ramp("#8a8496", 5)  # raised hearth
    t.rect(cx - inner, base - 4, 2 * inner + 1, 4, st[2])
    t.hline(cx - inner, cx + inner, base - 4, st[4])
    for x in range(cx - inner + 3, cx + inner, 5):
        t.vline(x, base - 3, base - 1, st[1])
    coal = ("#7a2a12", "#c8481c", "#f0782a", "#ffc860")
    for x in range(cx - inner + 1, cx + inner):  # coal bed
        h = 2 + (x * 5 % 3 == 0)
        for i in range(h):
            t.set(x, base - 5 - i, coal[min(3, (x * 7 + i * 3) % 4)])
    for fx, fh in ((-5, 7), (-1, 10), (3, 8), (6, 5)):  # flames: wide base, tapering tip
        for i in range(fh):
            w = max(0, round((fh - i) / fh * 3.0) - 1)
            c = "#ffe890" if i < fh * 0.35 else "#f8a040" if i < fh * 0.75 else "#e8602a"
            t.hline(cx + fx - w, cx + fx + w, base - 7 - i, c if i else "#f8a040")
        t.set(cx + fx, base - 7 - fh, "#ffe890")
    for i in range(inner * 2 - 1):  # firelight on the inner arch
        t.set(cx - inner + 1 + i, spring - inner + 1 if abs(i - inner + 1) < 4 else spring - inner + 2, "#7a3a22")


def _tackle_porch(t, W, H, dx, wall_top, trim, rng):
    """Tackle shop: a boardwalk porch on posts with a fishing net draped
    from the left post and floats on a line."""
    wd = ramp("#9a6a44", 5)
    t.rect(1, H - 5, W - 2, 3, wd[2])  # boardwalk over the foundation
    t.hline(1, W - 2, H - 5, wd[4])
    for x in range(4, W - 2, 5):
        t.vline(x, H - 4, H - 3, wd[1])
    for px in (3, W - 6):
        t.rect(px, wall_top + 1, 3, H - 6 - wall_top, wd[2])
        t.vline(px, wall_top + 1, H - 6, wd[4])
        t.vline(px + 2, wall_top + 1, H - 6, wd[0])
    for x in range(8, W - 8, 9):  # floats on a rope under the eave
        t.set(x, wall_top + 1, "#d84a3a")
        t.set(x + 1, wall_top + 1, "#f4f0e4")
    t.hline(4, W - 5, wall_top, "#8a6a3a")


def _house_turret(t, W, H, dx, wall_top, trim, rng):
    """A round corner turret with a conical roof and an arched window."""
    _house_porch(t, W, H, dx, wall_top, trim, rng)
    x0, x1 = 2, 19
    br = ramp("#e4ac9e", 6)
    for x in range(x0, x1 + 1):
        k = (x - x0) / (x1 - x0)
        c = br[4] if k < 0.25 else br[3] if k < 0.6 else br[2] if k < 0.85 else br[1]
        t.vline(x, 14, H - 5, c)
    for y in range(17, H - 5, 4):  # brick courses wrap around the drum
        for x in range(x0, x1 + 1):
            t.set(x, y, br[2] if x < x0 + 4 else br[1])
    t.vline(x1 + 1, 14, H - 5, br[0])  # where the drum meets the wall
    rr = ramp("#6e5a48", 7)
    cx = (x0 + x1) / 2
    for y in range(0, 15):
        half = (y + 1) * 0.68
        for x in range(round(cx - half), round(cx + half) + 1):
            k = (x - (cx - half)) / max(1, 2 * half)
            i = 5 if k < 0.3 else 4 if k < 0.6 else 3 if k < 0.85 else 1
            if y % 3 == 2:
                i -= 1
            t.set(x, y, rr[max(0, i)])
    t.hline(x0 - 1, x1 + 1, 14, trim)
    t.hline(x0 - 1, x1 + 1, 15, tone(trim, -0.45))
    t.set(round(cx), 0, "#e8c060")  # finial
    window(t, 7, 26, 7, 11, trim, "#7fb8d8", arch=True, box=FLOWERS)


FLOWERS = ("#e8506a", "#f6d04a", "#f4f0f8", "#9a6ad0")
WARM = "#f0c070"

SPECS = {
    "Farmhouse": dict(roof="#536879", roof_style="slate", wall_kind="stone", wall="#e8d8af", trim="#fff0ca",
                      shutters="#397e9c", gable="door", gable_half=17, chimney=84,
                      glass=WARM, extras=_planters, hood=False),
    "Shop_Seeds": dict(roof="#5aa44a", roof_style="scallop", wall_kind="siding", wall="#f2e6c8", trim="#ffffff",
                       icon="sprout", awning=("#4f9a3a", "#fbf6e8"), box=FLOWERS, win_y=46, max_win=1,
                       skip_left=True, extras_back=_conservatory, extras=_seed_trays),
    "Shop_Inn": dict(roof="#9e3a30", wall_kind="timber", wall="#f2e8d6", trim="#f6eedc", icon="mug",
                     glass=WARM, box=FLOWERS, dormers=(22, 90), chimney=92, lanterns=True, corners=False,
                     win_y=45, max_win=1),
    "Shop_Forge": dict(roof="#4e5e72", roof_style="slate", wall_kind="stone", wall="#9a98a8", trim="#c8c8d0",
                       icon="anvil", glass="#f0904a", chimney=58, chimney_w=11, corners=False, win_y=46, max_win=1,
                       skip_right=True, extras_back=_furnace, extras=_forge_extras),
    "Shop_Clinic": dict(roof="#4a9aa8", wall_kind="siding", wall="#f8f8f4", trim="#ffffff", icon="heart",
                        gable="door", gable_half=14, gable_wall="#e8f0f4", awning=("#4a8ac8", "#ffffff"), win_y=46,
                        max_win=1, extras=_herb_pots),
    "Shop_Hall": dict(roof="#3e60a8", roof_style="slate", roof_top=12, ridge=14, wall_kind="brick",
                      wall="#b8644c", trim="#f4ecdc", icon="star", shutters="#3e60a8", arch=True,
                      win=(10, 12), win_y=47, max_win=1, corners=False, extras_roof=_clock_tower,
                      lanterns=True),
    "Shop_Library": dict(roof="#6e5e86", roof_style="slate", wall_kind="stone", wall="#cec6b4", trim="#f4ecdc",
                         icon="book", gable="door", gable_half=20, vent="rose", roof_top=2, arch=True, win=(10, 18), win_y=58,
                         max_win=2, corners=False, extras_back=_library_extras, lanterns=False),
    "Shop_Carpentry": dict(roof="#7a4a28", wall_kind="log", wall="#b07a44", trim="#e8c890", icon="saw",
                           shutters="#5a8a3a", chimney=100, ridge=0, side_gable=True, corners=False, skip_left=True, max_win=1,
                           win_y=44, extras=_carpentry_extras),
    "Shop_Ranch": dict(roof="#a8342c", wall_kind="board", wall="#c0503e", trim="#f6f0e4", icon="cow",
                       gable="door", gable_half=22, vent="loft", skip_left=True, max_win=2, win_y=44,
                       extras=_ranch_extras),
    "Shop_Tackle": dict(roof="#3a9494", wall_kind="board", wall="#6e92ba", trim="#f4f0e4", icon="fish",
                        awning=("#2f8a80", "#fbf6e8"), win_y=46, max_win=1, extras_back=_tackle_porch,
                        extras=_tackle_extras),
    "House1": dict(roof="#b04a3a", wall_kind="siding", wall="#f2d890", trim="#fbf6ea", shutters="#b04a3a",
                   box=FLOWERS, gable="door", gable_half=13, chimney=58, win=(10, 10), max_win=1,
                   extras=_house_porch),
    "House2": dict(roof="#4a6eb2", roof_style="slate", wall_kind="siding", wall="#b0d0ea", trim="#fbf6ea",
                   shutters="#4a6eb2", box=FLOWERS, dormers=(40,), chimney=10, win=(10, 10), max_win=1,
                   hood=True, extras=_house_porch),
    "House3": dict(roof="#6e5a48", roof_style="scallop", wall_kind="brick", wall="#e4ac9e", trim="#fbf6ea",
                   shutters="#5a8a5a", box=FLOWERS, chimney=60, hood=True, win=(10, 10), skip_left=True,
                   max_win=1, corners=False, extras=_house_turret),
}

SIZES = {  # name: (width tiles, height tiles, door column) - must match the maps
    "Farmhouse": (7, 5, 3), "Shop_Seeds": (7, 5, 3), "Shop_Inn": (7, 5, 3), "Shop_Forge": (6, 5, 2),
    "Shop_Clinic": (6, 5, 2), "Shop_Hall": (6, 5, 2), "Shop_Library": (8, 6, 3), "Shop_Carpentry": (8, 5, 3),
    "Shop_Ranch": (9, 5, 4), "Shop_Tackle": (7, 5, 3), "House1": (5, 4, 2), "House2": (5, 4, 2),
    "House3": (5, 4, 2),
}


def all_buildings():
    """Every building the maps reference: (spriteId, Img)."""
    for name, (wt, ht, door) in SIZES.items():
        yield building(name, wt, ht, door, SPECS[name])
