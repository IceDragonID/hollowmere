"""Phase 5 shop interiors: wall + floor styles per shop, shop furniture and
per-shop props. All original designs.

Tiles (16x16): Wall_<Style>, WallBase_<Style>, Floor_<Style>.
Props: Int_<Name> (sizes noted per function; multi-tile props are features)."""
import math
import random

from pixel import Img, ramp, tone
import plants

# ---------------------------------------------------------------- walls + floors

WALL_STYLES = {
    # style: (base color, pattern)
    "Seed": ("#7aa860", "stripe"),  # soft green striped wallpaper
    "Forge": ("#8a8494", "stone"),  # rough stone
    "Carpentry": ("#b8743a", "plank"),  # warm planks
    "Ranch": ("#b85a42", "board"),  # red barn boards
    "Tackle": ("#5a8ab0", "plank"),  # sea-blue planks
    "Inn": ("#7a4a2e", "panel"),  # dark wood paneling
    "Clinic": ("#e8eef0", "tile"),  # white tile
}


def wall(style, base=False):
    color, pattern = WALL_STYLES[style]
    r = ramp(color, 5)
    t = Img(16, 16)
    t.rect(0, 0, 16, 16, r[2])
    rng = random.Random(len(style))
    if pattern == "stripe":
        for x in range(0, 16, 4):
            t.vline(x, 0, 15, r[3])
            t.vline(x + 2, 0, 15, tone(r[2], 0.1))
        for y in (4, 12):  # tiny leaf motif
            t.set(2 + (y // 4) % 2 * 8, y, "#f0e8c8")
    elif pattern == "stone":
        for y0 in range(0, 16, 5):
            off = (y0 // 5) * 5 % 8
            for x0 in range(-8 + off, 16, 8):
                for y in range(y0, min(16, y0 + 4)):
                    for x in range(max(0, x0), min(16, x0 + 7)):
                        t.set(x, y, r[3] if y == y0 else r[2] if x < x0 + 5 else r[1])
            t.hline(0, 15, min(15, y0 + 4), r[0])
    elif pattern in ("plank", "board"):
        step = 4 if pattern == "plank" else 5
        for x in range(0, 16, step):
            t.vline(x, 0, 15, r[1])
            t.vline(x + 1, 0, 15, r[3])
        if pattern == "board":
            t.hline(0, 15, 7, r[4])  # white cross rail
            t.hline(0, 15, 8, r[1])
    elif pattern == "panel":
        t.rect(2, 2, 12, 9, r[1])
        t.rect(3, 3, 10, 7, r[2])
        t.hline(3, 12, 3, r[3])
    elif pattern == "tile":
        for i in range(0, 16, 4):
            t.hline(0, 15, i, r[1])
            t.vline(i, 0, 15, r[1])
        t.hline(0, 15, 8, "#9ac8d8")  # blue accent band
    if base:  # baseboard on the lower wall row
        b = ramp(tone(color, -0.5), 5)
        t.rect(0, 12, 16, 4, b[2])
        t.hline(0, 15, 12, b[4])
        t.hline(0, 15, 15, b[0])
    else:  # crown trim
        t.rect(0, 0, 16, 2, r[3])
        t.hline(0, 15, 2, r[0])
    return t


def floor(style):
    t = Img(16, 16)
    if style == "Stone":  # forge: big flagstones
        r = ramp("#8a8090", 5)
        t.rect(0, 0, 16, 16, r[0])
        for x0, y0, w, h in ((0, 0, 9, 7), (10, 0, 6, 7), (0, 8, 5, 8), (6, 8, 10, 8)):
            t.rect(x0, y0, w, h, r[2])
            t.hline(x0, x0 + w - 1, y0, r[3])
            t.vline(x0 + w - 1, y0, y0 + h - 1, r[1])
    elif style == "Checker":  # clinic: clean checker tiles
        for y in range(16):
            for x in range(16):
                t.set(x, y, "#eef2f4" if ((x // 8) + (y // 8)) % 2 else "#a8c8d8")
        for i in (0, 8):
            t.hline(0, 15, i, "#8aa8b8")
            t.vline(i, 0, 15, "#8aa8b8")
    elif style == "Straw":  # ranch: boards with straw
        r = ramp("#a87a48", 5)
        for y0 in range(0, 16, 4):
            t.rect(0, y0, 16, 3, r[2])
            t.hline(0, 15, y0 + 3, r[0])
        rng = random.Random(9)
        for _ in range(12):
            x, y = rng.randrange(15), rng.randrange(16)
            t.set(x, y, "#e8c860")
            t.set(x + 1, y, "#d8b048")
    elif style == "Rug":  # inn: dark boards
        r = ramp("#6a4028", 5)
        for y0 in range(0, 16, 4):
            t.rect(0, y0, 16, 3, r[2] if (y0 // 4) % 2 else r[3])
            t.hline(0, 15, y0 + 3, r[0])
            t.vline((y0 * 3) % 16, y0, y0 + 2, r[0])
    return t


# ---------------------------------------------------------------- shared furniture

WOOD = ramp("#a8693a", 5)
DARK = ramp("#6a4028", 5)


def counter(w=48):
    """Shop counter, w x 32: polished top, paneled front."""
    t = Img(w, 32)
    top = ramp("#c88a4a", 5)
    t.rect(0, 6, w, 8, top[3])
    t.hline(0, w - 1, 6, top[4])
    t.hline(0, w - 1, 13, top[1])
    t.rect(1, 14, w - 2, 17, WOOD[2])
    for x0 in range(3, w - 6, 12):  # recessed panels
        t.rect(x0, 17, 9, 11, WOOD[1])
        t.hline(x0, x0 + 8, 17, WOOD[0])
        t.vline(x0 + 8, 17, 27, WOOD[3])
    t.hline(1, w - 2, 30, WOOD[0])
    t.outline_colored(-1.1)
    return t


def register():
    """Cash register on the counter, 16x16."""
    t = Img(16, 16)
    body = ramp("#b8a070", 5)
    t.rect(2, 7, 12, 7, body[2])
    t.hline(2, 13, 7, body[4])
    t.rect(3, 9, 6, 3, body[1])  # keys
    for x in range(3, 9, 2):
        t.set(x, 10, "#f4ecdc")
    t.rect(8, 2, 6, 5, "#3a3a46")  # display
    t.rect(9, 3, 4, 2, "#7ae0a0")
    t.rect(2, 13, 12, 2, body[0])  # drawer
    t.set(8, 14, "#f0c840")
    t.outline_colored(-1.1)
    return t


def shelf_goods(kind="general"):
    """32x32 wall shelf: three boards stocked with jars, sacks, boxes."""
    t = Img(32, 32)
    t.rect(1, 1, 30, 30, DARK[1])
    t.rect(1, 1, 30, 2, DARK[3])
    t.vline(1, 1, 30, DARK[3])
    t.vline(30, 1, 30, DARK[0])
    rng = random.Random(sum(map(ord, kind)))
    for row, y in enumerate((10, 20, 30)):
        t.rect(1, y - 1, 30, 2, WOOD[3])  # shelf board
        x = 3
        while x < 27:
            item = rng.choice(["jar", "sack", "box", "jar"])
            if item == "jar":
                c = rng.choice(["#e05a4a", "#f0b040", "#7ac060", "#c080e0"])
                t.rect(x, y - 7, 4, 6, "#d8e8ee")
                t.rect(x, y - 5, 4, 4, c)
                t.rect(x, y - 8, 4, 1, "#a8703f")
                x += 5
            elif item == "sack":
                t.sphere(x + 2.5, y - 4, 3, 3.4, "#d8c098")
                t.set(x + 2, y - 8, "#8a5a32")
                x += 6
            else:
                c = rng.choice(["#c89a62", "#a8784a"])
                t.rect(x, y - 6, 5, 5, c)
                t.hline(x, x + 4, y - 6, tone(c, 0.4))
                x += 6
    t.outline_colored(-1.1)
    return t


def seed_rack():
    """32x32 rack of seed packets in little pockets."""
    t = Img(32, 32)
    t.rect(2, 2, 28, 28, WOOD[2])
    t.rect(2, 2, 28, 2, WOOD[4])
    t.rect(13, 30, 6, 2, WOOD[0])  # stand foot
    colors = ["#e05a6a", "#f0b040", "#7ac060", "#6a8ae0", "#e8803a", "#c080e0", "#f0d060", "#5ab0a0", "#e05a4a"]
    k = 0
    for y in (6, 14, 22):
        for x in (4, 13, 22):
            c = colors[k % len(colors)]
            k += 1
            t.rect(x, y, 7, 7, "#f2e6c8")  # packet
            t.rect(x, y + 3, 7, 3, c)
            t.sphere(x + 3.5, y + 4, 1.4, 1.2, tone(c, 0.6))
            t.hline(x - 1, x + 7, y + 6, WOOD[0])  # pocket lip
    t.outline_colored(-1.1)
    return t


def bookshelf():
    """32x32 bookshelf, rows of colorful book spines."""
    t = Img(32, 32)
    t.rect(1, 1, 30, 30, DARK[2])
    t.vline(1, 1, 30, DARK[4])
    rng = random.Random(4)
    for y in (2, 12, 22):
        x = 3
        while x < 28:
            w = rng.choice([2, 2, 3])
            h = rng.choice([7, 8, 8])
            c = rng.choice(["#a83a3a", "#3a6aa8", "#3a8a4a", "#c8a040", "#7a4a9a", "#d8d0c0"])
            t.rect(x, y + 8 - h, w, h, c)
            t.vline(x, y + 8 - h, y + 7, tone(c, 0.4))
            x += w + (1 if rng.random() < 0.3 else 0)
        t.rect(1, y + 8, 30, 2, DARK[4])
    t.outline_colored(-1.1)
    return t


FONT3 = {  # 3x5 pixel letters for signs
    "O": ["###", "#.#", "#.#", "#.#", "###"], "P": ["##.", "#.#", "##.", "#..", "#.."],
    "E": ["###", "#..", "##.", "#..", "###"], "N": ["#.#", "###", "###", "#.#", "#.#"],
    "C": [".##", "#..", "#..", "#..", ".##"], "L": ["#..", "#..", "#..", "#..", "###"],
    "S": [".##", "#..", ".#.", "..#", "##."], "D": ["##.", "#.#", "#.#", "#.#", "##."],
}


def letters(t, text, x, y, c):
    for ch in text:
        for dy, row in enumerate(FONT3[ch]):
            for dx, v in enumerate(row):
                if v == "#":
                    t.set(x + dx, y + dy, c)
        x += 4


def open_sign(is_open=True):
    """32x16 hanging shop sign reading OPEN / CLOSED."""
    t = Img(32, 16)
    for x in (8, 23):  # hanging chains
        t.vline(x, 0, 2, "#6a6a78")
    c = "#3e9a52" if is_open else "#b8403a"
    r = ramp(c, 5)
    t.rect(1, 3, 30, 11, "#f2e6c8")  # cream frame
    t.rect(2, 4, 28, 9, c)
    t.hline(2, 29, 4, r[3])
    t.hline(2, 29, 12, r[1])
    text = "OPEN" if is_open else "CLOSED"
    w = len(text) * 4 - 1
    letters(t, text, 16 - w // 2 - 1, 6, "#fbf6ea")
    t.outline_colored(-1.1)
    return t


def calendar():
    """32x32 wall calendar: month grid with marked days."""
    t = Img(32, 32)
    t.rect(2, 2, 28, 28, "#f6eedc")
    t.rect(2, 2, 28, 6, "#c04a40")
    t.set(9, 1, "#6a6a78")
    t.set(22, 1, "#6a6a78")
    for row in range(4):
        for col in range(7):
            x, y = 4 + col * 4, 10 + row * 5
            t.rect(x, y, 3, 3, "#e0d4bc")
    for x, y, c in ((8, 15, "#e05a8a"), (20, 20, "#4aa8e0"), (12, 25, "#f0b040")):  # birthdays / festivals
        t.rect(x, y, 3, 3, c)
    t.outline_colored(-1.1)
    return t


# ---------------------------------------------------------------- per-shop props

def furnace():
    """Forge furnace, 32x48: brick body, glowing mouth, chimney hood."""
    t = Img(32, 48)
    brick = ramp("#8a4a3a", 5)
    t.rect(6, 0, 20, 14, "#5a5a68")  # hood
    t.rect(6, 0, 20, 2, "#8a8a98")
    t.rect(2, 14, 28, 34, brick[2])
    for y in range(14, 48, 4):
        t.hline(2, 29, y + 3, brick[0])
        for x in range(2 + (y // 4 % 2) * 4, 30, 8):
            t.vline(x, y, y + 2, brick[0])
    t.rect(8, 26, 16, 14, "#2a1410")  # mouth
    t.sphere(16, 35, 7, 4.5, "#ff7a1a")
    t.sphere(16, 34, 5, 3.4, "#ffc030")
    t.sphere(16, 33, 2.6, 2, "#fff6b0")
    t.rect(2, 44, 28, 4, "#5a5a68")
    t.outline_colored(-1.1)
    return t


def anvil():
    t = Img(16, 16)
    iron = ramp("#5a5a6a", 5)
    t.rect(1, 4, 14, 3, iron[3])  # face
    t.hline(1, 14, 4, iron[4])
    t.set(0, 5, iron[2])  # horn
    t.rect(5, 7, 6, 3, iron[2])  # waist
    t.rect(3, 10, 10, 2, iron[2])  # foot
    t.rect(4, 12, 8, 4, "#8a5a32")  # stump
    t.outline_colored(-1.1)
    return t


def tool_wall():
    """32x32 pegboard with hanging tools (forge / carpentry)."""
    t = Img(32, 32)
    t.rect(1, 1, 30, 30, "#c89a62")
    for y in range(4, 30, 5):
        for x in range(4, 30, 5):
            t.set(x, y, "#8a6a42")  # peg holes
    # hammer, saw, tongs, wrench silhouettes
    t.rect(4, 6, 2, 12, "#8a5a32")
    t.rect(2, 4, 6, 3, "#7a7a88")
    t.rect(11, 5, 4, 12, "#c8ccd8")
    t.rect(11, 17, 4, 4, "#8a5a32")
    for i in range(4):
        t.set(15, 6 + i * 3, "#8a8a98")
    for x0 in (20, 23):
        t.vline(x0, 5, 18, "#5a5a6a")
    t.rect(19, 4, 6, 2, "#5a5a6a")
    t.rect(26, 6, 3, 10, "#9a9aa8")
    t.sphere(27.5, 6, 2, 2, "#9a9aa8")
    t.outline_colored(-1.1)
    return t


def workbench():
    """Carpenter's workbench, 32x32, with a plank, saw and shavings."""
    t = Img(32, 32)
    top = ramp("#c89a5a", 5)
    t.rect(0, 8, 32, 7, top[3])
    t.hline(0, 31, 8, top[4])
    t.hline(0, 31, 14, top[0])
    for x in (2, 27):
        t.rect(x, 15, 3, 16, WOOD[1])
        t.vline(x, 15, 30, WOOD[3])
    t.rect(4, 24, 24, 2, WOOD[2])  # lower stretcher
    t.rect(4, 5, 16, 3, "#e0b47a")  # plank on top
    t.hline(4, 19, 5, "#f0d0a0")
    t.rect(22, 4, 7, 3, "#c8ccd8")  # saw
    t.rect(29, 4, 2, 3, "#8a5a32")
    for x, y in ((6, 13), (11, 12), (17, 13)):
        t.set(x, y, "#f0d8a8")  # shavings
    t.outline_colored(-1.1)
    return t


def lumber():
    """32x16 stack of boards."""
    t = Img(32, 16)
    for i, y in enumerate((10, 6, 2)):
        x0 = i * 2
        t.rect(x0, y, 30 - i * 2, 4, "#c8945a")
        t.hline(x0, 29 - i, y, "#e8b47a")
        t.hline(x0, 29 - i, y + 3, "#8a5a32")
        t.sphere(x0 + 1, y + 2, 1.4, 1.8, "#e0b47a")
    t.outline_colored(-1.1)
    return t


def hay_bale():
    t = Img(16, 16)
    hay = ramp("#e0c050", 5)
    t.rect(1, 4, 14, 11, hay[2])
    for y in range(5, 15, 2):
        t.hline(1, 14, y, hay[3] if y % 4 == 1 else hay[1])
    t.hline(1, 14, 4, hay[4])
    for x in (4, 11):
        t.vline(x, 4, 14, "#a8603a")  # twine
    t.outline_colored(-1.1)
    return t


def feed_sack():
    t = Img(16, 16)
    t.sphere(8, 10, 5.4, 5, "#d8c098")
    t.rect(5, 3, 6, 4, "#c8b088")
    t.hline(5, 10, 6, "#8a5a32")
    t.rect(5, 9, 6, 4, "#5a9a3a")  # label
    t.set(7, 10, "#fbf6ea")
    t.set(8, 11, "#fbf6ea")
    t.outline_colored(-1.1)
    return t


def milk_can():
    t = Img(16, 16)
    m = ramp("#c8ccd8", 5)
    t.rect(4, 6, 8, 9, m[2])
    t.vline(4, 6, 14, m[4])
    t.vline(11, 6, 14, m[1])
    t.rect(5, 3, 6, 3, m[3])  # shoulder
    t.rect(6, 1, 4, 2, m[2])  # lid
    t.hline(4, 11, 9, m[1])
    t.outline_colored(-1.1)
    return t


def rod_rack():
    """32x32 rack of fishing rods leaning in a stand."""
    t = Img(32, 32)
    t.rect(2, 24, 28, 7, WOOD[2])
    t.hline(2, 29, 24, WOOD[4])
    for i, c in enumerate(["#cfa84a", "#5a9a9a", "#d27a44", "#ee7fc0"]):  # last: the Starfall Rod
        x = 6 + i * 6
        for y in range(2, 25):
            t.set(x + (y < 10), y, c)
        t.set(x + 1, 20, "#c8c8d0")  # reel
        t.rect(x - 1, 21, 3, 3, "#5a3a22")  # grip
    t.outline_colored(-1.1)
    return t


def bait_barrel():
    t = Img(16, 16)
    t.sphere(8, 9, 6, 6.4, "#9a6a3a", light=(-0.9, 0))
    for y in (5, 12):
        t.hline(2, 13, y, "#6a6a78")
    t.sphere(8, 4, 5, 1.8, "#4a2a1a")  # dark soil inside
    for x, y in ((6, 4), (9, 3), (10, 5)):
        t.set(x, y, "#e88a9a")  # worms
    t.outline_colored(-1.1)
    return t


def fish_tank():
    """32x32 aquarium on a stand with a couple of fish and weeds."""
    t = Img(32, 32)
    t.rect(1, 2, 30, 20, "#5aa8e0")
    for y in range(2, 22):
        if y < 6:
            t.hline(1, 30, y, "#8ac8f0")
    t.rect(1, 18, 30, 4, "#e0c890")  # sand
    for x in (6, 24):
        plants.leaf(t, x, 18, 9, 3, -90, "#3a9a5a")
    for cx, cy, c in ((12, 10, "#f0803a"), (20, 13, "#f0d040")):
        t.sphere(cx, cy, 2.6, 1.6, c)
        t.set(cx + 3, cy, c)
        t.set(cx - 1, cy - 1, "#ffffff")
    t.rect(0, 1, 32, 1, "#c8ccd8")
    t.rect(2, 22, 28, 9, WOOD[2])
    t.hline(2, 29, 22, WOOD[4])
    t.outline_colored(-1.1)
    return t


def stool():
    t = Img(16, 16)
    t.sphere(8, 6, 5, 2.2, "#b8302a")  # cushion
    t.set(6, 5, "#e8605a")
    for x in (4, 11):
        t.vline(x, 8, 15, DARK[2])
    t.hline(5, 10, 12, DARK[2])
    t.outline_colored(-1.1)
    return t


def keg():
    t = Img(16, 16)
    t.sphere(8, 8, 6.5, 5, "#a86a3a", light=(0, -0.9))
    for x in (4, 12):
        t.vline(x, 4, 12, "#6a6a78")
    t.rect(7, 11, 2, 3, "#c8ccd8")  # tap
    t.rect(5, 14, 6, 2, DARK[1])
    t.outline_colored(-1.1)
    return t


def jukebox():
    """16x32 jukebox with a rounded glowing top."""
    t = Img(16, 32)
    t.sphere(8, 8, 7, 7, "#c0503a")
    t.rect(1, 8, 14, 22, "#a83a2a")
    t.sphere(8, 9, 4.6, 4.6, "#ffd060")  # glowing dome
    t.sphere(8, 9, 2.6, 2.6, "#fff4c0")
    t.rect(3, 16, 10, 6, "#3a2a20")  # record window
    t.sphere(8, 19, 2.4, 2.4, "#1a1a20")
    for x in (4, 7, 10):
        t.rect(x, 24, 2, 3, "#f0c840")  # buttons
    t.outline_colored(-1.1)
    return t


def arcade():
    """16x32 arcade cabinet with a lit screen."""
    t = Img(16, 32)
    t.rect(1, 2, 14, 29, "#3a5aa8")
    t.rect(1, 2, 14, 4, "#f0c840")  # marquee
    t.rect(3, 8, 10, 8, "#1a1a28")
    t.rect(4, 9, 8, 6, "#5ae0a0")
    t.set(6, 11, "#ffffff")
    t.set(9, 12, "#f05a8a")
    t.rect(2, 17, 12, 3, "#2a3a6a")  # control panel
    t.set(5, 18, "#e04040")
    t.set(9, 18, "#40a0e0")
    t.outline_colored(-1.1)
    return t


def round_table():
    t = Img(32, 32)
    top = ramp("#a86a3a", 5)
    t.sphere(16, 12, 14, 8, "#a86a3a")
    t.sphere(16, 11, 11, 5.5, top[3])
    t.rect(14, 18, 4, 11, top[1])
    t.rect(9, 28, 14, 3, top[0])
    t.sphere(16, 9, 2.4, 2, "#f0e8d8")  # candle in a dish
    t.vline(16, 5, 8, "#fff4c0")
    t.outline_colored(-1.1)
    return t


def clinic_bed():
    """16x32 clinic cot with white sheets and a blue blanket."""
    t = Img(16, 32)
    frame = ramp("#c8ccd8", 5)
    t.rect(0, 0, 16, 6, frame[3])
    t.hline(0, 15, 0, frame[4])
    t.rect(1, 6, 14, 24, "#f6f6f2")
    t.sphere(8, 9, 5, 2.4, "#ffffff")
    t.rect(1, 13, 14, 16, "#7ab0d8")
    t.hline(1, 14, 13, "#f6f6f2")
    t.rect(0, 29, 16, 3, frame[2])
    t.outline_colored(-1.1)
    return t


def medicine_cabinet():
    t = Img(32, 32)
    t.rect(1, 1, 30, 30, "#f0f2f4")
    t.vline(16, 1, 30, "#c8ccd8")
    t.rect(13, 4, 6, 6, "#e8f0f4")
    plants.leaf(t, 14, 9, 5, 3, -50, "#4aa860", vein=False)  # the clinic's leaf mark
    for y in (14, 22):
        t.hline(2, 29, y, "#c8ccd8")
        for x, c in ((4, "#e05a4a"), (9, "#4a8ae0"), (19, "#f0b040"), (24, "#7ac060")):
            t.rect(x, y - 5, 3, 5, c)  # bottles
            t.rect(x, y - 6, 3, 1, "#f4f4f4")
    t.outline_colored(-1.1)
    return t


def all_interiors():
    for style in WALL_STYLES:
        yield f"Wall_{style}", wall(style)
        yield f"WallBase_{style}", wall(style, base=True)
    for style in ("Stone", "Checker", "Straw", "Rug"):
        yield f"Floor_{style}", floor(style)
    props = {
        "Counter": counter(48), "CounterShort": counter(32), "Register": register(),
        "ShelfGoods": shelf_goods("general"), "ShelfSeeds": shelf_goods("seeds"), "SeedRack": seed_rack(),
        "Bookshelf": bookshelf(), "SignOpen": open_sign(True), "SignClosed": open_sign(False), "Calendar": calendar(),
        "Furnace": furnace(), "Anvil": anvil(), "ToolWall": tool_wall(), "Workbench": workbench(), "Lumber": lumber(),
        "HayBale": hay_bale(), "FeedSack": feed_sack(), "MilkCan": milk_can(), "RodRack": rod_rack(),
        "BaitBarrel": bait_barrel(), "FishTank": fish_tank(), "Stool": stool(), "Keg": keg(), "Jukebox": jukebox(),
        "Arcade": arcade(), "RoundTable": round_table(), "ClinicBed": clinic_bed(), "MedicineCabinet": medicine_cabinet(),
    }
    for name, img in props.items():
        yield f"Int_{name}", img
