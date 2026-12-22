# Shrine Tyrant | Final sprites

Use the PNGs at native size with nearest-neighbor sampling. Every cell is 128 × 128. Coordinates start at the top left, increase right and down, and use a ground pivot of (64, 116). Apply character movement and enemy launch velocity in the game.

The manifest lists each atlas entry as [sheet, zero-based row, frame count]. Read rows left to right, ignoring unused cells. PNG filenames and body frame numbers start at 1. The ticks array for each clip gives the complete layer stack every 50 ms from back to front. Each entry is [role, clip, frame, dx, dy, scale]. Align the cell centre at (64 + dx, 64 + dy), then scale around that centre. Draw on a larger surface to allow overscan. The fx atlas stores all slashes, the altar, projectile and impacts.

Hands marks the active hand or seal. Effects use [key, starting body frame, x, y, optional scale]. Read ticks for exact subframe timing, position and scale. Loop the arrow through draw and flight and the altar while summoned. Each other burst plays once per cue. For damage use hit_events, one entry per hit with milliseconds from move start. The hits map stores only the last contact per pose. Damage percentages apply across the whole move.

In Blender, play the Shrine Tyrant | Final scene at 20 fps. Image empties show the poses in the viewport. The render planes use packed PNGs and nearest sampling. The timeline starts idle at 1, dash at 17, attack at 21, skill at 31, chase at 51, ultimate at 67 and reactions at 109. The in-place cells share one pivot. The chase preview shifts the first frame left by 24 pixels. In game blink beside the target at its current height, then apply horizontal knockback on the kick. The arrow travels for 100 ms after release. Use the battlefield cue to darken the arena. The ultimate sweeps sample positions in the preview. Resolve each pulse on every enemy and launch only the primary on the final hit. Gameplay and enemy physics require integration in your engine.

## Know Your Place

Deal 20% more damage against enemies below 50% HP. Restore 15% of maximum HP per enemy defeated. Resolve these rules in the combat engine.

## Thousand Cuts

Chase · 8 frames · 0.8 s · 8 hits · Knockdown or High Float → Knockback

65% ATK total · single · Once per round

| Frame | ms | Pose | Hand | Contact | Effect centre | Contact source |
|---|---|---|---|---|---|---|
| 1 | 50 | Blink in low | [88, 93] |  |  |  |
| 2 | 100 | Double high cut | [92, 64] | [99, 77] | cut (93, 61), cut (99, 77) | slash |
| 3 | 100 | Double low cut | [95, 109] | [101, 87] | cut (91, 98), cut (101, 87) | slash |
| 4 | 100 | Double crosscut | [83, 77] | [98, 86] | cut (92, 68), cut (98, 86) | slash |
| 5 | 50 | Tuck knee | [83, 71] | [96, 72] | cut (96, 72) | slash |
| 6 | 200 | Drive side kick | [76, 70] | [107, 80] | drive (114, 80) | side kick |
| 7 | 100 | Retract leg | [79, 71] |  |  |  |
| 8 | 100 | Plant foot | [75, 80] |  |  |  |

| Hit | Time (ms) | Pose | Point | Source |
|---|---|---|---|---|
| 1 | 50 | 2 | [93, 61] | slash |
| 2 | 100 | 2 | [99, 77] | slash |
| 3 | 150 | 3 | [91, 98] | slash |
| 4 | 200 | 3 | [101, 87] | slash |
| 5 | 250 | 4 | [92, 68] | slash |
| 6 | 300 | 4 | [98, 86] | slash |
| 7 | 350 | 5 | [96, 72] | slash |
| 8 | 400 | 6 | [107, 80] | side kick |

## Invisible Rend

Attack · 6 frames · 0.5 s · 2 hits · Any → Unchanged

100% ATK total · single · No cooldown. 30% chance of Defense Down for 2 turns.

| Frame | ms | Pose | Hand | Contact | Effect centre | Contact source |
|---|---|---|---|---|---|---|
| 1 | 50 | Fold arms | [69, 76] |  |  |  |
| 2 | 50 | Raise fingers | [73, 66] |  |  |  |
| 3 | 100 | Flick across | [88, 69] | [144, 70] | rend (144, 70), nick (144, 70) | finger flick |
| 4 | 50 | Reverse wrist | [73, 58] |  |  |  |
| 5 | 150 | Snap down | [86, 87] | [144, 91] | rend (144, 91), nick (144, 91) | finger flick |
| 6 | 100 | Fold arms | [71, 75] |  |  |  |

| Hit | Time (ms) | Pose | Point | Source |
|---|---|---|---|---|
| 1 | 100 | 3 | [144, 70] | finger flick |
| 2 | 250 | 5 | [144, 91] | finger flick |

## Infernal Arrow

Skill · 10 frames · 1 s · 3 hits · Any → Knockdown

