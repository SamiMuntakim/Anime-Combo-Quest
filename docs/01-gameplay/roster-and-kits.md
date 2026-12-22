# Sub-Plan: Roster & Unit Kits

> **Status:** Skeleton v0.1 · **Planning Wave:** Wave 2A  
> **Parent:** [01-gameplay/OVERVIEW.md](./OVERVIEW.md)  
> **Depends On:** [combat-system.md](./combat-system.md), [character-design-batching.md](../02-visuals-and-audio/character-design-batching.md)  
> **Feeds Into:** [progression-gear-pets.md](./progression-gear-pets.md), [summon-and-acquisition.md](../03-menus-and-shop/summon-and-acquisition.md), [data-models-and-content-pipeline.md](../05-technical-architecture/data-models-and-content-pipeline.md)

---

## 1. Purpose & Scope

**Owns:** The complete launch roster design, role/element/rarity distribution, chase-link network graph (ensuring satisfying 4-unit chains exist at every rarity tier), rarity differentiation rules, Super Armor roster cap, duplicate unit mechanics, and post-launch banner roadmap slots.  
**Does NOT own:** Sprite drawing pipelines ([character-design-batching.md](../02-visuals-and-audio/character-design-batching.md)), gacha pull rates ([summon-and-acquisition.md](../03-menus-and-shop/summon-and-acquisition.md)), or damage formulas ([combat-system.md](./combat-system.md)).

---

## 2. Locked Foundations (from `GAME_DESIGN.md` §5.8, §6.9)

- **Seed Launch Roster Draft (13 units):**
  - *Mythic (3):* Crow Eye Prodigy (Dark/Support), Blindfolded Strongest (Light/Support, Super Armor >50% HP), Spiky Gold Warrior (Light/DPS).
  - *Legendary (4):* Orange Fox Ninja (Wind/DPS), Lightning Avenger (Dark/DPS), Sand Gourd Guardian (Wind/Tank, Super Armor), Rubber Captain (Fire/DPS).
  - *Epic (4):* Copy Eye Sensei (Wind/Support), Cherry Blossom Medic (Light/Healer), Three Blade Swordsman (Wind/DPS), Water Breath Swordsman (Water/DPS).
  - *Rare (2 in seed — **GAP: need more Rares!**):* Bamboo Muzzle Demon (Fire/Support), Hairpin Healer (Light/Healer).
- **Rarity Design Rule:** Higher rarity = **better chase links & richer passives** (e.g., dual-trigger chases), NOT just raw stat inflation or extra kit slots.
- **Super Armor Budget:** Legendary+ only, ≤ ~10% of roster (1 of the 12 launch units at most), **NEVER paired with Taunt**.
- **IP Safety Naming Rule:** Epithet-style parody names only; original skill names; zero franchise/clan/village terms.

---

## 3. Structured Gaps to Fill

### 3.1 Launch Roster Size & Balance Matrix *(TBD)*
*Locked 2026-12-22 (PRD D-03): 12 launch units.*

| Rarity | Count | Units | Notes |
|---|---:|---|---|
| `RARE` | 4 | Iron Monk (Tank, Water), Gale Ronin (DPS, Wind), Venom Shade (Support, Dark), Lotus Sage (Healer, Fire) | Free starter team. Art still to draw |
| `EPIC` | 4 | Orange Fox Ninja (DPS, Wind), Crimson Crow (Support, Dark), Tidebreaker (DPS, Water), Cherry Blossom Medic (Healer, Light) | Medic art still to draw |
| `LEGENDARY` | 3 | Yellow Flash (DPS, Light), Shrine Tyrant (DPS, Fire), Lightning Avenger (DPS, Dark) | |
| `MYTHIC` | 1 | Limitless Frost (DPS, Light) | |

The Legendary, Mythic and Epic units have finished art, except the Medic. In `Units.luau` the 4 Rares are still marked `isFixture` (hidden from players); remove that from each one when its art is in. Flame Fist stays a test unit and is not in the launch 12.

Jade Empress (Legendary Healer, Wind) is in the game as a 13th unit, on top of the launch 12. Her rarity, element and stat grades are starting values.

Element balance check (`FIRE`, `WIND`, `WATER`, `LIGHT`, `DARK`):
- [x] Launch 12: Fire 2, Wind 2, Water 2, Light 3, Dark 3. Add Fire, Wind and Water units first after launch.
- [ ] Iron Monk is the only Tank. Add a second one early after launch.

### 3.2 Chase-Link Graph Coverage *(TBD)*
Map every launch unit onto the 4-state directed graph so there are **no dead-end states**:
- [ ] Table of **Starters** (Attack/Skill/Ult applying each of `HIGH_FLOAT`, `LOW_FLOAT`, `KNOCKDOWN`, `KNOCKBACK`).
- [ ] Table of **Extenders** (Chase: `State A → State B`, including air juggles like `HIGH_FLOAT → HIGH_FLOAT`).
- [ ] Table of **Finishers** (Chase: `State A → None`, typically granting heal/shield/burn/poison/heavy burst).
- [ ] **Guaranteed Free Starter Chain:** Define the exact 4 starter units given in Tutorial / Chapter 1 that naturally execute a **12–16 hit chain** out of the box!

