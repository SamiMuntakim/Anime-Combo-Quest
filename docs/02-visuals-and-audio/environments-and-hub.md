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

### 3.1 Social Hub Spatial Map & Landmarks *(TBD)*
Design a compact, vibrant anime-village / floating-citadel plaza as a **2D side-scrolling pixel scene** (parallax background layers + a walkable ground lane, roughly 2–3 screen widths wide):
- [ ] **Spawn Sightline (First Impression):** What does the player see the instant they load into the Hub? (Clear glowing **Battle Portal**, dramatic **Summon Altar**, **Top Combo / Arena Podiums**, and other players' pixel units!)
- [ ] **Hub Functional Zones:**
  | Landmark | Purpose | Contextual Commerce / Social Hook |
  |---|---|---|
  | **Summon Altar** | Pull units; physical pedestal shows featured Mythic pixel sprite | Server-wide lightning/confetti announcement on Mythic pull! |
  | **Battle Gate / Map Table** | Enter Story, Infinite Waves, Arena | Quick-launch + weekly boss preview |
  | **Combo Training Dummy** | Live-test your 4-unit chase chain in public! | Overhead `"18 HITS!"` display others can watch |
  | **Skin & Showcase Walk** | Live animated pedestals of featured / rotating skins & Starter Pack | Walk-by preview on your own unit; zero pop-up spam |
  | **Leaderboard Podiums** | Top Combo, Deepest Wave, Top Arena (displaying avatar + lead unit!) | Never Robux-spent leaderboard (`POLICY_AND_ETHICS.md` line 10) |
  | **VIP Overlook / Lounge** *(Phase 3)* | Cosmetic hangout spot with VIP fountain/tag flair | Pure status & chill; zero gameplay gate |
  | **Auction Board** *(Phase 5 — reserved footprint)* | Placeholder construction/coming-soon spot or clean expansion wing | Signals future community economy |

### 3.2 Follower Display Spec in Hub *(TBD)*
- [ ] How a player's equipped **Showcase Unit** (pixel sprite in equipped Skin + Awakening aura, with name tag/VIP tag above it) — which *is* the player's on-screen body — and their **Pet** (Update 1) trailing behind it stay readable without cluttering a 20-player 2D plaza (depth lanes, name-tag fading, max visible players).
- [ ] Off-screen culling + max animated players on screen for low-end mobile performance.

### 3.3 Battle Arena Backdrops (Batched & Reusable) *(TBD)*
Design **4–5 crisp pixel-art parallax stage backdrops** (reusable across Story chapters, Waves, and PvP via palette/time-of-day variants!):
- [ ] `ARENA_DOJO_COURTYARD` (Prologue & Story Ch. 1 — sunlit / sunset variants)
- [ ] `ARENA_DESERT_CANYON` (Story Ch. 2 — sandstorm / night variants)
- [ ] `ARENA_SHRINE_SUMMIT` (Bosses & Mythic showcases)
- [ ] `ARENA_INFINITE_VOID` (Infinite Waves — shifts color every 10 waves!)
- [ ] `ARENA_TOURNAMENT_STADIUM` (Async PvP Arena — cheering pixel crowd!)

*Readability rule:* Arena backgrounds MUST sit lower in contrast/saturation than unit sprites and VFX so 16-hit combos always pop cleanly on phone screens!

---

## 4. Cross-Plan Interfaces

- **Consumes from `modes-and-social.md`:** Exact Hub interactive features & mode list.
- **Consumes from `shop-catalog-and-pricing.md`:** Featured skin pedestals, VIP lounge perks, whole-server visual celebration triggers.
- **Outputs to `menu-architecture-and-flows.md`:** Which Hub prompts open which UI screens (consistent 1-to-1 parity with HUD shortcuts).

---

## 5. Open Questions

- [ ] Target max players per Hub server (e.g., `16–20` players — lively enough to feel social & trigger server boosts/Mythic announcements, small enough to keep mobile FPS locked at 60)?
- [x] Battles are a separate 2D screen inside the same server (no teleport). The client swaps from the Hub screen to the Battle screen; server chat, boosts and gifts keep working.

---

## 6. Planning Definition of Done

- [ ] Annotated Hub blockout map covering all 6–7 zones & sightlines.
- [ ] Hub server player cap and on-screen sprite budget locked.
- [ ] Launch Battle Arena backdrop list (4–5 bases + time-of-day variants) approved with foreground-contrast rules.