180% ATK total · single · 3-turn cooldown. Burn for 2 turns.

| Frame | ms | Pose | Hand | Contact | Effect centre | Contact source |
|---|---|---|---|---|---|---|
| 1 | 100 | Open palms | [74, 84] |  |  |  |
| 2 | 100 | Gather flame | [79, 82] |  | arrow (70, 82), arrow (70, 82) |  |
| 3 | 50 | Raise aim | [77, 79] |  | arrow (68, 78) |  |
| 4 | 100 | Draw | [87, 74] |  | arrow (72, 75), arrow (72, 75) |  |
| 5 | 50 | Hold | [90, 73] |  | arrow (73, 71) |  |
| 6 | 100 | Release | [90, 73] |  | arrow (104, 74), arrow (126, 74) |  |
| 7 | 100 | First contact | [89, 75] | [148, 74] | inferno (148, 79) | arrow |
| 8 | 100 | Detonate | [88, 78] | [148, 80] | inferno (148, 79) | ignition |
| 9 | 200 | Blast down | [85, 84] | [148, 91] | inferno (148, 79) | knockdown blast |
| 10 | 100 | Relax | [78, 89] |  |  |  |

| Hit | Time (ms) | Pose | Point | Source |
|---|---|---|---|---|
| 1 | 500 | 7 | [148, 74] | arrow |
| 2 | 600 | 8 | [148, 80] | ignition |
| 3 | 700 | 9 | [148, 91] | knockdown blast |

## Throne of Carnage

Ult · 14 frames · 2.1 s · 20 hits · Any → High Float on primary

160% ATK total · all · 5-turn cooldown. All enemies. Defense Down for 2 turns on primary.

| Frame | ms | Pose | Hand | Contact | Effect centre | Contact source |
|---|---|---|---|---|---|---|
| 1 | 150 | Unfold | [77, 79] |  |  |  |
| 2 | 150 | Join palms | [67, 75] |  |  |  |
| 3 | 150 | Raise seal | [66, 73] |  |  |  |
| 4 | 250 | Hold | [66, 75] |  | altar (28, 107) |  |
| 5 | 100 | Altar rises | [67, 75] | [108, 73] | cleave (108, 73) | area cut |
| 6 | 100 | Spread lower arms | [67, 73] | [133, 58] | cleave (165, 85), cleave (133, 58) | area cut |
| 7 | 100 | Open domain | [67, 75] | [117, 92] | cleave (176, 54), cleave (117, 92) | area cut |
| 8 | 100 | Cut left flank | [66, 74] | [108, 73] | cleave (153, 67), cleave (108, 73) | area cut |
| 9 | 100 | Cut centre | [66, 71] | [133, 58] | cleave (165, 85), cleave (133, 58) | area cut |
| 10 | 100 | Cut right flank | [66, 72] | [117, 92] | cleave (176, 54), cleave (117, 92) | area cut |
| 11 | 150 | Tighten seal | [69, 80] | [165, 85] | cleave (153, 67), cleave (108, 73), cleave (165, 85) | area cut |
| 12 | 300 | Launch primary | [81, 60] | [136, 49] | cleave (133, 58), cleave (176, 54), cleave (117, 92), cleave (153, 67), cleave (108, 73), cleave (136, 49) | launch |
| 13 | 200 | Lower hands | [82, 80] |  |  |  |
| 14 | 150 | Fold arms | [70, 76] |  |  |  |

| Hit | Time (ms) | Pose | Point | Source |
|---|---|---|---|---|
| 1 | 750 | 5 | [108, 73] | area cut |
| 2 | 800 | 6 | [165, 85] | area cut |
| 3 | 850 | 6 | [133, 58] | area cut |
| 4 | 900 | 7 | [176, 54] | area cut |
| 5 | 950 | 7 | [117, 92] | area cut |
| 6 | 1000 | 8 | [153, 67] | area cut |
| 7 | 1050 | 8 | [108, 73] | area cut |
| 8 | 1100 | 9 | [165, 85] | area cut |
| 9 | 1150 | 9 | [133, 58] | area cut |
| 10 | 1200 | 10 | [176, 54] | area cut |
| 11 | 1250 | 10 | [117, 92] | area cut |
| 12 | 1300 | 11 | [153, 67] | area cut |
| 13 | 1350 | 11 | [108, 73] | area cut |
| 14 | 1400 | 11 | [165, 85] | area cut |
| 15 | 1450 | 12 | [133, 58] | area cut |
| 16 | 1500 | 12 | [176, 54] | area cut |
| 17 | 1550 | 12 | [117, 92] | area cut |
| 18 | 1600 | 12 | [153, 67] | area cut |
| 19 | 1650 | 12 | [108, 73] | area cut |
| 20 | 1700 | 12 | [136, 49] | launch |
