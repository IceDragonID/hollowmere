"""9-slice UI skins: the wooden toolbar, menu panels, recessed item slots and
buttons. Each skin is drawn so its edges are uniform along their length (the
9-slice stretches them) and the corners carry the detail (rounded bevel and
brass rivets). SLICE gives each sprite's slice-center rect (x0, y0, x1, y1)."""
from pixel import Img

OUT = "#2e1a0e"
WOOD_HI = "#d89a5a"
WOOD = "#b07040"
WOOD_MID = "#9a5e34"
WOOD_LO = "#74432a"
RIM = "#4a2a16"
PARCH = "#f6e2b4"
PARCH_SH = "#dcc08a"
BRASS = "#f2c85a"
BRASS_LO = "#a8782a"

SLICE = {}


def _round_corners(t, r=1):
    """Clear the outermost corner pixels for a soft rounded silhouette."""
    w, h = t.w, t.h
    for x, y in ((0, 0), (w - 1, 0), (0, h - 1), (w - 1, h - 1)):
        t.set(x, y, None)
    if r >= 2:
        for x, y in ((1, 0), (0, 1), (w - 2, 0), (w - 1, 1), (0, h - 2), (1, h - 1), (w - 1, h - 2), (w - 2, h - 1)):
            t.set(x, y, None)
        for x, y in ((1, 1), (w - 2, 1), (1, h - 2), (w - 2, h - 2)):
            t.set(x, y, OUT)


def _wood_frame(t, band, fill, fill_shadow=None):
    """Outline, a beveled wood band `band` px wide, a dark inner rim and the
    fill. Lit from the top-left: top/left light, bottom/right dark."""
    w, h = t.w, t.h
    t.rect(0, 0, w, h, OUT)
    t.rect(1, 1, w - 2, h - 2, WOOD)
    t.hline(1, w - 2, 1, WOOD_HI)  # top bevel
    t.vline(1, 1, h - 2, WOOD_HI)  # left bevel
    t.hline(1, w - 2, h - 2, WOOD_LO)  # bottom bevel
    t.vline(w - 2, 2, h - 2, WOOD_LO)  # right bevel
    if band >= 4:  # a grain line through the middle of the band
        g = 1 + band // 2
        t.hline(g + 1, w - g - 2, g, WOOD_MID)
        t.hline(g + 1, w - g - 2, h - 1 - g, WOOD_MID)
        t.vline(g, g + 1, h - g - 2, WOOD_MID)
        t.vline(w - 1 - g, g + 1, h - g - 2, WOOD_MID)
    i = band + 1  # inner rim (recess into the panel)
    t.rect(i - 1, i - 1, w - 2 * (i - 1), h - 2 * (i - 1), RIM)
    t.rect(i, i, w - 2 * i, h - 2 * i, fill)
    if fill_shadow:  # recess shadow along the inside top and left
        t.hline(i, w - i - 1, i, fill_shadow)
        t.vline(i, i, h - i - 1, fill_shadow)
    t.hline(i - 1, w - i, h - i, WOOD_HI)  # lit lip under the recess
    t.vline(w - i, i - 1, h - i, WOOD_HI)
    for cx, cy in ((2, 2), (w - 4, 2), (2, h - 4), (w - 4, h - 4)):  # brass rivets
        if band >= 3:
            t.set(cx, cy, BRASS)
            t.set(cx + 1, cy, BRASS_LO)
            t.set(cx, cy + 1, BRASS_LO)
            t.set(cx + 1, cy + 1, RIM)
    _round_corners(t, 2)
    return t


def bar():
    """Toolbar: thick wood frame around a darker wood well the slots sit in."""
    t = _wood_frame(Img(24, 24), 4, "#6a3e22", "#542f1a")
    SLICE["UI_Bar"] = (7, 7, 17, 17)
    return t


def panel():
    """Menu / HUD panel: wood frame around parchment."""
    t = _wood_frame(Img(24, 24), 3, PARCH, PARCH_SH)
    SLICE["UI_Panel"] = (6, 6, 18, 18)
    return t


def slot(state):
    """Recessed item slot, 20x20 (an icon is 16): dark top/left inner shadow,
    lit bottom/right lip, soft rounded corners."""
    t = Img(20, 20)
    fill, shade, lip, edge = {
        "normal": ("#e2bc84", "#c49a62", "#f6dcaa", "#7a4a26"),
        "selected": ("#f8dc96", "#e0b868", "#fff2c8", "#7a4a26"),
        "locked": ("#8a6a4a", "#6e5038", "#9a7a58", "#4a2e1a"),
    }[state]
    t.rect(0, 0, 20, 20, edge)
    t.rect(1, 1, 18, 18, fill)
    t.hline(1, 18, 1, shade)  # inner shadow
    t.hline(2, 17, 2, shade if state != "selected" else fill)
    t.vline(1, 1, 18, shade)
    t.hline(1, 18, 18, lip)  # lit lip
    t.vline(18, 2, 18, lip)
    if state == "selected":  # bright gold ring with a warm outer glow
        for i, c in ((0, "#c8501e"), (1, "#ffd24a")):
            t.hline(i, 19 - i, i, c)
            t.hline(i, 19 - i, 19 - i, c)
            t.vline(i, i, 19 - i, c)
            t.vline(19 - i, i, 19 - i, c)
        for x, y in ((2, 2), (17, 2), (2, 17), (17, 17)):  # corner sparkle
            t.set(x, y, "#fff6d8")
    if state == "locked":  # a small padlock in the middle
        t.rect(8, 9, 5, 4, "#5a4030")
        t.hline(9, 11, 7, "#5a4030")
        t.set(8, 8, "#5a4030")
        t.set(12, 8, "#5a4030")
        t.set(10, 10, "#8a6a4a")
    _round_corners(t, 2 if state == "selected" else 1)
    SLICE[f"UI_Slot{'' if state == 'normal' else state.capitalize()}"] = (5, 5, 15, 15)
    return t


def button(state):
    """Chunky 3D button: light top, dark 2px base."""
    face = {"normal": "#d0904a", "hover": "#e8aa62", "on": "#7aae50", "off": "#9a8c78", "danger": "#c0503a"}[state]
    hi = {"normal": "#f0c080", "hover": "#ffd498", "on": "#a8d878", "off": "#b8ac98", "danger": "#e88a6a"}[state]
    lo = {"normal": "#9a5a2a", "hover": "#b0703a", "on": "#4a7a30", "off": "#6a5e4e", "danger": "#7a2a1e"}[state]
    t = Img(12, 12)
    t.rect(0, 0, 12, 12, OUT)
    t.rect(1, 1, 10, 9, face)
    t.hline(1, 10, 1, hi)
    t.vline(1, 1, 8, hi)
    t.rect(1, 9, 10, 2, lo)  # the button's front lip
    _round_corners(t, 1)
    SLICE[f"UI_Button{'' if state == 'normal' else state.capitalize()}"] = (4, 4, 8, 7)
    return t


def all_frames():
    yield "UI_Bar", bar()
    yield "UI_Panel", panel()
    for s in ("normal", "selected", "locked"):
        yield f"UI_Slot{'' if s == 'normal' else s.capitalize()}", slot(s)
    for s in ("normal", "hover", "on", "off", "danger"):
        yield f"UI_Button{'' if s == 'normal' else s.capitalize()}", button(s)
