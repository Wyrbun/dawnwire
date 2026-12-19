# Dawnwire — Project Instructions

Project-wide rules and technical invariants for **Dawnwire** (formerly *Prototype JRPG*), a Godot 4.7 GDScript JRPG.

Start every new session by reading `docs/HANDOFF.md` and the top of `docs/CHANGELOG.md` (newest first). For detailed design rules, consult `docs/battle-design.md` and `docs/prologue-design.md`.

---

## 1. Workflow & Git Hygiene

- **Never auto-commit git changes.** Do not run `git commit`, `git push`, open PRs, or publish GitHub Releases. Thiago handles all commits, pushes, PRs (via GitHub Desktop), and releases himself—provide clear commit/PR summaries or release text when asked or when wrapping up.
- **Keep everything inside the project directory.** Do not write project files outside the workspace, and ask before downloading any external files or tools.
- **Ask before assuming on design or story.** Clarify narrative, art, or design questions in chat instead of guessing.
- **Multi-AI roles:** Gemini handles feature implementation and bug fixes; Claude acts as a fresh-eyes code reviewer on `git diff` / PRs (logic bugs, edge cases, strict-typing warnings, regressions—skip cosmetic refactors).
  - **Claude fixes what it finds:** when Claude identifies an error, it fixes it directly (no need to hand it back to Gemini), then records what it fixed in `docs/HANDOFF.md` (or here in `AGENTS.md` for rule/invariant changes) and logs it in `docs/CHANGELOG.md`. Larger design or story changes still get asked about first.
- **Mandatory `docs/CHANGELOG.md` entry:** Add a dated entry (`(DD Mon)`, newest first at the top of `docs/CHANGELOG.md`) for **every** change.

---

## 2. Strict GDScript Typing (Warnings as Errors)

This project uses strict static GDScript typing with **warnings treated as errors**.

- Explicitly type local variables, function parameters, return types, and typed arrays (`Array[T]`) wherever needed.
- **Never use `:=` with `Variant`-typed expressions**, including `.get()`, `get_meta()`, untyped dictionary/array lookups, or untyped `for` loop variables. Always provide an explicit type annotation (e.g. `var is_pos_key: bool = key == "step" or key == "shrug"`, not `:=`).
- **Zero warnings:** no unused variables, unused parameters, or shadowed names (watch out for shadowing inherited node/object properties and methods such as `ready`, `visible` or `tr`).

---

## 3. Pronouns, Cast & Content Rules

### Canonical Pronouns (Strict)
- **Wyr (Knight):** **they/them** — always use *they/them*, even if Thiago slips and writes "he" or "him" (a slip from Portuguese).
- **Estar (Mage):** **she/her**.
- **Cleric:** **she/her**.
- **Archer:** **she/her**.
- **Assassin:** **he/him**.
- **Monk** (and **Tahba**): **he/him**.
- **Key NPCs:** **Albert** (he/him), **Merlowe** (she/her), **The Captain** (he/him).

### World, Dialogue & Visual Style
- The kingdom is **the Geldarian Kingdom** everywhere (never the old "Morath Empire").
- **No humans among NPCs:** Haidran's inhabitants are anthropomorphic animals (the main villain will be human).
- **In-world NPC lines:** Secondary NPC field dialogue must stay strictly in-world (no references to buttons, keys, or menus).
- **Originality:** No 1:1 copies of other games (inspired-by only).
- **Art style:** PS1-style low-poly furry characters, smooth (not stepped) animation, and muted, eye-friendly colours. Keep all characters in the same simple style (Wyr should not stand out). Eyes must never sit on a marking of their own colour, and brows must never match the eyes or the fur/marking behind them.

---

## 4. Key Technical Invariants (Do Not Break)

### Animation & Combat (`figure_anim.gd`, `actor.gd`, `field_walker.gd`, `combatant.gd`, `battle_arena.gd`, `npc.gd`)
- Keep `FigureAnim._hold_steady()` running after pose composition / smoothing so weapon grip and blade-angle invariants hold.
- Keep `FigureAnim.refresh_joints()` refreshing `joints`, `rest`, `rest_pos`, and `body_rest` together (used by both `attach()` and `Npc.restyle()`).
- Respect knockdown (`"knocked"`) and ragdoll (`"Limp"`) / `is_down` safety—never override active knockback or get-up physics with combat stances or target lock-on facing.
- Target lock-on strafing/backpedaling activates within attack reach and releases cleanly with `0.30 m` hysteresis.
- `BattleArena._open_combo_bar()` must clear `battle_menu.combo` and `_combo_locks` **before** calling `_refresh_next_costs()` (prevents out-of-bounds crashes when switching between characters with different attack counts, e.g. Estar's 4 vs Wyr's 3).

