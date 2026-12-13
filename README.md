# Dawnwire (formerly Prototype JRPG)

[![Join the Discord](https://img.shields.io/badge/Discord-Join%20the%20server-5865F2?logo=discord&logoColor=white)](https://discord.gg/FU89dNTwz)

A 3D JRPG built in **Godot 4.7**: a story campaign (**The Prologue** plus **Act 1** in active development) to explore and fight through, alongside a 13-round Boss Rush, on a battle system that mixes four classics:

- **Grandia 2**: a shared timeline, with a casting zone where enemies prepare their moves
- **Valkyrie Profile 2**: real-time positioning, and angles that matter
- **Mabinogi**: a skill triangle (Attack, Smash, Defense, Counter) and reading the enemy
- **Legend of Legaia**: combos built in an AP bar, timed button presses, and secret Arts

A PS1-style look with a furry cast: low-poly animal heroes and enemies, smooth
fluid animation with battle-ready stances and target lock-on, a retro screen
filter (Normal, Light or Off), and a place for every arena.

![Story Mode: Wyr's combo on the Haywire Automaton, with timed presses, Perfects and the Double Slash Art discovered mid-combo](docs/screenshots/story-battle.webp)

### Story Mode

| | |
|---|---|
| ![Arriving in Geldast by Frontier Crawler, with Aurora's voice in the bottom bar](docs/screenshots/story-geldast.webp) | ![Wyr's turn against the Haywire Automaton: the timeline, the command menu and the target ring](docs/screenshots/story-haywire.webp) |
| **Geldast:** the Castle Town, built from what the old world left behind | **Story bosses:** the Haywire Automaton, fought where you meet it |
| ![The Royal Guard camp at night, gathered round the fire](docs/screenshots/story-camp-night.webp) | ![Ruins in the Southern Fields: a walled yard of poured concrete by the road](docs/screenshots/story-southern-fields.webp) |
| **The camp at night:** the Prologue's soldiers, scholars and a long day behind them | **The Southern Fields:** pieces of a world nobody quite remembers |
| ![Hallingbough Village: the windmill, the well and a worried crowd in the square](docs/screenshots/story-hallingbough.webp) | ![Wyr meets Estar, an Academy apprentice, deep in the bandits' bunker](docs/screenshots/story-estar.webp) |
| **Hallingbough Village:** towns to talk in, shop at and rest in | **Estar joins:** a Mage with her own stealth chapter and Skill Paths |

### Boss Rush

| | |
|---|---|
| ![A party of four against the Stone Golem: everyone moves at once while the Golem's attacks are revealed late on the floor](docs/screenshots/golem.webp) | ![A Knight combo: timed presses, Perfects and a secret Art revealed mid-combo](docs/screenshots/combo.webp) |
| **Stone Golem:** everyone moves at once while its attacks are revealed late on the floor | **Combos and Arts:** fill the bar, hit each timing as the ring closes in, and find secret Arts mid-combo |
| ![Gale Maw: Gale Lanes, Gust Sprites and knockdowns](docs/screenshots/gale-maw.webp) | ![The last enemy falls in slow motion, then the Victory panel with an S rank and the Fight summary](docs/screenshots/victory.webp) |
| **Gale Maw:** dodge the Gale Lanes and push the Gust Sprites off the ledge | **Every fight is ranked:** the last enemy falls in slow motion, then a rank for Health, Timing, Reading and Pace |

## What's in it

- **The Prologue** (New Game): Wyr, a young Royal Guard Knight, escorts two Geldast scholars into the Coal Mines and the subterranean Architect ruins beneath them. Explore the camp, the mines, and the compound; talk, open chests, solve marble puzzles, sneak past or ambush enemies on the field, fight them where you meet them, save at old terminals, and face the Haywire Automaton
- **Act 1 (in development on `main`, playable from source):** continues past the Prologue debriefing into **Geldast** (Castle Town, royal audience, Guard Base, shops, and Albert's **Journal**), the **Southern Fields** (Causeway, Beach, Hidden Cave, Sunken Relay, Crossroads), **Hallingbough Village**, the **Bandit Camp & 5-floor Bunker** (featuring **Estar's** solo stealth escape, her joining the party with her own Skill Paths, and a 2v3 boss fight against Bandit Chief Varnak), Inn recaps with live 3D memory panels, and tracked **Frontier Crawler** fast travel between unlocked towns
- **A boss rush of 13 rounds plus a Special Match**, with auto-save, Round Select, and a party picker for the boss rounds (1 to 4 fighters, solo allowed)
- **Bosses with their own mechanics:** the Stone Golem's rocks that stay and explode, the Living Armor's Shadow Sprites, the Dragon Hatchling, the Gale Maw pushing you toward a cliff edge, the Haywire Automaton, and Bandit Chief Varnak's squad
- **Six classes**: Knight, Archer, Mage, Cleric, Assassin and Monk, each with its own attacks, Abilities, reactions and secret **Arts** (the Mage types her spells as element codes while they cast, and mixes them into 19 Arts)
- **Progression:** shared levels, per-character **Skill Paths**, **Equipment**, and a shared **Item pouch** per fight (Potions, Ethers, Revives) used in the turn's Ability slot
- **Enemies with readable skills**: cones, lines, donuts, half-room cleaves, falling rocks, instant-death gazes you hide from, and more
- **Arenas with drops**: holes and lethal edges you can knock enemies into, or be thrown into yourself
- **Party AI** that dodges revealed attacks, keeps off ledges, heals, revives, and splits up to answer boss mechanics
- **Victory and Defeat screens**: a rank from S to C with a Fight summary after a win, and a *What went wrong* page with a tip after a loss
- **Ragdolls**: strong blows knock fighters down and throw them across the arena, and the last enemy of a fight falls in slow motion
- **Sound and music**: hits, spells, Parries, menus, and surface-matched 3D footsteps (with heavier weight for large and armored characters), plus music for every fight, the bosses, and the menus (all CC0)
- **Controller support** (Xbox layout): play the whole game on a gamepad, with on-screen prompts that switch to its buttons and rebindable buttons
- **Options**, in sub-menus: Display (screen filter, the renderer on Windows: Vulkan or Direct3D 12), Sound (master, music, sounds), Camera (speed, mouse sensitivity, invert), Battle (Command timing, Party AI, move details) and Controls
- **A guided tutorial** that teaches every mechanic, step by step, and a **Command List** in the pause menu (Esc) to preview and practise every move
- **Play-test reports** written after every fight (*Open play-test report* on the end screen, or O)

## How a fight works

Everyone slides along the **timeline** at the top. While it runs you **steer**
one party member in real time (Tab switches who), and the others move on
their own. Enemies entering the **CAST** zone prepare a skill: first a grey
area on the floor, then the real one, revealed late. Get out of it before it
lands, or **Parry** (E / RB) or **Defend** (Q / LB) the strike.

**Your turn comes in two steps (Windup).** When a fighter reaches the gold
**command point**, time stops and you choose: **Attack** (any enemy, near or
far), one **Ability** (and you can still attack after it), or **Wait**. Then
time runs again while that fighter winds up toward **ACT**; get them in reach
of their target before they get there. Out of reach, the turn turns into a
Wait. Prefer the old way? *Command timing: Classic* in Options opens
the menu right at the end of the bar.

**Attacking** opens a combo bar: fill it with moves, then hit each timing as
the playhead passes (Press, Hold or Tap) for a **Perfect**; a ring closing in
on the target shows the same timing, so you can watch the fight instead of the
bar. Moves in the right
order merge into **Arts**, secret until you find them mid-combo. Each move
shows tags for how it answers what the enemy is doing right now (breaks
Defense, interrupts, pushes, and so on). Hit an enemy in **Counter** stance and
the playhead stops: press the hit key again on the beat to **parry it**,
break the stance and power up the rest of the combo.

**AP** is shared by the whole party. Perfects and Parries raise its maximum
for the rest of the fight; a missed Perfect or Parry drops it back to 100.

**Bosses push back:** cancel one of their skills and they shrug off the next
few cancels, and their biggest moves can't be stopped at all. Unavoidable
skills fill a **Stagger** bar instead: fill it with hits to break the cast.

**Items** come from a pouch the whole party shares: 3 Potions, 2 Ethers and
1 Revive per fight. Using one takes the turn's Ability slot, and you can still
attack after it.

**When the fight ends,** a small panel over the battle gives a **rank** (S to
C: Health, Timing, Reading and Pace) and the way on: Next round, Retry, Change
party, the play-test report or back to the menu. After a defeat, *What went
wrong* shows what hurt most, who went down to what, and a tip.

**Rather steer just one?** Turn on *Party AI* in Options (title screen or Esc): everyone you
aren't steering plays their own turns instantly (with the Arts you've found),
leaving AP for yours. Tab still takes any of them over.

## How to play

**Current public build: [1.1.0](../../releases/tag/v1.1.0)** — includes the complete Prologue and Boss Rush (all builds are on the [Releases](../../releases) page; Act 1 is currently available when running from source).

**Download (Windows):** get
[`PrototypeJRPG-1.1.0-windows.zip`](../../releases/download/v1.1.0/PrototypeJRPG-1.1.0-windows.zip),
unzip it and run `Prototype JRPG.exe`. No install needed. Windows may warn
about an unknown app the first time: choose *More info > Run anyway*.

**Download (Linux, x86_64):** get
[`PrototypeJRPG-1.1.0-linux.tar.gz`](../../releases/download/v1.1.0/PrototypeJRPG-1.1.0-linux.tar.gz), then: