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

### 3.1 Launch Roster — built
*Locked 2026-12-22 (PRD D-03): 12 launch units.*

| Rarity | Count | Units | Notes |
|---|---:|---|---|
| `RARE` | 5 | Iron Monk (Tank, Water), Gale Ronin (DPS, Wind), Venom Shade (Support, Dark), Lotus Sage (Healer, Fire), Cherry Blossom Medic (Healer, Light) | The first four were the free starter team until 2026-12-30. The Medic is Rare until it has its own art, with the stats of the Epic it is planned as |
| `EPIC` | 3 | Orange Fox Ninja (DPS, Wind), Crimson Crow (Support, Dark), Tidebreaker (DPS, Water) | |
| `LEGENDARY` | 3 | Yellow Flash (DPS, Light), Shrine Tyrant (DPS, Fire), Lightning Avenger (DPS, Dark) | |
| `MYTHIC` | 1 | Limitless Frost (DPS, Light) | |

Every unit has its art. Flame Fist is a test unit, marked `isFixture` in `Units.luau`, and is not in the launch 12.

Jade Empress (Legendary Healer, Wind) is in the game as a 13th unit, on top of the launch 12. Her rarity, element and stat grades are starting values.

Black Wolf (Mythic DPS, Fire) is the 14th, and the first with a second form. His rarity, element, stat grades and the damage of his Skill, Ult and chase are starting values too; the rest comes from his move cards.

Light Hawk (Mythic DPS, Light) is the 15th, also with a second form. His rarity, element, stat grades and percentages are starting values. His move cards gave a 30% chance to dodge on his Skill, 20% under the helm, and more speed under the helm. The game has no speed and no dodge chance, so the Skill readies one sure Dodge with Attack Up, and the helm gives his Attack a 50% chance to ready one.

Tide Surgeon (Legendary Healer, Water) is the 16th. His rarity, element, stat grades and percentages are starting values; what his moves do comes from his move cards.

Oath Keeper (Mythic DPS, Dark) is the 17th, with a second form in which the Veiled Bride fights beside him. His rarity, element, stat grades and the percentages of his moves are starting values; the Bride's half damage, her 3 turns, the 20% bonuses, the 20% cleave and the Skill's 4 turns come from his move cards. Different from the cards: his Ult has a normal cooldown that lost HP shortens, instead of charging only from damage taken; the +20% max HP is a Shield of that size; the Bride's blows are part of his own moves; and the free action after an Ult is an Attack, not a second cut through the whole team.

Midnight Regent (Legendary Support, Dark) is the 18th. His rarity and stat grades are starting values; what his moves do and their numbers come from his kit card. The card also describes a Checkmate that steals from an enemy's turn bar. The game has no turn bars, so he has the card's other version: Charm, and every ally's Skill 1 turn sooner. If turn bars ever come, replace it, and never use both.

Blazing Fist (Mythic DPS, Fire) is the 19th. His rarity and stat grades are starting values; what his moves do and their numbers come from his move cards. Different from the cards: his Ult launches and does less than the 260% on the card, which won too often, and Fire Body lets a whole enemy move pass, not one hit of it, because hits only split a move's damage. His Burn (12% of his ATK) is weaker than the usual 30%, but every new one adds a turn, and it never weakens a stronger Burn that is already there.

Venom Sage (Epic Support, Water) is the 20th. His rarity, element and stat grades are starting values; what his moves do comes from his move cards. The cards' damage and healing (30% Attack, 60% Shield, 25% and 55% Ult, 30% chase, 5% passive) won only 27% of battles, so they are about 2 to 6 times bigger here. Weaken is Attack Down at 15%, and the shares his Shield heals are the cards'. Different from the cards: nothing stops a second Ivory Ward while one is up, but its cooldown is longer than it lasts; and the coil shows as he casts it, not for as long as the Shield is up.

Element balance check (`FIRE`, `WIND`, `WATER`, `LIGHT`, `DARK`):
- [x] Launch 12: Fire 2, Wind 2, Water 2, Light 3, Dark 3.
- [x] With the twelve upcoming units (§3.7): Fire 5, Wind 6, Water 5, Light 5, Dark 5, and 4 Tanks, 6 Supports, 5 Healers, 11 DPS.

