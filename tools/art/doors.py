"""One front door per building, 16x16, drawn to fit the frame each facade
leaves at its door column: the leaf fills x 1..14, y 0..12 and a stone step
runs along the bottom three rows. Each door matches its building's
character (wood, paint, glass, iron). All original."""
from pixel import Img, ramp, tone

STEP = ramp("#a8a6b4", 5)
BRASS = "#f2c85a"
IRON = "#3a3842"


def _step(t, stone=STEP):
    t.rect(0, 13, 16, 3, stone[2])
    t.hline(0, 15, 13, stone[4])
    t.hline(0, 15, 15, stone[0])
    t.vline(5, 14, 14, stone[1])
    t.vline(11, 14, 14, stone[1])


def _leaf(t, base, x0=1, x1=14):
    w = ramp(base, 5)
    t.rect(x0, 0, x1 - x0 + 1, 13, w[2])
    t.vline(x0, 0, 12, w[3])
    t.vline(x1, 0, 12, w[0])
    t.hline(x0, x1, 0, w[1])  # shadow under the lintel
    return w


def _panels(t, w, rows=((2, 5), (7, 10)), cols=((3, 6), (9, 12))):
    for y0, y1 in rows:
        for x0, x1 in cols:
            t.rect(x0, y0, x1 - x0 + 1, y1 - y0 + 1, w[1])
            t.hline(x0, x1, y0, w[0])
            t.vline(x1, y0, y1, w[3])
            t.hline(x0 + 1, x1, y1, w[3])


def _knob(t, x, y, c=BRASS):
    t.set(x, y, c)
    t.set(x, y + 1, tone(c, -0.5))


def _glass(t, x0, y0, x1, y1, frame, glass="#8cc8dc"):
    g = ramp(glass, 5)
    t.rect(x0, y0, x1 - x0 + 1, y1 - y0 + 1, g[3])
    t.hline(x0, x1, y0, g[1])
    t.set(x0 + 1, y0 + 1, "#eef8fb")
    t.set(x0 + 2, y0 + 1, g[4])


def cottage(base="#5a8a6a"):
    """Farmhouse: a painted cottage door with four lights and a brass knob."""
    t = Img(16, 16)
    w = _leaf(t, base)
    for x0 in (3, 8):
        _glass(t, x0, 2, x0 + 3, 4, w[1], "#f0c880")
    _panels(t, w, rows=((7, 10),))
    _knob(t, 12, 7)
    _step(t)
    return t


def glazed(base, glass="#8cc8dc"):
    """Shop door: painted frame around a tall glass panel, kick plate below."""
    t = Img(16, 16)
    w = _leaf(t, base)
    _glass(t, 3, 2, 12, 8, w[1], glass)
    t.vline(7, 2, 8, w[3])
    t.hline(3, 12, 5, w[3])
    t.rect(3, 10, 10, 2, w[1])
    t.hline(3, 12, 10, w[0])
    _knob(t, 13, 8)
    _step(t)
    return t


def double(base, glass=None, knob=BRASS):
    """Double doors meeting in the middle, raised panels, twin handles."""
    t = Img(16, 16)
    w = _leaf(t, base)
    t.vline(7, 0, 12, w[0])
    t.vline(8, 0, 12, w[3])
    if glass:
        _glass(t, 2, 2, 5, 5, w[1], glass)
        _glass(t, 10, 2, 13, 5, w[1], glass)
        _panels(t, w, rows=((8, 10),), cols=((2, 5), (10, 13)))
    else:
        _panels(t, w, rows=((2, 5), (7, 10)), cols=((2, 5), (10, 13)))
    _knob(t, 6, 6, knob)
    _knob(t, 9, 6, knob)
    _step(t)
    return t


