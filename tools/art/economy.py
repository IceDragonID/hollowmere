"""Phase 5 economy art: coins, the money bag, backpack upgrades and the
category icons used by the nightly sales summary. All 16x16, unfinished
(item_icons._finish adds gloss, colored outline and shadow)."""
from pixel import Img, ramp, tone
import plants

GOLD = ramp("#f0b830", 5)


def coin_face(t, cx, cy, r):
    """A round gold coin seen face-on: rim, inner field, stamped leaf, glint."""
    t.ellipse(cx, cy, r + 0.7, r + 0.7, "#7a4a12")  # dark edge separates stacked coins
    t.ellipse(cx, cy, r, r, GOLD[1])  # rim shadow
    t.ellipse(cx - 0.4, cy - 0.4, r - 0.6, r - 0.6, GOLD[3])  # rim
    t.ellipse(cx, cy, r - 1.8, r - 1.8, GOLD[1])  # field edge
    t.ellipse(cx - 0.2, cy - 0.2, r - 2.4, r - 2.4, GOLD[2])  # field
    if r >= 4:  # a stamped leaf in the middle
        x, y = round(cx), round(cy)
        for i in range(-1, 2):
            t.set(x + i, y - i, GOLD[4])
            t.set(x + i + 1, y - i, GOLD[0])
        t.set(x - 1, y + 1, GOLD[0])
    t.set(round(cx - r * 0.55), round(cy - r * 0.55), "#fff6c8")


def coin():
    """One big gold coin, face-on."""
    t = Img(16, 16)
    coin_face(t, 7.5, 7.5, 6)
    return t


def money_bag():
    """Cloth money bag tied with a red cord and stamped with a coin."""
    t = Img(16, 16)
    sack = "#c8a068"
    r = ramp(sack, 5)
    t.sphere(8, 10.5, 6, 5, sack)
    t.rect(6, 3, 4, 3, r[2])  # gathered neck
    t.vline(7, 3, 4, r[1])
    t.hline(5, 10, 2, r[3])  # the frilled top
    t.set(4, 1, r[3])
    t.set(11, 1, r[3])
    t.hline(5, 10, 5, "#a83232")  # red cord with a dangling end
    t.set(11, 6, "#a83232")
    t.set(11, 7, "#d05050")
    coin_face(t, 8, 11, 3.2)
    return t


def backpack(tier):
    """Leather backpack; tier 1 = larger pack (brown), 2 = deluxe (teal with
    brass buckles and a bedroll)."""
    t = Img(16, 16)
    body = "#9a6038" if tier == 1 else "#3a8a8a"
    r = ramp(body, 5)
    t.sphere(8, 9.5, 5.4, 5.6, body)
    t.rect(3, 9, 10, 6, r[2])
    t.hline(3, 12, 14, r[0])
    t.hline(6, 9, 2, r[1])  # top carry loop
    t.set(5, 3, r[1])
    t.set(10, 3, r[1])
    t.sphere(8, 8, 4.6, 2.2, r[3])  # flap
    t.hline(4, 11, 10, r[0])
    buckle = "#f0c850" if tier == 2 else "#c8ccd8"
    t.rect(7, 9, 2, 3, buckle)
    t.set(7, 10, tone(buckle, -0.6))
    t.rect(4, 12, 8, 2, r[3])  # front pocket
    t.hline(4, 11, 12, r[4])
    if tier == 2:  # bedroll strapped on top
        t.sphere(8, 3.6, 5.6, 1.8, "#c84a3a")
        t.vline(5, 2, 5, "#7a2a20")
        t.vline(11, 2, 5, "#7a2a20")
    return t


# ---------------------------------------------------------------- sale categories

