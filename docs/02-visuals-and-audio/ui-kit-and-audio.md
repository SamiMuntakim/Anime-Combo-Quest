# Sub-Plan: UI Kit, Unit Cards & Audio Direction

> **Status:** Skeleton v0.1 · **Planning Wave:** Wave 2C  
> **Parent:** [02-visuals-and-audio/OVERVIEW.md](./OVERVIEW.md)  
> **Depends On:** [fight-screen.md](../01-gameplay/fight-screen.md), [menu-architecture-and-flows.md](../03-menus-and-shop/menu-architecture-and-flows.md)  
> **Feeds Into:** [fight-screen.md](../01-gameplay/fight-screen.md), [shop-catalog-and-pricing.md](../03-menus-and-shop/shop-catalog-and-pricing.md), [social-commerce-and-live-offers.md](../03-menus-and-shop/social-commerce-and-live-offers.md)

---

## 1. Purpose & Scope

**Owns:** The cohesive **pixel-anime UI visual system** (frames, buttons, typography, rarity colors, element/role/status/combo-state icon set, Unit Card design showing chase links at a glance, Store product thumbnails) AND the **Audio Direction** (hit impacts, combo pitch-escalation, summon fanfare, UI clicks, BGM, and sellable cosmetic finisher/kill sounds).  
**Does NOT own:** Screen navigation topology ([menu-architecture-and-flows.md](../03-menus-and-shop/menu-architecture-and-flows.md)) or SKU pricing ([shop-catalog-and-pricing.md](../03-menus-and-shop/shop-catalog-and-pricing.md)).

---

## 2. Locked Foundations

- **Unit Card Clarity (`GAME_DESIGN.md` P2 & §5.12):** Every unit fits on **one card** displaying portrait, rarity frame, element icon, role icon, level/awakening, AND its **chase link with clear icon + arrow** (e.g., `High Float ↑ → Knockdown ↓`). When building a team, units whose chases connect MUST visibly light up / draw link lines!
- **Store Thumbnail Requirement (`PLATFORM_TOOLS.md` §3):** Every Pass, Product, Skin, and Bundle needs a sharp, readable custom icon so Roblox features them on Home & Search.
- **Audio as High-Value Cosmetic (`CASE_STUDIES.md` — *Blue Lock: Rivals*, *TSB*, *JJS*):** Custom **Finisher / Combo-Milestone Sounds & Callouts** (35–149 R) are ultra-cheap to produce, universally noticed in PvP/Hub/Battles, and 100% fair for young audiences!
- **Phone Legibility:** Minimum tap target size `≥ 44×44 pt` equivalent; high-contrast numbers; zero tiny paragraph walls.

---

## 3. Structured Gaps to Fill

### 3.1 Pixel-Anime UI Style Guide *(TBD)*
- [ ] **Color Tokens:** Primary dark slate/navy panel backdrop, highlight accent, currency colors, and **exact Rarity palette** (`RARE`, `EPIC`, `LEGENDARY`, `MYTHIC` — never reuse Rarity colors for Elements without distinct icon shapes for colorblind clarity!).
- [ ] **Typography Hierarchy:** Pixel display font (combo counter, headers, damage pops) + ultra-legible clean sans/pixel-hybrid font (skill text, prices, odds tables — Roblox odds must be effortlessly readable!).
- [ ] **9-Slice Component Kit:** Panel frame, Primary CTA button, Secondary button, Price button (Robux icon + live fetched price), Close `X`, Tab bar, Badge pill, Progress bar.

### 3.2 Canonical Iconography Sheet (Single Atlas!) *(TBD)*
Batch all icons onto one crisp pixel-icon sheet:
- [ ] **4 Combo State Icons** (unmistakable directional silhouettes!):
  - `HIGH_FLOAT`: tall upward double-arrow / launch icon
  - `LOW_FLOAT`: short upward pop arrow
  - `KNOCKDOWN`: downward slam arrow
  - `KNOCKBACK`: horizontal blast-away arrow
- [ ] **5 Element Icons** (`FIRE`, `WIND`, `WATER`, `LIGHT`, `DARK`)
- [ ] **4 Role Icons** (`TANK` shield, `DPS` crossed blades, `SUPPORT` star/eye, `HEALER` lotus/cross)
- [ ] **11 Status Effect + Special Icons** (`BURN`, `POISON`, `STUN`, `SILENCE`, `ATTACK_DOWN`, `DEFENSE_DOWN`, `SHIELD`, `ATTACK_UP`, `DEFENSE_UP`, `REGEN`, `COUNTERATTACK`, plus `TAUNT`, `GUARD`, `SUPER_ARMOR`)
- [ ] **Currency & Navigation Icons** (Gold, Free Gems, Paid Gems/Tokens, XP, Ore, Tickets, Shop, Summon, Team, Quests, Hub, Gift).

