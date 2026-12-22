# Shared Cross-Domain Contracts (Single Source of Truth)

> **Status:** Skeleton v0.2 · Last updated 2026-12-21 — combat taxonomy reconciled with [GAME_DESIGN.md](../GAME_DESIGN.md) v0.8 (11 statuses, 5 stats, no status chance/resist); rendering and IP-art contracts added (§6–7). Lock remaining `TBD` fields in Wave 0–1.  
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

### 1.2 Status Effects (11 — Keep Short)

*Source: [GAME_DESIGN.md](../GAME_DESIGN.md) §5.7 (v0.8). There is **no** status chance / status resist stat: a debuff lands exactly as the skill text says — always, or with a fixed chance written on the skill (e.g. "50% chance to Stun"). No stat rolls.*

| Canonical ID | Kind | Effect | Stack Rule | Default Duration |
|---|---|---|---|---|
| `BURN` | Debuff | Damage at start of target's turn, scales off **caster ATK** | Refresh only (no stack) | 2 turns |
| `POISON` | Debuff | Damage at start of target's turn, scales off **target max HP** | Stacks up to 3 (4 via passive) | 2 turns |
| `STUN` | Debuff | Skip next turn, can't chase; grants 1-turn Stun Immunity after it ends | Refresh only | 1 turn |
| `SILENCE` | Debuff | Attack only (no Skill/Ult); cooldowns still tick; chases still work | Refresh only | `TBD (1 or 2 turns)` |
| `ATTACK_DOWN` | Debuff | ATK −X% (suggested 30%) | Refresh only | 2 turns |
| `DEFENSE_DOWN` | Debuff | DEF −X% (suggested 50%) | Refresh only | 2 turns |
| `SHIELD` | Buff | Absorbs damage up to an amount | Keep the larger shield (no stack) | 2 turns or until broken |
| `ATTACK_UP` | Buff | ATK +X% (suggested 30%) | Refresh only | 2 turns |
| `DEFENSE_UP` | Buff | DEF +X% (suggested 50%) | Refresh only | 2 turns |
| `REGEN` | Buff | Heals % of own **max HP** at start of turn (suggested 10%) | Refresh only | 2 turns |
| `COUNTERATTACK` | Buff | Strikes back with basic Attack (suggested 75% dmg) when hit by an enemy action | Refresh only | 2 turns |

*Rules:* Durations tick at the start of the affected unit's turn. An Up and a Down on the same stat can both be active and cancel out. Counterattack triggers at most once per enemy turn, after that turn's action and whole chain resolve, never applies combo states, can't trigger another counter, and doesn't fire while Stunned. Healers can **cleanse** debuffs.

