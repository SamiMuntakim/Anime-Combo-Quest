# Playthrough

> **Date:** 2026-12-23 · **State:** built headlessly, never compared with Studio · **Design doc:** [studio-checklist](../06-production-and-launch/studio-checklist.md)

## What it is
A bot that plays the whole game as one save. It runs the real client app against the real server code, taps only what is on screen, and reports anything a first Studio session would trip over: errors, warnings, refused requests, wrong balances, a guide arrow at something impossible, leaks, and switched-off features that show.

## Where it lives
| File | What it does |
|---|---|
| [tests/lib/PlaythroughLink.luau](../../tests/lib/PlaythroughLink.luau) | One clock for client and server, and one ordered queue between them (0.06 s each way). Join, leave, copy a save |
| [tests/lib/Playthrough.luau](../../tests/lib/Playthrough.luau) | The bot: taps, battles, story, modes, crawl, and all checks |
| [tests/client/playthrough.spec.luau](../../tests/client/playthrough.spec.luau) | Short version in the suite: 4 plays and 4 regression tests, about 40 s |
| [tools/playthrough.luau](../../tools/playthrough.luau) | Long version, one process, 5 to 7 minutes |

## How to change it
- **Play everything:** `lune run tools/playthrough` (Studio flags) or `lune run tools/playthrough live device=phone`. Exits with an error if it found a problem. All options are at the top of the file.
- **Look at one chapter:** `saves=<folder>` writes a save after each chapter; `from=<folder>/chapter6.json do=modes` goes on from there.
- **A new mode:** add a block to `Playthrough.modes`. **A new flag:** add the words players would read to `WORDS`, so the live run looks for them.
- **A refusal that is fine:** add the request to `RETRIES`, with the reason. It only excuses `BUSY`, `RATE_LIMITED` and `TOO_FAST`.
- **A bug found:** put a small test under "Found by the playthrough" in the spec.

## Decisions
- **Strength is given, not earned.** The tool writes resources into the save while the player is away: 3,000,000 Gold, 3,000,000 Training XP, 20,000 awakening material, 5,000 ore and 3,000 Gems at the start of each chapter from the 2nd, and after a defeat. The bot spends them with the real buttons. So this says nothing about pacing; see [balance](./balance.md) and the pacing entry.
- **The clock is virtual** and starts on 2027-04-01, when an event and a season run.
- **Battles run on Auto**, except Combo Trial `t1-03`, which the bot solves by tapping moves and targets.
- **Crawls use a copy of the save**, because tapping everything also spends everything.
- **`Auction.sync` may be refused** with `RATE_LIMITED` when the screen is reopened quickly. The player sees nothing.
- **`CutsceneTap` may be off the canvas.** The tap area of an Ult cutscene on the Summon screen is three screens wide on purpose. Only the bot allows it, `Page.problems` still reports it.

## Bugs found and fixed
| Bug | Fix | Test |
|---|---|---|
| Back did nothing on a finished summon result | `Screens/Summon/Reveal.luau`: not sticky once finished | yes |
| Empty inbox promised gifts from friends with `GIFTS` off | `Screens/Inbox.luau` | yes |
| "Event" offered as a team name with `EVENTS` off | `Screens/Team/Presets.luau` | yes |
| First-win rewards of four kinds in 9 px letters | `Screens/Stages/Detail.luau`, and `Text.short` in `App/Text.luau` takes the number from which it shortens | yes |
| "Jumps in on high float or low float" in 11 px letters, now "After ..." | `Screens/Units/KitTab.luau`, `Screens/Trials/Hero.luau` | KitTab only |

## Touches
- `tests/lib/FakeServer.luau`: option `time` (a clock from outside) and `server.pulse()`. Without `time` it works as before.
- No saved fields, ids, flags or numbers changed.
- One line each in the [README](../../README.md) and the [studio checklist](../06-production-and-launch/studio-checklist.md).

## Checked
All runs were on a copy of the tree, because other work was changing it.

| Run | Result |
|---|---|
| `lune run tools/playthrough`, new player to the credits, modes, crawls and leaks after chapters 2, 4, 6, 8, 10 | 207 battles, 75 joins, 966 requests, 2,807 taps, 388 s, 0 problems |
| `lune run tools/playthrough live device=phone`, the same with a public server's flags | 193 battles, 56 joins, 810 requests, 2,440 taps, 295 s, 0 problems |
| A player who gets nothing and follows the tips after a defeat | Through 1-10; lost 1-5 or 1-6 once and 1-10 two or three times. Before the pacing work ended |
| `lune run tests/run client/playthrough` | 8 passed, 36 to 40 s |
| `server/`, `client/` summon, team, inbox, stages, trials, text, shop | All pass |
| `client/units` | 15 passed, 1 failed, see below |
| Five faults put in on purpose: a leak, a bad guide target, a switched-off card, an unsynced wallet, a wrong request name | All five reported |

It leaves in the middle of battles, scenes, a Margins fight and a raid, and right after a summon and a purchase. It covers Codex, Margins, waves, Hard Mode, Trials, Hero Stories, arena, raids, pets, events, season, auction, shop, inbox and quests.

**What the fake Roblox can't show:**
- How anything looks or sounds. Text sizes are estimates from font tables.
- Speed, image memory and heat on a device.
- Real DataStores, MemoryStores, network delays and their limits.
- Real Robux prompts, receipts and Roblox's own windows.
- How touch and gamepad feel, and gamepad focus.
- Several real players at once. Raids and gifts have one client here.
- The engine's exact order of events.

## Known problems and open questions
- **`client/units`** failed on the old level of awakening 4; the test was corrected and passes ([pacing](./pacing.md)).
- **A tap on a move before the turn starts still does nothing**, but it no longer looks as if it did: with Auto off the move cards are faded and silent until a unit is asked (`Controls.refresh`). Remembering the tap was rejected: the cards then still belong to the unit before.
- **A crawl taps one of each kind of tile**, not all of them, at most 700 taps.
- **Three type notes** remain in `tests/lib/Playthrough.luau`. `scripts/check.sh` checks types in `src` only.
