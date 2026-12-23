# Upcoming Units and the First Rebalance

> **Date:** 2026-12-22 · **State:** built headlessly, not checked in Studio · **Design doc:** [roster-and-kits.md §3.7 and §3.8](../01-gameplay/roster-and-kits.md), artist cards in [upcoming-units.md](../02-visuals-and-audio/upcoming-units.md)

## What it is
Twelve units with complete kits, passives, awakenings, skins and borrowed art that players can't see or get yet. Adding one later means importing its art and changing one line. The live roster was rebalanced at the same time, because four units were outside their target win rates.

Ids: `spiky_gold_warrior`, `azure_slime_king` (Mythic); `sand_gourd_guardian`, `shield_only_hero`, `drowsy_elf_mage`, `bargain_day_hero` (Legendary); `butterfly_physician`, `copy_eye_sensei`, `one_boom_wizard`, `gentle_tin_giant` (Epic); `bamboo_muzzle_demon`, `hairpin_healer` (Rare).

## Where it lives
| File | What it does |
|---|---|
| [Units.luau](../../src/shared/Data/Units.luau) | `upcoming` and `joined`, the `later` list, `Units.roster` (what players can get), `Units.upcoming`, `Units.order` (everything) |
| [Moves.luau](../../src/shared/Data/Moves.luau), [Passives.luau](../../src/shared/Data/Passives.luau) | 48 moves, 12 passives, the rebalance |
| [Manifests.luau](../../src/client/Battle/Manifests.luau), [StandInArt.luau](../../src/shared/Data/StandInArt.luau) | Borrowed art (`UPCOMING`), used only while a unit is `upcoming` |
| [Cosmetics/Upcoming.luau](../../src/shared/Data/Cosmetics/Upcoming.luau) | A recolor and an edition skin per unit, on sale once it is released |
| [upcoming.spec.luau](../../tests/content/upcoming.spec.luau) | 12 tests: nothing leaks, everything is ready |

