"""Building fronts drawn at their exact map footprint (tiles * 16), with a
doorway at the door column for the separate Door sprite.

Depth cues: a sloped shingle roof with a ridge and fascia, a front gable on
wider buildings, shadow under the eaves, a darker side wall to the right,
framed windows with shutters and flower boxes, chimney, stone foundation.
All designs are original to Hollowmere."""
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
        t.sphere(4, 4, 3.5, 2, "#5aa2e8")
        t.set(8, 2, "#5aa2e8")
        t.set(8, 6, "#5aa2e8")
        t.vline(9, 2, 6, "#5aa2e8")
        t.set(2, 3, "#ffffff")
    return t


# ---------------------------------------------------------------- parts

def _roof(t, W, top, bottom, base, gable_x=None):
    """Hip roof: slanted sides, shingle courses lit at the top and darker
    toward the eave, ridge cap, fascia board at the eave."""
    r = ramp(base, 5)
    slope = (bottom - top) * 0.55
    for y in range(top, bottom + 1):
        inset = int(max(0, slope - (y - top)) * 0.9)
        course = (y - top) // 3
        lit = 1 - (y - top) / max(1, bottom - top)  # 1 at ridge, 0 at eave
        for x in range(inset, W - inset):
            c = r[3] if lit > 0.66 else r[2] if lit > 0.25 else r[1]
            if (y - top) % 3 == 0:
                c = tone(c, 0.35)  # top edge of each shingle course
            if (y - top) % 3 == 2:
                c = r[1] if c != r[1] else r[0]
            if (x + course * 3) % 6 == 0 and (y - top) % 3 != 0:
                c = r[0]  # gaps between shingles
            t.set(x, y, c)
        if inset > 0:
            t.set(inset, y, r[4])  # lit hip line
            t.set(W - inset - 1, y, r[0])
    ridge_w = int(W - 2 * slope * 0.9)
    t.hline(int(slope * 0.9), int(slope * 0.9) + ridge_w - 1, top, tone(r[0], -0.4))
    t.hline(int(slope * 0.9), int(slope * 0.9) + ridge_w - 1, top + 1, r[4])


def _gable(t, cx, top, bottom, half, wall_base, roof_base, trim):
    """A front-facing gable with siding, trim and a round attic window."""
    w = ramp(wall_base, 5)
    rr = ramp(roof_base, 5)
    for y in range(top, bottom + 1):
        k = (y - top) / max(1, bottom - top)
        hw = int(half * k)
        for x in range(cx - hw, cx + hw + 1):
            c = w[3] if (y - top) % 4 else w[1]
            t.set(x, y, c)
        # roof edges riding down both slopes
        for d in range(3):
            t.set(cx - hw - d, y, rr[2] if d < 2 else rr[0])
            t.set(cx + hw + d, y, rr[1] if d < 2 else rr[0])
        t.set(cx - hw, y, trim)
        t.set(cx + hw, y, trim)
    wy = top + (bottom - top) * 2 // 3
    t.sphere(cx, wy, 3, 3, "#8cc4ea")
    t.set(cx - 1, wy - 1, "#ffffff")
    t.hline(cx - 3, cx + 3, wy, trim)
    t.vline(cx, wy - 3, wy + 3, trim)


