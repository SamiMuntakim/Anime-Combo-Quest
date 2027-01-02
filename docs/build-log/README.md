# Build Log

One file per piece of work, so anyone can see what changed, why, and how to fix or change it. The rules of the game live in the design docs; this folder says what was built and points there.

**Before you change a system, read its entry. When you change it, update the entry in the same commit.** A later piece of work gets a new file; add it to the table.

Everything still open, across all entries: [OPEN_ITEMS](../OPEN_ITEMS.md).

## Entries

| Entry | What | State |
|---|---|---|
| [progression](./progression.md) | Level cap to 80, awakening 4 and 5, Astral gear, pacing over ten chapters | Built headlessly |
| [guilds](./guilds.md) | Guilds, the weekly chest and the guild boss | Built headlessly |
| [scenes](./scenes.md) | Story scenes, replay log, texts of chapters 1 and 2 | Built headlessly |
| [mechanics](./mechanics.md) | Boss phases, battlefield rules, enemy hooks, Freeze, Sleep, Mark | Built headlessly |
| [liveops](./liveops.md) | Events, seasons, cosmetics, quests, check-in, codes | Built headlessly |
| [units](./units.md) | 12 upcoming units, rebalance of four live ones | Built headlessly, waits for art |
| [music](./music.md) | Songs for every world, new sounds | Never listened to, not uploaded |
| [trials](./trials.md) | Combo Trials, 40 puzzle fights | Built headlessly |
| [world3](./world3.md) | Chapter 3: Palebell Court | Built headlessly, borrowed enemy art |
| [world4](./world4.md) | Chapter 4: Midnight Railway | Built headlessly, borrowed enemy art |
| [world5](./world5.md) | Chapter 5: Cursebound Academy | Built headlessly, borrowed enemy art |
| [world6](./world6.md) | Chapter 6: The Last Rampart | Built headlessly, borrowed enemy art |
| [world7](./world7.md) | Chapter 7: Capeline City | Built headlessly, borrowed enemy art |
| [world8](./world8.md) | Chapter 8: Cloudpeak Tournament | Built headlessly, borrowed enemy art |
| [world9](./world9.md) | Chapter 9: Eclipse Keep | Built headlessly, borrowed enemy art |
| [world10](./world10.md) | Chapter 10: The Blank Page, with the credits | Built headlessly, borrowed enemy art |
| [endgame](./endgame.md) | 4 more raid bosses, 24 pets, waves from 61, gear sets | Built headlessly |
| [herostories](./herostories.md) | Hero Stories, 3 episodes for each of the 14 heroes | Built headlessly |
| [storyedit](./storyedit.md) | One editor over all ten chapters: continuity, voice, names | Texts only |
| [codereview](./codereview.md) | Review of the whole build: exploits, saves, replay. Fixes and open points | Done headlessly |
| [balance](./balance.md) | All 200 story stages against 12 teams, level and awakening costs, pacing | Simulated only |
| [battlelook](./battlelook.md) | Staging, layout and colours of every world's battles, photo tool | Seen in rendered pictures only |
| [ux](./ux.md) | Unlock ladder, MODES page, world picker, chapter finish, phone layouts | Seen in rendered pictures only |
| [loosends](./loosends.md) | Known problems closed: name plate, Season gate, music after scenes, SKIP and more | Built headlessly |
| [robloxcheck](./robloxcheck.md) | All code against Roblox's API; stricter fake Roblox; `tools/roblox_check` | Checked against the API dump, not in Studio |
| [performance](./performance.md) | Less drawing and memory, budgets, `tools/perf_report` | Never measured on a device |
| [codex](./codex.md) | The Codex: enemies, worlds, combat guide, reading goals | Built headlessly |
| [gauntlet](./gauntlet.md) | The Margins: runs with boons, events and bosses | Built headlessly |
| [plaza](./plaza.md) | Townsfolk, 41 errands, a street that grows with the story | Built headlessly, borrowed art |
| [pacing](./pacing.md) | Slower early chapters, second stars within reach | Simulated only |
| [playthrough](./playthrough.md) | A bot that plays the whole game; the bugs it found | Headless |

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
