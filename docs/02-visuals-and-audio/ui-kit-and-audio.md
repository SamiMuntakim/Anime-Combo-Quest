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

### 3.4 Audio Design & Cosmetic Sound Hooks *(TBD)*
- [ ] **Combat SFX Kit:** Light hit, Heavy hit, Slash, Energy beam, Crit ping, Glancing thud, Super Armor clang, Heal chime, Shield block.
- [ ] **Combo Escalation Audio:** Musical pitch-climbing hit ticks during chains + special sting at **10 HITS** and **20 HITS**!
- [ ] **Summon Audio:** Build-up tension swell + distinct rarity reveal stings (`Rare` clean → `Mythic` dramatic anime chord).
- [ ] **BGM Tracks (3–4 loops max for MVP):** Social Hub (upbeat anime town), Normal Battle (energetic), Boss / PvP Battle (intense), Victory jingle.
- [ ] **Cosmetic Audio SKUs (Phase 2–3):** Custom Combo-Finisher / Victory SFX packs (35–99 R, previewable right in the Shop!).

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
- [ ] SFX + BGM cue list locked and mapped to combat/summon/UI hooks.
