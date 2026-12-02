"""HUD art: weather icons, the day dial with sun/moon markers, and the soft
glow used for lamps and windows at night."""
import math

from pixel import Img

OUT = "#2a1a12"


def glow():
    """32x32 warm radial glow; alpha falls off smoothly from the center."""
    t = Img(32, 32)
    for y in range(32):
        for x in range(32):
            d = math.hypot(x + 0.5 - 16, y + 0.5 - 16) / 16
            if d < 1:
                a = int(255 * (1 - d) ** 1.8)
                if a > 0:
                    t.set(x, y, (255, 214, 140, a))
    return t


def sun_icon():
    t = Img(12, 12)
    t.ellipse(6, 6, 3, 3, "#f6c844")
    t.ellipse(5.5, 5.5, 1.5, 1.5, "#fff0a0")
    for dx, dy in [(0, -5), (0, 5), (-5, 0), (5, 0), (-4, -4), (4, -4), (-4, 4), (4, 4)]:
        t.set(6 + dx - (1 if dx > 0 else 0), 6 + dy - (1 if dy > 0 else 0), "#f6a830")
    return t


def cloud(t, ox, oy, c="#e8eef4", d="#a8b4c4"):
    t.ellipse(ox + 4, oy + 3, 3, 2.5, c)
    t.ellipse(ox + 7, oy + 2.5, 3, 2.5, c)
    t.rect(ox + 1, oy + 3, 9, 3, c)
    t.hline(ox + 2, ox + 9, oy + 5, d)


def rain_icon():
    t = Img(12, 12)
    cloud(t, 0, 0, "#c8d2de", "#8a96a8")
    for x in (2, 5, 8):
        t.vline(x, 8, 9, "#5a99d8")
        t.set(x - 1, 10, "#5a99d8")
    return t


def storm_icon():
    t = Img(12, 12)
    cloud(t, 0, 0, "#8a92a0", "#5a6270")
    for i, (x, y) in enumerate([(6, 6), (5, 7), (5, 8), (6, 8), (6, 9), (5, 10), (5, 11)]):
        t.set(x, y, "#f6d55c")
    return t


def wind_icon():
    t = Img(12, 12)
    for y, x0, x1 in [(3, 1, 8), (6, 0, 10), (9, 2, 7)]:
        t.hline(x0, x1, y, "#d8e4ee")
        t.set(x1 + 1, y - 1, "#d8e4ee")
    t.set(9, 2, "#e0802a")
    t.set(10, 3, "#5aa64c")
    return t


def snow_icon():
    t = Img(12, 12)
    for x, y in [(5, 1), (5, 2), (5, 3), (5, 4), (5, 5), (5, 6), (5, 7), (5, 8), (5, 9), (5, 10)]:
        t.set(x, y, "#ffffff")
    t.hline(0, 10, 5, "#ffffff")
    for i in range(1, 5):
        t.set(5 - i, 5 - i, "#cfe6f8")
        t.set(5 + i, 5 - i, "#cfe6f8")
        t.set(5 - i, 5 + i, "#cfe6f8")
        t.set(5 + i, 5 + i, "#cfe6f8")
    return t


def dial():
    """34x18 half-disc: sky band from morning blue to night indigo."""
    t = Img(34, 18)
    cx, cy, r = 17, 17, 16
    for y in range(18):
        for x in range(34):
            dx, dy = x + 0.5 - cx, y + 0.5 - cy
            d = math.hypot(dx, dy)
            if d <= r and dy <= 0:
                ang = math.atan2(-dy, dx)  # pi at left (morning) -> 0 at right (night)
                f = 1 - ang / math.pi
                day = (110, 180, 230)
                dusk = (240, 150, 90)
                night = (40, 44, 110)
                if f < 0.6:
                    a, b, k = day, dusk, f / 0.6
                else:
                    a, b, k = dusk, night, (f - 0.6) / 0.4
                c = tuple(int(a[i] + (b[i] - a[i]) * k) for i in range(3))
                if d > r - 3:
                    c = tuple(int(v * 0.8) for v in c)
                t.set(x, y, (*c, 255))
    t.outline("#4a2e1a")
    return t


def dial_sun():
    t = Img(7, 7)
    t.ellipse(3.5, 3.5, 3, 3, "#ffd84a")
    t.set(3, 3, "#fff6c0")
    t.outline(OUT)
    return t


def dial_moon():
    t = Img(7, 7)
    t.ellipse(3.5, 3.5, 3, 3, "#e8e8f4")
    t.ellipse(5, 3, 2.2, 2.4, None)
    t.outline(OUT)
    return t
