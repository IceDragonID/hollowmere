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


def _shift_hue(h, target, amount):
    d = (target - h + 0.5) % 1.0 - 0.5  # shortest way around the wheel
    return (h + d * amount) % 1.0


def tone(c, k):
    """Hue-shifted shading. k < 0: shadow (cooler, toward blue-violet, more
    saturated, darker); k > 0: highlight (warmer, toward yellow, less
    saturated, lighter). k is roughly -1..1."""
    import colorsys

    r, g, b, a = hexc(c)
    h, s, v = colorsys.rgb_to_hsv(r / 255, g / 255, b / 255)
    if k < 0:
        h = _shift_hue(h, 0.70, min(1, -k) * 0.14)
        s = min(1, s * (1 + 0.25 * -k) + 0.05 * -k)
        v = v * (1 - 0.38 * -k)
    else:
        h = _shift_hue(h, 0.14, k * 0.12)
        s = s * (1 - 0.35 * k)
        v = min(1, v + (1 - v) * 0.55 * k + 0.06 * k)
    r2, g2, b2 = colorsys.hsv_to_rgb(h, s, v)
    return (int(r2 * 255), int(g2 * 255), int(b2 * 255), a)


def ramp(c, n=5):
    """Dark-to-light hue-shifted ramp around a base color (base is the middle)."""
    mid = n // 2
    return [tone(c, (i - mid) / mid * 0.9) if i != mid else hexc(c) for i in range(n)]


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

    def outline_colored(self, depth=-1.6, diagonal=False):
        """Selective outline: each outline pixel is a deep, cool version of
        the neighboring sprite color instead of flat black."""
        dirs = [(1, 0), (-1, 0), (0, 1), (0, -1)]
        if diagonal:
            dirs += [(1, 1), (1, -1), (-1, 1), (-1, -1)]
        marks = []
        for y in range(self.h):
            for x in range(self.w):
                if self.px[y][x] is None:
                    best = None
                    for dx, dy in dirs:
                        p = self.get(x + dx, y + dy)
                        if p is not None and p[3] > 200 and (best is None or sum(p[:3]) < sum(best[:3])):
                            best = p
                    if best:
                        marks.append((x, y, best))
        for x, y, p in marks:
            o = tone(p, depth)
            self.set(x, y, (max(0, o[0] - 18), max(0, o[1] - 18), max(0, o[2] - 10), 255))

    def drop_shadow(self, dx=1, dy=1, alpha=70):
        """Soft shadow under opaque pixels (only on empty pixels)."""
        marks = []
        for y in range(self.h):
            for x in range(self.w):
                p = self.px[y][x]
                if p is not None and p[3] > 200 and self.get(x + dx, y + dy) is None:
                    marks.append((x + dx, y + dy))
        for x, y in marks:
            self.set(x, y, (24, 16, 30, alpha))

    def sphere(self, cx, cy, rx, ry, base, light=(-0.6, -0.75), dither=True, mask=None):
        """Fills an ellipse shaded like a lit ball with a hue-shifted ramp and
        checker dithering between bands. `mask(x, y)` can restrict pixels."""
        rmp = ramp(base, 5)
        lx, ly = light
        for y in range(int(cy - ry) - 1, int(cy + ry) + 2):
            for x in range(int(cx - rx) - 1, int(cx + rx) + 2):
                nx, ny = (x + 0.5 - cx) / rx, (y + 0.5 - cy) / ry
                d = nx * nx + ny * ny
                if d > 1 or (mask and not mask(x, y)):
                    continue
                lit = -(nx * lx + ny * ly) * 0.85 + (1 - d) * 0.35
                f = (lit + 0.75) / 1.5 * 4  # 0..4
                i = int(f)
                if dither and (f - i) > 0.55 and (x + y) % 2 == 0:
                    i += 1
                self.set(x, y, rmp[max(0, min(4, i))])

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


def load_png(path):
    """Reads an 8-bit (or paletted 1/2/4/8-bit) non-interlaced PNG into an Img.
    Fully transparent pixels become empty. Used for hand-drawn overrides."""
    with open(path, "rb") as f:
        data = f.read()
    if data[:8] != b"\x89PNG\r\n\x1a\n":
        raise ValueError(f"{path}: not a PNG file")
    pos, idat, palette, trns = 8, b"", None, None
    w = h = depth = ctype = interlace = None
    while pos < len(data):
        (n,) = struct.unpack(">I", data[pos:pos + 4])
        tag, body = data[pos + 4:pos + 8], data[pos + 8:pos + 8 + n]
        pos += 12 + n
        if tag == b"IHDR":
            w, h, depth, ctype, _, _, interlace = struct.unpack(">IIBBBBB", body)
        elif tag == b"PLTE":
            palette = [tuple(body[i:i + 3]) for i in range(0, len(body), 3)]
        elif tag == b"tRNS":
            trns = body
        elif tag == b"IDAT":
            idat += body
        elif tag == b"IEND":
            break
    if interlace:
        raise ValueError(f"{path}: interlaced PNGs aren't supported; re-export without interlacing")
    channels = {0: 1, 2: 3, 3: 1, 4: 2, 6: 4}[ctype]
    if ctype != 3 and depth != 8:
        raise ValueError(f"{path}: use 8-bit color (this file is {depth}-bit)")
    bits = channels * depth
    stride = (w * bits + 7) // 8
    bpp = max(1, bits // 8)
    raw = zlib.decompress(idat)
    rows, prev, i = [], bytearray(stride), 0
    for _ in range(h):
        ft, line = raw[i], bytearray(raw[i + 1:i + 1 + stride])
        i += 1 + stride
        for x in range(stride):
            a = line[x - bpp] if x >= bpp else 0
            b = prev[x]
            c = prev[x - bpp] if x >= bpp else 0
            if ft == 1:
                line[x] = (line[x] + a) & 255
            elif ft == 2:
                line[x] = (line[x] + b) & 255
            elif ft == 3:
                line[x] = (line[x] + (a + b) // 2) & 255
            elif ft == 4:
                p = a + b - c
                pa, pb, pc = abs(p - a), abs(p - b), abs(p - c)
                line[x] = (line[x] + (a if pa <= pb and pa <= pc else b if pb <= pc else c)) & 255
        rows.append(line)
        prev = line
    img = Img(w, h)
    for y, line in enumerate(rows):
        for x in range(w):
            if ctype == 3:
                bitpos = x * depth
                idx = (line[bitpos // 8] >> (8 - depth - bitpos % 8)) & ((1 << depth) - 1)
                r, g, b = palette[idx]
                a = trns[idx] if trns and idx < len(trns) else 255
            elif ctype == 6:
                r, g, b, a = line[x * 4:x * 4 + 4]
            elif ctype == 2:
                r, g, b = line[x * 3:x * 3 + 3]
                a = 255
            elif ctype == 4:
                r = g = b = line[x * 2]
                a = line[x * 2 + 1]
            else:
                r = g = b = line[x]
                a = 255
            if a > 0:
                img.px[y][x] = (r, g, b, a)
    return img
