# Story balance for every team

> **Date:** 2026-12-22 · **State:** built headlessly, measured on Auto, never played in Studio · **Design doc:** [modes-and-social.md](../01-gameplay/modes-and-social.md) §3.1, [currency-and-sinks.md](../04-economy-and-liveops/currency-and-sinks.md) §3.2

## What it is
Chapters 1 to 10, normal and Hard, had been tuned with the four starters only, and other sensible teams lost up to every battle at the power asked. All 200 stages are now tuned against twelve teams. Late levels and awakenings cost more, because easier stages would have sent players through the story too fast.

## Where it lives
| File | What it does |
|---|---|
| [tests/lib/Panel.luau](../../tests/lib/Panel.luau) | The twelve teams. `quick` marks the four the test plays |
| [tools/team_check.luau](../../tools/team_check.luau) | Every stage at exactly its power: worst and median team, stars, rounds, wins per team. `TARGET` holds the limits |
| [tests/lib/Ladder.luau](../../tests/lib/Ladder.luau) | New `Ladder.exact(units, power)`: a team of exactly that power |
| [tools/skill_gap.luau](../../tools/skill_gap.luau) | New mode `stage`: Auto against thinking ahead, in real stages |
| [Data/Story](../../src/shared/Data/Story) | `hp`, `atk`, star goals, and an enemy's own share of HP: `{ id = "...", hp = 0.65 }` |
| [Data/Economy.luau](../../src/shared/Data/Economy.luau) | `LEVEL_LATE*`, `LEVEL_*_LATE*`, `AWAKEN` |
| [Data/WaveTrim.luau](../../src/shared/Data/WaveTrim.luau) | Written again by `tools/wave_tune` |

## How to change it
**A stage.** Try numbers without touching the file, then write them down (the factors multiply what is there):
```sh
lune run tools/team_check story 60 6 s6-08.hp=1.2 s6-08.atk=0.9
lune run tools/team_check hard 100 6          # 60 battles is too few near a limit
lune run tools/stage_check story              # the starters, and the same at 75% power
lune run tests/run meta/stages
```
Enemies hit the same hero until they fall, so a stage tips over: 10% more `atk` can turn 95% wins into 40%. If one team stands out, look for the enemy that beats it and give that one less HP, before lowering the stage.

**An enemy.** The numbers in `Data/Worlds` change both modes, the deep waves and Hero Stories that use it. Run `team_check` for the chapter in both modes, then `lune run tools/wave_tune`.

**The pace.** Late level costs in `Economy`, then `lune run tools/economy_sim 10 12 60 FREE`. The costs are repeated in `tests/meta/roster`, progression-gear-pets.md §3.1 and currency-and-sinks.md §3.2.

**A new unit.** Put it into a team of `Panel` and run `team_check` for all chapters.

## Decisions
- **Targets:** median team 85% and weakest team 55% on normal, 75% and 45% on Hard; third star 35 to 95% for the median team. No stage was left as an exception, so no text had to explain one.
- **Equal power, not equal level.** Recommended power is what the player sees. Summoned units reach it at a lower level.
- **`power`, `level` and rewards are unchanged,** and so are all units.
- **The starters' rule stays:** at least 70% at the power asked, at most 50% at 75% of it. It is the lower limit for how easy a stage can get, and why the starters win with 77 to 93% of the power.
- **Four worlds' enemies changed,** because stage numbers alone could not help:

| Enemy | Before | Now |
|---|---|---|
| Wally `rampart_brick` | DEF 120, takes 40% for friends | DEF 100, 30% |
| Headline `capeline_headline` | Skill at once, Attack at anyone; Sleep 35%; Chase 55% | Skill from her 2nd turn, Attack at the front; Sleep 25%; Chase 40% |
| Granny Plum `cloudpeak_granny` | Attack 95% on one hero | 50%, and 25% on the neighbours; the stage's `atk` is higher |
| Hush `blank_bubble`, Angle `blank_ruler` | Attack 75%, 85% | 65%, 70% |

- **About 119 star goals changed:** values, and a few kinds. The starters' chains always end at 9 hits, so goals of 10 or more hits ask for another team.
- **Late levels start at 22 instead of 30** and rise faster (`450 + 45` XP and `1,300 + 135` Gold per level instead of `430 + 14` and `1,050 + 40`). Awakening costs 25/100/250/350/450 Shards instead of 25/50/100/200/300. Session 1 and the first awakening are untouched.
- **Rejected:** steeper costs from level 20 (400/45 XP, 1,200/135 Gold) put chapters 3, 5 and 7 on day 3, 14 and 21, but left some players without a new chapter for up to 20 days.

