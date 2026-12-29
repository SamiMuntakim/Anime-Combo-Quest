# Research: speed, turn order and the chase system

Date: 2026-12-22. Status: superseded on 2026-12-28. The game has Speed and turn bars now, see [GAME_DESIGN.md](../../GAME_DESIGN.md) §5.1 and §5.6.

## Recommendation

1. **Speed decides only which team opens.** Compare team speed totals; break ties with a seeded coin flip. No extra turns, turn meter or per-unit speed queue.
2. **Turns follow formation slot in snake order:** `F1, S1, S2, F2, F3, S3, S4, F4` (F = first team, S = second team).
3. **Second-side shield drops from 12% to 6% max HP.**
4. **No unit can be knocked out in round 1.** It stays at 1 HP.
5. **Chase priority stays formation slot**, once per unit per round. Speed does not touch it.

Speed answers "who opens". Formation answers "who acts and chases, in what order". The two stay separate, so speed cannot break a chase build.

## What already exists

The chase system is built: `src/shared/BattleSim/Chains.luau`, four combo states, at most one chase per unit per round (GAME_DESIGN.md §5.6). The missing piece is turn order.

## Simulation results

Opener win rate. All runs on a scratch copy of `BattleSim`, level 1, no gear.

| Rules | 9 units, random teams, Auto | 9 units, mirror, Auto | 4 playable, mirror, Auto | 4 playable, mirror, lookahead |
|---|---|---|---|---|
| Current (alternate, 12% shield) | 57.3% | 71.2% | 58.7% | 58.3% |
| Alternate, 15% shield, no round-1 KO | 55.6% | 68.9% | 53.4% | 59.4% |
| **Snake, 6% shield, no round-1 KO** | **51.5%** | **49.7%** | **48.8%** | **51.9%** |

"Mirror" means the same units in the same slots on both sides. "Lookahead" means both sides try each legal action and roll it forward before choosing (1,500 battles). Auto runs used 4,000 battles.

Other findings:

- **Per-unit speed queue is the worst model.** In mirrored 9-unit teams with a 6% shield, +10 speed on every unit won 92% of battles.
- **Units die before acting.** Under current rules this happens in 72% of 4-playable mirror battles with lookahead players (48% with Auto, 19–20% on the 9-unit pool). The round-1 rule makes it 0%.
- **Snake alone does not fix that** (61–69% on the 4 playable units without the round-1 rule).
- **Do not let speed also reorder units inside a team under snake.** One invented speed table gave the opener 22% with lookahead players; random speeds averaged 47%.
- **Chases are not the main cause of the opener edge** (speed researcher's run: with chases off the opener still won 68.9%).
- **Capping the first turn to one chase** looked good under Auto but not under lookahead when combined with speed-ordered teams (55–79% opener).
- `tools/sim_matrix` never plays identical formations against each other, which hides part of the opener edge. Add a mirror-match check.

## Costs

- **Speed is a weak power stat here.** Opening is worth about nothing under these rules. That is what stops a speed lead from deciding the fight, but players will not chase speed gear.
- **Back-to-back turns** happen (S1, S2; F2, F3; and F4 into the next round's F1).
- **Slightly longer Auto battles:** 4-playable mirrors go from 7.9 to 8.5 rounds under Auto, and stay about level with lookahead players (6.9 to 6.8). The target of 4–6 is already missed.
- **Round 1 loses its knockout moment.** Test whether that feels flat.
- **Docs to change if adopted:** GAME_DESIGN.md §5.1 ("There is no speed stat"), §5.2 (PvE player and async defender always open), and CONTRACTS.md stats.

## Making the chase stand out

Proposed experiment: **pick your chaser.** When two or more allies can answer a combo state, the player taps which one jumps in. After a short timer the lowest slot goes, which is today's rule. Auto and async defence keep using the default.

Also worth testing, in this order:

1. Show who will chase, and where the chain ends, before the player commits (`Chains.preview` already computes it).
2. A defender counter: a chase-lock debuff that stops one unit chasing without skipping its turn.
3. Chasers with different payoffs, so the longest chain is not always best.
4. Animation per state: the chaser leaps to a floating target and spikes it down, dashes after a knocked-back one.

Naruto Online is the closest reference. An [unofficial fan database](https://www.narutoonlinenexus.com/guides/combo-chase-priority) says only the state left by the previous step can be chased, status chases go before combo-count chases, formation position breaks ties, and most chases fire once a round.

## Playtest

**Build:** current rules (A) against the recommendation (B). Hold teams, levels and seeds constant. Test pick-your-chaser separately, after the turn order is settled.

**Players:** five new players, one at a time, on phones, about 20 minutes each. Do not explain the rules.

**Ask:** "Who goes next?", "What will happen if you tap this?", and after a loss, "Why did you lose?"

**Pass:**
- At least 4 of 5 can predict the next turn under snake order by fight three.
- No player blames a loss on going second.
- At least 4 of 5 can explain one chain.
- Fights run no more than 20% longer than in A.

**What would change the recommendation:** players cannot follow snake order (fall back to alternating and retune the shield); round 1 feels toothless (try a 60%/80% damage ramp, which gave 48% Auto and 58% lookahead); the opener rate leaves 45–55% as units are added.

## Limits

- Nine units, four of them playable. Results moved by up to 14 points between unit pools, so rerun on every roster change.
- Simple AI and a shallow lookahead, not people. No gear, pets or levels above 1.
- Speed values in the tests were invented. In the recommended model they only choose the opener.
- A faster team that is also a stronger team was not tested, and neither was the async attacker win-rate target (55–70%).
- **No YouTube evidence.** Caption requests returned "Sign in required", so there are no transcripts or timestamps. External claims come from wikis, fan guides and write-ups.
- Naruto Online's initiative rule is not verified. Sources seen by the researchers disagree or are summaries only.

## Sources

Gathered by four research agents. Apart from the Naruto Online chase page, these were not re-checked.

- Chase rules: [Naruto Online chase priority](https://www.narutoonlinenexus.com/guides/combo-chase-priority), [statuses](https://www.narutoonlinenexus.com/guides/status-effects), [Chinese guide on interrupts](https://www.gamersky.com/handbooksy/201811/1124918_3.shtml)
- Speed: [Honkai: Star Rail speed](https://honkai-star-rail.fandom.com/wiki/Speed), [Raid speed](https://hellhades.com/how-speed-works-in-raid-shadow-legends/), [Loomian Legacy move priority](https://loomian-legacy.fandom.com/wiki/Move_Priority)
- Design method: [Into the Breach](https://gamedeveloper.com/design/-i-into-the-breach-i-dev-on-ui-design-sacrifice-cool-ideas-for-the-sake-of-clarity-every-time-), [Slay the Spire balance data](https://gamedeveloper.com/design/how-i-slay-the-spire-i-s-devs-use-data-to-balance-their-roguelike-deck-builder), [Sirlin on viable options](https://sirlin.net/articles/balancing-multiplayer-games-part-2-viable-options)
- Roblox code to read (unlicensed, do not copy): [turn-based-roblox](https://github.com/sstorm27/turn-based-roblox/tree/8c5ca07314ff4cdaa7e54c2c220c2b91d7d374ed)
