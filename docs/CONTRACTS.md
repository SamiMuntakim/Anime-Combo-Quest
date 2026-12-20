# Shared Cross-Domain Contracts (Single Source of Truth)

> **Status:** Skeleton v0.1 (Partially seeded from [GAME_DESIGN.md](../GAME_DESIGN.md); lock all `TBD` fields in Wave 0–1)  
> **Parent:** [PRD.md](./PRD.md) · **Governance:** [PLANNING_PROCESS.md](./PLANNING_PROCESS.md)

Every domain (`01-gameplay` through `06-production-and-launch`) **must** reference these canonical IDs, taxonomies, and cross-domain interfaces rather than inventing local definitions.

---

## 1. Canonical Gameplay Taxonomy

### 1.1 Combo States (4 — Hard Cap)
| Canonical ID | Display Name | Vertical/Spatial Axis | Visual Meaning |
|---|---|---|---|
| `HIGH_FLOAT` | High Float | Air (High) | Target launched high into the air |
| `LOW_FLOAT` | Low Float | Air (Low) | Target popped just off the ground |
| `KNOCKDOWN` | Knockdown | Ground (Down) | Target slammed flat into the ground |
| `KNOCKBACK` | Knockback | Ground (Away) | Target blasted back away from attacker |

*Rule:* Physical states only; trigger chases; never resisted by stats; cleared at start of affected unit's own turn; blocked only by `Super Armor` or explicit state-immunity passive.

### 1.2 Status Effects (5 — Keep Short)
| Canonical ID | Kind | Stack Rule | Default Duration | Resistable? |
|---|---|---|---|---|
| `BURN` | Debuff | Refresh only (no stack) | 2 turns | Yes (Status Chance vs. Resist) |
| `POISON` | Debuff | Stacks up to 3 (4 via passive) | 2 turns | Yes |
| `STUN` | Debuff | Skip turn + no chase; grants 1-turn Stun Immunity after | 1 turn | Yes |
| `SILENCE` | Debuff | Attack-only (chases still trigger; CDs tick) | `TBD (1 or 2 turns)` | Yes |
| `SHIELD` | Buff | Keep larger shield (no stack) | 2 turns or until broken | N/A |

*Special targeting/mitigation tags (non-debuff):* `TAUNT`, `GUARD`, `SUPER_ARMOR` (Passive only; **NEVER combined with `TAUNT`**).

### 1.3 Elements (5)
| Canonical ID | Strong Against | Weak Against | Advantage Effect | Disadvantage Effect |
|---|---|---|---|---|
| `FIRE` | `WIND` | `WATER` | `+TBD%` DMG, `+TBD%` Crit | Glancing hit (`-TBD%` DMG, cannot crit) |
| `WIND` | `WATER` | `FIRE` | Same | Same |
| `WATER` | `FIRE` | `WIND` | Same | Same |
| `LIGHT` | `DARK` | `DARK` | Mutual bonus (`+TBD%` DMG/Crit) | None (mutual glass cannon) |
| `DARK` | `LIGHT` | `LIGHT` | Mutual bonus (`+TBD%` DMG/Crit) | None |

### 1.4 Unit Roles (4) & Kit Slots (5 — Hard Cap)
- **Roles:** `TANK`, `SUPPORT`, `HEALER`, `DPS`
- **Kit Slots (every unit, every rarity):** `ATTACK` (CD 0), `SKILL` (CD `TBD~3`, ready T1), `ULT` (CD `TBD~5`, starts on CD), `CHASE` (auto-trigger, 1/round/unit), `PASSIVE` (always on, never applies combo states).

### 1.5 Rarities (4 — Display Names TBD)
| Canonical ID | Working Name | Target Roster Share | Role in Meta |
|---|---|---|---|
| `RARE` | Rare (`TBD`) | ~35–40% | Accessible chain starters/fillers |
| `EPIC` | Epic (`TBD`) | ~30–35% | Core team anchors & specialists |
| `LEGENDARY` | Legendary (`TBD`) | ~20–25% | Multi-link chases / signature passives / rare Super Armor |
| `MYTHIC` | Mythic (`TBD`) | ~5–10% (handful at launch) | Headline chase-enablers & banner centerpieces |

