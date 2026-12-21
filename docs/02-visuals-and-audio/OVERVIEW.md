# Domain 02: Visuals, Art Pipeline & Audio — Overview

> **Status:** Skeleton v0.1 · **Parent:** [PRD.md](../PRD.md) · **Shared Contracts:** [CONTRACTS.md](../CONTRACTS.md)

---

## 1. Domain Charter

Own the **visual identity, scalable pixel-art batching pipelines, combat choreography/VFX library, Hub & Arena environments, UI kit, and audio/game-feel systems**—engineered so a small team can ship crisp, punchy anime fight scenes and weekly cosmetic drops without drowning in bespoke animation work.

### Inherited Non-Negotiables
- **Solve the Anime Art Bottleneck (`PRD.md` Risk #1):** Never hand-animate unique frame sequences for every move on every character. Build around **shared pixel templates, canonical pose sheets, procedural motion (tweens, arcs, hitstop, smears), and reusable modular VFX**.
- **Hot-Swappable IP-Safe Art (`PRD.md` Risk #3 & `GAME_DESIGN.md` §3):**
  - 100% original art—never traced, ripped, or edited from official anime or other Roblox games.
  - Zero franchise logos, headbands, crests, clan symbols, or copyrightable text.
  - **Recognizable parodies (Locked 2026-12-21, [CONTRACTS.md](../CONTRACTS.md) §7):** each unit should read instantly as the character it's based on (hair, colors, outfit, props) and its moves should mirror that character's signature abilities — drawn 100% by us, with parody names and original move names.
  - **1-to-1 Swappable Manifest Rule:** Every unit's visuals live behind a single `visualManifestId` (one sprite sheet + portrait + palette metadata) so any flagged unit can be swapped in minutes with zero code changes.
- **Fully 2D, Anime Pixel Legends-style (Locked 2026-12-21, [CONTRACTS.md](../CONTRACTS.md) §6):** Battles, menus and the Social Hub are all 2D pixel art in `ScreenGui`s on a 960×540 reference canvas. No 3D world or 3D avatar; players appear as their showcase unit sprite. Experience Avatar setting stays on R15 (default) so no R6 DevEx rule applies.
- **Phone-First Readability & Performance (`PLAYBOOK.md`):** Crisp nearest-neighbor (`ResamplerMode.Pixelated`) pixel rendering, high-contrast silhouettes on small screens, and capped particle/VFX budgets on low-end phones.
- **Store Discovery Icons (`PLATFORM_TOOLS.md` §3):** Every shop pass, product, skin, and bundle MUST have a clean custom icon/thumbnail so Roblox Home & Search feature them.

---

## 2. How the Visual Pipeline Stays Scalable (The Batching Architecture)

```text
   [Base Pixel Proportions & Palette Rules]
          │
          ├──► Character Batch Pipeline (1 shared pose grid per unit)
          │         └──► Skins / Editions (recolors + prop/aura swaps = cheap weekly SKUs!)
          │
          ├──► Move & VFX Modular Library (reusable slashes, beams, bursts, trails)
          │         └──► Combined with 4 Combo-State Physics Arcs + Procedural Hitstop/Dash
          │
          └──► UI Kit & Audio (card templates, chase arrows, elemental badges, hit/kill SFX)
```

---

## 3. Sub-Plan Tree

| Sub-Plan | Planning Wave | Owns | Depends On | Feeds Into | Status |
|---|---|---|---|---|---|
| [character-design-batching.md](./character-design-batching.md) | Wave 1B | Sprite resolution, canonical pose grid, base templates, batch production workflow, rarity tiers, Skin/Edition pipeline, IP checklist | `PRD.md`, `CONTRACTS.md` | `roster-and-kits`, `move-and-vfx-design`, `shop-catalog-and-pricing`, `data-models` | `Skeleton` |
| [move-and-vfx-design.md](./move-and-vfx-design.md) | Wave 1B | Modular move templates, 4 combo-state physics/trajectories, chaser dash/teleport choreography, hitstop/shake, reusable VFX library | `combat-system`, `character-design-batching` | `fight-screen`, `roster-and-kits`, `battle-sim-and-playback` | `Skeleton` |
| [environments-and-hub.md](./environments-and-hub.md) | Wave 2C | Social Hub 2D plaza layout (Summon Altar, Training Dummy, Podiums, Shop path) & Battle Arena stage backdrops | `modes-and-social`, `shop-catalog-and-pricing` | `menu-architecture-and-flows`, `social-commerce-and-live-offers` | `Skeleton` |
| [ui-kit-and-audio.md](./ui-kit-and-audio.md) | Wave 2C | Pixel-anime UI components, Unit Card layout (chase link arrows!), HUD polish, SFX/BGM/custom sound cosmetics | `fight-screen`, `menu-architecture-and-flows` | `fight-screen`, `shop-catalog-and-pricing`, `social-commerce` | `Skeleton` |

---

## 4. Domain-Level Open Decisions

- [x] **Render Pipeline:** **Pure 2D `ScreenGui` pixel sprites for everything** (battles, menus, hub). Locked 2026-12-21.
- [x] **Canvas Resolution:** `64×64` px cells on a 512×512 sheet, packed 31-frame contract ([CONTRACTS.md](../CONTRACTS.md) §6.2).
- [ ] **Style Anchor:** Chibi-heroic pixel proportion (like APL / *MapleStory* / *Naruto* GBA) vs. taller 16-bit fighting-game proportions (like *Jump Ultimate Stars*).

---

## 5. Domain Planning Gate (Ready for Implementation)
- [ ] One "Gold Standard" reference unit + 1 skin + 1 full 4-chase chain timing mockup validated end-to-end against the frame and VFX budget.
- [ ] Exact hours/cost per batched unit and per skin estimated and approved for launch + weekly cadence.
- [ ] IP safety audit checklist locked for every character concept.
