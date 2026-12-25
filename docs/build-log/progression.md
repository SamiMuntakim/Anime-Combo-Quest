# Progression for ten chapters

> **Changed 2026-12-25:** Refined, Masterwork and Astral are now called Rare, Epic and Legendary. The item ids stayed. See [power systems §5](../01-gameplay/power-systems.md).

> **Date:** 2026-12-22 · **State:** built headlessly, looked at in desktop renders, never run in Studio · **Design doc:** [progression-gear-pets.md](../01-gameplay/progression-gear-pets.md), [currency-and-sinks.md](../04-economy-and-liveops/currency-and-sinks.md)
>
> **Replaced since:** late level costs start at level 22, awakening costs 25/100/250/350/450 Shards, and the stages have other `hp` and `atk`. The days, Gold and levels measured below are from before that; the same goes for the level cap (every chapter gives 5 now) and the level for awakening 4 and 5 (now 40 and 50). The current numbers are in [pacing](./pacing.md).

## What it is
The power curve that carries the story from 2 to 10 chapters over about 40 to 50 days. The story raises the level cap from 30 to 80, units awaken up to 5 times, gear has a fourth quality (`ASTRAL`), raids a fourth difficulty (`ULTRA`), and Infinite Waves stay winnable past 60. Chapters 3 to 10 have their real power, enemy levels and rewards, but placeholder enemies and texts.

## Where it lives
| File | What it does |
|---|---|
| [Data/Economy.luau](../../src/shared/Data/Economy.luau) | `LEVEL_CAP_START`, `LEVEL_CAP_GAIN`, `LEVEL_*_LATE*` (costs past 30), `AWAKEN`, `AWAKEN_SKILL`, `AWAKEN_TOP_STATS`, `SALVAGE_ORE` |
| [Meta/Upgrades.luau](../../src/shared/Meta/Upgrades.luau) | `levelCap(p)`, `nextCap(p)`, `levelCost`, `gearCost(defId, level)`, `awakenLevel(unit)`, `canAwaken(p, unitId)`. Server and screens both use these |
| [Domains/Roster.luau](../../src/shared/Meta/Domains/Roster.luau), [Domains/Gear.luau](../../src/shared/Meta/Domains/Gear.luau) | The actions. New error `AWAKEN_LEVEL` |
| [Content/Awakening.luau](../../src/shared/Content/Awakening.luau), [Content/Snapshot.luau](../../src/shared/Content/Snapshot.luau) | What tiers 4 (Skill) and 5 (stats) do in battle |
| [Data/Gear.luau](../../src/shared/Data/Gear.luau) | `ASTRAL`; items `weapon_astral`, `charm_hp_astral`, `charm_def_astral`; `Gear.QUALITIES`, worst first |
| [Data/Raids.luau](../../src/shared/Data/Raids.luau) | `ULTRA`, `Raids.drop(boss, difficulty)` |
| [Data/Stages.luau](../../src/shared/Data/Stages.luau) | Waves: `LONG_ROAD`, `ASTRAL_WAVE`, `waveGear` |
| [Data/Story](../../src/shared/Data/Story) | `power`, `level`, `hp`, `atk` and rewards of the eight new worlds |
| [Screens/Units](../../src/client/Screens/Units) | `LevelTab` says what raises the cap, `AwakenTab` lists 5 tiers, `Bag` upgrades gear |
| [Ladder.luau](../../tests/lib/Ladder.luau) | An ordinary free player as one number, now up to 90. Steps 1–40 are unchanged; from 41, level = step − 10 |
| [economy_sim.luau](../../tools/economy_sim.luau), [raid_check.luau](../../tools/raid_check.luau), [stage_check.luau](../../tools/stage_check.luau) | Pacing and income, raids, stages (`stage_check` itself is unchanged) |

## How to change it
Run from the repo root.

**Write a chapter.** Keep each stage's `power` and `level`: they are what the pacing rests on. Replace name, text, enemies and star goal, then change `hp` and `atk` until the stage is fair:
```sh
lune run tools/stage_check story    # and: hard
lune run tests/run meta/stages
```
The test wants at least 70% wins on Auto at the asked power and at most 50% at 75% of it. Power must rise from stage to stage, and Hard Mode must ask more than the same normal stage.

