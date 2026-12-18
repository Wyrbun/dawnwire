# Handoff notes

Where the project stands, for picking it up in a new chat or handing a diff
between collaborators. Read this first, then the top of `CHANGELOG.md`
(newest first), `battle-design.md` and `prologue-design.md`.
Last updated: 18 Dec 2026.

## Next for Gemini: fixes from Claude's review (18 Dec)

Claude reviewed everything since `b97653d` (16 Dec): the pushed `0b4a51f`
("Free inns, inn save fix") plus the uncommitted dialogue-effects work on
Thiago's PC. Claude already fixed the parse error that broke the build
(`field_scene.gd`: `_term_menu_panel` holds a `CanvasLayer`, so it's
declared as one now, not `Control`). Keep that change. With it the project
imports cleanly and every changed script and test passes `--check-only`.

Suite (155 tests, headless, `--fixed-fps 60`): 141 pass, and nothing that
passed on 16 Dec fails now (`_forest_phase3`, `_parryring` and `_specials`
are fixed). Failing: the seven tests in Must Fix 5, the six older ones
under "Tests" below, and `_cutscene_limbs` (flaky, passes alone).

Rules as always: strict typing, warnings as errors, a dated `CHANGELOG.md`
entry per change, tests where testable, and don't undo the new work.

### Must Fix

1. **Platform fights pull in every enemy in the room**
   (`scripts/field/field_scene.gd`, `_start_fight()`, ~line 1792). Only
   circular fights filter enemies by distance and height. A platform fight
   is a rectangle the size of one deck, but every enemy in the room joins
   it, wherever they stand; `FieldFightDirector._place()` then clamps them
   into the deck with `Arena.keep_inside()`, which only clamps X/Z. Room 8:
   fighting Balcony Stalker A (deck at y 3.2) also brings in Stalker B
   (deck at y 4.4). Room 9: the Skyway Brute (z +12) and Sentinel (z -13)
   end up in the same fight, 25 m apart. Fix: for platform fights, keep
   the touched enemy plus only enemies inside `f.area.grow(1.0)` with
   `absf(e.global_position.y - f.platform_y) < 1.0`. Test it with Room 8.
2. **Invisible obstacles from under the deck** (`scripts/field/field_room.gd`,
   `battle_obstacles()`, rect branch ~line 407). The rect branch ignores
   height (the circle branch checks `absf(at.y - circle_center.y) < 2.2`).
   In platform fights, solid boxes on the ground under the deck become
   rocks on the rooftop, and `FieldFightDirector.build()` hides them
   (`rock.visible = false`), so they're invisible walls. Measured: three
   of Room 1's decks (`forest_trailhead`) get one each. Fix: give
   `battle_obstacles()` the floor height (a new `floor_y` parameter,
   passed from `_new_fight()` at ~line 1856) and skip boxes whose height
   doesn't overlap `[floor_y, floor_y + 2.2]`; same for the `obstacle`
   group loop.
3. **Escaping a platform fight can drop Wyr out of the level**
   (`scripts/field/field_fight_director.gd`, `_escape()`, ~line 707). The
   drop point is half the deck plus 1.6 m out, with `drop.y = 0.0`, and
   nothing checks there's floor there. The field has no fall recovery, so
   that's a softlock. Claude probed all four sides of every non-lethal
   battle deck: Room 4's West Upper Parking Deck (escaping west) and
   Room 8's top deck at y 5.4 (escaping north) have no floor at all; the
   Room 6 and 7 decks land in the pits at y -3.5 (no enemies there today).
   Fix: raycast down at the drop point while the battle's copy of the room
   is live (battle space is room space minus `center`); accept only a floor
   near the street level, and use its height; otherwise try the other
   sides; if none is safe, put the party back on the deck where the fight
   ended (`fight.leader_pos`) instead. Add a test that checks every
   non-lethal `battle_platform` has a safe drop.
