# Townsfolk and Errands

Who lives on the plaza, what they say, and the small jobs they give. Data: `src/shared/Data/Townsfolk/`, one file a person. Rules: `src/shared/Meta/Domains/Town.luau`. The street itself: [environments-and-hub](../02-visuals-and-audio/environments-and-hub.md).

## The rules

- **Crease comes first** (after Stage 1-3). After that, the boss of every chapter brings one person and a piece of their world. Crease is away from the win of 9-9 until the win of 10-10, as in the story.
- **Never an interruption.** Nobody speaks before the player taps them. A sign over the head says what there is: gift = a reward, smile = something new, scroll = an errand. No sign: they only have small talk.
- **Everyone has something new after every chapter** from the moment they live here. Talks are heard in story order, once each.
- **Errands** come one at a time per person. They count from the moment they are taken, except goals with `best`, which look at the best ever. The last one of a person gives a title.
- **Pay is modest:** Gold, unit XP, Shards, Ore. Never Gems. All 41 together: 59,200 Gold, 14,100 XP, 135 Shards, 450 Ore.
- Everything is also in the TOWN tab of the quests, for players who don't want to walk.

| Person | Id | Moves in after | Errands | Title |
|---|---|---|---|---|
| Crease | `crease` | 1-3 | 3 | Friend of the Crane |
| Doc Brine | `doc` | 1-10 | 5 | Doctor's Orders |
| Pip | `pip` | 2-10 | 5 | May Always Pass |
| Forty-Three | `fortythree` | 3-10 | 4 | Next, Please |
| Snooze | `snooze` | 4-10 | 4 | Champion Napper |
| Pemberton | `pemberton` | 5-10 | 4 | Wizard. Nearly |
| Grandpa Ladle | `ladle` | 6-10 | 4 | One More Bowl |
| Wallflower | `wallflower` | 7-10 | 3 | Looks Twice |
| Lou | `lou` | 8-10 | 3 | LOU'S FAVORITE |
| Sir Rust | `rust` | 9-10 | 3 | Friend of the Library |
| Bob | `bob` | 10-10 | 3 | In The Front |

## Add a line

Open the person's file. A plain text is said by that person; `{ "LEAD", "text" }` is the player's hero, `{ "capeline_wallflower", "text" }` another townsperson by mob id, and a third entry is a mood (`Data/Scenes`).

- **New talk:** `{ after = "s7-10", lines = { … } }` in `talks`, in story order, one a stage. Somebody else may only speak in it if they live here by then.
- **Small talk:** a text in `idle`. They take turns.
- At most 90 letters a line, voice rules of the [story bible](./story-bible.md).

## Add an errand

1. Add it to `errands` with a new id `errand_<person>_<number>`. Ids are saved: never rename or reuse one, and never change what an id asks for once it is live.
2. `after` is the stage that opens it. If it needs a mode behind a flag, add `flag`; while that is off the errand is skipped. The last errand of a person can't have a flag.
3. Pick one goal:
   - `{ count = "CHASES_TRIGGERED", target = 15 }`: any counter of `Meta/Counters`.
   - `{ best = "BEST_WAVE", target = 20 }`: has ever been reached.
   - `{ win = { … }, target = 2 }`: battles won with everything in `win` true at once: `stage`, `unit`, `element`, `link = { first, second }`, `flawless`, `rounds`, `combo`. The server reads all of it from its own replay of the battle. Waves, story and event stages count; Trials, Raids and Arena don't.
4. A new counter needs a line in `PLACES` of `Screens/Quests/TaskRow.luau`, or there is no GO button.

## Add a person

1. A file in `Data/Townsfolk/`, a line in `FILES` of its `init.luau`. Art is any existing mob (`unit`).
2. A place in `HOMES` of `Data/Plaza.luau` and a picture in `LIST` of `UI/Scenes/Plaza/Homes.luau`, at most 64 pixels wide. **The place in both lists is the chapter**, so today there is exactly one home per chapter. A new chapter needs a wider street (`WIDTH`).
3. The title makes itself: `title = { id = "title_town_<person>", … }`.

Check everything with `lune run tests/run content/townsfolk`, `meta/town` and `client/town`. The first one also plays the errands' battles on Auto with a team of that chapter.
