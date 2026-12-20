# Sub-Plan: Move & VFX Design (Batching Combat Feel)

> **Status:** Skeleton v0.1 · **Planning Wave:** Wave 1B  
> **Parent:** [02-visuals-and-audio/OVERVIEW.md](./OVERVIEW.md)  
> **Depends On:** [combat-system.md](../01-gameplay/combat-system.md), [character-design-batching.md](./character-design-batching.md)  
> **Feeds Into:** [fight-screen.md](../01-gameplay/fight-screen.md), [roster-and-kits.md](../01-gameplay/roster-and-kits.md), [battle-sim-and-playback.md](../05-technical-architecture/battle-sim-and-playback.md)

---

## 1. Purpose & Scope

**Owns:** The **modular move choreography & VFX batching system** that turns 9 simple character poses into explosive, anime fight-scene chase chains—defining move archetypes, the 4 combo-state motion trajectories, chaser dash/teleport patterns, hit-count playback pacing, hitstop/camera juice, and the reusable elemental VFX sprite library.  
**Does NOT own:** Combat damage/trigger math ([combat-system.md](../01-gameplay/combat-system.md)) or individual unit pixel bodies ([character-design-batching.md](./character-design-batching.md)).

---

## 2. Locked Foundations (from `GAME_DESIGN.md` §5.5 & §5.12)

- **Fight-scene feel:** Every chaser physically dashes or teleports to wherever the target currently is (mid-air for `HIGH_FLOAT` / `LOW_FLOAT`, ground for `KNOCKDOWN`, flying backward for `KNOCKBACK`), and the chase motion visually drives the target into the *next* combo state!
- **4 Combo State Transitions (Exact Directional Grammar):**
  - `HIGH_FLOAT` → air combo / juggle (`HIGH_FLOAT`), or spike downward (`KNOCKDOWN`)
  - `LOW_FLOAT` → uppercut upward (`HIGH_FLOAT`), or sweep (`KNOCKDOWN`)
  - `KNOCKDOWN` → ground stomp/shockwave (`KNOCKBACK`), or scoop upward (`LOW_FLOAT`)
  - `KNOCKBACK` → dash/teleport behind & kick upward (`LOW_FLOAT` or `HIGH_FLOAT`)
- **Cosmetic Hit Counts (1–10 hits per action):** Damage is split cleanly across visual hits so a 4-unit chain racks up **10–20+ hits** on the combo counter.
- **Data-Driven Moves:** Every `MoveDef` references reusable `animationTemplateId` + `vfxTemplateId` + `sfxId` + `cameraCueId` — never custom one-off code per move!

---

## 3. Structured Gaps to Fill

### 3.1 Reusable Move Archetype Templates (Batching Moves!) *(TBD)*
Instead of scripting 80 bespoke moves for 20 units, build **8–10 parameterized Move Templates** driven by data (`hitCount`, `elementTint`, `vfxId`, `targetState`):

| Template ID | Choreography Pattern | Typical Slot | Example Moves |
|---|---|---|---|
| `MELEE_DASH_STRIKE` | Dash to target → rapid strike loop (`N` hits) → leap back | Attack / Skill | Palm Strike, Rising Slash, Jab Combo |
| `AIR_INTERCEPT_JUGGLE` | Teleport/leap to airborne target → `N`-hit flurry → spike/launch | Chase (`HIGH_FLOAT`) | Air Barrage, Spinning Uppercut |
| `BEHIND_TELEPORT_KICK` | Flash-step behind knocked-back target → kick inward/upward | Chase (`KNOCKBACK`) | Goku-style teleport chase, Kunai dash |
| `GROUND_SLAM_SHOCKWAVE` | Leap/stomp above grounded target → radial shockwave | Chase (`KNOCKDOWN`) | Iron Monk shockwave, Cherry Blossom smash |
| `PROJECTILE_VOLLEY` | Cast pose → spawn `N` fast projectiles with trails → impact bursts | Attack / Skill / Chase | Kunai flurry, Fireballs, Needles |
| `BEAM_WAVE_FINISHER` | Dramatic zoom + charge → screen-crossing pixel beam (`N` rapid ticks) | Ult | Energy Wave, Spiraling Orb, Inferno Rush |
| `AOE_DOMAIN_BURST` | Cut-in banner → arena dim → full-enemy-side elemental eruption | Ult (AoE) | Desert Coffin, Tempest Draw, Nightfall |
| `SUPPORT_AURA_PULSE` | Cast pose → rising heal/shield/buff glyph over ally/team | Skill / Ult (Support) | Bloom, Tidal Wall, Sacred Garden |