### 1.6 Combat Stats (7 — Strictly NO Speed Stat)
`HP`, `ATK`, `DEF`, `CRIT_RATE`, `CRIT_DMG`, `STATUS_CHANCE`, `STATUS_RESIST`

---

## 2. Canonical Currencies & Resource Types

*To be finalized with exact free/paid wall rules in Wave 0 (D-02) and [currency-and-sinks.md](./04-economy-and-liveops/currency-and-sinks.md).*

| Canonical ID | Working Name | Paid with Robux? | Can Buy Random Items? | Primary Sinks |
|---|---|---|---|---|
| `GOLD` | Gold / Coins (`TBD`) | `TBD (Prefer No)` | No | Unit leveling, gear upgrades, AH listing fee |
| `FREE_GEMS` | Gems (`TBD`) | No (earnable only) | Yes (Free Banners) | Summons, daily shop refreshes, QoL |
| `PAID_GEMS` | Super Gems (`TBD` — depends on D-02) | Yes (if Option B) | Only if unrestricted + Direct Shelf exists | Direct-shelf unlocks, skins, bundles, banners (unrestricted) |
| `UNIT_XP` | XP Scrolls / Tomes | Indirect via bundles | No | Leveling units |
| `AWAKEN_MAT` | Awakening Shards / Dupes | No / Direct Shelf `TBD` | No | Awakening passive/ult |
| `GEAR_ORE` | Reforge Ore (`TBD`) | Indirect via bundles | **WARNING:** Paid reroll = paid random item! Keep free or deterministic. | Gear upgrades/reforging |
| `ARENA_TICKET` | Arena Tickets | Optional small refill `TBD` | No | Async PvP attacks |
| `EVENT_TOKEN` | Seasonal Event Currency | Optional event packs | No (fixed event shop) | Limited-time event store (expires/isolated per Roblox guidance) |

---

## 3. Canonical Data Entity Schemas (Interface Skeletons)

Exact Luau type definitions will live in [data-models-and-content-pipeline.md](./05-technical-architecture/data-models-and-content-pipeline.md). These are the cross-domain fields every discipline must agree on:

### `UnitDef` (Gameplay ↔ Visuals ↔ Shop ↔ Tech)
- `id` (immutable string, e.g. `"sand_gourd_guardian"`)
- `displayName`, `epithet`, `rarity`, `element`, `role`
- `baseStats` (7 canonical stats) + `growthCurveId`
- `kit`: `{ attackId, skillId, ultId, chaseId, passiveId }`
- `visualManifestId` (**1-to-1 hot-swappable sprite & animation bundle** — decouples art from gameplay for IP/DMCA safety)
- `skinIds`: list of valid `SkinDef.id`
- `acquisitionSources`: `{ bannerIds, directShelfProductId?, storyUnlock?, shardCost? }`

### `MoveDef` (Gameplay ↔ Move/VFX Design ↔ Fight Screen)
- `id`, `slot` (`ATTACK | SKILL | ULT | CHASE`)
- `targetMode` (`SINGLE_ENEMY | AOE_ENEMY | SINGLE_ALLY | AOE_ALLY | SELF`)
- `cooldown`, `startsOnCooldown`
- `hitCount` (cosmetic split, e.g., 1..10 hits) + `damageMultiplier`
- `appliesComboState` (`ComboState?` — primary target only on AoE)
- `triggersOnComboStates` (`{ComboState}` — for `CHASE` only)
- `statusEffects`: `{ { statusId, chance, duration, scope } }`
- `animationTemplateId`, `vfxTemplateId`, `sfxId`, `cameraCueId`

### `SkinDef` (Visuals ↔ Shop ↔ Tech)
- `id`, `unitId`, `displayName`, `tier` (`RECOLOR | EDITION | SHOWPIECE`)
- `spriteSheetAssetId`, `portraitAssetId`, `vfxPaletteOverride?`, `customSfxId?`
- `productId` (Developer Product — giftable), `giftProductId`, `isLimitedStock?`, `stockCap?`

