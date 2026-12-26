# Oath Keeper

Slice body.png and fx.png left to right in 480 × 480 cells with nearest sampling. Atlas rows begin at zero and frame numbers begin at one. The ground pivot is (240,440). Effect origins are (240,240). Each tick lasts 50 ms. Read layers from back to front as [role, clip, frame, dx, dy, scale]. Add offsets to the cell center after scaling. Positive y points down. Use ticks for exact effect holds. Coordinates in the tables are in local cell pixels.

The game controls collisions, travel, jumping and knockback. The horizontal offsets in preview_offsets_x stage travel only. For the chase, pin the marks at the target while the fighter passes through. Resolve one delayed downward hit when he clicks the sword shut. Loop idle, dash and airborne until the actor changes state. Mouth and wave repeat during the shout. Other effects play once per event.

## Blender timeline

1 IDLE · 17 DASH · 21 ATTACK · 31 SKILL · 51 CHASE · 67 SUMMON · 108 ULT · 150 HURT · 153 AIRBORNE · 159 KNOCKBACK · 163 KNOCKDOWN · 169 KO

The main scene ends on frame 180. The companion archive supplies the separate summon and partner layers. The base clip set runs independently.

## Integration notes

- Spirit Slash draws on frame 2, cuts up on 3 and down on 5, and clicks shut on 6. Both contacts belong to one basic attack.
- Spirit Echo hits the group on frame 9 and lifts only the selected target. Its cooldown is four turns. Frame 10 lowers the horn for the return to idle.
- A teammate or the Bride can open Thousand Vows. A chase never advances Echo Bell.
- Oathbound resolves one group attack at frame 12. Use the marked enemy for full damage and 20% cleave elsewhere. The return cut belongs to Echo Bell.
- The 50 body poses use the full-resolution source art. The airborne pair does not consistently use the requested head-left pose. Some small gripping hands obscure the individual fingers and rings.

## Spirit Slash

Standing → Standing · 6 frames · 500 ms · 2 hit event(s)

Frame | ms | Pose | Hand | Contact | Effect centre | Contact source
---|---|---|---|---|---|---
1 | 50 | Load knees | (242, 385) | — | — | —
2 | 50 | Draw low | (266, 373) | — | trail (378, 311) | —
3 | 100 | Cut up | (307, 278) | [378, 233] | trail (378, 311) | blade up
4 | 50 | Roll blade | (235, 238) | — | trail (371, 335) | —
5 | 150 | Cut down | (314, 369) | [383, 416] | trail (371, 335) | blade down
6 | 100 | Click shut | (261, 347) | — | click (261, 347) | —

## Spirit Echo

Standing → Low Float · 10 frames · 1000 ms · 1 hit event(s)

Frame | ms | Pose | Hand | Contact | Effect centre | Contact source
---|---|---|---|---|---|---
1 | 100 | Reach | (223, 345) | — | — | —
2 | 100 | Grip horn | (219, 335) | — | — | —
3 | 50 | Draw horn | (219, 347) | — | — | —
4 | 100 | Aim | (278, 304) | — | — | —
5 | 50 | Shout | (283, 295) | — | mouth (371, 285) | —
6 | 100 | Sustain | (288, 292) | — | mouth (376, 283) | —
7 | 100 | Push forward | (309, 304) | — | mouth (397, 295), wave (447, 300), wave (454, 300) | —
8 | 100 | Resonate | (338, 302) | — | mouth (426, 292), wave (461, 300), wave (469, 300) | —
9 | 200 | Lift chosen target | (292, 276) | [476, 290] | mouth (380, 266), wave (476, 290), wave (483, 280), wave (490, 271), wave (497, 261) | sound wave up
10 | 100 | Lower to stow | (223, 364) | — | — | —

## Thousand Vows

High Float → Knockdown · 8 frames · 800 ms · 1 hit event(s)

Frame | ms | Pose | Hand | Contact | Effect centre | Contact source
---|---|---|---|---|---|---
1 | 50 | Spring up | (240, 385) | — | — | —
2 | 100 | Air draw | (280, 345) | — | — | —
3 | 100 | High diagonal cut | (345, 276) | — | lines (354, 295) | —
4 | 100 | Reverse cut | (304, 333) | — | lines (316, 295) | —
5 | 50 | Pass through | (321, 342) | — | lines (250, 295) | —
6 | 200 | Click shut and detonate | (290, 321) | [161, 354] | burst (161, 354) | delayed burst down
7 | 100 | Drop | (259, 378) | — | — | —
8 | 100 | Land | (247, 385) | — | — | —

## Oathbound

Standing → Standing · 14 frames · 2100 ms · 1 hit event(s)

