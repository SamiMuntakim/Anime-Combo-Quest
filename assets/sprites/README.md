# Battle sprites

Heroes go in `Heroes/<Name>-84px/Normal/`. Enemies go in `Enemies/<group>/<Name>-84px/Normal/`, where the group is `Duskveil`, `Redwake` or `Raid-Bosses`. Additional forms live next to Normal inside the same character folder.

- Edit the numbered transparent PNGs in `body/<clip>/` and `fx/<effect>/`. The first idle frame is 84 pixels tall. Keep the existing transparent margins and cell sizes.
- The importer refreshes `body.png`, `fx.png` and `reference.png` from those frames. The reference is the first idle pose.
- Each active form has a `manifest.json` containing the unit ID, atlas rows, display scale, anchors, slot bindings and timeline. Keep authored motion coordinates separate from image dimensions.
- Deliveries with a `body_ms` manifest, such as `Black-Wolf-84px`, also bring move cards, abilities and transformation art. Keep them together. Add `"unit"` to the manifest and an entry in `PACKS` (`import_character.py`) to import one.
- A second form is its own unit ID (`awakened_wolf`) with the same clips and frame times as the first. `form` in `Units.luau` links them, and a `TRANSFORM` effect starts it. `revert.png` is played when it ends.
- The roster rebuild skips unregistered deliveries without a unit ID and game timeline. Adding a folder alone does not register gameplay or transformations.

Run `python tools/sprites/import_character.py jade_empress` for one character or `python tools/sprites/import_character.py --all` for the active roster. Run `python tools/ui/draw_icons.py --portraits-only` after changing head positions. Verify with `lune run tests/run sprites`.

Roblox reads the generated Luau modules in `src/client/Battle/SpriteData`. Keep those modules alongside the matching art changes.
