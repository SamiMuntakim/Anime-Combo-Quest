# Tidebreaker | Combat sprites

Use the PNGs at native size with nearest-neighbor sampling. Every cell is 128 × 128. Coordinates start at the top left, increase right and down, and use a ground pivot of (64, 116). Apply character movement and enemy launch velocity in the game.

The manifest lists each atlas entry as [sheet, zero-based row, frame count]. Read rows left to right, ignoring unused cells. PNG filenames and body frame numbers start at 1. The ticks array for each clip gives the complete layer stack every 50 ms from back to front. Each entry is [role, clip, frame, dx, dy, scale]. Align the cell centre at (64 + dx, 64 + dy), then scale around that centre. Draw on a larger surface to allow overscan. Pressure streaks, impacts and the giant fist use the fx atlas.

Hands gives the active hand. Hits gives the contact point in the same coordinate system, including the airborne knee and the giant fist. Allow overscan to x = 157 for the ultimate contact and extra room for the explosion. Effects use [clip, start frame, centre x, centre y, optional scale]. Loop flurry during skill frames 3–8 and fist during ultimate frames 11–12. Play all other effects once per cue at 20 fps.

In Blender, play the Tidebreaker | Combat scene at 20 fps. Image empties show the poses in the viewport. The render planes use packed PNGs and nearest sampling. The timeline starts idle at 1, dash at 17, attack at 21, skill at 31, chase at 51, ultimate at 67 and reactions at 109. The in-place cells share one pivot. Use an upward launch on chase frame 6 and horizontal knockback on ultimate frame 12. Gameplay and enemy physics require integration in your engine.

## Keelhaul Uppercut

Chase · 8 frames · 0.8 s · 2 hits · High Float → High Float

| Frame | ms | Pose | Hand | Contact | Effect centre | Contact source |
|---|---|---|---|---|---|---|
| 1 | 50 | Coil low | [77, 98] |  |  |  |
| 2 | 100 | Spring up | [75, 82] |  |  |  |
| 3 | 100 | Knee strike | [71, 62] | [72, 71] | launch (72, 61) | knee |
| 4 | 100 | Tuck in | [65, 73] |  |  |  |
| 5 | 50 | Draw fist down | [76, 64] |  | wake (73, 46) |  |
| 6 | 200 | Soaring uppercut | [82, 34] | [82, 34] | launch (82, 24) | fist |
| 7 | 100 | Fold on descent | [71, 82] |  |  |  |
| 8 | 100 | Land low | [63, 114] |  |  |  |

## Slingshot Straight

Attack · 6 frames · 0.5 s · 1 hits · Standing → Knockback

| Frame | ms | Pose | Hand | Contact | Effect centre | Contact source |
|---|---|---|---|---|---|---|
| 1 | 50 | Set guard | [74, 81] |  |  |  |
| 2 | 50 | Twist back | [44, 86] |  |  |  |
| 3 | 100 | Load shoulder | [51, 82] |  |  |  |
| 4 | 200 | Elastic straight punch | [122, 85] | [122, 85] | jet (103, 85), spark (122, 85) | fist |
| 5 | 50 | Snap back | [105, 84] |  |  |  |
| 6 | 50 | Guard | [75, 79] |  |  |  |

## Riptide Barrage

Skill · 10 frames · 1 s · 4 hits · Standing → Low Float

| Frame | ms | Pose | Hand | Contact | Effect centre | Contact source |
|---|---|---|---|---|---|---|
| 1 | 100 | Sink | [77, 87] |  |  |  |
| 2 | 100 | Wind up | [60, 70] |  |  |  |
| 3 | 50 | High jab | [92, 75] | [92, 75] | flurry (87, 84), shock (92, 75) | fist |
| 4 | 100 | Switch | [75, 79] |  |  |  |
| 5 | 50 | Body shot | [93, 87] | [93, 87] | shock (93, 87) | fist |
| 6 | 100 | Duck | [78, 94] |  |  |  |
| 7 | 100 | Cross | [93, 73] | [93, 73] | shock (93, 73) | fist |
| 8 | 100 | Coil | [61, 97] |  |  |  |
| 9 | 200 | Rising hook | [84, 61] | [84, 61] | shock (84, 61) | fist |
| 10 | 100 | Reset | [76, 78] |  |  |  |

## Breaker Cannon

Ult · 14 frames · 2.1 s · 1 hits · Standing → Knockback

| Frame | ms | Pose | Hand | Contact | Effect centre | Contact source |
|---|---|---|---|---|---|---|
| 1 | 150 | Brace | [61, 82] |  |  |  |
| 2 | 150 | Sink | [60, 89] |  |  |  |
| 3 | 150 | Draw back | [49, 88] |  |  |  |
| 4 | 250 | Hold | [45, 83] |  |  |  |
| 5 | 100 | Clench | [60, 89] |  |  |  |
| 6 | 100 | Lift | [54, 77] |  |  |  |
| 7 | 100 | Torque | [52, 72] |  |  |  |
| 8 | 100 | Step | [48, 76] |  |  |  |
| 9 | 100 | Drive | [64, 84] |  |  |  |
| 10 | 100 | Extend | [66, 79] |  |  |  |
| 11 | 150 | Release | [97, 75] |  | fist (110, 75) |  |
| 12 | 300 | Giant fist | [108, 79] | [157, 79] | fist (129, 79), blast (157, 79) | giant fist |
| 13 | 200 | Recoil | [71, 114] |  |  |  |
| 14 | 150 | Grin | [72, 58] |  |  |  |
