# Sub-Plan: Summon System & Compliant Acquisition

> **Status:** Built, not yet run in Studio. `Data/Banners.luau`, `Domains/Summon.luau`, `Data/Economy.luau`, `Screens/Summon`. The code decides where it differs from this page.  
> **Parent:** [03-menus-and-shop/OVERVIEW.md](./OVERVIEW.md)  
> **Depends On:** [PRD.md](../PRD.md) (Decision D-02!), [roster-and-kits.md](../01-gameplay/roster-and-kits.md), [currency-and-sinks.md](../04-economy-and-liveops/currency-and-sinks.md)  
> **Feeds Into:** [shop-catalog-and-pricing.md](./shop-catalog-and-pricing.md), [compliance-and-risk.md](../06-production-and-launch/compliance-and-risk.md), [persistence-and-commerce-infra.md](../05-technical-architecture/persistence-and-commerce-infra.md)

---

## 1. Purpose & Scope

**Owns:** How players acquire units—Standard & Featured Banners, pull costs (1x / 10x), exact rarity odds & pity mechanics, live odds disclosure UI, duplicate conversion, AND the **mandatory Roblox Paid-Random-Item compliance path** (direct purchase at fixed prices for restricted players in Australia, UK <18, Brazil <18/unverified, Belgium, Netherlands).  
**Does NOT own:** Non-unit Shop passes/skins ([shop-catalog-and-pricing.md](./shop-catalog-and-pricing.md)) or combat unit kits ([roster-and-kits.md](../01-gameplay/roster-and-kits.md)).

---

## 2. Locked Foundations (from `POLICY_AND_ETHICS.md` §3 & `GAME_DESIGN.md` §6.2)

- **Hard Legal/Platform Rule (`POLICY_AND_ETHICS.md` §3):**
  - **Paid Random Item Definition:** Anything bought with Robux *OR with a currency that can be bought with Robux* whose result is random (banners, rate-ups, pity counters, luck boosts, random refreshes, bundles containing even 1 random item).
  - **Free-Only Exemption:** A banner/chest that can **ONLY** be earned and opened by playing (zero Robux path into that currency) is **NOT** a paid random item!
  - **Mandatory Requirements if Paid Random Items Exist:**
    1. Live odds shown before purchase for every outcome, summing to **exact 100.00%** (dynamically updating when pity triggers or ownership changes).
    2. **No empty result** (an extra one is a copy in the bag, or Gold, see [CONTRACTS.md](../CONTRACTS.md) §2.1).
    3. Server calls `PolicyService:GetPolicyInfoForPlayerAsync()` on join (`pcall`, safe-default = restricted on error!) and enforces `ArePaidRandomItemsRestricted` **on the server** (not just hidden in UI!).
    4. Declare paid random items accurately in the Roblox Maturity Questionnaire (if declared without implementing the check, the game disappears in restricted countries; note Australia IARC ratings from Feb 2027 push paid chance to M!).
