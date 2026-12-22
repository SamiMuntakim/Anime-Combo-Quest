# Jade Empress

A healer who protects the team between bursts of enemy damage. Save Camellia Grace for a cleanse after Midnight Pyre, or use Sovereign Vow before a teammate’s burst turn. Silk Reversal can follow the Knockback from Storm Lance or Crimson Reversal.

## Combat rules

These are proposed balance values for the host game. All healing and shields use Jade Empress’s maximum HP. Team effects include the caster and living allies. Healing stops at the recipient’s maximum HP. No move revives a defeated ally.

**Charm** makes the target skip its next action, then expires. Respect control immunity. Charm cannot stack or extend an existing Charm. Show the crowned heart only on a successful application. The preview illustrates successful rolls. Use the effect at each affected target’s position.

**Passive • Royal Favor** triggers once per round when Jade Empress successfully Charms an enemy. Restore 6% of her maximum HP to the living teammate with the lowest current HP percentage. Resolve ties by party order. Multiple Charms in one cast grant one heal. Reuse renew for this conditional heal.

## Import and playback

Use 128 × 128 binary RGBA sprites at one Blender unit per pixel with nearest sampling. The standing height is 60 px. Slice tightly from left to right in zero-based atlas rows. File, pose and hit numbers begin at 1. Origin is top left with positive Y down. Plant the body pivot (64,116) at ground level. Hand is the active casting hand or kick attachment.

Read ticks at 20 Hz in back-to-front order. Each [role, key, frame, dx, dy, scale] places a cell centre at (64+dx,64+dy) and scales about that centre. Allow overscan. Loop idle, dash and airborne. Loop heart during longer flights. Other effects play once, following the holds in ticks. Support events are listed below and leave the damage hit map empty. Effect centres include continuing effects. The game supplies party positions, status rolls, travel, collision and combat physics.

The demo camera spans 280 × 156 centred on (64,84). Apply preview_offsets_x per body pose to the entire composite. Airborne also uses Y offsets −24 and −12. Extra rings, hearts and shields mark example combatant positions. Resolve one team event regardless of the number of preview copies.

## Timeline at 20 fps

1 IDLE · 17 DASH · 21 ATTACK · 31 SKILL · 51 CHASE · 67 ULT · 109 HURT · 112 AIRBORNE · 118 KNOCKBACK · 122 KNOCKDOWN · 128 KO · last frame 139

## Heartstring · attack

6 frames · 500 ms · 1 hit · Standing → Standing

No cooldown. Deal 65% ATK to one enemy with a 40% chance to Charm. Release heart from the open palm on pose 3. The sample projectile flies right for 200 ms before striking on pose 5. Use collision for actual timing. Play charm for four ticks on success. The hit is indexed by release pose.

Frame | ms | Pose | Hand | Contact | Effect centre | Contact source
---:|---:|---|---|---|---|---
1 | 50 | Lift hand | [69, 71] | — | — | —
2 | 50 | Kiss fingertips | [68, 69] | — | — | —
3 | 100 | Open palm | [71, 69] | [151, 69] | heart (71,69), heart (91,69) | heart projectile
4 | 50 | Extend wrist | [80, 71] | — | heart (114,69) | —
5 | 150 | Send kiss | [92, 70] | — | heart (142,69), charm (151,69) | —
6 | 100 | Lower hand | [76, 65] | — | charm (151,69) | —

## Camellia Grace · skill

10 frames · 1000 ms · 0 hits · Allies → Cleansed and healed

Three-turn cooldown. No damage. Camellia opens over the palms from pose 3 through 8. On pose 9 remove one dispellable debuff from each living teammate, prioritizing control, then damage over time, then other debuffs. Immediately heal each for 18% of the caster’s maximum HP. Renew plays at each recipient’s feet for 300 ms, with stages held for 50, 100, 100 and 50 ms.

