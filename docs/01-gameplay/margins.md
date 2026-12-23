# The Margins

> The replayable mode: every run is different. Built; how it was built is in the [build log](../build-log/gauntlet.md).

The messy edges of every page. A run is ten steps on a hand-drawn map, about 10 to 15 minutes: fights, tough fights, rests, odd little stories and a boss. HP carries over. After every fight the player picks one of three boons that bend how chains work, so the same team plays differently each time. Flag `MARGINS`, on live and in Studio; opens after Stage 4-2.

All numbers are in `src/shared/Data/Margins/init.luau`.

## 1. A run

- **Map:** 10 rows of up to 3 places (`ROWS`, shuffled within a row). Straight on is always possible, and most neighbors are joined. The first row is fights, row 9 rests, row 10 the boss.
- **Team:** frozen when the run starts, with level, gear, skins and pet. The enemies are made for its power, a little less than in step with it, so a stronger team has it somewhat easier. Losing or leaving a fight ends the run.
- **HP:** after a won fight everyone gets half of the missing HP back, and the fallen get up with 35%. A rest heals 40% **or** makes one boon better. Taking no boon heals 10%.
- **Enemies:** the line-ups of the deep waves (`Data/WaveCrews`), from worlds the player has reached and from the Blank Page. Tough fights have a leader and a battlefield rule for both sides (`margin_...` in `fields`).
- **Boons** never leave the run and are never sold. Pencil, ink and golden (62, 30, 8% of the weight). Only boons that would do something for this team are offered. One that shares its theme with a boon of the run comes 1.6 times as often.
- **Stains** are bad boons that some events leave.
- **Smudges** are the difficulty steps, 0 to 10. Each adds a rule to those before it and opens by winning with one less.

## 2. What it pays

- **Pages:** a fight pays 1, a tough fight 2, the boss 4 and 1 more per 2 smudges; a few events 1. A page is 250 Gold, 60 XP, 4 Ore, 1 Shard. **30 a week**, then runs are for fun. No Gems.
- **Milestones, once each** (`MILESTONES`): 21,000 Gold, 800 XP, 120 Ore and 80 Shards in all, three titles, a trail and a frame.
- **Counts for** `BATTLES_WON`, `CHASES_TRIGGERED` and `MARGINS_WON`. Not for `MAX_COMBO_REACHED`: boons would spoil the record.

## 3. Nothing can be rerolled

- The server rolls the map, offers, events and battle seeds at the moment they happen, and saves them with the same action.
- Coming back shows the same offer, event or fight. A fight that breaks off starts again with the same seed. That works 3 times a run, then it is lost.
- Only the latest battle of a fight counts, and it is paid from the server's own replay.

## 4. Adding things

### A boon
1. Add a `boon(...)` to `Data/Margins/Boons.luau`: id, name, rarity, theme, text with `{1}` and `{2}`, the numbers for both levels, and a function that makes the rule from them. The text is filled in from the same numbers, so it is always true.
2. A `rule` is a `Types.Boon` of `BattleSim/Types.luau`: every field has its comment there. `extra` is what happens outside a chain (stats, food after fights, a second try).
3. `needs` says what the team must bring, or the boon would be dead weight. `without` lists boons that make it pointless.
4. `lune run tests/run margins`, then `lune run tools/margin_check boons 8` and `... boons 8 chains`. They show what it is worth in points of HP, alone and in a team built for long chains. Most are worth 1 to 10. `packed_lunch` and `spare_page` show 0 because they work between fights.

A **new kind of rule** goes into `BattleSim/Boons.luau` (looks things up) or `Triggers.luau` (does something). Keep `Chains.preview` in step with `Chains.resolve`, and roll no dice for a side without boons. A chain never gets longer than `Boons.MOST` (12) with boons.

### An event
Add it to `Data/Margins/Events.luau`: who is there (an enemy id), a text and 1 to 3 options. Each option has a `note` that says what may happen, with honest odds; `odds` of its results add up to 1. The ops are listed at the top of the file. One option must be free for everyone. `MARK` with an `id` is remembered, and an event with `after = id` then comes at the next `?` place.

### A boss
Add it to `Data/Margins/Bosses.luau`: up to four `members` with a borrowed look, their own `kit` (slot to move id) and `passive` (phases name moves by id), maybe a `field`. Then `lune run tools/margin_check tune BOSS`, which measures how strong it must be, and `... bosses 20` for the win rate per team. Bosses the player hasn't beaten come first.

### After a balance change
`lune run tools/margin_check runs 6` plays whole runs with twelve teams at three strengths. `tune` measures all line-ups again (a few minutes); it writes `Trim.luau`. Aim, on Auto: half of the runs won with blind picks, two in three with sensible ones.

## 5. Telemetry
`margin_start` (heat), `margin_fight` (foes, won, heat), `margin_event` (event, option), `margin_run` (boss, won, heat). The server log also has the boons of every run.
