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

## After the 200px art

Painted heroes and pirates (200 pixels tall, up to ten sheets of effects each) were merged with this work on 2026-12-23. They need more of everything, so these limits went up:

| | Pixel art | With painted art | Limit, before and now |
|---|---|---|---|
| Scripts sent to a client | 8.2 MB, 2.7 packed | 16.0 MB, 5.1 packed | 9 and 3.2, now 17 and 5.5 |
| Of that, unit sheets, packed | | 3.9 MB | 2.2, now 4.3 |
| Source run before the prologue's first turn | | 3.2 MB | 3, now 3.5 |
| Pixels painted by then | | 6.7 Mpx | 5, now 7 |
| Battle: property writes a frame | 216 | 244 | 230, now 255 |
| Battle: writes that change something | 148 | 176 | 170, now 185 |
| Battle: writes that cause a new layout | 61 | 81 | 70, now 85 |
| Images held in a heavy battle | | 80 MB | 55, now 85 |
| Town, 20 players: images | 24.9 MB | 36.1 MB | 32, now 40 |
| Most images in ten battles in a row | 88.3 MB | 148.6 MB | 95, now 155 |
| Images in town after those | 39.7 MB | 56.3 MB | 50, now 60 |

Every frame of painted art has its own size, which is where the extra writes come from. Images left to the collector are still 0. The next section replaces the image figures of a battle.

## Effects come and go with each move

With the 200px art, Studio's log said "Failed to create empty EditableImage ... reaching memory budget limits", and effects such as the Ult of Limitless Frost didn't show: they were painted last, and a missing picture is no error in the game.

- **Effects are on no shelf.** `Sprites.holdEffects` keeps the sheets of a move, and the last one to let go destroys them. `Player.prepare` holds those of the next move while the one before it plays, or the Attack and Skill of a unit whose turn begins. Every label in `Fx` holds its own too.
- **They are painted a little every frame** (`SLICE`, 6 ms). What isn't ready when it has to show is finished at once, which is a hitch.
- **Silhouettes of painted art have half the size**, a quarter of the memory. Pixel art keeps them whole: its pixels are bigger.

| | Before | Now | Limit, before and now |
|---|---|---|---|
| Most images at any moment of the fight `s10-10` | 128 MB | 74 MB | a test plays it with 100 MB |
| Images held in a heavy battle | 80 MB | 41 MB | 85, now 50 |
| Most images in ten battles in a row | 148.6 MB | 86.6 MB | 155, now 95 |
| Pixels painted while a fight plays | 0.01 Mpx | 9.3 Mpx | 0.6, now 12 |
| Frames over 20 ms in Lune, `s10-10` and `s9-10` at 1× | 0 after loading | 0 and 1 | |
| The same at 3× | 0 after loading | 4 and 4 | |

Shelves are now 48 MB for bodies, 32 MB for silhouettes and 8 MB for portraits. Not checked in Studio or on a phone yet.

## Every effect has pictures of its own

On 2026-12-26 effects were missing again: Studio's log of one session had 4,890 "Failed to create empty EditableImage" warnings. The heroes added since then share big, mostly empty effect sheets, and a move loaded every sheet it touched: 37 MB for Oath Keeper's Ult.

- **The importer cuts the empty border off every frame** and gives each effect its own picture (`effect_pages`), so a move loads only what it shows. That Ult is now about 12 MB, Light Hawk's 8 (was 21), Midnight Regent's 4 (was 15). The border goes equally on opposite sides, so placing and turning didn't change.
- **Without memory, the art of forms nobody is in goes first** (`Sprites.spare`, `Sprites.wear`). It is painted again when a unit changes, which is a short hitch.
- **An effect that failed is tried again while it lasts** (`RETRY`). Before, one failure left it blank for the whole move.
- **Whole bodies that only menus showed leave the shelf** before a battle loads.

The heaviest team there is (Oath Keeper, Black Wolf, Light Hawk, Midnight Regent in `s10-10`) peaked at 146 MB and now at 119, or less if the device has less. 103 MB of that are bodies and silhouettes. A test plays it with 100 MB and expects no empty effect. Roblox names no limit, so check Studio's log for that warning after adding heroes.

## Decisions

