# Pacing, Second Stars and Cliffs

> **Date:** 2026-12-23 · **State:** built headlessly, measured in simulation only, never played in Studio · **Design doc:** [modes-and-social.md](../01-gameplay/modes-and-social.md) §3.1, [progression-gear-pets.md](../01-gameplay/progression-gear-pets.md) §3.1, §3.2 and §3.5, [currency-and-sinks.md](../04-economy-and-liveops/currency-and-sinks.md) §3.2

## What it is
Players ran through chapters 3 to 8 in half the planned time and could rarely keep everybody standing on Auto. Chapters 3 to 10 now ask for more power, ordinary stages give the second star to an ordinary team, and the simulated player behaves more like a person. It replaces the numbers in [balance](./balance.md); the way of working there still counts.

## Where it lives
| File | What it does |
|---|---|
| [Data/Story](../../src/shared/Data/Story) | `power`, `level`, `hp`, `atk`, `star`, `repeats` of all ten chapters |
| [Data/Economy.luau](../../src/shared/Data/Economy.luau) | `LEVEL_CAP_GAIN`, `AWAKEN` |
| [Data/Worlds](../../src/shared/Data/Worlds) | Whom eight enemy Attacks aim at |
| [Data/WaveTrim.luau](../../src/shared/Data/WaveTrim.luau) | Written again by `tools/wave_tune` (9 lines) |
| [tests/lib/Panel.luau](../../tests/lib/Panel.luau) | 15 teams; new: Lucky, Dream, Sprint |
| [tools/economy_sim.luau](../../tools/economy_sim.luau) | The simulated player, targets, waiting times, `trace` |
| [tools/team_check.luau](../../tools/team_check.luau) | `*` marks a second star under 20% |
| [tools/need_check.luau](../../tools/need_check.luau) | New: the share of the power each team needs to win half its battles |

## How to change it
**When a chapter falls.** Change `power` in its file, then `level` with it, and `hp` and `atk` by about the same factor. Then:
```sh
lune run tools/team_check story 60 6            # one chapter, all 15 teams
lune run tools/need_check story 10 6            # who gets stuck
lune run tests/run meta/stages                  # the starters' limits
lune run tools/economy_sim 20 12 60 FREE        # 20 players, one to two minutes
lune run tools/economy_sim 20 12 60 FREE trace  # what each did every day
```
Use 20 players: with 10 the median of a chapter moves by up to 3 days by luck alone. Power must stay within what the starters reach at their level cap; `meta/stages` checks it.

**A second star that is too rare.** Lower `atk` and raise `hp`. If one enemy always knocks out the same hero, look at its aim first.

**A cliff** (a few percent of `atk` decide everything). All enemies aim at one hero. Give some of them `aim = "BACK"` or `"FRONT"`, then run `lune run tools/wave_tune`, since deep waves use the same enemies.

## Decisions
**The simulated player was wrong in four ways** and was corrected before tuning. It now:
- hatches and wears its best pet (it had none);
- tries a new stage at least once every day (before, only after 3% more power, so it could wait for weeks beside a stage it could win);
- tries other orders of the team;
- after four defeats at a stage puts somebody from the bench in.

With the old stages the corrected player won chapter 4 on day 12 instead of 5.5 and chapter 8 on day 23 instead of 20.5. Both rows are below.

**Power went up in chapters 3 to 10,** in Hard Mode in chapters 3 to 9. Players win at about 77% of the power asked.

