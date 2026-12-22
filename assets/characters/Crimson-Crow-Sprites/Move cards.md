# Crimson-Crow

## Import and playback

Use RGBA cutouts at 1 world unit per pixel in Blender. Sample nearest at integer display scales, without mipmaps. The upright stance is 60 pixels tall. Slice 128 × 128 cells left to right, starting at row zero. Files and pose numbers start at 1. Ground the body at (64,116). Measure from top left with positive Y down. The hand column tracks the active glove, kicking boot or gaze anchor. Contacts are local to the event frame.

Read ticks at 20 Hz in back-to-front order. Place each layer centre at (64 + dx, 64 + dy) and scale about that point. Allow overscan. A power layer can reference a body pose for the decoy. The effect column gives centres for each pose, including continuing effects. Follow ticks for exact changes within a hold. Loop idle, dash and airborne. Cycle wingstep, needle, flock and iris every 200 ms while active. Stop other effects after stage four.

The demo uses preview_offsets_x per pose and a 280 × 156 camera centred on (64,84). Add vertical offsets in pose order for chase [0,-16,-33,-31,-20,0,0,0], airborne [-24,-12] and ultimate poses 4–9 [-11 each]. Apply offsets to the entire composite. The game supplies travel, launch, collision, stealth, targeting and status logic. The demo uses fixed sample contacts. Damage values and status strength belong to the combat system.

## Timeline at 20 fps

1 IDLE · 17 DASH · 21 ATTACK · 31 SKILL · 51 CHASE · 67 ULT · 109 HURT · 112 AIRBORNE · 118 KNOCKBACK · 122 KNOCKDOWN · 128 KO · last frame 139

## Quill and Edge · attack

6 frames · 500 ms · 2 hits · Standing → Standing

Spawn needle at the open hand on pose 3. Loop it toward the right until collision. The sample tip reaches (122,75) after 50 ms. Freeze spark at that world point as the caster advances. The second spark follows the horizontal sword tip on pose 5. Both sparks run 200 ms.

Frame | ms | Pose | Hand | Contact | Effect centre | Contact source
---:|---:|---|---|---|---|---
1 | 50 | Palm kunai | [58, 90] | — | — | —
2 | 50 | Cock at ear | [55, 71] | — | — | —
3 | 100 | Cast kunai | [93, 75] | [122, 75] | needle (93,75), needle (114,75), spark (122,75) | kunai +50 ms
4 | 50 | Draw sword high | [55, 59] | — | spark (118,75) | —
5 | 150 | Cut across ribs | [86, 80] | [107, 80] | spark (107,75), spark (107,80) | sword tip
6 | 100 | Lower blade | [57, 91] | — | spark (107,80) | —

## Rook Exchange · skill

10 frames · 1000 ms · 1 conditional contact · Standing → Blind on decoy hit

Start flock at the torso on pose 3. On pose 7 relocate the caster under stealth and leave a separate copy of pose 5 at the original position. Flock circles that copy through pose 8. Pose 9 models a successful enemy strike on the decoy. Only on that trigger remove the copy, play blackout for 200 ms and blind the attacker. Without a trigger suppress the flash and blind. No direct damage event is assigned.

Frame | ms | Pose | Hand | Contact | Effect centre | Contact source
---:|---:|---|---|---|---|---
1 | 100 | Gather hands | [75, 82] | — | — | —
2 | 100 | Lock seal | [68, 78] | — | — | —
3 | 50 | Dip chin | [69, 79] | — | flock (64,86) | —
4 | 100 | Spread arms | [85, 85] | — | flock (64,86) | —
5 | 50 | Fold inward | [63, 79] | — | flock (64,86) | —
6 | 100 | Duck through flock | [70, 114] | — | flock (64,86) | —
7 | 100 | Emerge low | [77, 93] | — | decoy (127,64), flock (127,86) | —
8 | 100 | Open palm | [85, 76] | — | decoy (127,64), flock (127,86) | —
9 | 200 | Spring decoy | [83, 83] | [127, 86] | blackout (127,86) | decoy counter
10 | 100 | Vanish into guard | [69, 74] | — | — | —

## Gallows Heel · chase

8 frames · 800 ms · 1 hit · High Float → Knockdown

Enter only on High Float. Blink above and behind the launched opponent on pose 2. Wingstep covers departure and arrival through pose 3. Track the raised boot through the horizontal sweep. Only the descending heel connects. Start fault at the heel on pose 6 for 200 ms and drive the opponent straight down to Knockdown.

Frame | ms | Pose | Hand | Contact | Effect centre | Contact source
---:|---:|---|---|---|---|---
1 | 50 | Sink into takeoff | [81, 100] | — | — | —
2 | 100 | Blink behind and above | [48, 83] | — | wingstep (64,87) | —
3 | 100 | Tuck the knee | [71, 100] | — | wingstep (64,87) | —
4 | 100 | Raise heel overhead | [82, 65] | — | — | —
5 | 50 | Snap leg forward | [96, 82] | — | — | —
6 | 200 | Drive heel down | [82, 115] | [82, 115] | fault (82,115) | descending heel
7 | 100 | Absorb landing | [76, 115] | — | — | —
8 | 100 | Rise to guard | [78, 76] | — | — | —

## Tsukuyomi · ult

14 frames · 2100 ms · 1 hit · Standing → Mental prison

Play the four iris panels behind the caster from pose 4 through 9. The title and target are part of the panel. Poses 10–11 pull the view back to the caster. On pose 12 centre prison on the enemy and resolve one heavy mental hit. Hold the four stages for 100, 100, 50 and 50 ms at scales 2.85, 2.85, 1.30 and 1.15. The first two fill the camera. Suggested multi-turn debuffs reduce accuracy and speed for three turns. Tune in the host game.

Frame | ms | Pose | Hand | Contact | Effect centre | Contact source
---:|---:|---|---|---|---|---
1 | 150 | Lift hand | [69, 72] | — | — | —
2 | 150 | Form seal | [70, 72] | — | — | —
3 | 150 | Cover eye | [69, 65] | — | — | —
4 | 250 | Reveal iris | [66, 65] | — | iris (160,95) | —
5 | 100 | Lower stance | [77, 81] | — | iris (160,95) | —
6 | 100 | Drop to knee | [63, 114] | — | iris (160,95) | —
7 | 100 | Aim two fingers | [87, 84] | — | iris (160,95) | —
8 | 100 | Hold gaze | [75, 90] | — | iris (160,95) | —
9 | 100 | Curl fingers | [81, 110] | — | iris (160,95) | —
10 | 100 | Raise palm | [80, 76] | — | — | —
11 | 150 | Draw fist back | [57, 89] | — | — | —
12 | 300 | Crush illusion | [91, 79] | [124, 79] | prison (124,79) | gaze
13 | 200 | Release | [79, 85] | — | — | —
14 | 150 | Return | [68, 65] | — | — | —
