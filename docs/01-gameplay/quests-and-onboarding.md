# Sub-Plan: Quests & Onboarding (FTUE)

> **Status:** Skeleton v0.1 · **Planning Wave:** Wave 2A  
> **Parent:** [01-gameplay/OVERVIEW.md](./OVERVIEW.md)  
> **Depends On:** [fight-screen.md](./fight-screen.md), [roster-and-kits.md](./roster-and-kits.md), [progression-gear-pets.md](./progression-gear-pets.md)  
> **Feeds Into:** [retention-and-events.md](../04-economy-and-liveops/retention-and-events.md), [currency-and-sinks.md](../04-economy-and-liveops/currency-and-sinks.md), [analytics-and-growth.md](../06-production-and-launch/analytics-and-growth.md)

---

## 1. Purpose & Scope

**Owns:** The First-Time User Experience (first 60 seconds, first 5 minutes, first 15 minutes), gradual feature unlock schedule, Story progression quests, Daily/Weekly quests, Milestone/Achievement quests, and Season Pass quest hooks.  
**Does NOT own:** Reward economy totals ([currency-and-sinks.md](../04-economy-and-liveops/currency-and-sinks.md)), Season Pass pricing ([social-commerce-and-live-offers.md](../03-menus-and-shop/social-commerce-and-live-offers.md)), or visual tutorial pop-up styling ([ui-kit-and-audio.md](../02-visuals-and-audio/ui-kit-and-audio.md)).

---

## 2. Locked Foundations (from Research & `GAME_DESIGN.md`)

