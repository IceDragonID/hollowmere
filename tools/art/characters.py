"""Layered player character, 16x32 per frame.

Layers (drawn back to front): Body (skin), Shoes, Pants, Shirt, Face, Hair.
Body, Shoes, Pants, Shirt and Hair are drawn in light grays and tinted in-game
with ImageColor3, so skin tone, hair color and outfit colors are free
settings. Face (eyes, lashes, mouth) is drawn in real colors.

Body styles: "Masc" and "Fem" (shoulders, waist, hips, lashes).
Hair styles: Short, Long, Ponytail, Curly (shared by both body styles).
Frames per facing: stand, stepA, pass, stepB  (walk cycle: A, pass, B, pass).
"""
from pixel import Img

STYLES = ["Masc", "Fem"]
HAIRS = ["Short", "Long", "Ponytail", "Curly"]
DIRS = ["Down", "Up", "Left", "Right"]
FRAMES = ["stand", "stepA", "pass", "stepB"]

# Gray ramps for tinted layers (multiply tint keeps the shading).
OUT = (36, 32, 40, 255)
SKIN = {"hi": (255, 252, 244, 255), "base": (240, 236, 232, 255), "shade": (206, 196, 210, 255), "deep": (172, 160, 182, 255)}
CLOTH = {"hi": (255, 252, 242, 255), "base": (228, 226, 228, 255), "shade": (180, 182, 204, 255), "deep": (138, 140, 172, 255)}
HAIR = {"hi": (255, 252, 236, 255), "base": (216, 214, 216, 255), "shade": (166, 164, 190, 255), "deep": (122, 120, 152, 255)}
EYE = (42, 26, 18, 255)
EYE_HI = (255, 255, 255, 255)
EYE_WHITE = (250, 246, 240, 255)
MOUTH = (90, 40, 40, 110)
BLUSH = (240, 110, 120, 90)


def _bob(frame):
    return 1 if frame in ("stepA", "stepB") else 0


def _stride(frame):
    return {"stepA": 1, "stepB": -1}.get(frame, 0)


class Pose:
    """Shared geometry so every layer lines up."""

    def __init__(self, style, facing, frame):
        self.style, self.facing, self.frame = style, facing, frame
        self.b = _bob(frame)
        self.s = _stride(frame)
        self.side = facing == "Left"
        fem = style == "Fem"
        b = self.b
        # torso rows per row: (x0, x1)
        if self.side:
            self.torso = {y: (5, 10) for y in range(16 + b, 24 + b)}
        elif fem:
            rows = {}
            for y in range(16 + b, 24 + b):
                r = y - b
                rows[y] = (4, 11) if r <= 18 else (5, 10) if r <= 21 else (4, 11)
            self.torso = rows
        else:
            self.torso = {y: ((3, 12) if y - b <= 17 else (4, 11)) for y in range(16 + b, 24 + b)}
        # arms: list of (x, y0, y1) columns; side view has one arm in front
        if self.side:
            # The shoulder stays planted while the elbow and wrist swing.
            sleeve_x = (7, 7, 7 + self.s, 7 + 2 * self.s)
            self.sleeve = [(x, 17 + b + row) for row, x in enumerate(sleeve_x)]
            elbow, wrist, palm = {-1: (5, 4, 3), 0: (7, 7, 7), 1: (9, 10, 11)}[self.s]
            self.forearm = [(elbow, 21+b), (elbow+1, 21+b), (wrist, 22+b), (wrist+1, 22+b)]
            self.hands = [(palm+dx, 23+b+dy) for dx, dy in
                          ((0,0), (1,0), (-1,1), (0,1), (1,1), (2,1), (0,2), (1,2), (2,2))]
            self.arm_skin = set(self.forearm + self.hands)
            # Reveal the ink around the mitten where it passes over clothing.
            self.hand_edge = {(x+dx, y+dy) for x,y in self.hands
                              for dx,dy in ((-1,0),(1,0),(0,1))} - self.arm_skin
            self.arms = []
        else:
            la, ra = -self.s, self.s  # opposite to the legs
            l0, r0 = (2, 13) if not fem else (2, 13)
            self.arms = [(l0, 17 + b + la, 23 + b + la), (l0 + 1, 17 + b + la, 23 + b + la),
                         (r0 - 1, 17 + b + ra, 23 + b + ra), (r0, 17 + b + ra, 23 + b + ra)]
            self.hands = [(l0, 24 + b + la), (l0 + 1, 24 + b + la), (r0 - 1, 24 + b + ra), (r0, 24 + b + ra)]
        # legs: list of (x0, x1, y0, y1) and shoes
        if self.side:
            if self.s == 0:
                self.legs = [(6, 9, 24 + b, 28)]
                self.shoes = [(5, 9, 29, 30)]
            else:
                f, k = (3, 10) if self.s > 0 else (10, 3)  # front leg x, back leg x
                self.legs = [(k, k + 2, 24 + b, 28), (f, f + 2, 24 + b, 28)]
                self.shoes = [(k - 1, k + 2, 28, 29), (f - 1, f + 2, 29, 30)]
        else:
            ll = 1 if self.s == 1 else 0  # lifted leg is shorter
            rl = 1 if self.s == -1 else 0
            self.legs = [(5, 7, 24 + b, 28 - ll), (8, 10, 24 + b, 28 - rl)]
            self.shoes = [(4, 7, 29 - ll, 30 - ll), (8, 11, 29 - rl, 30 - rl)]
        self.head = (2, 13, 3 + b, 14 + b) if not self.side else (3, 12, 3 + b, 14 + b)


