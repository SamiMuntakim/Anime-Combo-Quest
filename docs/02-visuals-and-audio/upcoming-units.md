# Upcoming Units: Cards for the Artist

> **Parent:** [OVERVIEW.md](./OVERVIEW.md) · **Kits and numbers:** [roster-and-kits.md](../01-gameplay/roster-and-kits.md) §3.7 · **Naming and parody rules:** [CONTRACTS.md](../CONTRACTS.md) §7

Twelve units that are finished in the game and only wait for their drawings. Until then nobody but us can see them: in Studio they play in borrowed, recolored enemy art. Draw them in any order.

Hit counts, targets, triggers and launches below match `src/shared/Data/Moves.luau`. If a drawing needs another hit count, say so before animating: the card and the data change together.

## 1. Art spec

- **Style:** the 84px roster in `assets/sprites/Heroes`. The first idle frame is exactly 84 px tall from the top pixel to the soles. File layout and manifest: [assets/sprites/README.md](../../assets/sprites/README.md).
- **Direction:** facing right. Hard edges, no half-transparent pixels, about 24 colors per character.
- **Travel:** animate in place. The code moves the character, and adds the height when it is in the air.
- **Effects:** separate sprites, never painted onto the body.
- **Hits:** *(hit 2)* marks a frame that shows contact. Hold the last one longest. "Hits 1–4" on one frame means that four numbers pop up while it is held.
- **Parody, not a copy:** the idea may be recognizable, the drawing is ours. No logos, crests, marks or lettering from any series. The odd prop on each card is there on purpose, so keep it.

| Clip | Frames | Length |
|---|---:|---|
| Attack / Skill / Chase / Ult | 6 / 10 / 8 / 14 | 0.4–0.65 s / 0.8–1.2 s / 0.65–1.0 s / 1.9–2.6 s |
| Shared: idle 4, dash 2, hurt 1, airborne 2, knockdown 1, knockback 1, KO 1 | 12 | |
| **Total per unit** | **50** | |

**What a launch looks like.** A chase opens on a target in its first state and must end in a pose that sends it into the next one: High Float = strong upward blow; Low Float = short pop up; Knockdown = slam down; Knockback = blast sideways.

## 2. Overview

