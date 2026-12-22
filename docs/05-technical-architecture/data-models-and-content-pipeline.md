# Sub-Plan: Data Models & Content Validation Pipeline

> **Status:** Skeleton v0.1 · **Planning Wave:** Wave 3A  
> **Parent:** [05-technical-architecture/OVERVIEW.md](./OVERVIEW.md)  
> **Depends On:** [CONTRACTS.md](../CONTRACTS.md), [roster-and-kits.md](../01-gameplay/roster-and-kits.md), [character-design-batching.md](../02-visuals-and-audio/character-design-batching.md), [shop-catalog-and-pricing.md](../03-menus-and-shop/shop-catalog-and-pricing.md)  
> **Feeds Into:** [battle-sim-and-playback.md](./battle-sim-and-playback.md), [persistence-and-commerce-infra.md](./persistence-and-commerce-infra.md)

---

## 1. Purpose & Scope

**Owns:** Exact strict Luau (`--!strict`) type schemas for every data module in `src/shared/Data/`, the decoupled **hot-swappable Visual Manifest system**, and automated **CI Content Validators** (checking that odds total 100%, no unit has Super Armor + Taunt, every SKU has an icon, and every move references valid VFX/poses before a PR can merge!).  
**Does NOT own:** Runtime combat execution ([battle-sim-and-playback.md](./battle-sim-and-playback.md)) or player save persistence ([persistence-and-commerce-infra.md](./persistence-and-commerce-infra.md)).

---

## 2. Locked Foundations

- **100% Data-Driven (`GAME_DESIGN.md` §7.1):** Adding a unit, skin, stage, banner, quest, or shop SKU means adding a validated data entry—not branching `if unit.id == ...` code inside combat or shop logic!
- **Hot-Swappable Visuals (`GAME_DESIGN.md` §3):** `UnitDef` references `visualManifestId`, NEVER raw Roblox `rbxassetid://` strings inline. Swapping a unit's entire art set for IP/DMCA response touches ONE table entry in `Data/VisualManifests.luau`.
- **Canonical Enum Enforcement:** All enums (`ComboState`, `StatusId`, `Element`, `Role`, `Rarity`, `CurrencyId`) are imported from `src/shared/Types/Enums.luau` matching [CONTRACTS.md](../CONTRACTS.md).

---

## 3. Structured Gaps to Fill

### 3.1 Strict Luau Schema Specs (`src/shared/Data/`) *(TBD)*
Define exact field names, types, optionality, and invariants for each data table:
- [ ] `Data/Units.luau` (`UnitDef`)
- [ ] `Data/Moves.luau` (`MoveDef` + `PassiveDef`)
- [ ] `Data/VisualManifests.luau` (`VisualManifestDef`: spriteSheetId, cellSize, pivot, rowMap, portraitId, hubScale, auraOverride)
- [ ] `Data/Skins.luau` (`SkinDef`: unitId, tier, manifestOverride, vfxPaletteOverride, productId, giftProductId)
- [ ] `Data/Stages.luau` (`StageDef`: chapter, waves, enemyTeams, arenaId, starConditions, firstClearRewards, repeatDrops, unlockReq)
- [ ] `Data/Quests.luau` (`QuestDef`: track, triggerCounter, targetValue, rewards, isPaidCurrencyRequired = ALWAYS FALSE!)
- [ ] `Data/Banners.luau` (`BannerDef`: poolWeights, pityRules, featuredIds, directShelfMapping, start/end timestamps)
- [ ] `Data/Products.luau` (`ProductDef`: skuId, robloxAssetId, kind, priceStep, grants, giftSkuId, isPaidRandomItem, fallbackDirectSkuId, allowFreeTrial, refundPolicy, iconAssetId, description)
- [ ] `Data/Gear.luau` & `Data/Pets.luau` (archetypes, stat pools, tradeability flags)

### 3.2 Automated CI Content Validators (Prevent Bugs & Policy Violations at PR Time!) *(TBD)*
List every static assertion our CI script runs over `src/shared/Data/` on every commit:
- [ ] **Combat Invariants:** No unit has both `SUPER_ARMOR` and `TAUNT`; every unit has all 5 kit parts; no Passive applies a Combo State; Super Armor share ≤ ~10% of roster.
- [ ] **Odds & Policy Invariants:** Every Banner's base odds sum to **exact 100.00%**; every `isPaidRandomItem == true` SKU declares a `fallbackDirectSkuId`, and every SKU containing `FREE_GEMS` or `PAID_GEMS` declares what restricted players get instead.
- [ ] **Shop Invariants:** Every `ProductDef` has non-empty `iconAssetId` and `description`; no Bundle contains a random item unless flagged; no Quest requires spending paid currency.
- [ ] **Art Manifest Integrity:** Every `UnitDef.visualManifestId`, `MoveDef.vfxTemplateId`, and `SkinDef.unitId` resolves to a valid existing entry (zero broken links!).
- [ ] **IP Hygiene Lint (Simple Safeguard):** Blocklist check preventing accidental official anime names/franchise terms from sneaking into `displayName` or move names!

### 3.3 Asset Upload & Hot-Swap SOP *(TBD)*
- [ ] Naming convention for uploaded PNG sprite sheets, portraits, VFX sheets, and store icons.
- [ ] Step-by-step **Emergency Art Swap Runbook** (<15 min from asset upload to live patched `VisualManifests.luau`!).

---

## 4. Cross-Plan Interfaces

- **Consumes from `CONTRACTS.md`:** Canonical enums and cross-domain field definitions.
- **Outputs to `battle-sim-and-playback.md`:** Read-only immutable data dictionaries consumed by `BattleSim`.
- **Outputs to `compliance-and-risk.md`:** Automated CI checks proving policy & IP invariants continuously.

---

## 5. Open Questions

- [ ] Author game content directly in clean Luau modules (native Studio/Rojo speed, zero JSON parse overhead) OR maintain spreadsheets/CSV that export to Luau modules for easy economy/roster balancing? *(CSV/YAML → generated Luau script for Roster/Stages/Economy + hand-edited Modules for custom Passives is a great hybrid!)*

---

## 6. Planning Definition of Done

- [ ] All 9 `Data/*.luau` schema contracts fully typed and reconciled against `CONTRACTS.md`.
- [ ] Complete CI Content Validator assertion list finalized.
- [ ] Hot-swap `VisualManifests` workflow verified end-to-end.
