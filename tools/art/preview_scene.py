"""Renders a mock outdoor scene to assets/scene_preview.png for art review.
Uses the same edge rules as the game's Autotile."""
import os
import sys

sys.path.insert(0, os.path.dirname(__file__))

import edges  # noqa: E402
import features  # noqa: E402
import tiles  # noqa: E402
from pixel import Img  # noqa: E402

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
W, H = 26, 16
G, P, WA, C, S = "G", "P", "W", "C", "S"
grid = [[G] * W for _ in range(H)]
for y in range(H):
    for x in range(W):
        if 11 <= x <= 13 and y >= 6:
            grid[y][x] = P
        if y in (9, 10) and x >= 11:
            grid[y][x] = P
        if x >= 19 and y >= 11:
            grid[y][x] = WA
        if y in (3, 4) and x <= 8:
            grid[y][x] = C
        if y < 3 and x <= 8:
            grid[y][x] = G
grid[13][18] = WA

def kind(x, y):
    return grid[y][x] if 0 <= x < W and 0 <= y < H else None

scene = Img(W * 16, H * 16)
gr = [tiles.grass(s) for s in range(4)]
pa = [tiles.path(s) for s in range(3)]
wa = tiles.water_frames(1)
cl = [tiles.cliff(s) for s in range(2)]
for y in range(H):
    for x in range(W):
        h = (x * 73856093 ^ y * 19349663) & 0xFFFF
        k = grid[y][x]
        t = {G: gr[h % 4], P: pa[h % 3], WA: wa[0], C: cl[h % 2]}[k]
        scene.paste(t, x * 16, y * 16)
        mask = 0
        for bit, (dx, dy) in ((1, (0, -1)), (2, (1, 0)), (4, (0, 1)), (8, (-1, 0))):
            n = kind(x + dx, y + dy)
            if n is None:
                continue
            if k == P and n == G:
                mask |= bit
            if k == WA and n not in (WA,):
                mask |= bit
            if k == C and n != C:
                mask |= bit
        if mask:
            fn = {P: edges.grass_edge, WA: edges.bank_edge, C: edges.cliff_edge}.get(k)
            if fn:
                scene.paste(fn(mask), x * 16, y * 16)

def put(img, tx, ty):
    scene.paste(img, tx * 16, ty * 16)

for tx, ty, f in [(2, 9, tiles.flowers(1)), (6, 11, tiles.flowers(2)), (15, 7, tiles.tall_grass(1)), (16, 7, tiles.tall_grass(2)),
                  (8, 13, tiles.pebbles(1)), (4, 14, tiles.mushrooms(1)), (9, 7, tiles.tuft(1))]:
    put(f, tx, ty)
for tx, ty, o in [(3, 11, tiles.rock()), (7, 9, tiles.weed()), (5, 13, tiles.twig()), (16, 12, tiles.stump()), (10, 12, tiles.bush()),
                  (15, 5, tiles.crate()), (16, 5, tiles.barrel()), (14, 13, tiles.planter()), (10, 6, tiles.mailbox()), (14, 6, tiles.lamp())]:
    put(o, tx, ty)
for x in range(17, 22):
    put(tiles.fence(), x, 8)
for x in range(0, 6):
    put(tiles.hedge(), x, 15)
put(features.well(), 20, 2)
put(features.bench(), 15, 12)
put(features.log_pile(), 1, 6)
put(features.bush_large(), 22, 5)
# trees: trunk tile + canopy above
for tx, ty, top, h in [(3, 7, features.tree_top(), 3), (7, 2, features.maple_top(), 3), (24, 3, features.pine_top(), 4)]:
    put(tiles.tree_trunk(), tx, ty)
    scene.paste(top, (tx - 1) * 16, (ty - h) * 16)
scene.scaled(2).save(os.path.join(ROOT, "assets", "scene_preview.png"))
print("ok")
