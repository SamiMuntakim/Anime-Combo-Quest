# The Margins

> **Date:** 2026-12-23 · **State:** built headlessly, not checked in Studio · **Design doc:** [margins.md](../01-gameplay/margins.md)

## What it is
The replayable mode. A run is a branching map of ten steps with fights, odd events, rests and a boss. HP carries over, and boons change how chains work until the run ends: 47 boons, 5 stains, 24 events, 6 bosses, 10 difficulty steps ("smudges").

## Where it lives
| File | What it does |
|---|---|
| `src/shared/Data/Margins/init.luau` | All numbers: map, HP, strength, smudges, pages, milestones, battlefields of tough fights |
| `src/shared/Data/Margins/Boons.luau`, `Events.luau`, `Bosses.luau` | The content |
| `src/shared/Data/Margins/Trim.luau` | Strength of each line-up; written by the tool |
| `src/shared/BattleSim/Boons.luau` | What boons change about chains and hits |
| `src/shared/BattleSim/Triggers.luau` | What boons do on their own (`when`, `spread`) |
| `src/shared/Content/MarginFight.luau` | A run's battle ticket; which boons suit a team |
| `src/shared/Meta/Domains/Margins.luau`, `State/Margins.luau` | The rules and the saved part |
| `src/server/Services/MarginService.luau` | BattleService mode `margin` |
| `src/client/Screens/Margins/` | `Lobby` (start, ending), `Map`, `Offer`, `Odd` (events, rests), `BattleMode` |
| `src/shared/Data/Cosmetics/Margins.luau` | 3 titles, trail, frame |
| `tools/margin_check.luau` | Win rates, worth of boons, trims |

## How to change it
A boon, an event, a boss, a balance change: [margins.md §4](../01-gameplay/margins.md#4-adding-things).

**Harder or easier:** `FOE`, `ELITE`, `BOSS` and `ROW_...` in `Data/Margins/init.luau`, then `lune run tools/margin_check runs 6`.

**What it pays:** `PAGE`, `PAGES`, `PAGES_A_WEEK`, `MILESTONES` in the same file.

**Tests:** `lune run tests/run margins` (rules, content, server, screens) and `lune run tests/run battlesim/boons`.

## Decisions
- **Live, not only in Studio:** it is PvE, pays no Gems, has a weekly limit and sells nothing.
- **Opens at 4-2:** four worlds of enemies are known by then, and nothing else opened there.
- **Boons are data in the BattleSim options** (`BattleOptions.boons`). A side without boons takes the old path and rolls no other dice.
- **Enemies grow with the team's power to the power of 0.92.** With fixed levels only one kind of player would have a fair run.
- **Half of the missing HP comes back after a fight.** With less, teams without a healer won almost no runs.
- **Leaving a fight ends the run,** as in Infinite Waves. A crash doesn't, three times.
- **No seed for things to come is saved,** so the save on the device gives nothing away.
- **No new enemy art.** Bosses borrow looks and moves.

## Touches
- **Saved:** `margins = { week, pages, run, last, heat, runs, wins, bosses, best, claimed, found }`, filled in by `Profile.upgrade`.
- **Ids that must never change:** boon, stain, event, boss and milestone ids; `title_margin_doodler`, `title_smudge_proof`, `title_off_the_page`, `trail_ink_drops`, `frame_torn_page`; line-ups `<world>-<1..10>`.
- **Flag** `MARGINS`. Counter `MARGINS_WON`. Ledger source `margins`. Errors `MARGIN_LOCKED`, `MARGIN_RUNNING`, `MARGIN_STEP`, `MARGIN_SPENT`.
- **BattleSim:** `UnitSnapshot.startShare`, `BattleOptions.boons`, event `BOON_TRIGGERED` (boon, name, unit). Edits in `Types`, `Effects`, `Chains`, `Turn`, `Reactions`. `Meta/Replay.Outcome` has `hp`, the share left by slot.
- **Small edits in shared files:**
  - `Meta/init`, `Types`, `Profile`, `Flags`, `Counters`, `Domains/Ftue`, `Domains/Loadout`, `Data/Cosmetics/init`.
  - `server/init.server`, `Lib/AnalyticsPlan`.
  - Client: `Screens/init`, `Screens/Modes`, `Screens/Battle/Modes`, `Screens/Profile/WayTo`, `App/Unlocks`, `App/Text`, `UI/CosmeticLooks` (also the bit `blot`), `Battle/Player` (names a boon that acts, at most every 2.5 s).
  - Icons `MARGINS`, `MYSTERY`, `REST` in `tools/ui/draw_menu_icons.py`.
  - `tools/ui/preview/Server`, `tests/lib/BattleHost` (the mode), `tests/lib/Ladder.gear`.

## Checked
- `lune run tests/run margins`: 33 passed. That includes 150 random runs through the rules, every option of every event, whole runs in the real client, and every boon, event and boss page on phone, tablet and desktop.
- `lune run tests/run battlesim/boons`: 17 passed. Among them 1,000 random battles with piles of boons that end sanely, and 300 played with random moves that the server's replay repeats exactly.
- **Old battles are unchanged:** 3,000 random battles, half with the whole enemy toolbox, give the same event log hash as the last commit.
- `client/performance`, `client/text`, `client/cosmetics`, `client/ways`, `client/trials`, `meta/ftue`, `meta/core`, `content/data`, `content/economy`, `content/liveops`, `server/services`, `server/lib` pass.
- `lune run tools/margin_check runs 12`, on Auto, blind picks / sensible picks: power 2,500: 55 / 68% won. 5,000: 57 / 72%. 10,000: 54 / 61%. With smaller samples at power 5,000: 3 smudges 56 / 60%, 6 smudges 20 / 31%, 10 smudges 0 / 6%.
- `lune run tools/margin_check boons 8`, alone and beside `chains`: found eleven weak boons (Snowball, Grand Finale, Pointy End and others), which were made stronger. None is dead now.
- luau-lsp and selene are clean for the new files under `src/`. `tools/` and `tests/` have the usual complaints about Lune requires.
- Pictures of every page and of two battles at phone size.
- **Not checked:** Studio, a real phone, real players.

## Known problems and open questions
- **Nobody has played it.** The length of 10 to 15 minutes is an estimate from 7 fights of 3 to 6 rounds.
- **Teams differ a lot on Auto.** With a tank and a healer nearly every run without smudges is won; teams of four attackers win far fewer. If players feel punished, raise `AFTER_FIGHT`.
- **The stain `stain_yawn` hurts about twice as much as the others.** One turn is the smallest step it has.
- **`any_which_way` is the strongest boon** for most teams. It is golden, so it is rare.
