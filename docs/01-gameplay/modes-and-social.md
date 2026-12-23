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
Ten worlds of 10 stages, mid-boss at 5 and boss at 10. Each world is one file in `Data/Story/`; `Data/Stages.luau` turns it into stages and adds Hard Mode. A new chapter is one new file and one line there. Enemies are in [roster-and-kits.md](./roster-and-kits.md) §3.6. No energy: play as much as you like.

| Chapter | World | Teaches | Bosses |
|---|---|---|---|
| 1 | **Redwake Harbor**, pirates | Chains, poison, tanks, healers | Cinder, Captain Rosa |
| 2 | **Duskveil Village**, masked ninjas | One trick a stage: everyone hits the front, smoke that dodges, paper copies, Silence, a healer to reach first, counterattacks | Old Cleaver, Lord Umbra. Both chase, so your team can be launched too |

- **Stars:** one for winning, one for losing nobody, one for the goal on the stage (a combo, some chases, or a number of rounds). The best result counts. Chests at 10, 20 and 27 stars.
- **Rewards:** every win pays the same Gold and Training XP; a first win pays extra. The four bosses pay 1,000 Gems in all. Awakening Shards come from bosses, some stages and chests: enough for the first awakening by 1-8.
- **Scenes:** short talks before and after some fights, which can be skipped, switched off and watched again. How to write them: [story-bible.md](./story-bible.md).
- **Hard Mode** (flag `HARD_MODE`): once a chapter is done (chapter 1: once Stage 2-4 is won, so it doesn't open on top of everything else) its stages open again at level 25 to 45, with one modifier each (more HP, more ATK, a Shield or more DEF), their own stars and chests, and one-time rewards. Repeats also pay Forge Ore and Awakening Shards. Saved like any stage, as `h1-01`.

**How hard it is.** The targets, on Auto at exactly the recommended power, for the twelve teams of `tests/lib/Panel.luau` (starters, no healer, all damage, all Mythics, a cheap team, a badly ordered one and so on):

| | Median team wins | Weakest team wins | Third star, median team |
|---|---:|---:|---:|
| Normal | 85% or more | 55% or more | 35 to 95% |
| Hard | 75% or more | 45% or more | 35 to 95% |

Chapter 1's stars may be easier. What `lune run tools/team_check [story|hard] 100` measures now:

| Chapter | Power | Starters' level | Hardest stage, weakest team | All teams | Hard: power | Starters' level | Hardest stage, weakest team | All teams |
|---|---|---|---:|---:|---|---|---:|---:|
| 1 | 950–1,850 | 1–12 | 67% (1-10) | 98% | 2,800–3,750 | 17–27 | 59% (1-5) | 95% |
| 2 | 1,900–2,750 | 9–17 | 61% (2-7) | 97% | 3,500–4,050 | 26–30 | 49% (2-7) | 94% |
| 3 | 2,900–4,100 | 19–30 | 58% (3-1) | 96% | 4,500–5,200 | 30–34 | 46% (3-1) | 94% |
| 4 | 4,250–4,950 | 30 | 61% (4-10) | 96% | 5,300–5,900 | 33–35 | 58% (4-5) | 95% |
| 5 | 5,050–5,650 | 30–37 | 60% (5-8) | 95% | 6,000–6,600 | 37–46 | 61% (5-2) | 96% |
| 6 | 5,750–6,250 | 36–45 | 58% (6-8) | 97% | 6,700–7,400 | 44–54 | 49% (6-8) | 96% |
| 7 | 6,400–7,100 | 42–47 | 68% (7-8) | 97% | 7,500–8,300 | 49–55 | 45% (7-7) | 95% |
| 8 | 7,150–7,750 | 45–54 | 58% (8-7) | 96% | 8,500–9,500 | 58–65 | 49% (8-8) | 93% |
| 9 | 7,950–9,150 | 48–56 | 55% (9-7) | 96% | 9,700–10,600 | 59–65 | 53% (9-8) | 94% |
| 10 | 9,300–10,400 | 60–55 | 56% (10-7) | 97% | 10,800–11,800 | 65–67 | 50% (10-9) | 96% |

- **Starters' level** is where the four starters with ordinary gear win the first and the last stage 3 times in 4, that is with 77 to 93% of the power asked. Gear and awakenings go on growing at level 30.
- The starters must also win at least 70% at the power asked and at most 50% at 75% of it (`tests/meta/stages`).
- Playing by hand is worth more than Auto, most of all to a weak team: at 80% of the power, `lune run tools/skill_gap stage 30 0.8 s8-10` went from 0 to 97% for the starters.
- The best order is worth 8 to 10% of stats for the starters, and about 19% for a team with summoned units (`lune run tools/skill_gap order`).
- How to change a stage: [build-log/balance.md](../build-log/balance.md).

### 3.2 Infinite Waves — built
Opens after Stage 1-10. A wave is worked out from its number, so there is no last one.
- **Line-ups, waves 1 to 60:** nine in turn, from the first two crews. Now and then a playable unit joins as a rival. Every 5th wave is a boss wave; two of its six line-ups have a playable unit as the boss.
- **Modifiers:** none for waves 1 to 10, then one for each ten waves, the same four as Hard Mode.
- **Deep waves, from 61:** every ten waves are in one world of the story, with its arena, light, song and crew: chapter 3 first, up to 10, then 1 and 2. After a hundred waves the tour starts again, stronger. The line-ups aren't written down: `Data/WaveCrews.luau` mixes whatever `Data/Worlds` holds, always the same way. Everybody leads one wave; the others are picked so that nobody shares an element, a job (tank, healer, one who revives, one who hides, a giant) or a status. In the ninth wave somebody from the next world is early. The fifth has the chapter's mid-boss, the tenth its boss.
- **Deep modifiers:** ten, one per ten waves: Glassy, Bulky, Wide Awake, Lucky, the four old ones, Sparkly, Grumpy. Every second ten also has a battlefield rule: Wet Paint, Second Wind, Long Echo, Low Ceiling, Snack Break.
- **Evened out:** `tools/wave_tune` measures how strong each of the hundred line-ups may be and writes `Data/WaveTrim.luau`. A team of a wave's own power wins 80% on average (40 battles each, 52 to 100%). Run it again after a crew's numbers change.
- **Run:** win and go on to the next wave, on Auto Repeat if you like. A loss or leaving on purpose ends the run; a crash doesn't, but a wave that breaks off twice counts as lost. Start again from wave 1 or after any tenth wave you have beaten.
- **Rewards:** 40 Gold and 20 Training XP a wave. A boss wave pays five times that, 20 Forge Ore, 2 Awakening Shards and a piece of gear. First time only: shards, ore and better gear every 10 waves, 50 Gems every 25, and a pet at 20, 40, 70, 80, 90, 100, 110, 130, 150, 170 and 200. From 70 the gear of every tenth wave is a piece of a set, weapon and charm in turn, so all seven sets are whole by 200. Waves 100 and 200 have a title. Past wave 60 every ten waves pay a quarter more Gold and XP, up to five times as much, and from 110 the gear is Astral.
- **Revive** (shop, flag of its own): goes on from the wave that beat you, up to 3 times a run. It never adds stats.

**How far a team gets** in one go from wave 1, starters on Auto, no duplicates:

| Team | Wave |
|---|---:|
| Level 14 | 10 |
| Level 22 | 23 |
| Level 30 | 41 |
| Level 30, all awakenings, masterwork gear | 55 (best 61) |

A checkpoint and a better team go further. A free player who plays every day is at about wave 78 after a month (`tools/economy_sim`).

### 3.3 Social Hub Loop ("Owned & Seen") — built
The layout is in [environments-and-hub.md](../02-visuals-and-audio/environments-and-hub.md) §3.1. The flag is `HUB`; without it the hub is an empty street with the same buttons.
- **Walk around as your unit** in its skin, with title, VIP crown, aura, trail and pet. Tap the ground, hold and drag, use the arrow keys or WASD, or a gamepad stick.
- **Training dummy:** anyone near it can hit it. The numbers are for show, everyone sees them, and nothing is earned.
- **Emotes:** six pictures (smile, laugh, heart, wow, fire, GG), from the smile button or keys 1 to 6. No text, so nothing to filter.
- **Player card:** tap someone to see their unit, title, best wave and stars. From there: spar, or give a gift if they accept gifts.
- **Podiums and the Best players screen:** best wave and story stars, for this server and for everyone. Never Robux spent. The lists for everyone come from OrderedDataStores through `Services/LeaderboardService` (`submit(player, board, score)`, `top(board)`; boards `waves`, `stars`, `arena`) and are up to two minutes old. The Arena board starts over each season.
- **Server moments:** a Mythic pull sets off fireworks over the Summon Altar, and a server-wide XP party over the town, with a banner that names who paid for it.

### 3.4 Async PvP Arena — built
Flag `ARENA`, off live; opens after Stage 3-4. Numbers are in `Data/Arena.luau`, rules in `Meta/Domains/Arena.luau`; check the balance with `lune run tools/arena_check`.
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
Flag `RAIDS`, off live; opens after Stage 3-8 (opening an Ultra raid: 8-5, joining one: any time). Numbers are in `Data/Raids.luau`, rules in `Meta/Domains/Raid.luau`, the party and the shared boss in `server/Lib/RaidRoom.luau`; check the balance with `lune run tools/raid_check`.
- **Fight:** up to 4 players on the same server, or one alone. Everyone plays their own battle against the same boss, 8 rounds long, and all the damage comes off one HP bar. The battle doesn't have to be won. The server replays it and counts what the replay says.
- **Send another team:** battles can start for 5 minutes; those still running get 2½ minutes more. Each unit fights once per raid, so a big collection helps.
- **Party:** open a raid or join one, get ready, the host starts. The boss's HP grows with the party, a little less for each player (×1, 1.9, 2.75, 3.55); its Attack and Defense don't. During the raid everyone sees the HP bar, faces, damage and long chains, and can send cheers (the hub's six pictures, no text).
- **Boss of the week,** worked out from the clock:

| Boss | What it does | What beats it |
|---|---|---|
| King Basalt (Fire) | Grows a shell every other turn | A chain of 3 or more chases breaks it |
| Lady Wildroot (Wind) | Heals every time she acts | Burn or Poison stops the healing |
| Lord Redmoon (Dark) | Attack doubles from round 5 | Early damage, or a sturdy team |
| Grandpa Brrr (Water) | His snowballs Mark; every second turn he sneezes, and whoever has a Mark freezes | Cleanse the Marks, or Silence him |
| Duke Fairshare (Light) | One move can take only so much HP | Many small hits: chains, Burn, Poison |
| Lady Lullaby (Dark) | Her backup singer Harmony takes 60% of her damage and sings heroes to sleep | Beat Harmony first |
| Baron Boomerang (Wind) | Everyone may chase twice a round, but a chain of 3 or more comes back at the last chaser. New throws at 60% and 30% HP | Let a sturdy hero chase last |

- **Rewards:** 3 raids a day pay (UTC, not saved up); after that you can still help. Nothing about raids is sold.

| | Normal | Hard | Extreme | Ultra |
|---|---:|---:|---:|---:|
| Team power | 2,200 | 3,200 | 4,000 | 8,000 |
| Taking part: Gold / Forge Ore / Awakening Shards | 200 / 12 / 2 | 300 / 16 / 3 | 400 / 24 / 4 | 550 / 36 / 5 |
| Boss down, on top | 150 / 8 / 1 | 200 / 14 / 2 | 300 / 16 / 3 | 400 / 24 / 4 |
| First win of the week | 20 Gems | 30 Gems | 50 Gems | 60 Ore, 20 Shards |
| Also | | Title "Giant Toppler" | Molten Crown frame; the first win of the day pays a Masterwork piece of the boss's set, the first win of the week its pet | The same piece as Astral; the first win of the week pays the boss's title |

- **Sets and pets:** each boss carries one gear set and one pet ([progression §3.3 and §3.4](./progression-gear-pets.md)). The weapon drops on even UTC days, the charm on odd ones.
- **Shares:** the reward for taking part is paid in full from 80% of an equal part of the damage, 85% of it from 40%, and 70% for anyone who fought. The reward for the boss is the same for everyone.
- **Nothing is lost:** a battle cut off by a crash goes on from its first turn. Someone who left is paid by a message in their save. A raid uses up a daily reward only when it pays, so if the server closes in the middle, it never happened and pays nothing. Paying is one action keyed by the raid's id.
- **Balance:** share of a four-player boss that four month-one players (level 25 to 30, no duplicates) deal on Auto with two teams each: Normal 224 to 271%, Hard 133 to 168%, Extreme 63 to 102%. Month-three players reach 127 to 151% on Extreme. On Ultra four chapter-nine players with three teams reach 83 to 114%.
- **Telemetry:** `raid_start` (boss, difficulty, party) and `raid_result` (difficulty, won, party).

### 3.6 Combo Trials — built
Flag `COMBO_TRIALS`, on live; opens after Stage 2-2. Puzzle fights that teach chains: a fixed team against fixed enemies and one goal ("Land a 16-hit chain", "Win without a single chase"). The heroes are lent, so players try units they don't have. The 40 trials are in `Data/Trials.luau`, the battle and its judge in `Content/TrialFight.luau`, the rules in `Meta/Domains/Trials.luau`.
- **What the player picks:** the order (the team then fights by itself), the moves, or both. Tapping two units swaps them, on the trial's page and right on the result of a miss.
- **No luck:** everyone is level 10, nobody crits unless a move promises it, and effects with a chance happen only when something makes them sure. The same play always gives the same result.
- **Sets:** all eight trials of an open set can be played in any order, so nobody gets stuck.

| Set | Opens after | Random play that solves one | Each trial pays | Whole set, on top |
|---|---|---:|---|---|
| 1 First Links | 2-2 | 11–50% | 200 Gold, 100 XP | 30 Gems |
| 2 Mind the Order | 3-6 | 13–46% | 300 Gold, 150 XP | 45 Gems, title Line Leader |
| 3 Pick Your Moment | 4-7 | 8–38% | 400 Gold, 15 Ore | 60 Gems, trail Chalk Dust |
| 4 Tricky Company | 5-7 | 4–26% | 500 Gold, 5 Shards | 75 Gems, frame Blackboard |
| 5 Master Links | 6-6 | 2–8% | 600 Gold, 8 Shards, 20 Ore | 90 Gems, title Puzzle Master |

- **Pays once** per trial, 300 Gems in all. Trials count for nothing else (no wins, chases or combo records), because the heroes are lent and a trial can be repeated in seconds. Quests can use `TRIALS_SOLVED` and `TRIAL_WINS`.
- **Fair:** the server makes the ticket, replays the moves and judges with the same code. When only the order is the player's, the moves must be Auto's. The order travels in the stage id: `trial-t2-05-3124`.
- **Short:** a battle ends as soon as it is decided. After a miss RETRY is there at once, with two free hints.
- **After a balance change:** `lune run tools/trial_check` shows what every trial is like and which broke, `lune run tools/trial_check solve` looks for new solutions and saves them in `tests/lib/TrialSolutions.luau`. The tests replay those and make sure that Auto in the starting order fails from set 2 on.
- **Telemetry:** `trial_start` (trial) and `trial_result` (trial, solved, first). A trial with many starts and few solves needs a better hint.

### 3.7 Hero Stories — built
Flag `HERO_STORIES`, on live; opens after Stage 2-6. Every hero in `Units.roster` has a small comedy of three episodes, each a scene, a fight and a scene, with a short epilogue at the end. What happens in them, and how to write one: [hero-stories.md](../worlds/hero-stories.md).
- **Lent team:** the hero and three fixed friends against Redwake or Duskveil, everyone at level 10, 15 or 20. Episode 1 is open to everyone as an honest taste. Episodes 2 and 3 need the hero, and the one before.
- **Pays once** per episode: 300 Gold and 150 XP; 400 Gold and 15 Ore; 600 Gold, 5 Shards, 20 Gems and the hero's title. 280 Gems over all fourteen. Winning again pays nothing, and trying costs nothing.
- **Counts for nothing else**, like Combo Trials. Only `HERO_STORIES` counts the stories won to the end, for the achievement of the same name (1, 4, 8 and 14).
- **Fair:** the server picks the seed, makes the ticket and replays the battle. Auto wins 60 to 95% in 4 to 8 rounds, and episode 3 least often. After a balance change: `lune run tools/story_check`.
- **Scenes** play before and after the first win, once a visit, and not for players who switched story scenes off. WATCH on the hero's page plays a won episode's scenes again.
- **Ways in:** the Modes page (from the hub or from Stages), and the book on a hero's card in Units.
- **Telemetry:** `hero_story_start` (hero, episode) and `hero_story_result` (hero, episode, won).

### 3.8 Post-MVP Modes *(High-Level Hooks Only)*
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
