# Checked against the real Roblox API

> **Date:** 2026-12-23 · **State:** checked headlessly, against Roblox 0.751.0.7511598 and the creator docs of that day · **Design doc:** [meta architecture](../05-technical-architecture/meta-architecture.md), [Studio checklist](../06-production-and-launch/studio-checklist.md)

## What it is
The game has only run against our own fake Roblox. This compares all of `src/` and `default.project.json` with Roblox's published API dump and documentation, fixes what differed, and makes the fakes refuse what Roblox refuses.

## Where it lives
| File | What it does |
|---|---|
| [tools/roblox_check.luau](../../tools/roblox_check.luau) | The command. `update` fetches the newest API dump |
| [tools/roblox_check_lib.luau](../../tools/roblox_check_lib.luau) | API lookups, the source scan, the project check (`NEEDED`), `checkPlain` for remotes and DataStores |
| [tools/roblox_check_api.luau](../../tools/roblox_check_api.luau) | Generated, 70 KB: the classes and enums we use |
| [Instances](../../tools/ui/preview/Instances.luau), [World](../../tools/ui/preview/World.luau), [Signal](../../tools/ui/preview/Signal.luau) | The strict fake client |
| [FakeServer](../../tests/lib/FakeServer.luau) | The strict fake server |
| [robloxapi.spec](../../tests/content/robloxapi.spec.luau), [engine.spec](../../tests/client/engine.spec.luau) | Tests |

## How to change it
- **Check everything:** `lune run tools/roblox_check` (about a second), or `lune run tests/run robloxapi`, which `scripts/check.sh` includes.
- **"X is not in tools/roblox_check_api":** the class or enum is new in our code. Run `lune run tools/roblox_check update`. It takes every class named in `src/`, plus the list `MORE` in the command. It downloads only and sends nothing about the game.
- **"the preview has no Class:Method yet":** Roblox has it, the fake doesn't. Add it to `methods` in Instances.
- **A weak table with instances as keys** is reported, because Luau can forget an instance that is still in the game. Where a lost entry does no harm, end the line with `-- only a cache`.
- **Event order:** client tests run with deferred events. `SIGNALS=Immediate lune run tests/run client/x` gives the other behaviour.

## What was wrong, and fixed
Certain (the documentation says so):
- **Answers could overtake the data they belong to.** Screens read the profile right after `Net.request`, but Roblox promises no order between a RemoteFunction and a RemoteEvent, and defers events in its templates. With deferred events nine client tests failed: no "Put on" after opening a gift or buying a skin, no revive after a lost wave, a wrong "Next" after the last trial. Now each `Sync` has a number `n`, the server returns the newest number as a second value with every answer, and [Net](../../src/client/App/Net.luau) waits for it, 3 seconds at most (`SYNC_WAIT`).
- **`Workspace.SignalBehavior` was not set**, so the order of events depended on how the place was made. It is `Deferred` in [default.project.json](../../default.project.json).
- **Turned things weren't cut off by their frame** without `StarterGui.ClipsDescendantsSupportsRotation`. Now `Enabled` in the project file.
- **Outlines could keep an old width after a resize**: they were in a weak table. [Label](../../src/client/UI/Label.luau) keeps the width as the attribute `Width` on the stroke; `Label.setCanvasScale(scale, gui)` has a new argument.
- **The type check allowed members only plugins or Roblox itself may use.** [check.sh](../../scripts/check.sh) uses `globalTypes.None.d.luau` now. Nothing in `src/` used one.

Likely:
- **Analytics budget:** the 120 calls a minute on top of 20 per player are for the whole game; each server counted them for itself. [AnalyticsService](../../src/server/Services/AnalyticsService.luau) uses 20 per player.
- **Friendly battles in Studio's 2-player test** failed, as test players have negative ids ([ArenaService](../../src/server/Services/ArenaService.luau)).

