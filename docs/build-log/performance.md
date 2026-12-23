# Speed and Memory

> **Date:** 2026-12-23 · **State:** built headlessly, never run on a device · **Design doc:** [PRD, D-08](../PRD.md), [studio checklist, section 3](../06-production-and-launch/studio-checklist.md)

## What it is

A tool that counts what the game asks of a phone and compares it with budgets, a test that fails when a budget is exceeded by a quarter, and the cheaper code that brought the biggest figures down. The game looks the same.

## Where it lives

| File | What it does |
|---|---|
| [tools/perf_report.luau](../../tools/perf_report.luau) | The report. Exit code 1 if anything is over budget |
| [tools/perf/Budgets.luau](../../tools/perf/Budgets.luau) | Every figure, its limit, and whether it holds on a phone (`phone`) or only here (`here`) |
| [tools/perf/Scenes.luau](../../tools/perf/Scenes.luau) | What is measured: the prologue, a 44-hit chain at 3x, the town with 20 players, every screen, ten battles in ten worlds, the server |
| [tools/perf/Meter.luau](../../tools/perf/Meter.luau) | Counts writes, instances and images inside the preview's fake Roblox |
| [tests/client/performance.spec.luau](../../tests/client/performance.spec.luau) | Short versions of the scenes, and tests of the new parts of `Sprites` |
| [Sprites.luau](../../src/client/Battle/Sprites.luau) | Small sheets for menus, faces, image destruction, faster decoding |
| [Rig.luau](../../src/client/Screens/Battle/Rig.luau) | `Rig.load`: loads a battle's art behind the loading text, 12 ms per frame |

## How to change it

- **Measure:** `lune run tools/perf_report`, or some sections: `download start battle plaza screens worlds server`.
- **A budget is exceeded:** find the cost first. Raise a limit in `Budgets.luau` only with a reason, written here.
- **A new picture in many colours or sizes:** draw with `Paint.rect` and `Paint.spread`, and mix colours before the pixel loop, not in it.
- **Something that moves every frame:** remember what was written last and skip the same value.
- **A new pose in a menu:** `Figure` uses a small sheet (`IDLE`, `DASH`, `ATTACK`) and loads the whole one by itself when it needs another pose. `whole = true` loads it at once.
- **A new cache of `EditableImage`s:** Luau sees an image as a few bytes and won't hurry to collect it. It has to be destroyed when it leaves the cache; `worlds.lost` in the report must stay 0.

## Before and after

Counts, true on a phone too. "Before" is commit 35d907c.

| | Before | After |
|---|---|---|
| Battle: property writes a frame | 368 | 216 |
| Battle: writes that change something | 174 | 148 |
| Battle: writes that cause a new layout | 70 | 61 |
| Battle: instances | 1,163 | 915 |
| Town, 20 players: writes a frame | 816 | 318 |
| Town, 20 players: images | 54.5 MB | 24.9 MB |
| Heaviest screen: images on it | 39.6 MB | 9.7 MB |
| Images held after opening every screen | 60.9 MB | 34.5 MB |
| Most images in ten battles in a row | 95.6 MB | 88.3 MB |
| Images in town after those | 50.9 MB | 39.7 MB |
| Growth, last three battles against the first three | 11.5 MB | 0.9 MB |
| Images left to Luau's collector | 18 | 0 |
| Pixels painted in the middle of a fight | up to 0.81 Mpx at a transformation | 0.01 Mpx |
| Scripts sent to a client | 7.7 MB, 2.6 packed | 8.2 MB, 2.7 packed (other work grew it) |

Milliseconds in Lune on one computer, for comparison only, taken one after the other on 2026-12-23:

| | Before | After |
|---|---|---|
| Scripts until the prologue's first turn | 864 | 588 |
| Scripts per frame, long chain at 3x | 0.84 | 0.86 |
| Scripts per frame, town with 20 players | 1.59 | 0.63 |
| Painting a menu backdrop | 74 to 101 | 18 to 22 |
| `PaperParade`, `DesertComets`, `GhostLibrary` | 316, 192, 162 | 105, 109, 83 |
| Decoding a big sheet, interpreted / native (an earlier run) | 12.8 / 8.9 | 5.2 / 0.8 |

**A battle's scripts did not get faster**: comparing with the last value costs what the write cost in Lune. The gain there is what Roblox no longer has to do for a write, and only a device can show how much that is.