def _fill_rows(t, rows, ramp, shade_right=True):
    for y, (x0, x1) in rows.items():
        for x in range(x0, x1 + 1):
            c = ramp["base"]
            if shade_right and x >= x1 - 1:
                c = ramp["shade"]
            if x == x0:
                c = ramp["hi"]
            t.set(x, y, c)


def body(p):
    t = Img(16, 32)
    x0, x1, y0, y1 = p.head
    # Broad forehead, straight cheeks and a flat jaw at the original size.
    for y in range(y0, y1 + 1):
        inset = int(y in (y0, y1))
        lo, hi = x0 + inset, x1 - inset
        t.hline(lo, hi, y, SKIN["shade"] if y == y1 else SKIN["base"])
        t.set(hi, y, SKIN["shade"])
        if y0 + 6 <= y <= y0 + 8:
            t.set(lo + 1, y, SKIN["hi"])
    if p.side:
        t.hline(x0 - 1, x0 + 1, y0 + 7, SKIN["hi"])
        t.set(8, y0 + 7, SKIN["deep"])
        t.set(8, y0 + 8, SKIN["shade"])
    # neck
    t.hline(6 if not p.side else 6, 9 if not p.side else 8, 15 + p.b, SKIN["deep"])
    # arms + hands (sleeves are drawn by the shirt)
    for x, ya, yb in p.arms:
        t.vline(x, ya, yb, SKIN["base"] if x % 2 else SKIN["shade"])
    if p.side:
        for x, y in p.forearm:
            t.set(x, y, SKIN["base"])
    for x, y in p.hands:
        t.set(x, y, SKIN["base"])
    if p.side:
        t.set(*p.hands[2], SKIN["hi"])
        t.set(*p.hands[-1], SKIN["shade"])
    # legs in skin under the pants (show if pants are short later)
    t.outline(OUT)
    return t


def shoes(p):
    t = Img(16, 32)
    for x0, x1, y0, y1 in p.shoes:
        t.rect(x0, y0, x1 - x0 + 1, y1 - y0 + 1, CLOTH["shade"])
        t.hline(x0, x1, y1, CLOTH["deep"])
        t.hline(x0 + 1, min(x0 + 2, x1), y0, CLOTH["hi"])
    t.outline(OUT)
    return t


def pants(p):
    t = Img(16, 32)
    b = p.b
    for x0, x1, y0, y1 in p.legs:
        for y in range(y0, y1 + 1):
            for x in range(x0, x1 + 1):
                t.set(x, y, CLOTH["shade"] if x == x1 else CLOTH["base"])
    if p.side and len(p.legs) == 2:  # back leg darker
        k0, k1, y0, y1 = p.legs[0]
        for y in range(y0, y1 + 1):
            for x in range(k0, k1 + 1):
                t.set(x, y, CLOTH["deep"])
    for x0, x1, y0, y1 in p.legs:
        t.hline(x0, x1, y1, CLOTH["shade"])  # rolled cuff
    if not p.side:
        t.hline(5, 10, 24 + b, CLOTH["deep"])
        if p.facing == "Down":
            t.set(8, 24 + b, CLOTH["hi"])  # buckle
    t.outline(OUT)
    if p.side:
        for x, y in p.arm_skin | p.hand_edge:
            t.set(x, y, None)
    return t


