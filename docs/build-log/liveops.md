# Events, Seasons, Looks, Quests, Check-in and Codes

> **Date:** 2026-12-22 · **State:** built headlessly, not opened in Studio · **Design doc:** [liveops-calendar.md](../04-economy-and-liveops/liveops-calendar.md), [retention-and-events.md](../04-economy-and-liveops/retention-and-events.md)

## What it is
A year of live content: 11 events and 8 seasons from 2027-03-03 to 2028-01-05, each with a backdrop, looks and one thing it asks players to do. Also more quests, achievements for ten chapters, three check-in cycles and 17 codes. Dates, ideas and codes are in the calendar.

## Where it lives
| File | What it does |
|---|---|
| [Events.luau](../../src/shared/Data/Events.luau), [Seasons.luau](../../src/shared/Data/Seasons.luau) | Dates, stages, quests, shops, tiers, `focus` |
| [Quests.luau](../../src/shared/Data/Quests.luau) | Tasks, 10 `DAILY_SETS`, 6 `WEEKLY_SETS`, achievements |
| [CheckIn.luau](../../src/shared/Data/CheckIn.luau), [Codes.luau](../../src/server/DataPrivate/Codes.luau) | Check-in rewards; codes (server only) |
| [Cosmetics/](../../src/shared/Data/Cosmetics) | [Shop](../../src/shared/Data/Cosmetics/Shop.luau) (sold), [Earned](../../src/shared/Data/Cosmetics/Earned.luau) (check-in, achievements, arena, raids, codes), [Festivals](../../src/shared/Data/Cosmetics/Festivals.luau) (events and seasons added here), [Chapters](../../src/shared/Data/Cosmetics/Chapters.luau) (star chests), [Builder](../../src/shared/Data/Cosmetics/Builder.luau) (`make.add`, `make.skin`) |
| [CosmeticLooks.luau](../../src/client/UI/CosmeticLooks.luau) | Shapes by cosmetic id: `STAMPS`, `FRAMES`, `PLATES`, `AURAS`, `TRAILS`, `POSES` |
| [CosmeticArt.luau](../../src/client/UI/CosmeticArt.luau), [CosmeticFx.luau](../../src/client/UI/CosmeticFx.luau) | Draw them |
| [Scenes/](../../src/client/UI/Scenes/init.luau) | One backdrop file per event or season; `init.luau` maps id to file and `drift`; [Brush](../../src/client/UI/Scenes/Brush.luau) has the shapes |
| [liveops.spec.luau](../../tests/content/liveops.spec.luau) | Rules for all of it |