### 3.2 Chase-Link Graph — no dead ends

| State | Who starts it | Who chases it, and what comes next |
|---|---|---|
| **High Float** | Gale Ronin, Yellow Flash, Limitless Frost, Shrine Tyrant, Cherry Blossom Medic, Black Wolf, Oath Keeper (with the Bride), Blazing Fist (Ult) | Yellow Flash, Crimson Crow and Oath Keeper → Knockdown · Limitless Frost, Shrine Tyrant and Black Wolf → Knockback · Tidebreaker → High Float again |
| **Low Float** | Orange Fox Ninja, Limitless Frost, Tidebreaker, Oath Keeper, Blazing Fist | Gale Ronin, Cherry Blossom Medic and Tidebreaker → High Float · Crimson Crow, Midnight Regent and Venom Sage → Knockdown · Black Wolf → Knockback |
| **Knockdown** | Light Hawk, Crimson Crow, Yellow Flash, Lightning Avenger, Limitless Frost, Shrine Tyrant, Cherry Blossom Medic, Black Wolf, Midnight Regent, Venom Sage | Iron Monk, Lightning Avenger and Shrine Tyrant → Knockback · Blazing Fist → Low Float · Lotus Sage → ends it with a heal |
| **Knockback** | Gale Ronin, Lightning Avenger, Orange Fox Ninja, Tidebreaker, Light Hawk (Ult, and Attack under the helm) | Venom Shade, Orange Fox Ninja, Jade Empress and Tide Surgeon → Low Float · Light Hawk → Knockdown |

**Who can't start a chain (2026-12-31):** Iron Monk, Venom Shade, Lotus Sage, Jade Empress, Tide Surgeon, Midnight Regent and Venom Sage. The three Rares are the crew every stage is measured with (`tests/lib/Ladder`): letting even one of them start chains makes 18 to 118 stages too easy, so it needs a new round of stage tuning.

**The free starter team** is Orange Fox Ninja, Crimson Crow, Tidebreaker and Lightning Avenger (`Profile.STARTERS`). Each of Tidebreaker's moves starts a chain with all four and the Team Combo, in any order of slots: at least 12 hits with his Attack or Ult, 17 with his Skill (4, Low Float) → Crimson Crow (1, Knockdown) → Lightning Avenger (4, Knockback) → Orange Fox Ninja (5, Low Float) → Tidebreaker himself (2, High Float) → Team Combo (1). The Fox's Skill does it too (21 hits) as they stand. They have no tank and no healer; that is what summons add.

