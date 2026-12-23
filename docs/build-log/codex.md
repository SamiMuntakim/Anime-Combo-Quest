# Codex

> **Date:** 2026-12-23 · **State:** built headlessly, not checked in Studio · **Design doc:** [modes-and-social.md §3.8](../01-gameplay/modes-and-social.md)

## What it is
Crease's book of everybody the player met: a page for each of the 99 enemies of the ten worlds, plus 7 raid bosses and Harmony. It also has a page for each world, a guide to how fights work, and reading goals that pay Gold, titles and a frame.

## Where it lives
| File | What it does |
|---|---|
| `src/shared/Data/Codex/Pages.luau` | `text` and `secret` of everybody, by enemy id |
| `src/shared/Data/Codex/Tales.luau` | The story so far of each world: `arrive`, `middle`, `ending` |
| `src/shared/Data/Codex/init.luau` | Builds the entries (world, stages, wins needed) and the goals |
| `src/shared/Data/Cosmetics/Codex.luau` | 4 titles and `frame_open_book` |
| `src/shared/Meta/Domains/Codex.luau` | What counts as met, `record`, goals, actions `Codex.claim` and `Codex.looked` |
| `src/shared/Meta/State/Codex.luau` | The saved part |
| `src/client/Screens/Codex/init.luau` | The screen. Params: `tab`, `id`, `world`, `topic` |
| `src/client/Screens/Codex/Explain.luau` | Writes moves, tips and numbers from the enemy's data |
| `src/client/Screens/Codex/People.luau`, `Atlas.luau`, `Guide.luau`, `Goals.luau` | The four tabs |
| `src/client/Screens/Codex/Paper.luau`, `Stagelet.luau` | The look of the book; the small live fight |

## How to change it
**Add an enemy.** Put it in `Data/Worlds/<World>.luau` and into a stage as usual. Then add its id to `Data/Codex/Pages.luau`:

```lua
redwake_deckhand = page(
	"New in the crew. Still says sorry before every punch.", -- there from the first meeting
	"Kip practices the pirate laugh at night. It sounds like a hiccup." -- after a few wins
),
```
Crease talks. 15 to 110 letters each, ending in punctuation. Only jokes: no moves and no numbers. `lune run tests/run codex` fails until the page exists, and for a page whose enemy is gone. Raid bosses work the same way.

**A new passive field.** `client/codex` fails until `TIPS` in `Explain.luau` has a rule for it. Rules are in order of importance; a page shows the first three.

**A new status.** Add a line to `STATUS` in `Guide.luau`; the same test asks for it.

**A new world.** Add a tale to `Tales.luau`. Its list of pages and the goals `pages_<n>` and `secrets_<n>` appear by themselves.

**Another mode that should count.** On the server, when it settles: `Codex.record(p, enemyIds, won)`. Ids without a page are skipped.

**Look at it.** `lune run tools/ui/preview/render Codex at-5-5 device=all params=tab:people,id:palebell_judge out=<folder>`

## Decisions
- **Stars instead of a list.** First wins of story and Hard Mode stages are read from `story.stars`. Players from before the Codex have their pages at once, without a migration, and an enemy added to an old stage is known to whoever won it. `codex.beaten` only holds other wins, up to what the secret needs, and 0 for "met, but lost". A full book is under 4.5 KB of JSON.
- **Old waves, events and raids aren't filled in:** nobody saved who was in them.
- **Opens at 3-1.** Two worlds of pages are filled by then, and nothing else opened there. The guide to fights doesn't wait for it.
- **A row on the Modes page, not a card.** It isn't a mode. The cards are 196 high instead of 224 to make room.
- **Secrets** are Crease's second notes. The game has no other hidden things to count.
- **Heroes who stand as rivals have no page.** Their page is in Units.
- **Gold in all: 15,250**, and 1,000 for the raids.

## Touches
- **Saved:** `codex = { beaten, claimed, fresh }`, filled in by `Profile.upgrade`. `fresh` holds at most 12 pages, and none from before the book is open.
- **Ids that must never change:** enemy ids; goals `pages_1`–`pages_10`, `secrets_1`–`secrets_10`, `pages_all_1`, `pages_all_2`, `secrets_all_1`, `secrets_all_2`, `pages_raids`; `title_page_turner`, `title_nosy_reader`, `title_no_blank_pages`, `title_giant_spotter`, `frame_open_book`.
- **Flag** `CODEX`. Errors `CODEX_LOCKED`, `FEATURE_OFF`, `ALREADY_CLAIMED`, `NOT_FINISHED`. Ledger source `codex`, log event `codex_goal` (goal).
- **Small edits in shared files:**
  - `Meta/init`, `Types`, `Profile` (default, and claimed goals keep the book open), `Flags`, `Domains/Ftue` (`UNLOCKS`, `NEWS`).
  - `Domains/Stages.settle` and `Domains/Raid.settle` call `record`; `Domains/Loadout` knows where the cosmetics come from.
  - `Data/Cosmetics/init`; client `UI/CosmeticLooks`, `Screens/Profile/WayTo`.
  - Icon `CODEX` in `tools/ui/draw_menu_icons.py`, which writes `UI/MenuIconData.luau`.
  - `Screens/init` (gate), `App/Unlocks`, `App/Text`, `App/Ready` (dot on Modes).
  - `Screens/Modes` (row, smaller cards); `Screens/Stages/StoryLog` (`StoryLog.open`).
  - Ways to the guide: `Screens/Battle/init` (pause menu: HOW FIGHTS WORK), `Screens/Units/KitTab` (button on CHASE), `Screens/Team/ChainStrip` (button while there is no chain).
  - `tests/content/liveops.spec` counts the goals among the rewards.

## Checked
- `lune run tests/run`, one spec at a time, all passing: `content/codex` 7, `meta/codex` 10, `server/codex` 2 (a real replay on the server scripts), `client/codex` 12 (every page on the phone, every tab on phone, tablet and desktop).
- Neighbors, all passing: `meta/` ftue, stages, raid, loadout, core; `content/` liveops, products; `client/` screens, battle, story, stages, quests, units, team, profile, text, ways, hub, cosmetics. `ways`, `hub` and `cosmetics` failed once while others were editing and passed on the next run.
- `luau-lsp analyze` over `src` and `selene` on the Codex: clean.
- Pictures looked at: all four tabs on the phone, People and Worlds on tablet too, Fights on tablet, every topic of the guide, a long boss page, a blank page, raids, the Modes page, the unit card with its window.
- Nobody has seen it in Studio or on a real phone. Memory use of the portraits hasn't been measured there. The pause menu's button was clicked in a test, but not looked at.

## Known problems and open questions
- **The Margins fill pages** through ordinary and elite fights (`settle` in `Meta/Domains/Margins.luau`). Their bosses don't: they only borrow somebody's looks.
- **Same faces.** Most enemies still use borrowed art, so several silhouettes look alike. New portraits appear by themselves.
- **Tips are general.** They come from passives and moves, so a page knows nothing about teammates of that stage or its battlefield rule. A raid's own `tip` comes first and can repeat what a generated one says (King Basalt).
- **Some passive texts say "he" or "she"** where they come from `Data/Worlds`; the Codex shows them as they are.
- **Gold of the goals** hasn't been checked against the pacing work.
