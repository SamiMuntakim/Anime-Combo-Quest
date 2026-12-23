# Story Bible

> **Parent:** [OVERVIEW.md](./OVERVIEW.md) · **Uses:** [modes-and-social.md](./modes-and-social.md) §3.1, naming rules in [CONTRACTS.md](../CONTRACTS.md) §7

Ten worlds, each a pixel parody of a famous kind of anime, and one light thread that ties them together. The thread is new (PRD D-01 asked for worlds without an overarching story). It never blocks play: every scene can be skipped, and a player who skips them all misses nothing they need.

## The thread

Every world hangs on one great **Chain**. That is why a kick from one hero can be finished by another from a different world: chains are how worlds touch. Someone is cutting it, link by link. When a link breaks, its world is shut off, its heroes forget the others, and its strongest fighter goes wrong.

You are the one who can still link heroes together. **Crease**, a fussy little paper crane, flies with you and does the explaining. Each world's boss holds a **Link**. Win it back and the way to the next world opens.

The one cutting is **the Editor**: a tidy, polite, tired voice who thinks ten loud worlds are too many and one clean blank page would be better. Crease was folded from a page of the Editor's own work, a letter that was never sent (its pet text already says "Folded from a very important letter. Oops."). That is the twist of chapter 9 and the heart of chapter 10. The Editor isn't destroyed. They pick up a pen again.

| # | World | Kind of anime it winks at | Boss at 5 | Boss at 10 | What the thread does |
|---|---|---|---|---|---|
| 1 | Redwake Harbor | Pirates | Cinder | Captain Rosa | Crease finds you. The first Link. Rosa only wanted the sea back |
| 2 | Duskveil Village | Ninjas | Old Cleaver | Lord Umbra | Umbra got a neat letter with an offer. The Editor's first trace |
| 3 | Palebell Court | Spirit swords, afterlife officers | yes | yes | A court that files the dead. The Editor's stamps are on the paperwork |
| 4 | Midnight Railway | Demon hunters on a night train | yes | yes | The train has no last stop: its last page was torn out |
| 5 | Cursebound Academy | A school for sorcerers | yes | yes | Curses made of crossed-out names. First time the Editor speaks |
| 6 | The Last Rampart | Giants outside the wall | yes | yes | Beyond the wall is nothing but white. The low point: a Link is lost |
| 7 | Capeline City | Hero school and licensed heroes | yes | yes | Heroes from worlds 1 to 6 begin to answer. Hope |
| 8 | Cloudpeak Tournament | Martial arts, energy beams | yes | yes | The Editor hosts a tournament: winner's world stays |
| 9 | Eclipse Keep | Dark fantasy | yes | yes | Crease learns whose letter it is, and leaves for a while |
| 10 | The Blank Page | The empty manga page itself | yes | the Editor | Everyone comes back. The page is drawn full |

## Voice

- Funny first, warm second. Short lines a ten-year-old can read: at most 90 characters each, no hard words.
- A scene is 2 to 5 lines, before or after a fight. In a chapter, 4 to 6 scenes: the first stage, around the mid-boss, one breather, and before and after the boss. The other stages just play.
- **Crease** worries about creases, rain and scissors. Says "Unfold and explain!" never more than once a chapter.
- **You** never speak. The first fighter of the team may (`who = "LEAD"`), in lines that fit anyone.
- **The Editor** is polite, uses "please", and corrects other people's grammar. No portrait until chapter 10.
- Bosses are people with a reason, beaten and then a bit relieved. Nobody dies on screen.
- Every enemy has a name and one trick the player can see.

## Rules

- Our own names only: no names, places, attacks, symbols or catchphrases from any real series, and no near copies ([CONTRACTS.md](../CONTRACTS.md) §7).
- Mild: no blood, no gore, no romance, no real religion, no gambling, no real brands.
- No text says what to buy.

## Where it lives

`Data/Story/<World>.luau` holds the ten stages and their `scenes`; enemies and moves are in `Data/Worlds/<World>.luau`; how it all looks is in client `Battle/Worlds`, `Battle/Arenas` and `Screens/Stages/Worlds`.

### Writing a scene

`intro` is a field of the world, `scenes` a field of a stage. Everything else in the file stays as it is.

```lua
return {
	name = "Redwake Harbor",
	intro = { -- once, when the chapter's map is first opened
		{ who = "CREASE", text = "Look out! I can't steer! I'm made of paper!", mood = "SHAKE" },
		{ who = "CREASE", text = "Ow. Is my beak bent? I'm Crease, and I've looked everywhere for you!" },
	},
	stages = {
		{
			name = "Captain Rosa",
			-- text, tint, enemies, level ... firstClear
			scenes = {
				music = "tense", -- the song of `before`, for a big boss; leave it out for the soft one
				before = { -- before the first try, not again after a loss
					{ who = "redwake_captain", text = "My sea used to go on forever. Now it just stops, like a torn page." },
					{ who = "redwake_captain", text = "Nobody takes this Link from me!", mood = "SHOUT" },
					{ who = "LEAD", text = "We didn't come to take it, Captain. We came to fix it." },
				},
				after = { -- after the first win, ahead of the results
					{ who = "redwake_captain", text = "Listen. Waves! Real ones, far out. How did you do that?" },
					{ who = "CREASE", text = "You held the Link all alone. It only works when it's joined to something." },
				},
			},
		},
	},
}
```

| Field | Values |
|---|---|
| `who` | `CREASE`; `LEAD`, the first fighter of the player's team, so the line must fit anyone; `EDITOR`, somebody with a blank page for a face; or the id of a mob, unit or raid boss (`redwake_captain`). In chapter 10 use the Editor's own mob id once there is one |
| `text` | At most 90 characters, plain text. Ends with `.`, `!`, `?` or `"` |
| `mood` | Leave it out for most lines. `SHAKE` trembles; as the very first line of a scene it lets Crease crash in. `WHISPER` is small and quiet. `SHOUT` is big and gold |
| `side` | `LEFT` or `RIGHT`. Leave it out: `LEAD` and `CREASE` are left, everyone else right. Set it when two others talk to each other |

- Each side holds one person; the next one to speak there takes the place. Crease has a place of their own beside it, so Crease, `LEAD` and one enemy can all be seen at once. Whoever isn't speaking is darker.
- `before` and `after` are both optional. A written chapter has an intro, scenes at both bosses, and 4 to 6 stages with scenes. Coming straight from the last boss, players see `intro` and the first stage's `before` in one go: keep the two under 7 lines together.
- Chapter 1 has at most 3 lines before stage 1-3 is fought. The prologue, Hard Mode, waves and events have no scenes, and Auto Repeat never shows one.
- Check with `lune run tests/run story`: lengths, speakers, a small blocklist (`tests/content/story`), and every line drawn on a phone (`tests/client/story`).

### How it works

Types and limits are in `Data/Scenes.luau`. `Meta/Domains/Story.luau` says which scene is due: the story only goes forward, so the save keeps one number (`story.scene`: chapter × 100, plus 2 for each stage). Client `App/Story` plays it and reports it with `Story.saw`, which logs one event, `story_scene` (scene, skipped). `UI/Dialogue` draws it. The **SCENES** button on a chapter's map plays the scenes of won stages again; *Settings > Story scenes* switches them off.
