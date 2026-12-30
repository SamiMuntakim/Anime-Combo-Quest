# Sub-Plan: Environments, Social Hub & Battle Arenas

> **Status:** Skeleton v0.1 · **Planning Wave:** Wave 2C  
> **Parent:** [02-visuals-and-audio/OVERVIEW.md](./OVERVIEW.md)  
> **Depends On:** [modes-and-social.md](../01-gameplay/modes-and-social.md), [shop-catalog-and-pricing.md](../03-menus-and-shop/shop-catalog-and-pricing.md)  
> **Feeds Into:** [menu-architecture-and-flows.md](../03-menus-and-shop/menu-architecture-and-flows.md), [social-commerce-and-live-offers.md](../03-menus-and-shop/social-commerce-and-live-offers.md)

---

## 1. Purpose & Scope

**Owns:** The layout, visual direction, and functional zoning of the **Social Hub** (where players spawn, walk around, flex collections, summon, test combos, and encounter contextual shop kiosks) AND the **Battle Stage Backdrops** for Story chapters, Infinite Waves, and Async PvP Arena.  
**Does NOT own:** UI menus ([menu-architecture-and-flows.md](../03-menus-and-shop/menu-architecture-and-flows.md)) or sprite combat choreography ([move-and-vfx-design.md](./move-and-vfx-design.md)).

---

## 2. Locked Foundations (from Research & PRD)

- **Why the Hub matters financially (`PLAYBOOK.md` & `YOUTUBE_ADDENDUM.md`):**
  1. Raises **"Who sees what I own?"** to 2/2 (players see followers, skins, pets, VIP tags, and podiums).
  2. Enables **natural walk-path shop placement** (dev report `Y7`: putting shop/showcase kiosks along the main path players walk lifts discovery without intrusive pop-ups).
  3. Enables **Whole-Server Purchases** (Mechanic 16: server-wide boost banner + visual celebration in the Hub) and **VIP Lounge / Tag** (Mechanic 2).
- **Fully 2D Hub (Locked 2026-12-21):** The Social Hub is a **2D side-view pixel plaza** drawn in `ScreenGui`, Anime Pixel Legends-style. Each player is shown as their equipped showcase unit sprite (in its skin) walking left/right; no 3D world, no 3D avatar.
- **No 3D avatar (fully 2D, [CONTRACTS.md](../CONTRACTS.md) §6):** The game runs with `CharacterAutoLoads = false`; players appear as their showcase unit's pixel sprite. Leave the experience's Avatar setting on R15 (Roblox default) so no R6-based DevEx rule can apply, and re-verify current DevEx terms before launch.
- **No Waiting / Zero Friction:** Every Hub station (Play, Summon, Shop, Arena, Upgrade) is ALSO reachable via instant HUD buttons so mobile players never have to walk slowly just to enter a fight.

---

## 3. Structured Gaps to Fill

### 3.1 Social Hub Spatial Map & Landmarks — built
A town street, 4650 canvas pixels (4.8 screens) wide, all painted by script at one art pixel = two canvas pixels. Everyone walks on a lane 60 pixels deep. Positions are one table, `src/shared/Data/Plaza.luau`; the server reads the same one.

```
x   330   557+693   910  1127+1263  1434   1605+1741   1958    2133    2333
  Auction  skins   Shop  homes 9,5 Quests  homes 4,3  Summon  Crease  Battle
                                   board              Altar   (air)   Gate
                                                         ^ players arrive here (2248)
x  2576+2712   2897   3109    3321  3506+3642  3763  3884+4020   4277
   homes 1,2   Best   Best   Story  homes 6,7  Dummy homes 8,10  Arena
               Wave  players Stars
```

- **Yards:** 270 pixels between two stations, with room for two homes. Homes and townsfolk stay inside them, so nothing ever stands in front of a station (`tests/client/town`).
- **Homes** (`UI/Scenes/Plaza/Homes.luau`): each saved world brings one thing: a boat, bamboo and so on. The next one is a pencil sketch; flowers stand where the later ones will be.
- **Links:** ten rings hang from the beam of the Battle Gate; as many shine as the team holds in the story.
- **Townsfolk:** who, when, what they say: [townsfolk](../01-gameplay/townsfolk.md). Only their own player sees them move; the server knows nothing of their place. Name and sign are drawn over the crowd and can be tapped.
- **Pedestals:** the first two featured skins of the shop, with their names and no price. A tap opens the shop. Without a featured shelf there are flowers.
- **First sight:** players arrive between the Summon Altar (floating crystal) and the Battle Gate (turning portal), with the Best Wave podium at the edge of the screen.
- **Stations:** walk close and tap, press E, or tap from afar to walk there and open it. Every station is also a HUD button; walking is never needed. A station exists only while `Screens.canOpen` says so. Without Auction and Arena, small gardens stand there.

| Landmark | Opens | What others see |
|---|---|---|
| Summon Altar | Summon | Fireworks over it when someone in the server pulls a Mythic |
| Battle Gate | Stages | — |
| Training dummy | — | Hit numbers and "16 HITS!", from everybody who hits it |
| Podiums | Best players | The server's top 3 by best wave and by story stars, as their units. Never by Robux |
| Shop, Quests board, Best players board | Their screens | — |
| Auction, Arena | Their screens, once they exist | — |

- **Layers, back to front:** sky (`Backdrop` "DUSK"), far mountains (moves at 0.12 of the camera), rooftops (0.35), street, ground, people, petals or snow. Art: `src/client/UI/Scenes/Plaza/`. Scene and people: `src/client/Screens/Home/`.
- **Look:** `src/client/UI/Scenes/Plaza/Moods.luau` has the sky and town colours of six looks: `CHRISTMAS` (shown now), `SNOW`, `MORNING`, `JADE`, `MOONLIGHT`, `GOLDEN`. `Moods.now` names the one in use, also for the loading screen, the inbox and the end of a chapter. Taking turns between them is planned, not built. New plaza art takes its colours from `Pen.tone`, not from fixed ones. No pink or purple town: Sami finds it hard on the eyes.
- **Not built:** VIP lounge. VIPs have a crown and a gold name.