def cat_crops():
    """A carrot-like root with leafy top."""
    t = Img(16, 16)
    for i in range(9):
        w = 2.6 - i * 0.26
        t.ellipse(7 + i * 0.5, 6 + i, w, 0.9, "#f08a2a")
    for y in (8, 11):
        t.set(6 + (y - 6) // 2, y, "#c05a1a")
    for a in (-120, -90, -60):
        plants.leaf(t, 7, 6, 5, 2.4, a, "#5aa648", vein=False)
    return t


def cat_forage():
    """A wild mushroom beside a leaf."""
    t = Img(16, 16)
    plants.leaf(t, 4, 14, 8, 3.6, -60, "#6aa84a")
    t.rect(8, 9, 3, 5, "#f2e6d0")
    t.vline(8, 9, 13, "#ffffff")
    t.sphere(9.5, 8, 5, 3, "#c0503a")
    for x, y in ((8, 7), (11, 6), (12, 8)):
        t.set(x, y, "#fbeedd")
    return t


def cat_fish():
    t = Img(16, 16)
    t.sphere(7, 8, 5.4, 3.2, "#6a9ac8", light=(-0.3, -0.9))
    t.hline(3, 10, 9, "#d8e8f0")  # pale belly line
    for dy in (-2, -1, 0, 1, 2):  # tail
        t.set(13 + abs(dy) // 2, 8 + dy, "#4a7aa8")
        t.set(14, 8 + dy, "#4a7aa8")
    t.set(4, 7, "#1a1a28")  # eye
    t.set(3, 6, "#ffffff")
    t.vline(9, 6, 10, "#4a7aa8")  # gill
    return t


def cat_minerals():
    """A faceted gemstone."""
    t = Img(16, 16)
    g = ramp("#4ac0b0", 5)
    for y in range(3, 14):
        w = (y - 3) * 1.2 + 1 if y < 7 else 6 - (y - 7) * 0.9
        for x in range(round(8 - w), round(8 + w) + 1):
            c = g[4] if y < 7 and x < 8 else g[3] if y < 7 else g[2] if x < 8 else g[1]
            t.set(x, y, c)
    t.hline(3, 13, 7, g[4])
    t.set(6, 5, "#ffffff")
    return t


def cat_animal():
    """An egg in a little straw nest."""
    t = Img(16, 16)
    t.sphere(8, 12, 6, 2.4, "#d8b048")
    for x in range(3, 14, 2):
        t.set(x, 12, "#a87a28")
    t.sphere(8, 7.5, 3.6, 4.6, "#f4ead6")
    t.set(6, 5, "#ffffff")
    return t


def cat_artisan():
    """A sealed jar of preserves with a cloth cap."""
    t = Img(16, 16)
    t.rect(4, 5, 8, 9, "#d8eef4")
    t.rect(5, 7, 6, 6, "#c0303a")
    t.vline(5, 7, 12, "#e86a70")
    t.sphere(8, 4, 5, 1.8, "#e8d8a8")  # cloth cap
    t.hline(4, 11, 5, "#8a5a32")  # tie
    t.rect(6, 9, 4, 2, "#f6e8c8")  # label
    return t


def cat_other():
    """A small wooden crate."""
    t = Img(16, 16)
    w = ramp("#b07a44", 5)
    t.rect(2, 4, 12, 10, w[2])
    t.hline(2, 13, 4, w[4])
    for y in (7, 10):
        t.hline(2, 13, y, w[1])
    for x in (2, 13):
        t.vline(x, 4, 13, w[3] if x == 2 else w[0])
    for i in range(10):  # diagonal brace
        t.set(3 + i, 12 - i * 7 // 9, w[3])
    return t


def all_icons():
    """(spriteId without prefix, Img). Items get Item_, categories Cat_."""
    yield "Item_Coin", coin()
    yield "Item_MoneyBag", money_bag()
    yield "Item_LargePack", backpack(1)
    yield "Item_DeluxePack", backpack(2)
    for name, fn in (("Crops", cat_crops), ("Forage", cat_forage), ("Fish", cat_fish), ("Minerals", cat_minerals),
                     ("Animal", cat_animal), ("Artisan", cat_artisan), ("Other", cat_other)):
        yield f"Cat_{name}", fn()