- **The download limit is 50 MB packed** (Sami, 2026-12-24; it was 8.2), to leave room for more 200px heroes. Unit sheets went from 6.7 to 48 and unpacked scripts from 24 to 150 to match. The game was at 7.8 MB packed that day. How long a join takes on a phone is still unmeasured.
- **Menus use small sheets.** A card needs one pose, not the unit's whole body sheet. This was most of the menus' memory.
- **Images are destroyed, not dropped.** `Sprites.sweep` runs when a screen closes and before a battle loads. It never destroys what a label in the game still shows.
- **Shelves:** bodies 32 MB (was 48), effects and white shapes 48 MB as before (changed twice since, above). This replaces the figures in [battlelook](./battlelook.md).
- **The Battle screen has no backdrop** (`backdrop = "NONE"`): the arena covered it completely.
- **Not done: loading unit sheets and arenas on demand.** It would save up to 1.8 of 2.7 MB, but turns every `require` of art into a wait. Decide after timing a real join.
- **Not done: partial redraws of menus.** Team remakes 626 instances after a change to the roster, Units 424, others up to 280, but only after something the player did.
- **Limits set with room for work in progress:** instances of the fullest screen 1,200 (Home has 1,045 and gets more townsfolk), new layouts 70.

## Touches

No saved fields, ids or flags. Small edits in files of others: `Router.luau` (sweep, `NONE`), `Screens/init.luau` (comment), `Screens/Battle/init.luau` (`Rig.load` call, `NONE`), `Actor`, `Stage`, `Controls`, `PixelText`, `Icons` in `src/client/Battle` (skip equal writes, faces), `UI/Figure`, `UI/Button`, `UI/CosmeticFx`, `UI/Paint`, `UI/Backdrop`, `UI/Scenes/{Brush,PaperParade,DesertComets,GhostLibrary,UpsideDown}`, `Stages/Worlds/Pen`, `Summon/{Reveal,Cutscene}` (`whole = true`).

## Checked

- `lune run tools/perf_report`: everything within budget. `lune run tests/run client/performance`: 13 passed. The town scenes ran on a copy of the repo with the shape of `trail_ink_drops` put in the right table: at the time it was in the wrong one, which is fixed.
- Pictures before and after, compared pixel by pixel: 16 screens on a phone and 24 moments of the battles `s10-10` and `s2-05`. Equal, except 20 pixels in one frame of Black Wolf's ultimate (the cropped effects sheet rounds differently at a pixel's edge) and Black Wolf's recolours, which another task changed on purpose (`SKIN_FROM_ON`; without it they are equal). 194 painted pictures and 19 event scenes have equal hashes.
- On the copy: `screens` 50, `battle` 24, `stages` 13, `summon` 14, `team` 10, `units` 16, `town` 10, `cosmetics` 5, `content/sprites` 134, `content/arenas` 19 passed. `herostories`: 9 passed, 1 failed ("Skip" is covered by a target box); it passes with only this task's changes, so it comes from the new opening of a battle in `Screens/Battle/init.luau`.
- With only this task's changes: `app`, `arena`, `ambience`, `auction`, `battlelook`, `checkin`, `codes`, `credits`, `event`, `hub`, `inbox` passed.
- Not run: `season`, `shop`, `quests`, `raid`, `profile`, `pets`, `story`, `trials`, `settings`, `ways` and the other specs of the screens. The computer was shared.
- StyLua, Selene and luau-lsp are clean for the changed game files. In `tools/`, luau-lsp can't find `@lune`.

Nobody has checked a frame rate, Roblox's own memory figure or a join on any device.

## Known problems and open questions

- **Does Roblox keep a second copy of each `EditableImage` on the graphics chip?** Then all image figures double: about 175 MB in a battle. Checklist step 3.
- **First opening of an event screen** still paints for a long time (`AuroraStation`, `ClockworkRelay`, `UpsideDown` are the slowest). Fix: paint a band per frame in `Paint.picture`.
- **61 new layouts a frame in a long chain** come from flying numbers, sparks and actors that move. If layout is the long bar in the MicroProfiler, move fewer nodes per hit.
- **Image memory is freed at screen changes only.** Inside one screen the shelves alone limit it.
- **The millisecond budgets are loose** because the computer may be busy. They catch a tenfold mistake, no more.
