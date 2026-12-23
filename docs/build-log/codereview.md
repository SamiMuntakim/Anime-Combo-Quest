# Review of the content release

> **Date:** 2026-12-22 · **State:** checked headlessly · **Design doc:** [persistence and commerce](../05-technical-architecture/persistence-and-commerce-infra.md), [battle sim](../05-technical-architecture/battle-sim-and-playback.md)

## What it is
A review of all code added after commit `e316bf9`: what a dishonest client could get, whether old saves survive, whether client, server and forecast agree on every battle, what is sold, what happens when a mode is switched off, and leftovers. Nothing new for players: two repairs, in the Auction House and in raids.

## Where it lives
| File | What changed |
|---|---|
| [AuctionService](../../src/server/Services/AuctionService.luau) | The usual price of a set piece works; rows with an unknown item are skipped |
| [AuctionIndex](../../src/server/Lib/AuctionIndex.luau) | `known(card)` |
| [RaidService](../../src/server/Services/RaidService.luau) | The missing `Ftue` import: opening an Ultra raid failed with `INTERNAL` |
| [Statuses](../../src/shared/BattleSim/Statuses.luau) | `skipsTurn` removed, nobody called it |
| [Codes](../../src/server/DataPrivate/Codes.luau), [Text](../../src/client/App/Text.luau) | Comments only |
| [auction.spec](../../tests/server/auction.spec.luau), [trials.spec](../../tests/server/trials.spec.luau), [raid.spec](../../tests/server/raid.spec.luau) | New cases, see Checked |

## How to change it
- **A shelf holds more than one kind of item?** Always go from an item to its shelf with `Data/Auction.shelf`, never by writing `kind:id`. Check with `lune run tests/run server/auction`.
- **A new battle mode** copies the last case in `trials.spec`: two finishes at once, the switch off mid-battle, a new visit.

## Decisions
- Replaying before the "too fast" check stays as it is. One finish a second is allowed, and the longest battle found takes a few hundredths of a second to replay, so one player can't stall a server.
- The duplicate sprite files (below) were not deleted: they were committed by hand, outside this task.

## Touches
Auction prices (DataStore `AuctionPrices`, same keys as before). No saved profile fields, ids, numbers or flags.

## Checked
- About 16,700 random battles over every stage, Hard stage, wave sample, event stage, raid, trial, hero episode and Arena: the client's run and the server's replay were equal, the forecast changed nothing, no battle broke a rule. At most 120 inputs (the limit is 120) and 210 turns. Slowest replay 54 ms on a heavily loaded machine.
- A script that wins every stage, trial, episode, raid and wave sample and claims every chest, tier, quest, code and event shop item: nothing went wrong, and a second claim of a chest was refused. A save with everything is about 220 KB of the 4 MB a DataStore key may hold. A save from before the new fields, with an event and a season that no longer exist, loads and works.
- No product, banner or skin on sale uses an upcoming unit or borrowed art; the only new products are one aura and one trail, neither random.
- `tests/battlesim`, `tests/meta`, `tests/content` and `tests/server` passed when they were run; other people were changing files at the time.
- `tests/client` as a whole was not confirmed: the run had not finished after 30 minutes on the loaded machine. `client/trials` passed; `client/story` failed one case (what follows the last boss of a chapter), where the new `ChapterDone` page was being built.
- Nobody has run any of this in Studio: image memory, sounds, gamepad and real DataStores were only read, not tried.

## Known problems and open questions
- **Copied files, removed:** seven `* 2.luau` sprite copies (about 800 KB in every download) and one copied doc, made by macOS file syncing. `.gitignore` now skips `* 2.*`. If a new one shows up, compare it with its original before deleting it.
- **Features that open later than before** (Domains/Ftue, `UNLOCKS`): someone who already had Arena, Pets, Raids, the Season or the Auction House can lose them until they get further. If anyone has played before the release, let an old save keep what it had.
- **Season Premium** can be bought in the shop before the Season screen opens. It is off (`SEASON_PASS`); before turning it on, let `Store.canBuy` ask `Ftue.unlocked(p, "SEASON")`.
- (Read, not tried) An event battle in progress when `EVENTS` is switched off ends with `NO_EVENT` and pays nothing. Older than this release. Trials, Hero Stories and raids do pay out.
- (Read, not tried) A unit frozen by a reaction at the start of its own turn still acts in that turn (BattleSim/Reactions). The same everywhere, so it is a rules question, not a mismatch.
