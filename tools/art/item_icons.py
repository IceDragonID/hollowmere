"""16x16 item icons drawn from a shape name + two colors.

Item lines in src/shared/ItemData/*.luau carry `icon = { "shape", "#main", "#accent" }`;
build.py parses those and calls icon(shape, main, accent). Every shape here
is an original, simple pixel drawing."""
import os
import re

from pixel import Img, shade, tone
import item_art
import tool_art

OUT = "#2a1a12"
STEM = "#5a8a3a"
WOODC = "#8c5a32"
METAL = "#a0a0aa"


def _finish(t):
    """Colored outline + soft drop shadow, the finish every icon gets."""
    if getattr(t, "finished", False):  # bold tool icons come finished
        return t
    _gloss(t)
    t.outline_colored(-1.3)
    t.drop_shadow(1, 1, 75)
    return t


def _gloss(t):
    """A single bright specular pixel on the topmost-leftmost body pixel."""
    for y in range(t.h):
        for x in range(t.w):
            p = t.get(x, y)
            if p and t.get(x + 1, y) and t.get(x, y + 1) and t.get(x + 1, y + 1):
                t.set(x + 1, y + 1, tone(t.get(x + 1, y + 1), 0.9))
                return


def _shaded_ellipse(t, cx, cy, rx, ry, c):
    t.sphere(cx, cy, rx, ry, c)


def round_(m, a):
    t = Img(16, 16)
    _shaded_ellipse(t, 8, 9.5, 5.5, 5, m)
    for x, y in [(7, 4), (8, 3), (9, 4), (6, 3), (10, 2)]:
        t.set(x, y, a)
    return _finish(t)


def berry(m, a):
    t = Img(16, 16)
    for cx, cy in [(6, 8), (10, 8), (8, 11), (5, 12), (11, 12)]:
        _shaded_ellipse(t, cx, cy, 2.4, 2.4, m)
    t.hline(6, 10, 4, a)
    t.vline(8, 3, 6, a)
    return _finish(t)


def leafy(m, a):
    t = Img(16, 16)
    for cx, cy, r in [(5, 9, 4), (11, 9, 4), (8, 7, 4.5)]:
        t.ellipse(cx, cy, r, r * 0.9, a)
    _shaded_ellipse(t, 8, 9, 4, 3.5, m)
    return _finish(t)


def tuber(m, a):
    t = Img(16, 16)
    _shaded_ellipse(t, 8, 9, 6, 4.2, m)
    for x, y in [(5, 8), (10, 10), (8, 7)]:
        t.set(x, y, a)
    return _finish(t)


def pod(m, a):
    t = Img(16, 16)
    for i in range(10):
        t.ellipse(3 + i, 12 - i * 0.8, 1.8, 1.8, m)
    for i in range(0, 10, 3):
        t.set(4 + i, 11 - int(i * 0.8), a)
    t.set(13, 3, STEM)
    return _finish(t)


def flower(m, a):
    t = Img(16, 16)
    t.vline(8, 8, 15, a)
    t.set(9, 12, a)
    t.set(10, 11, a)
    for dx, dy in [(-3, 0), (3, 0), (0, -3), (0, 3), (-2, -2), (2, -2), (-2, 2), (2, 2)]:
        t.ellipse(8 + dx, 6 + dy, 1.8, 1.8, m)
    t.ellipse(8, 6, 1.6, 1.6, shade(m, 0.6) if m != "#f6c830" else "#6a4020")
    return _finish(t)


def stalk(m, a):
    t = Img(16, 16)
    for x in (6, 8, 10):
        t.vline(x, 5, 14, m)
        t.vline(x + 1, 5, 14, shade(m, 0.85))
    for x in (5, 8, 11):
        t.vline(x, 1, 5, a)
    return _finish(t)


def leaf(m, a):
    t = Img(16, 16)
    t.ellipse(7, 7, 5, 3.5, m)
    t.ellipse(10, 10, 4, 3, shade(m, 0.85))
    t.hline(4, 12, 8, shade(m, 0.7))
    t.set(12, 4, a)
    t.set(13, 5, a)
    return _finish(t)


def sapling(m, a):
    t = Img(16, 16)
    t.rect(6, 11, 4, 4, a)
    t.vline(8, 5, 11, shade(a, 1.2))
    t.ellipse(6, 6, 2.5, 1.8, m)
    t.ellipse(10, 5, 2.5, 1.8, m)
    return _finish(t)


