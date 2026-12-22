# Sub-Plan: Menu Architecture & Navigation Flows

> **Status:** Draft v0.3 (**Active MVP · `M2–M3`** — Aligned with `GAME_DESIGN.md` v0.8 + Astra Review)  
> **Built (2026-12-22), not yet run in Studio.** `src/client/{App,Screens,UI}`. Music and effects quality have no control yet: there are no songs and no lighter effects. The code decides where it differs from this page.  
> **Parent:** [03-menus-and-shop/OVERVIEW.md](./OVERVIEW.md)  
> **Depends On:** [01-gameplay/OVERVIEW.md](../01-gameplay/OVERVIEW.md), [shop-catalog-and-pricing.md](./shop-catalog-and-pricing.md), [environments-and-hub.md](../02-visuals-and-audio/environments-and-hub.md)  
> **Feeds Into:** [ui-kit-and-audio.md](../02-visuals-and-audio/ui-kit-and-audio.md), [analytics-and-growth.md](../06-production-and-launch/analytics-and-growth.md)

---

## 1. Purpose & Scope

**Owns:** Non-combat mobile-first screen graph, 4-destination Hub HUD, Team Builder UX (second most polished screen in the game after combat!), Unit/Gear inventory & filtering, Quest Drawer, Settings, and the 3-tap audit.

---

## 2. Lean Mobile HUD & Screen Graph

- **4 Primary Hub HUD Destinations ONLY:** **Play**, **Team** *(houses Roster, Gear & Presets)*, **Summon**, **Shop** — plus **1 active contextual Quest objective** pill and **2 permanent currency counters (`Gold`, `Gems`)**. Keeps the compact Hub visible instead of burying phones in buttons!
- **Currency Counter `+` Behavior (Option A Clean Separation!):** Tapping `+` next to **Gold** or **Gems** opens their **in-game earning guide** (Story, Waves, Daily/Weekly Quests)—**NEVER** a cash shop redirect! Paid items show direct live Robux prices inside Shop/Previews.
- **Hide Unreleased & Locked Features:** Hide locked MVP features until **1 progression step before unlock** (single clean teaser); hide unreleased `M4–M5` modes (Pets, Arena, Raids, Seasons, Auction House) **completely**!
- **Mode Selector (`Play`):** Defaults to next available Story stage (remembers previous mode for Wave farmers); Story & Infinite Waves sit in the same clean panel.

---

## 3. Signature Screen: Team Builder UX (Priority #2 After Fight Screen!)

Since Auto handles execution, **Team Builder is where players make meaningful decisions every session**:
- **4 Numbered Slots (`1 → 2 → 3 → 4`):** **Tap-to-swap** as primary phone interaction (drag optional).
- **Live Shared-Logic Chase Visualizer Strip:** Calls the exact same pure `previewChain()` engine function as `BattleSim` / Auto AI—showing the team's expected Auto opening action, glowing chase arrows, and hit count!
- **One-Tap `"Test Team"` Button:** Launches the authoritative Combo Training Dummy right from Team Builder for instant feedback.
- **`"Build a Chain"` Helper:** Suggests a compatible chain formation from owned units while preserving sustain where possible (helps casuals without solving every strategic nuance).
- **Saved Loadouts:** **3 free presets** (plus a single optional `+3` Presets Pass `99 R` in `M4`). Never sell extra active combat slots!
- **Roster Filtering (Reconciled with v0.8 — No Roles!):** Filter/sort by **Applies Combo State**, **Chases Combo State**, **Top D–S Stat Grade (`HP / ATK / DEF / Crit`)**, **Element**, and **Rarity**.

---

## 4. Quest Drawer, Settings & Voluntary Shop Entry Points

- **Quest Drawer:** Tabs for Main, Daily, Weekly, Achievements + idempotent **`Claim All`** button with reward summary.
- **Settings (Never Monetized!):** Music, SFX, Impact sliders; VFX Quality (`Low/Med/High`); **Reduced Motion**; Auto-play & Free Skip-Summary defaults; Gift Preferences (`M4`); Code Redeem.
- **Voluntary Shop Entry Points (Zero Pop-Up Spam!):** Persistent HUD `Shop` button, Roblox native Shop icon, Unit Inspector → Skins preview tab, Hub Showcase Pedestal interaction (NEVER auto-opening on proximity!), quiet post-first-victory Starter badge, and locked Preset slot (`M4`).

---

## 5. Three-Tap Phone Audit (`M2–M3` Exit Check)

*(Mandatory Roblox purchase confirmations and deliberate safety prompts stay intact even if they add system taps.)*

| Core Task | Route | Game-UI Taps |
|---|---|---:|
| Continue Story | `Play` → `Next Stage` | **2** |
| Edit Formation | `Team` → `Select Unit` → `Select Slot` | **3** |
| Summon | `Summon` → `Pull` | **2** |
| Claim Quests | `Quest Pill` → `Claim All` | **2** |
| Upgrade Unit | `Team` → `Unit` → `Level (+1/+5/Max)` | **3** |
| Equip Suggested Gear | `Team` → `Unit` → `Equip Best` | **3** |
| Test Team | `Team` → `Test Team` | **2** |
| View Purchase | `Shop` → `Item` → `Roblox Prompt` | **3** |

---

## 6. Planning Definition of Done (`M2–M3`)
- [ ] All 8 routes above verified at ≤ 3 taps on physical phones with safe-area notch clearance.
- [ ] Team Builder Chase Strip verified identical to `BattleSim.previewChain()`.
- [ ] Confirmed Gold/Gem `+` buttons open earning guides and zero `M5` screens leak into `M3` UI.
