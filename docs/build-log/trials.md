# Combo Trials

> **Date:** 2026-12-22 · **State:** built headlessly, looked at in renders, never run in Studio · **Design doc:** [modes-and-social.md §3.6](../01-gameplay/modes-and-social.md)

## What it is
40 small puzzle fights in 5 sets that teach chains. The team is lent and fixed, the enemies are fixed, nothing depends on luck, and there is one goal, such as "Land a 16-hit chain". The player picks the order of the team, the moves, or both. Rewards, unlocks and the rules for players are in the design doc.

## Where it lives
| File | What it does |
|---|---|
| [Data/Trials.luau](../../src/shared/Data/Trials.luau) | The 40 trials, the sets, rewards and unlock stages. The types at the top explain every field |
| [TrialFight.luau](../../src/shared/Content/TrialFight.luau) | Makes the battle, takes the luck out (`steady`), judges the goal (`watch`, `verdict`). Server, client and solver share it |
| [Domains/Trials.luau](../../src/shared/Meta/Domains/Trials.luau), [State/Trials.luau](../../src/shared/Meta/State/Trials.luau) | What is open, begin, settle and pay; the saved part of the profile |
| [TrialService.luau](../../src/server/Services/TrialService.luau) | Registers the mode with the server's battle requests |
| [Screens/Trials](../../src/client/Screens/Trials) | `init` list and page, `Desk` what the player set up, `Goal`, `Order` swapping, `Hero` info window, `BattleMode` goal in battle and result |
| [trial_check.luau](../../tools/trial_check.luau), [TrialSolver.luau](../../tests/lib/TrialSolver.luau) | The solver |
| [TrialSolutions.luau](../../tests/lib/TrialSolutions.luau) | One known solution per trial. Written by the solver, don't edit by hand |
| Tests | [content](../../tests/content/trials.spec.luau), [meta](../../tests/meta/trials.spec.luau), [server](../../tests/server/trials.spec.luau), [client](../../tests/client/trials.spec.luau) |

## How to change it
Run everything from the repo root.

**After a balance change** (unit, enemy or battle rule):
```sh
lune run tools/trial_check         # what broke; about 35 s for all, add t3 or t3-05 for a part
lune run tools/trial_check solve   # finds solutions again and saves them
lune run tests/run trials
```
If a solution changed, the test "have second hints that were read against the solution of today" names the trial: its second hint describes the old one in words. Read it, correct it, and copy the new solution into [TrialHints.luau](../../tests/lib/TrialHints.luau).

How to read a line of the output:
- `share`: how much of random play solves it (`~` means sampled). Aim for about 10–50% in sets 1 and 2, 2–8% in set 5.
- `orders`: how many orders can solve it. `auto`: whether Auto solves it in the starting order.
- `slack`: the saved solution still works with this much less and more team ATK.
- Last, the solution: `231 AB1AB1SB1` is unit 2, 3, 1 from left to right, then Attack on enemy 1 twice and Skill on enemy 1. `U` is the Ult, `--` is no target. Trials where only the order is picked have no moves.

**When a trial breaks**
| Message | What to do |
|---|---|
| `SAVED SOLUTION IS BROKEN` or test "No longer solved" | Run `solve`, then check the second hint |
| `NO SOLUTION` | Change the trial: a lower `combo`, less enemy `hp`, more `rounds`. Then `solve` |
| `AUTO SOLVES IT` (sets 2–5) | Start the `team` in another order, or make the goal harder |
| Test "depends on the seed" | A new effect rolls dice. Teach `steady` in `TrialFight` to remove it |

To close the whole mode, switch off the flag `COMBO_TRIALS`. A battle already running is still paid.

**Change a trial:** edit it in `Data/Trials.luau`, then the three commands above. Its name (24 characters), goal (56) and hints (21–130) have limits in the content test. Use only units in `Units.roster`.

**Add trials:** add a sixth set, not a ninth trial.
1. Write its list of drafts like `MASTER_LINKS` and add it at the end of `SETS` with `name`, `text`, `after`, `each`, `all`. Ids come from the position (`t6-01`), and `after` creates the unlock `TRIALS_6` by itself.
2. Change the numbers that are fixed on purpose: five sets, and 300 Gems in all (`tests/content` and `tests/meta`).
3. New cosmetics go in `Earned.luau` with the source `Combo Trials`, their look in `CosmeticLooks.luau`.
4. The left column of the screen shares its height among the sets by itself, but was only looked at with five: check that names and bars still fit (`drawSets` in `Screens/Trials/init.luau`).
5. Solve and test, then look at it: `lune run tools/ui/preview/render Trials rich device=phone params=trial:t6-01 out=<folder>`.
6. Update the table in the design doc.