def gourd(m, a):
    t = Img(16, 16)
    _shaded_ellipse(t, 8, 9.5, 6.5, 5.5, m)
    for x in (5, 8, 11):
        t.vline(x, 6, 13, shade(m, 0.8))
    t.rect(7, 2, 2, 3, a)
    return _finish(t)


def corn(m, a):
    t = Img(16, 16)
    t.ellipse(8, 8, 2.8, 6, m)
    for y in range(3, 14, 2):
        t.hline(7, 9, y, shade(m, 0.85))
    t.vline(4, 6, 14, a)
    t.vline(12, 6, 14, a)
    t.set(5, 5, a)
    t.set(11, 5, a)
    return _finish(t)


def pepper(m, a):
    t = Img(16, 16)
    for i in range(9):
        t.ellipse(6 + i * 0.6, 5 + i, 2.5 - i * 0.2, 1.6, m)
    t.set(5, 6, shade(m, 1.3))
    t.hline(5, 7, 3, a)
    t.vline(6, 2, 3, a)
    return _finish(t)


def grain(m, a):
    t = Img(16, 16)
    for x, top in ((5, 3), (8, 2), (11, 4)):
        t.vline(x, top + 4, 15, a)
        for y in range(top, top + 6, 2):
            t.set(x - 1, y, m)
            t.set(x + 1, y + 1, m)
            t.set(x, y, shade(m, 1.15))
    return _finish(t)


def long_(m, a):
    t = Img(16, 16)
    for i in range(9):
        t.ellipse(5 + i * 0.7, 6 + i * 0.7, 3, 2.6, m)
    t.set(5, 6, shade(m, 1.4))
    t.rect(3, 2, 3, 3, a)
    return _finish(t)


def bunch(m, a):
    t = Img(16, 16)
    rows = [(4, [5, 8, 11]), (7, [6, 9]), (7, [12]), (10, [7, 10]), (13, [8])]
    for y, xs in rows:
        for x in xs:
            _shaded_ellipse(t, x, y + 1, 1.8, 1.8, m)
    t.vline(8, 1, 3, a)
    return _finish(t)


def bean(m, a):
    t = Img(16, 16)
    for cx, cy in [(6, 7), (10, 9)]:
        _shaded_ellipse(t, cx, cy, 3, 4, m)
        t.vline(cx, cy - 2, cy + 2, a)
    return _finish(t)


def packet(m, a):
    """Seed packet: folded paper top, colored band, a little crop picture."""
    from pixel import ramp
    paper = ramp("#f2e6c8", 5)
    t = Img(16, 16)
    t.rect(3, 2, 10, 13, paper[2])
    t.vline(3, 2, 14, paper[3])
    t.vline(12, 2, 14, paper[1])
    t.rect(3, 1, 10, 2, paper[1])  # crimped top
    for x in range(3, 13, 2):
        t.set(x, 1, paper[0])
    t.rect(3, 6, 10, 6, m)
    t.hline(3, 12, 6, tone(m, 0.5))
    t.hline(3, 12, 11, tone(m, -0.6))
    t.sphere(8, 9, 2.2, 2.2, a)  # the crop
    t.set(8, 6, "#4f9e3a")
    t.set(9, 6, "#7cc45e")
    for x in range(4, 12, 2):
        t.set(x, 13, paper[0])
    return _finish(t)


def hoe(m, a):
    t = Img(16, 16)
    for i in range(10):
        t.set(4 + i, 13 - i, a)
        t.set(5 + i, 13 - i, shade(a, 1.2))
    t.rect(11, 2, 4, 3, m)
    t.rect(13, 5, 2, 2, m)
    return _finish(t)


def can(m, a):
    t = Img(16, 16)
    t.rect(3, 6, 8, 8, m)
    t.hline(3, 10, 6, shade(m, 1.25))
    for i in range(4):
        t.set(11 + i, 9 - i, a)
    t.rect(13, 4, 2, 2, a)
    t.hline(5, 9, 4, a)
    t.vline(5, 4, 6, a)
    t.vline(9, 4, 6, a)
    return _finish(t)


