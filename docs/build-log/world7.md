# World 7: Capeline City

> **Date:** 2026-12-22 · **State:** built headlessly, looked at in renders, never run in Studio · **Design doc:** [worlds/capelinecity.md](../worlds/capelinecity.md)
>
> **Replaced since:** `hp`, `atk` and star goals were tuned again for many teams, and `power`, enemy levels and repeat rewards were raised, so the numbers for those below are old. See [balance](./balance.md) and, for what counts now, [pacing](./pacing.md).

## What it is
Chapter 7: ten stages, ten enemies (`capeline_*`), two bosses, scenes, a battle backdrop and a map. The enemies have small powers that help each other, so each stage asks whom to beat first. All data: no new engine code, no new sprites.

## Where it lives
| File | What it does |
|---|---|
| [Data/Story/CapelineCity.luau](../../src/shared/Data/Story/CapelineCity.luau) | Stages, scenes, battlefield rules, star goals, `hp` and `atk` of normal and Hard Mode |
| [Data/Worlds/CapelineCity.luau](../../src/shared/Data/Worlds/CapelineCity.luau) | Enemies, moves, passives, boss phases |
| [Battle/Worlds/CapelineCity.luau](../../src/client/Battle/Worlds/CapelineCity.luau) | Borrowed sheets and colours, staging, one tip per stage |
| [tools/ui/arenas/capelinecity.py](../../tools/ui/arenas/capelinecity.py) | Draws the backdrop into [Battle/Arenas/CapelineCity.luau](../../src/client/Battle/Arenas/CapelineCity.luau) |
| [Screens/Stages/Worlds/CapelineCity.luau](../../src/client/Screens/Stages/Worlds/CapelineCity.luau) | Paints the map |

## How to change it
- **Difficulty:** change `hp` and `atk` of the stage (normal and `hard` are separate lists), then `lune run tools/stage_check story 60` or `hard`, then `lune run tests/run meta/stages`. More `hp` makes the ROUNDS goals harder: check the third star's rate too.
- **A trick:** in `Data/Worlds`, then `lune run tests/run content/toolbox`. Hard Mode uses the same enemies, so check both lists.
- **Backdrop:** `python tools/ui/draw_arenas.py CapelineCity out=<folder>` writes the module and PNGs. Then `lune run tests/run content/arenas`.
- **Scenes:** `lune run tests/run story`.
- **Real sprites:** put the sheet in `SpriteData/<mob id>`, take its line out of `standIns` and set its `staging` anew.

## Decisions
- **Only one trick per enemy, seven of them passives.** Repeated from chapters 1 and 2: the launch (Boing, as Echo) and, in part, the healer (Coach Pep heals 4%, mainly Attack Up).
- **Headline's changing rules are Skills,** swapped by her phases (`capeline_headline_skill`, `_skill2`, `_skill3`), because a battlefield rule can't change during a fight.
- **Both bosses chase High Float,** which only Boing gives. So the plan "Boing first" is the same in both boss fights, and seen before the final one. They don't share a stage: two elites at once left no room for the friends they need.
- **The crowd cheers for both sides** (`capeline_crowd`, 20% for one turn). Number One gets a Shield on the same beat. A cheer for enemies only was rejected: extra enemy damage swings fights most.
- **Number One gets weaker in the last phase** (Defense Down on itself, HP held at 30%). The story asks for somebody exhausted, not for a rage.
- **Six old friends in three scenes,** because a scene holds 5 lines: three answer after 7-9, two before 7-10, one after it.
- **Headline's Skill clip shows a golden shield** in the borrowed sheet. It plays over her, not over the heroes, where it looked like they got a Shield.

## Touches
- **Speakers from other files,** used in the scenes of 7-9 and 7-10: `redwake_captain`, `duskveil_umbra`, `palebell_judge`, `railway_conductor`, `cursebound_headmaster`, `rampart_commander`. Renaming one breaks `content/story`.
- **Ids to keep:** `capeline_*`, battlefields `capeline_crowd` and `capeline_laundry`.
- **Cosmetics handed out:** `frame_capeline_city` (20 stars), `title_capeline_city` and `skin_tidebreaker_capeline` (27 stars), normal chests only. All other rewards, `power` and `level` are unchanged.
- **Shared file:** `"CapelineCity"` added to `NAMES` in [draw_arenas.py](../../tools/ui/draw_arenas.py).
- **Saved profile, flags, products:** none.

## Checked
`lune run tests/run <name>`, while others were editing the same folder:
- `story` 29 passed, `client/stages` 11, `client/battle` 23, `content/toolbox` 5, `content/data` 8, `content/arenas` 19, `content/story` 5.
- `meta/stages` 33 (with the fairness test of all story and Hard Mode stages), `content/sprites` 134, `content/liveops` 16.
- `luau-lsp`, `selene` and `stylua` are clean for the files above.

Starter team on Auto, 60 battles a stage (`low` is at 75% of the asked power):

| | Wins | Wins, low | Rounds | Third star |
|---|---|---|---|---|
| Normal 1 to 10 | 96–100% | 0–5% | 5.2–8.3 | 60–88% |
| Hard 1 to 10 | 100% | 0% | 4.8–8.3 | 58–85% |

Pictures looked at: the backdrop next to Harbor and Village; the Stages screen on desktop and phone; stage 7-5 and 7-10 in battle on desktop (Boing's launch, both chases, Headline's Attack and first Skill, Number One's Skill, Coach Pep's cheer, the crowd's pulse).

**Nobody has looked at:** Number One's Ult, last Skill and phases, Headline's later Skills, Hard Mode in pictures, battles on a phone, Studio, a real device.

## Known problems and open questions
- **COMBO goals don't work here.** The starters on Auto always reach 9 hits and almost never 10, so the chapter only uses ROUNDS and CHASES.
- **Second star in Hard Mode:** done for the middle team ([pacing](./pacing.md)).
- **Number One holds a sword** and Headline a sabre. They come with the borrowed sheets.
- **Headline's three Skills, her chase and Number One's Ult** play templates in poses cut from their borrowed sheets, until they have their own art ([battlelook](./battlelook.md)).
- Balance was measured with the starter team on Auto only; now with twelve teams ([balance](./balance.md)).
