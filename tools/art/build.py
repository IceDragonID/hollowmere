"""Builds the sprite sheets and src/shared/SpriteArt.luau (rects).

Sheets: assets/sheet_Main.png (tiles, objects, items, UI),
        assets/sheet_Buildings.png, assets/sheet_Characters.png.
Run:  python tools/art/build.py            (build the sheets)
      python tools/art/build.py --export   (also write every sprite to assets/export/)
Hand-drawn art in assets/custom/ replaces the generated sprite of the same
name (see assets/custom/README.md).
Then upload the changed sheets and put their ids in src/shared/ArtAssets.luau.
All art here is original to Hollowmere.
"""
import os
import sys

sys.path.insert(0, os.path.dirname(__file__))

import buildings  # noqa: E402
import characters  # noqa: E402
import edges  # noqa: E402
import farming  # noqa: E402
import farm_tools  # noqa: E402
import features  # noqa: E402
import tiles  # noqa: E402
import item_icons  # noqa: E402
import ui_icons  # noqa: E402
import ui_frames  # noqa: E402
import interiors  # noqa: E402
import economy
import transit  # noqa: E402
import plaza  # noqa: E402
import doors  # noqa: E402
import pets  # noqa: E402
import trees  # noqa: E402
import fish_art  # noqa: E402
from pixel import Img, load_png  # noqa: E402

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
SHEET_W = 512  # height grows to the next power of two

# (name, images, kind, sheet). kind: still | variants | frames | walk
entries = []
_sheet = "Main"


def add(name, imgs, kind="still"):
    entries.append((name, imgs if isinstance(imgs, list) else [imgs], kind, _sheet))


# Ground (variants are picked per tile position by the renderer)
add("Grass", [tiles.grass(s) for s in range(4)], "variants")
add("GrassDark", [tiles.grass(s + 10, tiles.GRASS_DARK) for s in range(3)], "variants")
add("Dirt", [tiles.dirt(s) for s in range(3)], "variants")
add("Path", [tiles.path(s) for s in range(3)], "variants")
add("Cobble", [tiles.cobble(s) for s in range(2)], "variants")
add("Sand", [tiles.sand(s) for s in range(3)], "variants")
add("Water", tiles.water_frames(1), "frames")
add("DeepWater", tiles.water_frames(5, tiles.DEEP), "frames")
add("WoodFloor", [tiles.wood_floor(s) for s in range(4)], "variants")
add("Wall", tiles.wall())
add("WallBase", tiles.wall_base())
add("WallTop", tiles.wall_top())
for _m in range(16):
    add(f"WallTop_{_m}", tiles.wall_top_piece(_m))
add("Cliff", [tiles.cliff(s) for s in range(3)], "variants")
add("Bridge", tiles.bridge())
for _m in range(16):
    add(f"Bridge_{_m}", tiles.bridge_piece(_m))
# Decor
add("Flowers", [tiles.flowers(s) for s in range(3)], "variants")
add("Tuft", [tiles.tuft(s) for s in range(3)], "variants")
add("Rug", tiles.rug())
add("WallShadow", tiles.wall_shadow())
add("DoorMat", tiles.door_mat())
add("TallGrass", [tiles.tall_grass(s) for s in range(3)], "variants")
add("Pebbles", [tiles.pebbles(s) for s in range(2)], "variants")
add("Mushrooms", tiles.mushrooms(0))
add("SteppingStone", tiles.stepping_stone(0))
# Objects
add("TreeTrunk", tiles.tree_trunk())
add("Rock", tiles.rock())
add("Weed", tiles.weed())
add("Stump", tiles.stump())
add("Twig", tiles.twig())
add("Fence", tiles.fence())
for _m in range(16):
    add(f"Fence_{_m}", tiles.fence_piece(_m))
add("Bush", tiles.bush())
add("Sign", tiles.sign())
add("Lamp", tiles.lamp())
add("Mailbox", tiles.mailbox())
add("Shell", tiles.shell())
add("Hedge", tiles.hedge())
add("StoneFence", tiles.stone_fence())
for _m in range(16):
    add(f"StoneFence_{_m}", tiles.stone_fence_piece(_m))
