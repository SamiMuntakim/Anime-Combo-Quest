# Battle sprites

To put a new pack in the game as a playable character, follow [adding-a-character.md](../../docs/02-visuals-and-audio/adding-a-character.md).

**Every new sprite is 200 px.** Heroes go in `Heroes/<Name>-200px/Normal/`. Enemies go in `Enemies/<group>/<Name>-200px/Normal/`, where the group is `Duskveil`, `Redwake` or `Raid-Bosses`. Additional forms live next to Normal inside the same character folder.

## The 200 px standard

Copy `Heroes/Yellow-Flash-200px` for a hero and `Enemies/Redwake/Redwake-Corsair-200px` for an enemy.

| Part | Rule |
|---|---|
| Height | First idle frame exactly 200 px tall |
| Body cell | 448 × 448 px, `pivot` [224, 344]: feet centred on x = 224, the lowest pixel of the feet is on row y = 344 |
| Colours | At most 24 for the whole body |
| Pixels | Hard edges, alpha 0 or 255 only. Drawn at 200 px, never enlarged from a smaller sprite |
| Direction | Facing right. The game mirrors the other side |
| Hero clips | idle 4, dash 2, hurt 1, airborne 2, knockdown 1, knockback 1, ko 1, attack 6, skill 10, chase 8, ult 14 (50). A move may have more: Yellow Flash's chase has 16 |
| Normal enemy clips | The same seven shared clips, and an attack of 3 |
| Effects | Their own PNGs in square cells, centred, usually 4 frames each. `fxCell` is 428 px at the usual `displaySize`, so effect pixels are as big as body pixels |

`manifest.json` needs:

| Key | Value |
|---|---|
| `unit` | The unit ID |
| `cell`, `pivot`, `standingHeight` | [448, 448], [224, 344], 200 |
| `displaySize` | Size of the cell in the game. 268.8 is the usual height for a hero; 250 to 296 makes someone shorter or taller |
| `fxCell` | About 256 × 448 / `displaySize`, an even number. 428 at 268.8 |
| `scale`, `anchors` | 2, {} |
| `idleLeft` | 64 + (left edge of the first idle frame − 224) × 0.42, rounded. The portraits need it |
| `atlas` | Every clip and effect: ["body" or "fx", row, frames] |
| `slots` | Which clip is the `ATTACK`, `SKILL`, `CHASE` and `ULT` |
| `timeline` | Frame times, hits, hands and effects |

Points in `timeline` are not in pixels of the art. They use a small 128 × 128 grid with the feet at [64, 116]. At `displaySize` 268.8, x = 64 + (px − 224) × 0.3 and y = 116 + (py − 344) × 0.3.

**Still in the old 84 px size:** Orange Fox Ninja, Black Wolf (both forms), the Duskveil crew and the raid bosses. They keep working, but don't copy their format. Redraw them at 200 px; never enlarge them.

## Working with packs

- For a hero made with [packkit](../../docs/02-visuals-and-audio/sprite-pack-workflow.md), `card.json` is the source and `packkit build` writes the manifest. Change timings in the card. `design.png` is the approved standing pose.
- Edit the numbered transparent PNGs in `body/<clip>/` and `fx/<effect>/`. Keep the existing transparent margins and cell sizes.
- The importer refreshes `body.png`, `fx.png` and `reference.png` from those frames. The reference is the first idle pose.
- Each active form has a `manifest.json` containing the unit ID, atlas rows, display scale, anchors, slot bindings and timeline. Keep authored motion coordinates separate from image dimensions.
- Old 84 px deliveries with a `body_ms` manifest, such as `Black-Wolf-84px`, also bring move cards, abilities and transformation art. Keep them together. Add `"unit"` to the manifest and an entry in `PACKS` (`import_character.py`) to import one.
- A 200 px pack must have `idleLeft` and `timeline`, or the importer reads it as another format: `standing_height` with `body_ms` means painted art, which is made smaller (`large`), and a `timeline` without `idleLeft` means a pack with playback files (`full_size`).
- A second form is its own unit ID (`awakened_wolf`) with the same clips and frame times as the first. `form` in `Units.luau` links them, and a `TRANSFORM` effect starts it. `revert.png` is played when it ends.
- The roster rebuild skips unregistered deliveries without a unit ID and game timeline. Adding a folder alone does not register gameplay or transformations.

Run `python tools/sprites/import_character.py jade_empress` for one character or `python tools/sprites/import_character.py --all` for the active roster. Run `python tools/ui/draw_icons.py --portraits-only` after changing head positions. Verify with `lune run tests/run sprites`.

Roblox reads the generated Luau modules in `src/client/Battle/SpriteData`. Keep those modules alongside the matching art changes.
