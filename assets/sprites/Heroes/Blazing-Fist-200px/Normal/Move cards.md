# Blazing Fist

## Import and playback

Use straight RGBA, nearest filtering, no mipmaps and one texel per screen pixel. The 480 × 480 cells have a ground pivot at (240,440). Effects use (240,240). Body and effect atlas rows start at zero. Files, pose numbers and hit keys start at one. Ignore the unused transparent cells at the end of each row.

Advance one tick every 50 ms. Read layers from back to front. Each tuple gives role, clip, frame, horizontal offset, vertical offset and scale. Add the offsets to (240,240). Positive Y points down. Scale around the center. Keep the body in place. Loop idle, dash, airborne and the travelling powers listed in loops. Other effects play once over four ticks.

Apply mirror_body_frames to the body only, reflecting X around the vertical center of the cell. The coordinates of hands in the table refer to the original art. Use 479 − X for a mirrored pixel. Contact and projectile positions already face the playback direction. For rotation_deg, look up the zero-based tick and apply the listed zero-based layer index and clockwise degrees. The preview offsets are in pixels, relative to a screen origin. The game supplies its own travel, jump arc, collision delays, launch and knockback. An effect may travel outside its source cell.

The fx list gives spawn centers and impact centers by release pose. Use ticks for exact sample playback. The events list preserves repeated hits and targets on the same pose. Each offset_ms starts at the beginning of that pose. Each delay_ms runs from release to contact. Coordinates are relative to the release cell. The first contact for each pose is also in hits. Do not count both lists as damage. Use collision or a target event to trigger damage and impact art in the game.

## Starter balance

All damage percentages use the fighter's damage stat. Adjust tuning on each move and the shared rules under moves.attack.rules. Fire Body has a 20% chance to let a hit pass through without damage. Burn deals 12% per turn. The first application lasts two turns. Each successful application to an already burning target extends it one turn. Keep the effect single-stacked.

## Timeline at 20 fps

1 IDLE · 17 DASH · 21 ATTACK · 31 SKILL · 51 CHASE · 67 ULT · 109 HURT · 112 AIRBORNE · 118 KNOCKBACK · 122 KNOCKDOWN · 128 KO. End at 139.

## Cinder Tap · attack

6 frames · 500 ms · Standing → Standing

Three hits on one target. Each round deals 35%. The first shot and two-shot burst produce a small contact glint. No explosion or Burn.

Principal effects are cinder and glint. Preview X [20, 20, 20, 20, 20, 20] and Y [-5, -5, -5, -5, -5, -5].

Frame | ms | Pose | Hand | Contact | Effect centre | Contact source
---|---|---|---|---|---|---
1 | 50 | Lift the flaming fist | [261, 298] | — | — | —
2 | 50 | Cock two fingers | [287, 282] | — | — | —
3 | 100 | Fire the opening round | [320, 300] | [521, 300] at +200 ms | cinder [336, 300]<br>glint [521, 300] | cinder
4 | 50 | Kick the wrist upward | [272, 261] | — | — | —
5 | 150 | Drive forward and fire twice | [340, 317] | [521, 317] at +200 ms<br>[521, 317] at +250 ms | cinder [356, 317]<br>glint [521, 317]<br>cinder [356, 317]<br>glint [521, 317] | cinder
6 | 100 | Blow the flame off the fingertips | [254, 278] | — | — | —

## Fireflies · skill

10 frames · 1000 ms · Standing → Burn

One 95% hit per enemy. Sweep the looping motes from the palm on frames 1–3 and drift them around each target through frame 8. The snap on frame 9 triggers one ignition per target and always applies Burn. The preview shows three target positions.

Principal effects are firefly and ignition. Preview X [20, 20, 20, 20, 20, 20, 20, 20, 20, 20] and Y [-5, -5, -5, -5, -5, -5, -5, -5, -5, -5].

Frame | ms | Pose | Hand | Contact | Effect centre | Contact source
---|---|---|---|---|---|---
1 | 100 | Cup the first embers | [281, 335] | — | firefly [521, 317]<br>firefly [521, 317]<br>firefly [281, 330]<br>firefly [281, 330]<br>firefly [521, 317]<br>firefly [281, 330]<br>firefly [281, 330]<br>firefly [281, 330] | —
2 | 100 | Sweep the palm | [293, 325] | — | firefly [338, 337]<br>firefly [404, 328]<br>firefly [368, 320]<br>firefly [329, 316]<br>firefly [355, 313]<br>firefly [335, 311]<br>firefly [315, 312] | —
3 | 50 | Cast the swarm | [310, 300] | — | firefly [314, 290]<br>firefly [314, 290]<br>firefly [314, 290] | —
4 | 100 | Reach for the brim | [271, 267] | — | — | —
5 | 50 | Shade the eyes | [271, 280] | — | — | —
6 | 100 | Keep the hat low | [267, 285] | — | — | —
7 | 100 | Lift the snapping hand | [265, 309] | — | — | —
8 | 100 | Pinch thumb and finger | [269, 282] | — | — | —
9 | 200 | Snap and detonate | [278, 253] | [440, 334] at +0 ms<br>[555, 334] at +0 ms<br>[670, 334] at +0 ms | ignition [440, 334]<br>ignition [555, 334]<br>ignition [670, 334] | firefly
10 | 100 | Lower the fist | [274, 358] | — | — | —