def plank(base, straps=True, studs=False, brace=False):
    """Vertical oak planks; iron strap hinges, studs or a Z brace."""
    t = Img(16, 16)
    w = _leaf(t, base)
    for x in (4, 7, 10):
        t.vline(x, 1, 12, w[1])
    if straps:
        for y in (2, 9):
            t.hline(1, 11, y, IRON)
            t.set(11, y + 1, IRON)
            t.set(2, y, "#6a6870")
    if studs:
        for y in (4, 7):
            for x in (2, 5, 8, 11):
                t.set(x, y, "#8a8894")
    if brace:
        t.hline(2, 13, 3, w[3])
        t.hline(2, 13, 10, w[3])
        for i in range(7):
            t.set(12 - i * 10 // 6, 4 + i, w[3])
    t.ellipse(12, 6.5, 1.3, 1.3, IRON)  # ring pull
    t.set(12, 6, "#6a6870")
    _step(t)
    return t


def barn(base="#a83a2e", trim="#f6f0e4"):
    """Ranch: a small barn door with a white frame and X brace."""
    t = Img(16, 16)
    w = _leaf(t, base)
    for x in range(2, 14, 3):  # board seams
        t.vline(x, 1, 11, w[1])
    t.hline(1, 14, 0, trim)
    t.hline(1, 14, 12, trim)
    for x in (1, 14):
        t.vline(x, 0, 12, trim)
    for i in range(12):  # one X brace corner to corner
        y = 1 + i * 10 // 11
        t.set(2 + i, y, trim)
        t.set(13 - i, y, trim)
    _knob(t, 12, 8, IRON)
    _step(t)
    return t


def porthole(base="#2f7a78"):
    """Tackle shop: a sea-green door with a round brass porthole."""
    t = Img(16, 16)
    w = _leaf(t, base)
    t.ellipse(7.5, 4.5, 3.6, 3.6, BRASS)
    t.ellipse(7.5, 4.5, 2.5, 2.5, "#8cc8dc")
    t.set(6, 3, "#eef8fb")
    t.rect(3, 9, 9, 3, w[1])
    t.hline(3, 11, 9, w[0])
    _knob(t, 12, 7)
    _step(t, ramp("#9a6a44", 5))  # boardwalk step
    return t


def greenhouse():
    """Greenhouse: glass double doors in a white-painted frame."""
    t = Img(16, 16)
    t.rect(1, 0, 14, 13, "#e8e2cc")
    for x0 in (2, 9):
        _glass(t, x0, 1, x0 + 4, 7, "#e8e2cc", "#a8dcd4")
        t.rect(x0, 9, 5, 3, "#5e8a7e")
        t.hline(x0, x0 + 4, 9, "#4a7268")
    t.vline(7, 0, 12, "#c8c0a8")
    t.vline(8, 0, 12, "#e8e2cc")
    _knob(t, 6, 8)
    _knob(t, 9, 8)
    _step(t)
    return t


def all_doors():
    """(spriteId, Img): Door_<building sprite>."""
    yield "Door_Farmhouse", cottage("#5a8a6a")
    yield "Door_Shop_Seeds", glazed("#4f8a3e", "#b8e0c0")
    yield "Door_Shop_Inn", plank("#7a4a28", straps=True)
    yield "Door_Shop_Forge", plank("#4a3a30", straps=True, studs=True)
    yield "Door_Shop_Clinic", glazed("#f4f4f0", "#a8d4e8")
    yield "Door_Shop_Hall", double("#2e4a8a")
    yield "Door_Shop_Library", double("#5a3a6a", glass="#c8b8e8")
    yield "Door_Shop_Carpentry", plank("#9a6a3a", straps=False, brace=True)
    yield "Door_Shop_Ranch", barn()
    yield "Door_Shop_Tackle", porthole()
    yield "Door_House1", cottage("#a8443a")
    yield "Door_House2", glazed("#3e5e9a", "#c0e0f0")
    yield "Door_House3", cottage("#4a7a4a")
    yield "Door_Greenhouse", greenhouse()