| Chapter | Power before | Power now | Hard before | Hard now |
|---|---|---|---|---|
| 3 | 2,900–4,100 | 3,150–5,150 | 4,500–5,200 | 5,250–5,800 |
| 4 | 4,250–4,950 | 5,200–5,700 | 5,300–5,900 | 5,850–6,450 |
| 5 | 5,050–5,650 | 5,750–6,300 | 6,000–6,600 | 6,500–7,150 |
| 6 | 5,750–6,250 | 6,500–7,200 | 6,700–7,400 | 7,300–8,100 |
| 7 | 6,400–7,100 | 7,400–8,350 | 7,500–8,300 | 8,450–9,250 |
| 8 | 7,150–7,750 | 8,400–9,050 | 8,500–9,500 | 9,400–10,100 |
| 9 | 7,950–9,150 | 9,150–9,950 | 9,700–10,600 | 10,150–10,750 |
| 10 | 9,300–10,400 | 10,050–10,650 | unchanged | 10,800–11,800 |

- **Every chapter's boss gives +5 levels,** also chapter 1; chapter 10 gives 5 instead of 10. The end is still 80. Otherwise chapter 3 would ask more than starters have at their cap.
- **Awakening 4 and 5 ask for level 40 and 50** (were 45 and 60). Out of reach for 60 days was wrong: about 2,000 Shards piled up with nothing to buy. The chapter page now names the fourth after chapter 2 and the fifth after chapter 4; it works that out from `Economy`.
- **Repeats pay more** in chapters 3 to 6 (Gold / XP): 240/110, 290/130, 340/150, 380/165 (were 200/95, 250/115, 300/135, 350/155), since players stay longer.
- **Second star:** at least 20% for the median team at ordinary stages, 10% at bosses. New limit, not a test: `team_check` shows it.
- **A test rule changed.** The starters could win at most 50% at 75% of the power at every stage. A tank and a healer are the hardest team to beat, so that rule alone made the second star impossible for everybody else. It is now 50% at mid-bosses and bosses, 70% at ordinary stages, 65% at 8-7 and Hard 8-7. The 70% they must win at the full power is unchanged. They are measured with `Ladder.exact` now, at the power itself instead of the nearest step.
- **About 143 star goals** were set again, 28 of them with another kind.
- **Aims, new:** `BACK`: `cloudpeak_flick_attack`, `eclipse_bones_attack`, `railway_frost_attack`, `cursebound_smudge_attack`, `rampart_kettle_attack`. `FRONT`: `cloudpeak_flick_attack2` (also 85% damage instead of 110%), `railway_bat_attack`, `cursebound_coach_attack`.
- **Bug found:** a pet's hit as the battle starts woke sleeping enemies. Button Mouse, which everyone gets at 2-10, woke the three sleeping hunters of 4-7 and made it unwinnable. A pet's hits now leave Sleep and Freeze alone.

## Touches
- **Saved profile, ids, flags, Gems:** nothing. A unit above its cap or already awakened keeps what it has.
- **Not my files, small edits:** [Effects.luau](../../src/shared/BattleSim/Effects.luau) (`gentle` in the context, `breakStatuses` respects it), [Pets.luau](../../src/shared/BattleSim/Pets.luau) (sets it).
- **Tests changed:** [stages.spec](../../tests/meta/stages.spec.luau) (above), [roster.spec](../../tests/meta/roster.spec.luau) (new caps), [pets.spec](../../tests/battlesim/pets.spec.luau) (new test for sleepers).
- **Docs:** the three design docs, [CONTRACTS](../CONTRACTS.md) §1.2, [enemy-toolbox](../01-gameplay/enemy-toolbox.md), [quests-and-onboarding](../01-gameplay/quests-and-onboarding.md) §3.2, [Cursebound Academy](../worlds/curseboundacademy.md), notes in balance, progression, world3 to world10, ux and playthrough.

## Checked
**`economy_sim 20 12 60 FREE`,** median day a chapter is won:

