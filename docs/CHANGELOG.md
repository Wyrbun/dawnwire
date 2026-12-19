# Development history

How the battle system evolved, including ideas that were tried and changed.
Newest first. Detailed current rules live in `battle-design.md`.
Player-facing notes per public build are in `RELEASES.md`.


## Tahba rim-hang `CutsceneUI.say()` crash fix & empty `Arena` edge surface guard (18 Dec)

- **`scripts/field/field_fight_director.gd` (`_tahba_say`):** called `CutsceneUI.say(line, voice_id, speaker)` and awaited `line_done` (instead of nonexistent `show_line` / `advanced`), fixing the crash when Wyr is ringed out for the first time.
- **`scripts/battle/arena.gd` (`_rebuild_floor`):** skipped empty vertex arrays when adding floor/edge surfaces to `ArrayMesh`, eliminating the `Condition "array_len == 0"` error on arenas where all sides or the entire rim are lethal.


## High Overlook Plaza sky-high square rooftop redesign, Estar rescue cutscene & rooftop Crawler cleanup (18 Dec)

- **`scripts/field/forest_decor.gd` (`_play_tahba_aftermath`):** removed the leftover `TransportService.spawn_stop(self, _eremerth_stop_cfg())` call so the Frontier Crawler only spawns on the ground-level Northern Border Road (`forest_border_gate.tscn`), and updated the unlock announcement to reference the Northern Border Road stop below.
- **`scenes/field/rooms/forest_overlook.tscn` & `scripts/field/forest_decor.gd` (`_build_overlook`):** removed the giant `34 × 38 m` `Floor` slab and rebuilt High Overlook Plaza as a sky-high `16 × 16 m` square rooftop deck (`Y = 1.6`, centered at `(0, 1.6, -1.0)`) over a multi-layer canyon mist bank (`Y = -6..-12`), with weathered hazard-striped edges, central Architect compass inlay, narrow South/North approach bridges, and an east-side steel service staircase / maintenance hatch descending to the under-deck catwalk.
- **`scripts/field/field_fight_director.gd` (`_tahba_setup`, `check_ring_out`, `_tahba_ring_out_win`, `_wyr_ring_out_rescue`, `_ensure_estar_bay`, `_tick_tahba`, `_on_tahba_circuit_solved`):**
  - Switched Tahba's duel to the `16 × 16 m` square lethal perimeter (`Arena.Shape.RECTANGLE`, all 4 edges lethal, `hide_floor = true`, crimson `PlatformArenaBorder`).
  - Added battle HUD hide/restore (`_set_battle_hud_visible`), a one-time intro cutscene on Wyr's first rim-hang (Estar on the south bridge spots the east service way, calls out, runs down, fades to an open-air under-deck catwalk at `Y = -24` with **no ceiling slab**, glowing Architect Lift Consoles, and Wyr visibly hanging on the Winch-Hook cable outside the open railing, followed by Estar's in-world guidance and `"ESTAR: Activate an Architect Lift Console!"` / `"J: Activate"` prompt). Subsequent rim-hangs fade straight to Estar on the catwalk.


## Northern Border Road descent room & ground-level Frontier Crawler stop (18 Dec)

- **`scenes/field/rooms/forest_border_gate.tscn` & `scripts/field/forest_decor.gd` (`_build_border_gate`):** added a new enemy-free transition room (*Northern Border Road*) connecting High Overlook Plaza down from an elevated `Y = 4.0` rooftop landing via a wide concrete overpass ramp to the ground-level border highway (`Y = 0.0`), with a Cairnwell signpost and the Eremerth Frontier Crawler fast-travel stop parked naturally on the ground-level west apron.
- **`scenes/field/rooms/forest_overlook.tscn`, `scripts/field/transport_service.gd`, `scripts/field/field_state.gd`, `tests/_forest_phase4.gd`:** removed the rooftop Crawler stop from High Overlook Plaza, added a north walkway and `Door_border_gate` -> `forest_border_gate.tscn`, updated `"eremerth"` in `TransportService` (`Eremerth Border Road`) and Tahba's aftermath line, mapped `forest_border_gate` to `northern_forest_upper`, and expanded `tests/_forest_phase4.gd` to verify both rooms and links.


## Fifth check: the Tool Ring no longer ends chases, Atropos's voice moods & a `tr` shadow (18 Dec)

- **Check (Claude):** reviewed everything Gemini changed on 18 Dec after the fourth check: commits `ea1503d`, `c057431` and `51dfe0a`, plus the uncommitted work (Tahba's duel and the Overlook, the Skyway escape zones, `Arena.hide_floor` and `safe_spans`, the z-fight audit, Atropos's voice, the title backdrop). Clean import; no new warnings on the changed lines once the `tr` fix below is in. With the fixes below, all 160 tests pass.
- **`scripts/field/field_scene.gd` (`_set_frozen`):** enemies freeze (`FieldEnemy.set_scene_frozen()`) only while `in_scene` (cutscenes, talks, Save Terminal menus). The Tool Ring and the Winch-Hook's zips and rushes also call `_set_frozen(true)`, so opening the ring mid-chase made the chasing enemy unaware and gave it 1 s of calm.
- **`tests/_enemy_scene_freeze.gd` (new):** the Tool Ring leaves a chase going; a scene freezes an enemy and ends its chase; after the scene it moves again with the 1 s calm grace; an enemy claimed by a staged scene (`calm_left >= 100`) is left alone.
- **`audio/sfx/voice_atropos.wav.import`:** `compress/mode=0` (16-bit PCM) instead of QOA, which `Voice._sample_blip()` can't reshape, so Atropos's `{shout}` and `{fear}` lines now get their shaped copies. **`tests/_dialogue_fx.gd`** checks the import and both copies.
- **`scripts/dev/dev_note_overlay.gd`:** renamed the `tr` local (`bake_annotations()`) and parameter (`_raster_rect_outline()`) to `top_r`: they shadowed `Object.tr()`, a warning the project treats as an error.
- **`_monk_moves` is flaky:** its roundhouse kick checks fail now and then under CPU load, before today's changes too (3 of 15 runs on the fourth-check copy, 5 of 15 on today's). Added to the known flaky tests in `AGENTS.md`, `docs/HANDOFF.md`, `tools/run_tests.ps1` and the `verify-dawnwire` skill.
- **`AGENTS.md`:** records the enemy freeze scope, the PCM rule for sample voices, and `tr` among the names not to shadow. **`docs/HANDOFF.md`:** status for this check.


## Z-fighting safeguards: persistent `Arena.hide_floor` & headless room audit (`_zfight_audit.gd`) (18 Dec)

- **`scripts/battle/arena.gd` & `scripts/field/field_fight_director.gd`:** added persistent `Arena.hide_floor` (respected inside `Arena._rebuild_floor()`), so field fights setting `arena.hide_floor = true` can never resurrect a coplanar procedural floor mesh at `Y = 0.0` when `shape`, `size`, `lethal_sides`, or `lethal_rim` changes.
- **`tests/_zfight_audit.gd`:** added a headless z-fighting audit test verifying `Arena.hide_floor` persistence and scanning all 45 rooms in `scenes/field/rooms/*.tscn` for coplanar contrasting horizontal surfaces.
- **`scripts/field/forest_decor.gd` (`_build_balconies`):** fixed a coplanar z-fight caught immediately by `_zfight_audit.gd` (raised the north underpass flooded storm-drain pool and grates `6 mm` above the `Y = 0.026` concrete highway).
- **`AGENTS.md`:** documented `Arena.hide_floor = true`, the `>= 6 mm` overlay stacking rule, and `tests/_zfight_audit.gd`.


## Tahba duel arena floor z-fighting fix (18 Dec)

- **`scripts/field/field_fight_director.gd` (`_tahba_setup`):** re-hid `battle.arena.get_floor_mesh()` after modifying `battle.arena.shape` / `size` / `lethal_rim` (which triggers `Arena._rebuild_floor()` and recreates a visible circular floor mesh at `Y = 0.0`), eliminating the massive radial z-fighting against the High Overlook concrete cap.


## High Overlook devnote fixes: inlay z-fighting & circular stage collider (18 Dec)

- **`scripts/field/forest_decor.gd` (`_build_overlook`):** lowered the circular concrete cap top flush to `Y = 1.60` and stacked the hazard rim segments and central Architect compass-seal inlay layers cleanly (`6 mm` steps from `1.606` to `1.624`) to eliminate z-fighting; added a solid `CSGCylinder3D` collider (`radius = 8.6`, `height = 1.6`) so the rooftop stage is physically solid.
- **`scripts/field/field_fight_director.gd` (`_process`):** skipped `_sync_battle_elevation()` on `tahba_duel` (flat circular rooftop stage at battle `Y = 0.0`) so fighters can never sink through the stage to `Y = -1.6`.


## Atropos sample-backed voice blip & Stage Director preview (18 Dec)

- **`audio/sfx/voice_atropos.wav` & `audio/CREDITS.md`:** converted `audio_picks/Gravando.m4a` (Thiago, original recording) to a 75 ms mono 16-bit 44.1 kHz PCM WAV tightly trimmed around the vocal transient, peak-normalized to -3 dBFS with 3 ms fade-in / 8 ms fade-out.
- **`scripts/cutscene/voice.gd`:** added `SAMPLE_VOICES` support alongside procedural `VOICES` and registered `"atropos"` (`res://audio/sfx/voice_atropos.wav`, ±5% pitch jitter, `-7.0 dB`), with `_sample_blip()` shaping punchier `{shout}` and slower/wavering `{fear}` variants cleanly.
- **`scripts/field/debug_arena_decor.gd`:** added an `"Atropos Voice ({c:amber} sample blip + shout/fear)"` preview option to the Stage Director's Dialogue FX menu.


## Eremerth Stone Forest devnotes: Crawler avenue breakup, service grate, Skyway escape zones & Overlook/Tahba redesign (18 Dec)

- **`scripts/field/forest_decor.gd` (`_build_trailhead`, `_build_balconies`):**
  - When `won_forest_tahba` is set (Frontier Crawler route open), visibly breached the right-hand collapsed facade under the steel footbridge in `forest_trailhead` (leaving the upper bridge intact) and smashed/pushed aside the road crossbar in `forest_balconies`.
  - Replaced the flat black drop-hole square on `forest_trailhead`'s west balcony with an open broken steel service grate (iron frame + bent snapped bars).
  - Added a flooded storm-drain runoff pool, sunken grates, and steep fractured concrete washout slabs beneath `forest_balconies`'s north underpass with a Wyr/Aurora inspect line explaining why only the tracked Crawler can pass through.
- **`scripts/battle/arena.gd`, `scripts/field/field_scene.gd`, `scripts/field/field_fight_director.gd`, `scripts/field/forest_decor.gd`:**
  - Added `Arena.safe_spans` so Battle Escape Zones along lethal deck edges are non-lethal (clamped like safe walls instead of triggering ring-out death) and segmented `PlatformArenaBorder` so the red lethal border breaks cleanly at every blue escape zone.
  - Added `ForestDecor.extra_battle_exits()` for `forest_skyway` when `forest_skyway_bridge_open` is true, placing blue Battle Escape Zones at both ends of the lowered drawbridge (North Deck south edge & South Deck north edge) alongside each deck's map door (`Door_overlook` / `Door_balconies`).
- **`scripts/field/forest_decor.gd` (`_build_overlook`) & `scripts/field/field_fight_director.gd` (`_tahba_setup`, `_tick_tahba`, `_tahba_ring_out_win`):**
  - Redesigned High Overlook Plaza as a weathered rooftop observation pad / helipad with amber/rust hazard rim markings, central Architect compass inlay, low broken parapet stubs, and a real SE steel service staircase connecting down to Estar's under-deck Architect Lift bay.
  - Added a once-per-duel forced rim shove in `_tick_tahba()` after Tahba lands 2 hits on Wyr (if no rim rescue has happened yet) so players experience the Winch-Hook hang & Estar rescue sequence.
  - Upgraded `_tahba_ring_out_win()` so Wyr rushes to the brink and holds Tahba suspended with the Winch-Hook cable while Estar runs down to the under-deck bay and slides a glowing Architect lift platform underneath him.


## Tahba rooftop duel instant Ring-Out fix & pronoun fix (18 Dec)

- **`scripts/field/field_fight_director.gd` (`_tahba_setup`):** aligned `fight.circular = true`, `fight.circle_center = Vector3(0.0, 1.6, -1.0)`, and `room.position = -stage_center` directly onto the physical circular rooftop stage (`8.6 m` radius), and placed Wyr at `(0, 0, 3.2)` and Tahba at `(0, 0, -3.2)` inside the `8.4 m` ring so Tahba no longer spawns at `Z = -9.75` and triggers an instant frame-1 Ring-Out.
- **`scripts/field/forest_decor.gd` (`_play_tahba_intro_and_duel`):** fixed a pronoun slip in Tahba's intro line (`"what kind of man"` -> `"what kind of Guard"` for Wyr's they/them pronouns).


## Devnote fixes: title backdrop elevation & solid Skyway girder/switch (18 Dec)

- **`scripts/ui/title_backdrop.gd` (`_load_saved_room`):** read the saved entry's Y elevation (`base_y`, falling back to the room's first entry) and offset both `_height` and `_focus.y` by `base_y` so elevated rooms such as `forest_skyway.tscn` (`Y = 5.4`) orbit cleanly above the deck instead of below it.
- **`scripts/field/forest_decor.gd` (`_build_skyway`):** added solid `StaticBody3D` colliders (in the `pit_curb` group so marbles and Winch-Hook line-of-sight rays still pass cleanly) to `_sky_girder` (rotating with the beam) and `SkywayMarbleLatch` so Wyr cannot walk through either.


## Archive processed devnotes to `.devnotes/processed/` (18 Dec)

- **`AGENTS.md`:** updated section 6 ("Processing `.devnotes/`") so processed `<timestamp>.json` and `<timestamp>.png` pairs are moved into `.devnotes/processed/` after setting `"processed": true` and `"fix_summary"`, keeping `.devnotes/` as a clean inbox of open notes.


## Devnote fixes: Skyway switch visibility, Inn vs. Terminal Camp Talks split & enemy freeze during scenes (18 Dec)

- **`scripts/field/forest_decor.gd` (`_build_skyway`):** shortened `_sky_girder`'s north tip to `Z = -7.0` so it no longer hides the latch underneath, and rebuilt `SkywayMarbleLatch` at `(-4.2, 5.4, -7.45)` as a raised upright steel housing with a larger glowing teal/gold bullseye pad and tall beacon lamp clearly visible from the default `pitch = 43, yaw = 0` camera.
- **`scripts/field/camp_talks.gd`, `scripts/field/field_scene.gd`, `tests/_camp_talks.gd`:** added a `"venue"` field (`"inn"`, `"terminal"`, or `"any"`) to every `CampTalks.SCENES` entry—keeping night/sleep talks (`hallingbough_night`, `cairnwell_night`, `tahba_cold_night`, `pre_geldast_oath`) strictly `"inn"`-only—and updated Save Terminals to query `CampTalks.next_ready("terminal")` so Inn scenes never bleed into Save Terminals.
- **`scripts/field/field_enemy.gd` & `scripts/field/field_scene.gd`:** added `FieldEnemy.set_scene_frozen(on)` wired into `FieldScene._set_frozen(on)` (skipping enemies explicitly claimed by staged cutscenes via `calm_left >= 100.0`) so active enemies freeze, reset suspicion/alerts, and hide their vision cones during cutscenes and Save Terminal menus, with a `1.0 s` calm grace window upon resuming.


## Skyway drawbridge floor collider fix (18 Dec)

- **`scripts/field/forest_decor.gd` (`_build_skyway`, `_lower_skyway_bridge`):** instantiated `_sky_bridge_solid` (`Vector3(6.4, 0.36, 12.6)` at `Vector3(1.0, DECK_Y - 0.18, 0.0)`, top flush at `Y = 5.4`) and enabled `use_collision = true` in `_lower_skyway_bridge()`, fixing falling straight through the lowered drawbridge.


## Skyway marble rail & `pit_curb` marble pass-through fix (18 Dec)

- **`scripts/field/field_tools.gd`:** added `_marble_exclude()` (party walkers + `pit_curb` `CollisionObject3D`s) and used it in both marble `_process()` and `aim_path()` so invisible chasm curbs never bounce marbles or deflect their dotted aim line.
- **`scripts/field/forest_decor.gd` (`_build_skyway`):** extended `_sky_girder` 1.2 m south onto the South Highway Deck (`Z = +7.2`) and added `SkywayGirderFunnel` (`marble_groove` + `marble_target` with `bank_node = SkywayMarbleLatch`) at `(-4.2, DECK_Y + 0.04, 7.0)` so aiming snaps cleanly into the girder mouth, previews the full rail path across the chasm, and smoothly carries the marble into the latch to drop the drawbridge.


## Skyway Girder Crossing devnote fixes: floating Winch-Hook anchor & deck-edge wedge trap (18 Dec)

- **`scripts/field/forest_decor.gd` (`_build_skyway`, `_lower_skyway_bridge`):**
  - Bolted the Skyway girder pull `WinchAnchor` directly onto `_sky_girder` (reparented at local `(0.0, 0.80, -2.0)`, flush with the I-beam top `0.36` minus the `0.44` pedestal offset) so it no longer floats midair over the chasm and rotates cleanly with the girder.
  - Replaced the recessed `_sky_gap_blocker` (`Z = -5.3..+5.3`, which left a `0.7 m` trap gap along `Z = 5.3..6.0` where Wyr could slide down to `Y = 5.07` and get stuck) with flush `Z = +/-6.0` `_pit_curb()` barriers (`_sky_gap_blocker` typed `StaticBody3D`, disabled via `collision_layer = 0` when the drawbridge lowers), plus permanent side/chasm `_pit_curb()` guards along the outer highway deck edges and upper gantries.


## Dev-only in-game F1 bug/note overlay with screenshot annotations (18 Dec)

- **`scripts/dev/dev_note_overlay.gd` & `project.godot`:** added the `DevNotes` autoload (`class_name DevNoteOverlay`), strictly guarded with `OS.is_debug_build()` so it is never active in exported player builds. Pressing **F1** captures the clean viewport before showing UI, downscales to `<= 960 px` wide, pauses gameplay and blocks all underlying inputs, and opens an interactive preview with bright-red **Box** (default), **Arrow**, **Freehand**, **Undo** (right-click / `Ctrl+Z`), and **Clear** annotation tools plus a note field (`Ctrl+Enter` to send, `Esc` to cancel). On Send, bakes annotations directly onto the PNG and writes matching `<timestamp>.png` + `<timestamp>.json` (with note, `processed: false`, `has_annotations`, `git_commit`, `scene_path`, `in_scene`/`in_battle`, `FieldScene` room/position/camera/tool/party state, and active `BattleArena` state) into `res://.devnotes/`.
- **`.gitignore`:** ignored `.devnotes/`.
- **`AGENTS.md`:** added section 6 describing the `"process devnotes"` batch workflow.
- **`tests/_dev_notes.gd`:** added headless unit tests covering downscaling, Box/Arrow/Freehand annotation rasterization, JSON payload capture, and save/cleanup.


## Antigravity workflow tools, skills & 6 pre-existing test failures cleared (18 Dec)

- **`tools/run_tests.ps1`:** added a Windows PowerShell test runner that auto-resolves Godot (`godot` on `PATH`, `$env:GODOT_BIN`, or `D:\Godot\Godot_v4.7.2-stable_win64_console.exe`), runs `--headless --import` first, skips recorders (`_shot*`, `_gif*`, `_cam.gd`, `*sim`), and supports `-Tests`, `-Match`, `-Suite prologue|all`, `-ImportOnly`, `-SkipImport`, and `-RetryFlaky`.
- **`.agents/skills/`:** added two project-scoped Antigravity skills—`verify-dawnwire` (import + test verification workflow) and `review-diff` (fresh-eyes review + direct fix + logging checklist).
- **Cleared all 6 pre-existing test failures (now 0 known failures):**
  - **`scripts/battle/enemy_figure.gd` (`_forest_phase1`):** set `c.set_meta("figure_style", "biped")` on `"tahba_monk"` before returning early from `Figure.build(c)`.
  - **`scenes/field/rooms/fields_bandit_camp.tscn` (`_patrols`):** shifted `CampArcanist`'s patrol line slightly south (`(7.5, 0, -3.0)` to `(-2.0, 0, -3.0)`) so it no longer clips the courtyard Scrap-Bell collider at `(6.4, 0, -4.6)`.
  - **`tests/_party_stats.gd`:** updated the Haywire Automaton HP check from `200` to `260` to match the Prologue balance pass.
  - **`tests/_mousekeys.gd`:** updated `Settings.option_rows()` counts and `Debug:` index (`14`/`13` with Renderer, `13`/`12` without) to account for the two minimap option rows (`map_orient`, `map_corner`).
  - **`tests/_arts.gd` & `tests/_archer_arts.gd`:** updated Double Slash and Triple Shot expected damage to apply `g.mitigate(..., false)` now that Boss Rush enemies carry `defence`, and equalized `g2.defence` during the Piercing Arrow 75% falloff check.
- **`AGENTS.md` & `docs/HANDOFF.md`:** documented `tools/run_tests.ps1` and `.agents/skills/`, and cleared the old pre-existing failures list.


## Claude now fixes what it finds; HANDOFF updated (18 Dec)

- **`AGENTS.md`:** under Multi-AI roles, Claude now fixes errors it identifies itself, then records them in `docs/HANDOFF.md` (or `AGENTS.md` for rule changes) and logs them here.
- **`docs/HANDOFF.md`:** replaced "Next for Gemini: Claude's fourth check" with a resolved status: both fourth-check items fixed by Gemini and verified by Claude (clean import; `_cutscene_gestures`, `_face`, `_hands`, `_mage2`, `_weapon_models`, `_cutscene_limbs` all `FAILS: 0`), plus Claude's doc comment fix and the new workflow.


## `figure_anim.gd` doc comment fix (18 Dec)

- **`scripts/battle/figure_anim.gd`:** moved the `## Sets up the animator on a fighter whose figure was built.` doc comment back above `attach()`; it had ended up above the new `refresh_joints()` when that function was extracted. Comment only, no behaviour change.


## Root project instructions file (`AGENTS.md`) (18 Dec)

- **`AGENTS.md`:** added a root project instructions file summarizing Dawnwire's workflow and rules—strict GDScript typing (warnings as errors), canonical character pronouns (Wyr = they/them, Estar = she), key technical invariants, git hygiene (never auto-committing), mandatory dated `docs/CHANGELOG.md` entries, and required `godot --path . --headless --import` plus relevant headless test verification before finishing.


## Fourth check fixes: `figure_anim.gd` strict bool type & `Npc.restyle()` `rest_pos` refresh (18 Dec)

- **`scripts/battle/figure_anim.gd`:** explicitly typed `var is_pos_key: bool = key == "step" or key == "shrug"` in `_smooth_pose()`, fixing the GDScript type-inference parse error, and extracted `FigureAnim.refresh_joints()` so `joints`, `rest`, `rest_pos`, and `body_rest` are always refreshed together.
- **`scripts/cutscene/npc.gd`:** updated `Npc.restyle()` to call `c.anim.refresh_joints()`, ensuring `anim.rest_pos` is rebuilt alongside `joints` and `rest` when restyling an existing figure.


## Fourth check of the 18 Dec fixes; HANDOFF updated (18 Dec)

- **Check (Claude):** `figure_anim.gd` line 1321 (`var is_pos_key := key == "step" or key == "shrug"`) doesn't compile ("Cannot infer the type"), so `combatant.gd`, `figure.gd`, the arenas and the title menu don't load and the game doesn't start. With that line typed as `bool` in Claude's own copy, all 157 tests ran and only the six older failures remain, with no new warnings on the changed lines. `_forest_phase2` passes, a held cutscene pose restores the arm hold it covered, and `_knockdown`'s turn-menu failure is gone: the unheld Cleric could reach her turn, which failed the old test in 7 of 30 runs and the new one in 0 of 30. `Npc.restyle()` doesn't refresh the new `anim.rest_pos`; harmless today, since every figure has the same shoulder and head spots.
- **`docs/HANDOFF.md`:** "Next for Gemini" lists the parse error and the `rest_pos` refresh. The known flaky tests now name `_knockdown`'s ragdoll landing check ("about where it was hit", once in 60 runs) instead of its turn-menu check.


## Third check fixes: `_forest_phase2`, held pose preservation & `_knockdown` (18 Dec)

- **`tests/_forest_phase2.gd`:** checked `get_node_or_null("Entries/from_forest")` directly instead of `FieldRoom.entry("from_forest")` (which falls back to the room's first entry when missing) for both `fields_threshold.tscn` and `hallingbough_village.tscn`.
- **Non-destructive held cutscene poses (`actor.gd`, `_cutscene_gestures.gd`):** `Actor.cross_arms()`, `Actor.hands_on_hips()`, `Actor.think()`, and `Actor.clear_pose()` now snapshot any pre-existing `ArmL`/`ArmR`/`ForearmL`/`ForearmR`/`Chest` entries in `anim.extra` before overriding them and restore them on clear (making `clear_pose()` a safe no-op when no `cutscene_pose` is active, so `hold_pole()` / `hold_arm()` / carry holds are never wiped).
- **`tests/_knockdown.gd`:** kept non-Knight allies (including the Cleric) held during steps 2–3 so the Cleric can no longer reach her turn and re-freeze the battle before the `"battle unfroze cleanly after turn ended"` check.


## Third check of the 18 Dec fixes; HANDOFF updated (18 Dec)

- **Check (Claude):** clean import, no new warnings on the changed lines, 157 tests. Escape drops in Rooms 1–8: none of the 84 checks lands in a void, a pit, inside a solid block or under a roof, and battle space and field space agree. `_platform_arenas` and `_cutscene_gestures` pass; every door and entry still resolves after Hallingbough's north exit was removed. Still open: `_forest_phase2.gd` checks `FieldRoom.entry("from_forest")`, which falls back to the room's first entry, so its Hallingbough checks can't fail or pass as meant.
- **`docs/HANDOFF.md`:** "Next for Gemini" lists the `_forest_phase2` fix, the held cutscene poses that wipe other arm holds in `anim.extra`, and `_knockdown`'s timing under load (also added to the known flaky tests).


## Claude review fixes: platform arenas, 7 test fixes, warnings & Camp Talk polish (18 Dec)

- **Platform battle arena fixes (`field_scene.gd`, `field_room.gd`, `field_fight_director.gd`, `_platform_arenas.gd`):**
  - Filtered enemies in raised platform fights (`FieldScene._start_fight()`) to keep only the touched enemy plus enemies inside `f.area.grow(1.0)` within `1.0 m` of `f.platform_y` (fixing Room 8 pulling Balcony Stalker B from another deck and Room 9 pulling enemies 25 m apart).
  - Added optional `floor_y` height filtering to `FieldRoom.battle_obstacles()` (both the `obstacle` group and `CSGBox3D` loops) and passed `f.platform_y` from `FieldScene._new_fight()` so ground-floor props under raised decks never become invisible walls on rooftops.
  - Added safe-drop raycasting (`FieldFightDirector.find_safe_platform_drop_in_space()`) to platform-escape drops in `_escape()`—checking the preferred direction first, then the other three cardinal sides for a real lower floor (`-0.6 <= room_y <= platform_y - 0.5`), and falling back to staying on the deck if no side has a safe floor.
  - Updated `FieldFightDirector._build_zones()` so lethal decks (`platform_lethal`) draw both the crimson danger perimeter and the room's door escape zones, matching the escape hint.
- **Shoulder-lift channel & Shrug / Cross Arms / Thinking pose rework (`figure_anim.gd`, `actor.gd`, `_cutscene_gestures.gd`):**
  - Added a `"shrug"` `Vector3` offset channel to `FigureAnim` (`rest_pos` recorded in `attach()`, applied to `ArmL`/`ArmR` positions with a subtle `-0.42x` `Head` dip in `_apply()`, and smoothly damped in `_smooth_pose()`).
  - Reworked `Actor.SHRUG`, `Actor.CROSS_ARMS` / `Actor.cross_arms()`, and `Actor.THINK` / `Actor.think()` using proper upper-arm Y-axis twist and forward chest clearance so forearms splay outward cleanly on shrug, stack horizontally in front of the torso on crossed arms, and place the right hand directly under the chin/muzzle on thinking.
- **Claude re-check fixes: solid-block escape drops & `_platform_arenas.gd` (`field_fight_director.gd`, `field_scene.gd`, `_platform_arenas.gd`):**
  - Updated `FieldFightDirector.find_safe_platform_drop_in_space()` to raycast down from `+6.0 m` above the deck (rejecting 3.8–4.4 m `_rubble_lockdown()` blocks from above) and added `FieldFightDirector.is_spot_inside_solid()` (testing `0.3`, `0.9`, and `1.5 m` above the landing floor against solid `CSGBox3D` colliders).
  - Extracted the enemy inclusion filter into `FieldScene.joins_fight()` so `_start_fight()` and `tests/_platform_arenas.gd` share the exact same check.
  - Updated `tests/_platform_arenas.gd` so Check 1 verifies `0` under-deck boxes leak onto Room 1 decks (allowing legitimate on-deck crates/relays), Check 2 calls `FieldScene.joins_fight()`, Check 3 verifies all accepted drops across Rooms 1–8 are clear of solid `CSGBox3D`s, and Check 4 verifies Room 9 lethal decks build both the crimson `PlatformArenaBorder` and door escape zones.
- **New cutscene gestures, held poses & Debug Sandbox Stage Director (`actor.gd`, `debug_arena_decor.gd`, `_debug_arena.gd`, `_cutscene_gestures.gd`):**
  - Added 10 new expressive one-shot cutscene gestures to `Actor` (`SHRUG`, `CROSS_ARMS`, `THINK`, `STARTLED`, `SHAKE_HEAD`, `WAVE`, `POINT`, `SIGH`, `HANDS_ON_HIPS`, `LAUGH`) plus `Actor.GESTURES` / `Actor.gesture_by_name()` and 3 persistent multi-line held poses (`Actor.cross_arms()`, `Actor.hands_on_hips()`, `Actor.think()`, `Actor.clear_pose()`).
  - Added a 6th station to the **Debug Combat Sandbox Room** — **Stage Director (Gestures & FX)** at South Center `(0, 0, 9.5)` — to live-preview any gesture, held pose, or full gesture showcase on Wyr, Party #2, or the NPC, and test every expressive dialogue box effect (`{em}`, `{shout}`, `{fear}`, `{c:...}` Pensé colors, `{cut}` crumble interrupts, and a combined cutscene/FX demo).
- **Removed duplicate Eremerth Stone Forest exit from Hallingbough Village (`hallingbough_village.tscn`, `hallingbough_decor.gd`, `_forest_phase2.gd`):**
  - Removed the leftover one-way `Door_forest`, `from_forest` entry, dirt trail, gateposts, lantern, and signpost behind Oona's Inn, sealed the north perimeter solid and rocky hillside outcrop, and updated `tests/_forest_phase2.gd`. Eremerth Stone Forest is now entered solely via Hallingbough Field's northern highway exit (`fields_threshold.tscn`).
- **Contained dialogue text shake tuning (`cutscene_ui.gd`):**
  - Tightened per-letter shake amplitudes and frequencies in `CutsceneUI._draw_word()` so expressive text stays crisp and readable: `{em}` (`1.3 -> 0.75 px`), `{shout}` (`2.8/3.0 -> 1.6/1.8 px`), and `{fear}` (`1.7/0.9 -> 1.05/0.55 px`).
- **Hallingbough late-night Camp Talk timing (`inn_rest_scene.gd`):**
  - Staged `hallingbough_night` directly inside `InnRestScene.play_hallingbough_recap()` (dimmed Inn room lantern, close-up on Wyr with left-bracer teal pulse, Aurora in the bottom bar, marked seen via `CampTalks.mark_seen()`) right before the sleep fade and Oona's `"Good morning, you two!"` line.
- **Warnings-as-errors & Winch-Hook / Camp Talk polish (`field_scene.gd`, `cutscene_ui.gd`, `field_tools.gd`, `docs/lines-to-review-camp-talks.md`):**
  - Kept Claude's `_term_menu_panel: CanvasLayer` declaration, renamed `ready` -> `next_talk` in `FieldScene._run_terminal_menu()`, and renamed `visible` -> `shown_count` in `CutsceneUI._draw_word()`.
  - Updated `FieldScene._camp_speaker_figure()` to return `null` for `"Aurora"` (keeping her in the bottom bar) and for speakers not currently in the party.
  - Aligned `play_camp_talk()`'s bracer light and `FieldTools._fire_winch()`'s cable origin to Wyr's left/bracer forearm using `flat_forward()`, framed private Camp Talks from Wyr's front (`fwd`), and guarded `is_instance_valid(node)` after Winch-Hook latch/pull/zip awaits.
- **Test suite alignment (`_tools.gd`, `_battle_ramp_and_ascent.gd`, `_forest_west_wing_redesign.gd`, `_forest_phase4.gd`, `_knockdown.gd`, `_equipment.gd`, `_path_effects.gd`, `_camp_talks.gd`, `_dialogue_fx.gd`, `_platform_arenas.gd`):**
  - Applied the 7 test fixes previously missed in the 16 Dec commit (`_tools` release-frame wait, `_battle_ramp_and_ascent` Room 8 real-piece checks, `_forest_west_wing_redesign` Room 4 colliders & Cistern shutter latch, `_forest_phase4` `geldast_audience` flag, `_knockdown` `_strike_targets_all(g, true)` + `Body` null guard, `_equipment` Prologue-only no-passives check, `_path_effects` `_turn_start_ap_now()`), added `FAILS: n` output to `_camp_talks.gd` and `_dialogue_fx.gd`, and added `tests/_platform_arenas.gd`.


## Build fix: Save Terminal menu panel type; review handoff (18 Dec)

- **`field_scene.gd` (`_term_menu_panel`):** the Save Terminal's Save / Talk / Leave menu keeps its `CanvasLayer` in `_term_menu_panel`, which was declared as a `Control`, so `field_scene.gd` failed to parse and took `field_room.gd`, `mine_decor.gd`, `mine2_decor.gd`, `title_backdrop.gd` and `title_menu.gd` down with it. It's declared as a `CanvasLayer` now. Clean import; every changed script and test passes `--check-only`.
- **`docs/HANDOFF.md`:** brought up to date (18 Dec: 1.2.0, the Stone Forest, Inns and Camp Talks, the new invariants, which `_cam*` files are tests, known failures) and given a "Next for Gemini" section with the review findings from 16–18 Dec.


## Free Inns, Camp Talks, Platform Battle Arenas & Dialogue FX (17–18 Dec)

- **Expressive Dialogue Box Effects (`cutscene_ui.gd`, `voice.gd`, `forest_decor.gd`, `castle_decor.gd`, `compound_decor.gd`, `mine2_decor.gd`, `inn_rest_scene.gd`, `camp_talks.gd`, `_dialogue_fx.gd`):**
  - Added inline markup to `CutsceneUI` (keeping plain `text` tag-free and `*highlight*` backwards-compatible): `{em}...{/em}` (subtle per-letter emphasis shake), `{shout}...{/shout}` (1.35x font scale, menacing shake, punchier louder blips), `{fear}...{/fear}` (cold trembling shiver, 0.62x typing speed, and 1.85x longer vibrato blips via `Voice.blip(voice, "fear")`), `{c:name|#hex}...{/c}` (Pensé / Old Mind color presets: `teal`/`aurora`, `amber`/`atropos`, `crimson`/`pandora`, `ice`/`oldmind`, `gold`, `soft`), and `{cut}` / `interrupt()` (visible letters crumble and tumble off the game window under gravity while the interrupting speaker's box pops in).
  - Applied initial high-impact passes across existing scenes (`forest_decor.gd` Tahba rooftop interrupt & Aurora memories, `castle_decor.gd` Isolde & disconnected Aurora, `compound_decor.gd` rescue & injured Wyr stand, `mine2_decor.gd` Gritt panic, `inn_rest_scene.gd` Estar & Aurora recap, and `camp_talks.gd`).
- **Hallingbough Inn Save Station Fix & Global "Every Inn Is a Save Station" Rule (`inn_rest_scene.gd`, `hallingbough_decor.gd`, `geldast_decor.gd`, `field_menu.gd`, `field_minimap.gd`, `field_scene.gd`, `DUNGEON-DESIGN-STANDARD.md`, `_hallingbough_shops_and_defend.gd`):**
  - Added `InnRestScene.register_inn(node)` (sets both `"inn"` and `"save_terminal"` metadata) and `InnRestScene.is_save_station(node)` (returns true for any `"save_terminal"` or `"inn"` node).
  - Registered Hallingbough's Innkeeper Oona (and Geldast's Pell) via `InnRestScene.register_inn()`, fixing Hallingbough Inn so it now enables `FieldMenu`'s `Save` row and appears as a Save Station on the Surveyor's Slate minimap.
  - Updated `FieldMenu`, `FieldMinimap`, and `FieldScene._talk_to()` (excluding `"inn"` nodes from the dungeon Save Terminal failsafe menu) and documented the rule in `docs/DUNGEON-DESIGN-STANDARD.md`.
- **Free Inns, Act 1 Camp Talks, Save Terminal Failsafe & Aurora Field Remarks (`camp_talks.gd`, `field_scene.gd`, `field_fight.gd`, `field_fight_director.gd`, `forest_decor.gd`, `geldast_decor.gd`, `hallingbough_decor.gd`, `_shops.gd`, `_camp_talks.gd`):**
  - Made all Inns free to stay (`INN_PRICE := 0` in Geldast's *The Sleeping Engine* and Hallingbough's *The Hearth & Grain Inn*, removed Marks checks/deductions, and updated `tests/_shops.gd`) and wired `await f.try_play_camp_talk()` right after each Inn's heal/rest fade-out.
  - Added data-driven `CampTalks` queue with all 9 ordered Act 1 scenes, one-scene-per-trigger draining, and `act2_aurora_lost` lockout.
  - Wired `FieldScene.play_camp_talk()` (`private_bracer`, `private_warm_bracer`, `group_camp`, nested-scene guard, `camera.release_shot()`), Save Terminal failsafe menu (`Save / Talk / Leave` with teal dot on `aurora_only` scenes, skipping `Combatant` innkeepers like Pell), and Aurora's 4 non-blocking `aurora_remark()` micro-moments (`inspect_dead_tech`, `parry_chain`, `harsh_room`, `post_screen_idle`).
- **Room 9 (Skyway Girder Crossing) high-altitude fog & lethal platform edges (`forest_decor.gd`):** added a 3-layer translucent mist bank below the `Y = 5.4` highway decks to sell the height, and flagged all Room 9 platforms with `lethal_edges = true` (crimson danger border, instant ring-out falls with no tutorial prompt).
- **Solid elevated platform floors in battle (`field_room.gd`, `field_fight_director.gd`):** offset `canopy_min_y` by the room's world `global_position.y` in `FieldRoom._canopy_in_the_way()` so elevated battle platforms (shifted to `Y = 0` in battle) stay completely solid instead of dithering see-through, and updated the escape hint for platform arenas (`"To escape, run against the platform edge to jump down."`).
- **Platform-shaped elevated battle arenas (`field_fight.gd`, `field_scene.gd`, `field_fight_director.gd`, `forest_decor.gd`):**
  - Elevated `_platform()` decks (`Y >= 1.5`, `>= 5x5 m`) now snap field battles to a rectangular arena matching the platform's footprint instead of an overhanging circle, and clamp attack telegraphs to the rooftop height so they never spill vertically down onto the street below.
  - Non-lethal elevated platforms draw a cyan-blue perimeter border where pushing against any edge escapes by jumping down to the lower floor (`"Escaping (jump down)..."`), while lethal/bottomless-pit platforms (`lethal_edges = true`) draw a distinct crimson-red danger border with lethal drop edges.

## Eremerth Stone Forest 10-room polish, Tahba duel & 3D Tool Ring (16 Dec)

- **Room 4 north Cistern door rework (`forest_decor.gd`, `_forest_west_wing_redesign.gd`):** replaced the sideways delivery truck blockade with a corrugated roll-up shutter bolted from the Cistern (north) side; arriving clockwise from Room 7 lets Wyr unlatch the lever inside the culvert (`Z < -15.4`) to open a clean one-way shortcut back into the Old Parking Lot.
- **Courtyard east door removal (`forest_courtyard.tscn`, `_forest_phase3.gd`):** removed the leftover non-Euclidean `Door_shaft` and `from_shaft` entry from Collapsed Courtyard's east balcony now that Counterweight Shaft connects east into Sub-Cellar Cistern.
- **Overlook Relay Winch-Hook self-occlusion fix (`field_tools.gd`, `forest_decor.gd`):** increased Winch-Hook LOS ray end-clearance (`0.30m -> 0.58m`) and capped `_overlook_relay`'s solid pedestal collider below the brass anchor ring (`Y = 1.24`) so Overlook Relays no longer block their own Winch-Hook lock-on.
- **Room 7 floating anchor fixes (`forest_decor.gd`):** reparented `plug_anchor` onto `_cistern_plug` so the brass anchor rides away with the debris plug instead of floating in front of the bars, and seated `baffle_anchor` flush against the switch chamber's west wall (`X = -4.05`).
- **Room 7 east return anchor reposition (`forest_decor.gd`):** moved the Central Island's east return zip anchor from `Z = -7.8` (where `zip_to` overlapped the barred switch chamber's east wall) south to `Z = -2.6` (`zip_to = (3.2, 0.0, -2.6)`), aligned directly across from the East Courtyard Shortcut Dock in the open plaza.
- **Room 6 east door collision fix (`forest_shaft.tscn`):** fixed `Door_cistern`'s `CollisionShape3D` parent path (was still referencing the old `Doors/Door_courtyard` name), so walking through the east arch transitions cleanly into Room 7 (Sub-Cellar Cistern) instead of hitting `BoundE`.
- **Winch-Hook 3D model & Room 6 sliding block animation (`field_tools.gd`, `forest_decor.gd`):**
  - Rebuilt the Tool Ring's Winch-Hook 3D model with a continuous steel core axle, side mounting frame rails, brass barrel sleeve, solid nose hub, and two-segment grappling prongs rooted into the hub so no pieces float disconnected.
  - Aligned Room 6's steel trough chute flush from the upper building lip into the counterweight cart rim (with raised side guide rails) and animated the concrete block sliding down the trough and crashing into the cart with an impact bounce.
- **Cistern zip softlock, Tool Ring responsiveness & Winch-Hook animation (`forest_decor.gd`, `field_tools.gd`, `field_scene.gd`):**
  - Fixed Room 7 (Sub-Cellar Cistern) Central Island west & east zip destinations (`-6.4 -> -3.4`, `+6.4 -> +3.4`) so zipping lands cleanly on the island instead of the chasm void.
  - Removed duplicate `Input.get_axis()` stepping from `FieldTools._tick_tool_ring()` (which was double-stepping with `_unhandled_input` on the same frame and snapping a 2-tool ring back to the starting tool) and guarded ring steps against key echo.
  - Smoothed and slowed Winch-Hook animations: bracer-aligned cable origin, `0.20s` shoot + `0.08s` latch beat, `0.48s` cubic zip with forward lean, `0.30s` brace-and-yank pull animation, and `0.22s` cable reel-in.
- **Unparryable ring marker & test fixes (`battle_arena.gd`, `_parryring.gd`, `_specials.gd`):**
  - Unparryable-but-defendable strikes now display a crimson-magenta target ring (`EnemySkill.UNPARRYABLE_COLOR`) matching their ground telegraph, keeping blue for class-level Defend-only (e.g., Cleric) and red for unavoidable/floored targets.
  - Cleared residual `knocked` state between back-to-back test strikes in `_parryring.gd` and `_specials.gd`'s `reset()` (fixing the false Parry failure on Living Armor's Combo hit 2).
- **Tahba arena & `_forest_phase3` fixes (`field_fight_director.gd`, `_forest_phase3.gd`):**
  - Kept `battle.arena.size` / `battle.arena.lethal_rim` in `FieldFightDirector._tahba_setup()` and updated `_forest_phase3.gd` for Room 6's climb zips + light counterweight cart. *(The remaining 7 test updates were applied in the 18 Dec review-fix pass above.)*
- **Hotfix — Room 4→5 deck seam & Room 6/7 Winch-Hook LOS (`forest_decor.gd`, `field_tools.gd`, `forest_junction.tscn`):** extended Room 4's West Upper Parking Deck flush to `X = -23.4` so you can no longer fall off before `Door_lift_room`, and moved bottomless-pit edge curbs onto a dedicated `_pit_curb()` helper excluded from Winch-Hook line-of-sight raycasts (plus added a return zip anchor on Room 6's South Entry Dock).
- **Orbiting 3D Tool Ring (`field_tools.gd`, `field_scene.gd`):**
  - Quick-tapping `Switch Tool` (`I`) cycles to the next tool on release; holding `Switch Tool` (`>= 0.18s`) freezes exploration and opens an orbiting 3D model ring around Wyr (`A`/`D` or stick/D-Pad rotates, releasing equips).
  - Added unobstructed line-of-sight and tighter vertical tolerance (`max_dy`) to `FieldTools.winch_target()` so Winch-Hook anchors and Overlook Relays cannot be sniped through floors or walls.
- **Procedural Moss Texture (`world_tex.gd`):**
  - Registered `"moss"` in `WorldTex.SURFACES` with an organic tufted moss/vine texture instead of falling back to green-tinted stone bricks.
- **Rooms 1–5 Polish & Minimap Split (`forest_decor.gd`, `field_state.gd`, `forest_junction.tscn`):**
  - **Room 1 (Trailhead):** Added collision to `_apartment_interior()` debris, restricted unbolting the utility bars to inside the room (`X < -7.85`), retracted the bars downward so they never poke through the 2nd-floor balcony, and tightened Relay #1 proximity.
  - **Room 2 (Collapsed Courtyard):** Split minimap charting between `EREMERTH 01` (Lower/West Wing: Rooms 1–7) and `EREMERTH 02` (Upper Ascent: Rooms 8–10); sealed the missing wall between the two west arches; converted the NE building into a walkable rooftop Winch-Hook route across to the East Balcony.
  - **Room 3 (Destroyed Storm Drain):** Shifted the east arch rib away from the ramp foot, raised the barred sluice chamber back/side walls above catwalk height to prevent softlocks, and disguised the secret NW culvert outfall with snapped/bent iron bars.
  - **Room 4 (Old Parking Lot):** Removed the west bypass ramp, lifted the Workshop portal onto the West Upper Deck (`Y = 2.4`), and packed dead perimeter margins with rubble and car wrecks.
  - **Room 5 (Abandoned Workshop):** Tightened `_claim_winch_hook` dialogue so Estar doesn't point out the room's two micro-tests.
- **Euclidean West-Wing Rework — Rooms 6 & 7 (`forest_decor.gd`, `forest_shaft.tscn`, `forest_cistern.tscn`):**
  - **Room 6 (Counterweight Shaft):** Rebuilt as a collapsed multi-story building Winch-Hook climb where Wyr pushes a concrete block off the upper floor into the counterweight cart, opening an Euclidean east exit directly onto Room 7's West Deck.
  - **Room 7 (Sub-Cellar Cistern):** Removed both patrols, carved bottomless pits with edge curbs between elevated concrete islands so movement relies on the Winch-Hook, and sealed the switch chamber's back and side walls.
- **Final Ascent & Tahba Duel Fixes — Rooms 8–10 (`forest_decor.gd`, `battle_arena.gd`, `field_fight_director.gd`, `forest_balconies.tscn`, `forest_skyway.tscn`, `forest_overlook.tscn`):**
  - **Rooms 8 & 9:** Reworked Room 8 into a spiralling rooftop-to-rooftop Winch-Hook climb with open battle drop-offs above a clear ground-level Crawler highway lane, and aligned Room 9's elevation (`Y = 5.4`) flush between Rooms 8 and 10.
  - **Room 10 & Tahba:** Hid cutscene `Label3D` nodes so `"Monk"` never floats above Tahba's head, disabled circular wall clamping during `tahba_duel` so fighters can be shoved all the way to the rooftop brink, cleaned up the pre-fight dialogue, and added Estar watching on the rooftop sideline before bolting down the access stairs when Wyr catches the rim.


## Bandit Camp & Bunker dialogue de-handholding pass (16 Dec)

- **Bandit Camp tent gables (`fields_decor.gd`):** removed the floating black door rectangles on `_bandit_tent()` and closed both ends of the A-frame cleanly with full triangular canvas `PrismMesh` gables tucked behind the tent poles.
- **Show-don't-tell dialogue & toast cleanup (`bandit_bunker_decor.gd`, `fields_decor.gd`):**
  - Stripped explicit puzzle/stealth solutions and game-mechanics jargon from Hollow Stockade and Bandit Bunker F5–F1 dialogue: Aurora no longer spells out the scaffolding-to-container route, the ricochet bank shot, or the gong chute; Estar no longer tells the player which copper pipes to shoot, which stealth wings to take, or how to sneak over loose trays; Scholar Hal's "sight cones" line and Floor 1's Varnak notes now read as grounded in-world speech.
  - Replaced verbose narration banners on Arcane Spark, Copper Conduits, Scrap Bell, and Sound Traps with clean diegetic feedback (just the control prompt `{confirm}: Arcane Spark · Hold {sneak}: Sneak`, `"Checkpoint saved."`, and `"CLATTER!"`).


## Hollow Stockade ricochet plate & scrap bell marble fix (16 Dec)

- **Ricochet Plate & Scrap Bell marble triggers (`fields_decor.gd`, `field_tools.gd`, `tests/_bandit_stockade_rework.gd`):**
  - Added the missing `"marble_groove"` group to `BanditRicochetPlate_Target` and `"marble_plate"` group to `BanditCampBell_Target` so thrown marbles actually trigger the bank shot and bell clang instead of passing through.
  - Lowered `BanditRicochetPlate` to `Y = 2.20` (matching the marble's parabolic arc off the NE Salvage Pier), corrected its specular mirror yaw from `45°` to **`-7°`** so it visually reflects straight behind the baffle into the shielded switch, widened catch bounds (`radius = 0.90`, `max_dy = 1.60` on the plate; `radius = 1.05` on the bell), and updated `FieldTools.aim_path()` to draw the reflected second leg of the dotted aim line straight into the hidden switch via `bank_node`.


## Bandit Bunker (F5–F1) stealth tightening, Copper Conduits & sound traps (16 Dec)

- **Tighter sightline corridors & mandatory Arcane Spark stealth (`bandit_bunker_decor.gd`, `bandit_bunker_f5.tscn`, `bandit_bunker_f4.tscn`, `bandit_bunker_f3.tscn`, `field_enemy.gd`, `tests/_bandit_bunker_stealth.gd`):**
  - **Arcane Spark & Copper Conduit Resonators:** tuned `FieldEnemy.investigate()` walk pull-off distance (`1.15 m`, `1.15x` speed) and added wall-mounted **Copper Conduit Resonators** across F5–F3 that snap Arcane Sparks fired toward them, ringing louder and luring guards (`5.6 s`, `12 m` reach) cleanly off choked doorways. Lowered Arcane Spark cooldown (`3.5 s -> 2.8 s`).
  - **Floor 5 (Holding Cells — Tutorial Beat):** sealed the wide-open northern floor into a tight cellblock corridor with 2 recessed cutaway hiding alcoves, tightened `CellGuard`'s patrol sweep, and stationed a doorway-blocking `StairSentry` in front of the stairs up to Floor 4 with a tutorial Copper Conduit on the east wall.
  - **Floor 4 (Dormitories — Cross-Patrol & Staff Heist):** narrowed the central hallway (`6.4 m -> 4.4 m`) so `DormHallPatrol` sweeps 100% of its width, converted interior partitions to `"wall"` cutaways, added `WestDormGuard` patrolling the west connecting aisle so the west wing is no longer a free bypass, added bunk cover cubbies, and placed West/East Copper Conduits to slip past guards or claim the **Copper-Coiled Staff**.
  - **Floor 3 (Mess Hall — Sound Traps & Kitchen/Pantry Lanes):** sealed the open east sprint lane with a cutaway East Pantry, opened a walkable cutaway West Kitchen serving-window bypass, added 3 loose metal-tray **Sound Traps** in the central table gaps (`CLATTER!` alerts guards unless holding `Shift` to sneak or flanking), and stationed `MessStairGuard` in the tightened north stair choke flanked by dual Copper Conduits.
  - **Floors 2 & 1 (Reunion & Pre-Boss Prep):** upgraded Floor 2's cross partitions to cutaways with stolen Geldast convoy tarps, and added an enterable cutaway **Security Booth** (`"canopy"` roof) on Floor 1 holding Varnak's tactical notes and an emergency supply chest (`40 Marks + Potion + Ether`).


## Focus rebalance & selectable Skill Paths crest with live traits/formulas (16 Dec)

- **Mage Focus rebalance (`combatant.gd`, `battle_arena.gd`, `skill_paths.gd`, `docs/skill-paths.md`, `tests/_mage4.gd`):**
  - Reduced `focus_bar_per` from `10.0` to **`5.0` AP per Focus charge** (`+25 AP` max at Focus 5, `+30 AP` with *Deep Focus* at Focus 6) and added a `focus_bar_cap` of **`100 AP`** (`110 AP` with *Deep Focus*) so Skill Path `+5 AP` nodes raise Estar's moving floor without overflowing her combo bar.
  - Slowed Focus buildup from `2.0 s` to **`2.4 s`** per charge (`1.4 s -> 1.7 s` with *Deep Focus*) and synced *Sparking Conduit*, *Deep Focus*, and *Unshaken* (`45%` vs `65%`) Skill Path descriptions.
- **Selectable Skill Paths crest — Traits, Passives & Live Formulas (`skill_paths_window.gd`, `tests/_field_menu.gd`):**
  - Made Wyr's Shield and Estar's Grimoire crest selectable (`col = -1`, via Left from the first node of any path or mouse click), with a pulsing gold cursor ring, a **`TRAITS`** label, and at-a-glance passive indicator pips (`P · G` counts) underneath.
  - Selecting the crest opens a scrollable **Traits & Formulas** sheet in the right-hand panel showing live-evaluated mitigation math (`65 / (65 + Def/Res)`), Defend/Recoverable HP/Parry or Focus/Ice-discount formulas, all active Skill Path passives, and all active Equipment passives. Also fixed a fork-status bug where Estar's fork nodes checked Wyr's taken list instead of her own.


## Knockdown duration tuning & anti-stunlock recovery (16 Dec)

- **Shorter, snappier knockdowns (`battle_arena.gd`, `tests/_knockdown.gd`):**
  - Tuned base `knockdown_seconds` from `3.2` down to **`1.8` world-seconds** (`~2.6` real seconds of live combat time at `battle_speed = 0.7`, costing roughly one-third of a turn instead of spanning multiple ally turns) and stopped `_knockdown_flight` from stacking extra seconds on top of the base duration.
  - Stopped follow-up hits (and crushing blows hitting an already-floored or `Shout`-stunned ally) from resetting a brand-new full knockdown timer, and trimmed remaining knockdown time to a crisp recovery beat (`~0.7` world-seconds) as soon as a 2-step `stunned_by` follow-up resolves.


## Self-centered Knight sweeps, anti-Lego ragdoll fix & stunned/grounded readability (16 Dec)

- **Wyr sweeps & Shield Wall centered on Wyr (`moves.gd`, `battle_arena.gd`, `spell_fx.gd`, `tests/_wyr_rework.gd`):**
  - Switched **Sweep** (`2.4 m`), **Vanguard Cross** (`2.6 m`), and **Bulwark Slam** (`2.6 m`) from `TARGET_CIRCLE` to `SELF_CIRCLE` centered on Wyr (matching **Shield Wall**, **Whirlwind Sweep**, **Earthsplitter**, and **Resonance Nova**), updated `pull_inward` to draw hit enemies inward toward Wyr on `SELF_CIRCLE` moves, and updated `BattleArena._update_move_preview()` to show the highlighted Art's floor AoE and barrier ring when browsing the Arts list.
  - Updated `SpellFx.impact()` so Knight `SELF_CIRCLE` swings, Shield Wall's barrier dome, and golden Perfect rings radiate around Wyr instead of popping on the targeted enemy.
- **Anti-Lego ragdoll fix (`ragdoll.gd`, `tests/_knockdown.gd`):** fixed visual limbs/head/torso detaching into flying pieces when hit again mid-getup by syncing every `RigidBody3D` to its visual part's current transform and rebuilding `ConeTwistJoint3D` anchors inside `Ragdoll.launch()`, moderating limb flail spin, and adding a `_physics_process()` socket tether guard so limbs can never separate from the torso under heavy launches or bounces.
- **Grounded floor-stay & reeling stunned animation (`battle_arena.gd`, `figure_anim.gd`, `tests/_knockdown.gd`, `tests/_knocklaunch.gd`):**
  - Held `stunned_by` knockdown pins above `knockdown_rise` and blocked `blend_to_stand()` while pinned so `GROUNDED!` victims stay physically on the floor until the enemy's 2-step follow-up lands.
  - Added a dizzy reeling animation in `FigureAnim._base_pose()` for standing stuns (e.g., Ogre `Shout`) and orbiting golden `DizzyStars` above any knocked-down or stunned party member's head (freezing cleanly during party turn menus).


## Grandia II-style turn/menu hard freeze & longer knockdowns (16 Dec)

- **Hard freeze during party turns & menus (`battle_arena.gd`, `tests/_knockdown.gd`):** added `_world_frozen()` and `_sync_world_freeze()` so whenever a party member's turn pans in, the Command/Skills/Target/Attack-Combo menu is open, or the `Tab` steer-picker is held, the entire battlefield freezes solid—halting all combatant `FigureAnim`/`Face` loops, `Ragdoll` `RigidBody3D` velocities (saved and restored seamlessly on unfreeze), chasers, enemy ground AoE pulsing, and telegraph animations while keeping camera pans and UI responsive. Casting a skill or using an item grants a brief `0.65 s` visual animation grace window so the cast pose and hit reaction finish cleanly while the timeline and knockdowns remain paused.
- **World-clock knockdowns & longer floor duration (`battle_arena.gd`, `tests/_knockdown.gd`):** moved `_tick_knockdowns(world_delta)` strictly inside the live `active == null` real-time block so knockdowns no longer bleed away during menus, turns, or strike rings, and raised base `knockdown_seconds` from `1.4` to `3.2` world-seconds (`~4.6` real seconds of active combat time at default `battle_speed = 0.7`, with stand-up blend timing aligned to `battle_speed`).


## Hollow Stockade (Bandit Camp) dungeon overhaul (15 Dec)

- **Hollow Stockade verticality, puzzles & cutaway interiors (`fields_decor.gd`, `tests/_bandit_stockade_rework.gd`):**
  - **High-Road Puzzle 1 (Angled Steel Ricochet Plate):** shielded the first counterweight switch behind a corrugated baffle wall and mounted an angled steel deflector plate (`BanditRicochetPlate`) across the gap so Wyr banks a marble from the NE Salvage Pier into the shielded switch to raise the mid-span catwalk.
  - **High-Road Puzzle 2 (Timed Drawbridge + Lock-Pin & Shortcut Ladder):** turned the Watchtower drawbridge (`fields_bandit_bridge_2`) into an 8.0-second timed counterweight lift; crossing onto the Smuggler's Container lets Wyr flip a Lock-Pin Lever that locks the drawbridge permanently and drops a ground-to-roof shortcut ladder (`BanditContainerLadder`).
  - **Enterable Cutaway Structures & Environmental Storytelling:** converted both the **Smuggler's Container** (open double cargo doors, stolen Geldast supply trunks, smuggling ledger, walkable `"canopy"` roof) and **Varnak's Command Shack** (draped Geldast-blue canvas `"canopy"` roof, cutaway walls, frontier war table, Captain's Strongbox) into enterable spaces, and sealed empty SE/NE/SW dead corners while keeping Varnak's ravine arena unobstructed.
  - **Acoustic Scrap-Bell Distraction:** hung a marble-pingable scrap bell (`BanditCampBell`) near the courtyard patrol lane to turn nearby bandits for clean Ambush strikes.
- **New Chest Equipment (`equipment.gd`, `field_fight_director.gd`, `battle_arena.gd`):** upgraded the Smuggler's Container roof chest (`fields_bandit_container_chest`) to award the **Watchman's Buckle** accessory (`Spd +0.2, Def +1`, passive `ambush_breaker`: `+15%` damage and `+25%` Stagger fill during Ambush fights) alongside `60 Marks`.


## Knockdown punish rework: paused timeline, guaranteed 2-step follow-ups & reaction lockout (15 Dec)

- **Paused Command Bar progress & visual indicator (`battle_arena.gd`, `timeline_bar.gd`, `tests/_knockdown.gd`):** knocking a party member down now freezes their timeline (`_advance_timeline()`) until they are back on their feet, dimming their timeline icon with an orange **`DOWN`** badge so every knockdown costs real tempo.
- **Guaranteed 2-step follow-up hits & no reactions while floored (`battle_arena.gd`):** getting knocked down by the first step of any 2-step enemy attack (`follow_up != null`) now pops **`GROUNDED!`**, pins the knockdown until the second step lands (`stunned_by`), marks the victim with the orange lock-on sphere, and locks them into `forced_targets` so the second step always connects; knocked-down fighters also cannot Parry, Defend, Riposte, Auto-Parry, or cover allies while floored.
- **Baseline Defend anti-knockdown fix (`battle_arena.gd`):** updated `_hurt()`'s crushing-blow knockdown guard to check `defend_mult >= 0.999` alongside `not recoverable` so baseline Defend (`0%` recoverable HP) always keeps blockers on their feet.


## Debug Combat Sandbox Room (15 Dec)

- **Debug Combat Sandbox (`scenes/field/rooms/debug_arena.tscn`, `scripts/field/debug_arena_decor.gd`, `scripts/field/field_scene.gd`, `scripts/field/prologue_chapters.gd`, `tests/_debug_arena.gd`):**
  - Added **`[DEBUG] Combat Sandbox Room`** at the top of Debug Chapter Select (`New Game -> Jump to a chapter (testing)` with Options > Debug On), starting at Lv 8 with 2,000 Marks, Wyr + Estar, all tools, and sandbox respawn.
  - Built an open `22 x 22 m` sparring courtyard surrounded by 5 interactive stations: **Combat Director** (spawn any of 24 story or Boss Rush encounters + Normal/Ambush/Caught start & Escape toggles), **Drill Master** (free +1/+5/preset level ups, Marks, toggle Wyr's learned attacks `Cleave`/`Feint`/`Aurora Pulse`, discover/reset Arts Book, grant all equipment, boss SP & story flags), **Master Trader** (access all 5 Geldast/Hallingbough shops + an All-Passive & Chest Gear boutique + free max pouch refill), **Roster Clerk** (live 1- to 4-member party switcher via `FieldScene.rebuild_party()` + steering toggle), and **Sandbox Terminal** (instant full heal/restock, tools, and quick-warp to Geldast, Hallingbough, Bandit Camp, Forest Trailhead, or Tahba's High Overlook).


## Custom procedural 3D weapon models & live equip swaps (15 Dec)

- **Custom 3D weapon models (`figure.gd`):** added `Figure.weapon_parts()` and `Figure.apply_weapon()` building distinct low-poly PS1-style weapon models under `WeapR` for all 5 of Wyr's swords (**Guard's Sword**, **Rebar Blade** with diagonal rebar ribs, **Serrated Broadsword** with back-edge sawteeth, **Springsteel Sword** with curved sabre blade & knuckle-bow, **Warden's Cleaver** with heavy dark-steel spine) and all 4 of Estar's staffs (**Apprentice's Staff**, **Copper-Coiled Staff**, **Conductor Rod** with tuning-fork prongs & amber core, **Resonance Scepter** with Architect halo ring & floating diamond crystal), preserving `TrailBase`/`TrailTip` markers and `WeaponTrail` references across live swaps.
- **Live visual updates everywhere (`field_scene.gd`, `field_fight_director.gd`, `field_menu.gd`, `hallingbough_decor.gd`, `geldast_decor.gd`, `tests/_weapon_models.gd`):** wired `FieldScene.apply_member_weapon()` and `refresh_party_weapons()` across field spawns, Estar's solo PoV, field battles, rotating `FieldMenu` party cards, `CommandList` previews, `EquipmentWindow`, and town `ShopWindow` purchases (and fixed a 1-tab indentation slip on `field_menu.gd` card instantiation).


## Defend/Parry rebalance, item passives, Hallingbough shops & equipment chests (15 Dec)

- **Defend, Recoverable Chip Damage & Parry rebalance (`battle_arena.gd`, `combatant.gd`, `skill_paths.gd`, `docs/skill-paths.md`):**
  - Baseline **Defend (`Q`)** now takes `45%` of Attack damage (`65%` of Smash; `45%` with *Unshaken*) with **0% baseline HP refund**, making chip damage real and giving **Light Heal** and **Potions** clear value.
  - Moved recoverable chip damage ("grey health") onto **Guardian's Poise** (Bulwark Skill Path: `35%` recoverable) and the new **Vanguard's Vambrace** accessory (`35%` recoverable, stacking to `70%` when both are equipped).
  - Pressing **Parry (`E`)** too early no longer wipes the party's shared AP pool to `0`; instead it resets bonus Max AP, pushes the fighter back on the timeline, and deals `+25%` Counter-Hit (`"OPEN!"`) damage.
  - Added party-size scaling to `turn_start_ap` (`30 AP` for 1–2 members, `25 AP` for 3, `20 AP` for 4).
- **Weapons, armour & accessories with small passives (`equipment.gd`, `field_fight_director.gd`, `battle_arena.gd`, `equipment_window.gd`, `shop_window.gd`):** added 14 new pieces of equipment for Wyr and Estar with distinct combat passives (**Serrated Broadsword**, **Conductor Rod**, **Brigandine Coat**, **Woven Ward Robe**, **Vanguard's Vambrace**, **Duelist's Pin**, **Kindling Lens**, **Outlaw's Lead Charm**, **Crawler's Gyro-Charm**, **Rust-Forged Band**, **Warden's Cleaver**, **Resonance Scepter**, **Ironwood Cuirass**, and **Aether-Silk Mantle**), surfaced passive descriptions in `EquipmentWindow` and `ShopWindow`, and upgraded `ShopWindow` to support multi-slot shops and multi-member tabs.
- **Hallingbough Village shops & dungeon equipment chests (`hallingbough_decor.gd`, `fields_decor.gd`, `forest_decor.gd`, `tests/_hallingbough_shops_and_defend.gd`):** added **Torin's Forge & Outfitters** (weapons & armour for both Wyr and Estar) and **Sera's Curio Cart** (accessories) to Hallingbough Village, and upgraded 7 chests across the Bandit Camp and Eremerth Stone Forest to award passive-bearing weapons, armour, and accessories alongside Marks.


## Enemy damage & mitigation rebalance (15 Dec)

- **Softened Defence/Resistance curve (`combatant.gd`, `battle_arena.gd`, `field_menu.gd`, `party_stats.gd`):** changed the mitigation formula from `50 / (50 + guard)` to `65 / (65 + guard)` (`Combatant.MITIGATION_DENOM = 65.0`), raising physical damage taken by high-Defence Wyr (`~31%` cut at `29 DEF` vs. `~37%` before) while barely changing low-Defence Estar (`~11%` cut at `8 DEF`).
- **Stone Forest & Late-Act-1 enemy damage pass (`scenes/characters/*.tscn`):** raised raw skill damage by `~25–30%` across Eremerth Stone Forest (`Vine Stalker`, `Relay Sentinel`, `Concrete Brute`, `Tahba`) and late Act 1 (`Ogre Warrior`, `Bandit Arcanist`, `Ratkin Fighter`, `Ironback Ram`, `Stray Relay Drone`, `Brush Stalker`) so unparried hits take `~11–16%` of Lv 8 Wyr's HP and make **Light Heal** and **Potions** meaningful.
- **35% stacked guard floor (`battle_arena.gd`, `combatant.gd`, `tests/_enemy_damage_rebalance.gd`):** added `BattleArena.MIN_STACKED_GUARD_SHARE = 0.35` so stacking multiple percentage reductions (`Brace` + `Defend` + Skill Path guard auras) floors at `35%` of post-mitigation damage on non-parried hits while keeping single-action `Brace` (`50%`) and `Defend` unchanged.


## Arts rebalance: damage-per-AP curve, repeat-Art fatigue & finisher bonus (15 Dec)

- **Opener vs. finisher damage curve (`moves.gd`, `battle_arena.gd`, `skill_paths.gd`, `docs/skill-paths.md`):** tuned **Double Slash** (`20 AP`) from `[1.25, 1.25]` (`2.50x`, `0.125x/AP`) to `[1.10, 1.10]` (`2.20x`, `0.110x/AP`) and reshaped Edge's **Clean Cuts** into 3 fast lighter hits (`[0.85, 0.85, 0.70]`, `2.40x` total) so 20-AP openers build Momentum and Max AP without out-damaging committed finishers; buffed 3- and 4-move Arts (**Smash** `4.2x -> 4.8x`, **Sundering Cleave** `3.4x -> 3.7x`, **Phalanx Breaker** `4.2x -> 4.8x`, **Earthsplitter** `4.6x -> 5.2x`, **Mirage Sever** `4.7x -> 5.2x`, **Oathblade** `5.4x -> 6.0x`, and **Crusader's Edge** `6.0x -> 6.6x`).
- **Repeat-Art fatigue & single-hit finisher bonus (`battle_arena.gd`, `move_info.gd`, `tests/_wyr_rework.gd`):** repeating the exact same Art more than once in a single combo bar now deals `-15%` damage on the duplicate copy (`REPEAT_ART_PENALTY = 0.15`), while single-hit Arts (**Smash**, **Lunge**, **Sundering Cleave**, **Counter-Cleaver**, etc.) gain `+15%` damage (`COMBO_FINISHER_BONUS = 0.15`) when preceded by at least one earlier move on the bar.


## Wyr 4+3 attack & 17-Art story rework (15 Dec)

- **Story-only 4+3 attack progression (`moves.gd`, `field_state.gd`, `field_fight_director.gd`, `field_menu.gd`, `command_list.gd`):** added `Moves.attacks_of()` and `Moves.arts_of()` so Boss Rush and the Tutorial remain untouched while story Wyr starts with 4 base attacks (**Slash** 10 AP, **Sweep** 10 AP wide arc with inward pull, **Thrust** 15 AP, **Guard Strike** 15 AP) and unlocks 3 learned attacks across Acts 1–3 (**Cleave** 20 AP, **Feint** 15 AP, **Aurora Pulse** 20 AP) via `FieldState.wyr_extra_attacks()`; unlearned attacks and any Arts requiring them stay completely invisible until unlocked.
- **17 story Knight Arts & `"LEARNED"` menu divider (`moves.gd`, `battle_menu.gd`, `battle_arena.gd`, `move_info.gd`, `move_anims.gd`):** expanded Wyr's story Arts from 6 to 17—adding **Counter-Cleaver** (`Guard Strike + Thrust`, early Counter-stance breaker), **Vanguard Cross**, **Whirlwind Sweep**, **Bulwark Slam** (self-Brace), **Phalanx Breaker**, **Sundering Cleave**, **Earthsplitter**, **Gale Disengage** (backward retreat leap), **Mirage Sever**, **Resonance Nova**, and **Oathblade**—with full `MoveAnims` sequences, a thin `"LEARNED"` divider bar in `BattleMenu`, updated `Sunder` / `Heavy Hand` wording in `skill_paths.gd` and `docs/skill-paths.md`, and `tests/_wyr_rework.gd`.


## Wyr 4+3 attack & Arts rework design brief for Claude (15 Dec)

- **Design & balance brief (`docs/wyr-rework-brief.md`):** documented the proposed Wyr combat rework—4 starting base attacks (*Slash*, *Thrust*, *Shield Bash*, *Sweep*), 3 Act-learned attacks (*Cleave*, *Feint*, *Aurora Pulse*), 14–18 Arts across 4 tactical archetypes, and a two-page attack selection UI in `BattleMenu` once Wyr knows more than 4 attacks—with targeted AP economy, Skill Path remapping, and input-ergonomics questions for Claude to review prior to implementation.


## Dungeon path lock-down pass (Rooms 1–3) & design standard (14 Dec)

- **Dead-corner lock-down (`forest_decor.gd`):** added `_rubble_lockdown()` and sealed non-path dead perimeter corners across Room 1 (Outer Concrete Jungle — enforcing the tight S-curve through East Block 4B), Room 2 (Collapsed Courtyard — framing the SW lobby, SE supply alcove, NW overlook, and north seal gate), and Room 3 (Destroyed Storm Drain — capping the far-east void behind the maintenance bay) while preserving every chest, relay, shortcut, and secret pocket.
- **Dungeon design standard (`docs/DUNGEON-DESIGN-STANDARD.md`):** documented the path-first / lock-down rule, enterable cutaway architecture, and tool-puzzle standards for future dungeon work (including any Bandit Camp revisit and Act 2 ruins).


## Old Parking Lot vehicle-wreck traversal, crashed elevator Winch-Hook & Cistern puzzle (14 Dec)

- **Room 4 (`forest_junction` — Old Parking Lot):** rebuilt as a vehicle-wreck traversal course featuring an enterable gutted transit bus (`_walkable_bus()` with cutaway wall, canopy roof, and seats), a crushed sedan hood ramp onto a delivery van roof, a `FieldLedge` roof hop onto a box-truck roof, and a walkable fallen ceiling pipe (`_walkable_pipe()`) spanning the flooded bay onto the West Upper Parking Deck; added a vehicle-salvage lore beat explaining why working frontier vehicles are rare and short-lived; gated the north tunnel to the Sub-Cellar Cistern behind a jammed delivery truck cleared via Winch-Hook `"pull"`.
- **Room 5 (`forest_lift_room` — Abandoned Workshop):** added a crashed elevator car smashed into a floor crater with hanging ceiling cables right beside the lathe workbench, and rewrote `_claim_winch_hook()` so Estar builds the grappling winch from the elevator's tension spool and workshop machinery while Wyr relays Aurora's calibration instructions.
- **Room 7 (`forest_cistern` — Sub-Cellar Cistern):** expanded into a 3-step Winch-Hook test puzzle—pull the outer debris plug clear, zip across the flooded west basin onto the elevated valve deck and NW balcony to pull the inner steel baffle counterweight, then drop down and roll a marble through the grate to lift the Courtyard shortcut bulkhead; updated `tests/_forest_west_wing_redesign.gd`.


## Eremerth Stone Forest Western Wing architectural redesign (Rooms 3–5) (14 Dec)

- **Room 3 (`forest_pipes` — Enterable NW Culvert Hole & Secret Overflow Vault):** carved the NW recessed pipe outfall (`X = -12.5, Z = -2.5`) into a real walkable culvert tunnel with PS1-dither cutaway walls and a canopy roof leading into a hidden maintenance vault (`220 Marks + 1 Ether + 1 Revive` + Estar locker remark), and added rusted iron bars across the east outfall so players can immediately tell which opening is enterable.
- **Room 3 (`forest_pipes` — Destroyed Storm Drain, clean culvert redesign):** enclosed the subterranean drain with concrete retaining walls and a cutaway south facade, replaced floating pipe barrels with recessed culvert outfalls + runoff trickles, added a collapsed daylight manhole shaft over the T-junction, capped the barred Marble Bag sluice chamber cleanly at `Y = 2.1` (`Z <= 12.8`), and routed the SE maintenance ramp (`Y = 0 -> 2.4`) and overhead steel catwalk (`Z = 14.8`) cleanly behind and above the sluice with zero wall clipping.
- **Room 3 (`forest_pipes` — Destroyed Storm Drain):** added cracked culvert ribs, jutting broken sewer mains, a canopy-dithered fallen street slab over the west alcove, and an enterable SE collapsed pump-house with cutaway walls, a flush concrete stairwell ramp (`Y = 0 -> 2.0`), an overhead steel inspection girder spanning behind the barred marble sluice chamber, and a West Lookout cache (`120 Marks + 1 Potion`).
- **Room 4 (`forest_junction.tscn` — Old Parking Lot):** redesigned as a sunken multi-level parking garage with faded stall stripes, wheel-stops, 4 procedural rusted car husks (`_rusted_car()`), an enterable SE ruined ticket booth with a snapped barrier arm, a flush concrete garage drive ramp (`Y = 0 -> 2.4`) up to the West Upper Parking Deck, and the sheared-off East Upper Parking Deck holding **Overlook Relay #3 (`forest_relay_3`)**.
- **Room 5 (`forest_lift_room.tscn` — Abandoned Workshop):** redesigned as a pre-collapse mechanical & elevator workshop with an overhead canopy-dithered gantry crane, west tool crib with shelving racks (`_workshop_rack()`), cutaway partition walls, stacked oil drums, illuminated central Winch-Hook workbench (vice & blueprints), hazard-striped north loading bay shutter, and railed south storage mezzanine; added `tests/_forest_west_wing_redesign.gd`.


## Battle ramp elevation, terrain-conforming telegraphs & Ascent to Tahba redesign (14 Dec)

- **Battle ramp elevation & terrain-conforming AttackRanges (`field_fight_director.gd`, `tests/_battle_ramp_and_ascent.gd`):**
  - Added `FieldFightDirector.terrain_y_at()` and `_sync_battle_elevation()` so fighters and ground target reticles smoothly ride up and down room ramps and platforms during field battles instead of clipping straight through them; added `Ragdoll.LAYER` to `StaticBody3D` ramp colliders.
  - Added `_conform_attack_ranges()` + `subdivide_triangles()` so every active `AttackRange` cone, circle, donut, band, hazard, and preview mesh dynamically subdivides long flat triangles and drapes cleanly over sloped ramps and elevated terrain (`+0.065 m` above walkable surfaces, cached when stationary).
- **Ascent to Tahba architectural redesign (`forest_decor.gd` — Rooms 8 & 9):**
  - **Room 8 (`forest_balconies` — Overgrown Balconies):** rebuilt the entry as an enterable SW collapsed tower lobby with cutaway walls, a walkable concrete stairwell ramp (`Y = 0 -> 2.4`), an exposed steel I-beam girder spanning the sunken atrium into the gutted central apartment floor (with cutaway partition walls & Aurora Beat 2), plus the optional East Balcony zip and north shaft zip.
  - **Room 9 (`forest_skyway` — Skyway Girder Crossing):** added broken highway barriers, an enterable West Collapsed Overpass ramp climbing to an elevated South Chasm Gantry (`Y = 2.4`) with an optional East Gantry Cache (`240 Marks + 1 Ether`), a sheltered cutaway/canopy control booth around **Save Terminal #2 (`EREMERTH 02`)**, and a grand canopy-tagged north archway onto Tahba's High Overlook Plaza.


## Ramp/bridge seam step-up & Room 1/2 collision/Z-fighting fixes (14 Dec)

- **Automatic floor-seam step-up (`field_walker.gd`):** added `_try_step_up()` (`MAX_STEP_UP = 0.28 m`) after `move_and_slide()` so party walkers smoothly step over connected ramp tops, bridge deck lips, and floor seams across all dungeons (Coal Mines, Eremerth Stone Forest, and future ruins) without ever climbing tall walls.
- **Convex bridge/ramp colliders & anti-Z-fighting (`forest_decor.gd`, `tests/_ramp_bridge_traversal.gd`):** switched `_slope_slab()` from `CSGBox3D` to convex `StaticBody3D` + `BoxShape3D`, raised flat elevated steel bridge decks `2 cm` proud of concrete slabs to eliminate coplanar Z-fighting flicker, capped Room 1's ground-floor rubble collider/meshes below `Y = 2.00` so nothing protrudes into the `Y = 2.4` steel bridge or Overpass, and aligned Room 2's SW lobby ramp flush to the 2nd-story landing edge (`Z = 8.3`).


## Overhead structure cutaway & PS1 Bayer-dither wall fade (14 Dec)

- **PS1 Bayer-dither cutaway (`field_room.gd`):** updated `FieldRoom.cut_away()` to drive the `fade` uniform on `ps1_world.gdshader` `ShaderMaterial`s (duplicated once per cutaway node) alongside `StandardMaterial3D.transparency`, and fixed `_in_the_way()` to read real `BoxMesh.size` on `MeshInstance3D` walls so enterable building facades fade cleanly in the OpenGL Compatibility renderer.
- **Overhead `"canopy"` cutaway (`field_room.gd`, `forest_decor.gd`):** added automatic overhead cutaway for `"canopy"` structures (elevated platforms, balconies, steel girders, and pipe-arch lintels)—whenever the party walks underneath or an overhead structure blocks the camera sightline, it dithers semi-transparent so Wyr and Estar remain clearly visible underneath, while staying 100% solid when standing on top.


## Eremerth Stone Forest Rooms 1 & 2 architectural redesign (14 Dec)

- **Walkable ruins & interior traversal (`forest_decor.gd`):** added reusable `_slope_slab()` (walkable tilted concrete slabs, stairwell ramps, and flanged steel I-beam girders with real sloped collision), `_cutaway_wall()` (camera-fading building facades so enterable interiors stay readable), and `_apartment_interior()` environmental storytelling props.
- **Room 1 (`forest_trailhead` — Outer Concrete Jungle):** replaced the open road with a fully choked apartment collapse; players now enter the gutted ground-floor lobby of **East Block 4B**, climb a collapsed concrete stairwell ramp to the 2nd floor, cross a wide steel I-beam girder out a blown-out window onto the Central Overpass, release the roadblock, and walk down a sheared facade ramp onto the north street. Added a *Wild Arms*-style floor-hole drop from the Winch-Hook West Balcony into a barred ground-floor utility room (`110 Marks + 1 Ether` + interior unbolt latch).
- **Room 2 (`forest_courtyard` — Collapsed Courtyard):** replaced the isolated ladder platform with an enterable **SW corner apartment lobby** leading up a tilted concrete slab ramp onto an **overhead steel I-beam girder spanning right above the locked western storm-drain arch**, across a sheared apartment gap into the NW Valve Control Overlook, plus an upgraded East Apartment Wing balcony.


## Animated follower ladder climbing & 4-party cramped-ledge spacing (14 Dec)

- **Staggered follower ladder climbs (`field_ladder.gd`):** Estar (and any future followers) now climb ladders rung-by-rung right behind Wyr (`0.34 s` stagger) with the full alternating-limb animation instead of teleporting up; Wyr regains control immediately upon dismounting while trailing party members finish climbing asynchronously so 4-character parties never stall on ladders.
- **4-party cramped-ledge fan (`field_ledge.gd`):** upgraded `FieldLedge.safe_follower_spot()` with occupied-spot separation (`taken`) and a compact multi-ring floor-raycasted fan so 2–4 party members arrange neatly on narrow landings (or tuck cleanly together on ultra-tight ledges without pushing anyone off).


## Parry rebalance & unparryable attack telegraphs (14 Dec)

- **Parry window & scope (`battle_arena.gd`, `enemy_skill.gd`, `tests/_tut.gd`, `tests/_parry_rebalance.gd`):** kept 0-damage Parry payoff for physical melee and dash strikes while tightening `parry_window` from `0.15 s` to `0.10 s`, and made magic/elemental attacks (`share() >= 0.5`), ground bursts placed on the party, and outer shockwave rings (`DONUT`) unparryable by default so dodging and Defend remain essential.
- **Unparryable visual telegraph (`enemy_skill.gd`, `battle_arena.gd`):** added `EnemySkill.UNPARRYABLE_COLOR` (vivid crimson-magenta) for unparryable floor areas and banners—clearly distinct from parryable red-orange Attack and amber Smash telegraphs—and appended `-  NO PARRY` to revealed skill banners for unparryable attacks.


## Dialogue & script humanizer polish pass (14 Dec)

- **Script & dialogue polish (`fields_decor.gd`, `bandit_bunker_decor.gd`, `hallingbough_decor.gd`, `inn_rest_scene.gd`, `forest_decor.gd`, `journal.gd`, `skill_paths.gd`):** trimmed 74 flagged AI-isms across Act 1 and Eremerth Stone Forest—cutting stacked em-dash pivots, repetitive `"Wait—"` / `"Hold—"` openers, negative parallelisms (`"not just X"`), rule-of-three padding, and walkthrough-style hints while keeping Wyr, Estar, Aurora, Rowan, and Tahba's distinct voices intact.


## Eremerth Stone Forest Phase 4 — High Overlook Plaza, Tahba Ring-Out Duel & Crawler Stop (14 Dec)

- **High Overlook Plaza & Aurora Beat 3 (`forest_overlook.tscn`, `forest_skyway.tscn`, `forest_decor.gd`):** connected `forest_skyway.tscn` north (`Door_overlook`) onto the elevated rooftop plaza overlooking the northern border valley; staged Aurora's third apartment-memory beat (city lights at night) interrupted by Tahba's arrival, plus his post-duel yield and departure.
- **Tahba Solo Ring-Out Duel & Estar Under-Arena Rescue (`field_fight_director.gd`, `battle_arena.gd`, `field_scene.gd`, `architect_circuit.gd`):**
  - Added `solo_leader` support in `FieldScene.start_set_fight()` so Wyr duels Tahba one-on-one while preserving Estar's HP.
  - Tuned Tahba as heavy (`knockback_taken = 0.35`) so light hits barely budge him while Smash, Guard Strike, Shield Bash, and timed Parries shove him toward the glowing rooftop ring-out rim; pushing Tahba over the brink triggers an instant win (with Estar catching him on an Architect lift platform so he yields honorably).
  - If Tahba knocks Wyr off the brink, Wyr catches the rim with the **Winch-Hook** cable, battle freezes while Tahba waits, and control switches to **Estar** in the under-arena service bay with unlimited Architect Lift Consoles running Dawnwire's timed **Architect Signal-Pulse Circuit Puzzle** (`ArchitectCircuit`; restarts cleanly on wall hit or timeout, deploys an auto-tracking lift platform straight under Wyr's hanging spot on completion).
- **Frontier Crawler North Stop, Journal, Chapters & Tests (`transport_service.gd`, `journal.gd`, `prologue_chapters.gd`, `tests/_forest_phase4.gd`):** unlocked `"eremerth"` (`Eremerth Overlook`) in `TransportService` after `won_forest_tahba`, added Wyr's Eremerth Stone Forest report and post-Tahba goal in `Journal`, added 2 Phase 4 debug chapters, and added `tests/_forest_phase4.gd`.


## Eremerth Stone Forest Phase 3 — Second Half, Winch-Hook Weight Rule & Aurora Beats (14 Dec)

- **Winch-Hook "lighter thing moves" rule & safe zip landings (`field_tools.gd`):** heavy enemies (`Concrete Brute`, `Ironback Ram`, `Ogre Warrior`, etc.) now pull Wyr in for an instant ambush first strike, while lighter foes (`Vine Stalker`, `Relay Sentinel`) yank toward Wyr and stagger/ground; zipping onto narrow balconies now places Estar via `FieldLedge.safe_follower_spot()` + `lay_trail_through()`.
- **Courtyard 3-Relay Highway Gate & Aurora Beat 1 (`forest_courtyard.tscn`, `forest_decor.gd`):** the Courtyard's north cargo bulkhead now physically lifts once all 3 highway control relays (`forest_relay_1..3`) are restored, opening the straight northern stretch; added Aurora's first apartment-recognition beat in the Courtyard.
- **Side Rooms & North Stretch (`forest_shaft.tscn`, `forest_cistern.tscn`, `forest_balconies.tscn`, `forest_skyway.tscn`, `forest_lift_room.tscn`, `forest_junction.tscn`):**
  - **Counterweight Shaft (`forest_shaft`):** exits north out of Lift Maintenance Room; features a weight-shift puzzle (load loose concrete rubble down a chute to turn the light cart heavy so the Winch-Hook zips Wyr across onto the Courtyard's East Balcony shortcut).
  - **Sub-Cellar Cistern (`forest_cistern`):** exits north out of Flooded Junction; pull a debris plug out of a barred pipe mouth, roll a marble onto the switch to open a fast Courtyard shortcut, and claim the NW cache (`320 Marks + 1 Ether + 1 Revive`).
  - **Overgrown Balconies (`forest_balconies`):** rooftop-to-rooftop chained Winch-Hook zips, `Vine Stalker` ambushes, east treasure balcony (`260 Marks + 1 Potion`), and **Aurora Beat 2** at a ruined apartment kitchen/child's room alcove.
  - **Skyway Girder Crossing (`forest_skyway`):** Winch-Hook + Marble-on-Cable combo (swing a rusted I-beam rail straight across the chasm, roll a marble down the beam to drop the highway drawbridge) and **Save Terminal #2 (`EREMERTH 02`)** right outside Tahba's High Overlook Plaza archway.
- **Debug chapters & test (`prologue_chapters.gd`, `tests/_forest_phase3.gd`):** added 3 Phase 3 debug chapters and verification test.


## Eremerth Stone Forest Phase 2 — First Half (Rooms 1–5 & Winch-Hook Acquisition) (14 Dec)

- **Hallingbough Field North Trailhead & ForestDecor inheritance fix (`fields_threshold.tscn`, `fields_decor.gd`, `forest_trailhead.tscn`, `forest_decor.gd`):** removed the duplicate `kind` and `field` declarations in `ForestDecor` (inherited from `MineDecor`), wired `fields_threshold.tscn`'s existing North Highway exit (`Door_forest` at `X = 0, Z = -28.4`) into `forest_trailhead.tscn` (hiding the placeholder Look prompt once `hallingbough_north_objective` is set), and routed `forest_trailhead`'s south exit back to `fields_threshold.tscn` (`from_forest`).
- **Hallingbough North Trailhead (`hallingbough_village.tscn`, `hallingbough_decor.gd`):** opened a north forest trailhead gap at `X = 1.5` with dirt track, timber gateposts, signpost, lantern, `Door_forest` → `forest_trailhead.tscn`, and `from_forest` return entry (gated until morning with Elder Rowan).
- **Safe follower ledge/ladder landings (`field_ledge.gd`, `field_ladder.gd`, `forest_decor.gd`):** added floor-raycasted `FieldLedge.safe_follower_spot()` and replaced `lay_trail_behind()` with on-platform `lay_trail_through()` after ledge hops and ladder climbs so followers (Estar) never spawn past a platform lip or walk backward off narrow ledges; pulled Forest platform ledge endpoints further inward.
- **First-pass platforming & 3 Overlook Relays (`forest_decor.gd`, `tests/_forest_phase2.gd`):** added first-pass vertical platforming puzzles in **Outer Concrete Jungle** (East fire-escape ladder → Center Overpass crank lifting the north roadblock) and **Collapsed Courtyard** (West-North ladder → NW Overlook Slab drain valve lifting the west storm-drain grate), plus **3 far-away Winch-Hook Overlook Relays** (`forest_relay_1..3` on Trailhead West Balcony, Courtyard East Balcony, and Junction NE Chasm Platform) mirrored on a live 3-lamp status panel above the Courtyard's north bulkhead.
- **Eremerth Stone Forest Rooms 1–5 (`forest_decor.gd`, `forest_trailhead.tscn`, `forest_courtyard.tscn`, `forest_pipes.tscn`, `forest_junction.tscn`, `forest_lift_room.tscn`):** built the first half of the dungeon scored by `dark_forest.mp3` under full Surveyor's Slate fog-of-war:
  - **Outer Concrete Jungle (`forest_trailhead`):** collapsed apartment shells, rebar, vines, rare gnarled pines, `FieldLedge` rubble hop, and a teased west balcony Winch-Hook chest.
  - **Collapsed Courtyard (`forest_courtyard`):** central hub with dry fountain pine, **Save Terminal #1** (downloading the `northern_forest` layout), locked north bulkhead & teased east shortcut balcony, and west storm-drain tunnel entrance.
  - **Sunken Mainline (`forest_pipes`):** underground concrete storm pipes with overhead ribs, standing runoff water, `Relay Sentinel` patrols, and a Marble Bag barred-grate switch puzzle opening the north floodgate.
  - **Flooded Junction (`forest_junction`):** multi-level cistern with daylight roof shaft, `FieldLadder` catwalk climb, `FieldLedge` hops, and a teased chasm Winch-Hook treasure platform.
  - **Lift Maintenance Room (`forest_lift_room`):** collapsed elevator machine room where Wyr salvages the **Winch-Hook**, with immediate pull-shutter and zip-gantry micro-tests right in the room.
- **Debug chapters & test (`prologue_chapters.gd`, `tests/_forest_phase2.gd`):** added 3 Forest Phase 2 debug chapters and a scene/mechanic verification test.


## Eremerth Stone Forest Phase 1 — Winch-Hook, Forest Enemies & Tahba (13 Dec)

- **Winch-Hook tool (`field_tools.gd`):** added `"winch_hook"` (`Winch-Hook`) alongside `"marble_bag"` with hold-to-aim sightlines, golden lock-on highlights, animated 3D steel cable & grappling claw, `"zip"` gap-crossing traversal (bringing followers cleanly across), `"pull"` interactive anchor yanks (ladders, counterweights, rubble plugs, girders), and enemy stagger yanks.
- **Eremerth Stone Forest enemies & Tahba boss (`scenes/characters/vine_stalker.tscn`, `concrete_brute.tscn`, `relay_sentinel.tscn`, `tahba_monk.tscn`, `enemy_figure.gd`, `field_rewards.gd`, `tests/_forest_phase1.gd`):** built procedural models and Lv 8–10 multi-zone kits for **Vine Stalker**, **Concrete Brute**, **Relay Sentinel**, and **Tahba** (delegating to the Boss Rush Monk tortoise figure, with `Palm Flurry`, `Chi Wave → Ground Breaker`, `Spinning Kick → Cyclone Kick`, and `Counter Stance`).


## Enemy multi-zone attacks & level-scaled stat rebalance (13 Dec)

- **Multi-zone chained enemy patterns (`scenes/characters/*.tscn`):** added readable `follow_up` zone chains (1.05–1.20 s delay with simultaneous ground previews) across Prologue, Southern Fields, and Bandit Camp/Bunker enemies so weaving and dodging stay central in every fight: Defective Sentry (`Lurch Charge → Aftershock Swing`), Haywire Automaton (`Claw Sweep → Backhand`, `Hammer Slam → Quake Ring`, `Steam Burst → Vent Cross`), Brush Stalker (`Lunge → Tail Whip`, `Pounce → Snap Back`), Stray Relay Drone (`Arc Pulse → Static Afterburst`, `Discharge → Core Overload`), Ironback Ram (`Horn Sweep → Hoof Stomp`, `Battering Charge → Tremor Ring`), Ratkin/Bandit Cutthroat (`Smash → Whirl Slash`), Bandit Arcanist (`Ranged Attack → Arcane Ring`, `Wind Slash → Cross Gale`, `Fireball → Ember Scatter`), and Ogre Warrior / Varnak (`Shield Bash → Crushing Cleave`).
- **Level-scaled stat pass (`scenes/characters/*.tscn`, `fields_decor.gd`, `tests/_fields_enemies.gd`):** scaled enemy HP, Speed, Defence, and Resistance across campaign tiers against `PartyLevels`, Equipment, and Skill Paths—Haywire Automaton (`260 HP`, `10.0 SPD`, `10/8 DEF/RES`), Brush Stalker (`165 HP`, `11.4 SPD`, `10/8`), Stray Relay Drone (`145 HP`, `10.2 SPD`, `14/16`), Ironback Ram (`260 HP`, `8.8 SPD`, `20/10`), Ratkin Fighter (`225 HP`, `11.8 SPD`, `14/10`), Bandit Arcanist (`240 HP`, `11.2 SPD`, `12/20`), Ogre Warrior (`450 HP`, `9.2 SPD`, `18/12`), and Bandit Chief Varnak's trio (`hp_mult` `1.75` / `1.35` / `1.25` -> `788` / `324` / `281 HP`).


## Mini-Map key item (Surveyor's Slate) & options (13 Dec)

- **Surveyor's Slate (`field_minimap.gd`, `hallingbough_decor.gd`, `prologue_chapters.gd`):** Scholar Lin now steps over after the Frontier Crawler arrives in Hallingbough and hands Wyr the **Surveyor's Slate** (`FieldState.flag("mini_map")`), with a fallback grant if you talk to her on an existing save.
- **Pre-charted Act 1 & Prologue maps (`field_state.gd`, `field_minimap.gd`):** all rooms up through Hallingbough (Prologue, Geldast, Hallingbough, Southern Fields, Bandit Camp & Bunker) now start at 100% exploration on the Surveyor's Slate; from the Northern Forest onward, fog-of-war exploration and Terminal layout downloads are up to the player.
- **Auto-scanned room map, fog of war & Terminal reveal (`field_minimap.gd`, `field_state.gd`, `prologue_save.gd`, `mine_decor.gd`, `field_scene.gd`):** automatically scans room floor/wall/platform geometry, doors, save terminals, and live enemy dots; reveals fog-of-war cells as Wyr explores (saved in `PrologueSave`); using any Save Terminal downloads the full dungeon layout with unexplored areas shown in a dimmer blueprint tone; pressing `M` cycles Corner Mini-Map → Expanded Semi-Transparent Overlay → Hidden; auto-hides during cutscenes, menus, and pauses.
- **Display options (`settings.gd`):** added **Mini-map orientation** (`North` [default] / `Camera`) and **Mini-map position** (`Top Right` [default] / `Bottom Right` / `Bottom Left`) under Options → Display, persisted in `user://settings.cfg`.


## Inn crash & stool fix, pouch caps & new music tracks (13 Dec)

- **Fast-travel arrival visibility (`actor.gd`, `transport_service.gd`, `geldast_decor.gd`):** fixed the driver and party models turning invisible after fast travel—`Actor.fade()` now cancels any active fade tween on the same node so a stale hide callback can never fire over a fade-in, removed the redundant `0.01 s` fade-out calls in `TransportService.play_arrival_if_pending()`, and invoked `play_arrival_if_pending()` directly inside `GeldastDecor.field_enter()` (matching Hallingbough) so the arrival starts cleanly behind the room fade; replaced the sideways arrival slide in `play_arrival_if_pending()` with a tangent-following cubic Bezier S-curve so the Frontier Crawler turns gently toward the parking spot and straightens up naturally as it stops.
- **Crawler fast-travel interaction & relaxed seated arms (`transport_service.gd`, `hallingbough_decor.gd`, `actor.gd`, `inn_rest_scene.gd`):** added the missing `talkable` group on the Transport Driver and added a `Fast Travel` boarding prompt on the Frontier Crawler's side door (`TransportService.attach_interactions()`) so fast travel works both immediately after unlocking in Hallingbough and on revisit in Geldast/Hallingbough; relaxed seated arms in `Actor.sit()` and `InnRestScene.SEATED_RELAX` (countering Mage's built-in `-25°` right-arm staff tilt when sheathed so Estar's and Wyr's arms rest naturally in their laps).
- **Inn recap crash & stool clipping (`estar_recap_panels.gd`, `inn_rest_scene.gd`):** fixed `_audience()` loading the nonexistent `geldast_castle.tscn` (changed to `castle_throne.tscn`); trimmed the Inn desk stool seat (`0.42 × 0.05 × 0.42`, top at `Y = 0.46`, inset legs) and raised Wyr's seated height to `0.50` so legs no longer clip through the stool while writing or swiveling.
- **Pouch limits, overflow auto-heal & chest popups (`field_state.gd`, `mine_decor.gd`, `fields_decor.gd`, `bandit_bunker_decor.gd`, `outskirts_decor.gd`, `hallingbough_decor.gd`, `field_fight_director.gd`, `field_scene.gd`):** added `FieldState.add_pouch_item()` enforcing `pouch_cap()` (3 Potions, 2 Ethers, 1 Revive + upgrades) with any excess immediately healing the lowest-HP party member by 35% max HP; moved chest pouch drops natively into `_open_chest()`'s `announce()` popup (eliminating separate yellow top-banner notices); reduced Act 1 chest Potion drops from 6 to 2; capped Doran's shop against `pouch_cap()`; and dropped the unused `cache` local in `fields_decor.gd`.
- **New music (`audio/music/inn_recap.mp3`, `audio/music/dark_forest.mp3`, `inn_rest_scene.gd`):** added *RPG Never Go Full Bard* (Hitctrl) for the Hallingbough Inn recap cutscene (restoring the previous room track afterward) and *Dark Forest Theme* (cynicmusic) ready for the Northern Forest dungeon.


## Cutscene walk-fade safety & Bandit Camp camera cuts (13 Dec)

- **Safer walk fade-to-place (`field_scene.gd`, `outskirts_decor.gd`, `debriefing.gd`):** defaulted `FieldScene.walk_party_to()`'s `allow_fade` to `false` so choreographed cutscene walks never skip with a blink, while still allowing `allow_fade = true` on far NPC/group triggers (Quartermaster, `face_group()`) or when already on a black curtain (`holds_fade_on_enter()`).
- **Bandit Camp camera cuts (`fields_decor.gd`):** added brief `_camera_cut_fade()` blinks when cutting out to the distant bunker hatch in `_bandit_camp_intro()` and `_play_hatch_open_cutscene()`, and smoothed the inner hatch camera blend.


## Claude review fixes for commit 39a2a40 (13 Dec)

- **Move pose accuracy (`figure_anim.gd`):** bypassed `_smooth_pose()` while a combat move, sequence, or flurry is active (smoothing only idle and locomotion), and snapped `_armed_w` and `_ready_stance_w` to `0.0` when `play()` or `_start_seq()` starts so weapon holds, kicks, and Arcane Barrier hands never lag or inherit stance offsets.
- **Estar-only base AP (`party_stats.gd`, `field_state.gd`, `tests/_party_stats.gd`):** reverted Mage base AP to `25.0` so Albert (guest NPC) keeps 25 AP, and added `PartyStats.MEMBER_BASE_AP` (`"Estar": 50.0`) applied in `FieldState.stats_of()`.
- **Hidden Cave patrol (`fields_hidden_cave.tscn`):** shifted `CaveStalker/Patrol/P1` to `(3.5, 0, 2.5)` so its route stays clear of the crag pillar.
- **GDScript warnings & polish (`project.godot`, `fields_decor.gd`, `hallingbough_decor.gd`, `props.gd`, `field_scene.gd`, `field_camera.gd`, `mine2_decor.gd`, `mine_decor.gd`):** enabled strict GDScript warnings-as-errors in `project.godot`, removed unused `cache` and `nb_look` locals, renamed `Props.rubble()`'s `rock` to `rock_m` and `walk_party_to()`'s `look_at` to `face_at`, set `leader._heading` in `walk_party_to()`'s fade branch, normalized `FieldCamera.reset_view()`'s final `yaw` to `home_yaw`, faded back in on `_hunters_after()`'s early return, and held Mine terminal `_screen_busy` for `0.6 s` after `in_scene` ends so "SESSION STORED" stays visible through the camera-release fade.
- **Test suite alignment:** updated `_dec5_fixes`, `_intake`, `_ending`, `_sfx`, `_rush_music`, `_field`, `_southern_fields`, `_open_arena`, `_mine_props`, `_prologue_run`, `_prologue_paths`, and `_debriefing` to match removed won-fight automatons (`is_visible_in_tree()`), freed `Wall_2`, `main_menu` title music, eased camera reset, updated Southern Fields layouts, `get_aabb()` rock bounds, and the Prologue's direct continuation into Geldast.
- **Round 2 review follow-ups (`field_scene.gd`, `figure_anim.gd`, `project.godot`, `tests/_intake.gd`, `tests/_dec5_fixes.gd`, `tests/_ending.gd`):** fixed the missed `look_at` → `face_at` rename in `walk_party_to()`, set `project.godot` GDScript warnings to level `1` (warn) until existing legacy warnings are cleaned in a dedicated pass, scoped `FigureAnim.play()`'s stance reset to combat actions (`attack`/`parry`/`cast`) so kneeling cutscenes stay grounded, reverted `_seq_pose()` to plain `_ease(u)` so Monk kicks and Mage Arcane Barrier hit their exact peak poses at 60 fps, typed `any_cone: bool` with `is_visible_in_tree()`, and allowed up to 3 legs (`wp.size() <= 4`) after Wyr's straight exit from the secret passage.


## Cutscene, camera, audio & stability pass (13 Dec)

- **Energy combo crash fix (`battle_arena.gd`):** cleared `battle_menu.combo` and `_combo_locks` before `_refresh_next_costs()` in `_open_combo_bar()`, and added bounds checks in `_next_cost()`, fixing an out-of-bounds crash when switching from a 4-attack character (Estar) to a 3-attack character (Wyr).
- **Footsteps upgrade (`footsteps.gd`, `figure_anim.gd`, room scenes):** retuned 3D attenuation (`VOLUME_DB = -9`, `unit_size` 7.0–11.5, `max_distance = 20.0`) and procedural surface synthesis (`grass`, `dirt`, `stone`, `wood`, `metal`) so normal steps sit gently under BGM while large/armored walkers (Varnak/Ogre, Stone & Training Golems, Living Armor, Ironback Ram, Dragon Hatchling, Haywire Automaton) trigger a heavier sub-thud bank and metallic clanks where appropriate. Fixed indoor floor surfaces in Geldast Castle Throne Room (`stone`), Guard Barracks (`wood`), and Geldast Town (`dirt`).
- **2v3 Bandit Boss & smoother cutscenes (`fields_decor.gd`, `actor.gd`, `scene_paths.gd`, `hallingbough_decor.gd`, `transport_service.gd`):** expanded Varnak's fight to a 2v3 by adding a Bandit Cutthroat alongside Varnak and his Lieutenant; dissolved all three in/out smoothly on ravine entry and retreat with eased 180° turns; smoothed rotational turns in `Actor.walk()` and `ScenePaths.run()`; removed on-screen `place()` snaps in Hallingbough and Transport cutscenes.
- **Inn room & photo cards (`inn_rest_scene.gd`, `memory_panel.gd`, `debriefing.gd`, `cutscene_ui.gd`):** fixed Wyr's seated writing flicker by holding the desk posture in `extra` (`WRITE_HOLD`) with a seamless relative quill loop; staged Estar walking over to sit on the north bed while Wyr swivels on the stool to face her; clamped `MemoryPanel` cards strictly clear of top/bottom letterbox bars; switched anchored panel narration lines to speech balloons and widened `_balloon_fits()` margins (keeping Aurora and unanchored voices in the bottom bar).
- **Post-battle drift & camera fade safeguards (`field_camera.gd`, `field_scene.gd`, `field_walker.gd`, `scene_paths.gd`, `compound_decor.gd`):** skipped `_gather_party()` when `scene_begin()` starts on a black curtain and added `ScenePaths.stop()` inside `FieldWalker.place()` so leftover walk tweens never drag Estar off-screen after Varnak's fight; added automatic brief fade-to-black blinks (`_cam_fade`) on far/fast cutscene camera cuts and releases, smooth return blends on nearby cutscene exits, eased camera resets, and fixed `_intake_intro()`'s 1-frame snap.
- **Debug chapter select (`prologue_chapters.gd`, `tests/_chapters.gd`):** expanded debug chapter select to 41 main-story checkpoints from Outskirts through Hallingbough Transport Unlock (excluding optional side rooms), setting story flags, tools, respawn points, and 1/2/3-member party states accurately.

## Combat animations, lock-on, terrain overlays & bunker polish (11–12 Dec)

- **Fluid animation & combat rework (`figure_anim.gd`, `actor.gd`, `field_walker.gd`, `combatant.gd`, `battle_arena.gd`):** reworked locomotion blending, walk/run continuum, low-outward weapon guard, impact-aware swing curves, Grandia 2-style battle-ready stances, and target-facing lock-on strafing/backpedaling within attack reach (`0.30 m` out-of-range hysteresis) with full knockdown/ragdoll (`"Limp"`) safety.
- **Attack cone terrain clipping fix (`fields_decor.gd`, `outskirts_decor.gd`, `hallingbough_decor.gd`, `enemy.tscn`, `attack_range.gd`, `arena.gd`, `field_fight_director.gd`, `combatant.gd`, `positional_ring.gd`, `battle_arena.gd`):** flattened walkable field ground overlays to `top <= 0.028 m` and raised the battle floor indicator stack to `Y = 0.052–0.096 m` while keeping real depth testing intact.
- **Bandit Bunker & camp flow (`bandit_bunker_decor.gd`, `fields_decor.gd`, `field_scene.gd`, `scene_paths.gd`):** replaced the Floor 2 Mess Hall wooden barricade with an invisible logic blocker + turnback line; cleared Bunker stealth patrols (F3–F5) and surface yard patrols once Varnak is defeated; added `walk_party_to()` fade-to-place safeguards for far/detoured cutscene walks and `holds_fade_on_enter()` black-curtain handoffs for immediate post-battle cutscenes; fixed `ScenePaths._detour()` zig-zagging on narrow stair landings.
- **Act 1 Hallingbough, Estar's Skill Paths & Frontier Crawler (`skill_paths.gd`, `skill_paths_window.gd`, `transport_service.gd`, `hallingbough_decor.gd`, `inn_rest_scene.gd`, `estar_recap_panels.gd`):** overhauled Estar's 3-path Skill Tree (**Pyre & Flux**, **Aegis Ward**, **Pensé Link**), implemented the salvaged tracked **Frontier Crawler** fast-travel service between unlocked towns, and built the Hallingbough free Inn recap sequence and morning briefing with Elder Rowan.


## Script continuity and staging polish (10 Dec)

- **Tamsin's injury:** aligned the Captain's debriefing line and Albert's
  Journal note with Merlowe's exam and the head bandage ("on her feet
  again" / "knocked out cold", rather than a hurt leg).
- **Journal ("Separated"):** renamed the `"compound_fell"` entry from
  "The fall" to "Separated" and rewrote Albert's note so it reflects
  Wyr sending Albert and Merlowe back to camp before the fall in the
  corridor.
- **Ciran & the road pair:** renamed `Corin` to `Ciran` (flag
  `barracks_ciran`) in the barracks and updated the Geldast east gate
  guard and Guard Base Captain to refer to "The pair from the road"
  instead of "Your squad".
- **Architects vs. Ancients:** kept "Architects" in the opening narration
  and carried it into dialogue for Albert, Merlowe, the Captain, Wyr,
  and Geldast's royalty/officials.
- **Bus, debriefing & release notes:** updated Albert's bus line to fit a
  quiet survey vs. a heavy mobilization, changed the Captain's camp
  departure line to `*restock*`, updated the fuselage opening line
  where Wyr has no seat to use, added a quiet line from Wyr after *Penses*
  and *Old Minds* are named, and updated the 1.1.0 entry in `RELEASES.md`
  to say "Geldarian Kingdom".

## Code audit fixes: Geldast, menus, field and battle (10 Dec)

- **Geldast:**
  - Signing Pell's book without staying the night now saves the Inn's
    entry (`from_inn`) instead of whatever `FieldState.respawn_entry` held
    from earlier (`PrologueSave.save` takes an optional `entry_override`).
  - Warden Osk stays on his post-slip line when returning to town instead
    of replaying his first two talks (`_osk`).
  - The south gate guard updates their line after the audience; leftover
    `GateBar` blockers removed from the north and east gates.
  - `_walk_ahead` checks `is_instance_valid` before turning the trio at
    the north gate (safe if leaving the room early).
- **Guard Base & Barracks:**
  - Wyr's bunk prompt now reads **Rest** instead of `true` (and
    `FieldScene._update_talk_marker` falls back to `Look` for any boolean
    `examine` meta).
  - Fixed a typo in Sergeant Brask's Parry and Defend tip ("on your next
    turn").
- **Equipment & Menus:**
  - Moving an already-equipped accessory to another slot clears its old
    slot in place instead of shifting the array (`FieldState.equip`), so
    other equipped accessories aren't overwritten.
  - The Status page's HP formula and next-level preview now include flat
    HP from equipment (`FieldMenu.stat_detail`).
  - Arming **Quit to title** now uses `refuse()` so `menu_confirm`
    doesn't play over `menu_error`.
  - Removed the redundant `SubViewport.size` write in `FieldMenu._layout`
    (stopped the per-frame Godot stretch warnings) and a redundant
    condition in `ShopWindow._draw`.
- **Field & Cutscenes:**
  - Marble Bag aiming now uses physics `delta` instead of
    `get_process_delta_time()` (consistent turn speed at any refresh rate).
  - `CutsceneUI.say` resets `_form_line` and `_tip_line` so identical
    consecutive lines re-evaluate their balloon anchor.
  - `FieldFightDirector` disconnects both `_grab_follow` and `_grab_hold`
    in `_exit_tree` if leaving mid-grab.
- **Battle:**
  - `Unyielding` and `Last Bastion` now account for `Arcane Barrier`,
    `cannot_fall`, and `Brace` before triggering (`_path_last_stands`).
  - Hitstop's timer no longer resets `Engine.time_scale` during victory
    slow-motion, and `BattleArena._exit_tree` always restores
    `Engine.time_scale` to `1.0`.
  - Clamped `hp - 1` in `Combatant.take_damage` for `cannot_fall` /
    `unkillable` fighters.

## Geldast: the Royal Guard Base (9 Dec)

Through the town's east gate (its guard: "Your squad's in the barracks,
keeper."). Thiago, 9 Dec: a yard and the barracks inside as its own room;
the Training Grounds for a drill sergeant's tips and scenery; the Captain,
Wyr's two squadmates and off-duty Guards; Wyr's own bunk heals, free, no
save.

- **The yard** (`guard_base.tscn`, `GuardBaseDecor`): the base's own scrap
  wall and gate (the Kingdom's banners), a flagpole, the **command post**
  (a red container office, a map desk under an awning: **the Captain**,
  two lines the first time, one after), **the barracks** (an old half-round
  hangar of ribbed sheet, its door into the barracks room), and **the
  Training Grounds**: a ring of half-buried tyres, dummies of stacked tyres
  and car seats, a rack of wooden swords, recruits drilling in pairs and at
  the dummies (a sword drill, looping). **Sergeant Brask** (a boar, Wyr's
  old drill sergeant; `Cast.BRASK`, his own voice) greets Wyr once, then
  goes over any of eight topics, as often as wanted: the timeline, your
  turn, timed hits, Arts, reading the enemy, Parry and Defend, the skill
  triangle, Max AP (in his words, from the tutorial's; the keys named as
  the player has them). Off-duty Guards by a fire barrel and a sentry at
  the gate, a line each.
- **The barracks** (`guard_barracks.tscn`, `BarracksDecor`): the hangar's
  ribbed vault, bunks, lockers, a stove, lamps. **Wyr's squad**, the pair
  from the Prologue's road ambush (same looks and voices), named **Corin**
  (who shouted for help) and **Dace** (who was hurt, "It's not deep"),
  sat over cards: two lines each the first time, one after; Aurora has a
  word about Dace. **Wyr's bunk** (the blue blanket, at the west end):
  "Rest a while" heals HP, free; the pouch and saving stay the Inn's.
- All the new lines are drafts (`docs/lines-to-review-geldast.md`).
- Test: `_guard_base` (the doors both ways, the Captain, Brask's topics and
  keys, the Guards, the drill, the squad, the bunk's rules).

## Geldast, part 4: the shops and the Inn (9 Dec)

- **The shops** (`ShopWindow`): talking to Hedda, Tobin or Mirelle plays
  their line, then opens their shop. Buy / Sell / Leave on the left; the
  list with prices in the middle (red when Wyr can't afford it, "Owned"
  when Wyr has it); on the right Wyr's stats now and with the highlighted
  item on (up green, down red) and its description; Marks at the top.
  Bought gear asks "Put it on now?" (an accessory goes in a free slot).
  Each shop buys back only its own kind, for **half the price**, never
  what's worn, never the Guard's issue gear (no price).
- **The stock** (Thiago, 9 Dec, as drafted; descriptions are drafts):
  Hedda: Rebar Blade (Str +3) 280, Springsteel Sword (Str +5, Spd +0.2)
  520. Tobin: Signplate Mail (Def +3, Res +1) 240, Door-Panel Plate (Def
  +6, HP +15, Spd -0.2) 480. Mirelle: Bottle-Cap Charm (Luck +2) 120,
  Glass-Bead Bracelet (Res +3) 200, Watch-Face Pendant (Spd +0.3) 220,
  Somebody's Key (HP +15) 260. The Prologue's finds sell too: Salvaged
  Plating 180, Miner's Token 150 (priced 360 / 300).
- **The Inn**, The Sleeping Engine: Pell's line, then **Stay the night (30
  Marks)** (the screen goes dark a moment; HP healed, the pouch refilled to
  a full kit, **AP untouched**; a lost fight comes back to the inn), **Sign
  the book (save)** (the three slots, free), or Nothing. Too few Marks:
  Pell says so (draft) and asks again. Pell counts as a save point, so the
  menu's Save works standing at her.
- Tests: `_shops` (prices, buying, refusals, putting it on, selling rules,
  the night, the book); `_geldast` leaves the shops it opens.

## Geldast, part 3: the goodbye and the Journal (9 Dec)

- **The goodbye at the Academy's door** (Thiago, 9 Dec: right after the
  audience, so the Journal can't be missed): the Captain and the machine
  gone, Albert and Merlowe wait by the Academy's door with packs on their
  backs. The lines from the design (Merlowe: "There's our keeper..."; the
  notebook, "I've ruled the pages for you"; Merlowe's Potions, "For when
  the reports get exciting"; "Come back, Wyr. That's the whole request").
  **"Received the Journal."** and **"Received 3 Potions."** The door
  swings open, they go in, it shuts; Aurora: "I'll miss them. ...Is that
  strange?" (flag `geldast_goodbye`). Talking to the shut door afterwards:
  an Aurora line (draft).
- **The Journal** (`Journal`; a page in the field menu, its row under
  Status once Wyr has it, flag `journal`). Three tabs, Left / Right; Up /
  Down for the entries, the picked one's words on the right:
  - **Goals:** what to do now, from the story flags (before the audience:
    to the Castle; after: south to the Fields, the shops and the Inn, the
    Harbor closed).
  - **Reports** for the Queen: one per ruin, in Wyr's plain words, added as
    each ruin is done. The first: the Coal Mines of Geldast.
  - **Story so far:** Albert's notes, a little dry, one per chapter
    reached (eight so far, the coal mines to Geldast).
  All the Journal's words are drafts for review
  (`docs/lines-to-review-geldast.md`).
- The menu's rows are a little closer together (46 px apart, was 52) so
  eleven fit.
- Tests: `_journal` (the tabs, entries unlocking with the story, goals
  changing, the row only once owned, the page's keys); `_castle` checks
  the goodbye, the Journal and the Potions, the door shut after;
  `_field_menu` and `_menu_repeat` follow the new rows.

## Geldast: Tobin and his shell; no narration in the audience (9 Dec)

- **The armadillo's shell** (Thiago, 9 Dec): a dome of plates on the back,
  over the clothes, bands across it following its curve, a rim at the
  bottom (`Npc._shell`). **Tobin** now stands at his containers with his
  approved line ("Yes, I've heard it. No, I can't sell you mine."), his own
  voice.
- **The shopkeepers face the street** (they had their backs to it), and
  Mirelle stands behind her table (she was inside it).
- **The audience's two narration lines are cut** (Thiago, 9 Dec): no "(A
  murmur runs round the court.)" or "(The cursor stops blinking.
  Silence.)" in the box. The court's murmur is shown instead (the guards
  turn to look at the machine, a pause), and the silence after the screen
  stops is held longer.
- Tests: `_castle` checks no narration lines; `_geldast` checks Tobin's
  line, the species, and that every keeper faces the street; `_npc` the
  shell.

## Geldast, part 2: the Castle and the audience (9 Dec)

- **The throne room** (`castle_throne.tscn`, `CastleDecor`): the top floor
  of the half-buried Ancient tower, its own top broken off and open to the
  sky. Windows all round (some panes gone, steel ribs over the broken
  edge), the Kingdom's banners, a carpet up to a two-step dais and two
  thrones (old high-backed seats, draped), guards along the walls, the
  Academy's door in the west wall (shut till the next part). A glass panel
  in the floor looks down the tower: floors dropping away into the dark, a
  lamp here and there. The hangings use a muted royal blue.
- The town's **north gate** now leads up to the Castle; the throne room's
  stair door leads back down.
- **The audience** (plays once, sets `geldast_audience`; the script
  Thiago approved, `claude/geldast-audience-script.md`): the Captain
  presents Wyr; Albert and Merlowe wheel in the Academy's machine (a
  salvaged screen in a wooden case, mismatched keys, a hand-cranked
  generator); a cable to the core, Merlowe cranks, the screen flickers
  green. **Aurora's lines are typed on the screen** (Thiago: typed words,
  not balloons), letter by letter in a monospaced green, a cursor blinking;
  Confirm moves on as with any line (`CutsceneUI.off_screen`: the line runs
  as usual but isn't drawn in the box). The vault: the core goes into the
  Academy's padded case, its light out, the screen stops mid-word ("WYR, I
  CAN'T SE"); back on the bracer, "THERE YOU ARE." The split, the King
  makes Wyr her keeper, the purse (**400 Marks**, "Received 400 Marks."),
  the transport promised. Afterwards the Captain, the scholars and the
  machine are gone (their goodbye at the Academy's door is part 3), the
  King and Queen stay on their thrones with a line each (draft).
- **New species** for named people only (`Npc.NAMED_SPECIES`, never picked
  at random so no random townsperson's look changes): **lion** (a mane,
  a tufted tail), **snow leopard** (pale, spotted, a thick tail),
  **armadillo** (a long snout, a banded plate and tail), **fennec** (huge
  ears). Mirelle is a fennec now. **King Aldric** (`Cast.KING`, an old lion
  in a crown) and **Queen Isolde** (`Cast.QUEEN`, a snow leopard with a
  circlet). New hats: crown, circlet. Voices: aldric, isolde, screen.
- Tests: `_castle` (the door up, the whole audience and its screen lines
  typed on the machine and not in the box, the core off and back on, the
  purse, nothing about Pandora, no replay); `_npc` and `_face` build the
  new species too.

## Geldast Castle Town, part 1: the town and the arrival (9 Dec)

The first part of Geldast (the design: `claude/geldast-design.md` in the
project), reachable only from **Chapter Select** for now ("Geldast: the
Castle Town"; the Prologue's end card still goes to the title, Thiago 9 Dec:
not ready for external play-tests).

- **The town** (`geldast_town.tscn`, `GeldastDecor`): built from the
  Ancients' leftovers. The main street north (the Castle road) to south (the
  gate to the Southern Fields), the cross street west (the Harbor) to east
  (the Royal Guard Base); a plaza with the old-tyre well, benches and the
  crane with its working platform. The shops: Hedda's weapons in a city bus
  (forge at the back), Tobin's armour in two stacked containers with a
  hand-cranked lift, Mirelle's charms in a car with its boot open, Pell's inn
  The Sleeping Engine in three train carriages. Houses in a plane's halves
  and in containers, car shopfronts, a ruined wall as a house's back. A town
  wall of sheet metal and car hulls. Beyond the north wall, the Castle: an
  Ancient tower sunk to its middle floors, its top broken off, the
  Kingdom's banners over its glass.
- **The arrival** (plays once, flag `geldast_arrival`): the transport rolls
  in through the south gate; Albert, Merlowe, the Captain and Wyr step
  down; Aurora sees what the town's made of; the tower; the Captain sends
  them north. Then the three walk ahead and wait at the north gate. Lines
  drafted for review: `docs/lines-to-review-geldast.md`.
- **Before the audience** (Thiago, 9 Dec: no wandering far from the
  objective): invisible walls down the main street, so the only way is
  north; the keepers and the Harbor are out of reach and quiet. The gates
  not built yet (Castle, Fields, Guard Base) are barred, their guards say
  so. Once `geldast_audience` is set (the next part), the walls go and the
  keepers talk.
- **People:** Hedda (badger), Mirelle (fennec), Pell (bear) at their shops
  with their approved lines, Warden Osk (otter) at the Harbor barricade
  with his three talks and Aurora's line after the slip (once, flag
  `osk_slipped`); guards at the gates. Tobin waits for the armadillo.
  New voices: hedda, mirelle, pell, osk.
- Music: "relief" for now (Thiago picks a town track later).
- Test: `_geldast` (the arrival's lines and staging, Wyr alone, the street
  walls hold, the keepers quiet before the audience and talking after,
  Osk's three talks and the slip once).

## The debriefing: Wyr holds out the bracer (9 Dec)

Aurora's core never comes off Wyr's bracer now (Thiago, 9 Dec: off it she
goes quiet, which the audience in Geldast will show). So in the fuselage,
at "Here, sir.", Wyr holds the arm out over the table to show the Captain
the core on the bracer, instead of unclipping it onto the table; the
Captain leans in to look at it there, and Wyr lowers the arm after "And you
walked out of a coal mine with one strapped to your arm." The lines are
unchanged. (`Debriefing._show_bracer`; the core-on-the-table code is
gone.) `_debriefing` checks the bracer is held out.

## The Guard's Sword and Plate (9 Dec)

Wyr's starting gear is the **Guard's Sword** and the **Guard's Plate**
(Thiago, 9 Dec; it was "Imperial", from the old Empire): standard Royal
Guard issue. The item ids stay `imperial_sword` / `imperial_plate`, so
saves keep them equipped. `_equipment` checks the names.

## Penses and Old Minds (9 Dec)

What Aurora is, to Haidran (Thiago, 9 Dec; it was "relic"): the Crown's
scholars call such things **Penses** (from the Portuguese *pensar*, to
think: "things that think"), everyone else **Old Minds**. The Captain now
says "The scholars call them Penses: things the Ancients made that think.
Everyone else says Old Minds.", and the question is "What is she? An Old
Mind?". (The opening's "old relics" stays: it means anything dug up.)

## Marks, the currency (9 Dec)

"Credits" are now **Marks** (Thiago, 9 Dec), in name and in the story: the
Ancients' own coins, dug out of the ruins. Nobody alive can make them
(nobody can match the metal or the stamping) and every kingdom finds the
same ones, so they're good everywhere and no king can cheapen them; named
for the markings on them nobody can read. Found in chests (the cave's 40,
the junction's 60).

- `FieldState.marks` (was `credits`), the field menu's "Marks", "Found 40
  Marks." from a chest. Saves keep them under "marks"; a save from before
  still loads its "credits" as Marks. The two chests keep their ids, so a
  chest opened in an old save stays opened.
- Test: `_field_menu` checks Marks save and load, and that an older save's
  Credits come back as Marks; `_equipment` checks the chest's 40 Marks.

## Wyr's sword arm hangs like the other one (9 Dec)

Thiago: "the arm that holds the sword" always looked wrong with the sword
put away, ever since the start. The cause: that arm is *modelled* bent
round the sword (the battle model): the upper arm tilted 25° forward, the
elbow and fist set forward, the forearm angled. No turn of the joints can
make a bent arm hang straight, so every offset tried (6 and 8 Dec) only
moved the bend about. Now, with the sword away, the arm's pieces (upper
arm, elbow, forearm joint, forearm, fist) are laid out as the left arm's,
mirrored, and put back exactly as they were when the sword comes out
(`Actor._sword_arm_hanging`). Standing, walking, sitting and fidgeting
then work as for anyone.

- Taken out with it, as no longer needed: the sword-away arm offset
  (`SWORD_ARM_EMPTY` is now empty), Wyr's own seated arm
  (`SEATED_SWORD_ARM`) and Wyr's own head scratch (`SCRATCH_KNIGHT`):
  all three were working round the bent arm.
- Test: `_sheathe` checks the pieces mirror the left arm with the sword
  away, and are back as built when it's drawn.

## The balloon's tail; Wyr's shield-strap reach (9 Dec)

- **Speech balloons:** pushed down onto the speaker (no room above their
  head, near the top of the screen), the balloon's tail pointed up
  through the words. Now it's only as long as the room under the box
  allows (up to 18 px, narrower when short), and gone when there's under
  6 px (`CutsceneUI.TAIL_MAX` / `TAIL_MIN`). Test: `_balloon_tail` (new).
- **Wyr's idle "shield strap check"** (the right hand up to the strap at
  the left shoulder) still played after the shield broke in the Ruins:
  the right arm up at the shoulder, reaching for nothing. With the shield
  gone, Wyr glances at Aurora on their arm instead (`IdlePoses
  .BRACER_GLANCE`). `_field_idle` checks it.
- `docs/lines-to-review-ending.md` (new): every line from the tent to the
  end card, for review, with a few notes.

## Cutscenes: speakers hold still; the tent's camera (8 Dec)

- **No idle fidgets for anyone with a part in a cutscene** (Thiago: they
  broke the scenes). Whoever speaks in a scene stops picking idle poses
  (scratching, shifting, stretching...) until the scene ends
  (`IdlePoses.STILL`, set by `FieldScene.say` in letterboxed scenes, and
  by the opening's lines). Chats with people on the field (no letterbox)
  keep them, as before. Heads still turn to whoever speaks.
- **The tent's shots** (Thiago: anything, as long as nothing from the
  waist down shows the legs through the cot): wide, low behind Wyr's
  pillow (it hides the legs; Thiago's tip), and close, from the aisle in
  front, head and shoulders only. Wyr's lines (and "I'm sorry, Wyr.") on
  the close one, Aurora's on the wide one (`Debriefing.TENT_SHOTS`).
- Tests: `_field_idle` checks a speaker in a scene doesn't fidget;
  `_debriefing` checks the Captain holds still while he speaks.

## The tent, Wyr seated, the fuselage door (8 Dec)

From Thiago's look at the new scenes:

- **The tent is bigger:** wider (4.8 m), taller (3 m at the ridge) and
  longer (5.6 m), with the cots moved out. The camera was clipping through
  the canvas.
- **Wyr sits on the cot properly:** on top of the blanket (it's 0.51 m up,
  and they sat at 0.45, so their legs went through it), hips 10 cm inside
  the edge so the legs come down in front of it, feet on the ground.
- **Wyr's right arm.** The weird arm was the head-scratch fidget (standing
  or seated): on Wyr (the big pauldron, the arm built for the sword) it
  threw the hand out to the side, level with the head and nowhere near it.
  Wyr now has their own (`Actor.SCRATCH_KNIGHT`): the elbow in, the hand
  up behind the head. And seated with the sword away, the right arm rests
  with the hand on the knee (`Actor.SEATED_SWORD_ARM`). `_field_idle`
  checks Wyr gets their own scratch.
- **The fuselage door shuts.** After "Close the door. Sit, if you like. I
  won't." Wyr steps over and pulls it shut (the sound, the daylight gone),
  then goes back to their place. The inside now has the door itself,
  hinged, swung outside until then.

## In the tent: Wyr asks Aurora about the door (8 Dec)

Thiago's idea, lines approved the same day. After the Captain's word at
the fire, Wyr goes into the soldiers' tent (its inside, `DebriefSets
.tent_inside`: canvas slopes, a lantern turned low on the ridge, three
cots, two soldiers asleep with their eyes shut, packs, the flap shut on
the night; the fire heard through the canvas). Sitting on their cot, Wyr
whispers to Aurora: was it her who opened the Mysterious Door? It was. She
doesn't know exactly why; something told her to let them in, and she
didn't want to be found by someone who'd only sell her. She couldn't stop
the machines, only open doors and watch. She says sorry. "Sleep. I'll keep
watch." Wyr lies down, the lantern dims, fade to the morning.

- It answers the door's broken "Access granted" and the hunters' week of
  trying (`mine2_decor`), and fits her "Old ones." at the service door.
- Aurora's "Rest, Wyr. Tomorrow awaits us." at the fire is dropped
  (Thiago): she has the tent's last word.
- Tests: `_debriefing` checks every tent line, once; `_ending` and
  `_shotending` check the tent talk and that the old line is gone.

## The Prologue's ending: the Captain's debriefing (8 Dec)

The Prologue no longer stops at the camp night. Thiago's idea, with the
script approved on 8 Dec (`claude/prologue-debriefing-script.md` in the
project):

- **The night:** after Aurora's "Rest, Wyr", Wyr walks to the soldiers'
  tent by the fire, and the screen fades. Then it's **the morning**: cold
  and grey, the fire out with a thread of smoke, and a guard yawning at
  the mine. Wyr walks to the Captain's fuselage and the door swings open.
- **Inside the fuselage**, built for the first time (`DebriefSets`): a
  ten-sided tube matching the outside, but roomier (bigger on the inside,
  so the Captain can come and go behind his table). It has a map table with
  Geldast marked, a hanging lamp, crates, a cot, the tarp over the broken
  end, and daylight in the door. It's lit dim, by the lamp and the windows.
- **Memory panels** (`MemoryPanel`, `DebriefPanels`): as Wyr tells it, six
  live 3D comic-style panels slide in over the scene. Each one is a real
  room of the Ruins in its own world, re-staged (the stairs and their lamp,
  the sorting floor's automatons rolling, the machine through the wall, the
  fall, Aurora's light, the machine gone dark), with the field's wall
  cutaway and a slow camera drift. They have a cream paper border, an ink
  line and a drop shadow, and are tilted, alternating a little. Each new one
  pushes the one before off to the left as it slides in (stacked, the one
  behind only showed as a sliver under the new one). The Captain reacts
  behind them. Wyr's lines run along the bottom while a panel's up.
- **Aurora's core on the table:** Wyr unclips it from the bracer (the
  bracer's core and glow go out), it pulses slow, and the Captain leans in.
  It goes back on the bracer before Wyr leaves.
- **The questions:** three, each once, or "That's all" at any time.
- **The hunters:** the Captain has two or three lines if they were sent to
  the camp, and different ones if they were let go. If neither, nothing.
- **The transport:** the tread bus comes in up the road (the way it left
  in the opening, backwards) to the scholars waiting with their packs while
  the camp packs up. "Mount up. We ride for Geldast." Everyone boards; the
  bus pulls out east and through the gate, and the camera holds on the
  mine. Aurora's last line, then "End of the Prologue".
- **Jump to a chapter** has "The morning: the debriefing" (flag
  `prologue_morning`).
- **The Morath Empire is now the Geldarian Kingdom** (Thiago, 8 Dec), in
  the lines (Gritt: "The Kingdom's camp?", Albert: "We're with the
  Kingdom."), the gear descriptions, the code (`Npc.KINGDOM_BLUE` / `_RED`
  / `_DARK`) and the docs. Albert and Merlowe are now the Crown's scholars
  from the Academy at Geldast, with Wyr as their escort
  (`prologue-design.md`). The opening's "entire Empires have laid waste"
  stays: it's about the world's past, not the Kingdom.
- Tests: `_debriefing.gd` (new) plays the night through to the title three
  times: the hunters at the camp asking every question, let go asking one,
  and neither saying "That's all" at once. It checks every panel shows,
  the core goes on the table, the transport comes, each question is
  answered once and leaves the list, the hunters' lines match, and no
  "Empire" is said. `_prologue_run` and `_prologue_paths` now play through
  the morning. `_ending` and `_shotending` end where Wyr turns in.

## Five fixes from Thiago's play-through (8 Dec)

- **Plate chamber: a wire mesh behind the bars.** A marble could roll
  straight between the bars (the gaps are 38 cm; a marble is 12 cm), which
  skipped the puzzle and didn't explain why the hole and the groove were
  needed. A fine iron mesh now sits just behind them, seen through, solid
  to marbles. `_minefloor2.gd` checks a marble between two posts meets it.
  And (Thiago: "the grooves as well") an iron grate over the groove all
  the way round the room, the funnel left open, so the only way in is the
  hole at its start. One textured strip per straight run (the groove is
  about 87 m); `_minefloor2.gd` checks every stretch is covered.
- **Sorting floor: the round automatons stay on their grooves.** A marble
  knocked them its own way, up to 55 cm off the groove. Now only the part
  of the knock along the groove counts: hit side-on, one just stops; hit
  at an angle, it's pushed along its lane. Sorting one onto its plate is as
  forgiving as before (near its spur, not hit back the way it came; judged
  by the marble's own direction). `FieldEnemy.knock_along_track` (the
  sorting floor's three only; the intake's keep their leniency).
  `_sorting.gd` checks both.
- **Storage Hall: the sentries stop while the lever's pulled.** Every
  enemy in the room holds still, sight and all, until the gate is down,
  then carries on (each as it was). For any lever. `_equipment.gd`.
- **Fights: shelves, bars, pillars and gates are solid.** No room had
  tagged anything as a fight obstacle, so fighters walked through all of
  it. Now every solid box standing in the fight's area counts (walls and
  floors aside); a long one, like a shelf or a run of bars, becomes a row
  of small round obstacles along it. A gate that's been lowered doesn't
  count. Storage: 66 (four shelves, the gate's bars); the intake: its
  pillar and the alcove's frame. `_equipment.gd` checks a shelf is a row
  end to end and the sunk gate drops out.
- **The hunters put their weapons away** once their fight's over, and
  while carrying Tamsin (in the mine and at the camp). Sheathing didn't
  work on them at all: they're built figures with no named weapon. Now
  whatever such a figure holds goes away: Gritt's shield and Vessa's bow
  on their backs, Gritt's sword at his left hip, and back in hand when
  drawn. `_hunters.gd`, `_tamsincarry.gd`.

## Checked: what the game writes to disk (7 Dec)

- Thiago asked after a Reddit thread on an app writing 148 GB of debug
  logs. Checked every file the game writes and every line it prints:
  - **Logs:** a whole Prologue play-through prints about 50 lines (each
    fight's start, turns, results); nothing prints every frame. Godot
    keeps its own last 5 log files and deletes older ones.
  - **Saves** (settings, keys, the Arts book, Boss Rush progress,
    Prologue slots) are written only when something changes, never on a
    timer.
  - **Play-test reports:** one small file (about 4 KB) per Boss Rush or
    field fight, plus a line in `playtests.csv`. Never deleted: about 4 MB
    after a thousand fights.
- Nothing needed changing.

## Hands stay on the staff (7 Dec)

- **Breathing no longer sways the staff users' arms during a two-handed
  move** (Thiago: yes to the fix). The idle breath nudges each arm a
  degree or two, each its own way, and with the staff in both hands that
  pulled them apart: the Mage's left hand came 1 to 12 cm off her staff in
  Energy Blast, depending on where her breath was. Now, for the Mage and
  the Cleric (Albert's and Merlowe's bodies), the arms stop swaying while
  a move's sequence has both arms in it; the arms' resting bend stays (the
  moves were made on top of it), and the head, chest and the rest still
  breathe.
- (A first try took the whole resting pose off the arms, not just the
  sway: Meteor's hands then sat 6 to 12 cm apart and Ice's staff dipped
  into the floor. Only the sway goes now, and Ice is as it was.)
- `_mage_moves` and `_cleric_moves` pass on every seed tried (twelve and
  four); `_mage_moves` was one of the two tests still failing now and then.

## The junction's line once the party's in; the AI dodge test (7 Dec)

- **The junction:** Merlowe's "That shutter's not moving..." waited only
  until Wyr was 0.8 m into the room, so the balloon came up over the party
  still standing in the dark doorway (found on the screenshot tour). It now
  waits until Wyr is near the middle and everyone is inside.
  `_prologue_run.gd` checks there's no line in the doorway and that it
  comes once they walk in.
- **`_aidodge` failed now and then:** the test put the Cleric at a random
  spot in the Golem's Smash, sometimes right at the edge of her reach. She
  isn't held, so one step of walking put the Golem in reach and she
  attacked before the test could check her dodging. The spot now has to
  stay out of reach even 1.5 m closer. Twelve seeds, all passing. (The
  game was fine.) `_aijog`, `_ragdoll`, `_ragdoll_getup` and `_golemrocks`
  passed three runs each and are left as they are.
- `_sorting.gd` stood Wyr exactly 1 m into the junction for that line; it
  now walks everyone to the middle.
- Still failing now and then in the full suite (both pass alone):
  - `_mage_moves`, Energy Blast: the Mage's left hand drifts 1 to 12 cm
    off the staff depending on where her breathing is (eight seeds; two
    over the 12 cm limit). A real but small gap, for a moment in one
    spell. Not changed yet.
  - `_aijog`: the Knight jogging on the spot, counted in frames, goes
    over its limit when the machine is busy.
- Checked: the thinking idle pose put the Archer's arm a little into her
  body (seen in `_archer_moves`), but the Archer's body never appears in the
  Prologue, the only place idle poses play. Nothing to change.

## Thiago's line review, first pass (7 Dec)

- Six lines changed (Thiago):
  - The opening, Albert: "They've been digging there for ages. I'm
    surprised the whole thing hasn't caved in." (no "Ah, the supposed
    ruins beneath the old coal mines?" before it)
  - The opening, the Captain: "...Everyone knows their assignments.
    Dismissed!"
  - The Quartermaster: "Nothin' to it! Bring yourselves back in one piece
    and we'll call it even."
  - The night, the Captain: "...You got them out, and you came back.
    Excellent work."
  - The night, Aurora's last line: "Rest, Wyr. Tomorrow awaits us."
  - The air shaft, Albert: "And a rope... cut through..."
- **The cart push is gone** (`MineDecor._push_cart` and its two lines):
  the cart was made unmovable from both sides on 23 Nov, so it could never
  play.
- `docs/lines-to-review.md` (now 217 lines) and `docs/prologue-design.md`
  match. Tests: `_ending.gd` and `_shotending.gd` look for Aurora's new
  last line; `_intro`, `_camp`, `_minefloor1` and the whole-Prologue run
  pass.

## Quit to title asks first (7 Dec)

- **Quit to title** (Thiago: so players don't leave by accident and lose
  their progress), in the field menu and the pause menu in fights: the
  first press only asks, in red: "Press again to quit to the title.
  Anything since the last save is lost" (the field menu), with the error
  sound. A second press quits. Moving off the row, choosing anything else,
  or closing and reopening the menu takes it back. (The same way as
  Forget Arts on the title screen.)
- Tests: `_field_menu.gd` (asks, moving off and choosing something else
  take it back, twice goes to the title, unpaused), `_options.gd` (the
  pause menu asks, takes it back, never armed on opening).

## Options in sub-menus; Quick Save and Quit on the field menu (7 Dec)

- **Options** (Thiago: in an order that makes sense, sub-menus allowed):
  the first page is Display, Sound, Camera, Battle, then Controls, Debug
  and Back. Display: Screen filter, Renderer (Windows). Sound: Master,
  Music, Sounds. Camera: speed, mouse sensitivity, invert. Battle: Command
  timing, Party AI, Move details. Each page has a heading in the pause
  menu; Back (or Esc) returns to the row that opened it.
- **Controls** on the title's Options: "Show the controls" (the key table)
  and Change Keys. Both left the title list, which is now New Game, (Load
  Game), Boss Rush, Tutorial, Round Select, Options, Quit. In the pause
  menu and the field menu's Options it's Change Keys straight away (the
  key table is a title page). The battle pause menu loses its own Change
  Keys row: Resume, Command List, Options, Restart fight, Quit to title.
- **The field menu**: Quick Save (refused mid-scene, "Can't save right
  now") and Quit to title are rows of their own now, after Save and at the
  end; the field Options page holds only settings.
- Code: `Settings` names every setting (`GROUPS`, `row_text`,
  `note_text`, `change`); the flat `option_rows()` / `change_option()`
  stay, in the old order.
- Tests: `_options.gd` (every page, both menus, back onto the right row),
  `_field_menu.gd`, `_prologue_save.gd`, `_prologue_paths.gd` (Quick Save
  from the field menu), `_pausekeys.gd`, `_pad.gd` (one more Back).

## Debug switch for the chapter list (7 Dec)

- **Options > Debug: On / Off** (Thiago), off by default, the last row
  (after Renderer on Windows), in the title's Options and the field
  menu's. Saved with the other settings (`[debug] on`).
- The New Game page's "Jump to a chapter (testing)" only shows with Debug
  on, so players in 1.1.0 just see Start the Prologue and Back.
- Tests: `_newgame.gd` (the page with Debug off and on, the row switching
  it), `_mousekeys.gd` and `_options.gd` (the row counts, Debug last).
- Losing to the intake sentry still sends you back to Floor 1's terminal
  (Thiago: not a long walk; fine as it is).

## The Prologue's other paths; two unreliable tests fixed (7 Dec)

- **`tests/_prologue_paths.gd`**: the ways through the start-to-end run
  doesn't take, each started from a chapter and played on with the game's
  own scenes:
  - the hunters left alone till Wyr walks into their lamplight, then let
    go (out by the air shaft), and on into the ruins;
  - losing to the intake sentry: back at Floor 1's save point on full HP,
    the walk back, the intro not replaying, the sentry behind its panel,
    the alarm setting it off, and winning this time;
  - Quick Save from the menu (refused mid-scene), out to the title, Load
    Game, the Quick Save slot: same spot, same flags;
  - the night at the camp with the hunters let go (no hunters there), to
    the title.
  All four pass; nothing needed fixing.
- `_prologue_run.gd` takes a `SHOTS=<folder>` setting: it then saves a
  frame on coming into each room, at the start of each fight and every few
  lines of each scene (a review tour; needs a screen, e.g. xvfb-run).
- **`_steer` failed every run**: the hold that opens the steering picker
  is timed on the real clock, and headless frames run faster than that, so
  the test let go too soon. It now waits in real time. The game was fine.
- **`_archer_moves` failed now and then**: as a shot ended, the Archer
  could start an idle fidget (the thinking pose) on its own random timer,
  and the test counted that pose's arms against the move. It now only
  judges the move itself. The same fidget, starting in the frame between
  two moves, once threw off `_mage_moves` (the staff's hands), so the
  figures in all five `_*_moves` tests now have their fidgets off.
- Full suite: 129 tests, every one passing (`_steer` included, for the
  first time in a while).

## The whole Prologue in one run (7 Dec)

- **A start-to-end test** (`tests/_prologue_run.gd`): New Game, the opening
  skipped after its first line, then every room in order, each left through
  its real door: the camp, both mine floors and the plate puzzle, the
  hunters (sent to the camp), the compound, the sorting floor, the Haywire
  Automaton, the shaft, the reunion and the night at the camp, to the end
  card and the title. It saves at both terminals; at the compound one it
  wipes the story, loads slot 1 and checks every flag, the marbles and the
  pouch come back. Fights are won for it; everything else is the game's own
  scenes and triggers. About 7 minutes of play.
- **Fixed, found by it**:
  - Leaving the plate room in the second after the last plate went down
    started the "Something moved" scene as the room swapped. The scene was
    cut off with the room, and the party was left frozen in the hall. The
    scene now waits for you to still be there; the shaft's scene with
    Aurora has the same guard.
  - A cutscene walk to where someone already stood made an empty animation
    (an engine error in the log). It now finishes at once.

## Every Skill Path node works; turning in place in the opening (7 Dec)

- **The rest of Wyr's Skill Paths** (Thiago): every node now does what it
  says in fights, including the ones past the Prologue's reach (they can't
  be taken in the Prologue yet).
  - **Bulwark**:
    - Retaliate: Braced, a Parry makes the bar's first Slash free.
    - Shield Wall+: the barrier is 20%.
    - Guardian's Poise: Brace costs 10 AP.
    - Martyr's Call: while Taunt is up, each strike on Wyr raises max AP
      by 3, at most +30 per Taunt.
    - Holdfast: Guard Strike halts for 0.8 s.
    - Provoking Blow: Guard Strike's aggro lasts 2 turns.
    - Bedrock: Braced, Wyr can't be knocked back.
    - Unyielding: once a fight, above 25% HP, a hit that would down Wyr
      leaves them at 1 HP.
    - Last Bastion: once a fight, Wyr steps in front of an ally about to
      go down and takes the hit at half damage.
  - **Edge**:
    - Momentum: +5% per Perfect so far in the combo, up to +40%.
    - Executioner: +30% damage against enemies under 30% HP.
    - Sunder: Smash and Crusader's Edge fill a quarter of a Stagger bar.
    - **Blade Oath** (new Ability, 30 AP): the next Art this turn costs
      10 less and can't be Countered.
    - Unbroken Line: an all-Perfect Crusader's Edge gives 20 AP back,
      once a turn.
    - Heavy Hand: Smash always knocks back 6 m.
    - Clean Cuts: Double Slash gets a third hit at 0.6x.
    - Battle Rhythm: after a Parry, the next combo's opening hit is
      Perfect by itself.
    - Relentless: after an all-Perfect combo, the next turn comes 25%
      sooner.
  - **Oath**:
    - **Rally** (new Ability, 30 AP): allies within 6 m get 10 more AP
      when their next turn starts.
    - Vigil: Light Heal lifts downed allies within 3 m back up at 10% HP,
      once a fight each.
    - Shared Brace: Brace also lands on the nearest ally.
    - Warm Hands: Light Heal heals 25%.
    - Banner: while Wyr stands, Perfects raise max AP by 2 more.
    - Mending Wall: Shield Wall clears one ailment (burning, off balance,
      chilled or pinned).
    - Lasting Wall: Shield Wall's barrier stays until it's broken.
    - Watchful: Taunt lasts a turn longer.
    - Second Oath: a Potion Wyr gives an ally heals Wyr by half as much.
    - Sworn Shield: allies within 3 m of Wyr always take 15% less.
  - Party AI uses Wyr's Abilities as the paths change them.
- **Turning in place in the opening** (Thiago, 6 Dec, for every scene): on
  the transport, the Captain turns round on the spot instead of snapping,
  and the three turn to him the same way (`Actor.turn_in_place`).
- Tests: `_path_effects.gd` (new; every effect, and a real all-Perfect
  Crusader's Edge for Momentum, Battle Rhythm, Unbroken Line and
  Relentless).

## Enemy movesets: the Defective Sentry and the Haywire Automaton (6 Dec)

- **The Defective Sentry** (Thiago: it only had Swipe), the enemy you fight
  most, now has:
  - **Sight Beam**: a thin 8 m line down its sight, 12 magic damage, 1.6 s
    wind-up. It's picked when you're 3 m or more away, and it stops
    following you just before it fires.
  - **Lurch Charge**: a 6 m line it dashes down as it lands, hit or miss
    (stopped by walls, rocks and anyone it didn't hit). 11 damage, 1.3 s,
    and it knocks down whoever it hits. Middle range.
  - **Spin Sweep**: all round it, 2.6 m, 14 damage, a long 1.8 s wind-up.
    Only when two or more of you are in reach.
  - **Malfunction**: after any move, a 1-in-5 chance it sparks and
    freezes for 2 s (no moving, its bar stopped): a free opening.
- **The Haywire Automaton**, second part:
  - **Enraged below half its HP**: steam, its amber lens turns red and
    glows, a roar, and the word over it. Strikes wind up 25% quicker, and
    after a move there's a 40% chance it goes straight into the next one
    (never three in a row).
  - **Scrap Hurl** (new): it rips up a chunk of floor and throws it at
    whoever's furthest. A 2 m circle marks where it lands; 18 damage, 2 s.
    The chunk stays as a rock for 10 s, blocking the way and sight (cover
    from the Steam Jet). It's a reason not to hang back.
- New enemy skill options for these (`EnemySkill`): `min_gap` / `max_gap`
  (range), `min_reached` (crowds), `dash`, `leaves_rock_seconds`; and on
  enemies (`Combatant`): `malfunction_chance`, `enrage_below`,
  `enrage_windup`, `enrage_chain`. The movesets are in
  `prologue-design.md`.
- **The helmet scene** (Thiago: the sword was still in hand as it opened):
  Wyr puts the sword away before the shot comes up, not as it starts.
- Wyr's sword arm only hangs loose when nothing else holds it: a held
  pose (the helmet coming off) or a move has the arm as it was.
- For the play-test release: `docs/lines-to-review.md` (every Prologue
  line, scene by scene, for Thiago to go through), a draft 1.1.0 section
  in `RELEASES.md`, and `docs/prologue-playtest.md` (what testers should
  try, where the reports are).
- Tests: `_sentry_moves.gd` (new); `_haywire.gd` (five moves, enraged, the
  sword away for the helmet scene),
  `_intake.gd` (the Sentry's moves all soft).

## Idle poses; a status pop-up; formations; nobody walks through anybody; the barracks door; sentries on their track (6 Dec)

- **Idle poses** (Thiago): standing about, people brush the dust off
  their clothes, look around, think (a hand to the chin), or stretch,
  besides the old fidgets. Wyr, Albert and Merlowe each have one of their own:
  Wyr tugs the shield strap (on the arm, or at the shoulder with it on the
  back) and glances at Aurora on their arm; Albert takes his book off his
  belt, leafs through it and puts it back; Merlowe licks a paw and wipes
  it over an ear. People in scenes pick from these now and then. The party
  plays them on the field after standing still 6 to 10 seconds, and again
  every 9 to 15. Moving stops a pose at once (Albert's book goes straight
  back), as do a swing, a scene or a menu. Sitting or kneeling, only the
  hand-and-head ones (`scripts/cutscene/idle_poses.gd`). The stretch is the
  rarest: a quarter as likely as any other. The other classes
  get their own poses when they reach the field.
- **Weapons away after a scene** (Thiago: Albert and Merlowe kept theirs
  out): a scene that drew the party's weapons (the Haywire chase, say) puts
  them away when it ends, unless a fight starts straight after or the
  scene says there's danger.
- **Lying down means still** (Thiago): someone lying down no longer plays
  idle poses or talking gestures (Wyr put their hands behind their head).
- **The party at a glance** (Thiago): standing still on the field for 2
  seconds slides in a small box at the top left. It has a row each:
  name, Lv and HP, with a thin HP bar. It slides away when you move, and it
  doesn't show in scenes, menus or while the room's name is up
  (`scripts/ui/party_peek.gd`). The party has no MP; AP is per turn, so it
  isn't shown.
- **Formations** (Thiago): where there's room, the others walk spread out
  behind Wyr: with two, one back on either side; with three, a row behind.
  Where a place would be in a wall or off the floor, they go back to
  single file. The switch waits for a few checks in a row, so it doesn't
  flicker.
- **Nobody walks through anybody** (Thiago: Albert walked through Wyr):
  scripted walks plan their way round anyone standing in it, picking the
  shortest clear way past and going wider if needed
  (`scripts/cutscene/scene_paths.gd`). Anyone standing where a walk ends
  makes room. If there's no way round someone, the walker waits for them
  (if they're walking) or they step aside (if they're standing). The party
  gathering for a scene and `walk_party_to` plan the same way, people in
  the room included. In the assembly hall, Albert and Merlowe now run for
  spots that don't cross each other.
- **Facing the group** (Thiago): before the hunters' two scenes and the
  guards' briefing, the party walks to stand together facing everyone
  they're talking to, a talking distance away. Those they talk to turn to
  them (`FieldScene.face_group`). It's one brisk walk with everyone setting
  off together; the usual step-up beside Wyr is skipped there, since it
  made them walk twice (Thiago: it took a while).
- **Stuck followers** (Thiago: one got caught on the terrain): a follower
  that makes no headway for 1.6 s while well behind its place, or ends up
  over 9 m from Wyr, turns up on the trail just behind Wyr.
- **Wyr's sword arm** (Thiago: it still looked off): the arm is built to
  hold the sword forward, so with the sword away it bent at the elbow like
  a broken arm. With the sword put away it now hangs straight by the side,
  and goes back to the grip when drawn (`FigureAnim.relax`).
- **Nothing in hand while scratching** (Thiago's rule): anyone holding
  something (a lantern, a tool, a drawn weapon) only shifts their weight
  or looks round when idle. No scratching the head, stretching or other
  arm-swinging poses (`IdlePoses.hands_full`).
- **Turning in place** (Thiago): in scenes, people turn to face someone
  slowly, on the spot, with little steps round (up to 0.8 s for a full
  about-turn) instead of snapping. A walk into place waits for the turn
  before the talking starts.
- **The Haywire's grab** (Thiago): thrown against the wall, Wyr stays down
  until Aurora's space (they used to get up, then lie down again for the
  vision). The helmet scene stands them up as before.
- **Eyes on Aurora** (Thiago): in Aurora's space, Wyr looks at her the whole
  time she's there. Lying down, there's no glancing about.
- **The sword away** (Thiago): Wyr's sword is put away before the scene after
  the Haywire fight and before the reunion in the cave.
- **"New" by Skills** (Thiago): the field menu shows a yellow "New" beside
  Skills whenever there are Skill Points to spend.
- **The assembly hall's marks** (Thiago): coming in from any angle, the
  party first walks to its spot facing the north wall, so the scene's shots
  always work.
- **Weapons away after a fight** (Thiago): also when a scene starts
  straight after the fight; a scene with danger left can keep them out
  (`keep_drawn`).
- **The barracks door** (Thiago): the plane at the camp has a door. It
  opens for the driver coming out and shuts behind him; it opens for the
  Captain going in and shuts behind him (when he arrives, and at night
  after his word with Wyr). New sounds: `door_open.wav` and
  `door_close.wav` (synthesised). The window that sat over the doorway is
  gone (four along that side now). The doorway and the door follow the
  hull's curve in strips (a flat door hung off it), from a sill above a
  taller step.
- **The round sentries** (Thiago):
  - In the intake hall's scene they roll for the opening shot, then hold
    still on their track from the first line (one used to roll past the
    party mid-dialogue). The one that spots the party turns and is stunned,
    but doesn't roll off. They roll on once the fight starts.
  - A knock can push a sentry onto the plates beside its groove, at most
    0.55 m, never off the track. It rolls back onto the groove before going
    on (`FieldEnemy.on_track`).
- **The storage hall's lever** (Thiago asked for a switch for the caged
  chest: it already had one, on the west wall past the sentries, but it was
  easy to miss): a hazard-striped frame round it and a lamp over it, red
  and glowing while the gate's shut, green once it's open. The caged chest
  could still be opened through the bars: now it can only be opened once
  the lever's pulled (`_chest(..., locked_by)`).
- **A line keeps its form** (Thiago): a line that opens in the bottom bar
  stays there for the whole line when the camera swings round. A line that
  opens as a balloon stays a balloon. A speaker well out of frame as their
  line opens gets the bottom bar.
- Tests: `_field_idle.gd` (also stuck followers), `_scene_paths.gd`, `_track_slack.gd` (new);
  `_skill_paths.gd` (the "New"), `_haywire.gd` (kept down, eyes on Aurora,
  the sword away),
  `_camp.gd`, `_ending.gd` (the door), `_intake.gd` (held still),
  `_assembly.gd` (the marks), `_minefloor2.gd` (nobody through anybody),
  `_hunters.gd` (facing the three), `_equipment.gd` (the lamp),
  `_sheathe.gd` (lying still; weapons away into a scene).

## Held directions repeat in menus; the sword's angle; found things in a text box; mine props (6 Dec)

- **Hold to keep moving** (Thiago): holding a direction in a menu keeps the
  cursor going, keyboard or pad: the first repeat after 0.38 s, then every
  0.11 s, speeding up to 0.06 s (`scripts/ui/menu_repeat.gd`, one node made
  by the first menu). Only while a menu is up: the game paused (the field
  menu, Skill Paths, Equipment, the pause menu, the party picker), or the
  title screen, the Command List and the end screen while they show. Never
  in play (a held direction there is walking; a repeat would count as a
  spell code or a dodge). Repeats go straight to the menus, not through the
  input state, so nothing's ever left held.
- **The sword pointing at random angles** (Thiago): putting the sword away
  saved its angle in the hand at that moment, mid-swing too, and drawing it
  made that the new resting angle. Now the angle at rest is kept once, from
  the rest pose: put away and drawn any number of times, mid-swing or not,
  it comes back the same.
- **The Command List preview** (Thiago): Light Heal (Wyr's own) and items
  showed their effect on Albert. An Ability's effect lands on whoever it
  targets (the user's own on the user; an ally's on the ally; a party-wide
  one on both), items on the one using them, and the ally only stands by
  for Abilities that can reach someone else.
- **Equip and Unequip sounds** (Thiago): the Equipment window plays a
  short slide and two metal clinks, rising, when something goes on, and
  falling when an accessory comes off (`audio/sfx/equip.wav`,
  `unequip.wav`, made for the project: see `audio/CREDITS.md`).
- **Found things in a text box** (Thiago): opening a chest and getting the
  Marble Bag play the jingle and show a line in the text box at the
  bottom that waits for a press (`FieldScene.announce`): "Found the
  *Miner's Token*.", "Found *40 Credits*.", "Got the *Bottomless Marble
  Bag*." The name's picked out; no explaining what it does (that's for
  the menu).
- **Opened chests look open** (Thiago): the lid lifts off and is set down
  leaning on the chest's side, its dark inside showing; still that way
  when you come back.
- **A floating crate** in the cave (Thiago): the pile's fourth crate was
  lifted to sit on another but put down at a random spot, often in the
  air. It sits on the first one now.
- **Rocks at the walls' feet** (Thiago): they stood a little off the wall.
  Now each is sunk into its wall a little, on the floor, and belongs to
  the wall (gone with it when it's cut away).
- Tests: `_menu_repeat.gd`, `_mine_props.gd` (new); `_pad.gd` (a push is short now: held, it repeats), `_sheathe.gd` (no
  drift), `_equipment.gd`, `_minefloor2.gd`.

## Wyr's shield: the Empire's crest; the put-away move fixed (6 Dec)

- Thiago: something other than the yellow cross. The Knight's shield now
  carries the Morath Empire's crest: a gold eight-point star (two squares
  turned 45° apart, a stud in the middle) in a gold ring
  (`figure.gd`; `WyrGear._shield` knows the new pieces, so the fall still
  takes the whole shield, and it still goes on Wyr's back).
- Thiago: a glitch swinging after opening a chest, and Wyr's arm looking
  wrong. Drawing or putting the sword away swung the left arm backwards
  with the shield still on it, so for a moment the shield stuck out behind
  Wyr. Now the left arm only tucks in a little while the shield moves.
  (Checked: swinging at random moments for 40 s, the shield is always on
  the arm with the sword out and on the back with it away.)
- Tests: `_sheathe.gd` (the shield's pieces all move together).

## Equipment, Accessory Slots on the Skill Paths, chests and a lever (6 Dec)

Thiago's design: a Weapon, Armour and Accessories. Weapons and armour
are mostly stats (passives on them later, weaker than the Skill Paths'
and accessories'); accessories are the big customisation, passives that
aren't on any Skill Path. The Prologue's gear is stats only.

- **Accessory slots**: one to start. Each Skill Path has an **Accessory
  Slot** node on its main line (never a fork), about 10 points in, so it
  can't be missed; two of them count at most (three slots). Each path is
  23 points now (69 in all). Refunding a slot node takes off what was in
  it (`FieldState.fit_accessories`).
- **Items** (`scripts/field/equipment.gd`): Wyr starts with the Imperial
  Sword and Imperial Plate (no bonus: the class's own stats). The
  Prologue's finds: **Salvaged Plating** (armour: Def +4, Res +3, HP +12)
  and the **Miner's Token** (accessory: Luck +3, Spd +0.4). What's worn
  adds to Wyr's stats in fights and on the Status page
  (`FieldState.stats_of`). Saved with the game (worn and owned).
- **The Equipment window** (`scripts/field/equipment_window.gd`): the
  menu's Equipment row opens it. Slots on the left (the extra accessory
  slots shown locked: "Locked: Skill Paths"), what Wyr owns for the slot in
  the middle (with its stats), and on the right every stat now and with
  the highlighted item (up green, down red) and its description. Confirm
  puts it on; an accessory can be taken off. Albert and Merlowe greyed.
- **Chests** (`MineDecor._chest`): a low wooden chest with iron bands;
  Confirm by it: Open. The lid swings up, the jingle, and what's inside
  (an item, or Credits). Opened once (flag `chest:<id>`), it stays open and
  empty. In the cave: the **Miner's Token** and 40 Credits; in the
  junction: 60 Credits; in the storage hall: the **Salvaged Plating**, in a
  barred cage in the north-east corner by the way in.
- **A lever** (`MineDecor._lever_gate`): on the storage hall's west wall,
  past the sentries; Pull, and the cage's gate sinks into the floor (flag
  `storage_gate`).
- `docs/skill-paths.md` and the project's copy updated.
- Tests: `_equipment.gd` (new); `_field_menu.gd` (Equipment opens now).

## Physical and magic damage: every hit has a magic share (6 Dec)

Thiago: damage types kept consistent, split inside and combined when
needed. Every damaging move and enemy skill has a **magic share**, 0 to 1:
0 is physical (Strength, cut by Defence), 1 is magic (Magic, cut by
Resistance), in between is mixed: each part is worked out on its own and
they're added (`BattleArena.hit_damage`, `Combatant.mitigate_share`). What
makes contact decides it: steel, fists, arrows, bodies and rocks are
physical; energy, elements and light are magic.

- **The party** (`Moves.magic_share`): the Knight, the Archer's arrows, the
  Assassin, the Monk and the Cleric's Bash are physical; the Mage's spells,
  anything with an element, Holy Light and Divine Barrier are magic. An Art
  is the average of its moves: Smite (Bash + Holy Light) and Blessed Strike
  are half and half, Divine Judgment too; Judgment and Sanctuary are magic.
- **Enchant**: 30% of a physical hit turns magic, powered by the
  **enchanter's** Magic (Albert's, not the swinger's), cut by Resistance
  (`ENCHANT_SHARE`; the Skill Paths can raise it later). A spell is already
  all magic: nothing changes.
- **Enemies** (`EnemySkill.magic_share`; the old yes/no `magical` still
  read): the Bandit Arcanist's attacks, the dragon's breath and fire (its
  Burning Spike and Wings of Fire half and half), the Gale Maw's winds, the
  Gust Sprites, the Living Armor's Dark Bolt, Shadowflare and Doom Gaze and
  the Orc Shaman's Curse are magic; the Haywire Automaton's Steam Burst and
  Steam Jet are mixed (half and half); everything else physical. Revealed,
  a magic skill says "MAGIC" and a mixed one "MIXED" after its name.
- **Shown**: move details and the Command List say "Physical", "Magical"
  or "Mixed: 50% physical, 50% magic" and which stats count; the Status
  page's Magic, Defence and Resistance say which part they deal with.
- The Boss Rush (no stats) hits exactly as before: the parts add back up.
- Tests: `_damage_types.gd` (new).

## Play-test notes, 5 Dec evening: weapons away, two scenes, patrols, the boss's path (5 Dec)

- **Weapons away while exploring, everywhere** (Thiago): Wyr's sword in
  the scabbard at the left hip and the shield on their back, Albert's book
  on his belt, Merlowe's staff across her back (`Actor.stow_spot`,
  `SHIELD_ON_BACK`, `SHORT_STAFF_ON_BACK`). Drawing and putting away are
  moves (`Actor.draw_weapon`): the right hand goes to where it's carried
  (across to the hip, down to the belt, up over the shoulder), Wyr's left
  arm swings round for the shield, about half a second.
  - A fight starting: the party draws as the transition begins.
  - Back from a fight won or escaped: still out, put away after a breath.
  - A swing in the field: Wyr draws first (0.3 s), and puts it away 3 s
    after the last swing.
  - Scenes: drawn when the machine breaks into the assembly hall and when
    the sentry comes out of the intake's wall; Wyr's draws before the boss
    are the animated one too.
- **The intake as a scene up to the fight, showing how they work**: it
  opens on the round automatons rolling their circuit, the camera on the
  nearest, cones sweeping; then the one that stops turns its head and its
  sight cone swings round with it onto the party (`FieldEnemy.look_toward`;
  aimed at where Wyr is, not where they were).
- **The marble remark as a small scene** (puzzle room): the plates and bars
  from above, then low on the hole while Merlowe talks, the camera
  following the groove round the floor to its plate, and back to the party.
- **Storage room patrols**: the two walkers' points were laid out as if
  they faced east, but each was turned 90°, so one went through a shelf and
  the other out through the south wall. Now they walk the north and south
  aisles, clear of shelves and crates. New test `_patrols.gd` walks every
  patrol in every room and checks it stays on the floor, clear of anything
  solid.
- **The machine never walks into anyone** (assembly hall): it goes round
  along the north wall to cut off the door, the corner charge starts a
  beat later and stops shorter, and a safety net eases anyone out of its
  body (`MACHINE_CLEAR`). The test records the closest gap (1.2 m).
- **The reunion**: Wyr walks straight out down the middle of the opening,
  then straight on (the walking grid's bend grazed the wall).
- **The mine2 hall's groove** runs straight from the door, square to it
  (aimed at the other doorway it ran crooked).
- **Victory**: "The party is now Lv X" is gone; "Level up!" and the gains
  stay.
- **Sitting on the floor**: knees drawn up, feet near the body (legs out
  straight looked wrong). **Lying or sitting**: no standing arm sway, and
  no walking swing if the body is moved (`FigureAnim.still`).
- Tests: `_sheathe.gd`, `_patrols.gd` (new); `_carry.gd` (the new rules), `_intake.gd`, `_assembly.gd`,
  `_minefloor2.gd`, `_ending.gd`.

## The mine's doorway: no more white floor (5 Dec)

- Thiago: the ground just inside the mine's mouth looked white. The sloped
  floor down into the mine is in the "ramp" group, which the room hides at
  start-up (ramps are only there to walk on), so nothing was drawn there
  and the bare inside of the passage cut showed, with no material (plain
  white). Now a visible floor (`MineFloor`, no collision) lies along the
  same slope, and the cut has a dark earth material too.
- Tests: `_mine.gd`.

## Skill Paths: Wyr's three paths, the window, and what the Prologue can reach (5 Dec)

Thiago's design: more "paths" than a tree. Each character has three
(Damage, Defense, Support); they give stats and AP per turn, new Abilities,
and changes to the moves they have, so a clever build can break the game
without it being easy. Only Wyr has paths (Albert and Merlowe are the
Prologue's own: no paths, greyed out).

- **Points** (`SkillPaths.earned`): 1 from the start (spent on Steadfast,
  Wyr's role: Bulwark), 33 from levels (every level to 10, every 2 to 30,
  every 3 to 60, then 70, 80, 90, 99: early often, later further apart so
  grinding pays slowly), 10 from bosses (the Haywire Automaton is the
  first: `won_haywire`), 7 from Hard dungeons (later). 51 in a game.
- **The paths** (`scripts/field/skill_paths.gd`): Edge (Damage), Bulwark
  (Defense), Oath (Support), 22 points each (66 in all, so nobody gets
  everything). Each holds +20 AP per turn (30 -> 90 with all three). Three
  forks a path: one side only, switching is free. Respec any time, free:
  a refund takes that node and the ones after it on its path. Capstones
  cost 3. Stacking bonuses have caps; refunds and speed-ups are once per
  turn. Every node is listed in `docs/skill-paths.md`.
- **The Prologue** gives about 6 points (Lv 2–5 and the boss). Only one
  new Ability is in reach: **Rampart**, all-in on Bulwark. Every node in
  reach works in fights:
  - Iron Brace: while Wyr is Braced, allies within 3 m take 25% less.
  - Unshaken: Wyr's Defend lets 25% of a Smash through (60% before).
  - Rampart (35 AP): Wyr plants their shield the way they face; allies in
    the 120° cone behind take 30% less, 2 of Wyr's turns.
  - Keen Edge: Perfects do 10% more, on top of Luck.
  - Follow Through: a Thrust straight after a Slash on the Command Bar
    costs 10 (Lunge too, as it costs what its moves cost).
  - Rending Thrust: Thrust leaves the target Rent (2 of its turns, stacks
    3): the party's hits on it do 5% more per Rent. (The draft lowered
    the target's Defence, but enemies have none: changed to this.)
  - Guarding Light: Light Heal also heals the ally with the lowest HP by
    half as much.
  - Wide Guard: Taunt's guard covers 4.5 m (3 before).
  - Cover: Wyr's Block and Parry cover an ally within 2 m without Taunt.
  Nodes further on are listed with their effects but marked `built: false`
  (out of the Prologue's reach); a test checks nothing in reach is unbuilt.
- **Stats**: the paths' stats, max HP % and AP per turn go on Wyr in the
  field's fights and on the Status page (`FieldState.stats_of`). Steadfast
  is there from the start: Wyr has Defence +2 and max HP +5%.
- **The window** (`scripts/field/skill_paths_window.gd`): a Skills row in
  the field menu, under Arts. Wyr's shield emblem on the left, the three
  paths fanning out from it in muted red, blue and green; nodes are small
  diamonds (bigger for 2 and 3 points, a dot for a new Ability, a ring for
  a capstone), forks split into a Y. Taken nodes glow, the ones that can
  be taken next pulse, the rest are dim. The right panel shows the node,
  its cost and effect, and whether it can be taken; refusals in red. Arrows
  move (up / down also pick a fork's side), Confirm takes, Switch party
  member (Tab) refunds, Esc / back closes. The very first time, the paths
  draw out from the emblem and the taken nodes light up one by one (2.6 s,
  any key skips); after that a quick 0.55 s version.
- Saved with the game (the taken nodes, and whether the window was seen).
- Tests: `_skill_paths.gd` (new), `_field_menu.gd`, `_fieldfight.gd` (Wyr has Steadfast's bonus from the start).

## Command List preview: the real models and a training dummy (5 Dec)

- Thiago: the preview shows the characters' own models instead of the
  capsules (in the Prologue, Wyr as they look now: Aurora on the arm, the
  blue eyes), swinging each move as in a fight: the wind-up for each hit,
  the swing on it (the class's basic swing if a move has none of its own),
  a cast or item pose for Abilities and items. An ally's model stands by
  for Abilities.
- The target is a training dummy (straw body and head on a post, a
  crossbar for arms, muted wood and straw) that rocks back from each hit,
  further on a Perfect or a heavy hit.
- The camera frames the member and the dummy (the models are smaller than
  the old stand-ins). The same in the Boss Rush.
- Prologue: only Wyr is played, so Albert and Merlowe are greyed out on
  the tabs and left / right stays on Wyr; Arts in the field menu goes
  straight to Wyr's list (no member to pick), and back out to the menu.
- Tests: `_field_menu.gd`.

## Field menu: the Command List for Arts, stats you can pick, Wyr's look; Albert finds the bag (5 Dec)

- Arts opens the Boss Rush's Command List on the member picked: their
  attacks, the Arts found in the Prologue (the rest stay hidden, only
  counted), abilities and items with the pouch counts, each move playing
  in the preview with its timing bar, practice and the Counter drill.
  Left / right: the next member; Esc / back: the menu again. A stand-in
  fight (never in the tree) gives the moves their timing.
- Status: up / down picks a stat; the right side shows what it does, its
  formula and examples worked out with the member's own numbers (a Potion
  on their HP, attacks per turn, Slash before Defence, damage taken
  through Defence / Resistance, Merlowe's Healing on Wyr, seconds to a
  turn, a Perfect with and without Luck). Left / right: the next member.
  (The attacks and Arts found moved to the Arts page.)
- Wyr's card shows them as they are in the story: the broken gear, the
  helmet off, Aurora on their arm and the blue eyes.
- Marble Bag: Albert picks the bag up and holds it as he says he took a
  marble out and it's still full; after Merlowe's "Take it", he hands it
  to Wyr and the jingle plays.
- Tests: `_field_menu.gd`, `_minefloor2.gd`.

## The Haywire Automaton: 200 HP (5 Dec)

- Thiago: 90 HP was far too little; the Haywire Automaton has 200 for the
  Prologue (448 before the stats, 90 for a moment).
- Tests: `_party_stats.gd`.

## Luck no longer changes drops (5 Dec)

- Thiago: Luck's raise to item drop chances is cut for now (it didn't
  come across in play). Luck only adds to the damage of Perfect hits
  (Luck % more). The Status page's line for it says so.
- Tests: `_party_stats.gd` (drops don't take Luck).

## The Status page: every stat and what it does (5 Dec)

- Thiago: the menu's **Status** page lists HP, AP per turn, Strength,
  Magic, Defence, Resistance, Speed and Luck, each with its value and a
  line underneath on what it does (e.g. "Cuts the damage of spells
  taken."); attacks and the Arts found sit in a column to the right.
- Tests: `_field_menu.gd` (every stat listed, each with its explanation).

## The party's stats; the Haywire Automaton's HP (5 Dec)

- Thiago's design: the Prologue party has **HP, Strength, Magic, Defence,
  Resistance, Speed and Luck** (`PartyStats`), and **a level up raises
  all of them** (a share of the Lv 1 value each level: HP 8%, Strength /
  Magic / Defence / Resistance 6%, Speed 1.5%, Luck 1%: it grows the least of all). **AP per turn
  doesn't grow with levels**: it will come from Skill Points spent on a
  skill tree, alongside equipment.
- **Lv 1**, about 70% of the Boss Rush's HP and damage, AP lowered:

  | | HP | Str | Mag | Def | Res | Spd | Luck | AP/turn |
  |---|---|---|---|---|---|---|---|---|
  | Wyr | 140 | 11 | 4 | 14 | 6 | 10 | 5 | 30 |
  | Albert | 70 | 5 | 12 | 5 | 12 | 8 | 6 | 25 |
  | Merlowe | 90 | 8 | 10 | 8 | 10 | 9 | 8 | 30 |

  (Wyr at Lv 5: 185 HP, Str 14, Def 17.)
- **Strength** powers weapon hits, **Magic** spells (the Mage's attacks and
  any move with an element, burns too). **Defence** cuts weapon damage
  taken and **Resistance** spell damage (x 50 / (50 + it)); enemy skills
  can be marked `magical` (none are yet: all count as weapon hits).
  **Heals** give their share of the target's max HP plus the healer's
  Magic x the share x 4 (Merlowe's Healing on Wyr at Lv 1: 35 + 10).
  **Luck** raises item drop chances by that many % (the party's best),
  and Perfect hits do that many % more damage (Luck 5: +5%).
- Enemies and the Boss Rush are unchanged: their attack power stands for
  Strength and Magic, and they have no Defence or Resistance.
- **The Victory panel** lists what went up for each member on a level up
  ("Wyr:  HP 140 → 151   Str 11 → 12 ..."); the menu's **Status** page
  shows all the stats.
- **The Haywire Automaton** has a fifth of its HP for the Prologue: 90
  (was 448).
- Tests: `_party_stats.gd` (new: the bases, the growth, the damage and
  heal rules, Luck on drops and Perfect hits, the level-up list, the
  boss's HP); `_field_menu.gd`
  and `_fieldfight.gd` (the new numbers).

## The Prologue's experience (5 Dec)

- Thiago's pick: the Prologue's five fights that give experience are the
  intake hall's sentry, the storage hall's three and the Haywire
  Automaton (the hunters' fight gives none: nobody's beaten). A Defective
  Sentry is worth 30 and drops a Potion (35%) or an Ether (15%); the
  Haywire Automaton is worth 60 and always drops a Potion. The party
  reaches Lv 2 after the intake hall, Lv 4 after the storage hall and
  Lv 5 after the Automaton (180). They used to be worth the placeholder
  10 (Lv 2 by the end).
- Resting at the camp is skipped for now (the pouch covers it).
- Tests: `_dec5_fixes.gd` (the rewards and the levels they reach).

## The cornered pair, the Marble Bag's shot, walls that don't pop (5 Dec)

- **The assembly hall**: when the machine turns on Albert and Merlowe it
  roars and charges; they run and end up backed into the south-east
  corner with it over them, so Wyr, off-screen to the west, can still
  draw it off with the marble. The shot is low from the south-west (Wyr
  out of it); the dialogue's shot is from the same corner, all four in
  it (it was blocked by the machine, then by the overhead pipes).
- **The Marble Bag's scene**: the camera's behind the party, looking past
  them at the cave-in (it used to frame them from the side, against a
  wall).
- **Walls don't pop any more**: a wall on the camera's side used to hide
  whenever it faced the camera, so walls far from the party flicked in
  and out as the camera turned. Now a wall only goes when it's in the
  way: close to the party (4.5 m), or in front of them or of the floor
  around them (3 m) as seen from the camera; and it fades out and back
  in (a quarter of a second) instead of popping. Field fights too.
  (`FieldRoom.cut_away(camera, focus, delta)`; the wall's
  `transparency`.)
- Tests: `_dec5_fixes.gd` (a wall facing the camera stays while the party's
  far from it, fades when they're by it); `_assembly.gd`, `_minefloor2.gd`
  and `_field.gd` run the new shots and walls.

## The assembly hall, Aurora's space, the hunters' lamplight, Wyr's gauntlets (5 Dec)

- **The assembly hall** (Thiago's notes), restaged with its own camera
  shots: low, beside the party, up at the north wall; on the wall as the
  thuds come along it; close on Albert and Merlowe; a low wide shot as the
  machine breaks through. Now **a hole is left in the wall** (dark behind,
  torn plating round the edges, the wall still above): the broken piece
  used to come back, because the camera's wall-hiding switched it on
  again. The party **runs for the way they came in and the machine cuts
  across in front of the door**; it turns on Albert and Merlowe (the
  camera behind the two, Wyr out of the shot); **a marble from off-screen**
  pings off it and it turns; a shot of Wyr ("Over here!"); the lines, all
  four from above; **Wyr runs west with the machine after them while
  Albert and Merlowe run round it and out east**.
- **Aurora's space**: into it through a fade to dark (no white flash over
  the screen, there or back). Wyr arrives **knocked down, lying on their
  back**; the **camera circles them** in the dark; **a light rises** beyond
  their feet and flares, bright in the space: **Wyr throws an arm over
  their eyes, eyes shut**, until it eases. They sit up to talk (holding the
  arm); at "Take my light" they **get up, walk to her and reach out**;
  then the sound, the flare, and she gathers into **the bracer on their
  arm** (the arm's whole again) before "My name is Aurora". The face can
  keep its eyes shut (`Face.eyes_closed`).
- **The hunters' fight** (Thiago's pick): with no hit, they realise Wyr
  isn't the thing that attacked them when **Wyr steps into their
  lamplight** (2.6 m from the lamp), not after 12 seconds any more (that
  looked like the lamp ending it at random). Their lines: "...Hold on. In
  the light... you're not it." / "Not it? No... it'd never walk into a
  lamp like that. It'd have had us by now." A big hit (30% of their HP or
  more) is still "too much".
- **Wyr's gauntlets**: small dark-steel fists on both arms, the right one
  round the sword's grip, the left inside the shield. (The bracer now
  finds the arm by its shape: its length changed with the hands.)
- **The Monk's Provoke**: the chest thump sometimes clipped his fist into
  his chin, depending on where he was in his breathing; his head stays a
  little higher (-10°, was -22°) and the fist lands a touch lower. Clean
  at every breath now (the test's limit tightened from 0.15 to 0.08 m).
- Tests: `_hunters.gd` (still fighting at 14 s; the lamplight ends it; out
  of it before the later fights); `_haywire.gd` (lying in Aurora's space,
  the camera circling, the arm over the eyes, the reach before the
  bracer); `_hands.gd` (Wyr's fists).

## Thiago's Prologue play-test notes (5 Dec)

- **Hands stay on the arms.** Some sleeves tilted back while the hand sat
  forward, so the hand floated off the end (the Assassin's hands, 7 cm off;
  the Archer's bow hand; the Cleric's right hand; the Monk's wrapped
  fists, blocks rather than balls, counted as hands too). An arm's lower sleeve
  now runs from the elbow straight to the hand, its end half a hand's
  radius into it. Hands stay where they were (weapons, grips unchanged).
  Every class, Albert, Merlowe, the Captain, soldiers and townsfolk. (Wyr
  has no separate hands: the armoured sleeves end in the gauntlet.)
- **The field menu**: picking someone, up / down move between the rows of
  cards, left / right along a row. A refusal (Equipment, Save away from a
  terminal, an item that can't be used, a Potion on someone at full HP) is
  red, flashes for a moment and plays the new error sound
  (`menu_error.wav`, two soft low blips made for the game) instead of
  Confirm's. A Potion used is still green.
- **The camp's wounded soldier**: the other soldier walks him to the fire
  at his side, propping him up, turns him to the fire, helps him down onto
  the log, then goes round to his own. Talked to, he doesn't turn round:
  his head turns, and only so far (35°, `Face.max_turn`). Anyone with
  `no_turn` stays put when talked to or when everyone turns to look.
- **Tamsin**: watching the hunters' door open no longer turns her off her
  bedroll (lying down: `no_turn`); carried out, her legs don't walk. At
  the camp her bandage is wound round her head with a pad at the side
  (the look's `bandage`), not a tile on top.
- **Sword swings**: the Knight's and the Assassin's swings play only the
  slash (the blade's ring played on some of them too).
- **The mine's timbers**: the posts against the walls sit flush on the
  wall, no taller than it, and are hidden with it when it's cut away, so
  they never stand against nothing.
- **The terminal**: the screen reads SESSION STORED again, then the slot
  (SLOT 1.), so Albert's "Session stored? Stored where?" fits; if nothing
  was saved he asks "Store session? Store it where?".
- **The Bottomless Marble Bag**: walking up to the dead hunter's pack
  starts the scene (the same lines); then Wyr goes to the bag beside it,
  crouches and picks it up, and the new jingle plays (`item_get.wav`, a
  short rising chime made for the game) with "Got the Bottomless Marble
  Bag.".
- **Speech balloons** were hard to read with people running: a balloon
  follows its speaker smoothly instead of every bob of a stride, sits on
  whole pixels, and small talk's balloons are more solid and a size up.
- **Reset camera**: a double right-click resets the camera too (in the
  field and in fights), like V or R3.
- **The hunters' room is dark** now (the hunters couldn't see who was
  coming): rooms can set how strong their overhead light is
  (`FieldRoom.sun_energy`, in the field and its fights); this one is lit
  mostly by the hunters' lamp.
- **Constructs switch off** once a fight in their room is won (the intake
  hall, and any room after): automatons and sentries stop where they are,
  their sight gone and their eyes dark; they can't be fought or knocked
  back (flag `constructs_off:<room>`).
- **Sentries look over the room**: stopped at the end of their round, they
  turn to look out over the room, not at the wall or the shelf end; the
  storage hall's walkers pause there a little longer (2 s).
- **After the fall**, Wyr draws the knees up, sits up on the floor, holds
  the arm a moment, then gets up (they used to tip up stiffly from the
  feet, diagonally).
- **After the Haywire fight**, Wyr stands clear of the rubble (the spot by
  the machine farthest from the rocks), not in it.
- **Talking with something in hand** (a lantern, a tool): no hand gestures.
- Tests: `_hands.gd` and `_dec5_fixes.gd` (new: constructs off, sentries
  looking out, the dark room, only the slash, the double right-click);
  `_field_menu.gd` (the arrows and W / S, red refusals, the error sound);
  `_camp.gd` (walked to the fire, no turning round); `_tamsincarry.gd`
  (legs still); `_minefloor1.gd`, `_prologue_save.gd` (the screen's
  words); `_minefloor2.gd` (the bag by walking up, the jingle);
  `_haywire.gd` (sitting up first, no jump; clear of the rubble);
  `_intake.gd` (the automatons off after the fight); `_monk_moves.gd`
  uses the Monk fighter alone, without the cutscene face (random glances turned the head
  into the Provoke thump). `Sfx.recent` lists the latest sounds for tests.

## The field menu, levels and room names (1 Dec)

- Thiago's mock-up: in the Prologue, **Esc opens the field menu** (the
  game pauses). Top: the area, the room's own name under it, **Credits**
  (0: nothing gives any yet) and the play time (h:mm:ss). Left: **Item,
  Equipment** (greyed: not yet), **Arts, Status, Save, Load, Options**.
  Right: the **Active Party**, a card for each member there is (no empty
  ones), and the **Backline** column (empty in the Prologue).
- Each card: the member's model walking and slowly turning (each at its
  own angle), the name, LEADER on the leader's, Level, HP (with a gauge),
  AP (how much they can spend in a turn) and Next Lv. The member picked
  for Status, Arts or an item turns round and cheers on a loop.
- **Item**: a Potion heals someone 35% of their max HP (not someone at
  full HP); Ethers and Revives are for fights. **Status**: the member's
  page with Level, experience, HP, AP per turn, attacks and the Arts
  found; **Arts**: every Art, the found ones with their moves, the rest
  ???. Left / right goes through the members.
- **Save** works at a save terminal (it's the terminal's own: rest, then
  the slots); elsewhere it's greyed. **Load**: the slots. **Options**: the
  settings, then Quick Save, Change Keys and Quit to title (what the old
  Esc menu had). Backing out of Load or Options comes back to the menu.
- **Levels** (to be tuned as the game grows): the party shares one
  experience total. Lv 2 at 30, Lv 3 at 70, Lv 4 at 120, Lv 5 at 180,
  Lv 6 at 250, each step 10 more than the last. Each level adds 8% of a
  fighter's base max HP (the Knight: 200, 216 at Lv 2, 264 at Lv 5), in
  the field's fights too. The Victory panel says when the party levels up.
- **AP per turn** is kept per member and saved (their class's own for
  now: 60, 50, 60), so abilities can raise it later. The Boss Rush is
  unchanged. Credits are saved too.
- **Room names** under the area: Miners' Camp; Floor 1: Cart Tunnel,
  Great Working, Old Workings; Floor 2: Cutstone Landing, Sealed Hall,
  Plate Chamber, Hunters' Chamber; the Compound: Intake Hall, Service
  Corridor, Junction, Sorting Floor, Storage Hall, Terminal Room, Assembly
  Hall, Service Shaft, Stairwell, Lower Chamber (`FieldRoom.sub_name`).
- New: `FieldMenu` (`scripts/field/field_menu.gd`), `PartyLevels`
  (`scripts/field/party_levels.gd`); `FieldState.credits`, `ap`,
  `ap_per_turn()`, `max_hp()`. The PauseMenu's field mode is now the
  menu's Options and Load pages (`open_load()`, `backed_out`). Save
  terminals carry a `save_terminal` meta.
- Tests: `_field_menu.gd` (new: levels, the menu's contents, a Potion,
  Status and Arts pages and the cheer, Options and Load and back, Esc to
  close, Save at the terminal, Credits and AP in the save);
  `_fieldfight.gd` (Lv 3 max HP and AP per turn in a field fight);
  `_field.gd` and `_prologue_save.gd` use the new menu; `_monk_moves.gd`
  switches off the cutscene face's random glances (a glance could turn his
  head 40° into the Provoke thump and fail the check by chance).

## Saving the Prologue; music after a Boss Rush loss (30 Nov)

- Thiago: the Prologue saves now. **Three slots**, written at the save
  terminals: after the HP is restored, the terminal lists the slots
  ("Slot 2: Abandoned Subterranean Compound  1:02", "Slot 3: empty") and
  "Don't save"; a slot in use asks "Save over slot N" / "Pick another".
  The terminal's screen reads SLOT N STORED, NOT STORED or STORAGE FAULT.
  A terminal save loads at that room's way in.
- **Quick Save**: one slot, from the field's pause menu, anywhere except
  during a scene ("Can't save right now"); it loads exactly where the
  leader stood, facing the same way. Terminals still heal and set where a
  lost fight goes.
- **Load**: in the field's pause menu, and on the title screen as
  **Load Game** (only once there's a save). Each row shows the room and
  the play time; the title's also shows when it was saved.
- What's saved: the party, their looks and names, everyone's HP, the
  pouch, the story flags, experience, enemies beaten, where a lost fight
  goes, the tools and the one in hand, the Prologue's Arts book, the music
  a scene left playing and the play time (counted in the field and in its
  fights). The Boss Rush's own save is separate and untouched.
- `PrologueSave` (new, `scripts/prologue_save.gd`): files in
  `user://prologue_<1|2|3|quick>.cfg`; `folder` lets the tests write
  their own files instead of the player's. `ArtsBook.prologue_book()` /
  `set_prologue_book()`; `FieldScene.last_entry()` and `can_save()`.
- The Boss Rush's results screen after a loss: the defeat jingle, then
  the Round Select theme fades in (it used to stay silent). After a win,
  the victory theme as before, the last round included.
- Tests: `_prologue_save.gd` (Quick Save refused in a scene, then saved
  and loaded back with everything restored and at the same spot; the
  terminal saving to slot 2, asking before saving over it, not saving;
  Load Game on the title; loading a terminal save); `_rush_music.gd`
  (victory theme after the last round, Round Select theme after a loss,
  the title theme back at the title); `_minefloor1.gd` and
  `_terminalroom.gd` pick slot 1 at the terminal and check it's saved;
  `_field.gd` expects the new pause rows.

## The Monk's moves reworked (30 Nov)

- Thiago: the Monk now fights with kung fu stances and kicks and a boxer's
  punches, and his elbows and knees bend (they used to stay straight). No
  shell moves: Tortoise Special no longer ends rolling away in his shell.
- **Punch** is a jab, a cross and a left hook (the fist swung across at
  head height); **Kick** lifts the knee first, then a front kick and a
  roundhouse. **Heavy Punch** chambers the fist at his side in a low
  stance, then drives it through. **Heavy Kick** is an axe kick: knee up,
  the leg swung straight up, the heel brought down. **Headbutt**: reared
  back, then the whole body behind the head, arms swung back. **Palm
  Strike**: both palms from the hips, thrust out together. **Knee Smash**:
  grabbed and pulled down onto a rising knee. **Flash Kick**: a crouch and
  a backflip kick. **Triple Rush**: jab, cross, a flying kick. **Mountain
  Crusher**: heavy punch, front kick, roundhouse, then a leap and both
  fists into the ground. **Tortoise Special**: heavy punch, axe kick, the
  flurry, the big punch, then back upright with a bow of the head.
- Abilities: **Provoke** beckons twice, then thumps his chest. **Suplex**:
  a low grappler's crouch, arms wide. **Deep Breath**: arms rise as he
  breathes in, press down as he breathes out.
- `FigureAnim`: a flip turns the whole body (past 30° of lean the bend at
  the waist fades out, gone by 90°); the Flash Kick backflip used to fold
  up at the waist instead. The flurry's punches straighten the elbow as
  they land.
- Poses measured with the probes: his arms stay clear of his body and head
  in every pose and every blend (his rear guard hand sits by his cheek so
  it comes down clear of his chest). Lengths and hit points unchanged.
- Test: `_monk_moves` (all 24 sequences well formed; no shell spins; the
  jab and cross reach out at head height, the hook swings across level;
  kicks lift the knee first, the front kick and roundhouse reach out and
  up; Heavy Punch chambered at his side, then driven through; the axe
  kick's heel goes up high and comes down in front; Knee Smash raises the
  knee and pulls down; Mountain Crusher's fists reach the ground; Provoke
  beckons and thumps his chest; Suplex wide; Deep Breath up then down; his
  arms stay out of his body and head).

## The Assassin's scar (30 Nov)

- Thiago: something looked stuck in the Assassin's face. It was his scar:
  a long, pale pink stick that stood out past the round of his head and
  ran down into his snout. It's now short and flat on his face, lying on
  the head's facet with the eye over its middle, in a muted rose, so it
  reads as a scar through his right eye. `Figure._head` ("wolf").
- Test: `_assassin_moves` (the scar lies on his face).

## The Assassin's moves reworked (30 Nov)

- Thiago: the Assassin now holds his daggers in a **reverse grip**: the
  blade comes out of the bottom of the fist, so held out in front it points
  down, and he fights with punches, backhands and downward plunges instead
  of fencing. (`Figure`: the daggers' rest turned to 100°; everything that
  shows him uses it.)
- **Stab** takes turns, like the Knight's Slash: a right punch (the blade
  raking down through), the same with the left, a backhand across.
  **Twin Fangs** is the right then the left; **Cutthroat** a punch, then the
  left fist raised and driven down; **Thousand Cuts** right, left, a
  backhand each way, right, then both blades driven down from a small leap.
- **Backstab**: the fist raised, then driven down, the point into its back.
  **Execute**: a crouch with both fists high, a leap, both blades driven
  down. **Shadowstep**, **Ambush** and **Phantom Rush** come out of a low
  crouch with the blades crossed (a backhand; Ambush adds the kick,
  Phantom Rush a spin with both blades out).
- Abilities: **Hook** flings a dagger out on a cord and yanks it back
  (`FigureAnim`: a grip slide past the hand sends the weapon out along its
  length, with a cord from the hand). **Death Sentence**: the fist pointed
  at the target, then drawn across his own throat. **Shadow Cloak**: both
  blades crossed up in front of his face, head bowed, then opened out.
  **Vanish**: down in a crouch, the hood pulled low.
- Poses measured with the probes: his arms stay clear of his body and head
  in every pose and every blend between them (the throat gesture goes
  round, in front of his neck). Lengths and hit points unchanged.
- Test: `_assassin_moves` (all 23 sequences well formed; Stab takes turns
  between three; reverse grip, blades down in his ready stance; the
  punches end with the fist out in front and the blade down; the backhand
  sweeps out to his right; Backstab and Execute drive the points down;
  Hook's dagger goes out over 1.8 m on its cord and comes back, the cord
  gone; Shadow Cloak crosses the blades; Death Sentence's fist crosses his
  throat left to right; his arms stay out of his body and head).

## Shoulder caps (30 Nov)

- Thiago: the Archer looked like she had no shoulder joint. Each upper arm
  is a block hinged at the top of the torso, and raised or swung far (her
  draw, the reach to the quiver) the block's top pulled away and left a
  gap. Every class now has a rounded cap in the sleeve colour between the
  shoulder joint and the top of the sleeve, like the elbow caps, so a
  raised arm stays joined to the body (party, soldiers and cutscene
  figures: the same rig). `Figure._bend`.
- Test: `_archer_moves` (both arms have their shoulder cap).

## The Archer's shots reworked (30 Nov)

- Thiago: the Archer's bowstring now bends. As she draws, the string's
  middle comes back to her right hand (a V from the bow's tips); when she
  lets go it snaps straight and quivers for a moment. A real arrow sits in
  her hand and on the bow while she aims, and is gone once loosed (the
  glowing shot still flies as before). `FigureAnim`: "Draw" and "Nock" keys
  in a pose; the string is rebuilt as two halves the first time. The string
  only follows a hand that's actually at it, so it doesn't stretch to the
  hand while it's still on its way from the quiver.
- Every shot is now the same sequence: the build-up is her hand at the
  quiver over her right shoulder, pulling an arrow out (it hangs down the
  quiver); the bow comes up; the hand brings the arrow to the string and
  draws to the side of her jaw, standing fully side-on, the elbow back
  behind the hand like a real archer; let go, the hand flicks back; then
  it goes back to the quiver and down.
- Thiago (same day, twice): first the drawing arm went through her chest
  and neck; the next try kept it clear but drew with the arm behind her
  neck, which no archer does. Now she stands fully side-on, the bow held
  out a little to the right of her face so the arrow comes back to her
  right jaw, and the drawing elbow sits back and out to her side (about
  0.8 m draw). Every pose and every blend between them was measured
  against her body, hood and head. Low and high shots tilt her upper body
  (towards the target, or leaning back) instead of bending the arms. The
  nocked arrow stretches to reach past the bow however far it's drawn.
- Shots with several arrows reach back to the quiver between them (each
  hit's build-up): **Double Shot**, **Triple Shot** (the last on one knee,
  steadied) and **Arrow Rain** (aimed up into the sky, the last bent right
  back). **Power Draw**: drawn far, leaning back into it, the release kicks
  her back. **Exposing Shot**: aimed low, at the legs. **Piercing Arrow**:
  low and wide, a step into the release. **Stunning Arrow**: the bow
  twirled once as it comes up, drawn a little high. **Gale Shot**: a
  crouch, a spinning leap, the shot loosed in the air.
- Abilities: **Siphon Shot** fetches its arrow first (abilities have no
  build-up), then a slow, steady draw. **True Sight**: a hand shading her
  eyes, scanning left to right, then a point. **Agility**: bouncing on her
  toes, then a shake out of her arms. **Jump** is unchanged.
- The shots' animation lengths and hit points changed to fit the reach and
  draw (looks only: when a hit lands is still the combo bar's timing).
- Test: `_archer_moves` (all 18 sequences well formed; standing, the string
  straight and no arrow; every shot's build-up has her hand at the quiver
  with an arrow; held at full draw, the string pulled back to her hand and
  the arrow pointing at the target; let go, the arrow gone and the string
  straight again; Siphon Shot draws before it looses; Exposing Shot aims
  low, Arrow Rain high, Shoot level; the string never bends to the far
  side of the bow; her arms stay out of her body, hood and head through
  every shot, measured at points along them; at full draw the elbow is
  back behind the hand and out from her neck).

## The Mage's spells reworked (30 Nov)

- Thiago: new animations for all 23 of the Mage's spells and her 3
  Abilities. About ten spells shared one "staff pointed forward" pose and
  five shared one palm push; now each element has its own gesture and her
  Arts build on them:
  - **Fire**: a left-palm thrust, the body twisting into it (the staff
    upright at her side).
  - **Ice**: crouched, the staff swept low along the ground from her right,
    out in front and across.
  - **Lightning**: the staff raised to the sky, then snapped down at the
    target.
  - **Energy Blast**: the staff held level in both hands, drawn in, pushed
    out.
- Doubles and triples are bigger versions: **Fireball** (both hands up
  round a growing ball, then hurled two-handed), **Inferno** (palm and
  staff driven down at the ground), **Blizzard** (the sweep in a full turn),
  **Ice Spear** (the sweep, then the staff flicked up), **Chain Lightning**
  (snapped down, then drawn across as it jumps), **Thunder** (three strikes,
  the last two-handed), **Arcane Barrage** (the push again and again),
  **Arcane Overload** (crouched, one huge push, rocked back).
- Mixes flow from one gesture into the next: **Flare** (palm, push),
  **Shatter** (sweep, push), **Overcharge** (raised in both hands, then the
  push), **Steam Burst** (palm, sweep), **Plasma** (raise and palm back,
  then snap and thrust together), **Static Frost** (sweep, raise, snap),
  **Tri-Disaster** (palm, sweep, raise, snap), **Thermal Shock** (palm,
  sweep, push). **Nova**: crouched with the staff raised in both hands,
  then arms flung wide. **Stasis**: sweep, raise, then the staff held level
  over her head. **Meteor**: raised high in both hands, head back, calling
  it; then brought down to point at the field.
- **Arcane Barrier**: the staff planted (the grip slid up it), both hands on
  it, then the left hand raised. **Enchant**: the staff upright, the left
  hand circling over the crystal, then swept out to the party.
  **Teleport**: a crouch, a spin up into the blink.
- Every spell keeps its length and hit time (gameplay and the spell effects'
  timing unchanged). The staff poses were measured (tip, butt, the left hand
  on the shaft) and checked playing; the low sweep skims the floor.
- Test: `_mage_moves` (all 28 sequences well formed; Thunder's three
  strikes; Fire's palm drawn back then thrust; Ice's low sweep right to
  left; Lightning's raise and snap; the level holds and Meteor's raise in
  both hands; Fireball's hands overhead then the hurl; Arcane Barrier's
  plant; no staff through the floor). `_cleric_moves`' planted-staff grip
  limit is 15 cm like the other two-handed checks (10 cm flaked under load).

## The Cleric's moves reworked (30 Nov)

- Thiago: new animations for the Cleric's attacks, Arts and Abilities, for
  the new elbows and waist. Her staff is long both ways from the hand, so
  the key poses were found by searching her arm and staff angles against
  targets (where the tip and butt go, the left hand on the shaft), then
  checked playing.
- **Bash** takes turns between three swings (`variants`): a forehand (from
  over the right shoulder down across to the left), a backhand (from up by
  the left shoulder down and out to the right) and an overhead knock.
- **Holy Light**: the staff upright before her face, head bowed, gathering
  the light; then thrust out at the target in both hands.
- **Divine Barrier**: lifted and planted, the butt on the floor, both hands
  on it, head bowed; looking up while the barrier rises.
- **Smite**: both hands, low behind her, then a rising swing that lifts and
  launches them, up and over.
- **Judgment**: raised high in both hands, then brought down to point at
  the far circle.
- **Blessed Strike**: a forehand blow, then the staff planted and held while
  the heal spreads.
- **Sanctuary**: down on one knee (she sinks: no knees under the robe), both
  hands on the planted staff, head bowed.
- **Divine Judgment**: a forehand, a burst of light from the staff raised
  high, then a leap and the staff's head slammed into the ground.
- **Healing**: a prayer, then the staff pointed at the ally, the free hand
  open. **Shielding**: the staff lifted level overhead in both hands.
  **Haste**: a twirl in the hand, then a snap point. **Full Cure**: both
  arms raised with the staff high, then down toward the ally. **Lifeline**:
  a sprint, ending with a hand on the ally.
- New: a held weapon can slide through the hand (`GripR` / `GripL` in a
  pose, metres along it: FigureAnim `_apply_grips`), so a planted staff's
  butt meets the floor. Hands off the weapon when not sliding.
- Test: `_cleric_moves` (Bash's three swings rotate; every Cleric sequence
  well formed; the swings go the right way; the plants have the butt on the
  floor and both hands on the staff; the two-handed poses; the slam; no
  staff point through the floor; the grip back after).

## The helmet comes off right before the fight proper; names only when targeting (30 Nov)

- Thiago: the helmet scene moves to right before the boss fight proper,
  after Aurora's vision and before the Haywire fight's second part, and
  it's silent. Wyr fights the hopeless first part in the cracked helmet
  (the sword's drawn after "...Okay. Okay." in the landing). After the
  vision: Wyr's back on their feet by the wall, turned to the machine,
  Aurora's bracer on and the eyes blue; up out of the white on their face,
  the helmet comes off and is tossed away, the sword drawn. Then the camera
  turns round to the machine (the boss music coming in as it turns), which
  rears back with its arms flung up and roars, then drops forward into a
  crouch to strike (a thud); then the fight ("Aurora is with you.").
- The helmet scene is shared now (`HelmetOff`, scripts/battle/helmet_off.gd):
  the arm poses, the toss, `face_shot()`, `toss_spot()`. The landing no
  longer has it; `FieldFightDirector._helmet_scene` and `_turn_to_boss`
  play it in the fight. After the fight the helmet lies where the chamber
  has always put it (`HELMET_AT`).
- `helmet_off` now comes after `aurora` in the story order
  (PrologueChapters); the "straight to Aurora's part" chapter starts with
  the helmet off.
- Fix: after the claw's throw, Wyr's elbows, knees and head stayed as they
  were in its grip (the clear-up only knew the old arm and leg keys):
  `CLAW_KEYS` lets go of all of it. And the helmet scene's last arm move
  could write the arm pose back after it was cleared (it waits now).
- The grab (Thiago, 30 Nov): Wyr's hand now grips the side of the helmet
  (measured: a few cm off it, from about 25 cm) and lifts it clear off the
  head (about 24 cm up: the short arm lifts it a tenth of a metre, and it
  slides the rest of the way up in the hand, `HelmetOff.LIFT_EXTRA`), holds
  it out, tosses it. Test: `_helmet_grab`.
- `_ragdoll_getup` was flaky: its limits were tighter than physics joints
  stretch in a hard fall (up to ~8 cm). Now 12 cm falling, 4 cm getting up
  (the bug it guards against was metres).
- `Combatant.in_cutscene`: no reach ring during a scene inside a fight.
- Floating names in fights (Thiago: they cluttered the screen): hidden,
  except for whoever the target marker's on while choosing (an item's,
  an Art's or an Ability's target, which enemy to go after, the ally a spot
  snaps to): `BattleArena._update_name_labels`.
- Tests: `_haywire` (the helmet stays on into the first part, the sword
  drawn; it comes off after Aurora's space, before the second part, held
  then tossed; back to the fight's camera; nothing left of the claw's grip);
  `_names` (no names in a fight; only the target's while choosing, for an
  item and for an attack; gone once chosen).

## Cutscene animation sweep: elbows, knees and the waist (29 Nov)

- Thiago: a full sweep of the cutscenes for the new limbs, to make them
  more fluid. What was wrong, and what changed:
- **Held poses snapped on and off.** Sitting, kneeling, holding an arm and
  the like popped into place in one frame. They now ease in and out
  (`FigureAnim._extra_now`, `EXTRA_RATE`), with a lean forward from the
  waist on the way down or up (`Actor.SETTLE`). A figure set up already
  sitting or kneeling is that way as the scene opens (no easing, no lean);
  `snap_extra()` skips the easing on purpose (the helmet's arm tweens).
- **Wyr couldn't sit.** `Actor.sit` assumed every figure's hips were 0.55
  up; Wyr's are lower, so their legs swung out at standing height. Sitting,
  kneeling and crouching are now worked out from each figure's own legs
  (`Actor.legs`, `Actor.leg_ik`): hips on the seat, knees bent, feet on the
  floor, whatever the seat height (bench, log, the ground). Kneeling puts a
  knee on the floor with the shin resting on it and the toes tucked; robed
  figures (the Mage, the Cleric) still sit down.
- **Gestures and work moves use the elbows and knees**: talking (the
  forearm up from the elbow), the salute (hand to the brow), halt (palm
  out), the head scratch (hand behind the head), the belt tug, the toss,
  the weight shift (the other knee easing), hauling, digging with a pickaxe
  or shovel and prying (elbows bent, the front knee braced). Holding a
  grab pole and holding the broken arm (forearm across the belly, the
  other hand under it) bend at the elbow.
- **Fidgets suit the pose**: sitting or kneeling, only the hand ones;
  holding the broken arm, none (it'd let go of it).
- **Wyr after the fall** (compound): lying slack, not a plank; propped up on
  the good arm with the broken one across the belly and a knee drawn up;
  onto a knee holding the arm; up, still holding it while saying it hurts.
  The sword's away for it (it used to stick up through their face while
  they held the arm); drawn again after the helmet, as before.
- **The helmet off**: the elbow bends, so the hand really reaches the side
  of the helmet, lifts it overhead, holds it out and flings it.
- **Tamsin**: lies slack (arms a little out, knees soft). Gritt and Vessa
  crouch to her, bending at the knees, and stand with her; Gritt, leading,
  now holds her behind him (his arms were out in front, holding air).
- **The wounded soldier**: the arms were on the wrong side (he reached away
  from the helper). He now leans onto the helper with his arm over the
  helper's shoulders, the other hand at his side, favouring one leg; the
  helper's arm goes round his back.
- **In the claw**: Wyr's elbows bent, pinned, legs dangling with loose knees.
- New: `Actor.lie`, `Actor.crouch`, `Actor.legs`, `Actor.leg_ik`,
  `Actor.SEATED_FIDGETS`, `Actor.SETTLE`, `FigureAnim.snap_extra`.
- Test: `_cutscene_limbs` (set up seated is seated at once; sitting eases
  down; Wyr and a soldier sit with hips on the seat, knees bent, feet on the
  floor; the Mage sits; no weight shift while sitting; kneeling: a knee on
  the floor, nothing through it; kneeling and holding the arm together; no
  fidgets holding the arm; back up; the salute brings the hand to the head).

## Fix: limbs coming apart when getting up from a knockdown (29 Nov)

- Thiago: when a character got knocked down, their limbs came apart for a
  moment, then snapped back together. Since the waist was added, the head
  and arms hang off the Chest, not the torso itself. While getting up,
  `Ragdoll.blend_to_stand` aimed them at the Chest where it still lay on
  the floor, while the torso stood up, so they floated off by up to 2.8 m
  and jumped back when the rig handed the parts back.
- Now each part's standing place comes from the nearest moved part above it
  (`Ragdoll._goal_of`), and the limbs ease in the torso's frame while the
  torso eases up, so they stay on it the whole way.
- Test: `_ragdoll_getup` (all six party members: limbs stay on the torso
  while falling and getting up, and nothing jumps when they're back up).

## Wyr's moves reworked (29 Nov)

- Thiago: new and improved animations for the Knight, built for the new
  elbows, knees and waist. Wyr's body turns into every cut and out again,
  and their sword angle was measured, not guessed, so each cut ends where it
  should.
- **Slash** now uses three cuts, one after another (`variants`):
  right to left (from over the right shoulder, down across to the left),
  left to right (a backhand from up by the left shoulder, down and out to
  the right) and overhead (raised high, brought straight down).
- **Double Slash** picks one pair each time it's used and keeps it for both
  hits (`combos`): any two of the three cuts, or a forehand followed by a
  new rising backhand (from low on the left, up and out to the right).
- **Guard Strike**: the shield pulled in tight with the body turned away,
  then punched straight out with a short step. **Shield Rush**: hunkered
  behind the shield, a charge and the shield slammed in, then the sword
  comes round from behind it. **Shield Wall**: feet planted wide, the
  shield swept round in a full circle, then set square and braced.
- **Smash** is an overhead slam: both hands on the hilt, raised high with
  the back arched, then a step in and a crushing blow down, knees bending
  into it, a beat down there, and back up.
- **Crusader's Edge**: a forehand cut dashing in, a backhand cross cut, then
  a crouch, a leap with the sword overhead and down onto one knee driving
  it into the enemy.
- **Light Heal**: the sword's point set down in front, the free hand over
  the heart and head bowed, then the arms open.
- How it's picked: `MoveAnims.sequence(..., fresh)` makes a new pick on a
  fresh first hit only. The battle figure keeps the sequence it chose while
  winding up (`FigureAnim._picked`), so the cut that's wound up is the one
  that lands.
- Test: `_knight_moves` (the three cuts rotate; a Double Slash pair holds for
  both hits; the wound-up cut is the one that lands; every Knight sequence
  is well formed; each cut sweeps the right way; no sword goes into the
  floor; Light Heal's point is set down).

## More natural attacks, guards, parries and flinches (29 Nov)

- Thiago: make attacking, defending, parrying and the rest feel natural
  (no bending 30° forward to defend). Nobody tips over from the ankles now
  (`FigureAnim._naturalize`, on top of every pose and move): past 8° the
  body's lean becomes a bend at the waist and in the knees, the head still
  looking where it was; a sideways lean tilts the shoulders; a lunge
  forward puts a foot forward with the knees bent. Digging, prying and the
  moves with big leans all read as bending, not toppling.
- **Defend**: braced upright, knees bent, weight low. The Knight raises the
  shield across the chest with the sword drawn back ready; everyone else
  crosses their forearms in front of the face.
- **Parry**: the blade (or forearm) drawn in, then swept out across the
  body, the upper body turning with it, a half step in.
- **Flinch** (hit): head and shoulders snap back, elbows tuck, knees give.
  **Heavy hit**: thrown back a step, a foot back to catch it, arms out.
- `_limbs` checks a guard stays upright with the knees bent, and that a
  big lean (digging) bends at the waist rather than from the feet.

## Weapons held steady in the bending hands (29 Nov)

- Thiago: weapons mustn't float, and should be held at an angle that makes
  sense. Every held weapon and tool rides the forearm, so it stays in the
  hand however the elbow bends; and the wrist turns back by the elbow's
  bend (`FigureAnim._hold_steady`), so a sword, staff, bow, dagger or a
  tool put in the hand (crowbar, pickaxe) keeps exactly the angle it was
  given on a straight arm, the angle every move was made for. The Monk's
  weapons are his fists, which are on his forearms.
- `_limbs` checks the sword's angle doesn't drift while the elbow bends
  (up to 38° walking) and that the Monk's fists are on his forearms.

## Proper limb movement: elbows, knees and a waist (29 Nov)

Thiago: joints on the arms and legs so characters can kneel and bend their
arms, and at the torso so they can turn a little left and right. For every
people-shaped figure (the party, NPCs, soldiers, hunters; four-legged and
floating enemies unchanged).

- **The rig** (`Figure.dress`, `_rig`, `_bend`): each arm's and leg's long
  piece is cut in two at its middle, with a small cap over the bend;
  what's below (hand, weapon, shield, boot) rides the new lower joint,
  ForearmL/R or ShinL/R. A Chest joint at the waist carries the torso,
  head and arms, so the upper body turns as one; hips, belt and skirt stay
  with the legs. Only thin pieces running down from the joint are cut
  (shields and their trim stay whole). Cylinder limbs (the Monk's
  trousers) bend too.
- **Walking and running**: knees bend as each leg swings through, elbows
  soften and bend as the arm comes forward, the upper body turns a little
  with the stride.
- **Idle**: relaxed elbows and knees, a slow small sway at the waist.
- **Kneeling** (`Actor.kneel`): a real kneel, one foot planted with the
  thigh level and shin upright, the other knee down with its shin flat; a
  forearm across the raised knee. The get-up after a knock-down starts from
  the same crouch.
- **Attacks and hits**: on top of every move (`FigureAnim._secondary`), the
  upper body turns with the arms and into the body's turn (at most 15°,
  subtle), bends a little at the waist with a lean; an arm drawn back or
  raised high bends at the elbow; a leg swung forward bends at the knee.
  Flinches bend at the waist, elbows and knees.
- Everything that looked for limbs on the Body directly now finds them on
  the Chest or forearm: the ragdoll (still six bodies, given back where
  they were), faces' eyes, tools put in the hand, Wyr's bracer on the
  forearm, NPC restyles.
- New test `_limbs`; `_npc` updated.

## The landing is a scene; after the fight; the reunion's arc (24 Nov)

- Thiago: J swung Wyr's arm while they were getting up after the fall.
  From the landing to the fight it's a scene now: no swinging, no tools, no
  walking off; the fight takes over as before. `_haywire` checks it.
- After the boss fight Wyr stands 3.2 m from the fallen machine, on the
  room's open side, facing it, wherever the fight ended (`_haywire` checks).
- The reunion: the others stop in an arc in front of Wyr on the side they
  came from (no walking round behind them), and the camera looks at them
  over Wyr's shoulder from the other side, close and high enough to clear
  the timber props; all four in view.

## The grab: a claw, and a camera on it (24 Nov)

- The machine's grab has its own arm now: from its shoulder a long arm
  shoots out, the three-fingered claw opens round Wyr and closes; Wyr's
  held in it (going where the claw goes), lifted as the arm swings up,
  shaken, swung round with the machine, and let go toward the wall; the
  arm draws back in (`_make_claw`, `_claw_fingers`).
- A camera of its own for it: low, off to Wyr's side, the machine looming
  at the edge, following Wyr through the throw; the strike warning and turn
  label are hidden for it. Then back to the fight's camera.
- `_shothaywire` gains `grab_reach`.

## The grab before Aurora; the reunion in the open (24 Nov)

- **The last hit before Aurora is a grab** (Thiago: Wyr used to snap from
  where they stood to the wall). The machine turns on Wyr and lurches in;
  its claw closes and lifts them off their feet, arms pinned; it shakes
  them, winds back, and swings round, hurling them across to the nearer
  side wall, where they hit it and drop. (Down from a Crush, they're up
  first.) `_haywire` checks the lift, that there's no snap, and the wall;
  `_shothaywire` gains `grab`, `grab_shake`, `grab_throw`.
- **The reunion** happens in the open middle of the cave (3 m clear all
  round) instead of against the wall: Wyr walks out there, and the others
  stand in a wider arc behind, nobody inside anybody.

## The haywire fight's static; the reunion's walks (23 Nov, night)

- **Before Aurora**, while the HUD glitches, the fight has its sound: a low,
  uneasy drone (two close tones beating) under faint static that comes and
  goes, and a burst of static each time the HUD jolts
  (`Ambience.glitch_loop`, `static_burst`). It stops in Aurora's space.
  `_haywire` checks it.
- **The reunion**: Wyr steps out of the way through and on, clear of the
  stuck cart, instead of stopping behind it; Albert, Merlowe and the two
  soldiers walk up round the carts and crates (the cave's walking grid)
  and stop in an arc on the far side of Wyr from the camera, which then
  looks at them over Wyr's shoulder: nobody stands in front of Wyr (Thiago:
  a soldier blocked them). `_ending` checks nobody walks through anything.

## The Haywire Automaton's Crush throws Wyr (23 Nov, night)

- Thiago: a Crush that lands now knocks Wyr down and throws them 3.5 m
  across the floor like a rag doll (off walls and pillars), then Wyr
  struggles up as after any knock-down. Its tip says so. (Before Aurora the
  area, and its red throw arrows, stay hidden.) `_haywire` checks it.

## The helmet, in Wyr's hand (23 Nov, night)

- Thiago: the helmet floated off on its own. Now the good hand takes hold
  of it, lifts it off (the ears falling free), brings it down and holds it
  out a moment, then winds up and tosses it away to the right; it arcs,
  spinning, to the floor with a clank and rolls onto its side. The arm
  moves smoothly between poses (`CompoundDecor._arm_to`); the helmet rides
  a grip at the hand (`_right_hand`). `_haywire` checks it's held, then
  tossed; `_shothaywire` gains `helm_held` and `helm_toss`.

## Wyr's hair and helmet, after Thiago's art (23 Nov, night)

- **The hair** follows Thiago's art of Wyr: parted in the middle at the
  crown, locks swept to either side over the forehead, long curtains
  framing the face down to the jaw, a short bob round the back over the
  low ponytail. One faceted shell (`WyrGear.hair_mesh`), no strand sticking
  up.
- **The helmet** is the hair's own shape a size up, in steel, its rim at
  the brow with a dark band (`WyrGear.helm_mesh`, `helm_band_mesh`; a new
  "wyr_helm" figure part). The jump in size when it comes off is gone: the
  outline barely changes, only the curtains appear. The cracked helmet on
  the chamber floor is the same shape. `_haywire` checks that the two
  match.

## Play-test fixes, 23 Nov (late)

- **The way out of the Compound, open.** As the slab grinds aside the
  camera looks down the service way from above its far side (from the
  room's own view it never showed), a cold light comes on inside, and the
  lintel is a thin one at the cave's face (a deep one hid the way from
  above). Then back to the room's view as Wyr steps out. `_ending` checks
  it; `_shotending` gains a `slab_open` picture.
- **Arriving through a door.** The followers stay where they're put until
  the leader sets off, instead of sliding over to the line. New test
  `_arrivehold`.
- **Wyr's hair.** The bare-headed hair is one faceted shell in the PS1 way,
  after Thiago's own reference sheet: from a point at the crown it curves
  down in flat facets over the head, a pointed fringe over the forehead,
  longer at the sides into the side locks, down the back to the ponytail
  (it was a flat slab and boxes). `_haywire` checks it.

## Play-test fixes, 23 Nov (evening)

- **Walking, not sliding.** People moved by a scene (the party gathering for
  a talk, walking somewhere together) slid along with their legs still: a
  walker's legs now follow how far it really moved, tween or not. For a
  story scene the others walk over to Wyr at a walking pace, and the talk
  waits until they're there (no more snapping into place). The party's
  scene walk is a walk now, not a jog (2.6 m/s). New test `_gatherwalk`.
- **Tamsin carried out.** Gritt walks round to her head and Vessa to her
  feet; they face each other, reach down, lift her together, and carry her
  out at a slow walk as one, Gritt leading, turning the three of them
  together. New test `_tamsincarry`.
- **The Mysterious Door, open.** Its frame was one solid slab, so it still
  looked shut once the halves slid aside, and the way through sat inside
  the wall, out of reach. The frame is posts and a lintel round a dark
  opening, and walking up to it takes you through (`_compound` now walks
  in).
- **The first round automaton.** It stays on its track: it stops, turns its
  eye on the party, and Wyr's marble only stuns it (no knock back, no
  rolling back). Albert: "It's stopped... it's looking right at us!";
  Merlowe: "You hit it! It's... stopped?".
- **Enemies patrol freely** again, at their own pace, whatever the party
  does (moving only when you moved is undone; `_fieldenemy` updated).
- **The landing.** Wyr lies flat on their back after the fall, props up,
  gets onto a knee, sways and stands, and only then "...Ow." and the arm.
- **The camp.** A soldier by the fire: "The Captain's been in that fuselage
  all morning... and now he's back in it again."

## The bus: the Captain turns to Wyr

- Thiago, 23 Nov: on "As for you... please, keep them safe", the Captain
  was still facing the camera. He now turns a little to his right, to Wyr,
  before the line (checked in `_intro`).

## The bus: straps down to the soldiers' hands

- Thiago, 23 Nov: the standing soldiers' straps hung too high, so their
  fists held nothing. Each strap now hangs from the bar down to that
  soldier's own fist (they're not all the same height), measured once
  they're posed. Two close shots of the straps added to `_shotbusinside`.

## The opening: no flicker at the dig site

- Thiago, 23 Nov: the dig shot flickered while they dug. The pit's top and
  the hatch's plate were level with each other, and the dust chips came to
  rest half in the ground; each layer now sits clearly above the one under
  it.

## The Haywire Automaton: 30% less HP

- Thiago, 23 Nov: its HP goes from 640 to **448** (the second part was a
  little long).

## Play-test fixes (Thiago, 23 Nov): the whole Prologue

- **The transport:** the standing soldiers hold hand straps hanging from a
  bar under the roof (their raised hands were holding nothing).
- **The camp:** the two soldiers chatting by the plane turn back to each
  other after saluting the Captain. **The mine's guards** stand in front of
  the mouth from the start and stay put through the briefing (no stepping
  out and back in); they step aside once it's over.
- **The cart (Floor 1)** is stuck from both sides now: no extra way between
  the cave and the passage ("Not even a wobble. We'll go round.").
- **Walls cut away with some give:** a hidden wall waits until it's clearly
  in front again before it shows (and the other way), so they pop in and
  out much less as the camera swings (`FieldRoom.CUT_GIVE`).
- **Save terminals:** the hum is louder, and the terminal chirps softly on
  the beat of the music playing (the mines' track: 96 beats a minute;
  `MineDecor.MUSIC_BEATS`, `Sfx.music_position()`). Anyone standing
  between the camera and the screen fades out of the way while it's used,
  and back after.
- **The Marble Bag** isn't of use straight away: it's brought up in the
  puzzle room ("And we've got a bag of them that never runs out. Go on,
  Wyr."), and only then does Use Tool throw. **Aiming** (holding Use Tool)
  keeps Wyr standing still; the stick / keys just turn them, steadily.
- **The treasure hunters' fight:** no double models (the field's Gritt and
  Vessa aren't built inside the fight); Albert and Merlowe really hold back
  (they stay put, only stepping out of danger); their "You're not it" lines
  are said **in the fight**, as dialogue, which then ends and goes back to
  the field.
- **Tamsin:** her head stays still (no glancing about, no turning to
  whoever talks), and she's solid (nobody walks over her). When the door's
  open, **Gritt and Vessa carry her out** between them, slowly, out the way
  the party came in (no fading); follow them, and the party stops you:
  "Wyr, wait. That door's open now." / "Whatever's down there could come up
  this way and catch the whole camp asleep. We look inside first."
- **The Mysterious Door:** everyone turns to watch it open and keeps
  watching (`FieldScene.hold_gaze`); the whole door **slides aside** into
  the wall, and you just walk through (no "Go in").
- **The stairs down:** you can walk back up them (the top floor no longer
  overlaps the ramp's end: a lip you couldn't climb); nobody's left
  standing in the doorway at the top (the floor runs under it, and the
  party arrives a step further in). The same lip fixed on the service way
  up, and the gap in its walls partway up closed (you could fall out).
- **Doors:** a stale overlap from where the leader was a frame before no
  longer counts as walking into a door (arriving at the stairs' top could
  send you straight back up).
- **The intake hall:** its scene starts as you come in (you can't walk
  off), everything holds still for it, the automaton that rolls at the
  party rolls back onto its track before calling the alarm, and its lines
  can't be skipped.
- **The sorting floor's third plate:** the low wall in front of the far
  track is shorter, so a straight shot past its end reaches the spur (the
  bank shot still works).
- **The Prologue has its own Arts book** (`ArtsBook.book`): Arts found in
  the Boss Rush stay hidden in the Prologue and are found again there; a
  new Prologue game starts its book empty; the Boss Rush's is kept.
- **The boss:** in Aurora's space Wyr stands holding the broken arm with
  the other (`Actor.hold_arm`); the second part's Command Bar is the Boss
  Rush's again (its body had gone missing with the plain bar, for every
  fight) and the enemy's areas show on the ground again; the beaten
  machine lies slumped face down, still, its lens dark. **Things to look
  at** in the lower chamber after the fight: the broken shield, the
  helmet, the machine (lines by Claude). Wyr's bare head: a shorter,
  flatter top.
- **Debug: jump to a chapter** (New Game page, "Jump to a chapter
  (testing)"): 20 points through the Prologue, each with the story so far,
  the right party and the bag where it's had (`PrologueChapters`); the boss
  ones start the landing or Aurora's part.
- Tests: `_artsbooks.gd`, `_chapters.gd` (new); `_hunters`, `_compound`,
  `_minefloor1`, `_minefloor2`, `_intake`, `_sorting`, `_newgame`,
  `_haywire` updated.

## Music for the Compound's story scenes (slots ready)

- Thiago, 23 Nov: the Compound's last stretch gets its own music, carried
  across rooms (`FieldScene.music_hold`) instead of each room's:
  - **"panic"**: from the moment the Haywire Automaton breaks into the
    assembly hall, through the chase; it **cuts out at the fall**, and the
    lower chamber stays silent until the fight.
  - **"aurora"**: Aurora's space, mid-fight (ethereal, mysterious).
  - **"relief"**: after the boss (calm), on up the service way.
  - **"reunion"**: when Albert and Merlowe find Wyr in the cave (happy).
  - **The camp at night: no music**, just the fire and the wind
    (`Ambience.campfire_loop()`, made in code: a soft roar, crackles and
    pops, a wind that rises and falls).
- The tracks (Thiago's picks, all CC0, in `audio/music`, credited in
  `audio/CREDITS.md`): `panic.ogg` (Wolfgang_, Chase!); `aurora.ogg` (cynicmusic, Sirens in
  Darkness: the silence at both ends trimmed); `relief.ogg` (cynicmusic,
  Another August); `reunion.ogg` (Centurion_of_war, Morning Sky). Converted to .ogg, the quiet ones raised
  a little to sit near the other tracks' loudness.
- Tests: `_assembly.gd` (panic from the break-in, silence at the fall),
  `_ending.gd` (relief, reunion, the camp's fire and wind, no music).

## The Prologue's ending: the way out, the reunion, the camp at night

- **The way up** (Thiago, 23 Nov): after the Haywire Automaton, Aurora
  points out **an old service door** in the lower chamber's west wall
  ("There. In the west wall: an old service door. Let me wake it."); its
  lamp turns blue and the plate grinds up into the wall ("...You can open
  doors, too?" / "Old ones. It climbs a long way. Come."). Flag
  `secret_path_open`. Before that the door's sealed (solid).
- **The service way** (`compound_shaft.tscn`, from `make_compound.py`): a
  short walk, no enemies: a narrow way climbing west, metal turning to the
  mine's rock, a few dim lamps, pipes. Aurora and Wyr on the way up, once
  ("Up, then. Take it slowly." / "...The walls turn to rock up there. And
  I can smell coal." / "Then your mine is just above us.").
- **Out into the mine** (Floor 1's cave, a little north of the cart): a
  slab in the west wall grinds aside and Wyr steps out ("...The mine. I'm
  back in the mine." / Aurora: "Just as I thought. Those old service ways
  go everywhere."). From then on the opening stays, the slab leaning
  beside it, and the way goes back down.
- **The reunion:** Albert, Merlowe and two soldiers with lanterns come in
  from the tunnel. "Wyr! You're alive!" / "We brought help, like we
  said... wait, where did you come from? That wall was solid rock!"; Wyr
  tells them about the fall, the fight and **Aurora** (Thiago: Wyr tells
  them): "Her. She's called Aurora. She spoke to me... inside my head.
  She healed my arm." / "...Right. Inside your head." / "That bracer's
  glowing, though..." / Aurora: "They don't believe you. That's all
  right. Neither would I."; "Then the camp."
- **The camp at night** (Outskirts; flag `prologue_night`): a dark sky,
  the fire, Albert and Merlowe sitting by it. **The treasure hunters**
  are there if Wyr sent them (under a guard's eye; Tamsin awake and
  bandaged: "You're the one who sent us here? ...Thank you."). **The
  Captain** comes out of the plane: "Those two told me what you did down
  there..." / "They also told me about a voice in your head." / "...It's
  the truth, sir." / "I didn't say it wasn't. Whatever's under that mine
  isn't finished with us..." / "Rest. Tomorrow you'll tell me everything
  again, from the start. Slowly." Aurora, last: "Rest, Wyr. I'll be here."
- **"End of the Prologue"** ("Thank you for playing."), then the title
  screen (flag `prologue_over`). Lines by Claude (Thiago to review).
- Fixed: the camp's walkers (patrols) no longer error when the camp is
  left mid-walk (to the title screen, say). `MineDecor._sound` shared by
  the mine's and the Compound's decor. New voice: `tamsin`.
- Tests: `_ending.gd` (the sealed door; Aurora opens it; the way up and
  its lines; the slab's opening in the cave; the reunion and Aurora told;
  the camp at night; the hunters; the Captain; the end; the title).
  Pictures: `_shotending.gd`.

## The Compound, stage 7: the Haywire Automaton

- **The landing** (the lower chamber, `compound_lower.tscn`; lines by
  Claude): a heap of the corridor's floor in the middle, light from the
  hole far above, **Wyr's shield in pieces** on the floor. Wyr comes to,
  kneeling ("...Ow." / "My arm... I can't lift it." / "And the shield's in
  pieces. Great."); the machine climbs out of the heap and roars; Wyr,
  nervous: "No, no, no... you too?" / "...Okay. Okay." / "C-come on, then!
  Come at me!". The fight starts (a set fight, no escaping). **The respawn
  point moves here.**
- **The helmet comes off** (Thiago, 23 Nov), after "...Okay. Okay.": a
  slow close-up on Wyr's face; the sword goes away, the good right hand
  (the left arm's broken) comes up and lifts the cracked helmet off, the
  ears flopping free; a breath; it's let drop to Wyr's right and hits the
  floor with a clank, rolling onto its side; the sword out again, the
  camera pulls back to the machine, and "C-come on, then! Come at me!".
  **Off for the rest of the Prologue** (flag `helmet_off`: the field, the
  fights, Aurora's space); the helmet stays lying in the chamber.
  **Wyr's hair** shows (following the reference sheet: the same
  grey-brown as the fringe, side locks and ponytail): a flat, blocky
  crown (not a round dome), a few loose locks over the forehead, one sticking up, mussed from
  the fall.
- **Wyr's gear** (`WyrGear`): after the fall the helmet's **plume is gone**
  and the dome is cracked, the **shield is gone** (in the field and in
  fights); with Aurora, an **old segmented bracer** on the left forearm,
  her **round blue core** on top, and **Wyr's eyes glow blue**. When Wyr
  Defends or Parries the **plates fan out** into a shield, folding back.
- **First part** (Thiago, 23 Nov): Wyr's mind is shaken. **No Command Bar**,
  the HUD **glitches** (it jolts and blinks, faint rolling scan lines),
  **no turns** (Wyr can't attack), **no Parry or Defend** (no shield),
  Wyr **moves very slowly** (0.3x) and **loses HP every second** (1.5% of
  max); the machine only uses **Crush** and its areas stay hidden (before
  Aurora). No music. HP can't go below **a tenth** (`Combatant.hp_floor`).
  **Wyr is hurt:** a **limp** (each time the bad right leg takes the
  weight Wyr dips and slows, the leg dragged stiff, the broken left arm
  hanging), and after a knockdown Wyr **struggles back up** (about 2.4 s:
  on one knee, swaying, a push up that sags, then up; no moving meanwhile).
- **The turn:** at a tenth, the machine **throws Wyr against a side wall**;
  Wyr's hand lands on an old panel, which lights up blue; a white flash.
- **Aurora's space** (`AuroraVision`): a dark void, a faint blue grid far
  below, Wyr kneeling, Aurora as a calm shape of soft pale-blue light (no
  face). "...Can you hear me?" / "Who's there? Where... is this?" /
  "Somewhere quiet. Only for a moment. You are badly hurt... your arm is
  broken." / "Tell me. Can you still fight?" (a choice: **"I can."** or
  **"I have to."**, "...They're counting on me.") / "Are you... a
  goddess?" / "...If that is what you need me to be." / "Then lean on me.
  Take my light." (the light flares) / "My name is Aurora. Now, stand up."
- **Second part:** everything back (the full Command Bar, the areas on the
  ground, turns, guarding), Wyr's HP full and normal speed; the flag
  `aurora` is set (every later fight has the full bar). The boss music
  starts. A short, fair fight: **640 HP**, four readable moves: **Claw
  Sweep** (a wide cone in front), **Hammer Slam** (a circle on where you
  stand), **Steam Burst** (a ring all round it), **Steam Jet** (a long line).
- **Win:** back in the chamber, the machine slumped; "Is it... done?" /
  "It is. Whatever was driving it has gone quiet." / "Thank you, Goddess.
  I wouldn't have stood up without you." / "You stood up on your own. I
  only lent you a little light." / "Now, let's find you a way back up to
  your friends." (the ending comes next).
- **Losing isn't always the end** (Thiago, 23 Nov: a theme for bosses):
  set fights take `defeat` (`FieldFight.defeat`): "" the usual, "retry"
  (black, `defeat_lines` in `defeat_voice`, the same fight again). More
  kinds later (going on with a different result; a new, near-hopeless
  scenario that can still end in a real Game Over).
- **Losing with Aurora** (Thiago, 23 Nov): no defeat panel. The screen
  goes black and a voice (Aurora's, no name shown) says "..." / "No." /
  "This is a mistake." / "Try again.", and the fight starts over from the
  end of the cutscene: the second part, Aurora on Wyr's arm, HP full, the
  pouch as it was before the fight. (The first part can't be lost.)
- `Actor.kneel` (one knee down); `start_set_fight` takes `boss` (the boss
  music); the field puts Wyr's gear on by the story's flags.
- Tests: `_haywire.gd` (the landing; the broken gear; the helmet off;
  the limp and struggling up; the respawn point;
  every first-part rule; the HP floor; the throw and the vision's lines and
  choice; every second-part rule; the bracer, the eyes, the plates fanning;
  a loss: the black screen, the four lines, the second part again; the win
  and the lines after). Pictures:
  `_shothaywire.gd` (with `PART2=1` for the second part).

## The Compound, stage 6: the assembly hall, the chase, the fall

- **The assembly hall** (`compound_assembly.tscn`): big and tall (6 m
  walls), plated, gantries across the top with a hanging hook, the
  half-built frame of something in one corner, crates. **Something stirs
  in the walls** while you cross it: thuds and dust, closer each time.
- **The cutscene** (Thiago, 23 Nov; lines by Claude): a few steps in, the
  **Haywire Automaton** breaks through the north wall (rubble flying), roars
  and goes for Albert and Merlowe. Wyr pings a marble off its plates and it
  turns. **Wyr speaks** ("Over here!" / "Albert, Merlowe, go! Back to the
  camp!"); they hesitate ("And leave you with that thing? No!" / "We can
  fight it together, Wyr!"); Wyr insists ("I'll be fine. Getting you two
  out safe comes first. Go!"); "...You'd better come back to us, Wyr." /
  "We'll bring help. Hold on!". They run east and **leave the party**; Wyr
  runs west, the machine after Wyr.
- **The chase** (`compound_corridor.tscn`, still the cutscene): a long
  service corridor, the camera **alongside** Wyr; the machine comes after,
  the pipes on the wall coming down as it passes. The dead end: cornered,
  it raises its claw; the cracked floor gives way and both fall. Wyr lands
  in **the lower chamber** (`compound_lower.tscn`, bare until stage 7: the
  boss, Wyr's broken helmet and arm, Aurora).
- **The Haywire Automaton's look** (`haywire_automaton.tscn`; its fight is
  stage 7): a huge hunched two-legged construct (about 4.7 m), rusted
  plates over a heavy frame, faded warning stripes, one big cracked amber
  lens, a crushing claw for a left hand, a hammer fist for a right,
  exhaust stacks on its back.
- Constructs' figures now apply their scale (the Defective Sentry's 0.9
  had been ignored: its feet sat a little below the floor). No Boss Rush
  figure changes.
- `FieldWalker.run_to` (scripted runs in scenes), `FieldScene.part_ways` /
  `FieldState.keep_party` (members leaving the party).
- Tests: `_assembly.gd` (the stirring; the break-in; Wyr's lines and theirs;
  Albert and Merlowe leave the party; the side camera, the machine behind,
  the pipes; the fall; Wyr alone in the lower chamber). Pictures:
  `_shotassembly.gd`.

## The Compound, stage 5: the terminal room

- **The terminal room** (`compound_terminal.tscn`), past the storage
  hall: a quiet little room with the second **save terminal**, set into
  a metal panel on the north wall (green screen, blinking cursor, a hum
  you can follow, a keypad on a shelf). Same as the mine's: the camera
  turns to its screen, it types STORE SESSION, HP is restored (not the
  pouch), and a lost fight comes back here. The party's own lines ("Another
  one of those humming machines." / "Down here it doesn't look out of place
  at all." / "Rested again. I won't pretend I understand it.").
- A **cracked window** in the west wall onto the dark assembly hall (a
  gantry's outline beyond; Look: "Cranes, up in the rafters? Whatever they
  built here, they built it big.").
- Every 8 to 14 s a heavy **thud** somewhere in the walls (a low boom,
  dust drifting down); the first time, the party hears it ("Did you hear
  that? Inside the walls." / "Something big. And it's moving.").
- **The assembly hall's shell** (`compound_assembly.tscn`), west: bare
  until stage 6. The Compound keeps the mines' music for now (Thiago).
- `MineDecor`: the terminal's first and after lines and its return entry
  can be set per room (`_terminal_first_words`, `_terminal_after_words`,
  `terminal_entry`).
- Tests: `_terminalroom.gd`. Pictures: `_shotterminalroom.gd`.

## The Compound, stage 4: the storage hall

- **The storage hall** (`compound_storage.tscn`), past the junction's
  shutter: two long rows of shelving (boxes and old canisters on them)
  make three aisles, with a gap in each row's middle to cross between
  them; crates about. **Three Defective Sentries** as field enemies: a
  **guard** before the way west, slowly looking down the middle aisle,
  then north, then south; and two **walkers** pacing short stretches of
  the side aisles. Their **sight cones** show on the floor (this room
  shows them off), the shelves block their view, and it's easy to slip
  round them or fight them (being seen starts an ordinary fight).
- **Marbles and sentries:** a marble stuns one (2.5 s, its cone goes out,
  it can't see you: slip past); a marble **clacking** off a wall or a crate
  within 4.5 m of an unaware enemy makes it **turn to look there** for 3 s
  (`FieldEnemy.hear`). Round automatons hear it too (the blind sorting ones
  don't).
- The party's lines coming in ("These ones are awake... watch where
  they're looking." / "...a marble should blind it for a moment.").
- **The terminal room's shell** (`compound_terminal.tscn`): the way west,
  bare until stage 5.
- Tests: `_storage.gd` (the sentries and their sight; the lines; shelves
  blocking sight; a marble's stun; a clack turning the guard; caught: a
  fight; on to the terminal room). Picture: `_shotstorage.gd`.

## The Compound, stage 3: the junction and the sorting floor

- **The junction** (`compound_junction.tscn`), west of the intake hall
  (whose west doorway now leads there): an open way north to the sorting
  floor, and a rusted **shutter** west with **three lamps** over it, one
  per plate (red, green when its plate's down), wires running from it
  round to the open way. A worn floor plan on the wall ("...INTAKE...
  ...SORTING... ...STORAGE... ...ASSEMBLY..."; Albert: "Assembly... of
  what, I wonder."). The party notices the lamps and wires.
- **The sorting floor** (`compound_sorting.tscn`, the puzzle): you stand
  on a walkway behind a railing (people stop at it; marbles roll under).
  Three tracks cross the room; on each a round automaton rolls back and
  forth (slow, fast, medium), **blind** to the party (set to their work:
  no sight, no alarm). A short spur leaves each track to a plate. A marble
  that knocks an automaton **as it passes its spur** sends it rolling down
  onto the plate, where it stays (a chime); knocked anywhere else it's
  only stunned. The third track is behind a low wall: **bank a marble off
  the east wall** to reach its spur. All three: the shutter opens ("That's
  all three." / "Something opened, back in the junction.").
- **The storage hall's shell** (`compound_storage.tscn`): past the
  shutter, bare until stage 4.
- The aim line now looks further (24 m) and stops where the marble would
  hit someone. `FieldEnemy.blind`.
- Tests: `_sorting.gd` (the junction; the sorting floor's automatons, the
  railing; a knock off the spur only stuns; each track onto its plate; the
  bank, aimed and real; solved; the shutter open, green lamps; on to the
  storage hall). Pictures: `_shotsorting.gd`.

## The Compound, stage 2: the intake hall

- **The intake hall** (`compound_intake.tscn`): a sunk track loops round a
  central pillar (an old, dead console on top); riveted wall plates with
  rust running down; an alcove in the north wall behind a panel; the way
  west shut by a rusted shutter for now (the junction is stage 3).
- **Round automatons** (`RoundAutomaton`, a new field enemy): a rolling
  sphere of grey plates with one red eye, plates missing round it and
  wires showing; they roll their circuit **at their own pace** (not the
  party's), with a short sight cone, and they **never fight**: seeing (or
  bumping into) the party, they beep and **sound the alarm** instead.
- **Tools on enemies:** a marble that runs into a field enemy **knocks it
  back** (about a metre) and **stuns** it for 2.5 s: it stops, sees
  nothing, its sight cone goes out (a round automaton's eye flickers),
  then it carries on unaware. A sword swing at a round automaton knocks
  it back too (no fight). `FieldEnemy.marble_hit`, `alarm_only`,
  `own_pace`; the "marble_hittable" group.
- **The first time in** (a scene; lines by Claude): Merlowe and Albert see
  the automatons still on duty; one rolls at the party; Wyr throws a
  marble without thinking and knocks it back ("Those marbles are good for
  more than plates, then."); it comes round, beeps, the alcove's panel
  sinks into the floor and a **Defective Sentry** steps out: a set fight,
  no escaping (before Aurora: the plain bar, no areas).
- **The Defective Sentry** (`defective_sentry.tscn`, its own look): a
  boxy guard construct of grey-blue plates streaked with rust, a small
  head with one red visor slit and a bent antenna, a blunt club for a
  right arm. It goes down fast (110 HP), hits softly (one slow Swipe, 9),
  and has no Defend or Parry.
- After the fight: the alcove stands open and empty, the party says a few
  words ("Then we'd better stay out of their sight."); a later alarm has
  nothing left to answer it (Albert says so, once). Set fights won set
  `won_<kind>` (`won_intake_sentry`).
- Tests: `_intake.gd` (the circuit; the scene, the marble, the stun, the
  alarm, the sentry; the fight's rules; Victory; afterwards; a marble on a
  round automaton later; a later alarm). Pictures: `_shotintake.gd`.

## Wyr decides what happens to the treasure hunters

- Right after the Mysterious Door opens, Merlowe asks Wyr what to do with
  Gritt, Vessa and Tamsin (Thiago, 23 Nov): **"Send them to the camp"**
  (Gritt fears they'll be locked up; Albert: tell the guards Albert sent
  you, you're witnesses, not thieves; Vessa agrees, for Tamsin) or **"Let
  them go"** (Albert's surprised, they were sent for people like them;
  Merlowe: they've been through enough; they know a way out by the old air
  shaft). Gritt thanks them either way, and they leave carrying Tamsin
  (a dithered fade); the room is empty afterwards. Flags
  `hunters_to_camp` / `hunters_let_go`, `hunters_left`. Only a few lines
  will differ later.
- The choice box sizes itself to the longest answer (it was a fixed 300 px
  and "Send them to the camp" touched its edge).
- Tests: `_compound.gd` (both answers, their lines, the hunters gone).
  Picture: `_shothunterchoice.gd`.

## The Compound, stage 1: through the Mysterious Door

- **The Mysterious Door opens for the party** (Thiago, 23 Nov): Albert
  and Merlowe look it over ("No handle. No hinges."), the seal's core
  lights up pale blue, an old speaker crackles out a garbled "Access
  granted", the seal sinks and the two halves slide apart. Gritt and
  Vessa can't believe it ("A week we tried that door"); Merlowe and
  Albert: someone's letting them in. "Or something." From then on the
  door is open (also on coming back) and reads "Go in".
- **The stairs down** (`compound_stairs.tscn`), the first room of the
  **Abandoned Subterranean Compound** (its name on screen; the characters
  call it the Ancient Ruins): rock at the top, poured concrete steps, a
  landing of riveted metal plates with rust running down them and a pipe
  along the walls; dark doorways in frames at each end. A dead light
  halfway down flickers on as the party passes (a buzz, a few stutters),
  and the party remarks on it ("This has been under the mine all this
  time?" / "Longer than the mine, I'd say.").
- **The intake hall's shell** (`compound_intake.tscn`): the room the
  stairs lead to (16 x 12 m, metal underfoot), bare until stage 2.
- Both rooms are written by `make_compound.py` (kept outside the repo,
  like `make_mine.py`); `scripts/field/compound_decor.gd` dresses them.
  The Compound plays the mines' music for now.
- Design notes: Aurora replaces Wyr's shield: an old segmented bracer
  with her core on top, whose plates fan out into a shield when Wyr
  Defends or Parries.
- Tests: `_compound.gd` (the door, its lines and the way in; walking
  down the stairs; the light; the remark; on to the intake hall and back;
  the door still open on return). Pictures: `_shotcompound.gd`.

## Design: the Abandoned Subterranean Compound

- `prologue-design.md`: the floor under the Coal Mines, room by room (the
  Mysterious Door's "Access granted", the stairs, the intake hall and its
  first sentry, the junction, the sorting-floor puzzle, the storage hall's
  sentries, the terminal, the assembly hall and the chase, the fall, and
  the Haywire Automaton fight with Aurora's mid-fight scene). Characters
  call it the Ancient Ruins; the player sees its official name. No code
  changes.

## The treasure hunters' fight; fights before Aurora

- **The treasure hunters** (Floor 2, their room by the Mysterious Door):
  Gritt (a Ratkin) and Vessa (a Kobold) watch over Tamsin (a mole, out
  cold on a bedroll, goggles up), with their packs and a lamp. Coming in:
  a short scene (Gritt: "It's back!", Vessa draws, Albert tries to
  explain, Merlowe tells him to stay back), then a **set fight** (no
  escaping):
  - Albert and Merlowe **hold back** (their turns are Waits), so hitting
    or waiting is Wyr's choice.
  - Gritt and Vessa have **one attack each**, which **always misses**
    ("MISS"); they **keep their distance** (4.5 and 6 m), backing off;
    they **never fall**.
  - **Any damage** and they give up (a combo counts as one: 0.7 s);
    about **12 s** of the timeline running without a hit and they
    realise the party isn't what attacked them. "Too much": a hit of 30%
    of their HP or more, or one after 9 s.
  - **No Victory screen**: straight back to the field, where they say
    their piece (nobody hit them: "You're not it"; a small hit: "Alright,
    alright, we give up!"; too much: "Was that really necessary?"), then
    the "something" (dark, fast, a glimpse; it left Tamsin like this, by
    that door) and the door (no handle, no lock, nothing of theirs opens
    it). Afterwards both can be talked to, and Tamsin looked at.
  - Lines by Claude (Thiago to review). Gritt "he", Vessa and Tamsin
    "she" (Claude's choice, to confirm).
- **Before Aurora** (every Prologue fight until Wyr has her): **no enemy
  areas or markers on the ground**, and a **plain Command Bar** (no
  casting zone, no enemies) with only Wyr's turn on it. Made plainer
  still (Thiago): one flat colour and a thin edge, no notches, gloss,
  end cap or words; just Wyr's icon sliding along. The party's own reach
  rings still show. `FieldFight.aurora`
  (`FieldState.flag("aurora")`), `TimelineBar.simple` / `only`.
- `FieldScene.start_set_fight(enemies, opts)` for fights a scene starts;
  `FieldFight` enemies can carry `display`, `always_miss`, `keep_away`,
  `cannot_fall`, `one_skill`; `allies_hold`, `kind`. Voices for Gritt
  and Vessa.
- Tests: `_hunters.gd` (their camp; the scene; the fight's rules; no
  areas, the plain bar; they attack and every attack misses; the
  soldiers hold back; waiting about 12 s, a small hit, a big hit, each
  with its lines; no Victory screen; talking after). Picture:
  `_shothunters.gd`.

## The marble puzzle, easier to aim; the terminal's camera

- **The puzzle reworked** (Thiago: a nice idea, but hard to aim). Three
  plates, each its own way in:
  - one on the party's side of the bars, stepped on (it stays down);
  - one behind a small hole low in the bars' stone wall: a marble into
    the hole's mouth is set going straight through, onto it (lines in the
    floor run through the hole to it);
  - one at the end of a groove: a marble into its funnel, on the party's
    side by the bars, runs all the way round the room in the groove,
    under the bars' wall (a little arch each side), onto it (about 11 s).
  The two lamps by the bars moved off the line to the funnel. Albert's
  and Merlowe's first look at the room was rewritten for it.
- **Aiming the Marble Bag**: holding Use Tool shows the marble's path as
  a faint dotted line (bounces and all; it stops at a funnel or a plate),
  and letting go throws. A throw roughly toward a target (up to 25° off,
  within 11 m) goes straight at it: the hole's mouth (only from in front)
  or the groove's funnel. `FieldTools`: `marble_target`, `marble_chute`
  and `marble_groove` groups, `aim_dir`, `aim_path`.
- **The save point's camera** (Thiago): using the terminal glides the
  camera round to face its screen; the chat's end gives it back.
- Tests: `_minefloor2.gd` (nobody gets through the hole; the near plate
  isn't a marble's; holding Use Tool shows the line through the hole
  while Wyr faces a little off, nothing thrown till it's let go; the hole,
  the groove all the way round, then the step plate; solved),
  `_minefloor1.gd` (the camera turns to the screen and back). Pictures:
  `_shotpuzzle.gd`, `_shotterminal.gd`.

## The guards face you; signs and the terminal can be read

- **The mine guards face the party** (Thiago: the left guard turned
  sideways as the briefing began). Both guards now finish their walk to
  the mouth before the scene goes on, then turn toward the middle of the
  party (not a fixed direction), and again when everyone looks back from
  the wounded soldier. The walk back to their posts waits for both too.
- **Signs show their words** (Thiago: the Floor 1 sign showed nothing and
  seemed to lock the game). A line with no letterbox bars to sit in (a
  sign read during play) was drawn off the bottom of the screen, so the
  game sat waiting for Confirm on text nobody could see. Such lines now
  get a box of their own at the bottom, in the speech balloons' style
  (`CutsceneUI.bottom_box`).
- **The terminal's words stay on its screen** (Thiago: "> STORE SESSION"
  ran off the glass). The screen's text is a little smaller and wraps to
  the glass's width, less a margin (`MineDecor.SCREEN_W`).
- Tests: `_camp.gd` (both guards face the party as they stop it, and
  after the wounded come in), `_minefloor1.gd` (the sign's words are in a
  box on screen; the terminal's widest line fits the glass). Pictures:
  `_shotsign.gd`, `_shotterminal.gd`.

## Tools get their own buttons

- **Use Tool and Switch Tool** (Thiago: two new buttons, so Confirm is
  free to swing the sword in the field). Defaults: **L** / **I** on the
  keyboard, **RT** / **left stick click** on the pad; both rebindable in
  Change Keys.
- **Tools** (`FieldTools`, `FieldState.tools`): the Bottomless Marble Bag
  is the first. Use Tool uses the one in hand; Switch Tool goes round
  them (more tools to come; a new tool goes in hand). A small panel in the
  corner shows the tool in hand and its button (and Switch, once there
  are two), only once the party has a tool.
- **Marbles anywhere**: the Marble Bag throws a marble the way Wyr faces in
  any room, not just the puzzle room; it rolls, slows, bounces, and is
  gone a moment after it stops (a new room clears the last room's). In
  the puzzle room, Confirm is the sword again; plates are things a marble
  can roll onto (`marble_plate` group), which press.
- Tests: `_tools.gd` (the buttons in Change Keys; no tool, no panel and
  nothing to throw; the bag throws in the cave; it rolls and stops;
  Switch Tool; a new room clears marbles), `_minefloor2.gd` (the bag is
  a tool; the panel; Confirm stays the sword in the puzzle room; the Use
  Tool button throws).

## Music and footsteps

- **Music for the Prologue** (Thiago's picks, 22 Nov):
  - The opening cutscene: **Town Theme** (cynicmusic; `opening.mp3`),
    from the first shot until the transport.
  - Inside the transport: **no music**, only background sounds: an engine
    drone that wavers, the road's rumble, and loose metal rattling now
    and then, made in code (`Ambience.bus_loop`).
  - The Outskirts camp: **Exploration2 - Military Base** (Juhani Junkala;
    the Round Select track, `round_select.ogg`).
  - The mine, both floors: **Exploration3 - Tha'el Mines** (Juhani
    Junkala; `mines.ogg`).
  - Field fights: **Battle Theme A** (cynicmusic; `battle.mp3`); a boss:
    **Action1 - Encounter With The Witches** (Juhani Junkala;
    `living_armor.ogg`; `FieldFight.boss`).
- Rooms have their own music (`FieldRoom.music`); the same track carries
  on through doors, and comes back after a fight.
- **Footsteps for everyone** (Thiago: even if faint): each time a foot
  comes down in the walk cycle, a soft step from the walker's own
  position (so you hear those near you), made in code (`Footsteps`): a
  short thud with a little grit, a different one each step. The ground
  changes it: grass (the camp), dirt (the mine's first floor), stone (the
  second), metal (the transport's floor) (`FieldRoom.ground`).
  **Bigger walkers step lower and a little heavier**, smaller ones higher
  and lighter (Thiago). Floating figures don't step.
- The two new tracks are copies of Thiago's picks in `audio_picks`
  (credited in `audio/CREDITS.md`).
- Tests: `_audio.gd` (the tracks; each room's music and ground; the
  opening, the transport, the camp, the mine's floors; field fight and
  boss music; footsteps walking, lower for bigger walkers; the transport
  loop).

## The marble puzzle

- **The puzzle room, twice the size** (Thiago: it can be much bigger;
  double it). The generator can grow a drawn shape now (about where its
  corridor meets it, so they still join); the corridor stays as drawn.
- **The puzzle**: iron bars across the room, stone at both ends and gaps
  only in the middle (a marble goes through, a person doesn't), and three
  plates out of reach behind them: one straight ahead, one on the
  diagonal, one in the far corner that needs a bank shot off the far wall.
- **Throwing marbles**: in that room, once you have the Bottomless Marble
  Bag, Confirm throws a marble the way Wyr faces ("J: Throw"; a quick
  underhand toss, `Actor.TOSS`). It rolls, slows, and bounces off walls,
  bars and pillars with a click; one rolling onto a plate presses it (the
  plate sinks and glows). Rooms can now give Confirm their own use
  (`confirm_verb` / `on_confirm` on the room's Decor).
- **All three**: a low rumble; Merlowe counts them, and Albert hears
  something move back in the hall. The hall's west door is sunk open.
- First time in the room: the party sees the plates are out of reach
  (and, with the bag, that a marble might do it).
- The near side has the miners' lamps and a few pillars, kept clear of
  the lines a marble wants.
- Tests: `_minefloor2.gd` (twice the size; Confirm throws; nobody walks
  through the bars; the straight, diagonal and banked throws each press
  their plate; solved; the hall's door open after). Screenshot:
  `_shotmine1.gd` (puzzle_bars).

## Geldast's Coal Mines, Floor 2: the rooms

- **Floor 2 from Thiago's drawing**, as four screens: the **arrival**
  room (in from Floor 1, the corridor north, the side branch), the
  six-sided **hall**, the **puzzle** room and its corridor, and the
  **hunters'** room and its corridor. Traced by the same generator as
  Floor 1 (`make_mine.py`, now for both floors; shapes drawn touching,
  like a corridor into a room, become one area). Floor 1's way down now
  arrives here.
- **Found recently, cut stone** (`Mine2Decor`): fitted grey stone walls
  with mortar lines and a kerb (on the walls themselves, so they're cut
  away with them), the miners' lamps brought down, steps up to Floor 1.
  On arriving, Albert and Merlowe see the stone's been cut, not dug, and
  opened up recently: the ruins, or the way into them.
- **The cave-in** at the end of the side branch: a heap of rock with a
  gloved hand showing from under it, and a backpack beside it. Looking
  at it: someone's under there, gone a while; a treasure hunter, maybe,
  but you can't tell from a hand. In the pack: the **Bottomless Marble
  Bag** (flag `marble_bag`).
- **The hall**: a pillar in each corner, a six-sided inlay in the floor.
  The west doorway is shut by a stone slab, grooves running from it
  across the floor to the east ("Look": no handle, no keyhole). Solving
  the puzzle (next) sinks it into the floor (`Mine2Decor.open_door`, flag
  `mine2_puzzle_solved`).
- **The hunters' room**: the Mysterious Door in the west wall, a round
  seal at its middle. (The treasure hunters and their fight come next.)
- The Floor 1 coal seam is fixed to its walls too (it stayed floating
  when its wall was cut away).
- Design doc: Thiago's answers for Floor 2 (Gritt the Ratkin, Vessa the
  Kobold, Tamsin the mole; their fight: one attack each, always missing,
  keeping their distance; any damage or ~12 s of waiting ends it), the
  fight display before Aurora (no ground markers, a simpler Command Bar),
  and **Wyr only for the whole Prologue** (no switching to the others;
  `FieldState.steer_unlocked` never set).
- Tests: `_minefloor2.gd` (doors and entries both ways, Floor 1's way
  down, walls, no enemies, floor underfoot, walkable, the party's lines,
  the body and the bag, the hall's door shut then sunk, the Mysterious
  Door). Screenshots: `_shotmine1.gd` (now both floors).

## The quartermaster stays put

- **The party walks over to the quartermaster** (Thiago: he pushed
  through them and ended up facing the wrong way). He stays by his crates,
  turns to call out, and the party walks over and stands in front of him;
  afterwards he turns back to his crates. New `FieldScene.walk_party_to
  (spot, look_at)`: in a scene, the leader walks there (round things, on
  the room's walking grid) with the others falling in either side (or
  just behind, if there's no room), then everyone faces whoever they're
  meeting.
- Fixed: turning someone in the party to face a speaker (`face_toward`)
  only reached their figure on the next physics frame, so heads turned to
  look at a speaker straight afterwards aimed from the old facing, and
  could end up looking off to the side. The figure turns at once now.
- Tests: `_camp.gd` (he stays by his crates; the party walks over and
  faces him; he faces them; their heads look at him, not off to the side).

## The save point: an old terminal; the air shaft up the wall

- **The save point** (Thiago: an old computer terminal, lost technology
  that would be everyday to us): in the passage's bottom-left chamber,
  before the way down. A beige terminal on a metal desk, half dug out of
  the rock by the miners, timber propped over it, cables into the wall, a
  green screen with a blinking cursor. **It hums**: a looping sound made
  in code (a low hum, a little hiss, soft computer chirps) that comes from
  where it stands, so you can find it by ear.
- **Using it** ("J: Use"): the screen types "> STORE SESSION", beeps, and
  shows "SESSION STORED." Everyone's HP is restored and a lost fight comes
  back here. **The pouch is not refilled** (Thiago: not for now;
  `FieldState.rest` no longer refills it; the camp's quartermaster
  still does). The first time, Albert and Merlowe wonder at it. Saving to
  disk comes later, with saving itself.
- **The air shaft is higher up the wall** (Thiago: at the floor it looked
  like a door). A smaller timber-framed opening near the top of the rock
  face, the shaft's dark mouth showing in the rock above it, daylight
  slanting down from it to the floor, the cut rope hanging out over the
  sill.
- Tests: `_minefloor1.gd` (the terminal: it can be used, hums from where
  it stands, types SESSION STORED, restores HP but not the pouch, sets the
  return point). Screenshots: `_shotmine1.gd` (passage_terminal).

## The air shaft

- **An old air shaft in the passage** (Thiago: show the shafts the guards
  and the sign talk about). A timber-framed opening in the outer wall,
  a little past the sign. A column of pale daylight falls through it
  (dithered), with a lit patch on the floor. A rope hangs from it, cut off
  above head height, and the rest lies coiled below. (Moved up the wall
  in the next change.) Looking at it
  ("J: Look"): Merlowe and Albert see the rope was cut clean, from down
  here: whoever came in that way didn't want anyone following.
- Tests: `_minefloor1.gd` (the shaft can be looked at, in the outer wall,
  and what the party makes of it). Screenshot: `_shotmine1.gd`
  (passage_shaft).

## Geldast's Coal Mines, Floor 1

- **Floor 1 of the mine, from Thiago's drawing.** Each area between his
  transition lines is a room, traced from the drawing (`make_mine.py`,
  kept outside the repo, writes the scenes): the floor in the drawn shape
  (a CSG polygon), thick rock walls along the outline, and at each line a
  doorway with a short dark run of tunnel beyond, the door and an arrival
  point. Three rooms: the **tunnel** in from the camp, the big **cave**,
  and the **passage** (the old workings winding round to the way down).
  The camp's mine door now leads into the tunnel; the way down to Floor 2
  goes to the test hall until Floor 2 is built.
- **Dressing** (`MineDecor`): rails from the camp into the cave, ending at
  a buffer by a loaded cart; timber frames across the tunnel with hanging
  lamps (the far ones out of oil) and cobwebs; posts along the cave's and
  passage's walls; crates, picks and a shovel left where they were
  dropped; a coal seam in the cave's east wall; rubble and dead lamps in
  the old workings; rough steps going down into the dark.
- **No enemies on this floor** (Thiago). The party finds it strangely
  quiet, in balloons as you walk (lines by Claude).
- **The sign** at the top of the loop (text by Claude) can be read
  (Confirm: "Read"); Albert ties the old air shafts to the treasure
  hunters.
- **The cart**: the cave's side way is jammed by a mine cart ("Look": it's
  caught on something on the far side). Coming round the long way, Wyr
  pushes it through from the passage side ("Push"), opening the side way
  as a shortcut back.
- Things you can use Confirm on in dungeons (signs, the cart) say what
  you'd do with them ("J: Read", "J: Push"); elsewhere in a dungeon
  Confirm still swings. A sign is read without voice blips.
- Rooms: walls can carry their own "out" direction for the cutaway
  (winding caves, where the room's centre says little), and each room can
  set how slanted a wall must be to the camera before it's cut away
  (`cutaway_facing`; the mine's rooms cut more).
- Design doc: the mine as drawn, and Thiago's answers for Floor 2 (the
  body under the rubble, the marble puzzle, the treasure hunters and how
  their fight ends).
- Tests: `_minefloor1.gd` (every door leads to a room with its entry;
  walls along the outline each with an "out"; no enemies; floor under
  every arrival; the passage walkable end to end; the party's lines; the
  sign; the cart jammed, then pushed through for good). Screenshots:
  `_shotmine1.gd`.

## The mine's hill; heads back to straight; Albert's book at his side

- **The mine's hill** (Thiago: the rock wall ended abruptly; "make it like
  a mine entrance", from a photo of a real drift entrance, not copied).
  The flat cliff is now a grassy hillside rising north, in low-poly strips
  that run well past the room's edges both ways and level off at the top.
  Rocks poke out of it, with bare earth at its foot near the mine.
- **The mine's mouth**: a heavy lintel with a dark weathered strip on
  top. Earth is heaped over it, leaning back into the hill, its sides
  sloping down to the ground either side. Plank walls line the passage,
  and short plank wings flare out a little towards the camp. Inside, the
  way goes down into the dark with the rails. The passage is cut out of
  the earth (`MineEarth`, CSG). The old cliff boxes stay as unseen walls,
  the floor stops at the mouth, and the way into the mine starts there.
- **Fixed: the party stuck looking off to the side** (Thiago's
  screenshot). Heads turned to whoever spoke in a scene and stayed that
  way. After a scene or a passing remark everyone looks ahead again, with
  a neutral face (`FieldScene._look_ahead_all`).
- **People turn back after a chat** (Thiago): once Wyr is done talking to
  someone, they turn back the way they were facing.
- **Albert's book is put away where it can be seen** (Thiago: it counts
  as a weapon). It hangs from his belt at the front of his right hip,
  flat on the robe with the cover out. Before, it sat under his arm,
  inside the robe, and couldn't be seen. Same spot in cutscenes and on
  the field (`Npc.BOOK_AT_HIP`, and `Npc.BOOK_STOWED` for the book he
  fights with).
- Fixed: restyling someone who already had a face (`Npc.restyle`) left
  the face pointing at the old, freed parts (script errors every frame).
  The face now finds its new parts. In play the field restyles before
  faces are added, so it didn't show there.
- Tests: `_mine.gd` (new: the hill past the edges, earth over the
  entrance, the mouth open, the floor going down inside, walls at the
  wings), `_camp.gd` (turning back after a chat, heads straight after a
  chat and a remark), `_carry.gd` (the book's new spot), `_face.gd` (a
  face after a restyle). Screenshots: `_shotmine.gd` (the mine from four
  angles), `_shotbook.gd` (Albert from four sides, both versions).


- **Small talk on the field** (Thiago): people chatting among themselves
  get small, see-through balloons with no name and no blips, typing out
  and clearing themselves (`FieldScene.chatter`; only shown while they're
  on screen). The game goes on.
- **Ambient lines**: come within a few metres of someone in the camp and
  they say a short line from their own small pool, taking turns (each
  person waits a while before the next); one at a time. They can be
  talked to straight away; talking stops the small talk.
- **The two attacked are helped to the campfire** after the guards'
  scene: the wounded leaning on the other, two soldiers with them,
  talking it over as they go ("What happened out there?" / "Six, maybe
  more. Masks and cloaks."...). Nobody in that group can be talked to
  until they're done; then the two sit on the logs by the fire, the
  others tending them. Coming back later, that's where they are.
- A conversation counts as going on between its lines too, so someone
  nearby saying their ambient line can't cut into it.
- The scene camera checks its own shot now and pulls back until everyone
  in the conversation is in it, wherever the scene starts.
- Tests: `_camp.gd` (ambient small talk, the walk to the fire, not
  talkable till done, seated by the fire). Screenshots: `_shotcamp.gd`.

## Everyone in the shot

- In the field's story scenes Albert's and Merlowe's lines fell back to
  the bottom bar: they trailed behind, out of the shot (Thiago). Now, when
  a story scene starts, they step up beside Wyr (Albert left, Merlowe
  right), and the camera frames everyone in the conversation
  (`FieldScene.frame`, `party_points`). A speaker just out of frame keeps
  a balloon at the screen's edge pointing their way; only someone behind
  the camera (the shout from the road) gets the bottom bar.
- Tests: `_camp.gd` (everyone who speaks in a scene is on screen).

## Talking works; people walk round things; "wrong way!"

- **Fix: Confirm did nothing on the field** (Thiago): the subtitles took
  every Confirm press, even with no line up, so you couldn't talk to
  anyone (or swing in dungeons). They only take it while a line is up
  now. The tests press the key itself now.
- **"J: Talk"** (or the pad's button) shows at the bottom when someone's
  in reach, with the marker over them.
- **People walk round things** (Thiago): a walking grid (`FieldNav`) built
  from the room's solids and the people standing about routes every walk
  in the camp (patrols, the Captain, the driver, the quartermaster, the
  guards, those running to help or going out). The patrol no longer
  walks through the tent. The fences, the logs by the fire, the banner
  pole, the mine's frame and the sign are solid now (the party bumps into
  them too).
- Fix: the plane's collision box lay across it (north-south, blocking its
  door); it runs along it now.
- **Wrong way!** (Thiago): pushing at the camp's edge, Albert or Merlowe
  calls Wyr back in a passing balloon ("Wyr? The mine's the other way.");
  the game goes on, and it clears by itself. Rooms mark their edge with
  the "bounds" group; the camp gives its own lines (`wrong_way_line`).
- Options: the Renderer's description fits the menu now, and any
  description too long for its row is drawn smaller (`Settings.fit_size`;
  the pause menu and the title screen).
- Tests: `_camp.gd` (Confirm talks, the prompt, nobody walks through
  anything all the way through, the wrong-way remark), `_carry.gd`
  (Confirm swings in a dungeon), `_options.gd` (every description fits).

## Speech balloons on the field

- On the field, lines pop up in a **speech balloon over the speaker's
  head** (Thiago): the menus' style (a dark panel, a thin gold border),
  the name at the top, a tail down to them, typing with the same blips;
  it pops in, follows them if they move and stays on screen. Someone not
  on screen (the shout from the road) still gets the bottom bar.
  Cutscenes keep their subtitles.
- The letterbox comes in only for story scenes (the quartermaster, the
  guards, the attack); a plain chat with someone has none.
- Tests: `_camp.gd` (balloons, letterbox or not, the off-screen shout).

## The camp comes alive: arriving, the pouch, the guards, the attack

- **Scenes and talking on the field**: a room's decor can run scenes
  (`FieldScene.scene_begin` / `say` / `scene_end`: the party stops, the
  letterbox and subtitles come in, the camera holds a shot with
  `FieldCamera.hold_shot`). Outside dungeons, Confirm talks to the person
  in front of you (a small marker shows who); NPCs who can be talked to
  are in the "talkable" group with an `on_talk`. Story flags in
  `FieldState.flags`. The party have faces on the field too.
- **Arriving at the camp** (once): someone walks from the plane's door to
  the transport's cab; the Captain gets off by its middle door and walks
  slowly to the plane; soldiers near him stop and salute (not those on
  guard duty or patrol); the transport turns round and leaves down the
  road, fading out past the fence. The party starts beside the transport.
- **The quartermaster**, by the plane: heading north the first time, he
  calls the party over and explains the field pouch (in-world: potions,
  ethers, a revive draught; "come back and I'll fill it again"). Talking
  to him later refills it (`FieldState.restock`).
- **The guards** stop the party at the mine and explain: the diggers broke
  into the old ruins two weeks ago, people keep going missing, someone's
  been slipping in through the air shafts. Then a shout: two soldiers
  come up the road, one wounded (bandaged, bloodied) and leaning on the
  other: attacked on the road. Everyone off duty runs to them; two go out
  down the road to look (fading out). Albert asks if they should help;
  Merlowe says they have their own orders; the guards wave them in.
- **Albert holds a spellbook and Merlowe a short staff** (a short
  sword's length, a small sun disc on top), to tell them from the party's
  Mage and Cleric (Thiago); put away, the book's at his right hip and the
  staff at her left. In fights too (the same moves; `Npc.HELD`, look key
  `weapon`).
- **Fading in and out**: a dithered dissolve in the PS1 shader (a `fade`
  uniform on the figure's own copies of its materials; `Actor.fade`) for people arriving at or
  leaving a scene near its edge. The camp's grass and road now carry on
  past the fence, so the edge of the world never shows.
- Everyone in the camp has a line or two when talked to (changing after
  the attack). New voices: soldier, soldier2, quartermaster, wounded.
- The plane's door is on the camp's side now; the transport has a side
  door (in the opening's shot too); the party starts beside it, on the
  camp's side.
- Tests: `_camp.gd`. Screenshots: `_shotcamp.gd`.

## Weapons put away, the Captain's "Wait.", a faster run

- **Weapons away outside dungeons** (Thiago): rooms say whether they're a
  dungeon (`FieldRoom.dungeon`; the Outskirts camp isn't). At the camp
  Wyr's sword is sheathed at the hip and Albert's and Merlowe's staffs are
  slung on their backs; entering a dungeon room, they're out again. No
  swinging at the camp (Wyr can talk to people there later). In the bus,
  Wyr's sword is sheathed too (nobody wants a sword in the eye).
  `Actor.sheathe()`.
- **Soldiers carry their swords sheathed**; those on guard duty (the two
  at the mine's mouth, the two patrols) hold a spear. The Captain has his
  sword at his hip; Albert and Merlowe carry their staffs on their backs
  in cutscenes. NPC looks: `sidearm`, `back`, tool `spear`.
- **The bus scene's ending** (Thiago): the Captain steps in at the front
  and calls everyone out from there; they get off by a **door in the
  middle** of the left side (the bench is split for it), nearest first.
  Wyr, Albert and Merlowe go to follow; the Captain raises his hand:
  "Wait." They stop, and he walks down the aisle to them: "You three.
  Yours is a much more sensitive and dangerous mission." Albert and
  Merlowe, then Wyr, leave by the same door.
- **A faster run on the field** (Thiago): 6.2 m/s (was 4.5); holding
  Sneak (Shift) walks, about 2.3 m/s. Chasing enemies scale with it (5.6
  m/s, still a little slower than you).
- Tests: `_carry.gd` (weapons at the camp and in dungeons, no swing at the
  camp, soldiers, guards, Albert, the bus, the run and walk speeds);
  `_intro.gd` (the Captain at the front, Wait, the middle door).
  Screenshot: `_shotcarry.gd`.

## The bus: seated and standing soldiers

- Inside the bus (Thiago): ten soldiers sit on the benches facing the
  aisle (hips on the seat, legs down, hands on their knees) and three
  stand holding on to the grab poles; the benches stop short of the back,
  where Wyr, Albert and Merlowe stand, and the aisle stays clear down the
  middle. `Actor.sit()` and `Actor.hold_pole()` (through the animator's
  pose layer, so faces and gestures still play on top).
- Getting off: the soldiers stand up (or let go of the pole) first, then
  file out at the front, nearest first, the camera watching from the
  back; the Captain waits until they're off before "Wait. You three." He
  steps aside to let Albert and Merlowe by. The trio's close-up and the
  salute shots were re-framed around the standing soldiers and the
  Captain.
- Tests: `_intro.gd` (seated and standing soldiers, the clear aisle,
  everyone off before the Captain's orders). Screenshot:
  `_shotbusinside.gd` (the bus from the scene's camera spots and the
  benches side on).

## Livelier figures in cutscenes: faces, looks and fidgets

- **Faces** (`Face`, `scripts/cutscene/face.gd`) on every cutscene figure
  (NPCs and the party): expressions from the eyes, with small brows (and
  a mouth) that only appear when an expression needs them, so a neutral
  face looks as before. Neutral, happy (squinted eyes, a small smile),
  surprised (wide eyes, brows up, mouth open), stern (brows down at the
  middle), sad, worried, stressed. Everyone **blinks** now and then.
- **Brows stand out**: their colour is picked to differ from the eyes and
  from any marking right behind them (Thiago).
- **Eyes never vanish into a marking** (a general rule, Thiago): a face
  marking the eyes sit on or touch (a badger's stripes) gets a lighter
  shade when it's too close to the eyes' colour (a darker one for light
  eyes), in `Figure._clear_eyes`, for every head. The badger's stripes are
  now charcoal, not black.
- **Wyr's face is subtle** (Thiago): faint expressions, no brows or mouth,
  except when surprised or stressed (in danger).
- **Heads turn** to look at someone (`look_at_point`, on top of any
  animation through `FigureAnim.extra`). Idle figures **glance about**
  and **fidget** now and then (shift their weight, a hand to the back of
  the head, a tug at the belt), at random so a crowd isn't in step; not
  while working, walking or gesturing. The camp's soldiers too.
- The bus scene: everyone turns to look at whoever's talking; each line
  carries its speaker's expression (Albert worried about the missing
  people and surprised at "Look!", the Captain stern giving orders, then
  worried for the two soldiers, Merlowe's wry smile...); Wyr is taken
  aback when the Captain singles the three of them out.
- The bus scene's No answer (Claude's wording) is approved by Thiago.
- Tests: `_face.gd` (every species' eyes found, brows that stand out, expressions, blinking,
  head turns, fidgets, Wyr's subtle face). Screenshot: `_shotfaces.gd`.

## Wyr's new look

- **Wyr's figure follows Thiago's reference sheet** (the Knight, in
  battle, on the field and in cutscenes), kept in the same simple style as
  everyone else so Wyr doesn't stand out: grey-beige fur, cream muzzle and
  cream lop ears (pink inside), brown eyes, a fringe and side locks under the helm, long hair in a
  **ponytail** (grey hair tie) down the back, the pink scar where the tail
  joins, longer boots (rabbit feet). Colours kept muted (`Figure.WYR_*`).
  Other rabbits keep the plain rabbit head.
- Still to come with the story: the hair coming loose, the helmet off,
  the blue sclera. The light blue marks under the eyes are left out for
  now (Thiago).
- Tests: `_wyr.gd`. Screenshot: `_shotwyr.gd` (Wyr turned round).

## The bus scene, the Outskirts camp, Albert and Merlowe

- **The bus dialogue** (Thiago's script, wording tidied; the opening now
  has ten shots): Wyr meets Albert and Merlowe, who are nameless
  ("Arcanist", "Physician") until they introduce themselves (Wyr shows as
  "Knight" until saying their name). Wyr answers whether they've been
  briefed (**Yes / No**: a choice box above the subtitles, Up/Down or the
  mouse, Confirm); No has its own short explanation of the mission. Then
  the camp comes into view (the bus rolling up the track, the barracks
  still being hauled in on ropes), the Captain comes down the aisle and
  gives the orders, the other soldiers get off, Albert and Merlowe
  salute and leave, Wyr salutes and follows, and the field opens.
- **Highlighted phrases** in subtitles: `*non-lethal*` shows in a warm
  colour without the asterisks.
- Speakers gesture as they talk; Wyr nods and salutes (`Actor.TALK`,
  `NOD`, `SALUTE`, `HAUL`).
- **The cast** (`Cast`): Albert (fox, blue robe), Merlowe (domestic cat,
  long blue coat), the Captain (golden retriever, red armour with a cape,
  gold trim and big pauldrons). Own voice blips. Soldiers wear blue like
  Wyr; **red is for high-ranking officers** (Thiago). `Npc.soldier_look()`
  makes the soldiers (all the same blue; armour, helmets on most).
- **The Outskirts** (`outskirts.tscn`, `OutskirtsDecor`): "Outskirts of
  Geldast's Coal Mines", the camp outside the mine and **where New Game
  starts** (and where you come back after losing). The mine's mouth and
  rails, the track with the parked bus, tents (the officers' one red), a campfire, supplies and
  a quartermaster, the fuselage barracks, fences, guards, patrols and
  soldiers by the fire. Solid things block the party. The mine's door
  leads to the test hall for now. Resting and restocking come with
  Stage 4.
- **Albert and Merlowe in the party:** the Prologue's Mage and Cleric now
  wear their looks on the field and in field fights and go by their
  names (`Npc.restyle()` keeps the class, the staff and its spell marks).
- Fixes: looping timers in cutscenes belong to their figure (no errors
  when a set is cleared); NPCs in cutscenes no longer show the fighters'
  ring; tents are proper A-frames.
- Tests: `_intro.gd` (ten shots, the cast, the choice and the No branch,
  names, highlights, the camp, the field in the Outskirts with Albert and
  Merlowe), `_newgame.gd`. Screenshots: `_shotbus.gd`, `_shotcast.gd`.

## NPCs for cutscenes; digging and prying in the opening

- **NPC figures** (`Npc`, `scripts/cutscene/npc.gd`): townsfolk built from
  parts like the party (so they breathe, walk and play pose sequences
  the same way). 22 species (the party's and enemies' animals plus fox,
  cat, dog, mouse, deer (antlers or not), horse, badger, otter, owl, mole,
  sheep); **no humans** (Haidran's people are animals; the main villain
  will be a human). Heights from a small child (bigger head) to very
  tall; slim / average / stout builds. Outfits: tunic, apron, overalls,
  robe, cloak, patched hoodie, vest; hats: hard hat, goggles, hood, cap,
  straw hat, headscarf; a tool belt; a tool in hand (shovel, pickaxe,
  crowbar, lantern, basket). Muted colours. A look is picked by hand, or
  `Npc.random_look(seed)` makes one (the same seed, the same person) for
  crowds.
- **Work animations** (`Actor`): digging with a pickaxe (over the head and
  down hard, grit flying), shovelling (blade in, scoop, a turn, dirt
  tossed onto a heap), prying with a crowbar (reach in, lean back with a
  foot braced, strain, ease off). `FigureAnim.play_sequence()` plays such
  a sequence on any figure; `Actor.hold()` puts a tool in a figure's hand
  (putting its weapon away); `Actor.loop_sequence()` repeats one with
  moments for effects.
- The opening: shot 3's diggers are now a badger in overalls and a hard
  hat with a pickaxe, and a fox in a headscarf shovelling; in shot 6 the
  Ratkin and the Bandit Arcanist work crowbars into the elevator's gap
  (the doors shudder and creep a little wider, never open), the Kobold
  keeps watch; shot 4's townsfolk (a child among them) and the crane
  operator (an otter in goggles) are NPCs.
- Tests: `_npc.gd`. Screenshots: `_shotnpcs.gd` (the line-up),
  `_shotwork.gd` (digging or prying close up).

## Prologue: the opening's wording

- The narration's wording fixes, with Thiago's OK: "a civilization that
  ruled", "for lack of a better name", "glean", "Wars have risen", "Those
  ruins were also how I ended up involved with the past"
  (`IntroCutscene.LINES`, `prologue-design.md`). `_intro.gd` checks them.

## Prologue: the cutscene system and the opening

- **Cutscenes** (`scripts/cutscene/`): `Cutscene` plays a story written in
  a script's run(): in-engine sets, a camera gliding between set points,
  black fades between shots, narration and dialogue as subtitles. The
  PS1 screen filter applies as everywhere else.
- **Subtitles** (`CutsceneUI`): letterbox bars, the line typing out in the
  lower bar (readable over any picture) with the speaker's name above it
  for dialogue. Confirm (or a click) shows the rest of the line, then
  moves on. **Hold Esc** (the pad's Start) for a second to skip the whole
  cutscene; the hint sits in the upper bar, a ring fills while held.
- **Voice blips** (`Voice`): made in code, no sound files; each character
  has their own pitch and wave (the older Wyr narrating: low and warm;
  Wyr, the two soldiers and Aurora too). They follow the Sounds volume.
- **The opening** (`IntroCutscene`, `scenes/cutscene/intro.tscn`): Thiago's
  eight shots, narrated by an older Wyr, each a low-poly set built in
  code (`IntroSets`, from `Props` and `Actor`): the Architects' cities lit
  at night from high above; a grassy field of wrecked cars, a dead digger
  and a broken road; a boar and a hyena digging into a fallen apartment
  block down to a steel door; a town made of a broken plane, car shops and
  a crane lifting a platform to a half-ruined building, at dusk; two
  armies charging (riders on bikes with lamp-post lances; black as they
  meet); the three treasure hunters (Ratkin, Bandit Arcanist, a Kobold on
  guard) prying open an elevator; the tread bus on a broken highway; and
  inside it, soldiers in the Empire's red with other fur, and Wyr with the
  two soldiers at the back. Then the field opens (the bus dialogue comes
  later).
- **New Game** now plays the opening first (`IntroCutscene.start`).
- `FigureAnim`-driven figures in cutscenes: `Actor` hides names, rings and
  attack areas, recolours extras and walks or loops a move (once the
  figure is built: sets are put together before they go on screen).
- Tests: `_intro.gd` (the whole opening, Confirm on every line, then the
  field), `_newgame.gd` (New Game plays it; holding Esc skips to the
  field). Screenshots: `_shotintro.gd` (FROM / TO pick the shots).

## Prologue design: the opening cutscene

- `prologue-design.md`: the opening cutscene's script (eight shots,
  narrated by an older Wyr), the Architects, and the elevator trio being
  the mine's treasure hunters.

## Prologue fixes from Thiago's play-test (19 Nov)

- **Walking on the field had no leg movement** (figures slid): the walk
  cycle measures how far a figure moved each screen frame, but on the
  field figures move on physics ticks (60 a second), so on a faster
  screen most frames saw no movement. `FigureAnim.speed_override`: field
  walkers and field enemies now give the animation their real speed
  (fights still measure it as before). Test `_fieldwalk.gd` (physics at
  20 ticks against 60 frames to recreate it).
- **Escaping counted from anywhere in the room**, whenever you steered
  roughly towards a door. Now it's a zone in front of each door: the
  doorway's width plus 0.6 m either side, 3.2 m deep, shown on the floor
  during the fight (it lights up while you escape). You have to be in it
  and steering out (within 50 degrees). `FieldRoom.exits()` now gives
  each door's width and the way into the room. `_fieldfight.gd` checks
  far away, along the wall and in the zone.
- **Thrown enemies flew through the room's walls**: ragdolls only collided
  with their own floor. In field fights the room's solid shapes (walls,
  pillars, crates) are on the ragdoll layer too. Test `_fieldragdoll.gd`
  (a throw at the wall: 7.9 m with it, 13.9 m, past the wall, without).
- **A soldier dropped out of the room after a win** (the Cleric, beside
  the steps room's wall): the party was lined up in a straight line
  behind Wyr, through the wall. After a fight everyone now stands where
  they ended it (`FieldFight.party_pos`, the trail through them), and
  any follower placed behind a wall from Wyr or over no floor is moved to
  Wyr (`FieldScene._settle_followers`, a frame or two after placing).

## Handoff notes brought up to 1.0.1

- `HANDOFF.md`: 1.0.1 is the current release (its builds don't include the
  Prologue); what 1.0.1 changed; mouse-button keys and the Renderer
  option under Where things are; Coryn as a play-tester and the crash to
  watch for.

## 1.0.1 additions: play-test requests and a crash option

From Thiago's and Coryn's play-tests (19 Nov). All in the 1.0.1 builds.

- **Mouse buttons as keys** (`keybinds.gd`, both Change Keys pages): the
  middle button and the two side buttons (Mouse 4 / Mouse 5) can be a
  key's main binding, saved like keys (codes from `Keybinds.MOUSE_BASE`
  up). Left click (menus) and right click (camera drag) can't be taken; a
  left / right click while waiting for a key still cancels.
- **Jump's reach** (`battle_arena.gd`, `_show_range_ring`): aiming Jump
  (and Teleport) draws a teal ring at the move's reach (8 m) around the
  fighter, gone when the aiming ends.
- **Energy spells: tap after the code** (`battle_menu.gd`,
  `battle_arena.gd`): before the code, the prompt reads "1) TYPE ...
  2) then TAP ..." and the code stretch shows the tap pips faintly
  ("CODE, THEN TAP"). Once the code is in: a "CODE IN! TAP J!" popup over
  the Mage, the stretch turns pink and pulses, the pips fill per tap, a
  big "< TAP J!" sits beside the bar, and the prompt counts the taps.
- **Single Target / Area icons** (`battle_menu.gd`, `Moves.hits_many`):
  attacks in the combo menu and known Arts in the Arts panel show a
  crosshair (one enemy) or an orange ring with three dots (an area of any
  shape, or Chain Lightning's chain).
- **Shout stuns into Sword Spin** (`_push_out`): everyone Shout pushes is
  stunned (can't walk; a turn that comes up waits) until the follow-up has
  really struck: the stun is held while the Ogre's Sword Spin is still
  pending (`stunned_by`), so a party turn stopping the clock can't let them
  walk out. `push_out_stun_extra` 0.25 s after it.
- **Golem Smash arms** (`figure_anim.gd`, `_smash_side`): the Right / Left
  Golem Smash wind-up raises the arm on that side (by
  `aim_offset_degrees`), and the blow comes down with that arm. It used to
  always raise the right arm.
- **Renderer option (Windows)** (`settings.gd`): Options > Renderer:
  Vulkan (default) or Direct3D 12, applied at the next start. Coryn's game
  closed without an error mid-fight (the log stops mid-line at 32 KB, in
  Round 11), the kind of crash a graphics driver causes; the project
  forced Direct3D 12 on Windows (`rendering_device/driver.windows`), which
  is removed: the base driver (Vulkan, falling back to D3D12 by itself)
  is used, and choosing Direct3D 12 writes `user://renderer.cfg`, which
  `application/config/project_settings_override` loads at start-up.
- Tests: `_mousekeys.gd`, `_v101fight.gd`.

## Version 1.0.1

- A patch release from the 1.0.0 code: the play-test requests above,
  Shield Bash's charge and AI allies running on the spot (below). The 1.0.1
  builds don't include the Prologue work above (New Game and the field):
  they were exported from 1.0.0 plus these two fixes. `RELEASES.md` has
  the player-facing notes; README points at 1.0.1.

## Shield Bash is a real charge

- Shield Bash used to teleport the Knight beside the enemy in one frame,
  while its animation lunged their body about 4 m further, through the
  enemy, and slid it back. Now (`battle_arena.gd`, `_shield_bash_charge`):
  a 0.12 s wind-up on the spot (crouched behind the shield), then they run
  the gap in 0.22 s, speeding up, with a swing sound and a dust trail, and
  the shield slams in on arrival (a blunt hit sound). Where they end up is
  unchanged (beside the enemy, kept inside the arena), and so is the
  sooner next turn.
- `move_anims.gd`: a new Shield Bash animation keyed to that charge (no
  "dash" key: the Knight really moves now). `figure_anim.gd`: a move
  marked `"charge"` doesn't play the walk cycle on top of its own legs.
- Test: `_shieldbash.gd` (no teleport, the wind-up on the spot, a run over
  many frames, the body stays with the Knight, ends beside the enemy).

## Prologue, Stage 3: fights in the room

- **Engaging an enemy on the field starts the fight right there**: a short
  battle transition (a flash, then black bands slide across: an original
  take on the old-school kind, time for the music to change), then the
  battle in field mode (`BattleArena.field_fight`, run by
  `FieldFightDirector`). The arena is the room's `battle_area` (flat
  floor only for now), the room itself shows round the fight (walls cut
  away as on the field), and pillars and crates (the "obstacle" group)
  are round obstacles. **Every enemy in the room joins**, and everyone
  starts where they stood. The camera starts from the field's angle.
- How it started:
  - **Ambush** (a swing from behind, unseen): the party starts with 50 AP.
  - **Normal**: 0 AP (field fights always start from 0).
  - **Caught**: 0 AP, the whole party knocked down, the enemies ahead on
    the timeline (55-70), and no AP recharge until everyone is up.
- **Escaping**: steer towards a door (within 35 degrees) for 2 s; a bar
  shows it filling. The room resets (enemies back where they started,
  calm for 2 s) with the party just inside that door. Set fights will be
  able to forbid it (`FieldFight.can_escape`).
- **After a win**: the Victory panel (experience earned, items found;
  enemies don't drop Credits), Confirm to go back to exploring. HP and
  the item pouch carry over (downed members come round with 1 HP); the
  found items go into the pouch. Experience adds up (no levels yet).
  Placeholder numbers: `scripts/field/field_rewards.gd`.
- **Beaten enemies stay gone** (leaving and coming back too) until a save
  point (`FieldState.rest`, used by save points in Stage 4).
- **Losing**: the defeat panel, then the party wakes up healed at the last
  save point, or the dungeon's entrance before one. Everything beaten
  stays beaten. (Boss retries come with the boss.)
- `FieldState`: the Prologue's party, HP, pouch, experience, beaten
  enemies and respawn point, shared by the field and the battle.
- In field fights the soldiers fight on their own and can't be switched to
  yet (`FieldState.steer_unlocked`), the Tab hint is hidden, the pause menu
  has no Restart, and the Boss Rush's end hints and round keys are off.
- Music: field fights play `audio/music/field_battle` once it exists (its
  own theme, to be picked); the battle theme until then.
- Test rooms: fight areas set, the hall's pillars and crate are obstacles,
  the Living Armor guards the steps room's floor (not the platform), the
  doors name themselves for escaping ("through the north door").
- Tests: `_fieldfight.gd` (`_field.gd` and `_fieldenemy.gd` now keep fights
  off: `FieldScene.fights_on`). Screenshots: `_shotfieldfight.gd`.

## Prologue design: the first rooms

- `prologue-design.md`: the dungeon room by room, from the Outskirts
  through the mine (Entrance, Lobby, Mines West, the Secret Path) to the
  Ruins Lobby (first draft).

## Prologue, Stage 2: field enemies

- **Enemies on the field** (`FieldEnemy`, `scripts/field/field_enemy.gd`):
  placed in a room under "Enemies", each with its fight figure (no names
  or attack areas shown out here). Each is set up on its own:
  - Patrolling: a "Patrol" child with Marker3D points, walked round and
    round or there and back, pausing at each. Or standing guard, turning
    between look angles.
  - Sight, drawn on the floor: a cone (7 m, 70 degrees; walls cut it
    short and block it), plus a 2.5 m all-round radius that only hears
    running. Or a full circle (the Living Armor in the test steps) that
    only notices running inside it, never walking or sneaking.
  - **They move at your pace while unaware:** standing still freezes them;
    sneaking (or a half-pushed stick) slows them to match.
  - Seen: a "!" and a short start, the sight turns red, then a chase in
    real time (4 m/s: faster than a patrol, a little slower than you).
    Out of its sight (or 1.4x its range) for 2.5 s, it gives up and walks
    back to where it started, at your pace, still watching.
- **Sneak** (new action: Shift, the left trigger; in Change Keys and the
  Controls page): half speed, and quiet.
- **The field swing** (Confirm): Wyr swings the sword. Hitting an enemy
  from behind before it has noticed the party is an **ambush** (the party
  will start with 50 AP); any other hit starts a **normal** fight; being
  touched is getting **caught** (knocked down, enemies ahead). Until
  fights in the room exist (Stage 3) a message says which start it would
  be and the enemy leaves the room; entering the room again brings it
  back. `FieldScene.engage()` / `engaged` is where Stage 3 hooks in;
  `FieldRoom.reset_enemies()` puts everyone back (for escaping).
- Test rooms: a Ratkin patrols past the hall's north door and a Kobold
  Archer stands guard in its corner; a Bandit Arcanist walks a loop in
  the test steps and a Living Armor guards the platform (full circle).
- Tests: `_fieldenemy.gd`. Screenshots: `_shotfieldenemy.gd`.

## Prologue, Stage 1: exploring (the field)

- **New Game** on the title screen (above Boss Rush) starts the Prologue.
  It opens a page first: the Prologue is a short story set piece, and Boss
  Rush and Round Select are the places to test the combat system (Start
  the Prologue / Back). Boss Rush, Tutorial and Round Select are unchanged.
- **The field** (`scenes/field/field.tscn`, `scripts/field/`): the party
  walks through rooms (loading areas), one loaded at a time.
  - `FieldWalker`: Wyr (the Knight) leads, steered with the move keys or
    the left stick, relative to the camera (4.5 m/s, smooth starts and
    stops, turns to face the way it walks). The two soldiers follow along
    the leader's trail, 1.4 m apart, catching up when they fall behind
    (placeholders: the party's Mage and Cleric figures). Same figures and
    walk cycle as in a fight, without the floating names and reach rings.
    Walls and ledges stop the party; the party doesn't bump into itself.
    Anyone who falls out of a room is put back by the leader.
  - `FieldCamera`: free, with the fight's controls and Options (camera
    keys, right stick, right-drag, wheel, Camera speed, Mouse sensitivity,
    Invert), but every room has its own set angle (camera_yaw / pitch /
    distance): entering a room snaps back to it, and the reset key returns
    to it.
  - `FieldRoom`: rooms are built in the editor from CSG shapes with
    collision; plain coloured materials become the PS1 material at
    start-up. Walls in the "wall" group are cut away while they're on the
    camera's side (they still block the way). Stairs: steps without
    collision under an invisible ramp ("ramp" group). Entries are
    Marker3Ds under "Entries". The room's name shows at the top left on
    entering.
  - `FieldDoor`: walking the leader into one fades out, loads the target
    room, puts the party at the named entry (followers lined up behind) and
    fades in. Doors only work once the leader has stepped clear of them,
    so arriving never bounces you straight back.
  - Two grey-box test rooms: Test Hall (pillars, a crate) and Test Steps (a
    raised platform up a flight of stairs), joined by a door.
  - Esc: the pause menu in a field version (Resume, Options, Change Keys,
    Quit to title) until the field menu is built. The PS1 screen filter
    and the Options apply as in a fight. No field music yet.
- `docs/prologue-design.md`: the Prologue's design (the world, the story,
  exploring, field enemies and how fights start, fights in the room,
  saving, cutscenes, the build order), with Thiago's answers.
- Tests: `_field.gd`, `_newgame.gd`. Screenshots: `_shotfield.gd`.

## AI allies no longer run on the spot

- Play-test (Round 4, the pit arena): the AI Cleric ran on the spot by the
  pit, escaping an area. Three causes, all fixed in `battle_arena.gd`:
  - Boxed in (the pit, the arena's rim or a fighter on every short way
    out), the escape kept stepping "away" into the pit's edge. It now
    takes the open direction that heads out the most, or stands still.
  - With two ways out about as short (either side of a line), it picked
    one, then the other from its new spot. The way it was already
    escaping now counts for 0.9 m (ESCAPE_KEEP_GOING).
  - Walking in for a Windup turn: once in reach, the range-keeping backed
    it out of reach and the Windup walked it back in. In reach, it now
    holds (out of danger first). Walking steps also keep 0.25 m further
    from danger than the escape line (SAFE_STEP_SLACK), so a growing area
    doesn't make it step out and back in.
- In 3 full-AI Round 4 fights: 326 / 111 frames jogging on the spot
  (Knight / Cleric) before, 16 / 9 after. New play-test count: "ai escape
  boxed". Test: `_aijog.gd`.
- README: new GIFs of the PS1 look (animated WebP, about half the size of
  the old GIFs), and the Controls table has a controller column.

## Version 1.0.0

- Project Settings, the Windows preset and the README say 1.0.0 (the
  README's download links too). The README describes the new look, sound
  and music, controller support and Options, and points Party AI and
  Command timing at Options. `RELEASES.md` has the 1.0.0 notes, and its
  version rule now reads MAJOR.MINOR.PATCH.

## AI Mage: no Enchant that leaves her nothing to cast

- Play-test (Round 5, steering the Knight): the AI Mage spent two turns on
  Enchant (30 AP) and Waited the other two, dealing no damage of her own;
  the Knight's spending left too little in the shared AP for a spell at
  her act. She now Enchants only if what's left after it, less what's kept
  for you, still covers her cheapest spell (20 AP); otherwise she casts.
- New play-test counts: "ai no ap" (an AI ally would have attacked but the
  party's AP was spent), per class. Test: `_aimageap.gd`.

## A controller notice at start-up

- Once per launch, before the title menu: "Controller support: this game
  also has controller support" over the screen, with a small gamepad
  drawing. It fades after 4 seconds, or at any key, button or click (which
  does nothing else). `title_menu.gd` NOTICE_SECONDS.

## Camera options

- Options (title and Esc): Camera speed (the right stick and the camera
  keys) and Mouse sensitivity (right-drag), each 50% to 200% (100% by
  default), and Invert camera: Off, X (left / right), Y (up / down) or
  both, for the stick, keys and mouse alike. The right stick also tilts
  the camera. Saved under `[camera]` in settings.cfg. Test: `_camspeed.gd`.
- Master volume (Options, above Music and Sounds): scales both.

## Controller support (Xbox layout)

- Every action has pad buttons (added at start-up, `Keybinds.PAD_DEFAULTS`):
  left stick / D-pad move and choose, A confirm and timed hits, B back,
  X begin the combo, Y switch party member (hold: choose), RB Parry,
  LB Defend, right stick turns and tilts the camera (tilt: up looks up,
  as with the mouse; camera_tilt_degrees_per_second), a right-stick click resets it, Menu
  pauses, View retries after a fight. The Mage's spell codes: D-pad or
  left-stick flicks.
- `Pad` (scripts/pad.gd), one node under the root: notes whether the pad
  or the keyboard was used last (`Pad.active`) and keeps raw stick motion
  away from the menus: each push of the left stick past 0.6 (let back
  under 0.35) is one press, so menus step once per push while the stick
  still walks and turns the camera smoothly.
- Hints switch to pad buttons while the pad is in use (`Keybinds.label` /
  `fill`; "Esc" reads "Menu", Enter/Backspace/right-drag mentions drop).
- Change Keys (title and pause) shows each action's pad button beside its
  key; pressing a pad button on a row rebinds it (swapping with whoever
  had it), Menu keeps the old one, Reset restores the pad too. Saved with
  the keys (`[pad]` in keybinds.cfg). Test: `_pad.gd`.

## Change Keys in the pause menu

- Esc > Change Keys: the same rebinding as on the title screen (a row
  waits for a key, Esc keeps the old one, Reset puts every key back), so
  keys can be changed mid-fight. Test: `_pausekeys.gd`.

## The last enemy's fall, and a victory theme

- When the last enemy of a fight goes down: the camera locks on it and
  comes in a little, the game slows to about a third for 2 seconds while it
  falls (a regular enemy is thrown, a boss now crumples as a ragdoll too),
  the camera stays on the body until it lies still (1.2 s at most), pans
  back to the party, then the Victory panel shows. Exports on the battle
  scene: victory_slowmo_scale / _seconds, finale_zoom,
  finale_settle_seconds, finale_pause. Skipped when the game runs faster
  (sims).
- After a win, a second after the victory jingle, the victory theme plays
  (Town3 - Sunshine Coast) until you leave the results (victory_theme_gap).


- Past the Gale Maw arena's drop there's now a gorge: a jagged rock face
  going down from the floor's edge into the dark, another rising on the
  far side, where the land carries on (`"chasm"` in the cliff's scenery,
  `ArenaScenery._chasm()`). The walls and the gorge's floor ignore the fog
  so the depths stay dark, and a few wisps of mist hang down in it. It
  follows the edge when it crumbles at half HP.

## A living title screen

- The title screen shows one of the arenas, empty, the camera slowly
  circling it (about two and a half minutes a lap) through the screen
  filter, under a dim veil so the menu reads (`TitleBackdrop`,
  `title_menu.gd` BACKDROP_VEIL). Which arena is picked at random once per
  launch.

## Sound and music

- All CC0 (public domain): Kenney's Impact, Interface, RPG Audio and Music
  Jingles packs, rubberduck's 80 CC0 RPG SFX, artisticdude's RPG Sound
  Pack, Juhani Junkala's JRPG music, cynicmusic and Wolfgang_. Thiago picked
  every sound from a listening folder (`audio_picks/`, ignored by Godot);
  only the picks are in `audio/sfx` and `audio/music`, each file's source
  in `audio/CREDITS.md`.
- `Sfx` (scripts/sfx.gd): `Sfx.play("name")` picks one of `name_1`,
  `name_2`... at random with a slight pitch wobble; the same sound isn't
  started twice within 45 ms. `Sfx.music("track")` loops and crossfades.
  It keeps playing while the game is paused. `BattleSounds` decides which
  sound goes with what in a fight.
- Fights: swings just before a melee hit lands (the Knight and Assassin
  sometimes draw the blade instead), sword/dagger, blunt and heavy (Smash)
  hits, the bow, the Mage's spells per element (Fire whooshes on the cast,
  burns on landing), fire on burning enemy skills, a chime on every timing
  hit, a bigger one when a whole bar is played with no misses, Parry
  clangs (two notes taking turns along a multi-hit chain, a Perfect Parry
  for the last of a fully parried chain, a dull clunk for a Parry too
  early), knockdown landings (light, or heavier when thrown far: the
  ragdoll's torso hitting the floor), enemies hurt (normal enemies), dying
  (their own cries for the Ogre, Dragon Hatchling, Stone Golem, Gale Maw)
  and landing and vanishing, healing spells and the HP number popping up,
  items, Revive, Teleport, Focus switching on.
- A guard's clank when an enemy's Defense blocks (or softens) a hit, and a
  blade drawn when an enemy readies a Counter.
- A whiff when the very first timing of an attack is missed (the attack
  misses entirely).
- Menus: cursor, confirm (half volume), back; taking a move off the timeline has its own.
- Music: the battle theme; the boss theme; the Living Armor and the Gale
  Maw have their own when they're the only boss; title and Round Select
  themes; the tutorial's own theme; victory and defeat jingles on the
  results screen (a victory theme after a win, quiet after a loss). The pause menu lowers the music, and a track's menu
  version (`<track>_8bit`, none yet) would play instead, at the same point.
- Options: Music and Sounds volume (100/80/60/40/20/Off), both 20% by
  default. Test: `_sfx.gd`.

## AI allies near drops

- Play-test (Round 5, Sky Ruins): AI allies backed off the holes 306 times
  in under two minutes: a jittery shuffle on the safety line. Now an ally
  backing off goes 0.6 m past the line before it stops
  (`ledge_hysteresis`), and an ally walking in to attack, with no push
  coming, may go right up to a drop (`ally_ledge_close`, 0.4 m: walking
  steers round holes anyway) instead of walking in and backing off over and
  over when its target stands by one. Sim: `tests/_ledgesim.gd`.

## Options: the screen filter, and a home for the settings

- An Options page, on the title screen (new "Options" row) and in the pause
  menu (Esc > Options): the same rows in both, saved in
  `user://settings.cfg` (`Settings.option_rows()` / `change_option()`).
- Screen filter: Normal (the PS1 look as it was: 360 lines, 48 colour
  levels, dither, full vertex wobble), Light (540 lines, smooth pixels, 96
  levels, light dither, a gentle wobble) or Off (no filter, no wobble).
  It applies at once, mid-fight too.
- The pause menu is shorter: Resume, Command List, Options, Restart fight,
  Quit to title. Move details, Command timing and Party AI moved to
  Options. The panel is wider, so the notes fit. Test: `_options.gd`.
- Ground textures: the mortar and grout lines are softer and the ground
  uses anisotropic mipmaps, so lines far away and at low angles don't
  flicker (the Town Plaza's cobbles were the worst).

## Arenas: a place for every fight

- Every arena is a place now (`Arena.setting`, built by
  `scripts/battle/arena_scenery.gd`): Town Plaza (rounds 1, 6, 7), Forest
  Clearing (2), Mountain Pass (3), Crystal Cave (4), Sky Ruins (5), Grand
  Colosseum (8-10, 13, Special), Windswept Cliff (11), Red Canyon (12),
  Training Yard (tutorial). Each has a textured floor (chunky 64-pixel
  textures made in code, no image files), the ground running out to the
  horizon (none past a drop: the land far below and clouds instead), props
  past the edges (houses, stalls, trees, crags, crystals and torches,
  pillars and arches, mesas and cacti, fences and dummies), mountains on
  the horizon, its own sky, fog and light. Short props sit near the edges,
  tall ones further out; tall ones hide when the camera gets up close.
  Looks only: nothing out there can be reached or blocks sight.
- Muted: every colour out there goes 30% toward grey and 18% darker (the
  sky 15% more), and the sun and ambient light are at 85%
  (`ArenaScenery.MUTE_GREY`, `MUTE_DIM`, `MUTE_LIGHT`), so it's easy on the
  eyes and the fighters and effects stand out against it.
- The colosseum's stands are full: a furry crowd (one multimesh, cheap)
  that bobs, and jumps when someone earns a Crowd Cheer.
- Rocks, pits and holes look natural: rocks are lumpy faceted boulders
  (their shape comes from where they stand) with smaller stones at their
  feet; pits are dark hollows with a broken stone rim; holes are black
  drops glowing deep red far down, embers rising, bones on the rim (no
  more skull rings). Lethal edges: a broken stone lip and a thin, dimmer
  red glow (no more drifting skulls). All recoloured to fit the place.

## Move animations, knockdowns

- Every party move and Art has its own animation (`scripts/battle/move_anims.gd`):
  a keyed sequence per hit, timed to its block on the combo bar (the
  build-up fills the block, the follow-through is squeezed into what's
  left). All six classes, with their Abilities.
    - Knight: Thrust is a straight forward stab; Smash drives the sword in
      deep, kicks off the enemy to pull it free and stumbles from the recoil.
    - Weapons turn on a wrist joint (WeapR / WeapL) so blades and staffs
      point where the move needs.
- Anticipation: the next move's coil starts as its block comes up on the
  bar and holds until it's played. Hit-stop: a Perfect freezes the action
  for a moment. Weapon trails (`scripts/battle/weapon_trail.gd`) and
  afterimages on dashing moves.
- A melee attacker with hits still queued follows a target that was pushed
  away, so the rest of the combo connects (it stops at a drop). The timing
  rings follow the target too.
- Tap moves grow a charge orb as you tap, up to the Perfect count, and
  their hit effect grows with it (up to 1.8x).
- Cleric: her staff turns at the wrist too. Bash is an overhead bonk, Holy
  Light a prayer and then a beam from the staff's sun disc, Divine Barrier
  the staff planted and a dome; Smite a hop into a crushing blow with a
  cross of light, Judgment a pillar of light from the sky onto the circle,
  Blessed Strike an upswing ringed in green, Sanctuary a kneeling prayer
  and a big dome, Divine Judgment a forehand, a backhand and a leaping slam
  that calls the pillar. Abilities: Healing (a green beam to the ally),
  Shielding (a dome), Haste (the staff twirled, teal rings rising round the
  ally), Full Cure (kneeling, then a pillar of light), Lifeline (a sprint
  and a streak of light along the dash).
- Assassin: each dagger turns at the wrist, with its own trail. Stab a
  quick thrust, Backstab a point-down plunge (red), Shadowstep and its Arts
  sink into a crouch and come out behind the target in a puff of shadow
  smoke (where he leaves and where he lands), Execute a leap and both
  daggers plunged in with a red X. Arts: Twin Fangs (right, then left),
  Ambush (a slash, then a kick that sends it flying), Phantom Rush (a slash,
  then a full spin), Cutthroat (a low stab, then a cut across the throat),
  Thousand Cuts (alternating cuts with afterimages, then a crossed slash
  down through it). Abilities: Hook (a chain thrown and yanked), Death
  Sentence (three Marks flare over the target), Shadow Cloak (arms
  wrapped, then thrown open; violet rings), Vanish (a step back into the
  smoke).
- Monk: fists, feet, head and shell, his guard up between blows; orange
  shockwaves, bigger the heavier the blow. Punch (jab, cross, jab), Kick (a
  front kick, a roundhouse), Heavy Punch (drawn back to the hip, driven
  through), Heavy Kick (an axe kick), Headbutt (stars round its head).
  Arts: Palm Strike (both palms), Flash Kick (a backflip kick), Knee Smash
  (grabbed and pulled onto a knee), Triple Rush (jab, cross, a flying
  kick), Mountain Crusher (a punch, two kicks, then a leap and both fists
  into the ground: rock and dust all round), Tortoise Special (a heavy
  punch, an axe kick, then a punch for every tap for as long as you keep
  tapping, arms taking turns, a small shockwave on each; then the right
  fist drawn slowly back while the left keeps going, a last big punch, a
  gold burst, and he rolls back in his shell). Abilities:
  Provoke (a beckoning hand; a red flare over the enemy), Suplex (a low
  wrestler's stance), Deep Breath (arms raised and lowered; rings rise).
- Enchant: light motes on each party member's weapon for as long as it lasts.
- The Mage's biggest Arts mix their elements into one effect, with an
  earlier lead-up: Meteor (lightning strikes, then a frost-crusted rock
  falls from the sky trailing fire), Tri-Disaster, Thermal Shock, Nova,
  Stasis (a cage of rings).
- Knockdowns: a living party member hit by a crushing blow (a Smash or 40+
  damage) or pushed 2.5 m or more is knocked down for 1.4 s
  (`knockdown_seconds`), then sits up and gets up. Pushed, it flies to
  where the push put it in an arc (higher the further it goes) instead of
  sliding there, and lies down for the full time after landing. It can't walk meanwhile, but its timeline runs on: a turn that comes
  up waits until it's up, and an attack it was winding up gets 1.5 s
  (`knockdown_grace`) extra grace to walk back in. A wall boss's breath
  (Inhale, Exhale) never knocks down. A Parry avoids both the blow and the
  throw, and a Defend keeps you on your feet (the push is still braced to
  half), so knockdowns punish a mistimed or missing reaction and bad
  positioning.
- Physics ragdolls (`scripts/battle/ragdoll.gd`): knocked down or knocked
  out, a figure's torso, head, arms and legs become rigid bodies joined at
  the neck, shoulders and hips (cone-twist joints, Jolt), thrown by the
  blow. They flail, tumble and land in a heap; ragdolls bump into each
  other. Visual only: the fight goes by the fighter's own position (a
  knocked-out member's follows its torso, for Revive). Knocked down, the
  body flies to where the push put it and, for the last 0.4 s
  (`knockdown_rise`), eases back onto its feet. Replaces the scripted
  tumble.
- Small enemies (not bosses) ragdoll when beaten: thrown away from the
  blow that beat them, harder for pushes and finishers (a burn or a stray
  hit just crumples them); after 3 s they sink through the floor. Bosses
  keep the old fade. Test: `_enemyrag.gd`. Tests: `_knockdown.gd`, `_knocklaunch.gd`, `_maw.gd`.

## PS1 look: furry figures for party and enemies, animations, a retro screen

- The look aims at a PS1 game with a furry cast. Party members are
  low-poly animal figures instead of capsules (`scripts/battle/figure.gd`),
  built from boxes, 4-8 sided cylinders, spheres and ovals under the Body
  node, so lunges, the knocked-out pose and ragdolls move the whole
  figure. The Body is the torso and keeps its class-colour material (the
  HUD reads it); the Nose is hidden, since faces and weapons show where a
  fighter looks.
    - Knight: a rabbit, beige fur, lop ears out from under an open-faced
      helm with a plume, tabard, kite shield with a gold cross, sword, a
      cotton tail.
    - Archer: a tall brown bear, tan muzzle, round ears, hood down, short
      cape, quiver, long bow.
    - Mage: a goat, cream fur, horns swept back under a pointed hat, long
      purple hair, robe, staff with an orb.
    - Cleric: a red squirrel, nasal helm with her ear tufts through it,
      mail and a white surcoat with a gold cross over her robe, staff with
      a sun disc, a big curled tail.
    - Assassin: a grey wolf, red eyes, a scar over his left eye, ears up
      through the hood, a dagger in each hand, a bushy tail.
    - Monk: a snapping turtle, hooked beak, a ridged shell over his gi,
      sash, wrapped fists, headband, prayer beads, a spiky tail.
- Heights (`Figure.HEIGHTS`), shortest to tallest: Cleric, Knight, Mage,
  Assassin, Archer, Monk. The whole figure scales with its feet on the
  floor and the name label moves up with it; reach and body size in the
  fight are unchanged.
- Animations (`scripts/battle/figure_anim.gd`), smooth, all in code: the
  figures have joints (Head, ArmL, ArmR, LegL, LegR, Tail; `Figure._rig`
  sorts the parts onto them, tails are wrapped by hand). Always on:
  breathing, a head that looks around, tail and ear sway, and a walk cycle
  that follows how fast the fighter really moves (steered, AI or pushed).
  On top, one action at a time:
    - attack, on every hit (`play_lunge(move)`): the Knight slashes, the
      Archer draws and looses, the Mage thrusts her staff, the Cleric
      swings hers, the Assassin stabs with one hand then the other, the
      Monk punches left and right, kicks on Kick and Knee moves and
      headbutts on Headbutt;
    - a hit flinch, or a stagger back on a heavy one (20% of max HP, or a
      strong blow), from `_hurt`;
    - Defend (the Knight's shield up, the others' arms crossed) and Parry;
    - casting an Ability, using an item, and a victory pose (held) when
      the end screen shows after a win.
  Combatant.animate(action) starts one; enemies (no figure) ignore it and
  keep the old body jab.

- Enemy figures (`scripts/battle/enemy_figure.gd`), picked by scene file.
  Animal folk: the Goblin Fighter is a rat (ragged tunic, rusty sword,
  round shield, pink tail), the Kobold Archer a lizard (harness, short
  bow, quiver, long tail), the Ogre Warrior a huge boar (tusks, bristly
  mane, hide armour, spiked club), the Orc Shaman a spotted hyena (teal
  robe, bone necklace, skull staff), the Bandit Arcanist a raccoon (mask,
  purple cloak, glowing tome and wand, ringed tail). Monsters: the
  Training Golem a banded wooden barrel with a target and a bucket head,
  the Stone Golem a rock giant (glowing eyes, huge fists, moss, crystals),
  the Living Armor an empty suit of dark plate (purple eyes, spiked
  pauldrons, tattered cape, greatsword), the Dragon Hatchling a four-legged
  baby dragon (horns, wings, spiked tail), the Gale Maw a colossal
  wind-spirit ram (a long muzzle where Deep Breath's black mouth opens,
  curling horns, glowing eyes, a cloud mane) with two great clawed paws
  hovering either side: they drift while idle, rise in its wind-up and
  come down when a skill lands, the Gust Sprite a cloud puff with a face, the
  Shadow Sprite a dark flame with glowing eyes. The Nose is hidden (meta
  "figure"; the open-mouth code leaves it alone).
- Enemy animations: the same animator with a style per figure (biped,
  quad, float, wall). Enemies ease into a wind-up while they prepare a
  skill (a guard for Defense and Counter stances), strike when it lands
  (`_resolve_strike`), and flinch when hit (any damage taken, party too).
  The dragon walks on four legs and flaps its wings; sprites bob and dart.
- The Gale Maw's paws fling its Gust Sprites: the paw on that side winds
  up and throws, and the sprite tumbles in an arc from the paw to where
  it already stands (`FigureAnim.fly_in`, looks only: it's in place for
  the fight at once). The message says it "flings" them.
- The Goblin Fighter is now the **Ratkin Fighter** (it's a rat); the
  tutorial and the Round 6 tip say Ratkin, and "the side away from its
  nose" is now "its face" (enemies' noses are hidden by their figures).
  The scene file keeps its name (`goblin_fighter.tscn`).
- The Orc Shaman is now the **Desert Shaman** (a hyena); scene file
  `orc_shaman.tscn` as before.
- End screen: a long round title (two enemies with long names) shrinks to
  fit beside the rank box, and is cut with "…" past 13 pt.

- `shaders/ps1.gdshader` (the figures' material): vertices snap to a
  320-line screen grid (the wobble; the PS1 drew at 240), lighting per vertex, affine texture
  mapping without filtering (ready for textures).
- `shaders/ps1_screen.gdshader`: the 3D view at 360 lines, 48 levels per
  colour channel, a 4x4 ordered dither at 60% (first tried at 270 lines,
  the PS1's 15-bit colour and a full dither: too coarse), on a layer under the HUD. Floating text
  (names, damage numbers, skill names) stays sharp: every Label3D goes on
  render layer 20, which the view's cameras skip and a second camera
  (same world, same view) draws over the low-res picture.
- Screenshots: `tests/_shotlook.gd`, `tests/_shotfigures.gd`,
  `tests/_shotportraits.gd` (each figure close up, front and back),
  `tests/_shotanim.gd` (frames of every animation, all six classes),
  `tests/_shotenemies.gd` (every enemy close up, front and back).

## Version 0.9.0

- Project Settings, the Windows preset and the README links say 0.9.0;
  the roadmap's last item (Complete fight) is ticked. `RELEASES.md` has
  the notes.

## Rank tuned from a full Boss Rush; AI backs off a Counter stance

- A Boss Rush, Rounds 1-11, all won: the party took more than its whole
  max HP in three of four boss fights (heals keep it going), so Health
  scored 0 however well it went, and Reading counted the AI allies'
  avoidable hits (10 in Round 11). Health now uses the HP still missing
  at the end (minus 10 per member who went down); Reading counts only
  hits on the fighter you steer (`avoidable_hits_you`), early Parries and
  missed timings. Estimated ranks of that run: A / B / B / C.
- Par times trimmed (every boss was beaten 55-92 s under par): Golem
  2:30, Living Armor 3:00, Dragon 3:15, Gale Maw 3:15.
- Windup: an AI ally whose target raised a Counter stance after it chose
  now backs off (a Wait) instead of attacking into it (the Mage took 38
  from the Living Armor's). Test `tests/_aicounter.gd`.
- `ai_ledge_steps` counts each time an ally backs away from a drop, not
  every frame of it (750 and 1,326 in the logs).
- Tutorial: the Assassin lessons no longer error if a turn is still in
  progress when they start (the Assassin joins after it).

## Fix: end-panel choices froze the game

- Next round (and Retry, Change party, Back to the menu) on the new end
  panel stopped on "Cannot call method 'set_input_as_handled' on a null
  value": the choice loaded the next scene while the key press was still
  being handled, and the old battle was no longer in the tree to mark it
  as used. The key is now marked first (`EndScreen.wants`), and the
  choice runs after the press (deferred signal). Test `tests/_endnext.gd`.

## Ragdolls for downed allies

- A downed party member goes limp instead of the old stiff tip-over (the
  nose used to float in the air). Strong blows (pushes, Smashes, 40+
  damage, instant kills) send the body flying away from the enemy: a
  tumbling arc about 1.4 m high and 6 m long, a bounce, a slide, then
  flat on its back. Anything else makes it flop over where it stands.
  Bodies never fly over an edge. Revive stands them back up.
- `Combatant.make_limp` / `unlimp`, `BattleArena._start_ragdoll` /
  `_tick_ragdolls`, exports `ragdoll_fly_speed`, `ragdoll_fly_up`. Test
  `tests/_ragdoll.gd` (FRAMES / SHOTS for pictures).

## Victory and Defeat screens

- Design: the Victory and Defeat Screens doc, settled in chat.
- A panel over the frozen battle 1.2 s after the last blow, the camera
  turning slowly behind it (`scripts/battle/end_screen.gd`). The old
  placeholder text and key line are gone; the old keys still work.
- **Victory:** banner, round and enemies, time, turns, and an S / A / B / C
  rank (Health, Timing, Reading, Pace, 25 points each; S 85, A 70, B 50)
  with the best rank per round saved. A Fight summary page shows where
  the rank came from, the party and the fight's totals.
- **Defeat:** banner and the enemies' HP left, Retry first. A What went
  wrong page: enemy HP bars, the 3 sources that hurt most (AVOIDABLE
  tagged), who went down to what, and a tip.
- New: `Encounter.par_seconds` (rounds 8-11 set), `EnemySkill.tip` (set
  on the bosses' trickier skills, worked out from the rules otherwise),
  `Settings.best_rank` / `record_rank`, the report keeps the last hit
  before each down, counts `timed_hits`, `timing_misses`, `arts_found`,
  `max_ap_peak`. Choices include Change party and Back to the menu.
- Tests `tests/_endscreen.gd`; screenshots `tests/_shotend.gd`.

## AI allies don't push a casting enemy's area onto the party

- A Round 8 log: an AI ally's push moved the Golem mid Right + Left Golem
  Smash, and the second half landed on the side everyone had crossed to
  (224 damage, all four hit). AI hits no longer push an enemy preparing a
  strike whose area moves with it (`_carries_area`: not placed on the
  party, not arena-aligned); Gust Sprites (Lightweight) still get pushed.
  Your own pushes still work, so it stays a trick you can use. Counts
  `ai_pushes_held`. Test `tests/_aipush.gd`.
- `tests/_tut.gd` walks round an enemy only in the rock and Assassin
  lessons (the detour put the Knight into the Golem's area in the dodge
  lesson).

## Items: Potion, Ether, Revive

- Design: the Items Design doc (pouch, numbers, AI rules), settled in chat.
- **A pouch per fight:** 3 Potions, 2 Ethers, 1 Revive (`pouch_potions`,
  `pouch_ethers`, `pouch_revives`), refilled every round, shared by the
  party, shown under the AP bar. The tutorial starts empty.
- **Items** in the command menu (no longer "coming later"): a list like
  Abilities with counts instead of AP. One Ability or one item per turn;
  Attack and Wait stay open. Potion 35% HP to any ally; Ether 40% of max AP;
  Revive brings a downed ally back at 50% HP (at the party's start after a
  fall), safe from whatever enemies are casting right then.
- **AI allies** use the Revive on a downed ally and a Potion on themselves
  under 35% HP when no Cleric can heal them; never Ethers.
- `Combatant.revive()`, `Moves.Target.DOWNED_ALLY`, `scripts/battle/items.gd`.
- Command List: an Items group. Move details describe each item.
- Tutorial, lesson 7: an Items note, then use a Potion on the hurt Knight
  and Revive the Archer.
- Test `tests/_items.gd`; screenshot `tests/_shotitems.gd`.

## Cleric: Lifeline; version 0.8.0

- **Lifeline** (Cleric, 30 AP, another ally within 8 m): she dashes beside
  the ally, out of whatever area she stood in, and both heal 15% of their
  max HP. An escape that heals, for damage she can't Parry. AI Cleric
  (`_ai_lifeline_target`): after Full Cure, when she stands in a revealed
  area and an ally in reach stands clear of it, or when both are under
  60% HP. Abilities on another ally with a `range` now only list allies in
  range. Tutorial text and the move info mention it. Test
  `tests/_lifeline.gd`.
- Version 0.8.0 (Project Settings, Windows preset, README links);
  `RELEASES.md` has the notes.

## Shadowflare: time to run out; effects outlive a downed caster

- **Shadowflare** (any growing circle) stops either when contained (all 3
  sprites hit) or at full size, and then waits long enough for the slowest
  party member to walk out of it from its middle: its radius at their speed
  plus `flare_run_out_extra` (0.8 s battle time). Before, a contained one ran
  6x faster (`contained_cast_speedup`, removed) and a full-size one struck the
  moment it got there. Stopped while grey, it's revealed at once.
  `tests/_shadowphase.gd`. AI-only Living Armor fights: 5/10 -> 10/10 wins,
  Shadowflare damage 3,156 -> 1,019.
- **Effects outlive their caster:** a status counts down on its caster's
  turns; with the caster down (or gone) it now counts down on its holder's
  own turns instead (`Combatant._ticker`). A downed Mage's Enchant never ran
  out before; same for Shields, Siphon, Taunt and the rest. `tests/_mage4.gd`.

## AI allies: dodging, positioning, ledges, Shadowflare; Lesson 6 fix

- Four play-test logs (Rounds 8-11) and new AI-only boss sims
  (`tests/_bosssim.gd`, now with GREY=0 / FLANK=0 / REACT=s switches)
  showed the cause of most AI deaths: a skill lands about 0.45 s of battle
  time after its reveal, and allies waited 0.4 s before dodging (0.2 s for
  strikes that can't be Parried), so they almost never got out. About half
  their damage from dodgeable strikes would have missed with a prompt dodge.
- **Reaction:** `ally_react_seconds` 0.1 s, `ally_react_unanswerable_seconds`
  0.05 s.
- **Grey areas:** while positioning, AI allies don't walk into an area still
  grey (they still don't leave one early). Not Shadowflare or healing
  rituals. Switch: `ally_avoid_grey`.
- **Ledges:** AI allies keep `ally_ledge_min` (1.5 m) from a lethal edge or
  hole; while an enemy prepares a push (grey or revealed, follow-ups
  included), its push plus `ally_ledge_margin` (1 m). Counts
  `ai_ledge_steps`.
- **Mage and Cleric vs. bosses:** the edge of their reach, and
  `fragile_flank_degrees` (70°) off the boss's front (not wall bosses, not
  when it's locked on to them). Switch: `ally_fragile_flank`.
- **Shadowflare:** each AI ally goes for a different sprite; one that chose
  the Armor (or a sprite someone else hit) switches. Counts
  `ai_sprite_retargets`.
- **Doom Gaze in a corner** dropped no rock (no room at the four compass
  points), so everyone was struck down (3 of 12 sims, old AI too). It now
  tries the diagonals, then towards the middle. `tests/_doomgaze.gd`.
- Old vs new AI, 10 AI-only fights each: Golem 10/10 both; Gale Maw 0 -> 5;
  Dragon 0 -> 1; Living Armor 5 -> 5 (after the Doom Gaze fix; Shadowflare
  is now contained sometimes, but often too late).
- **Tutorial, Lesson 6 (Counter):** attacking into the stance broke it and
  left the Golem frozen with nothing up, so Wait could never count. The
  Golem now raises Counter again after that turn. `tests/_tut.gd` with
  COUNTER_ATTACK=1 attacks into it once first.
- `tests/_aireact.gd` updated for the new reaction times.

## Timing ring on the target; Doom Gaze pinned; Gust Sprite stands still

- **Timing ring on the enemy** (`SpellFx.timing_ring`): every timed press
  hit of a party attack or Art draws a white ring on the floor round its
  target that closes in, plus a gold ring and band for the timing box. It
  appears `timing_ring_lead` (0.9 s) before the hit and shrinks at a steady
  rate, so the ring reaching the gold band is the box opening: you can
  watch the enemy instead of the AP bar. A Perfect flashes it gold, a miss
  red. Melee classes lost their old approach effect (the ring replaces it).
  The Command List preview and Practice show the same ring.
- **Doom Gaze** is `arena_aligned`: its area sits on the arena's centre,
  square with the arena, covering the whole floor; it no longer turns with
  the Living Armor. Test `tests/_doomgaze.gd`.
- **Gust Sprite is stationary** (`move_speed` 0): it no longer walks back
  and undoes a push. In 4 AI-only sims the party knocked it off the ledge
  in 11-15 s, 2 hits each.
- New sim `tests/_bosssim.gd` (R = round index, S = seed): a boss round
  played by a full AI party; saves the usual play-test report.

## Archer: Siphon Shot replaces Riposte

- She had no answer to damage she can't dodge (no Block, no Parry, no heal).
  **Siphon Shot** (30 AP, one enemy within 6 m): Siphoned for 3 of her
  turns; each of her own hits on it heals her 3% of her max HP (6% on a
  Perfect). AI Archer casts it under 70% HP. Tutorial text updated.
- Test `tests/_siphon.gd`.

## Command List (Pause menu)

- **Pause > Command List** (`scripts/battle/command_list.gd`): every party
  member's Attacks, the Arts they've found (hidden ones stay hidden; the
  header counts them) and Abilities, with costs and the move's details. A
  live preview plays the selected move on a loop in a small 3D window: the
  character (in its colours), a target, the move's own timing bar (block
  length, hits, timing box / code / Hold, playhead) and its effects, timed
  like the real thing (Perfect on the timed hits). Abilities show their
  heal / shield / move / buff effect. A/D: character, W/S: move, Esc: back
  to the pause menu. The fight stays paused.
- **Practice:** J on an attack or Art starts practising it: the preview
  waits for your input each round (a 1 s lead-in), judged like a fight: J
  in the timing box, Holds started in their box and let go on the hit, Taps,
  WASD for the Mage's codes (and Energy's taps after). Each hit shows its
  result (PERFECT / TOO EARLY / NO PRESS / RESTART...), a Perfect plays the
  Perfect impact, and a counter shows Perfect rounds. Misses cost nothing.
  Esc stops practising.
- **Counter drill** (Tab, in the Command List): while practising, half the
  rounds (at random) the target is in a Counter stance (red, "COUNTER
  STANCE"). Your first hit is caught and the playhead waits while its
  counter-swing comes (the fight's own lead and window): press J as the red
  line reaches the playhead to break it (the round goes on), or you're
  countered (the round ends). Counts "Counters broken".
- The practice bar is drawn at the battle bar's own scale (a block as wide
  as in a fight, the same minimum box), and plays at the fight's speed.
- Screenshot test `tests/_shotcommands.gd` (with checks; `--fixed-fps 60`).

## Combos fast-forward once nothing is left to press

- When a combo has no input left anywhere (every timing box done or past, no
  Hold to let go, no code to type, no taps still adding damage), the rest of
  it plays 5x faster (`exec_fast_forward`, `_inputs_left`). Hits, effects
  and their timing stay in step. Test in `tests/_mage4.gd`.

## Dragon Hatchling review: it takes floor away

- **Fire Wave** as often as Breath; its fire lasts 5 Dragon turns (was 3),
  burns 20 HP/s (was 10) and costs 15 to step into; at most 3 lines, a 4th
  puts out the oldest. New EnemySkill fields `trail_touch_damage`,
  `trail_cap`, `trail_group`, `trail_turns_below_half`, `arena_aligned`.
- **Scorch and Breathe:** Fire Wave, then Breath 1.5 s later: stack in what
  the fire leaves.
- **Wings of Fire** (half HP, once): four fire lines along the arena, two
  on its edges (laid on the arena, not the Dragon), lasting the rest of the
  fight: three 3.4 m lanes, over half the floor on fire.
  Burning Spike's circles then last 5 turns.
- Tests `tests/_dragon.gd`, `_specials` (5-turn fire); screenshots
  `tests/_shotdragon.gd`.

## Attack effects for the whole party, and enemy hits

- `SpellFx` now covers every party class, in two parts timed to the combo
  bar: an **approach** that starts just before each hit and arrives exactly
  as the playhead lands it (`approach_lead`, launched by
  `_launch_approaches`): the Mage's fireball / violet ball in flight, ice
  shards rising, lightning gathering above; the Archer's arrow; a ring
  closing on the target for the melee classes. Then the **impact**: Knight a
  blade arc (a ground ring on pushes), Assassin a quick X of two slashes,
  Cleric a golden flash, Monk a punch shockwave, the Mage's elements as
  before. A **Perfect** hit gets a bigger impact plus a gold ring and
  sparks. Multi-hit moves time each hit; Arts and finishers are bigger. AI
  combos (played at once) show the impacts.
- **Enemy hits:** a burst on whoever is hit (bigger for heavy blows), a
  blue guard flash on a Defend, a gold flash and slash on a Parry; heavy
  blows (40+ damage or Smash, circles and cones) send a shockwave from the
  enemy; a broken Stagger bar bursts gold.
- **Heals, shields, pushes:** green motes rising on every heal (Healing,
  Full Cure, Light Heal, Deep Breath, Art heals, an enemy's Healing Ritual),
  a pale blue bubble on every shield, and puffs of dust along the path of
  anyone knocked back or pulled.
- Screenshot tests `tests/_shotparty.gd`, `tests/_shotenemyfx.gd` (run with
  `--fixed-fps 60`).

## Enchant: one Ability with an element menu

- The four "Enchant: ..." Abilities are one **Enchant**. Choosing it opens a
  small menu (only while the player is picking): Fire up, Ice down,
  Lightning left, Energy right, as in her spell codes (WASD or the arrow
  keys); back closes it and the Abilities list stays. The AI picks its
  element directly. Screenshot test `tests/_shotenchant.gd`.

## Spell effects: the Mage's four elements

- New `scripts/battle/spell_fx.gd` (`SpellFx`): simple effects built from
  shapes and particles in code, no art files. Building blocks: a flying ball
  with a trail, a burst, a ground ring, a spark puff, a lightning bolt,
  rising shards. Looks only: damage still lands on the combo's timing.
- The Mage's hits play them (`_land_hit`): Fire a fireball that bursts and
  carries on along its line, Ice shards rising round the target then
  shattering into frost, Lightning a jagged bolt from above, Energy Blast a
  violet ball and a shockwave ring. Arts play their elements together,
  bigger, until they get their own.
- Screenshot test `tests/_shotfx.gd` (OUT=folder; KIND=art for four Arts).

## Gale Maw review

- **Deep Breath** gets a Stagger bar (70), like Inhale. (The review found the
  other bars and the damage on its push/pull attacks were already in place;
  they stay as they were.)
- **Feed it a Gust Sprite:** knocked into its body while it pulls (Inhale,
  Deep Breath, Gale Draw), the sprite makes it choke: its Detonate goes off
  inside (3x, 135) and the Maw is Staggered. With its mouth closed, its body
  bounces sprites off. The AI still pushes sprites off the ledge.
- While its mouth is open (a pull being cast), a black mouth shows on its
  front, so you can see when a sprite will choke it.
- **Readability:** pull areas are teal (`EnemySkill.PULL_COLOR`) with teal
  arrows; pushes stay pink. A combo's follow-up shows faintly under its first
  part once revealed (`AttackRange.preview`). During its whole-arena breaths
  the floor each rock shelters is drawn clear (`_shelter_marks`).
- Test `tests/_mawreview.gd`; screenshots `tests/_shotmaw.gd` (OUT=folder).

## Mage rework, Parts 7-8: Focus, Enchant, spell codes; Lightweight Gust Sprites

- **Focus** replaces Concentrate: the Mage's bar is 50 AP, +10 per Focus
  charge (up to 5, so 100). Charges build from the start of every fight
  while she stands still (one per 2 s), walking 2 m loses one, attacking
  spends them all. While she stands still the party's AP refills 50% faster
  (the AP meter's violet chevrons now mean Focus). HUD: "FOCUS 3  BAR 80".
- **Reach 5 m** for every Mage spell and her own reach (the Archer keeps 6).
- **Enchant: Fire / Ice / Lightning / Energy** (30 AP, in Concentrate's
  slot): every ally but her carries the element for 2 of her turns: a 1-turn
  Burn, a Chill, 1.5x Stagger fill, or a 1 m push on their hits.
- **Spell codes** (new CODE timing) replace the Mage's taps and presses: Fire
  W, Ice S, Lightning A, Energy D, typed while the spell casts; an Art's code
  is its elements in bar order. Done before the hit = Perfect; a wrong arrow
  restarts it; unfinished = a normal hit, no penalty. Energy: code, then
  free taps. Arrows drawn on the bar and as badges in the move list.
- **AI Mage** stands still in reach to build Focus and casts Enchant
  (Lightning on a Stagger bar, Ice against 3+, else Fire).
- **Gust Sprites are Lightweight:** every hit knocks them back (at least
  1.5 m, x1.5), walls and corners bounce them off, and touching a hole or the
  ledge drops them at once. The "PUSH IT OFF THE LEDGE!" box with a push
  Art's recipe is gone (redundant now), and so is the push recipe in the
  summon message (`_push_needed` removed).
  AI allies now attack Gust Sprites with any move (real pushes still
  valued 3x).
- **Gust Sprites must be pushed off:** unkillable (damage stops at 1 HP),
  and a 25 s fuse (battle time) after which they cast **Detonate** (4 m
  circle, 45 damage, launch 3 m, not parryable) and blow up. The AI goes for
  them first and lines up each hit from the far side of the nearest drop.
  Sim `tests/_spritesim.gd` (S=seed): 8 of 8 fights, the AI party knocked
  the sprite off the ledge in 14-39 s (game time), before the fuse ran out
  (it used to be 1 of 8, the rest beaten down by damage).
- Tests `tests/_mage4.gd`, `tests/_gustsprite.gd` (Lightweight), `_aimage`
  (Enchant); screenshot test `tests/_shotcode.gd` (MODE=list).

## Mage rework, step 3: all 19 Arts, the AI Mage, a compact Arts list

- The last six Arts: Plasma (Fire + Lightning: Burn + interrupt), Static
  Frost (Ice + Lightning: Chill + interrupt; freezes the already Chilled),
  Tri-Disaster (Fire + Ice + Lightning: all three on a 2.5 m circle),
  Thermal Shock (Fire + Ice + Energy: the heavy Defense-breaker), Nova
  (Fire + Lightning + Energy: everything within 4 m of the Mage), Stasis
  (Ice + Lightning + Energy: every enemy's timeline stops 3 s; bosses lose
  8 turn time, halving). Steam Burst 3.4 -> 2.8 (it leaves Burn and Chill).
- **AI Mage** values her setups (`_ai_mage_value`): areas by enemies hit,
  Flare by Burn to detonate, Shatter on Frozen / Chilled, Overcharge on an
  immune boss cast, Ice Spear / Stasis on an enemy preparing an attack.
- **Arts list:** pages turned with A/D when the Arts don't fit (19 did not:
  the list ran off the top of the screen); it shows the page of the Art the
  bar is heading for. "Fire x3" recipes, "moves in any order merge", and
  hidden Arts summed by length past 6. Screenshot
  test `tests/_shotarts.gd` (KNOWN=all|few). Test `tests/_mage3.gd`.

## Mage rework, step 2: doubles, triples and the Energy mixes

- New Arts (13 in all now): Inferno (Fire x3: a circle that explodes 3 s
  later, Burn x3), Ice Spear (Ice x3: Freeze 3 s and turn pushed back;
  bosses only lose turn time, halving), Chain Lightning (Lightning x2: jumps
  to 2 more), Thunder (Lightning x3: 3 strikes, the last stuns; on bosses a
  3x Stagger fill), Arcane Barrage (Energy x2), Arcane Overload (Energy x3:
  biggest hit, 8 m push, 20 AP back), Flare (Fire + Energy: detonates every
  burning enemy), Shatter (Ice + Energy: Frozen 2.5x / Chilled 1.6x / else
  0.6x), Overcharge (Lightning + Energy: cancels through boss immunity).
- Fireball now leaves Burn x2. New move fields: `burn_stacks`,
  `delayed_blast`, `deep_freeze` + `turn_push`, `chain`, `stun_not_bosses`,
  `stagger_mult`, `ap_refund`, `detonate_burns`, `shatter`,
  `ignore_cancel_lock`. Frozen enemies don't move.
- Reports count `deep_freezes`, `boss_freezes`, `shatters`, `flares`,
  `blasts_hit` / `blasts_missed`, `ap_refunds`, `overcharge_cancels`.
  Test `tests/_mage2.gd`.

## Mage rework, step 1: four elements, order-free Arts, Ice makes Fire cheaper

Design: the "Mage Rework: Elements and Arts" doc (six parts, settled).

- **Four elements** replace Fire / Frost / Gust / Arcane Surge: Fire (line,
  Burn), Ice (Chill), Lightning (single target, interrupts), Energy Blast
  (Arcane Surge's open Tap, plus Gust's 3 m push).
- **Order-free Arts** (`any_order`, every Mage Art): Fire + Ice = Ice + Fire.
  The next-move hint in the Arts list follows suit.
- **Ice discount:** 20% off each Fire after an Ice (and in the same Art), up
  to 40%; a combo with Ice takes 20% off next turn's Fire too; 50% at most.
- **Biggest bar:** 90 -> 110 AP.
- Arts carried over: Fireball, Blizzard, Steam Burst (now leaves Burn and
  Chill from its parts) and Meteor (all four elements; `no_inherit` keeps
  the push and interrupt out). Firestorm and Tempest are gone with Gust.
- Reports count `ice_carries` and `ice_discount_ap`. Test `tests/_mage1.gd`.

## Shadowflare: 12 s, and quick once contained

- A Round 9 log: both Shadowflare phases were stopped, the party took 18
  damage in all, and the Armor got 4 turns in 2:39: 20 s casts left it idle.
  Cast speed 0.072 -> 0.12 (about 12 s). Once all three Shadow Sprites are
  hit, the rest of a contained cast runs 6x faster (`contained_cast_speedup`,
  any growing circle).

## AI Cleric heals sooner and first

- "Is the Cleric healing at all?" In a Round 9 log she cast Haste twice and
  never healed while three allies went down: one Shadowflare took them from
  healthy to dead in one hit, and Healing only started under 55% HP. Heals
  were also skipped when they would dip into the AP held for your turn.
- Now: Healing under 70% (`ai_heal_below`), Full Cure under 35%
  (`ai_full_cure_below`); heals ignore the AP reserve; no AP for Full Cure
  means Healing instead. Reports count `hp_healed` (every skill and Art
  heal) and `ai_heal_no_ap`. Test `tests/_aicleric.gd`.

## Shadowflare is a phase: at 50% and 20% HP, 20 s to stop it

- A Round 9 log: one Shadowflare dealt 361 and took down the Archer, Mage
  and Cleric; at about 8 s there still wasn't time to get to all three
  Shadow Sprites.
- It's now a phase (`EnemySkill.phase_at_hp`): the Armor casts it at its
  next cast after dropping to 50% HP, and again at 20%, and never at
  random (weight 0; it used to be a random pick, forced once at 70%). A
  big hit that crosses both thresholds spends both on one cast. Reports
  count `phase_casts`.
- Cast speed 0.17 -> 0.072: about 20 s at Round 9 speed to hit the
  sprites. Test `tests/_shadowphase.gd`.

## Golem Smashes can be Defended

- A Golem log: the Cleric went down to two half-room Smashes (56 each) she
  couldn't Defend, so the new Parry-key Defend saved her almost nothing.
  All eight Golem Smash skills drop `cannot_be_blocked`: still no Parry
  (dodge them), but Defend (either key for the Cleric) takes 56 down to 34.
  AI allies still react 0.2 s after the reveal: that shorter reaction now
  applies to any strike that can't be Parried.


- A fighter who can't Parry a strike but can block it (the Cleric, blue
  mark) now Defends when you press Parry: alone it's a plain Defend (same
  AP cost); in a group with a Knight, the Knight parries and the Cleric
  Defends (one Defend's AP, kept for the rest of a multi-hit chain). The
  prompt reads "E / Q: Defend" when only blockers are hit. Test
  `tests/_parrydefend.gd`.

## Fix: AI allies with a Windup target walked into Doom Gaze

- A Round 9 log: the Mage and Assassin (Party AI) both died to one Doom
  Gaze. An ally heading for its Windup target kept walking at the Armor
  instead of hiding: the Windup approach came before the hide check. Now
  hiding comes first; the turn waits in cover and walks in after the gaze.
  Test `tests/_gazewindup.gd` (failed before the fix: 17 m from cover).

## Tighter Parry timing; Shadowflare slow but deadly

- `parry_window` 0.25 -> 0.15 s (real time), with Expedition 33's parry as
  the reference: read the swing, press once, on the hit. An early press
  was already a committed miss. Edge saves (Off-Balance at a ledge) keep
  0.25 s (`edge_save_window`); the counter-parry is unchanged (0.12 s).
- **Shadowflare** was still too fast to stop: cast speed 0.25 -> 0.17
  (about 8.4 s at Round 9 speed), damage 52 -> 100, and it can't be
  Parried any more (Defend still halves it). Stop it with the Shadow
  Sprites, or get out.

## Dragon: Burning Spike toned down

- A Round 10 log: Burning Spike dealt 386 of the party's 684 damage taken
  (4 casts, 16 hits; it can't be dodged, only broken). Damage 26 -> 20,
  weight 2 -> 1 (now half as likely as Fire Wave, a third as likely as
  Breath), Stagger bar 120 -> 100 (easier to break).

## Gale Maw under half HP: Double Gale Lanes, push / pull + lanes; real follow-up delays

- **Double Gale Lanes** (under half HP, replacing Gale Lanes): the 2 gaps
  between the lanes first (`EnemySkill.lanes_in_gaps`), leaving 3 safe
  lanes, then Gale Lanes on those 3 lanes 2.5 s later.
- **Push / pull + lanes only under half HP:** Gale Burst (Exhale) and the
  new Gale Draw (Inhale) are followed by Double Gale Lanes 1 s later.
  Skills can now be limited by HP: `only_below_hp` / `only_above_hp`.
- **Follow-up delays are real seconds now.** A fast boss's bar couldn't fit
  the delay before the end, so it was cut short: the Golem's double Smash
  gave ~1.3 s, not 2. The follow-up now starts at the casting zone's edge
  and its bar runs slower (`follow_up_slow`) when needed. Tests check the
  real delay (`_follow_up_seconds`).

## Shadowflare slower, Crush faster, Maw Bite covers its front, AP bar fix

- **Shadowflare** cast in about 4.1 s at Round 9 speed, too short to get a
  turn in and hit its Shadow Sprites. Cast speed 0.35 -> 0.25: about 5.7 s
  (and the circle grows that much slower).
- **Crush** turns at 160°/s in its last second (was 80).
- **Gale Maw's Maw Bite** covers its whole front (180°, was 100°) out to
  8 m: no sidestepping round it, only backing out of reach (or Parry /
  Defend). Fighting up close is high risk, high reward.
- **Gale Maw: only Maw Bite can be Parried.** Gale Lanes, Breaker, Wall
  Sweep and Undertow join Inhale, Exhale, Deep Breath and Gale Burst as
  `cannot_be_parried` (Defend still works where it did). Its biggest hit
  is the one you answer with timing.
- **AP bar:** with a high ceiling it ran over the enemy's status tags and
  name. The HP panels now report how wide they drew (tags on the left
  included) and the AP meter shrinks and shifts to stay between them. Test
  screenshot `tests/_shotap.gd`.

## AI reaction to Smashes: 0.2 s

- At 0.4 s the AI allies couldn't escape the half-room Smashes (Archer and
  Mage down); reacting at the reveal itself, they escaped all five. Strikes
  that can't be Parried or Defended now use `ally_react_unanswerable_seconds`
  (0.2 s), between the two. Tunable on the BattleArena node.

## Crush goes for the back line; lines keep tracking; Rock Stomp steps in

Goal: simple, short skills should at least have a chance to hit.

- **Crush** (`targets_far`): locks onto a random party member more than
  6 m away unless a Knight's Taunt holds the Golem, and keeps turning at
  80°/s in its last second (`EnemySkill.final_turn_speed`). Reports count
  `far_targets`.
- **All lines** (Attack / Smash, not snapping or placed) turn at least
  `line_final_turn_speed` (80°/s) in their last second instead of 40°/s:
  Crush, Power Shot, Wind Slash, the Orc Shaman's Attack, Fire Wave, Long
  Strike. Past ~3.5 m nobody outruns it sideways; rocks, range, Parry and
  Defend are the answers.
- **Rock Stomp** and other short circles round the enemy count for melee
  tracking: the Golem steps after a target at the circle's edge.
- In a Monk run (built before these) the party took 37 damage in total: all
  five Smashes missed (AI allies now move at the reveal), Crush missed
  twice and was parried once, Heavy Attack parried twice. Threat worked:
  4 casts went for the Archer.
- Test `tests/_crush.gd`.

## Parry rings only for those who can Parry; AI dodges Smashes at the reveal

- A Golem log: the Archer and Mage went down to the half-room Smashes
  (418 of 498 damage), the Knight took 0. With the 0.4 s reaction delay
  the AI allies lost a third of the ~1.3 s window on strikes they can't
  Parry or Defend. Those now count from the reveal itself; the delay stays
  for strikes your Parry / Defend can answer. (No `threat_targets` in that
  run: the Knight dealt the most and stood nearest, so it was both.)
- Strike rings: the shrinking Parry ring now shows only on targets who can
  Parry that strike. Others get a plain mark, blue if they can Defend it,
  red if not (the Archer always; everyone under a Golem Smash). Test
  `tests/_parryring.gd`.

## Double Golem Smash: side shown early, 2 s to cross; threat count

- A Golem log after the changes below: 521 damage taken (from 56-112),
  everyone hit, nobody down, but Left + Right Golem Smash dealt 392 of it
  (two casts, 7 hits of 56: the Archer, Mage and Cleric took both halves).
  The doubles now show their first side in grey from the start again (no
  `hides_side`; the single Smashes keep it), and the second half comes 2 s
  after the first instead of 1.5 s.
- Play-test reports count `threat_targets` / `threat_targets_<class>`: a
  boss cast locked onto someone other than the nearest because of threat.

## AI allies dodge late, melee holds ground, hidden Golem Smash side, boss threat

More ways enemy damage lands, after runs where whole fights dealt nothing:

- **AI allies react after the reveal.** They used to leave an area the
  moment its grey "..." shape appeared, so they were out before anyone knew
  what it was. Now an Attack/Smash counts only `ally_react_seconds` (0.4 s)
  after its reveal. Mechanics (spread, stack, overlap circles), falling
  rocks, blasts and hazards still count at once.
- **Knight and Monk hold their ground** (`Combatant.holds_ground`) in a
  short melee attack that can be Parried or Defended: your one Parry /
  Defend press covers everyone hit, so it's your timing, not their
  footwork.
- **Golem Smash hides its side** (`EnemySkill.hides_side`): grey, it covers
  the whole room; the reveal shows which half (about 1.3 s before the
  strike starts at Round 8 speed). All eight half-room Smash skills.
- **Boss threat:** bosses lock onto whoever hurt them most lately, weighed
  against distance (share of threat minus distance / 15 m; threat halves
  each cast), instead of always the nearest. Spreads the danger beyond
  whoever stands in front.
- Test `tests/_aireact.gd`. `_aidodge.gd` now sets its Smash as revealed
  long enough ago, picks its spot deterministically and holds the Golem's
  facing (a held Golem still turned and moved its Smash away).

## Melee tracking: short attacks are hard to dodge up close

- Some fights ended with most of the party taking no damage at all: a
  regular Attack only slowed to 40°/s in its last second, so a single
  sidestep took you out of it, even standing right next to the enemy.
- Short cones and lines (Attacks and Smashes up to 5.5 m, cones under 180°)
  now keep turning at 300°/s through the end of the cast when their target
  is within the area's length + 1.5 m, and the enemy steps after a target
  backing off past 75% of that length. Farther away nothing changes: the
  last second still turns slowly. Half-room Smashes, placed circles, long
  lines and the Dragon's Breath are untouched.
- The tutorial's "Reading the enemy" note says so (leave early, or Parry
  and Defend up close). Test `tests/_meleetrack.gd`.

## Party AI: ranged allies walk round rocks; Shielding not recast

- From a Golem run with Party AI: the AI Archer lost 3 of her 8 turns to
  TOO FAR. A fallen Ceiling Burst rock stood between her and the Golem: in
  range, but no clear shot, and walking straight at the target only pushed
  her into the rock. With a Windup target and no line of sight, an AI ally
  now heads round the rock's side first (like hiding from a Doom Gaze).
  Test `tests/_airock.gd` (in range behind a rock: attacks in 0.5 s).
- The AI Cleric cast Shielding 4 times (160 AP) because two allies stayed
  under 75% HP. It now needs two hurt allies *without* a shield.

## Party AI: the Cleric hastes you when nobody needs healing

- With everyone above 55% HP (and fewer than two below 75%), an AI Cleric
  casts **Haste** on the fighter you steer (turns 25% sooner for 2 of their
  turns, 40 AP), once until it wears off, with the usual AP reserve. In a
  Golem run she'd dealt 54 damage in 4 turns and cast nothing. Test
  `tests/_aicleric.gd`.

## Party AI: the Mage casts Concentrate

- An AI Mage now casts **Concentrate** (AP recharge x2 for 10 s) whenever the
  party can afford it and none is running; Arcane Barrier still comes first
  when an attack is aimed at her. In the all-AI Golem test that meant 26 AI
  attacks instead of 20. (Concentrate is due a rethink in the Mage rework.)
  Test `tests/_aimage.gd`.

## Play style, asked once

- The first time you start Boss Rush, Continue or Round Select, a **Play
  style** page asks for **Command timing** (Windup / Classic) and **Party
  AI** (On / Off), each with a short explanation that changes with the
  choice, and a reminder that both live in the pause menu (Esc during a
  fight). Start saves both and carries on; it never asks again
  (`Settings.style_chosen`). A/D or Enter flip a choice, W/S move, Esc goes
  back. Test `tests/_style.gd`.

## Party AI: dodging doesn't cost the turn; AI hits 20% weaker

- From a Golem run (Monk steered): the AI Archer and Mage each lost a turn
  to TOO FAR while escaping Ceiling Burst circles. An AI ally's Windup grace
  now waits while it's inside a danger area ("DODGING"), and starts once it's
  out; your own fighter keeps the normal rule.
- AI hits deal 80% of a normal hit (`ai_damage_mult` 0.8, on top of having no
  Perfect bonus): with Party AI and the Monk the Golem only got 4 actions and
  dealt no damage. Test `tests/_aidodge.gd`.

## Party AI: Agility only with AP to spare; who did what, in the report

- From a Golem run with Party AI (2:06, 64% of the damage by the steered
  Knight): the AI Archer dealt 94 in 6 turns after casting Agility twice
  (120 of the party's AP). It now casts it only if, after paying, it still
  has half its bar for this turn's attack and leaves yours alone.
- Play-test reports now count per member: `windup misses <class>` (who
  couldn't reach anyone), `ai attacks <class>`, `ai waits <class>` and
  `ai ability <name>`.

## Windup: a missed pick falls back to the nearest enemy in reach

- At ACT, when the 1.5 s grace runs out and the chosen enemy is still out of
  reach, the attack now goes to the nearest enemy that *is* in reach
  ("SWITCHES TARGET", with a line saying who), for you and AI allies alike,
  instead of becoming a Wait. You still get the whole grace to reach your
  pick first. Never an enemy in Counter stance (and AI allies skip tough Gust
  Sprites they can't push). Nobody in reach: a Wait, as before. Test
  `tests/_fallback.gd`.

## Party AI

- **New toggle: Party AI** (pause menu, off by default, saved). With it on,
  every party member you aren't steering plays its own turns, instantly: no
  menus, no combo bar, the timeline never stops; you only see the hits, the
  damage and a line like "Cleric: Judgment on Stone Golem (36 damage)".
  Tab (or hold Tab) takes any of them over, as usual; the party list tags the
  others **AUTO**.
- **What it does on a turn:** maybe one Ability (the Cleric heals the lowest
  ally below 55%, Full Cure below 30%, Shielding when 2+ are hurt; Knight
  Light Heal / Brace, Mage Arcane Barrier when an attack is aimed at them,
  Monk Deep Breath, Assassin Vanish, Archer Agility when AP is plentiful),
  then an attack: the target allies already focus (a healer mid-ritual,
  Shadowflare's sprites) or the nearest, never one in Counter stance, never a
  tough Gust Sprite without a push. Its combo is picked greedily by damage
  per AP from single moves and **every Art of its class, found or not** (an
  ally you never steer still uses its whole kit), weighed by the answer
  tags. Arts you haven't found stay hidden: never added to your Arts list,
  and shown as "a hidden Art" in its messages. A Defense stance needs a
  breaking or piercing move first, a Gust Sprite a push. With Windup it
  chooses at COM and walks into reach like any ally; in Classic it attacks
  whoever is in reach.
- **AP:** it spends up to 75% of its own combo bar (`ai_spend_share`) but
  keeps 60% of your fighter's bar (`ai_reserve_share`), minus what recharges
  before your turn; if that leaves too little, a smaller attack that still
  keeps you half of it.
- **Max AP:** its hits land without timing (no Perfect bonus), never reset
  max AP, and every timed hit adds 1.5 (`ai_max_ap_per_hit`; a Perfect adds
  5).
- Off in the tutorial. Enemy strikes on AI allies still prompt you to Parry
  or Defend, as before. Tests `tests/_partyai.gd` (whole fights with only the
  AI attacking: it beat the Stone Golem alone in Windup and Classic; your
  fighter had 37-71 AP at every turn; with `HIDDEN=1`, nothing found: 20
  hidden Arts used, none revealed or named) and `tests/_shotai.gd`.

## The fight's opening text stays up

- The round name and its tip shared one message slot with everything else:
  the first turn, or any other message ("A rock crashes down!", "Knight goes
  for..."), wiped the tip after a few seconds. Now they have their own slot
  (`_intro_message`) above the other messages, shown for 4 s + 0.05 s per
  character (6 to 18 s; the Gale Maw's four-line tip gets 18), counting down
  only while it's on screen (not during strikes or combos). Test `_intro.gd`.

## Monk: the bar stays put after a step; Tortoise Special is a tap frenzy

- **Tortoise Special: tap as fast as you can, no limit.** After its two
  opening presses, the rest of the block (from 40% on, about 5.6 s at the
  Monk's speed) is an open tap: every tap adds 4% to the finishing hit and
  there's no ceiling (30 taps is a Perfect). Hits 0.8 / 0.8 / 1.25 (was
  2.4), so about 30 taps matches the old damage and faster tapping beats it.
  At bar 100 (2.5x): 10 taps 183, 30 taps 288, 60 taps 387, 90 taps 486.
  The bar shows a fill toward the Perfect and the running count
  (`surge_uncapped`; test `_tortoise.gd`).
- Earning a step or a token mid-combo (Knee Smash, Palm Strike...) used to
  take the played blocks off the bar right away, so the rest of the bar
  shrank and slid under the playhead: the next timing box was suddenly
  somewhere else. Played blocks now stay on the bar, dimmed like any played
  block, and the bar keeps its size and scale for the whole combo (a
  Headbutt's fresh bar still starts over after its READY lead-in). Test
  `_monkbar.gd`.

## Bosses act more often; no turns lost to Doom Gaze

From a full 0.5.0 Boss Rush log (rounds 1-11 won first try, the bosses dealt
0 / 0 / 131 / 38 damage, about one boss action per four party turns):

- **Boss rounds are faster:** `enemy_speed_mult` 1.25 -> **1.5** (Living Armor,
  Dragon Hatchling, Gale Maw) and 1.4 -> **1.7** (Stone Golem), so bosses act
  about 20% more often.
- **Living Armor: Shadowflare for sure at 70% HP** (`sure_below_hp` 0.7). In 7
  actions it had only used Combo and Doom Gaze, so its signature skill never
  showed up.
- **Windups wait in cover during a Doom Gaze.** Everyone hides behind the
  cover rock (about 8 m away), out of reach of everyone but the Archer, so
  the grace ran out and attacks became Waits: 6 lost turns and a Mage with 0
  damage in that fight. While an enemy prepares a lethal skill the grace now
  doesn't run ("WAITS IN COVER"); it starts once the gaze is over. Test
  `_gazewait.gd`.

## Hold Tab to choose, Monk timing boxes, bosses hit harder

- **Hold Tab to choose who to steer.** Between turns, holding Tab for 0.3 s
  stops time and opens a **STEER WHO?** panel with each party member's HP:
  A/D (arrows, mouse wheel, or 1-6) picks, the camera follows the pick, and
  letting go of Tab steers that one. Downed members are greyed out and
  skipped. A tap still switches to the next one. The bottom hint and the
  title screen's controls list say so (`SteerPicker`, test `_steer.gd`).
- **Monk: timing boxes now count everywhere they're drawn.** Boxes are drawn
  at least 14 px wide, but presses were judged against the move's real
  window, which could be much narrower on screen. The Monk's half-speed
  playhead halves it: in a bar of only Arts (Triple Rush, Mountain
  Crusher) the window was 8.6 px inside a 14 px box, so pressing in the
  left 40% of the box was a miss. Presses are now judged with the drawn
  width (`BattleMenu.box_fraction`); other classes' boxes (19-26 px) were
  already accurate. Test `_monkbox.gd`.
- **Bosses hit 15% harder** (`boss_damage_mult` 1.15): every hit from a boss's
  skills, rocks, blasts and Counter stance. Counter stance damage is now
  recorded under the enemy's skills in play-test reports. Test `_bossdmg.gd`.

## Stone Golem: rocks always fall

- A playtest went 5 Golem actions without a single Ceiling Burst (about a
  1-in-3 chance), so the rock phase never happened. Now the first cast
  after the Golem drops to **75% HP** is a **Ceiling Burst** for sure,
  unless it already dropped rocks by chance. After that it picks at random
  as before.
- New, for any enemy skill: `EnemySkill.sure_below_hp` (0 = off), once per
  fight. Test `_golemsure.gd`.

## Gale Maw: Gust Sprites go over the edge

- **Gust Sprites are very tough** (`Combatant.damage_taken_share` 0.2: they
  take 20% of any damage, so 60 HP plays like 300) **but light**
  (`knockback_taken` 1.5: every push sends them 1.5x as far). Push one off
  the ledge and it falls, gone at once.
- The move list tags pushing moves **PUSHES** (green, with how far) against
  them, and everything else **TOUGH** (yellow). Pushers: Mage Gust /
  Firestorm / Tempest, Archer Gale Shot, Knight Smash (unguarded) /
  Crusader's Edge and the rest with knockback.
- **Every class can now push** (so any party can deal with Gust Sprites):
  the Assassin's **Ambush** kicks its target 3 m away, the Cleric's
  **Smite** pushes 3 m, and the Monk's **Flash Kick** pushes 3 m with the
  Monk following, like Crusader's Edge, so his combo stays in reach. All
  three are single-hit Arts; against a Gust Sprite that's 4.5 m.
- **Push Arts are spelled out when a Gust Sprite is up.** If a party member
  knows no push yet, they get the hidden Art's full recipe: in the summon
  message ("Monk can push with Kick + Kick"), on the TOUGH move details
  ("Try Kick + Kick: a hidden Art that pushes") and in an orange
  **PUSH IT OFF THE LEDGE!** box above the Arts list. All of it goes away
  once that character knows a push (`_push_needed`, `_push_recipe`,
  `BattleMenu.arts_urgent`).
- Test `_gustsprite.gd` (also checks every class has a push).

## Living Armor: Shadowflare's Shadow Sprites

- **Shadowflare** no longer stops growing from damage to the Armor. When
  the cast starts, it calls **3 Shadow Sprites** that circle along the edge
  of the growing circle (2 m/s, so they're catchable even when it's big).
  Hit each one once (they have 1 HP) and the circle stops growing. The
  Armor's bar shows 3 pips for them. They aren't on the timeline and leave
  when the skill ends. AI allies position around the nearest sprite.
- **It grows much slower** (cast speed 0.6 -> 0.35), but much bigger: up to
  the distance from the arena's middle to its corners (17 m in its arena,
  was 11). Cast from the middle, nowhere is safe; cast from off to one
  side, the far side stays out of reach.
- Tutorial line updated. Test `_shadowflare.gd`; `_specials.gd` updated.

## Stone Golem: lasting rocks, exploding rocks

- **Fallen rocks stay** (Ceiling Burst and the Smash combos:
  `ceiling_rock_seconds` 0 = until broken).
- **Only 2 bursts leave rocks** (`Combatant.max_rock_bursts` = 2 on the
  Golem). Later bursts still drop their damaging circles, but no new rocks,
  so the arena doesn't fill up.
- **Golem Smash blows up the rocks in its half** (`EnemySkill.
  smash_blasts_rocks`, on both Smashes and both combos): from the reveal,
  each rock inside the Smash's area gets an orange circle (2.5 m), the skill
  name adds "ROCKS EXPLODE", and AI allies avoid the circles. When the Smash
  lands, those rocks explode (30 damage to anyone in a circle) and are gone.
  Rocks that fall during a Smash + Ceiling Burst are marked as they land.
  Test `_golemrocks.gd`.
- **Right + Left / Left + Right Golem Smash** (two new Golem skills): it
  smashes one side, then the other side 1.5 s later (`follow_up`,
  `follow_up_delay` 1.5), blowing up every rock in the arena. Follow-ups now
  take their own aim (`aim_offset_degrees`) and mark rock blasts when
  they're revealed.
- **The double Smash comes when rocks pile up, but not right away.** Each
  rock that has lain on the floor for 12 s adds weight to both double
  Smashes (`EnemySkill.rock_clear_weight` 0.3 per rock,
  `rock_settle_seconds` 12); with no rocks they're half as likely. Measured
  chance of picking one: about 10% with no rocks, 10-18% right after two
  bursts (20 fresh rocks: they get to block the party first), 45-60% once
  those 20 have settled.

## Counter-parry; backing out of a Counter at ACT

- **Counter-parry:** hitting an enemy in Counter stance mid-combo no longer
  ends the combo at once. The hit is caught, the playhead stops, and a red
  line closes in on it ("! COUNTER !"): press the hit key as it arrives
  (within 0.12 s of the swing, 0.6 s after the hit) and the stance breaks
  ("COUNTER BROKEN!"), the rest of the combo deals +25%, and after a 0.6 s
  breather (a gold ring shrinks around the playhead, "BROKEN! READY...";
  presses meanwhile are ignored) the playhead moves on. Too early or too late: you're countered (33 damage) and the
  combo stops, as before. The move list tags it "COUNTER: PARRY IT" (yellow)
  instead of COUNTERED (red). Stats: `counter_parry_tries`,
  `counter_parries`.
- **AI allies dodge falling rocks properly.** You steered only the Monk,
  so the Mage and Cleric were the AI's. Two causes, both reproduced in a
  simulation (3 of 6 bursts hit someone when older rocks were on the floor):
  - Escaping a circle, they pushed straight away from its centre; a fallen
    rock or another fighter in the way kept them inside. Now they take the
    shortest *clear* way out (rocks, the arena edge and other fighters
    block directions; other danger isn't walked into).
  - They only avoided circles about to land (last 1.6 s), so they walked
    into ones landing a moment later. Now every pending circle is avoided.
  - Walking to a committed target (Windup) now steps out of danger first.
  Simulation after the fix: 1 hit in 12 bursts. Tests `_fallwindup.gd`,
  `_fallsim.gd`.
- **No more max AP penalty for avoidable hits** (for now):
  `avoidable_hit_max_ap_loss` 100 -> 0. Taking a hit you could have avoided
  just costs the damage; the red "!" warning on the AP meter is off with it.
  They're still counted in the fight reports, and the Monk still loses a
  step. Tutorial text updated.
- **Windup timing, more room to get in reach:** the command point (COM)
  moves from 70 to 65 on the timeline, and the grace at ACT goes from 1 s
  to 1.5 s. (Round 9 run: 13 Waits and 4 TOO FAR in 32 party turns.)
- **Fixed: a slightly late press could end the chain.** A press just after
  a timed hit landed was judged against the *next* box as too early: a miss
  that ends the chain and costs all AP. With close boxes (Triple Rush: two
  presses, then the Hold) that happened a lot. Now a press within 0.2 s of
  a timed hit landing counts as that hit's late press ("LATE": no Perfect,
  nothing lost). `late_press_grace`; test `_latepress.gd`.
- **Monk's build bar no longer covers the party HP list:** when the centred
  bar (with his climb steps) would reach the list, it starts right of it
  (`LEFT_HUD_CLEAR`, 430 px) and squeezes slightly if needed to fit.
- **Fixed a softlock (Windup):** at ACT, if the party can't afford any move
  that reaches the target (others spent the AP; the Cleric had 19 AP, Holy
  Light costs 20 and Bash / Divine Barrier didn't reach), the turn now
  becomes a Wait instead of opening a combo bar you couldn't use or leave.
  Backing out at ACT uses the same check.
- **Windup:** if the target went into Counter stance after you committed,
  backing out at ACT is allowed again and the turn becomes a Wait.
- From a Round 9 run: Counter stance dealt 262 of the 512 damage taken
  (the Cleric went down to it), and the fight ran 14 minutes.
- Tutorial lesson 6 (Counter) explains both.

## Bosses resist being cancelled

- **Boss cancel resistance** (`Combatant.cancel_every`, set to 2 on the Stone
  Golem, Living Armor, Dragon Hatchling and Gale Maw): an interrupt, stun or
  Hook can cancel a boss's skill only once every 2 of its actions. Each
  cancel this fight adds one more action of immunity, up to 3. A resisted
  cancel pops "IMMUNE", and the move list tags it IMMUNE (yellow) instead of
  STUNS / INTERRUPTS. Breaking a Defense or Counter stance always works.
  The Training Golem has no limit.
- **Signature moves can't be cancelled** (`EnemySkill.uncancellable`,
  "UNSTOPPABLE"): Golem Smash (both sides), Ceiling Burst and the two Smash +
  Ceiling Burst combos; Shadowflare; Breath; Exhale and Gale Burst. Halts
  (freeze) and Stagger still work on them.
- From a Round 8 run where the Golem's 5 actions were all stopped or
  answered (4 interrupts, 3 freezes): 0 damage taken all fight.

## HUD restyle to match the timeline bar

- New shared look (`scripts/ui/hud_style.gd`, `HudStyle`): deep navy panels
  brightening toward the top, a gloss band, a blue accent line along the top
  edge and a pale blue-white frame; bold slanted titles with a navy outline;
  glossy gradient gauges with ticks every 10%; selected rows get a gold wash
  fading to the right.
- Applied to the command menu, move list, Arts panel, move/Art details,
  target prompt, combo bar (header and trough), HP bars and names, AP meter
  frame, combo counter, tutorial box, pause menu, party picker and title
  screen.
- Readability pass: only big titles (24 px and up: fighter name over the
  menu, PAUSED, the game title, WAIT / CAST / ACT) use the bold slanted
  lettering. Smaller text (names, headers, labels, the combo counter) stays
  in the plain font, which read wavy when bolded and slanted.

## Balance after a Windup run; Windup on by default

- **Windup timing is now the default and no longer a prototype.** Classic
  stays as a toggle in the pause menu.
- **The tutorial teaches Windup** and always runs with it. Lesson 2 explains
  WAIT / COM / CAST / ACT; lesson 3 moves the Knight out of reach and walks
  you through choosing Attack at COM, getting in reach before ACT, and
  building the combo at ACT. The Mage, Assassin and free-practice texts
  follow the same flow. The Classic tutorial is kept in
  `archive/tutorial_classic.gd`.
- **Solo bosses (rounds 8-11):** HP boost x1.5 -> x1.2. The Stone Golem's
  speed boost x1.25 -> x1.4 (it acted 8 times in a 10-minute fight).
- **Archer:** Triple Shot 1.0 + 1.0 + 1.6 -> 0.95 + 0.95 + 1.5 (3.6 -> 3.4,
  still above Double Shot + Shoot). She dealt 41% of the damage.
- **Mage** up about 10%: Fire 1.1 -> 1.2, Frost 0.9 -> 1.0, Arcane Surge
  0.8 -> 0.9, Fireball 3.0 -> 3.3, Blizzard 2.4 -> 2.6.
- **Monk:** a missed timing in his own combo no longer drops a step, only his
  newest token ("-1 TOKEN"); his climb holds. Avoidable hits and early
  Parries still cost a step. (He climbed 3 steps and lost all 3 to misses.)

## Used-Ability chip and badge; no backing out at ACT

- Still one Ability per turn, then Attack or Wait (briefly tried: an Ability
  ending the turn; reverted). The used Ability now shows as a coloured chip
  with a tick on the Abilities row, and as a diamond badge on the fighter's
  timeline icon until the turn ends (with Windup: until the attack at ACT).
- The chosen Art's details (Tab in the combo bar) now show left of the move
  list, where a move's details go, instead of above the Arts panel: long
  Arts like Crusader's Edge and Thousand Cuts were cut off at the top of the
  screen. Move and Ability details also never reach into the timeline bar
  (their text shrinks a little if needed). `_cutoff.gd` checks every move,
  Ability and Art of all six classes.
- Windup timing: when the committed attack reaches ACT, the combo bar can't
  be backed out of to Attack / Ability / Wait any more. If no move is
  affordable, backing out ends the turn.

## Timeline bar restyle

- The turn bar is a glossy gauge: navy-to-blue across the waiting stretch
  with small segment ticks and tall ones every 10, an orange-to-red glowing
  casting zone, and a gold cap at the end.
- Slanted bold zone names sit on the bar: WAIT, CAST, ACT (and COM at the
  party's command point when windup timing is on). Zone edges are glowing
  dividers.
- Icons hang on slanted pins with a small pointer on the bar.

## Smash breaks Defense; Crusader's Edge follows; control stays put

- **Smash** (Knight Art) breaks Defense again. It knocks the enemy 4 m back
  only when it wasn't defending (breaking the guard takes the push).
- Once a breaking move is on the bar against a defending enemy, the moves
  and Arts after it no longer show BLOCKED / PARTLY BLOCKED.
- **Crusader's Edge:** the Knight follows the enemy as it's knocked back,
  so it stays in reach.
- Movement control only changes with Tab: after a party turn, and now also
  after committing at COM (Windup), it goes back to whoever you were
  steering (briefly tried: staying on whoever just acted; reverted).

## Command timing: windup (prototype)

- New setting in the pause menu, **Command timing: Classic / Windup** (off by
  default; takes effect on the next fight or a restart). With Windup, a party
  member chooses at a command point (70% of the timeline, a gold notch):
  Attack picks any enemy, then time runs and you have until your icon
  reaches the end to get in reach. A 1 s grace still lets you act the moment
  you arrive; after that the turn becomes a Wait. AI allies walk to their
  own targets. Classic mode is unchanged.

## Party in pick order

- The party picker keeps the order you tick classes in (shown as numbers in
  the boxes); the party comes out in that order and the first one starts
  under your control. The next round's picker remembers it.

## One Execute per bar; Thousand Cuts needs Marks

- An enemy carries at most **4 Marks** (was 5), and Execute costs at least
  40 AP (was 25). At 5 Marks it cost 25, so two fit in the Assassin's
  50 AP bar.
- Thousand Cuts only forms on a target with 2+ Marks and spends 2 as it
  starts (it used to add 2), so it can't be repeated freely. Its cuts count
  as Stabs, which is why the Marks go first: otherwise they'd grow back.
  The Arts list shows "needs 2 Marks on the target" while it's hidden.

## Easier to find Arts (mostly for the Monk)

- 2-move Arts get partial hints too: 1 move right, with the pair inside the
  bar ("??? Kick + ?  (1 of 2)").
- The Arts panel lists each hidden Art's length and AP, and what still
  blocks it: "four-move, 35 AP (needs bar 50)", "needs Crowd Cheer".
- An Art made of Arts you already know shows as those Arts: "??? Palm
  Strike + Knee Smash  (Arts you know)".

## Shields expire

- Every barrier or shield is now its own stack that runs out after 2 of its
  caster's turns (`Combatant.shield_stacks`). Giving more adds a new stack
  with its own countdown; older ones aren't refreshed. Damage uses up the
  oldest first; the half-max-HP cap stays. "Wore off: ...'s shield" shows
  when one runs out.

## Solo bosses get more HP and speed; Monk at half speed

- Playtest: in the solo boss rounds the boss acted 2-4 times per fight
  while the party took 11-19 turns. Rounds 8-11 now give their boss x1.5
  HP and x1.25 speed (`Encounter.enemy_hp_mult` / `enemy_speed_mult`);
  the mixed rounds are unchanged. Gale Burst's lanes follow a little sooner
  with the faster Maw.
- The Monk's timings were squeezed (Flash Kick's Hold took 0.33 s, Palm
  Strike's 3 taps 0.59 s): his combo playhead now runs at half speed
  (`Combatant.playhead_speed`), so a 5 AP move lasts as long as a 10 AP
  move does for everyone else. Bigger blocks too: at least 60 px while
  building and 96 px while playing for the smallest move.

## Punch and Kick without timing

- The Monk's Punch and Kick no longer have a timed hit: every hit lands by
  itself and presses during them are ignored. His heavy moves, Headbutt and
  all his Arts keep their timings.

## Skipped timings are free

- Skipping a timed hit (not pressing) no longer costs max AP; it's just a
  normal hit (`skipped_hit_max_ap_loss` 5 -> 0). A wrong press still ends
  the combo and resets max AP.

## Agility during a Hold; minimum window undone

- Agility's extra arrow on a Hold move (Power Draw, Piercing Arrow,
  Stunning Arrow, Gale Shot) asked for a press in the middle of the Hold.
  It now flies by itself; on Press moves it's still a press.
- The "75 ms minimum timing window" is undone: windows are in seconds, not
  a share of the move, so the Monk's Punch and Kick already had 120 ms, and
  the change had raised them to 250 ms. Back to 120 ms. Every class's
  playhead moves at the same 15 AP per second; the Monk feels faster
  because Punch and Kick are 5 AP, a press every third of a second.

## Monk's bar while building

- Punch and Kick overlapped while building a combo (about 35 px each): the
  build bar now widens for classes with small moves, so the smallest is at
  least 48 px. Captions under the bar (HOLD, LET GO, TAP) skip themselves
  if they'd print over the previous one.

## One reveal per new Art

- Playing a hidden Art twice in one bar used to show "NEW ART!" twice. Now
  the first one reveals it; the second just forms, with its name popping up
  like any known Art.

## Archer toned down

The same playtest had the Archer at about twice everyone's damage per turn
(82-147, against 19-110). Her moves alone weren't the cause; speed, reach,
a bigger bar and Piercing Arrow stacked up.

- Speed 13 -> 12; combo limit 70 -> 60.
- Triple Shot 1.1 + 1.1 + 1.8 -> 1.0 + 1.0 + 1.6; Double Shot 1.25 x2 ->
  1.15 x2 (keeps four Shoots as good as two Double Shots).
- Piercing Arrow: full damage to the first enemy, 75% to the rest.
- Agility 70 -> 60 AP (an Ability can't cost more than the combo limit).

## Stagger, toned down after a full playtest

- A playtest run (all 13 rounds won first try) showed Stagger locking
  bosses out of their turns: the Dragon died without acting (2 Staggers),
  the Gale Maw acted 3 times in 3 minutes and dealt no damage.
- A Stagger now knocks the enemy back to 25 before the casting zone,
  instead of to the start of the timeline: it loses the skill, not a lap.
- **Stagger resistance:** each Stagger makes that enemy's bars 50% bigger
  (of their base size) for the rest of the fight.

## Art hints and a bigger combo bar while playing

- **Partial hints for hidden Arts:** when a bar you play gets at least 2
  moves of a hidden Art's recipe right, in the right places (3+ move Arts),
  the Arts list shows them under the hidden count, never the name:
  "??? Thrust + Thrust + ?  (2 of 3)". Hints add up across bars and are
  saved with the discovered Arts; a flash says "Close to a hidden Art".
- **Zoomed combo bar while playing:** small blocks (the Monk's 5 AP Punch
  and Kick) zoom in so the smallest block is about 72 px wide; a long bar
  scrolls with the playhead (kept a third of the way in), with arrows at
  the edges. Classes whose blocks are already big enough look the same.
- **Bigger timing boxes:** at least 14 px wide on the bar. The time you
  have to press doesn't change.

## Arts inherit their moves

- Every Art now takes on the on-hit effects of the moves it's made of
  (`Moves._inherit`): the strongest effect wins (Break over Pierce), numbers
  take the larger value (halt, expose, burn, knockback, rally, front
  bonus), flags add up (stun, draws aggro, chill, Stab marks), and a
  barrier comes along (with its Perfect when the Art has the same timing).
  Shape, reach, timing and class mechanics stay the Art's own.
- What changed:
  - Knight: Shield Wall halts 0.5 s; Smash ignores Defense; Crusader's Edge
    halts 0.5 s.
  - Archer: Stunning Arrow and Arrow Rain expose (+15% damage taken).
  - Mage: Fireball, Steam Burst, Firestorm and Meteor Strike burn; Steam
    Burst and Meteor Strike chill; Meteor Strike pushes 3 m.
  - Cleric: Smite, Blessed Strike and Divine Judgment rally (+5 max AP);
    Blessed Strike also gives a 10% barrier within 4 m (Perfect 15%,
    5.5 m).
  - Assassin: Ambush, Cutthroat and Thousand Cuts add Stab marks; Ambush,
    Phantom Rush and Thousand Cuts get Shadowstep's 1.5x from the front.
  - Monk: Knee Smash, Triple Rush and Mountain Crusher break Defense;
    Mountain Crusher and Tortoise Special stun.

## Stagger

- **Stagger bars** on unavoidable skills (Power Shot, Fireball, Curse, Dark
  Bolt, Breath, Burning Spike, and the Gale Maw's Inhale, Exhale, Undertow
  and Gale Burst). Damage dealt head-on while the enemy prepares fills it;
  Smash-type moves, breaking moves and Arts count 1.5x. A full bar
  **Staggers** it: the skill breaks, the enemy goes back to the start of the
  timeline and takes +25% damage until its next turn. The Maw's Exhale
  turns into Broken Exhale instead (a ring with a safe middle by the Maw).
- Healing Ritual and Shadowflare show their own rules (3 close hits; the
  damage that contains it) as the same bar.
- Gold bar under the enemy's HP and on its timeline marker; answer tags
  STAGGERS, STAGGER +N%, NOT HEAD-ON; "Heavy" line in the move details; a
  new tutorial note.
- Parry's timeline push is now called **knocked back**.
- Tuning: the first bars (40 to 200) filled only 0-20% before the skill
  landed in bot fights, because the party gets about half a turn while an
  enemy crosses the casting zone. Skills with a bar now cast at half speed
  there, and bars are smaller (30 to 120). With a bot that steps in front
  of casters, it breaks about half of them. Living Armor went from mostly
  lost to won (2 of 2), and the Gale Maw from ~450 HP left to 39-74 HP
  left. The Dragon is still lost in every bot fight, with or without
  Stagger.

## The Gale Maw gets meaner

Six additions, each measured alone with the bot (standard party, 3 seeds,
the bot always catches edge saves). Without them the bot wins or nearly
wins every fight (Maw at 0 to 52 HP).

- **Gust Sprites** (biggest effect): every 4th action the Maw spits out
  up to 2 sprites (60 HP, a 2.2 m gust that knocks back 2 m). They go
  down with the Maw. Alone, they left the Maw at ~480-510 HP in all 3 fights.
- **Stronger Undertow**: the lines run 3.5 m past each target, so standing
  behind an ally means a double hit, and an Off-Balance fighter gets two
  lines. Alone: 2 wins, 1 timeout at 155.
- **Gale Burst**: Exhale, then Gale Lanes 1 s later. Alone: 2 wins, 1
  timeout at 200.
- **Breakable rocks**: Exhale, Gale Burst and Breaker crack rocks in their
  area; 2 cracks shatter one, and it grows back after 3 of the Maw's
  actions. Alone: 3 wins, but the most damage taken (up to 464, 2-3 down).
- **Winded**: anyone the Maw pushes or pulls loses 12 on the timeline.
  Alone: 2 wins, 1 timeout at 45.
- **The cliff crumbles** at half HP: the south edge breaks away 2.5 m
  (once); anyone on that strip teeters. Alone: 2 wins, 1 timeout at 86.
- All six together: the Maw survives every bot fight with 365-786 HP left,
  so it's toned down to **1 sprite every 4th action** (if none is up).
  Bot fights then end with the Maw at 308-380 HP (standard party) and
  500-687 (Monk, Knight, Cleric); 2 sprites every 5th action was
  harsher (519-769).
- Testing: `BattleArena.maw_off` (env `MAW_OFF` in the soak bot) switches
  features off for comparisons.

## The Gale Maw, a wall boss

- **New boss: the Gale Maw** (Round 11, after the Dragon, on the new Cliff
  arena). A stone face set into the north wall: it never moves, has no
  front or back, and every attack pushes or pulls. Inhale drags you toward
  its mouth, Exhale blows you toward the drop behind you; Maw Bite, Deep
  Breath, Gale Lanes, Breaker, Wall Sweep and Undertow move the safe spot
  around. Rocks between you and the wall shelter you. 1,200 HP; Maw Bite
  80, Breaker 52, Gale Lanes 40, Wall Sweep 46 (tuned up after bot fights
  showed it far easier than the Dragon).
- **Defend braces against pushes and pulls:** for classes that can Block
  (or a guarding Knight covers), the move is half as long, even when the
  damage can't be blocked. Works against every boss (the Living Armor's
  throw too).
- **Edge saves now come back:** the Parry save works when you're pushed or
  pulled over a drop, not only when you walk off. A caught save leaves you
  Off-Balance for 3 of your turns (going over again then is a fall); after
  that you can save again. Several fighters pushed over at once each get
  their save in turn.
- Wall boss support: anchored enemies, strip and lane areas (BAND), pushes
  and pulls straight across the arena, follow-up skills after any strike.
- Rounds: the mixed boss rounds are now 12 and 13.

## Enemy review

- **Kobold Power Shot** 58 -> 46: still the hit to answer, no longer bigger
  than a boss's.
- **Orc Shaman Healing Ritual** heals at most 60 HP per ally (15% of a
  boss was 135).
- **Bandit Arcanist Wind Slash** throws whoever it hits 3 m (not on a Parry).
- **Stone Golem** gains Stone Guard (Defense stance, lets 30% through);
  Smash + Ceiling Burst casts at 80% like the plain Smash.
- **Living Armor** gains Parry Stance (Counter stance).
- **Rounds:** new Round 7 introduces the Monk (Monk + Cleric vs Goblin +
  Ogre, with a tip). Solo bosses now come first (Golem, Living Armor,
  Dragon), then the two mixed rounds, then the Special Match. Golem + Kobold
  + Ogre moves to the Rock Field. Old saves past Round 6 continue at the
  round with the same number, which is now a different fight.
- **Roster fixed** to match the game: Power Shot, Curse and Dark Bolt are
  unavoidable (no Parry, no Defend). A Stagger bar will answer them later.

## Ceiling Burst keeps off the Golem

- Falling-rock circles no longer land on the Golem or other enemies, so a
  rock can't shove the Golem aside. If it walks into one of its own circles,
  that circle still hits but leaves no rock under it. Only party members are
  pushed out from under a fallen rock.

## Answer tags

- While picking moves, the ones that answer what the enemy is doing glow:
  green for INTERRUPTS, PIERCES, BREAKS GUARD, STUNS, HALTS, FROM BEHIND;
  red for BLOCKED, COUNTERED, MISSES. Arts in the Arts panel too.
- Abilities glow when they answer a strike coming at you (Riposte and
  Suplex: COUNTERS IT; Brace, Arcane Barrier, Vanish), an enemy preparing
  an attack (Hook) or one aimed at an ally (Taunt, Provoke).
- The details box explains the tag in a "NOW:" line. The skill-triangle
  tutorial lesson mentions the tags.

## Move details box

- While choosing moves or Abilities, a box beside the list explains the
  highlighted one: cost, timing and every effect in plain words. The Arts
  panel's Tab details show the same list.
- Toggle it in the pause menu (Move details: On/Off); the choice is saved.

## Class review: the Monk

- **Climb Arts hit harder,** so his steady damage tops the Knight's: Knee
  Smash 2.2 -> 2.5, Triple Rush 3.8 -> 4.4, Mountain Crusher 5.7 -> 6.3.
- **Palm Strike and Flash Kick** 0.9 -> 1.0, now above their parts like
  every other Art.

## Class review: the Assassin

- **Twin Fangs** 1.25 -> 1.1 per hit: still his best cheap Art, no longer
  above his finisher.
- **Execute** gains 15% per Mark it spends (4 Marks: 6.4x from behind,
  5 Marks: 7.0x), so the Mark build-up pays off.
- **Backstab** costs 25 (was 35); Cutthroat drops to 35.
- **Phantom Rush** now hits 1.5x from behind, like Ambush.
- Auto-parry keeps growing max AP: Marks are his Parry.

## Class review: the Cleric

- **Bash flurry:** each Bash in a row hits 0.1 harder (0.5 up to 0.9),
  still 10 AP each and still raising max AP. Six Bashes deal 4.4.
- **Sanctuary** hits 2.4 (was 1.5) and gives a 20% barrier within 6 m
  (Perfect 28% within 7.5 m); it used to be worse than two Divine Barriers.
- **Shielding** gives 15% (was 30%), so her barriers have a reason to exist.
- **Haste** costs 40 (was 50): the ally's turns come 25% sooner and they run
  20% faster, for 2 of their turns.
- The tutorial's Cleric lesson no longer describes the old escalating Bash.

## Playtest feedback: flavour on single moves

- **Fire burns:** enemies it hits take 35% of the Mage's attack each time
  they act, for their next 2 actions.
- **Arcane Surge** (new Mage move, 25 AP): a single-target open Tap. Every
  tap adds 10% damage, up to 10; extra taps are fine.
- **Exposing Shot** replaces Pinning Shot: the enemy takes +15% damage from
  everyone until its next turn. Only Arrow Rain pins now. Stunning Arrow
  and Arrow Rain keep their recipes with Exposing Shot in place of Pinning
  Shot.

## Class review: the Mage

- **Meteor Strike** 4.8 -> 6.0: the 75 AP finisher now clearly beats
  playing the same spells as smaller Arts.
- **Steam Burst** 2.8 -> 3.4 on a smaller circle (1.2 m): her focused spell
  for bosses and Defense.
- **Arcane Barrier** costs 30 (was 20) and no longer doubles her next combo.
- **Tempest** pushes 5 m (was 7), so a group near the middle survives it.
- **Teleport** costs 30 (was 60): a spot within 8 m, or Tab to appear next
  to any ally.

## Class review: the Archer

- **Agility's** extra hit deals half of the move's first hit (it used to
  copy it, doubling every single-hit move for 5 turns).
- **One rule for turn control:** an enemy can be halted or stunned once per
  action of its own. Stunning Arrow and Crusader's Edge now cancel the attack
  and drop the enemy to just before the casting zone, not to the start.
- **Power Draw** 1.4 -> 1.8, so the Hold is worth playing alone. Its Arts
  went up to stay ahead of their parts: Piercing Arrow 3.0 -> 3.3, Stunning
  Arrow 2.6 -> 3.1, Gale Shot 3.4 -> 4.2.
- **Arrow Rain** 1.4 + 1.4 + 2.2 -> 1.6 + 1.6 + 2.6.
- **Riposte** costs 25 (was 40), and the Archer hops 3 m back after
  countering.
- **True Sight** costs 40 (was 50) and also reveals enemy attacks as soon as
  they start preparing.

## Class review: the Knight

- **Shield blows halt instead of pushing back.** Guard Strike stops the
  enemy's timeline for 0.5 s, Shield Rush for 1 s. It keeps its place and
  its cast, and it can only be halted once per action of its own, so a
  string of shield blows can't stall it forever.
- **Shield Wall** (new Art, Guard Strike + Guard Strike, 30 AP): a 3 m sweep
  around the Knight that draws the aggro of every enemy it hits and gives
  nearby allies a 10% barrier. Their first area move.
- **Less damage, still able to fight alone:** attack 18 -> 15; Thrust
  1.1 -> 1.4 so their Defense answer stays worth using.
- **Smash** no longer breaks Defense; it knocks the enemy 4 m back instead.
  Thrust and Lunge are their way through Defense.
- **Brace** lasts 2 Knight turns (was 3).

## Bash rallies, the Knight draws aggro

- **Cleric's Bash** is now a flat 10 AP, low-damage hit (0.5) that grows the
  party's max AP: +5 per Bash that lands (+10 with a Perfect), up to the
  usual ceiling. The 10/20/30 escalating chain is gone.
- **Knight's shield blows draw aggro:** Guard Strike, Shield Rush and
  Crusader's Edge make the enemy target them for one of their turns; each more
  one adds a turn, up to 3. Taunt stays the area option.

## Monk, round 2: seeing the climb, and choices

- **Any climb Art climbs one step** (Knee Smash, Triple Rush, Mountain
  Crusher), so he picks the one that fits the turn.
- **Shorter recipes:** Triple Rush = Palm Strike + Knee Smash (35 AP);
  Mountain Crusher = Heavy Punch + Flash Kick + Knee Smash (55 AP), and a
  Perfect one gives Triple. Bigger climb Arts hit harder per AP.
- **Crowd Cheer** from any all-Perfect climb Art at the top.
- **Visible climb:** pips over the Monk on his turn and beside his timeline
  icon, step notches past the bar's end, a preview of what the Art uses and
  gives (Perfect part struck out once lost), and a STEP banner.
- HUD: party effect tags moved under the HP bars, inside the panel.
- The fresh bar after a Headbutt (or Tortoise Special) waits for the same
  1 s "READY" lead-in a combo starts with.
- The game now opens at **1600x900** (was Godot's default 1152x648): the
  same text sizes with more room for the field and the menus.
- **Tutorial: the Monk** (lesson 12, before free practice): climb a step
  with Knee Smash, tokens and the preview, climb to bar 100, cash out with
  Tortoise Special, and a note on his risks and tanking (and why the Knight
  is still the better tank). The Arts list step mentions the details box.
- **Bigger battle UI** to use that room: larger text and panels for the
  command menu, move list, Arts panel, target prompt and HP panels.
- **Art details:** Tab into the Arts list and the chosen Art shows a box
  above the panel with its recipe, AP cost, timing and full description.
  The Arts panel now grows upward from the move list's bottom, so it never
  covers the combo bar.

## Monk rework: build, then cash out

- The Monk pays from **party AP**; only his bar length is his own, climbing
  in steps 30 / 50 / 80 / 100 (no private pool, no refill).
- **Tortoise Special** needs Crowd Cheer and spends the whole climb: 1.5x at
  bar 80, 2.5x at 100, then back to 30.
- **Three outcomes** per Art: all Perfect = step + tokens; sloppy = step
  only; a miss = nothing and a lost step.
- **Mistakes cost a step** (a miss, an avoidable hit, an early Parry) and
  the newest token, Crowd Cheer last. Deep Breath gives the step back.
- **Tanking feeds the climb:** a Parry while Provoking gives Rush, a Suplex
  counter gives Mountain.
- The fresh bar after a Headbutt is paid from party AP. The hit chain is cut.
- **The Knight stays the better tank:** Taunt costs 40 (was 60) and makes
  them guard allies within 3 m (they share the Knight's Block and Parry). The Monk
  drops to 160 HP, Provoke costs 20 and lasts 1 turn, and Deep Breath no
  longer cuts damage.

## The Monk (sixth class)

- A combo class with **its own AP pool**: max AP starts at 30 and grows by
  finishing Arts (up to 100), refilled every turn, reset only by a
  knockout. Tortoise Special with Crowd Cheer hits 2x.
- **Token ladder:** Palm Strike, Flash Kick, Knee Smash, Triple Rush,
  Mountain Crusher and Tortoise Special build on each other; bigger Arts
  contain the smaller ones and use up the tokens they leave (+10% damage per
  token). First use of "Arts inside Arts".
- **Hit chain:** +5% per Perfect in a row (up to +50%).
- **Headbutt** restarts the combo bar (a fresh bar, once per combo).
- The combo bar is capped at the move list's width. Before a Headbutt, the
  bar folds into a "+70 AP" tag; during a Monk combo, blocks used up by a
  buff-giving Art leave the bar. The move list sits above the bar however
  many moves a class has; long Arts recipes shrink or shorten to fit.
- Punch and Kick have **one timed hit** each (new `timed` field); heavy
  punches are Taps, heavy kicks Holds.
- Abilities: Provoke (single-target taunt; Parries grow its max AP),
  Suplex (counter stance), Deep Breath (heal + 25% less damage).
- Available in the party picker before boss rounds. Not in the tutorial yet.
- Fix: Arts picked from the Arts list now still form (and reveal) bigger
  Arts that contain them whole; a picked Art is still never cut in half.
- Arena skulls: smaller; they circle the holes and drift along lethal edges.

## Drops: lethal holes and edges, knockback and pulls

- Arenas can have **holes** and **lethal edges**, marked by a glowing red
  death wall lined with skulls. Being knocked, launched, pushed or pulled
  over one means falling out of the fight. Regular enemies can be knocked in
  too (bosses can't).
- Walking into a drop pauses on a Parry-like **save ring**: catch yourself in
  time or fall. One save per character per fight.
- Enemy skills get `pull` (drag those hit towards the enemy); push and pull
  skills show red arrows on their area. Pulls drag into fire and holes alike.
- New **Platform** arena (east edge lethal, two holes, a rock), used by
  Round 5. The tutorial's notes gain a "Drops" page.

## Versions: 0.1.0, the first public build

- `application/config/version` (0.1.0) is the one place to bump; it shows
  in the title screen's corner and in every play-test report (and a
  `version` column in playtests.csv). The Windows export carries it too.
- `docs/RELEASES.md` holds short notes for each release.
- The Linux export preset is back (embedded .pck, x86_64), so each release
  can ship a `linux.tar.gz` next to the Windows zip.

## Tutorial, combo bar and parry feedback

- **Tutorial:** each class lesson now features only that class (Archer,
  Mage, Cleric alone; the Mage and Cleric lessons are split into their own
  notes); Max AP and Rocks go back to the Knight alone; the Assassin lesson
  has only the Knight (whose Taunt keeps the Golem's back turned) and the
  Assassin. Free practice brings the Knight, Archer, Mage and Cleric together,
  and that's where switching who you steer is explained. Party members step
  out between lessons instead of piling up.
- Tutorial text says Abilities (not skills) for the party's special actions.
- **Combo bar:** the playhead always crosses the whole block, even when the
  last hit lands early (Hold moves at 85%, the Assassin's random hits); it
  used to jump to the next block. And it moves at one speed for every move
  (`playhead_ap_per_second`, 15 AP of bar per second): a block lasts as long
  as it is wide.
- **Bash costs more in a row:** each Bash in a row adds a hit and costs 10 AP
  more (10, 20, 30), so a chain can't grow forever; three fill the Cleric's
  bar. Each hit loses 10% per earlier Bash (was 25%). The list shows what the
  next Bash would cost. Divine Judgment's recipe is now Bash, Holy Light,
  Bash, Divine Barrier, so it still fits the bar before you've found it.
- **Parry:** pressing too early shows MISS over the fighter's head at once.
- Fix: choosing Attack after the only enemy in reach moved away (while the
  menu was open) crashed opening the combo bar; now it says so and goes back.

## Tutorial panel out of the way of the Arts list

- While the combo bar (or any turn menu after the commands) is open, the
  tutorial panel shrinks to its title and goal, so it no longer covers the
  move list and the Arts panel.
- The Arts panel's "Hidden: ..." line wraps instead of running off the edge.

## Fix: areas flickering over the pit

- The pit's surface sat at the same height as enemy areas (3 cm), so where
  a cone or line crossed it they z-fought (jagged black spikes). The pit is
  now a thin disc just above the floor, under every area.

## New boss skills: Golem Smash, Ceiling Burst, Doom Gaze

- **Stone Golem: Right / Left Golem Smash.** Half the room, out to the
  arena's edges; the Golem can't turn while casting it, so whoever it faced
  steps out. Dodge only.
- **Stone Golem: Ceiling Burst.** 10 circles fall one by one, 0.5 s apart,
  in a random order (one near each party member); each leaves a rock that
  blocks the way for ~10 s.
- **Stone Golem: Smash + Ceiling Burst.** The circles fall only on the safe
  half, then the smash lands.
- **Living Armor: Doom Gaze.** A slow, arena-wide instant-death circle full
  of skulls. A rock crashes down at a compass point when the cast starts:
  hide behind it. AI allies run behind it too.
- New skill fields: `aim_offset_degrees`, `locks_facing`, `fills_arena`
  (areas drawn and reaching up to the arena's edges), `ceiling_*`,
  `lethal`, `cover_rock*`. AI allies step out of half-room cones towards
  their back edge, and avoid circles about to fall.

## Tutorial: Arts lesson

- Lesson 3 gains an Arts note and two goals: play Slash + Slash (the first
  NEW ART! moment, on purpose instead of by luck), then add an Art from the
  list with Tab and play it. The Combos goal's text no longer explains Arts.
- Reports count `arts_picked` (Arts added from the list).

## After a full Boss Rush play-test

- **Finisher hint:** the Arts panel now counts hidden Arts by recipe length
  ("Hidden: 2 two-move, 1 four-move"), so the four-move finishers are known
  to exist without giving away their recipe. No finisher was found in the
  full run.
- **Fire reaches 4.5 m** (and Fireball with it). The Mage dealt 41 damage in
  4 turns in Round 10 after Meteor Strike stopped reaching anyone; the Archer
  still has the longest reach (6 m).
- **The Dragon closes in:** while none of its aimed skills (Breath, Fire
  Wave) reaches anyone, it walks 2.5x faster (`closes_in`,
  `close_in_speed`). Kiting it had left it casting Burning Spike 4 times in
  a row; bot runs now see Breath, Fire Wave and Burning Spike mixed.
- Play-test reports: "Where the party's damage came from" is now "Damage
  taken, by source", and left out when nothing got through.

## Multi-hit strikes: every hit can be Parried

- Fix: a Parry used to end a multi-hit strike, so the later rings never
  got their chance. Now the chain goes on and each hit is parried in its
  own window. Every Parry grows max AP; the enemy is staggered once per
  strike (not once per hit).

## Assassin Arts (every class now has Arts)

- Five secret Arts from Stab, Shadowstep and Backstab: Twin Fangs, Ambush,
  Phantom Rush, Cutthroat and the finisher **Thousand Cuts** (teleport
  behind, six cuts, +2 Marks). Execute stays its own move.
- Multi-hit Assassin Arts keep random timings: one hit per stretch of the
  block, so the boxes never overlap.
- New `last_hit` field for changes on a move's last hit only (Triple Shot's
  piercing arrow uses it too), and `add_marks`.

## Cleric Arts

- Holy Light 30 -> 20 AP (1.4x -> 1.2x) and Divine Barrier 25 -> 20 AP, so
  the four-move finisher fits the 60 AP bar.
- Five secret Arts: Smite, Judgment, Blessed Strike (heals allies near the
  Cleric, more on a Perfect), Sanctuary (big barrier) and the finisher
  **Divine Judgment** (heals the whole party 15% and shields everyone 10%).
- Bash chains stay Bash: no Art is Bash + Bash alone.
- Barriers (and the new Art heals) now come with a move's last hit instead
  of its first; the same for single-hit moves like Divine Barrier.

## Mage Arts (three elements)

- The Mage's list is now Fire (Tap 4, line), Frost (Tap 3, small circle,
  **chills**: half walking speed until its next turn) and Gust (circle on
  self, pushes 3 m).
- Six secret Arts from mixing them: Fireball, Blizzard (chills a group),
  Steam Burst (breaks Defense), Firestorm, Tempest (now an Art, pushes 7 m)
  and the finisher **Meteor Strike** (Fire, Frost, Fire, Gust: 75 AP, 4.8x
  to every enemy). Meteor is no longer a 90 AP move you can pick from the
  start, and the Mage loses its "reach anyone" option until it's built.

## Archer Arts

- The Archer's list is now three basics: Shoot, **Power Draw** (Hold, 20 AP)
  and **Pinning Shot** (15 AP: the enemy can't walk until its next turn).
- Six Arts, secret until found like the Knight's: Double Shot, Triple Shot,
  Piercing Arrow (Hold, goes through a whole line), Stunning Arrow and Gale
  Shot (now built, still Hold), and the finisher **Arrow Rain** (three volleys
  on a circle that break Defense and pin everyone hit).
- Numbers nudged from the first plan so every Art beats its parts: Piercing
  Arrow 3.0, Stunning Arrow 2.6, Arrow Rain 1.4 + 1.4 + 2.2.
- **Triple Shot reworked:** it was weaker than Double Shot + Shoot (3.1 vs
  3.5), and three Shoots always merge into it. Now 1.1 + 1.1 + 1.8 = 4.0,
  and the delayed last arrow ignores Defense.
- The Arts panel's "next:" hint (all classes) only shows when adding that
  move really would end the bar on that Art: after a merged Double Shot it
  no longer suggests another Shoot for Double Shot.

## Arts stay secret until found (Legend of Legaia style)

- Undiscovered Arts no longer show anywhere: no "???" rows, no recipe hints,
  and they don't merge while you build. The Arts panel lists the Arts you've
  found plus how many are still hidden.
- **Discovery happens mid-combo:** when the playhead reaches moves that spell
  a hidden Art, their blocks merge with a flash, the combo pauses on a
  **NEW ART!** banner with the Art's name, and then the Art plays. From then
  on it merges on the bar and can be picked from the list.
- This works even when a hidden Art contains one you already know (Crusader's
  Edge starts with Double Slash).
- **Forget Arts** on the title screen (shown once any Art is found; press
  twice to confirm) hides every discovered Art again, to replay the reveals
  or hand the game to a friend.

## Arts list picking; one Ability per turn

- **Tab in the combo bar opens the Arts list:** pick any known Art and its
  whole recipe goes on the bar at once, as that Art (moves before it can't
  steal part of it). Building it move by move still works and merges the
  same way.
- **Abilities no longer end the turn.** One Ability per turn: after it, the
  command menu comes back with Abilities greyed out, and you can still
  Attack or Wait. Shield Bash's sooner next turn still applies.

## Arts: the combo bar becomes a combo system (Knight first)

- The Knight's menu now has three **basic moves**: Slash, Thrust (15 AP,
  pierces) and the new Guard Strike (pushes the enemy back on the timeline).
- In the right order they merge into **Arts**: Double Slash (Slash, Slash),
  Lunge (Slash, Thrust), Shield Rush (Guard Strike, Slash), Smash (Thrust,
  Thrust, Slash) and the finisher Crusader's Edge (Slash, Slash, Thrust,
  Guard Strike). An Art costs what its moves cost but hits 25-50% harder,
  and longer ones add effects (pierce, break, delay, stun, knockback). The
  bar takes the longest recipe it can, and splits back if you remove a move.
- **Discovery:** an **Arts panel** beside the move list shows known recipes;
  unknown ones read "???" with only the first move, and the panel says which
  move comes next for any Art you're on the way to. Performing one the first
  time pops "NEW ART" and reveals it for good (`user://arts.cfg`).
- The tutorial's combo lesson explains Arts. Other classes keep their
  current moves for now.

## Cleric: Divine Barrier is a Hold move

- **Divine Barrier** now uses Hold and Release (1.5 s, the same feel as the
  Archer's Hold moves). A Perfect let-go gives a **bigger barrier**: 15% of
  max HP instead of 10%, to allies within 5.5 m instead of 4 m. Missing the
  timing still gives the normal barrier. The combo preview shows the normal
  circle plus a faint outer ring for the Perfect reach.
- Every class now has its own timing flavour: Knight presses, Archer and
  Cleric hold, Mage taps, Assassin reacts to random timings.

## Max AP capped at 500

- Max AP still grows to 100 per party member plus 100 (200 solo, 300 for
  two, 400 for three, 500 for four), but now never past **500**, so parties
  of five or six stop at 500 too (they would have reached 600 / 700).
  `max_ap_limit` sets the cap, and `max_ap_limit_bonus` is ready for skills
  or items that raise it later.

## HP panels fit up to six

- The party and enemy HP panels now stack up from the bottom and have room
  for six rows, so the tutorial's five-member party (and any party of 4 to
  6) sits neatly above the AP meter instead of running off the bottom.
- The AP meter never grows wider than the gap between the two panels, so a
  big party's longer meter no longer runs into the enemy names.

## Fixes and timing tweaks

- **Quit to title no longer crashes** (pause menu, and Esc on the party
  picker): the menu marked the key as handled after the scene had already
  changed, when it no longer had a viewport.
- **Tutorial lesson 9 (Rocks) can't get stuck any more.** Using the Knight's
  own Taunt there replaced the lesson's Taunt with a 3-turn one; when it ran
  out, the Golem aimed its Long Strike at someone else and the goal could
  never be met. The lesson now keeps the Golem on the Knight, and re-shows
  Long Strike if the cast is lost.
- **Enemy areas and the party's gold reach rings hide while a strike's
  rings close in** (Parry / Defend moments), so the strike's rings are the
  only thing to read; they come back right after. Unavoidable strikes keep
  their areas.
- **Tap moves: one tap too many is a miss** (chain ends, AP to 0, max AP
  resets), like a wrong press. Taps before the stretch are still ignored.
- **Slower Assassin combos:** Stab 0.8 s (was 0.55), Shadowstep 1.1 s
  (0.8), Backstab 1.2 s (0.9), Execute 1.6 s (1.2), with slightly wider
  boxes, since its random timings need a moment to spot.
- **Slower Hold moves:** Stunning Arrow 1.5 s (was 0.9), Gale Shot 1.8 s
  (was 1.2), slightly wider boxes, and the arrow flies at 85% of the block,
  so there's a moment after letting go before the next move's timing.

## Tutorial wording: the fight doesn't wait

- Lesson 1 said enemies "move at the same time", which could read as if
  they only move when you do. It now says the fight keeps going (enemies
  walk, the timeline runs) whether you move or stand still.

## Positional rings (after Final Fantasy XIV)

- The "behind" wedge became a **ring under each enemy** while you steer the
  Assassin (`scripts/battle/positional_ring.gd`): an arrow at its front, a
  thin white arc round the front and sides, and a thick violet **rear arc**
  (60° either side of its back) that glows while the Assassin stands in it.
- **No positionals:** Goblin Fighters and Kobold Archers get a plain full
  violet ring instead. Every hit on them counts as "from behind" from any
  side (Backstab always lands, Shadowstep's front bonus always applies).
  Bosses and the Ogre keep their positionals.
- Round 6's tip and the tutorial explain the rings; the tip is now split
  over three lines so it fits the screen.

## Assassin tutorial

- New tutorial lesson 11, **The Assassin**: it joins, the Golem is Taunted
  by the Knight (so its back stays open, as Taunt does in real fights), and
  the goals walk through hitting from behind, Shadowstep, putting 4 Marks
  on the Golem, Execute, and an auto-parry. Free practice is now lesson 12.
- **"Behind" wedge:** while you steer the Assassin, a faint violet wedge
  marks every enemy's back on the floor and glows when you stand in it.

## The Assassin, party picker, new Round 6

- **New class: the Assassin** (170 HP, 50 AP). It can't Block or Parry, but
  while any enemy carries an **Assassin's Mark** it auto-parries, spending
  a Mark. Attacks: Stab, Shadowstep, Backstab, Execute (all care about
  being behind the enemy; random timings, the opener always mid-to-late).
  Skills: Hook, Death Sentence, Shadow Cloak, Vanish. Details in
  `battle-design.md`. Timeline icon "As" (the Archer has "A", the Stone
  Golem "S").
- **New Round 6:** Assassin + Knight vs Ogre Warrior + Goblin Fighter in
  the square arena, with a tip on how the Assassin plays. The old Rounds
  6-10 are now 7-11; the Boss Rush has 12 fights. (An old save pointing at
  the old Round 6 now continues from this new one.)
- **Choose your party from Round 7** (the boss rounds): 1 to 4 of the five
  classes, solo allowed. Retrying keeps the pick; a new round asks again.
- Encounters can carry a start-of-fight **tip**.

## Timing types: colours and shapes

- Each timing type has its own look on the combo bar: **Press** = white
  square boxes (as before); **Hold** = blue rounded pills (a ▼ press pill,
  a blue tail that lights up while you hold, a ▲ let-go pill); **Tap** = a
  dashed pink stretch with one diamond per tap that fills as you tap.
- The move list shows a matching badge (blue HOLD pill, pink ◆ TAP 5) in
  place of "(Hold)" / "(Tap 5)" in the description; the HOLD / LET GO /
  TAP labels under the bar use the same colours.
- Move names on the bar are drawn on top of the timing marks so they stay
  readable.

## Hold and Tap timings

- **Hold and Release** (Archer: Stunning Arrow, Gale Shot): press in the
  first box, keep holding, let go in the last box for a Perfect. A bad
  let-go (or a late start) only loses the Perfect; the hit lands and no AP
  is lost. Pressing far too early is still a miss.
- **Tap X times** (Mage: Energy Blast 3, Firebolt 5, Meteor Strike 8): tap
  the key that many times before the hit. Each tap adds damage, all of them
  make a Perfect, and taps can never miss.
- The Mage's tap moves got a little longer so the taps fit (Energy Blast
  0.9 s, Firebolt 1.3 s, Meteor Strike 1.8 s), and Gale Shot 1.2 s.
- The combo bar shows HOLD / LET GO and TAP 3/5 under the boxes, the hint
  line explains the current move's timing, move descriptions say "(Hold)"
  or "(Tap 5)", and the tutorial mentions both when the Archer and Mage
  join. Reports count Perfects per type.

## Telling twins apart on the timeline

- Enemies that share a name ("Kobold Archer A" / "B") show their letter on
  a small badge on their timeline icon.
- Whoever you're aiming at (while choosing a target, building a combo or
  playing it) gets a pulsing gold ring and an arrow on the timeline, and
  that enemy's floating name turns gold. Anyone else the highlighted move
  would hit gets a thin gold ring on the timeline.

## Kobold bait timing

- When one Kobold readies a Power Shot and its partner a Ranged Attack,
  the Ranged Attack now waits: it lands **2.5 seconds after the Power Shot**
  (seconds you can move in; `bait_gap_seconds` on the battle). Hide behind
  a rock for the Power Shot, then run back in next to the Kobold.
- Until the Power Shot is done, the waiting attack's area stays grey and
  its label reads "RANGED ATTACK - NEXT"; then it lights up as usual.
- Works whichever of the two picked first (the Ranged Attack is the one
  that waits).

## Kobold team tactics (Round 2)

- A friend's play-test stalled on Round 2: both Kobolds kept a Counter up,
  so the Knight spent turns waiting and did no damage.
- **Only one Kobold uses Counter now** (the first one), and never while
  another enemy of its pair already holds a stance.
- **The pair baits you:** while one Kobold prepares a Power Shot, the other
  leans toward Ranged Attack (safe only right next to it), so running in to
  dodge it can leave you in the line of the Power Shot unless you use a
  rock. Two Power Shots at once are rare, and Power Shots are never more
  common than before, so the round doesn't get deadlier. The pair also fans
  out to about 8 m apart, so one spot can't be safe from both.
- Bot test fights (16 per version, a bot that never uses rocks): wins went
  from 4 to 5, Counter use halved, Power Shot damage about the same.
- Built as a general `team_tactics` flag on enemies (Combatant), so other
  enemy pairs can use it later. Round 4's single Kobold is unchanged.

## Attack area preview, Change Keys

- **Attack area preview:** while you browse moves and skills, the area the
  highlighted one would hit is drawn on the ground (a circle on the target,
  a circle around the attacker, or a line toward the target), with a ring
  under everyone it would hit (fainter where damage falls off). Divine
  Barrier shows its circle and the allies it would cover. The area is
  bright when the move can be used, dim when it can't. While building a
  combo the command panel hides, the move list goes see-through, and the
  camera centres between the attacker and the target so the preview isn't
  covered.
- **Change Keys** on the title screen: pick an action, press the new key.
  If another action already uses that key, the two swap. Each action keeps
  its extra keys (arrows, Enter, Backspace); Esc (pause) and O (reports
  folder) can't be taken. **Reset all keys to default** undoes everything.
  Keys are saved in `user://keybinds.cfg` and apply in every mode.
- Every on-screen hint (menus, strike prompts, the Controls page, the pause
  menu, the end-of-fight lines and the tutorial notes) now shows the keys
  you actually set.

## Boss Rush save and Continue

- **Auto-save in the Boss Rush:** every fight saves as it starts, and a win
  saves the next round; **Continue** on the title screen starts the saved
  fight over from its beginning. Beating the last round clears the save.
  Round Select and the tutorial don't save. (A Save button in the pause
  menu was tried first and replaced: auto-save is less confusing and
  survives closing the window.)
- Play-test reports now say how the fight was started (Boss Rush, continued
  from a save, or Round Select). The CSV is unchanged.

## Tutorial pass, pause menu

- **Esc pauses the fight** instead of quitting: Resume, Restart fight or
  Quit to title. Esc or K again resumes.
- **Tutorial brought up to date:** it now covers the camera, why Attack can
  be greyed out, the +30 AP per turn, the combo counter and cost preview,
  losing all AP on a missed timing or early Parry (it still said "half"),
  rings for multi-hit attacks and one Defend covering them, bosses needing
  three hits to interrupt, allies stacking and spreading, Concentrate on the
  meter, Bash's weaker repeats, max AP segments and the avoidable-hit
  warning. A reminder that **timed hits are optional**: skipping one is a
  normal hit, a wrong press ends the combo.
- **New lesson 10, Special skills:** UNAVOIDABLE skills (spread, stack,
  stand alone), lingering fire and spikes, growing circles, healing
  enemies, and the orange follow-up sphere. Free practice is now lesson 11.

## Concentrate on the AP meter, no prompt for unavoidable hits

- **Concentrate shows on the AP meter:** chevrons racing along the fill, a
  pulsing violet frame, and an "x2 AP" countdown above the bar.
- **Unavoidable hits don't prompt any more:** no timing ring and no
  Parry/Defend line (there was nothing to press). Everyone about to be hit
  gets a red mark, and the hit lands after a short beat (0.45 s).

## Balance pass 2 (from the second full play-test)

Results before this pass: every round won first try; party HP left was
Round 5 58%, 6 100%, 7 81%, 8 89%, 9 49% (one KO), 10 87%. The bosses' own
attacks rarely landed: the Golem's 7 turns dealt 0 damage (Rock Stomp missed
4 times out of 4) and the Living Armor's Combo missed 8 times out of 8, since
the party could easily stay out of their short melee range.
- **Stone Golem:** Rock Stomp reaches 4.5 m (was 2.6) and deals 32 (was 26),
  Heavy Attack 5 m (was 4.2), Crush 11 m long (was 8), walks faster (3.5,
  was 2.5).
- **Living Armor:** Combo reaches 4.5 m (was 3), walks faster (4, was 3).
- **Dragon Hatchling:** 960 HP (was 1080). Its fight ran 7.5 minutes;
  Burning Spike and Breath now hit harder anyway, since unavoidable skills
  can't be Defended any more (they were Defended 12 times that fight).
- **Enemy AI:** a skill that can't reach anyone is picked 4x less often
  (x0.05, was x0.2), so enemies stop wasting turns on melee nobody's in.

## Unavoidable means no Parry or Defend

- Unavoidable skills (Breath, Burning Spike, Dark Bolt, Curse, Fireball,
  Rock Spikes, Power Shot) can't be Parried, Defended or Riposted: they just
  deal their normal damage, and the strike prompt says so. Fireball no
  longer has its "Parry only if alone" rule.

## Shadowflare is dodgeable again

- **Shadowflare only hits those inside its circle** (full damage), like
  before the unavoidable pass. Rush in and deal 10% of the Living Armor's HP
  to stop it growing, then get out before it explodes; left alone it grows
  to 11 m and covers most of the arena. Being caught counts as an avoidable
  hit (max AP).

## Combo counter

- While a combo plays, a **combo counter** on the right of the screen shows
  the hit count (gold while every hit is Perfect), the running damage total,
  the number of Perfects, and each hit's damage popping in (gold for a
  Perfect). The final total stays up for a moment after the combo.

## Missed timings cost all AP

- Pressing J at the wrong moment in a combo, or parrying too early, now
  drops the party's AP to 0 (on top of max AP going back to 100). Before, a
  missed combo timing kept your AP and an early Parry halved it.

## Tracking, Power Shot, Ranged Attack

- **Unavoidable skills track properly:** Power Shot and Breath keep aiming
  exactly at their target until they fire, and unavoidable circles and lines
  (Fireball, Rock Spikes, Burning Spike, Dark Bolt, Curse) keep following
  their party member after the reveal, so what you see is what hits.
- **Power Shot** casts 40% slower (3.0 s in the casting zone, 1.3 s from
  reveal to strike) so there's time to get behind a rock, and deals 58
  instead of 46.
- **Kobold's Ranged Attack** reaches 12 m (was 6.5): the safe spot is right
  next to the Kobold. Allies now step into a ring's safe middle when it's
  closer than its outer edge.
- **Allies no longer run from a Healing Ritual** while it's still hidden
  (they treated its grey circle as an attack); they close in to interrupt it
  from the moment the Shaman starts casting.

## Multi-hit rings

- Multi-hit strikes show **one ring per hit still to come**, each closing in
  to land on its own beat, so the rhythm of a Combo is readable up front.
- **One Defend now guards the whole chain** (one 10 AP payment). Before,
  the Defend wore off after the first hit and you had to press Q again
  within half a second, paying again.
- Checked: timing (1.0 s, then 0.55 s per hit), damage per hit, Parry on a
  later hit stopping the rest, launch only on the last hit, max AP lost once
  per chain, and a target going down mid-chain.

## Unavoidable mechanics, max AP for avoidable hits, strike camera

- **Mechanic skills can't be dodged, only answered** (revealed with
  UNAVOIDABLE): Breath always hits its target (stack up), Burning Spike and
  Dark Bolt hit everyone (spread out), Curse hits everyone unless a rock
  blocks the line, Fireball and Rock Spikes always hit the marked one,
  Power Shot always hits its target unless a rock is in the way, and
  Shadowflare hits the whole party for damage scaled by how big it grew.
- **Avoidable hits cost max AP:** a dodgeable strike, or a mechanic answered
  wrong, that lands without a Parry or Defend costs one 100-AP segment of
  bonus max AP (once per strike). The segment at risk pulses red on the
  meter while anyone stands where it would happen. Fire and spikes don't
  count. Reports get an "Avoidable hits" column.
- **Bosses resist interrupts:** three Attack-type hits (or one breaking move)
  to stop a boss's Smash. The Golem was being locked down by single hits.
- **Camera:** when a strike catches someone off screen, the camera eases out
  until everyone hit is in view, then back.

## Bash and ally pushing

- **Bash has diminishing returns:** each Bash in a row still adds a hit, but
  every hit is 25% weaker per earlier Bash. Six Bashes deal 7.1x attack
  instead of 16.8x, while still giving 21 timed hits for Perfects and max AP.
- **Allies no longer shove the character you're steering** when they bump
  into you (they step aside instead).

## AP meter

- The plain AP bar is now a **segmented meter**: one segment per 100 AP,
  each tier in its own colour (blue, teal, gold, orange, rainbow), with dim
  slots showing how far max AP can still grow.
- **Feedback:** a flash and "+5" when max AP grows; the extra segments
  shatter with a red flash when a missed timing resets it; a dark "ghost"
  shows what the combo you're building will spend; the turn-start +30
  lights up as it fills; the fill flows faster as recharge speeds up.
- **Tier effects:** a passing shine from 200 max AP, a pulsing glow from
  300, embers from 400, and a cycling rainbow with a bigger gold number at
  the top.

## Balance pass 1 (from the first full play-test)

All ten rounds were cleared on the first try. Solo bosses were the weak
spot: they got 4-5 turns to the party's 20-24 and dealt 13-26 damage in
total (Rounds 6, 7, 10).
- **Bosses act about twice as often:** speed 20 (was 9-10), but half speed
  while casting (new `cast_zone_speed`), so reveals stay as readable as
  before. +20% HP: Stone Golem 960, Living Armor 900, Dragon 1080.
- **Breath tracks its target exactly** for the whole cast (new
  `tracks_target`): turning away at the last second no longer dodges it.
- **AP recharge boost capped at 2x** (`ap_regen_max_multiplier`), so max AP
  up to 500 means longer combos, not 5x recharge.

## Play-test feedback round

- **Attack greyed out** for the Mage (and anyone) when no attack that can
  reach an enemy is affordable. Meteor Strike reaches anyone, so Attack used
  to stay lit even at low AP.
- **Shout, then Sword Spin 2 s later:** the pushed are marked with orange
  spheres and always hit; anyone else has time to run into Sword Spin's
  safe middle. (Was: Sword Spin struck at once.)
- **Max AP limit** is 100 per party member plus 100 (200 solo, 500 with
  four). (Was: 200.)
- **+30 AP** at the start of each party turn, on top of what's there.
  (Was: topped up to 30.)
- **Dark Bolt** always hits everyone, for 18; spreading out avoids the
  double damage. (Was: 26, and stepping out of your circle dodged it.)
- **Shadowflare** casts 40% slower and can grow to 11 m. (Was: 9 m.)
- **Defeated enemies** sink away after 2 seconds, and knocked-out bodies no
  longer block anyone.
- **Breath** casts 40% slower (about 4 s through the casting zone instead
  of 2.4, 1.8 s from reveal to strike instead of 1.1), so the party has
  time to stack up.
- **Burning Spike** leaves each circle burning where it landed for 3 Dragon
  turns (8 HP/s), so where you drop them matters.

## Smarter allies, play-test reports

- **Allies understand the enemy mechanics:** they stack on the target of a
  shared-damage skill (Breath) instead of running from it, spread a full
  circle apart for overlap-punishing circles (Dark Bolt, Burning Spike),
  stop trying to outrun circles that follow them while hidden (they used to
  walk off sideways), close in on a Shaman's Healing Ritual so your hits can
  interrupt it, and focus a growing Shadowflare's caster.
- **Play-test reports:** every fight saves a report (Markdown) and a line in
  `playtests.csv` in the game's user data folder. O on the end screen opens
  the folder. Used for the coming balance pass.

## Full kits for the rest of the roster

- **Goblin Fighter:** Attack is 2 hits (13 each). Defend no longer blocks
  everything: 40% of a hit gets through (piercing and breaking moves still
  ignore it).
- **Bandit Arcanist:** Wind Slash stops at the first one it hits. New
  **Fireball**: a circle on its target (red sphere over their head) that
  hits everyone inside, and can only be Parried if the target is alone.
- **Ogre Warrior:** Attack is 2 hits (18 each). **Shield Bash** snaps to face
  its target when revealed, then holds that aim (step out of the line), and
  stops at the first one hit. New **Shout** pushes everyone near it out,
  then **Sword Spin** comes at once and hits everyone pushed. Sword Spin is
  no longer used on its own.
- **Stone Golem:** new **Rock Spikes**: a circle on its target, then 4 spikes
  that hurt anyone walking into them (16) for 2 Golem turns.
- Kobold Archer was already complete.
- Fire trails (and spikes) now stay behind even when the skill misses.

## Enemy AI pass

- **Full kits** for the three enemies that had a single skill:
  - Dragon Hatchling: Breath (shared damage), Fire Wave (leaves a fire
    trail for 3 turns), Burning Spike (circles on everyone; overlaps drop to
    1 HP).
  - Living Armor: Combo (3 hits, last one launches), Dark Bolt (circles on
    everyone; overlaps take double), Shadowflare (grows unless contained by
    damage).
  - Orc Shaman: Attack, Healing Ritual (heals allies; 3 close hits interrupt
    it), Curse (lines to everyone; overlaps take double, unblockable).
- **Telegraphs:** red spheres over heads mean spread out; inward arrows mean
  stack up.
- **Smarter skill choice** for every enemy: skips skills that can't reach
  anyone, uses spread punishers when the party is bunched, heals only when
  allies are hurt, raises Defense/Counter when someone is close, and avoids
  repeating itself.

## Strikes follow the timeline, shorter casting zone

- Enemies no longer strike early when someone stands in their revealed
  area: every strike lands exactly when the enemy's icon reaches the end of
  the bar. (With tracking, the old "touch it and it strikes" rule made
  enemies act ahead of the timeline.)
- The orange casting zone is 40% shorter: it starts at 73 (was 55), and
  skills are revealed at 88 (was 80). Casts last about 1.8–2.7 s.

## Combo target selection

- When more than one enemy is in reach, **Attack asks which one to hit**:
  W / S cycles (nearest first, marked with a gold ring), J confirms, K goes
  back. With a single choice it skips straight to the combo bar.
- The combo bar shows "Target: <enemy>" above it.

## Readable enemy casts

- The **casting zone** (orange) now starts at 55 instead of 75, and the
  **timeline runs 40% slower** (`time_scale` 3.0 -> 1.8), so a cast lasts
  about 3–4.5 s instead of ~1.3 s.
- An enemy's area **appears in grey the moment it starts casting**: you see
  where it will land, not what it is. Its color and name are revealed at 80
  (was 90).
- While casting, an enemy **locks onto** the nearest party member and tracks
  them at full turning speed, slowing down only in the last second, so
  running behind it no longer dodges everything.

## Menu order and Enter key

- The command menu is now Attack / Abilities / Wait / Items.
- **Enter** (and keypad Enter) works everywhere J does: menus, the combo bar
  and timed hits. **Backspace** works everywhere K does (back, remove the
  last move).

## Fix: Round Select fits the window

- Round Select shows as many rounds as fit and scrolls (W / S or the mouse
  wheel), with arrows when more are above or below. The Controls page
  shrinks its rows on short windows.
- Going back from a scrolled Round Select no longer leaves the main menu
  scrolled (it was hiding Boss Rush and Tutorial).

## Reaction reminders per class

- The command menu only shows the reaction keys the current class can use:
  Knight both, Mage "Parry: E", Cleric "Defend: Q", Archer neither.

## Fix: title screen error

- Choosing an option on the title screen raised a script error right after
  switching scenes (the menu marked the key press as handled after it had
  already left the scene). In the editor this paused the game, which looked
  like a crash. Fixed for Tutorial, Boss Rush and Round Select.

## Enemy balance pass

- Every roster enemy has **2.5x HP** and deals **1.3x damage** (rounded),
  including the Counter stance punish (25 -> 33). The Training Golem is
  unchanged. Example: Stone Golem 320 -> 800 HP, Crush 40 -> 52.

## Camera controls and control handback

- **Camera:** Z / C or right-drag rotates around the action (drag up and
  down to tilt), the mouse wheel zooms, V resets. WASD now moves relative
  to the camera, so W always heads away from the screen.
- **Control handback:** when an ally's turn ends, control returns to the
  party member you were steering before it, instead of staying on the ally.
- **Turn pans:** when anyone's turn comes up (ally or enemy), the camera
  glides over to them first and the turn begins once it arrives; afterwards
  it glides back to whoever you're steering. Tab switches glide too.

## Title screen and tutorial

- The game opens on a **title screen**: Boss Rush, Tutorial, Round Select,
  Controls, Quit. Esc goes back to it from a fight.
- A **guided tutorial** (from a friend's playtest feedback): one continuous
  fight against a Training Golem, 10 lessons covering every mechanic, the
  Knight first and the other classes joining along the way. Notes pause the
  fight, goals wait for you to do the thing, and nobody can fall.
- Battle additions for it: fighters can be held on the timeline, enemies can
  be made to prepare a specific skill, party members can join mid-fight, and
  the battle counts what the player does.

## Classes

- **Knight, Archer, Mage and Cleric** each have their own HP, AP, attacks and
  skills (Thiago's class sheet). All numbers are in `scripts/battle/moves.gd`.
- A class's AP is the length of its combo bar and the most it can spend in
  a turn; AP still comes from the shared party pool.
- **Abilities** menu: pick a skill, choose a target if it needs one (an
  ally, an enemy, or a spot for Jump), and the turn ends.
- New attack mechanics: area hits (circle on the target, line with falloff,
  circle on self, all enemies), per-move reach, knockback, stun, Bash's
  growing hits with random timing, delayed last hits, barriers.
- New effects: Brace, Taunt, True Sight, Agility, Haste, Arcane Barrier,
  Concentrate, Riposte, shields and barriers. Durations count the caster's
  turns.
- Block and Parry now depend on the class (the Archer can do neither).
- Targeting prefers enemies in normal reach; long-range moves cover the rest.

## Boss rush and arenas

- The battle scene now loads a **round** from `data/boss_rush.tres`: arena,
  party lineup and enemies. 11 rounds following Thiago's mockup; **N / P**
  change round, and after a win N goes to the next one.
- **Six arenas** (`scenes/arenas/`): square, circle with 3 rocks, long
  rectangle, circle around a pit, rectangle with 4 rocks, and a large arena.
  Rounds 6-9 use the large arena until they get their own.
  Layouts were then tidied: rocks evenly spaced (Round 2's three rocks
  120° apart; Round 5's an equal distance from both walls), start spots
  centered, and Round 1 and the large arena made truly square.
- **Rocks** block movement and line of sight: enemy areas don't hit through
  them, and party members can't attack through them. The **pit** blocks
  movement only. Enemies and allies steer around both.
- Every fighter is its own scene (`scenes/characters/`). **Fighter is now the
  Knight**, and the **Cleric** joins (placeholder stats, no healing yet).
- All 8 roster enemies exist with the skills that current building blocks
  allow; the rest are listed in `enemy-roster.md`. Ranged enemies keep their
  distance (`preferred_gap`).
- HP panels fit four rows and longer names.

## Enemy template and Stone Golem

- **Enemy skills are now data:** each enemy has a Skills list in the
  Inspector. A skill sets its name, triangle kind, weight, area, damage,
  wind-up, and whether it can be parried or blocked.
- **New area shapes:** **line** (a rectangle in front of the enemy) and
  **donut** (safe close up and far away). Half-circles are 180° cones.
- **Golem is now the Stone Golem:** Heavy Attack (Smash cone), Crush (Smash
  line, 8 m) and Rock Stomp (Attack circle). Rock Spikes waits for hazards.
  It dropped the old Attack shape cycle and the Defense/Counter stances.
- The strike prompt says when a skill can't be parried or blocked.
- HP panels make room for longer names.

## Positioning test and Golem update

- **New turn flow (test):** positioning now happens *between* turns. While
  the timeline runs you steer one party member in real time and switch with
  Tab; enemies and AI allies move in real time too. When a party member's
  turn comes up they're locked in place and the menu opens automatically.
- **Wait command:** ends the turn without spending AP; the fighter's bar
  restarts a third of the way along. Space no longer ends a turn.
- Moving is now free and **no longer earns AP**; the passive AP recharge was
  raised from 4 to 6 per second to compensate.
- **Battle speed 0.7:** battles run 30% slower (timeline, enemy and ally
  movement, AP recharge). The steered fighter, strike rings and combo timing
  keep full speed.
- **Ally AI** now stands near the edge of its attack range from the nearest
  enemy while staying out of danger.
- **Golem:** Attack range raised to 3.7 m, and its Attack cycles through
  three shapes: cone, short-range circle, and a long narrow cone at double
  reach. Defense and Counter stances now linger 3 seconds after its turn.
- The previous flow is saved in `backups/before-positioning-test.zip`.

## Max AP economy

- Parry and Perfect hits no longer refund AP. Instead they raise the party's
  **max AP** for the rest of the fight (+10 per Parry, +5 per Perfect, up to
  200). Missing either one resets max AP to 100.
- AP recharge scales with max AP (1.5x at 150, 2x at 200): a big bank refills
  fast, and one mistake costs it all.
- Skipping a timed hit costs 5 of the extra max AP; it never goes below 100.
- Tab swapping during a turn was removed (later brought back between turns).
  Party members who are ready at the same time now act back to back.

## Timed combo hits

- The combo playhead became a timeline: each move has its own animation
  duration, so the playhead speeds up and slows down per block.
- A **timing box** sits before each hit (Double Slash has two). J inside the
  box = Perfect (+50% damage); J outside it ends the chain; no press = a
  normal hit.
- A 1-second **READY** lead-in before the first move.
- Menus hide while a combo plays; the bar shrinks to a strip at the bottom.

## Command menu and combo bar (Legend of Legaia-style)

- **J opens a command menu**: Attack / Abilities / Items (the last two are
  placeholders), with Defend Q / Parry E reminders.
- **Attack opens a combo bar**: Slash 10 AP, Thrust 15 (pierces Defense),
  Double Slash 15 (two hits), Overhead Smash 30 (breaks Defense). Each
  character's bar has its own length (Fighter 60, Archer 50, Mage 45),
  paid from party AP.
- The combo plays out, then the turn ends.
- Replaced an earlier design (now parked in the notes): free attacking on an
  action timer, pausing to bait the enemy, and climbing AP costs per attack.
- Gold reach rings around each party member show their attack range.

## Party attacks (milestone 6)

- J / K attacked with Attack / Smash for AP; an action timer that hits
  extended; pausing in the enemy's area baited it into striking, and a Parry
  countered for bonus time. Later limited (baits per enemy per turn) and
  then replaced by the combo bar.
- The skill triangle applied to party attacks: Counter punishes, Defense
  blocks Attack but breaks to Smash, Attack interrupts a prepared Smash.
- Enemy HP, damage popups, and a Victory screen. AP top-up to 30 at the start
  of each party turn.

## Strikes and reactions (milestone 5)

- Enemy attacks became **strikes** played in real time (an early idea of
  slowing time down was dropped in favor of reading the animation; a
  slowdown may return as an item).
- A shrinking ring shows when the hit lands. **Parry (E)** on the gold ring:
  no damage, enemy staggered. Too early: full damage, delayed turn, half AP.
- **Defend (Q)**: costs AP; part of the damage is taken but comes back at
  the fighter's next turn if they aren't hit again.
- HP bars, knockouts, game over, and R to restart.

## Hidden intent and the skill triangle (milestone 4)

- The **casting zone** at the end of the timeline: enemies prepare a skill
  there, standing still and turning slowly.
- The **skill triangle** from Mabinogi: Attack, Smash, Defense, Counter,
  each with its own area shape on the floor.
- Intent is hidden ("???") and revealed late, so it can't be prepared for
  too easily. Defense/Counter stances last through the casting zone.
- Walking pushed the timeline forward (removed later with the positioning
  test).

## AP decisions

- Two AP models were compared: Valkyrie Profile 2 (walking earns AP, attacks
  spend it) and Breath of Fire: Dragon Quarter (per-character AP for moving
  and attacking). The VP2 approach won, with walking advancing the timeline
  so AP-farming had a cost.
- AP became one shared party pool that carries over between turns.

## Movement phase (milestone 3)

- WASD moved one fighter; the world only moved while you did
  (VP2-style). Enemies turned slowly toward the party, with a visible threat
  cone. AI allies followed and stepped out of danger. Tab swapped control
  to an ally for AP.

## Timeline (milestone 2)

- A Grandia-style turn-order bar: icons slide along at each fighter's speed,
  and reaching the end starts their turn.

## Arena (milestone 1)

- The project began: Godot 4.7, a floor, a camera, three party capsules
  (Fighter, Mage, Archer) and one enemy cube (Golem).
