# Midnight Tempest

## Import and playback

Use 128 × 128 RGBA cells at one Blender unit per pixel, nearest filtering, no mipmaps. Standing height is 60 px. Cut left to right in zero-based rows. Individual filenames and pose numbers begin at 1. Place (64,116) on the ground. Coordinates start at the top left and increase right and down. Hand tracks the casting hand, fist or relevant anchor, including the active boot, knee or eye.

Play ticks at 20 Hz in back-to-front order. For each [role, clip, frame, dx, dy, scale] place the cell centre at (64+dx,64+dy) and scale around that point. Allow overscan for cinematic layers. Loop idle, dash and airborne. Volt and current loop every 200 ms while attached. Play arc, spark, ignition and pierce from their own start ticks for four stages each. Allow overlapping effects. The table lists all active centres in each pose. Ticks specify order, scale and holds.

Preview camera spans 280 × 156 centred at (64,84). Apply preview_offsets_x by body pose to all layers. Add Y −8 for chase pose 6 and −24, −12 for airborne poses 1 and 2. These demo offsets stay outside the PNGs. The host game controls travel, targeting, collision, status checks and launches. Damage percentages are totals per target across the listed hits. The per-hit split is left to combat tuning.

## Timeline at 20 fps

1 IDLE · 17 DASH · 21 ATTACK · 31 SKILL · 51 CHASE · 67 ULT · 109 HURT · 112 AIRBORNE · 118 KNOCKBACK · 122 KNOCKDOWN · 128 KO · last frame 139

## Who’s Next

Deal 20% more damage against Burning enemies. On an elimination, immediately reset Storm Lance’s cooldown and grant 30% Attack Up for two turns. Midnight Pyre can trigger Thunder Rush against its primary target. Burning sets up Storm Lance’s guaranteed Stun against susceptible enemies.

## Arc Slash · attack

6 frames · 500 ms · 3 hits · Standing → Standing

Swordsmanship against one enemy. Deal 110% ATK across three cuts with no cooldown. Rush in and play arc behind the blade and spark at the tip on poses 2, 3 and 5. These effects stay at their world contacts during recovery. No combo transition was specified, so this card shows an unchanged standing target.

Frame | ms | Pose | Hand | Contact | Effect centre | Contact source
---:|---:|---|---|---|---|---
1 | 50 | Draw on the run | [54, 87] | — | — | —
2 | 50 | Slice low | [93, 103] | [110, 115] | arc (99,105), spark (110,115) | low blade
3 | 100 | Reverse upward | [83, 72] | [99, 59] | arc (91,69), arc (88,105), spark (99,115), spark (99,59) | rising blade
4 | 50 | Raise blade | [57, 56] | — | arc (94,69), arc (91,105), spark (102,115), spark (102,59) | —
5 | 150 | Cleave through | [96, 82] | [122, 81] | arc (111,81), arc (108,69), spark (116,59), spark (122,81) | level blade
6 | 100 | Lower blade | [54, 92] | — | arc (111,81), spark (122,81) | —

## Storm Lance · skill

10 frames · 1000 ms · 4 hits · Standing → Knockback

One enemy, 180% ATK, three-turn cooldown. Start current on pose 2, following the charging hand through pose 9. Emit pierce to the right on poses 6–9, then send the enemy into Knockback. Roll once per use for a one-turn Stun at 50%, guaranteed if the enemy is Burning unless immune.

Frame | ms | Pose | Hand | Contact | Effect centre | Contact source
---:|---:|---|---|---|---|---
1 | 100 | Brace wrist | [72, 74] | — | — | —
2 | 100 | Gather current | [66, 94] | — | current (66,94) | —
3 | 50 | Drop low | [62, 113] | — | current (62,113) | —
4 | 100 | Reach back | [45, 83] | — | current (41,83) | —
5 | 50 | Accelerate | [52, 91] | — | current (48,91) | —
6 | 100 | Pierce | [89, 76] | [91, 76] | current (93,76), pierce (98,76) | palm
7 | 100 | Press in | [95, 79] | [97, 79] | current (99,79), pierce (93,76), pierce (106,79) | finger thrust
8 | 100 | Drive deeper | [95, 85] | [97, 85] | current (99,85), pierce (104,79), pierce (107,85) | palm
9 | 200 | Discharge | [109, 86] | [112, 86] | current (113,86), pierce (103,85), pierce (130,86) | lightning thrust
10 | 100 | Recover | [74, 93] | — | — | —

