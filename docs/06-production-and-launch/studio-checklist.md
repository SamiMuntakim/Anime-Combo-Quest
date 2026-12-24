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
| **Memory on a real phone** | In a published place, on a phone with 4 GB: open every screen, then play ten battles. Studio has no image limit and Roblox publishes none. We measure about 60 MB in menus and 100 MB in a battle. If art goes missing, lower the two `newShelf` sizes in `src/client/Battle/Sprites.luau`, or upload the sheets as real images. |
| **Landscape** | Set in `default.project.json` (`ScreenOrientation`). Turn the phone upright and check that the game stays sideways. |
| **Roblox's own windows** | On a computer: no player list, and the chat starts closed at the bottom right. This has only been checked by reading. |
| **Server size** | *Game Settings → Places*: 20 players to start with, 30 at most. |
| **Paid random items** | Answer yes in the experience questionnaire: Gems come in Robux bundles, so summons count. |
| **Create the three products** | `BUNDLE_STARTER` (developer product, 99, **not** listed on Roblox's shop page), `PASS_COMBO_SOUND` (pass, 35), `PRODUCT_XP_5` (developer product, 29). Paste the ids into `ROBLOX_IDS` in `src/shared/Data/Products.luau`. |
| **Upload the finisher sounds** | `assets/sounds/finisher_*.wav`; `tools/sound/upload.py` does it (below). A test refuses to sell a sound that isn't uploaded. |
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

Everything is made by script. Sami approved the whole set on 2026-12-23, from a web page. What sounds wrong in the game is changed in `tools/sound/make_sounds.py`, `make_music.py` (instruments and balance) or `songs.py` (notes) and made again.

1. If you changed a sound since then, listen to it on a phone speaker and on headphones: a file can't be replaced once it is up.
2. Make an API key on the [Creator Dashboard](https://create.roblox.com/dashboard/credentials) with the *Assets* API, read and write. Keep it secret; the script never saves it.
3. Run the upload with the id of the account that owns the game (or `--group` and the group's id). It asks for the key, uploads all 47 and writes the ids into `src/client/Battle/SoundIds.luau` and `src/client/UI/SongIds.luau`. Uploads are moderated and there is a monthly limit; if it stops, run it again and it goes on from there. Commit the tables and `tools/sound/uploaded.json`.

   ```powershell
   python tools/sound/upload.py --user YOUR_USER_ID
   ```

4. If a sound is silent in the published game, give the experience permission to use it (*Permissions* on the asset in *Development Items → Audio*).
5. Play and check: town, summon (song goes quiet in the Mythic cutscene), a normal fight, a boss, the Arena, a win and a loss. The Music slider is now in Settings.

An id of 0 is safe to ship: a sound uses its Roblox stand-in and a song is silent. The exception is a finisher on sale, which a test refuses.
