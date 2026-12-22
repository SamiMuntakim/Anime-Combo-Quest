# LiveOps Calendar

> **Parent:** [04-economy-and-liveops/OVERVIEW.md](./OVERVIEW.md) · **Rules:** [retention-and-events.md](./retention-and-events.md), [social-commerce-and-live-offers.md](../03-menus-and-shop/social-commerce-and-live-offers.md)

How to run an event, a season, a promo code and an update week. All times are 00:00 UTC. The dates live in `src/shared/Data/{Events,Seasons}.luau`; if you change one there, change it here.

**A date does nothing while its flag is off.** `EVENTS` opens at `M4` and `SEASON_PASS` at `M5` (`Meta/Flags.luau`). Until then these dates run in Studio only. If a flag is still off when a date comes, move the date; nobody has saved progress under that id yet.

## Schedule

| Start | End | What | After it |
|---|---|---|---|
| Wed 2026-12-23 | Wed 2027-01-06 | Event: Snow Lantern Festival | Shop open to 01-13 |
| Mon 2026-12-28 | Mon 2027-01-25 | Season 1: Rooftop Neon | Rest week to 02-01 |
| Mon 2027-02-01 | Mon 2027-03-01 | Season 2: Moonlit Harbor | Rest week to 03-08 |
| Wed 2027-02-17 | Wed 2027-03-03 | Event: The Great Noodle War | Shop open to 03-10 |
| Wed 2027-03-31 | Wed 2027-04-14 | Event: Upside-Down Carnival | Shop open to 04-21 |

The end date is the first day it is over.

**Who you fight.** Event stages use the story crews, never the player's own units.

| Event | Enemies | Its own idea | Last stage |
|---|---|---|---|
| Snow Lantern Festival | Mostly Duskveil Squad | Come back when you like; quests count days | Old Cleaver |
| The Great Noodle War | Both crews | Train hard and spend: levels, gold and gear | Knuckles, as the boss |
| Upside-Down Carnival | Both crews, in silly line-ups | Win in odd ways, even without chases | Captain Rosa |

**Public updates**, every second Wednesday: 2027-01-06, 01-20, 02-03, 02-17, 03-03, 03-17, 03-31, 04-14. A new character is planned for every other one (01-20, 02-17, 03-17, 04-14), and only if the art is finished.

**Codes**

| Code | Gives | Last day |
|---|---|---|
| `FIRSTCHAIN` | 100 gems | 2027-03-31 |
| `SIXTEENHITS` | Title | 2027-06-30 |
| `SNOWLANTERN` | Gold and a title | 2027-01-13 |
| `TRAININGDAY` | Gold and Training XP | 2027-03-31 |

## Run an event

1. Add one entry at the end of `Data/Events.luau` with a **new id**. Give it a tint, 5 stages, 6–7 quests and a shop. Enemies are mobs from `Data/Mobs.luau`; set each stage with `lune run tools/stage_check events`, from about 1,150 power to 1,950 so a player from chapter 1 can finish. Give it one idea of its own: what it asks players to do should feel different from the last event.
2. Leave at least 7 days between one event's end and the next start. That is the shop week. An earlier start would wipe unspent tokens.
3. Add its cosmetics to `Data/Cosmetics/Earned.luau`: one recolor skin (the headliner), a frame, a title, and an aura or trail.
4. Never put gems in it, never sell tokens, and never turn leftover tokens into gold.
5. Run `lune run tests/run liveops`. It checks dates, budget, that the headliner can be earned with relaxed play, and that each stage is fair at its recommended power.
6. On the end date the stages close by themselves. Quests and the shop stay open 7 more days. Say that date in the end-of-event post.

## Run a season

1. Add one entry to `Data/Seasons.luau`: starts on a Monday, 28 days, then 7 days of rest. Its Premium product appears by itself in `Data/Products.luau`; create it on Roblox and fill in the id.
2. Free track: gold, Training XP, ore, shards, one frame, one recolor. Paid track: looks only.
3. Leave `TIER_XP` alone unless quest season XP changes. 10 tiers should take about 17 ordinary days.

## Add a code

1. Add it to `src/server/DataPrivate/Codes.luau` in capitals, with its last day. Prefer titles and resources: each player can get at most 200 gems from codes in 28 days.
2. Keep an expired code in the file for 28 days, then it can go. Never reuse one.
3. An outage gift is not a code. Send back exactly what was lost through the inbox.

## Update week

| Day | Do |
|---|---|
| Mon | Read the dashboard. Freeze what goes in. |
| Tue | Run all tests. Play one full day as a free player on a phone. |
| Wed | Publish. Post one Roblox update event that names what is really new. |
| Thu | Watch errors, refunds and the economy log. Fix, or switch the flag off. |
| Fri | No releases. Work on the update kept in reserve. |

Keep one finished update in reserve. If it is all you have, ship it and skip the next slot; don't rush one.
