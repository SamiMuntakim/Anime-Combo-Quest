# Naruto | Combat sprites

Use the PNGs at native size with nearest-neighbor sampling. Every cell is 128 × 128. Coordinates start at the top left, increase right and down, and use a ground pivot of (64, 116). Apply character movement and enemy launch velocity in the game.

The manifest lists each atlas entry as [sheet, zero-based row, frame count]. Read rows left to right, ignoring unused cells. PNG filenames and body frame numbers start at 1. The ticks array for each clip gives the complete layer stack every 50 ms from back to front. Each entry is [role, clip, frame, dx, dy, scale]. Align the cell centre at (64 + dx, 64 + dy), then scale around that centre. Draw on a larger surface to allow overscan. Clones use the body atlas. Effects and powers use the fx atlas.

In each move, hands gives the active hand or seal centre. Use hits for contact, including kicks and clone strikes. Clones use [first frame, last frame, body clip, pose, dx, dy]. Effects use [clip, start frame, centre x, centre y, optional scale]. One-shots advance every tick. Keep the Rasengan spinning through the charge using the ticks track. The hand remains visible in front of the orb.

In Blender, play the Naruto | Final scene at 20 fps. Image empties show the poses in the viewport. The render planes use packed PNGs and nearest sampling. The timeline starts idle at 1, dash at 17, attack at 21, skill at 31, chase at 51, ultimate at 67 and reactions at 111. The preview shows in-place movement. Gameplay and enemy physics require integration in your engine.

## Clone Tag-Team Kick

Attack · 6 frames · 0.5 s · 2 hits · Standing → Knockback

| Frame | ms | Pose | Hand | Contact | Effect centre | Clone pose and offset |
|---|---|---|---|---|---|---|
| 1 | 100 | Cross fingers | [66, 79] |  |  |  |
| 2 | 50 | Pivot | [79, 93] |  |  | attack 2 (-24, +0) |
| 3 | 50 | Clone kicks low | [77, 79] | [90, 97] | sweep (90, 97), spark (90, 97) | chase 4 (-7, +12) |
| 4 | 150 | Drive the heel forward | [76, 77] | [98, 83] | spark (98, 83) | chase 4 (-7, +12) |
| 5 | 50 | Swing up | [76, 76] |  |  | attack 6 (-24, +0) |
| 6 | 100 | Reset | [74, 87] |  |  |  |

## Sky Catch • Rising Kick

Chase · 8 frames · 0.8 s · 3 hits · High Float → High Float

| Frame | ms | Pose | Hand | Contact | Effect centre | Clone pose and offset |
|---|---|---|---|---|---|---|
| 1 | 50 | Coil | [69, 115] |  |  |  |
| 2 | 100 | Clones intercept | [87, 84] |  | lift (73, 81) | chase 2 (+0, -23), chase 2 (+15, +5) |
| 3 | 100 | Knee to chest | [78, 76] | [73, 81] |  | chase 2 (+0, -23), chase 2 (+15, +5) |
| 4 | 100 | Snap side kick | [78, 79] | [97, 85] | lift (97, 85) |  |
| 5 | 50 | Tuck | [68, 86] |  |  |  |
| 6 | 200 | Launch with heel | [48, 83] | [81, 61] | launch (81, 40) |  |
| 7 | 100 | Follow through | [46, 87] |  |  |  |
| 8 | 100 | Three-point landing | [70, 114] |  |  |  |

## Clone Swarm

Skill · 10 frames · 1 s · 4 hits · Standing → Knockdown

| Frame | ms | Pose | Hand | Contact | Effect centre | Clone pose and offset |
|---|---|---|---|---|---|---|
| 1 | 100 | Brace | [77, 95] |  |  |  |
| 2 | 100 | Cross fingers | [64, 83] |  |  |  |
| 3 | 100 | Summon | [85, 81] |  | smoke (32, 80) | dash 1 (-30, +0), chase 2 (+5, -27) |
| 4 | 50 | Rush | [53, 87] |  | smoke (76, 42) | dash 1 (-30, +0), chase 2 (+5, -27) |
| 5 | 100 | Low clone kicks | [68, 113] | [97, 97] | spark (97, 97) | chase 4 (+0, +12), chase 3 (-21, -16) |
| 6 | 100 | High clone punches | [84, 73] | [89, 63] | spark (89, 63) | skill 7 (+0, -19), chase 5 (-32, -12) |
| 7 | 100 | Straight punch | [89, 82] | [89, 82] | spark (89, 82) | chase 5 (-32, -12), skill 8 (+14, -14) |
| 8 | 100 | Raise fists | [67, 54] |  |  | skill 8 (+14, -14), skill 9 (-23, -6), skill 9 (+23, -8) |
| 9 | 150 | Hammer down | [70, 114] | [70, 114] | crash (70, 91) | skill 9 (-23, -6), skill 9 (+23, -8) |
| 10 | 100 | Recover | [78, 84] |  |  |  |

## Giant Rasengan • Twin Spiral

Ult · 14 frames · 2.2 s · 1 hits · Standing → Knockback

| Frame | ms | Pose | Hand | Contact | Effect centre | Clone pose and offset |
|---|---|---|---|---|---|---|
| 1 | 150 | Call helper | [67, 81] |  |  |  |
| 2 | 150 | Open palm | [55, 91] |  | rasengan (53, 89) | chase 2 (-39, +6) |
| 3 | 150 | Clone starts rotation | [49, 93] |  | rasengan (46, 90) | chase 2 (-49, +6) |
| 4 | 150 | Reach back | [46, 92] |  | rasengan (41, 87) | chase 2 (-56, +6) |
| 5 | 150 | Brace | [44, 95] |  | rasengan (38, 89) | chase 2 (-62, +6) |
| 6 | 200 | Draw power | [46, 75] |  | rasengan (38, 67) | chase 2 (-64, -5) |
| 7 | 250 | Hold overhead | [50, 64] |  | rasengan (40, 54) | chase 2 (-66, -16) |
| 8 | 100 | Wind up | [48, 97] |  | rasengan (39, 88) | chase 2 (-66, +6) |
| 9 | 100 | Rush | [62, 90] |  | rasengan (55, 83) |  |
| 10 | 100 | Thrust | [94, 80] |  | rasengan (105, 80) |  |
| 11 | 300 | Detonate | [96, 79] | [119, 79] | rasengan (109, 79), nova (157, 79) |  |
| 12 | 150 | Push through | [98, 84] |  | rasengan (110, 84) |  |
| 13 | 150 | Kneel | [64, 114] |  |  |  |
| 14 | 100 | Stand | [76, 94] |  |  |  |
