"""Tiny RGBA pixel canvas + PNG writer (no dependencies) for Hollowmere art."""
import struct
import zlib


def hexc(c, a=255):
    """'#rrggbb' -> (r, g, b, a). Tuples pass through."""
    if isinstance(c, tuple):
        return c if len(c) == 4 else (*c, a)
    c = c.lstrip("#")
    return (int(c[0:2], 16), int(c[2:4], 16), int(c[4:6], 16), a)


def shade(c, f):
    """Lighten (f > 1) or darken (f < 1) a color."""
    r, g, b, a = hexc(c)
    return (min(255, int(r * f)), min(255, int(g * f)), min(255, int(b * f)), a)


class Img:
    def __init__(self, w, h):
        self.w, self.h = w, h
        self.px = [[None] * w for _ in range(h)]

    def get(self, x, y):
        if 0 <= x < self.w and 0 <= y < self.h:
            return self.px[y][x]
        return None

    def set(self, x, y, c):
        if 0 <= x < self.w and 0 <= y < self.h:
            self.px[y][x] = None if c is None else hexc(c)

    def rect(self, x, y, w, h, c):
        for yy in range(y, y + h):
            for xx in range(x, x + w):
                self.set(xx, yy, c)

    def hline(self, x0, x1, y, c):
        for x in range(x0, x1 + 1):
            self.set(x, y, c)

    def vline(self, x, y0, y1, c):
        for y in range(y0, y1 + 1):
            self.set(x, y, c)

    def ellipse(self, cx, cy, rx, ry, c):
        for y in range(int(cy - ry) - 1, int(cy + ry) + 2):
            for x in range(int(cx - rx) - 1, int(cx + rx) + 2):
                dx, dy = (x + 0.5 - cx) / rx, (y + 0.5 - cy) / ry
                if dx * dx + dy * dy <= 1:
                    self.set(x, y, c)

    def filled(self):
        return [(x, y) for y in range(self.h) for x in range(self.w) if self.px[y][x] is not None]

    def outline(self, c, diagonal=False):
        """Draws `c` on empty pixels touching filled ones (sprite outline)."""
        dirs = [(1, 0), (-1, 0), (0, 1), (0, -1)]
        if diagonal:
            dirs += [(1, 1), (1, -1), (-1, 1), (-1, -1)]
        marks = []
        for y in range(self.h):
            for x in range(self.w):
                if self.px[y][x] is None and any(self.get(x + dx, y + dy) is not None for dx, dy in dirs):
                    marks.append((x, y))
        for x, y in marks:
            self.set(x, y, c)

    def mirror(self):
        out = Img(self.w, self.h)
        for y in range(self.h):
            out.px[y] = list(reversed(self.px[y]))
        return out

    def paste(self, other, ox, oy):
        for y in range(other.h):
            for x in range(other.w):
                p = other.px[y][x]
                if p is not None:
                    if p[3] < 255 and self.get(ox + x, oy + y) is not None:
                        # alpha blend onto what's below
                        b = self.px[oy + y][ox + x]
                        a = p[3] / 255
                        p = tuple(int(p[i] * a + b[i] * (1 - a)) for i in range(3)) + (max(p[3], b[3]),)
                    self.set(ox + x, oy + y, p)

    def scaled(self, k):
        out = Img(self.w * k, self.h * k)
        for y in range(self.h):
            for x in range(self.w):
                p = self.px[y][x]
                if p is not None:
                    out.rect(x * k, y * k, k, k, p)
        return out

    def save(self, path, background=None):
        bg = hexc(background) if background else None
        raw = bytearray()
        for y in range(self.h):
            raw.append(0)
            for x in range(self.w):
                p = self.px[y][x] or bg or (0, 0, 0, 0)
                raw.extend(p)

        def chunk(tag, data):
            return struct.pack(">I", len(data)) + tag + data + struct.pack(">I", zlib.crc32(tag + data) & 0xFFFFFFFF)

        png = b"\x89PNG\r\n\x1a\n"
        png += chunk(b"IHDR", struct.pack(">IIBBBBB", self.w, self.h, 8, 6, 0, 0, 0))
        png += chunk(b"IDAT", zlib.compress(bytes(raw), 9))
        png += chunk(b"IEND", b"")
        with open(path, "wb") as f:
            f.write(png)
