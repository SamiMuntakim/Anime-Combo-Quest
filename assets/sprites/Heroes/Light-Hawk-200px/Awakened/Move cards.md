# Light Hawk • Helmet form

Idle height is 200 pixels in both forms. Use straight RGBA with nearest sampling at 1 unit per pixel. Each cell is 480 × 480. Place (240,430) on the actor's world anchor, with +x right and +y down. FX centres are (240,240). Atlas rows start at 0 and animation frames at 1. At 20 fps each tick lists layers from back to front as role, key, frame, dx, dy, scale. Scale about cell centre. Horizontal offsets are preview distances per pose, never movement baked into the artwork. Drive movement, hit tests, knockback, launches and landings in the engine. Interpolate flight between pose offsets. Use separate effect space outside the body cell.

The main Blender scene runs frames 1–167 inclusive. 1 IDLE | 17 DASH | 21 ATTACK | 31 SKILL | 51 CHASE | 67 TRANSFORM | 95 ULT | 137 HURT | 140 AIRBORNE | 146 KNOCKBACK | 150 KNOCKDOWN | 156 KO. The companion scene uses the same opening through Chase, then 67 REVERT and 91 IDLE. Loop idle, dash, airborne, aura. Advance FX every 50 ms unless the tick track holds a frame. Hold KO on its last pose.

## Combat rules

Chosen Prey tracks one enemy. Apply the current stack bonus before incrementing on each direct hit. Switch to a different living target with zero stacks, unless the previous target died. In that case keep the count until the next hit and fly the gold feather to that target. Only main-target hits affect stacks. Cap at five. In the expansion use prey 1 for stacks 1–2, 2 for 3–4 and 3 for 5, with brightness increasing per stack. Use frame 4 for transfer. Position just above the target head.

Feather Guard applies on pose 6. On a successful evade cancel all incoming damage, burst on 7, hide the actor briefly and reappear on 9. Skip the burst if no dodge occurs. The preview demonstrates success. Wing Dash follows Knockback, closes distance, pins the opponent, then withdraws the saber on 6 and drives the target into Knockdown. Anchor the pillar at the target. Silver Needle resolves two direct contacts. Thousand Feathers hits the primary target four times. Its last feather arc deals 20% of primary damage to each other enemy and never changes the mark. Treat the lance as instant reach. The burst follows its tip by two ticks.

The expansion supplies transformation before the ultimate and a three-turn helmet state after it. Keep the aura behind the helmet, including during the base ultimate. Revert after turn three. The preview speed stays on the same animation ticks. The suggested speed multiplier affects turn order only.

Tuning defaults (speed multiplier is a suggested starting value)

```json
{
  "stack_bonus": 0.08,
  "max_stacks": 5,
  "guard_dodge": 0.3,
  "guard_turns": 2,
  "helm_dodge": 0.2,
  "helm_turns": 3,
  "helm_speed_multiplier": 1.15,
  "cleave": 0.2
}
```

## Overlay import

Load in a separate namespace. Use base effects for Wing Dash, Silver Needle and Feather Guard and the base helmeted ultimate. The expansion overrides the ten other body clips. The rising swarm uses revertfx to distinguish it from the body key revert. The centre of the floating portrait follows the rising character. Play transform for 28 ticks and revert for 24. The hawk obscures the body on transform 6. The preview rises smoothly using interpolated offsets and a toe-first ease into the last pose. For the ultimate add aura behind each tick at (240,228), advancing every two ticks.

## Silver Needle

6 poses · 500 ms · 2 hits · Single target → Damage. Right hand throughout. Effect centres below mark starts. Follow ticks for duration and scale.

Frame | ms | Pose | Hand | Contact | Effect centre | Contact source
---|---|---|---|---|---|---
1 | 50 | Shift weight back | [211, 345] | — | — | —
2 | 50 | Raise point | [264, 295] | — | — | —
3 | 100 | High thrust | [297, 295] | [381, 277] | needle (388,276), cross (383,273) | saber
4 | 50 | Recoil at chest | [226, 276] | — | — | —
5 | 150 | Long low thrust | [316, 333] | [404, 344] | needle (426,342), cross (411,342) | saber
6 | 100 | Return to guard | [214, 340] | — | — | —

## Feather Guard

10 poses · 1000 ms · 0 hits · Self → Dodge up. Right hand throughout. Effect centres below mark starts. Follow ticks for duration and scale.

Frame | ms | Pose | Hand | Contact | Effect centre | Contact source
---|---|---|---|---|---|---
1 | 100 | Carry low | [216, 342] | — | — | —
2 | 100 | Raise point | [264, 295] | — | ring (240,376) | —
3 | 50 | Salute at face | [254, 285] | — | — | —
4 | 100 | Step into long guard | [269, 321] | — | — | —
5 | 50 | Open free palm | [204, 342] | — | — | —
6 | 100 | Set vertical guard | [254, 302] | — | — | buff
7 | 100 | Slip back | [173, 323] | — | burst (240,330) | —
8 | 100 | Sweep cape | [173, 295] | — | — | —
9 | 200 | Reappear blade high | [200, 245] | — | — | —
10 | 100 | Lower saber | [216, 347] | — | — | —

## Wing Dash

8 poses · 800 ms · 2 hits · Knockback → Knockdown. Right hand throughout. Effect centres below mark starts. Follow ticks for duration and scale.

Frame | ms | Pose | Hand | Contact | Effect centre | Contact source
---|---|---|---|---|---|---
1 | 50 | Draw point to hip | [235, 342] | — | — | —
2 | 100 | Long gliding step | [228, 342] | — | wing (145,235) | —
3 | 100 | Extend straight thrust | [288, 292] | [367, 290] | — | saber
4 | 100 | Hold full fencing lunge | [311, 319] | — | — | —
5 | 50 | Twist wrist to withdraw | [259, 314] | — | — | —
6 | 200 | Rip blade back high | [200, 242] | [402, 404] | pillar (402,326) | downward pull
7 | 100 | Sweep blade down | [276, 323] | — | — | —
8 | 100 | Settle en garde | [261, 333] | — | — | —

## Awakening exits

While awakened, keep the aura through hurt, airborne, knockback and knockdown. On death interrupt the turn timer and play the awakened KO once. Stop the independent aura loop on entry and let the ticks handle the burst. Hold the final body without effects. Normal KO stays unchanged.

If alive after turn three, play revert once using revert_tick_offsets_y at 50 ms per value. Apply each value to the whole stack. The wings and halo shed feathers as the helmet comes off between poses four and five. Resume the base idle on landing. Both exits reuse burst from the base pack and hawk from this expansion. Draw every instance even when a texture repeats in the same tick.
