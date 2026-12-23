# Story Scenes

> **Date:** 2026-12-22 · **State:** built headlessly, not checked in Studio · **Design doc:** [story-bible.md](../01-gameplay/story-bible.md)

## What it is
Short talks between the player's team, Crease the paper crane and the enemies. They play when a chapter is first opened, before the first try at a stage and after its first win. Every one can be skipped, switched off and watched again. The player and the rules are done for all chapters; texts were written for chapters 1 and 2.

## Where it lives
| File | What it does |
|---|---|
| [Data/Scenes.luau](../../src/shared/Data/Scenes.luau) | Types (`Line`, `Scene`, `StageScenes`), known moods, sides and songs, limits |
| [RedwakeHarbor.luau](../../src/shared/Data/Story/RedwakeHarbor.luau), [DuskveilVillage.luau](../../src/shared/Data/Story/DuskveilVillage.luau) | The texts: `intro` of the world, `scenes` of a stage |
| [Data/Stages.luau](../../src/shared/Data/Stages.luau) | Copies them to `StageDef.scenes` and `Chapter.intro`; Hard Mode gets none |
| [Domains/Story.luau](../../src/shared/Meta/Domains/Story.luau) | Which scene is due, the log, and the action `Story.saw` |
| [App/Story.luau](../../src/client/App/Story.luau) | Plays a due scene once and reports it |
| [UI/Dialogue](../../src/client/UI/Dialogue/init.luau), [Cast.luau](../../src/client/UI/Dialogue/Cast.luau) | The player (bars, box, typing, SKIP) and the speakers (places, voices, the Editor's drawing) |
| [StoryLog.luau](../../src/client/Screens/Stages/StoryLog.luau) | The SCENES button on the map and its window |
| [content](../../tests/content/story.spec.luau), [meta](../../tests/meta/story.spec.luau), [client](../../tests/client/story.spec.luau) | Tests of the texts, the rules and the screens |

## How to change it
Check everything with `lune run tests/run story`.

- **Write or change a scene:** follow [Writing a scene](../01-gameplay/story-bible.md#writing-a-scene). The test names the stage and line that breaks a rule.
- **Add a speaker who is no mob, unit or raid boss:** add the name to `CAST` in `Data/Scenes`, then name, colour and pitch in `Cast.voice` and a picture in `Cast.enter`.
- **Add a mood:** `Mood` and `MOODS` in `Data/Scenes`, size and colour in `LOOK` in `UI/Dialogue`, movement in `speak` in `Cast`.
- **Speed, sizes, places:** constants at the top of `UI/Dialogue/init` (`LETTERS_PER_SECOND` 48, `BOX`, `TOP`, `BOTTOM`) and `Cast` (`SPOT`, `FLY`, `SCALE`). Keep scales at halves so pixels stay even.
- **Block a word:** `BLOCKED` (whole words) or `PHRASES` in `tests/content/story.spec.luau`.
- **More than 49 stages in a chapter:** a scene's place is chapter × 100 + stage × 2, so change `mark` in `Domains/Story`, with a migration.

## Decisions
- **One number in the save.** The story only goes forward, so `story.scene` holds the furthest scene seen. A list of ids was rejected: it grows and says nothing more.
- **`after` plays ahead of the results,** over the arena with the winners still standing. The win is sent to the server meanwhile, so leaving in the middle loses nothing.
- **Straight from the last boss** (NEXT STAGE), the new chapter's `intro` plays together with the first stage's `before`, because the map was never opened.
- **Not shown:** in the prologue, Hard Mode, waves, events and Auto Repeat, on a retry, or on a stage that was won before scenes existed.
- **At most 3 lines before stage 1-3 is fought,** all in the intro of chapter 1. That is why 1-1 and 1-2 are silent.
- **Switched off means not marked as seen.** Someone who turns scenes on later gets the ones from there on.
- **SKIP, Backspace and gamepad B end the whole scene.** A tap or Space finishes the line, then goes on. A tap within 0.15 s after a line finished by itself is ignored.
- **Music:** a scene plays the soft song; `music = "tense"` in `scenes` gives `before` the other. Used at 1-10 and 2-10.

## Touches
- **Save:** new `story.scene` (default 0) and `settings.storyScenes` (default true), in [Profile.luau](../../src/shared/Meta/Profile.luau) and [Types.luau](../../src/shared/Meta/Types.luau). Old saves get the defaults; no migration.
- **Never change:** the order numbers behind `story.scene`; scene ids `1:intro`, `s1-05:before`, `s1-05:after` (analytics).
- **Analytics:** one event per scene, `story_scene`, with `scene` and `skipped`. No change to `AnalyticsPlan` was needed.
- **Flags:** none.
- **Small edits in shared files:**
  - [Meta/init.luau](../../src/shared/Meta/init.luau): domain `Story`. [Loadout.luau](../../src/shared/Meta/Domains/Loadout.luau): setting `storyScenes`.
  - [Settings.luau](../../src/client/Screens/Settings.luau): the row "Story scenes". [UI/init.luau](../../src/client/UI/init.luau): `Kit.dialogue`.
  - [Battle/init.luau](../../src/client/Screens/Battle/init.luau): plays the scenes. `send` was split from `payOut`, and `fought` replaces `results` in the check that gives up a ticket on leaving. It also plays `chapter` on the first win of a chapter's last stage.
  - [Stages/init.luau](../../src/client/Screens/Stages/init.luau): the intro. [Map.luau](../../src/client/Screens/Stages/Map.luau): the SCENES button.
  - [SoundIds.luau](../../src/client/Battle/SoundIds.luau), [make_sounds.py](../../tools/sound/make_sounds.py): the sound `talk`. `scene`, `page`, `chapter` and `Music.scene` are from [music.md](./music.md).
  - [battle.spec](../../tests/client/battle.spec.luau) and [stages.spec](../../tests/client/stages.spec.luau): scenes are switched off for players who would meet one, since those tests are about other things.

## Checked
`lune run tests/run <name>`: `story` 28 passed, `client/stages` 11, `client/settings` 7, `client/ambience` 14, `client/hub` 13, `client/app` 12, `client/kit` 16, `content/arenas` 19, `meta/core` 13, `meta/ftue` 5, `loadout` 7, `server/lib` 14, `server/services` 22. `client/battle`: 22 passed, 1 failed ("hundreds of battles", no event stage was open in its player's date while the event calendar was being changed; it doesn't touch scenes). `luau-lsp` and `selene` are clean for the files above.

Pictures of scenes, the map, the log and Settings were rendered on a desktop and a notched phone and looked at. The client test draws every line of every chapter on the phone and looks for text that doesn't fit.

**Nobody has checked:** a real device or Studio, a gamepad, how the typing and the songs sound and feel, or the texts with children.

## Known problems and open questions
- **A scene comes back after a rejoin.** `Story.saw` is sent 1 s after a scene and tried 4 times. Leaving the game sooner loses it, and the scene plays once more. Look at `report` in `App/Story`.
- **Preview pictures always show whole lines.** The preview doesn't draw part of a text (`MaxVisibleGraphemes`), so look at the typing in Studio.
- **The Editor's drawing** is for chapters 5 to 9. Once chapter 10 has a mob for the Editor, use its id as `who` there.
- **The name plate says "The Editor" from the first line.** If a chapter wants an unknown voice, `Cast.voice` needs another speaker with "???".
