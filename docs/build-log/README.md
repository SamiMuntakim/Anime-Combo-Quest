# Build Log

One file per piece of work, so anyone can see what changed, why, and how to fix or change it. The rules of the game live in the design docs; this folder says what was built and points there.

**Before you change a system, read its entry. When you change it, update the entry in the same commit.** A later piece of work gets a new file; add it to the table.

## Entries

| Entry | What | State |
|---|---|---|
| [progression](./progression.md) | Level cap to 80, awakening 4 and 5, Astral gear, pacing over ten chapters | Built headlessly |
| [scenes](./scenes.md) | Story scenes, replay log, texts of chapters 1 and 2 | Built headlessly |
| [mechanics](./mechanics.md) | Boss phases, battlefield rules, enemy hooks, Freeze, Sleep, Mark | Built headlessly |
| [liveops](./liveops.md) | Events, seasons, cosmetics, quests, check-in, codes | Built headlessly |
| [units](./units.md) | 12 upcoming units, rebalance of four live ones | Built headlessly, waits for art |
| [music](./music.md) | Songs for every world, new sounds | Never listened to, not uploaded |
| [trials](./trials.md) | Combo Trials, 40 puzzle fights | Built headlessly |

## Template

```md
# <Title>

> **Date:** · **State:** built headlessly / checked in Studio · **Design doc:** link

## What it is
Two or three sentences for someone who has never seen it.

## Where it lives
| File | What it does |

## How to change it
The usual changes, step by step, with the command that checks each one.

## Decisions
What was chosen and why, and what was rejected. Say which earlier rule or number it replaces.

## Touches
Other systems it reads or changes, saved profile fields, ids that must never change, flags.

## Checked
Commands and results. Say what nobody has checked.

## Known problems and open questions
Symptom, where to look, suggested fix.
```
