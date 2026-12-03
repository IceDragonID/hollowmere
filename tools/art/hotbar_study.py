"""24px tool concepts for the Studio hotbar review."""
from pixel import Img, ramp, tone
from tool_art import TIER_METAL

INK = "#302738"


def polygon(img, points, color):
    for y in range(24):
        crossings = []
        for (x1, y1), (x2, y2) in zip(points, points[1:] + points[:1]):
            if min(y1, y2) <= y + .5 < max(y1, y2):
                crossings.append(x1 + (y + .5 - y1) * (x2 - x1) / (y2 - y1))
        crossings.sort()
        for left, right in zip(crossings[::2], crossings[1::2]):
            for x in range(24):
                if left <= x + .5 < right:
                    img.set(x, y, color)


def icon(kind, tier):
    t = Img(24, 24)
    m = ramp(TIER_METAL[tier], 5)
    wood = ramp("#a4693f" if tier < 5 else "#69435d", 5)
    if kind == "Pickaxe":
        # A bowed cross-head spans the icon; the haft enters its central eye.
        polygon(t, [(11,6),(14,6),(10,22),(7,22)], wood[1])
        polygon(t, [(11,7),(13,7),(9,21),(8,21)], wood[3])
        if tier >= 3:
            t.hline(9,11,16,m[1])
        if tier >= 4:
            t.hline(8,10,19,m[3])
        polygon(t, [(1,11),(4,7),(8,4),(12,3),(16,4),(20,6),(23,10),
                    (18,8),(14,7),(10,7),(6,8)], m[2])
        polygon(t, [(2,10),(6,6),(10,4),(14,4),(18,6),(12,5),(8,6)],m[4])
        polygon(t, [(13,6),(17,6),(21,9),(16,7),(13,8)],m[1])
        t.rect(11,4,3,4,m[1])
        t.hline(11,13,4,m[3])
        t.set(12,3,wood[2])
        if tier == 5:
            t.set(12,6,"#f9dfff")
    elif kind in ("Axe", "Hoe", "Scythe"):
        polygon(t, [(2,19),(14,6),(17,8),(5,22),(2,22)], wood[1])
        polygon(t, [(2,19),(14,6),(15,7),(4,21),(2,21)], wood[3])
        if kind == "Axe":
            # Square poll, narrow eye and a deep bearded bit.
            polygon(t, [(9,5),(12,2),(15,4),(18,4),(21,2),(23,5),(22,10),
                        (20,13),(16,16),(13,17),(14,12),(15,10),(13,8)], m[2])
            polygon(t, [(21,3),(23,5),(22,10),(20,13),(16,16),(13,17),
                        (16,13),(19,10),(21,6)], m[4])
            polygon(t, [(9,5),(12,2),(15,4),(13,7)], m[1])
            t.hline(14,17,5,m[3])
            t.set(12,4,m[3])
        elif kind == "Hoe":
            # A gooseneck socket leaves open air between the shaft and draw blade.
            polygon(t, [(12,6),(14,3),(17,3),(19,5),(19,10),(17,10),(17,6),(15,5)], m[1])
            t.hline(14,16,3,m[4])
            polygon(t, [(15,10),(19,9),(23,13),(18,18),(12,13)], m[2])
            polygon(t, [(12,13),(18,16),(23,12),(23,14),(18,19)], m[4])
            t.set(17,10,m[3])
        else:
            polygon(t, [(11,4),(14,2),(18,2),(21,4),(23,8),(23,13),(21,18),
                        (21,12),(20,8),(17,6),(11,6)], m[2])
            polygon(t, [(12,5),(18,4),(21,7),(22,12),(21,16),(20,9),(17,6)], m[4])
        for x,y in ((4,19),(5,18),(6,17),(8,15),(9,14),(10,13)):
            t.set(x,y,wood[4])
        if tier >= 3:
            polygon(t, [(4,17),(5,16),(8,18),(7,19)], m[3])
        if tier >= 4:
            polygon(t, [(8,12),(9,11),(12,13),(11,14)], m[3])
        if tier == 5:
            t.set(13,5,"#fff2f3")
            t.set(14,6,"#c0a8ff")
    elif kind == "WateringCan":
        t.ellipse(5,11,4,7,m[2])
        t.ellipse(5,11,2,4,None)
        polygon(t, [(12,14),(20,7),(21,9),(16,17),(12,18)], m[2])
        t.ellipse(20,7,2,2,m[4])
        t.rect(6,8,9,10,m[2])
        t.ellipse(10,18,5,2,m[1])
        t.ellipse(10,8,5,2,m[4])
        t.ellipse(10,8,3,1,m[0])
        t.vline(7,11,17,m[3])
        t.vline(14,10,17,m[1])
        t.hline(7,13,17,m[0])
        t.hline(8,12,18,m[3])
        t.set(19,7,m[1])
        t.set(21,6,m[1])
        if tier >= 3:
            t.hline(8,13,13,m[1])
            t.hline(8,12,14,m[3])
        if tier == 5:
            for x,y in ((10,11),(9,12),(10,12),(11,12),(10,13)):
                t.set(x,y,m[4])
    elif kind in ("Stick","Bundle"):
        for x,y in ([(7,5)] if kind=="Stick" else [(4,5),(10,3),(13,7)]):
            polygon(t, [(x,y+4),(x+3,y+1),(x+6,y+3),(x+2,y+15),(x-2,y+14)], "#b33e39")
            polygon(t, [(x,y+4),(x+2,y+3),(x-1,y+13),(x-2,y+13)], "#ed7160")
            polygon(t, [(x+5,y+4),(x+6,y+3),(x+2,y+15),(x,y+14)], "#812e38")
            t.rect(x+3,y,2,2,"#ce9e5a")
        if kind=="Bundle":
            polygon(t, [(4,11),(16,14),(15,17),(3,14)], "#574353")
    elif kind == "Pan":
        t.ellipse(12,14,10,6,m[1])
        t.ellipse(12,12,10,5,m[3])
        t.ellipse(12,12,8,3,m[0])
        t.ellipse(12,13,5,2,m[2])
        t.hline(4,8,10,m[4])
        if tier == 5:
            t.hline(5,8,8,"#f5c9ff")
            t.set(15,13,"#fff3ec")
        for x in range(tier):
            t.set(10+2*x,12+x%2,"#ffe7a1")
    elif kind == "Rod":
        pole = ramp({1:"#ac8349",2:"#509997",5:"#c16fa4"}[tier],5)
        polygon(t,[(2,20),(6,13),(11,6),(16,3),(21,3),(16,5),(12,8),(8,15),(5,22)],pole[2])
        polygon(t,[(2,20),(6,14),(8,15),(5,22)],wood[2])
        t.ellipse(8,16,3,3,m[0])
        t.ellipse(8,16,2,2,m[3])
        t.set(8,16,m[0])
        if tier == 5:
            t.set(8,15,"#ffe4ff")
            t.hline(12,14,6,"#e4a5dd")
        t.vline(20,4,15,"#a89c89")
        t.ellipse(20,16,2,2,"#b74640")
        t.hline(19,20,17,"#eee1bd")
    elif kind == "MilkPail":
        t.ellipse(12,9,7,7,m[1])
        t.ellipse(12,9,6,6,None)
        polygon(t,[(4,9),(20,9),(18,20),(15,22),(8,21),(6,19)],m[2])
        t.ellipse(12,9,8,3,m[4])
        t.ellipse(12,9,6,2,m[0])
        t.vline(8,12,17,m[3])
        t.hline(8,17,18,m[1])
    elif kind == "Shears":
        for x,y in ((5,15),(11,19)):
            t.ellipse(x,y,4,3,"#965141")
            t.ellipse(x,y,2,1,None)
        polygon(t,[(7,14),(9,10),(21,3),(14,10),(10,13)],m[3])
        polygon(t,[(9,17),(8,12),(15,2),(12,11),(11,16)],m[1])
        t.set(10,12,m[4])
    # Bevel the exposed upper-left edge, leaving the dark underside intact.
    occupied = set(t.filled())
    for x,y in occupied:
        if (x,y-1) not in occupied and (x+1,y) in occupied:
            t.set(x,y,tone(t.get(x,y),0.35))
    t.outline(INK)
    return t