def axe(m, a):
    t = Img(16, 16)
    for i in range(11):
        t.set(5 + i // 2, 14 - i, a)
    t.ellipse(9, 4, 3.5, 3, m)
    t.rect(5, 2, 4, 5, m)
    t.vline(11, 2, 6, shade(m, 1.3))
    return _finish(t)


def pickaxe(m, a):
    t = Img(16, 16)
    for i in range(11):
        t.set(8, 4 + i, a)
    for i in range(6):
        t.set(8 - i, 3 + i // 2, m)
        t.set(8 + i, 3 + i // 2, m)
        t.set(8 - i, 4 + i // 2, shade(m, 0.8))
        t.set(8 + i, 4 + i // 2, shade(m, 0.8))
    return _finish(t)


def scythe(m, a):
    t = Img(16, 16)
    for i in range(12):
        t.set(11, 3 + i, a)
    for i in range(8):
        t.set(10 - i, 3 + i // 3, m)
        t.set(10 - i, 4 + i // 3, shade(m, 0.8))
    return _finish(t)


def rod(m, a):
    t = Img(16, 16)
    for i in range(13):
        t.set(2 + i, 14 - i, m)
    t.vline(14, 2, 11, a)
    t.set(14, 12, "#e04040")
    t.rect(3, 11, 2, 2, "#5a3a1e")
    return _finish(t)


def log(m, a):
    t = Img(16, 16)
    t.rect(2, 6, 11, 6, m)
    t.hline(2, 12, 6, shade(m, 1.2))
    t.hline(2, 12, 11, a)
    t.ellipse(13, 9, 2, 3, "#d8b080")
    t.set(13, 9, a)
    return _finish(t)


def stone(m, a):
    t = Img(16, 16)
    _shaded_ellipse(t, 8, 9, 5.5, 4.5, m)
    t.set(9, 9, a)
    t.set(10, 10, a)
    return _finish(t)


def fiber(m, a):
    t = Img(16, 16)
    for x, lean in ((5, -1), (7, 0), (9, 1), (11, 1)):
        for y in range(3, 14):
            t.set(x + (lean if y < 7 else 0), y, m if y % 3 else a)
    t.hline(4, 12, 10, "#c8a060")
    return _finish(t)


def drop(m, a):
    t = Img(16, 16)
    t.ellipse(8, 10, 4, 4, m)
    for i in range(4):
        t.hline(8 - i // 2, 8 + i // 2, 4 + i, m)
    t.set(7, 9, shade(m, 1.4))
    return _finish(t)


def lump(m, a):
    t = Img(16, 16)
    _shaded_ellipse(t, 8, 10, 6, 4, m)
    t.ellipse(6, 7, 3, 2.5, m)
    t.set(10, 11, a)
    return _finish(t)


def ore(m, a):
    t = Img(16, 16)
    _shaded_ellipse(t, 8, 9, 6, 5, a)
    for x, y in [(5, 7), (6, 7), (9, 6), (10, 10), (11, 10), (7, 11)]:
        t.set(x, y, m)
        t.set(x, y - 1, shade(m, 1.3))
    return _finish(t)


def bar(m, a):
    t = Img(16, 16)
    for y in range(7, 12):
        inset = (11 - y) // 2
        t.hline(2 + inset, 13 - inset, y, m)
    t.hline(4, 11, 7, shade(m, 1.3))
    t.hline(2, 13, 11, a)
    return _finish(t)


def cell(m, a):
    t = Img(16, 16)
    t.rect(5, 3, 6, 11, a)
    t.rect(6, 5, 4, 7, m)
    t.rect(7, 2, 2, 1, METAL)
    t.set(7, 7, "#ffffff")
    return _finish(t)


def nut(m, a):
    t = Img(16, 16)
    _shaded_ellipse(t, 8, 10, 4.5, 4.5, m)
    t.ellipse(8, 5.5, 4, 2, a)
    t.vline(8, 2, 3, a)
    return _finish(t)


def wing(m, a):
    t = Img(16, 16)
    t.ellipse(5, 11, 2, 2, a)
    for i in range(8):
        t.ellipse(6 + i, 10 - i * 0.8, 1.8, 1.5, m)
    return _finish(t)


def cone(m, a):
    t = Img(16, 16)
    t.ellipse(8, 9, 4, 6, m)
    for y in range(4, 15, 2):
        t.hline(6, 10, y, a)
    return _finish(t)


def mushroom(m, a):
    t = Img(16, 16)
    t.rect(6, 8, 4, 6, a)
    t.ellipse(8, 7, 6, 4, m)
    t.hline(3, 13, 8, shade(m, 0.8))
    t.set(6, 5, shade(m, 1.3))
    return _finish(t)


def curl(m, a):
    t = Img(16, 16)
    t.vline(8, 8, 15, a)
    t.ellipse(8, 6, 4, 4, m)
    t.ellipse(8, 6, 2, 2, None)
    t.set(8, 6, a)
    return _finish(t)


def shell(m, a):
    t = Img(16, 16)
    t.ellipse(8, 9, 6, 5, m)
    for i, x in enumerate((4, 6, 8, 10, 12)):
        t.vline(x, 6 + abs(2 - i), 13, a)
    t.rect(7, 13, 2, 2, a)
    return _finish(t)


def coral(m, a):
    t = Img(16, 16)
    for x0, top in ((5, 4), (8, 2), (11, 5)):
        t.vline(x0, top, 14, m)
        t.vline(x0 + 1, top + 1, 14, a)
    t.hline(4, 12, 12, m)
    return _finish(t)


def urchin(m, a):
    t = Img(16, 16)
    t.ellipse(8, 9, 4, 4, m)
    for dx, dy in [(-6, 0), (6, 0), (0, -6), (-4, -4), (4, -4), (-5, 3), (5, 3)]:
        t.set(8 + dx, 9 + dy, a)
        t.set(8 + dx // 2, 9 + dy // 2, a)
    return _finish(t)


def hat(m, a):
    t = Img(16, 16)
    t.ellipse(8, 11, 7, 2.5, m)
    t.rect(4, 5, 8, 6, m)
    t.hline(4, 11, 9, a)
    t.hline(5, 10, 5, shade(m, 1.2))
    return _finish(t)


def shirt(m, a):
    t = Img(16, 16)
    t.rect(4, 4, 8, 10, m)
    t.rect(1, 4, 3, 5, m)
    t.rect(12, 4, 3, 5, m)
    t.hline(6, 9, 4, a)
    t.vline(8, 5, 13, a)
    return _finish(t)


def pants(m, a):
    t = Img(16, 16)
    t.rect(4, 3, 8, 4, m)
    t.rect(4, 7, 3, 7, m)
    t.rect(9, 7, 3, 7, m)
    t.hline(4, 11, 3, a)
    return _finish(t)


def boots(m, a):
    t = Img(16, 16)
    for x0 in (2, 9):
        t.rect(x0, 4, 4, 8, m)
        t.rect(x0, 10, 6, 3, m)
        t.hline(x0, x0 + 5, 13, a)
    return _finish(t)


def ring(m, a):
    t = Img(16, 16)
    t.ellipse(8, 10, 5, 4, m)
    t.ellipse(8, 10, 3, 2, None)
    t.ellipse(8, 5, 2, 2, a)
    return _finish(t)


def chest(m, a):
    t = Img(16, 16)
    t.rect(2, 5, 12, 9, m)
    t.rect(2, 3, 12, 4, shade(m, 1.15))
    t.hline(2, 13, 7, a)
    t.vline(2, 3, 13, a)
    t.vline(13, 3, 13, a)
    t.rect(7, 6, 2, 3, "#f0c840")
    return _finish(t)


SHAPES = {
    "round": round_, "berry": berry, "leafy": leafy, "tuber": tuber, "pod": pod, "flower": flower,
    "stalk": stalk, "leaf": leaf, "sapling": sapling, "gourd": gourd, "corn": corn, "pepper": pepper,
    "grain": grain, "long": long_, "bunch": bunch, "bean": bean, "packet": packet, "hoe": hoe,
    "can": can, "axe": axe, "pickaxe": pickaxe, "scythe": scythe, "rod": rod, "log": log,
    "stone": stone, "fiber": fiber, "drop": drop, "lump": lump, "ore": ore, "bar": bar, "cell": cell,
    "nut": nut, "wing": wing, "cone": cone, "mushroom": mushroom, "curl": curl, "shell": shell,
    "coral": coral, "urchin": urchin, "hat": hat, "shirt": shirt, "pants": pants, "boots": boots,
    "ring": ring, "chest": chest,
}

CHEST_COLORS = {
    "Chest": ("#a8703f", "#6b4425"),
    "ChestRed": ("#c04a44", "#7a2a28"),
    "ChestBlue": ("#4a72c0", "#2a4278"),
    "ChestGreen": ("#4a9a50", "#2a5a30"),
    "ChestPurple": ("#8a5ab0", "#4a2a6a"),
    "ChestGold": ("#e0b040", "#8a6a20"),
}


def icon(shape, main, accent=None):
    fn = SHAPES.get(shape)
    if not fn:
        raise ValueError(f"unknown icon shape {shape}")
    return fn(main, accent or shade(main, 0.7))


LINE = re.compile(r'^\s*(produce|item)\("(\w+)".*?\bicon = \{([^}]*)\}')
SEED = re.compile(r'\bseedIcon = \{([^}]*)\}')


def _parse(spec):
    return [s.strip().strip('"') for s in spec.split(",") if s.strip()]


TOOL_ITEMS = {
    "Hoe": lambda: tool_art.tool_icon("Hoe"),  # finished with finish_tool below
    "WateringCan": lambda: tool_art.tool_icon("WateringCan"),
    "Axe": lambda: tool_art.tool_icon("Axe"),
    "Pickaxe": lambda: tool_art.tool_icon("Pickaxe"),
    "Scythe": lambda: tool_art.tool_icon("Scythe"),
    "BambooRod": lambda: tool_art.tool_icon("Rod", 1),
}


def tool_tiers():
    """Upgrade-tier tool icons for Phase 4/5: Item_<Kind>_<Tier>."""
    for kind in ("Hoe", "WateringCan", "Axe", "Pickaxe"):
        for tier in range(2, 6):
            yield f"Item_{kind}_{tool_art.TIER_NAMES[tier]}", finish_tool(tool_art.tool_icon(kind, tier))
    for kind in ("Scythe",):
        for tier in (4, 5):
            yield f"Item_{kind}_{tool_art.TIER_NAMES[tier]}", finish_tool(tool_art.tool_icon(kind, tier))
    yield "Item_FiberglassRod", finish_tool(tool_art.tool_icon("Rod", 2))
    yield "Item_StarfallRod", finish_tool(tool_art.tool_icon("Rod", 5))


def finish_tool(t):
    """Tools: crisp colored outline, gentle shadow, no extra gloss."""
    if getattr(t, "finished", False):  # bold tool icons come finished
        return t
    t.outline_colored(-1.2)
    t.drop_shadow(1, 1, 45)
    return t


def downscale(img):
    """Halves an icon (2x2 averaging) for the picture on a seed packet."""
    out = Img(img.w // 2, img.h // 2)
    for y in range(out.h):
        for x in range(out.w):
            px = [img.get(x * 2 + dx, y * 2 + dy) for dx in (0, 1) for dy in (0, 1)]
            px = [p for p in px if p and p[3] > 200]
            if len(px) >= 2:
                out.set(x, y, tuple(sum(p[i] for p in px) // len(px) for i in range(3)) + (255,))
    return out


def seed_packet(crop_img, band):
    """Paper packet with a colored band and a window showing the crop."""
    from pixel import ramp
    paper = ramp("#f2e6c8", 5)
    t = Img(16, 16)
    t.rect(2, 2, 12, 13, paper[2])
    t.vline(2, 2, 14, paper[3])
    t.vline(13, 2, 14, paper[1])
    t.rect(2, 1, 12, 2, paper[1])
    for x in range(2, 14, 2):
        t.set(x, 1, paper[0])
    t.rect(2, 12, 12, 3, band)
    t.hline(2, 13, 12, tone(band, 0.5))
    t.rect(4, 4, 8, 8, "#fbf6ea")
    t.paste(downscale(crop_img), 4, 4)
    return _finish(t)


def item_icons(root):
    """Yields (spriteId, Img) for every item line in src/shared/ItemData."""
    folder = os.path.join(root, "src", "shared", "ItemData")
    for name in sorted(os.listdir(folder)):
        with open(os.path.join(folder, name), encoding="utf8") as f:
            for line in f:
                m = LINE.match(line)
                if not m:
                    continue
                kind, item_id, spec = m.groups()
                parts = _parse(spec)
                tool = TOOL_ITEMS.get(item_id)
                draw = item_art.DRAW.get(item_id)
                if tool:
                    yield "Item_" + item_id, finish_tool(tool())
                else:
                    yield "Item_" + item_id, _finish(draw()) if draw else icon(*parts)
                if kind == "produce" and "noSeed = true" not in line:
                    s = SEED.search(line)
                    if s:
                        yield "Item_" + item_id + "Seeds", icon(*_parse(s.group(1)))
                    elif draw:
                        yield "Item_" + item_id + "Seeds", seed_packet(draw(), parts[1])
                    else:
                        yield "Item_" + item_id + "Seeds", icon("packet", parts[1], parts[2] if len(parts) > 2 else parts[1])