### 3.3 Full Unit Kit Specification Cards *(TBD)*
For each launch unit, complete one canonical card referencing `CONTRACTS.md` fields:
- `id`, `displayName`, `rarity`, `element`, `role`, `statProfile` (archetype template)
- `Attack` (hit count, state/status)
- `Skill` (CD, target mode, hit count, state/status)
- `Ult` (CD, target mode, hit count, state/status)
- `Chase` (trigger state(s), hit count, resulting state/effect)
- `Passive` (always-on rule; awakening upgrade delta)
- `Art Batch Tags` (body template, weapon/prop archetype, VFX element — linked to `character-design-batching.md`)

#### In the game now

Source of truth: `src/shared/Data/Moves.luau` and `Passives.luau`. Percentages are of ATK. Hit counts, targets and combo states match the finished animations, so change those only together with the art.

| Unit | Attack | Skill | Ult | Chase | Passive |
|---|---|---|---|---|---|
| **Yellow Flash** | 100%, Defense Down | 160%, always crits vs Defense Down, Knockdown | 140% to all, Defense Down on all, High Float | High Float → 45%, Defense Down, Knockdown | **Already There:** also chases High Float, Low Float and Knockback on Defense Down targets, with no once-per-round limit, when nobody else can take the link |
| **Lightning Avenger** | 110% | 180%, 50% Stun (always vs Burn), Knockback | 150% to all, Burn on all for 3 turns, Knockdown | Knockdown → 45%, Burn, Knockback | **Who's Next:** +20% damage vs Burn; a kill readies his Skill and gives Attack Up |
| **Orange Fox Ninja** | 100% | 160%, Counterattack on self, Low Float | 260%, up to +50% more as he loses HP, Knockback | Knockback → 45%, Low Float | **Never Stay Down:** once per battle survives a lethal turn at 1 HP, loses all debuffs, gains Regen and Attack Up |
| **Crimson Crow** | 100%, Ult 1 turn sooner | Dodge the next enemy move | 240%, ignores DEF, Stun, Attack Down for 3 turns | High or Low Float → 45%, Knockdown | **Never There:** starts with Dodge up; dodging Silences the attacker for its next turn |
| **Limitless Frost** | 100%, Low Float | Strips 1 buff, then 160%, High Float | 150% to all, Silences all for their next turn, Knockdown | High Float → 45%, Knockback | **Infinity:** immune to combo states; each one blocked takes 1 turn off his Skill |
| **Shrine Tyrant** | 100%, 30% Defense Down | 180%, Burn, Knockdown | 160% to all, Defense Down on the primary target, High Float | Knockdown or High Float → 65%, Knockback | **Know Your Place:** +20% damage to enemies below half HP; heals 15% of max HP for each enemy his moves defeat |
| **Tidebreaker** | 100%, Knockback | 160%, Defense Up on self, Low Float | Strips 2 buffs, then 280%, Knockback | High Float → 45%, High Float again | **Rising Tide:** every chase takes 1 turn off his Ult |
| **Cherry Blossom Medic** | 100%, High Float | Heals the lowest-HP ally 260%, removes 1 debuff, Attack Up on self | 150% to all, Regen on allies, Knockdown | Low Float → 45%, High Float | **Overflowing Bloom:** half of her healing past full HP becomes a Shield |
| **Jade Empress** | 65%, 40% Charm | Removes 1 debuff from all allies (control first), heals each for 18% of her max HP | 60% Charm on each enemy, then a Shield of 20% of her max HP and Attack Up (25%) on all allies | Knockback → 40%, heals the lowest-HP ally 5% of her max HP, Low Float | **Royal Favor:** once per round, Charming an enemy heals the lowest-HP ally for 6% of her max HP |

### 3.4 Duplicate Unit & Awakening Design
- [x] Duplicates (PRD D-05): grade +1 each up to +5 for a small stat bonus, then a tradable copy (Legendary/Mythic) or Gold (Rare/Epic). See [CONTRACTS.md](../CONTRACTS.md) §2.1.
- [ ] Define Awakening upgrade table per unit (which part upgrades: Passive + Ult, max Awakening tier, visual aura/border unlock).

### 3.5 Post-Launch Roster Expansion Cadence *(TBD)*
- [ ] Plan Wave 1 / Update 1–3 banner slots (2–4 new units per major update + seasonal skins for existing launch units to keep content cheap per `PLAYBOOK.md`).

---

## 4. Cross-Plan Interfaces

- **Consumes from `combat-system.md`:** Multiplier bands, cooldown norms, status rules, Super Armor constraints.
- **Consumes from `character-design-batching.md`:** Art template archetypes so kit moves match feasible sprite poses & VFX modules.
- **Outputs to `summon-and-acquisition.md`:** Complete pool list by rarity + featured banner lineup + Direct-Shelf unit catalog.
- **Outputs to `quests-and-onboarding.md`:** The 4 free starter units and their guaranteed combo chain.

---

## 5. Open Questions

- [ ] How should **Copy Eye Sensei** ("copies the last enemy combo state") behave deterministically in `BattleSim` if no enemy combo state has occurred yet?
- [ ] Should Rare units be promoted to high usability in mid-game via Awakening (so free pulls never feel like "empty results" under Roblox's paid-random-item no-empty-result rule)?
- [ ] Exact roster count for Phase 2 Public Test (12 units?) vs. Phase 3 Full Launch (18–20 units?).

---

## 6. Planning Definition of Done

- [ ] Every launch unit has a complete 5-part kit card + Awakening upgrade + IP-clean name/skill names.
- [ ] Element, Role, Rarity, and Chase-Link matrices show zero gaps or dead-end states.
- [ ] Starter 4-unit free team reliably executes a 12+ hit combo verified on paper.
- [ ] Every unit's moves map 1-to-1 to reusable animation/VFX templates in `02-visuals-and-audio/`.
