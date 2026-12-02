"""Renders the farmhouse interior layout to assets/room_preview.png (art review).
Mirrors src/shared/Maps/Farmhouse.luau."""
import os
import sys

sys.path.insert(0, os.path.dirname(__file__))

import features  # noqa: E402
import tiles  # noqa: E402
from pixel import Img  # noqa: E402

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
W, H = 12, 10
room = Img(W * 16, H * 16)
floor = [tiles.wood_floor(s) for s in range(2)]
for y in range(H):
    for x in range(W):
        if y == 0 or x in (0, W - 1) or (y == H - 1 and x != 6):
            t = tiles.wall_top()
        elif y == 1:
            t = tiles.wall()
        elif y == 2:
            t = tiles.wall_base()
        else:
            t = floor[(x * 7 + y * 3) % 2]
        room.paste(t, x * 16, y * 16)
for x in range(1, W - 1):
    room.paste(tiles.wall_shadow(), x * 16, 3 * 16)


def put(img, tx, ty):
    room.paste(img, tx * 16, ty * 16)


put(features.window_in(), 2, 1)
put(features.window_in(), 6, 1)
put(features.painting(), 4, 1)
put(features.fireplace(), 9, 1)
put(features.rug_large(), 4, 5)
put(features.tv(), 1, 3)
put(features.table(), 5, 3)
put(tiles.chair(), 4, 4)
put(tiles.chair(), 7, 4)
put(features.bed(), 9, 6)
put(tiles.potted_plant(), 1, 8)
put(tiles.floor_lamp(), 8, 3)
put(tiles.door_mat(), 6, 8)
room.scaled(3).save(os.path.join(ROOT, "assets", "room_preview.png"))
print("ok")
