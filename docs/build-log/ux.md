# Menus and Unlock Ladder

> **Date:** 2026-12-22 · **State:** built headlessly, looked at in renders, never run in Studio · **Design doc:** [menu-architecture-and-flows.md §2](../03-menus-and-shop/menu-architecture-and-flows.md), [quests-and-onboarding.md §3.2](../01-gameplay/quests-and-onboarding.md)

## What it is
One pass over all menus after the game grew from two chapters to ten and got seven more modes. Features open one at a time through the first eight chapters, each gets one introduction, all modes share one page, and the end of a chapter is an event.

## Where it lives
| File | What it does |
|---|---|
| [Domains/Ftue.luau](../../src/shared/Meta/Domains/Ftue.luau) | The ladder (`UNLOCKS`), which features count as news and in which order (`NEWS`), `opensAt(feature)`, action `Ftue.visit` |
| [App/Unlocks.luau](../../src/client/App/Unlocks.luau) | Name, icon and one sentence for each piece of news; which one is shown now; reports a visit |
| [Screens/Modes.luau](../../src/client/Screens/Modes.luau) | The page with all modes, what each has to offer now, and the next locked one |
| [Stages/WorldPicker.luau](../../src/client/Screens/Stages/WorldPicker.luau) | The window with the ten worlds, behind the world's name on the map |
| [Battle/ChapterDone.luau](../../src/client/Screens/Battle/ChapterDone.luau) | "CHAPTER N COMPLETE!", between the last scene and the results |
| [preview/States.luau](../../tools/ui/preview/States.luau) | Players at any point: `first`, `at-<chapter>-<stage>`, `live-<chapter>-<stage>` |
| Tests | [client/ways](../../tests/client/ways.spec.luau), [meta/ftue](../../tests/meta/ftue.spec.luau) |

## How to change it
**Move an opening:** change its stage in `UNLOCKS`. Four live elsewhere: the trial sets in `Data/Trials.luau` (`after`), `WAVES_AFTER` and `HARD_AFTER` in `Data/Stages.luau`. Keep `NEWS` in the order of the ladder. Tests use `Ftue.opensAt`, so only texts have to follow: the `..._LOCKED` lines in `App/Text.luau`, and the table in the design doc. Check: `lune run tests/run meta/ftue` (fails if two things open at once), `lune run tests/run client/ways`.

**Add a feature with an introduction:** a line in `UNLOCKS`, its id in `NEWS`, its entry in `App/Unlocks.luau`, and `Unlocks.visit("<ID>")` where its screen opens. A new mode also gets a card in `Screens/Modes.luau`, not a button on the hub.

**Add a chapter:** the world picker and the chapter page read the story data. The page's strip shows how many links are held after each chapter: add a number to `LINKS` in `ChapterDone.luau`.

**Add an icon:** draw it in `tools/ui/draw_menu_icons.py` and run that script. The sheet has 80 cells, 67 used. When it is full, raise `ROWS`.

**Look at it:** `lune run tools/ui/preview/render Modes at-2-5 device=phone out=<folder>`.

## Decisions
- **New ladder.** Before, 1-5, 1-10, 2-5 and 2-10 each opened two to four things, and nothing opened after 3-5.

| Feature | Before | Now |
|---|---|---|
| Hard Mode of chapter 1 | 1-10 | 2-4 |
| Trials, sets 1 to 5 | 1-5, 1-10, 2-5, 2-10, 3-5 | 2-2, 3-6, 4-7, 5-7, 6-6 |
| Hero Stories, Pets | 2-5, 2-5 | 2-6, 2-8 |
| Season Pass, Arena | 1-5, 1-10 | 3-2, 3-4 |
| Raids, Auction House | 2-10, 2-10 | 3-8, 4-4 |
| Opening an Ultra raid | with raids | 8-5 (joining one: always) |

