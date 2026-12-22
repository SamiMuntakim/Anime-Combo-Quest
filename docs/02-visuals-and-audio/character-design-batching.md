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
- [x] **Cell Size:** `128×128 px`, 8 columns, body sheet up to `1024×1024` (64 frames max). See [CONTRACTS.md](../CONTRACTS.md) §6.2.
- [ ] **Pivot / Ground Anchor:** Feet center is `x=64, y=116`; hit-center is `TBD`. Keep both the same so `HIGH_FLOAT`, `KNOCKDOWN`, and chaser teleports align identically for every unit!
- [ ] **Outline & Shading Rules:** Dark tinted outlines (or pure black), max palette colors per character (`12–16` colors for clean pixel readability + fast palette-swap skinning!), consistent top-left light source, facing right by default (flipped horizontally for enemy team).
- [ ] **Portrait / Card Crop Spec:** Separate high-clarity `128×128` bust portrait (for Turn Order bar, Unit Card, Chain Cut-In banner, and Store Icons).

### 3.2 Canonical Pose & Frame Budget (The Shared Animation Grid)
Every unit uses the same 11 clips and 50 frames, so the animation engine needs no per-unit code. The table is in [CONTRACTS.md](../CONTRACTS.md) §6.2.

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
4. **Stage 3 — Canonical Pose Sheet Pass:** Draw all 11 clips using archetype base + character layers.
5. **Stage 4 — Export, Pack & Manifest Validation:** Auto-pack to PNG, verify integer grid, upload to Roblox, register `visualManifestId` in `Data/VisualManifests`.

### 3.5 Rarity Visual Hierarchy & Skin/Edition Batching *(TBD)*
- [ ] **Rarity Signals (without extra animation cost):** Card border frame, subtle pixel aura/ground glow in Hub & Battle, Ult cut-in frame flair (`Rare` clean → `Epic` glow → `Legendary` dynamic aura → `Mythic` animated aura + dramatic cut-in backdrop).
- [ ] **Skin Tier Spec (Monetization Engine):**
  - `RECOLOR` (35–99 R): Indexed palette swap + small accessory tweak (e.g., Shadow/Cyber/Gold colorway).
  - `EDITION` (199–399 R): Seasonal costume overlay (Frost/Festival/Ronin) + matching VFX tint override.
  - `SHOWPIECE` (499–599 R): Costume redesign + custom aura + custom ult cut-in / sound hook.
- [ ] **Batching Skins:** Design themed 4–5 unit Skin Sets (like APL's Frost / Snowfall sets) using one shared seasonal palette & prop library for high-value bundles!

### 3.6 Pets
Pets are drawn by scripts, not by hand, so all ten share one look:

- `tools/ui/draw_pets.py` writes `UI/PetData.luau`: 32×32 cells, feet on row 30, facing right, one dark outline, and the same few colour ramps for everyone. Eight frames each: 4 idle, blink, crouch, in the air, happy. A new pet is one function plus a line in `PETS`, with the corner of its face for icons.
- `tools/ui/draw_pet_room.py` writes `UI/PetRoomData.luau`: the room on the Pets screen, the nest and the egg.
- Both take a file name to save a preview: `python tools/ui/draw_pets.py pets.png`. Look at it before you keep a change.
- Show them with `Kit.pet` and `Kit.petFace` ([ui-kit.md](./ui-kit.md)), at whole multiples only.

---

## 4. Cross-Plan Interfaces

- **Outputs to `roster-and-kits.md`:** Max viable launch roster count + archetype list so kits stay within batch capacity.
- **Outputs to `move-and-vfx-design.md`:** Canonical pose row IDs, pivot points, and weapon/hand emitter offsets.
- **Outputs to `shop-catalog-and-pricing.md` & `social-commerce-and-live-offers.md`:** Skin tier effort & weekly output capacity.
- **Outputs to `compliance-and-risk.md`:** IP differentiation sign-off checklist + rapid sprite-swap SOP.

---

## 5. Open Questions

- [ ] Pixel art is made in-house (PRD D-03). What is the realistic unit-per-week rate?
- [x] Cell size is `128×128` (PRD D-03).
- [ ] Should Hub followers reuse the exact `IDLE` + `DASH/WALK` frames from the combat sheet (zero extra sprites needed for the Social Hub!)? *(Strong yes!)*

---

## 6. Planning Definition of Done

- [x] Exact cell size, sheet dimensions, pivot coordinates, and canonical pose table locked.
- [ ] 3–4 shared base body archetypes defined.
- [ ] Batch production checklist + IP safety sign-off criteria finalized.
- [ ] Skin tier cost/output model aligned with `shop-catalog-and-pricing.md` and `retention-and-events.md`.