### 3.3 Unit Kits — built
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
| **Iron Monk** | 100% | Taunt for 2 turns, Shield of 20% of his max HP | Shield of 20% of max HP on all allies | Knockdown → 120%, Knockback | **Iron Body:** +20% max HP |
| **Gale Ronin** | 120%, High Float | 220%, target's turn bar -20%, Knockback | 180% to all, High Float | Low Float → 66%, High Float | **Wind Reader:** +25% crit chance against enemies in a combo state |
| **Venom Shade** | 100%, Poison | 130%, Silence for the next turn | 140% to all, Poison on all, Stun on the primary target | Knockback → 60%, Poison, Low Float | **Deep Venom:** Poison stacks up to 4 instead of 3 |
| **Lotus Sage** | 125% | Heals the lowest-HP ally 250%, removes 1 debuff | Heals all allies 200%, Shield of 180% | Knockdown → 48%, heals the lowest-HP ally 80% | **Lotus Grace:** +15% healing |
| **Yellow Flash** | 100%, Defense Down | 190%, always crits and fills his turn bar by 25% vs Defense Down, Knockdown | 150% to all, Defense Down on all, High Float | High or Low Float → 27%, Defense Down, Knockdown | **Already There:** also chases High Float, Low Float and Knockback on Defense Down targets, with no once-per-chain limit, when nobody else can take the link |
| **Lightning Avenger** | 110% | 180%, 50% Stun (always vs Burn), Knockback | 150% to all, Burn on all for 3 turns, Knockdown | Knockdown or Knockback → 27%, Burn, Knockback | **Who's Next:** +20% damage vs Burn; a kill readies his Skill and gives Attack Up |
| **Orange Fox Ninja** | 110% | 190%, Counterattack on self, Low Float | 120%, ignores DEF, up to twice as much as he loses HP, Knockback | Knockback → 33%, Low Float | **Never Stay Down:** once per battle survives a lethal turn at 1 HP, loses all debuffs, readies his Ult and dodges the next move |
| **Crimson Crow** | 110%, Ult 1 turn sooner | Dodge the next enemy move | 300%, ignores DEF, Stun, Attack Down for 3 turns, Knockdown | High or Low Float → 39%, Knockdown | **Never There:** starts with Dodge up; dodging Silences the attacker for its next turn |
| **Limitless Frost** | 90%, Low Float | Strips 1 buff, then 140%, High Float | 130% to all, Silences all for their next turn, Knockdown | High or Low Float → 24%, Knockback | **Infinity:** immune to combo states; each one blocked takes 1 turn off his Skill |
| **Shrine Tyrant** | 100%, 30% Defense Down | 180%, Burn, Knockdown | 150% to all, Defense Down on the primary target, High Float | Knockdown or High Float → 33%, Knockback | **Know Your Place:** +20% damage to enemies below half HP; heals 15% of max HP for each enemy his moves defeat |
| **Tidebreaker** | 135%, Knockback | 220%, Defense Up on self, Low Float | Strips 2 buffs, then 340%, Knockback | High or Low Float → 54%, High Float | **Rising Tide:** every chase takes 1 turn off his Ult |
| **Cherry Blossom Medic** | 100%, High Float | Heals the lowest-HP ally 260%, removes 1 debuff, Attack Up on self | 150% to all, Regen on allies, Knockdown | Low Float → 27%, High Float | **Overflowing Bloom:** half of her healing past full HP becomes a Shield |
| **Jade Empress** | 90%, 40% Charm | Removes 1 debuff from all allies (control first), heals each for 20% of her max HP | 60% Charm on each enemy, then a Shield of 24% of her max HP and +15% turn bar for all allies | Knockback or Knockdown → 30%, heals the lowest-HP ally 5% of her max HP, Low Float | **Royal Favor:** once per round, Charming an enemy heals the lowest-HP ally for 6% of her max HP |
| **Black Wolf** | 100%; as a wolf it ignores DEF and also hits the others for 35% | Brace on self until his next turn (20% less damage from moves), 180%, High Float | Becomes the wolf for 3 turns, 220%, 110% to the others, Knockdown. Recharges only after he changes back | High or Low Float → 27%, Knockback | **Struggler:** once per battle survives a lethal turn, becomes the wolf for 3 turns and heals 25% of max HP; heals 20% of max HP for each enemy his moves defeat; +5% damage for every 15% of max HP missing, up to 30% |
| **Light Hawk** | 155% | Dodge the next enemy move, Attack Up on self | Puts on the helm for 3 turns with Speed Up, 350%, 66% to the others, Knockback. Under the helm his Attack knocks back too. Recharges only after he changes back | Knockback or Low Float → 27%, Knockdown | **Chosen Prey:** every hit on the same enemy adds 8% to his damage against it, up to 40%; if it falls, the next enemy he hits inherits the bonus |
| **Tide Surgeon** | 100%; during Operating Tide also strips 1 buff and turns it into a 60% Shield for the lowest-HP ally | Removes 1 debuff from an ally, heals it 190%, and gives himself 2 stitches for 3 turns (Operating Tide) | Lifeline on the lowest-HP ally until the end of the next round, then heals all allies 150% | Knockback or Knockdown → 48%, Low Float | **Stitch in Time:** during Operating Tide, every chase of the team uses one stitch to heal the lowest-HP ally 120% |
| **Oath Keeper** | 110%; with the Bride 165% | 80% to all, Low Float; with the Bride 135% to the main target and High Float | Calls the Bride for 3 turns, 300%, 60% to the others, Shield of 20% of his max HP, Defense Up (20%). Doesn't recharge faster while she is out | High or Low Float → 27%, Knockdown | **Echo Bell:** every 3rd Attack, Skill or Ult is followed by a free Attack; every 20% of max HP lost readies his Ult 1 turn sooner, unless the Bride is out |
| **Midnight Regent** | 70%, Attack Down for 2 turns | Charm on one enemy, Silence for the next turn on the enemies beside it; no damage | Steals 50% of one enemy's turn bar for the allies who act soonest; no damage | Low or High Float → strips 1 buff, 30%, Knockdown | **Contingency:** once per round, when an enemy cleanses his Charm or Silence, his Ult is ready 1 turn sooner. From the first awakening on, so does Charming an enemy |
| **Blazing Fist** | 105% | 85% to all, Burn (12%) on all | 160% to all, 30% Burn (12%) on each of 6 hits, High Float | Knockdown or Knockback → 54%, 25% Burn (12%) on each of 3 hits, Low Float | **Fire Body:** 20% chance to let an enemy move pass right through him |
| **Venom Sage** | 120%, Attack Down (15%) | Shield of 240% on an ally for 2 turns. If hits break it, it heals 30% of its size; if it runs out, 5% of its size and 15% of what it stopped | 140% to all, Attack Down (15%) on all, heals all allies 150% | Low Float → 60%, Attack Down (15%), Knockdown | **Venom Feast:** allies who hit an enemy with Attack Down heal for 30% of his ATK, once a turn each |