The server was cheap already and is unchanged: replaying a battle takes about 1 ms, 20 in the same second about 16 ms, all data of the ten worlds 4.9 MB of Luau memory, a plaza tick for 30 players 0.2 ms and 0.8 KB/s to each.

## Decisions

- **Menus use small sheets.** A card needs one pose, not the unit's whole body sheet. This was most of the menus' memory.
- **Images are destroyed, not dropped.** `Sprites.sweep` runs when a screen closes and before a battle loads. It never destroys what a label in the game still shows.
- **Shelves:** bodies 32 MB (was 48), effects and white shapes 48 MB as before. This replaces the figures in [battlelook](./battlelook.md).
- **The Battle screen has no backdrop** (`backdrop = "NONE"`): the arena covered it completely.
- **Not done: loading unit sheets and arenas on demand.** It would save up to 1.8 of 2.7 MB, but turns every `require` of art into a wait. Decide after timing a real join.
- **Not done: partial redraws of menus.** Team remakes 626 instances after a change to the roster, Units 424, others up to 280, but only after something the player did.
- **Limits set with room for work in progress:** instances of the fullest screen 1,200 (Home has 1,045 and gets more townsfolk), new layouts 70.

## Touches

No saved fields, ids or flags. Small edits in files of others: `Router.luau` (sweep, `NONE`), `Screens/init.luau` (comment), `Screens/Battle/init.luau` (`Rig.load` call, `NONE`), `Actor`, `Stage`, `Controls`, `PixelText`, `Icons` in `src/client/Battle` (skip equal writes, faces), `UI/Figure`, `UI/Button`, `UI/CosmeticFx`, `UI/Paint`, `UI/Backdrop`, `UI/Scenes/{Brush,PaperParade,DesertComets,GhostLibrary,UpsideDown}`, `Stages/Worlds/Pen`, `Summon/{Reveal,Cutscene}` (`whole = true`).

## Checked

- `lune run tools/perf_report`: everything within budget. `lune run tests/run client/performance`: 13 passed. The town scenes ran on a copy of the repo with the shape of `trail_ink_drops` put in the right table (see below).
- Pictures before and after, compared pixel by pixel: 16 screens on a phone and 24 moments of the battles `s10-10` and `s2-05`. Equal, except 20 pixels in one frame of Black Wolf's ultimate (the cropped effects sheet rounds differently at a pixel's edge) and Black Wolf's recolours, which another task changed on purpose (`SKIN_FROM_ON`; without it they are equal). 194 painted pictures and 19 event scenes have equal hashes.
- On the copy: `screens` 50, `battle` 24, `stages` 13, `summon` 14, `team` 10, `units` 16, `town` 10, `cosmetics` 5, `content/sprites` 134, `content/arenas` 19 passed. `herostories`: 9 passed, 1 failed ("Skip" is covered by a target box); it passes with only this task's changes, so it comes from the new opening of a battle in `Screens/Battle/init.luau`.
- With only this task's changes: `app`, `arena`, `ambience`, `auction`, `battlelook`, `checkin`, `codes`, `credits`, `event`, `hub`, `inbox` passed.
- Not run: `season`, `shop`, `quests`, `raid`, `profile`, `pets`, `story`, `trials`, `settings`, `ways` and the other specs of the screens. The computer was shared.
- StyLua, Selene and luau-lsp are clean for the changed game files. In `tools/`, luau-lsp can't find `@lune`.

Nobody has checked a frame rate, Roblox's own memory figure or a join on any device.

## Known problems and open questions

- **The town crashes for whoever sees `trail_ink_drops`** (not from this task): its shape `blot` is in `CosmeticLooks.STAMPS`, but trails look in `CosmeticLooks.BITS`. Move it there and draw it with the letters a, b, w and d.
- **Does Roblox keep a second copy of each `EditableImage` on the graphics chip?** Then all image figures double: about 175 MB in a battle. Checklist step 3.
- **First opening of an event screen** still paints for a long time (`AuroraStation`, `ClockworkRelay`, `UpsideDown` are the slowest). Fix: paint a band per frame in `Paint.picture`.
- **61 new layouts a frame in a long chain** come from flying numbers, sparks and actors that move. If layout is the long bar in the MicroProfiler, move fewer nodes per hit.
- **Image memory is freed at screen changes only.** Inside one screen the shelves alone limit it.
- **The millisecond budgets are loose** because the computer may be busy. They catch a tenfold mistake, no more.
