"""The valley shuttle: a little coach that carries players between stops
(fast travel), its waiting shelter at Briarwick Crossroads, the stop post
used everywhere else, and the shore gull. Lit from the top-left like the
rest of the art."""
from pixel import Img, ramp, tone

OUT = "#2a2230"
TEAL = ramp("#2f8a80", 6)  # 0 darkest .. 5 lightest
CREAM = ramp("#efe2b8", 5)
WOOD = ramp("#9a643a", 5)
GLASS = ramp("#8fc6d0", 5)
STEEL = ramp("#8c96a0", 5)
BRASS = "#f2c85a"


def _round_rect(t, x0, y0, x1, y1, r, c):
    """Filled rectangle with corners of radius r (inclusive bounds)."""
    for y in range(y0, y1 + 1):
        inset = 0
        if y - y0 < r:
            inset = r - round(((r * r) - (r - (y - y0) - 0.5) ** 2) ** 0.5)
        elif y1 - y < r:
            inset = r - round(((r * r) - (r - (y1 - y) - 0.5) ** 2) ** 0.5)
        t.hline(x0 + inset, x1 - inset, y, c)


def _wheel(t, cx, cy):
    t.ellipse(cx, cy, 5.8, 5.8, "#22202a")  # tyre
    t.ellipse(cx - 0.3, cy - 0.3, 4.9, 4.9, "#3a3842")
    t.ellipse(cx, cy, 2.9, 2.9, CREAM[1])  # hub cap
    t.ellipse(cx - 0.4, cy - 0.4, 2.1, 2.1, CREAM[3])
    t.set(cx, cy, STEEL[0])
    t.set(cx - 1, cy - 1, "#fffbe8")
    t.set(cx - 3, cy - 4, "#5a5862")  # tyre glint


def _window(t, x, y, w, h, curtain=True):
    t.rect(x - 1, y - 1, w + 2, h + 2, CREAM[0])  # frame shadow
    for yy in range(h):
        c = GLASS[4] if yy < 2 else GLASS[3] if yy < h // 2 else GLASS[2]
        t.hline(x, x + w - 1, y + yy, c)
    for i in range(3):  # diagonal sheen
        t.set(x + 2 + i, y + h - 2 - i, GLASS[4])
        t.set(x + 3 + i, y + h - 2 - i, "#e8f6f4")
    if curtain:  # tied-back curtains in both corners
        for yy in range(h):
            k = 1 if yy < 3 else 0
            t.hline(x, x + k, y + yy, "#e0909a" if yy else "#f4c0b8")
            t.hline(x + w - 1 - k, x + w - 1, y + yy, "#c87880" if yy else "#f4c0b8")


