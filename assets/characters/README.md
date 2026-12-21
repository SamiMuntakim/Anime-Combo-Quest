# Characters

One folder per unit, named after its id in `src/shared/Data/Units.luau`.

```
<unit_id>/
  Body/<clip>/01.png ...     128x128 frames, facing right, feet on row 116
  Effects/<effect>/01.png    128x128 frames, centred on (64, 64)
  Timeline.json              frame timings, contact frames, hand/blade positions, effects
```

Body clips: `idle dash hurt airborne knockdown knockback ko` plus the unit's own `attack skill chase ult`.

After changing any art or timing, rebuild the game data:

```powershell
python tools/sprites/import_character.py lightning_avenger
```

This writes `src/client/Battle/SpriteData/<unit_id>/`. Do not edit that folder by hand.
Travel, camera and screen effects for each move live in `src/client/Battle/MoveStaging.luau`.

The other files in a pack (atlases, previews, `Roblox/`) are for reference; the game does not read them.