add("Crate", tiles.crate())
add("Barrel", tiles.barrel())
add("Planter", tiles.planter())
add("Gravestone", [plaza.gravestone(v) for v in range(3)], "variants")
add("PottedPlant", tiles.potted_plant())
add("FloorLamp", tiles.floor_lamp())
add("Chair", tiles.chair())
# Features
_tree, _maple, _pine = features.tree_top(), features.maple_top(), features.pine_top()
add("TreeTop", [_tree, features.sway(_tree, 16)], "frames")
add("MapleTop", [_maple, features.sway(_maple, 16)], "frames")
add("PineTop", [_pine, features.sway(_pine, 14)], "frames")
add("BushLarge", features.bush_large())
add("Well", features.well())
add("Bench", features.bench())
add("LogPile", features.log_pile())
add("WindowIn", features.window_in())
add("Fireplace", features.fireplace())
add("Painting", features.painting())
add("RugLarge", features.rug_large())
add("Boulder", features.boulder())
add("Log", features.log())
add("Door", features.door())
add("DeliveryBox", transit.delivery_box(False))
add("DeliveryBoxOpen", transit.delivery_box(True))
add("Bed", features.bed())
add("TV", features.tv())
add("Table", features.table())
add("NoticeBoard", features.notice_board())
add("Shadow", features.shadow())
# HUD + lighting (Phase 2). Appended last so earlier rects don't move.
add("Glow", ui_icons.glow())
add("IconSunny", ui_icons.sun_icon())
add("IconRainy", ui_icons.rain_icon())
add("IconStormy", ui_icons.storm_icon())
add("IconWindy", ui_icons.wind_icon())
add("IconSnowy", ui_icons.snow_icon())
add("Dial", ui_icons.dial())
add("DialSun", ui_icons.dial_sun())
add("DialMoon", ui_icons.dial_moon())
# Items (Phase 3): icons come from the `icon = {...}` specs in ItemData.
for sprite_id, img in item_icons.item_icons(ROOT):
    add(sprite_id, img)
# Placed chests (one tile per color).
for name, (m, a) in item_icons.CHEST_COLORS.items():
    add(name, item_icons.chest(m, a))
# Ground transition overlays.
for name, img in edges.all_edges():
    add(name, img)

# ---------------------------------------------------------------- Buildings sheet
_sheet = "Buildings"
add("Greenhouse", features.greenhouse())
add("Fountain", plaza.fountain_frames(), "frames")
add("Plaza", plaza.plaza())
for name, img in buildings.all_buildings():
    add(name, img)
add("ShoreGull", [transit.shore_gull(i) for i in (0, 0, 1, 0, 2)], "frames")
add("ForgeYard", buildings.forge_yard())
for name, img in doors.all_doors():
    add(name, img)
add("Shuttle", transit.shuttle())
add("ShuttleShelter", transit.shelter())
add("ShuttleStop", transit.stop_post())
for name, frames in pets.all_pets():
    add(name, frames, "frames")

# ---------------------------------------------------------------- Farming sheet (Phase 4+)
_sheet = "Farming"
for name, img in farming.all_farming():
    add(name, img)
for name, img in farm_tools.objects():
    add(name, img)
for name, img in farm_tools.icons():
    add("Item_" + name, farm_tools.add_drops(item_icons._finish(img)))
for name, img in item_icons.tool_tiers():
    add(name, img)
# Phase 7: trees as they grow, stumps, tappers, fruit-tree canopies,
# artifact spots and berry bushes.
for name, imgs, kind in trees.all_trees():
    add(name, imgs, kind)
for kind, tiers in (("Pan", 4),):
    for tier in range(1, tiers + 1):
        add(f"Item_{'Pan' if tier == 1 else item_icons.tool_art.TIER_NAMES[tier] + 'Pan'}", item_icons._finish(item_icons.tool_art.tool_icon(kind, tier)))
add("Item_MilkPail", item_icons._finish(item_icons.tool_art.tool_icon("MilkPail")))
add("Item_Shears", item_icons._finish(item_icons.tool_art.tool_icon("Shears")))

add("Item_StarfallPan", item_icons._finish(item_icons.tool_art.tool_icon("Pan", 5)))
# Phase 9 mining explosives (replaces bombs in the design doc)
for _name in ("DynamiteStick", "DynamiteBundle", "BlastingCharge"):
    add("Item_" + _name, item_icons.tool_art.tool_icon(_name))

# Phase 8: fish, crab pot catches, trash, bait, tackle, crab pots, bobber.
for name, img in fish_art.all_fishing(ROOT):
    add(name, img)

# ---------------------------------------------------------------- Interiors sheet
# Phase 5: shop walls/floors/furniture, economy icons, and the 9-slice UI skins.
_sheet = "Interiors"
for name, img in interiors.all_interiors():
    add(name, img)
for name, img in economy.all_icons():
    add(name, item_icons._finish(img))
for name, img in ui_frames.all_frames():
    add(name, img)

# ---------------------------------------------------------------- Characters sheet
# Layered player parts; "walk" = rectOffset is the standing frame, frames
# are the walk cycle (stepA, pass, stepB, pass).
_sheet = "Characters"
for name, imgs in characters.all_layers():
    add(name, imgs, "walk")


def pack(sheet_name):
    """Shelf packer for one sheet; identical images share one slot."""
    placed = []  # (name, kind, [(x, y, img)], w, h)
    x = y = shelf_h = 0
    seen = {}
    for name, imgs, kind, sheet in entries:
        if sheet != sheet_name:
            continue
        offs = []
        for img in imgs:
            key = id(img)
            if key in seen:
                offs.append(seen[key])
                continue
            if x + img.w > SHEET_W:
                x, y, shelf_h = 0, y + shelf_h + 1, 0
            offs.append((x, y, img))
            seen[key] = (x, y, img)
            x += img.w + 1
            shelf_h = max(shelf_h, img.h)
        placed.append((name, kind, offs, imgs[0].w, imgs[0].h))
    height = y + shelf_h
    h = 1
    while h < height:
        h *= 2
    assert h <= 1024, f"{sheet_name} sheet is {h}px tall; Roblox images max out at 1024"
    img_out = Img(SHEET_W, h)
    for _, _, offs, _, _ in placed:
        for ox, oy, img in offs:
            img_out.paste(img, ox, oy)
    return img_out, placed


