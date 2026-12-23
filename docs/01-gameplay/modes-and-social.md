# Sub-Plan: Game Modes & Social Loop

> **Status:** Skeleton v0.1 · **Planning Wave:** Wave 2A  
> **Parent:** [01-gameplay/OVERVIEW.md](./OVERVIEW.md)  
> **Depends On:** [combat-system.md](./combat-system.md), [progression-gear-pets.md](./progression-gear-pets.md)  
> **Feeds Into:** [environments-and-hub.md](../02-visuals-and-audio/environments-and-hub.md), [social-commerce-and-live-offers.md](../03-menus-and-shop/social-commerce-and-live-offers.md), [retention-and-events.md](../04-economy-and-liveops/retention-and-events.md)

---

## 1. Purpose & Scope

**Owns:** The gameplay rules, pacing, rewards structure, and social loops of every playable mode: **Story Chapters**, **Infinite Waves**, **Social Hub**, **Async PvP Arena** (Update 1 / Phase 3), **Co-op Raids**, and the post-MVP hook for **Real-Time Draft PvP** (Update 2+).  
**Does NOT own:** Hub 2D visual layout ([environments-and-hub.md](../02-visuals-and-audio/environments-and-hub.md)) or Matchmaking infrastructure internals ([persistence-and-commerce-infra.md](../05-technical-architecture/persistence-and-commerce-infra.md)).

---

## 2. Locked Foundations