## Thunder Rush · chase

8 frames · 800 ms · 4 hits · Knockdown → Knockback

Once per round when an enemy enters Knockdown. Deal 45% ATK in four hits and apply Burn for two turns. Loop volt at the active limb from pose 2 through 6. Trigger ignition on poses 2, 3, 4 and 6. The flying heel sends the victim into Knockback. The chase Burn rate was not specified, so use the host Burn rule.

Frame | ms | Pose | Hand | Contact | Effect centre | Contact source
---:|---:|---|---|---|---|---
1 | 50 | Drive forward | [54, 90] | — | — | —
2 | 100 | Strike low | [81, 114] | [81, 115] | volt (81,114), ignition (85,115) | ground punch
3 | 100 | Sweep shin | [101, 107] | [104, 107] | volt (101,107), ignition (85,115), ignition (108,107) | sweep
4 | 100 | Lift with knee | [84, 86] | [85, 86] | volt (84,86), ignition (100,107), ignition (90,86) | rising knee
5 | 50 | Load heel | [80, 85] | — | volt (80,85), ignition (88,86) | —
6 | 200 | Kick away | [100, 95] | [102, 95] | volt (100,95), ignition (87,86), ignition (112,95) | flying heel
7 | 100 | Land crouched | [71, 114] | — | — | —
8 | 100 | Rise to guard | [77, 78] | — | — | —

## Midnight Pyre · ult

14 frames · 2100 ms · 6 hits · Any → Knockdown

Available from turn 2 with a five-turn cooldown. The six-spoke iris fills the screen from poses 4–6 for 100, 100, 150 and 100 ms per panel. Resolve one wave per pose from 7–12 for 150% ATK total against every enemy. Play pyre at each target’s feet for 50 ms per stage and 100 ms per stage on the final wave. The central anchor represents the primary target. The three preview columns illustrate field coverage and count as one hit per enemy per wave. Apply Burn for three turns at 30% ATK per turn. Knock down only the primary target.

Frame | ms | Pose | Hand | Contact | Effect centre | Contact source
---:|---:|---|---|---|---|---
1 | 150 | Lift hand | [66, 78] | — | — | —
2 | 150 | Form seal | [66, 74] | — | — | —
3 | 150 | Close eye | [67, 71] | — | — | —
4 | 250 | Reveal iris | [65, 68] | — | iris (134,84) | —
5 | 100 | Focus | [65, 61] | — | iris (134,84) | —
6 | 100 | Fix gaze | [72, 75] | — | iris (134,84) | —
7 | 100 | Ignite | [87, 74] | [169, 116] | pyre (111,116), pyre (169,116), pyre (227,116) | black fire across all targets
8 | 100 | Spread fire | [84, 75] | [169, 116] | pyre (111,116), pyre (169,116), pyre (227,116) | black fire across all targets
9 | 100 | Raise hand | [75, 60] | [169, 116] | pyre (111,116), pyre (169,116), pyre (227,116) | black fire across all targets
10 | 100 | Close fingers | [74, 60] | [169, 116] | pyre (111,116), pyre (169,116), pyre (227,116) | black fire across all targets
11 | 150 | Draw breath | [63, 88] | [169, 116] | pyre (111,116), pyre (169,116), pyre (227,116) | black fire across all targets
12 | 300 | Consume field | [97, 84] | [169, 116] | pyre (111,116), pyre (169,116), pyre (227,116) | black fire across all targets
13 | 200 | Cover eye | [69, 68] | — | pyre (111,116), pyre (169,116), pyre (227,116) | —
14 | 150 | Recover | [60, 86] | — | — | —