4. **Lethal decks: the escape hint and the door zones disagree**
   (`field_fight_director.gd`). On a lethal deck, `after_ready()`
   (~line 268) says "To escape, walk out through a door (its marked
   area).", but `_build_zones()` returns right after `_build_rect_border()`
   (~line 603), so no door zones are drawn. `tick_escape()` still lets you
   escape through them, and Room 9's doors (z ±23.4) sit inside its deck
   rectangles, so the zones are there but invisible. Default fix: on lethal
   decks, draw the door zones as well as the red border. If Thiago would
   rather lethal fights had no escape, set `can_escape = false` there and
   drop the hint instead.
5. **Test fixes the CHANGELOG lists but the files don't have.** The 16 Dec
   section of `CHANGELOG.md` ("Test suite & parse fixes") says these were
   fixed, but the test files are unchanged since 16 Dec and still fail:
   - `tests/_tools.gd` ("Switch Tool: back to the Marble Bag"): the Tool
     Ring switches on release, and parsed input is only handled next
     frame. Check `f.tools.held()` one step (a frame) after
     `press("switch_tool", false)`.
   - `tests/_battle_ramp_and_ascent.gd`: Room 8 now has 1 static collider
     and 2 cutaway walls (the test wants at least 2 and 3). Check the new
     room's real pieces (named nodes or groups), not counts.
   - `tests/_forest_west_wing_redesign.gd`, two checks: Room 4 colliders
     (2, wants at least 3; the bypass ramp was removed on purpose), and
     "north truck tow-rig pull" (the truck is now a shutter you unlatch
     from the Cistern side, so test the latch instead).
   - `tests/_forest_phase4.gd` ("Journal updates goal after Tahba"): set
     `geldast_audience` before checking `Journal.goals()`, as the
     CHANGELOG says.
   - `tests/_knockdown.gd` hangs until the timeout: line 143 calls
     `a._targets_of(g)`, which doesn't exist. Use
     `a._strike_targets_all(g, true)`, and guard the `Body` lookup at line
     116 so a missing node fails once instead of every frame.
   - `tests/_equipment.gd` ("the Prologue's gear has no passives"): limit
     the check to the Prologue's items.
   - `tests/_path_effects.gd` ("get 10 more AP when their turn starts",
     got 35): compare with `a._turn_start_ap_now()`.
   Then correct the CHANGELOG, and give the 17–18 Dec work (free Inns,
   Camp Talks, platform arenas, dialogue effects) its own dated section;
   it's all filed under the 16 Dec heading now.
6. **Two new warnings** (they're errors under the project's rule):
   - `field_scene.gd:2126`: `var ready := CampTalks.next_ready()` shadows
     the `ready` signal of `Node`. Rename it, e.g. `next_talk`.
   - `cutscene_ui.gd:660`: `_draw_word()`'s parameter `visible` shadows
     `CanvasItem.visible`. Rename it, e.g. `shown_count`.

### Worth Checking

1. **Who speaks in Camp Talks** (`field_scene.gd`, `_camp_speaker_figure()`,
   ~line 2111). It returns Wyr's figure for "Aurora" and for anyone not in
   the party (Leno, Kirst, Herka), so their lines show as balloons over
   Wyr's head. Aurora is meant to use the bottom bar (`null`, see the key
   invariants below). Return `null` for Aurora and for speakers who aren't
   there.
2. **Aurora's bracer is on Wyr's left forearm** (`WyrGear.aurora_arm()`,
   `ForearmL`):
   - `play_camp_talk()` (~line 2075) places the teal bracer light at
     `-leader.global_transform.basis.x * 0.32`. The walker node never
     rotates (only `figure.rotation.y = facing` does), so that's always
     world -X, not Wyr's left. Use `Vector3(fwd.z, 0, -fwd.x)` with
     `fwd = leader.flat_forward()`.
   - `FieldTools._fire_winch()` (`hand_pos`, ~line 831) adds
     `right * 0.18`, so the cable leaves Wyr's sword hand. The CHANGELOG
     calls it "bracer-aligned"; if the hook fires from the bracer, use
     `-right`.
