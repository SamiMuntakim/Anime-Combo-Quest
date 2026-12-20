# Sub-Plan: Menu Architecture & Navigation Flows

> **Status:** Skeleton v0.1 · **Planning Wave:** Wave 2C  
> **Parent:** [03-menus-and-shop/OVERVIEW.md](./OVERVIEW.md)  
> **Depends On:** [01-gameplay/OVERVIEW.md](../01-gameplay/OVERVIEW.md), [shop-catalog-and-pricing.md](./shop-catalog-and-pricing.md), [environments-and-hub.md](../02-visuals-and-audio/environments-and-hub.md)  
> **Feeds Into:** [ui-kit-and-audio.md](../02-visuals-and-audio/ui-kit-and-audio.md), [analytics-and-growth.md](../06-production-and-launch/analytics-and-growth.md)

---

## 1. Purpose & Scope

**Owns:** The complete **information architecture, screen map, Lobby/Hub HUD layout, Team Builder UX (making chase-chain synergy effortless!), Unit/Gear/Pet management screens, Quest Drawer, and mobile-first navigation rules** (≤ 3 taps from wanting to doing/owning).  
**Does NOT own:** Fight Screen combat HUD ([fight-screen.md](../01-gameplay/fight-screen.md)), graphic styling/fonts ([ui-kit-and-audio.md](../02-visuals-and-audio/ui-kit-and-audio.md)), or store SKU pricing ([shop-catalog-and-pricing.md](./shop-catalog-and-pricing.md)).

---

## 2. Locked Foundations

- **3-Tap Phone Rule (`PLAYBOOK.md` Launch Checklist):** Any core action (Enter Battle, Edit Team, Summon, Buy a Shop Item, Claim Quest) MUST take **≤ 3 taps** on a phone screen.
- **Currency Counter `+` Button (`PLAYBOOK.md` Step 3 & `Y4`/`Y7`):** Every currency pill in the top bar has a clean `+` shortcut to its relevant acquisition/shop view (zero intrusive pop-ups, instant voluntary access).
- **Always-Visible Shop Button + Roblox Native Shop Icon:** Persistent unobtrusive Shop icon in Hub HUD + Roblox's native Shop icon enabled in Creator Hub.
- **Zero-Clutter Mobile HUD:** Keep Hub HUD lean so the 3D/2.5D Social Hub, player avatar, and follower pixel units remain the star of the screen.
- **Visual Chase-Link Highlighting (`GAME_DESIGN.md` §5.12):** On the Team Builder screen, units whose chase triggers match another slotted unit's applied combo state MUST visually connect with glowing arrows/badges AND show the team's **"Max Chain Preview (e.g., 4-Chase · 16 HITS!)"**!

---

## 3. Structured Gaps to Fill

### 3.1 Master Screen & Navigation Graph *(TBD)*
Map every top-level screen and modal (confirming zero deep nested mazes):
- [ ] **Hub HUD (Always On outside combat):**
  - *Top-Left:* Player Profile / Rank / VIP Badge / Settings.
  - *Top-Right:* Currency Strip (Gold, Free Gems `+`, Paid Gems `+` if applicable).
  - *Left Rail (Compact):* Active Story Quest Tracker (1-tap jump to next stage/action!), Daily Quests badge, Codes / Inbox / Daily Check-In.
  - *Bottom / Right Dock:* **PLAY** (primary big CTA → Mode Selector), **TEAM**, **UNITS / GEAR**, **SUMMON**, **SHOP**, **ARENA** (Update 1), **INDEX / COLLECTION**.
