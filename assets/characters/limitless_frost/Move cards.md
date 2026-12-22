# Limitless Frost

## Import and playback

Use 128 × 128 RGBA cells at one Blender unit per pixel, nearest filtering, no mipmaps. Standing height is 60 px. Cut left to right in zero-based rows. Individual filenames and pose numbers begin at 1. Place (64,116) on the ground. Coordinates start at the top left and increase right and down. Hand tracks the casting hand, fist or relevant anchor, including the eye and pocket during rests.

Play ticks at 20 Hz in back-to-front order. For each [role, clip, frame, dx, dy, scale] place the cell centre at (64+dx,64+dy) and scale around that point. Allow overscan for cinematic layers. Loop idle, dash and airborne. Ruby, ripple and well may cycle at 50 ms per phase while active. Other effects play once. The table lists all centres used during each pose. Ticks specify exact offsets, layer order and holds.

Preview camera spans 280 × 156 centred at (64,84). Add preview_offsets_x by body frame to every layer, then apply vertical offsets [0,-16,-24,-26,-26,-26,0,0] for chase and [-24,-12] for airborne. These are sample trajectories. Use game positions for travel, collision, launches, knockback and targeting. Damage values below are initial tuning proposals.

## Timeline at 20 fps

1 IDLE · 17 DASH · 21 ATTACK · 31 SKILL · 51 CHASE · 67 ULT · 109 HURT · 112 AIRBORNE · 118 KNOCKBACK · 122 KNOCKDOWN · 128 KO · last frame 139

## Passive rules for the host game

**Untouchable** negates the first direct hit each turn and its combo state. Damage over time bypasses the guard. Subsequent hits resolve normally. For a block cue use the ripple loop at the incoming contact for 200 ms without entering hurt.

**Sixfold Perception** adds 20% critical chance and 20% critical damage against debuffed targets. Restore 10 energy when Untouchable triggers. Every third ability used reduces the remaining Azure Collapse cooldown by one turn, down to zero.

## Infinity Barrage · attack

6 frames · 500 ms · 3 hits · Standing → Low Float

Hit one enemy for 30%, 30% and 60% ATK. Play fracture for four ticks at each fist contact, locking earlier hits in world space. Ripple follows the front fist through poses 4–5. The uppercut launches into Low Float. Roll a 25% chance to reduce defense by 15% for two turns.

Frame | ms | Pose | Hand | Contact | Effect centre | Contact source
---:|---:|---|---|---|---|---
1 | 50 | Slip fist from pocket | [74, 75] | — | — | —
2 | 50 | Straight jab | [87, 74] | [89, 74] | fracture (89,74) | straight fist
3 | 100 | Drive body blow | [93, 86] | [95, 86] | fracture (89,74), fracture (95,86) | body blow
4 | 50 | Coil low | [76, 95] | — | ripple (76,95), fracture (84,74), fracture (90,86) | —
5 | 150 | Launch uppercut | [86, 57] | [87, 55] | ripple (86,57), fracture (87,86), fracture (87,55) | rising fist
6 | 100 | Relax guard | [74, 91] | — | fracture (87,55) | —

## Azure Collapse · skill

10 frames · 1000 ms · 2 hits · Standing → High Float

Three-turn cooldown. Target one enemy and adjacent enemies. Well spirals inward from pose 3 through 8. Pull the group for 60% ATK on pose 6. Collapse erupts under them for four ticks on pose 9, dealing 140% ATK and launching into High Float. Reduce speed by 25% for two turns and queue Crimson Reversal if available.

Frame | ms | Pose | Hand | Contact | Effect centre | Contact source
---:|---:|---|---|---|---|---
1 | 100 | Ready the seal | [75, 74] | — | — | —
2 | 100 | Raise two fingers | [78, 60] | — | — | —
3 | 50 | Hook wrist | [78, 74] | — | well (127,84) | —
4 | 100 | Reach out | [85, 73] | — | well (127,84) | —
5 | 50 | Pinch gravity well | [83, 73] | — | well (119,84) | —
6 | 100 | Pull inward | [70, 74] | [110, 84] | well (110,84) | gravity pull
7 | 100 | Wind arm down | [81, 109] | — | well (110,84) | —
8 | 100 | Sweep upward | [81, 71] | — | well (110,84) | —
9 | 200 | Launch cluster | [79, 58] | [110, 102] | collapse (110,102) | vertical launch
10 | 100 | Release grip | [80, 78] | — | — | —

## Crimson Reversal · chase

8 frames · 800 ms · 1 hit · High Float → Knockback

Once per turn from High Float. Blink beside the airborne target. Ruby charges near the fingers from pose 4 through the first tick of 6. Repulse travels right for four ticks on pose 6. Deal 130% ATK at contact and knock the victim sideways. Enemies struck by the displaced victim take 40% splash damage.

Frame | ms | Pose | Hand | Contact | Effect centre | Contact source
---:|---:|---|---|---|---|---
1 | 50 | Dip into blink | [81, 85] | — | — | —
2 | 100 | Lift off | [74, 74] | — | — | —
3 | 100 | Float beside target | [61, 86] | — | — | —
4 | 100 | Raise two fingers | [74, 80] | — | ruby (76,73) | —
5 | 50 | Aim at forehead | [78, 72] | — | ruby (87,72) | —
6 | 200 | Fire repulsion blast | [82, 77] | [99, 77] | ruby (91,77), repulse (99,77), repulse (113,77), repulse (128,77), repulse (143,77) | repulsion right
7 | 100 | Drop to ground | [76, 90] | — | — | —
8 | 100 | Settle into pocket | [75, 71] | — | — | —

## Infinite Void â€” Hollow Eclipse · ult

14 frames · 2100 ms · 1 hit · Any → Knockdown

Five-turn cooldown. Infinity opens over poses 5–8, holding each panel for 100 ms. Well expands over the iris on 8. Well and ruby converge at the hands on 9–10. Eclipse holds the violet globe for 150 ms on 11, then plays the beam for 100 ms, explosion for 150 ms and shards for 50 ms. Sample collision is 50 ms after release. Apply one hit to all enemies for 320% ATK ignoring 30% defense. Knock down and apply Information Overload for two turns. Block actions on the first turn, prevent chases and reduce speed by 40% for both turns.

Frame | ms | Pose | Hand | Contact | Effect centre | Contact source
---:|---:|---|---|---|---|---
1 | 150 | Raise hand | [73, 71] | — | — | —
2 | 150 | Catch blindfold | [74, 69] | — | — | —
3 | 150 | Lower blindfold | [74, 75] | — | — | —
4 | 250 | Reveal cyan eye | [71, 78] | — | — | —
5 | 100 | Lift chin | [67, 65] | — | infinity (144,84) | —
6 | 100 | Focus gaze | [67, 69] | — | infinity (144,84) | —
7 | 100 | Cross fingers | [71, 74] | — | infinity (144,84) | —
8 | 100 | Open void | [88, 75] | — | infinity (144,84), well (144,84) | —
9 | 100 | Spread palms | [79, 73] | — | well (45,63), ruby (85,63), well (47,64), ruby (83,64) | —
10 | 100 | Converge hands | [67, 78] | — | well (60,78), ruby (75,78), well (65,78), ruby (70,78) | —
11 | 150 | Aim fingers | [81, 73] | — | eclipse (95,73) | —
12 | 300 | Fire violet blast | [91, 80] | [199, 80] | eclipse (148,80), eclipse (199,80) | violet beam +50 ms
13 | 200 | Pull blindfold up | [74, 68] | — | — | —
14 | 150 | Return to guard | [60, 88] | — | — | —
