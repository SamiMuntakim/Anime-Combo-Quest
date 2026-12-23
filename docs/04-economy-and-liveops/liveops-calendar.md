# LiveOps Calendar

> **Parent:** [04-economy-and-liveops/OVERVIEW.md](./OVERVIEW.md) · **Rules:** [retention-and-events.md](./retention-and-events.md), [social-commerce-and-live-offers.md](../03-menus-and-shop/social-commerce-and-live-offers.md)

How to run an event, a season, a promo code and an update week. All times are 00:00 UTC. The dates live in `src/shared/Data/{Events,Seasons}.luau`; if you change one there, change it here.

**A date does nothing while its flag is off.** `EVENTS` opens at `M4` and `SEASON_PASS` at `M5` (`Meta/Flags.luau`). Until then these dates run in Studio only. If a flag is still off when a date comes, move the date; nobody has saved progress under that id yet.

## Schedule

| Start | End | What | After it |
|---|---|---|---|
| Wed 2027-03-03 | Wed 2027-03-17 | Event: The Great Noodle War | Shop open to 03-24 |
| Mon 2027-03-29 | Mon 2027-04-26 | Season 1: Rooftop Neon | Rest week to 05-03 |
| Wed 2027-03-31 | Wed 2027-04-14 | Event: Upside-Down Carnival | Shop open to 04-21 |
| Wed 2027-04-28 | Wed 2027-05-12 | Event: The Great Kite Race | Shop open to 05-19 |
| Mon 2027-05-03 | Mon 2027-05-31 | Season 2: Moonlit Harbor | Rest week to 06-07 |
| Wed 2027-05-26 | Wed 2027-06-09 | Event: The Pillow Fort Siege | Shop open to 06-16 |
| Mon 2027-06-07 | Mon 2027-07-05 | Season 3: Cloud Garden | Rest week to 07-12 |
| Wed 2027-06-23 | Wed 2027-07-07 | Event: Splash Summit | Shop open to 07-14 |
| Mon 2027-07-12 | Mon 2027-08-09 | Season 4: Desert Comets | Rest week to 08-16 |
| Wed 2027-07-21 | Wed 2027-08-04 | Event: Campfire Tales | Shop open to 08-11 |
| Mon 2027-08-16 | Mon 2027-09-13 | Season 5: Thunder Peak | Rest week to 09-20 |
| Wed 2027-08-18 | Wed 2027-09-01 | Event: Insert Coin | Shop open to 09-08 |
| Mon 2027-09-20 | Mon 2027-10-18 | Season 6: Maple Express | Rest week to 10-25 |
| Wed 2027-09-29 | Wed 2027-10-13 | Event: The Paper Parade | Shop open to 10-20 |
| Mon 2027-10-25 | Mon 2027-11-22 | Season 7: Ghost Library | Rest week to 11-29 |
| Wed 2027-10-27 | Wed 2027-11-10 | Event: Midnight Masquerade | Shop open to 11-17 |
| Wed 2027-11-24 | Wed 2027-12-08 | Event: The Clockwork Relay | Shop open to 12-15 |
| Mon 2027-11-29 | Mon 2027-12-27 | Season 8: Aurora Station | Rest week to 01-03 |
| Wed 2027-12-22 | Wed 2028-01-05 | Event: Snow Lantern Festival | Shop open to 01-12 |

The end date is the first day it is over.

**What is different each time.** Enemies are mobs of chapters 1 and 2, never the player's own units.

| Event | Its own idea | Boss of the last stage |
|---|---|---|
| The Great Noodle War | Train hard and spend: levels, gold and gear | Knuckles |
| Upside-Down Carnival | Win in odd ways, even without chases | Captain Rosa |
| The Great Kite Race | Win within 5 rounds | Mistral |
| The Pillow Fort Siege | Win without losing a teammate | Lord Umbra |
| Splash Summit | Climb: event stages, waves, story | Dredge |
| Campfire Tales | Go back to battles you have won | Cinder and Old Cleaver |
| Insert Coin | Long combos for a high score | Captain Rosa |
| The Paper Parade | A little of everything, seven small quests | Lord Umbra |
| Midnight Masquerade | Beat bosses, anywhere | Lord Umbra and Captain Rosa |
| The Clockwork Relay | Run the event stages again and again | Cinder |
| Snow Lantern Festival | Come back when you like; quests count days | Old Cleaver |

