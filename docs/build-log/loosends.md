# Loose Ends

> **Date:** 2026-12-23 · **State:** built headlessly, looked at in renders, never run in Studio · **Design doc:** none of its own; rules went into [CONTRACTS §1.2](../CONTRACTS.md), [enemy-toolbox](../01-gameplay/enemy-toolbox.md), [quests-and-onboarding §3.2](../01-gameplay/quests-and-onboarding.md) and [social-commerce](../03-menus-and-shop/social-commerce-and-live-offers.md)

## What it is
A pass over the "Known problems" of all earlier entries that closed what code can close. The old lists were corrected; what is left there is balance, missing art, or needs ears, a device or players.

## Where it lives
| Problem | Now | Where |
|---|---|---|
| The stage's name covered the first move | Units appear, the name comes and goes (1.4 s; 1 s at 2x and 3x), then the opening passives and moves. No name after the first win of a repeat run | `announce` in [Screens/Battle](../../src/client/Screens/Battle/init.luau) |
| Season Premium on sale before the Season opens | `Store.canBuy` answers `SEASON_LOCKED`, the shelf leaves it out, `canGift` answers `FRIEND_NO_SEASON` | `tooEarly` in [Domains/Store](../../src/shared/Meta/Domains/Store.luau) |
| Features that moved back in the story got lost | What was visited (`ftue.seen`) stays open. Loading a save adds what it had used | `Ftue.unlocked` in [Domains/Ftue](../../src/shared/Meta/Domains/Ftue.luau), `keepOpen` in [Meta/Profile](../../src/shared/Meta/Profile.luau) |
| A Hard Mode stage already won could lock | A won stage stays open | `Stages.unlocked` in [Domains/Stages](../../src/shared/Meta/Domains/Stages.luau) |
| An event battle paid nothing if `EVENTS` was switched off meanwhile | It pays, tokens included; a new one can't begin | `Events.findStage` in [Domains/Events](../../src/shared/Meta/Domains/Events.luau) |
| A unit frozen in its own turn still acts | Proven, and kept as a rule, see Decisions | [Reactions](../../src/shared/BattleSim/Reactions.luau), [StatusTips](../../src/client/Battle/StatusTips.luau) |
| A song began again after a scene | It pauses and goes on | `kept` in [Music](../../src/client/UI/Music.luau) |
| The lock covered a title's first letters | The plate moves down; tiles of cosmetics take `locked` | `Tiles.cosmetic` in [Tiles](../../src/client/UI/Tiles.luau) |
| Green, blue and red specks on recolored Black Wolves | Dark edges of skin and leather keep their colour | `SKIN_FROM_ON` in [Sprites](../../src/client/Battle/Sprites.luau) |
| A battlefield rule hid the stage's text | The text shows; the "Battlefield" chip has the rule on a tap | [Stages/Detail](../../src/client/Screens/Stages/Detail.luau) |
| "Skip tips" lay on the map | On the stage page it sits in the title row | `skipAt` in [Anchors](../../src/client/UI/Anchors.luau), [Guide](../../src/client/App/Guide.luau) |
| A scene or a NEW tag came back if the player left within a second | Both are reported at once, and tried again up to 3 times | [App/Story](../../src/client/App/Story.luau), [App/Unlocks](../../src/client/App/Unlocks.luau) |
| Zoomed in, the unseen box that makes a unit tappable covered the HUD's buttons | The HUD lies over those boxes, under the move cards | [Hud](../../src/client/Battle/Hud.luau) |
| "Own units" stopped at 12 | Steps at 14, 18, 22 and 26; one shows up once that many units are out | [Data/Quests](../../src/shared/Data/Quests.luau) |
| A trial's second hint could go stale unseen | A test compares the solution with the one the hint was read against | [TrialHints](../../tests/lib/TrialHints.luau) |
| Previews showed scene lines whole | The renderer draws `MaxVisibleGraphemes` | [Html](../../tools/ui/preview/Html.luau) |

Already closed when we looked, only the entries were old: `stage_check waves` prints 200 waves, `Dialogue` calls `Music.scene`, all sounds in the table of [music](./music.md) are wired, the two client tests that found no event, pets in chapters 3 to 10, the placeholder chapters.

