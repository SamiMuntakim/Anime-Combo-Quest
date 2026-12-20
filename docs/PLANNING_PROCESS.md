# Top-Down Planning Process & Governance

> **Purpose:** Define *how* we go from this skeleton to a fully specified, single-source-of-truth product plan before writing production game code.  
> **Parent:** [PRD.md](./PRD.md) · **Glue Registry:** [CONTRACTS.md](./CONTRACTS.md)

---

## 1. Why Top-Down Planning Fails (and How We Prevent It)

Most game plans break in one of three ways:
1. **Bottom-up drift:** Designing 20 unit kits before locking the animation frame budget or currency economy.
2. **Siloed sub-plans:** The Shop plan invents a currency or pass that the Economy plan didn't model and the Technical plan didn't persist.
3. **Premature precision:** Spending days balancing exact damage formulas before confirming whether chases reduce ult cooldown or how duplicates work.

Our planning system prevents all three using **four rules**:
1. **Strict Inheritance:** Every sub-plan inherits constraints from `PRD.md` → its Domain `OVERVIEW.md` → `CONTRACTS.md`. Lower docs refine; they never silently contradict higher docs.
2. **Wave-Gated Finalization:** Sub-plans are completed in **topological dependency order (Waves 0 → 4)**, never all at once.
3. **Contract-First Coupling:** Whenever Domain A needs something from Domain B (e.g., Fight Screen needs specific sprite poses from Character Batching; Shop needs receipt hooks from Persistence), that dependency is registered in [CONTRACTS.md](./CONTRACTS.md).
4. **Explicit Status Lifecycle:** Every document carries one status tag so you always know what is safe to build against.

---

## 2. Document Status Lifecycle

| Status | Meaning | Who Can Depend On It? |
|---|---|---|
| `Skeleton` | Structure, inherited constraints, and gaps defined. Decisions still open. | Nobody for implementation; other plans may reference its scope. |
| `Draft` | Gaps filled with concrete proposals; open questions reduced to minor tuning. | Sibling plans in the next wave may draft against it. |
| `Cross-Checked` | Reviewed against `CONTRACTS.md` and every upstream/downstream sibling doc for contradictions. | Ready for final sign-off. |
| `Locked` | Approved for implementation. Changes require updating affected contracts & dependent docs. | **Engineering & Art can implement directly from this.** |

---

## 3. The 5-Wave Top-Down Execution Order

Work through the tree **one wave at a time**. Do not lock Wave N+1 until Wave N's blocking decisions are closed.

```mermaid
flowchart TD
    W0["Wave 0: Executive & Contract Locks\n(PRD D-01..D-08 + CONTRACTS.md core enums)"]
    W1A["Wave 1A: Core Combat & Fight Screen\n(combat-system, fight-screen)"]
    W1B["Wave 1B: Visual Spec & Batch Budgets\n(02-visuals OVERVIEW, char-batching, move-vfx)"]
    W2A["Wave 2A: Content, Progression & FTUE\n(roster-kits, progression, quests-onboarding, modes)"]
    W2B["Wave 2B: Menus, Shop & Economy\n(menu-flows, summon, shop-catalog, currency-sinks, retention)"]
    W2C["Wave 2C: Environments, UI Kit & Audio\n(environments-hub, ui-kit-audio, social-commerce)"]
    W3A["Wave 3A: Technical Architecture\n(data-models, battle-sim-playback, persistence-commerce)"]
    W3B["Wave 3B: Compliance, Analytics & Production\n(compliance-risk, analytics-growth, 06-production OVERVIEW)"]
    W4["Wave 4: Cross-Check & Pre-Code Gate\n(Reconcile CONTRACTS.md, Freeze MVP Spec)"]

    W0 --> W1A
    W0 --> W1B
    W1A --> W2A
    W1B --> W2A
    W1A --> W2B
    W2A --> W2B
    W1B --> W2C
    W2B --> W2C
    W2A --> W3A
    W2B --> W3A
    W2C --> W3A
    W2B --> W3B
    W3A --> W4
    W3B --> W4
```

### Wave 0 — Executive & Structural Locks (1–2 planning sessions)
*Goal: Eliminate every branching fork so nobody plans for two different games.*
- Resolve **D-01 through D-08** in [PRD.md](./PRD.md).
- Lock the canonical enums (Combo States, Statuses, Elements, Roles, Rarities, Currencies) in [CONTRACTS.md](./CONTRACTS.md).
- **Gate:** Can you describe the game loop, art resolution, gacha compliance model, and MVP boundary in 1 page with zero "either/or" ambiguity?

### Wave 1 — The Core Fantasy & Art Cost Envelope (Parallel Tracks A & B)
*Goal: Prove the core combat loop AND the pixel-art/move batching budget fit together before designing 15 units.*
- **Track 1A (Gameplay Core):** Finalize [combat-system.md](./01-gameplay/combat-system.md) and [fight-screen.md](./01-gameplay/fight-screen.md).
- **Track 1B (Visual Pipeline Core):** Finalize [02-visuals-and-audio/OVERVIEW.md](./02-visuals-and-audio/OVERVIEW.md), [character-design-batching.md](./02-visuals-and-audio/character-design-batching.md), and [move-and-vfx-design.md](./02-visuals-and-audio/move-and-vfx-design.md).
- **Critical Handshake:** `fight-screen.md` and `move-and-vfx-design.md` MUST agree on exact sprite poses, hit-count playback timing, and 4 combo-state motion arcs.
- **Gate:** We know the exact cost (frames + VFX modules) of adding 1 new unit and 1 new skin.

