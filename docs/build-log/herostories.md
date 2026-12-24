# Hero Stories

> **Date:** 2026-12-22 · **State:** built headlessly, looked at in renders, never run in Studio · **Design doc:** [modes-and-social.md §3.7](../01-gameplay/modes-and-social.md), stories in [hero-stories.md](../worlds/hero-stories.md)

## What it is
A small story of three episodes for each of the 14 playable heroes: scene, fight with a lent team, scene, and an epilogue at the end. Episode 1 is open to everyone, 2 and 3 need the hero. Finishing one gives 20 Gems and a title.

## Where it lives
| File | What it does |
|---|---|
| [Data/HeroStories](../../src/shared/Data/HeroStories) | One file per hero. `Types` explains the fields, `init` adds levels (10, 15, 20), rewards and ids |
| [StoryFight.luau](../../src/shared/Content/StoryFight.luau) | Turns an episode into a battle, for server, page and tool |
| [Domains/HeroStories.luau](../../src/shared/Meta/Domains/HeroStories.luau), [State/HeroStories.luau](../../src/shared/Meta/State/HeroStories.luau) | What is open, begin, settle and pay; the saved part |
| [HeroStoryService.luau](../../src/server/Services/HeroStoryService.luau) | Registers the mode `hero` with BattleService |
| [HeroTitles.luau](../../src/shared/Data/Cosmetics/HeroTitles.luau) | Makes the titles from the hero files |
| [Screens/HeroStories](../../src/client/Screens/HeroStories) | `init` gallery, `Page` one hero, `Tell` when scenes play, `BattleMode` place, result and next |
| [Trials/Pieces.luau](../../src/client/Screens/Trials/Pieces.luau) | Card, face and reward row, taken out of the Trials screen and shared |
| [story_check.luau](../../tools/story_check.luau), [StoryPlay.luau](../../tests/lib/StoryPlay.luau) | Plays every episode on Auto and says whether it is fair |
| Tests | [content](../../tests/content/herostories.spec.luau), [meta](../../tests/meta/herostories.spec.luau), [server](../../tests/server/herostories.spec.luau), [client](../../tests/client/herostories.spec.luau) |

## How to change it
**After a balance change** (unit, Redwake or Duskveil mob, battle rule):
```sh
lune run tools/story_check                 # 200 battles each; exits 1 if one is unfair
lune run tools/story_check tune gale_ronin # factors for `hp` and `atk`, slow: 242 tries an episode
lune run tests/run herostories
```
`tune` prints factors, not values: multiply the episode's `hp` and `atk` by them, then check again. It only tries a coarse grid, so expect to finish by hand.

**Add a hero:** the steps are in [hero-stories.md](../worlds/hero-stories.md): a data file and its line in `FILES`.

**Look at it:** `lune run tools/ui/preview/render HeroStories rich device=phone params=hero:black_wolf out=<folder>`. The `midgame` state hasn't won Stage 2-6, so the screen stays shut there.

**Close it:** switch off the flag `HERO_STORIES`. A running battle is still paid, and titles nobody owns yet are hidden.

## Decisions
- **The episode travels in the stage id**, `hero-gale_ronin-2`, so the mode uses the same two battle requests as every other.
- **Unlike Combo Trials there is luck:** the server picks the seed, Auto may lose, and trying again is free.
- **The battles count for nothing else** (wins, chases, combo records), because the team is lent and an episode can be repeated.
- **An `init` line per hero** is needed because the scripts require each file by name; everything else follows from the data file.
- **Fair is** 60 to 95% on Auto, 4 to 8 rounds, and episode 3 the hardest. The first tuning aimed at 5.5 rounds and gave enemies so much ATK that heroes fell before their Ult; now it aims at 6.3 rounds and counts Ults.
- **Scenes play once a visit.** The save only knows episodes won, not scenes seen, so a player who loses, leaves and comes back sees the first scene again.

## Touches
- **Saved:** `p.heroStories.won[unitId]`, episodes won (0 to 3). Never reorder episodes or rename a hero's file.
- **Ids:** titles `title_story_<unit id>`, achievement `hero_stories`, passives and fields `tale_*`.
- **Flag** `HERO_STORIES` (on live). **Unlock** `HERO_STORIES` after `s2-06` ([ux](./ux.md) moved it from `s2-05`). **Counter** `HERO_STORIES`. **Errors** `STORIES_LOCKED`, `EPISODE_LOCKED`, `EPISODE_NEEDS_HERO`. **Analytics** `hero_story_start`, `hero_story_result`.
- **Battle screen:** a mode in `Screens/Battle/Modes.luau` can now have `place` (backdrop and song), `before` and `after` (scenes). `Battle/init.luau` reads them.
- **Small edits elsewhere:**
  - `src/shared`: `Meta/init`, `Types`, `Profile`, `Counters`, `Flags`, `Domains/Ftue`, `Domains/Loadout`; `Data/Cosmetics/init`, `Data/Quests`.
  - `src/server`: `init.server`, `Lib/AnalyticsPlan`.
  - `src/client`: `Screens/init` (gate), `Stages/init` (two buttons beside narrower tabs; since [ux](./ux.md) one button to the Modes page), `Units/init` (book on the card), `Home/Hud`, `Profile/WayTo`, `Quests/TaskRow`, `Trials/init` and `Trials/Hero` (`Hero.show`), `App/Text`, `App/Story` (`Story.once`), `UI/CosmeticLooks`.
  - Icon `HERO_STORIES` in `tools/ui/draw_menu_icons.py`, which writes `UI/MenuIconData.luau`. The sheet has 80 cells since [ux](./ux.md), 13 of them free.
  - Tests and preview: `tests/lib/BattleHost`, `tools/ui/preview/Server`, `tests/content/liveops.spec`. The line rules and blocklist of `tests/content/story.spec` moved unchanged to [SceneRules.luau](../../tests/lib/SceneRules.luau), which both now use.
  - Docs: design doc §3.7 (Post-MVP Modes is now §3.8), `quests-and-onboarding.md`, `currency-and-sinks.md`.

## Checked
- `lune run tools/story_check`: all 42 episodes fair at 200 battles each, wins 64 to 93%, 5.3 to 7.8 rounds, episode 3 the hardest of every story.
- `lune run tests/run` for `tests/content/` (258), `tests/meta/` (336), `tests/server/` (122), `tests/client/` (297) and `battlesim` (170): all passed. The client test reads every line of every story on a phone.
- `luau-lsp analyze` of `src` and `selene` on these files: clean.
- Renders of the gallery, hero pages, Stages and Units with their buttons, a scene, the battle and the result; not every one on all of desktop, phone and tablet by eye, but the overlap check ran on all three.
- **Nobody has checked** it in Studio, on a real phone, or with players.

## Known problems and open questions
- **Some fights sit near a cliff.** A few percent more enemy ATK can turn 90% into 50%, because one more hit beats a hero: `lightning_avenger` 1 and 3, `orange_fox_ninja` 3, `yellow_flash` 2, `venom_shade` 3. Look there first when the content test fails after a balance change, and lower `atk` a little.
- **Heroes who do little damage:** Iron Monk (2 to 15% of the team's), Lotus Sage and Jade Empress (under 20%) win by guarding, healing and charming. Lightning Avenger uses his Ult in only half of the battles of episode 1.
- **Free Gems:** a player who owns many heroes gets up to 280 Gems that `economy_sim` doesn't count, on top of a month that is already near the upper end of its range.
- **Open:** nobody has played these by hand. Whether the jokes work for a ten-year-old, and whether players find the book in Units, only players can say.
