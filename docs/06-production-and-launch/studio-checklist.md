# Studio Checklist and Launch Setup

> **Parent:** [OVERVIEW.md](./OVERVIEW.md) · **How it works:** [meta-architecture.md](../05-technical-architecture/meta-architecture.md)

The menus, shop, economy, saves and live events are tested headlessly with a fake Roblox. **The game has run in Studio, but nobody has worked through this list, and it has not run on a phone.** Do this first.

## 1. First run in Studio

Run `rojo build default.project.json -o game.rbxl`, open that file, then `rojo serve`, connect, press Play. Build first: the live connection can't set `StarterGui.ClipsDescendantsSupportsRotation` and `Workspace.SignalBehavior`, scripts and plugins aren't allowed to. In a place made another way, set them by hand to *Enabled* and *Deferred*. Studio has every feature switched on, keeps its own saves (`Studio…` DataStores) and makes every purchase free while a product has no Roblox id. Turn on *Game Settings → Security → Enable Studio Access to API Services* to test saving; without it everything is forgotten when you press Stop.

| # | Do this | Expect |
|---|---|---|
| 1 | Join with a new save | The prologue battle starts by itself, on Auto |
| 2 | Win it | Four starters, 1,000 gems, then the hub with a guide arrow at Summon |
| 3 | Follow the arrow to Stage 1-5 | It never points at something you can't do |
| 4 | Watch the Output window all the while | No red errors and no yellow warnings from our scripts |
| 5 | Turn Auto off, pick moves yourself, win | Rewards are paid. "Trouble" here means client and server disagreed |
| 6 | Press Stop, then Play | Gold, units, team and settings are as you left them |
| 7 | Buy one of each kind in the shop | You get it once; it is still there after rejoining |
| 8 | Leave during a battle, then rejoin | Nothing lost, nothing paid |
| 9 | *Test → 2 Players*: send a gift, buy the server celebration | The friend gets it in the inbox; both see the fireworks |
| 10 | Emulate a phone with a notch, then a tablet | Nothing under the notch or the Roblox buttons; all text readable |
| 11 | Set a policy-restricted region in *Test → Player Emulator* | Screens that policy forbids are gone |
| 12 | A real phone, 2× speed, full chain | Smooth, no long pauses |
| 13 | *Test → 2 Players*, both past Stage 2-10, API access on: make a guild with one, join with the other, attack the boss, press Stop, then Play | Both are still in it, points and damage are there |
| 14 | In the published game, on two servers: play in the same guild from both for a few minutes | Each sees the other's points within about three minutes, and nothing is lost |
| 15 | In the published game: a rude guild name, then a normal one | The first is refused, the second works |

Before a session, `lune run tools/playthrough` goes through most of rows 1 to 8 with a bot, from a new save to the credits ([build log](../build-log/playthrough.md)). It can't replace them, and says nothing about rows 9 to 12.

### What only the real engine can tell

`lune run tools/roblox_check` compares the code with Roblox's API and the fakes refuse what the documentation forbids ([build log](../build-log/robloxcheck.md)). The documentation doesn't answer these, so look at them on purpose:

| # | Look at | Why, and where to go if it is wrong |
|---|---|---|
| 1 | Open Units, Shop and Summon and watch the first second | Roblox shows only one new or changed `EditableImage` per frame, so a screen with 30 new pictures may fill up over half a second. If it is ugly: fewer, bigger pictures, or hold the screen back (`Battle/Sprites`, `UI/Paint`) |
| 2 | Fighters that look left, in battle and on the plaza | They are mirrored with a negative `ImageRectSize`, which works but isn't documented for images made in code (`Sprites.show`) |
| 3 | Scroll the Units grid to the end; change the window size with it open | `UI/Grid` reads `AbsoluteCanvasSize` right after setting `CanvasSize`, inside a `UIScale`. Missing rows mean the engine updates it a frame later |
| 4 | Turned things at an edge: the bars between two screens, light beams in the Arena, a fighter in the shop preview | They must be cut off at the edge of their frame (`ClipsDescendantsSupportsRotation`) |
| 5 | Make the window much bigger and smaller | Outlines of titles grow and shrink with the text (`Label.setCanvasScale`) |
| 6 | A touch device | No thumbstick or jump button: there is no character (`CharacterAutoLoads` is off). If they show, turn off `GuiService.TouchControlsEnabled` |
| 7 | *Test → 2 Players*: a friendly Arena battle | Test players have negative user ids; that is meant to work |
| 8 | A full save on a slow phone | Joining sends the whole profile in one message, up to about 220 KB. Roblox names no limit for reliable messages. Look at the time from joining to the hub |
| 9 | The [data store and memory store dashboards](https://create.roblox.com/docs/cloud-services/data-stores/observability) after the first public day | No throttled requests. Limits and our share are in the build log |

## 2. Before the public test

| What | How |
|---|---|
| **Allow image APIs** | *Game Settings → Security → Allow Mesh / Image APIs*. **Without it a published game shows no art at all**: every picture is made with `EditableImage`. Studio doesn't warn about it. Check the first published build before anything else. |
| **Speed and memory on a real phone** | Work through [section 3](#3-speed-and-memory-on-a-phone). Nobody has seen this game on a phone, so 60 FPS is a hope until then. |
| **Landscape** | Set in `default.project.json` (`ScreenOrientation`). Turn the phone upright and check that the game stays sideways. |
| **Roblox's own windows** | On a computer: no player list, and the chat starts closed at the bottom right. This has only been checked by reading. |
| **Server size** | *Game Settings → Places*: 20 players to start with, 30 at most. |
| **Paid random items** | Answer yes in the experience questionnaire: Gems come in Robux bundles, so summons count. |
| **Create the three products** | `BUNDLE_STARTER` (developer product, 99, **not** listed on Roblox's shop page), `PASS_COMBO_SOUND` (pass, 35), `PRODUCT_XP_5` (developer product, 29). Paste the ids into `ROBLOX_IDS` in `src/shared/Data/Products.luau`. |
| **Upload the finisher sounds** | `assets/sounds/finisher_*.wav`; `tools/sound/upload.py` does it (below). A test refuses to sell a sound that isn't uploaded. |
| **Refund webhook** | Host a small endpoint for Roblox's refund notice. It adds `[purchaseId] = true` to the DataStore `Refunds` under the player's user id. The game takes the item back on the next join. |
| **Unit art** | The four Rares and Cherry Blossom Medic wear recoloured enemy art until their own is drawn (`STAND_INS` in `src/client/Battle/Manifests.luau`). |
| **One real purchase of each kind** | In a private published place. Prompts, receipts and analytics can't be fully tested in Studio. |

## 3. Speed and memory on a phone

The target is 60 FPS and never below 30 on an Android phone with 4 GB ([PRD, D-08](../PRD.md)). `lune run tools/perf_report` counts what the game asks of the phone and prints it beside a budget ([Budgets.luau](../../tools/perf/Budgets.luau)):

- **True on a phone too:** megabytes of our images, number of instances, property writes per frame, size of the scripts.
- **Not true on a phone:** everything in milliseconds. That is Lune on a computer: no engine, no layout, no drawing. Use it only to compare two versions.

Measure this in a **published** place (Studio has an image limit too, but a phone's may be lower). Open the Developer Console with `/console`; the MicroProfiler is in Roblox's settings menu.

| # | Do this | We expect | If not |
|---|---|---|---|
| 1 | Join with a new save, on mobile data. Time it from the tap to the first turn of the prologue | 2.7 MB of scripts packed; 0.6 s from the start of our code to the units, plus the phone's own work | Load arenas and unit sheets when they are needed: they are 1.8 of the 2.7 MB |
| 2 | Open every screen once, watch for a freeze | Each backdrop is painted once, on first use. Slowest: the event scenes `AuroraStation`, `ClockworkRelay`, `UpsideDown` | Spread the painting in `Paint.picture` over frames, as `Rig.load` does for sheets |
| 3 | Memory tab after that | Our images hold about 35 MB, 25 in a town with 20 players. Roblox may keep a second copy on the graphics chip: look at the texture rows too | Lower the two `newShelf` sizes in `src/client/Battle/Sprites.luau` (48 MB bodies, 32 MB silhouettes) |
| 4 | A battle in each of the ten worlds in a row, note the memory after each | 67 to 87 MB of images, no climb from the first to the tenth, about 40 MB back in town | Something isn't destroyed: compare with `lune run tools/perf_report worlds` |
| 5 | A chain of 20 hits or more at 3×, MicroProfiler open | 60 FPS. About 220 property writes a frame, 60 of them make Roblox lay out again | Layout is the long bar: move fewer nodes per hit (numbers, sparks). Scripts are: see the entry below |
| 6 | The town with 20 players in auras and trails, fireworks on | 60 FPS. About 320 writes a frame, 1,300 instances | Draw fewer auras of others on phones |
| 7 | The loading text before a battle | It moves, and is gone within 2 seconds | Raise `LOAD_TIME` in `src/client/Screens/Battle/Rig.luau` if it is smooth but slow |
| 8 | Art goes missing after a while | It doesn't | The phone's image memory is full: as in 3, or upload the sheets as real images |

Write the figures and the name of the phone here. How each cost was brought down: [build log](../build-log/performance.md).

## 4. Switching things without a release

Save a value under the key `config` in the DataStore `LiveConfig` (Studio: `StudioLiveConfig`). Servers read it every minute:

```lua
{ flags = { EVENTS = true, GIFTS = false }, disabledProducts = { "PRODUCT_XP_5" } }
```

**If a unit's art has to go** (a takedown notice), add its id: `disabledArt = { "yellow_flash" }`. Within a minute that unit is a grey stranger everywhere; players keep it and it plays the same. Its name and move names are in the code and need a release.

The flags and their milestones are in `src/shared/Meta/Flags.luau`. Events and seasons also have dates: see the [LiveOps calendar](../04-economy-and-liveops/liveops-calendar.md).

## Upload the sounds and music

Everything is made by script. Sami approved 40 sounds and seven songs (`plaza`, `summon`, `battle`, `boss`, `pvp`, `victory`, `defeat`) on 2026-12-23, from a web page. **Nobody has listened to the 14 sounds of `make_story_sounds.py` and the 17 songs of `world_songs.py` and `worlds.py` yet.** What sounds wrong is changed in those files, in `make_sounds.py`, `make_music.py` and `make_world_music.py` (instruments and balance) or in `songs.py` (notes), all in `tools/sound`, and made again.

1. Listen to the new ones, and to any sound you changed, on a phone speaker and on headphones: a file can't be replaced once it is up. Let each loop run round twice: the seam should be inaudible. If a tune reminds you of a song you know, change it before it is uploaded.
2. Make an API key on the [Creator Dashboard](https://create.roblox.com/dashboard/credentials) with the *Assets* API, read and write. Keep it secret; the script never saves it.
3. Run the upload with the id of the account that owns the game (or `--group` and the group's id). It asks for the key, uploads all 78 and writes the ids into `src/client/Battle/SoundIds.luau` and `src/client/UI/SongIds.luau`. Uploads are moderated and there is a monthly limit; if it stops, run it again and it goes on from there. Commit the tables and `tools/sound/uploaded.json`.

   ```powershell
   python tools/sound/upload.py --user YOUR_USER_ID
   ```

4. If a sound is silent in the published game, give the experience permission to use it (*Permissions* on the asset in *Development Items → Audio*).
5. Play and check: town, summon (song goes quiet in the Mythic cutscene), a fight in each world, a boss, the Arena, a raid, a story scene, a win and a loss. The Music slider is now in Settings.

An id of 0 is safe to ship: a sound uses its Roblox stand-in, and a song is played by its `standIn` or is silent. The exception is a finisher on sale, which a test refuses.