### Terrain, Battle Floor Overlays & Platform Arenas (`field_scene.gd`, `field_room.gd`, `field_fight_director.gd`, `arena.gd`)
- Walkable decorative ground overlays (dirt tracks, concrete pads, flagstones, sand trails, rail ties) must stay `top <= 0.028 m`, and stacked horizontal overlays/inlays must keep `>= 0.006 m` (`6 mm`) vertical separation between top faces so PS1 vertex snapping never causes z-fighting (verified across all rooms by `tests/_zfight_audit.gd`).
- Field battles must use `Arena.hide_floor = true` (persisted across `Arena._rebuild_floor()`) rather than toggling `floor_mesh.visible` once, so later `shape`/`size`/`lethal_rim` changes never resurrect a coplanar floor mesh at `Y = 0.0`.
- Battle floor indicators sit stacked cleanly at `Y = 0.052–0.096 m` with real depth testing intact:
  - Escape zones `0.052`, arena boundary `0.055`, cyan open ring `0.056`, enemy `AttackRange` cones `0.062–0.064`, cover/barrier `0.068–0.070`, party `_reach_ring` `0.072`, previews `0.076`, `PositionalRing` / ground `SpellFx` `0.082`, markers/skulls `0.084–0.088`, push arrows `0.092`, hit-victim rings `0.096`.
- Raised platform fights must filter joining enemies via `FieldScene.joins_fight()`, pass `floor_y` to `FieldRoom.battle_obstacles()`, validate escape drops via `FieldFightDirector.find_safe_platform_drop_in_space()` / `is_spot_inside_solid()`, and draw both crimson danger borders and door escape zones on lethal decks.

### Footsteps (`footsteps.gd`, `figure_anim.gd`)
- Keep procedural 3D footsteps tuned for audibility under BGM (`VOLUME_DB = -9`, `unit_size` `7.0–11.5`, `max_distance = 20.0`), preserving the heavy sub-thud bank for large/armored walkers (`size >= 1.35`, mapped in `_footstep_size()` / `_footstep_ground()`).

### Cutscenes, Poses, Camera & UI (`field_scene.gd`, `field_camera.gd`, `scene_paths.gd`, `actor.gd`, `cutscene_ui.gd`, `memory_panel.gd`)
- `FieldScene.walk_party_to()` fades briefly to black and places cleanly when too far (`> 7.0 m` / follower `> 9.5 m`) or on long detours (`> 1.85x`), refreshing `leader._heading` / trail with `hold_till_leader_moves = true`.
- Immediate post-battle cutscenes implement `holds_fade_on_enter()` on their room `Decor` so `FieldScene` holds `_fade` black while staging (`scene_begin()` skips `_gather_party()` when already black).
- `FieldWalker.place()` calls `ScenePaths.stop(self)` so leftover walk tweens can never drag placed characters away.
- Held cutscene poses (`Actor.cross_arms()`, `Actor.hands_on_hips()`, `Actor.think()`, `Actor.clear_pose()`) snapshot and restore pre-existing `anim.extra` entries so `hold_pole()`, `hold_arm()`, and carry holds are never wiped (`clear_pose()` is a safe no-op when inactive).
- `FieldCamera` uses a dedicated `_cam_fade` blink on far/fast cutscene cuts and far `scene_end()` exits, and blends smoothly back to the follow camera on nearby exits.
- Prefer speech balloons over bottom-bar dialogue for anchored in-frame speakers; unanchored voices (**Aurora**) and behind-camera speakers use the bottom bar. `MemoryPanel.slide_in()` clamps cards clear of `CutsceneUI.BAR_SHARE`.
- `CutsceneUI` inline markup supports `*highlight*`, `{em}`, `{shout}`, `{fear}`, `{c:name}` / `{c:#hex}` (with closing tags), and `{cut}`. `text` must always hold the plain stripped line (tests compare against it), and unknown `{...}` tags stay as literal text.
- Sample voices in `Voice.SAMPLE_VOICES` (e.g. `audio/sfx/voice_atropos.wav`) must import as 16-bit PCM (`compress/mode=0` in their `.import`): `Voice._sample_blip()` can't reshape QOA or ADPCM, so `{shout}` and `{fear}` would play the plain sample (checked by `tests/_dialogue_fx.gd`).
- `FieldScene._set_frozen(true)` freezes the room's enemies (`FieldEnemy.set_scene_frozen()`: they stop, drop any alert and hide their cones) only while `in_scene` (cutscenes, talks, Save Terminal menus). The Tool Ring and the Winch-Hook's zips and rushes freeze just the party, so they never end a chase (checked by `tests/_enemy_scene_freeze.gd`).

