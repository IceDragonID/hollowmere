"""The farm pet (Phase 6): a cat or a dog in three coats, 16x16, sitting by
the porch facing the viewer. Two frames: the tail swishes (cat) or wags
(dog). Pet_<Kind>_<Coat>, frames 0-1."""
from pixel import Img, ramp, tone

OUT = "#2a2230"

CAT_COATS = {
    "Ginger": ("#e08a3a", "#f6d8b0"),
    "Gray": ("#8a8a98", "#e8e4ec"),
    "Black": ("#3a3440", "#6a6070"),
}
DOG_COATS = {
    "Golden": ("#d8a050", "#f4dca8"),
    "Brown": ("#8a5a38", "#d8b088"),
    "Spotted": ("#f2ece2", "#6a4a32"),
}


def cat(coat, frame):
    base, light = CAT_COATS[coat]
    f = ramp(base, 5)
    t = Img(16, 16)
    # tail curling up on the right, swishing between frames
    tail = [(12, 13), (13, 12), (13, 11), (14, 10), (14, 9)] if frame == 0 else [(12, 13), (13, 13), (14, 12), (15, 11), (15, 10)]
    for x, y in tail:
        t.set(x, y, f[2])
        t.set(x, y - 1, f[3])
    t.sphere(8, 11.5, 4.2, 3.6, base)  # sitting body
    t.rect(6, 13, 4, 2, light)  # chest and paws
    t.set(6, 14, f[1])
    t.set(9, 14, f[1])
    t.sphere(8, 6.5, 3.6, 3.2, base)  # head
    for ex in (5, 10):  # ears
        t.set(ex, 3, f[2])
        t.set(ex + (1 if ex == 5 else -1), 3, f[2])
        t.set(ex, 2, f[1])
    t.set(5, 3, "#f0a0a8")
    t.set(10, 3, "#f0a0a8")
    t.rect(7, 7, 3, 2, light)  # muzzle
    t.set(6, 6, "#2a2230")  # eyes
    t.set(10, 6, "#2a2230")
    t.set(6, 5, "#c8e85a" if coat == "Black" else "#2a2230")
    t.set(10, 5, "#c8e85a" if coat == "Black" else "#2a2230")
    t.set(8, 7, "#e07a8a")  # nose
    if coat == "Gray":  # tabby stripes
        for x, y in ((7, 4), (9, 4), (6, 10), (10, 10), (8, 9)):
            t.set(x, y, f[1])
    t.outline_colored(-1.3)
    return t


def dog(coat, frame):
    base, light = DOG_COATS[coat]
    f = ramp(base, 5)
    t = Img(16, 16)
    tail = [(12, 12), (13, 11), (14, 10)] if frame == 0 else [(12, 12), (13, 12), (14, 12)]
    for x, y in tail:
        t.set(x, y, f[2])
        t.set(x, y + 1, f[1])
    t.sphere(8, 11.5, 4.4, 3.6, base)  # body
    t.rect(6, 12, 4, 3, light if coat != "Spotted" else "#ffffff")  # chest
    t.rect(5, 14, 2, 2, f[2])  # front paws
    t.rect(9, 14, 2, 2, f[2])
    t.sphere(8, 6.5, 3.8, 3.4, base)  # head
    ear = "#6a4a32" if coat == "Spotted" else f[1]
    for ex in (3, 12):  # floppy ears
        t.rect(ex, 4, 2, 5, ear)
    t.rect(6, 7, 4, 3, light if coat != "Spotted" else "#ffffff")  # muzzle
    t.set(8, 7, "#2a2230")  # nose
    t.set(6, 5, "#2a2230")  # eyes
    t.set(10, 5, "#2a2230")
    t.hline(7, 9, 9, "#c0505a")  # tongue / mouth
    if coat == "Spotted":
        for x, y in ((10, 10), (11, 11), (5, 6), (6, 11)):
            t.set(x, y, "#6a4a32")
    t.outline_colored(-1.3)
    return t


def all_pets():
    for coat in CAT_COATS:
        yield f"Pet_Cat_{coat}", [cat(coat, 0), cat(coat, 1)]
    for coat in DOG_COATS:
        yield f"Pet_Dog_{coat}", [dog(coat, 0), dog(coat, 1)]
