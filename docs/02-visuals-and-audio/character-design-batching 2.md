# Sub-Plan: Character Design Batching Pipeline

> **Status:** Skeleton v0.1 · **Planning Wave:** Wave 1B  
> **Parent:** [02-visuals-and-audio/OVERVIEW.md](./OVERVIEW.md)  
> **Depends On:** [PRD.md](../PRD.md), [CONTRACTS.md](../CONTRACTS.md)  
> **Feeds Into:** [roster-and-kits.md](../01-gameplay/roster-and-kits.md), [move-and-vfx-design.md](./move-and-vfx-design.md), [shop-catalog-and-pricing.md](../03-menus-and-shop/shop-catalog-and-pricing.md), [data-models-and-content-pipeline.md](../05-technical-architecture/data-models-and-content-pipeline.md)

> **Production workflow:** [sprite-pack-workflow.md](./sprite-pack-workflow.md) is the step-by-step process and the current 128×128 standard for new packs. It replaces the TBD cell size, frame counts and batch stages in §3.1, §3.2 and §3.4 below.

---

## 1. Purpose & Scope

**Owns:** The standardized, repeatable **factory pipeline** for designing, drawing, animating, packing, reviewing, and skinning characters in batches—turning "make 20+ anime characters and weekly skins" from an impossible bottleneck into a predictable assembly line.  
**Does NOT own:** Specific combat stats/kits ([roster-and-kits.md](../01-gameplay/roster-and-kits.md)) or spell/slash VFX ([move-and-vfx-design.md](./move-and-vfx-design.md)).

---

## 2. Locked Foundations

- **One Sprite Sheet Per Unit (`GAME_DESIGN.md` §3):** Every unit packs into a single uniform sprite sheet (+ portrait crop) referenced by one `visualManifestId`, allowing hot-swaps for IP safety or quality upgrades without code changes.
- **Roblox Texture Constraints:** Roblox caps single Decal/Image assets at **1024×1024 px** (auto-downscaled above that!). Every unit's entire animation sheet MUST fit cleanly inside `1024×1024` (or `512×512`) with pixel-exact integer grid cells and `ResamplerMode.Pixelated`.
- **Cheap Weekly Monetization Dependency (`PLAYBOOK.md` & APL Store):** APL sells hero skins at **399–599 R** and seasonal 5-skin bundles at **1,999 R**. Our character pipeline MUST make creating **Skin Editions** (palette swap + headgear/aura/weapon tweak) take **~15–25% of the effort** of a brand-new unit!
- **Parody Design Rules ([CONTRACTS.md](../CONTRACTS.md) §7):** Recognizable homage designs (signature hair, color scheme, outfit, weapon/prop) drawn 100% by us; zero copyrighted crests, headband symbols, kanji logos, or traced frames. Every unit also gets a pre-approved fallback manifest.

---

## 3. Structured Gaps to Fill

### 3.1 Master Sprite Technical Spec *(TBD — Lock in Wave 1B)*
- [ ] **Cell Size:** `TBD` (e.g., `64×64 px` cell inside a `512×512` sheet = `8×8 = 64 frames max`, or `1024×512` = `128 frames`).
- [ ] **Pivot / Ground Anchor:** Exact pixel coordinate for feet center (e.g., `x=32, y=56`) and hit-center (e.g., `x=32, y=34`) so `HIGH_FLOAT`, `KNOCKDOWN`, and chaser teleports align identically for every unit!
- [ ] **Outline & Shading Rules:** Dark tinted outlines (or pure black), max palette colors per character (`12–16` colors for clean pixel readability + fast palette-swap skinning!), consistent top-left light source, facing right by default (flipped horizontally for enemy team).
- [ ] **Portrait / Card Crop Spec:** Separate high-clarity `64×64` or `96×96` bust portrait (for Turn Order bar, Unit Card, Chain Cut-In banner, and Store Icons).

### 3.2 Canonical Pose & Frame Budget (The Shared Animation Grid) *(TBD)*
Every character uses the **exact same row/column layout** so the animation playback engine is 100% data-driven and zero-code per unit!

| Row # | Canonical Pose State | Target Frame Count | Used For |
|---|---|---|---|
| 0 | `IDLE` | `TBD (4 frames)` | Hub follower, battlefield standby |
| 1 | `DASH / TELEPORT_BLUR` | `TBD (2 frames)` | Approaching target & chase transitions |
| 2 | `ATTACK_LIGHT` | `TBD (4 frames)` | Basic attack / rapid multi-hit flurry (looped for high hit counts!) |
| 3 | `SKILL_CAST` | `TBD (4–6 frames)` | Skill & Chase strike pose (paired with modular VFX!) |
| 4 | `ULT_CHARGE + RELEASE` | `TBD (4–6 frames)` | Dramatic ult wind-up + release |
| 5 | `HURT / HITSTUN` | `TBD (2 frames)` | Normal hit impact |
| 6 | `AIR_FLOAT` | `TBD (2 frames)` | Shared by `HIGH_FLOAT` & `LOW_FLOAT` (height controlled procedurally!) |
| 7 | `KNOCKDOWN / KNOCKBACK` | `TBD (2 frames)` | Slammed ground pose + tumbling/recoil pose |
| 8 | `VICTORY / KO` | `TBD (2–3 frames)` | Results screen flex + defeated pose |
| **Total** | **9 canonical rows** | **`~26–34 frames/unit`** | **Fits cleanly inside one 512×512 (64×64 cells) sheet!** |