def shuttle():
    """Side view of the valley coach facing right: teal and cream body, a
    wooden skirt, curtained windows, a passenger door, roof rack with
    luggage and a brass lamp. 96x48 (6 x 3 tiles)."""
    t = Img(96, 48)
    # roof rack and luggage (drawn first so the roof overlaps the rails)
    t.hline(14, 72, 8, STEEL[1])
    for x in (16, 30, 44, 58, 70):
        t.vline(x, 8, 11, STEEL[1])
    t.rect(18, 2, 16, 7, WOOD[2])  # steamer trunk
    t.hline(18, 33, 2, WOOD[4])
    t.vline(18, 2, 8, WOOD[3])
    t.hline(18, 33, 5, WOOD[0])
    for x in (22, 29):
        t.vline(x, 2, 8, STEEL[3])
    t.rect(25, 5, 2, 2, BRASS)
    t.rect(37, 4, 12, 5, "#c89a5a")  # rolled canvas bundle
    t.hline(37, 48, 4, "#e0bc80")
    for x in (40, 45):
        t.vline(x, 4, 8, "#7a4a2a")
    t.rect(52, 5, 9, 4, "#6a8a4a")  # crate of greens
    for x in range(53, 60, 2):
        t.set(x, 4, "#8ac058")
        t.set(x + 1, 3, "#6aa848")
    # body: teal shell, rounded front nose on the right
    _round_rect(t, 3, 10, 88, 38, 5, TEAL[2])
    for y in range(22, 39):  # bonnet bulge at the front
        t.hline(86, 86 + min(6, (y - 20) // 2), y, TEAL[2])
    t.rect(92, 28, 1, 9, TEAL[1])
    t.hline(5, 86, 10, TEAL[4])  # roof highlight
    t.hline(4, 87, 11, TEAL[3])
    t.vline(3, 14, 35, TEAL[3])  # rear edge light
    # cream upper band with windows
    t.rect(5, 13, 80, 11, CREAM[3])
    t.hline(5, 84, 13, CREAM[4])
    t.hline(5, 84, 23, CREAM[1])
    for x in (8, 22, 36):
        _window(t, x, 14, 11, 8)
    # windscreen, sloped
    for y in range(14, 25):
        x0 = 76 + (y - 14) // 3
        t.hline(x0, 85 + (y - 14) // 2, y, GLASS[3] if y < 18 else GLASS[2])
    t.vline(76, 14, 24, CREAM[0])
    t.set(81, 16, "#e8f6f4")
    t.set(82, 15, "#e8f6f4")
    t.set(80, 17, "#e8f6f4")
    # belt line and lower teal panel
    t.hline(4, 91, 25, CREAM[4])
    t.hline(4, 91, 26, CREAM[2])
    t.rect(4, 27, 86, 7, TEAL[2])
    t.hline(4, 89, 27, TEAL[3])
    # leaf crest on the side panel
    cx, cy = 30, 30
    t.ellipse(cx, cy, 3.2, 2.4, CREAM[3])
    t.ellipse(cx, cy, 2.2, 1.4, "#5aa648")
    t.set(cx - 1, cy, "#8ad070")
    t.hline(cx + 3, cx + 13, cy, CREAM[2])  # pinstripe
    t.hline(cx - 13, cx - 3, cy, CREAM[2])
    # wooden skirt
    t.rect(4, 34, 85, 4, WOOD[2])
    t.hline(4, 88, 34, WOOD[4])
    t.hline(4, 88, 37, WOOD[0])
    for x in range(10, 88, 9):
        t.vline(x, 35, 36, WOOD[1])
    # passenger door with its own window, brass handle and a step
    dx = 56
    t.rect(dx, 13, 14, 25, TEAL[1])
    t.rect(dx + 1, 14, 12, 23, TEAL[2])
    t.vline(dx + 1, 14, 36, TEAL[3])
    _window(t, dx + 2, 15, 10, 8, curtain=False)
    t.rect(dx + 3, 27, 8, 6, TEAL[1])  # recessed lower panel
    t.rect(dx + 4, 28, 6, 4, TEAL[3])
    t.set(dx + 11, 25, BRASS)
    t.set(dx + 11, 26, "#a8782a")
    t.rect(dx - 1, 38, 16, 2, STEEL[2])  # step
    t.hline(dx - 1, dx + 14, 38, STEEL[4])
    # lamps and bumpers
    t.ellipse(90, 29, 2.2, 2.2, BRASS)
    t.ellipse(90, 29, 1.2, 1.2, "#fff2b0")
    t.rect(1, 28, 3, 4, "#c0403a")
    t.set(1, 28, "#f08070")
    t.rect(86, 37, 8, 2, STEEL[2])
    t.hline(86, 93, 37, STEEL[4])
    t.rect(1, 36, 6, 2, STEEL[2])
    # shade the far (right) end slightly, wheel arches
    for cxw in (20, 76):
        for y in range(32, 39):
            half = round((max(0, 42 - (y - 39) ** 2)) ** 0.5)
            t.hline(cxw - half, cxw + half, y, "#1e1a22")
        _wheel(t, cxw, 39)
    t.outline_colored(-1.2)
    # soft ground shadow under the coach
    shadow = Img(96, 48)
    shadow.ellipse(48, 45, 40, 1.8, "#000000")
    for y in range(48):
        for x in range(96):
            if t.px[y][x] is None and shadow.px[y][x]:
                t.px[y][x] = (0, 0, 0, 70)
    return t


def shelter():
    """Timber waiting shelter: striped canopy, back wall with a route map,
    a bench and a hanging lantern. 64x48 (4 x 3 tiles)."""
    t = Img(64, 48)
    # back wall planks
    t.rect(4, 14, 56, 22, WOOD[2])
    for y in range(16, 36, 4):
        t.hline(5, 58, y, WOOD[1])
    t.hline(4, 59, 14, WOOD[0])
    # route map poster
    t.rect(22, 18, 20, 12, CREAM[0])
    t.rect(23, 19, 18, 10, CREAM[3])
    t.hline(25, 39, 24, "#c06a4a")  # the route line
    for x, c in ((25, "#5aa648"), (30, "#e8a040"), (35, "#4a90c0"), (39, "#8a6ac8")):
        t.rect(x, 23, 2, 3, c)  # stops along it
    t.hline(24, 31, 20, CREAM[1])  # title lines
    t.hline(24, 28, 21, CREAM[1])
    # bench
    t.rect(8, 31, 48, 3, WOOD[3])
    t.hline(8, 55, 31, WOOD[4])
    t.rect(8, 34, 48, 1, WOOD[0])
    for x in (10, 30, 52):
        t.rect(x, 35, 2, 6, WOOD[1])
    # posts
    for x in (3, 58):
        t.rect(x, 10, 3, 32, WOOD[2])
        t.vline(x, 10, 41, WOOD[4])
        t.vline(x + 2, 10, 41, WOOD[0])
        t.rect(x - 1, 40, 5, 2, STEEL[1])  # iron feet
    # canopy: scalloped teal and cream stripes with a front fascia
    for y in range(2, 12):
        inset = max(0, 4 - y)
        for x in range(inset, 64 - inset):
            stripe = (x // 6) % 2
            c = TEAL[3] if stripe else CREAM[3]
            if y < 4:
                c = TEAL[4] if stripe else CREAM[4]
            t.set(x, y, c)
    t.hline(0, 63, 11, TEAL[1])
    for x in range(0, 64):  # scalloped lower edge
        if (x % 6) in (1, 2, 3, 4):
            t.set(x, 12, TEAL[2] if (x // 6) % 2 else CREAM[2])
        if (x % 6) in (2, 3):
            t.set(x, 13, TEAL[1] if (x // 6) % 2 else CREAM[1])
    # hanging lantern
    t.vline(48, 14, 16, STEEL[0])
    t.rect(46, 17, 5, 6, "#3a3842")
    t.rect(47, 18, 3, 4, "#ffd27a")
    t.set(47, 18, "#fff2c0")
    t.outline_colored(-1.2)
    return t


def stop_post():
    """Shuttle stop post: a round teal sign with a little coach on it, a
    timetable plate and a bell. 16x32."""
    t = Img(16, 32)
    t.rect(7, 10, 2, 20, STEEL[1])  # pole
    t.vline(7, 10, 29, STEEL[3])
    t.rect(5, 29, 6, 2, STEEL[0])  # foot
    t.ellipse(7.5, 6.5, 6, 6, CREAM[3])  # sign disc
    t.ellipse(7.5, 6.5, 5, 5, TEAL[2])
    t.ellipse(7, 6, 4, 4, TEAL[3])
    t.rect(4, 4, 7, 4, CREAM[4])  # tiny coach, facing right
    t.rect(11, 5, 1, 3, CREAM[4])
    t.set(5, 5, GLASS[2])
    t.set(7, 5, GLASS[2])
    t.set(9, 5, GLASS[2])
    t.set(5, 8, OUT)
    t.set(10, 8, OUT)
    t.rect(4, 15, 8, 7, CREAM[2])  # timetable plate
    for y in (16, 18, 20):
        t.hline(5, 10, y, CREAM[0])
    t.rect(10, 12, 3, 2, BRASS)  # bell
    t.set(11, 14, "#a8782a")
    t.outline_colored(-1.2)
    return t


def shore_gull(frame):
    """Gull standing on the sand. Frames: 0 idle, 1 head down, 2 wings up."""
    t = Img(16, 12)
    white, grey, dark = "#f6f4ec", "#b8c4c8", "#4a5560"
    t.ellipse(7, 7, 4.5, 2.6, white)  # body
    t.hline(4, 10, 9, "#dfe2dc")
    if frame == 2:  # wings raised
        for i in range(5):
            t.set(5 - i, 5 - i // 2, grey)
            t.set(6 - i, 5 - i // 2, grey)
            t.set(9 + i, 5 - i // 2, grey)
        t.set(1, 3, dark)
        t.set(13, 3, dark)
    else:
        t.ellipse(6.5, 6.6, 3.4, 1.6, grey)  # folded wing
        t.hline(2, 4, 7, dark)  # wingtip
    t.rect(1, 6, 2, 1, dark)  # tail
    hy = 6 if frame == 1 else 3
    t.ellipse(11, hy + 1, 1.8, 1.8, white)  # head
    t.vline(10, hy + 2, 6, white)  # neck
    t.set(11, hy, OUT)  # eye
    t.hline(13, 14, hy + 1, "#f0b040")  # beak
    t.set(14, hy + 2, "#d06030")
    for x in (6, 8):  # legs
        t.vline(x, 9, 10, "#e08a50")
    t.outline_colored(-1.3)
    return t


# ---------------------------------------------------------------- delivery box (Phase 5)

def delivery_box(open_lid=False):
    """The farm's Delivery Box, 32x24: an oak crate on little feet with a
    teal painted lid, brass corner caps and hinge, and a cream envelope badge
    on the front. Items put in are collected overnight. The open frame shows
    the lid tipped back and the straw-lined inside."""
    t = Img(32, 24)
    w = ramp("#9a643a", 6)
    teal = ramp("#2f8a80", 6)
    body_top = 11
    # feet and shadow
    for fx in (3, 26):
        t.rect(fx, 22, 3, 2, w[0])
    # body: horizontal oak boards
    t.rect(2, body_top, 28, 11, w[2])
    for y in range(body_top, body_top + 11):
        if (y - body_top) % 4 == 3:
            t.hline(2, 29, y, w[1])
        elif (y - body_top) % 4 == 0:
            t.hline(2, 29, y, w[3])
    t.vline(2, body_top, body_top + 10, w[4])
    t.vline(29, body_top, body_top + 10, w[0])
    t.hline(2, 29, body_top + 10, w[0])
    # brass corner caps
    for cx in (2, 27):
        t.rect(cx, body_top + 7, 3, 4, "#d8a840")
        t.set(cx, body_top + 7, "#f6d878")
        t.rect(cx, body_top, 3, 2, "#d8a840")
    # envelope badge on the front
    t.rect(11, body_top + 3, 10, 6, CREAM[3])
    t.hline(11, 20, body_top + 3, CREAM[4])
    t.hline(11, 20, body_top + 8, CREAM[1])
    for i in range(5):
        t.set(11 + i, body_top + 3 + i * 4 // 5, CREAM[1])
        t.set(20 - i, body_top + 3 + i * 4 // 5, CREAM[1])
    t.set(15, body_top + 6, "#d04a3a")  # wax seal
    t.set(16, body_top + 6, "#d04a3a")
    if not open_lid:
        # closed lid: a teal slab with a rounded front edge and a brass hinge band
        t.rect(1, 6, 30, 5, teal[3])
        t.hline(2, 29, 5, teal[4])
        t.hline(1, 30, 6, teal[5])
        t.hline(1, 30, 9, teal[2])
        t.hline(1, 30, 10, teal[1])
        t.vline(1, 6, 10, teal[4])
        t.vline(30, 6, 10, teal[1])
        t.rect(14, 8, 4, 3, "#d8a840")  # latch
        t.set(15, 9, "#7a5a20")
    else:
        # inside: dark box with straw, lid tipped back above it
        t.rect(3, 8, 26, 4, "#3a2a20")
        for x in range(4, 28, 2):
            t.set(x, 10, "#d8b048")
            t.set(x + 1, 11, "#c8a038")
        t.hline(2, 29, 7, w[3])  # top rim of the body
        t.rect(2, 0, 28, 5, teal[2])  # lid seen from below, leaning back
        t.hline(3, 28, 0, teal[4])
        t.hline(2, 29, 4, teal[1])
        t.rect(14, 1, 4, 2, "#d8a840")
        for hx in (6, 24):  # hinges
            t.rect(hx, 5, 2, 2, "#d8a840")
    t.outline_colored(-1.2)
    return t
