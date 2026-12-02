# Hollowmere

Original 2D pixel-art farming & life-sim for Roblox. The full design document
lives in `src/serverstorage/DesignDoc.luau` (synced to `ServerStorage.DesignDoc`).

## Layout

| Folder | Roblox location |
| --- | --- |
| `src/shared` | `ReplicatedStorage` (Config, Sprites, Sounds, Tiles, Remotes, Maps, Util) |
| `src/server` | `ServerScriptService` (Main + Services) |
| `src/client` | `StarterPlayer.StarterPlayerScripts` (Main, Engine, UI) |
| `src/serverstorage` | `ServerStorage` (DesignDoc) |

File suffixes: `.server.luau` = Script, `.client.luau` = LocalScript, plain `.luau` = ModuleScript.

## Pushing code into Studio

With the place open in Studio (and the Studio MCP server enabled):

```
node tools/studio-sync.mjs <studioId>                 # everything
node tools/studio-sync.mjs <studioId> src/shared/Config.luau
```

`default.project.json` matches the same layout, so `rojo serve` also works if you prefer Rojo.

## Build status

- **Phase 1 – Engine**: done (renderer, maps, layers, camera, movement, collision, warps, placeholder art, PC/mobile/gamepad input, debug panel).
- **Phase 2 – Time & day cycle**: done (clock, calendar, weather + effects, lighting, energy/health/money, sleep, pass-out, overnight pipeline, HUD, TV forecast).
