# Enemy Mechanics: Phases, Battlefield Rules, New Statuses

> **Date:** 2026-12-22 · **State:** built headlessly, not checked in Studio · **Design doc:** [enemy-toolbox.md](../01-gameplay/enemy-toolbox.md)

## What it is
Enemies can have tricks, bosses can change halfway, and a stage can have a rule of its own. All of it is data: the battle, the server's replay, Auto, the forecast and the fight screen read the same fields. Every field, its exact timing and measured numbers are in the design doc, not here.

## Where it lives
| File | What it does |
|---|---|
| [Types.luau](../../src/shared/BattleSim/Types.luau) | `PhaseDef`, `PassiveDef`, `FieldDef`, new scopes and statuses |
| [Reactions.luau](../../src/shared/BattleSim/Reactions.luau) | After a move and its chain: `onAllyDefeated`, `onStatusReceived`, phases. Also `onChained`, `onTurns`, `reviveAlly` |
| [Field.luau](../../src/shared/BattleSim/Field.luau) | Battlefield stats and pulses |
| [Phases.luau](../../src/shared/BattleSim/Phases.luau) | Turns a phase's move ids into moves before the battle |
| [Effects.luau](../../src/shared/BattleSim/Effects.luau) | `damageCap`, `protects`, `immuneWhile`, `holds`, ending Freeze, Sleep and Mark |
| [Statuses.luau](../../src/shared/BattleSim/Statuses.luau), [Config.luau](../../src/shared/BattleSim/Config.luau) | Cleanse order, durations, `MARK_BONUS` 0.4, `SHATTER_BONUS` 0.5, `SLEEP_DURATION` 2 |
| [AI.luau](../../src/shared/BattleSim/AI.luau) | `timing()`: how Auto treats sleepers, ice, Marks and protected enemies |
| [Player.luau](../../src/client/Battle/Player.luau) | Plays the new events: words, effects, sounds |
| [Hud.luau](../../src/client/Battle/Hud.luau), [Controls.luau](../../src/client/Battle/Controls.luau) | Battlefield chip and card; the locked Ult ("R3") and forecast tags |
| [StatusFx.luau](../../src/client/Battle/StatusFx.luau), [StatusTips.luau](../../src/client/Battle/StatusTips.luau), [MoveText.luau](../../src/client/Battle/MoveText.luau), [Theme.luau](../../src/client/Battle/Theme.luau) | Looks, tips and move descriptions |
| [ToolboxRules.luau](../../tests/lib/ToolboxRules.luau) | Finds mistakes in passives, phases and battlefield rules |
| [Toolbox.luau](../../tests/lib/Toolbox.luau) | Makes random passives and rules for the fuzz tests |

## How to change it
**Give a boss a trick or a stage a rule:** copy an example from the design doc, then `lune run tests/run content/toolbox` and `lune run tools/stage_check story`.

**Add a passive hook:**
1. Add the field to `PassiveDef` in `Types.luau`, and run it from `Reactions.luau` or `Effects.luau` with `Effects.runPassive`.
2. Add its name to `PASSIVE` in `ToolboxRules.luau` (and to `OWN` if `TARGETS` is the unit itself), and make `Toolbox.luau` roll it.
3. Add a section with a `lua` example to the design doc.
4. Check: `lune run tests/run battlesim`, `lune run tests/run content/toolbox`.

**Add a status:** `Types.luau`, the lists in `Statuses.luau`, `Theme.STATUS`, `StatusTips.luau`, `StatusFx.luau`, an icon in [draw_icons.py](../../tools/ui/draw_icons.py) (writes `IconData.luau`), [CONTRACTS.md](../CONTRACTS.md) §1.2, and the icon list in [data.spec.luau](../../tests/content/data.spec.luau). Check: `battlesim`, `client/toolbox`, `content/data`.

**Change a sound:** `Player.handle` names the cue, [SoundIds.luau](../../src/client/Battle/SoundIds.luau) holds it.

| Event | Cue |
|---|---|
| `PHASE_STARTED` | `phase` |
| `FIELD_TRIGGERED` | `field` |
| `UNIT_REVIVED` | `revive` |
| `STATUS_BROKEN`, Freeze | `shatter` |
| `STATUS_BROKEN`, Mark | `crit` |
| `STATUS_BROKEN`, Sleep | none |
| `STATUS_APPLIED` of Freeze, Sleep, Mark | `freeze`, `sleep`, `mark` |