| Chapter | 1 | 2 | 3 | 4 | 5 | 6 | 7 | 8 | 9 | 10 |
|---|---|---|---|---|---|---|---|---|---|---|
| Goal | | | 5–7 | 9–11 | 14 | 18–20 | 24 | 28–32 | 33–39 | 38–48 |
| Before, old player (10 players) | 1 | 1 | 2 | 5.5 | 11.5 | 12.5 | 17 | 20.5 | 37 | 41 |
| Before, corrected player | 1 | 1 | 3 | 12 | 14 | 17 | 18.5 | 23 | 34.5 | 42 |
| Now | 1 | 1 | 5 | 9.5 | 14 | 16.5 | 25 | 29 | 35 | 42 |
| Fastest to slowest now | 1 | 1–2 | 3–10 | 5–15 | 6–20 | 9–22 | 16–35 | 20–41 | 28–46 | 29–50 |
| Hard now | 4 | 6 | 17 | 19.5 | 24.5 | 31 | 41.5 | 48 | 52.5 | 11 of 20 not by day 60 |

- **Longest wait for a new stage, Hard included:** median 3 days, at most 4 for 19 of 20 players and 6 for one (before up to 19). For a new story stage 3 to 8 days (before up to 25). Without any new stage, star or wave: at most 1 day.
- **Income:** 10,025 Gems, 366,000 Gold by day 30. The other days are in currency-and-sinks §3.2; `TARGETS` in the tool follow them.
- **Awakening:** the third around day 18, the fourth around day 38, the fifth for the whole team between day 46 and 60 for about half the players.

**`team_check`, 100 battles** (before: 60 battles, 12 teams):

| | Normal before | Normal now | Hard before | Hard now |
|---|---:|---:|---:|---:|
| Weakest team, hardest stage | 55% | 55% (10-7) | 48% | 54% (2-2) |
| Median team, hardest stage | 91% | 98% | 83% | 98% |
| Ordinary stages with second star at 10% or less | 19 | 0 | 23 | 0 |
| ... of them at 0% | 10 | 0 | 16 | 0 |
| ... under 20% | 28 | 1 (3-1, 18%) | 31 | 0 |
| Second star, middle ordinary stage | 27.5% | 57.5% | 22% | 61% |
| Second star, hardest boss | 11% | 16% (7-5) | 8% | 25% |
| Rounds, average | 4.8 | 4.3 | 5.0 | 4.4 |

**Cliffs, `need_check`,** share of the power for half the wins, middle / weakest team:

| | 8-4 | 8-7 | Hard 8-4 | Hard 8-7 |
|---|---|---|---|---|
| Before | 78 / 97 | 80 / 99 | 78 / 99 | 88 / 99 |
| Now | 77 / 92 | 69 / 84 | 78 / 97 | 69 / 78 |

- **Still holds:** `story_check` 64–93% in all 42 episodes; `trial_check solve` solves every trial; `wave_tune check 40` 80% on average; `margin_check` 60–62% blind, 67–72% sensible.
- **Tests:** `meta/`, `content/`, `battlesim/`, `server/`, `client/units`, `stages`, `battle`, `story`, `raid` pass. `luau-lsp`, `selene`, `stylua` clean. The other client files were not run for this work.
- **Nobody has checked:** real players, Studio, play by hand beyond `skill_gap`.

## Known problems and open questions
- **Median wins went up to 98% and more** at the power asked, because the second star needs softer hits. The pressure lies below the power asked, where players really play.
- **Chapter 6 falls on day 16.5,** goal 18 to 20. Not tuned further; more `power` in 6-1 to 6-10 is the place.
- **One player in twenty waited 6 days for a new stage.** Slowest stages: 10-5, 7-5, 9-10, 8-3, 5-5, 4-10, 7-2, 7-8, 7-9.
- **8-4 is still steep** for teams without a tank: 4% `atk` moves the weakest team from 58 to 92%. Granny's one big hit and luck with Sleep.
- **3-1 gives the second star in 18%.**
- **Heavy players** (45 battles a day) win chapter 10 on day 14 to 23 (median 17.5) and are at level 80 around day 53.
- **Without grades** 2 of 6 players needed more than 60 days for chapter 10.
- **Foxtide stays the weakest team** (86 to 98% per chapter); by hand it gains nothing in 7-5 at 80% power.
