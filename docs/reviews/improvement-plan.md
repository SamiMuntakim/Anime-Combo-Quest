# Improvement plan

> **Date:** 2026-12-30 · **Branch:** `improvements` · Seven read-only reviews (combat, characters, progression, core loop, UI, visuals and sound, reliability), merged and ranked by what players would notice against effort and risk.
> Numbers come from simulations on Auto and from the code. Nobody has played these changes in Roblox Studio.

**How it is built:** one improvement per commit, so each can be reverted alone. Items in one group share files and are built one after another; groups run side by side. No save changes, prices, odds, new art or new sounds.

## What the reviews found

- The game is in good shape. Nobody found a way to lose or duplicate items.
- **Chains don't pay off on screen.** The end of a chain is a 14 px line under the AUTO button, knockouts have no sound or word, and damage numbers are drawn behind health bars.
- **A win never says you can get stronger.** In 60 simulated players who only tapped NEXT STAGE, 54 lost 2-2 on the first try, with 1,500 Training XP unspent. The same 60, spending what they had, lost no battle through 2-10.
- **Good things are hidden:** the daily gift (with a free Epic and Legendary of choice), finished quests, copies ready to use, Hard Mode after the story.
- **Upkeep is a chore:** four heroes are levelled one by one, and Ore put into a piece of gear is lost with it.

## What gets built, in order

### Group A: fights feel better
| # | Item | Why | Files |
|---|---|---|---|
| A1 | Damage numbers in front of health bars | Numbers are half covered (layer 20 under layer 30) | `Battle/Stage`, `Fx` |
| A2 | Knockouts get a word, a burst and a sound | About 4.4 a battle, all but the last silent | `Battle/Player` |
| A3 | The combo counter always tells the truth | "9 Hit Chain!" next to "5 Hits!"; off in 43 to 47% of chains with a knockout | `Battle/Player` |
| A4 | The end of a chain is a moment: big count, total damage, heavy hit | Pillar 1 | `Battle/Hud`, `Player` |
| A5 | Long chains build up on screen at 10 and 20 hits | Asked for in `fight-screen.md` §3.3, never built | `Battle/Hud`, `Player`, new module |
| A6 | Critical hits hit visibly harder | The crit effect never shows on finished heroes | `Battle/Player`, `Fx` |
| A7 | Turn track: faces side by side, the next one marked | 38 to 61% of rows have a face half hidden | `Battle/Hud`, `Player` |
| A8 | Stuns, blocks, broken shields and counters make a sound | "Why did nothing happen?" | `Battle/Player` |

### Group B: rules and heroes
| # | Item | Why | Files |
|---|---|---|---|
| B1 | A team combo also strikes when its last chase knocks the target out | 8% of full chains lose the promised strike | `BattleSim/Chains` |
| B2 | "TEAM COMBO" shows before you pick the move | The best move looks like any other | `BattleSim/init`, `Types`, `Battle/Controls` |
| B3 | Tidebreaker also chases from Low Float | A free starter with 0.6 chases a battle and 41.8% wins (Epics: 45 to 55%) | `Data/Moves`, `Trials`, `HeroStories` |
| B4 | Midnight Regent's first awakening does something | His passive fired in 7% of 500 story fights | `Content/Awakening` |

### Group C: after the fight
| # | Item | Why | Files |
|---|---|---|---|
| C1 | The next fight waits while Battle Stats is open | It starts behind the window | `Battle/Results` |
| C2 | A lost connection no longer ends an Auto Next run | One lost answer stops the run | `Screens/Battle/init` |
| C3 | After a win: "you can get stronger" when the next stage is too hard | The wall at 2-2 | `Battle/Tips`, `Screens/Battle/init` |
| C4 | Better gear on the victory screen, with EQUIP | Finding out takes four screens | `Battle/Results`, `Screens/Battle/init` |
| C5 | Finished quests show on the victory screen, with COLLECT | 10 unclaimed rewards after 1-10 | same |
| C6 | NEW RECORD for your best combo | It passes unnoticed | same |
| C7 | A defeat says what beat you | `fight-screen.md` §3.4 asks for a reason | `Battle/Tips`, `Results` |
| C8 | Fewer buttons after a win | Seven after the very first stage | `Screens/Battle/init` |
| C9 | Stars, rewards and level-ups sound one after another | Rewards pop in silence | `Battle/Results` |
| C10 | After a loss: fix the team, then FIGHT 2-4 AGAIN | Back shows an older stage | `Screens/Battle/init`, `Team`, `Units` (after D and E) |

