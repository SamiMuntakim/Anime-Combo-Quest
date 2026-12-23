# World 4: Midnight Railway

> **Date:** 2026-12-22 · **State:** built headlessly, looked at in rendered pictures, never run in Studio · **Design doc:** [midnightrailway.md](../worlds/midnightrailway.md)
>
> **Replaced since:** `hp`, `atk` and star goals were tuned again for many teams, and `power`, enemy levels and repeat rewards were raised, so the numbers for those below are old. See [balance](./balance.md) and, for what counts now, [pacing](./pacing.md).

## What it is
Chapter 4: ten stages with ten enemies of its own, three battlefield rules, two bosses, story scenes, a battle backdrop and a painted map. It replaces the placeholders that [progression](./progression.md) left. Power, levels and rewards are unchanged.

## Where it lives
| File | What it does |
|---|---|
| [Data/Story/MidnightRailway.luau](../../src/shared/Data/Story/MidnightRailway.luau) | Stages, `field` rules, scenes, star goals, `hp`/`atk`, chests |
| [Data/Worlds/MidnightRailway.luau](../../src/shared/Data/Worlds/MidnightRailway.luau) | The crew (`railway_*`), passives and moves |
| [Battle/Worlds/MidnightRailway.luau](../../src/client/Battle/Worlds/MidnightRailway.luau) | Borrowed art, staging, a tip for stages 2 to 10 |
| [tools/ui/arenas/midnightrailway.py](../../tools/ui/arenas/midnightrailway.py) | Draws the backdrop, [Arenas/MidnightRailway.luau](../../src/client/Battle/Arenas/MidnightRailway.luau) |
| [Stages/Worlds/MidnightRailway.luau](../../src/client/Screens/Stages/Worlds/MidnightRailway.luau) | The map behind the road |

## How to change it
- **Difficulty:** change `hp` and `atk` of the stage (normal) or its row in `hard.stages`, then `lune run tools/stage_check story 100` and `hard`. The rule is in `tests/meta/stages`.
- **A trick:** edit the passive, then `lune run tests/run content/toolbox` and `stage_check`.
- **Text of a scene:** `lune run tests/run story`.
- **Backdrop:** `python tools/ui/draw_arenas.py MidnightRailway out=<folder>`, then `lune run tests/run content/arenas`.
- **Names of passives, phases and pulses have no "!"**: the battle adds one.
- **Map:** stones cover the middle and the bottom, the tabs cover the top. Only the band at art rows 46 to 72 and the right edge are free; the train and the moon are there. `lune run tools/ui/preview/render Stages everything params=stageId:s4-05`.

## Decisions
- **Snooze sleeps through `onBattleStart`** with Sleep on himself for 3 turns. No new mechanic: Auto already leaves sleepers alone.
- **Dawn is two pulses with `every = 30`**, so it comes once. Enemies being strong at night is `stats` (+10% ATK), because a pulse can't end a buff.
- **Soot's heat doesn't stack.** Attack Up can't be stacked in this engine, so the part that grows is his Shield (`adds = true`). Cooling is `DISPEL` on himself.
- **Two Crumpets in 4-2.** With one, Auto always beat the waiter before anyone fell and the coffee was never seen; with two, 1.4 revivals a battle.
- **Third star goals changed** where the old ones came to 0% or 100% (4-10 asked for 5 chases).
- **Stage 4-10 gives no pet and no extra Gems**: rewards were kept as they were.

## Touches
- Cosmetics in the normal chests: `frame_midnight_railway` at 20 stars, `title_midnight_railway` and `skin_lightning_avenger_midnight_railway` at 27.
- Ids to keep: all `railway_*` mobs, moves and passives; fields `railway_dawn`, `railway_tunnel`, `railway_bridge`.
- Saved profile fields: none. Flags: none.
- Small edits in shared files: `MidnightRailway` in `NAMES` of [draw_arenas.py](../../tools/ui/draw_arenas.py); one row in the arena table of [environments-and-hub.md](../02-visuals-and-audio/environments-and-hub.md).

## Checked
- `stage_check` with 60 battles, starters on Auto at the asked power: normal 88–100% wins in 4.7–8.9 rounds, Hard Mode 90–100% in 4.8–8.1. Third star 43–90% (normal), 56–91% (hard).
- The fairness rule of `tests/meta/stages` (20 battles, at least 70%, and at most 50% at 75% power), run by a scratch script for this chapter alone: all 20 stages hold; at 75% power at most 5% wins. The test itself was not run, because it covers all chapters and others were being written.
- `lune run tests/run`: `content/data` 8 passed, `content/toolbox` 5, `content/arenas` 19, `content/story` 5, `client/story` 11, `client/stages` 11, `client/battle` 23, `content/sprites` 134.
- `luau-lsp`, `selene` and `stylua` are clean for the files above.
- Looked at: the backdrop next to Village and Harbor, the map on desktop and phone, battles of 4-4, 4-5, 4-7, 4-9 and 4-10 on desktop (4-4 on phone too), all ten recoloured sheets.
- **Nobody has checked:** Studio, a real device, the scenes with children, the Boiler Blast, Dinner Is Served and Last Whistle animations in a picture.

## Known problems and open questions
- Offsets come from `Look.at` in [Look.luau](../../src/client/Battle/Worlds/Look.luau), which also works in plain Lune ([battlelook](./battlelook.md)).
- **Second star:** done. The middle team gets it in at least 20% of the ordinary stages' battles ([pacing](./pacing.md)).
- **Borrowed art** misses the props the names promise. The list is in the design doc.
- **Vesper is only mentioned by name** in the intro. If chapter 3 renames the judge, change that line.
