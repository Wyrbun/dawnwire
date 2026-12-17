# Dawnwire — Dungeon Layout & Traversal Standard

Established during the Eremerth Stone Forest architectural overhaul (inspired by *Wild Arms 1 & 2*, *Tales of Symphonia*, *Legend of Legaia*, *Valkyrie Profile 1 & 2*, and Dawnwire's own Coal Mines).

## 1. Path-First Layout & Dead-Space Lock-Down
- **Sketch the pathing rhythm first:** Design each room around deliberate S-curves, figure-eights, loops, or vertical ascents rather than open rectangular arenas.
- **Lock down everything outside the path:** Any space outside the main route—unless it holds a chest, puzzle switch, shortcut, or secret (such as the enterable NW culvert hole in Room 3)—must be sealed off with collapsed building facades, rubble berms (`_rubble_lockdown()`), deep water, or sheer drop-offs.
- **Reward curiosity reliably:** If a player can walk into a side pocket, something should be there. Locking down dead corners also keeps the Surveyor's Slate mini-map readable and prevents skirting wide around enemy patrols.

## 2. Walkable Architecture Over Box Platforms
- **Enterable ruined interiors:** Use `_cutaway_wall()` (PS1 Bayer-dither fade) and `"canopy"` overhead dissolving so players walk *through* lobbies, gutted apartments, transit buses, and culverts instead of walking around decorative solid boxes.
- **Sloped traversal & convex colliders:** Connect elevations with walkable ramps, tilted slabs, fallen pipes, and flanged steel girders built on convex `StaticBody3D` + `BoxShape3D` colliders (backed by `FieldWalker.MAX_STEP_UP = 0.28 m` for snag-free seams and `FieldFightDirector._sync_battle_elevation()` + terrain-conforming `AttackRange` meshes in combat).
- **Honest visual telegraphs:** Never place fake dark doorway rectangles unless they are clearly barred or collapsed; open holes should be enterable.

## 3. Room-Scale Puzzles & Environmental Storytelling
- Favor multi-step tool interactions (e.g., *Pull* debris -> *Zip* across basin -> *Pull* baffle counterweight -> *Marble Bag* switch) and quiet interior props over isolated "one ladder, one switch" rooms.

## 4. Town Inns & Save Stations Rule
- **Every Inn is a Save Station:** Whenever a place is designated as an Inn (whether an innkeeper NPC like Pell or Oona, or a counter/guestbook node), register it via `InnRestScene.register_inn(node)` (which sets both `"inn"` and `"save_terminal"` metadata). `FieldMenu` and `FieldMinimap` also treat any node with `"inn"` metadata as a valid Save Station via `InnRestScene.is_save_station(node)`.
- **Free Rest + Camp Talks:** All Inns are free to stay (`INN_PRICE := 0`), offer `"Sign the book (save)"`, restore HP/pouch, and call `await f.try_play_camp_talk()` right after the rest fade-out.