def shirt(p):
    t = Img(16, 32)
    _fill_rows(t, p.torso, CLOTH)
    b = p.b
    if not p.side:
        bottom = max(p.torso)
        t.hline(p.torso[bottom][0], p.torso[bottom][1], bottom, CLOTH["shade"])  # hem
        if p.facing == "Down":
            t.set(7, 16 + b, CLOTH["deep"])  # collar
            t.set(8, 16 + b, CLOTH["deep"])
            t.set(6, 16 + b, CLOTH["hi"])
            t.set(9, 16 + b, CLOTH["hi"])
            for y in (18 + b, 20 + b):  # buttons
                t.set(8, y, CLOTH["hi"])
            t.vline(5, 19 + b, 22 + b, CLOTH["shade"])  # fold
    if p.facing == "Up":  # collar band across the back of the neck
        t.hline(6, 9, 16 + p.b, CLOTH["shade"])
    # sleeves: upper part of each arm column
    for x, ya, yb in p.arms:
        for y in range(ya, ya + 3):
            t.set(x, y, CLOTH["base"] if x % 2 else CLOTH["shade"])
    if p.side:
        for row, (x, y) in enumerate(p.sleeve):
            t.hline(x, x + 2, y, CLOTH["base"] if row < 3 else CLOTH["deep"])
            t.set(x + 2, y, CLOTH["shade"])
        x, y = p.sleeve[0]
        t.hline(x, x + 1, y, CLOTH["hi"])
    t.outline(OUT)
    if p.side:
        # Open the sleeve after outlining so ink cannot fill the skin cutout.
        for x, y in p.arm_skin | p.hand_edge:
            t.set(x, y, None)
    return t


def face(p):
    t = Img(16, 32)
    if p.facing == "Up":
        return t
    b = p.b
    fem = p.style == "Fem"
    if p.side:
        t.rect(4, 9 + b, 1, 2, EYE)
        t.set(5, 9 + b, EYE_WHITE)
        t.set(4, 9 + b, EYE_HI)
        if fem:
            t.set(4, 8 + b, EYE)
            t.set(3, 8 + b, EYE)
            t.set(5, 11 + b, BLUSH)
        t.set(4, 12 + b, MOUTH)
    else:
        for ex in (4, 10):  # 2x2 eyes with a shine
            t.rect(ex, 9 + b, 2, 2, EYE)
            t.set(ex, 9 + b, EYE_HI)
        if fem:
            t.set(3, 9 + b, EYE)
            t.set(12, 9 + b, EYE)
        t.set(3, 11 + b, BLUSH)
        t.set(12, 11 + b, BLUSH)
        t.hline(7, 8, 12 + b, MOUTH)
    return t


