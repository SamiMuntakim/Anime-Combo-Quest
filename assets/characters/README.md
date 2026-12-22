# Characters

One folder per unit, named after its id in `src/shared/Data/Units.luau`.

```
<unit_id>/
  Body/<clip>/01.png ...     128x128 frames, facing right, feet on row 116
  Effects/<effect>/01.png    128x128 frames, centred on (64, 64)
  Timeline.json              frame timings, contact frames, hand/blade positions, effects
```

Body clips: `idle dash hurt airborne knockdown knockback ko` plus the unit's own `attack skill chase ult`.

A pack may have `manifest.json` instead of `Timeline.json` (see `orange_fox_ninja`). The importer reads
either. That format also supports clones, thrown weapons and a held effect that moves and grows each frame. Effects sheets
with more than 51 colours are reduced to 51 on import.

`lightning_avenger` is imported from `LightningAvenger-Sprites`, exactly as delivered. The older `lightning_avenger` folder
is kept but no longer used. `PACKS` in the importer points to the new folder and lengthens three frames (attack 2, skill 5,
chase 1) so the run-ups and first cut can be seen.

`crimson_crow` is a copy of the delivered pack with four changes: the title strip on the `iris` panels is blank (the
game writes the move name there), and in `manifest.json` attack frame 4 and chase frame 5 last 100 ms and the kunai
flies for 90 ms. The square `prison` picture is replaced by `grasp_back` and `grasp_front`, drawn by
`tools/sprites/draw_nightmare.py`.

`limitless_frost` is also a copy. Its `infinity` panels have slanted, outlined edges, and its `manifest.json` uses two importer options:
`tracks` (effects follow `ticks` exactly) and `aliases` (parts of one effect placed separately). The blast hits 50 ms later.

`shrine_tyrant` and `tidebreaker` are imported from `Shrine-Tyrant-Sprites` and `Tidebreaker-Sprites`, exactly as delivered.
`PACKS` holds the only changes: Shrine Tyrant's arrow flies for 150 ms instead of 100, and his altar follows `ticks`. If a
manifest has `hit_events`, every hit and its effect land at the listed time.

`jade_empress` is imported from `Jade-Empress-Sprites`, exactly as delivered. `PACKS` holds her importer options.

After changing any art or timing, rebuild the game data:

```powershell
python tools/sprites/import_character.py lightning_avenger
```

This writes `src/client/Battle/SpriteData/<unit_id>/`. Do not edit that folder by hand.

Story enemies live in `assets/mobs/`, one folder per crew with a `roster.json`. `tools/sprites/import_mobs.py` imports them.

Travel, camera and screen effects for each move live in `src/client/Battle/MoveStaging.luau`.

The other files in a pack (atlases, previews, `Roblox/`) are for reference; the game does not read them.
