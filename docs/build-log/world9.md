# World 9: Eclipse Keep

> **Date:** 2026-12-22 · **State:** built headlessly, not checked in Studio · **Design doc:** [eclipsekeep.md](../worlds/eclipsekeep.md)
>
> **Replaced since:** `hp`, `atk` and star goals were tuned again for twelve teams, so the win, star and round numbers below are old. See [balance](./balance.md).

## What it is
Chapter 9: ten stages in a ruined castle under a black sun, ten new enemies with one trick each, two bosses with phases, two battlefield rules, an intro and eight scenes on six stages, a battle backdrop and a painted map. Crease reads the letter it is folded from and leaves until chapter 10.

## Where it lives
| File | What it does |
|---|---|
| [Data/Story/EclipseKeep.luau](../../src/shared/Data/Story/EclipseKeep.luau) | Stages, scenes, fields, star goals, `hp` and `atk` for normal and hard, chest cosmetics |
| [Data/Worlds/EclipseKeep.luau](../../src/shared/Data/Worlds/EclipseKeep.luau) | The crew, passives, boss phases, moves |
| [Battle/Worlds/EclipseKeep.luau](../../src/client/Battle/Worlds/EclipseKeep.luau) | Borrowed sheets and colours, staging, tips |
| [eclipsekeep.py](../../tools/ui/arenas/eclipsekeep.py) → [Arenas/EclipseKeep.luau](../../src/client/Battle/Arenas/EclipseKeep.luau) | The backdrop, and the generated file |
| [Stages/Worlds/EclipseKeep.luau](../../src/client/Screens/Stages/Worlds/EclipseKeep.luau) | The map behind the road |

## How to change it
- **Difficulty:** change `hp` and `atk` of the stage (normal) and of the row in `hard.stages`. Then `lune run tools/stage_check story` or `hard`, and `lune run tests/run meta/stages`. Change `atk` in steps of 0.1 to 0.2: a step of 10% can turn 100% wins into 40%.
- **A trick:** the `passive` in `Data/Worlds`. Fields are in [enemy-toolbox.md](../01-gameplay/enemy-toolbox.md). Check with `lune run tests/run content/toolbox`, then difficulty again.
- **A scene:** `scenes` in the story file; `lune run tests/run story`. No `CREASE` after stage 9.
- **The backdrop:** edit `eclipsekeep.py`, then `python tools/ui/draw_arenas.py EclipseKeep out=<folder>` and look at the PNG.
- **Colours of a mob:** `standIns`. `keepSkin = false` on `eclipse_armor` is on purpose: there is nobody inside.

## Decisions
- **Healing is cut by 25%, not more,** in 9-4, 9-9 and 9-10. The toolbox's measurements show a wall below that. `atk` in those stages is lower to make up for it.
- **The bosses' friends have less HP** (0.8 in 9-5 for Clank, 0.7 in 9-10 for everyone but the King). With full HP the King took 12 rounds.
- **The King revives with `reviveAlly`,** so it happens on his turn after the first knight falls, not at an HP line. The phase at 25% heals instead of reviving again.
- **The letter is read after 9-9, not after the King.** Crease then is missing before and after the last fight, and the final scene has room for the promise and the white door.
- **The sun in the backdrop is right of the middle.** The turn order covers the top of the middle on the fight screen. On the map it sits in the gap between the mode buttons and stage 7 for the same reason.
- **The script fixes the palette in two steps** (`settle` in `eclipsekeep.py`): the kit keeps the 48 most common colours, and dropped the ring and the flames before.

## Touches
- Ids that must stay: `eclipse_squire`, `_bones`, `_armor`, `_crow`, `_archer`, `_knight`, `_candle`, `_minstrel`, `_rust`, `_king`; fields `eclipse_dim`, `eclipse_flip`.
- Star chests: `frame_eclipse_keep` at 20, `title_eclipse_keep` and `skin_shrine_tyrant_eclipse` at 27. Both existed in [Cosmetics/Chapters.luau](../../src/shared/Data/Cosmetics/Chapters.luau).
- `power`, `level` and all resources and gear are unchanged.
- Shared file: `"EclipseKeep"` added to `NAMES` in [draw_arenas.py](../../tools/ui/draw_arenas.py).
- No saved fields, no flags, no engine changes.

## Checked
`lune run tests/run <name>`: `client/stages` 11, `client/story` 11, `client/battle` 23, `meta/story` 7, all passed. `meta/stages`: 33 passed, 1 file failed to load (`content/arenas`, whose module was being edited at that moment; it passed in the later `content/` run). `content/`: 241 passed, 2 failed, neither about this world: `rampart_stomper` borrows from a raid boss's sheet (`sprites`), and a Gem rule in `liveops`. `luau-lsp`, `selene` and `stylua` are clean for the four hand-written files.

Starters on Auto, 60 battles a stage:

| | Wins at power | at 75% of it | Rounds | Third star |
|---|---|---|---|---|
| Normal | 100% | 0–10% | 4.0–8.9 | 53–91% |
| Hard | 98–100% | 0–1% | 4.5–9.1 | 48–81% |

Three other teams were tried on normal at the same power. Jade Empress, Gale Ronin, Shrine Tyrant, Crimson Crow: 87–100%. Iron Monk, Yellow Flash, Crimson Crow, Cherry Blossom Medic: 100%, but 40% against the King. Black Wolf, Limitless Frost, Tidebreaker, Lotus Sage, a team with nobody to stand in front: 0% to 100%, and lost 9-2, 9-4 and 9-10.

Looked at: the map on desktop and phone, fights 9-1, 9-5, 9-6, 9-8 and 9-10 on desktop, all three frames of the backdrop, and the letter scene on a phone.

**Nobody has checked:** Studio, a real phone, sound, manual play, a gamepad.

## Known problems and open questions
- **The second star of 9-9 is hard for the starters on Auto** (about 1%): torch arrows burn the healer in the back row. Other teams get it. To ease it, lower `atk` of stage 9 first.
- **Clank and Drafty don't look like their parts yet** (a bearded diver in grey, a pale fighter). See "When real sprites come" in the design page.
- The Duskveil mobs of chapter 2 run up like the Eclipse mobs that borrow their sheets, since [battlelook](./battlelook.md).
