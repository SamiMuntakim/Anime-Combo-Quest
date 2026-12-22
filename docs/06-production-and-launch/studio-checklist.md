# Studio Checklist and Launch Setup

> **Parent:** [OVERVIEW.md](./OVERVIEW.md) · **How it works:** [meta-architecture.md](../05-technical-architecture/meta-architecture.md)

The menus, shop, economy, saves and live events are tested headlessly with a fake Roblox. **None of it has run in Studio or on a device yet.** Work through this list first.

## 1. First run in Studio

Run `rojo serve`, connect, press Play. Studio has every feature switched on, keeps its own saves (`Studio…` DataStores) and makes every purchase free while a product has no Roblox id. Turn on *Game Settings → Security → Enable Studio Access to API Services* to test saving; without it everything is forgotten when you press Stop.

| # | Do this | Expect |
|---|---|---|
| 1 | Join with a new save | The prologue battle starts by itself, on Auto |
| 2 | Win it | Four starters, 300 gems, then the hub with a guide arrow at Summon |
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
| **Create the three products** | `PASS_STARTER_STYLE` (pass, 49), `PASS_COMBO_SOUND` (pass, 35), `PRODUCT_XP_5` (developer product, 29). Paste the ids into `ROBLOX_IDS` in `src/shared/Data/Products.luau`. |
| **Upload the finisher sounds** | `assets/sounds/finisher_*.wav`; ids go in `src/client/Battle/SoundIds.luau`. A test refuses to sell a sound that isn't uploaded. Listen to them first: nobody has. |
| **Refund webhook** | Host a small endpoint for Roblox's refund notice. It adds `[purchaseId] = true` to the DataStore `Refunds` under the player's user id. The game takes the item back on the next join. |
| **More units** | Four are playable and none is Rare, so 90% of summons give Cherry Blossom Medic and a free player owns everybody in about a week. Summons need Rares and more Epics first. |
| **Unit art** | Cherry Blossom Medic and the story enemies are still block figures. |
| **One real purchase of each kind** | In a private published place. Prompts, receipts and analytics can't be fully tested in Studio. |

## 3. Switching things without a release

Save a value under the key `config` in the DataStore `LiveConfig` (Studio: `StudioLiveConfig`). Servers read it every minute:

```lua
{ flags = { EVENTS = true, GIFTS = false }, disabledProducts = { "PRODUCT_XP_5" } }
```

The flags and their milestones are in `src/shared/Meta/Flags.luau`. Events and seasons also have dates: see the [LiveOps calendar](../04-economy-and-liveops/liveops-calendar.md).