Don't add a ninth trial to an old set: the set bonus is paid when the last unsolved trial of the set is solved, so players who had finished it would get the Gems a second time.

**Add a kind of goal:** a field in `Goal` (`Data/Trials.luau`), then `read`/`reach`/`meets` in `TrialFight`, how it is shown in `Screens/Trials/Goal.luau`, and a case in the content test. The solver needs nothing.

## Decisions
- **The order travels in the stage id**, `trial-t2-05-3124`, so trials use the same two battle requests as every mode.
- **No luck:** level 10 for all, seed 1, crit rate -1. Effects with a chance are removed, or kept only for the case that makes them sure (`sureVs`).
- **Order trials play themselves.** The server refuses moves that aren't Auto's, or a client could solve them with moves.
- **Trials count for nothing else** (wins, chases, combo records): the heroes are lent and a trial takes seconds, so quests would be farmed.
- **All eight trials of an open set are open**, so nobody gets stuck on one.
- The solver saves the solution with the most slack, so small balance changes don't break it.

## Touches
- **Saved:** `p.trials.solved[trialId]`. Never rename or reorder trials: `t1-01` to `t5-08` are saved ids.
- **Cosmetic ids:** `title_line_leader`, `trail_chalk_dust`, `frame_blackboard`, `title_puzzle_master`.
- **Flag** `COMBO_TRIALS` (on live). **Unlocks** `TRIALS`, `TRIALS_1` to `TRIALS_5`. **Counters** `TRIALS_SOLVED` (first time), `TRIAL_WINS` (every time); no quest uses them yet. **Analytics** `trial_start`, `trial_result`.
- **Battle screen:** [Modes.luau](../../src/client/Screens/Battle/Modes.luau) has three new optional fields any mode can use: `restart` (START OVER in the pause menu), `plain` (result without combo and chases), `follow` (own idea of winning, may end the battle early). `Battle/init.luau` and `Results.luau` read them.
- **Small edits elsewhere:**
  - `src/shared/Meta`: `init`, `Profile`, `Types`, `Counters`, `Flags`, `Domains/Ftue`, `Domains/Loadout` (the four looks are hidden while the flag is off); `Data/Cosmetics/Earned`.
  - `src/server`: `init.server`, `Lib/AnalyticsPlan`.
  - `src/client`: `Screens/init` (gate), `Screens/Stages/init` (button beside the tabs) and `Screens/Home/Hud` (tile), both replaced by the Modes page in [ux](./ux.md), which also moved the openings of the sets, `Screens/Profile/WayTo`, `App/Text` (`TRIAL_LOCKED`), `Battle/MoveText` ("only vs …" when a chance is 0), `Battle/Arenas/init` (trials use `Yard`), `UI/CosmeticLooks`.
  - Icon `TRIALS` in `tools/ui/draw_menu_icons.py`, which writes `UI/MenuIconData.luau`.
  - Test and preview servers: `tests/lib/BattleHost.luau`, `tools/ui/preview/Server.luau`.
  - Docs: design doc §3.6, `quests-and-onboarding.md`, `currency-and-sinks.md`.

## Checked
- `lune run tools/trial_check solve` after the rebalance of Gale Ronin, Tidebreaker, Limitless Frost and Shrine Tyrant and the new battle rules: all 40 solvable, the same solutions as before, Auto fails in all of sets 2–5.
- Since Tidebreaker also chases from Low Float, `t1-01` is about who stands first (Gale Ronin instead of the Medic), `t4-03` has Light Hawk instead of the Fox, and `t2-01` and `t5-06` start in another order.
- `lune run tests/run trials`: 32 passed.
- Renders of the page, hero window, battle and result on phone and desktop, the page on tablet.
- **Nobody has checked** it in Studio, on a real phone, or with players: whether the difficulty and hints feel right is a guess from the `share` numbers.

## Known problems and open questions
- **Least slack:** `t2-05`, `t5-07` and `t5-08` break when the team loses more than 10% ATK, `t1-03` and `t5-05` at more than 15%. Look at these first after a nerf. Fix: a little less enemy `hp`.
- **A unit taken out of `Units.roster`** makes the content test fail for its trials: swap the unit and solve again.
- **`t4-08` is too big to try completely**, so its share is a sample.
- Open: a trial with many `trial_start` and few solved `trial_result` needs a better hint. Nobody has set a limit for that yet.