3. **The private Camp Talk camera sits behind Wyr**: `frame()`'s `from`
   is the side the camera goes, and `play_camp_talk()` passes
   `-leader.flat_forward()` (~line 2069). Use `leader.flat_forward()` to
   see Wyr's face, unless an over-the-shoulder shot is the intent.
4. **`hallingbough_night` plays later than its night**: the recap sets
   `hallingbough_inn_recap`, but `HallingboughDecor._at_the_inn()`
   returns after `play_hallingbough_recap()` (~line 764) without a
   `try_play_camp_talk()`. So "Go to sleep, Wyr." waits for the next rest
   or Save Terminal, maybe in the middle of a dungeon in daylight. Playing
   it right after the recap, before Oona's "Good morning", is Thiago's
   call.
5. **New story content needs Thiago's OK.** `camp_talks.gd` adds people
   (Leno, Kirst, Herka) and story beats (the Cairnwell ruins, the Tahba
   conduit, clearing Alidurai, the Southern Archive, Aurora's "third core",
   the Queen ordering Wyr to keep Aurora safe) that no design doc has.
   Story questions go to Thiago before building. Add the new lines to a
   `docs/lines-to-review-*.md` file too. Their unlock flags
   (`cairnwell_ruins_done`, `tahba_conduit_done`, `alidurai_cleared`,
   `southern_archive_done`), `act2_aurora_lost`, `portable_aurora_screen`
   and the `harsh_room` meta aren't set anywhere yet, so those parts are
   dormant for now.
6. **A pull can outlive its anchor** (`FieldTools._fire_winch()`, pull
   branch, ~line 892): after the new 0.08 s latch and 0.30 s yank, `node`
   isn't re-checked before `node.has_meta("on_winch")`. Wyr isn't frozen
   during a pull, so walking through a door in that window frees it. Add
   `is_instance_valid(node)` (the zip branch freezes Wyr, so it's safe).
7. **Suite convention**: `tests/_dialogue_fx.gd` and `tests/_camp_talks.gd`
   pass but don't print `FAILS: n`. Add `print("FAILS: ", fails)` before
   `quit()`.

### Done when

- Every test passes except the six older failures listed under "Tests".
- No new warnings on changed lines (shadowing and unused set to error).
- Each change has a dated `CHANGELOG.md` entry.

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

- `tests/_*.gd`, run headless one by one:
  `godot --path . --headless --audio-driver Dummy --fixed-fps 60 -s tests/_x.gd`.
  Each prints `FAILS: n` (the tutorial run, `_tut.gd`, prints "Tutorial
  complete!" instead). Run `godot --import` first after adding new classes
  or audio files.
- Files named `_shot*`, `_gif*`, `_cam.gd` and `*sim` are recorders, not
  tests (`_camspeed`, `_camp` and `_camp_talks` are tests). `_shot*` need
  a window (in Claude's workspace: `xvfb-run`, which falls back to
  OpenGL).
- Known flaky: `_aidodge`, `_mage_moves` and `_cutscene_limbs` (a
  soldier's kneel sits right at its 0.12 m limit) under CPU load (they pass
  on a rerun); `_steer` times its hold with the real clock, so it can fail
  on a fast machine (not a game bug).
- Older failures, for a separate pass: `_arts` (Double Slash damage),
  `_archer_arts`, `_party_stats` (expects Haywire's 200 HP, it's 260),
  `_forest_phase1` (Tahba's figure style), `_patrols` (the Courtyard
  Stalker walks into a box at (8.5, 0, -8)) and `_mousekeys` (the renderer
  row).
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

- **Story next:** what follows the Stone Forest and Tahba's duel (discuss
  layout, enemies and story beats with Thiago first; the Camp Talks hint
  at Cairnwell, the Tahba conduit, Alidurai and the Southern Archive, none
  of it approved yet).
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