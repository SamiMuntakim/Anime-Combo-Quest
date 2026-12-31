# How the battles look

> **Date:** 2026-12-22 · **State:** built headlessly, looked at in rendered pictures, never run in Studio · **Design doc:** [ui-kit.md](../02-visuals-and-audio/ui-kit.md) (preview), [enemy-toolbox.md](../01-gameplay/enemy-toolbox.md) (looks of a world)

## What it is
One pass over the battles of all ten chapters: borrowed art moves like its owner's, words and health bars stay out from under the buttons and off each other, bosses are in view when they change phase, and the last chapter's backdrop gains colour stage by stage. A new tool photographs any move, phase or pulse of a battle, so nobody has to wait for it to happen.

## Where it lives
| File | What it does |
|---|---|
| [tools/ui/preview/battle.luau](../../tools/ui/preview/battle.luau) | Photographs moments of a story battle |
| [Battle/MoveStaging.luau](../../src/client/Battle/MoveStaging.luau) | Reach, steps and effects of each move; fields `clip`, `template`, `power`, `hidden` for borrowed art |
| [Battle/Player.luau](../../src/client/Battle/Player.luau) | `stagingOf` (inherits staging), `clipOf` (clip or template), camera of a phase, `clearBars` |
| [Battle/Callouts.luau](../../src/client/Battle/Callouts.luau) | Words over the units: merges, limits and places them |
| [Battle/Hud.luau](../../src/client/Battle/Hud.luau) | `floor`: how far down the HUD reaches at a spot; combo counter, card with the battlefield's rule |
| [Battle/Worlds/Look.luau](../../src/client/Battle/Worlds/Look.luau) | Types of a world's look, `Look.at` for offsets, `styles` |
| [Battle/Arenas/init.luau](../../src/client/Battle/Arenas/init.luau) | `Arenas.color`: how much colour a stage's backdrop has |
| [tests/client/battlelook.spec.luau](../../tests/client/battlelook.spec.luau) | The rules below |

## How to change it
- **See a moment:** `lune run tools/ui/preview/battle s4-10 list` names what happens in a stage. Then for example `lune run tools/ui/preview/battle s4-10 "phase:Next: The Sleeper" move:railway_conductor_whistle device=phone out=<folder>`. Moments are `start`, `move:<id>`, `phase:<name>`, `passive:<name>`, `field:<name>`, `event:<TYPE>`; without any it shows everything the enemies do. `at=0.2,0.6` sets the seconds, `tips=1` leaves the first-time tips on, `team=` and `power=` change the heroes. The file's head explains the rest.
- **A new borrowed enemy** needs only its line in `standIns`. It moves like the art's owner: its Skill like the owner's Skill, or else like the owner's Attack. Add an entry in `staging` only where that looks wrong.
- **An effect of the borrowed art says the wrong thing** (healing in an attack): `effects = { renew = { hidden = true } }`.
- **The borrowed art has no fitting clip:** `{ template = "BLACK_FLAME" }` plays that one of [Templates.luau](../../src/client/Battle/Templates.luau), `power` scales a beam, `clip = "SKILL"` plays another slot's clip. An Ult or chase the owner never had plays the `template` of the move by itself.
- **A boss's colours** in flashes and flames: `styles` in its world's file.
- **Check it:** `lune run tests/run client/battlelook`.

