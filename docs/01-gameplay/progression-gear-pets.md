# Sub-Plan: Progression, Gear & Pets

> **Status:** Levels, awakening, grades, gear and pets are built, not yet run in Studio (`Data/Economy.luau`, `Data/Gear.luau`, `Content/Snapshot.luau`, `Content/Awakening.luau`). The code decides where it differs from this page.  
> **Parent:** [01-gameplay/OVERVIEW.md](./OVERVIEW.md)  
> **Depends On:** [combat-system.md](./combat-system.md), [roster-and-kits.md](./roster-and-kits.md)  
> **Feeds Into:** [currency-and-sinks.md](../04-economy-and-liveops/currency-and-sinks.md), [shop-catalog-and-pricing.md](../03-menus-and-shop/shop-catalog-and-pricing.md), [menu-architecture-and-flows.md](../03-menus-and-shop/menu-architecture-and-flows.md)

---

## 1. Purpose & Scope

**Owns:** Every vertical and horizontal power-progression lever outside raw unit acquisition—unit leveling, awakening, gear (slots, rarities, stats, upgrading), pets (Update 1), team power calculation, and the progression difficulty curve across Story and Infinite Waves.  
**Does NOT own:** Currency faucet/sink balancing spreadsheet ([currency-and-sinks.md](../04-economy-and-liveops/currency-and-sinks.md)) or Auction House trading mechanics ([auction-house-and-trading.md](../04-economy-and-liveops/auction-house-and-trading.md)).

---

## 2. Locked Foundations

