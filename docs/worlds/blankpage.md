# The Blank Page (Chapter 10)

> **Status:** Built · **Story:** [story-bible.md](../01-gameplay/story-bible.md) · **Tricks:** [enemy-toolbox.md](../01-gameplay/enemy-toolbox.md) · **How it was built:** [world10.md](../build-log/world10.md)

## Place
A manga page nobody has drawn on yet, behind the white door of Eclipse Keep. Paper, pencil lines, panel borders to stand on, speech bubbles without words, a sea of ink. Colour comes from the player's side and spreads: the battle backdrop is painted on the left and still pencil on the right, the map is finished at the bottom and empty at the top, and the stages' `tint` goes from grey (10-1) to none (10-10).

## Feel in battle
The page fights back: it rubs out, frames, measures and corrects. From stage 4 on, rules of older worlds come back in new mixes.

## Crew
Ids are `blank_<key>`. Looks are borrowed ([Battle/Worlds/BlankPage.luau](../../src/client/Battle/Worlds/BlankPage.luau)): whatever is unfinished, the frames and the Editor are only grey; the things from the pencil case have one strong colour each.

| Key | Name | Element | Trick | Answer | Borrows |
|---|---|---|---|---|---|
| `sketch` | Doodle, Unfinished Sketch | Wind | Weak; on every 3rd turn it gets inked: Shield and 60% more ATK | Win before round 3 | Kip, no colour |
| `eraser` | Scrub, Eraser | Light | Its Attack rubs out 2 buffs | First; buff later | Boulder, pink |
| `border` | Gutter, Panel Border | Water | Every 2nd turn a Shield for its whole team | First | Dredge, no colour |
| `bubble` | Hush, Empty Speech Bubble | Water | 35%: puts someone to sleep for a turn | Spread out, Cleanse | Mistral, pale |
| `ruler` | Angle, Ruler | Fire | No hit takes more than a tenth of its HP. Hits the back row | Many hits: chain it | Bramble, see-through green |
| `extra` | Bob, Person In The Background | Wind | Can't be hurt while a friend stands | Last | Pip, beige |
| `tracer` | Tracy, Tracing Paper | Light | Once, gets a fallen friend up at 40% HP | First | Doc Brine, teal |
| `blot` | Splot, Spilled Ink | Dark | Poisons, and heals from it | Early, or Cleanse | Haze, ink blue |
| `redpen` | **Red Pen**, boss at 5 | Fire | Whoever ends a chain of 2 on it gets Attack Down | See below | Lord Umbra, red |
| `editor` | **The Editor**, boss at 10 | Light | Four drafts, each with a Shield and a new Skill | See below | Captain Rosa, black and white |

Red Pen is an "it". The Editor is "they".

## Stages

| # | Name | Enemies | Teaches |
|---|---|---|---|
| 1 | Pencil People | 4 Doodle | Be quick |
| 2 | Rub It Out | Scrub, Doodle, Scrub | Buffs don't last here |
| 3 | No Doors In Town | Gutter, Bob, Splot, Doodle | Who is last, who is first |
| 4 | No Repetition | Splot, Hush, Doodle, Hush | Battlefield **No Repetition**: a chain stops after 2 chases |
| 5 | **Red Pen** | Gutter, Red Pen, Doodle | The same rule, with a boss who punishes the 2nd chase |
| 6 | Lunch In The Margins | Bob, Tracy, Gutter | The breather. **Lunch Break**: everyone heals 5% every 2nd round (chapters 3, 6 and 8) |
| 7 | The Wrong Track | Hush, Angle, Doodle, Tracy | The weird one. **Wrong Track**: back rows bumped every 2nd round, naps every 3rd (both rules of chapter 4 at once) |
| 8 | The Ink Ocean | Splot, Angle, Splot, Scrub | **High Ink**: both front rows lose 6% every 2nd round (chapter 1's sea, chapter 2's ink) |
| 9 | The Big Splash Page | Angle, Gutter, Tracy, Splot | **Splash Page**: two chases each, and 20% more from the 3rd chase of a chain on (chapters 5, 6 and 8) |
| 10 | **The Editor** | Gutter, The Editor, Tracy | **Full Page**: the same rule, because everybody came |