## Decisions
- **Staging is inherited, not copied.** The copies in the world files are gone. New art for an owner's sheet changes one entry.
- **The Duskveil mobs of chapter 2 run up to their target** and no longer strike from where they stand. The starters' Attacks do too, and their Skills, Ults and chases play their own templates instead of the Attack clip.
- **The battle adds "!" to a name only if it doesn't end in `!`, `?` or `.`** (`Theme.shout`). The guide's examples are written without.
- **The same word on several units of one side within 0.3 s is one callout,** "SHIELD x4", in their middle. A unit has at most three lines. A queue was rejected: it would tell things after they matter.
- **A knockout has a word, a burst in the unit's colours and the `ko` sound** (`Player.knockOut`), gold and high for an enemy, red and low for a hero, and takes no extra time. One sound for several at once, and none right after the final blow or the team combo's blast, which play it themselves.
- **A bar moves down instead of hiding under the buttons.** An attacker's own bar is gone while it stands at its target.
- **Damage numbers lie in front of the health bars** (`Stage.numbers`), and start beside the HP where they would rise over it (`Player.numberSpot`), on the side away from the hit counter.
- **The combo counter sits right under the buttons** and not over the front fighters' bars any more. Callouts go under it.
- **The end of a chain takes the counter's place** ([ChainEnd.luau](../../src/client/Battle/ChainEnd.luau)): hits in gold and the damage of the whole chain, from the log. It stays 1.2 s while the battle goes on, so the pause at `CHAIN_END` is still 0.35 s. No total after a team combo, which has its own; an enemy's chain is one red line without a sound.
- **The battlefield's rule is one line under the fighters' feet** for 4.5 s. On the right, where it was, it covered the enemies' back row.
- **At a phase the camera puts the boss to the side** so that the title has room. The closing zoom of a battle is only for an enemy who falls; when heroes fall the whole arena stays in view, so the Editor's *The End* can be read.
- **The first critical hit of a move cuts through its target** (`Player.critImpact`: a slash and nine sparks, once per target), also when the move has its own art, and its number pops twice as far.
- **The Blank Page's colour is in the palette:** 10% of it in 10-1, a tenth more per stage, all of it in 10-10, the same in Hard Mode. It is mixed when the picture is decoded, so it costs no image memory. Raising `tint` was rejected, it only darkens.
- **Red Pen is all red and the Last King black and gold.** Both borrow Lord Umbra.
- **Image memory was left as it is.** Recolours of one sheet each need a body (1.05 MB, elites up to 2.62 MB); white shapes and effects are already shared, and the same enemy twice shares all.

  | Heaviest case | MB |
  |---|---|
  | Enemies of a story stage: 7-10, then 2-10 | 16.3, 16.0 |
  | Four biggest heroes, Black Wolf with his second form | 54.0 |
  | Those, 7-10 and a backdrop (at most 1.75) | 72.0 |

  Of that, bodies are 24.6 and white shapes and effects 45.7, each under its shelf of 48 MB in [Sprites.luau](../../src/client/Battle/Sprites.luau), so nothing is thrown out and decoded again in a fight. Eight different big heroes in the Arena can pass the 48 MB for extras; units keep what they show, and only the next battle decodes again.
- **Nothing new allocates per frame:** `StatusFx` keeps its tables and sets positions once, and a unit's picture changes only when its cell does.

## Touches
- **All eight files in `Battle/Worlds`:** guards for `Vector2` and copied staging removed. `Headline`'s Skills, Number One's, Red Pen's and the Editor's Ults and Zenith's beams play templates.
- **Small edits outside these folders:** [Rig.luau](../../src/client/Screens/Battle/Rig.luau) passes `Arenas.color`; corrected lines in the entries [world3](./world3.md), [world4](./world4.md), [world6](./world6.md) to [world10](./world10.md) and [units](./units.md), in [blankpage.md](../worlds/blankpage.md), [cloudpeaktournament.md](../worlds/cloudpeaktournament.md), [eclipsekeep.md](../worlds/eclipsekeep.md), [ui-kit.md](../02-visuals-and-audio/ui-kit.md) and [enemy-toolbox.md](../01-gameplay/enemy-toolbox.md).
- **The preview exits by itself now.** The Auction preview's fake server kept a heartbeat running ([Market.luau](../../tools/ui/preview/Market.luau) stops it). `click=` on something that is no button, as `MOON RABBIT` on Pets, ends at once with a message.
- No saved fields, no ids, no flags.

## Checked
- `lune run tests/run client/battlelook`: 7 passed (new). `client/battle` 23, `client/ambience` 14, `client/summon` 14, `client/kit` 16, `client/arena` 13, `client/raid` 9, `client/trials` 8, `client/pets` 10, `client/units` 16, `client/herostories` 10, `content/sprites` 134, `content/arenas` 19, `content/upcoming` 12, `content/data` 8, `content/toolbox` 5: all passed.
- `client/screens`: 50 passed (every screen, 23 kinds of player, desktop and phone).
- `luau-lsp`, `selene` and `stylua` report nothing in the client files; the preview tool was checked with `selene` and `stylua` only.
- Looked at: stages 5 and 10 of all ten chapters on desktop and phone, every enemy move, phase, passive and pulse that came up (UNIT_REVIVED in 5-10, 9-10 and 10-10 too), the start of stages 3 and 8 (10-2 and 10-8) on both, the starters' moves in 1-5.
- **Nobody has checked:** Studio, a real phone, how smooth long fights run there, Hard Mode or teams of other heroes in pictures.

## Known problems and open questions
- **A field pulse on both sides** gives two callouts and a title at once, which is full but readable.
- **Borrowed art still shows the wrong props** (swords, a pirate's hat). It goes with the real sprites.
- **Timing was judged in single pictures.** Watch the run-ups of chapter 2 in Studio.