*(Verify exact rows & frame count with `move-and-vfx-design.md` before drawing a single unit!)*

### 3.3 Shared Body Archetype Templates (Batching Accelerator) *(TBD)*
Group all units into **3–4 reusable base pixel silhouettes/rigs** so artists never start from a blank canvas:
- [ ] `ARCHETYPE_A`: Agile / Ninja / Martial Artist (unarmed/dagger stance)
- [ ] `ARCHETYPE_B`: Swordsman / Weapon Striker (blade/staff stance)
- [ ] `ARCHETYPE_C`: Caster / Floater / Sage (robed/floating/hand-seal stance)
- [ ] `ARCHETYPE_D`: Heavy / Tank / Brawler (broad shoulder/armored/gourd stance)

### 3.4 Batch Production Workflow (How We Ship 4–6 Units per Batch) *(TBD)*
Define the assembly-line stages for a batch of units (e.g., Batch 1 = 4 Free Starters; Batch 2 = 6 Core Rare/Epics; Batch 3 = 6 Legendaries/Mythics):
1. **Batch Brief Table:** Silhouette hook, vibe reference (internal only), element color palette, weapon/prop, archetype base, which symbols/logos must be replaced with original stand-ins.
2. **Stage 1 — Silhouette & Color Blockout (All units in batch side-by-side):** Verify instant readability at phone scale and zero overlap between silhouettes.
3. **Stage 2 — Idle + Portrait Sign-off + IP Risk Check:** Approve before animating!
4. **Stage 3 — Canonical Pose Sheet Pass:** Fill rows 0–8 using archetype base + character layers.
5. **Stage 4 — Export, Pack & Manifest Validation:** Auto-pack to PNG, verify integer grid, upload to Roblox, register `visualManifestId` in `Data/VisualManifests`.

### 3.5 Rarity Visual Hierarchy & Skin/Edition Batching *(TBD)*
- [ ] **Rarity Signals (without extra animation cost):** Card border frame, subtle pixel aura/ground glow in Hub & Battle, Ult cut-in frame flair (`Rare` clean → `Epic` glow → `Legendary` dynamic aura → `Mythic` animated aura + dramatic cut-in backdrop).
- [ ] **Skin Tier Spec (Monetization Engine):**
  - `RECOLOR` (35–99 R): Indexed palette swap + small accessory tweak (e.g., Shadow/Cyber/Gold colorway).
  - `EDITION` (199–399 R): Seasonal costume overlay (Frost/Festival/Ronin) + matching VFX tint override.
  - `SHOWPIECE` (499–599 R): Costume redesign + custom aura + custom ult cut-in / sound hook.
- [ ] **Batching Skins:** Design themed 4–5 unit Skin Sets (like APL's Frost / Snowfall sets) using one shared seasonal palette & prop library for high-value bundles!

---

## 4. Cross-Plan Interfaces

- **Outputs to `roster-and-kits.md`:** Max viable launch roster count + archetype list so kits stay within batch capacity.
- **Outputs to `move-and-vfx-design.md`:** Canonical pose row IDs, pivot points, and weapon/hand emitter offsets.
- **Outputs to `shop-catalog-and-pricing.md` & `social-commerce-and-live-offers.md`:** Skin tier effort & weekly output capacity.
- **Outputs to `compliance-and-risk.md`:** IP differentiation sign-off checklist + rapid sprite-swap SOP.

---

## 5. Open Questions

- [ ] Who is producing the pixel art (founder + Aseprite, commissioned pixel artist, or assisted workflow), and what is the realistic unit-per-week rate?
- [ ] `48×48` vs. `64×64` px cell size? (`64×64` fits 64 frames in `512×512` and gives great anime detail on desktop + mobile.)
- [ ] Should Hub followers reuse the exact `IDLE` + `DASH/WALK` frames from the combat sheet (zero extra sprites needed for the Social Hub!)? *(Strong yes!)*

---

## 6. Planning Definition of Done

- [ ] Exact cell size, sheet dimensions, pivot coordinates, and canonical pose row table locked.
- [ ] 3–4 shared base body archetypes defined.
- [ ] Batch production checklist + IP safety sign-off criteria finalized.
- [ ] Skin tier cost/output model aligned with `shop-catalog-and-pricing.md` and `retention-and-events.md`.
