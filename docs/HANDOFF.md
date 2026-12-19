# Handoff notes

Where the project stands, for picking it up in a new chat or handing a diff
between collaborators. Read this first, then the top of `CHANGELOG.md`
(newest first), `battle-design.md` and `prologue-design.md`.
Last updated: 18 Dec 2026.

## Status: Claude's fifth check (18 Dec)

Claude checked everything Gemini changed on 18 Dec after the fourth check:
the commits `ea1503d`, `c057431` and `51dfe0a`, plus the work not yet
committed (Tahba's duel and the Overlook, the Skyway escape zones,
`Arena.hide_floor` and `safe_spans`, the z-fight audit, Atropos's voice
and the title backdrop). Clean import, and no new warnings on the changed
lines once the `tr` fix below is in. With Claude's fixes, all 160 tests
pass; the six older failures are fixed too.

**Fixed by Claude:**
- **The Tool Ring ended chases.** `FieldScene._set_frozen()` froze every
  enemy with `set_scene_frozen()`, which also drops a chase and its
  suspicion, and the Tool Ring and the Winch-Hook's zips and rushes call
  `_set_frozen()` as well: opening the ring mid-chase made the enemy
  unaware and gave it 1 s of calm. Enemies now freeze only while
  `in_scene` (cutscenes, talks, Save Terminal menus). New test:
  `tests/_enemy_scene_freeze.gd`.
- **Atropos's `{shout}` and `{fear}` lines played the plain sample.**
  `voice_atropos.wav` imported as QOA (`compress/mode=2`), which
  `Voice._sample_blip()` can't reshape. It now imports as 16-bit PCM
  (`compress/mode=0`); `tests/_dialogue_fx.gd` checks the import and both
  shaped copies.
- **`dev_note_overlay.gd` shadowed `Object.tr()`:** the `tr` local in
  `bake_annotations()` and parameter in `_raster_rect_outline()` are now
  `top_r`.