## How to change it
- **Move a feature's stage:** as in [ux](./ux.md). Players who visited it keep it by themselves. For a new feature with a saved trace add a line to `used` in `keepOpen`. Check: `lune run tests/run meta/ftue`.
- **Another unit gets specks when recolored:** list the dark skin colours of its palette (`SpriteData/<id>/Body.luau`), and add the sheet to `SKIN_FROM_ON` with a brightness just below them. Lowering `SKIN_FROM` for all would stop brown clothes from changing colour.
- **"Skip tips" is in the way somewhere else:** `Kit.anchor(id, button, Vector2.new(x, y))`, on the 960 × 540 canvas.
- **The name of a stage is too quick or slow:** `PLATE_SECONDS`, `PLATE_FAST`, `PLATE_OUT` in `Screens/Battle/init`.
- **More units come out:** nothing to do up to 26; the test asks for another step after that.

## Decisions
- **"Loses its next turn" means one that hasn't begun.** A unit's own `reviveAlly` and `onTurns` are part of its turn, so a Freeze, Stun, Charm or Sleep that answers them takes the turn after. One that lands earlier, during Burn or Poison, takes this turn. The texts for Freeze, Stun and Charm already promise the *next* turn, so no battle changed and no balance tool had to run again. Rejected: stopping the unit at once, which would cost it a turn it had already used half of. No fight can do this today: only enemies act on a beat, and no hero has an answer that stops them. The test fails if that changes.
- **`ftue.seen` also means "stays open"**, not a new field: `Ftue.visit` is refused while a feature is locked, so whatever is in there was open once.
- **What counts as used:** an Arena season, an open Den, a paid or won raid, Season Premium or a claimed tier, an auction item or trade of the day, a won hero episode, a solved trial (its set too), a star in Hard Mode. A pet alone doesn't count, it may come from a code or an event.
- **The name of the stage costs about a second and a half per battle** before anything moves. That is why repeat runs leave it out.
- **`Story.saw` and `Ftue.visit` were late to stay out of the way of the battle's own request.** They don't wait for anything on the server, so they can't make it busy.
- **Rewards of the new steps:** 2,500 to 4,000 Gold and 40 to 60 Awakening Shards, no Gems. Only the step at 14 can be reached today.

## Touches
- **Saved:** no new field. `ftue.seen` can get entries on loading. New claims `units_14`, `units_18`, `units_22`, `units_26`: never rename them.
- **Errors:** `SEASON_LOCKED`, `FRIEND_NO_SEASON`, with texts in `App/Text`. If the Season moves, change the stage in the text.
- **`Unlocks.at`** no longer promises a feature that the player already has.
- **Preview:** sounds know `Pause`, `Resume` and `IsPlaying` in [Instances](../../tools/ui/preview/Instances.luau).
- **Tests that follow the new rules:** `client/toolbox` (the rule is in the chip), `client/stages` (its player forgets what was visited along with the stars), `client/ambience` (counts songs that play, not paused ones), `meta/store` (its player has reached the Season).
- **Old entries corrected:** battlelook, codereview, endgame, liveops, mechanics, music, progression, scenes, trials, units, ux, world3.

## Checked
Other tasks were editing the same folder, so the changes were tested on a copy of commit 35d907c with only this work on top (`lune run tests/run <name>`):
- `client/`: battle 31, battlelook 8, shop 19, stages 13, app 12, hub 13, quests 5, arena 13, raid 9, trials 8, herostories 10, story 12, cosmetics 5, season 5, ambience 15, toolbox 6, ways 9, screens 50: all passed.
- `meta/` 342 tests, `battlesim/control` 15, `content/liveops` 16, `content/trials` 12, `server/commerce` 17, `server/services` 22: all passed. The rest of `battlesim/` passed too.
- The event battle: the new test failed with `NO_EVENT` before the fix.
- `luau-lsp` and `selene` are clean in the shared folder. `lune run tools/stage_check waves 1` prints wave 200.
- Looked at on a phone: the season track, the stage page of 1-4 and 3-3, a boss's name plate over standing units, a half-typed scene line; and a sheet with all 12 recolored Black Wolves before and after.
- **Nobody has checked** Studio, a real device, or how the music sounds when it goes on. The whole test suite was not run on the finished shared folder.

## Known problems and open questions
- ~~"TAP HERE" covers the team's power on the stage page.~~ Fixed 2026-12-30: it points from the left now (`beside` in `Kit.anchor`), over the star chests. From 1-2 on AUTO NEXT or REPEAT is there, so only the gold brackets stay (`GuideNoLabel`).
- **A scene left halfway plays again** on the next visit. That is meant.
- **Not closed, because other work owns it or it needs more than code:** balance, pacing and Gold ([balance](./balance.md), [liveops](./liveops.md)); giants with friends ([world6](./world6.md)), which needs a change in `Stage.home`; the small seeds in three balance tools ([endgame](./endgame.md)), whose fix changes the numbers in the docs.
