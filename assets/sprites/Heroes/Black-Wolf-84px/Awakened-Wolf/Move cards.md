# Black Wolf Awakened

Import straight RGBA with point sampling, no mipmaps. Cells are 180 px square. Upright height is 84 px. Use (90,163) as ground pivot and (90,90) as layer origin. Right and down are positive. Atlas rows start at zero. Frames start at one. Each tick lasts 50 ms. Draw in listed order. Loop idle, dash and airborne. Effects are one-shots. Eclipse holds its second stage through impact.

The Blender preview uses horizontal offsets and lift for floating poses. Apply target tracking, launch, gravity, collision and knockback in the engine. Follow the target height for either float entry. Compensate for the leftward stance shift on the wide attack. Hand coordinates mark the grip or active wrist, including the open muzzle. Contacts are suggested points on the attack path.

Timeline at 20 fps  •  1 IDLE / 17 DASH / 21 ATTACK / 31 SKILL / 51 CHASE / 67 ULT / 109 HURT / 112 AIRBORNE / 118 KNOCKBACK / 122 KNOCKDOWN / 128 KO / 140 REVERT / end 163.

## Iron Horizon • attack

6 frames • 500 ms • 1 hit • Standing → Standing

Sweep right. Other enemies take 20% of the main hit.

Frame | ms | Pose | Hand | Contact | Effect centre | Contact source
---|---|---|---|---|---|---
1 | 50 | Set grip | [108, 91] | — | — | —
2 | 50 | Coil rearward | [94, 115] | — | — | —
3 | 100 | Raise behind | [124, 101] | — | — | —
4 | 50 | Drive hips | [119, 97] | — | sweep [117, 128] | —
5 | 150 | Sweep across | [86, 129] | [171, 129] | sparks [171, 129] | blade
6 | 100 | Crash down | [75, 133] | — | — | —

## Break the Sky • skill

10 frames • 1000 ms • 1 hit • Standing → High Float

Reduce incoming damage by 20% for one turn from guard on frame 2. Launch on frame 9.

Frame | ms | Pose | Hand | Contact | Effect centre | Contact source
---|---|---|---|---|---|---
1 | 100 | Square up | [105, 91] | — | — | —
2 | 100 | Guard behind flat | [93, 101] | — | ward [112, 124] | —
3 | 50 | Brace low | [100, 111] | — | — | —
4 | 100 | Lower blade behind | [83, 129] | — | — | —
5 | 50 | Drag left | [89, 129] | — | — | —
6 | 100 | Load knees | [91, 145] | — | — | —
7 | 100 | Lever up | [93, 110] | — | — | —
8 | 100 | Cut forward | [104, 125] | — | — | —
9 | 200 | Launch upward | [110, 93] | [138, 56] | ascent [128, 101] | rising edge
10 | 100 | Shoulder steel | [107, 91] | — | — | —

## Last Argument • chase

8 frames • 800 ms • 1 hit • High Float or Low Float → Knockback

Release from the muzzle on frame 5. Preview flight takes 50 ms. Resolve on collision and push right without cleave. Hold smoke into frame 7.

Frame | ms | Pose | Hand | Contact | Effect centre | Contact source
---|---|---|---|---|---|---
1 | 50 | Advance with sword strapped | [110, 128] | — | — | —
2 | 100 | Kneel and aim fist | [128, 114] | — | — | —
3 | 100 | Lower wrist | [125, 131] | — | — | —
4 | 100 | Hinge open | [124, 122] | — | — | —
5 | 50 | Pull cord and fire | [125, 118] | — | breach [140, 118] | —
6 | 200 | Absorb recoil | [124, 104] | [174, 118] | shrapnel [174, 118] | cannon shot
7 | 100 | Vent smoke | [125, 118] | — | — | —
8 | 100 | Close fist | [125, 111] | — | — | —

## Sun Eater • ult

14 frames • 2100 ms • 1 hit • Standing → Knockdown

Full primary damage plus 50% to others. Switch to wolf at frame 4 for three turns. Begin cooldown only after Revert completes. The awakened clip preserves timing for compatibility. Disable recasting during transformation.

Frame | ms | Pose | Hand | Contact | Effect centre | Contact source
---|---|---|---|---|---|---
1 | 150 | Bow into shadow | [112, 90] | — | cutin [87, 75] | —
2 | 150 | Rise under eclipse | [110, 89] | — | eclipse [89, 87] | —
3 | 150 | Fold into maw | [108, 105] | — | maw [82, 107] | —
4 | 250 | Reveal armor | [107, 94] | — | — | —
5 | 100 | Hunch | [107, 110] | — | — | —
6 | 100 | Sink | [104, 115] | — | — | —
7 | 100 | Grip low | [101, 147] | — | — | —
8 | 100 | Wrench up | [108, 94] | — | — | —
9 | 100 | Draw back | [100, 86] | — | — | —
10 | 100 | Lift high | [91, 84] | — | — | —
11 | 150 | Hold above | [97, 79] | — | — | —
12 | 300 | Slam down | [96, 154] | [171, 157] | rupture [163, 110] | ground slam
13 | 200 | Exhale | [96, 152] | — | — | —
14 | 150 | Rise | [97, 138] | — | — | —

# Struggler (passive)

The first time each battle you would take lethal damage, survive with 1 HP. This protection is shared across both forms. Deal 5% more damage for every full 15% of maximum HP missing, up to 30%.

# Sun Eater

After three turns in wolf form, Revert plays. The ultimate cooldown starts when Revert finishes.

## Revert

Play once on wolf turn three ending. Use the 24 composite cells in revert.png in row-major order, left to right, at 50 ms per cell. Each includes smoke and embers where applicable. Return to normal idle and start cooldown at 1200 ms. Standalone GIF includes extra preview holds.