- **Paid Summon-Skip (PRD D-04, copied from APL):** Skipping summon animations is a 99 R pass. Mythic cutscenes still play. Keep the normal reveal short so it isn't a chore without the pass.
- **Server-First Roll (`MECHANICS_CATALOG.md` #7):** The server rolls, saves the unit/pity to ProfileStore, and THEN sends the reveal animation to the client (disconnecting mid-animation never loses a pull). If the answer itself is lost, the client looks at the summon counter in the save and says whether it went through (`Screens/Summon/Lost`); it never asks again by itself.

---

## 3. Structured Gaps to Fill

### 3.1 Acquisition Model *(Locked 2026-12-22, PRD D-02)*
Copies Anime Pixel Legends:
- **Normal banners** cost `FREE_GEMS`: earned by playing, and also included in Robux bundles and VIP.
- **Paid 10x summon** costs `PAID_GEMS`, which are only sold for Robux. Better odds than normal banners (APL: 1% Mythic, 20% Legendary).
- **All banners count as paid random items**, because Gems come in Robux bundles. Every banner shows full odds.
- **Restricted players** (`ArePaidRandomItemsRestricted == true`) can't buy `PAID_GEMS` or the paid 10x. Their bundles and VIP contain no gems, gifts containing gems are refused, and they can buy units directly at fixed prices (§3.3). They can still summon with earned Gems.

### 3.2 Banners, Odds & Pity

A banner owns its currency, price, odds, pity and allowed counts (`Data/Banners.luau`).

| | Standard | Featured (flag `FEATURED_BANNER`) | Paid 10x (flag `PAID_SUMMON`) |
|---|---|---|---|
| Costs | 100 Gems a pull | 100 Gems a pull | 500 Paid Gems for 10 |
| Pulls at once | 1 or 10 | 1 or 10 | 10 only |
| `RARE` / `EPIC` / `LEGENDARY` / `MYTHIC` | 65 / 30 / 4.5 / 0.5% | the same; one unit takes half of its rarity | 0 / 79 / 20 / 1% |
| Epic or better within | 10 | 10 | every pull |
| Legendary or better within | 35 | 35 | 10 |
| Mythic within | 90 | 90 | 50 |
| Pity counters | shared with Featured, carry over | shared with Standard | its own |
| Summon Points | 1 a pull | 1 a pull | none |
| Restricted players | yes, with earned Gems | yes, with earned Gems | never shown, and refused by the server |

**Pity.** Three counters: pulls since the last Epic+, Legendary+ and Mythic.
1. When a promise is due, the chance of everything below it moves into that rarity. The Gem banners go to 0/95/4.5/0.5, 0/0/99.5/0.5 or 0/0/0/100.
2. If several are due, the highest counts.
3. A result resets every counter it satisfies.
4. Ten pulls are ten single pulls in a row.

**Rarer since 2026-12-31** (Sami): before, Legendary was 9% and Mythic 1%, within 30 and 75 pulls. In `economy_sim` (8 free players, 60 days) the median first Mythic moved from day 8 to 20 and chapter 10 from day 26 to 32. The promises still fall in week 1 and month 1. The paid summon stayed as it was.

**Featured** changes every four weeks: Legendary and Mythic units take turns in roster order. Switch it on with 16+ units and 2+ Mythics.

**The first summon** uses the real odds. The four starters are a separate gift, and the prologue pays for ten pulls.

**A unit the player already has** (PRD D-05):

| | First five times | After that |
|---|---|---|
| `RARE` | grade +1 (+2% HP, ATK and DEF) | 150 Gold |
| `EPIC` | grade +1 | 400 Gold |
| `LEGENDARY`, `MYTHIC` | grade +1 | a spare copy, marked paid if it came from the paid summon |

### 3.3 Direct-Purchase / Deterministic Shelf Spec *(TBD)*
*(For restricted players; whether everyone else can use it too is open.)*
- [ ] Exact pricing table for `RARE`, `EPIC`, `LEGENDARY`, `MYTHIC` units (show both free earnable route AND direct Robux early-unlock option on the same card per `MECHANICS_CATALOG.md` #22!).
- [ ] Rotating direct featured unit shelf (honest schedule, zero fake scarcity timers).
- [x] **Point exchange:** every summon with Gems gives 1 Summon Point. Points buy a unit the player doesn't have: Rare 20, Epic 60, Legendary 150, Mythic 300.
- [x] **Point shop** (2026-12-31, `Domains/Points.luau`): the same window also sells an extra copy of a unit the player has and can still raise (Rare 10, Epic 30, Legendary 75, Mythic 150), and supplies with a weekly limit: 4,000 Gold for 5 (5 a week), 1,500 Training XP for 5 (5 a week), 100 Gems for 10 (2 a week) and an Arena ticket for 3 (5 a week, only when one was used today). Never Shards.

### 3.4 Summon Presentation & Social Hype *(TBD)*
- [x] A single reveal takes 2 seconds, ten take under 5. A Legendary among ten stays 0.9 seconds longer, with its own burst of light. Tapping hurries one along and SKIP ends it, free for everyone.
- [x] The setting that always goes straight to the result needs the Quick Summons pass (`PASS_SKIP_SUMMON`).
- [x] A Mythic always gets its cutscene, about 5 seconds: a close-up, the unit's own Ult, its name. A tap ends it. With less motion it is one still picture.
- [x] An extra one just says it is in the bag. The reveal never talks about grades.
- [x] The odds window lists every unit with its usual chance and the chance of the next pull, pity included.
- [ ] Server-wide Hub announcement banner + Summon Altar VFX burst when any player pulls a `LEGENDARY` or `MYTHIC` (huge social proof!).

---

## 4. Cross-Plan Interfaces

- **Consumes from `roster-and-kits.md`:** Complete launch unit pool by rarity + featured banner schedule.
- **Consumes from `currency-and-sinks.md`:** Pull cost (`FREE_GEMS` per 1x/10x) vs. weekly free-gem income so F2P players hit pity at a satisfying cadence.
- **Outputs to `persistence-and-commerce-infra.md`:** Server-side RNG roll, atomic ProfileStore save, pity counter schema, and `PolicyService` server gate.
- **Outputs to `compliance-and-risk.md`:** Exact live-odds formula + Player Emulator test cases for AU, UK (<18), BR (<18), BE, NL.

---

## 5. Open Questions

- [x] **PRD D-02:** the APL model (Option B). See §3.1.
- [x] Featured pity carries over, and is shared with the standard banner.
- [x] Check-in gives 100 Gems on every day played: one free pull.

---

## 6. Planning Definition of Done

- [x] Summon model locked (§3.1).
- [x] Rarity rates (summing to 100%), pity rules and duplicates (§3.2; `tests/meta/summon`).
- [ ] Direct-Purchase / Exchange Shelf prices & free routes specified for every rarity tier.
- [ ] Verified in `compliance-and-risk.md` against all 5 restricted markets.