## How to change it
**Release a unit once its art arrives**
1. Put the pack in `assets/sprites/Heroes/<Name>-84px/Normal/`. Its `manifest.json` needs `"unit": "<id>"`; without it the importer skips the folder. A `body_ms` delivery also needs an entry in `PACKS` in [import_character.py](../../tools/sprites/import_character.py). Format: [sprites README](../../assets/sprites/README.md).
2. `python tools/sprites/import_character.py <id>` writes `src/client/Battle/SpriteData/<id>/`.
3. Add the unit to `MOVES` (which effect frame is each slot's icon) and `HEADS` (where the face is) in [draw_icons.py](../../tools/ui/draw_icons.py), then run `python tools/ui/draw_icons.py`.
4. In `Units.luau` replace its `upcoming = true` with `joined = <next number>`: 1 for the first unit released, then 2, 3… The module refuses gaps. This is the release: summons, odds, exchange, check-in, shop, auction and the collection pick it up. Its stand-in switches off by itself.
5. Restage its four moves in [MoveStaging.luau](../../src/client/Battle/MoveStaging.luau): they are set for a short borrowed clip. Compare the two skin texts in `Upcoming.luau` with the real art.
6. `lune run tests/run sprites`, `lune run tests/run upcoming`, `lune run tests/run client/cosmetics`, `lune run tools/sim_matrix 100000`. Then look at it in Studio.

**Change a unit's numbers:** edit `Moves.luau`, run `lune run tools/sim_matrix 100000` and again with `1 all` at the end (level 1, upcoming units included). `<` marks what left its band. After touching a starter also run `lune run tests/run meta/stages`. Update the table in roster-and-kits.md.

**Add another upcoming unit:** copy an entry in `later`; the spec names what is missing.

## Decisions
- **`joined` instead of list order.** Released units go to the end of the roster, so featured-banner turns that already passed don't shift.
- **`Ledger.addUnit` refuses upcoming units** outside Studio (`previewUnits`). Checking all of `Banners.obtainable` there was rejected: it broke tests that use the fixture unit.
- **Iron Monk's Shields were left alone.** Raising them made the first boss winnable without upgrades. He is tuned with his chase, which the starter team can't set off.
- **Drowsy Elf Mage's Skill opens in round 2.** Ready at once, it charged every Ult in round 1 and her best pairs won 85–88%.
- **Super Armor:** 2 of 26 units, never with Taunt.

**The four outliers.** Win rate of a unit's team, 100,000 battles, live pool, level 1. Multipliers are Attack / Skill / Ult / Chase; grades are HP, ATK, DEF, crit.

| Unit | Win rate | Before | After |
|---|---|---|---|
| `gale_ronin` | 37.2% → 42.2% | 1.0 / 1.8 / 1.6 / 1.0, C A C A, passive +15% crit | 1.2 / 2.2 / 1.8 / 1.1, B A C B, passive +25% crit |
| `tidebreaker` | 40.8% → 45.1% | 1.0 / 1.6 / 2.8 / 0.45, A B B C | 1.2 / 1.9 / 3.4 / 0.7, A A C C |
| `limitless_frost` | 65.3% → 58.8% | 1.0 / 1.6 / 1.5 / 0.45 | 0.9 / 1.4 / 1.3 / 0.4 |
| `shrine_tyrant` | 61.8% → 58.8% | Ult 1.6, Chase 0.65 | Ult 1.5, Chase 0.55 |

Others moved to stay in band with them: `iron_monk` chase 1.0 → 2.0; `yellow_flash` Skill 1.6 → 1.9, Ult 1.4 → 1.5; `orange_fox_ninja` 1.0 → 1.1, Skill 1.6 → 1.9, chase 0.45 → 0.55, grades S B C C → A A C C; `crimson_crow` 1.0 → 1.1, Ult 2.4 → 3.0, chase 0.45 → 0.65; `jade_empress` Attack 0.65 → 0.9, chase 0.4 → 0.5.

**Story and waves.** Results are the starter team on Auto.

| Where | Change | Result |
|---|---|---|
| Wave line-up with `gale_ronin`, [Stages.luau](../../src/shared/Data/Stages.luau) | `strength` 0.85 → 0.78 | At the wave's power: wave 31 15% → 79%, wave 49 44% → 89%, wave 58 33% → 78% |
| Boss line-up with `lightning_avenger`, same file | `strength` 0.85 → 0.9 | Wave 75 at its power 98% → 88%; at step 40 about 45% → 5%, as the test demands |
| `h1-01`, [RedwakeHarbor.luau](../../src/shared/Data/Story/RedwakeHarbor.luau) | `hp` 2.3 → 2.4 (`atk` stays 3.35) | At 75 / 80 / 85 / 90 / 100% of its power: 23 / 37 / 61 / 100 / 100% |

`h1-01` briefly had `atk` 3.6, which gave 0% at 75%: one more point of ATK there decides whole battles. Tune it with `hp`.

## Touches
- **Never change** a unit's id or a `joined` number once released: saves and the banner rotation depend on them.
- `Units.roster` is for anything a player sees; `Units.order` includes fixtures and upcoming units. No new profile fields or flags.

Small edits in files that belong to other systems:

| File | Edit |
|---|---|
| [Ledger.luau](../../src/shared/Meta/Ledger.luau) | The assert in `addUnit` |
| [Awakening.luau](../../src/shared/Content/Awakening.luau) | `EXTRA` lines for `spiky_gold_warrior`, `drowsy_elf_mage`, `one_boom_wizard` |
| [Cosmetics/Shop.luau](../../src/shared/Data/Cosmetics/Shop.luau) | Adds the skins of released units |
| [Theme.luau](../../src/client/Battle/Theme.luau), [MoveStaging.luau](../../src/client/Battle/MoveStaging.luau) | 12 color styles, 48 stagings |
| [MoveText.luau](../../src/client/Battle/MoveText.luau) | `followsAll`, `waitsFor`, ", on top of any Shield" |
| [Controls.luau](../../src/client/Battle/Controls.luau), [Tiles.luau](../../src/client/UI/Tiles.luau), [KitTab.luau](../../src/client/Screens/Units/KitTab.luau) | A chase that follows every launch shows one link icon or "any launch"; four icons didn't fit a card |
| [Profile/Stats.luau](../../src/client/Screens/Profile/Stats.luau) | Counts units out of `Units.roster` |
| [sim_matrix.luau](../../tools/sim_matrix.luau), [skill_gap.luau](../../tools/skill_gap.luau) | `all` option; sim_matrix also marks the bands |
| [checkin.spec.luau](../../tests/meta/checkin.spec.luau), [auction.spec.luau](../../tests/server/auction.spec.luau) | Expected Epics and Mythics come from the roster, not a fixed list |

## Checked
- `sim_matrix 100000`: all 14 live units in band, best pair 69.6%. With `1 all`: all 26 in band, best pair 77.9%.
- `lune run tests/run` with `meta/stages` (33), `content/` (243), `battlesim/` (156), `meta/roster`, `meta/checkin`, `server/auction`, `client/units`: all pass.
- Forcing upcoming units into the roster in a copy fails 5 tests, so the leak tests work.
- Releasing all 12 with copied art in a copy: 11 suites, no failure caused by a release.
- Rendered previews of all 12 cards and stand-ins, and of battle frames.
- **Nobody has checked:** Studio, a real phone, real art, balance above level 1, or human players.

## Known problems and open questions
- **`limitless_frost` before `spiky_gold_warrior` wins 77.9%**, at the limit of 78%. Measure again before releasing the Warrior; lower his chase first.
- **`iron_monk` (40.7%) and `lotus_sage` (40.8%) sit at the bottom of the Rare band** once all 26 are in. Raise Iron Monk's chase, not his Shields.
- The starters' Attacks run up like the mobs whose art they wear, and their Skills, Ults and chases play their own templates, since [battlelook](./battlelook.md).
- **`client/battle` fails** at "hundreds of battles come out the same on the server": no event stage opened (`events` is 0). It fails with the old unit numbers too. Look at the event calendar and the test's clock.
