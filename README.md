# Anime Combo Quest

A pixel-art, turn-based anime chase-combo RPG for Roblox.

## Planning Tree (Start Here)

Combat, menus, shop, economy, saves and live events are built and tested headlessly. **Next:** run them in Studio with the [Studio checklist](./docs/06-production-and-launch/studio-checklist.md). All product, gameplay, visual batching, shop/monetization, economy, technical, and launch plans live in a single hierarchical tree under [`docs/`](./docs/):

- **What is still open:** [docs/OPEN_ITEMS.md](./docs/OPEN_ITEMS.md) — decisions, tests, work for people, known problems.
- **What was built and how to change it:** [docs/build-log/README.md](./docs/build-log/README.md).
- **Master PRD:** [docs/PRD.md](./docs/PRD.md) — Vision, 6 Product Pillars, Playbook Monetization Readiness, Structural Risks, Phased Rollout, and Wave 0 Executive Decisions.
- **How We Fill Out This Tree:** [docs/PLANNING_PROCESS.md](./docs/PLANNING_PROCESS.md) — 5-Wave top-down finalization order, document lifecycle, and pre-implementation audit gates.
- **Shared Cross-Domain Contracts:** [docs/CONTRACTS.md](./docs/CONTRACTS.md) — Single source of truth for canonical enums, currencies, shared entity schemas, and cross-domain handshakes.

### Domains

| # | Domain | Overview | Focus |
|---|---|---|---|
| 01 | **Gameplay Mechanics** | [docs/01-gameplay/OVERVIEW.md](./docs/01-gameplay/OVERVIEW.md) | Combat rules, Fight Screen UX, Roster & chase links, Progression/Gear/Pets, Quests & FTUE, Modes & Social Hub |
| 02 | **Visuals & Audio** | [docs/02-visuals-and-audio/OVERVIEW.md](./docs/02-visuals-and-audio/OVERVIEW.md) | Batched pixel-character pipeline, Move & VFX batching, Social Hub & Arenas, UI Kit & Audio |
| 03 | **Menus & Shop** | [docs/03-menus-and-shop/OVERVIEW.md](./docs/03-menus-and-shop/OVERVIEW.md) | Navigation & Team Builder UX, Compliant Summons & Direct Shelf, SKU Catalog & Pricing Ladder, Gifts/Bundles/VIP/Seasons |
| 04 | **Economy & LiveOps** | [docs/04-economy-and-liveops/OVERVIEW.md](./docs/04-economy-and-liveops/OVERVIEW.md) | Currency walls & faucet/sink ledger, Session pacing & events, Post-MVP Auction House |
| 05 | **Technical Architecture** | [docs/05-technical-architecture/OVERVIEW.md](./docs/05-technical-architecture/OVERVIEW.md) | Luau data schemas & CI validators, Pure `BattleSim` & playback, ProfileStore/Commerce/Policy infra |
| 06 | **Production & Launch** | [docs/06-production-and-launch/OVERVIEW.md](./docs/06-production-and-launch/OVERVIEW.md) | Milestone gates (M0–M5), Compliance/Ethics/IP risk controls, Analytics, Gameplay Video & Growth |

### Reviews & Open-Decision Recommendations
- [docs/reviews/gpt-6.3-astra-skeleton-review.md](./docs/reviews/gpt-6.3-astra-skeleton-review.md) — Full architecture/skeleton critique and complete open-item recommendation register from GPT-6.3 Astra (`high`).

### Founding Seed Document
- [GAME_DESIGN.md](./GAME_DESIGN.md) — Original Draft v0.6 concept document that seeded this planning tree.

## Development

The game code lives in `src/` and syncs into Roblox Studio with Rojo. Plan: [docs/05-technical-architecture/implementation-plan.md](./docs/05-technical-architecture/implementation-plan.md).

| Folder | Goes to (in Studio) | What it is |
|---|---|---|
| `src/shared` | `ReplicatedStorage.Shared` | Pure code used by both sides, incl. `BattleSim` (no Roblox APIs) |
| `src/server` | `ServerScriptService.Server` | Server services |
| `src/client` | `StarterPlayerScripts.Client` | 2D client app |
| `tests` | — | Headless tests run with Lune |

Setup (once): install [Rokit](https://github.com/rojo-rbx/rokit), then `rokit install` in this folder.

- **Sync to Studio:** `rojo serve`, then click Connect in Studio's Rojo plugin.
- **Run all checks** (format, lint, types, tests): `bash scripts/check.sh` — CI runs the same script on every push and PR, so locally the tests for what you changed are enough.
- **Tests only:** `lune run tests/run` (one after another, so it takes minutes; filter by file or name: `lune run tests/run client/shop`, `lune run tests/run rng`).
- **Play the whole game headlessly:** `lune run tools/playthrough` (5 to 7 minutes; [what it checks](./docs/build-log/playthrough.md)).
