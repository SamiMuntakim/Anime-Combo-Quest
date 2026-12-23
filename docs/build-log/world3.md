# World 3: Palebell Court

> **Date:** 2026-12-22 · **State:** built headlessly, looked at in renders, never run in Studio · **Design doc:** [worlds/palebellcourt.md](../worlds/palebellcourt.md)
>
> **Replaced since:** `hp`, `atk` and star goals were tuned again for twelve teams, so the win, star and round numbers below are old. See [balance](./balance.md).

## What it is
Chapter 3 with its ten stages, ten enemies, scenes, battle backdrop and map. It is the first chapter with battlefield rules, Marks and boss phases. Who does what and why is in the design doc; this page says where things are and how to change them.

## Where it lives
| File | What it does |
|---|---|
| [Data/Story/PalebellCourt.luau](../../src/shared/Data/Story/PalebellCourt.luau) | Stages, scenes, star goals, `field` rules, `hp` and `atk`. `EVENING_BELL` at the top is shared by 3-3 and 3-10 |
| [Data/Worlds/PalebellCourt.luau](../../src/shared/Data/Worlds/PalebellCourt.luau) | Eight mobs, two bosses, 17 moves |
| [Battle/Worlds/PalebellCourt.luau](../../src/client/Battle/Worlds/PalebellCourt.luau) | Borrowed sheets and colors, staging, a tip for every stage |
| [tools/ui/arenas/palebellcourt.py](../../tools/ui/arenas/palebellcourt.py) | Draws the backdrop [Arenas/PalebellCourt.luau](../../src/client/Battle/Arenas/PalebellCourt.luau) (generated) |
| [Screens/Stages/Worlds/PalebellCourt.luau](../../src/client/Screens/Stages/Worlds/PalebellCourt.luau) | The painted map |

## How to change it
**Balance.** Change `hp` and `atk` of a stage, never `power` or `level`. Then:
```sh
lune run tools/stage_check story    # and: hard
lune run tests/run meta/stages
```
`atk` is steep: at the power asked, 10 to 15% more of it can turn a stage won every time into one that is lost often.

**A boss step.** Vesper's three Skills are `palebell_judge_skill`, `_open` and `_ring`, Moth's two are `palebell_clerk_skill` and `_overtime`. The passive's `phases` name them. Both bosses' lines and what they do are in the mob file; the tests in `content/toolbox` check spelling.

**The bell.** Edit `EVENING_BELL` once. A pulse with another rule needs another `id`.

**Colors.** `standIns` in the look file: hue in degrees, saturation, value. Don't give Toll a blue vest: the starter Iron Monk is the same sheet in blue.

**The backdrop.** Edit the Python file, then `python tools/ui/draw_arenas.py PalebellCourt out=<folder>` and `lune run tests/run content/arenas`. In battle the top 43 rows are cut off and the round counter covers the middle down to about row 90, so what makes the place recognizable has to stand beside that.

**The map.** In art pixels, the free spots between the stones are the belfry at x 55 to 78, the rows between the two lines of stages (y 114 to 127), and the archives at y 60 to 82.

## Decisions
- **One new tool at a time:** Mark (2), battlefield (3), a small phase (4), then the first boss. Sleep waits until 8.
- **Mark works both ways.** Mobs have no Chase, so a Mark from Tamp alone would do nothing. Rook's `damageVsStatus` makes stamps count, and the bell marks enemies too, for the player's chases.
- **The bell rings every 2nd round**, not every 3rd: fights last about six rounds, and it should be heard three times.
- **Vesper's Chase needs Lark.** Only `palebell_officer_release` knocks back in 3-10, so beating Lark first is a plan a player can find.
- **Moth borrows `redwake_headsman`, not `duskveil_cleaver`:** in any color the second looked like Old Cleaver, the boss just before.
- **Phase and pulse names have no "!"**, because the screen adds one.
- **Third stars** are Chases and Rounds, and one Combo on the breather. The starter team on Auto always lands exactly 9 hits here, so Combo goals are either always or never met.
- **No pronouns** for the people of the court.

## Touches
- `tools/ui/draw_arenas.py`: `"PalebellCourt"` added to `NAMES`.
- [environments-and-hub.md](../02-visuals-and-audio/environments-and-hub.md) §3.3: one table row for the backdrop.
- Rewards: `power`, `level` and all resources and gear are unchanged. The normal chests now also give `frame_palebell_court` (20 stars), `title_palebell_court` and `skin_jade_empress_palebell` (27 stars).
- Ids to keep: everything starting with `palebell_`. Battlefields: `palebell_evening_bell`, `palebell_tea_break`, `palebell_now_serving`.
- Saved profile fields: none. Flags: none.

## Checked
On 2026-12-22, while others were editing the same folder:
- `lune run tests/run meta/stages`: 33 passed, with the fairness test for all chapters. `client/battle`: 23 passed. `client/stages`: 11 passed. `story`: 29 passed, with every line drawn on a phone.
- `lune run tests/run content/`: 241 passed, 2 failed, neither about this world: `rampart_stomper` borrows a raid boss's sheet, and the list of places that may pay gems was being changed.
- `stylua --check`, `selene` and `luau-lsp analyze`: clean for the four Luau files written by hand.
- The starter team on Auto at the power asked, 60 battles each: 96 to 100% wins in Normal, 93 to 100% in Hard Mode, 5.0 to 7.3 rounds. At 75% of the power: 0% everywhere (20 battles). The third star comes in 48 to 90% (Normal, apart from 3-6) and 41 to 90% (Hard Mode).
- In 100 battles of 3-10, both of Vesper's steps came every time, the bell rang 3.2 times and Vesper chased once on average.
- Backdrop: 51,643 characters, 48 colors, 1,044 KB. Measured behind and under the fighters it has less contrast than the lantern quarter.
- Looked at: battles 3-5, 3-7, 3-8, 3-9 and 3-10 on desktop, the start of 3-5 on a phone, the map on both, two scenes. *Open Verdict* was never caught in a picture.

Nobody has checked: Roblox Studio, a real phone, real players, sound.

## Known problems and open questions
- **The art is borrowed.** Rook's hood shows a pirate's skull, Moth carries an axe instead of a stamp. The list to redraw is in the design doc.
- **The stage page hides a stage's `text` where there is a battlefield rule** (3-3, 3-6, 3-8, 3-10): it shows the rule instead. That is how `Screens/Stages/Detail` works; the tip in battle says what matters.
- **Third stars outside 40 to 90%** at the power asked: 3-6 98% (the breather, on purpose).
- **Other teams were only sampled** (30 battles, before the last small changes). Jade Empress, Gale Ronin, Shrine Tyrant and Crimson Crow won 46 to 99% per stage; Black Wolf, Lightning Avenger, Yellow Flash and Tidebreaker, who have no healer, 46 to 99% in 3-3 to 3-10. Weak spots were 3-3 and 3-8 for the first, 3-6 for the second.
- The Duskveil mobs run up now, and the toolbox's example names have lost their "!": see [battlelook](./battlelook.md).
