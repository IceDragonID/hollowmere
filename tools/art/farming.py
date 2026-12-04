"""Phase 4 farming art: tilled soil (dry/wet), fertilizer marks, crop growth
stages for every crop, withered crops, giant crops.

Crop sprites: Crop_<Id>_<stage>, stage 0 seeds, 1 sprout, 2 young, 3 grown,
4 ready to harvest. Most crops are 16x16; tall crops and trellis crops are
16x32 (drawn from the bottom tile upward; the renderer lifts tall sprites).
Each crop grows in a way that fits the real plant (its "habit")."""
import math
import os
import re
import random

from pixel import Img, ramp, tone
import item_art

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))

# How each crop grows.
HABIT = {
    "Turnip": "root", "Radish": "root", "Potato": "root", "Garlic": "root", "Beet": "root", "Yam": "root", "Sunroot": "root",
    "Cauliflower": "leafy", "Kale": "leafy", "BokChoy": "leafy", "Radicchio": "leafy", "Artichoke": "leafy", "IceLettuce": "leafy",
    "Tulip": "flower", "BlueIris": "flower", "SummerPoppy": "flower", "FairyBloom": "flower", "Moonpetal": "flower",
    "Strawberry": "bush", "Tomato": "bush", "HotPepper": "bush", "Eggplant": "bush", "Blueberry": "bush", "Cranberry": "bush",
    "Frostberry": "bush", "CoffeeBean": "bush", "Eldervine": "bush", "Sweetleaf": "bush",
    "Melon": "vine", "Pumpkin": "vine", "Sunburst": "vine",
    "Corn": "tall", "Wheat": "tall", "Amaranth": "tall", "Sunflower": "tall", "Rhubarb": "tall",
    "GreenBean": "trellis", "Hops": "trellis", "Grape": "trellis",
    "WildSpring": "wild", "WildSummer": "wild", "WildFall": "wild", "WildWinter": "wild",
}
TALL = {"tall", "trellis"}

LEAF = "#4f9e3a"
SOIL = ramp("#7a4a2a", 5)


def crop_colors():
    """id -> (main, accent) from the icon specs in ItemData/Crops.luau."""
    out = {}
    path = os.path.join(ROOT, "src", "shared", "ItemData", "Crops.luau")
    for line in open(path, encoding="utf8"):
        m = re.match(r'^\s*produce\("(\w+)".*?\bicon = \{([^}]*)\}', line)
        if m:
            parts = [p.strip().strip('"') for p in m.group(2).split(",")]
            out[m.group(1)] = (parts[1], parts[2] if len(parts) > 2 else parts[1])
    return out


# ---------------------------------------------------------------- soil

def tilled(wet=False):
    """Hoed earth filling the tile so neighbouring tiles join into one bed:
    fine crumbly grain, soft furrow shading every 4 rows and a few lit clods.
    Watered soil is darker and cooler with damp glints."""
    rng = random.Random(3 if wet else 1)
    base = "#5c3c2c" if wet else "#94603a"
    r = ramp(base, 6)
    t = Img(16, 16)
    for y in range(16):
        for x in range(16):
            row = y % 4
            c = r[2] if row in (0, 1) else r[3] if row == 2 else r[1]  # ridge lit, trough shaded
            n = rng.random()
            if n < 0.12:
                c = r[1] if row != 3 else r[0]
            elif n < 0.2:
                c = r[3] if row != 2 else r[4]
            t.set(x, y, c)
    for _ in range(6):  # small clods
        cx, cy = rng.randrange(0, 15), rng.randrange(0, 15)
        t.set(cx, cy, r[4])
        t.set(cx + 1, cy + 1, r[0])
    if wet:
        for _ in range(6):
            t.set(rng.randrange(16), rng.randrange(16), "#86768e")
    return t


FERT = {
    "Fert_Basic": "#c8b088", "Fert_Quality": "#e0d0a0", "Fert_Premium": "#f6e8c0",
    "Fert_Speed": "#7ac8f0", "Fert_Rapid": "#c890f0", "Fert_Mulch": "#8a6a48",
}


def fert_mark(color):
    t = Img(16, 16)
    rng = random.Random(sum(ord(c) for c in color))
    for _ in range(9):
        x, y = rng.randrange(2, 14), rng.randrange(2, 14)
        t.set(x, y, color)
        t.set(x + 1, y, tone(color, -0.5))
    return t


from farming_stages import DRAWERS  # growth-stage drawers live there


def withered(tall=False):
    t = Img(16, 32 if tall else 16)
    b = t.h - 2
    dead = ramp("#8a6a3a", 5)
    item_art.line(t, 8, b, 7, b - (20 if tall else 9), dead[1])
    for i, y in enumerate(range(b - 3, b - (18 if tall else 8), -3)):
        item_art.line(t, 8, y, 8 + (3 if i % 2 else -3), y + 2, dead[2])
    return t


def giant(cid):
    """3x3 giant crop (48x48) built from the produce icon, scaled up 3x with
    smoothing-free pixels and re-shaded edges."""
    icon = item_art.DRAW[cid]()
    big = icon.scaled(3)
    out = Img(48, 48)
    out.paste(big, 0, 0)
    return out


def all_farming():
    """Yields (spriteId, Img) for everything farming needs."""
    yield "Tilled", tilled(False)
    yield "TilledWet", tilled(True)
    for name, color in FERT.items():
        yield name, fert_mark(color)
    colors = crop_colors()
    for cid, habit in HABIT.items():
        main, accent = colors.get(cid, ("#c84040", "#4f9e3a"))
        for stage in range(5):
            img = DRAWERS[habit](cid, stage, main, accent)
            if habit not in TALL:
                img.outline_colored(-1.0)
            else:
                img.outline_colored(-1.0)
            yield f"Crop_{cid}_{stage}", img
    w = withered(False)
    w.outline_colored(-1.0)
    yield "Crop_Withered", w
    wt = withered(True)
    wt.outline_colored(-1.0)
    yield "Crop_WitheredTall", wt
    for cid in ("Melon", "Pumpkin", "Cauliflower"):
        g = giant(cid)
        g.outline_colored(-1.0)
        yield f"Giant_{cid}", g
