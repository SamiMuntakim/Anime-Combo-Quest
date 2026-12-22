# Move Cards: First Four Units

Production guide for body animations and effects. Hit counts, triggers and combo states match `src/shared/Data/Moves.luau`.

The four looks below are **original characters**. They keep the existing kits and the fight-scene feel, but not another series' character designs. New names are proposals; the unit ids in code are unchanged.

## 1. Art spec

- **Canvas:** 128×128 px per frame, transparent. Body about 60 px tall, feet at (64, 116).
- **Direction:** facing right. The game mirrors the other side.
- **Pixels:** hard edges, no semi-transparency, about 24 colours per character.
- **Travel:** animate in place. Code moves the character across the screen.
- **Airborne frames:** keep the body near the same canvas position. Code adds the height.
- **Effects:** separate sprites, never painted onto the body.
- **Hits:** a frame marked *(hit)* shows contact. Hold the last hit slightly longer.

| Animation | Frames |
|---|---|
| Attack / Skill / Chase / Ult | 6 / 10 / 8 / 14 |
| Shared: idle 4, dash 2, hurt 1, airborne 2, knockdown 1, knockback 1, KO 1 | 12 |
| **Total per unit** | **50** |

Files: see `assets/characters/README.md` for the folder layout and import command.

## 2. Prompt template

Attach the approved idle frame every time. Replace the brackets with a look from section 3 and the frames from a card.

> Pixel art game sprite animation, side view facing right. Same character as the reference image: [LOOK]. Action: [FRAMES]. [N] frames, full body visible, same scale and same ground line in every frame, crisp pixels, dark outline, limited palette, plain flat background. No glow, no motion trails, no shadow, no text.

**In PixelLab's "Animate with text (New)":** the uploaded image always becomes frame 1, so upload that move's opening pose rather than the idle. The tool takes short actions best, so split long moves (skill, ult) at a held pose and use the last good frame as the next upload. Drop the duplicated frame when joining. Frame counts must be even, from 4 to 16.

Effects use their own prompt:

> Pixel art game effect, [EFFECT], [N] frames, centred, crisp pixels, limited palette, plain flat background. No character, no text.

## 3. Looks

| Unit id | Proposed name | Look for the prompt |
|---|---|---|
| `lightning_avenger` | **Storm Duelist** | Lean fencer, short silver hair with one long copper braid, high-collared teal half-cape, cream trousers, tall brown boots, curved sabre with a crescent guard. Coral-white lightning |
| `yellow_flash` | **Blink Courier** | Lavender-white high ponytail, teal jacket, long red scarf, sand trousers, two golden ring blades. Matches `assets/sprites/blink_courier.png` |
| `orange_fox_ninja` | **Echo Acrobat** | Stocky festival tumbler, shaved sides with a green topknot, cream and forest-green patchwork vest, wide striped sash, bare feet, wrapped hands. Copies are folded-paper doubles |
| `cherry_blossom_medic` | **Ironbloom Healer** | Tall, broad-shouldered, short copper curls, moss-green work apron over a cream shirt, oversized brass gauntlets. Marigold petals |

---

## 4. Storm Duelist (`lightning_avenger`)

> **Status:** not what is in the game. The imported art and its own move cards are in `assets/characters/LightningAvenger-Sprites/`.

### Attack: Arc Slash — 6 frames, 3 hits
1. Sabre drawn back
2. Rising cut *(hit 1)*
3. Blade carried over the shoulder
4. Falling cut *(hit 2)*
5. Full-extension thrust *(hit 3)*
6. Flicks the blade clean, back to guard

**Effects:** slash arc (4 frames), hit spark (4).

### Skill: Storm Lance — 10 frames, 4 hits, 50% Stun, applies Knockback
- **1–3:** plants a foot, raises the sabre, lightning gathers along the blade into a long spear shape
- **4–5:** low sprint, spear levelled *(code dashes)*
- **6–8:** spear driven into the target *(hits 1–3)*
- **9:** pushes through at full stretch *(hit 4, hold)*
- **10:** slides to a stop, spear fades

**Effects:** lightning spear (4, loop, attached to the blade), ground sparks (4), forked burst (5).

### Chase: Thunder Rush — 8 frames, 4 hits, Knockdown → Knockback
- **1–2:** sprints with the sabre tip dragging behind
- **3–5:** circles the grounded target, blade carving the floor *(hits 1–3)*
- **6:** coils low
- **7:** wide flat slash that blasts them away *(hit 4, hold)*
- **8:** skids, cape settling

**Effects:** floor sparks (4, loop), wide horizontal slash (5).

### Ult: Midnight Pyre — 14 frames, 6 hits on all enemies, Burn, primary gets Knockdown
- **1–3:** salutes with the sabre, sky darkens
- **4–6:** spins the blade and drives it into the ground *(hold)*
- **7–11:** kneels, gripping the hilt as strikes land on every enemy *(hits 1–5)*
- **12:** wrenches the sabre free *(hit 6, hold)*
- **13–14:** stands, turns away, sheathes

**Effects:** falling bolt (5), dark coral fire pillar (6, loop), scorch mark (1).

---

## 5. Blink Courier (`yellow_flash`)

> **Status:** not what is in the game. The imported art and its own move cards are in `assets/characters/yellow_flash/`.

### Attack: Marked Rings — 6 frames, 3 hits, Defense Down
1. Rings crossed at the chest
2. Throws the first *(hit 1)*
3. Turns with the throw
4. Throws the second *(hit 2)*
5. Snaps a hand back; both rings return through the target *(hit 3)*
6. Catches them

**Effects:** spinning ring (4, loop), glowing mark (3).

