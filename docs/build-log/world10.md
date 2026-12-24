# Chapter 10: The Blank Page, and the Credits

> **Date:** 2026-12-22 · **State:** built headlessly, not checked in Studio · **Design doc:** [worlds/blankpage.md](../worlds/blankpage.md)
>
> **Replaced since:** `hp`, `atk` and star goals were tuned again for many teams, and `power`, enemy levels and repeat rewards were raised, so the numbers for those below are old. See [balance](./balance.md) and, for what counts now, [pacing](./pacing.md).

## What it is
The last chapter: ten stages, eight normal enemies, two bosses (Red Pen, and the Editor as the final boss), scenes, a battle backdrop and a map. After the first win of 10-10 a short credits show plays; the story log can play it again.

## Where it lives
| File | What it does |
|---|---|
| [Data/Story/BlankPage.luau](../../src/shared/Data/Story/BlankPage.luau) | Names, texts, scenes, battlefield rules, star goals, `hp` and `atk`, chest cosmetics |
| [Data/Worlds/BlankPage.luau](../../src/shared/Data/Worlds/BlankPage.luau) | The crew, its passives, the Editor's four drafts, all moves |
| [Battle/Worlds/BlankPage.luau](../../src/client/Battle/Worlds/BlankPage.luau) | Borrowed sheets and colours, staging, tips |
| [blankpage.py](../../tools/ui/arenas/blankpage.py) → [Arenas/BlankPage.luau](../../src/client/Battle/Arenas/BlankPage.luau) | The backdrop (generated, 36 K characters, 1.4 MB of image memory) |
| [Stages/Worlds/BlankPage.luau](../../src/client/Screens/Stages/Worlds/BlankPage.luau) | The map |
| [Screens/Stages/Credits.luau](../../src/client/Screens/Stages/Credits.luau) | The credits. `Credits.play()` yields until they are over |
| [credits.spec.luau](../../tests/client/credits.spec.luau) | Their tests |

## How to change it
- **Difficulty:** change `hp` and `atk` of the stage (`hard.stages` for Hard Mode), then `lune run tools/stage_check story` (and `hard`) and `lune run tests/run meta/stages`. Some stages have an edge: a few percent more ATK lose a hero one round earlier and the win rate drops from 98% to 45% (10-2, 10-8, 10-10, h10-10). Try 4% to each side of a new number.
- **The Editor:** drafts are `phases` in the passive, one Skill each. `blank_editor_ult2` (*The End*) has `initialCooldown = 2`: that is the warning the player gets.
- **Backdrop:** edit `blankpage.py`, then from `tools/ui`: `python draw_arenas.py BlankPage out=<folder>`. A 4th frame would go over the memory limit in `content/arenas`.
- **Credits:** what became of each boss and its colour are in `WORLDS`, by chapter; seconds, speed and spacing are the constants below it. The bosses come from the stage data. A chapter 11 needs a line in `WORLDS` and a new `Credits.STAGE`. Check: `lune run tests/run client/credits`.

## Decisions
- **Seven stages have a battlefield rule,** more than the 2 to 4 of the other worlds: older rules coming back is this chapter's idea. Each is the simple form of rules met before.
- **The Full Page rule (two chases each) helps only the player:** nobody in this crew can chase.
- **The Editor speaks as `EDITOR` until 10-7** and as `blank_editor` from the end of 10-9 on. Both have the same name, plate and voice.
- **Letter:** the Editor reads the first two sentences of the letter in [eclipsekeep.md](../worlds/eclipsekeep.md#the-letter), word for word. If it changes there, change `s10-10` `before`.
- **Crease is silent until 10-10,** where their first words repeat the first line of chapter 1.
- **Credits play only behind a scene that is new:** not with story scenes switched off, in a repeat run, or after a second win. Leaving loses no reward, because the win is sent before the last scene starts.
- **Credits have no profile field.** The log opens them when 10-10 has a star.
- **Heroes in the credits are made when they come into sight** and destroyed behind it, because a phone can't hold all sheets.
- **`Splot`, not Blot:** the Cursebound headmaster is called Blot, and that academy's curses are Smudges.

## Touches
- **Ids that must not change:** the ten `blank_*` mobs, `s10-10`.
- **Chests:** `frame_blank_page` at 20 stars, `title_blank_page` and `skin_yellow_flash_blank_page` at 27.
- **Small edits in shared files:**
  - [Battle/init.luau](../../src/client/Screens/Battle/init.luau): after the last scene, `Credits.play()` when the stage is `Credits.STAGE`.
  - [StoryLog.luau](../../src/client/Screens/Stages/StoryLog.luau): one more card, "Everybody, one more time", in the last chapter.
  - [Dialogue/Cast.luau](../../src/client/UI/Dialogue/Cast.luau): `blank_editor` has the Editor's plate and voice.
  - [draw_arenas.py](../../tools/ui/draw_arenas.py): `BlankPage` in `NAMES`.
  - [story-bible.md](../01-gameplay/story-bible.md): who the Editor is in `who`.
- **Speakers from other chapters:** `redwake_captain`, `duskveil_umbra`, `palebell_judge`, `railway_conductor`, `cursebound_headmaster`, `rampart_commander`, `capeline_first`, `cloudpeak_master`, `eclipse_king`. Renaming one breaks a scene here.
- **Saved profile, flags, sounds:** nothing new. The credits use the soft scene song and the cues `page` and `chapter`.

## Checked
- Every stage with the starters on Auto, 100 battles each: 96–100% wins at the asked power and 0–31% at 75% of it; Hard Mode 89–100% and 0–10%. Fights last 5.1 to 8.9 rounds. Third star: 35–98% (Hard 38–93%). The lowest is *Chase 5 times* against the Editor, the highest the 9-hit combo of 10-2.
- The Editor reached all four drafts in 60 of 60 battles, on average in rounds 4, 5 and 6; *The End* was cast in about half.
- `lune run tests/run <name>`: `client/credits` 5 passed, `client/story` 11, `client/stages` 12. `content/`: 257 passed, 1 failed (`herostories`, another task's field name).
- `client/battle` 23 passed, `meta/stages` 33 passed (all ten chapters fair).
- `luau-lsp`, `selene` and `stylua` report nothing in the files above.
- Looked at as pictures: the backdrop, stages 1, 3, 5, 6, 8 and 10 in battle, both bosses' Skills and Ults (without the Editor's Second Draft), the map (desktop and phone), four lines of the scenes, every kind of credits page (desktop and phone).

**Nobody has checked:** Studio, a real phone, a gamepad, sound, reading by children. The Second Draft Skill and *The End* have been looked at since: [battlelook](./battlelook.md).

## Known problems and open questions
- **Red Pen and the Last King** borrow the same sheet: he is all red, the King black and gold. They never meet.
- **The Editor's borrowed hat** has the pirates' sign on it, in grey. It goes with the real sprite.
- **The backdrop gains colour stage by stage** through its palette (`Arenas.color`, [battlelook](./battlelook.md)).
- **The starters can't use the long chains** of 10-9 and 10-10: in a chain each of them finds at most a few launches. Teams that relaunch profit much more, so those stages may be easy for them.
