# Story Edit: Ten Chapters by One Hand

> **Date:** 2026-12-22 · **State:** texts only, built headlessly, not checked in Studio · **Design doc:** [story-bible.md, Continuity](../01-gameplay/story-bible.md#continuity)

## What it is
Nine writers wrote the ten chapters in parallel. This pass read everything from first to last and made it one story: links between chapters, objects that come back, one spelling, names that belong to nobody else, and trick texts that match the effect lists. No number, id or rule was changed.

## Where it lives
| File | What changed |
|---|---|
| [Data/Story](../../src/shared/Data/Story) | Scenes, some stage names and lines, chapters 1 to 10 |
| [Data/Worlds](../../src/shared/Data/Worlds) | Trick texts and names, all worlds but Capeline City |
| [Battle/Worlds](../../src/client/Battle/Worlds) | Tips of `s4-03`, `s5-01`, `s9-03`, `s9-05` |
| [Credits.luau](../../src/client/Screens/Stages/Credits.luau) | The lines of chapters 1, 9 and 10 |
| [Mobs.luau](../../src/shared/Data/Mobs.luau), [MobMoves.luau](../../src/shared/Data/MobMoves.luau) | Two names and a title, see below |

## How to change it
1. Read the tables in the bible's Continuity section first. A planted object or a Link count is in more than one chapter.
2. Change the line and the table together.
3. `lune run tests/run content/story`, then `lune run tests/run client/story` (draws every line on a phone) and `lune run tests/run client/credits`.

## Decisions
- **Hand-overs:** Umbra's letter has a stamp (to chapter 3); the suitcase of 4-10 is opened in 5-10 and gives Pemberton the name back. Before, chapter 2 pointed nowhere and nobody opened the suitcase.
- **The tiny umbrella** goes from 5-6 through 8, 9-9 (left behind) and the intro of 10 to 10-10.
- **Crease went to ask all ten worlds.** It explains the absence, why everyone comes, and what the answer to the letter is. In 10-3 a paper bird has flown into Umbra's door.
- **Low point (6-10):** a snip, the Link is dust, Holdfast gives his soup away, Crease has no words.
- **Last scene:** the Editor lets "me and my friends" stand, the grammar they corrected in 5-9. Two lines about a bad drawing and a pen went for it.
- **Link count** is now said aloud: "five and a half" in 7-1, seven in 7-10, the ninth in 9-10, the last on the Editor's desk.
- **American spelling** in all texts players read.
- **"Every chase counts by itself"** replaced "many small hits" for `damageCap` tricks (Tiny, Fluffo, Angle). The cap is per move, so a move with many hits doesn't get around it.

### Names changed (ids are the same)
| Was | Is | Why |
|---|---|---|
| Knuckles (`redwake_brute`) | Thump | A game character's name |
| Iron Fist (his Attack) | Barrel Punch | A comic hero's name |
| Comet Punch (Comet's Ult) | And Now, The Punch | An attack in a monster game |
| Case Closed (Vesper's Chase) | Filed Under Ouch | The title of a detective manga |
| The Executioner (1-5), Elite Executioner (Cinder) | One Swing, Elite Axe Master | Too grim |
| Nod (`railway_hunter`) | Snooze | Next to Nodd in chapter 5 |
| Glimmer, Lamplighter (`railway_lamp`) | Flint, Lamp Carrier | Next to Glim, Lamplighter, in chapter 3 |
| Whistle (`rampart_kettle`) | Puff | Lark's sword is called Whistle |
| Return To Sender (Carbon's trick) | Right Back At You | Baron Boomerang has the same name |

Read and left alone: Hero Stories. They fit, and none mentions the thread.

## Touches
- **Small edits elsewhere:** the stage title in [client/story.spec](../../tests/client/story.spec.luau) and in a comment in [Info.luau](../../src/client/Screens/Stages/Info.luau); names in [roster-and-kits.md](../01-gameplay/roster-and-kits.md), [liveops-calendar.md](../04-economy-and-liveops/liveops-calendar.md) and [world4.md](./world4.md); scenes and names in the [world pages](../worlds) of chapters 3 to 10.
- **Saved profile, ids, flags:** nothing.

## Checked
`lune run tests/run <name>`: `content/` 258 passed, `client/story` 11, `client/credits` 5, `client/stages` 12, `client/toolbox` 6. `selene`, `stylua --check` and `luau-lsp` report nothing in the files above. The stage panels of 3-10, 4-5 and 9-10 were looked at as phone pictures. `client/battle` first had 11 failures while other files were being edited (`tests/server/trials.spec` could not load); run again without a change here, 30 passed.

**Nobody has checked:** the texts with children, Studio, a real phone.

## Known problems and open questions
- **Two fighters were called Echo:** the raid one, Lady Lullaby's backup singer in `Data/Raids`, is now Harmony.
- **Black Wolf** speaks in 9-6 although he may be in the player's team. The scene has no `LEAD` line, so he never talks to himself.
