# Venom Sage | Combat and import guide

Support fighter. Use one art pixel per output pixel, straight RGBA, nearest sampling and no mipmaps. Each 480 × 480 cell has its support at (240,440). The reference is 200 px tall. The body and effect atlases have 14 and 4 columns respectively. Read rows from zero and individual frames from one. No gutters.

## Playback

At 20 fps each tick lasts 50 ms. Draw the listed layers in order. The centre of each layer is (240 + dx, 240 + dy), with positive y down. Composite on a larger surface before cropping. Targets may lie outside the body cell. Use hands for the active cuff, finger, fist or resting attachment. For a travelling effect, align the visible base with that attachment, using the centres in ticks. The fx list records event starts. The table gives the first centre per effect in each pose. Follow ticks for motion, duplicates and staggered contacts.

The game controls travel, jump arcs, collision, target selection, stacking and healing. Preview offsets are illustrative only. For the demonstration, chase vertical offsets are 0, −37, −76, −96, −101, −48, 0, 0 px. Airborne is raised 64 px. The dash moves 35 px per tick and knockback slides left 12 px per tick. Do not apply these a second time in gameplay. Keep targeted layers fixed in world space when the caster moves.

Loop idle, dash and airborne as needed. Bind repeats only during capture, Ward persists while the shield is active and Flood repeats during the rush. The preview holds selected drawings for emphasis. All other effects play once.

Blender markers · 1 IDLE · 17 DASH · 21 ATTACK · 31 SKILL · 51 CHASE · 67 ULT · 109 HURT · 112 AIRBORNE · 118 KNOCKBACK · 122 KNOCKDOWN · 128 KO · end 139. The camera is orthographic. Enable Film → Transparent for RGBA. Repeated strikes use linked image materials.

## Combat values

Percentages use caster ATK unless another basis is named. Values are editable under moves in manifest.json. Shared rules live under moves.attack.weaken and moves.attack.venom_feast. Weaken cuts outgoing damage by 15% for one turn. Reapplication refreshes duration without stacking. Venom Feast heals the hitting ally for 5% of caster ATK when striking a weakened enemy, at most once per ally per turn. Treat a multi-bite attack as one passive opportunity.

## Threefold Fang · attack

Standing → Standing · 6 frames · 500 ms · 3 bites

30% total damage. Divide by the sum of the three equal bite weights, assigning any integer remainder to the middle bite. On frame 5 the middle jaw hits at 250 ms (553,327). At 300 ms the high and low jaws hit at (507,288) and (507,366). Apply Weaken once on first successful contact. Use bites as the full event list. The hits entry is the primary contact for single-hit readers and must never be counted again. Spawn the fan on 3 and retract after 5. Resolve actual collisions in game.

Frame | ms | Pose | Hand | Contact | Effect centre | Contact source
--- | --- | --- | --- | --- | --- | ---
1 | 50 | Draw elbow back | [214, 322] | — | — | —
2 | 50 | Step into thrust | [276, 305] | — | — | —
3 | 100 | Open cuff and release | [308, 302] | — | fan (342, 303) | —
4 | 50 | Extend the fan | [316, 312] | — | fan (429, 312) | —
5 | 150 | Lead bite then both flanks | [337, 327] | 553,327 · 507,288 · 507,366 | fan (450, 327) · puncture (553, 327) | Middle then high and low
6 | 100 | Pull back into guard | [278, 316] | — | puncture (553, 327) | —

## Ivory Ward · skill

Selected ally → Shielded · 10 frames · 1000 ms · 0 hits, 1 shield

No damage. Send the guide from the cuff on 4–8. On 9 at 700 ms, form one shield at (520,333) on the selected ally. Only one shield may be active. Capacity is 60% of caster ATK for two turns. On early break heal 30% of capacity. On expiry heal 5% of capacity even at zero absorption plus 15% of absorbed damage. Use one resolution path only.

Frame | ms | Pose | Hand | Contact | Effect centre | Contact source
--- | --- | --- | --- | --- | --- | ---
1 | 100 | Lift hand | [260, 301] | — | — | —
2 | 100 | Form two-finger seal | [260, 284] | — | — | —
3 | 50 | Hold seal at lips | [254, 281] | — | — | —
4 | 100 | Turn cuff as head emerges | [262, 321] | — | thread (288, 323) | —
5 | 50 | Release snake | [269, 322] | — | thread (290, 323) | —
6 | 100 | Guide its path | [288, 325] | — | thread (333, 325) | —
7 | 100 | Sweep outwards | [287, 324] | — | thread (354, 314) | —
8 | 100 | Extend index finger | [299, 292] | — | thread (398, 306) | —
9 | 200 | Point and bind ally | [316, 290] | 520,333 | ward (520, 333) | Selected ally shield
10 | 100 | Lower arm | [269, 365] | — | ward (520, 333) | —

