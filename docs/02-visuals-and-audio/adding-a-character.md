# Adding a Character From a Sprite Pack

How a delivered sprite pack becomes a playable character. Follow it from top to bottom when asked
"see `<name>` under sprites, add them to the game". Black Wolf (commit `5eaa4e2`) is the worked example: search the
repo for `black_wolf` to see every place a character appears. For the art and its manifest, copy `Yellow-Flash-200px`, or
`Light-Hawk-200px` for a hero with two forms.

To *draw* a pack, see [sprite-pack-workflow.md](./sprite-pack-workflow.md). This guide starts when the art is finished.
For a hero built with `packkit`, the art is checked and imported already: start at step 3, and make changes in `card.json`.

## For the person asking

1. Put the pack in `assets/sprites/Heroes/<Name>-200px/Normal/`. New art is always 200 px. Each other form gets its own folder beside `Normal`.
2. Ask: **"Add `<Name>` to the game, following `docs/02-visuals-and-audio/adding-a-character.md`."**
3. Add anything you already know. Whatever you leave out is chosen for you and listed at the end for you to confirm:

| Decision | If you don't say |
|---|---|
| Rarity, element, role | Chosen from the kit and from what the roster is short of |
| Stat grades | 15 points on HP, ATK, DEF, Crit and Speed (S 5, A 4, B 3, C 2, D 1) |
| Damage numbers missing from the move cards | Attack 100%, Skill about 180%, Ult about 160% to all, Chase 45% |
| Two skins | One recolor and one edition, made by shifting the pack's colors |

A character with finished art goes **on sale by itself**: summon pool, Auction, and a direct unlock (Epic 149, Legendary
399, Mythic 799 Robux). Say so if they should not be obtainable yet: `isFixture = true` in `Units.luau` keeps a unit in Studio.

## 1. Check the pack