Frame | ms | Pose | Hand | Contact | Effect centre | Contact source
---|---|---|---|---|---|---
1 | 150 | Brace | (226, 361) | — | — | —
2 | 150 | Tighten grip | (226, 359) | — | — | —
3 | 150 | Present hilt | (230, 350) | — | — | —
4 | 250 | Join hands | (245, 352) | — | — | —
5 | 100 | Mark | (245, 354) | — | — | —
6 | 100 | Sink | (242, 366) | — | — | —
7 | 100 | Draw | (240, 350) | — | — | —
8 | 100 | Load hips | (235, 347) | — | — | —
9 | 100 | Step | (273, 347) | — | — | —
10 | 100 | Sweep | (288, 326) | — | cleave (361, 276), cleave (421, 238) | —
11 | 150 | Raise sword | (257, 302) | — | cleave (428, 230), cleave (445, 207), cleave (452, 197) | —
12 | 300 | Shatter | (271, 361) | [390, 333] | cleave (480, 252), shatter (390, 333), cleave (490, 257), cleave (500, 261), cleave (511, 264), cleave (521, 266), cleave (530, 269) | blade and claw cleave
13 | 200 | Return arc | (321, 330) | — | — | —
14 | 150 | Recover | (266, 340) | — | — | —

---

# Oath Keeper and the Veiled Bride

Keep the two archives in separate directories. Each has its own manifest and fx.png. Resolve a clip in this manifest first, then fall back to the base manifest. The atlas tuple is [sheet, zero-based row, frame count]. The companion's bride.png includes the eight summon body frames and seven spirit rows. Use nearest sampling and binary transparency. All cells are 480 × 480 except closeup.png which is a horizontal strip of four 610 × 476 panels. Use numbered frames from 01.

The upright Bride is 262 pixels tall beside the 200-pixel fighter. Allow the arm reach and crouching height to vary. Her idle begins with the approved resized sprite. Empty cells inside emerge, exit and death deliberately hide the body while the tear or wisps animate on separate layers. The left-hand exception applies only to the panels.

## Playback

Read preview_ticks and companion_ticks in order at 20 fps. Every tick is an array of [role, clip, one-based frame, dx, dy, scale] layers from back to front. On the 2000 × 1114 canvas, center each image at (1000 + 2dx, 619 + 2dy). Display panels at native size and all other images at 2× nearest. Offsets already include preview staging. Do not add base movement a second time. The close-up begins at frame 70 and ends on 89. It spans the second and third summon poses. Each panel holds for 250 ms.

Main scene — 1 IDLE · 17 DASH · 21 ATTACK · 31 SKILL · 51 CHASE · 67 SUMMON · 108 ULT · 150 HURT · 153 AIRBORNE · 159 KNOCKBACK · 163 KNOCKDOWN · 169 KO

Partner scene — 1 GUARD · 17 SPIRIT SLASH · 27 SLAM · 41 SPIRIT ECHO · 61 UPPERCUT · 73 THOUSAND VOWS · 89 ECHO BELL · 117 FREE SLASH · 157 OATHBOUND • RETURN CUT · 199 FAREWELL · 237 DEFEAT

The partner scene demonstrates different combat situations. The return-cut ultimate and death sequence are independent examples. In Blender, use the scene selector and camera view. Collections group textured planes by clip. Stepped location keys park inactive planes behind the camera. Render transparency can be enabled with Film > Transparent.

## Optional JavaScript combat helper

Import oathKeeper from oath-keeper.mjs. Call oathKeeper(manifest.rules, threshold) with your game's positive incoming damage threshold. The brief does not assign a charge threshold or base damage. Resolve those in the host. Call damage(amount, lethal) after damage resolution and endTurn() at the end of each owner turn. The casting turn counts toward durations. Read state() for the active multipliers, remaining turns, cooldown, charge and Echo Bell count.

Call act(move, targetId, entryState) with attack, skill, chase or ult. Play the returned events in order. A partner clip on ult is concurrent. Each paid basic, skill or ultimate advances the bell once. Free attacks, chases and partner hits never count. The third paid action grants a same-target basic or a return X on the ultimate. Each basic, including the free one, calls a slam while the Bride is active. Spirit Echo gives the selected target Low Float, then the uppercut gives High Float. Submit chase with High Float to resolve Knockdown. A teammate launch works identically.

The Bride lasts three turns. She uses half the fighter's attack damage. Apply +20% defense and +20% max HP only while active. No attack bonus. The ultimate has no cooldown and charge pauses during the summon. Expiry triggers farewell and the click. Lethal damage triggers KO and the alternate death sequence.

The helper was tested locally. No game project was supplied. Some fingers overlap in small poses, so exact ring-finger visibility cannot be certified throughout.