| Unit | id | Rarity, element, role | Silhouette in three words | Their chase |
|---|---|---|---|---|
| [Spiky Gold Warrior](#3-spiky-gold-warrior) | `spiky_gold_warrior` | Mythic, Light, DPS | hair like flames | Knockdown or Knockback → High Float |
| [Azure Slime King](#4-azure-slime-king) | `azure_slime_king` | Mythic, Water, Support | coat and crown | High Float or Knockback → Low Float |
| [Sand Gourd Guardian](#5-sand-gourd-guardian) | `sand_gourd_guardian` | Legendary, Wind, Tank | giant gourd backpack | Knockback or Low Float → Knockdown |
| [Shield Only Hero](#6-shield-only-hero) | `shield_only_hero` | Legendary, Fire, Tank | shield, no sword | Knockdown → Low Float |
| [Drowsy Elf Mage](#7-drowsy-elf-mage) | `drowsy_elf_mage` | Legendary, Water, Support | staff over pillow | Knockdown or Low Float → High Float |
| [Bargain Day Hero](#8-bargain-day-hero) | `bargain_day_hero` | Legendary, Light, DPS | bald, cape, groceries | Knockback or Low Float → Knockback |
| [Butterfly Physician](#9-butterfly-physician) | `butterfly_physician` | Epic, Dark, Healer | wing-shaped coat | Knockdown → Low Float |
| [Copy Eye Sensei](#10-copy-eye-sensei) | `copy_eye_sensei` | Epic, Wind, Support | slouch behind book | any launch → Low Float |
| [One Boom Wizard](#11-one-boom-wizard) | `one_boom_wizard` | Epic, Fire, DPS | hat too big | High Float → Knockback |
| [Gentle Tin Giant](#12-gentle-tin-giant) | `gentle_tin_giant` | Epic, Water, Tank | huge round armor | Knockback → Knockdown |
| [Bamboo Muzzle Demon](#13-bamboo-muzzle-demon) | `bamboo_muzzle_demon` | Rare, Dark, Support | tiny in box | Low Float → Knockdown |
| [Hairpin Healer](#14-hairpin-healer) | `hairpin_healer` | Rare, Wind, Healer | ringed by petals | High Float → Low Float |

---

## 3. Spiky Gold Warrior

`spiky_gold_warrior`. **Always hungry, never tired, thinks every fight is a warm-up.**

- **Silhouette:** compact and wide-shouldered, tall flame-shaped hair that adds a third of his height, huge boots.
- **Colors:** orange-gold hair, sky-blue sleeveless training jacket, white baggy trousers, red wristbands and boots.
- **Prop:** a lunchbox tied to his belt in a checkered cloth. It is never open for long.

### Attack: Breakfast Rush — 6 frames, 4 hits, one enemy
1. Leans in, fists up, grinning
2. Left and right jab in one blur *(hits 1–2)*
3. Elbow *(hit 3)*
4. Coils low
5. Straight punch, whole body behind it *(hit 4, hold)*
6. Bounces back into stance

**Effects:** small gold hit spark (4).

### Skill: Comet Kick — 10 frames, 3 hits, one enemy, applies Knockback
His own chase often follows, so end on a clean read of the target flying off.
- **1–3:** crouches, hair and jacket whip upward in rising light
- **4–5:** launches forward, feet first *(code dashes)*
- **6–7:** drill kick *(hits 1–2)*
- **8:** full-stretch side kick *(hit 3, hold)*
- **9–10:** lands on one hand, looks after the target

**Effects:** comet tail behind the feet (4, loop), star-shaped impact (5).

### Chase: Right Behind You — 8 frames, 3 hits, Knockdown or Knockback → High Float
- **1:** two fingers raised, half gone *(code teleports him)*
- **2:** appears behind the target, already turning
- **3–4:** knee and elbow *(hits 1–2)*
- **5:** drops into a deep crouch
- **6:** rising uppercut, off the ground *(hit 3, hold)*
- **7–8:** lands, shakes out the hand

**Effects:** vanish flicker (4), upward gold streak (5).

### Ult: Sunrise Cannon — 14 frames, 6 hits on all enemies, main target gets Knockdown
- **1–3:** opens his lunchbox, one bite, snaps it shut
- **4–7:** plants his feet, draws both hands to his right hip, a small sun grows between them *(hold on 7)*
- **8:** thrusts both palms forward
- **9–11:** leans against the push while the beam runs *(hits 1–5)*
- **12:** one last shove, hair flat back *(hit 6, hold)*
- **13–14:** steam off the hands, stomach rumbles, rubs it

**Effects:** little sun between the hands (6, loop), wide golden beam with a round head (6, loop), blast on each enemy (6). Keep the hands at the right hip and the palms open flat: our own pose, no famous one.

---

## 4. Azure Slime King

`azure_slime_king`. **The politest king there is: he asks before he eats your magic.**

- **Silhouette:** slim, long straight hair, long coat with a thick fur collar, a small crown that floats a finger above his head.
- **Colors:** sky-blue hair, navy coat, white fur, golden eyes and crown.
- **Prop:** Blob, a round blue slime the size of a football with two dot eyes. It rides on his shoulder and copies his face. The slime does most of the work.

### Attack: Jelly Jab — 6 frames, 2 hits, one enemy, strips 1 buff first
1. Bows slightly, Blob hops onto his fist
2. Punch, Blob stretches ahead of it *(hit 1)*
3. Blob wraps around the target's guard
4. Snaps back *(hit 2, hold)*
5. Blob chews something that glows
6. Back on the shoulder, tiny burp

**Effects:** blue splash (4).

### Skill: Room for Everyone — 10 frames, no hits, whole team: removes 1 debuff, stacking Shield
- **1–3:** lifts Blob in both hands like a tray
- **4–6:** Blob swells until it hides him
- **7:** Blob pops into one bubble for each ally *(Shields land, hold)*
- **8–10:** catches the small Blob that is left, pats it

**Effects:** jelly bubble closing around an ally (6), drops (4).

### Chase: Trampoline — 8 frames, 2 hits, High Float or Knockback → Low Float
- **1–2:** glides after the target, coat flowing
- **3–4:** throws Blob under it; Blob goes flat and wide
- **5:** target sinks in *(hit 1)*
- **6:** Blob springs, target pops up a little *(hit 2, hold)*
- **7–8:** Blob bounces home

**Effects:** Blob as a trampoline: flat, sunk, sprung (5).

### Ult: One Big Bite — 14 frames, 3 hits on all enemies, strips 2 buffs, Attack Down, main target gets Low Float
- **1–3:** takes off the crown, puts it on Blob
- **4–6:** kneels politely, one hand on his heart *(hold)*; the ground turns to blue jelly
- **7–8:** a giant Blob with the crown rises behind him, mouth wide
- **9–10:** it closes over the enemy team *(hits 1–2)*
- **11:** spits them out, straight up *(hit 3, hold)*
- **12–14:** giant melts, crown drops back above his head, he bows

**Effects:** giant crowned Blob: rise, open, bite, gulp (8), jelly floor (4, loop), blue burst (5).

---

## 5. Sand Gourd Guardian

`sand_gourd_guardian`. **Doesn't say much. Is standing in front of you anyway.** Nothing can launch him: the sand catches him first.

- **Silhouette:** short and still, arms always folded, a gourd on his back as big as he is, with a cork. Loose sand circles his feet in every pose.
- **Colors:** brick-red hair, dark maroon coat, sand-tan gourd and sash, tired pale-green eyes.
- **Prop:** a toy bucket and spade hang from the gourd. All sand shapes look like somebody made them with that bucket.
- **Pose rule:** his feet never leave the ground and his arms open only in the Ult. Draw his airborne frames as him sitting on a cushion of sand.

### Attack: Grain Lash — 6 frames, 2 hits, one enemy, may cause Defense Down
1. Arms folded, looks up
2. Cork pops, sand streams over his shoulder
3. Whip of sand, first lash *(hit 1)*
4. Whip curls back
5. Second lash, wider *(hit 2, hold)*
6. Sand runs back into the gourd

**Effects:** sand whip (5), grain spray (4).

### Skill: Drifting Rampart — 10 frames, no hits, guards the weakest ally and shields himself
- **1–3:** stamps once, sand rushes to the ally
- **4–6:** a wall shaped like a sandcastle rises in front of him
- **7:** second small castle rises before the ally *(hold)*
- **8–10:** nods, folds his arms tighter

**Effects:** sandcastle wall rising (6), small castle for the ally (5).

### Chase: Gritty Grip — 8 frames, 3 hits, Knockback or Low Float → Knockdown
- **1–2:** slides in on a wave of sand, standing
- **3–4:** a hand of sand grows from the wave and catches the target out of the air *(hit 1)*
- **5:** it squeezes *(hit 2)*
- **6:** slaps it flat on the ground *(hit 3, hold)*
- **7–8:** hand falls apart, wave carries him back

**Effects:** sand hand: grow, grab, slam (7), dust ring (5).

### Ult: Desert Lullaby — 14 frames, 5 hits on all enemies, Attack Down, main target gets Knockdown
- **1–4:** unfolds his arms for the first time; the gourd empties and dunes roll in from behind
- **5–7:** lifts both hands slowly, the dunes stand up into one tall wave *(hold on 7)*
- **8–10:** lowers them, the wave folds over the enemies *(hits 1–4)*
- **11:** both palms down *(hit 5, hold)*
- **12–14:** still sand, a small cactus pops up, arms folded again

**Effects:** dune wave as wide as the screen (8), sand settling on each enemy (5), cactus (1).

---

## 6. Shield Only Hero

`shield_only_hero`. **They were out of swords. He is still annoyed about it.**

- **Silhouette:** lean, messy hair, a cloak on one side only, a round-topped shield from chin to knee on the left arm. The right hand is always empty.
- **Colors:** black-green hair, forest-green cloak, brown leather, steel shield with an emerald gem. When he is angry the gem and his fire turn red-orange.
- **Prop:** a price tag he never took off dangles from the shield.

### Attack: Grudge Bash — 6 frames, 1 hit, one enemy, Burn
Also plays when he counters, so it must read on its own.
1. Shield up, one eye over the rim
2. Twists back
3. Steps in behind the shield
4. Bash, gem flares *(hit 1, hold)*
5. Shoves off
6. Shield up again

**Effects:** flat ring of fire on the rim (4).

### Skill: Come at Me — 10 frames, no hits, Taunt, Counterattack and Shield on himself
- **1–3:** bangs the shield twice with his fist
- **4–6:** plants it in the ground, waves the enemies closer with the free hand
- **7:** gem opens into a see-through green dome *(hold)*
- **8–10:** settles in behind the shield, scowling

**Effects:** green dome (6), shout lines (3).

### Chase: Boomerang Buckler — 8 frames, 2 hits, Knockdown → Low Float
- **1–2:** spins once with the shield
- **3:** lets go, low over the ground
- **4–5:** empty-handed, waits *(hit 1: the shield scoops the target up)*
- **6:** shield turns behind it and clips it again *(hit 2, hold)*
- **7:** catches it without looking
- **8:** back in stance

**Effects:** spinning shield (6, loop), sparks (4).

### Ult: Bonfire Bulwark — 14 frames, 4 hits on all enemies, Burn, Shield on the whole team, main target gets Knockback
- **1–4:** remembers the sword thing; the gem turns red, smoke from his ears
- **5–7:** drives the shield into the ground, fire runs up its edge *(hold on 7)*
- **8–10:** walls of fire shaped like shields march at the enemies *(hits 1–3)*
- **11:** kicks the shield, last wall bursts *(hit 4, hold)*
- **12–14:** green embers drift over the team as Shields, he sighs

**Effects:** fire wall shaped like a shield (6, loop), burst (6), green ember shield for each ally (5).

---

## 7. Drowsy Elf Mage

`drowsy_elf_mage`. **Has all the time in the world, and would like to spend it asleep.**

- **Silhouette:** small, two very long low ponytails, long ears that show her mood, a staff taller than she is with a ring at the top.
- **Colors:** white hair, cream robe with gold trim, teal ribbons and staff light.
- **Prop:** a pillow strapped to the staff. She hugs it in the idle. Ears droop when she is sleepy and point up when she casts.

### Attack: Everyday Zap — 6 frames, 3 hits, one enemy
1. Yawns, staff on her shoulder
2. Points it without looking
3. One, two, three thin rays leave the ring *(hits 1–2)*
4. Third ray *(hit 3, hold)*
5. Rubs one eye
6. Leans on the staff

**Effects:** thin teal ray (4), small ring flash (3).

### Skill: Five More Minutes — 10 frames, 1 hit, one enemy, Silence, applies Low Float
- **1–3:** finger on her lips, magic letters circle the ring
- **4–6:** turns the staff upside down, pillow end first
- **7:** a slow soft bubble leaves it *(hold)*
- **8:** bubble closes around the target and lifts it *(hit 1, hold)*
- **9–10:** nods off, wakes up with a start

**Effects:** sleepy bubble with a crossed-out speech mark (6), circling letters (4, loop; made-up shapes, no real alphabet).

### Chase: Lift and Drift — 8 frames, 2 hits, Knockdown or Low Float → High Float
- **1–2:** sits side-saddle on the floating staff
- **3:** glides under or beside the target
- **4–5:** draws a small circle with one finger *(hit 1)*
- **6:** flicks it upward, the target sails up *(hit 2, hold)*
- **7–8:** floats home, already dozing

**Effects:** teal lifting circle (5), slow rising feathers (4).

### Ult: Meadow Out of Nowhere — 14 frames, 5 hits on all enemies, Silence and High Float on the main target
- **1–3:** wakes up for real: ears up, eyes open, pillow drops
- **4–6:** taps the staff on the ground once; the floor turns to grass *(hold on 6)*
- **7–9:** flowers race toward the enemies, taller with each frame *(hits 1–4)*
- **10–11:** a giant blossom opens under the main target and throws it up *(hit 5, hold)*
- **12–14:** petals fall, she picks up the pillow and one flower, goes back to sleep standing

**Effects:** meadow strip across the arena (6), giant teal blossom opening (6), drifting petals (6, loop).

---

## 8. Bargain Day Hero

`bargain_day_hero`. **Strongest person in the city. The sale ends at six.**

- **Silhouette:** egg-smooth bald head, plain round face, slim, short cape. Everything about him is boring on purpose.
- **Colors:** mustard-yellow tracksuit, red oven mitts and red rubber boots, white cape that is clearly a bedsheet with a clothes peg.
- **Prop:** a full shopping bag with leeks sticking out. He holds it in idle and never drops it. It survives every move.
- **Face rule:** two dots and a line in every clip, except the Ult.

### Attack: Polite Tap — 6 frames, 1 hit, one enemy
1. Looks at his wrist, no watch there
2. Lifts one finger of a mitt
3. Leans over
4. Taps the target; the target's hair flies back *(hit 1, hold)*
5. "Sorry" hand
6. Bag back in both hands

**Effects:** a very large shock ring for a very small tap (5).

### Skill: Speedy Errand — 10 frames, 12 hits, one enemy, applies Knockdown
- **1–2:** hangs the bag on his elbow, knots the cape
- **3:** gone except for a dust cloud
- **4–8:** three of him at once around the target, each frame another pose, still bored *(hits 1–11)*
- **9:** pats the target on the head, straight into the floor *(hit 12, hold)*
- **10:** stands there again, bag untouched

**Effects:** dust cloud (4), speed copies (tinted body frames, no new art).

### Chase: Wait for Me — 8 frames, 1 hit, Knockback or Low Float → Knockback
- **1–3:** jogs after the flying target like after a bus, one arm up
- **4:** overtakes it
- **5:** turns around, waits a moment
- **6:** backhand with the mitt, the target flies on *(hit 1, hold)*
- **7–8:** checks the eggs in the bag

**Effects:** jogging dust (4, loop), sideways shock ring (reuse).

### Ult: Actually Trying — 14 frames, 1 hit, one enemy, applies Knockback
- **1–3:** hears a bell; a clock on his bag says 17:55
- **4–6:** sets the bag down gently; his face changes: real eyes, real shadows *(hold on 6)*
- **7–9:** slow, perfect stance, cape rises, the arena goes quiet
- **10:** one punch, drawn as big as the cell allows *(hit 1, hold long)*
- **11:** the clouds behind the target part
- **12–14:** dots-and-a-line face again, grabs the bag, runs in place

**Effects:** one white flash line (3), split-cloud backdrop (5), giant sideways blast (6).

---

## 9. Butterfly Physician

`butterfly_physician`. **Smiles the whole time. The medicine tastes awful, and she knows.**

- **Silhouette:** light and small, wide sleeves cut like butterfly wings, hair bun with one big wing-shaped clip.
- **Colors:** dark violet hair, white physician's coat whose sleeves run from violet to mint, dark uniform under it.
- **Prop:** a sword as thin as a needle with a little glass bottle for a guard. The bottle bubbles violet for enemies and mint for friends. No needles in anybody's skin: it taps and dusts.

### Attack: Wing Needle — 6 frames, 2 hits, one enemy, Poison
1. Curtsy, blade behind her back
2. Tiptoe step
3. Quick tap *(hit 1)*
4. Spins, sleeves open like wings
5. Second tap *(hit 2, hold)*
6. Finger to her cheek, smiling

**Effects:** violet wing-dust puff (4).

### Skill: Bitter Medicine — 10 frames, 3 hits, one enemy, Poison, heals the weakest ally, applies Low Float
- **1–3:** shakes the bottle, counts drops on her fingers
- **4–6:** flits past the target twice *(hits 1–2)*
- **7:** flips the blade, lifts the target with the flat of it *(hit 3, hold)*
- **8:** flicks one mint drop over her shoulder to the ally *(heal lands)*
- **9–10:** pops the cork back, thumbs up; the ally surely makes a face

**Effects:** violet dust trail (4), flying mint drop (4, loop), mint bloom on the ally (6).

### Chase: Flutter Step — 8 frames, 2 hits, Knockdown → Low Float
- **1–2:** floats down, sleeves spread
- **3:** lands on tiptoe beside the fallen target *(hit 1)*
- **4–5:** sweeps both sleeves under it
- **6:** a gust of butterflies carries it up a little *(hit 2, hold)*
- **7–8:** drifts back, waving

**Effects:** swarm of small butterflies (6), dust puff (reuse).

### Ult: Thousand Wing Waltz — 14 frames, 8 hits on all enemies, Poison, heals the whole team, main target gets High Float
- **1–3:** opens the bottle; it is suddenly dark and calm
- **4–6:** first turn of the waltz, butterflies rise from her sleeves *(hold on 6)*
- **7–11:** dances from enemy to enemy, one pose each *(hits 1–7)*
- **12:** closes both sleeves; every butterfly flies upward at once *(hit 8, hold)*
- **13–14:** violet ones turn mint over the team, final curtsy

**Effects:** butterfly storm (8, loop), upward burst (6), mint butterflies landing on an ally (6).

---

## 10. Copy Eye Sensei

`copy_eye_sensei`. **Late again. Has already read how this ends.**

- **Silhouette:** tall slouch, one hand in the pocket, silver hair leaning to one side, face mask, a cloth band over one eye. An open book hides the rest.
- **Colors:** silver hair, slate-blue vest, navy mask and sleeves, orange paperback, one red eye that we see only in the Skill and the Ult. The iris is a tiny open book.
- **Prop:** the paperback, with a plain orange cover. He never stops reading while he attacks.

### Attack: Page Turner — 6 frames, 2 hits, one enemy, may cause Attack Down
1. Reads
2. Walks up reading
3. Lazy kick, eyes on the page *(hit 1)*
4. Turns the page
5. Bonks the target with the book *(hit 2, hold)*
6. Finds his line again

**Effects:** paper corner spark (4).

### Skill: Seen It Before — 10 frames, 3 hits, one enemy, strips 1 buff, Defense Down, applies High Float
- **1–3:** bookmark in, book away, lifts the band; the red eye opens *(hold on 3)*
- **4–5:** takes up the exact stance of the target, mirrored
- **6–7:** two strikes that beat it to its own move *(hits 1–2)*
- **8:** sweeping kick straight up *(hit 3, hold)*
- **9–10:** band down, book out

**Effects:** red eye glint (4), mirrored after-image (tinted body frames).

### Chase: Me Too — 8 frames, 2 hits, any launch → Low Float
Must work on a target that is high, low, lying or flying: keep his hands and feet near the middle of the cell.
- **1–2:** appears out of scattered pages, still reading
- **3–4:** raises one finger, palm strike *(hit 1)*
- **5:** half turn
- **6:** pops the target up with a heel *(hit 2, hold)*
- **7–8:** leaves in a swirl of pages

**Effects:** swirl of paper pages (6).

### Ult: Borrowed Thunder — 14 frames, 5 hits, one enemy, Silence, applies Knockback
- **1–2:** flips through the book, finds a page, shows it to us
- **3–6:** tears the page out; it crackles and folds itself around his hand *(hold on 6)*
- **7–8:** low sprint, light dragging over the ground *(code dashes)*
- **9–11:** palm of lightning on the target *(hits 1–4)*
- **12:** pushes through *(hit 5, hold)*
- **13–14:** page is ash; writes "give back" on his hand

**Effects:** crackling folded page around the hand (6, loop), ground sparks (4, loop), blue-white burst (6).

---

## 11. One Boom Wizard

`one_boom_wizard`. **Knows exactly one spell. It is a very good spell.** After the Ult she is Stunned and skips a turn.

- **Silhouette:** short, a pointed hat so wide it is half of her, short cape, staff with a big round top.
- **Colors:** brown bob, crimson dress, black hat and cape with gold trim, staff orb like a coal.
- **Prop:** a "days since last boom" sign pinned to the hat. It always says 0.

### Attack: Staff Bonk — 6 frames, 1 hit, one enemy
1. Points the staff grandly, nothing happens
2. Shakes it, listens to it
3. Runs up
4. Bonk *(hit 1, hold)*
5. Hat slides over her eyes
6. Pushes it up

**Effects:** two small stars and a puff of soot (4).

### Skill: Dramatic Speech — 10 frames, no hits, Attack Up and Shield on herself, Ult comes sooner
- **1–2:** clears her throat
- **3–5:** one hand over one eye, the other flung out
- **6–7:** stands on tiptoe, cape blowing in wind that is only there for her *(hold on 7)*
- **8:** thunder behind her, in the wrong moment
- **9–10:** peeks whether anybody watched

**Effects:** private wind lines (4, loop), swirl of embers (6).

### Chase: Runaway Spark — 8 frames, 2 hits, High Float → Knockback
- **1–2:** the staff goes off by itself, she hangs on
- **3–4:** flies up behind it *(hit 1)*
- **5:** panics, points it away
- **6:** spark shoots into the target and drives it back *(hit 2, hold)*
- **7–8:** lands on her seat, hat follows

**Effects:** fizzing spark (5, loop), small orange burst (4).

### Ult: The Only Spell I Know — 14 frames, 1 hit on all enemies, Burn, High Float on the main target, then she is Stunned
- **1–3:** draws a circle in the dust with the staff; the sky turns red
- **4–7:** arms wide, five glowing rings stack above the enemies, one per frame *(hold on 7)*
- **8:** breathes in; everything is silent and white
- **9–10:** boom *(hit 1 on 9, hold long)*
- **11:** blown back, hair and cape forward, happiest face in the game
- **12:** sways
- **13–14:** topples flat onto her face, one thumb up. In the game she then stands up and is Stunned: the usual stars circle her idle.

**Effects:** stacked magic rings (8; plain rings and ticks, no letters or stars), explosion as tall as the arena (8), smoke column (6, loop).

---

## 12. Gentle Tin Giant

`gentle_tin_giant`. **There is nobody inside the armor. There is a kitten, though.**

- **Silhouette:** the largest body of the roster: round barrel chest, tiny legs, small helmet with a horn and a tassel. Fill the cell's width, not its height; the idle is still 84 px tall.
- **Colors:** steel with a clear blue tint (the skins need it), dark gaps between the plates, two amber eye lights, red tassel.
- **Prop:** the kitten, brown and striped, looks out of a different gap in every clip. It is never in danger: he shields it with one hand whenever he is hit.
- **Hurt, knockback and KO:** the helmet comes off, and it is empty and dark inside. Funny, not scary.

### Attack: Careful Pat — 6 frames, 1 hit, one enemy, may cause Attack Down
1. Waves hello
2. Looks for a spot that won't hurt
3. Raises a flat hand
4. Pat; the ground dents *(hit 1, hold)*
5. Hands to his helmet: oh no
6. Bows an apology

**Effects:** round thud ring (4).

### Skill: Behind Me, Please — 10 frames, no hits, Taunt, Brace and Shield on himself
- **1–3:** puts the kitten inside, closes the chest plate, knocks twice
- **4–6:** spreads his arms, one heavy step forward
- **7:** plates click tighter one after another *(hold)*
- **8–10:** stands like a door

**Effects:** glint running over the armor (4), low dust (4).

### Chase: Soft Catch — 8 frames, 1 hit, Knockback → Knockdown
- **1–3:** runs with clanking steps, arms out like for a ball
- **4:** catches the flying target against his chest
- **5:** very pleased with himself
- **6:** trips; both go down, he on top *(hit 1, hold)*
- **7–8:** gets up, dusts the target off

**Effects:** dust burst (5), one lost screw (2).

### Ult: Chalk Circle Wall — 14 frames, no hits, whole team: Shield and Defense Up
- **1–4:** kneels, draws a wobbly circle with a piece of chalk, tongue-out concentration shown by the kitten
- **5–6:** adds a small cat face in the middle *(hold on 6)*
- **7:** both hands flat on it, light shoots along the line
- **8–10:** a wall of smooth blue stone rises before the team, cat ears on top *(Shields land on 9, hold on 10)*
- **11–14:** wall sinks into light around each ally, he claps the chalk off his hands

**Effects:** chalk circle lighting up (6), wall with cat ears rising (6), blue plate for each ally (5).

---

## 13. Bamboo Muzzle Demon

`bamboo_muzzle_demon`. **Naps in a box, hums instead of talking, kicks like a horse.** A little demon with small horns, nothing scary: no fangs, claws or blood.

- **Silhouette:** tiny girl with very long hair and two stubby horns, padded jacket with sleeves far too long, a short bamboo stick across the mouth like a flute on a ribbon.
- **Colors:** black hair that turns orange at the tips, pink jacket, green bamboo, pink fire.
- **Prop:** a wooden box with a door and backpack straps. She starts and ends moves in it.

### Attack: Tumble Kick — 6 frames, 2 hits, one enemy, applies Knockdown
1. Box door open, two eyes in the dark
2. Rolls out
3. Handstand kick *(hit 1)*
4. Whole body turns over
5. Heel comes down *(hit 2, hold)*
6. Sits, sleeves flapping

**Effects:** pink swirl (4).

### Skill: Cozy Flames — 10 frames, 2 hits, one enemy, Burn, Attack Up for the whole team
- **1–3:** rubs her sleeves together until they glow
- **4–5:** holds both out: a round pink flame *(hold on 5)*
- **6–7:** pushes it at the target *(hits 1–2, hold on 7)*
- **8:** sparks jump back to the friends *(Attack Up lands)*
- **9–10:** warms her own hands on what is left

**Effects:** round pink flame (6, loop), pink sparks over an ally (5).

### Chase: Box Jump — 8 frames, 2 hits, Low Float → Knockdown
- **1–2:** the box hops after the target by itself
- **3:** she pops out of the lid, up past the target *(hit 1)*
- **4–5:** grows heavy, sleeves wide, falls
- **6:** both feet, straight down *(hit 2, hold)*
- **7–8:** drops back into the box, lid closes

**Effects:** wood knock (3), ground crack (4).

### Ult: Moonlit Bonfire — 14 frames, 4 hits on all enemies, Burn, main target gets High Float
- **1–3:** comes out and stretches, a big moon rises, she grows to twice her height *(fill the cell)*
- **4–6:** hums, pink fire gathers around her feet *(hold on 6)*
- **7–9:** three stomps, fire runs along the ground *(hits 1–3)*
- **10:** throws both sleeves up, the bonfire leaps *(hit 4, hold)*
- **11–14:** shrinks again, yawns, crawls into the box

**Effects:** big moon backdrop (1), running ground fire (6, loop), pink bonfire column (6).

---

## 14. Hairpin Healer

`hairpin_healer`. **Says "no thank you" to every injury, and it works.**

- **Silhouette:** tall schoolgirl, long loose hair, big soft cardigan; six flower petals circle her head like a halo.
- **Colors:** orange-auburn hair, cream cardigan, grey skirt, blue petals. Her magic is a warm orange.
- **Prop:** two six-petal hairpins. The petals come off and fly as six helpers, each with a tiny face and its own mood. One is always late.

### Attack: Petal Dart — 6 frames, 2 hits, one enemy, applies Low Float
1. Touches a hairpin
2. Points at the target
3. First petal darts out *(hit 1)*
4. The late one hurries after it
5. Bumps the target from below *(hit 2, hold)*
6. Both back in her hair, she thanks them

**Effects:** flying petal with a trail (4, loop), orange ping (4).

### Skill: No Thank You — 10 frames, no hits, weakest ally: heal, removes 1 debuff, Shield
- **1–3:** both hands to the hairpins, eyes closed
- **4–5:** two petals fly to the ally and stretch an oval of light over it
- **6–7:** she shakes her head and pushes one palm out: no *(heal lands on 7, hold)*
- **8–10:** oval stays as a Shield, she breathes out, smiles

**Effects:** oval of orange light closing over an ally (6), scratches fading backward (4).

### Chase: Soft Landing — 8 frames, 2 hits, High Float → Low Float
- **1–2:** runs up, looking at the sky
- **3–4:** three petals make a triangle under the falling target
- **5:** target bumps on it *(hit 1)*
- **6:** and once more, lower *(hit 2, hold)*
- **7–8:** says sorry to it

**Effects:** triangle of light with petals at the corners (5).

### Ult: Six Petal Shelter — 14 frames, no hits, whole team: heal and Defense Up
- **1–3:** lets her hair down, all six petals line up and salute
- **4–6:** they shoot up and take their places; the late one squeezes in *(hold on 6)*
- **7–9:** a huge six-petal flower of light opens over the team like an umbrella
- **10:** both arms up, light rains down *(heal lands, hold)*
- **11–14:** flower folds, petals tumble back, she counts them: six

**Effects:** six-petal light umbrella opening (8), falling light (6, loop).

---

## 15. When a unit is drawn

1. Put the pack in `assets/sprites/Heroes/<Name>-84px/Normal/`, with `"unit": "<id>"` in its `manifest.json`, and import it. Its slot icons and portrait come from `tools/ui/draw_icons.py`. The unit keeps its stand-in while you work. Every step and command: [build log](../build-log/units.md).
2. In `src/shared/Data/Units.luau` replace the unit's `upcoming = true` with `joined = <the next number>`.

That line is the release: summons, exchange, shop, skins, odds, auction, check-in and the featured banner all pick the unit up. Before it goes live, look at three things:

- `Battle/MoveStaging.luau`: the unit is staged for a short borrowed clip. Set when it runs in, and where each effect plays.
- `Data/Cosmetics/Upcoming.luau`: its two skins follow the colors on the card. Correct a text that no longer fits.
- `lune run tests/run sprites` and `lune run tests/run upcoming`.
