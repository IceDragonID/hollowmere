"""Player sprite: 16x24, four facings, stand + two step frames.
Colors are parameters so other players / the character creator (Phase 6)
can recolor hair, skin, shirt and pants."""
from pixel import Img, shade

OUTLINE = "#2a1a12"


def farmer(facing, step, skin="#f0c39a", hair="#7a4a2a", shirt="#3a8fa0", pants="#4a4a7a", shoes="#3a2a20"):
    """step: 0 = stand, 1 = left foot forward, -1 = right foot forward."""
    if facing == "Right":
        return farmer("Left", step, skin, hair, shirt, pants, shoes).mirror()
    t = Img(16, 24)
    side = facing == "Left"
    bob = 1 if step != 0 else 0  # body dips on step frames

    # legs and shoes
    if side:
        front, back = (6, 8) if step >= 0 else (8, 6)
        lift_f, lift_b = (0, 1) if step != 0 else (0, 0)
        for x, lift in ((back, lift_b), (front, lift_f)):
            t.rect(x, 18, 2, 4 - lift, shade(pants, 0.85) if x == back else pants)
            t.rect(x - (1 if x == front else 0), 22 - lift, 3, 2, shoes)
    else:
        l_lift = 1 if step == -1 else 0
        r_lift = 1 if step == 1 else 0
        t.rect(5, 18, 3, 4 - l_lift, pants)
        t.rect(8, 18, 3, 4 - r_lift, pants)
        t.rect(5, 22 - l_lift, 3, 2, shoes)
        t.rect(8, 22 - r_lift, 3, 2, shoes)

    y = bob
    # torso
    if side:
        t.rect(5, 12 + y, 6, 7, shirt)
        t.vline(5, 12 + y, 18 + y, shade(shirt, 0.8))
        arm_dy = step  # arm swings opposite to legs
        t.rect(7, 13 + y + arm_dy, 3, 4, shade(shirt, 0.85))
        t.rect(7, 17 + y + arm_dy, 3, 1, skin)
    else:
        t.rect(4, 12 + y, 8, 7, shirt)
        t.hline(4, 11, 18 + y, shade(shirt, 0.75))  # belt line
        la, ra = (-step, step) if step else (0, 0)
        t.rect(3, 13 + y + la, 1, 4, shade(shirt, 0.85))
        t.rect(12, 13 + y + ra, 1, 4, shade(shirt, 0.85))
        t.set(3, 17 + y + la, skin)
        t.set(12, 17 + y + ra, skin)
        if facing == "Down":
            t.hline(6, 9, 12 + y, shade(shirt, 1.25))  # collar

    # head
    hx0 = 3 if not side else 3
    t.rect(hx0, 2 + y, 10, 10, skin)
    t.hline(hx0 + 1, hx0 + 8, 1 + y, skin)
    if facing == "Up":
        t.rect(hx0, 1 + y, 10, 10, hair)
        t.hline(hx0 + 1, hx0 + 8, 0 + y, hair)
        t.hline(hx0 + 2, hx0 + 7, 10 + y, shade(hair, 0.8))
    elif facing == "Down":
        t.rect(hx0, 1 + y, 10, 4, hair)
        t.hline(hx0 + 1, hx0 + 8, 0 + y, hair)
        t.vline(hx0, 5 + y, 8 + y, hair)
        t.vline(hx0 + 9, 5 + y, 8 + y, hair)
        t.set(hx0 + 3, 5 + y, hair)  # fringe
        t.set(hx0 + 6, 5 + y, hair)
        for ex in (hx0 + 2, hx0 + 7):
            t.vline(ex, 7 + y, 8 + y, "#2a1a12")
        t.set(hx0 + 1, 9 + y, shade(skin, 0.9))
        t.set(hx0 + 8, 9 + y, shade(skin, 0.9))
        t.hline(hx0 + 4, hx0 + 5, 10 + y, shade(skin, 0.8))
    else:  # Left profile
        t.rect(hx0 + 3, 1 + y, 7, 9, hair)
        t.hline(hx0 + 1, hx0 + 8, 0 + y, hair)
        t.rect(hx0, 1 + y, 3, 4, hair)
        t.vline(hx0 + 1, 7 + y, 8 + y, "#2a1a12")
        t.set(hx0 - 1, 8 + y, skin)  # nose
        t.set(hx0 + 6, 7 + y, shade(skin, 0.85))  # ear
        t.set(hx0 + 6, 6 + y, skin)

    t.outline(OUTLINE)
    return t
