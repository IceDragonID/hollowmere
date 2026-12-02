"""Renders a small mock farm scene to assets/scene_preview.png for art review."""
import os
import sys

sys.path.insert(0, os.path.dirname(__file__))

import characters  # noqa: E402
import features  # noqa: E402
import tiles  # noqa: E402
from pixel import Img  # noqa: E402

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
W, H = 20, 12
scene = Img(W * 16, H * 16)
grass = [tiles.grass(s) for s in range(4)]
paths = [tiles.path(s) for s in range(3)]
water = [tiles.water(s) for s in range(3)]
for ty in range(H):
    for tx in range(W):
        h = (tx * 73856093 ^ ty * 19349663) & 0xFFFF
        t = grass[h % 4]
        if 9 <= tx <= 10 and ty >= 5:
            t = paths[h % 3]
        if tx >= 16 and ty >= 8:
            t = water[h % 3]
        scene.paste(t, tx * 16, ty * 16)
scene.paste(features.farmhouse(), 5 * 16, 0)
scene.paste(features.door(), 8 * 16, 4 * 16)
scene.paste(features.shipping_bin(), 13 * 16, 4 * 16)
for x, y, obj in [(2, 8, tiles.rock()), (4, 9, tiles.weed()), (6, 10, tiles.twig()), (13, 9, tiles.stump()),
                  (14, 7, tiles.weed()), (3, 6, tiles.bush()), (12, 6, tiles.mailbox())]:
    scene.paste(obj, x * 16, y * 16)
scene.paste(tiles.flowers(1), 7 * 16, 7 * 16)
scene.paste(tiles.tuft(2), 15 * 16, 5 * 16)
# tree: trunk at (1, 4), canopy above
scene.paste(tiles.tree_trunk(), 1 * 16, 4 * 16)
scene.paste(features.tree_top(), 0, 2 * 16)
scene.paste(tiles.tree_trunk(), 18 * 16, 4 * 16)
scene.paste(features.pine_top(), 17 * 16, 2 * 16)
# players
scene.paste(features.shadow(), 9 * 16 + 2, 7 * 16 + 10)
scene.paste(characters.farmer("Down", 0), 9 * 16, 6 * 16 - 10)
scene.paste(characters.farmer("Left", 1, shirt="#c0603a"), 11 * 16, 8 * 16 - 10)
scene.scaled(3).save(os.path.join(ROOT, "assets", "scene_preview.png"))
print("ok")