### 3.2 Physics & Positioning Specs for the 4 Combo States *(TBD)*
Define exact screen-space (or arena-space) offsets, gravity curves, and hang-times so targets stay suspended cleanly while the next chaser intercepts:

| Combo State | Target Position Offset (`ΔX`, `ΔY`) | Pose Row | Hang / Hold Behavior During Chain | Recovery Transition |
|---|---|---|---|---|
| `HIGH_FLOAT` | `ΔX = 0`, `ΔY = +TBD px` (upper third) | `AIR_FLOAT` | Slow-motion apex hover while next chaser dashes in | Fall + bounce at chain end |
| `LOW_FLOAT` | `ΔX = 0`, `ΔY = +TBD px` (just off ground) | `AIR_FLOAT` | Brief pop-up apex | Land at chain end |
| `KNOCKDOWN` | `ΔX = 0`, `ΔY = 0` (flat on floor) | `KNOCKDOWN` | Grounded impact dust ring | Pop back up at chain end |
| `KNOCKBACK` | `ΔX = +TBD px` (pushed toward back wall) | `KNOCKBACK` | Sliding dust trail / wall-bounce recoil | Dash back to slot at chain end |

### 3.3 Modular Pixel VFX Library (Shared Across Entire Roster) *(TBD)*
Batch-produce a compact **18–24 sprite-sheet VFX kit** that is **tinting-friendly** (white/greyscale base sheets tinted by Element color or Skin palette override!):
- [ ] **Impacts & Hits (4):** Light spark, Heavy radial burst, Slash arc, Crit starburst.
- [ ] **Movement & Chases (4):** Dash afterimage/smear, Teleport vanish poof, Ground shockwave ring, Air-juggle wind ring.
- [ ] **Elemental Overlays (5):** Fire flames, Wind cyclone/crescents, Water splash/wave, Light prism/beams, Dark shadow/lightning.
- [ ] **Status Overlays (5):** Burn embers, Poison bubbles, Stun orbiting stars, Silence seal/cross, Shield hex/barrier dome.
- [ ] **Super Armor & Finisher (2):** Metallic Super Armor flash, Ult portrait cut-in speedlines.

### 3.4 Game Feel ("Juice") & Timing Parameters *(TBD)*
- [ ] **Hitstop (Freeze-Frames):** `TBD ms` on normal hit vs. crit vs. chain finisher (scaled cleanly or skipped at 2x/3x speed).
- [ ] **Camera Punch & Screen Shake:** Micro-shake per hit, directional nudge on `KNOCKBACK`, vertical slam shake on `KNOCKDOWN`, brief dim + zoom on `ULT`.
- [ ] **Hit-Count Rhythm:** Spacing between multi-hit damage ticks (e.g., `40–70 ms` per tick in an 8-hit barrage so numbers cascade rapidly and satisfy the Combo Counter without dragging battle time!).
- [ ] **Low-End Phone VFX Cap:** Toggle/auto-scale rule to cap simultaneous particles/afterimages on mobile devices.

---

## 4. Cross-Plan Interfaces

- **Consumes from `combat-system.md`:** Exact combo state list, hit-count semantics, AoE primary-target rule.
- **Consumes from `character-design-batching.md`:** Canonical pose rows & sprite pivot/emitter anchors.
- **Outputs to `fight-screen.md` & `battle-sim-and-playback.md`:** Total playback duration formula per move/chain so 1x / 2x / 3x / Skip stay deterministic and snappy.
- **Outputs to `ui-kit-and-audio.md`:** Exact audio cue trigger points (`onWindup`, `onDash`, `onHitTick`, `onComboState`, `onUltCutIn`).

---

## 5. Open Questions

- [ ] Should Ult cut-ins use the unit's high-res pixel portrait sliding across anime speed-lines (zero bespoke cutscene art needed, works for every unit & skin automatically!)? *(Strongly recommended!)*
- [ ] When "Skip Animations" is ON, do we show a crisp 0.4s fast-resolve flash + combo counter summary, or instant HP jump? *(Fast-resolve flash keeps chains thrilling even while farming!)*
- [ ] How do we visually distinguish the **Primary Target** during an AoE Ult so players immediately understand why chases follow *that* enemy?

---

## 6. Planning Definition of Done

- [ ] All 8–10 Move Templates specified with exact parameters and timing curves.
- [ ] 4 Combo State spatial offsets & hang-time choreography locked.
- [ ] Complete modular VFX asset checklist (~20 tintable sheets) finalized and budgeted.
- [ ] Mobile performance / particle cap rules agreed with `05-technical-architecture/`.
