# World 5: Cursebound Academy

> **Date:** 2026-12-22 · **State:** built headlessly, looked at in rendered pictures, never run in Studio · **Design doc:** [curseboundacademy.md](../worlds/curseboundacademy.md)
>
> **Replaced since:** `hp`, `atk` and star goals were tuned again for many teams, and `power`, enemy levels and repeat rewards were raised, so the numbers for those below are old. See [balance](./balance.md) and, for what counts now, [pacing](./pacing.md).

## What it is
Chapter 5, normal and Hard: ten enemies, 17 moves, ten stages with three battlefield rules, two bosses with phases, story scenes on six stages, a battle backdrop and a painted map. The Editor speaks for the first time.

## Where it lives
| File | What it does |
|---|---|
| [Data/Story/CurseboundAcademy.luau](../../src/shared/Data/Story/CurseboundAcademy.luau) | Stages, scenes, star goals, `field` rules, `hp` and `atk`, chest cosmetics |
| [Data/Worlds/CurseboundAcademy.luau](../../src/shared/Data/Worlds/CurseboundAcademy.luau) | Enemies and moves |
| [Battle/Worlds/CurseboundAcademy.luau](../../src/client/Battle/Worlds/CurseboundAcademy.luau) | Borrowed art and colours, staging, a tip per stage |
| [curseboundacademy.py](../../tools/ui/arenas/curseboundacademy.py) | Draws the backdrop, writes [Battle/Arenas/CurseboundAcademy.luau](../../src/client/Battle/Arenas/CurseboundAcademy.luau) |
| [Screens/Stages/Worlds/CurseboundAcademy.luau](../../src/client/Screens/Stages/Worlds/CurseboundAcademy.luau) | The map behind the road |

## How to change it
- **Difficulty:** change `hp` and `atk` of a stage (normal and `hard` have their own), then `lune run tools/stage_check story`, `lune run tools/stage_check hard`, `lune run tests/run meta/stages`. Fairness is steep here: 10% more `atk` can turn 100% wins into 70%.
- **A trick or a phase:** the enemy's passive in the Worlds file, then `lune run tests/run content/toolbox`. Say it again in the stage's `text` and in `tips`: on a stage with a field, the stage screen shows the rule instead of `text`.
- **The backdrop:** edit the Python file, then `python tools/ui/draw_arenas.py CurseboundAcademy out=<folder>` and `lune run tests/run content/arenas`.
- **The map:** `lune run tools/ui/preview/render Stages everything params=stageId:s5-10 out=<folder>`. The clock and the gate sit in gaps between the stones; keep them there.

## Decisions
- **Blot protects the Smudges** (`protects`, 0.5) instead of the other way round. The story's mistake is also the way to win.
- **"A rule of their own per phase" is a new Skill plus an effect.** A battlefield rule can't change during a fight.
- **The closed classroom** is `ultFrom = 3` and `longChain = { from = 2, bonus = 0.3 }`. It comes in stage 4 first, so stage 10 isn't the first time. From 2 and not 3, because the starters' chains are short.
- **Its name is "Closed Class"**: "Closed Classroom" ran over the edge of the button on the stage screen.
- **Star goals changed** from the placeholders to what the real fights can reach. Power, levels and resource and gear rewards are untouched.
- **`atk` is about 5 to 15% below the point where the starters begin to lose**, so that other teams have a chance too.
- **Nix is pale blue**, because Madam Midnight borrows the same sheet in chapter 4.

## Touches
- Shared files: `tools/ui/draw_arenas.py`, "CurseboundAcademy" added to `NAMES`.
- Chests: `frame_cursebound_academy` at 20 stars, `title_cursebound_academy` and `skin_limitless_frost_cursebound` at 27.
- Ids to keep: all `cursebound_*` mob, move and field ids. Stage ids are the skeleton's `s5-01` to `h5-10`.
- Saved profile fields and flags: none.

## Checked
- Starters on Auto, 100 battles a stage, normal and Hard: 96–100% wins at the asked power, 4.2–8.1 rounds. At 75% of it: 0–35% (20 battles). Second star 34–96%.
- Third star 42–100%. Five of twenty are above 95%: `s5-04`, `s5-05`, `h5-04`, `h5-05`, `h5-07` (the starters' longest chain is almost always exactly 9 hits), and none below 40%.
- Both phases of both bosses began in every measured fight (40 each), and every trick with an event showed up.
- `lune run tests/run`: `story` 29, `client/stages` 12, `client/battle` 23, `content/arenas` 19, `content/toolbox` 5, `content/story` 5, `content/data` 8: all pass. `meta/stages`: all 33 tests pass; the run also counted `arenas.spec` as failed to load while somebody was editing, and it passed on its own later.
- `luau-lsp`, `selene`, `stylua`: clean for the four Luau files written by hand.
- Looked at: the map (desktop, phone), the backdrop beside Harbor and Village, and moments of stages 5, 8 and 10 in battle.

Nobody has checked: Studio, a real phone, how the drifting ink looks in motion. No picture was taken of the bosses' later Skills or Blot's Ult, nor of the scenes on screen (`client/story` checks that their text fits).

## Known problems and open questions
- **A team without a tank has a harder time where Nodd and long fights are.** Shrine Tyrant, Crimson Crow, Jade Empress and Limitless Frost on Auto, at the asked power, won about 60% of `s5-01`, 24% of `h5-01`, and 60–65% of `s5-08` and `h5-08`. Fixed in [balance](./balance.md) (60% or more now). The old advice: lower `atk` there, but `s5-01` breaks the 50% rule at 75% power already at `atk` 3.0. Or lower the `chance` of `cursebound_pupil_attack`.
- **Extra Laps is hardly seen with the starters on Auto**: their chains end for lack of a link, not of a chaser.
- **Smudge looks like a masked person, not a blob**, until it has its own sprite. The real blobs are in the backdrop.