### 3.4 Duplicate Unit & Awakening Design
- [x] Duplicates (PRD D-05): a copy in the bag, used for +1 up to +5 (a small stat bonus) or sold (Legendary/Mythic); Rare/Epic ones with no use left become Gold. See [CONTRACTS.md](../CONTRACTS.md) §2.1.
- [ ] Define Awakening upgrade table per unit (which part upgrades: Passive + Ult, max Awakening tier, visual aura/border unlock).

### 3.5 Post-Launch Roster Expansion Cadence *(TBD)*
- [ ] Plan Wave 1 / Update 1–3 banner slots (2–4 new units per major update + seasonal skins for existing launch units to keep content cheap per `PLAYBOOK.md`).

### 3.6 Story Enemies — built
Two crews, in `Data/Mobs.luau` and `Data/MobMoves.luau`. They have an Attack only; bosses add a Skill, and the two of chapter 2 a Chase. No Ult, no Passive. Players can't own them, and they also fill Infinite Waves and events.

| Redwake Pirates | | Duskveil Squad | |
|---|---|---|---|
| Kip | Recruit | Pip | Always hits the front row |
| Vale | Duelist | Haze | Dodges the next move |
| Nettle | Poison | Echo | Knockback; also fights as paper copies |
| Penny | Gunner | Inka | Can Silence |
| Mistral | Storm witch | Salve | Heals 15% and removes a debuff |
| Doc Brine | Healer | Bramble | Hits back when struck |
| Thump | Bruiser | Boulder | Big shield for the back row, Knockdown |
| Dredge | Tank | **Old Cleaver** | Mid-boss: splash and Defense Down, chases Knockback |
| **Cinder** | Mid-boss | **Lord Umbra** | Boss: hits everyone and dodges, chases Knockback and Knockdown |
| **Captain Rosa** | Boss | | |

**Art:** the pirates were drawn. The ninjas are built from existing sheets by `tools/sprites/make_duskveil.py`, which adds masks, hoods, headbands and new colors. `tools/sprites/import_mobs.py` turns both crews into `Battle/SpriteData`, and `tools/ui/draw_icons.py` makes their portraits.

### 3.7 Upcoming Units — built, waiting for art

Twelve units that are complete in the game: kit, passive, awakening, balance, stand-in art, skins. What each looks like and how it moves is in [upcoming-units.md](../02-visuals-and-audio/upcoming-units.md).

**How it works.** They have `upcoming = true` in `Data/Units.luau`. `Units.roster` leaves them out, and everything a player can see or get is built from it: summons, odds, the featured rotation, exchange, check-in choices, shop, skins, auction, the collection and its counter. `Ledger.addUnit` refuses them as a last resort. `Units.order` and `Units.upcoming` contain them, so tests check their data and the tools simulate them. In Studio (`previewUnits`) they can be summoned and played in borrowed art, all as Rares: whoever looks like an enemy is Rare. The rarities below are the ones they get on release (`plannedRarity`). `tests/content/upcoming` guards all of this.

