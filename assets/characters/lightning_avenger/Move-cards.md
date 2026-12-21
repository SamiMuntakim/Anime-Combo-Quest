# Lightning Avenger · Move cards

Frames start at 1. Coordinates use the top left of the right-facing 128 px cell as (0, 0). Hand means sword hand or thrusting hand. Contact cues are for playback. Use the battle log for actual outcomes. All state links and hit counts except the three attack hits are proposed.

## Groundwire Sever

chase · 8 frames · 800 ms · 2 hits  
Knockback → Knockback. Run down a sliding target and slash it away horizontally.  
Hit frames 4, 6  
Blade current follows the sword on frames 1–6. The directional burst starts at contact on frame 6.

| Frame | ms | Pose | Hand | Free hand | Tip | Blade anchor | Cue |
|---|---|---|---|---|---|---|---|
| 1 | 90 | Lower blade behind hip | 46,96 | 83,86 | 29,113 | 36,106 |  |
| 2 | 90 | Run down the target, tip on ground | 46,100 | 85,89 | 27,115 | 35,109 |  |
| 3 | 100 | Plant foot and drag the edge | 47,103 | 83,88 | 26,115 | 35,110 |  |
| 4 | 80 | Snap a low cut across the shin | 81,94 | 60,87 | 104,100 | 95,98 | Hit |
| 5 | 90 | Coil for the backhand | 53,71 | 79,79 | 35,55 | 42,62 |  |
| 6 | 160 | Drive the blade straight through the guard | 85,83 | 58,89 | 109,82 | 99,82 | Hit |
| 7 | 90 | Carry the blade outward | 76,95 | 59,92 | 96,109 | 88,103 |  |
| 8 | 100 | Reclaim guard | 49,90 | 80,78 | 29,103 | 37,98 |  |

## Threefold Edge

attack · 6 frames · 500 ms · 3 hits  
Neutral → no forced state. Three distinct sword contacts.  
Hit frames 2, 3, 5  
Slash on blade and spark at blade tip on each hit.

| Frame | ms | Pose | Hand | Free hand | Tip | Blade anchor | Cue |
|---|---|---|---|---|---|---|---|
| 1 | 90 | Wind up above shoulder | 54,64 | 81,75 | 39,46 | 45,53 |  |
| 2 | 70 | Descending diagonal cut | 80,79 | 65,81 | 101,91 | 92,86 | Hit |
| 3 | 70 | Reverse rising cut | 76,72 | 83,83 | 95,57 | 87,63 | Hit |
| 4 | 70 | Draw blade across hip | 57,92 | 83,76 | 80,87 | 71,89 |  |
| 5 | 120 | Straight finishing thrust | 86,83 | 57,90 | 110,83 | 100,83 | Hit |
| 6 | 80 | Recover edge | 50,91 | 81,77 | 31,106 | 39,100 |  |

## Volt Pierce

skill · 10 frames · 1000 ms · 1 hits  
Neutral → no forced state. Stun is a separate battle-log status.  
Hit frames 7  
Hand current tracks the thrusting palm. Discharge at contact. The game supplies travel.

| Frame | ms | Pose | Hand | Free hand | Tip | Blade anchor | Cue |
|---|---|---|---|---|---|---|---|
| 1 | 80 | Lower centre of gravity | 47,91 | 81,79 | — | — |  |
| 2 | 100 | Brace the wrist | 62,96 | 66,95 | — | — |  |
| 3 | 110 | Draw charge to hip | 50,99 | 79,82 | — | — |  |
| 4 | 100 | Hold the charged hand low | 46,102 | 83,86 | — | — |  |
| 5 | 70 | First sprint stride | 48,90 | 87,92 | — | — |  |
| 6 | 70 | Drive shoulder forward | 65,91 | 56,85 | — | — |  |
| 7 | 170 | Thrust through the target | 90,84 | 56,93 | — | — | Hit |
| 8 | 100 | Extend through contact | 88,89 | 56,92 | — | — |  |
| 9 | 90 | Pull palm back | 74,93 | 79,79 | — | — |  |
| 10 | 110 | Relax palm | 53,89 | 79,77 | — | — |  |

## Midnight Inferno

ult · 14 frames · 2220 ms · 1 hits  
Neutral → Knockdown. Burn is a separate battle-log status.  
Hit frames 10  
Screen-space eye at (64, 36) for frames 1–5. Fire erupts at the target ground pivot, previewed at (112, 116).

| Frame | ms | Pose | Hand | Free hand | Tip | Blade anchor | Cue |
|---|---|---|---|---|---|---|---|
| 1 | 130 | Open eye cut-in, lower chin | 49,89 | 79,78 | 28,100 | 37,95 |  |
| 2 | 150 | Raise free hand | 50,89 | 78,73 | 30,102 | 38,96 |  |
| 3 | 160 | Brace two fingers near brow | 51,88 | 76,68 | 31,102 | 40,96 |  |
| 4 | 180 | Focus the gaze | 52,87 | 75,67 | 33,101 | 41,95 |  |
| 5 | 180 | Hold gaze while eye closes out | 51,87 | 76,68 | 30,99 | 39,94 |  |
| 6 | 150 | Turn shoulder forward | 48,87 | 78,72 | 27,98 | 36,93 |  |
| 7 | 160 | Gather at chest | 47,86 | 74,80 | 25,95 | 34,91 |  |
| 8 | 150 | Lock on | 47,88 | 81,77 | 23,93 | 33,91 |  |
| 9 | 130 | Release at target | 48,91 | 89,76 | 25,97 | 34,94 |  |
| 10 | 280 | Flame pillar detonates | 49,94 | 91,82 | 27,103 | 36,99 | Hit |
| 11 | 130 | Sustain the flame | 49,93 | 89,83 | 28,104 | 36,99 |  |
| 12 | 130 | Lower hand | 49,91 | 84,87 | 28,103 | 37,98 |  |
| 13 | 130 | Sheathe power | 49,90 | 80,87 | 29,104 | 37,98 |  |
| 14 | 160 | Fix gaze | 49,89 | 78,84 | 29,102 | 37,96 |  |
