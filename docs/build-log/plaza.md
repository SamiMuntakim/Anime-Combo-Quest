# Townsfolk, Errands and a Growing Town

> **Date:** 2026-12-23 · **State:** built headlessly, seen in rendered pictures only · **Design doc:** [townsfolk](../01-gameplay/townsfolk.md), [environments and hub, 3.1](../02-visuals-and-audio/environments-and-hub.md)

## What it is

Eleven people move to the plaza as the story is won. Tapping one plays a short scene, and most then have an errand: 41 in all, checked by the server. Each saved world also puts one thing on the street, the Battle Gate shows the team's Links, and two pedestals show featured skins.

## Where it lives

| File | What it does |
|---|---|
| [Data/Townsfolk](../../src/shared/Data/Townsfolk/init.luau) | One file a person: talks, small talk, errands, title. `Types.luau` explains the fields |
| [Data/Plaza.luau](../../src/shared/Data/Plaza.luau) | Every position: `HOMES`, `PERCH` (Crease), `PEDESTALS`, stations |
| [Domains/Town.luau](../../src/shared/Meta/Domains/Town.luau) | Rules. Actions `Town.hear`, `Town.take`, `Town.finish` |
| [Meta/Errands.luau](../../src/shared/Meta/Errands.luau) | Which won battle counts for which errand |
| [App/Town.luau](../../src/client/App/Town.luau) | What a tap on somebody does |
| [Home/Folk.luau](../../src/client/Screens/Home/Folk.luau), [Home/Pedestal.luau](../../src/client/Screens/Home/Pedestal.luau) | People and pedestals on the plaza, used by `View.luau` |
| [Quests/Errand.luau](../../src/client/Screens/Quests/Errand.luau), [Quests/TownTab.luau](../../src/client/Screens/Quests/TownTab.luau) | The errand window and the TOWN tab |
| [Plaza/Homes.luau](../../src/client/UI/Scenes/Plaza/Homes.luau) | The ten homes, their pencil sketches, the pedestal, the Links |

## How to change it

- **A person, a line, an errand:** steps in [townsfolk](../01-gameplay/townsfolk.md).
- **Move something on the street:** `Data/Plaza.luau`; props and lantern strings are in `Screens/Home/Street.luau`. `lune run tests/run client/town` fails if a home or a person reaches a station.
- **Switch all of it off:** flag `TOWN`. People, homes and the tab go; flowers stand in the yards. Pedestals depend on the shop's own flags.
- **Look at it:** `lune run tools/ui/preview/render home at-6-10 device=phone people=19 out=<dir>`. States `at-<chapter>-<stage>`. The render tool shows the arrival point only; to see another part, set `App/Plaza.me.x` and `toX` from a script that uses `tools/ui/preview/Page`.

## Decisions

- **The street grew from 3600 to 4650 pixels** and the stations moved apart, so that every home has a yard of its own. Summon Altar and Battle Gate keep their distance, and players still arrive between them.
- **Townsfolk are drawn by each client alone.** They depend on the player's own story, so nothing about them is sent. Two players see different towns.
- **Nobody speaks unasked.** A sign over the head is all; no popup, no camera, no sound.
- **Name and sign are above the crowd and both can be tapped,** because with 20 players somebody always stands in front.
- **Errands count from the moment they are taken,** so an old account can't collect all 41 at once. Goals with `best` are the exception.
- **`link` is read from the server's replay,** never from the client. New: `Replay` lists which unit chased after whose hit ("a>b").
- **Pay:** 59,200 Gold, 14,100 XP, 135 Shards, 450 Ore, 11 titles, once. No Gems. In [currency and sinks](../04-economy-and-liveops/currency-and-sinks.md).
- **Pedestals show no price,** only the skin and its name.

## Touches

- **Saved:** `hub.heard` (person -> mark, chapter * 100 + stage) and `hub.errands` (errand id -> `{ from, done }`). Finished errands are claims in `counters.life.claimed`.
- **Never change:** person ids (`crease doc pip fortythree snooze pemberton ladle wallflower lou rust bob`), `errand_<person>_<n>`, `title_town_<person>`.
- **Flags:** `TOWN` (on live and studio). Errands that need others: `errand_pip_4` `HARD_MODE`, `errand_snooze_2` `COMBO_TRIALS`, `errand_wallflower_2` `HERO_STORIES`.
- **Analytics:** `town_talk`, `errand_taken`, `quest_claimed` with source `errand`.
- **Small edits elsewhere:** `Data/Cosmetics/init` (titles), `Meta/init` (domain), `Meta/Flags`, `Meta/Replay` (`links`), `Domains/Stages` (settle takes `team` and `links`, counts errands on a win), `Domains/Loadout` (where the titles come from), `BattleService` (passes both), `CommerceService` (placement `plaza`), `UI/Dialogue/Cast` (`names`: a mob with a town name and a violet plate), `App/Story` (`Story.lead` is public), `App/Ready` (Quests dot), `Screens/Quests/init` (fourth tab), `Screens/Quests/TaskRow` (place for `TRIAL_WINS`, `TaskRow.go` is public), `Home/Hud`.
- **Tests and tools:** `tests/lib/BattleHost` and `tools/ui/preview/Server` pass `team` and `links`; `liveops.spec` knows the new titles; in `tests/server/hub.spec` the far player stands at 4000 instead of 3500, because players now arrive further right.

## Checked

- All passed: `content/townsfolk` 7, `meta/town` 9, `client/town` 11, `client/hub` 13, `client/quests` 5, `client/story` 12, `client/battle` 24, `client/performance` 13, `client/screens` 50, `client/text` 5, `client/ways` 9, `server/hub` 14, `server/services` 22, `meta/stages` 34, `meta/loadout` 7, `content/liveops` 16, `content/economy` 7.
- The errands that ask for a kind of battle were played on Auto by a team of that chapter and won; the ones about long chains with the test team `Fixtures.TEAM`.
- `lune run tools/perf_report plaza` and `screens`: within budget. Town with 20 players: 1,290 instances of 1,700, 24.9 MB images of 32, 202 real changes a frame of 280.
- Pictures at 1-3, 1-10, 3-10, 6-10, 10-10 and with everything, phone and desktop, 19 other players: no station covered.
- luau-lsp and Selene clean for the files of this task.
- Not run: the whole test suite in one go, a real server or device.

## Known problems and open questions

- **Chapters and homes are one list.** An eleventh chapter needs a wider street and another yard.
- **Borrowed art:** the townsfolk use mob sheets, so an enemy in a battle can look like a neighbor. Their names differ. Pemberton, for one, is a Cursebound Smudge.
- **Somebody far into the story hears one talk per tap.** After an update an old account has up to ten waiting per person; they stay in order.
- **The TOWN tab is crowded on the right:** it touches CLAIM ALL. Fix: narrower tabs in `Screens/Quests/init.luau`.
- ~~HUD buttons cover signs of people at the edge of the screen.~~ Fixed 2026-12-30: a sign moves up to 130 px inwards, out from under the buttons (`Folk.setView`).
- **VIP lounge** is still not built.