- **First-60s Bounce Rule (`x-roblox-guidance` F3):** Sessions under 60 seconds count as a negative bounce on Roblox Home. Players MUST see action within **5–10 seconds** of joining—no wall-of-text intro, no long loading cutscene!
- **Pre-Roll Ad Safety (`PLATFORM_TOOLS.md` §4):** Hold joining players safely via `Player.Presence` until loaded before starting the FTUE sequence.
- **"Understand without reading" Must-Pass (`PLAYBOOK.md` Step 1):** Over two-thirds of newcomers quit broken tutorials on phones (`Y14`). Teach by doing (glowing tap targets, visual arrows, short 3–6 word callouts).
- **10–15 Min Session Target:** Creator Rewards triggers at **10 min**; monetization conversion lifts sharply past **13 min**. Session 1 must naturally flow through multiple bite-sized goals without hitting an artificial paywall!
- **First Shop Exposure Rule (`POLICY_AND_ETHICS.md` line 6):** **ZERO purchase pop-ups** on join, on loss, or before the player has experienced real fun and their first meaningful win. Starter Pack appears calmly *after* the first success.
- **Season Quest Fairness Rule (`MECHANICS_CATALOG.md` #9):** Quests must **NEVER** require spending paid currency or Robux.
- **Non-Punishing Habit Loop (`POLICY_AND_ETHICS.md` line 8):** Daily rewards/quests count progress and pause cleanly; never reset a streak to punish a missed day.

---

## 3. Structured Gaps to Fill

### 3.1 The First 15 Minutes — built
The steps are in `Meta/Domains/Ftue.luau`. The guide only points: it works out from the save what is done, so leaving, rejoining or playing ahead never breaks it. "Skip guide" hides it and changes nothing else. Times are estimates until we watch real players.

| About when | What the player does | What it shows | What they get |
|---|---|---|---|
| **0:00** | The first fight starts by itself: the four starters against three harbor recruits | A **9-hit chain**, every time. It can't be lost with normal play and takes about half a minute | |
| **0:45** | Sent to Summon | Summoning and unit cards | The four starters and 1,000 Gems, enough for ten pulls |
| **1:30** | Stage 1-1, first level-up, Stage 1-2 | Fight, earn, upgrade | Gold and Training XP |
| **4:00** | Stage 1-3 (tap an enemy to focus it), 1-4 (Auto off) | Playing by hand | |
| **6:00** | Team screen, then the first mid-boss, 1-5 | A new order makes a longer chain | 100 Gems, 10 Awakening Shards |
| **8:00** | 1-6, wear the new gear, 1-7, 1-8 | Gear | First weapon and charm |
| **12:00** | First awakening, then the captain, 1-10 | Shards from 1-5 and 1-8 pay for exactly one | 500 Gems, a refined weapon |
| **15:00+** | Quests, then the new world | | Duskveil Village, Hard Mode and Infinite Waves open together |

### 3.2 When Features Open — built
From `Ftue.unlocked`. A locked feature stays hidden until one stage before it opens. A feature behind a flag also needs that flag.

| After | Opens |
|---|---|
| Always | Hub |
| First fight | Story, Summon, Team, Units, Shop, Check-in, Codes, Best players |
| 1-1 | Leveling, Quests |
| 1-5 | Events, Season Pass, Combo Trials set 1 |
| 1-6 | Gear |
| 1-8 | Gear upgrades, Awakening |
| 1-10 | Chapter 2, Hard Mode of chapter 1, Infinite Waves, Arena, Combo Trials set 2 |
| 2-5 | Pets, Combo Trials set 3 |
| 2-10 | Hard Mode of chapter 2, Raids, Auction House, Combo Trials set 4 |
| 3-5 | Combo Trials set 5 |

### 3.3 Quests — built
All in `Data/Quests.luau`. Progress starts counting when the day or week does, whether or not the screen was opened.
- **Daily:** 5 small quests, the same for everyone, from 10 sets in turn. Any 3 finish the day. Quests about waves are swapped for story quests until waves open.
- **Weekly:** 5 longer quests from 6 sets. Any 3 finish the week. Most quest Gems are here, so a missed day costs little.
- **Achievements:** one-time goals in steps (battles, story, bosses, flawless and quick wins, combos, chases, units, levels, stars, gear, awakenings, best wave, Arena, Raids, days, pets). Star goals go up to all 600 stars of ten chapters and their Hard Mode.
- **Main goal:** the guide (3.1) and the PLAY button, which always leads to the next stage.

### 3.4 What Quests Can Count — built
`Meta/Counters.luau` is the only list. Every counter exists for the day, week, event, season and lifetime, so a new quest is one line of data: `BATTLES_WON`, `CHASES_TRIGGERED`, `MAX_COMBO_REACHED`, `NON_CHAIN_WINS`, `UNITS_LEVELED`, `UNITS_AWAKENED`, `GEAR_UPGRADED`, `UPGRADES_DONE`, `SUMMONS_PERFORMED`, `UNITS_OWNED`, `STORY_CLEARED`, `STARS_EARNED`, `WAVES_CLEARED`, `BEST_WAVE`, `TEAM_TESTED`, `DAYS_PLAYED`, `GOLD_SPENT`, `PETS_FOUND`, `ARENA_WON`, `REPEAT_WINS`, `RAIDS_WON`, `RAIDS_TOGETHER`, `TRIALS_SOLVED` (different ones), `TRIAL_WINS`, and for wins in Story, Waves and events `FLAWLESS_WINS`, `QUICK_WINS` (5 rounds), `BIG_COMBO_WINS` (10 hits), `BOSS_WINS` and `EVENT_WINS`.

---

## 4. Cross-Plan Interfaces

- **Consumes from `fight-screen.md`:** Tutorial overlays, forced first-battle script, combo-counter callouts.
- **Outputs to `currency-and-sinks.md`:** Exact free Gem, Gold, and XP faucet from Main, Daily, Weekly, and Milestone quests.
- **Outputs to `analytics-and-growth.md`:** Step-by-step FTUE funnel telemetry events (`ftue_step_1_join` through `ftue_step_10_ch1_clear`) to diagnose drop-offs on real phones!

---

## 5. Open Questions

- [x] The guide can be skipped any time after the first fight.
- [x] Combo Trials are in as a mode of their own (modes-and-social.md §3.6). Quests can count them.
- [x] A new player has ten pulls after the first fight and six more by the end of chapter 1.

---

## 6. Planning Definition of Done

- [ ] First session watched with real new players. (Rejoining is safe; the times in 3.1 are estimates.)
- [x] Full unlock schedule reconciled between `PRD.md`, `roster-and-kits.md`, and `menu-architecture-and-flows.md`.
- [x] Complete Daily / Weekly / Main / Achievement quest tables written with canonical server trigger IDs.
- [x] Zero quests require spending Robux; zero punishing streak resets.
