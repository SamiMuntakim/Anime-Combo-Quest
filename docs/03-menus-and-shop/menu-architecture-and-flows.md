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

**The hub shows as few buttons as it can:** the big row (HEROES, SUMMON, SHOP and PLAY), Quests, Pets, Bag (everything the player owns: tabs GEAR, ITEMS, PETS, LOOKS) and Auction on the left, **Emotes** at the bottom left, **Settings** and one **Menu** at the top right (Inbox, Check-in, Season, Top Players and Codes; it wears a red dot when something in it is waiting), and one line at the top left that always says what to do next and goes there. Events, raids and every other mode are behind PLAY, so the town stays visible.

```text
Hub ─┬─ PLAY ► Modes ► CONTINUE 2-6 ► Stages ─┬─ tab STORY: map ─┬─ world's name ► WORLDS (all ten: stars, locks, chests)
     │                                        │                  ├─ SCENES (story log)   NORMAL / HARD
     │                                        │                  └─ FIGHT ► Battle
     │                                        ├─ tab WAVES, tab EVENT (while its stages are open)
     │                                        └─ ALL MODES ► Modes
     ├─ Modes ─────► Story as a wide card on top; Events, Infinite Waves, Combo Trials, Hero Stories, Arena, Raids and The Margins as cards; the Codex as a row below
     ├─ HEROES ► tabs TEAM, UNITS (► GEAR BAG ► SET), PETS (one step back from any of them; Pets on the hub opens its tab)
     ├─ SUMMON, SHOP
     ├─ Quests, Pets, Bag, Auction
     ├─ Settings
     ├─ Menu ► Inbox, Check-in, Season, Top Players, Codes
     └─ the player's plate ► Profile
Battle ► (scene ► CHAPTER COMPLETE) ► results ─┬─ NEXT STAGE (the next battle)
                                               ├─ NEXT WORLD (its map) after a chapter's last boss
                                               ├─ NEW: ... SHOW ME, if the win opened something
                                               └─ AGAIN, AUTO NEXT (a first win) or REPEAT (a replay), TEAM, and MAP after a story win or else HOME
```

- **Back is one tap everywhere:** the arrow at the top left, B or Backspace. It closes the top window first. The history never holds the same screen twice in a row (`Router.replace`). From the results of a story fight (Normal or Hard) to Team or Units, those screens show a gold **FIGHT 2-4** beside the filter until it is used or the player goes elsewhere, and Back leads to that stage on the map (`App/Rematch.luau`). After a win it is the next stage, if that is still to be won.
- **AUTO NEXT** (stage card and results; story, Hard Mode, waves, events) plays itself and starts the next stage 3 seconds after each win, until a defeat, STOP, or the last stage. It crosses into the next world, but not from the story into the waves. New scenes still play. **REPEAT** stays on one stage.
- **PLAY** and the town's Battle gate open Modes. Its Story card names the next stage and opens the map there; once the story is done, the next Hard Mode stage. After a Hard boss, NEXT WORLD leads to the next Hard world if that is open.
- **Quests** opens on the first tab with something to claim, **Profile** on STATS.
- **Red dot** = something can be collected or done now (`App/Ready.luau`). Heroes shows it for a copy to use (any hero below +5), and for the active team also for an awakening or an empty gear slot with free gear for it (`App/Waiting.luau`); the same dot is on the hero's card and on the tab or button inside. Never for a level up. Modes wears the dots of Event, Arena and Raid. Being able to afford something is no reason for a dot, and neither is a party that is open. The signs in town have none.
- **NEW tag** = never visited (`App/Unlocks.luau`), one at a time.
- **"2-2 is tough. Get stronger!"** on the results after a story win: only if the next stage asks for clearly more power than the team has (under 80%) and the player can level, awaken or fill a gear slot now (`Battle/Tips.beforeHardStage`). Not during a run.
- **Locked features** on the hub have a padlock, and a tap says what opens them; a Season or Event that isn't running says SOON. Two places give one away: the Modes page shows the next mode, and the map puts a pink picture on the stage that opens something. A feature that is switched off is never shown or promised.
- **Better gear on the results:** if a piece from this fight makes somebody on the team clearly stronger, one line says for whom and how much, with EQUIP right there (`Battle/Drop.luau`). Not during a run.
- **The `+` next to Gold and Gems** opens a guide to earning them, never the shop.
- **Long lists:** units have one button for filters and order, pets SHOW and SORT, looks ALL / MINE / TO GET with the player's own first, gear a kind and a set (the set window explains every bonus), the auction one Filter button.
- **A lost answer after a battle** is asked for three times (the server pays once), with HOME as the way out. Then the player gets TRY AGAIN, which also goes on with an AUTO NEXT or REPEAT.

