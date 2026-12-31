# Power Systems: What We Have, What's Missing, What to Build

> **Date:** 2026-12-25 · **Status:** Unique items (§5) for chapters 1 to 3 and the raids are built. The rest is a proposal.
> **Changed the same day:** Awakening Paths, signature weapons and the Forge are out (Sami's call). Unique items took their place.
> **Covers:** currency, levels, awakening, duplicates and items, as one loop.
> **Today's rules:** [progression-gear-pets.md](./progression-gear-pets.md), [currency-and-sinks.md](../04-economy-and-liveops/currency-and-sinks.md)

## 1. In short

The systems exist and the pacing is tuned. They feel half-baked because **they mostly make numbers bigger**. Gear has no personality, new heroes arrive too weak to use, and most late summons give nothing worth having.

Three steps, in this order:

| Step | What the player gets | Size |
|---|---|---|
| 1. **Training Camp** and small fixes | A new hero is playable the day you summon it. Upgraded gear is never wasted. | Small |
| 2. **Unique items** | Named items with one special effect each, dropped by story and raid bosses | Built for chapters 1 to 3 and raids |
| 3. **Supply Runs** and a better point shop | Choose what to farm, and late summons still matter | Medium |

No new currency, no random stats, no energy, no third gear slot. Awakening stays as it is.

## 2. What we had before unique items

Quality names here are the old ones: Refined is now Rare, Masterwork Epic, Astral Legendary.

Growth of one hero, Yellow Flash, in the game's own power number:

| System | Power, from nothing to maximum | Is there a choice? |
|---|---|---|
| Level 1 to 80 | ×7.07 | No |
| Two Astral items at +10 | ×1.46 | Barely: HP or DEF charm, and sets worth about 3% |
| Awakening, 5 stars | ×1.13, plus 10 to 20% on moves | No |
| Grade 5, from duplicates | ×1.13 | No |
| Pet | About 3 to 9 points of win rate | Yes, one of 24 |

What works and should stay: nothing is random, upgrades never fail, the level cap follows the story, and a free player finishes chapter 10 around day 40.

## 3. What's wrong

Measured with `economy_sim 4 12 60 FREE`: four simulated free players, 12 battles a day. Four players is a small sample, so read these as rough sizes.

1. **A new hero is a bill, not a present.** Summons give level 1. On day 30 the team is level 39, and catching up costs about 49,000 Gold, or 4 to 5 days of all income. On day 60 it is about 120,000 Gold, or 10 days. In a game about trying teams, trying a team is the most expensive thing to do.
2. **Late summons are empty.** Between day 30 and 60 a player makes 80 summons and gets 1 new hero and 9 grades. The other 70 or so turn into Gold or spare copies. An extra Rare pays 150 Gold, about 1% of a day.
3. **Every Yellow Flash is the same.** Awakening adds percentages in a fixed order. Gear doesn't help: items are only stats, and a set is worth about 3%.
4. **Upgraded gear is stuck.** `Gear.salvage` refuses anything above +0, so when Astral replaces a Masterwork team at +10, up to 3,200 Ore is lost. The error text says "Confirm that you want to salvage it", but there is no way to confirm. Players learn not to upgrade early.
5. **Gold decides everything.** Gold is close to zero on every day measured, while Shards and Ore pile up (677 and 2,586 left on day 60). Once the team has Astral +10, around day 48, Ore has no use.
6. **"GET MORE" is a dead end.** It lists ways to earn a material as text, without a button that goes there. For Shards it doesn't mention Hard Mode, which pays them on every win.

## 4. Step 1: Training Camp and fixes

### Training Camp
- **Camp level** = the lowest level among your four highest-trained heroes.
- A hero with a **seat** in the camp fights at camp level for free. Its own level is kept.
- Seats: 2 after the chapter 2 boss, then 1 more per chapter boss, so 10 at the end.
- Seats can be swapped at any time, for free.
- Camp level counts for awakening's level 40 and 50 requirements.
- Grade, stars and gear stay each hero's own. A camp hero is playable, not equal.

**Why it's safe:** the camp is never above your fourth-best hero, so the main team gets no stronger. Gold still has a use, because levelling the main four raises everybody.

**For the code:** level is read straight from the roster in many places. Add one function, `Upgrades.level(p, unitId)`, and use it in `Snapshot`, `ArenaTeam.pack`, awakening checks and the screens. Only the list of seated heroes is saved.

### Gear
- **Built (2026-12-30): salvaging an upgraded item gives back all its Ore**, after a confirmation. The Gold is spent. This makes upgrading on day 2 the right move.

### Getting materials
- **Built:** every line in the GET MORE window that is one place has a **GO** button to it, the best source comes first (Hard Mode for Shards, the furthest story stage for Training XP), and what isn't open yet is left out.

## 5. Step 2: Unique items (built)

**The idea from Anime Pixel Legends:** an item has a name, a home and one effect people talk about, and you know which boss to beat for it. **What we leave out:** effects that win the fight alone, such as not being able to die for 3 seconds. The heroes are the build; an item gives one of them a twist.

### The rules
1. **A hero wears two items, a weapon and a charm.**
2. **An item is two fixed stats and one effect in one sentence.** Nothing on it is random except its quality.
3. **Quality raises only the stats.** Rare, Epic, Legendary and Mythic have the same effect. Mythic exists only on unique items and has 25 to 30% more stats than Legendary.
4. **One of each works per team.** A second one still gives its stats.
5. **Plain gear** (Common to Legendary) has stats only.
6. **Gear sets are gone.** Pieces in old saves become plain gear of the same quality.
7. An effect never launches, never makes anybody unkillable and never takes an enemy's turn for sure.

### The items
Win points: how much more often a team wins an even fight when one hero has the effect. 1% more HP and ATK for the team is worth +2.1, 3% is +6.3 (`lune run tools/item_matrix`, 3,000 battles each).

| Item | From | Effect | Win points |
|---|---|---|---:|
| Life Ring (charm) | 1-5 | Below half HP for the first time: a Shield, 15% of HP | +2.2 |
| Rusty Hook (weapon) | 1-10 | The first enemy it hits gets Defense Down for 1 turn | +3.2 |
| Smoke Pellet (charm) | 2-5 | Starts with Dodge: the first enemy move misses | +2.9 |
| Shadow Kunai (weapon) | 2-10 | Chases also Poison | +4.0 |
| Last Bell (charm) | 3-5 | A teammate falls: Attack Up and a Shield, 10% of HP | +3.2 |
| Bell Blade (weapon) | 3-10 | 20% harder against targets below half HP | +2.3 |
| Snail Shell (charm) | Limitless Frost raid | Starts with a Shield, 10% of HP | +0.9 |
| Bottomless Tea Cup (charm) | Black Wolf raid | Heals are 20% bigger | +2.4 |
| Early Beak (weapon) | Light Hawk raid | 10% harder in the first 2 rounds | +2.4 |

### How they drop
The odds are in `Data/Drops.luau`, and the stage page shows them.

| | Drops | Rare | Epic | Legendary | Mythic |
|---|---|---:|---:|---:|---:|
| Story boss, first win | Always, a fixed quality | | | | |
| Story boss, again | 15%, and at the latest on the 12th win | 70% | 24% | 5.5% | 0.5% |
| Hard Mode boss, first win | Always | | 100% | | |
| Hard Mode boss, again | 15%, and at the latest on the 12th win | 40% | 42% | 16% | 2% |
| Hard raid | First win of the day | | 80% | 18% | 2% |
| Extreme raid | First win of the day | | 40% | 52% | 8% |

- Only the first 50 repeat wins a day can drop one: later ones pay half or nothing.
- Waves 70 to 200 give one at every tenth wave, once: Epic below 110, Legendary from there.
- Nothing sold for Robux changes the odds. The 2x Drops pass leaves unique items alone.

### Ideas for chapters 4 to 10 (not built)

| Chapter | Charm | Weapon |
|---|---|---|
| 4 Midnight Railway | **Conductor's Lamp:** every 3rd round, heal the weakest teammate 10% | **Ticket Punch:** defeating an enemy takes 1 turn off your Skill |
| 5 Cursebound Academy | **Hall Pass:** blocks the first debuff of the battle | **Cursed Ruler:** more damage for each debuff on the target |
| 6 The Last Rampart | **Loose Brick:** take some of the damage aimed at the weakest teammate | **Wall Breaker:** more damage to Shielded enemies |
| 7 Capeline City | **Hero Cape:** each of your chases heals you | **Sidekick Glove:** you may chase twice a round; the second does half damage |
| 8 Cloudpeak Tournament | **Second Wind:** once, below 30% HP, lose all debuffs and get Regen | **Heavy Weights:** more damage each round |
| 9 Eclipse Keep | **Black Sun:** your Ult is ready 1 turn sooner at the start | **Eclipse Fang:** heal some of the damage you do |
| 10 The Blank Page | **Blank Page:** copies the effect of another charm in your team | **The Eraser:** your basic attack removes 1 buff |

## 6. Step 3: Supply Runs and the point shop

### Supply Runs
- Two runs a day. Pick one of four each time: **Gold, Training XP, Ore or Shards**.
- Each run has a rule that rewards the bench, such as "only chases do full damage" or "Fire heroes hit 30% harder". The Training Camp makes those heroes usable.
- Ten difficulty steps, one per chapter. They reuse existing enemies, arenas and battlefield rules.
- **Pay is moved, not added:** take about 20% off Gold and XP from repeat wins, and put it here. Total income stays the same; the player decides its shape.

### Point shop
**Built (2026-12-31)** with copies and supplies instead of the list below: see [summon](../03-menus-and-shop/summon-and-acquisition.md) §3.3.

Points already come from every normal summon. Today they only buy missing heroes, so they lose their use as the roster fills.

- A duplicate past grade 5 also gives extra points: 1 for a Rare, 2 for an Epic.
- New things to buy: **+1 grade for a hero you pick** (Rare 10, Epic 30, Legendary 60, Mythic 120 points), a skin or a pet from a fixed monthly shelf.
- No Shards here: awakening must never come from summons (PRD D-05).

## 7. What each material is for, afterwards

| Material | Comes mostly from | Spent on | The choice |
|---|---|---|---|
| Gold | Story, quests, Supply Runs | Levels, item upgrades | Raise the team, or its items |
| Training XP | Story, quests, Supply Runs | The main four's levels | Which four lead the camp |
| Shards | Hard Mode, quests, Supply Runs | Stars | Who awakens first |
| Ore | Hard Mode, waves, extra items, Supply Runs | Item upgrades | Which items to take to +10 |
| Gems | Quests, check-in, story | Summons | Now, or save for a banner |
| Points | Summons | Missing heroes, chosen grades | Wider or deeper |

## 8. Not proposed, on purpose

- **Awakening Paths and signature weapons:** turned down on 2026-12-25.
- **Random stats, or upgrades that fail:** ruled out by PRD D-07, and Ore is in Robux bundles, so randomness would make it a paid random item.
- **Runes with six slots, or a skill tree:** too much to manage on a phone.
- **Energy:** the first 50 repeat wins a day already limit farming without locking anyone out.
- **An account level:** story progress already does that job.
- **Raising the level cap:** simulated players are at level 53 on day 60, far from 80.

## 9. Before building

**Decisions for Sami and Bishesh**
1. **Grades for points.** PRD D-05 only covers duplicates, so it would need one more line.
2. **Item icons.** The nine items have simple pixel icons from `tools/ui/draw_menu_icons.py`. Who draws the final ones?
3. **Roblox's rules on random items.** Item drops are earned by playing. Check the current policy text before launch.

**Checks for each step**
- Step 1: `economy_sim`. Chapter days should barely move, since the main team doesn't change. If chapters fall faster, there are too many seats.
- Step 2, for each new item: `lune run tools/item_matrix 3000 30 <item>`, at most about +4 points.
- Step 3: `economy_sim`. Day 30 totals stay within 5% of today's.
- Prices and percentages on this page are starting points and have not been simulated.
- Pets and the Arena are switched off for live players today (`Meta/Flags.luau`).
