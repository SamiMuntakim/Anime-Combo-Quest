# Domain 05: Technical Architecture & Infrastructure — Overview

> **Status:** Skeleton v0.1 · **Parent:** [PRD.md](../PRD.md) · **Shared Contracts:** [CONTRACTS.md](../CONTRACTS.md)  
> **Seed Basis:** [GAME_DESIGN.md](../../GAME_DESIGN.md) §7 · `PLATFORM_TOOLS.md` §8

---

## 1. Domain Charter

Own the **engineering architecture, deterministic combat simulation engine, data-driven content schemas, server-authoritative persistence & commerce infrastructure, tooling/CI pipeline, and Roblox platform integration**—ensuring zero-cheat gameplay, zero-loss purchases, instant art hot-swappability, and smooth 60 FPS phone performance.

### Inherited Non-Negotiables
1. **Server-Authoritative Everything:** Clients only render UI, play back `BattleLog` streams, and send validated action intents. Clients NEVER calculate damage, rolls, currency, drops, or purchase grants.
2. **Pure, Deterministic Combat (`BattleSim`):** `BattleSim.run(teamA, teamB, seed, options) --> battleLog` runs with zero Roblox instance dependencies so it can be unit-tested exhaustively in CI and replayed identically on any client.
3. **100% Data-Driven Content:** Units, Moves, Statuses, Stages, Banners, Quests, Skins, and Shop SKUs live in declarative Luau `ModuleScripts` (`src/shared/Data/`)—adding new content or swapping flagged art requires zero engine code edits.
4. **Zero-Leak Commerce Tech (`PLATFORM_TOOLS.md` §8):**
   - Single server commerce authority; idempotent `ProcessReceipt` (save before confirming `PurchaseGranted`).
   - Passes checked **live** via `GetPassOwnershipAsync()` (separating `Owned` vs. `Active` for Dec 2026 Free Trials—NEVER baked permanently into ProfileStore!).
   - **Transaction Refunded Webhook** integrated before expensive Dev Products go live.
   - `PolicyService:GetPolicyInfoForPlayerAsync()` called once on join in `pcall` (safe-restricted default on failure) and enforced on the server.
   - Live prices read at runtime (never hard-coded in UI).
5. **2026–2027 Platform Essentials:**
   - **Fully 2D client:** `CharacterAutoLoads = false`, everything in `ScreenGui` ([CONTRACTS.md](../CONTRACTS.md) §6). Experience Avatar setting left on R15 (default) so no R6 DevEx rule can apply; re-verify DevEx terms before launch.
   - **`Player.Presence` safe-hold on join** for Roblox's mandatory Pre-Roll Ads (expanding Feb 15, 2027) so players never load into active combat/timers mid-ad.
   - **Modern Repo Stack:** Rojo + Wally + StyLua + Selene + automated `BattleSim` unit tests in Git CI, feature branches + PR review.

---

## 2. Target Repository Layout (Aligned with `GAME_DESIGN.md` §7.3)

```text
src/
├── server/
│   ├── Services/        -- DataService (ProfileStore), CommerceService, PolicyServiceWrapper,
│   │                       SummonService, BattleService, QuestService, ProgressionService,
│   │                       ArenaService (Update 1), AuctionService (Phase 5), AnalyticsService
│   └── Webhooks/        -- Refund webhook handler / Open Cloud bridge (as needed)
├── client/
│   ├── Controllers/     -- BattlePlaybackController, HubController, MenuController,
│   │                       ShopController, AudioController, TutorialController
│   └── UI/              -- Pixel UI kit components & screen views
└── shared/
    ├── BattleSim/       -- Pure deterministic combat engine (zero Roblox Instance deps!)
    ├── Data/            -- Units, Moves, Statuses, Stages, Quests, Banners, Skins,
    │                       VisualManifests (hot-swappable!), Products
    └── Types/           -- Shared Luau strict type contracts matching docs/CONTRACTS.md
tests/
└── BattleSim/           -- Exhaustive unit + fuzz tests (chases, cooldowns, Super Armor, AI)
docs/                    -- This planning tree!
```

---

## 3. Sub-Plan Tree

| Sub-Plan | Planning Wave | Owns | Depends On | Feeds Into | Status |
|---|---|---|---|---|---|
| [data-models-and-content-pipeline.md](./data-models-and-content-pipeline.md) | Wave 3A | Strict Luau schemas (`UnitDef`, `MoveDef`, `SkinDef`, `ProductDef`, `QuestDef`, `VisualManifest`), hot-swap art pipeline, static CI validators | `CONTRACTS.md`, `01-gameplay/*`, `02-visuals/*`, `03-menus-and-shop/*` | All engineering modules | `Skeleton` |
| [battle-sim-and-playback.md](./battle-sim-and-playback.md) | Wave 3A | `BattleSim` pure architecture, manual turn-step vs. full-sim protocol, `BattleLogEvent` spec, client playback state machine (1x/2x/3x/Skip), unit test plan | `combat-system`, `fight-screen`, `move-and-vfx-design` | Implementation Phase 1 | `Skeleton` |
| [persistence-and-commerce-infra.md](./persistence-and-commerce-infra.md) | Wave 3A | ProfileStore save schema & migrations, idempotent `ProcessReceipt`, live pass/trial checks, Gift Inbox, Refund webhook, PolicyService, MemoryStore Arena, `Player.Presence` | `currency-and-sinks`, `shop-catalog-and-pricing`, `social-commerce`, `auction-house-and-trading` | `compliance-and-risk`, `analytics-and-growth`, Implementation Phase 1 | `Skeleton` |

---

## 4. Domain-Level Open Decisions

- [ ] **UI Framework Choice:** Native Luau UI + clean component modules vs. Fusion / React-Lua (Roact) vs. Vide? *(Lock based on team familiarity—keep mobile performance crisp and build simple!)*
- [ ] **Test Runner for Pure `BattleSim`:** Run `BattleSim` tests offline in CI via **Lune** (fast headless Luau runtime) + TestEZ/custom runner so PRs verify combat logic in <2 seconds without booting Studio!
- [ ] **Refund Webhook Hosting:** How will Roblox's Sept 2026 "Transaction Refunded" webhook reach our servers / DataStore (e.g., lightweight Cloudflare Worker / serverless endpoint calling Roblox Open Cloud DataStore/MessagingService API)?

---

## 5. Domain Planning Gate (Ready for Implementation)
- [ ] All 3 technical sub-plans marked `Locked`.
- [ ] Every single UI button, Quest trigger, Shop SKU, and Save field traced to a concrete ModuleScript schema & remote/service boundary.
- [ ] Rojo project file, StyLua/Selene configs, and Lune CI test harness specification agreed.