### Group D: heroes and gear
| # | Item | Why | Files |
|---|---|---|---|
| D1 | TRAIN TEAM: one button levels the team evenly | Same XP, 7% more power than MAX on one hero | `Domains/Roster`, `Units/LevelTab` |
| D2 | Salvaging upgraded gear gives its Ore back | 29% of all Ore is stuck in unworn gear on day 7 | `Domains/Gear`, `Meta/Upgrades`, `Units/Bag` |
| D3 | Marks on heroes with a copy to use, an awakening or an empty gear slot | Free power goes unnoticed | `App/Ready`, `Units` |
| D4 | Use several copies at once; they count for "Upgrade" quests | One press per copy | `Domains/Roster`, `Units/Grade` |
| D5 | GET MORE names the best source of Training XP and Shards | Training XP has no entry | `App/Text` |
| D6 | The bar on the Level tab says what it is | An empty strip without a label | `Units/LevelTab` |

### Group E: team, summon and first steps
| # | Item | Why | Files |
|---|---|---|---|
| E1 | Team Builder shows the chain each swap would make | The same hero gives 9 to 25 hits by place | `Screens/Team`, `UI/Tiles` |
| E2 | Find heroes by role | You can't look for a healer | `Team/Filters` |
| E3 | A Legendary in a ten-summon gets its moment | 0.36 s on screen, like a Rare | `Summon/Reveal` |
| E4 | A summon whose answer is lost no longer looks failed | Players would pay twice | `App/Net`, `Screens/Summon` |
| E5 | The guide stops covering AUTO NEXT | The label sits on the button in chapter 1 | `App/Guide`, `Stages/Detail` |

### Group F: goals
| # | Item | Why | Files |
|---|---|---|---|
| F1 | The home screen points at today's gift | It is two taps deep behind a red dot | `Domains/Quests`, `Home`, `CheckIn` |
| F2 | GO on a quest opens the right stage | "Win battles you have won before" opens a new stage | `Quests/TaskRow` |
| F3 | After the story, Hard Mode is the next goal | The big button says "Play any stage again" | `Modes`, `Stages/Info`, `Domains/Quests` |
| F4 | "Level up a unit" stays a goal until you do it | Fight XP makes it vanish at 1-3 | `Domains/Quests` |
| F5 | Daily quests lead to the Arena, raids and trials, not away from chains | "Win without a single chase" works against pillar 1 | `Data/Quests`, `Domains/Quests` |

Also: the two type errors on `main` in `Home/View`.

## Rejected

| Idea | Why |
|---|---|
| Each further chase hits harder (+15%) | Moves the chase share of the starters' damage only from 16 to 18%, but touches the balance of every mode |
| Half-price levels for new heroes | The story already ends too early (about day 26), and it overlaps the Training Camp you still have to decide on |
| Show which hero was missing from a chain | Clutter on phones; B2 and E1 say it earlier, when you can still act |
| Smarter Auto | Enemies share the same brain; no steady gain in simulations |
| Warning before enemy Ults | 82 to 100% of our knockouts come from basic Attacks |
| A sound at every manual turn | About ten a battle |
| Catch every error in battle playback | No real trigger found, and it could hide bugs |
| Shorter kit texts, "get stronger" goals at walls | Too small, or covered by C3 |

## Proposals for you to decide

**Decided 2026-12-31.** Built: 4 (Light Hawk, Blazing Fist and Crimson Crow; not the Rares), 5 (point shop), 6 (crests) and 9. Fine as they are: 2 and 3. Later: 1 and 8. No: 7. Legendary and Mythic heroes also became rarer.

1. **Upload the sounds and songs.** Every id in the repo is 0, so there is no music and only stand-in sounds. Probably the biggest gain left.
2. **Story pace.** Chapter 10 falls on day 26 or so; the plan says 38 to 48. The likely cause is the stronger starter team and Fight XP. Three to six simulated players only.
3. **First event and season** start on 2027-03-03 and 2027-03-29. A launch before that has neither.
4. **More heroes that start chains.** 9 of 19 never can on their own turn. Simulated for the four Rares (Venom Shade 38 to 42.5%, Lotus Sage 41 to 44%, Iron Monk 37 to 38%, Gale Ronin 46 to 49%), but it means retuning story stages and ten Hero Stories. Light Hawk and Blazing Fist, both Mythic, can't either; their moves follow your cards.
5. **Summon Points** have no use once every hero is owned. Trading them for a copy would change PRD D-05.
6. **Ore** has no late use: about 6,300 left over on day 60.
7. **Training Camp or cheaper catch-up levels:** pick one.
8. **Hero Stories** for the five newest heroes.
9. **Open Check-in by itself** once a day? F1 works without it.
