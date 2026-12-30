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

## 2. The Hub and the Screen Graph — built

**The hub shows as few buttons as it can:** the big row (HEROES, SUMMON, SHOP and PLAY), what waits for the player on the left (Quests, Inbox), one **Menu** at the top right (Check-in, Season, Pets, Auction, Best, Settings and the emotes; it wears a red dot when something in it is waiting), and one line at the top left that always says what to do next and goes there. Events, raids and every other mode are behind PLAY, so the town stays visible.

```text
Hub ─┬─ PLAY ──────► Stages ─┬─ tab STORY: map ─┬─ world's name ► WORLDS (all ten: stars, locks, chests)
     │                       │                  ├─ SCENES (story log)   NORMAL / HARD
     │                       │                  └─ FIGHT ► Battle
     │                       ├─ tab WAVES, tab EVENT (while its stages are open)
     │                       └─ ALL MODES ► Modes
     ├─ Modes ─────► Events, Infinite Waves, Combo Trials, Hard Mode, Hero Stories, Arena, Raids, The Margins, and the next locked one; the Codex as a row below
     ├─ TEAM, UNITS (► GEAR BAG ► SET), SUMMON, SHOP
     ├─ Quests, Inbox
     ├─ Menu ► Check-in, Season, Pets, Auction, Best, Settings (► Codes)
     └─ the player's plate ► Profile
Battle ► (scene ► CHAPTER COMPLETE) ► results ─┬─ NEXT STAGE (the next battle)
                                               ├─ NEXT WORLD (its map) after a chapter's last boss
                                               ├─ NEW: ... SHOW ME, if the win opened something
                                               └─ AGAIN, REPEAT, TEAM, HOME
```

- **Back is one tap everywhere:** the arrow at the top left, B or Backspace. It closes the top window first. The history never holds the same screen twice in a row (`Router.replace`).
- **PLAY** opens the first story stage that isn't won; after the last one, the furthest wave.
- **Red dot** = something can be collected or done now (`App/Ready.luau`). Units shows it only for the active team, or nearly every unit would wear one. Modes wears the dots of Event, Arena and Raid.
- **NEW tag** = never visited (`App/Unlocks.luau`), one at a time.
- **Locked features** are hidden. Two places give one away: the Modes page shows the next mode, and the map puts a pink picture on the stage that opens something. A feature that is switched off is never shown or promised.
- **The `+` next to Gold and Gems** opens a guide to earning them, never the shop.
- **Long lists:** units have one button for filters and order, pets SHOW and SORT, looks ALL / MINE / TO GET with the player's own first, gear a kind and a set (the set window explains every bonus), the auction one Filter button.

---

## 3. Signature Screen: Team Builder UX (Priority #2 After Fight Screen!)

Since Auto handles execution, **Team Builder is where players make meaningful decisions every session**:
- **4 Numbered Slots (`1 → 2 → 3 → 4`):** **Tap-to-swap** as primary phone interaction (drag optional).
- **Live Shared-Logic Chase Visualizer Strip:** Calls the exact same pure `previewChain()` engine function as `BattleSim` / Auto AI—showing the team's expected Auto opening action, glowing chase arrows, and hit count!
- **One-Tap `"Test Team"` Button:** Launches the authoritative Combo Training Dummy right from Team Builder for instant feedback.
- **`"Build a Chain"` Helper:** Suggests a compatible chain formation from owned units while preserving sustain where possible (helps casuals without solving every strategic nuance).
- **Saved Loadouts:** **6 free presets.** Never sell extra active combat slots!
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
| Continue Story | `Play` → `Fight` | **2** |
| Another world | `Play` → world's name → world | **3** |
| Infinite Waves | `Play` → `Waves` → `Fight` | **3** |
| Combo Trial | `Modes` → `Combo Trials` → `Start` | **3** |
| Run in The Margins | `Modes` → `The Margins` → `Start` | **3** |
| Hero Story | `Modes` → `Hero Stories` → `Next: ...` | **3** |
| Arena | `Modes` → `Arena` → `Fight` | **3** |
| Raid | `Modes` → `Raids` → `Open` or `Join` | **3** |
| Hard Mode | `Modes` → `Hard Mode` → `Fight` | **3** |
| Event stage | `Event` → `Fight` | **2** |
| Edit Formation | `Team` → `Select Unit` → `Select Slot` | **3** |
| Summon | `Summon` → `Pull` | **2** |
| Claim Quests | `Quests` → `Claim All` | **2** |
| Upgrade Unit | `Units` → `Unit` → `Level Up` | **3** |
| Equip Suggested Gear | `Units` → `Gear` → `Equip Best` | **3** |
| Test Team | `Team` → `Test Team` | **2** |
| Hatch a pet | `Pets` → `Pet Den` → `Hatch` | **3** |
| View Purchase | `Shop` → `Item` → `Roblox Prompt` | **3** |

---

## 6. Planning Definition of Done (`M2–M3`)
- [ ] All routes above verified at ≤ 3 taps on physical phones with safe-area notch clearance.
- [ ] Team Builder Chase Strip verified identical to `BattleSim.previewChain()`.
- [ ] Confirmed Gold/Gem `+` buttons open earning guides and zero `M5` screens leak into `M3` UI.
