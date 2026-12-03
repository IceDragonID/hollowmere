# Custom art

Any PNG you put in this folder replaces the game's generated sprite with the
same name, every time the art is rebuilt. Your files are never overwritten.

## How to change a sprite

1. Find the sprite in `assets/export/` (run `python tools/art/build.py --export`
   if that folder is missing). Files are grouped by sheet: Main, Buildings,
   Characters, Farming, Interiors.
2. Copy the file into this folder (subfolders are fine) and edit it in any
   pixel-art editor: Aseprite, Piskel, LibreSprite, etc.
3. Ask Claude to rebuild and upload the art, or run `python tools/art/build.py`
   yourself and then upload the changed sheet.

## Rules

- **Keep the exact file name.** `Item_Strawberry.png` replaces the strawberry
  icon. A misspelled name is ignored with a warning.
- **Keep the exact size.** Items and tiles are 16x16, characters and tall
  objects are 16x32, and so on. A file with a different size is skipped,
  because it wouldn't line up in the game.
- **Animated or multi-part sprites** are numbered: `Name_1.png`, `Name_2.png`...
  (for example, a walk cycle). Replace any of them individually.
- **Transparent background.** Fully transparent pixels stay empty in the game.
- Save as a normal PNG: 8-bit RGBA or indexed color, not interlaced.
- No anti-aliasing or blur. Draw hard pixel edges to match the rest of the art.

## Prefixes

| Prefix | What it is |
|---|---|
| `Item_` | inventory icons |
| `Obj_` | objects placed in the world |
| `Int_` | shop furniture and props |
| `Char_` | player body, hair and clothes layers |
| `Wall_`, `Floor_` | interior tiles |
| `UI_` | hotbar, slot, panel and button skins |
| `Cat_` | sales-summary category icons |