*Special targeting/mitigation tags (not status effects):* `TAUNT` (enemies must target this unit for X turns), `GUARD` (takes a share of damage aimed at a specific ally), `DODGE` (avoids the next enemy move entirely, area moves included, then is used up; 2 turns), `SUPER_ARMOR` (passive keyword, **post-MVP**; can't receive combo states but takes full damage and statuses; Legendary+ only, ≤ ~1 in 10 units; **NEVER combined with `TAUNT`**). Single-state immunity passives (e.g. immune to `KNOCKDOWN`) are the MVP counter-play.

### 1.3 Elements (5)
| Canonical ID | Strong Against | Weak Against | Advantage Effect | Disadvantage Effect |
|---|---|---|---|---|
| `FIRE` | `WIND` | `WATER` | `+TBD%` DMG, **+15% Crit Rate (flat)** — so even a 0%-crit unit can crit | Glancing hit (`-TBD%` DMG, cannot crit) |
| `WIND` | `WATER` | `FIRE` | Same | Same |
| `WATER` | `FIRE` | `WIND` | Same | Same |
| `LIGHT` | `DARK` | `DARK` | Mutual bonus (`+TBD%` DMG, +15% Crit Rate) | None (mutual glass cannon) |
| `DARK` | `LIGHT` | `LIGHT` | Mutual bonus (`+TBD%` DMG, +15% Crit Rate) | None |

### 1.4 Unit Roles (4) & Kit Slots (5 — Hard Cap)
- **Roles:** `TANK`, `SUPPORT`, `HEALER`, `DPS`
- **Kit Slots (every unit, every rarity):** `ATTACK` (CD 0), `SKILL` (CD `TBD~3`, ready T1), `ULT` (CD `TBD~5`, starts on CD), `CHASE` (auto-trigger, 1/round/unit unless a passive adds extra chases), `PASSIVE` (always on, never applies combo states).

### 1.5 Rarities (4 — Display Names TBD)
| Canonical ID | Working Name | Target Roster Share | Role in Meta |
|---|---|---|---|
| `RARE` | Rare (`TBD`) | ~35–40% | Accessible chain starters/fillers |
| `EPIC` | Epic (`TBD`) | ~30–35% | Core team anchors & specialists |
| `LEGENDARY` | Legendary (`TBD`) | ~20–25% | Multi-link chases / signature passives / rare Super Armor |
| `MYTHIC` | Mythic (`TBD`) | ~5–10% (handful at launch) | Headline chase-enablers & banner centerpieces |

### 1.6 Combat Stats (5 — the whole list)
`HP`, `ATK`, `DEF`, `CRIT_RATE`, `CRIT_DMG`

*Source: [GAME_DESIGN.md](../GAME_DESIGN.md) §5.3.* Deliberately **no** Speed (turn order = slot), **no** Accuracy / Status Chance / Status Resist (debuffs land as written), **no** Energy/Mana (cooldown-only). `CRIT_DMG` is 150% for every unit and only gear raises it. HP/ATK/DEF/Crit Rate come from a per-unit grade profile (D–S on a 12-point budget) × rarity multiplier; see GDD §5.3.

**Damage (starting point, tunable):** `ATK × skillMultiplier × K / (K + DEF) × elementModifier × crit`, with `K = 200` (at K = 1000, DEF blocked under 10% of a hit).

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
- `STATUS_APPLIED`, `STATUS_REFRESHED`, `STATUS_CLEANSED`, `STATUS_DISPELLED` (a buff was stripped), `HEAL_APPLIED`, `SHIELD_APPLIED`, `SHIELD_BROKEN`
- `COUNTERATTACK_TRIGGERED` (unit, attacker — resolves after the enemy's action + chain), `STUN_SKIPPED_TURN`
- `PASSIVE_TRIGGERED` (unit, passiveId, name — its effects follow as normal events)
- `UNIT_DEFEATED`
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
| `05-technical` (Core) | `06-production` (Launch/Growth) | Fully-2D client with `CharacterAutoLoads = false`; experience Avatar setting left on R15 (Roblox default) so no R6 rule can apply — re-verify current DevEx terms before launch; `Player.Presence` pre-roll safe-hold, analytics event payload |

---

## 5. Open Contract Gaps (To Lock in Wave 0–1)

- [ ] Lock exact rarity display names (`Rare / Epic / Legendary / Mythic` vs. custom anime rank names).
- [ ] Lock free vs. paid currency separation (PRD D-02).
- [ ] Lock exact canonical animation pose list per character sprite sheet (proposed 31-frame packed contract in §6.2).
- [ ] Lock BattleSim deterministic RNG seed & manual-input turn protocol (step-by-step server turns vs. full-battle sim for auto/async PvP).
- [ ] Lock Analytics Event Naming Convention (`event_name`, required properties: `placement`, `session_num`, `player_stage`).

---

## 6. Rendering Contract — Fully 2D (Locked 2026-12-21)

The **entire game is 2D**, Anime Pixel Legends-style: battles, menus **and the Social Hub** are drawn with `ScreenGui` / `ImageLabel` pixel sprites. There is no 3D world, no 3D avatar and no 3D camera.

### 6.1 Rules every domain builds against
- `Players.CharacterAutoLoads = false`; the client is a full-screen `ScreenGui` app on a **852×480 reference canvas**, landscape, scaled to the device with `UIScale`. No letterboxing: the backdrop and HUD bars extend past the canvas to the screen edges.
- All sprites use `ResamplerMode.Pixelated`. Unit sprite cells are **96×96 px**, displayed at 192 reference px (1 sprite pixel = 2 canvas pixels). **Style (chosen by Sami, 2026-12-21): bright 16-bit sprites, not chibi.** Figures are ~60 px tall, about 4 heads. Saturated flat colours with one shadow tone; no black lines inside the figure (areas are edged in a darker shade of their own colour); one dark outline around the silhouette. Heads are hand-placed pixels, bodies are posed by the rig.
- All positions in data (combo-state offsets, emitter sockets, hub stations) are in reference-canvas pixels.
- **Social Hub = 2D side-view plaza.** Each player appears as their chosen showcase unit sprite (in its equipped skin), walking left/right; positions are relayed by the server at low rate and interpolated. Every station (Battle, Summon, Shop, Quests, Leaderboard) is also a HUD button (3-tap rule).

### 6.2 Sprite sheet frame contract (per unit, 96×96 cells, 6 columns)

Sheets are generated by `tools/sprites/<unit>.py`, which writes the preview data (`src/client/Battle/SpriteData/`) and a PNG for upload (`assets/sprites/`). Each sheet carries its own pose table, so frame counts may differ per unit; every unit must provide all of these poses.

| Pose | Frames | Used for |
|---|---:|---|
| `IDLE` | 4 | Standing |
| `DASH` (also hub walk) | 4 | Run cycle: approach and return |
| `WINDUP` | 2 | Charging a signature move |
| `ATTACK` | 3 | Basic attack |
| `CHASE` | 2 | Signature strike (chase, skill, ult impact) |
| `CAST` | 1 | Ranged and support moves |
| `HURT` | 1 | Hit while standing |
| `AIR` | 2 | High / Low Float |
| `KNOCKDOWN` | 1 | Slammed |
| `KNOCKBACK` | 1 | Blasted back |
| `KO` | 1 | Defeated |

Sprites face right; feet sit on y = 88 of the cell. A 96×96 bust portrait per unit/skin is still to come.

---

## 7. Character Art & Naming Contract (Locked 2026-12-21)

Launch characters are **anime parodies**: each one should be immediately recognizable as the character it's based on — signature hair, color scheme, silhouette, outfit vibe — and its moveset should follow that character's famous abilities. Only the names are changed.

| Allowed | Not allowed |
|---|---|
| Recognizable look (hair, colors, outfit style, weapons/props) drawn **100% by us** | Tracing, ripping or editing official art, screenshots or other games' sprites |
| Movesets modeled on the character's signature abilities (clone barrage, sand coffin, rubber fist…) | The real technique names — every move name is our own |
| Epithet-style parody names ("Sand Gourd Guardian") | Real names, nicknames, clan/village names, franchise-specific titles |
| Generic stand-ins for symbols (a blank headband plate, an original emblem) | Logos, crests, clan symbols, village marks, or any text from the original series |

**Accepted risk:** recognizable parody designs carry real DMCA/takedown risk (see GDD §3). The mitigation is architectural: every unit's art sits behind one `visualManifestId` with a pre-made fallback manifest, and a server-side disabled-manifest list can swap any unit to its fallback without a code release.