The art must follow [the 200 px standard](../../assets/sprites/README.md#the-200-px-standard). If a pack arrives in another
size, ask for a 200 px export. Never resize it yourself.

Read `Move cards.md`, `abilities.json` and `manifest.json` in every form, and look at `reference.png`, `body.png` and
`fx.png`. The move cards are the design: follow them, and list every place you had to differ.

| Needed | Rule |
|---|---|
| Files | `manifest.json`, `body/<clip>/*.png`, `fx/<effect>/*.png`; `revert/*.png` in a second form |
| Clips | `idle dash hurt airborne knockdown knockback ko attack skill chase ult` |
| Size | First idle frame exactly 200 px tall, 448 × 448 px cells, `pivot` [224, 344]. Another cell size works if `cell`, `pivot` and `displaySize` (0.6 × the cell) in the manifest say so: Black Wolf and Light Hawk have 480 |
| Frames | The drawing stays inside its cell. The importer cuts each frame to its own size and uses as many sheets as it needs |
| Pixels | Alpha 0 or 255 only, no empty frames, at most 24 colors for the body |
| Manifest | `unit`, `cell`, `pivot`, `atlas`, `fxCell`, `scale`, `displaySize`, `standingHeight`, `anchors`, `slots`, `timeline`, `idleLeft` |

If the manifest has `body_ms`, `moves` and `ticks` instead of `timeline`, rewrite it in the form above before importing.
Otherwise the importer takes it for painted art and shrinks it. A 200 px hero takes about 1 MB of code.

Don't change the delivered PNGs. The project's rule is original characters only, so raise it if a name or design belongs to
an existing series.

## 2. Import the art

1. Pick the ID: lowercase with underscores, such as `black_wolf`. It is permanent, because saves use it. Add it as the
   first line of the manifest: `"unit": "black_wolf",`. Every other form gets an ID of its own, such as `awakened_wolf`.
2. Run the importer, once for each form:

   ```powershell
   python tools/sprites/import_character.py black_wolf
   ```

   It writes `src/client/Battle/SpriteData/<id>/`. Never edit those files by hand.
3. If a move needs help, change its `timeline` in the manifest and import again. The options below, in `PACKS` in
   `tools/sprites/import_character.py`, only work for old 84 px packs with a `body_ms` manifest:

| Option | Use it when |
|---|---|
| `tracks` | An effect moves, grows or holds a stage, and must follow the pack's `ticks` exactly |
| `thrown` | An effect flies to the target: `{"chase": {"breach": 100}}` is 100 ms of flight |
| `cues` | A move has no hit (heal, shield): the frame it takes effect on |
| `ms` | A frame is too short in the arena, such as a run-up. Not together with `tracks` on the same move |
| `rename` | The same effect is used twice in a move and needs two placements |
| `half` | Effects don't fit in the 1024 × 1024 sheet: store small ones at half size |

## 3. Add the character's data

| File | Add |
|---|---|
| `src/shared/Data/Moves.luau` | `<id>_attack`, `<id>_skill`, `<id>_ult`, `<id>_chase` |
| `src/shared/Data/Passives.luau` | `<id>_passive`, with `text` for the player |
| `src/shared/Data/Units.luau` | The unit: rarity, element, role, grades, kit, passive, `visualManifestId` |
| `src/shared/Content/Awakening.luau` | An `EXTRA` line, unless awakening should raise **every** percentage in the passive's text |
| `src/shared/Data/Cosmetics/Shop.luau` | Two skins: a `RECOLOR`, and an `EDITION` with two glow colors |

- `hits` is the number of contacts in the animation. A chase needs `triggers`, and passives never apply a combo state.
- Reuse what the engine has before adding to it. `Effect` and `PassiveDef` in `src/shared/BattleSim/Types.luau` list
  every effect and passive rule.
- Check that the chase connects: some other unit must start its trigger, and some other unit should be able to chase
  what it causes. See the chase-link graph in [roster-and-kits.md](../01-gameplay/roster-and-kits.md).

**If a move needs a new rule or status**, it goes in `src/shared/BattleSim/` (`Types`, `Config`, `Statuses`, `Effects`)
with a test in `tests/battlesim/`. A new status also needs a name and color in `Theme.luau`, a sentence in
`StatusTips.luau`, a large and a small icon in `tools/ui/draw_icons.py`, a place in the icon list in
`tests/content/data.spec.luau`, and a line in [CONTRACTS.md](../CONTRACTS.md). `Theme` and `StatusTips` are in
`src/client/Battle/`. Search for `BRACE` for an example.

## 4. Stage it

1. **`src/client/Battle/MoveStaging.luau`**: one entry for each move. The type at the top explains every option. Start with
   `dashIn` or `travel` for melee, `distance` for where they stop (a long weapon needs more), `dim` for big moves, and
   `at = "TARGETS"` for effects that belong on the enemy.
2. **`src/client/Battle/Theme.luau`**: a `STYLES` entry with the glow, the dark color and the burst colors.
3. **`tools/ui/draw_icons.py`**: a `MOVES` entry (which effect and stage becomes each of the five move icons) and a `HEADS`
   entry (where the head is in the idle frame, on the 128 × 128 grid with the figure 84 tall) for every form. Then draw them:

   ```powershell
   python tools/ui/draw_icons.py
   ```

   Each move icon becomes its own file in `src/client/Battle/MoveIcons/`, because Roblox refuses a script of over 200,000 letters.

4. **`src/client/Battle/UltSounds.luau`**: add the Ult to the kind of damage it does: slash, blast, smash, or aura if it
   only protects. A test fails until it is there.
5. **Pale skin or bandages** that a recolor skin tints by mistake: add the sheet to `PALE_ON` in
   `src/client/Battle/Sprites.luau`. New art for an old hero can have another base hue, so look at all his skins again and
   correct their `RECOLOR` values.
6. **An extra clip or a lasting effect** (Tide Surgeon has both). A clip that is no move, such as his `rescue`, goes in the pack's
   manifest with a slot of its own (`RESCUE`), and `Player.luau` plays it on its event. An `aura` in the manifest keeps one
   effect cell behind the unit while it has the status named there. The preview tool only plays moves, so an extra clip needs a look of its own.
   A clip in the slot `REACT` (Midnight Regent) plays whenever the unit's passive answers, with no staging needed.
7. If the character had borrowed art until now, take them out of both `STAND_INS` in `src/client/Battle/Manifests.luau`
   and `src/shared/Data/StandInArt.luau`, and out of `Icons.BORROWED` in `src/client/Battle/Icons.luau`. In
   `src/shared/Data/Units.luau`, give Cherry Blossom Medic its `plannedRarity` as `rarity` and remove the former.

### Making a move flow

Yellow Flash's chase is the example to copy. What made the difference, in this order:

1. **Keep the fighter in view.** Anything done above a floating target is hidden by the round panel, and the camera can't
   pan higher. Work beside the target, and let it `sink` first. If the move has to be above it, pull the camera back (`wide`), draw him in front (`over`) and move the labels away (`clear`).
2. **Never hang still.** Use `glides` so the body drifts while its frames play.
3. **Uneven frame times.** 30 ms for fast frames, 90 ms for the charge, 120 ms for the slam.
4. **More poses.** Borrow them from the character's other clips, and turn a tucked pose for a flip. A 200 px
   unit can use several sheets, so more frames fit, but each one adds code and memory. Renumber the `start` of the clips that follow.
5. **`ghosts`** leave afterimages on the fastest frames only. On slow ones they smother the body.

## 5. A second form

Skip this for a character with one form.

- In `Units.luau`: `form = { id = "awakened_wolf", name = "Awakened Wolf", kit = { ATTACK = "awakened_wolf_attack" } }`.
  List only the moves that change.
- The move that starts it gets `{ op = "TRANSFORM", duration = 3, note = "..." }`, where `note` is what the player reads.
  HP, statuses and cooldowns carry over, and the unit changes back after `duration` of its own turns.
- If the Ult should recharge only after changing back, set `cooldown` to the form's turns plus the usual 5.
- Both forms need the same clips, frame counts and frame times, because the change happens in the middle of a move.
- The second form must not be in a folder called `Normal`. It needs a `revert` clip (the change back): frames in
  `body/revert/` and a `revert` entry in its `timeline`, with effects like any other move. Stage it as `<form id>_revert`.
- Something that stays on the body in that form, such as Light Hawk's wings, is `aura` in its manifest. It hides while a move
  draws its own, and while the unit lies on the ground.
- **A partner who fights beside him** (Oath Keeper's Bride) is a second form too. Both forms have the same body frames, `revert`
  included, so the importer stores them once. The partner is drawn as effects: her idle is the form's `aura` (`bride`), and an
  effect whose name starts with it (`bride_slam`) hides it while it plays. Stage them all with `behind = true`.
- `STYLES`, `HEADS` and `MoveStaging` need entries for the second form too. Move icons don't.

One form for each unit is supported, started by a move. Anything else, such as a third form, is new engine work.

## 6. Look at it

Pictures need Chrome. On Windows, say where it is first, in the same terminal. Give `out` a folder outside the repo.

```powershell
$env:CHROME = "C:/Program Files/Google/Chrome/Application/chrome.exe"
```

```powershell
lune run tools/ui/preview/moves black_wolf out=C:/Temp/moves
```

To see a chase off its second launch, let the allies launch into it:

```powershell
lune run tools/ui/preview/moves black_wolf launch=LOW_FLOAT out=C:/Temp/moves-low
```

```powershell
lune run tools/ui/preview/moves black_wolf device=phone side=B skin=skin_black_wolf_winter out=C:/Temp/moves-phone
```

```powershell
lune run tools/ui/preview/render Units everything device=all params=unitId:black_wolf,tab:kit out=C:/Temp/menus
```

`moves` photographs the contact frame of every move in a real battle. `frames=ULT-04,SKILL-02` picks other frames. One run
on desktop is enough, plus one on a phone with `side=B` and a skin. After a fix, photograph only the frames it changed. Check:

- [ ] Feet are on the ground, and the unit doesn't jump sideways between frames.
- [ ] The weapon or projectile touches the target on the contact frame, also when the target is in the air.
- [ ] Effects are on the right fighter, the right size and in front of or behind the body as in the pack's preview.
- [ ] Portrait, face and move icons are readable, and no text is cut off on the Units screen.
- [ ] Skins color the body without spoiling skin tones. A second form changes in and back in the same skin.

## 7. Balance and tests

```powershell
lune run tools/sim_matrix 3000
```

Aim for teams with the new unit to win about 40–60%; today's roster runs from 37% to 65%. Rounds should stay at 4–6,
and the best combo at 10–20 hits.

Then run the tests that cover what you changed, once, and leave the rest to GitHub, which runs all of `scripts/check.sh` on
every push. For a new character that is:

```powershell
lune run tests/run tests/battlesim
```

```powershell
lune run tests/run tests/content
```

```powershell
lune run tests/run tests/client/battle.spec.luau
```

Don't run the whole suite, `perf_report` or a long `sim_matrix` over and over. See [Testing](../../CLAUDE.md#testing).

- **Windows:** format only the files you changed (`stylua <files>`). `stylua src tests` rewrites the line endings of
  hundreds of others, and a checkout with Windows line endings can fail the format check on files nobody touched.
- **Some older tests describe the roster** and may fail only because it grew, such as "one Mythic on the Auction shelf"
  (`tests/server/auction.spec.luau`) or "no Fire unit chases Low Float" (`tests/client/team.spec.luau`). Update the
  expectation only after confirming that the new unit is the reason.

## 8. Write it down

- [roster-and-kits.md](../01-gameplay/roster-and-kits.md): the units list, the chase-link graph and the kit table.
- [CONTRACTS.md](../CONTRACTS.md): only for a new status, effect or event.

Finish with a short report: the kit as built, every value that was chosen rather than given, every difference from the
move cards, and what was not tested. The previews are not Roblox Studio, so someone should play one battle there on a
phone-sized screen.