## Downpour · chase

8 frames · 800 ms · Knockdown → Low Float

Three hits. Meet a grounded opponent. Fire two 30% rounds on frame 4 and a 60% finisher on frame 6. Each impact rolls 25% Burn. The last upward burst pops the target into Low Float. The preview lifts the fighter independently of the body cells.

Principal effects are downpour and upburst. Preview X [20, 20, 20, 20, 20, 20, 20, 20] and Y [-5, -60, -113, -120, -125, -112, -59, -5].

Frame | ms | Pose | Hand | Contact | Effect centre | Contact source
---|---|---|---|---|---|---
1 | 50 | Crouch over one hand | [253, 429] | — | — | —
2 | 100 | Spring up | [301, 298] | — | — | —
3 | 100 | Tuck knees and sight down | [314, 376] | — | — | —
4 | 100 | Fire from both hands | [318, 377] / [293, 383] | [433, 518] at +150 ms<br>[464, 518] at +200 ms | downpour [305, 394]<br>upburst [433, 518]<br>downpour [330, 388]<br>upburst [464, 518] | downpour
5 | 50 | Recoil in midair | [282, 345] | — | — | —
6 | 200 | Press down into the final shot | [322, 380] / [295, 384] | [446, 510] at +150 ms | downpour [333, 392]<br>upburst [446, 510] | downpour
7 | 100 | Spread arms and fall | [305, 320] | — | — | —
8 | 100 | Land on one knee | [231, 432] | — | — | —

## Afterburn · ult

14 frames · 2100 ms · Standing → Standing

Six hit windows per enemy. Pass through the group for 60%, reform behind them, then fire four 30% rounds and an 80% finisher. The two simultaneous final shots share one damage window per enemy. Roll 30% Burn separately for the pass and each successful barrage hit. Mirror frames 9–13 only. Return to normal facing on frame 14. Small barrage impacts reuse ignition. The larger supernova plays only at the finish.

Principal effects are flare and supernova. Preview X [20, 20, 20, 20, 50, 115, 198, 295, 414, 414, 414, 414, 414, 20] and Y [-5, -5, -5, -5, -33, -69, -75, -75, -5, -5, -5, -5, -5, -5].

Frame | ms | Pose | Hand | Contact | Effect centre | Contact source
---|---|---|---|---|---|---
1 | 150 | Grin under the hat | [265, 353] | — | — | —
2 | 150 | Lean forward | [281, 357] | — | — | —
3 | 150 | Ignite both fists | [292, 345] | — | — | —
4 | 250 | Coil with a burning torso | [278, 429] | — | — | —
5 | 100 | Break into a sprint | [335, 342] | — | — | —
6 | 100 | Lose the lower body to fire | [339, 383] | — | — | —
7 | 100 | Become a rushing flame | [319, 397] | — | — | —
8 | 100 | Pass through the enemy line | [346, 402] | [240, 440] at +0 ms | — | pass
9 | 100 | Reform behind the line | [290, 353] | — | — | —
10 | 100 | Raise both hands | [275, 277] | — | — | —
11 | 150 | Fire the first volley | [302, 289] / [303, 310] | [16, 299] at +100 ms | flare [161, 290]<br>ignition [16, 299] | flare
12 | 300 | Hold the three-shot barrage | [309, 294] / [303, 316] | [-106, 304] at +100 ms<br>[11, 326] at +200 ms<br>[96, 304] at +300 ms | flare [154, 295]<br>ignition [-106, 304]<br>flare [161, 317]<br>ignition [11, 326]<br>flare [154, 296]<br>ignition [96, 304] | flare
13 | 200 | Fire the paired finisher | [335, 310] / [331, 333] | [-89, 320] at +100 ms<br>[26, 344] at +100 ms | flare [128, 311]<br>supernova [-89, 320]<br>flare [132, 335]<br>supernova [26, 344] | flare
14 | 150 | Return and tip the brim | [272, 266] | — | — | —

