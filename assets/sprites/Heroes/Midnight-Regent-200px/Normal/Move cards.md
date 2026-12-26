# Midnight Regent · Move cards
The main scene starts at 1 idle, 17 dash, 21 attack, 31 skill, 51 chase, 67 ultimate, 109 hurt, 112 airborne, 118 knockback, 122 knockdown and 128 KO. End at 139.
Body art is 448 square. Ground (224,344), display size 268.8. FX cells are 428 square with center (214,214). Pins below are in art pixels. Convert to motion grid (64 + 0.3 × (x − 224), 116 + 0.3 × (y − 344)). Adjust positions to actual combatants. Idle, dash and airborne loop. All translation, jumps and hit reactions are game driven. Markers are 1-based and FX track cells are 0-based.

## Opening Move
One hit. Release at 5 and resolve at impact 100 ms later in this preview. Attack Down, no launch.
6 frames · 500 ms

Frame | ms | Action | Hand | Cue | FX starting here (grid) | Source
---|---|---|---|---|---|---
1 | 50 | Touch collar | (244, 202) | – | – | –
2 | 50 | Pinch | (263, 192) | – | – | –
3 | 100 | Wind up | (193, 208) | – | – | –
4 | 50 | Step | (267, 251) | – | – | –
5 | 150 | Launch pawn | (318, 207) | hit | pawn [94.9, 75.2], breakpiece [127.3, 78.2] | pawn at (435,218)
6 | 100 | Retract | (266, 204) | – | – | –

## Pin
One hit. Low Float → Knockdown. Anchor the tile beneath the target.
8 frames · 800 ms

Frame | ms | Action | Hand | Cue | FX starting here (grid) | Source
---|---|---|---|---|---|---
1 | 50 | Lean | (253, 247) | – | – | –
2 | 100 | Approach | (264, 268) | – | – | –
3 | 100 | Sweep low | (301, 281) | – | – | –
4 | 100 | Lift | (295, 153) | – | knight [113.8, 61.4] | –
5 | 50 | Summon | (286, 135) | – | tile [113.8, 114.2] | –
6 | 200 | Drive down | (305, 312) | hit | – | knight at (390,281)
7 | 100 | Hold | (310, 322) | – | – | –
8 | 100 | Recover | (254, 257) | – | – | –

## Royal Fork
No damage. Charm the primary and Silence only adjacent enemies. Place locks only on occupied neighbors.
10 frames · 1000 ms

Frame | ms | Action | Hand | Cue | FX starting here (grid) | Source
---|---|---|---|---|---|---
1 | 100 | Incline | (239, 260) | – | – | –
2 | 100 | Two fingers | (254, 190) | – | – | –
3 | 50 | Turn | (244, 185) | – | – | –
4 | 100 | Tap temple | (254, 198) | – | – | –
5 | 50 | Cross chest | (213, 218) | – | – | –
6 | 100 | Offer palm | (277, 221) | – | – | –
7 | 100 | Reach | (286, 199) | – | fork [125.8, 80.0] | –
8 | 100 | Split | (295, 198) | – | – | –
9 | 200 | Command | (303, 210) | support | lock [100.9, 74.9], lock [150.7, 74.9] | eye → primary
10 | 100 | Settle | (248, 255) | – | – | –

## Checkmate
No damage. Use either the current skill cooldown reduction and Charm or the future turn transfer.
14 frames · 2100 ms

Frame | ms | Action | Hand | Cue | FX starting here (grid) | Source
---|---|---|---|---|---|---
1 | 150 | Bow | (249, 255) | – | – | –
2 | 150 | Gather | (226, 222) | – | – | –
3 | 150 | Cover eye | (251, 202) | – | – | –
4 | 250 | Reveal | (250, 188) | – | – | –
5 | 100 | Lift chin | (249, 257) | – | board [130.3, 107.0] | –
6 | 100 | Spread arms | (285, 231) | – | – | –
7 | 100 | Sweep cape | (155, 206) | – | – | –
8 | 100 | Point | (299, 201) | – | – | –
9 | 100 | Lean | (272, 233) | – | – | –
10 | 100 | Reach | (299, 214) | – | – | –
11 | 150 | Hover | (299, 230) | – | – | –
12 | 300 | Flick king | (315, 267) | support | command [138.1, 84.2] | king → allies
13 | 200 | Pull back | (216, 219) | – | – | –
14 | 150 | Salute | (225, 213) | – | – | –

## Contingency
No hit. On qualifying cleanse only, return one turn of ultimate cooldown.
4 frames · 500 ms

Frame | ms | Action | Hand | Cue | FX starting here (grid) | Source
---|---|---|---|---|---|---
1 | 100 | Notice | (251, 256) | – | – | –
2 | 100 | Tap clasp | (246, 213) | – | – | –
3 | 100 | Look up | (249, 190) | – | clock [88.0, 74.3] | –
4 | 200 | Reclaim | (281, 211) | support | – | clock