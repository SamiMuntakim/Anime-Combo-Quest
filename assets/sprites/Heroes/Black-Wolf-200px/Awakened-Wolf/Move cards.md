# Black Wolf Awakened

Import straight RGBA with point sampling, no mipmaps. Cells are 428 px square. Upright height is 200 px. Use (214,389) as ground pivot and (214,214) as layer origin. Right and down are positive. Atlas rows start at zero. Frames start at one. Each tick lasts 50 ms. Draw in listed order. Loop idle, dash and airborne. Effects are one-shots. Eclipse holds its second stage through impact.

The Blender preview uses horizontal offsets and lift for floating poses. Apply target tracking, launch, gravity, collision and knockback in the engine. Follow the target height for either float entry. Compensate for the leftward stance shift on the wide attack. Hand coordinates mark the grip or active wrist, including the open muzzle. Contacts are suggested points on the attack path.

Timeline at 20 fps  •  1 IDLE / 17 DASH / 21 ATTACK / 31 SKILL / 51 CHASE / 67 ULT / 109 HURT / 112 AIRBORNE / 118 KNOCKBACK / 122 KNOCKDOWN / 128 KO / 140 REVERT / end 163.

## Iron Horizon • attack

6 frames • 500 ms • 1 hit • Standing → Standing

Sweep right. Other enemies take 20% of the main hit.

Frame | ms | Pose | Hand | Contact | Effect centre | Contact source
---|---|---|---|---|---|---
1 | 50 | Set grip | [257, 217] | — | — | —
2 | 50 | Coil rearward | [224, 274] | — | — | —
3 | 100 | Raise behind | [294, 241] | — | — | —
4 | 50 | Drive hips | [284, 231] | — | sweep [277, 304] | —
5 | 150 | Sweep across | [204, 307] | [407, 307] | sparks [407, 307] | blade
6 | 100 | Crash down | [177, 317] | — | — | —

## Break the Sky • skill

10 frames • 1000 ms • 1 hit • Standing → High Float

Reduce incoming damage by 20% for one turn from guard on frame 2. Launch on frame 9.

Frame | ms | Pose | Hand | Contact | Effect centre | Contact source
---|---|---|---|---|---|---
1 | 100 | Square up | [251, 217] | — | — | —
2 | 100 | Guard behind flat | [221, 241] | — | ward [267, 294] | —
3 | 50 | Brace low | [237, 264] | — | — | —
4 | 100 | Lower blade behind | [197, 307] | — | — | —
5 | 50 | Drag left | [211, 307] | — | — | —
6 | 100 | Load knees | [217, 344] | — | — | —
7 | 100 | Lever up | [221, 261] | — | — | —
8 | 100 | Cut forward | [247, 297] | — | — | —
9 | 200 | Launch upward | [261, 221] | [327, 134] | ascent [304, 241] | rising edge
10 | 100 | Shoulder steel | [254, 217] | — | — | —

## Last Argument • chase

8 frames • 800 ms • 1 hit • High Float or Low Float → Knockback

Release from the muzzle on frame 5. Preview flight takes 50 ms. Resolve on collision and push right without cleave. Hold smoke into frame 7.

Frame | ms | Pose | Hand | Contact | Effect centre | Contact source
---|---|---|---|---|---|---
1 | 50 | Advance with sword strapped | [261, 304] | — | — | —
2 | 100 | Kneel and aim fist | [304, 271] | — | — | —
3 | 100 | Lower wrist | [297, 311] | — | — | —
4 | 100 | Hinge open | [294, 291] | — | — | —
5 | 50 | Pull cord and fire | [297, 281] | — | breach [334, 281] | —
6 | 200 | Absorb recoil | [294, 247] | [414, 281] | shrapnel [414, 281] | cannon shot
7 | 100 | Vent smoke | [297, 281] | — | — | —
8 | 100 | Close fist | [297, 264] | — | — | —

## Sun Eater • ult

14 frames • 2100 ms • 1 hit • Standing → Knockdown

Full primary damage plus 50% to others. Switch to wolf at frame 4 for three turns. Begin cooldown only after Revert completes. The awakened clip preserves timing for compatibility. Disable recasting during transformation.

Frame | ms | Pose | Hand | Contact | Effect centre | Contact source
---|---|---|---|---|---|---
1 | 150 | Bow into shadow | [267, 214] | — | cutin [207, 177] | —
2 | 150 | Rise under eclipse | [261, 211] | — | eclipse [211, 207] | —
3 | 150 | Fold into maw | [257, 251] | — | maw [194, 254] | —
4 | 250 | Reveal armor | [254, 224] | — | — | —
5 | 100 | Hunch | [254, 261] | — | — | —
6 | 100 | Sink | [247, 274] | — | — | —
7 | 100 | Grip low | [241, 351] | — | — | —
8 | 100 | Wrench up | [257, 224] | — | — | —
9 | 100 | Draw back | [237, 204] | — | — | —
10 | 100 | Lift high | [217, 201] | — | — | —
11 | 150 | Hold above | [231, 187] | — | — | —
12 | 300 | Slam down | [227, 367] | [407, 374] | rupture [387, 261] | ground slam
13 | 200 | Exhale | [227, 361] | — | — | —
14 | 150 | Rise | [231, 327] | — | — | —

# Struggler (passive)

The first time each battle you would take lethal damage, survive with 1 HP. This protection is shared across both forms. Deal 5% more damage for every full 15% of maximum HP missing, up to 30%.

# Sun Eater

After three turns in wolf form, Revert plays. The ultimate cooldown starts when Revert finishes.

## Revert

Play once on wolf turn three ending. Use the 24 composite cells in revert.png in row-major order, left to right, at 50 ms per cell. Each includes smoke and embers where applicable. Return to normal idle and start cooldown at 1200 ms. Standalone GIF includes extra preview holds.
