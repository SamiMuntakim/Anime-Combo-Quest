# Chapter 6: The Last Rampart

> **Date:** 2026-12-22 · **State:** built headlessly, looked at in renders, never run in Studio · **Design doc:** [lastrampart.md](../worlds/lastrampart.md)
>
> **Replaced since:** `hp`, `atk` and star goals were tuned again for many teams, and `power`, enemy levels and repeat rewards were raised, so the numbers for those below are old. See [balance](./balance.md) and, for what counts now, [pacing](./pacing.md).

## What it is
The sixth story world: ten stages (and the same in Hard Mode), eight mobs, two bosses, scenes, a battle backdrop and a map. It has the first enemies outside raids that are drawn giant.

## Where it lives
| File | What it does |
|---|---|
| [Data/Worlds/LastRampart.luau](../../src/shared/Data/Worlds/LastRampart.luau) | Mobs, passives, moves |
| [Data/Story/LastRampart.luau](../../src/shared/Data/Story/LastRampart.luau) | Stages, field rules, scenes, tuning, chests |
| [Battle/Worlds/LastRampart.luau](../../src/client/Battle/Worlds/LastRampart.luau) | Borrowed art, staging, a tip per stage |
| [lastrampart.py](../../tools/ui/arenas/lastrampart.py) | Draws [Arenas/LastRampart.luau](../../src/client/Battle/Arenas/LastRampart.luau) |
| [Stages/Worlds/LastRampart.luau](../../src/client/Screens/Stages/Worlds/LastRampart.luau) | The map behind the road |

## How to change it
- **Tune a stage:** change `hp` and `atk` of the stage (or of its row in `hard`), never `power` or `level`. Then `lune run tools/stage_check story` or `hard`. Check a second team, too: `lune run tools/stage_check story 20 tidebreaker,orange_fox_ninja,yellow_flash,jade_empress`.
- **Redraw the backdrop:** `python tools/ui/draw_arenas.py LastRampart out=<folder>`, then `lune run tests/run content/arenas`. 50 K characters, 1,406 KB of image memory; more moving area would pass the limit.
- **See the map:** `lune run tools/ui/preview/render Stages everything params=stageId:s6-05 out=<folder>`. `top(x)` in the painter is where the wall ends: both giants have to look out between the buttons over the map.
- **A giant enemy elsewhere:** borrow a sheet named `raid_*` in `standIns` and leave the giant alone in its stage.

## Decisions
- **Giants wear raid art.** Display size comes from the sheet (`displaySize`, `bodyHeight`), so data alone is enough. All other sheets have the normal size.
- **Giants fight alone.** With friends, somebody or an HP bar is hidden ([Battle/Stage](../../src/client/Battle/Stage.luau), `home`). The planned stages with a giant and two guards were dropped for that.
- **Giants are immune to Poison.** With it, more HP made no difference to the starters, while teams without Poison won 0% at the asked power.
- **`damageCap` 0.1 and 0.08**, not lower: heroes with one large hit per move could not win at 0.06.
- **Doorstep is stunned by chains of 2.** 3 would almost never happen with the starters.
- **Names of phases, pulses and passives have no "!" at the end:** the battle adds one.
- The giants' moves have no staging in `Battle/Worlds` and play as the raid bosses' do. Holdfast's Ult plays the template `GROUND_QUAKE`.

## Touches
- [sprites.spec.luau](../../tests/content/sprites.spec.luau): a borrowed sheet may be a raid boss's, not only a mob's. The rule changed; the check that the sheet exists stays.
- [draw_arenas.py](../../tools/ui/draw_arenas.py): `LastRampart` in `NAMES`.
- [environments-and-hub.md](../02-visuals-and-audio/environments-and-hub.md) §3.3: one table row.
- Star chests: `frame_last_rampart` at 20; `title_last_rampart` and `skin_black_wolf_last_rampart` at 27. Power, levels and other rewards are unchanged.
- Ids to keep: all `rampart_*` mobs. Chapters 7 and 10 use `rampart_commander` as a speaker. No saved fields, no flags.

## Checked
100 battles each, starters on Auto; "other teams" are five more with 16 battles each.

| | Normal | Hard |
|---|---|---|
| Wins at the asked power | 97–100% | 99–100% |
| Wins at 75% of it | 0%, 6-6 20% | 0–10%, 6-6 30%, 6-9 24% |
| Rounds | 4.4–8.1 | 4.7–8.0 |
| Third star | 47–79% | 49–90% |

- `content/data`, `content/toolbox`, `content/story`, `content/arenas`, `content/sprites`, `client/stages`, `client/story`: all pass. `meta/stages` with the fairness test over all chapters: 33 passed.
- `selene` and `luau-lsp`: clean for the files above.
- Pictures looked at: all ten line-ups on a desktop, 6-5, 6-7 and 6-10 in action, the map on desktop and phone, two scenes.

Nobody has checked: Studio, a real phone, texts with children.

## Known problems and open questions
- **6-8 was a wall for one team** (Tidebreaker, Orange Fox Ninja, Yellow Flash, Jade Empress). Fixed: Wally has 100 DEF and takes 30% for his friends ([balance](./balance.md)).
- **Second star:** done for the middle team ([pacing](./pacing.md)).
- **Tiny still has horns and an axe** from the raid art, against his character. Waits for real sprites.
- **Giants with friends** need a change in `Stage.home`: without the extra step outwards (`GIANT_STEP`) a giant in slot 3 should clear PAUSE. Not tried.