- [ ] **Mode Selector Modal:** Story Chapters (with star progress & 1-tap Next Stage), Infinite Waves (best wave + checkpoint select), Async PvP Arena (Update 1), Raids (Update 2).
- [ ] **Team Builder Screen (Signature UX!):**
  - 4 numbered turn-order slots (`Slot 1 → 2 → 3 → 4`) with drag/tap-to-swap.
  - Live **Chain Visualizer Strip** below the 4 slots showing which starters trigger which chasers (`Unit 1 [High Float] → Unit 2 [Knockdown] → Unit 3 [Knockback] → Unit 4 [Low Float] → Unit 1!`).
  - **"Auto-Build Best Chain"** helper button for casual players!
  - Saved Loadout Presets (e.g., 2 free presets + expandable loadout slots).
  - Live preview of active Pet slot (Update 1) & Showcase Hub Follower selector.
- [ ] **Units & Gear Inventory Screens:** Filter/sort by Rarity, Element, Role, **Combo State Trigger / Applier** (crucial filter for chain building!). Inline Level Up, Awaken, Gear Equip (free swap!), and **Skins Preview tab** (with contextual `"View Skin"` link directly to Shop!).
- [ ] **Quest & Daily Check-In Drawer:** Tabs for Main / Daily / Weekly / Achievements / Season Pass (Phase 4) with `"Claim All"` button.
- [ ] **Settings & Accessibility Modal:** Music/SFX sliders, VFX Quality (Low/Med/High for phones), Auto-Skip Animations default, **Refuse Gift Requests toggle** (`MECHANICS_CATALOG.md` #15), Redeem Code box.

### 3.2 Contextual Shop Entry Points (No Pop-Up Spam!) *(TBD)*
List every organic, player-initiated entry point into the Shop (per `PLAYBOOK.md` Step 3):
| Screen / Location | Contextual Trigger | What Opens |
|---|---|---|
| Hub HUD | Persistent `Shop` button + Roblox native Shop icon | Main Shop tabs |
| Currency Bar | `+` next to currency | Relevant currency / bundle / direct-shelf view |
| Unit Inspector → Skins tab | Tapping an unowned Skin | Live animated preview on player's own unit + `"View Item"` |
| Team Builder → Loadouts / Bag full | Tapping locked extra preset or bag cap indicator | Storage / Slot expansion card |
| Victory Screen (First Win Only) | Quiet glowing Starter Pack badge (NOT forced modal!) | Starter Pack detail card |
| Hub Walk-Path Pedestals | Walking past Skin/Starter pedestals | Same preview modal as HUD |

### 3.3 Mobile Safe-Area & Tap-Budget Verification Table *(TBD)*
- [ ] Measure tap count for top 8 player tasks on phone (Target: all ≤ 3 taps).
- [ ] Define Roblox Topbar / CoreGui safe insets + controller/gamepad cursor navigation support (if console supported later).

---

## 4. Cross-Plan Interfaces

- **Consumes from `quests-and-onboarding.md`:** Guided highlight anchors for FTUE arrows + progressive locked-button states (hide vs. lock-badge endgame buttons during Session 1 so new players aren't overwhelmed!).
- **Consumes from `summon-and-acquisition.md` & `shop-catalog-and-pricing.md`:** Exact Shop tabs, Summon banner screen, and Restricted-Region Direct Shelf layout.
- **Outputs to `ui-kit-and-audio.md`:** Complete list of screens, modals, tabs, and interactive widgets needing pixel UI assets.

---

## 5. Open Questions

- [ ] During Session 1 (Stages 1–5), should locked features (Arena, Awakening, Auction House) be **hidden completely** until unlocked (cleaner, less confusing on phones) rather than grayed out with padlocks? *(Strongly recommend hiding until 1 stage before unlock!)*
- [ ] Should "Test This Team on Training Dummy" be a 1-tap button right inside the Team Builder screen? *(Huge usability win for discovering chase chains!)*

---

## 6. Planning Definition of Done

- [ ] Full screen flow diagram drawn covering every MVP and Update 1 screen.
- [ ] Team Builder Chase-Link Visualizer UX fully specified (including combo-state filter and Auto-Build Chain button).
- [ ] Tap-count table verified at ≤ 3 taps for every core flow on mobile.
- [ ] All contextual shop entry points verified free of join/loss pop-ups.