| Chapter | Power | Hard Mode | | Chapter | Power | Hard Mode |
|---|---|---|---|---|---|---|
| 3 | 2900–4100 | 4500–5200 | | 7 | 6400–7100 | 7500–8300 |
| 4 | 4250–4950 | 5300–5900 | | 8 | 7150–7750 | 8500–9500 |
| 5 | 5050–5650 | 6000–6600 | | 9 | 7950–9150 | 9700–10600 |
| 6 | 5750–6250 | 6700–7400 | | 10 | 9300–10400 | 10800–11800 |

**Change the pace.** Raise or lower `power` (with `hp`, `atk`), or the late level costs. Then:
```sh
lune run tools/economy_sim 5 12 60 FREE    # players, battles a day, days, cohort; about a minute per player
```
It prints income next to `TARGETS` and the day each chapter was won next to `CHAPTER_DAYS`. Targets live in the tool and in currency-and-sinks.md §3.2: change both.

**Change the cap.** Edit `LEVEL_CAP_GAIN` (one number per chapter). Nothing is stored. Run `lune run tests/run meta/roster` and `client/units`.

**Add a gear quality.** `Data/Gear` (stats, items, `QUALITIES`), `GearQuality` in `Meta/Types`, `SALVAGE_ORE`, `GEAR_WORTH` in `Data/Auction`, the tone in `UI/Tiles`, `Auction/Filters`. Run `lune run tests/run content/` and `client/auction`.

**Change raids.** `lune run tools/raid_check`: four players of the intended strength should reach about 100% of the boss's HP.

## Decisions
- **The cap comes from the save, by one function.** `Economy.LEVEL_CAP` is gone; use `Upgrades.levelCap(p)`. Chapters 2–9 give 5 each, chapter 10 gives 10. Only normal chapters count.
- **Tiers 4 and 5 need level 45 and 60** besides Shards and Gold, so Shards saved up early don't skip the curve. Tier 5 adds 5% stats: with more, chapters 8 and 9 became a wall before it and trivial after.
- **A Skill without numbers** (only `crimson_crow`) gets a Shield of 10% max HP at tier 4.
- **Astral drops from chapter 5, wave 110 and Ultra**; upgrades cost twice as much.
- **Waves up to 60 are unchanged**, rewards too. After 60 enemy levels climb 3 per 5 waves instead of 3 per 4, and rewards grow 25% per 10 waves, up to five times.
- **Gold target: 410,000 by day 30.** It was 130,000 before this work (240,000 in the interim). See below.
- **The wave-75 test** now measures at ladder step 40, the old `Ladder.TOP`, because `TOP` moved to 90.

### Where the Gold comes from
Free player, 12 battles a day, `economy_sim`:

| Source | 30 days | 60 days |
|---|---:|---:|
| Story, first wins and repeats | 212,000 | 378,000 |
| Quests | 128,000 | 227,000 |
| Star chests | 58,000 | 127,000 |
| Summon duplicates | 10,000 | 26,000 |
| Waves | 6,000 | 39,000 |

The rise over the old game is the eight new chapters: first wins, chests, and repeats that pay up to 550 Gold a win instead of 100. It is meant to be spent on levels past 30: of 407,000 Gold earned by day 30, about 24,000 is left. A reading of 553,000 during the work was most likely taken before tuning was finished; it could not be reproduced for free players (restricted VIP players do earn about 569,000). To lower it, change `repeats` in the story files first, then the late level costs by the same share.