Frame | ms | Pose | Hand | Contact | Effect centre | Contact source
---:|---:|---|---|---|---|---
1 | 100 | Join hands | [66, 74] | — | — | —
2 | 100 | Bow head | [66, 76] | — | — | —
3 | 50 | Cup palms | [68, 83] | — | camellia (73,76) | —
4 | 100 | Gather petals | [69, 74] | — | camellia (79,68) | —
5 | 50 | Lift offering | [79, 74] | — | camellia (85,65) | —
6 | 100 | Open hands | [74, 84] | — | camellia (89,56) | —
7 | 100 | Sweep apart | [78, 84] | — | camellia (79,45) | —
8 | 100 | Lift arms | [81, 72] | — | camellia (64,39) | —
9 | 200 | Restore team | [80, 61] | — | renew (0,116), renew (64,116), renew (128,116) | Team cleanse and heal
10 | 100 | Return to rest | [65, 75] | — | renew (0,116), renew (64,116), renew (128,116) | —

## Silk Reversal · chase

8 frames · 800 ms · 1 hit · Knockback → Low Float

Once per round against a target in Knockback. Start silk on pose 5. Strike diagonally upward on pose 6 for 40% ATK and cause Low Float. Burst bloom at the raised heel. On pose 7 heal the living teammate with the lowest HP percentage for 5% of the caster’s maximum HP, even if the launch is resisted. Renew marks the sample ally at (4,116).

Frame | ms | Pose | Hand | Contact | Effect centre | Contact source
---:|---:|---|---|---|---|---
1 | 50 | Pursue | [85, 84] | — | — | —
2 | 100 | Step through | [74, 75] | — | — | —
3 | 100 | Pivot | [79, 74] | — | — | —
4 | 100 | Draw knee up | [75, 83] | — | — | —
5 | 50 | Lean away | [90, 89] | — | silk (86,91) | —
6 | 200 | Lift target with heel | [101, 58] | [103, 56] | silk (91,78), bloom (103,56), silk (94,73), silk (98,69) | rising heel
7 | 100 | Retract | [78, 83] | — | renew (4,116) | Lowest HP ally heal
8 | 100 | Settle | [81, 82] | — | renew (4,116) | —

## Sovereign Vow · ult

14 frames · 2100 ms · 0 hits · Allies and enemies → Shield and Attack Up / Charm

Five-turn cooldown, first available on turn 2. No damage. Gaze fills the camera on poses 4–6 for 100, 100, 150 and 100 ms per panel. Pose 7 gathers a heart between the hands. On pose 8 roll a 60% Charm chance independently for each enemy. Hold each target effect stage for 100 ms. On pose 12 give the team a shield worth 20% of the caster’s maximum HP and +25% Attack for two turns, regardless of Charm results. Refresh without stacking. Hold aegis stages for 100, 150, 150 and 100 ms.

Frame | ms | Pose | Hand | Contact | Effect centre | Contact source
---:|---:|---|---|---|---|---
1 | 150 | Touch heart | [64, 72] | — | — | —
2 | 150 | Raise chin | [68, 70] | — | — | —
3 | 150 | Focus gaze | [57, 66] | — | — | —
4 | 250 | Reveal royal gaze | [77, 62] | — | gaze (94,84) | —
5 | 100 | Close eyes | [61, 74] | — | gaze (94,84) | —
6 | 100 | Extend palm | [79, 69] | — | gaze (94,84) | —
7 | 100 | Trace heart | [66, 73] | — | charm (66,73) | —
8 | 100 | Open arms | [85, 71] | — | charm (180,63), charm (137,63) | Enemy Charm rolls
9 | 100 | Reach upward | [58, 54] | — | charm (180,63), charm (137,63) | —
10 | 100 | Gather blessing | [63, 54] | — | charm (180,63), charm (137,63) | —
11 | 150 | Cross wrists | [65, 69] | — | charm (180,63), charm (137,63) | —
12 | 300 | Proclaim vow | [85, 69] | — | aegis (64,85), aegis (2,85), aegis (126,85) | Team shield and Attack Up
13 | 200 | Lower arms | [78, 84] | — | aegis (64,85), aegis (2,85), aegis (126,85) | —
14 | 150 | Resume command | [63, 74] | — | — | —