**Releasing one:** import its sprites, then replace its `upcoming = true` with `joined = <next number>`. The number is its place at the end of the roster, so turns of the featured banner that already passed don't change. Its stand-in switches off and its two skins (`Data/Cosmetics/Upcoming.luau`) go on sale by themselves.

| Unit | Rarity, element, role | Attack | Skill | Ult | Chase | Passive |
|---|---|---|---|---|---|---|
| **Spiky Gold Warrior** | Mythic, Light, DPS | 100% | 150%, Knockback | 135% to all, Knockdown | Knockdown or Knockback → 40%, High Float | **Just Warming Up:** every chase gives him Attack Up for 2 turns |
| **Azure Slime King** | Mythic, Water, Support | Strips 1 buff, 100% | Whole team: removes 1 debuff, Shield of 12% of his max HP on top of the one they have | Strips 2 buffs from all, 150%, Attack Down, Low Float | High Float or Knockback → 45%, Low Float | **Share the Jelly:** every chase gives the lowest-HP ally a stacking Shield of 6% of his max HP |
| **Sand Gourd Guardian** | Legendary, Wind, Tank | 130%, 40% Defense Down | Guards the lowest-HP ally for 2 turns, Shield of 25% of max HP on self | 200% to all, Attack Down, Knockdown | Knockback or Low Float → 60%, Knockdown | **Restless Sand:** Super Armor; each blocked launch adds a Shield of 8% of max HP |
| **Shield Only Hero** | Legendary, Fire, Tank | 80%, Burn | Taunt and Counterattack for 2 turns, Shield of 10% of max HP | 120% to all, Burn, Shield of 12% of his max HP on all allies, Knockback | Knockdown → 45%, Low Float | **Always Ready:** +10% max HP, starts with Counterattack until his 2nd turn |
| **Drowsy Elf Mage** | Legendary, Water, Support | 130% | 200%, Silence for the next turn, Low Float. First ready in round 2 | 170% to all, Silence on the primary target, High Float | Knockdown or Low Float → 60%, High Float | **Plenty of Time:** once per round, Silencing an enemy takes 1 turn off every ally's Ult |
| **Bargain Day Hero** | Legendary, Light, DPS | 120% | 180%, Knockdown | 340%, Knockback | Knockback or Low Float → 55%, Knockback | **Everything Must Go:** +35% damage to enemies with a Shield |
| **Butterfly Physician** | Epic, Dark, Healer | 90%, Poison | 120%, Poison, heals the lowest-HP ally 110%, Low Float | 100% to all, Poison, heals all allies 70%, High Float | Knockdown → 45%, Poison, Low Float | **The Right Dose:** each of her moves that Poisons heals the lowest-HP ally 35% of her ATK |
| **Copy Eye Sensei** | Epic, Wind, Support | 110%, 50% Attack Down | Strips 1 buff, 170%, Defense Down, High Float | 270%, Silence for the next turn, Knockback | Any launch → 40%, Low Float | **Reads You Like a Book:** +8% damage for each different debuff on the target |
| **One Boom Wizard** | Epic, Fire, DPS | 80% | Attack Up on self for 3 turns, Ult 1 turn sooner, Shield of 10% of max HP | 240% to all, Burn, High Float, then Stun on herself. First ready on her 3rd turn, or the 2nd after a Skill | High Float → 45%, Burn, Knockback | **Totally Worth It:** a kill removes 1 debuff from her (Stun first) and takes 2 turns off her Ult |
| **Gentle Tin Giant** | Epic, Water, Tank | 100%, 50% Attack Down | Taunt and Brace for 2 turns, Shield of 10% of max HP | Whole team: Shield of 15% of his max HP, Defense Up | Knockback → 60%, Knockdown | **Nobody Home:** once per battle survives a lethal turn at 1 HP, gains a Shield of 25% of max HP and Taunts for 2 turns |
| **Bamboo Muzzle Demon** | Rare, Dark, Support | 100%, Knockdown | 140%, Burn, Attack Up (20%) on all allies | 130% to all, Burn, High Float | Low Float → 80%, Knockdown | **Warm Heart:** once per round, Burning an enemy gives the lowest-HP ally a Shield of 8% of her max HP |
| **Hairpin Healer** | Rare, Wind, Healer | 120%, Low Float | Lowest-HP ally: heals 200%, removes 1 debuff, Shield of 80% | Heals all allies 150%, Defense Up | High Float → 80%, Low Float | **Little Helpers:** every ally starts with a Shield of 15% of her max HP |