## Touches
- **Saved profile, ids, flags:** nothing. Units already above level 22 keep their level.
- **Tests changed:** [roster.spec](../../tests/meta/roster.spec.luau) expects the new cost of level 1 to 30 and reads `LEVEL_LATE`; [stages.spec](../../tests/meta/stages.spec.luau) has a new test: the four `quick` teams, 10 battles a stage, each above 20%, and 75% on average per chapter.
- **`tools/wave_tune`** uses `Ladder.exact` instead of its own copy.
- **Docs:** the design docs above, [progression-gear-pets.md](../01-gameplay/progression-gear-pets.md), the pages of [The Last Rampart](../worlds/lastrampart.md), [Capeline City](../worlds/capelinecity.md), [Cloudpeak](../worlds/cloudpeaktournament.md), [Cursebound Academy](../worlds/curseboundacademy.md), and a note in the older entries whose numbers this replaces.

## Checked
All on Auto unless it says otherwise.
- **`team_check`, 100 battles per team and stage:**

| | Before | Now |
|---|---|---|
| Stages that miss a target for wins | about 175 of 200 | 0 |
| Normal: lowest weakest team, lowest median | 0%, 0% (8-3) | 55% (9-7), 94% |
| Hard: lowest weakest team, lowest median | 0% | 45% (h7-07), 84% |
| Third star, median team | | 38–96% normal without chapter 1, 57–97% Hard |

- **`stage_check`, starters, 40 battles:** at least 92% on normal, 82% on Hard.
- **`skill_gap stage 30 0.8`,** Auto > thinking ahead, for Starters, Summons, Foxtide:

| Stage | Starters | Summons | Foxtide |
|---|---|---|---|
| s4-10 | 60 > 93 | 50 > 87 | 0 > 0 |
| s5-07 | 0 > 0 | 80 > 87 | 0 > 0 |
| s6-06 | 93 > 100 | 87 > 97 | 70 > 80 |
| s7-05 | 87 > 60 | 57 > 97 | 0 > 17 |
| s8-10 | 0 > 97 | 100 > 100 | 83 > 100 |
| h9-05 | 93 > 100 | 77 > 87 | 0 > 13 |
| s9-10 | 77 > 93 | 80 > 97 | 3 > 53 |
| s10-07 | 87 > 100 | 100 > 100 | 3 > 57 |

  h6-06, s10-07, s1-10 and 10-8 got small changes after this.
- **`wave_tune check 40`:** 80% on average, 52% (wave 70) to 100%.
- **`raid_check`** fits the documented aims; **`trial_check`:** every trial can be solved. Neither needed a change.
- **`economy_sim`, 10 free players, 12 battles a day:** chapters 3, 5, 7 and 10 on day 2, 11–12, 17 and 41 (median); 10,260 Gems and 412,000 Gold by day 30.
- **Tests:** `meta/` 339, `content/` 258, `server/` 124, `client/` 351 (over 13 minutes): all pass.
- `luau-lsp` and `selene` are clean on `src`; `stylua` on all files above.
- **Nobody has checked:** real players, Studio, or whether the new star goals are fun.

## Known problems and open questions
- **Chapters 3 to 8 still come early:** chapter 3 on day 2 to 4 (goal 5 to 7), chapter 5 on day 6 to 16 (goal 13 to 15), chapter 7 around day 17 (goal 22 to 26). A summoned team needs far less than an ordinary one, and pulls differ. More cost mostly hits the unlucky. The clean fix is more `power` in chapters 3 to 7, then tuning again.
- **Awakening 5 and level 60 are out of reach within 60 days** at 12 battles a day. If that is too slow, lower the fifth tier in `AWAKEN`.
- **Heavy players** (45 battles a day) finish chapter 10 on day 10 to 20. `REPEATS_FULL` and `REPEATS_HALF` are the brake.
- **One of the ten simulated players didn't finish chapter 10 in 60 days.**
- **Foxtide is the weakest team** (Tidebreaker, Orange Fox Ninja, Yellow Flash, Jade Empress; no tank, many small hits): 80 to 94% per chapter. High DEF hurts it most. By hand it gains little in 4-10 and 5-7.
- **Playing Headline (7-5) by "thinking ahead" is worse than Auto for the starters.** Either the search is too short or Auto suits her; not looked into.
- **Second star:** at the bosses 11 to 87% for the median team, except normal 4-10 (9%). 40 ordinary stages are at 10% or less, 23 of them at 0%, on Auto; not worked on. `team_check` prints the rate; lower `atk` there first, but watch the starters' limit at 75% power.
- **A little above the power asked a team can do worse:** the lists of who is hit first shift. Seen in h8-10, where Mythics fell to 18% at 107% power; 8-7 Embers 53% at 103%.