**Notes:**
- `_monk_moves` fails its roundhouse kick checks now and then under CPU
  load, and did before these changes too (3 of 15 runs on the
  fourth-check copy, 5 of 15 on today's). It's now on the known flaky
  list here, in `AGENTS.md`, in `tools/run_tests.ps1` and in the
  `verify-dawnwire` skill.
- `AGENTS.md` now also records the enemy freeze scope and the PCM rule
  for sample voices.

**Workflow from now on (Thiago, 18 Dec):** Claude fixes errors it finds
itself instead of only listing them, and records each fix here (or in
`AGENTS.md` for rule changes) plus a dated `CHANGELOG.md` entry.

## The project

- **Dawnwire** (formerly *Prototype JRPG*): a Godot 4.7 JRPG built in
  GDScript. Real-time-with-pause combat with timed hits, Parry / Defend,
  combos, Arts, Equipment, and per-character Skill Paths. PS1 look (vertex
  snapping, retro screen filter), furry art style.
- **Boss Rush:** 13 rounds plus a Special Match, a tutorial, and Round
  Select.
- **The Prologue (v1.1.0):** plays start to end—opening cutscene, bus
  arrival, Outskirts camp, Coal Mines (Floors 1 & 2, marble puzzle,
  treasure hunters), Abandoned Subterranean Compound (all 7 stages +
  Haywire Automaton boss + Aurora awakening), reunion, camp at night, and
  the morning Captain debriefing with live 3D memory panels (`Debriefing`,
  `MemoryPanel`, `DebriefPanels`). `tests/_prologue_run.gd` plays the whole
  Prologue start to end; run it after any Prologue change.
  - Versions follow MAJOR.MINOR.PATCH (see `RELEASES.md`). Before 1.1.0,
    1.0.1 was the Boss Rush release (no Prologue).
  - The Morath Empire is now **the Geldarian Kingdom** everywhere.
- **1.2.0 (15 Dec):** the Act 1 preview and the Combat Sandbox for
  play-testers (Options > Debug, then New Game > Jump to a chapter
  (testing) > [DEBUG] Combat Sandbox Room).
- **Act 1 (in progress; a preview shipped in 1.2.0):**
  - **Geldast:** Castle Town, Throne Room audience (Academy voice rig,
    Wyr named Aurora's Keeper, Albert's **Journal**, pouch voucher), Royal
    Guard Base, Barracks, and shops.
  - **Southern Fields:** South Gate Causeway, Geldast Beach (optional),
    Hidden Cave (optional), Sunken Relay, and Hallingbough Field
    (Crossroads, rockslide blocking Alidurai Road south).
  - **Hallingbough & Bandit Camp / Bunker:** Hallingbough Village (Elder
    Rowan, Oona's Hearth & Grain Inn), Hollow Stockade, 5-floor Bandit
    Bunker (Estar's solo PoV stealth escape on F5–F3, Wyr & Estar reunion
    on F2, F2 Mess Hall logic blocker, F1 Architect save terminal), **2v3
    Bandit Chief Varnak** boss fight (Varnak + Lieutenant + Cutthroat),
    post-boss patrol cleanup across bunker & yard, and scholar rescue.
  - **Inn Recap & Fast Travel:** mandatory free stay at Oona's Inn (Wyr
    writing in Albert's notebook, seated recap on stool/bed with 3
    `EstarRecapPanels`), morning briefing with Elder Rowan (northern forest
    / border ruin objective), and the salvaged tracked **Frontier Crawler**
    fast-travel system (`TransportService`) connecting unlocked towns.
  - **Eremerth Stone Forest (10 rooms):** a Winch-Hook dungeon in a
    collapsed city: Outer Concrete Jungle, Collapsed Courtyard, Sunken
    Mainline, Old Parking Lot, Abandoned Workshop (the Winch-Hook),
    Counterweight Shaft, Sub-Cellar Cistern, Overgrown Balconies, Skyway
    Girder Crossing (lethal edges) and High Overlook Plaza (Tahba's
    rooftop ring-out duel); three Overlook Relays.
  - **Free Inns and Camp Talks:** every Inn is free and a Save Station;
    after a rest (or from a Save Terminal's Save / Talk / Leave menu) the
    next queued talk plays (`CampTalks`); Aurora's short field remarks.
  - **Exploring and battles:** the orbiting Tool Ring (hold Switch Tool),
    and fights on raised decks use a deck-sized arena (`battle_platform`,
    jump down to escape; lethal decks have a red border).
  - **Dialogue effects:** inline markup in `CutsceneUI` (see the key
    invariants).
- Play-testers: Thiago, and Coryn (19 Nov: requests and a crash report
  that led to the 1.0.1 fixes).
- Thiago's PC: project at `C:\Users\thiag\Documents\prototype-jrpg`;
  builds go to `D:\Prototype JRPG Playable Builds`; play-test reports are
  written to `%APPDATA%\Godot\app_userdata\Dawnwire\playtests` after
  every fight.
- Repo: <https://github.com/Wyrbun/dawnwire>. Since 1.2.0, release files
  are named `Dawnwire-<version>-windows.zip` and
  `Dawnwire-<version>-linux.tar.gz`. Pack the Linux archive on Linux, so
  `Dawnwire.x86_64` keeps its executable bit.

## Working preferences & multi-AI workflow (Thiago)

- **Multi-AI roles:** Gemini handles feature implementation and bug fixes;
  Claude acts as a fresh-eyes code reviewer on `git diff` / PRs (focusing
  on logic bugs, edge cases, strict-typing warnings, and regressions—skip
  cosmetic refactors).
- **Strict GDScript typing:** strict static typing with **warnings treated
  as errors**. Always explicitly type locals, parameters, returns, and
  typed arrays where needed; never rely on inferred `Variant` from `.get()`,
  `get_meta()`, or untyped dictionary/array lookups. No unused variables,
  unused parameters, or shadowed names.
- Thiago commits, pushes, and opens PRs via GitHub Desktop and publishes
  GitHub Releases himself. Provide commit/PR summaries & descriptions and
  release text.
- Ask design and story questions in chat; don't assume.
- Keep all files inside the project folder. Ask before downloading
  anything (a Godot 4.7.2 in Claude's own workspace, for the tests, is OK).
- **Pronouns:** Knight (**Wyr**) they/them (always "they", even if Thiago
  says "he" or "him": it's a slip from Portuguese), Archer she, Mage
  (**Estar**) she, Assassin he, Cleric she, Monk he.
- No 1:1 copies of other games (Nintendo etc.): inspired-by only.
- No humans among NPCs: Haidran's people are animals (the main villain
  will be a human).
- Secondary NPC lines on the field stay in-world (no talk of buttons or
  menus).
- **Look:** PS1-style low poly, furry characters, smooth (not stepped)
  animation, muted colours that are easy on the eyes. Keep everyone in the
  same simple style (Wyr shouldn't stand out). Eyes must never sit on a
  marking of their own colour; brows never match the eyes or what's
  behind them.
- Every change gets a `CHANGELOG.md` entry, and tests where it can be
  tested.

## Key technical invariants (do not break)

- **Animation & combat (`figure_anim.gd`, `actor.gd`, `field_walker.gd`,
  `combatant.gd`, `battle_arena.gd`):**
  - Keep `FigureAnim._hold_steady()` running after pose composition /
    smoothing so weapon grip and blade-angle invariants hold.
  - Respect knockdown (`"knocked"`) and ragdoll (`"Limp"`) / `is_down`
    safety—never override active knockback/get-up physics with combat
    stances or target lock-on facing.
  - Target lock-on strafing/backpedaling activates within attack reach and
    releases cleanly with `0.30 m` hysteresis.
  - `BattleArena._open_combo_bar()` must clear `battle_menu.combo` and
    `_combo_locks` *before* `_refresh_next_costs()` (prevents out-of-bounds
    crashes when switching between characters with different attack counts,
    e.g. Estar's 4 vs Wyr's 3).
- **Terrain & battle floor overlays:**
  - Walkable decorative ground overlays (dirt tracks, concrete pads,
    flagstones, sand trails, rail ties) must stay `top <= 0.028 m`.
  - Battle floor indicators sit stacked cleanly at `Y = 0.052–0.096 m`
    (escape zones `0.052`, arena boundary `0.055`, cyan open ring `0.056`,
    enemy `AttackRange` cones `0.062–0.064`, cover/barrier `0.068–0.070`,
    party `_reach_ring` `0.072`, previews `0.076`, `PositionalRing` /
    ground `SpellFx` `0.082`, markers/skulls `0.084–0.088`, push arrows
    `0.092`, hit-victim rings `0.096`) with real depth testing intact.
- **Footsteps (`footsteps.gd`, `figure_anim.gd`):**
  - Procedural 3D footsteps tuned for audibility under BGM (`VOLUME_DB =
    -9`, `unit_size` 7.0–11.5, `max_distance = 20.0`), with a dedicated
    heavy sub-thud bank for large/armored walkers (`size >= 1.35`, mapped
    in `_footstep_size()` / `_footstep_ground()`).
- **Cutscenes, camera & UI (`field_scene.gd`, `field_camera.gd`,
  `scene_paths.gd`, `cutscene_ui.gd`, `memory_panel.gd`):**
  - `FieldScene.walk_party_to()` fades briefly to black and places the
    party cleanly when too far (`> 7.0 m` / follower `> 9.5 m`) or forced
    into a long detour (`> 1.85x`), and refreshes `leader._heading` / trail
    with `hold_till_leader_moves = true` on completion.
  - Immediate post-battle cutscenes implement `holds_fade_on_enter()` on
    their room `Decor` so `FieldScene` holds `_fade` black while staging
    the scene (`scene_begin()` skips `_gather_party()` when already black).
  - `FieldWalker.place()` calls `ScenePaths.stop(self)` so leftover walk
    tweens can never drag placed characters away.
  - `FieldCamera` uses a dedicated `_cam_fade` blink on far/fast cutscene
    cuts and far cutscene exits (`scene_end()`), and smoothly blends back
    to the follow camera on nearby exits.
  - Prefer speech balloons over bottom-bar dialogue for anchored in-frame
    speakers; unanchored voices (**Aurora**) and behind-camera speakers use
    the bottom bar. `MemoryPanel.slide_in()` clamps cards strictly clear of
    `CutsceneUI.BAR_SHARE` top/bottom bars.
  - `CutsceneUI` lines can carry `*highlight*`, `{em}`, `{shout}`,
    `{fear}`, `{c:name}` or `{c:#hex}` (with closing tags) and `{cut}`.
    `text` always holds the plain line (tests compare it); an unknown
    `{...}` stays as text.
- **Inns & saving:** every Inn is a Save Station: register the innkeeper
  with `InnRestScene.register_inn(node)` (`FieldMenu` and `FieldMinimap`
  use `InnRestScene.is_save_station()`). Inns are free and call
  `await f.try_play_camp_talk()` after the rest's fade.
- **Chasm edges:** curbs along pits use `ForestDecor._pit_curb()` (a
  `StaticBody3D` in the `pit_curb` group), which the Winch-Hook's
  line-of-sight ray ignores; don't use `_solid_box()` for them.

## Tests

- `tools/run_tests.ps1` (Windows) auto-resolves Godot (`godot` on `PATH`
  or `D:\Godot\Godot_v4.7.2-stable_win64_console.exe`), runs `--headless
  --import`, skips recorders, and supports `-Tests`, `-Match`, `-Suite
  prologue|all`, and `-RetryFlaky`. Project skills live in
  `.agents/skills/` (`verify-dawnwire`, `review-diff`).
- `tests/_*.gd`, run headless one by one:
  `godot --path . --headless --audio-driver Dummy --fixed-fps 60 -s tests/_x.gd`.
  Each prints `FAILS: n` (the tutorial run, `_tut.gd`, prints "Tutorial
  complete!" instead). Run `godot --import` first after adding new classes
  or audio files.
- Files named `_shot*`, `_gif*`, `_cam.gd` and `*sim` are recorders, not
  tests (`_camspeed`, `_camp` and `_camp_talks` are tests). `_shot*` need
  a window (in Claude's workspace: `xvfb-run`, which falls back to
  OpenGL).
- Known flaky: `_aidodge`, `_mage_moves`, `_monk_moves` (the roundhouse
  kick checks), `_cutscene_limbs` (a soldier's kneel sits right at its
  0.12 m limit) and `_ragdoll_getup` (a limb 0.04 m off) under CPU load
  (they pass on a rerun). `_knockdown`'s "about where
  it was hit" failed once in 60 runs: the limbs flail at random, so the
  body can land more than 1.5 m away. `_steer` times its hold with the
  real clock, so it can fail on a fast machine (not a game bug).
- Pre-existing failures: none (all six older failures—`_arts`,
  `_archer_arts`, `_party_stats`, `_forest_phase1`, `_patrols`, and
  `_mousekeys`—were resolved on 18 Dec).
- Debug chapter select (`PrologueChapters`, Options > Debug on) covers
  all **41 main-story checkpoints** (excluding optional side rooms) and is
  verified by `tests/_chapters.gd`.

## The cast

- **Party (shortest to tallest):**
  - **Cleric:** squirrel lady, crusader armour, robes and helmet (she).
  - **Knight (Wyr):** grey-beige lop-eared rabbit, cream ears and muzzle,
    brown eyes, ponytail; follows Thiago's reference sheet (they/them;
    Prologue & Act 1 lead, bonded to Aurora).
  - **Mage (Estar):** goat lady, purple hair, purple Academy apprentice
    robes (she; first-year Geldast Academy apprentice, joins permanently
    on Bandit Bunker Floor 2; customizable with overhauled Skill Paths and
    `steer_unlocked = true`).
  - **Assassin:** grey wolf, scar, red eyes (he).
  - **Archer:** tall brown bear lady, green clothes (she).
  - **Monk:** tall snapping turtle (he).
- **Prologue / Geldast / Act 1 NPCs:**
  - **Albert** (fox, blue robe, spellbook, he) and **Merlowe** (domestic
    cat, long blue coat, short staff, she): Prologue guest scholars from
    Geldast Academy (`Npc.restyle`, guest-locked in Equipment/Skill Paths).
  - **The Captain** (golden retriever in red armour, he; red = officer,
    blue = soldiers).
  - **Aurora** (bonded Architect Pensé / Old Mind AI on Wyr's bracer).
  - **King & Queen of Geldast** (Throne Room audience).
  - **Elder Rowan** (Hallingbough Village elder), **Oona** (Hearth & Grain
    Innkeeper), **Transport Driver** (Frontier Crawler fast-travel).
  - **Scholar Hal** (owl), **Scholar Lin** (deer), **Talia** (cat
    apprentice): rescued Geldast convoy scholars.
  - **Bandit Chief Varnak** (boar / ogre warrior boss).
  - **Tahba** (monk, he): the rooftop duel at the end of the Stone Forest.
- **Enemies:** Ratkin Fighter (rat), Kobold Archer (lizard), Ogre Warrior
  (boar), Desert Shaman (hyena), Bandit Arcanist (raccoon); monsters &
  constructs: golems, Living Armor, Dragon Hatchling, Gust & Shadow
  Sprites, Gale Maw (cliff-wall ram spirit), Defective Sentry, Haywire
  Automaton, Brush Stalker, Stray Relay Drone, Ironback Ram, Vine
  Stalker, Relay Sentinel, Concrete Brute.

## Where things are

- **Battle:** `scripts/battle/battle_arena.gd` (combat, party AI, camera,
  finale), `combatant.gd`, `ragdoll.gd`, `arena.gd`, `arena_scenery.gd`,
  `attack_range.gd`, `positional_ring.gd`, `pause_menu.gd`,
  `end_screen.gd`, `tutorial.gd`, `skill_paths.gd`, `equipment.gd`.
- **Figures & animation:** `figure.gd`, `enemy_figure.gd`,
  `figure_anim.gd`, `move_anims.gd`.
- **Field & progression:** `scripts/field/` (`field_scene.gd`,
  `field_walker.gd`, `field_camera.gd`, `field_room.gd`, `field_door.gd`,
  `field_enemy.gd`, `field_state.gd`, `field_fight.gd`,
  `field_fight_director.gd`, `field_result_panel.gd`, `field_rewards.gd`,
  `field_transition.gd`, `field_tools.gd`, `journal.gd`,
  `transport_service.gd`, `prologue_chapters.gd`, `debriefing.gd`, plus
  room `*decor.gd` scripts: `outskirts_decor.gd`, `mine_decor.gd`,
  `mine2_decor.gd`, `compound_decor.gd`, `geldast_decor.gd`,
  `castle_decor.gd`, `guard_base_decor.gd`, `barracks_decor.gd`,
  `fields_decor.gd`, `bandit_bunker_decor.gd`, `hallingbough_decor.gd`);
  rooms in `scenes/field/rooms/`.
- **Cutscenes:** `scripts/cutscene/` (`cutscene.gd`, `cutscene_ui.gd`,
  `voice.gd`, `props.gd`, `actor.gd`, `scene_paths.gd`, `face.gd`,
  `npc.gd`, `cast.gd`, `intro_cutscene.gd`, `intro_sets.gd`,
  `memory_panel.gd`, `debrief_panels.gd`, `inn_rest_scene.gd`,
  `estar_recap_panels.gd`).
- **Sound:** `scripts/sfx.gd`, `scripts/footsteps.gd`,
  `scripts/ambience.gd`, `scripts/battle/battle_sounds.gd`; files in
  `audio/` (all CC0, credited in `audio/CREDITS.md`). Unused candidates in
  `audio_picks/` (not tracked in repo).
- **Input, Options & UI:** `scripts/keybinds.gd`, `scripts/pad.gd`,
  `scripts/settings.gd`, `scripts/ui/title_menu.gd`,
  `scripts/ui/title_backdrop.gd`, `scripts/ui/skill_paths_window.gd`.
- **Data:** `data/boss_rush.tres` and other `data/` files.

## Done recently (Dec 2026)

- **14–18 Dec:** the 1.2.0 release (Linux and Windows builds); the story
  Wyr rework (Sweep, Cleave, Feint, Aurora Pulse, 17 Arts; the Boss Rush
  Knight unchanged); the knockdown punish rework; the Combat Sandbox; the
  Eremerth Stone Forest and Tahba's duel; the Tool Ring; Bandit Camp and
  Bunker stealth passes; free Inns, Camp Talks and Aurora's field
  remarks; deck-sized platform arenas; dialogue markup. Details in
  `CHANGELOG.md`.
- **Act 1 through Hallingbough & Fast Travel:** Geldast Castle Town,
  Throne Room audience, Guard Base/Barracks, Southern Fields (Causeway,
  Beach, Hidden Cave, Sunken Relay, Hallingbough Field), Hallingbough
  Village, Bandit Camp & 5-floor Bandit Bunker (Estar stealth PoV, F2
  reunion, F2 Mess Hall logic blocker, F1 Architect terminal, 2v3 Varnak
  boss fight, post-boss patrol cleanup), Hallingbough Inn recap (Wyr
  writing at desk without flicker, Estar sitting on the bed while Wyr
  swivels on the stool, unclipped `EstarRecapPanels`), and the salvaged
  tracked Frontier Crawler fast-travel service (`TransportService`).
- **Skill Trees & Equipment:** Implemented per-character Equipment and
  Skill Paths UI, including Estar's overhauled skill tree.
- **Combat & Animation Polish:** Reworked `FigureAnim`, `Actor`, and
  `FieldWalker` for fluid transitions, walk/run continuum, impact-aware
  swings, Grandia 2-style stances, and target-facing lock-on strafing /
  backpedaling (with knockdown/ragdoll safety). Fixed the Energy-to-Slash
  combo out-of-bounds crash in `BattleArena._open_combo_bar()`.
- **Terrain, Camera, Pathing & Audio Polish:** Flattened field ground
  overlays and raised the battle indicator stack (`Y = 0.052–0.096 m`);
  upgraded `Footsteps` with audible 3D falloff and heavy sub-thud scaling
  for large/armored foes; added `walk_party_to()` fade-to-place,
  `holds_fade_on_enter()` post-battle black-curtain handoffs, `FieldCamera`
  fade-to-black cut/release safeguards, `ScenePaths` zig-zag and drift
  fixes, speech-balloon preference, and 41-checkpoint `PrologueChapters`.

## Open / next

- **Story next:** Slices 1–5 after the Stone Forest and Tahba's duel
  (Cairnwell, Tahba's Conduit, Alidurai, the Southern Archive; with Leno,
  Kirst and Herka), designed and approved with Thiago in the *Dawnwire
  Game Design* chat (17 Dec). Their Camp Talks are already in
  `camp_talks.gd`, dormant until those flags exist. Discuss layout,
  enemies and story beats with Thiago before building each slice.
- **Waiting on Thiago:** feedback on Prologue & Act 1 dialogue/pacing,
  Compound music choice (currently uses the mines track), and Boss Rush
  Rounds 7–13 play-test reports for a balance pass.
- **Audio & polish:** 8-bit menu versions of tracks (`Sfx.duck` already
  swaps to `<track>_8bit` when present); Windows exports on Thiago's PC
  for exe metadata (rcedit).
- **Backlog / known items:**
  - Check whether Coryn's Round 11 mid-fight close recurs on Vulkan / D3D12.
  - Play-test log items: "ai ledge steps" jitter in Round 5 (caused Mage to
    lose Focus); Round 4 report files counter damage under "Counter stance".
  - Combat backlog: Command List previews showing real figures; Mage
    2-element Art effects; Dragon AI positioning; Living Armor tuning;
    Lifeline use in sims; Arcane Barrier / Teleport rework; narrower dodge
    for Archer / Assassin; Shadowflare spike damage.