### Inns & Saving (`inn_rest_scene.gd`)
- Every Inn is free and acts as a Save Station: register the innkeeper via `InnRestScene.register_inn(node)` (`FieldMenu` and `FieldMinimap` check `InnRestScene.is_save_station()`) and call `await f.try_play_camp_talk()` after the rest fade.

### Chasm Edges & Winch-Hook (`forest_decor.gd`, `field_tools.gd`)
- Curbs along pits must use `ForestDecor._pit_curb()` (`StaticBody3D` in the `pit_curb` group) so the Winch-Hook's line-of-sight ray ignores them—never use `_solid_box()`.
- Always guard `is_instance_valid(node)` after Winch-Hook latch/pull/zip `await`s.

---

## 5. Verification Before Finishing (Mandatory)

Always run the headless import **and** relevant headless tests after your final edit so parse errors, strict-typing errors, and regressions are caught before handoff:

1. **Windows quick runner (`tools/run_tests.ps1`, runs `--headless --import` first and skips recorders):**
   ```powershell
   powershell -ExecutionPolicy Bypass -File .\tools\run_tests.ps1 -Tests _<test_name>
   powershell -ExecutionPolicy Bypass -File .\tools\run_tests.ps1 -Suite prologue
   powershell -ExecutionPolicy Bypass -File .\tools\run_tests.ps1 -Suite all -RetryFlaky
   ```

2. **Direct Godot commands (any OS):**
   ```powershell
   godot --path . --headless --import
   godot --path . --headless --audio-driver Dummy --fixed-fps 60 -s tests/_<test_name>.gd
   ```
   - Each test prints `FAILS: n` (except `tests/_tut.gd`, which prints `Tutorial complete!`).
   - Run `tests/_prologue_run.gd` after any Prologue change, and `tests/_chapters.gd` after chapter/checkpoint changes.
   - Files named `_shot*`, `_gif*`, `_cam.gd`, and `*sim` are recorders/simulators, not tests (`_camspeed`, `_camp`, and `_camp_talks` **are** tests).
   - **Known flaky tests under CPU load** (pass on rerun): `_aidodge`, `_mage_moves`, `_monk_moves` (the roundhouse kick checks), `_cutscene_limbs`, `_ragdoll_getup`, `_knockdown` (rare ragdoll landing distance), `_steer` (real-clock hold timing).
   - **Pre-existing failures:** none (all 6 older failures were resolved on 18 Dec).

---

## 6. Processing `.devnotes/` (In-Game F1 Bug Notes)

In debug builds, pressing **F1** in-game opens `DevNoteOverlay` (`scripts/dev/dev_note_overlay.gd`, autoload `DevNotes`), which captures a downscaled (`<= 960 px`) screenshot with optional red annotations (Box, Arrow, Freehand) and saves matching `<timestamp>.png` + `<timestamp>.json` files into `.devnotes/` (gitignored).

When Thiago asks to **"process devnotes"**:
1. List all `.json` files directly in `.devnotes/` where `"processed": false` (oldest first).
2. For each unprocessed note, read its `.json` metadata (`note`, `field` room/position/camera, `battle` state, `scene_path`) **and** inspect its matching `.png` screenshot—paying close attention to any red boxes, arrows, or freehand marks drawn on the image.
3. Implement the fix (asking Thiago first only if a note raises a larger design or story question).
4. Run `.\tools\run_tests.ps1` (`godot --path . --headless --import` + relevant headless tests) and add a dated entry in `docs/CHANGELOG.md`.
5. Update that note's `.json` file with a brief `"fix_summary": "..."` field and set `"processed": true`, then move both `<timestamp>.json` and `<timestamp>.png` into `.devnotes/processed/`.