- **Solo-start guarantee (`PLAYBOOK.md`):** Story and Infinite Waves require **1 player** and start instantaneously.
- **Social Visibility is mandatory (`PRD.md` P5):** Games without visible collections earn weakly. The **Social Hub** is where players show off summoned units/skins/pets, VIP tags, high-combo titles, summon Mythics publicly, gift friends, and trigger whole-server boosts.
- **Async PvP Arena (`GAME_DESIGN.md` §6.7):** Defender opens (tempo advantage vs. attacker's counter-pick info advantage); defense run by AI; daily attack tickets; Elo matchmaking; monthly seasons with rank rewards & soft reset.
- **Fair Competition Line (`POLICY_AND_ETHICS.md` line 5):** Paid combat boosts (like 2x drops/XP) NEVER grant extra stats or damage inside PvP.
- **Phased Delivery:**
  - *Phase 1–2 (MVP):* Story (10–20 stages across 1–2 chapters) + Infinite Waves + Basic Social Hub.
  - *Phase 3 (Update 1):* Async PvP Arena + Seasons + Expanded Hub Showcases + Pets.
  - *Phase 5 (Update 2+):* Co-op Raids / World Bosses + Auction House + Real-Time Draft PvP.

---

## 3. Structured Gaps to Fill

### 3.1 Story Mode — built
Two worlds of 10 stages, mid-boss at 5 and boss at 10. Each world is one file in `Data/Story/`; `Data/Stages.luau` turns it into stages and adds Hard Mode. A new chapter is one new file and one line there. Enemies are in [roster-and-kits.md](./roster-and-kits.md) §3.6. No energy: play as much as you like.

| Chapter | World | Teaches | Bosses |
|---|---|---|---|
| 1 | **Redwake Harbor**, pirates | Chains, poison, tanks, healers | Cinder, Captain Rosa |
| 2 | **Duskveil Village**, masked ninjas | One trick a stage: everyone hits the front, smoke that dodges, paper copies, Silence, a healer to reach first, counterattacks | Old Cleaver, Lord Umbra. Both chase, so your team can be launched too |

- **Stars:** one for winning, one for losing nobody, one for the goal on the stage (a combo, some chases, or a number of rounds). The best result counts. Chests at 10, 20 and 27 stars.
- **Rewards:** every win pays the same Gold and Training XP; a first win pays extra. The four bosses pay 1,000 Gems in all. Awakening Shards come from bosses, some stages and chests: enough for the first awakening by 1-8.
- **Scenes:** short talks before and after some fights, which can be skipped, switched off and watched again. How to write them: [story-bible.md](./story-bible.md).
- **Hard Mode** (flag `HARD_MODE`): once a chapter is done its stages open again at level 25 to 45, with one modifier each (more HP, more ATK, a Shield or more DEF), their own stars and chests, and one-time rewards. Repeats also pay Forge Ore and Awakening Shards. Saved like any stage, as `h1-01`.

**How hard it is.** Numbers are for the four starters with nothing from Summon, on Auto, at the level a normal player has.

| Stages | Recommended power | Level that wins 3 times in 4 |
|---|---|---|
| 1-1 to 1-5 | 950 to 1,350 | 1 to 5 |
| 1-6 to 1-10 | 1,450 to 1,850 | 7 to 12, with gear and one awakening |
| 2-1 to 2-10 | 1,900 to 2,750 | 13 to 22 |
| Hard 1 | 2,800 to 3,750 | 20 to 30, then better gear |
| Hard 2 | 3,500 to 4,050 | 30, with better gear and the last awakening |

At the recommended power a team wins 86% of the time or more. The best order is worth 8 to 10% of stats for the starters, and about 19% for a team with summoned units. Check with `lune run tools/stage_check [story|hard|waves|events]` and `lune run tools/skill_gap order`.

### 3.2 Infinite Waves — built
Opens after Stage 1-10. A wave is worked out from its number, so there is no last one.
- **Line-ups:** nine in turn, from both crews. Now and then a playable unit joins as a rival. Every 5th wave is a boss wave; two of its six line-ups have a playable unit as the boss.
- **Modifiers:** none for waves 1 to 10, then one for each ten waves, the same four as Hard Mode.
- **Run:** win and go on to the next wave, on Auto Repeat if you like. A loss or leaving on purpose ends the run; a crash doesn't, but a wave that breaks off twice counts as lost. Start again from wave 1 or after any tenth wave you have beaten.
- **Rewards:** 40 Gold and 20 Training XP a wave. A boss wave pays five times that, 20 Forge Ore, 2 Awakening Shards and a piece of gear. First time only: shards, ore and better gear every 10 waves, 50 Gems every 25, and a pet at 20, 40 and 70. Past wave 60 every ten waves pay a quarter more Gold and XP, up to five times as much, and from 110 the gear is Astral.
- **Revive** (shop, flag of its own): goes on from the wave that beat you, up to 3 times a run. It never adds stats.

**How far a team gets** in one go from wave 1, starters on Auto, no duplicates:

| Team | Wave |
|---|---:|
| Level 14 | 10 |
| Level 22 | 23 |
| Level 30 | 41 |
| Level 30, all awakenings, masterwork gear | 55 (best 61) |

A checkpoint and a better team go further. A free player who plays every day is at wave 71 to 76 after a month (`tools/economy_sim`).

### 3.3 Social Hub Loop ("Owned & Seen") — built
The layout is in [environments-and-hub.md](../02-visuals-and-audio/environments-and-hub.md) §3.1. The flag is `HUB`; without it the hub is an empty street with the same buttons.
- **Walk around as your unit** in its skin, with title, VIP crown, aura, trail and pet. Tap the ground, hold and drag, use the arrow keys or WASD, or a gamepad stick.
- **Training dummy:** anyone near it can hit it. The numbers are for show, everyone sees them, and nothing is earned.
- **Emotes:** six pictures (smile, laugh, heart, wow, fire, GG), from the smile button or keys 1 to 6. No text, so nothing to filter.
- **Player card:** tap someone to see their unit, title, best wave and stars. From there: spar, or give a gift if they accept gifts.
- **Podiums and the Best players screen:** best wave and story stars, for this server and for everyone. Never Robux spent. The lists for everyone come from OrderedDataStores through `Services/LeaderboardService` (`submit(player, board, score)`, `top(board)`; boards `waves`, `stars`, `arena`) and are up to two minutes old. The Arena board starts over each season.
- **Server moments:** a Mythic pull sets off fireworks over the Summon Altar, and a server-wide XP party over the town, with a banner that names who paid for it.

### 3.4 Async PvP Arena — built
Flag `ARENA`, off live; opens after Stage 1-10. Numbers are in `Data/Arena.luau`, rules in `Meta/Domains/Arena.luau`; check the balance with `lune run tools/arena_check`.
- **Fight:** you play against another player's saved defence team, which moves first and is run by the AI. The defender hears about it the next time they play.
- **Defence team:** the active team until the player picks another. Saved in short form (unit ids, levels, gear, looks), so balance changes apply to it too. "Try it" fights your own defence for free.
- **Tickets:** 5 a day (UTC), not saved up, not for sale. One is used when a fight starts. After a crash the same fight is offered again once, then it is a loss; leaving on purpose is one too.
- **Rivals:** three at a time, about 90 rating below, even and 90 above, never more than 1.4 times stronger or weaker, never yourself, and not the one you just fought. If your team gets more than 5% stronger after they were found, you get new ones. Training rivals (named as such) fill every gap, so it works with no other players.
- **Rating:** starts at 1,000, never below 900. A win gives 8 to 28, a loss costs 4 to 18. A defence moves it by 4 either way, at most 20 down in a day. A defender never loses items or currency.
- **Fair play:** normal stats, but if one team is more than 10% stronger the other gets HP and ATK until it isn't. The attacker's units start with a Shield of 30% of their HP to make up for moving second. Pets come along on both sides: with random level 10 pets on both, attackers win 55%; a pet on one side only is worth about 6 points.
- **Anti-stall:** Sudden Death as in every battle; if nobody wins, the defence held.
- **Tiers:** Sprout, Brawler 1,100, Rival 1,250, Ace 1,400, Master 1,600, Champion 1,850, Skybreaker 2,150.
- **Seasons:** 4 weeks, one after the other, worked out from the clock. A new one keeps half of the rating above 1,000. The best tier reached pays once, to the inbox, whenever the player returns: 50 to 350 Gems, 1,000 to 5,000 Gold, up to 50 Awakening Shards, and every title and frame up to that tier. It takes at least one fight.
- **Rewards on the way:** a win pays 100 Gold and 50 Training XP, a loss 40 and 20. Five wins in a week pay 50 Gems and 20 Forge Ore. At the very top that is 550 Gems in 4 weeks, about 10% of what a free player earns.
- **History:** the last 10 fights in both directions, each can be watched again (unless its units changed since) and a lost defence can be answered once.
- **Friendly fights:** `Arena.spar` against someone in the same server: no ticket, no rating, no reward.
- **Telemetry:** `arena_start`, `arena_result` (tier, won, bot or player, rounds, rating change) and `arena_season`. Watch the attacker's win rate: 52 to 60% is the goal.

### 3.5 Co-op Raids — built
Flag `RAIDS`, off live; opens after Stage 2-10. Numbers are in `Data/Raids.luau`, rules in `Meta/Domains/Raid.luau`, the party and the shared boss in `server/Lib/RaidRoom.luau`; check the balance with `lune run tools/raid_check`.
- **Fight:** up to 4 players on the same server, or one alone. Everyone plays their own battle against the same boss, 8 rounds long, and all the damage comes off one HP bar. The battle doesn't have to be won. The server replays it and counts what the replay says.
- **Send another team:** battles can start for 5 minutes; those still running get 2½ minutes more. Each unit fights once per raid, so a big collection helps.
- **Party:** open a raid or join one, get ready, the host starts. The boss's HP grows with the party, a little less for each player (×1, 1.9, 2.75, 3.55); its Attack and Defense don't. During the raid everyone sees the HP bar, faces, damage and long chains, and can send cheers (the hub's six pictures, no text).
- **Boss of the week,** worked out from the clock:

| Boss | What it does | What beats it |
|---|---|---|
| King Basalt (Fire) | Grows a shell every other turn | A chain of 3 or more chases breaks it |
| Lady Wildroot (Wind) | Heals every time she acts | Burn or Poison stops the healing |
| Lord Redmoon (Dark) | Attack doubles from round 5 | Early damage, or a sturdy team |

- **Rewards:** 3 raids a day pay (UTC, not saved up); after that you can still help. Nothing about raids is sold.

| | Normal | Hard | Extreme | Ultra |
|---|---:|---:|---:|---:|
| Team power | 2,200 | 3,200 | 4,000 | 8,000 |
| Taking part: Gold / Forge Ore / Awakening Shards | 200 / 12 / 2 | 300 / 16 / 3 | 400 / 24 / 4 | 550 / 36 / 5 |
| Boss down, on top | 150 / 8 / 1 | 200 / 14 / 2 | 300 / 16 / 3 | 400 / 24 / 4 |
| First win of the week | 20 Gems | 30 Gems | 50 Gems | 60 Ore, 20 Shards |
| Also | | Title "Giant Toppler" | Molten Crown frame; the first win of the day pays the boss's Masterwork gear | The same gear as Astral |

- **Shares:** the reward for taking part is paid in full from 80% of an equal part of the damage, 85% of it from 40%, and 70% for anyone who fought. The reward for the boss is the same for everyone.
- **Nothing is lost:** a battle cut off by a crash goes on from its first turn. Someone who left is paid by a message in their save. A raid uses up a daily reward only when it pays, so if the server closes in the middle, it never happened and pays nothing. Paying is one action keyed by the raid's id.
- **Balance:** share of a four-player boss that four month-one players (level 25 to 30, no duplicates) deal on Auto with two teams each: Normal 232 to 269%, Hard 139 to 164%, Extreme 62 to 85%. Month-three players reach 127 to 151% on Extreme. On Ultra four chapter-nine players with three teams reach about 100%.
- **Telemetry:** `raid_start` (boss, difficulty, party) and `raid_result` (difficulty, won, party).

### 3.6 Combo Trials — built
Flag `COMBO_TRIALS`, on live; opens after Stage 1-5. Puzzle fights that teach chains: a fixed team against fixed enemies and one goal ("Land a 16-hit chain", "Win without a single chase"). The heroes are lent, so players try units they don't have. The 40 trials are in `Data/Trials.luau`, the battle and its judge in `Content/TrialFight.luau`, the rules in `Meta/Domains/Trials.luau`.
- **What the player picks:** the order (the team then fights by itself), the moves, or both. Tapping two units swaps them, on the trial's page and right on the result of a miss.
- **No luck:** everyone is level 10, nobody crits unless a move promises it, and effects with a chance happen only when something makes them sure. The same play always gives the same result.
- **Sets:** all eight trials of an open set can be played in any order, so nobody gets stuck.

| Set | Opens after | Random play that solves one | Each trial pays | Whole set, on top |
|---|---|---:|---|---|
| 1 First Links | 1-5 | 11–50% | 200 Gold, 100 XP | 30 Gems |
| 2 Mind the Order | 1-10 | 13–46% | 300 Gold, 150 XP | 45 Gems, title Line Leader |
| 3 Pick Your Moment | 2-5 | 8–38% | 400 Gold, 15 Ore | 60 Gems, trail Chalk Dust |
| 4 Tricky Company | 2-10 | 4–26% | 500 Gold, 5 Shards | 75 Gems, frame Blackboard |
| 5 Master Links | 3-5 | 2–8% | 600 Gold, 8 Shards, 20 Ore | 90 Gems, title Puzzle Master |

- **Pays once** per trial, 300 Gems in all. Trials count for nothing else (no wins, chases or combo records), because the heroes are lent and a trial can be repeated in seconds. Quests can use `TRIALS_SOLVED` and `TRIAL_WINS`.
- **Fair:** the server makes the ticket, replays the moves and judges with the same code. When only the order is the player's, the moves must be Auto's. The order travels in the stage id: `trial-t2-05-3124`.
- **Short:** a battle ends as soon as it is decided. After a miss RETRY is there at once, with two free hints.
- **After a balance change:** `lune run tools/trial_check` shows what every trial is like and which broke, `lune run tools/trial_check solve` looks for new solutions and saves them in `tests/lib/TrialSolutions.luau`. The tests replay those and make sure that Auto in the starting order fails from set 2 on.
- **Telemetry:** `trial_start` (trial) and `trial_result` (trial, solved, first). A trial with many starts and few solves needs a better hint.

### 3.7 Post-MVP Modes *(High-Level Hooks Only)*
- [ ] **Real-Time Draft PvP (Update 2+):** Pick/ban draft, 15s turn timer, coin flip for draft vs. opener, identical `BattleSim` rules.

---

## 4. Cross-Plan Interfaces

- **Outputs to `environments-and-hub.md`:** Exact list of physical Hub stations, Training Dummy pad, Podiums, and Battle Arena themes needed.
- **Outputs to `currency-and-sinks.md`:** Reward drop rates for Story first-clears, Story repeats, Infinite Waves, and Arena seasons.
- **Outputs to `social-commerce-and-live-offers.md`:** Where VIP tags, skins, gifts, and server boosts appear visibly to other players.
- **Outputs to `persistence-and-commerce-infra.md`:** Async PvP Defense snapshot storage + MemoryStore leaderboard hooks.

---

## 5. Open Questions

- [x] The **Hub Training Dummy** is in: you hit it with your showcase unit. Testing the chain of a whole team stays in the team screen.
- [x] No stamina or energy anywhere in Story and Waves.
- [x] Defences can be watched again from the Arena's history, so players can improve their defence team.

---

## 6. Planning Definition of Done

- [x] Story chapters, Hard Mode and Infinite Waves (3.1, 3.2).
- [x] Social Hub feature list (3.3).
- [x] Async PvP Elo, ticket, reward, and fair-play rules (3.4).
- [x] Co-op raids (3.5).
- [ ] Confirmed zero pay-to-win advantages in competitive leaderboards/PvP.