def hair(style, p):
    t = Img(16, 32)
    b = p.b
    H = HAIR

    def put(x, y, c=None):
        t.set(x, y, c or H["base"])

    def crown(x0, x1, top, rows):
        # A swept part breaks the symmetry. Group highlights into locks.
        edges = [(2, 2), (1, 1), (0, 0), (0, 0), (0, 0), (0, 1)]
        for row, (left, right) in enumerate(edges[:rows]):
            y = top + row
            lo, hi = x0 + left, x1 - right
            t.hline(lo, hi, y, H["base"])
            t.set(hi, y, H["shade"])
        for x, y in ((4, 2), (5, 2), (6, 1), (7, 1), (2, 4), (3, 3)):
            put(x0 + x, top + y, H["hi"])
        for x, y in ((6, 4), (7, 3), (8, 3), (3, 5), (4, 4)):
            put(x0 + x, top + y, H["shade"])

    if p.facing in ("Down", "Up"):
        top = 1 + b
        x0, x1 = (1, 14) if style == "Curly" else (2, 13)
        crown(x0, x1, top, 6)
        if style == "Curly":
            for x in range(x0 + 1, x1, 2):
                put(x, top - 1, H["base"])
            for y in range(top + 6, top + 10):
                put(1, y, H["shade"])
                put(14, y, H["shade"])
        if p.facing == "Down":
            for y in range(top + 6, top + 9):  # sideburns
                put(2, y, H["shade"])
                put(13, y, H["shade"])
            for x, dy in ((3, 0), (4, -1), (5, 0), (7, -1), (8, 0), (10, -1), (11, 0), (12, -1)):  # jagged fringe
                put(x, top + 6 + dy, H["base"] if dy == 0 else H["shade"])
            if style == "Long":
                for y in range(top + 6, 20 + b):
                    put(1, y, H["shade"])
                    put(2, y, H["base"])
                    put(13, y, H["base"])
                    put(14, y, H["shade"])
            if style == "Ponytail":
                put(13, top + 2, H["deep"])
        else:  # Up: hair covers the back of the head
            for y in range(top + 6, 14 + b):
                for x in range(x0, x1 + 1):
                    put(x, y, H["shade"] if y >= 12 + b or (x - x0) % 3 == 2 else H["base"])
            if style == "Long":
                for y in range(14 + b, 22 + b):
                    for x in range(2, 14):
                        put(x, y, H["shade"] if x in (2, 13) or (x % 3 == 0) else H["base"])
            if style == "Ponytail":
                put(7, 14 + b, H["deep"])
                put(8, 14 + b, H["deep"])
                for y in range(15 + b, 22 + b):
                    put(7, y)
                    put(8, y, H["shade"])
    else:  # Left profile
        top = 1 + b
        crown(3, 12, top, 6)
        for y in range(top + 6, 13 + b):  # back of the head
            for x in range(8, 13):
                put(x, y, H["shade"] if x == 12 or (x == 10 and y % 2) else H["base"])
        put(3, top + 5)
        put(4, top + 5, H["shade"])
        if style == "Curly":
            for x in range(4, 13, 2):
                put(x, top - 1)
            for y in range(top + 2, 14 + b):
                put(13, y, H["shade"])
        if style == "Long":
            for y in range(13 + b, 21 + b):
                for x in range(9, 13):
                    put(x, y, H["shade"] if x == 12 else H["base"])
        if style == "Ponytail":
            put(13, 7 + b, H["deep"])
            for y in range(8 + b, 18 + b):
                put(13, y)
                put(14, y, H["shade"])
    t.outline(OUT)
    # keep the face clear of the hair outline, then add eyebrows on top
    if p.facing == "Down":
        for y in range(8 + b, 15 + b):
            for x in range(3, 13):
                if t.get(x, y) == OUT:
                    t.set(x, y, None)
        for x in (4, 5, 10, 11):
            put(x, 8 + b, H["deep"])
    elif p.facing == "Left":
        for y in range(8 + b, 15 + b):
            for x in range(2, 8):
                if t.get(x, y) == OUT:
                    t.set(x, y, None)
        put(4, 8 + b, H["deep"])
    return t


def layer_frames(layer, style_or_hair, facing):
    """Returns [stand, stepA, pass, stepB] Imgs for one layer and facing."""
    if facing == "Right":
        return [img.mirror() for img in layer_frames(layer, style_or_hair, "Left")]
    out = []
    for frame in FRAMES:
        body_style = style_or_hair if layer != "Hair" else "Masc"
        p = Pose(body_style, facing, frame)
        if layer == "Body":
            out.append(body(p))
        elif layer == "Shoes":
            out.append(shoes(p))
        elif layer == "Pants":
            out.append(pants(p))
        elif layer == "Shirt":
            out.append(shirt(p))
        elif layer == "Face":
            out.append(face(p))
        elif layer == "Hair":
            out.append(hair(style_or_hair, p))
    return out


def all_layers():
    """Yields (spriteId, [stand, stepA, pass, stepB]) for every layer sprite."""
    for style in STYLES:
        for layer in ("Body", "Pants", "Shirt", "Face"):
            for d in DIRS:
                yield f"Char_{style}_{layer}_{d}", layer_frames(layer, style, d)
    for d in DIRS:
        yield f"Char_Shoes_{d}", layer_frames("Shoes", "Masc", d)
    for h in HAIRS:
        for d in DIRS:
            yield f"Char_Hair_{h}_{d}", layer_frames("Hair", h, d)


def composite(style, hairstyle, facing, frame_index, skin, hair_c, shirt_c, pants_c, shoes_c):
    """Flattens one frame with tints (for previews)."""
    def tint(img, c):
        out = Img(img.w, img.h)
        for y in range(img.h):
            for x in range(img.w):
                p = img.px[y][x]
                if p:
                    out.px[y][x] = (p[0] * c[0] // 255, p[1] * c[1] // 255, p[2] * c[2] // 255, p[3])
        return out

    canvas = Img(16, 32)
    parts = [
        (layer_frames("Body", style, facing)[frame_index], skin),
        (layer_frames("Shoes", "Masc", facing)[frame_index], shoes_c),
        (layer_frames("Pants", style, facing)[frame_index], pants_c),
        (layer_frames("Shirt", style, facing)[frame_index], shirt_c),
        (layer_frames("Face", style, facing)[frame_index], None),
        (layer_frames("Hair", hairstyle, facing)[frame_index], hair_c),
    ]
    for img, c in parts:
        canvas.paste(tint(img, c) if c else img, 0, 0)
    return canvas