**New links in the chase graph.** Knockdown → High Float (Spiky Gold Warrior, Drowsy Elf Mage) and Knockdown → Low Float (Shield Only Hero, Butterfly Physician) put a target back in the air: until now a downed one could only be blasted away. Knockback → High Float, Knockback → Knockdown, Knockback → Knockback and High Float → Low Float are new too.

**Teams they make possible**

| Team | Why it works |
|---|---|
| **Come and hit me:** Shield Only Hero, Azure Slime King, Lightning Avenger | Taunt sends every attack into a Counterattack that Burns; Lightning Avenger always Stuns Burning targets; the Slime King's Shields pile up on whoever is weakest |
| **One more boom:** One Boom Wizard, Lotus Sage or Jade Empress | A healer who acts before her next turn removes the Stun, so the biggest Ult has no price |
| **Shh:** Drowsy Elf Mage, any team built on its Ults | Each round with a Silence brings everyone's Ult closer |
| **The right dose:** Butterfly Physician, Venom Shade, Copy Eye Sensei | Poison heals, stacks and counts as one more debuff for the Sensei |
| **Shield breakers:** Bargain Day Hero | The answer to Shield teams and to the Arena's opening Shield |

**Super Armor:** Limitless Frost and Sand Gourd Guardian, 2 of 26. No more until the roster passes 30, and never with Taunt.

### 3.8 Balance

Measured with `lune run tools/sim_matrix [battles] [level] [all]`: random teams on Auto at level 1. `all` adds the upcoming units. Targets for how often a unit's team wins: Rare 40–50%, Epic 45–55%, Legendary 50–60%, Mythic 56–65%, and no two neighbours above about 78%. All units are inside, in both pools. The strongest pair of the future is Limitless Frost before Spiky Gold Warrior, at 78%: check it again before releasing the Warrior.

The stages are tuned against the old starters, the four Rares (`Ladder.CREW` in the tests), so a buff for Gale Ronin or Iron Monk makes every chapter look easier: run `lune run tests/run meta/stages` after touching them. Iron Monk is tuned with his chase, which that team can't set off.

---

## 4. Cross-Plan Interfaces

- **Consumes from `combat-system.md`:** Multiplier bands, cooldown norms, status rules, Super Armor constraints.
- **Consumes from `character-design-batching.md`:** Art template archetypes so kit moves match feasible sprite poses & VFX modules.
- **Outputs to `summon-and-acquisition.md`:** Complete pool list by rarity + featured banner lineup + Direct-Shelf unit catalog.
- **Outputs to `quests-and-onboarding.md`:** The 4 free starter units and their guaranteed combo chain.

---

## 5. Open Questions

- [x] ~~How should **Copy Eye Sensei** copy a combo state that hasn't happened yet?~~ He doesn't: he can chase any launch instead.
- [ ] Should Rare units be promoted to high usability in mid-game via Awakening (so free pulls never feel like "empty results" under Roblox's paid-random-item no-empty-result rule)?
- [ ] Exact roster count for Phase 2 Public Test (12 units?) vs. Phase 3 Full Launch (18–20 units?).

---

## 6. Planning Definition of Done

- [ ] Every launch unit has a complete 5-part kit card + Awakening upgrade + IP-clean name/skill names.
- [x] Element, Role, Rarity, and Chase-Link matrices show zero gaps or dead-end states.
- [x] The starter team lands a full combo on the first turn of the first fight every time (tested).
- [ ] Every unit's moves map 1-to-1 to reusable animation/VFX templates in `02-visuals-and-audio/`.