- **Up to 1-10 nothing new comes on top**, and the first 15 minutes only lost things: Season and Trials no longer open at 1-5.
- **One NEW tag at a time**, in the order of the ladder. An old player with five unseen things sees them one after the other. Rejected: a tag on each, which is what made the hub noisy.
- **Seven modes behind one button** instead of one tile each: the tiles covered the town and didn't fit on a phone. The price is one tap; every mode still starts within three.
- **Only the next locked mode is shown.** A mode whose flag is off is neither shown nor promised.
- **The red dot on Units counts the active team only.** With many units it was always on.
- **The chapter page comes before the results,** so its rewards are still the last thing a player taps.

## Touches
- **Saved:** `p.ftue.seen[feature] = true`, new and empty in old saves. Its keys are the ids in `NEWS`: never rename them.
- **Action** `Ftue.visit { feature }`, errors `UNKNOWN_FEATURE`, `STAGE_LOCKED`. **Error** `RAID_ULTRA_LOCKED` from `Raid.create`. **Unlock** `RAID_ULTRA`.
- **Edits in others' areas:**
  - `Meta/Domains/Stages.luau` (`opensAfter`), `Meta/Types.luau`, `Meta/Profile.luau`, `Data/Stages.luau` (`HARD_AFTER`), `Data/Trials.luau` (`after`), `Services/RaidService.luau` (`tooBig`).
  - `App`: `Ready`, `Router` (`replace` drops an entry of the same screen from the history), `Shell`, `Header`, `Text`.
  - Screens: hub column, one MODES button on Stages, OPENS and battlefield chips on a stage, START FROM on Waves, news and NEXT WORLD on results, NEXT on Hero Stories, locked Ultra in the raid hall, SHOW and SORT on Pets, ALL / MINE / TO GET on Profile, set filter and GEAR SETS in the gear bag, status explanations in Units, "Beat Chapter N for it" on awakenings above the level cap.
  - Kit: `Kit.cycle`; unit tiles put three or more awakening stars on their own row; new icons `MODES UNITS HARD MAP SET SORT LEVEL_CAP`.
- **Tests that follow the new rule:** `tests/meta` ftue, trials, arena, pets, auction, raid, herostories, stages; `tests/server` trials, arena, auction, raid, herostories; `tests/client` hub, herostories, trials, stages, story and credits (the last two click through the chapter page); `tests/content/trials`; `tests/lib/AuctionWorld`.

## Checked
- `lune run tests/run <name>`: `tests/meta/` 338, `tests/content/` 258, `tests/server/` 124 passed. Client files one by one: app 12, hub 13, kit 16, screens 50, stages 12, units 16, pets 10, profile 6, ways 9, team 10, trials 8, herostories 10, raid 9, quests 5, battle 23, story 11, credits 5, event 6, season 4, settings 7, shop 19, summon 14, checkin 5, inbox 7, codes 3, text 5, arena 13, auction 12, cosmetics 4, toolbox 6, ambience 14, battlelook 7.
- `lune run tools/economy_sim 3 12 30 FREE` before and after: the same output to the last line. The simulator doesn't play trials, Hero Stories, Arena or raids, so it says nothing about their new timing.
- `luau-lsp`, `selene`, `stylua`: nothing in the changed source files.
- Renders: the hub at every step of the ladder and all 20 screens of an old player on a phone; the changed screens and a sample of the others on tablet and desktop. Nobody looked at every screen in every state on all three.
- **Nobody has checked** it in Studio, on a real phone, or with players. The first 15 minutes were kept by the rules of the ladder, not timed.

## Known problems and open questions
- **A player who already used the Arena, Raids or the Auction House below the new stage** loses the way in until they get there. Those flags are off live, so only test saves are affected. Trials and Hero Stories are live flags, but nothing is published yet.
- **Between 6-6 and 10-10** only 8-5 opens a feature. Otherwise it is new worlds, level caps, the fifth awakening and Hard Modes.
- **`Ftue.visit` is lost** if the player leaves within a second of opening the screen: the NEW tag then shows once more.
- **Small type:** the smallest labels are about 11 px on a small phone. Only a real one can tell whether they read well.
- Open: whether players notice that the world's name is a button, and that SHOW and SORT go on with each tap.
