# Guilds

> **Status:** Built on 2027-01-02, both steps. Tested with a fake Roblox, not in Studio or with real servers. Every number is a starting point. How it was built: [build log](../build-log/guilds.md).
> **Parent:** [OVERVIEW.md](./OVERVIEW.md) · **Builds on:** [raids, Arena](./modes-and-social.md), [quests](./quests-and-onboarding.md), [currencies](../04-economy-and-liveops/currency-and-sinks.md)

Up to 20 players fill a weekly chest together by playing as they already do. On top of that there is a weekly boss with one HP bar for the whole guild.

Flags: `GUILDS` and `GUILD_BOSS`, both on for everybody. The boss can be switched off alone.

## 1. The guild

- **Opens** after Stage 2-10.
- **Joining** is free. **Creating** costs 5,000 Gold.
- **A guild has** a name, a ready-made emblem, which also decides the color of its tag, and a setting: open, or ask to join. The name can't be changed.
- **Roles:** one leader and up to 3 officers. Both accept and remove members; only the leader names officers and changes the guild.
- **A leader who is away 14 days** is replaced by the most active officer, or the most active member if there is no officer.
- **After leaving,** a player waits 24 hours before joining another guild.
- **No guild chat.** Only the name is free text.

## 2. Points

Each player earns up to 100 a day. Everything here already has a daily limit, so grinding wins gains nothing.

| Activity | Points | A day |
|---|---:|---:|
| Daily quest claimed | 10 each | 30 |
| Daily track finished | 10 | 10 |
| Raid that pays | 10 each | 30 |
| Arena ticket used | 6 each | 30 |

A new player can earn 40 a day before Arena and Raids open. Points stay with the guild they were earned in.

## 3. The weekly chest

The week starts Monday 00:00 UTC, like every other week in the game. Each tier can be claimed as soon as the guild reaches it.

| Guild points | Each member gets | Who gets there |
|---:|---|---|
| 500 | 1,000 Gold | 2 regular players |
| 1,500 | 1,500 Gold, 20 Ore | 5 |
| 3,000 | 2,000 Gold, 30 Ore | 10 |
| 5,000 | 2,500 Gold, 50 Ore, 10 Shards | 17 |
| 7,500 | 3,000 Gold, 20 Shards, 50 Gems | A full, very active guild |

"Regular" means 60 points a day on 5 days a week.

- **To claim,** a player needs 100 points of their own in this guild this week.
- **Once per tier and week** for each player, whatever guild they are in.
- **Last week's chest** can still be claimed until the next Monday.
- **Leaving or being removed** pays out everything already reached and not yet claimed. Nobody can be removed to lose a reward. Someone who was offline gets it when they next play, as long as that week can still be claimed.

## 4. Showing it off

- **Tag and emblem** next to the name in the plaza and on the player card.
- **Guild level** from all points ever earned: level 2 at 5,000, 3 at 20,000, 4 at 60,000, 5 at 150,000. Levels open emblems and, at 5, a frame. **Never stats.**
- **Board:** the top 50 guilds of the week by points. Bragging rights only.
- **Screen:** three tabs. This week (chest on the left, boss on the right), members with their points and damage, and the top 50.

## 5. The guild boss

One boss a week, and one HP bar that every member hits. Members don't have to be online together or on the same server.

### How it plays
- **Boss:** the three raid bosses take turns, picked by the week's number. They keep their moves, art and weaknesses.
- **One attack a day** for each member, with any team. Attacks don't add up. The same team may attack again tomorrow.
- **An attack** is one battle of 8 rounds, by hand or on Auto. It doesn't have to be won: the damage counts.
- **Five levels.** When the bar is empty the boss gets up with a bigger one. Damage left over goes into the next bar. After level 5 damage goes on counting for the guild's record.
- **One strength for everybody:** the boss fights with the stats of a Hard raid at every level, so damage can be compared. Only the bar grows.
- **Everyone fights the same full-HP boss,** with 400,000 HP of its own, far more than one attack can take. The guild's bar is separate. So nobody's attack is wasted because a friend finished first.