### Wave 2 — Content, Progression, Menus, Shop & Economy (The Full Product)
*Goal: Design the complete playable & monetizable product inside the Wave 1 envelope.*
- **2A (Content & Loops):** [roster-and-kits.md](./01-gameplay/roster-and-kits.md), [progression-gear-pets.md](./01-gameplay/progression-gear-pets.md), [quests-and-onboarding.md](./01-gameplay/quests-and-onboarding.md), [modes-and-social.md](./01-gameplay/modes-and-social.md).
- **2B (Monetization & Economy):** [currency-and-sinks.md](./04-economy-and-liveops/currency-and-sinks.md), [summon-and-acquisition.md](./03-menus-and-shop/summon-and-acquisition.md), [shop-catalog-and-pricing.md](./03-menus-and-shop/shop-catalog-and-pricing.md), [social-commerce-and-live-offers.md](./03-menus-and-shop/social-commerce-and-live-offers.md), [retention-and-events.md](./04-economy-and-liveops/retention-and-events.md).
- **2C (UX, World & Polish):** [menu-architecture-and-flows.md](./03-menus-and-shop/menu-architecture-and-flows.md), [environments-and-hub.md](./02-visuals-and-audio/environments-and-hub.md), [ui-kit-and-audio.md](./02-visuals-and-audio/ui-kit-and-audio.md).
- *(Note: [auction-house-and-trading.md](./04-economy-and-liveops/auction-house-and-trading.md) stays at high-level design contract until Post-MVP so it doesn't delay launch, while still locking item-ID / non-dupe hooks in Tech.)*
- **Gate:** Every unit in the roster has a valid chase link + batchable art spec; every currency has balanced sources/sinks; every Shop SKU has a clear placement, price step, and PolicyService behavior.

### Wave 3 — Engineering Blueprint, Compliance & Launch Ops
*Goal: Translate locked product specs into exact Roblox engineering schemas, compliance tests, and telemetry.*
- **3A (Technical):** [05-technical-architecture/OVERVIEW.md](./05-technical-architecture/OVERVIEW.md), [data-models-and-content-pipeline.md](./05-technical-architecture/data-models-and-content-pipeline.md), [battle-sim-and-playback.md](./05-technical-architecture/battle-sim-and-playback.md), [persistence-and-commerce-infra.md](./05-technical-architecture/persistence-and-commerce-infra.md).
- **3B (Production & Go-to-Market):** [compliance-and-risk.md](./06-production-and-launch/compliance-and-risk.md), [analytics-and-growth.md](./06-production-and-launch/analytics-and-growth.md), [06-production-and-launch/OVERVIEW.md](./06-production-and-launch/OVERVIEW.md).
- **Gate:** Every `ProductDef`, `UnitDef`, `StageDef`, and `BattleLog` event is schema-complete; every Roblox policy check has a concrete test case.

### Wave 4 — Singular Integration Audit (Pre-Implementation Gate)
*Goal: Verify that the entire tree clicks together as ONE cohesive system before writing production code.*

Run these **7 Cross-Tree Consistency Audits**:
1. **Orphan Audit:** Does every currency, stat, item type, and status effect have both a producer (source) and a consumer (sink/UI/code)?
2. **Asset Budget Audit:** Multiply launch roster × poses + launch skins + stages + UI icons. Does total art effort fit the real team/budget timeline?
3. **3-Tap Phone Audit:** Trace every core action (Start Battle, Equip Unit, Summon, Buy SKU, Claim Quest) on a 16:9 mobile screen.
4. **First-15-Minutes Walkthrough:** Simulate a brand-new player minute-by-minute from Join → First Battle → First Chain → First Summon → First Win → First Starter Pack exposure. Verify zero walls of text and >10 min natural hook.
5. **Policy & Region Audit:** Walk the Shop & Summon flows as (a) US 18+ player, (b) UK 12-year-old, (c) Australian adult, (d) Brazilian teen. Verify zero policy violations.
6. **Zero-Spend Week Audit:** Verify a player spending 0 Robux for 7 days reaches every gameplay system and feels strong progression.
7. **Schema-to-Feature Audit:** Every UI element, quest trigger, and shop SKU maps to a concrete server field in `05-technical-architecture/`.

---

## 4. How to Fill Out Any Sub-Plan (Working Session Pattern)

When you open a sub-plan to flesh it out:
1. Read **PRD.md** + **CONTRACTS.md** + the sub-plan's **Depends On** docs first.
2. Fill the **Structured Gaps** section by section (replace `TBD` markers with concrete tables/rules).
3. If you discover a new shared entity (e.g., a new currency, animation pose, or analytics event), **add it to `CONTRACTS.md` immediately**—never invent local-only names.
4. Resolve all **Open Questions** (or escalate cross-domain ones up to `PRD.md`).
5. Check off the **Planning Definition of Done** boxes and promote status: `Skeleton` → `Draft` → `Cross-Checked` → `Locked`.
