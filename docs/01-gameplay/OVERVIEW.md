# Domain 01: Gameplay Mechanics — Overview

> **Status:** Skeleton v0.1 · **Parent:** [PRD.md](../PRD.md) · **Shared Contracts:** [CONTRACTS.md](../CONTRACTS.md)

---

## 1. Domain Charter

Own the **entire playable experience**: combat rules, fight-screen feel, unit roster & chase-link design, progression systems (XP, awakening, gear, pets), quest/onboarding structure, and every game mode (Story, Infinite Waves, Async PvP, Social Hub, and post-MVP Raids/Real-time PvP).

### Inherited Non-Negotiables
- **Chains are the fantasy (P1):** 10–20+ hit chase combos must be reachable early and thrilling to watch.
- **Simple to read, deep to build (P2):** Fixed 5-part kit (`Attack`, `Skill`, `Ult`, `Chase`, `Passive`), 4 combo states, 5 status effects, Speed with turn bars, no mana/energy.
- **Playable in seconds, readable without reading (P4):** First battle runs immediately; auto-first works everywhere; manual play adds tactical edge.
- **13–18+ min session target (KPI):** Pacing across stages, team upgrades, quests, and infinite waves must sustain 10+ min sessions naturally (Creator Rewards + monetization threshold).

---

## 2. Core Gameplay Loop

```text
[Social Hub] ──► Clear Story / Waves / PvP (Fight Screen)
     ▲                        │
     │                        ▼
  Flex &          Earn Gems, Gold, Gear, XP, Quest Progress
  Trade                       │
     │                        ▼
  Build 4-Unit ◄── Summon / Unlock & Upgrade Units, Gear, Pets
  Chase Teams
```

---

## 3. Sub-Plan Tree

| Sub-Plan | Planning Wave | Owns | Depends On | Feeds Into | Status |
|---|---|---|---|---|---|
| [combat-system.md](./combat-system.md) | Wave 1A | Pure rules, turn order, combo states, chase chain resolution, statuses, elements, AI, balance targets | `PRD.md`, `CONTRACTS.md` | `fight-screen`, `roster-and-kits`, `move-and-vfx-design`, `battle-sim-and-playback` | `Skeleton` |
| [fight-screen.md](./fight-screen.md) | Wave 1A | Battle UX, 4v4 stage presentation, targeting controls, auto/focus/speed, combo counter, mobile HUD | `combat-system`, `move-and-vfx-design` | `ui-kit-and-audio`, `battle-sim-and-playback`, `quests-and-onboarding` | `Skeleton` |
| [roster-and-kits.md](./roster-and-kits.md) | Wave 2A | Launch roster matrix, chase-link graph coverage, role/element balance, rarity perks, Super Armor cap, dupes | `combat-system`, `character-design-batching` | `summon-and-acquisition`, `progression-gear-pets`, `data-models` | `Skeleton` |
| [progression-gear-pets.md](./progression-gear-pets.md) | Wave 2A | Unit leveling, awakening, gear slots/stats/upgrading, pets (Update 1), power scaling curve | `combat-system`, `roster-and-kits` | `currency-and-sinks`, `shop-catalog-and-pricing`, `menu-architecture` | `Skeleton` |
| [quests-and-onboarding.md](./quests-and-onboarding.md) | Wave 2A | First-60s & first-15m FTUE, progressive system unlocks (Stages 1–20+), daily/weekly/milestone quests | `fight-screen`, `progression-gear-pets` | `retention-and-events`, `currency-and-sinks`, `analytics-and-growth` | `Skeleton` |
| [modes-and-social.md](./modes-and-social.md) | Wave 2A | Story chapters, Infinite Waves, Async PvP Arena, Social Hub interactions, post-MVP Raids & Draft PvP | `combat-system`, `progression-gear-pets` | `environments-and-hub`, `social-commerce`, `retention-and-events` | `Skeleton` |
| [guilds.md](./guilds.md) | – | Guilds, the weekly guild chest and the weekly guild boss | `modes-and-social`, `quests-and-onboarding` | `currency-and-sinks` | `Built` |
| [enemy-toolbox.md](./enemy-toolbox.md) | – | Enemy passives, boss phases and battlefield rules, field by field, for whoever builds a world | `combat-system` | `modes-and-social` | `Built` |

---

## 4. Domain-Level Open Decisions

- [ ] Does triggering a chase reduce the chaser's `Ult` cooldown by 1? (Rewards chain teams; impacts turn-length balance.)
- [ ] Target battle duration for Story stages vs. Infinite Waves vs. Async PvP (e.g., 45–90s on 2x?).
- [ ] Exact unlock stage for manual play, chases, gear, awakening, and PvP so Session 1 hits the chase fantasy *before* players churn (revisit `GAME_DESIGN.md` Stage 15–20 chase unlock — is that too late for the core hook?).

---

## 5. Domain Planning Gate (Ready for Implementation)
- [ ] All 6 sub-plans promoted to `Locked`.
- [ ] Launch roster chase-link graph verified (every combo state has multiple starters, extenders, and finishers across free/Rare/Epic units).
- [ ] Zero unresolved contradictions with `02-visuals-and-audio/` or `04-economy-and-liveops/`.