## What the fakes refuse now
Unknown, read-only, locked and deprecated members; events and methods of another class; `Instance.new` of what can't be created; fake services with members Roblox doesn't have; images over 1024 pixels a side; gradients with more than 20, unordered or incomplete keypoints; more than 10 events setting each other off; mixed tables, gaps, NaN, functions, broken UTF-8 in remotes, DataStores and MemoryStore; DataStore names and keys over 50 letters, values over 4,194,304; ordered values that aren't whole and positive; MemoryStore keys (and, to be careful, names) over 128, values over 32 KB; messages over 1 KB; waiting inside `UpdateAsync`.

## Limits and our numbers
| Limit | Ours |
|---|---|
| Script source 200,000 letters | longest 180,742 (`jade_empress/Body`). A bigger sheet has to be split |
| EditableImage 1024 × 1024 | widest sheets are exactly 1024 |
| Unreliable message 1,000 bytes | at most 48 × 7 = 336 |
| DataStore value 4 MB, and 4 MB a minute per key | a save about 220 KB ([codereview](./codereview.md)) |
| DataStore writes: server 60 + 40 per player, game 300 + 20 per player a minute | a save every 5 minutes and at most one or two Arena writes a minute per player; auctions at most 5 × (6 + 2 per player) |
| Ordered store: writes 30 + 5, lists 5 + 2 per player a minute | 30 writes, under 2 lists |
| MemoryStore 1,000 + 120 per player units a minute | an auction shelf at most every 30 seconds |
| AnalyticsService: 10 currencies, 100 event names, 100 steps, 3 fields | 7 currencies, fewer than 70 names, 11 steps, 3 fields |
| Shutdown 30 seconds | not measured with a full server |

## Looked at and fine
- Every service is used on the side where it works. `ProcessReceipt` is called legacy but still works; the reason to keep it is at the top of CommerceService.
- **Text filtering:** nothing a player types is shown to anyone else. The text boxes are for codes and prices; names are Roblox display names. A feature that shows typed text needs `TextService:FilterStringAsync`.
- With `CharacterAutoLoads` off Roblox doesn't copy StarterGui; ours are made by script, in PlayerGui. LocalScripts start after the game has loaded, so `script.X` and `ReplicatedStorage.Shared` are there; the remotes are waited for.
- StreamingEnabled only concerns Workspace, which is empty.
- Require paths and loops: the type checker and both fakes stop at them.

## Touches
`Protocol.Sync.n` (new, optional), the second return value of `Request`. One comment in AuctionService with old limits, two marks in `UI/CosmeticFx`. No saved fields, ids or flags.

## Checked
- On commit 35d907c plus this work: every client spec file except `client/screens` passed with the strict fakes and deferred events, run file by file; `tests/server` 124 of 124.
- In the shared folder, while others were editing: `robloxapi` 6, `client/engine` 2, `client/performance` 13, `lune run tools/roblox_check` 0 problems in 602 files. `tests/server` 126 of 127: `hub.spec` line 150 fails, in plaza code that was being changed.
- `client/screens` was only run in part (six of its cases, all passed). It now has 24 kinds of player on two devices at about 16 seconds of CPU each, so it takes over ten minutes alone; the strict fakes add about 2%.
- `rojo build` writes both new settings into the place file; the `None` type definitions find nothing in `src/` at the base commit.
- Nothing was opened in Studio.

## Known problems and open questions
- The 200,000 letters are known from Studio's own error message, not from the documentation.
- The fake server still runs events at once. With deferred ones three server tests fail, all because the test looks in the same moment (hub, raid, services); the code is fine.
- The scan sees what is written out. A property name in a variable is only checked when a test runs that code.
- **Worth trying in Studio for memory:** `AssetService:CreateDataModelContentAsync` turns a finished `EditableImage` into fixed content, after which the image can be destroyed. The documentation says this saves a significant part of the budget. It waits, so `Sprites.draw` would have to become asynchronous. Its budget is a "server storage budget" nobody explains.
- `Paint.picture` remembers a failed picture for good, while `Sprites.shared` tries again.
- What only Studio can answer is in the [checklist](../06-production-and-launch/studio-checklist.md).