### Skill: Blink Waltz — 10 frames, 5 hits, applies Knockdown
- **1:** half-bow, scarf lifting
- **2–3:** vanishes, appears behind with a cut *(hit 1)*
- **4–5:** appears in front, crouched sweep *(hit 2)*
- **6–7:** appears above, twisting cut *(hits 3–4)*
- **8:** appears overhead, rings together
- **9:** double-ring slam *(hit 5, hold)*
- **10:** lands lightly

**Effects:** blink flash (4), crescent cut (4).

### Chase: Falling Star — 8 frames, 4 hits, High Float → Knockdown
- **1:** throws a marked ring at the floating target
- **2:** vanishes *(code moves the Courier above)*
- **3–4:** appears upside down, clapping both rings around a faceted golden star
- **5–6:** kicks off the air, driving the star into the target *(hits 1–3)*
- **7:** both slam into the ground *(hit 4, hold)*
- **8:** springs clear and blinks home

**Effects:** ring (reuse), blink flash (reuse), spinning faceted star (6, loop), star-shaped ground burst (6), falling trail (4).

### Ult: Golden Afterglow — 14 frames, 7 hits on all enemies, primary gets High Float
- **1–3:** tosses both rings high
- **4:** vanishes
- **5–10:** six different slashing silhouettes, one flashing beside each enemy in turn *(hits 1–6)*
- **11:** reappears at home, back turned, one hand raised
- **12:** catches the rings; every mark detonates *(hit 7, hold)*
- **13–14:** scarf settles, glances back

**Effects:** light streak (4), mark (reuse), golden detonation (6).

---

## 6. Echo Acrobat (`orange_fox_ninja`)

> **Status:** not what is in the game. The imported art and its own move cards are in `assets/characters/orange_fox_ninja/`.

Paper doubles reuse the body frames with a paper tint, so they need no extra body art.

### Attack: Tag-Team Kick — 6 frames, 3 hits
1. Claps, a double unfolds
2. Double's flying kick *(hit 1)*
3. Acrobat vaults over the double's back
4. Heel drop *(hit 2)*
5. Both kick together *(hit 3)*
6. Rolls back to stance

**Effects:** paper unfolding (5), paper scraps (4).

### Skill: Paper Stampede — 10 frames, 8 hits, Regen on self, applies Low Float
- **1–2:** flings a fan of paper slips
- **3–4:** runs in with the crowd
- **5–8:** shoulder, elbow, knee, headbutt; doubles fill the gaps *(hits 1–7)*
- **9:** handstand double-kick upward *(hit 8, hold)*
- **10:** flips upright

**Effects:** flying slips (4, loop), dust cloud (5).

### Chase: Springboard — 8 frames, 5 hits, Knockback → Low Float
- **1–2:** cartwheels after the target
- **3:** two doubles brace behind the target as a wall
- **4–5:** target bounces off them into a palm flurry *(hits 1–4)*
- **6:** drops to both hands
- **7:** mule kick upward *(hit 5, hold)*
- **8:** tumbles away as the doubles crumple

**Effects:** reuse unfolding and scraps, impact ring (4).

### Ult: Spiral Tempest — 14 frames, 10 hits, applies Knockback
- **1–3:** unwinds the long sash
- **4–6:** two doubles grab the ends and spin; the sash becomes a whirlwind *(hold)*
- **7–8:** dives into its centre, spinning
- **9–11:** drills through the target feet first *(hits 1–9)*
- **12:** bursts out behind *(hit 10, hold)*
- **13–14:** lands, bows, sash floats down

**Effects:** sideways paper whirlwind (6, loop), breakout burst (6).

---

## 7. Ironbloom Healer (`cherry_blossom_medic`)

### Attack: Petal Breaker — 6 frames, 2 hits, applies High Float
1. Knocks gauntlets together
2. Straight jab *(hit 1)*
3. Drops low
4. Rising gauntlet scoop *(hit 2, hold)*
5. Arm overhead
6. Shakes out the hand

**Effects:** brass spark (4), rising petals (5).

### Skill: Mending Palm — 10 frames, heals lowest-HP ally, removes 1 debuff
- **1–3:** gauntlets unlatch and open like petals
- **4–6:** cups a glowing seed between bare hands
- **7:** blows it toward the ally *(heal lands, hold)*
- **8–10:** smiles, gauntlets close

**Effects:** drifting seed (4, loop), marigold bloom around the ally (6).

### Chase: Sky Splitter — 8 frames, 2 hits, Low Float → High Float
- **1–2:** two heavy running steps
- **3:** catches the target on one forearm *(hit 1)*
- **4–5:** full spin, other gauntlet swinging low
- **6:** leaping backhand skyward *(hit 2, hold)*
- **7–8:** falls, lands in a crouch

**Effects:** vertical shock column (5), petals (reuse).

### Ult: Blossom Quake — 14 frames, 3 hits on all enemies, Regen on allies, primary gets Knockdown
- **1–3:** locks both gauntlets into one large hammer shape
- **4–6:** leaps, arms overhead *(hold at the top)*
- **7:** strikes the ground *(hit 1)*
- **8–9:** cracks spread *(hit 2)*
- **10–11:** giant marigolds erupt under the enemies *(hit 3, hold)*
- **12–14:** rises, petals drift over the allies

**Effects:** ground cracks (4), erupting marigold (6), healing petals (6, loop).

---

## 8. Order of work

1. Approve one idle frame per unit.
2. Finish **Falling Star** completely, in the game: it tests blinking, an upside-down pose, an attached effect and a slam.
3. Finish the Blink Courier and use it as the quality bar.
4. Do the other three units, one at a time.

For each strip, check: same scale, feet on the ground line, same colours, contact on the marked frames, readable at phone size.
