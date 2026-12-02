"""Transition overlays drawn on top of a ground tile where it meets a
different terrain. Mask bits: N=1, E=2, S=4, W=8 (which neighbors differ).

  Edge_Grass_<mask>  grass fringe over path / dirt / sand / cobble tiles
  Edge_Bank_<mask>   muddy bank + foam over water tiles next to land
  Edge_Shore_<mask>  wet sand + foam over water tiles next to sand
"""
import random

from pixel import Img
from tiles import GRASS

BANK = ["#6e4a2a", "#8a5e36", "#a8784a"]
SHORE = ["#c8ac70", "#e2c98e", "#ecd8a2"]  # wet sand for beaches
FOAM = "#d8ecf8"

N, E, S, W = 1, 2, 4, 8


def _side_cells(side, depth):
    """Yields (x, y, d) along one side, d = distance from that edge."""
    for i in range(16):
        for d in range(depth):
            if side == N:
                yield i, d, d
            elif side == S:
                yield i, 15 - d, d
            elif side == W:
                yield d, i, d
            else:
                yield 15 - d, i, d


CORNERS = [(N | E, 16, 0), (E | S, 16, 16), (S | W, 0, 16), (W | N, 0, 0)]


def _round_corners(t, mask, fill, rim=None, radius=8.5):
    """Where two neighboring sides are both 'other terrain', fill the corner
    as a quarter circle so shapes read round instead of square."""
    for bits, cx, cy in CORNERS:
        if mask & bits == bits:
            for y in range(16):
                for x in range(16):
                    d = ((x + 0.5 - cx) ** 2 + (y + 0.5 - cy) ** 2) ** 0.5
                    if d < radius:
                        t.set(x, y, fill(d))
                    elif rim and d < radius + 1.2:
                        t.set(x, y, rim)


def grass_edge(mask):
    t = Img(16, 16)
    rng = random.Random(mask * 7 + 1)
    for side in (N, E, S, W):
        if mask & side:
            for x, y, d in _side_cells(side, 5):
                # ragged fringe: full for 2px, then random tufts
                along = x if side in (N, S) else y
                reach = 2 + (1 if (along * 5 + mask) % 3 == 0 else 0) + (1 if rng.random() < 0.25 else 0)
                if d < reach:
                    c = GRASS[1] if d < reach - 1 else GRASS[0]
                    if d == 0 and rng.random() < 0.3:
                        c = GRASS[2]
                    t.set(x, y, c)
                elif d == reach:
                    t.set(x, y, (60, 40, 20, 90))  # soft rim where grass meets the path
    _round_corners(t, mask, lambda d: GRASS[1] if d < 6.5 else GRASS[0], (60, 40, 20, 90), 7.5)
    return t


def bank_edge(mask, ramp=BANK, land=None):
    t = Img(16, 16)
    rng = random.Random(mask * 11 + 3)
    for side in (N, E, S, W):
        if mask & side:
            for x, y, d in _side_cells(side, 4):
                along = x if side in (N, S) else y
                reach = 2 + (1 if (along + mask) % 4 == 0 else 0)
                if d < reach:
                    t.set(x, y, ramp[0] if d == reach - 1 else ramp[1] if d else ramp[2])
                elif d == reach and rng.random() < 0.7:
                    t.set(x, y, FOAM)
    # the rounded corner is land (grass or sand) fading into the bank
    land_c = land or ramp[2]
    _round_corners(t, mask, lambda d: land_c if d < 5.5 else ramp[2] if d < 6.8 else ramp[1] if d < 7.8 else ramp[0], FOAM, 8.5)
    return t


def cliff_edge(mask):
    """Over a cliff-face tile: grass lip where open ground is above (N),
    a dark contact shadow at the foot (S), darker rims at the sides."""
    from pixel import tone
    t = Img(16, 16)
    rng = random.Random(mask * 5 + 9)
    if mask & N:
        for x in range(16):
            depth = 3 + (1 if (x * 7 + mask) % 5 == 0 else 0) + (1 if rng.random() < 0.2 else 0)
            for y in range(depth):
                t.set(x, y, GRASS[2] if y == 0 else GRASS[1] if y < depth - 1 else GRASS[0])
            t.set(x, depth, tone(GRASS[0], -1.2))  # overhang shadow on the rock
    if mask & S:
        for x in range(16):
            t.set(x, 15, (30, 22, 30, 150))
            t.set(x, 14, (30, 22, 30, 70))
    for side, xs in ((W, (0, 1)), (E, (15, 14))):
        if mask & side:
            for y in range(16):
                t.set(xs[0], y, (40, 28, 36, 140))
                t.set(xs[1], y, (40, 28, 36, 60))
    return t


def all_edges():
    for mask in range(1, 16):
        yield f"Edge_Grass_{mask}", grass_edge(mask)
        yield f"Edge_Bank_{mask}", bank_edge(mask, BANK, GRASS[1])
        yield f"Edge_Shore_{mask}", bank_edge(mask, SHORE)
        yield f"Edge_Cliff_{mask}", cliff_edge(mask)