### `ProductDef` (Shop ↔ Economy ↔ Persistence ↔ Compliance)
- `skuId`, `robloxAssetId`, `kind` (`PASS | DEV_PRODUCT | SUBSCRIPTION`)
- `category` (`STARTER | VIP | BOOST | SKIN | BUNDLE | SLOTS | CURRENCY | HELPER | SERVER_TREAT | SEASON | DIRECT_UNLOCK`)
- `giftSkuId?` (separate Dev Product ID if giftable)
- `grants`: deterministic payload (never random unless flagged!)
- `isPaidRandomItem`: boolean (triggers `ArePaidRandomItemsRestricted` server gate + live odds UI)
- `fallbackDirectSkuId?` (what restricted-region players see instead)
- `priceStepTier`: `STEP_1_25_49 | STEP_2_99_199 | STEP_3_299_499 | STEP_4_799_1299`
- `storeIconAssetId`, `plainDescription` (required for Roblox Home/Search item discovery)

### `BattleLogEvent` (BattleSim ↔ Fight Screen ↔ Move/VFX)
Pure ordered stream emitted by `BattleSim.run(teamA, teamB, seed, options)`:
- `BATTLE_START`, `ROUND_START`, `TURN_START`
- `STATUS_TICK`, `STATUS_EXPIRE`, `COMBO_STATE_CLEARED`
- `ACTION_CAST` (caster, moveId, primaryTarget, affectedTargets)
- `HIT_LANDED` (hitIndex, totalHits, damage, isCrit, isGlancing, shieldAbsorbed)
- `COMBO_STATE_APPLIED` (target, state)
- `CHASE_TRIGGERED` (chaser, triggerState, moveId, resultingState, runningComboCount)
- `STATUS_APPLIED`, `HEAL_APPLIED`, `UNIT_DEFEATED`
- `TURN_END`, `BATTLE_END` (winner, summaryStats)

---

## 4. Cross-Domain Handshake Matrix

| Producer Domain | Consumer Domain | Contract That Must Match Before Implementation |
|---|---|---|
| `01-gameplay` (Combat) | `02-visuals` (Moves/VFX) | Exact list of 4 combo states + pose transitions + max hit-count timing budget |
| `01-gameplay` (Roster) | `02-visuals` (Char Batching) | Launch unit count, rarity visual tiers, silhouette rules, IP-free naming |
| `02-visuals` (Char/UI) | `01-gameplay` (Fight Screen) | Sprite pivot/anchor coordinates, 4v4 arena spacing, card chase-arrow iconography |
| `01-gameplay` (Quests/Modes) | `04-economy` (Currency/Sinks) | Exact free-gem & gold faucet rates per stage, daily quest, infinite wave, and arena season |
| `04-economy` (Currency) | `03-menus-and-shop` (Catalog/Summon) | Free vs. Paid currency wall, expected pull cost, Direct-Shelf expected-value pricing |
| `03-menus-and-shop` (Catalog) | `05-technical` (Commerce Infra) | Every SKU classified as Pass vs. Dev Product, gift product mapping, refund rollback rule |
| `03-menus-and-shop` (Summon) | `06-production` (Compliance) | `PolicyService` flags (`ArePaidRandomItemsRestricted`, `IsPaidItemTradingAllowed`), live 100% odds formula |
| `05-technical` (Core) | `06-production` (Launch/Growth) | Non-R6 avatar setting (US 18+ DevEx), `Player.Presence` pre-roll safe-hold, analytics event payload |

---

## 5. Open Contract Gaps (To Lock in Wave 0–1)

- [ ] Lock exact rarity display names (`Rare / Epic / Legendary / Mythic` vs. custom anime rank names).
- [ ] Lock free vs. paid currency separation (PRD D-02).
- [ ] Lock exact canonical animation pose list per character sprite sheet (e.g., 8–12 canonical states).
- [ ] Lock BattleSim deterministic RNG seed & manual-input turn protocol (step-by-step server turns vs. full-battle sim for auto/async PvP).
- [ ] Lock Analytics Event Naming Convention (`event_name`, required properties: `placement`, `session_num`, `player_stage`).