---

## 3. Signature Screen: Team Builder UX (Priority #2 After Fight Screen!)

Since Auto handles execution, **Team Builder is where players make meaningful decisions every session**:
- **4 Numbered Slots (`1 → 2 → 3 → 4`):** **Tap-to-swap** as primary phone interaction (drag optional).
- **Live Shared-Logic Chase Visualizer Strip:** Calls the exact same pure `previewChain()` engine function as `BattleSim` / Auto AI—showing the team's expected Auto opening action, glowing chase arrows, and hit count!
- **Swap Preview:** With a place or a hero picked up, every card says how many hits the team would chain after that swap ("25 Hits"). Green is longer than now. Each number is a round played by `TeamChain`, a few milliseconds per frame (`Screens/Team/Swaps`).
- **One-Tap `"Test Team"` Button:** Launches the authoritative Combo Training Dummy right from Team Builder for instant feedback.
- **`"Build a Chain"` Helper:** Suggests a compatible chain formation from owned units while preserving sustain where possible (helps casuals without solving every strategic nuance).
- **Saved Loadouts:** **6 free presets.** Never sell extra active combat slots!
- **Roster Filtering:** Filter/sort by **Role**, **Applies Combo State**, **Chases Combo State**, **Top D–S Stat Grade (`HP / ATK / DEF / Crit`)**, **Element**, and **Rarity**.

---

## 4. Quest Drawer, Settings & Voluntary Shop Entry Points

- **Quest Drawer:** Tabs for Main, Daily, Weekly, Achievements + idempotent **`Claim All`** button with reward summary.
- **Settings (Never Monetized!):** one tap from the hub, and in a battle from the pause menu. Sound sliders, **Reduced Motion**, battle speed, team combo scene, auto battle, story scenes, Allow gifts; HOW FIGHTS WORK, and SHOW TIPS AGAIN for those who skipped them. A switch never says the opposite of what it does. Codes are in the Menu.
- **Voluntary Shop Entry Points (Zero Pop-Up Spam!):** Persistent HUD `Shop` button, Roblox native Shop icon, Unit Inspector → Skins preview tab, Hub Showcase Pedestal interaction (NEVER auto-opening on proximity!), quiet post-first-victory Starter badge, and locked Preset slot (`M4`).

---

## 5. Three-Tap Phone Audit (`M2–M3` Exit Check)

*(Mandatory Roblox purchase confirmations and deliberate safety prompts stay intact even if they add system taps.)*

| Core Task | Route | Game-UI Taps |
|---|---|---:|
| Continue Story | `Play` → `Continue 2-6` → `Fight` | **3** |
| Another world | `Play` → `Continue 2-6` → world's name → world | **4** |
| Infinite Waves | `Play` → `Infinite Waves` → `Fight` | **3** |
| Combo Trial | `Modes` → `Combo Trials` → `Start` | **3** |
| Run in The Margins | `Modes` → `The Margins` → `Start` | **3** |
| Hero Story | `Modes` → `Hero Stories` → `Next: ...` | **3** |
| Arena | `Modes` → `Arena` → `Fight` | **3** |
| Raid | `Modes` → `Raids` → `Open` or `Join` | **3** |
| Hard Mode, after the story | `Play` → `Continue Hard 3-4` → `Fight` | **3** |
| Hard Mode, before that | `Play` → `Continue 2-6` → `Hard` → `Fight` | **4** |
| Event stage | `Event` → `Fight` | **2** |
| Edit Formation | `Team` → `Select Unit` → `Select Slot` | **3** |
| Summon | `Summon` → `Pull` | **2** |
| Claim Quests | `Quests` → `Claim All` | **2** |
| Upgrade Unit | `Units` → `Unit` → `Level Up` | **3** |
| Equip Suggested Gear | `Units` → `Gear` → `Equip Best` | **3** |
| Test Team | `Team` → `Test Team` | **2** |
| Hatch a pet | `Heroes` → `Pets` → `Pet Den` → `Hatch` | **4** |
| View Purchase | `Shop` → `Item` → `Roblox Prompt` | **3** |

---

## 6. Planning Definition of Done (`M2–M3`)
- [ ] All routes above verified at ≤ 3 taps on physical phones with safe-area notch clearance.
- [ ] Team Builder Chase Strip verified identical to `BattleSim.previewChain()`.
- [ ] Confirmed Gold/Gem `+` buttons open earning guides and zero `M5` screens leak into `M3` UI.