## Touches
- **Saved profile:** no new fields. `awakening` may now be 0–5. Old saves with units above the cap can't exist (the old cap was 30).
- **Ids that must never change:** the three `*_astral` gear ids, `ULTRA`.
- **Free Gems:** normal bosses of chapters 3–10 pay 50 (middle) and 100 (last; 300 in chapter 10).
- **Arena:** [Domains/Arena.luau](../../src/shared/Meta/Domains/Arena.luau) bots now grow to about 14,100 power.
- **Auction:** [Data/Auction.luau](../../src/shared/Data/Auction.luau) prices Astral at 5,000 and doubles the worth of its upgrades; [Goods](../../src/client/Screens/Auction/Goods.luau) and [Filters](../../src/client/Screens/Auction/Filters.luau) list it.
- **Raid:** [Domains/Raid.luau](../../src/shared/Meta/Domains/Raid.luau) pays through `Raids.drop`; [Hall](../../src/client/Screens/Raid/Hall.luau) and [Pay](../../src/client/Screens/Raid/Pay.luau) show four cards.
- **Sounds:** `awaken` (AwakenTab), `levelcap` (LevelTab, when the unit reaches its cap), `breakthrough` (Bag, when an item reaches +10). `view.cheer(cue?)` in [Parts.luau](../../src/client/Screens/Units/Parts.luau) plays `levelup` without a cue.
- **Small edits in shared files:** [Ready.luau](../../src/client/App/Ready.luau) and [Battle/Tips.luau](../../src/client/Screens/Battle/Tips.luau) ask `Upgrades.canAwaken`; [Text.luau](../../src/client/App/Text.luau) got `AWAKEN_LEVEL`; [Tiles.luau](../../src/client/UI/Tiles.luau) the Astral tone and a fourth mark; [Meta/Types.luau](../../src/shared/Meta/Types.luau) the quality; comments in [State/Raid.luau](../../src/shared/Meta/State/Raid.luau); wave pay and the raid table in [modes-and-social.md](../01-gameplay/modes-and-social.md).
- **Tests changed:** `tests/meta/` roster, stages, raid; `tests/content/` economy, liveops (Gem budget now covers story up to chapter 7 of 10); `tests/client/` units, auction (an expected "+4" became "+5" because the preview market changed); `tests/server/auction` (12 shelves, 4 weapons).

## Checked
- `lune run tests/run` for `meta/` (324), `content/` (243), `server/` (119), `client/units` (15), `client/raid` (9), `client/auction` (12), `client/arena` (13), `client/stages` (11): all pass. The full suite and `scripts/check.sh` were not run.
- `luau-lsp`, `selene` and `stylua` report nothing in these files.
- `economy_sim 5 12 60 FREE`, middle player:

| Chapter | 1 | 2 | 3 | 4 | 5 | 6 | 7 | 8 | 9 | 10 |
|---|---|---|---|---|---|---|---|---|---|---|
| Day won | 1 | 3 | 4 | 8 | 9 | 15 | 28 | 29 | 35 | 39 |
| Hard Mode | 5 | 7 | 10 | 13 | 21 | 24 | 32 | 34 | 40 | 50 |

  An earlier run with 14 players: 1, 3, 5, 8, 13, 17, 25, 26, 32, 40.
- Free Gems by day 30: 10,180 to 10,296. The target is 9,500 ±10%, so at most 10,450.
- Ultra raids: four players at chapter 9 strength reach 96–104% of a boss.
- Waves 61–200: 62–91% wins at the asked power, averaged over ten waves.
- Units, Raid and Auction were looked at on desktop renders. Phone renders reported no layout problems, but nobody looked at them.
- **Nobody has checked:** real players, touch, or how the sounds feel. The three cues have no uploaded sound yet (`id = 0` in [SoundIds.luau](../../src/client/Battle/SoundIds.luau)) and play stand-ins.

## Known problems and open questions
- **The pace varies a lot between players.** Chapter 5 fell between day 7 and day 28, chapter 10 between day 37 and 55, depending on the units pulled. Chapters 7 and 8 come only a day apart. Look at the steps in `power` from chapter 6 to 8. Tune after the real enemies are in.
- **Heavy players run through the story.** With 45 battles a day chapter 10 falls on day 13 to 19, and the team is at level 80 around day 30, with 1.1 million Gold earned. `REPEATS_FULL` and `REPEATS_HALF` in `Economy` are the brake; lower them if that is too fast.
- **Ordinary players don't reach level 80 in 60 days** (about 54 now), so the last ten levels serve waves and Hard Mode.
- **Free Gems are near the top of the range.** Any new Gem source needs a cut elsewhere; `tests/content/liveops` guards the budget.
- **Ultra pays no Gems** and is out of reach before about chapter 9 (15–45% for a month-three team). The card shows the power it asks for.
- `stage_check waves` prints all 200 waves by now.