- **Leveling:** Consumes XP items (`UNIT_XP`) + Gold (`GOLD`) to raise base stats smoothly.
- **Awakening:** Upgrades a unit's `Passive` and/or `Ult` without breaking the 5-part kit structure.
- **Gear Stats (NO Speed!):** `HP`, `ATK`, `DEF`, `CRIT_RATE`, `CRIT_DMG` (the 5 canonical stats; no status chance/resist exists). Tradeable on the Auction House later (so every gear instance needs a unique immutable server UUID from day 1!).
- **Pets (Update 1):** Do NOT take one of the 4 combat slots. Each pet provides **1 team-wide passive** + **1 battle-start effect** (e.g., apply status, team shield). Also visible following the player in the Social Hub!
- **Policy Guardrail (from `POLICY_AND_ETHICS.md` §3):** **Upgrades that can fail** and **random stat rerolls bought with Robux (or Robux-buyable currency)** count as **Paid Random Items**! Gear upgrading MUST NOT fail for paid currency, and gear has no random rerolls (PRD D-07).
- **Storage Fair-Limit Rule (from `MECHANICS_CATALOG.md` #21):** Extra Gear/Pet/Unit storage slots are strong, fair sellers (APL sells +250 gear bag / +100 pet bag at 149 R, +1 team/roster slots escalating 99/199/349/499), **provided the free base limit is generous and never punishes early play**.

---

## 3. Structured Gaps to Fill

### 3.1 Unit Leveling & Grades

- [x] Level cap 30 for now; later caps are a number in `Data/Economy.luau`.
- [x] From level L to L+1: `10 + 5L` Training XP and `20 + 10L` Gold. Level 1 to 30 costs 2,465 XP and 4,930 Gold.
- [x] Level +1 / +5 / Max, with the new stats shown first.
- [x] **Grades (PRD D-05):** getting a unit again raises its grade, up to 5. Each grade gives +2% HP, ATK and DEF. The Units screen shows them as five gems, with what the next one gives and how many spare copies there are. All content is balanced for grade 0.

### 3.2 Awakening System

Three tiers, paid with shards and Gold. Never with duplicates.

| Tier | Cost | What it does |
|---|---|---|
| 1 | 25 Shards, 500 Gold | The passive gets 20% stronger. A passive without numbers gets a small extra instead (`Content/Awakening.luau`). |
| 2 | 50 Shards, 1,000 Gold | The Ult's damage, healing and shields +10% |
| 3 | 100 Shards, 2,000 Gold | +5% HP, ATK and DEF |

- [x] The Units screen says for every unit what tier 1 really changes. Stars on the card show the tier.
- [ ] A special card frame or Hub aura at tier 3.

### 3.3 Gear System (MVP Basic → Full) *(TBD)*
- [x] **Slot Count per Unit:** 2 slots (PRD D-07), e.g. Weapon + Charm/Relic.
- [x] **Quality and stats:** Common, Refined, Masterwork. One main stat (ATK, HP or DEF) and one secondary. The same item always has the same numbers. Each + adds 10% of the item's own bonus, so +10 doubles it.
- [ ] **Set bonuses (optional):** none yet.
- [x] **Upgrading:** +0 to +10, always works, nothing random. +5 costs 100 Ore and 500 Gold in all, +10 costs 400 Ore and 3,500 Gold. A main team (8 items) reaches +5 in the first week and +10 after about a month. No reforging.
- [x] **Salvage:** 5, 10 or 20 Ore by quality. Worn, favorite and upgraded items are safe. The bag holds 150, or 400 with the pass.

### 3.4 Pets System *(Update 1, flag `PETS`)*
Built, not yet run in Studio: `Data/Pets.luau` (the pets), `Meta/Domains/Pets.luau` (rules), `BattleSim/Pets.luau` (battle), `Data/Economy.luau` (prices). Opens after stage 2-5.

- [x] **One pet helps the whole team.** It gives a team bonus all battle and does one thing as the battle starts, after the passives; the side that opens goes first. Numbers at level 10; level 1 has half:

| Pet | Rarity | Team bonus | Battle start | Win rate |
|---|---|---|---|---|
| Dewdrop | Rare | HP +3% | **Bubble Wrap:** team shield, 3% of HP | +4.5 |
| Ember Chick | Rare | ATK +3% | **Pep Peep:** Attack Up 5%, 2 turns | +5.5 |
| Pebble Turtle | Rare | DEF +3% | **Shell Up:** Defense Up 20%, 2 turns | +4.4 |
| Button Mouse | Rare | CRIT +3% | **Button Toss:** 40% ATK hit on the front row | +3.2 |
| Lantern Moth | Epic | DEF +3%, healing +8% | **Warm Glow:** Regen 3% of HP, 3 turns | +4.3 |
| Paper Crane | Epic | DEF +5% | **Paper Cut:** Attack Down 15% on the front row, 2 turns | +4.8 |
| Spore Cap | Epic | HP +4% | **Big Sneeze:** Poison on the front row, 1 turn | +5.9 |
| Moon Rabbit | Legendary | HP +4%, healing +6% | **Midnight Snack:** team shield, 5% of HP | +7.3 |
| Ink Octopus | Legendary | ATK +3%, CRIT +3% | **Ink Splash:** Defense Down 15% on the front row, 1 turn | +6.8 |
| Star Whale | Mythic | HP +5%, DEF +3% | **Falling Stars:** 20% ATK hit on every enemy | +7.3 |

- [x] **Win rate** is in points over the same team without a pet, at equal power (`lune run tools/pet_matrix 8000`). Aim for +3 to +8. No pet adds more than 2.4% of the enemy team's HP to round 1 damage; a test stops it at 5%.
- [x] **Where they come from.** Always fixed and shown, never random, never for Robux:

| Source | Pets |
|---|---|
| Story, first clear | 2-5 Dewdrop, 2-7 Ember Chick, 2-10 Button Mouse |
| Hard Mode boss, first clear | 1-10 Paper Crane, 2-10 Moon Rabbit |
| Infinite Waves, first clear | 20 Pebble Turtle, 40 Spore Cap, 70 Ink Octopus |
| Achievement "Find different pets" | 6 Lantern Moth, 9 Star Whale |
| Event shops | Snow Lanterns: Lantern Moth. Noodle War: Ember Chick. Upside-Down: Ink Octopus |
| Pet Den | All of them, three a week |

- [x] **Pet Den:** every battle won leaves a track, and tracks never expire. Each week shows one Rare (20 tracks), one Epic (45) and one Legendary (100) or Mythic (200). The player picks what to hatch, each one once a week. The rarest stays for two weeks. Next week's are shown too.
- [x] **Growing:** levels 1 to 10 by fusing spare pets, plus 100 Gold per heart. It always works and shows the result first. A spare is worth 1, 2, 4 or 8 hearts by rarity, double for the same kind, plus everything it was given before. Level 10 takes 25 hearts.
- [x] **Letting go** pays 150, 400, 1,000 or 2,500 Gold. The helper, favorites and grown pets are safe.
- [x] **Room** for 100, or 200 with `PASS_PET_BAG`. What doesn't fit waits in the inbox (up to 20), then becomes Gold.
- [x] The pet comes along to story, waves, events and the Arena (both sides), and follows its player on the plaza.
- [x] Raids carry the active pet too (`Domains/Raid`).

### 3.5 Power Curve & Stage Difficulty Alignment *(TBD)*
- [ ] Target Team Power bands for Story Chapters 1–3, Infinite Wave milestones (Wave 10, 25, 50, 100), and Async PvP tiers.
- [ ] Confirm that **good chase-chain team-building beats ~15–25% raw stat deficit** so strategy matters more than mindless grinding!

---

## 4. Cross-Plan Interfaces

- **Consumes from `combat-system.md`:** Stat definitions & balance envelopes.
- **Outputs to `currency-and-sinks.md`:** Exact Gold, XP, Awakening, and Ore consumption curves from Lv. 1 to endgame.
- **Outputs to `shop-catalog-and-pricing.md`:** Storage slot limits/expansions, 2x Drop/XP passes, and material bundles (only fair non-random items).
- **Outputs to `persistence-and-commerce-infra.md`:** Unique gear/pet instance IDs (ready for future Auction House) + inventory caps.

---

## 5. Open Questions

- [x] 2 gear slots (PRD D-07).
- [x] Gear moves between units for free.
- [x] Awakening uses farmable shards only, never duplicates (PRD D-05).

---

## 6. Planning Definition of Done

- [x] Leveling, awakening, grade and gear tables; nothing in them is random.
- [ ] Free vs. expanded inventory limits defined and verified fair.
- [ ] Gear instance schema aligned with `CONTRACTS.md` and future Auction House anti-dupe requirements.
- [x] Pet Battle-Start effects verified not to break combat turn-1 fairness (`tests/battlesim/pets.spec.luau`).
