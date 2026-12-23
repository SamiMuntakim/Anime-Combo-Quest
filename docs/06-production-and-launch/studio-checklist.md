# Studio Checklist and Launch Setup

> **Parent:** [OVERVIEW.md](./OVERVIEW.md) · **How it works:** [meta-architecture.md](../05-technical-architecture/meta-architecture.md)

The menus, shop, economy, saves and live events are tested headlessly with a fake Roblox. **None of it has run in Studio or on a device yet.** Work through this list first.

## 1. First run in Studio

Run `rojo serve`, connect, press Play. Studio has every feature switched on, keeps its own saves (`Studio…` DataStores) and makes every purchase free while a product has no Roblox id. Turn on *Game Settings → Security → Enable Studio Access to API Services* to test saving; without it everything is forgotten when you press Stop.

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

## 2. Before the public test

| What | How |
|---|---|
| **Allow image APIs** | *Game Settings → Security → Allow Mesh / Image APIs*. **Without it a published game shows no art at all**: every picture is made with `EditableImage`. Studio doesn't warn about it. Check the first published build before anything else. |
| **Memory on a real phone** | In a published place, on a phone with 4 GB: open every screen, then play ten battles. Studio has no image limit and Roblox publishes none. We measure about 60 MB in menus and 100 MB in a battle. Watch it over ten battles in a row: if it keeps climbing, Roblox doesn't free images when their last label goes, and `trim` in `Sprites.luau` has to destroy them. If art goes missing, lower the two `newShelf` sizes in `src/client/Battle/Sprites.luau`, or upload the sheets as real images. |
| **Landscape** | Set in `default.project.json` (`ScreenOrientation`). Turn the phone upright and check that the game stays sideways. |
| **Roblox's own windows** | On a computer: no player list, and the chat starts closed at the bottom right. This has only been checked by reading. |
| **Server size** | *Game Settings → Places*: 20 players to start with, 30 at most. |
| **Paid random items** | Answer yes in the experience questionnaire: Gems come in Robux bundles, so summons count. |
| **Create the three products** | `BUNDLE_STARTER` (developer product, 99, **not** listed on Roblox's shop page), `PASS_COMBO_SOUND` (pass, 35), `PRODUCT_XP_5` (developer product, 29). Paste the ids into `ROBLOX_IDS` in `src/shared/Data/Products.luau`. |
| **Upload the finisher sounds** | `assets/sounds/finisher_*.wav`; ids go in `src/client/Battle/SoundIds.luau`. A test refuses to sell a sound that isn't uploaded. Listen to them first: nobody has. |
| **Refund webhook** | Host a small endpoint for Roblox's refund notice. It adds `[purchaseId] = true` to the DataStore `Refunds` under the player's user id. The game takes the item back on the next join. |
| **Unit art** | The four Rares and Cherry Blossom Medic wear recoloured enemy art until their own is drawn (`STAND_INS` in `src/client/Battle/Manifests.luau`). |
| **One real purchase of each kind** | In a private published place. Prompts, receipts and analytics can't be fully tested in Studio. |

## 3. Switching things without a release

Save a value under the key `config` in the DataStore `LiveConfig` (Studio: `StudioLiveConfig`). Servers read it every minute:

```lua
{ flags = { EVENTS = true, GIFTS = false }, disabledProducts = { "PRODUCT_XP_5" } }
```

**If a unit's art has to go** (a takedown notice), add its id: `disabledArt = { "yellow_flash" }`. Within a minute that unit is a grey stranger everywhere; players keep it and it plays the same. Its name and move names are in the code and need a release.

The flags and their milestones are in `src/shared/Meta/Flags.luau`. Events and seasons also have dates: see the [LiveOps calendar](../04-economy-and-liveops/liveops-calendar.md).

## Upload the sounds and music

Everything is made by script and **nobody has listened to it yet**. Do that first, on a phone speaker and on headphones. What sounds wrong is changed in `tools/sound/make_sounds.py`, `tools/sound/songs.py` or `tools/sound/worlds.py` and made again.

1. Listen to all 50 files in `assets/sounds/*.wav` and the 24 in `assets/sounds/music/*.ogg`. Let each loop run round twice: the seam should be inaudible. If a tune reminds you of a song you know, say which: it gets changed before it is uploaded.
2. Upload them on the [Creator Dashboard](https://create.roblox.com/dashboard/creations) (*Development Items → Audio*) as the account or group that owns the game. Uploads are moderated, and there is a monthly limit; do the four finishers and these songs first: `plaza`, `battle`, `boss`, `pvp`, `summon`, `victory`, `defeat`. The others are played by one of those until they have an id, so they can follow in any order, the early worlds first.
3. Give the experience permission to use each one (*Permissions* on the asset), or it stays silent in the live game.
4. Paste the ids. The key is the file name without its ending:

| Files | Ids go in |
|---|---|
| `assets/sounds/*.wav` | `id` in `src/client/Battle/SoundIds.luau` |
| `assets/sounds/music/*.ogg` | `id` in `src/client/UI/SongIds.luau` |

5. Play and check: town, summon (song goes quiet in the Mythic cutscene), a fight in each world, a boss, the Arena, a raid, a story scene, a win and a loss. The Music slider is now in Settings.

An id of 0 is safe to ship: a sound uses its Roblox stand-in, and a song is played by its `standIn` or is silent. The exception is a finisher on sale, which a test refuses.