### 3.3 The Unit Card & Chase-Link Visual Spec *(TBD)*
- [ ] **Compact Tile Variant** (used in Roster Grid & Team Slots): Portrait, Element badge, Role badge, Level, Rarity border, mini Chase icon pair (`↑ → ↓`).
- [ ] **Full Inspector Card Variant** (used on Tap/Inspect & Summon Reveal): Animated pixel sprite preview, 7 stats, 5-part kit tabs/rows, **highlighted Chase Link diagram**, Skins switcher tab, Upgrade/Awaken buttons.

### 3.4 Audio — made, not yet uploaded
Every sound and song is synthesized by our own scripts, so all of it is ours. Sami approved 40 sounds and the songs `plaza`, `summon`, `battle`, `boss`, `pvp`, `victory` and `defeat` on 2026-12-23, from a web page; they have not been heard in the game yet. **Nobody has listened to the other 14 sounds and 17 songs**, which came with the ten worlds and are in an older style. Levels, clicks, lengths, spectra and what survives a phone speaker are measured; taste isn't. Next: upload ([checklist](../06-production-and-launch/studio-checklist.md)).

**Palette: a modern hero shooter** (think of the headshot in Overwatch or Valorant). Hard metal ticks, crunch packed into the first instant, clean glass bells, synth bass, and deep drops with a hole of near silence before them. Fight sounds are damage, not melody: only `chase`, `ko` and rewards carry notes, and those keep to C major / A minor like the songs. Quick ones are dry because dozens play in one chain. `tools/sound/synth.py` holds the shared parts. *Tried and rejected: a night festival, jazz.*

**Songs** (`tools/sound/songs.py` holds the notes of the seven approved ones and `make_music.py` plays them; `world_songs.py` and `worlds.py` hold the rest, for `make_world_music.py`; all go into `assets/sounds/music/*.ogg`; ids go in `src/client/UI/SongIds.luau`). 24 songs, 12 MB, none over 0.75 MB:

| Song | Where | Length | Feel |
|---|---|---|---|
| `plaza` | Town and every menu | 77 s | C major, 100 bpm: soft plucks and bells over a warm bass |
| `festival` | The same while an event's stages are open | 62 s | An early version of the town's tune in D, 124 bpm, festival drums and a whistle |
| `summon` | Summon screen | 38 s | 100 bpm: glass and a slow pulse, so the reveals stand out |
| `battle` | Waves, dummy, prologue; any world whose song isn't uploaded | 51 s | A minor, 150 bpm: a riff over a pumping bass, then a big chorus |
| `harbor` | Chapter 1 | 53 s | G major, 6/8 shanty: accordion, fiddle, stamping crew |
| `village` | Chapter 2 | 71 s | B minor, 108 bpm swung: koto and plucks on tiptoe, bamboo flute |
| `court` | Chapter 3 | 63 s | F minor, 92 bpm: tolling bells, choir, organ |
| `railway` | Chapter 4 | 53 s | C minor, 144 bpm: brushes like wheels, clarinet, a whistle |
| `academy` | Chapter 5 | 58 s | E flat minor waltz, 150 bpm: music box, theremin, ticking |
| `rampart` | Chapter 6 | 67 s | G minor, 100 bpm: war drums, horns, wide strings |
| `city` | Chapter 7 | 58 s | B flat major, 132 bpm: trumpets over a rock band |
| `tournament` | Chapter 8 | 60 s | F sharp minor, 160 bpm: guitar, claps, climbing lead |
| `keep` | Chapter 9 | 64 s | C sharp minor, slow heavy 6/8: horns, choir, low guitar |
| `blank` | Chapter 10 | 69 s | D major, 112 bpm: one piano and a pencil, then everybody |
| `boss` | Bosses of chapters 1 to 5, events and waves | 41 s | A minor with a wrong note (Bb), 140 bpm at half speed: heavy, grinding |
| `boss_hard` | Bosses of chapters 6 to 9 and stage 5 of chapter 10 | 55 s | B minor, 176 bpm |
| `boss_editor` | The Editor (`s10-10`, `h10-10`) | 65 s | D minor, 148 bpm: tidy harpsichord, then all of it |
| `event` | Event stages without a boss | 53 s | E major, 144 bpm street party |
| `raid` | Raids | 64 s | B flat minor, 150 bpm: stamps, horns, choir |
| `pvp` | The Arena | 45 s | A minor, 172 bpm: fast breaks |
| `scene_soft`, `scene_tense` | Story scenes | 51 s, 53 s | F major, 76 bpm; C minor, 72 bpm |
| `victory`, `defeat` | Once, after a battle; then the town's song | 7 to 8 s | |

