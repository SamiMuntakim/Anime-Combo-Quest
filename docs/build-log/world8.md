# World 8: Cloudpeak Tournament

> **Date:** 2026-12-22 · **State:** built headlessly, looked at in renders, never run in Studio · **Design doc:** [cloudpeaktournament.md](../worlds/cloudpeaktournament.md)
>
> **Replaced since:** `hp`, `atk` and star goals were tuned again for many teams, and `power`, enemy levels and repeat rewards were raised, so the numbers for those below are old. See [balance](./balance.md) and, for what counts now, [pacing](./pacing.md).

## What it is
Chapter 8 of the story: ten stages in normal and Hard Mode, ten enemies, two bosses that charge up, scenes, a battle backdrop and a map picture. It replaces the placeholder made of chapter 2's enemies.

## Where it lives
| File | What it does |
|---|---|
| [Data/Story/CloudpeakTournament.luau](../../src/shared/Data/Story/CloudpeakTournament.luau) | Stages, battlefield rules, scenes, star goals, `hp` and `atk`, chests |
| [Data/Worlds/CloudpeakTournament.luau](../../src/shared/Data/Worlds/CloudpeakTournament.luau) | Enemies and moves |
| [Battle/Worlds/CloudpeakTournament.luau](../../src/client/Battle/Worlds/CloudpeakTournament.luau) | Borrowed art, staging, tips |
| [cloudpeaktournament.py](../../tools/ui/arenas/cloudpeaktournament.py) | Draws [Battle/Arenas/CloudpeakTournament.luau](../../src/client/Battle/Arenas/CloudpeakTournament.luau) |
| [Stages/Worlds/CloudpeakTournament.luau](../../src/client/Screens/Stages/Worlds/CloudpeakTournament.luau) | The picture behind the chapter's map |

## How to change it
- **Harder or easier:** `hp` and `atk` of the stage, then `lune run tools/stage_check story` (or `hard`) and `lune run tests/run meta/stages`.
- **A boss's rhythm:** warm-up and blast both have `cooldown = 3`, and the Ult's `initialCooldown` is one more than the Skill's. Keep it so, or the blast comes without its warm-up. A boss with a new phase starts the count again.
- **How much a spoiled blast loses:** `amount` of the warm-up's Attack Up, against `mult` of the blast.
- **The backdrop:** `python tools/ui/draw_arenas.py CloudpeakTournament out=<folder>`, then `lune run tests/run content/arenas`.
- **The map:** `lune run tools/ui/preview/render Stages rich params=stageId:s8-03 out=<folder>`. The gong stands in the only gap between the buttons and the stones.

## Decisions
- **The charge is a status, not a counter.** Attack Up shows an icon, and losing a turn already runs it out. No engine change was needed.
- **Chains interrupt** through `onChained` with a Stun on the boss itself (`scope = "SELF"`). One chase is enough for Comet, two for Zenith. Stun immunity limits it to every other turn.
- **Hum's countdown is `onTurns`,** because only elites may have a Skill.
- **Zenith borrows Doc Brine, a normal mob's sheet.** The plan was elite sheets for bosses. None of the four shows an old fighter: two axe men, a pirate captain, a masked swordsman. To follow the plan, change `sheet` of `cloudpeak_master` to `duskveil_umbra`, pick other colours than Comet's, and take `NO_HEAL` out of his staging.
- **His sheet's healing effect is hidden** in his staging (`NO_HEAL`): green crosses under the heroes looked like a heal. His Ults are the template `BEAM_WAVE_FINISHER`, each bigger than the last ([battlelook](./battlelook.md)).
- **Zenith fights alone:** a duel for the final, and every chain of the player lands on him. A line-up with friends was not tried.
- **Zenith's lines are 55% and 27%.** At 65% the first blast was almost never seen.
- **Passive names have no "!":** the battle adds one.
- Kept: every `power`, `level`, resource and gear reward.

## Touches
- `CloudpeakTournament` in `NAMES` of [draw_arenas.py](../../tools/ui/draw_arenas.py).
- Chests: `frame_cloudpeak_tournament` at 20 stars, `title_cloudpeak_tournament` and `skin_orange_fox_ninja_cloudpeak` at 27.
- Speakers from other chapters: `redwake_captain`, `duskveil_umbra`, `capeline_first`.
- Ids that must never change: `cloudpeak_*` mobs and moves; battlefields `cloudpeak_edge`, `cloudpeak_snacks`, `cloudpeak_gong`. Saved fields and flags: none.

## Checked
On 2026-12-22, while seven others were editing the same folder.
- `lune run tests/run`: `story` 29 passed, `client/stages` 12, `content/arenas` 19, `content/toolbox` 5, `content/data` 8.
- `meta/stages`: the fairness test passes for all chapters, normal and hard. One other test failed, "waves stay fair up to 60"; waves use none of these enemies.
- `content`: 241 passed, 2 failed, both outside this chapter: `rampart_stomper` borrows `raid_redmoon`, and Gems are paid by a source `liveops` doesn't expect.
- `luau-lsp`, `selene` and `stylua` are clean for the four files written by hand.
- `client/battle`: 23 passed.
- Starter team on Auto, 200 battles at the asked power (the last column: 20 battles at 75% of it):

| Stage | Wins | Rounds | Nobody lost | Third star | Wins at 75% |
|---|---|---|---|---|---|
| 8-1 | 97% | 6.2 | 35% | 87% | 0% |
| 8-2 | 94% | 4.7 | 46% | 80% | 0% |
| 8-3 | 93% | 5.8 | 58% | 86% | 0% |
| 8-4 | 100% | 5.3 | 89% | 70% | 45% |
| 8-5 | 100% | 6.8 | 57% | 57% | 0% |
| 8-6 | 91% | 5.9 | 36% | 91% | 0% |
| 8-7 | 94% | 8.3 | 50% | 73% | 0% |
| 8-8 | 97% | 5.5 | 66% | 43% | 0% |
| 8-9 | 98% | 6.5 | 51% | 87% | 0% |
| 8-10 | 94% | 8.1 | 62% | 83% | 0% |
| Hard, all ten | 88–99% | 4.8–9.0 | 28–72% | 50–93% | at most 25% |

- In those battles Zenith was interrupted 1.9 times a fight and Comet 0.6 times.
- Looked at: battle pictures of stages 3, 4, 5, 7, 9 and 10 on desktop and 6 on a phone, the map on both, the backdrop next to Harbor, Village and Colosseum.

**Nobody has checked:** Studio, a real phone, how the texts work with children, or the fights with a team chosen by hand.

## Known problems and open questions
- **Comet has a sword on screen** while his texts say fists.
- **`COMBO` goals above 9 hits are out of reach for the starters** here, so only stage 6 uses one (9).
- **8-4 is still steep:** 4% more or less enemy `atk` moves the weakest team between 58 and 92%. Granny's one big hit and luck with Sleep decide it ([pacing](./pacing.md)).
- **Hard 8-7** is no cliff any more: the weakest team wins half its battles at 78% of the power, before at 99% ([pacing](./pacing.md)).
- **The clip timing was seen as single pictures only.** Watch the hits of `cloudpeak_comet_ult` and `cloudpeak_comet_chase` in Studio.