def _wall(t, x0, y0, x1, y1, kind, base, rng):
    w = ramp(base, 5)
    t.rect(x0, y0, x1 - x0 + 1, y1 - y0 + 1, w[2])
    if kind == "siding":
        for y in range(y0, y1 + 1, 4):
            t.hline(x0, x1, y, w[3])
            t.hline(x0, x1, y + 3, w[1])
    elif kind == "brick":
        for y in range(y0, y1 + 1, 4):
            off = 0 if ((y - y0) // 4) % 2 == 0 else 4
            for x in range(x0, x1 + 1):
                c = w[2] if ((x - x0 + off) // 8 + (y - y0) // 4) % 3 else w[1]
                for yy in range(y, min(y + 3, y1 + 1)):
                    t.set(x, yy, c)
            t.hline(x0, x1, y + 3, tone(w[0], -0.3))
            for x in range(x0 + off, x1 + 1, 8):
                t.vline(x, y, min(y + 2, y1), tone(w[0], -0.3))
                t.set(x + 1, y, w[3])
    elif kind == "stone":
        for y in range(y0, y1 + 1, 6):
            off = rng.randrange(0, 8)
            for x in range(x0 + off - 12, x1 + 1, rng.choice([10, 12, 14])):
                for yy in range(y, min(y + 5, y1 + 1)):
                    for xx in range(max(x0, x), min(x1 + 1, x + 9)):
                        c = w[2] if yy > y else w[3]
                        if xx == x + 8 or yy == y + 4:
                            c = w[0]
                        t.set(xx, yy, c)
    elif kind == "timber":
        plaster = ramp("#f2e8d6", 5)
        t.rect(x0, y0, x1 - x0 + 1, y1 - y0 + 1, plaster[3])
        beam = ramp("#6b4425", 5)
        for x in range(x0, x1 + 1, 16):
            t.rect(x, y0, 2, y1 - y0 + 1, beam[2])
            t.vline(x, y0, y1, beam[3])
        t.rect(x0, y0, x1 - x0 + 1, 2, beam[2])
        t.rect(x0, (y0 + y1) // 2, x1 - x0 + 1, 2, beam[2])
        for x in range(x0, x1 - 14, 32):
            for i in range(min(15, (y1 - y0) // 2)):
                t.set(x + 2 + i, y0 + 2 + i, beam[1])
    elif kind == "log":
        for y in range(y0, y1 + 1, 5):
            for yy in range(y, min(y + 5, y1 + 1)):
                f = (yy - y) / 4
                t.hline(x0, x1, yy, w[3] if f < 0.25 else w[2] if f < 0.7 else w[1])
            t.hline(x0, x1, min(y + 4, y1), w[0])
            t.sphere(x0 + 1, y + 2, 2.2, 2.2, "#e0b47a")
            t.sphere(x1 - 1, y + 2, 2.2, 2.2, "#e0b47a")
    elif kind == "planks":
        for x in range(x0, x1 + 1, 5):
            t.vline(x, y0, y1, w[1])
            t.vline(x + 1, y0, y1, w[3])
        for _ in range((x1 - x0) // 3):
            t.set(rng.randrange(x0, x1 + 1), rng.randrange(y0, y1 + 1), w[1])


def _window(t, x, y, trim, shutter, rng, box=True, shutters=True):
    w, h = 12, 11
    t.rect(x - 2, y - 2, w + 4, h + 4, trim)
    t.rect(x - 2, y - 2, w + 4, 1, tone(trim, 0.4))
    glass = ramp("#7ab8e4", 5)
    for yy in range(h):
        for xx in range(w):
            c = glass[3] if yy < 3 else glass[2] if yy < 7 else glass[1]
            if (xx + yy) % 9 in (0, 1) and yy < 8:
                c = glass[4]  # diagonal shine
            t.set(x + xx, y + yy, c)
    t.vline(x + w // 2, y, y + h - 1, trim)
    t.hline(x, x + w - 1, y + h // 2, trim)
    s = ramp(shutter, 5)
    for sx in ((x - 6, x + w + 2) if shutters else ()):
        t.rect(sx, y - 1, 4, h + 2, s[2])
        t.vline(sx, y - 1, y + h, s[3])
        for yy in range(y + 1, y + h, 3):
            t.hline(sx, sx + 3, yy, s[1])
    if box:
        t.rect(x - 2, y + h + 2, w + 4, 3, "#9a5a32")
        t.hline(x - 2, x + w + 1, y + h + 2, "#c07a48")
        for fx in range(x - 1, x + w + 1, 2):
            c = rng.choice(["#f2587a", "#ffd25a", "#fbf6ee", "#b48cf0"])
            t.set(fx, y + h + 1, c)
            t.set(fx + 1, y + h + 1, "#4f9e3a")


def _darken_right(t, x_from, y0, y1, k=-0.3):
    for y in range(y0, y1 + 1):
        for x in range(x_from, t.w):
            p = t.get(x, y)
            if p is not None:
                t.px[y][x] = tone(p, k)


def building(name, wt, ht, door, roof, wall_kind, wall, trim="#f4ecdc", shutter="#3a6a9a",
             icon=None, awning=None, chimney=None, gable=False, seed=1):
    rng = random.Random(seed)
    W, H = wt * 16, ht * 16
    t = Img(W, H)
    eave = int(H * 0.5)
    wall_top = eave + 1
    _roof(t, W, 2, eave, roof)
    if chimney is not None:
        brick = ramp("#a8503e", 5)
        t.rect(chimney, 0, 10, eave // 2, brick[2])
        for y in range(2, eave // 2, 3):
            t.hline(chimney, chimney + 9, y, brick[1])
            for x in range(chimney + (y % 2) * 2, chimney + 10, 4):
                t.set(x, y + 1, brick[1])
        t.rect(chimney - 1, 0, 12, 2, "#6a6a78")
    # walls + corner trim
    _wall(t, 2, wall_top, W - 3, H - 5, wall_kind, wall, rng)
    t.rect(0, wall_top, 2, H - 4 - wall_top, trim)
    t.rect(W - 2, wall_top, 2, H - 4 - wall_top, shade(trim, 0.8))
    # eave fascia + shadow under it
    t.hline(0, W - 1, eave, trim)
    t.hline(0, W - 1, eave - 1, tone(trim, -0.6))
    for y in range(wall_top, wall_top + 3):
        for x in range(2, W - 2):
            p = t.get(x, y)
            if p:
                t.px[y][x] = tone(p, -0.5 + (y - wall_top) * 0.15)
    if gable and wt >= 6:
        cx = door * 16 + 8
        _gable(t, cx, 6, eave, 22, wall, roof, trim)
        t.hline(cx - 24, cx + 24, eave, trim)
    # foundation stones
    stone = ramp("#9a98a8", 5)
    t.rect(0, H - 4, W, 4, stone[2])
    t.hline(0, W - 1, H - 4, stone[3])
    for x in range(0, W, 7):
        t.vline(x, H - 3, H - 1, stone[0])
    t.hline(0, W - 1, H - 1, stone[0])
    # windows away from the door
    wy = wall_top + 6
    dxw = door * 16
    for lo, hi in ((4, dxw - 6), (dxw + 22, W - 6)):
        span = hi - lo
        if span >= 14:
            n = max(1, span // 34)
            step = span / n
            for i in range(n):
                cx = int(lo + step * (i + 0.5))
                _window(t, cx - 6, wy, trim, shutter, rng, shutters=span / n >= 26)
    # doorway frame (the Door sprite fills the opening)
    dx = door * 16
    t.rect(dx - 3, H - 22, 22, 22, trim)
    t.hline(dx - 3, dx + 18, H - 22, tone(trim, 0.4))
    t.rect(dx - 1, H - 20, 18, 20, tone(wall, -0.9))
    if awning:
        a, b = awning
        ax0, ax1 = max(0, dx - 10), min(W - 1, dx + 25)
        ay = H - 28
        for x in range(ax0, ax1 + 1):
            c = a if ((x - ax0) // 4) % 2 == 0 else b
            t.vline(x, ay, ay + 4, c)
            t.set(x, ay, tone(c, 0.3))
            if (x - ax0) % 4 in (1, 2):
                t.set(x, ay + 5, c)
    if icon:
        # centered right above the door (and above the awning if there is one)
        sx = dx - 1
        sy = max(wall_top + 1, (H - 28 if awning else H - 22) - 13)
        t.rect(sx, sy, 18, 12, "#6b4425")
        t.rect(sx + 1, sy + 1, 16, 10, "#e8c080")
        t.hline(sx + 1, sx + 16, sy + 1, "#f6dca8")
        t.paste(_icon(icon), sx + 4, sy + 2)
    if name == "Farmhouse":
        # Sunflowers in two wooden planter boxes either side of the door.
        box_top = H - 7
        for x0, x1, flowers in ((4, 25, ((9, 13), (15, 17), (21, 12))), (86, 106, ((91, 15), (97, 18), (102, 13)))):
            for x, height in flowers:
                y = H - height - 4
                t.vline(x, y + 2, box_top, "#4f7a3a")  # stem
                t.hline(x - 3, x - 1, y + 7, "#72a15b")  # leaves
                t.hline(x + 2, x + 4, y + 9, "#5a8a46")
                for ox, oy in ((0, -2), (-2, -1), (2, -1), (-2, 1), (2, 1), (0, 2)):
                    t.rect(x + ox, y + oy, 2, 2, "#f4bd49")  # petals
                t.rect(x, y, 2, 2, "#85512e")  # seed head
            wood = "#8a5a32"
            t.rect(x0, box_top, x1 - x0 + 1, 2, "#5a3a22")  # soil
            t.rect(x0, box_top + 2, x1 - x0 + 1, 5, wood)
            t.hline(x0, x1, box_top + 2, "#b07a48")  # lit rim
            t.hline(x0, x1, box_top + 6, "#5a3a22")
            for x in range(x0 + 5, x1, 6):
                t.vline(x, box_top + 3, box_top + 5, "#6a4428")  # plank seams
    _darken_right(t, W - 10, 0, H - 1, -0.22)
    t.outline_colored(-1.0)
    return name, t


def all_buildings():
    """Every building the maps reference: (spriteId, Img)."""
    yield building("Farmhouse", 7, 5, 3, "#536879", "stone", "#e8d8af", "#fff0ca", "#397e9c", None, None, 82, gable=True, seed=1)
    yield building("Shop_Seeds", 7, 5, 3, "#5aa44a", "siding", "#f2e6c8", "#ffffff", "#5aa44a", "sprout", ("#5aa44a", "#fbf6e8"), gable=True, seed=2)
    yield building("Shop_Inn", 7, 5, 3, "#9e3a30", "timber", "#f2e8d6", "#f6eedc", "#8a2a22", "mug", None, 84, gable=True, seed=3)
    yield building("Shop_Forge", 6, 5, 2, "#4e5e72", "stone", "#9a98a8", "#c8c8d0", "#4e5e72", "anvil", None, 72, seed=4)
    yield building("Shop_Clinic", 6, 5, 2, "#6aa2d6", "siding", "#f8f8f4", "#ffffff", "#6aa2d6", "heart", ("#f8f8f4", "#6aa2d6"), seed=5)
    yield building("Shop_Hall", 6, 5, 2, "#3e60a8", "brick", "#b8644c", "#f4ecdc", "#3e60a8", "star", None, seed=6)
    yield building("Shop_Library", 8, 6, 3, "#6e5e86", "stone", "#cec6b4", "#f4ecdc", "#6e5e86", "book", None, gable=True, seed=7)
    yield building("Shop_Carpentry", 8, 5, 3, "#7a4a28", "log", "#b07a44", "#e8c890", "#5a8a3a", "saw", None, 100, gable=True, seed=8)
    yield building("Shop_Ranch", 9, 5, 4, "#a8342c", "planks", "#c0503e", "#f6f0e4", "#f6f0e4", "cow", None, gable=True, seed=9)
    yield building("Shop_Tackle", 7, 5, 3, "#3a9494", "planks", "#6e92ba", "#f4f0e4", "#3a9494", "fish", ("#3a9494", "#fbf6e8"), seed=10)
    yield building("House1", 5, 4, 2, "#b04a3a", "siding", "#f2d890", "#fbf6ea", "#b04a3a", None, None, 58, seed=11)
    yield building("House2", 5, 4, 2, "#4a6eb2", "siding", "#b0d0ea", "#fbf6ea", "#4a6eb2", None, None, 8, seed=12)
    yield building("House3", 5, 4, 2, "#6e5a48", "brick", "#e4ac9e", "#fbf6ea", "#5a8a5a", None, None, 58, seed=13)