## Decisions
- **Phases begin after the chain, and damage past the line counts.** Stopping HP at the line always would waste long chains, so that is opt-in (`holds`).
- **One immunity for Stun, Charm, Freeze and Sleep.** Losing a turn to any of them blocks all four for 1 turn. Before, only Stun and Charm shared it.
- **Battlefield pulses come from a stand-in caster** of the target's own element, so nobody has an edge. Their damage should use `scale = "MAX_HP"`.
- **Phase moves are ids in data.** BattleSim never reads content; `Snapshot` and `Raids` look them up with `Phases.resolve`.
- **What passives, phases and the battlefield do can't be dodged and launches nobody**, as passives did before.

## Touches
- Small edits in shared files: [Snapshot.luau](../../src/shared/Content/Snapshot.luau) and [Raids.luau](../../src/shared/Data/Raids.luau) (`Phases.resolve`), [Data/Stages.luau](../../src/shared/Data/Stages.luau) (`field` on `StageDef`; Hard Mode copies it), [Domains/Stages.luau](../../src/shared/Meta/Domains/Stages.luau) (`field` in the ticket's options), [Ladder.luau](../../tests/lib/Ladder.luau) (passes `field`), [Detail.luau](../../src/client/Screens/Stages/Detail.luau) (the rule and enemy tricks), [Mobs.luau](../../src/shared/Data/Mobs.luau) (header comment), [data.spec.luau](../../tests/content/data.spec.luau) (icon list), [CONTRACTS.md](../CONTRACTS.md) §1.2 and §3, [OVERVIEW.md](../01-gameplay/OVERVIEW.md) (one table row).
- Also changed in the engine and client: `Chains`, `Query`, `Targeting`, `Turn`, `Pets`; `Actor`, `BattleStats`, `IconData`.
- Fixed on the way in `Player.luau`: a guardian's shown Shield didn't go down when it took a hit, and HP or Shield gained between two hits of a move showed old values.
- Saved profile fields: none. Flags: none.
- Ids to keep: `FREEZE`, `SLEEP`, `MARK`, and the event names in CONTRACTS.md §3.

## Checked
On 2026-12-22, while others were editing the same folder:
- `lune run tests/run battlesim`: 156 passed. Includes 600 random battles with random tricks and rules.
- `lune run tests/run client/toolbox`: 6 passed, also after the sounds were wired. It plays every new event, but doesn't assert which sound is played.
- `lune run tests/run content/toolbox`: 5 passed. `content/data`: 8 passed. `content/arenas`: 19 passed.
- `lune run tests/run client/battle`: 22 passed, 1 failed (see below).
- Old engine against new: 4,000 battles without the new fields, identical logs (526,874 events). `tools/sim_matrix 4000 1 all` gave the same output with both. The comparison scripts were scratch files and aren't in the repo.
- Preview pictures of phases, a battlefield pulse, a blocked hit, broken Freeze and Sleep, and the stage page on desktop and phone.

Nobody has checked: Roblox Studio, a real phone, how the sounds sound, the revive animation (no picture).

## Known problems and open questions
- **`client/battle`, "hundreds of battles come out the same on the server"** fails at line 138: no event stage could be begun. Its clock is `MetaFixtures.NOW`, 2027-01-02 ([MetaFixtures.luau](../../tests/lib/MetaFixtures.luau)), but the first event in [Data/Events.luau](../../src/shared/Data/Events.luau) now starts 2027-03-03. The replays all match. Suggested fix: set that test's clock inside an event.
- **`client/stages`, "event stages show only while an event runs"** fails at line 141: it looks for "SNOW LANTERN FESTIVAL", which isn't the event on at that clock any more. Suggested fix: take the name from the data.
- **Numbers come from one stage.** The design doc's table is stage 2-10 with the starter team on Auto. Measure each new boss with `tools/stage_check`.
- **`onChained` with 3 chases almost never happened** against the starter team. Ask for 2.
- **Sounds are stand-ins** until their ids are filled in `SoundIds.luau`.
