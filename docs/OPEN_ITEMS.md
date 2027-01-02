# Open Items

> **As of:** 2026-12-30, branch `improvements` · Everything still open, in one place. Details stay in the linked pages.
> **When you close one,** remove it here and in the linked page, in the same commit. A new one goes in both.

**State:** ten worlds and every mode are built. All tests and a bot that plays from the prologue to the credits pass. Nothing has run in Studio, on a phone or with real players.

## 1. Decide before the playtest (Sami and Bishesh)

| Question | Background |
|---|---|
| Keep the story that ties the worlds together? | [PRD](./PRD.md) D-01 asked for worlds without an overarching story. See the [story bible](./01-gameplay/story-bible.md). |
| Launch with 15 units? | PRD D-03 says 12. Jade Empress, Black Wolf and Light Hawk came on top. See [roster](./01-gameplay/roster-and-kits.md). |
| Is the order in which features open right? | [ux](./build-log/ux.md); the list is `UNLOCKS` in `src/shared/Meta/Domains/Ftue.luau`. |
| Build the rest of the power systems (Training Camp, Supply Runs, items for chapters 4 to 10)? | Unique items for chapters 1 to 3 and raids are built. Proposal: [power systems](./01-gameplay/power-systems.md). |
| Should the new modes be on for players from the start? | `TOWN`, `CODEX`, `MARGINS`, `COMBO_TRIALS` and `HERO_STORIES` are live in `src/shared/Meta/Flags.luau`. They sell nothing. Trials and Hero Stories pay some free Gems, the others none. |
| The three old Rares (Iron Monk, Venom Shade, Lotus Sage) still can't start chains. Worth a new round of stage tuning? | [Roster and kits](./01-gameplay/roster-and-kits.md) |

## 2. Test first

| What | Where |
|---|---|
| All of the Studio checklist. The game has run in Studio, where the log showed an image memory problem (2026-12-23), but nobody has gone through the list, and the fix is not confirmed there. Open a file made with `rojo build -o game.rbxl`: live sync doesn't set two of the project's settings. | [Studio checklist](./06-production-and-launch/studio-checklist.md) §1 |
| Speed, memory and joining time on a cheap phone. 60 FPS is unproven. Every client downloads all unit art: 7.8 MB of packed scripts on 2026-12-24, 6.3 of it unit sheets, against a limit of 50. If joining is slow, load unit art on demand. | Checklist §3, [performance](./build-log/performance.md) |
| Guilds on real servers: saving, the name filter, two servers sharing one guild. Only tested with a fake Roblox. | Checklist §1, guild rows; [build log](./build-log/guilds.md) |
| Is it fun, is the text readable, do the jokes work? Only players can say. | [playthrough](./build-log/playthrough.md) lists what the bot can't see |
| The December improvements in Studio: speed of the KO, chain and 10/20-hit effects at 2x and 3x; the sound of stuns, blocks and the results; the Legendary moment in a ten-pull; pulling the network cable during a summon and at the end of a fight. | [Improvement plan](./reviews/improvement-plan.md) |

## 3. Needs a person, not code

| What | Where |
|---|---|
| Sprites: four Rares, Cherry Blossom Medic. Orange Fox Ninja is still 84 px, the other finished heroes are 200 px | Checklist §2 |
| Sprites: 12 upcoming units, hidden until drawn | [upcoming units](./02-visuals-and-audio/upcoming-units.md) |
| Sprites: enemies of worlds 3 to 10, new raid bosses, townsfolk. All borrow recoloured art, so some hold the wrong props. | "Art" lists in [worlds](./worlds), [endgame](./build-log/endgame.md), [plaza](./build-log/plaza.md) |
| Listen to all music and sounds, upload them, paste the ids | Checklist, "Upload the sounds and music" |
| Create the three Roblox products and paste their ids; host the refund webhook; allow image APIs; one real purchase of each kind | Checklist §2 |
| Store page, video, playtest | [analytics and growth](./06-production-and-launch/analytics-and-growth.md) |

## 4. Known problems in the game

| Problem | Where |
|---|---|
| Chapter 6 falls about two days early (day 16.5) | [pacing](./build-log/pacing.md) |
| 8-4 is steep for teams without a tank; 3-1 gives the second star in only 18% | [pacing](./build-log/pacing.md) |
| Players with 45 battles a day finish the story on day 14 to 23 | [pacing](./build-log/pacing.md) |
| Three balance tools use small seeds, which skews luck | [endgame](./build-log/endgame.md) |
| Hero Stories and Trials with little slack: check them after any balance change | [herostories](./build-log/herostories.md), [trials](./build-log/trials.md) |
| The Margins: teams without tank or healer win far less on Auto; `stain_yawn` too harsh; run length only estimated | [gauntlet](./build-log/gauntlet.md) |
| Event screens are slow to open the first time | [performance](./build-log/performance.md) |
| A giant can't fight beside friends yet: they would hide each other, or its HP bar or the PAUSE button would get in the way | [The Last Rampart](./worlds/lastrampart.md), [world6](./build-log/world6.md) |
| Joining and the prologue load 4.7 MB of source against our own limit of 3.5 MB (`client/performance`) | [performance](./build-log/performance.md) |
| Raid and Arena results don't offer new gear or finished quests like the other results do | `Battle/Drop.luau`, `Battle/QuestNews.luau` |

## 5. Not built

VIP lounge ([plaza](./build-log/plaza.md)) · direct trading between players ([auction house](./04-economy-and-liveops/auction-house-and-trading.md)) · rewarded video ([live offers](./03-menus-and-shop/social-commerce-and-live-offers.md)) · real-time PvP (PRD §5, last phase)