### Red Pen
Silences one hero, hits the weakest one in round 2, and from half HP weakens everybody's Defense.
**Plan:** use the chains on Gutter and Doodle. On Red Pen, let the same hero always do the 2nd chase, or stop after one.

### The Editor
| Draft | From | Quotes | Skill |
|---|---|---|---|
| First | start | Redwake Harbor, Duskveil Village | *High Tide, Low Smoke*: hits everyone, then dodges one move |
| Second | 75% | Palebell Court, Midnight Railway, Cursebound Academy | *Filed, Late, Crossed Out*: one hero, with Silence |
| Third | 50% | The Last Rampart, Capeline City | *Over The Wall It Steps*: the front row, Defense Down. A Shield for the whole team, like the wall |
| Final | 30%, HP stops at the line | Cloudpeak Tournament, Eclipse Keep, the page itself | *Last Round, Black Sun*: everyone, with Burn. Two turns later *The End*, the biggest hit in the story |

**Plan:** Gutter first, then Tracy, or their Shields and second chances drag it out. Break each draft's Shield with small hits, keep an Ult for the Final Draft, and win or Shield up in the two turns before *The End*. Hard Mode is the same fight with stronger enemies.

## Scenes

| Where | What happens |
|---|---|
| Intro | The player's first fighter steps through the white door without Crease, but with Crease's tiny umbrella. The Editor asks them to wipe their feet |
| 1, before | A Doodle with half a nose: "They stopped drawing me right after the fist!" |
| 3, after | Bob is noticed for the first time. Rosa and Umbra arrive with a bucket of sea: a little paper bird asked them one question, and they bring the answer |
| 5, before and after | Red Pen corrects "ow". Judge Vesper objects, Madam Midnight draws the stop into her map |
| 7, after | Blot, Holdfast and Number One start colouring. Holdfast asks for his bowl. The Editor: "You are going over the edges." |
| 9, after | Master Zenith and the Last King. Zenith has found Holdfast's bowl. The Editor comes in person, with a face, and recognises the harbor. The last Link is on their desk |
| 10, before | Crease crashes in with the very first words of chapter 1, sees the umbrella, and delivers the letter to its writer. Crease went and asked all ten worlds whether they like being drawn; the noise is the answer |
| 10, after | "Stopping means a nap! Then the old pencil." The Editor lets "me and my friends" stand. Last line: "Page eleven. Still completely blank. Oh, isn't that wonderful?" |
| Then | The [credits](../../src/client/Screens/Stages/Credits.luau): ten bosses and what became of them, all heroes, the player's team, "Thank you for playing!" |

**For a chapter 11:** it is page eleven. The Editor draws again, Crease and friends hold the corners, all ten worlds are joined, and nobody is cutting the Chain any more.

## Places drawn
- Battle backdrop [blankpage.py](../../tools/ui/arenas/blankpage.py): harbor in full colour, village in blue, the train in ink wash with lamp light, a pencil castle, an empty panel with a pencil at work. The pencil and the ink move; flecks of paint rise. Stage 1 shows it almost grey, every stage gives it a tenth more of its colour, and 10-10 has all of it.
- Map [BlankPage.luau](../../src/client/Screens/Stages/Worlds/BlankPage.luau): one page in three rows, colour below, grey tone in the middle, pencil on top.

## When real sprites come
- **The Editor:** a long grey coat, ink on the fingers, a tired, kind face, a pen as long as a sword; no hat with a sign on it (the borrowed one has a pirate's). Colour could come into the coat with each draft. Needs an ULT clip: today `BLINK_STORM` and `BLACK_FLAME` stand in.
- **Red Pen:** thin and tall, a cap like a pen's, marks that stay in the air. A SKILL clip that writes on everybody.
- **Doodle** needs two looks: loose pencil lines, and clean ink while its Attack Up lasts.
- **Scrub:** a block of pink rubber with worn corners. **Gutter:** a frame carried like a shield. **Hush:** a bubble with three dots. **Angle:** a clear plastic triangle. **Tracy:** half see-through. **Splot:** a puddle that stands up. **Bob:** as plain as possible, slightly out of focus.