### How much HP

Average damage of one attack by a player's best team, on Auto against the three bosses on Hard:

| Player | Team power | Damage |
|---|---:|---:|
| Week two | 2,200 | 10,500 to 14,400 |
| Month one | 3,200 | 21,500 to 24,300 |
| Month three | 4,000 | 26,400 to 31,500 |
| Chapter nine | 8,600 | 69,000 to 75,700 |

From `lune run tools/raid_check 8 guild`, with the boss's own 400,000 HP: a small sample of about 670 battles. The range is from the hardest boss to the easiest. No attack came near 400,000.

| Level | HP of the bar | Damage in all | Month-one players who get there |
|---:|---:|---:|---|
| 1 | 200,000 | 200,000 | 2, attacking 5 days a week |
| 2 | 350,000 | 550,000 | 5 |
| 3 | 550,000 | 1,100,000 | 10 |
| 4 | 800,000 | 1,900,000 | 17 |
| 5 | 1,200,000 | 3,100,000 | 20, attacking every day |

So chest and boss ask for about the same guild. Stronger players get further with fewer: nine from chapter nine beat level 5.

### What it pays

| For | Reward |
|---|---|
| Each attack | 200 Gold, 8 Ore |
| Level 1 | 500 Gold |
| Level 2 | 500 Gold, 20 Ore |
| Level 3 | 750 Gold, 10 Shards |
| Level 4 | 1,000 Gold, 30 Ore, 10 Shards |
| Level 5 | 1,250 Gold, 20 Shards, and a title the first time |

- **Levels pay everyone the same,** however much damage they did. It takes 2 attacks that week. The rules for claiming, last week and leaving are those of the chest.
- **No Gems, no unique items, no pets:** those stay with raids.
- **No chest points,** so the boss never becomes a second duty for the chest.
- **Nothing is sold:** no extra attacks, no damage boosts.

### Rules for the edges
- The attack is used when the battle starts. After a crash the same battle starts again with the same dice, once. Leaving on purpose ends it with no damage.
- Damage comes only from the server's replay, as in raids.
- A battle counts for the week it started in, even if it ends after Monday 00:00.
- Long chains and chases count for quests as in raids. An attack isn't a battle won or a raid won.

### On the screen
Boss, level and bar; ATTACK or "Next attack in 5h"; the tip against this boss; members with their damage this week and who has attacked today. After an attack: the damage, and the bar going down by it.

## 6. What it does to the economy

For one player and week, next to what a free player earns in an average week of the first month (85,000 Gold, 1,700 Ore, 750 Shards):

| | Chest | Boss | Together | Of a normal week |
|---|---:|---:|---:|---:|
| **Regular guild of 10** (tier 3, level 3, 5 attacks) | | | | |
| Gold | 4,500 | 2,750 | 7,250 | 9% |
| Ore | 50 | 60 | 110 | 6% |
| Shards | 0 | 10 | 10 | 1% |
| **The most possible** (7 attacks) | | | | |
| Gold | 10,000 | 5,400 | 15,400 | 18% |
| Ore | 100 | 106 | 206 | 12% |
| Shards | 30 | 40 | 70 | 9% |
| Gems | 50 | 0 | 50 | about 3% of 1,650 |

`tools/economy_sim` doesn't count guilds yet. If 18% Gold is too much, cut the Gold of the boss levels first.

## 7. Left out on purpose

Guild wars, a guild shop or currency, donations, chat, and anything that adds stats.

## 8. To decide

- [ ] Is a cap of 20 right? Smaller guilds fill sooner, bigger ones survive players who quit.
- [ ] Should guilds be on for the first playtest? With few players most guilds are empty. To hide them, switch off `GUILDS`.
