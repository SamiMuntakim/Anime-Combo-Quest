# Black Wolf • Wolf

Import 480 × 480 body and 428 × 428 effect RGBA cells without filtering or mipmaps. Use nearest sampling at integer scale. Pivot (240,432) marks the ground. Effect origins are (214,214) relative to the effect cell. Offset this origin from body centre (240,240). Positive x runs right and positive y runs down. File and event indices start at 1. Atlas rows start at 0.

Each tick lasts 50 ms. Composite in listed order. The body stays at zero offset. Apply preview_offsets_x once per body frame for demonstration only. The game controls movement, arcs, collision and stun. Idle, dash, airborne and aura loop. Other clips play once. The sword is already composited. Angles run clockwise from right. For back carry, grip denotes the stowed handle.

**Struggler** saves the first lethal hit at 1 HP once per battle across both forms. Add 5% damage per complete 15% of max HP missing, capped at 30%. Black Wolf is a bruiser.

Sun Eater grants wolf form for three turns. Play the five dedicated revert poses for 900 ms, then return to Regular and start cooldown.

### Blender preview at 20 fps
1 IDLE · 17 DASH · 21 ATTACK · 31 SKILL · 51 CHASE · 67 ULT · 109 HURT · 112 AIRBORNE · 118 KNOCKBACK · 122 KNOCKDOWN · 128 KO · 140 REVERT · End 157

## Last Measure
attack · 6 frames · 500 ms · 1 hit · Standing → Knockdown
Swing through the target to the right. Wolf form also deals 20% to other enemies.
Principal effects are sweep and fracture. Each row below lists all effect centres shown during that pose. The tick list supplies exact holds.

| Frame | ms | Pose | Hand | Contact | Effect centre | Contact source |
|---|---|---|---|---|---|---|
| 1 | 50 | Set the rear foot | [212, 363] | — | aura (254,327) | — |
| 2 | 50 | Draw back | [203, 273] | — | aura (233,327) | — |
| 3 | 100 | Coil overhead | [235, 240] | — | aura (240,327) | — |
| 4 | 50 | Stride into the arc | [333, 289] | — | aura (252,327), sweep (370,140) | — |
| 5 | 150 | Cleaving swing | [283, 326] | [468, 329] | aura (209,327), sweep (468,329), fracture (468,329) | blade |
| 6 | 100 | Drive into the floor | [259, 390] | — | aura (240,327), sweep (437,418) | — |

## Iron Skylift
skill · 10 frames · 1000 ms · 1 hit · Standing → High Float
Reduce incoming damage by 20% for one turn. Launch vertically on 9.
Principal effects are guard and ascent. Each row below lists all effect centres shown during that pose. The tick list supplies exact holds.

| Frame | ms | Pose | Hand | Contact | Effect centre | Contact source |
|---|---|---|---|---|---|---|
| 1 | 100 | Plant guard | [253, 344] | — | aura (235,327) | — |
| 2 | 100 | Shield with the flat | [259, 306] | — | aura (245,327) | — |
| 3 | 50 | Brace | [258, 359] | — | aura (247,327) | — |
| 4 | 100 | Absorb pressure | [279, 337] | — | aura (226,327), guard (328,201) | — |
| 5 | 50 | Lower edge | [253, 384] | — | aura (245,327) | — |
| 6 | 100 | Pull back low | [203, 363] | — | aura (247,327) | — |
| 7 | 100 | Drive from knees | [234, 371] | — | aura (247,327) | — |
| 8 | 100 | Start rising | [280, 325] | — | aura (245,327), ascent (458,294) | — |
| 9 | 200 | Launch upward | [293, 261] | [382, 133] | aura (235,327), ascent (385,129), fracture (382,133) | blade |
| 10 | 100 | Recover guard | [284, 299] | — | aura (252,327) | — |

## Iron Reprisal
chase · 8 frames · 800 ms · 1 hit · High Float or Low Float → Knockback
The far prosthetic fires on 5. Use the muzzle as the hand anchor. Preview collision is 50 ms later on 6. Resolve actual impact on collision and drive right. No cleave.
Principal effects are breach and impact. Each row below lists all effect centres shown during that pose. The tick list supplies exact holds.

| Frame | ms | Pose | Hand | Contact | Effect centre | Contact source |
|---|---|---|---|---|---|---|
| 1 | 50 | Lower stance | [295, 346] | — | aura (235,327) | — |
| 2 | 100 | Drop to knee | [299, 330] | — | aura (240,327) | — |
| 3 | 100 | Hinge metal fist down | [325, 335] | — | aura (238,327) | — |
| 4 | 100 | Bite cord | [333, 337] | — | aura (240,327) | — |
| 5 | 50 | Fire right | [335, 328] | — | aura (221,327), breach (371,328) | — |
| 6 | 200 | Kick back as shot hits | [301, 275] | [456, 328] | aura (228,327), breach (400,328), impact (456,328) | projectile |
| 7 | 100 | Vent smoke | [323, 368] | — | aura (235,327), breach (349,354) | — |
| 8 | 100 | Latch fist and rise | [306, 349] | — | aura (238,327) | — |

## Sun Eater
ult · 14 frames · 2100 ms · 1 hit · Standing → Knockdown
Slam downward on 12. Deal the full hit to one target and 50% to the others. The aura loops behind the transformed body.
Principal effects are smoke and rupture. Each row below lists all effect centres shown during that pose. The tick list supplies exact holds.

| Frame | ms | Pose | Hand | Contact | Effect centre | Contact source |
|---|---|---|---|---|---|---|
| 1 | 150 | Stow sword | [286, 274] | — | — | — |
| 2 | 150 | Rise empty-handed | [192, 247] | — | eclipse (245,308) | — |
| 3 | 150 | Face appears | [192, 236] | — | eclipse (245,308), cutin (245,123) | — |
| 4 | 250 | Grin and close visor | [192, 226] | — | eclipse (245,308), cutin (245,123) | — |
| 5 | 100 | Smoke bursts | [206, 239] | — | eclipse (245,308), smoke (245,322) | — |
| 6 | 100 | Land armored | [229, 262] | — | eclipse (245,308), aura (245,327), smoke (245,322) | — |
| 7 | 100 | Draw blade | [203, 273] | — | eclipse (242,308), aura (242,327), smoke (242,322) | — |
| 8 | 100 | Raise hands | [283, 287] | — | aura (235,327), smoke (235,322) | — |
| 9 | 100 | Extend | [275, 250] | — | aura (242,327) | — |
| 10 | 100 | Arch overhead | [234, 236] | — | aura (245,327) | — |
| 11 | 150 | Suspend | [197, 249] | — | aura (242,327) | — |
| 12 | 300 | Slam down | [289, 415] | [474, 415] | aura (250,327), sweep (463,415), rupture (474,415) | blade |
| 13 | 200 | Pant low | [289, 415] | — | aura (247,327), rupture (474,415) | — |
| 14 | 150 | Recover | [274, 375] | — | aura (238,327) | — |