## How to change it
**Event or season:** follow [Run an event](../04-economy-and-liveops/liveops-calendar.md#run-an-event) or [Run a season](../04-economy-and-liveops/liveops-calendar.md#run-a-season). Then:
```sh
lune run tools/stage_check events 40        # events only: 40 battles a stage
lune run tests/run content/liveops
lune run tests/run client/event             # or client/season: finds cut text and overlap
lune run tools/ui/preview/render Event everything date=2027-05-01 params=tab:shop
```

**Cosmetic**
1. Add it to the file for its source: `add(kind, id, name, text, source, color, color2)` or `skin(unitId, look, name, text, source, { hue, saturation, value })`. A skin's id becomes `skin_<unitId>_<look>`.
2. Give a non-skin a shape in `CosmeticLooks.luau` under its id. Without one it is plain.
3. Put the id in a reward (event shop, season tier, achievement, check-in, code, chest). Sold skins go in `Shop.luau` and get their price from their tier; a sold aura or trail also goes in the 49 Robux list in [Products.luau](../../src/shared/Data/Products.luau).
4. `lune run tests/run content/liveops`, `lune run tests/run client/cosmetics`. The first fails if nothing gives an earned look.

**Quest**
1. Add `daily(...)` or `weekly(...)` in `Quests.luau` with a new id, a counter from [Counters.luau](../../src/shared/Meta/Counters.luau) and a target.
2. Put it in a set: 5 different counters each. Wave quests need `beforeWaves`.
3. A new counter also needs a `Counters.add` where it happens and a row in `PLACES` in [TaskRow.luau](../../src/client/Screens/Quests/TaskRow.luau) (icon and GO button).
4. `lune run tests/run meta/quests`, then `lune run tests/run meta/season` (days to finish a season).

**Achievement step:** add a tier with a higher target; it is saved as `<id>_<target>`, so don't change old targets. Then `lune run tools/economy_sim`.

**Code:** [Add a code](../04-economy-and-liveops/liveops-calendar.md#add-a-code), then `lune run tests/run meta/codes`.

## Chapter 3 to 10 looks
Defined; when this was written **no chest gave them**. Until one does, the profile doesn't show them as obtainable. Suggested: the frame at 20 stars, title and skin at 27, as `cosmetics = { "<id>" }` in the chapter's `chests` in `src/shared/Data/Story/`.

| Ch | Story file | Title | Frame | Skin |
|---|---|---|---|---|
| 3 | [PalebellCourt](../../src/shared/Data/Story/PalebellCourt.luau) | `title_palebell_court` | `frame_palebell_court` | `skin_jade_empress_palebell` |
| 4 | [MidnightRailway](../../src/shared/Data/Story/MidnightRailway.luau) | `title_midnight_railway` | `frame_midnight_railway` | `skin_lightning_avenger_midnight_railway` |
| 5 | [CurseboundAcademy](../../src/shared/Data/Story/CurseboundAcademy.luau) | `title_cursebound_academy` | `frame_cursebound_academy` | `skin_limitless_frost_cursebound` |
| 6 | [LastRampart](../../src/shared/Data/Story/LastRampart.luau) | `title_last_rampart` | `frame_last_rampart` | `skin_black_wolf_last_rampart` |
| 7 | [CapelineCity](../../src/shared/Data/Story/CapelineCity.luau) | `title_capeline_city` | `frame_capeline_city` | `skin_tidebreaker_capeline` |
| 8 | [CloudpeakTournament](../../src/shared/Data/Story/CloudpeakTournament.luau) | `title_cloudpeak_tournament` | `frame_cloudpeak_tournament` | `skin_orange_fox_ninja_cloudpeak` |
| 9 | [EclipseKeep](../../src/shared/Data/Story/EclipseKeep.luau) | `title_eclipse_keep` | `frame_eclipse_keep` | `skin_shrine_tyrant_eclipse` |
| 10 | [BlankPage](../../src/shared/Data/Story/BlankPage.luau) | `title_blank_page` | `frame_blank_page` | `skin_yellow_flash_blank_page` |

## Decisions
- **Nothing before March 2027.** The old first event (2026-12-23) and season (2026-12-28) would have run with their flags off. Event ids end in the start year, so `snow_lanterns_2026` became `snow_lanterns_2027`.
- **Seasons have a `focus`:** quests on those counters pay 10 more Season XP (`FOCUS_XP`). The test allows 14 to 18 days for ten tiers; it was 15 to 18.
- **Quest sets:** daily 5 → 10, weekly 3 → 6. Star goals: 100 → 600.
- **Check-in:** `VETERAN` is a list of three cycles; the third repeats and pays its `again` rewards. Gems are unchanged.
- **Codes** can have a `firstDay`; before it the answer is `UNKNOWN_CODE`. Only `FIRSTCHAIN` and `THANKYOU` pay gems, 100 each.
- **Event shops hold 8 items at most:** a ninth fell off the screen.
- **No new finisher sounds:** seasons 3 to 8 give a victory pose at that tier instead.
- **Event enemies** are chapter 1 and 2 mobs only, because the others were being made.

## Touches
Never change ids of events, seasons, quests, achievement targets, cosmetics or codes: profiles save them. Saved fields used: `p.event`, `p.season`, `p.counters`, `p.cosmetics`. Flags: `EVENTS`, `SEASON_PASS`, `ROTATING_SHOP`.

Small edits outside live content:

| File | Edit |
|---|---|
| [Counters.luau](../../src/shared/Meta/Counters.luau) | `FLAWLESS_WINS`, `QUICK_WINS` (5 rounds), `BIG_COMBO_WINS` (10 hits), `BOSS_WINS`, `EVENT_WINS` |
| [Domains/Stages.luau](../../src/shared/Meta/Domains/Stages.luau) | `settle` counts them for story, waves and events, not Arena or Raids |
| [Domains/Quests.luau](../../src/shared/Meta/Domains/Quests.luau) | `visible` adds the focus XP |
| [Domains/Season.luau](../../src/shared/Meta/Domains/Season.luau) | `focusText` in the view |
| [Domains/CheckIn.luau](../../src/shared/Meta/Domains/CheckIn.luau), [Domains/Codes.luau](../../src/shared/Meta/Domains/Codes.luau) | Cycles; `firstDay` |
| [Domains/Loadout.luau](../../src/shared/Meta/Domains/Loadout.luau) | Chapter looks are obtainable only when a chest holds them |
| [Domains/Store.luau](../../src/shared/Meta/Domains/Store.luau) | STYLE is titled "Sounds, auras and trails" |
| [Products.luau](../../src/shared/Data/Products.luau) | `aura_blossom_rain` and `trail_bubbles` at 49 Robux; 8 new skins follow from `Shop.luau`. All need Roblox ids |
| [Season screen](../../src/client/Screens/Season/init.luau), [TaskRow.luau](../../src/client/Screens/Quests/TaskRow.luau) | Focus line; icons and GO for the new counters and `REPEAT_WINS` |
| [WayTo.luau](../../src/client/Screens/Profile/WayTo.luau) | "Chapter N star chest" leads to `sN-10` for every N |
| [stages.spec](../../tests/meta/stages.spec.luau), [loadout.spec](../../tests/meta/loadout.spec.luau) | Test of the counters; dates |
| [quests-and-onboarding](../01-gameplay/quests-and-onboarding.md), [progression-gear-pets](../01-gameplay/progression-gear-pets.md), [shop-catalog](../03-menus-and-shop/shop-catalog-and-pricing.md) | Set counts, counters, event pets, the 49 Robux row |

`liveops.spec` also counts the Combo Trials rewards, which are other work.

## Checked
- `stage_check events 40`: every stage won 87 to 100% on Auto at its power.
- Tests pass: `content`, and in `client` checkin, cosmetics, profile, shop, codes, season, event, quests, ambience, hub, kit. `meta` had 3 failures in areas being edited by others: awakening in `roster.spec`, story and wave balance in `stages.spec`.
- Looked at renders: all backdrops, frames, auras and poses, most titles and trails; Event, Season, Quests, Check-in, Profile; the shop's Featured, Skins and Style tabs.
- **Nobody has checked:** Studio, a real phone, how fast backdrops draw, or fun.

## Known problems and open questions
- **Gold.** The achievements and quests of this work add much of a free player's gold. `economy_sim`, first player type, with today's `Quests.luau` against the version before it:

  | Day | Now | Before | Target |
  |---|---:|---:|---:|
  | 7 | 109,000 | 94,000 | 95,000 |
  | 30 | 428,000 | 318,000 | 410,000 |
  | 60 | 815,000 | 701,000 | 780,000 |

  The targets were raised during the same work (day 30 was 130,000 in the docs). If gold feels worthless, lower the `GOLD` in the `stars`, `levels` and `story` achievement tiers first.
- **Title tiles** on the season track: the lock covers the first letters of two-line names. See `Tiles.cosmetic` in [Tiles.luau](../../src/client/UI/Tiles.luau); move the plate down when locked.
- **Recolored Black Wolf** shows a few stray green pixels in some skins (`skin_black_wolf_*`). Try another hue in the recolor.
- **Own units goal** stops at 12, though more units exist. Add tiers to `units` in `Quests.luau`; the test caps it at the roster size.
