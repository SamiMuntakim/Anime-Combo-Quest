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
Every sound and song is synthesized by our own scripts, so all of it is ours. Sami approved the whole set on 2026-12-23, from a web page; it has not been heard in the game yet. Levels, clicks, lengths, spectra and what survives a phone speaker are measured; taste isn't. Next: upload ([checklist](../06-production-and-launch/studio-checklist.md)).

**Palette: a modern hero shooter** (think of the headshot in Overwatch or Valorant). Hard metal ticks, crunch packed into the first instant, clean glass bells, synth bass, and deep drops with a hole of near silence before them. Fight sounds are damage, not melody: only `chase`, `ko` and rewards carry notes, and those keep to C major / A minor like the songs. Quick ones are dry because dozens play in one chain. `tools/sound/synth.py` holds the shared parts. *Tried and rejected: a night festival, jazz.*

**Songs** (`tools/sound/songs.py` holds the notes, `make_music.py` plays them into `assets/sounds/music/*.ogg`; ids go in `src/client/UI/SongIds.luau`):

| Song | Where | Length | Feel |
|---|---|---|---|
| `plaza` | Town and every menu | 77 s loop | C major, 100 bpm: soft plucks and bells over a warm bass |
| `summon` | Summon screen | 38 s loop | 100 bpm: glass and a slow pulse, so the reveals stand out |
| `battle` | Story, waves, events, dummy | 51 s loop | A minor, 150 bpm: a riff over a pumping bass, then a big chorus |
| `boss` | Boss stages and raids | 41 s loop | A minor with a wrong note (Bb), 140 bpm at half speed: heavy, grinding |
| `pvp` | The Arena | 45 s loop | A minor, 172 bpm: fast breaks |
| `victory`, `defeat` | Once, after a battle; then the town's song | 7 to 8 s | |

- `src/client/UI/Music.luau` plays one song at a time and crossfades. `SCREENS` and `BATTLES` say what plays where. It follows the `music` setting, whose slider appears in Settings once a song has an id. `Music.duck()` makes it quiet and returns the function that ends that (the Mythic cutscene uses it).
- While an id is 0, that song is silence, and the short `victory` / `defeat` sounds play after a battle.

**Sounds** (`tools/sound/make_sounds.py` → `assets/sounds/*.wav`; ids and volumes in `src/client/Battle/SoundIds.luau`). While an id is 0, a sound that ships with Roblox stands in.
- Battle: `hit`, `heavy`, `crit`, `launch`, `slam`, `blast`, `dash`, `ult`, `burn`, `poison`, `heal`, `shield`, `dodge`, `ko`, `chase`, `victory`, `defeat`. Hits climb in pitch with the combo; `chase` goes one step up a five-note scale for every link of the chain.
- Ults: `ult` when the move starts, then one blow by kind of damage: `ult_slash`, `ult_blast`, `ult_smash`, or `ult_aura` for Ults that protect. `src/client/Battle/UltSounds.luau` says whose is which. Each file has a wind-up; `lead` in `SoundIds` is how long, and the game starts it early so that the blow lands on the last hit, at any battle speed.
- Menus: `tap`, `back`, `tab`, `confirm`, `error`, `claim`, `coins`, `purchase`, `levelup`, `upgrade`.
- Summon: `charge` (until the light breaks), then `reveal_rare`, `reveal_epic`, `reveal_legendary`, `reveal_mythic`, each longer and fuller.
- Finishers for sale: `finisher_fanfare`, `finisher_boom`, `finisher_power`, `finisher_chimes`.
- The same sound can't start twice within 0.03 s, and at most four copies ring at once.

`python tools/sound/check_sounds.py` prints the measurements and fails on anything broken: sounds peak at −1.4 dB, songs sit near −15.5 LUFS, nothing loses more than 10 dB on a phone. Its `game` column is the loudness at the volume in the id table: that is the mix, so change volumes by it. Loops have no jump at the seam.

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