Every season likes one kind of quest: those pay 10 Season XP on top (`focus` in `Data/Seasons.luau`, named on the season screen).

| Season | Pays extra |
|---|---|
| Rooftop Neon | Chase and gold quests |
| Moonlit Harbor | Wave and story quests |
| Cloud Garden | Level and upgrade quests |
| Desert Comets | Quick-win and summon quests |
| Thunder Peak | Combo quests |
| Maple Express | Story, wave and replay quests |
| Ghost Library | Testing and no-knockout quests |
| Aurora Station | Battle quests |

**Public updates**, every second Wednesday from the first event on: 2027-03-03, 03-17, 03-31, and so on. A new character is planned for every other one, and only if the art is finished.

**Codes.** A code can have a first day too; before it, the game says it doesn't know the code.

| Code | Gives | Works |
|---|---|---|
| `FIRSTCHAIN` | 100 gems | to 2027-06-30 |
| `HELLOCREASE` | Gold and a title | to 2027-03-31 |
| `SIXTEENHITS` | Title | to 2027-09-30 |
| `TRAININGDAY` | Gold and Training XP | to 2027-06-30 |
| `EXTRANOODLES`, `BACKWARDSISEDOC`, `WINDYDAY`, `SHOESOFF`, `BELLYFLOP`, `GHOSTSTORY`, `EXTRALIFE`, `NOSCISSORS`, `TRICKORTREAT`, `TICKTOCK`, `SNOWLANTERN` | A little gold, XP, ore or shards; the first and last also a title | From an event's first day to the last day of its shop |
| `PSSST` | Training XP and a title | 2027-05-12 to 12-31 |
| `THANKYOU` | 100 gems | 2027-09-15 to 12-31 |

## Run an event

1. Add one entry at the end of `Data/Events.luau` with a **new id**. Give it a tint, 5 stages, 6–7 quests and a shop of at most 8 items. End the id with the year it starts in. Enemies are mobs from `Data/Mobs.luau`; set each stage with `lune run tools/stage_check events`, from about 1,150 power to 1,950 so a player from chapter 1 can finish. Give it one idea of its own: what it asks players to do should feel different from the last event.
2. Leave at least 7 days between one event's end and the next start. That is the shop week. An earlier start would wipe unspent tokens.
3. Add its cosmetics to `Data/Cosmetics/Festivals.luau`: one recolor skin (the headliner), a frame, a title, and an aura or trail. Give the frame, title, aura or trail a shape of its own in `UI/CosmeticLooks.luau`. Paint its backdrop in `UI/Scenes/` and list it in `Scenes/init.luau`; without one it gets tinted stripes.
4. Never put gems in it, never sell tokens, and never turn leftover tokens into gold.
5. Run `lune run tests/run liveops`. It checks dates, budget, that the headliner can be earned with relaxed play, and that each stage is fair at its recommended power.
6. On the end date the stages close by themselves. Quests and the shop stay open 7 more days. Say that date in the end-of-event post.

## Run a season

1. Add one entry to `Data/Seasons.luau`: starts on a Monday, 28 days, then 7 days of rest. Its Premium product appears by itself in `Data/Products.luau`; create it on Roblox and fill in the id.
2. Free track: gold, Training XP, ore, shards, one frame, one recolor. Paid track: looks only. Choose a `focus` that quests in `DAILY_SETS` or `WEEKLY_SETS` ask for, and paint a backdrop.
3. Leave `TIER_XP` alone unless quest season XP changes. 10 tiers should take about 16 ordinary days.

## Add a code

1. Add it to `src/server/DataPrivate/Codes.luau` in capitals, with its last day and, if it shouldn't work yet, its first. Prefer titles and resources: each player can get at most 200 gems from codes in 28 days.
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