## Undertow · chase

Low Float → Knockdown · 8 frames · 800 ms · 1 hit

Requires Low Float. Leap and bind during 3–5. On 6 at 400 ms slam down for 30% damage and apply Weaken. The strike centre (370,453) is relative to the airborne caster. It appears at (502,405) in the demonstration. Ground collision causes Knockdown.

Frame | ms | Pose | Hand | Contact | Effect centre | Contact source
--- | --- | --- | --- | --- | --- | ---
1 | 50 | Crouch low | [241, 410] | — | — | —
2 | 100 | Leap towards target | [208, 365] | — | — | —
3 | 100 | Whip sleeve forward | [315, 329] | — | bind (400, 340) | —
4 | 100 | Coil floating target | [322, 356] | — | bind (367, 360) | —
5 | 50 | Yank the coil back | [211, 354] | — | bind (375, 365) | —
6 | 200 | Slam down | [295, 393] | [370, 453] | crush (370, 453) | downward coil slam
7 | 100 | Land low | [233, 421] | — | — | —
8 | 100 | Rise into guard | [234, 336] | — | — | —

## Pale Deluge · ult

All enemies → Weakened · 14 frames · 2100 ms · 1 hit per enemy

Launch a wave on 8–12. Begin drawing energy on 11. Resolve one hit per enemy at 1450 ms on 12 for 25% damage and apply Weaken once per target. On 13 at 1750 ms, restore 55% of caster ATK to each ally, independent of damage dealt.

Frame | ms | Pose | Hand | Contact | Effect centre | Contact source
--- | --- | --- | --- | --- | --- | ---
1 | 150 | Dip chin | [268, 354] | — | — | —
2 | 150 | Bow head | [261, 358] | — | — | —
3 | 150 | Veil face | [255, 347] | — | — | —
4 | 250 | Cross sleeves | [245, 358] | — | — | —
5 | 100 | Unfold arms | [251, 324] | — | — | —
6 | 100 | Raise elbows | [299, 331] | — | — | —
7 | 100 | Spread sleeves | [311, 323] | — | — | —
8 | 100 | Turn and pour | [315, 342] | — | flood (418, 345) | —
9 | 100 | Sweep forward | [342, 331] | — | flood (463, 345) | —
10 | 100 | Drive both sleeves out | [337, 351] | — | flood (481, 345) | —
11 | 150 | Draw energy inward | [310, 288] | — | flood (503, 345) · drain (648, 312) | —
12 | 300 | Clench fist | [270, 269] | [648, 312] | flood (581, 345) · drain (648, 312) | drain per enemy
13 | 200 | Open arms and heal | [308, 310] | All allies | — | Team recovery
14 | 150 | Settle with a grin | [253, 316] | — | — | —

---

# Venom Sage | Additional layers
Use straight alpha, nearest sampling and one pixel per unit. All paths are relative to the archive root. The add-on reads combat events without modifying the character archive.

## Portraits
Read portraits.png left to right or use portraits/closeup/01.png through 04.png. Show above the caster on ultimate poses 1–4 for 150, 150, 150 and 250 ms. Each 256 × 200 panel is centred 316 px above the feet. Retain the transparent edges.

## Effects
Read fx.png in 480 × 480 cells, four columns, one row per effect. Individual files follow fx/name/01.png through 04.png. Play each row once at 50 ms per image. Anchor at cell centre.

- Row 0, weaken. Show just above each affected enemy when the status applies or refreshes. Trigger once per attack.
- Row 1, heal. Centre on each healed ally for the team heal, shield recovery or passive.
- Row 2, expiry. On natural shield expiry, replace the protective coil with this sinking sequence before recovery. Skip it on early break.
- Row 3, return. On ultimate pose 13, travel left from the enemy formation to the team. Keep the effect behind allies. Time the healing independently of damage.

The Blender demonstration shows one representative target position and the team heal on the caster. The expiry effect is stored offstage for the conditional two-turn event.