- **The Chain** is a tune of five notes (sol do mi re sol). It is whole in `blank`, `scene_soft` and the `chapter` sound, and dark in `boss_editor`, which ends on the tune of `blank`.
- `src/client/UI/Music.luau` plays one song at a time and crossfades. `Music.forStage(stageId, boss)` picks a battle's song; the tables at the top say what plays where. It follows the `music` setting, whose slider appears in Settings once a song has an id.
- While an id is 0, the song named in `standIn` plays there (`harbor` → `battle`, `boss_editor` → `boss_hard` → `boss`). Without any, it is silence, and the short `victory` / `defeat` sounds play after a battle.
- `Music.duck()` makes the music quiet and returns the function that ends that. `Music.scene("soft" | "tense")` does the same with a scene's own song: whatever the game asks for meanwhile waits until the scene is over. The song it cut off goes on from where it stopped.

**Sounds** (`tools/sound/make_sounds.py`, and `make_story_sounds.py` for story scenes, chapter 3 on and the bigger rewards → `assets/sounds/*.wav`; ids and volumes in `src/client/Battle/SoundIds.luau`). While an id is 0, a sound that ships with Roblox stands in.
- Battle: `hit`, `heavy`, `crit`, `launch`, `slam`, `blast`, `dash`, `ult`, `burn`, `poison`, `heal`, `shield`, `dodge`, `ko`, `chase`, `victory`, `defeat`; from chapter 3 on `phase` (a boss changes), `freeze`, `shatter`, `mark`, `sleep`, `field` (the place's rule acts), `revive`. Hits climb in pitch with the combo; `chase` goes one step up a five-note scale for every link of the chain.
- What stops somebody re-uses those (`Player.hearStop`): a low `mark` for STUN, SILENCE, CHARM and the turn a stun takes, a high `shield` for IMMUNE, `shatter` for a broken shield, a low `chase` for a counter. Buffs and landing burns stay silent.
- Ults: `ult` when the move starts, then one blow by kind of damage: `ult_slash`, `ult_blast`, `ult_smash`, or `ult_aura` for Ults that protect. `src/client/Battle/UltSounds.luau` says whose is which. Each file has a wind-up; `lead` in `SoundIds` is how long, and the game starts it early so that the blow lands on the last hit, at any battle speed.
- Menus: `tap`, `back`, `tab`, `confirm`, `error`, `claim`, `coins`, `purchase`, `levelup`, `upgrade`; for bigger moments `levelcap`, `breakthrough` (gear past its limit), `awaken`, `chapter` (a whole chapter done).
- Results: the stars ring, then `coins` for each reward (five at most), then `levelup`, all within about 1.5 seconds; the buttons don't wait. The BOSS FIGHT plate comes in with `phase`.
- Story scenes: `scene` (one opens), `page` (it turns), `talk` (a few letters).
- Summon: `charge` (until the light breaks), then `reveal_rare`, `reveal_epic`, `reveal_legendary`, `reveal_mythic`, each longer and fuller.
- Finishers for sale: `finisher_fanfare`, `finisher_boom`, `finisher_power`, `finisher_chimes`.
- The same sound can't start twice within 0.03 s, and at most four copies ring at once.

`python tools/sound/check_sounds.py` prints the measurements and fails on anything broken: sounds peak at −1.4 dB, songs sit near −15.5 LUFS, nothing loses more than 10 dB on a phone. Its `game` column is the loudness at the volume in the id table: that is the mix, so change volumes by it. Loops have no jump at the seam. From the notes of `world_songs.py`: the tune is in the chord on at least 85% of strong beats, never rubs against it on a long note, never repeats a note more than four times, and no two songs, nor any of a short list of well-known old tunes, begin alike. That list is short: whether a tune reminds somebody of a song they know is for people to hear.

---

## 4. Cross-Plan Interfaces

- **Consumes from `fight-screen.md` & `menu-architecture-and-flows.md`:** Complete list of screens, HUD widgets, and modals needing components.
- **Outputs to `shop-catalog-and-pricing.md`:** Store icon production template + previewable cosmetic audio/effect slots.

---

## 5. Open Questions

- [ ] Pure pixel font everywhere vs. pixel display font + clean rounded sans (e.g., Gotham/Fredoka/BuilderSans) for small stats/odds on phones? *(Hybrid is vastly more readable on small mobile screens!)*
- [ ] Should we include a subtle colorblind-friendly icon shape distinction on every element advantage arrow (`▲` green / `▼` red)? *(Yes — zero cost, big UX win.)*

---

## 6. Planning Definition of Done

- [ ] Color tokens, typography scale, and 9-slice UI component checklist finalized.
- [ ] Complete icon sheet inventory locked (Combo states, Elements, Roles, Statuses, Currencies).
- [ ] Unit Card compact & full specs reviewed for phone readability.
- [x] SFX + BGM cue list mapped to combat/summon/UI hooks (§3.4).