### 3.2 Follower Display Spec in Hub — built
- A player is their showcase unit in its skin, with name, VIP crown and title above, their aura and trail, and their active pet behind them (`UI/PetFigure`). In a battle they stand still under a small sword sign.
- Whoever stands further in front covers the others. Names closer than 72 pixels together: only the one nearest to the middle of the screen shows.
- Tapping someone opens a card: unit, title, best wave, stars, and SPAR and GIVE A GIFT where those are open and wanted.

| Budget (`Screens/Home/View.luau`) | |
|---|---|
| Drawn at all | People less than 720 pixels from the middle of the screen |
| Names | The nearest 14 |
| Aura and trail | 5, our own included |
| Animated every frame | The nearest 10; the rest every third frame |
| New people | One each 0.05 s, so a full server doesn't freeze the first second |
| Townsfolk | Only those less than 720 pixels away exist; a new pose every second frame |

**Network.** Clients send only where they want to go. The server checks it and walks everyone with the same `Plaza.walk` as the clients, so nobody can jump or be faster. Six times a second it sends the goals that changed, 7 bytes per person and at most 48 people, over an UnreliableRemoteEvent. People more than 1300 pixels away are only sent every two seconds. Joining, leaving, looks, emotes and hits use a RemoteEvent. Looks come from the profile. Someone in a battle or a menu gets no moves, emotes or hits. Rules: `src/server/Lib/HubState.luau`.

### 3.3 Battle Arena Backdrops — built
Seven places, all drawn by script at one art pixel = two canvas pixels, 576×340, floor at row 178. Which battle gets which is one table, `PLACES` in `src/client/Battle/Arenas/init.luau`, keyed by the first part of the stage id. A new chapter needs a line there for normal (`s3`) and Hard Mode (`h3`); a test fails without it.

| Arena | Shown for | What moves | Data | Image memory |
|---|---|---|---|---|
| `Lanterns` (Sami's, `tools/ui/draw_arena.py`) | Prologue, events, anything unknown | — | 49 K | 765 KB |
| `Harbor` | Chapter 1, Redwake Harbor | Water, light on it, pennants | 62 K | 1,660 KB |
| `Village` | Chapter 2, Duskveil Village | Waterfall; bamboo leaves | 76 K | 879 KB |
| `PalebellCourt` | Chapter 3, Palebell Court | Bells, spirits in the queue; loose forms | 52 K | 1,044 KB |
| `MidnightRailway` | Chapter 4, Midnight Railway | Wheels, steam; snow | 59 K | 1,172 KB |
| `CurseboundAcademy` | Chapter 5, Cursebound Academy | City lights, curses, snack machine; ink rising | 48 K | 1,086 KB |
| `LastRampart` | Chapter 6, The Last Rampart | Chimney steam, flags, a lift, a giant's blink; scraps of paper | 50 K | 1,406 KB |
| `BlankPage` | Chapter 10, The Blank Page | Sea of ink, a pencil at work; flecks of paint | 36 K | 1,399 KB |
| `Storm` | Infinite Waves | Sea of clouds, blue flames; rain | 56 K | 1,012 KB |
| `Colosseum` | PvP Arena | Crowd, banners, torches; confetti | 50 K | 1,084 KB |
| `Lair` | Raids (open centre for the boss) | Lava; embers | 78 K | 1,526 KB |
| `Yard` | Training dummy | Petals | 32 K | 765 KB |

- **Drawing:** one file per scene in `tools/ui/arenas/`, shared brushes and the file format in `kit.py`. `python tools/ui/draw_arenas.py [name] [out=folder]` writes `src/client/Battle/Arenas/<Name>.luau` (48 colours, run-length coded; a Studio script holds 200 K characters).
- **Movement:** `strip` is 1 to 3 extra frames of only the part that changes; `drift` is up to 34 small squares in the air. Both stop with reduced motion, which leaves the complete still picture.
- **Memory:** `Stage:setArena` frees the old place before it makes the new one, and leaving the Battle screen frees the last. If a phone has no image memory left, the fight goes on without a picture.
- **Colour:** `Stages.tint` still sets the mood of each stage (and each ten waves) on top.
- **Readability rule:** behind the fighters' heads and under their feet, every new arena has less contrast than the lantern quarter. Keep it that way: 16-hit combos must pop on a phone.

---

## 4. Cross-Plan Interfaces

- **Consumes from `modes-and-social.md`:** Exact Hub interactive features & mode list.
- **Consumes from `shop-catalog-and-pricing.md`:** Featured skin pedestals, VIP lounge perks, whole-server visual celebration triggers.
- **Outputs to `menu-architecture-and-flows.md`:** Which Hub prompts open which UI screens (consistent 1-to-1 parity with HUD shortcuts).

---

## 5. Open Questions

- [ ] Players per server: the plaza is made for 30, and 20 is a good number to start with. Set it in the Creator Dashboard. The frame rate on a real cheap phone still has to be measured.
- [x] Battles are a separate 2D screen inside the same server (no teleport). The client swaps from the Hub screen to the Battle screen; server chat, boosts and gifts keep working.

---

## 6. Planning Definition of Done

- [x] Hub map covering all zones & sightlines.
- [ ] Hub server player cap locked (the on-screen budget is in 3.2).
- [x] Launch Battle Arena backdrops: seven places, tinted per stage, with the contrast rule above.
