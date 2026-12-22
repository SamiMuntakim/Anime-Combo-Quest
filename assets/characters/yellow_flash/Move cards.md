# Minato | Combat sprites

Use the PNGs at native size with nearest-neighbor sampling. Every cell is 128 × 128. Coordinates start at the top left, increase right and down, and use a ground pivot of (64, 116). Apply character movement and enemy launch velocity in the game.

The manifest lists each atlas entry as [sheet, zero-based row, frame count]. Read rows left to right, ignoring unused cells. PNG filenames and body frame numbers start at 1. The ticks array for each clip gives the complete layer stack every 50 ms from back to front. Each entry is [role, clip, frame, dx, dy, scale]. Align the cell centre at (64 + dx, 64 + dy), then scale around that centre. Draw on a larger surface to allow overscan. Flying knives, impacts and powers use the fx atlas.

In each move, hands gives the active hand or seal centre. Use hits for contact, including kicks and blade tips. Knife contact is 50 ms after release in the preview. For a live target, spawn the projectile at the hand, loop kunai and play spark on collision. Effects use [clip, start frame, centre x, centre y, optional scale]. One-shots advance every tick. Keep the Rasengan spinning through the charge using the ticks track. The hand remains visible in front of the orb.

In Blender, play the Minato | Final scene at 20 fps. Image empties show the poses in the viewport. The render planes use packed PNGs and nearest sampling. The timeline starts idle at 1, dash at 17, attack at 21, skill at 31, chase at 51, ultimate at 67 and reactions at 109. The in-place cells share one pivot. Only the Blender preview uses preview_offsets_x to demonstrate teleport spacing. Target successive enemies on ultimate frames 6, 8 and 10, then apply the area knockdown on frame 12. Gameplay and enemy physics require integration in your engine.

## Flying Thunder God • Rasengan Drop

Chase · 8 frames · 0.8 s · 2 hits · High Float → Knockdown

| Frame | ms | Pose | Hand | Contact | Effect centre | Contact source |
|---|---|---|---|---|---|---|
| 1 | 50 | Crouch and mark | [76, 115] |  |  |  |
| 2 | 100 | Blink above | [77, 87] |  | blink (66, 82) |  |
| 3 | 100 | Knee check | [77, 74] | [72, 81] | spark (72, 81) | knee |
| 4 | 100 | Open palm overhead | [77, 50] |  | rasengan (80, 43) |  |
| 5 | 50 | Dive | [87, 103] |  | rasengan (92, 104) |  |
| 6 | 200 | Drive the orb down | [82, 115] | [82, 115] | crater (84, 91), rasengan (86, 113) | rasengan |
| 7 | 100 | Brace against ground | [73, 116] |  |  |  |
| 8 | 100 | Rise | [75, 79] |  |  |  |

## Marked Kunai Volley

Attack · 6 frames · 0.5 s · 2 hits · Standing → Low Float

| Frame | ms | Pose | Hand | Contact | Effect centre | Contact source |
|---|---|---|---|---|---|---|
| 1 | 50 | Draw marked blade | [60, 87] |  |  |  |
| 2 | 50 | Cock throwing arm | [52, 65] |  |  |  |
| 3 | 100 | First release | [93, 77] | [127, 77] | kunai (104, 77), spark (127, 77) | kunai |
| 4 | 50 | Draw second blade low | [51, 100] |  |  |  |
| 5 | 150 | Second release upward | [85, 72] | [119, 68] | kunai (96, 72), spark (119, 68) | kunai |
| 6 | 100 | Return to guard | [75, 76] |  |  |  |

## Flying Thunder God • Crosscut

Skill · 10 frames · 1 s · 3 hits · Standing → Knockback

| Frame | ms | Pose | Hand | Contact | Effect centre | Contact source |
|---|---|---|---|---|---|---|
| 1 | 100 | Set a seal | [69, 81] |  |  |  |
| 2 | 100 | Draw kunai | [57, 89] |  |  |  |
| 3 | 50 | Blink close | [54, 84] |  | blink (52, 79) |  |
| 4 | 100 | Cut high | [93, 71] | [104, 70] | slash (95, 70) | blade |
| 5 | 50 | Slip low | [51, 99] |  | blink (52, 79) |  |
| 6 | 100 | Cut low | [88, 109] | [98, 110] | slash (89, 110) | blade |
| 7 | 100 | Twist away | [88, 86] |  |  |  |
| 8 | 100 | Reappear | [61, 50] |  | blink (52, 79) |  |
| 9 | 200 | Drive blade forward | [98, 87] | [108, 87] | slash (99, 87) | blade |
| 10 | 100 | Withdraw | [67, 80] |  |  |  |

## Yellow Flash • Team Sweep

Ult · 14 frames · 2.1 s · 4 hits · Standing → Knockdown

| Frame | ms | Pose | Hand | Contact | Effect centre | Contact source |
|---|---|---|---|---|---|---|
| 1 | 150 | Form seal | [66, 78] |  |  |  |
| 2 | 150 | Plant feet | [84, 86] |  |  |  |
| 3 | 150 | Lean forward | [57, 88] |  |  |  |
| 4 | 250 | Hold | [75, 93] |  |  |  |
| 5 | 100 | Vanish | [55, 88] |  | flash (63, 76) |  |
| 6 | 100 | First pass | [91, 76] | [91, 76] | spark (91, 76) | flash |
| 7 | 100 | Fold | [70, 85] |  | flash (63, 113) |  |
| 8 | 100 | Second pass | [60, 115] | [95, 113] | spark (95, 113) | flash |
| 9 | 100 | Pivot | [87, 78] |  | flash (63, 73) |  |
| 10 | 100 | Third pass | [74, 72] | [96, 73] | spark (96, 73) | flash |
| 11 | 150 | Rise above team | [79, 46] |  |  |  |
| 12 | 300 | Final dive | [93, 103] | [93, 103] | blast (93, 88) | blast |
| 13 | 200 | Land | [77, 114] |  |  |  |
| 14 | 150 | Stand | [74, 90] |  |  |  |