def luau(sheets):
    v = lambda o: f"Vector2.new({o[0]}, {o[1]})"  # noqa: E731
    lines = [
        "--!strict",
        "-- GENERATED by tools/art/build.py. Do not edit by hand; edit the art",
        "-- scripts and rebuild. Each sprite names the sheet it lives on; sheet",
        "-- asset ids are in ArtAssets.",
        "",
        "return {",
        "\tsprites = {",
    ]
    for sheet_name, (_, placed) in sheets.items():
        for name, kind, offs, w, h in placed:
            parts = [f'sheet = "{sheet_name}"', f"rectSize = Vector2.new({w}, {h})", f"rectOffset = {v(offs[0])}"]
            if kind == "walk":
                walk = [offs[1], offs[2], offs[3], offs[2]]
                parts.append("frames = { " + ", ".join(v(o) for o in walk) + " }")
            elif kind in ("variants", "frames") and len(offs) > 1:
                parts.append(f"{kind} = {{ " + ", ".join(v(o) for o in offs) + " }")
            lines.append(f"\t\t{name} = {{ " + ", ".join(parts) + " },")
    lines.append("\t},\n}\n")
    return "\n".join(lines)


CUSTOM = os.path.join(ROOT, "assets", "custom")


def custom_name(name, i, count):
    """File name for frame i of a sprite: Name.png, or Name_1.png.. when it has several."""
    return f"{name}.png" if count == 1 else f"{name}_{i + 1}.png"


def apply_custom():
    """Swaps in hand-drawn PNGs from assets/custom/ (any subfolder). A file must
    match the generated sprite's size so it lines up in the game."""
    if not os.path.isdir(CUSTOM):
        return
    files = {}
    for folder, _, names in os.walk(CUSTOM):
        for f in names:
            if f.lower().endswith(".png"):
                files[f] = os.path.join(folder, f)
    used = set()
    for name, imgs, kind, sheet in entries:
        for i, img in enumerate(imgs):
            fname = custom_name(name, i, len(imgs))
            path = files.get(fname)
            if not path:
                continue
            used.add(fname)
            try:
                mine = load_png(path)
            except Exception as e:  # noqa: BLE001
                print(f"  SKIPPED {fname}: {e}")
                continue
            if (mine.w, mine.h) != (img.w, img.h):
                print(f"  SKIPPED {fname}: it is {mine.w}x{mine.h} but {name} must be {img.w}x{img.h}")
                continue
            imgs[i] = mine
            print(f"  custom art: {fname}")
    for f in sorted(set(files) - used):
        print(f"  WARNING {f}: no sprite has that name (check spelling; see assets/export/)")


def export_all():
    """Writes every sprite (after custom overrides) to assets/export/<sheet>/."""
    out = os.path.join(ROOT, "assets", "export")
    for name, imgs, kind, sheet in entries:
        os.makedirs(os.path.join(out, sheet), exist_ok=True)
        for i, img in enumerate(imgs):
            img.save(os.path.join(out, sheet, custom_name(name, i, len(imgs))))
    print(f"exported sprites to {out}")


if __name__ == "__main__":
    os.makedirs(os.path.join(ROOT, "assets"), exist_ok=True)
    apply_custom()
    from finish import finish
    finished = set()
    for name, frames, _, sheet in entries:
        for image in frames:
            if id(image) not in finished:
                finish(image, name, sheet)
                finished.add(id(image))
    if "--export" in sys.argv:
        export_all()
    sheets = {name: pack(name) for name in ("Main", "Buildings", "Characters", "Farming", "Interiors")}
    for name, (img, placed) in sheets.items():
        img.save(os.path.join(ROOT, "assets", f"sheet_{name}.png"))
        import base64
        from compression import zstd
        pixels = bytes(c for row in img.px for p in row for c in (p or (0,0,0,0)))
        encoded = base64.b64encode(zstd.compress(pixels,level=12)).decode("ascii")
        folder = os.path.join(ROOT,"src","shared","AtlasPixels")
        os.makedirs(folder,exist_ok=True)
        with open(os.path.join(folder,name+".luau"),"w",encoding="ascii") as pixels_file:
            pixels_file.write(f"-- Generated by tools/art/build.py\nreturn {{w={img.w},h={img.h},data=[=[{encoded}]=]}}\n")
        print(f"{name}: {img.w}x{img.h}, {len(placed)} sprites")
    with open(os.path.join(ROOT, "src", "shared", "SpriteArt.luau"), "w", encoding="utf8") as f:
        f.write(luau(sheets))
