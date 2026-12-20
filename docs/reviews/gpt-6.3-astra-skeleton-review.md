<!--
Review Source: Separate T3 Code Thread (codex / gpt-6.3-astra, reasoningEffort: high)
Thread Link: [Review Anime Combo Quest planning skeleton \& open decisions](t3-thread://v2/300ac002-2bef-4c50-bb2c-de2141242023/mcp:launch:a84c0b3d493af02aacf4117bbcf8a280a94aa3bce0b1981f82f5de9d0afb9397)
Recorded: 2026-12-20
Status: External Review & Open-Decision Recommendations (not yet applied to skeleton docs)
-->

> **Reviewer:** GPT-6.3 Astra (`codex / gpt-6.3-astra`, `reasoningEffort: high`)  
> **Source Thread:** [Review Anime Combo Quest planning skeleton \& open decisions](t3-thread://v2/300ac002-2bef-4c50-bb2c-de2141242023/mcp:launch:a84c0b3d493af02aacf4117bbcf8a280a94aa3bce0b1981f82f5de9d0afb9397)  
> **Scope:** Critique of the 31-file planning skeleton (`docs/`) + decisive recommendations for every open question/decision across `GAME_DESIGN.md`, `PRD.md`, `CONTRACTS.md`, and Domains `01`–`06`.  
> **Recorded:** 2026-12-20 · **Note:** Verbatim review preserved below; apply approved recommendations back into `docs/` once reviewed.

---

# Anime Combo Quest — Design & Architecture Review

**Verdict: Keep the game concept. Keep the planning tree as a reference. Replace the current plan-freeze requirement with a playable proof of the core experience.**

The founding design contains a genuinely promising game. A four-unit team, four physical combo states, five abilities per character, alternating turns and automatic chase chains make a strong foundation for a collectible RPG that could work particularly well on phones.

The planning skeleton's biggest problem is that it has begun treating a commercially successful, mature version of the game as a prerequisite for discovering whether the original game is fun.

I would approve the project for a tightly scoped prototype. **I would reject the current M0 exit gate and the proposed Phase 3 scope.**

I reviewed the founding design, README, all 31 planning documents, and all six requested research documents. I also checked relevant Roblox documentation and ran two small, in-memory mathematical experiments. No workspace files were modified.

All proposed balance numbers, prices, budgets and delivery targets below are starting decisions for testing. They are not measured results from a playable build.

---

# Part 1 — Critical review of the planning skeleton

## 1. Executive assessment

| Area | Score | Assessment |
|---|---:|---|
| Core game concept | 9/10 | Distinctive, understandable and well suited to collection-driven progression. |
| Founding design simplicity | 9/10 | Excellent constraints. Particularly the absence of speed, mana and positional targeting. |
| Planning coverage | 9/10 | Very few major feature categories have been overlooked. |
| MVP discipline | 4/10 | The prototype and launch definitions have expanded considerably. |
| Single source of truth | 5/10 | Good intention, but duplicated decisions already disagree. |
| Planning sequence | 4/10 | Engineering, experimentation and economic validation arrive too late. |
| Monetization strategy | 7/10 | Strong ethics and useful research. Commercial assumptions remain unproven. |
| Technical architecture | 7/10 | Good fundamentals, with several significant persistence and battle-protocol gaps. |
| Production feasibility | 4/10 | Art capacity, content throughput and operating costs are still unknown. |
| IP risk management | 3/10 | The proposed roster creates substantially more risk than the mitigation strategy acknowledges. |
| **Overall planning readiness** | **6/10** | **Ready for a focused prototype. Premature for a full product freeze.** |

### The most important distinction in the research

The genre research gives Anime/Fighting/RPG two very different scores.

- **14/16** for theoretical earning potential.
- **47/100** for suitability to the actual builder.

The PRD adopts the first score and assumes that modular pixel art, a compliant shop and swappable sprites resolve the second.

Those mitigations are hypotheses. Nobody has established how long one finished character takes, whether original characters generate collecting demand, whether players enjoy turn-based Auto combat, or whether the proposed shop earns enough to finance ongoing development.

The [genre research, especially §16](/Users/bisheshkhanal/Desktop/projects/roblox-game-research/genres/GENRES.md), explicitly warns against interpreting earning potential as production feasibility.

That warning should sit near the top of the PRD.

---

## 2. Tree granularity and scope fit

### 2.1 Is 31 planning files excessive?

**The directory structure is reasonable. Requiring all 31 documents to become implementation-ready before prototyping is excessive.**

The current tree contains approximately 2,500 lines of planning material before the structured gaps have been filled. Completing every proposed table, flow, formula, milestone and future feature specification could easily multiply that several times over.

A small team needs the ability to find decisions quickly. It also needs to avoid maintaining six representations of the same decision.

### Recommended treatment of every branch

| Current documents | Recommendation | Reason |
|---|---|---|
| [README](/Users/bisheshkhanal/Desktop/projects/Anime-Combo-Quest/README.md) | Keep, shorten | Entry point, current milestone, ownership and navigation. |
| [PRD](/Users/bisheshkhanal/Desktop/projects/Anime-Combo-Quest/docs/PRD.md) | Keep, simplify | Product intent, scope, business thesis, root decisions and measurable gates. |
| [Planning process](/Users/bisheshkhanal/Desktop/projects/Anime-Combo-Quest/docs/PLANNING_PROCESS.md) | Reduce substantially | Replace document-heavy gates with evidence-based milestone gates. |
| [Contracts](/Users/bisheshkhanal/Desktop/projects/Anime-Combo-Quest/docs/CONTRACTS.md) | Keep, strengthen | Central authority for shared terminology, invariants and interface ownership. |
| Six domain overviews | Keep as thin indexes | Remove duplicated research explanations, feature mandates and copied decisions. |
| Combat system + battle simulation | Keep separate, develop together | Rules and implementation have distinct purposes but require constant feedback. |
| Fight screen + move/VFX | Keep separate, develop together | These jointly determine whether the game feels good. |
| Roster and kits | Keep | Essential content and balance ownership. Move actual unit records into structured data once implementation starts. |
| Progression, gear, pets | Keep progression and gear together | Reduce pets to a future-feature stub. |
| Quests/onboarding + retention/events | Merge MVP onboarding and retention planning | Both currently describe the same first session and return loops. |
| Modes and social | Split by delivery phase within the file | Keep Story and Waves active. Park Arena, raids and real-time PvP. |
| Character batching | Keep | This is a potentially project-killing production constraint. |
| Environments and hub | Defer most sections | A functional backdrop and compact social space are sufficient initially. |
| UI kit and audio | Keep | Both are small enough to share a leaf during MVP. |
| Menu architecture | Keep | Essential for a mobile collection game. |
| Summon and acquisition | Keep | Requires dedicated odds, eligibility, pity and ownership rules. |
| Shop catalog + social commerce | Merge active catalog planning | Leave gifts, server treats, subscriptions and seasons as brief future entries. |
| Currency and sinks | Keep, elevate | Requires working arithmetic before feature commitments. |
| Auction house | Freeze as a short future stub | Preserve identity and provenance requirements only. |
| Data models and content pipeline | Keep | Essential for roster scalability and validation. |
| Persistence and commerce | Split responsibility when implementation begins | Player persistence and payment processing deserve independent tests and failure handling. |
| Compliance and risk | Keep, begin immediately | Product and IP decisions already depend on it. |
| Analytics and growth | Keep, separate instrumentation from future marketing | Instrumentation belongs in the prototype. Paid acquisition comes later. |

**Target approximately 12–15 actively maintained specifications before the public test**, plus the master documents and lightweight indexes. The rest can remain in the repository as deferred planning references.

I would avoid spending time physically reorganizing the repository until the first prototype demonstrates that the basic game works.

### 2.2 The MVP has already expanded too far

The strongest evidence is the escalating roster commitment.

| Source | Roster expectation |
|---|---:|
| Founding design §8 | 6–10 MVP units |
| Founding design §6.9 | 13 draft characters |
| PRD Phase 1 | 6–10 units |
| PRD Phase 2 | 12–15 units |
| Roster sub-plan | 16–20 launch units |
| PRD Phase 3 | 20–30 units |
| Research reference competitor | 90+ units |

These numbers describe very different production commitments.

A 20-unit roster with five kit components per unit means 100 independently understandable kit components, before skins, status interactions, awakening changes and enemy stages.

At 30 roster units, there are 27,405 possible unordered four-unit teams and 657,720 possible ordered formations without repetition.

Balance testing has already become a tooling problem at that scale.

### My revised scope

| Milestone | Content |
|---|---|
| **Combat proof** | Four playable units, four mirrored opponents, one encounter, one arena, one 16-hit chain. |
| **Vertical slice** | Six units, three stages, manual targeting, Auto, formation editing, one upgrade and a saved profile. |
| **Public MVP** | Ten units, ten Story stages, Infinite Waves, summons, pity, leveling, awakening, two gear slots, small social showcase and three products. |
| **First expansion** | Four additional units, Chapter 2, expanded cosmetics and a small pet system. |
| **Competitive update** | Async Arena after combat fairness and defense simulation pass their tests. |
| **Later** | Seasons, co-op, expanded social commerce and additional content. |
| **Conditional future** | Auction house and real-time PvP. Neither should be promised until sustainable demand exists. |

This preserves nearly everything valuable from [GAME_DESIGN.md §8](/Users/bisheshkhanal/Desktop/projects/Anime-Combo-Quest/GAME_DESIGN.md:428).

---

## 3. Single-source-of-truth and drift risks

### 3.1 The current hierarchy does not actually establish singular ownership

[PLANNING_PROCESS.md](/Users/bisheshkhanal/Desktop/projects/Anime-Combo-Quest/docs/PLANNING_PROCESS.md) establishes inheritance through the PRD, domain overview and contracts. Meanwhile, CONTRACTS describes itself as the single source of truth.

Consider the number of places that currently express the Super Armor restriction.

- Founding design.
- Gameplay overview.
- Combat rules.
- Roster plan.
- Contracts.
- Data validators.
- Battle simulation tests.

A change to one numerical threshold could require updating seven documents.

The solution is to define **one authoritative owner for each type of information**.

| Information | Authoritative owner | Other documents should contain |
|---|---|---|
| Original vision and design rationale | Founding design | References and explicit amendments |
| Current product scope and business decisions | PRD | References to decision IDs |
| Shared IDs and cross-domain invariants | CONTRACTS | Imported definitions |
| Combat behavior and formulas | Combat specification | Examples and tests |
| Unit values and moves | Canonical unit data | Generated summaries |
| Progression costs and rewards | Economy balance data | References to curve and reward IDs |
| Product catalog and grants | Product catalog data | Presentation and eligibility rules |
| Animation coordinates and timings | Visual manifest and move templates | References to templates |
| Battle transport protocol | Battle simulation specification and types | Consumer requirements |
| Player save format | Persistence specification and migrations | Feature requirements |
| Release scope and milestone gates | PRD milestone table | Current milestone status |
| Regulatory requirements | Compliance register | References to dated, verifiable rules |

Give every shared decision an owner, revision, status and recorded rationale.

Once code exists, executable data and schemas should become the authority for operational values. Documentation should explain their meaning and design intent.

### 3.2 Existing contradictions

These disagreements are already present before the skeleton has been completed.

| Severity | Conflict | Recommended resolution |
|---|---|---|
| **Critical** | GDD §6.8 delays chases until Stage 15–20. The MVP contains about ten stages. | Chases operate from the first battle. Teach construction later. |
| **Critical** | The GDD's 16-hit example begins with Gale Ronin's basic Attack. Auto selects its ready Skill, which applies Knockback instead. | Make the tutorial opener's Skill produce High Float and validate the chain under the actual Auto algorithm. |
| **Critical** | Opening damage may reach 30–40% of total team HP while all chases hit one target. | Replace this with a primary-target survivability budget and a separate total-team budget. |
| **Critical** | GDD §6.2 permits free and paid summon gems. D-02 leaves the model open. Multiple plans assume both architectures. | Adopt earnable-only summons and direct Robux purchases. |
| **Critical** | VIP includes daily Free Gems, while `FREE_GEMS` is supposed to have no Robux route. | Remove gems from every paid perk and paid reward track. |
| **Critical** | Paid 2x drops and loot helpers can increase randomized gear acquisition. | Boost deterministic Gold and XP only. |
| **Critical** | GDD proposes recognizable anime-inspired characters. PRD treats swappable art as the principal mitigation. | Use original characters and worlds from concept approval onward. |
| High | Two Super Armor characters among 13 represent 15.4%, above the stated 10% ceiling. Two among 16 also exceed it. | Use `floor(rosterCount × 0.10)` as a maximum and initially ship zero. |
| High | The 13-unit draft has three Mythics, representing 23%, against a 5–10% target. | Use a 4/3/2/1 rarity distribution for ten units. |
| High | Roster plan requires at least three of each core element and two of both secondary elements, requiring at least 13 characters. | Use two characters per element at ten units. |
| High | The character plan specifies nine dedicated rows on an eight-row 512×512 sheet using 64×64 cells. | Use packed frame ranges or a valid larger sheet. |
| High | CONTRACTS and the technical battle plan contain different BattleLog event inventories. | Define a single versioned event dictionary. |
| High | GDD uses full-battle simulation while the game permits manual play, focus targeting and Auto changes. | Make `step()` authoritative. Implement `run()` by repeatedly calling `step()`. |
| High | Automatic targeting prioritizes existing combo states even though chains resolve immediately and expire as trigger opportunities. | Score targets using the selected move's prospective chain. |
| High | Claiming both sides always act conflicts with immediate death, Stun and deterministic opening burst. | Define and test an explicit first-action fairness invariant. |
| High | GDD suggests reducing opening Skill cooldown for struggling Arena attackers, but Skills already start ready. | Remove that proposed lever. |
| High | The social hub is mandatory despite the opening experience promising immediate combat. | Instantiate the first encounter before exposing the hub. |
| High | The three-item public shop also assumes a paid direct unit shelf. | Public test has three paid items. The deterministic unit exchange is initially earned-only. |
| High | A permanent one-account Starter Pack and permanent cosmetic are classified as repeatable products by default. | Use passes for appropriate permanent entitlements or implement a genuinely safe one-time product flow. |
| High | ProfileStore is described as supporting `GlobalUpdates`. | Use ProfileStore's actual `MessageAsync()` interface and durable delivery records. |
| High | The receipt ledger is bounded, but delayed duplicate receipts and refund reconciliation require lasting purchase identity. | Use durable purchase records beyond the inline cache. |
| Medium | Wave 2B/C assignments differ between the Mermaid graph, prose and individual document headers. | Use a single milestone dependency table. |
| Medium | The six PRD pillars turn social visibility and implementation constraints into equal competitors with the original game pillars. | Keep the original four gameplay pillars. Treat social visibility as a product hypothesis and compliance as a release constraint. |
| Medium | First-minute bounce targets differ between PRD and analytics. | Use one public-test threshold and one mature-product target. |
| Medium | The onboarding plan describes a Chapter 1 completion funnel endpoint. Analytics uses ten-minute session completion instead. | Track both as distinct events. |
| Medium | A 79 R helper and several 249/599 R cosmetics fall outside the declared price-step enum. | Define continuous price ranges or eliminate unsupported prices. |
| Medium | Explicit non-negotiable statuses exclude several mechanics already proposed in unit kits. | Define targeting tags, passive predicates and status effects separately. |
| Medium | Gear is intended for future trading while paid helpers can produce or improve gear. | Track provenance and keep paid-derived items bound. |
| Medium | The documentation assumes the ability to replace flagged artwork within 15 minutes. | Preapprove fallback assets and provide a server-controlled disable mechanism. |
| Medium | PRD Phase 0 requires Wave 1–3 locks. Production M0 requires Wave 0–3 and the Wave 4 audit. | Replace both with one evidence-based milestone. |

### 3.3 Research claims have already hardened into unsupported requirements

A few notable examples:

- The supplied case study describes APL selling animation skip. It does not establish that this was its number-one player complaint.
- The research identifies gifts in 84 of 100 top-earning shops. It does not demonstrate that adding gifts causes a new game to earn more.
- The research recommends approximately five to seven passes for some established loops. It does not require every game to launch with that many.
- The genre study explicitly labels many session-length judgments as inference.
- A social hub does not automatically produce meaningful social visibility when players spend most of their time inside private combat overlays.
- Creator Rewards has specific qualifying conditions. A ten-minute session alone is insufficient. [Roblox Creator Rewards](https://create.roblox.com/docs/creator-rewards)

Preserve the research's original evidence grades in the PRD. Separate platform requirements, measured observations, developer anecdotes and internal hypotheses.

---

## 4. Missing cross-domain contracts

The eight existing handshakes are a good beginning. The following omissions are more likely to cause implementation rework than most of the remaining visual planning gaps.

| Missing producer → consumer | Required contract |
|---|---|
| Combat → Auto AI → Team Builder | One shared chain eligibility and resolution-order function. |
| Combat → Economy | Expected battle time, repeat rewards per minute, fastest legal completion and farm throughput. |
| Roster → Summons → Awakening | Unit ownership, duplicate conversion, maximum awakening and excess-material handling. |
| Summons → Persistence | Banner version, RNG result, pity update, debit and grant committed together. |
| Combat → Persistence | Unique battle ID, input sequence, reward eligibility and exactly-once settlement. |
| Combat → Analytics | Definitions of hits, chases, chains, turns, rounds, opening damage and participation. |
| Fight screen → Networking | Decision windows, current turn ID, Auto transitions, focus changes, pause and reconnect. |
| Animation → Gameplay | Cosmetic hit counts cannot multiply damage, status rolls, critical rolls or passive triggers. |
| Gear → Trading → Commerce | Item origin, ownership, paid derivation, binding and transfer permissions. |
| Shop → Economy → Compliance | Complete transitive path from every paid entitlement to every random outcome. |
| Shop → Entitlements | Ownership source, effective access, expiration, gifted benefits and refunds. |
| Shop → Native Roblox surfaces | Product listing eligibility and behavior when a purchase originates outside the custom UI. |
| Gifts → Persistence → Refunds | Sender, recipient, immutable purchase intent, delivery state and reversal behavior. |
| Arena → Progression | Snapshot version, normalized competitive stats, disabled boosts and permitted units. |
| Roster → Analytics | Content versioning across balance patches and replay comparisons. |
| Art → Compliance → Shop | Originality evidence, licenses, asset replacements, fallback thumbnails and promotional materials. |
| Events → Persistence | Event version, timezone, expiration, claimed rewards and post-event handling. |
| Production → All domains | Actual weekly capacity, accountable owners, estimated operating costs and cancellation criteria. |
| UI → Accessibility → Localization | Safe areas, text expansion, dynamic font sizing, color-independent indicators and reduced motion. |

The first nine should be addressed before production implementation.

---

## 5. Top-down sequencing flaws

### 5.1 Wave 3 contains work that belongs before Wave 1

The process calls itself topological, but important dependencies are cyclic.

For example:

- Fight screen depends on animation templates.
- Animation templates depend on rendering performance.
- Rendering performance depends on technical implementation.
- Technical implementation is scheduled after the fight screen is finalized.

Similarly:

- Summoning depends on currency income.
- Currency income depends on progression costs.
- Progression costs depend on stage difficulty.
- Stage difficulty depends on combat simulation and the obtainable roster.

There is no complete paper-only ordering that resolves these dependencies.

### 5.2 Replace the current five waves

| Revised wave | Duration target | Deliverable | Exit evidence |
|---|---:|---|---|
| **0 — Product decisions** | 1–2 days | Root decisions, ten-unit scope, original-IP direction, currency wall and device budget | One-page MVP definition with no unresolved architectural fork. |
| **1 — Combat and rendering proof** | 5–10 working days | Pure simulator, four units, one real 4v4 battle, one finished character, one skin, Auto and manual targeting | Real-phone playback, measured production cost and repeatable 16-hit chain. |
| **2 — Playable vertical slice** | 2–3 weeks | Six units, three stages, team editing, first upgrades, saving and onboarding | Uncoached players understand the chain, improve a team and voluntarily replay. |
| **3 — Public MVP** | 4–8 additional weeks | Ten units, ten stages, Waves, acquisition, progression, three products, telemetry and compliance tests | Stable saves, working economy, tested purchases, playable first 15 minutes. |
| **4 — Learn and expand** | Ongoing | Retention improvements, content releases, better shop, later features | Measured retention, spending, production capacity and profitability. |

These are planning estimates for a small team with meaningful weekly development time. They do not establish a guaranteed delivery date.

### 5.3 Experiments required before detailed Wave 2 planning

#### Experiment A — Is a chase chain actually enjoyable?

Build one polished encounter.

The player should see an enemy launch, get intercepted in the air, slammed, chased horizontally and launched again.

Test:

- Normal speed.
- Double speed.
- Fast resolution.
- Sound disabled.
- Reduced motion.
- A successful chain against a failed chain.
- A deliberately inferior formation.

Pass when at least eight of ten fresh testers understand that the characters are helping each other, and at least six can improve a broken formation without verbal coaching.

#### Experiment B — Does formation order matter enough?

The example team has exactly one eligible chaser per state. Given the same initiating action, rearranging those four characters may leave the entire chase sequence unchanged.

Slot order matters most when two eligible characters compete for a trigger.

Build a fifth unit that competes for High Float and ends the chain early. Let the player repair the formation by moving that unit behind the extender.

That single puzzle is a better demonstration of the game's strategy than another ten explanatory screens.

#### Experiment C — Can the game survive its opening turn?

The current balance target has a fundamental mathematical problem.

With four characters at 1,000 HP each:

- Team HP is 4,000.
- 30% of team HP is 1,200.
- 40% of team HP is 1,600.
- A focused opening chain can therefore deal 120–160% of an average character's HP.

Because chases follow the primary target, this permits a knockout before the opponent acts.

I recommend an ordinary opening chain remove **35–50% of the primary target's HP**, with the worst ordinary equal-power opener remaining below 80%.

#### Experiment D — Test first-mover advantage numerically

I ran an illustrative 10,000-battle mirror model using:

- Four 1,000 HP characters per team.
- 200 ATK, 50 DEF.
- 10% critical chance, 150% critical damage.
- Skill multiplier 1.35, Ult 2.0, Chase 0.35.
- Four compatible chasers, alternating turns, dead-unit skipping and focused targeting.

This intentionally simple model excludes healing, status effects, differing roles, elements and gear.

| Result | Chase model |
|---|---:|
| Average first-chain damage | 386.6 HP |
| Immediate opening knockouts | 0 |
| Average battle duration | 8.33 rounds |
| First-moving side win rate | 84% |

This does **not** predict the finished game's balance. It demonstrates that surviving the first attack is insufficient to establish fair turns. Focus fire and losing units before their scheduled actions can compound a relatively small opening advantage.

The proposed defender-first Arena rule needs simulation before competitive balance is promised.

#### Experiment E — Does the roster exhaust too quickly?

I also modeled a ten-unit pool with:

- Four Rares, three Epics, two Legendaries and one Mythic.
- Three Rares and one Epic already owned.
- Base rates of 60%, 30%, 9% and 1%.
- Pity at 10, 30 and 75 pulls.
- Uniform odds within each rarity.

The calculation tracked ownership probabilities and pity transitions.

| Random pulls | Expected unique units owned, including starters | Approximate duplicate share of pulls |
|---:|---:|---:|
| 5 | 5.84 / 10 | 63% |
| 10 | 6.94 / 10 | 71% |
| 20 | 8.11 / 10 | 79% |
| 40 | 9.03 / 10 | 87% |
| 55 | 9.29 / 10 | 90% |
| 82 | 9.97 / 10 | 93% |

This is a major business finding.

The proposed 40–50 Week 1 pulls would consume most of a ten-unit collection almost immediately. The game needs deterministic duplicate value, mastery goals and strategic alternatives long before it needs additional banner types.

The [mechanics catalog, mechanic 7](/Users/bisheshkhanal/Desktop/projects/roblox-game-research/monetization/MECHANICS_CATALOG.md) independently warns that random acquisition works poorly with small collections.

#### Experiment F — Can the art pipeline actually scale?

Commission or produce:

- One agile fighter.
- One heavy fighter.
- One caster.
- One recolor.
- One genuinely distinct costume edition.
- One complete four-chase sequence.

Record concept, drawing, revision, export, integration and testing time separately.

If one accepted unit takes 24 hours and a skin takes eight, a ten-unit roster with five skins already requires 280 art hours before arenas, UI, effects and marketing.

This determines the business model.

---

## 6. Product, monetization and Roblox blind spots

### 6.1 Auto-first can become Auto-only

The core player decision must be team construction. Otherwise, the player watches a series of predetermined fights, presses upgrade and repeats.

Every session should offer a meaningful decision involving at least one of:

- Which character starts a chain.
- Which competing chase activates first.
- Whether to exchange chain length for healing or protection.
- Which enemy to focus.
- Whether to save an Ult.
- How to counter an enemy defensive mechanic.

I would make the Team Builder the second most polished screen in the entire game, immediately after combat.

### 6.2 The game needs satisfying ordinary attacks

The current presentation plan concentrates on 10-hit and 20-hit milestones.

Most turns will still contain attacks that trigger no additional chases because the team has exhausted its round allowance.

Those turns need short, legible impacts, convincing movement and fast recovery. Otherwise, the first three seconds of each round feel exceptional and the remainder feels like waiting.

### 6.3 The social hub's business case is unproven

If players spend 90% of the session in private battles, a beautiful 20-player hub may deliver very little cosmetic visibility.

Measure:

- Time spent with another player's showcase visible.
- Number of unique players whose collection is actually seen.
- Showcase inspections.
- Skin preview interactions.
- Attempts to recreate another player's team.
- Social activity before and after an upgrade.

A one-tap public combo demonstration could be more commercially useful than a large village.

### 6.4 The shop currently assumes revenue it cannot produce

The three proposed test products are roughly 29, 35 and 49 Robux.

Suppose 1% of daily players buy one item averaging 40 Robux.

**Gross ARPDAU is 0.40 Robux.**

Even with 2% conversion, it reaches 0.80 Robux.

To reach 4 Robux per daily player:

| Daily buyers | Required average daily spend per buyer |
|---:|---:|
| 1% | 400 R |
| 2% | 200 R |
| 3% | 133 R |
| 4% | 100 R |

The initial shop is an appropriate commercial experiment. It cannot validate the mature game's revenue target without measuring purchase frequency, demand for higher-priced cosmetics and the value of permanent products.

### 6.5 Profitability needs a cost model

Using the supplied playbook's ordinary 70% creator share assumption and the standard $0.0038 cash-out rate:

| Daily active players | Gross ARPDAU | Approximate monthly cash-out before costs |
|---:|---:|---:|
| 500 | 1 R | $40 |
| 2,000 | 2 R | $319 |
| 2,000 | 4 R | $638 |
| 5,000 | 4 R | $1,596 |
| 10,000 | 4 R | $3,192 |

For a hypothetical $1,000 monthly art and operating budget, the game needs approximately **3,133 daily players at 4 gross ARPDAU** just to cover that expense.

This excludes labor, tax, acquisition costs, refunds and other deductions.

Roblox's higher US adult exchange rate applies to qualifying earnings and includes avatar and animation requirements. A non-R6 project setting alone does not establish eligibility for every transaction. [Roblox DevEx rates](https://en.help.roblox.com/hc/en-us/articles/13061189551124-Developer-Exchange-Help-and-Information-Page) · [US 18+ eligibility](https://create.roblox.com/docs/production/monetization/18-plus-devex-rate)

Budget against the standard rate.

### 6.6 Compliance requires more than separating two currency names

Roblox identifies paid probability modifiers, enhanced resource drops, paid refreshes and some indirect purchase sequences as paid random item concerns. It also has distinct policy flags for paid random items and trading. [Roblox paid random item guidelines](https://create.roblox.com/docs/production/monetization/paid-random-items)

Potential leaks in the current skeleton include:

- VIP grants Free Gems.
- Premium season rewards include Free Gems.
- Paid drops generate random gear.
- Paid gear can be salvaged for random reforges.
- Paid event tokens can reach a random reward.
- A deterministic paid bundle ends in a random reward.
- Purchased items enter unrestricted player trading.

The economy needs a complete resource-flow audit. An `isPaidRandomItem` boolean on a product is insufficient.

### 6.7 Original characters are a commercial requirement

The founding roster currently relies on customers recognizing existing anime characters.

The proposed mitigation changes names and makes sprites replaceable. It leaves the sales pitch, signature abilities, silhouettes and promotional materials exposed to the same underlying problem.

Roblox explicitly warns that publishing content using another party's IP without permission can result in removal of the content and the account. [Roblox IP licensing guidance](https://create.roblox.com/docs/ip-licensing/creators)

My recommendation is to establish an original fantasy setting, character identities, visual motifs, techniques and fiction. Retain broad anime battle conventions and familiar combat mechanics.

This also makes original seasonal costumes, merchandise, promotional illustrations and future licensing considerably easier to manage.

### 6.8 Missing operational responsibilities

The current plans understate:

- Customer support for missing purchases and inventory disputes.
- Emergency rollback after a broken content update.
- Save migrations and recovery drills.
- Asset moderation delays.
- Exploit monitoring and economic anomaly detection.
- Accessibility and localization.
- Server simulation cost under many simultaneous private battles.
- Team availability during a launch incident.
- Community management and content announcements.
- Revenue and expense ownership.

Each needs an owner before a public release. None requires a new 20-page specification.

---

## 7. Ranked actions before Wave 1

| Rank | Action | Priority |
|---:|---|---|
| 1 | Replace the M0 full-document freeze with a playable combat proof. | Blocking |
| 2 | Adopt original characters and remove franchise-dependent roster requirements. | Blocking |
| 3 | Adopt earnable-only summons and prohibit every paid route into randomized rewards. | Blocking |
| 4 | Lock the public MVP at ten units, ten Story stages, Waves and three paid products. | Blocking |
| 5 | Correct opening damage and first-action fairness requirements. | Blocking |
| 6 | Make the tutorial chain execute through the actual Auto policy. | Blocking |
| 7 | Build the shared `BattleSim.step()` and chain preview contract before detailed unit design. | Blocking |
| 8 | Choose pure 2D combat and commission one complete production-quality art sample. | Blocking |
| 9 | Establish actual engineering and art capacity, maximum spending and cancellation criteria. | Blocking |
| 10 | Model roster saturation, duplicate value and a zero-spend week. | High |
| 11 | Establish ownership of canonical rules, data and milestone decisions. | High |
| 12 | Define the durable purchase, summon and battle settlement model. | High |
| 13 | Define the first-session funnel and test it on physical phones. | High |
| 14 | Demote future social commerce, trading, seasons and real-time PvP to conditional backlog items. | High |
| 15 | Replace unsupported research claims with source grades and measurable hypotheses. | Medium |

---

# Part 2 — Complete decision register

The following resolves the ten founding questions, eight executive decisions, five explicit contract gaps, domain decisions, all 52 explicit leaf questions and the substantive structured TBDs.

Overlapping questions are grouped. Each row contains the proposed decision, reasoning and primary verification risk.

Section references use the linked document heading for each group. Question numbers within sections refer to their order in that file.

---

## 8. Executive decisions and founding game questions

**Sources:** [GAME_DESIGN.md §§3–9](/Users/bisheshkhanal/Desktop/projects/Anime-Combo-Quest/GAME_DESIGN.md:454), [PRD.md §7](/Users/bisheshkhanal/Desktop/projects/Anime-Combo-Quest/docs/PRD.md:162), [CONTRACTS.md §5](/Users/bisheshkhanal/Desktop/projects/Anime-Combo-Quest/docs/CONTRACTS.md:142).

### 8.1 All eight executive decisions

| Item & sources | Recommendation | Rationale | Trade-off / watch-out |
|---|---|---|---|
| **D-01 — Final Title, Setting & Visual Hook** · GDD §9 Q1 | **Anime Combo Quest**. Original floating-island world called the **Shatter Isles**. Warriors form four-person squads to restore fractured sky routes. Thumbnail hook — “Build a four-hero team and unleash a 20-hit anime combo.” | The title communicates the activity immediately. An original world accommodates varied fighting styles. | Check title availability and whether people understand the game from its thumbnail alone. |
| **D-02 — Gacha / Paid-Random-Item Strategy** · GDD §6.2 · Contracts §5 Q2 | **Option A.** Earnable-only summon gems. Direct Robux purchases for fixed benefits. No paid gem currency. No paid randomized drops. | Preserves collection excitement while sharply reducing compliance complexity. | Direct purchases and cosmetics must generate enough demand to fund development. |
| **D-03 — Team Size & Art Production Reality** · GDD §8 and §9 Q10 | Founder-led design and integration with a commissioned pixel artist responsible for production templates and finished units. **64×64 cells. Six-unit slice, ten-unit public MVP, fourteen-unit first expansion.** | Establishes a manageable content budget. | Actual artist availability and cost remain unconfirmed. |
| **D-04 — Core Monetization Red Lines** · GDD §5.12 and §9 Q9 | Free 1x, 2x, animation summary and summon skip. No paid speed, power, luck, ranked attempts or revives. Maximum single SKU 1,299 R. | Protects Auto-first accessibility and competitive integrity. | Gives up a potentially effective speed seller. Test cosmetic and helper demand early. |
| **D-05 — Duplicate Unit Rule** · GDD §9 Q5 | One owned copy per character. Every duplicate converts into universal Awakening Shards at 5/10/25/50 by rarity. No duplicate units in a formation. | Keeps the collection screen manageable and guarantees useful duplicate value. | Monitor shard inflation once the roster becomes mostly complete. |
| **D-06 — Social Hub Scope** | Compact 3D R15 plaza with a pixel follower, Summon Altar, battle gate and combo demonstration. Battle overlays stay in the same server. | Supplies visible ownership with relatively little environment production. | Test whether players actually observe one another on phones. |
| **D-07 — Gear & Pet MVP Boundary** · GDD §9 Q6–7 | Two gear slots. Basic deterministic equipment in MVP. Pets in Update 1. | Preserves team-building depth without overwhelming the first collection screens. | Keep gear bonuses sufficiently small that chain composition remains decisive. |
| **D-08 — Platform & Target Device Baseline** | Landscape mobile first, desktop supported. Baseline 4 GB Android phone around Snapdragon 665 performance and iPhone SE 2020 class. Stable 30 FPS minimum, 60 FPS target. | Four-versus-four side-view combat needs horizontal space. | Physical-device testing must confirm that nominal specifications predict acceptable performance. |

### 8.2 Remaining founding questions

| Item & sources | Recommendation | Rationale | Trade-off / watch-out |
|---|---|---|---|
| **GDD §9 Q2 — Exact cooldown values and chase damage** | Attack 0, Skill 3, Ult 5. Skills available on first turn. First Ult on the third personal turn. Standard Chase multiplier 0.35 ATK before mitigation. | Predictable timing allows players to learn kits quickly. | Test whether battles last long enough to use an Ult. |
| **GDD §9 Q3 — Status effect numbers** | Burn 30% caster ATK per tick, Poison 3% target max HP per stack, Shield 15% recipient max HP, Silence one turn, Stun one turn. | Small numbers and predictable durations fit the five-status system. | Control-heavy teams and boss Poison damage need focused testing. |
| **GDD §9 Q4 — Should chasing reduce Ult cooldown?** · Gameplay overview Q1 | **No.** | A successful chase already grants additional damage and utility. Cooldown refunds compound the advantage and complicate timing. | Add an exceptional passive only after sufficient balance data exists. |
| **GDD §9 Q8 — Rarity names and summon rates** · Contracts §5 Q1 | Rare 60%, Epic 30%, Legendary 9%, Mythic 1%. Keep familiar English names. | Easy to recognize and explain. | A ten-unit collection saturates rapidly. |
| **GDD §5.11 — Battle length** · Gameplay overview Q2 | Normal Story 35–55 seconds at 2x, bosses 60–90 seconds, Waves 15–25 seconds each, Arena 60–90 seconds. Target 4–6 ordinary rounds. | Supports short mobile interactions and a natural multi-battle session. | Actual timing depends heavily on chain density and networking. |
| **GDD §5.4 — Optional Guard** | Exclude Guard from the first playable roster. Reserve a future targeting tag. | Taunt and Shield already demonstrate tank utility. | Guard introduces damage redistribution and death-order complexity. |
| **GDD §6.9 — Draft launch roster** | Replace with ten original characters covering all roles and elements. | Removes dependence on franchise recognition and corrects roster imbalance. | Original characters need a stronger visual identity and story hook. |
| **GDD §7.3 — Repository and workflow** | Rojo, pinned dependencies, Wally where needed, StyLua, Selene, strict Luau, Lune tests and protected main branch. | Appropriate lightweight engineering stack. | A solo contributor should use automated checks and scheduled outside reviews instead of permanently blocking every change. |

---

# Domain 01 — Gameplay

## 9. Combat system

**Sources:** [Gameplay overview §4](/Users/bisheshkhanal/Desktop/projects/Anime-Combo-Quest/docs/01-gameplay/OVERVIEW.md:47), [combat-system.md §§3–5](/Users/bisheshkhanal/Desktop/projects/Anime-Combo-Quest/docs/01-gameplay/combat-system.md:33), [GDD §§5.1–5.11](/Users/bisheshkhanal/Desktop/projects/Anime-Combo-Quest/GAME_DESIGN.md:60), [Contracts §§1.1–1.6](/Users/bisheshkhanal/Desktop/projects/Anime-Combo-Quest/docs/CONTRACTS.md).

### 9.1 Combat mathematics

| Item & sources | Recommendation | Rationale | Trade-off / watch-out |
|---|---|---|---|
| §3.1 Base damage | `round(ATK × multiplier × K/(K+DEF) × element × crit)`, minimum 1 for damaging moves. Start at `K=100` for the reference level and scale K with the reference stat curve. | Smooth mitigation that cannot produce negative damage. | Percentage DEF scaling must stay aligned with level growth. |
| §3.1 Attack | 1.00 single-target. | Establishes the baseline players can compare against. | Reduce to 0.85 on attacks with valuable additional utility. |
| §3.1 Skill | 1.35 single-target or 0.70 per AoE target. | A clear upgrade over Attack with limited opening burst. | Control-heavy Skills must spend part of this damage budget. |
| §3.1 Ult | 2.00 single-target or 1.05 per AoE target. | Makes the third-turn payoff noticeable. | Ensure four simultaneous AoE Ults cannot decide every fight. |
| §3.1 Chase | 0.35 baseline, 0.25 with useful utility, 0.45 for a dedicated finisher. | Keeps chain damage meaningful while preserving the central attack. | Each hit within a chase splits the same total damage. |
| §3.1 Crit | Base 10% chance, 150% total damage. Effective chance capped at 50%, damage capped at 200%. | Easy-to-understand gear progression. | High variance can undermine fair openings. |
| §3.1 Element advantage | +15% damage, +10 percentage points critical chance. | Enough to reward correct targeting. | Prevent elemental counter-picking from overriding team synergy. |
| §3.1 Glancing | −15% damage, critical chance zero, unchanged status chance. | Provides consistent disadvantage without adding another status rule. | Display the glancing result clearly. |
| §3.1 Light and Dark | Mutual +15% damage and +10 percentage points critical chance. Neutral against core elements. | Maintains the founding design's simple exception. | Avoid concentrating too much offensive power in Light/Dark units. |
| §3.1 Status resistance | `clamp(moveChance + casterStatusChance − targetStatusResist, 0.15, 0.85)` for resistible debuffs. Explicit immunity overrides the calculation. | Keeps both status offense and defense useful. | Guaranteed scripted effects need a distinct data flag. |
| §2 and §6 Opening damage | Target 35–50% of primary HP on a neutral full chain and ≤20% combined team HP. No ordinary equal-power opening KO in the reference test suite. | Corrects the original survivability conflict. | Measure maximum geared and elemental burst separately. |

**Worked opening example**

At 200 ATK, 50 DEF and `K=100`:

- Skill damage is 180.
- Each ordinary Chase deals approximately 47.
- Four Chases add approximately 188.
- Total is approximately 368 against a 1,000 HP target.

That is a satisfying 16-hit opening worth approximately 37% of the target's life, while leaving room for a response.

### 9.2 Status effects

| Item & sources | Recommendation | Rationale | Trade-off / watch-out |
|---|---|---|---|
| §3.2 Burn | Snapshot 30% caster ATK at application. Two target-turn ticks. Reapply refreshes duration and keeps the stronger potency. | Predictable damage and minimal bookkeeping. | Avoid indefinitely preserving an exceptional temporary buff. |
| §3.2 Poison · §5 Q1 | 3% max HP per stack per target turn. Three stacks maximum. Each stack lasts two turns. Boss cap per stack equals 30% of the caster's snapshotted ATK. | Makes Poison an anti-tank strategy without trivializing bosses. | A fourth-stack passive must explicitly define its contribution. |
| §3.2 Stun | One skipped personal turn. Cannot chase. Cooldowns continue. After resolving, immunity lasts through the end of the next personal turn. | Prevents rapid repeated lockouts. | Do not allow simultaneous control effects to bypass immunity. |
| §3.2 Silence | One personal turn, Attack only. Chases remain available and cooldowns tick. | Provides a softer alternative to Stun. | Reserve two-turn Silence for a later exceptional kit if needed. |
| §3.2 Shield | 15% recipient max HP for two turns. Keep the larger remaining shield. Damage-over-time effects consume Shield first. | One obvious protection rule. | Reapplying weaker shields should not perpetually refresh stronger ones. |
| §3.2 Cleanse | Remove one debuff in priority order of Stun, Silence, Poison, Burn. Removing Poison removes one stack. | Makes Auto healing predictable. | Clearly communicate the priority on inspection. |
| §3.2 Super Armor | Evaluate immediately before applying each combo state, after that action's damage is resolved. | Conditional armor can visibly break before the chase begins. | Test exact 50% HP and shield-break boundaries. |

### 9.3 Resolution order and combat edge cases

| Item & sources | Recommendation | Rationale | Trade-off / watch-out |
|---|---|---|---|
| §3.3 Turn-start order | Clear physical combo state → resolve periodic damage → check defeat → snapshot control restrictions → tick cooldowns → act or skip → expire consumed durations → conclude turn. | Removes ambiguous one-turn status behavior. | Test effects applied before and after the recipient's scheduled turn. |
| §3.3 Starting Ult CD | First usable on personal turn 3. Skill used on turn 1 becomes ready on turn 4. Ult used on turn 3 becomes ready on turn 8. | Explicit examples prevent off-by-one disagreements. | Track personal turns independently of rounds. |
| §3.3 Chase CD reduction | No reduction. | Prevents runaway chain-team advantages. | Monitor how often players actually see Ults. |
| §3.3 Mid-chain death | End the chain immediately after the lethal action. Unused chasers remain eligible. Never retarget a continuing chain. | Predictable and readable. | Cosmetic remaining hit ticks cannot produce additional damage or rewards. |
| §3.3 Multiple Taunts | Only living taunting targets are legal. Choose lowest slot among them for Auto. Manual selects any legal taunter. | Simple targeting priority. | Avoid overlapping full-duration team Taunts in the early roster. |
| §3.3 Guard | Deferred. Future Guard redirects 30% of single-target direct damage, never AoE or periodic damage, and disables while stunned. | Gives a concrete future rule without delaying the MVP. | Prevent recursive Guard and multiple redirections. |
| §3.3 Wave transitions | Story encounters start fresh. Infinite Waves carry HP and cooldowns, clear temporary statuses between waves, heal 10% max HP after each boss and reset chase allowances. | Establishes endurance without preserving awkward pending effects. | Ensure the first wave after a checkpoint is viable. |
| §3.3 Stall prevention | Story and Arena limit 15 rounds. At timeout, compare surviving team HP fractions, then living count. Exact ties are a draw. | Avoids invisible escalating combat rules. | Do not award rating or farming rewards for intentional draws. |
| §5 Q2 — Starter's Chase eligibility | Starting a chain consumes no Chase. Performing its own later Chase consumes the normal once-per-round allowance. | Preserves the 16-hit example. | Centralize eligibility to avoid differing interpretations. |
| §5 Q3 — Arena attacker adjustment | Reserve a configurable attacker modifier with a default of zero. Apply no bonus until real matchup evidence requires it. | Prevents balancing against an untested assumption. | Examine selection bias before interpreting attacker win rate. |

### 9.4 Auto AI

| Item & sources | Recommendation | Rationale | Trade-off / watch-out |
|---|---|---|---|
| §3.4 Healing | Heal below 65% HP or cleanse a priority control effect. Choose the lowest HP fraction, then lowest slot. | Prevents wasting healing on full-health allies. | Adjust after watching real battles. |
| §3.4 Shielding | Shield the lowest effective-HP ally without a stronger active shield. Use a team shield when at least two allies are exposed. | Makes support units useful on Auto. | Avoid overengineering future damage prediction. |
| GDD §5.9 Offensive priority | Respect Taunt, then focus, then lethal opportunity, then prospective chain length, elemental advantage, lowest HP fraction and slot. | Prioritizes chain formation and useful target selection. | A greedy longest-chain policy can waste actions on nearly defeated targets. |
| GDD §5.9 Move selection | Ult → Skill → Attack, excluding unusable or wasteful moves. Permit Attack over Skill when it creates at least two additional chase links. | Keeps Auto predictable while preserving the fantasy. | Show the expected Auto opener in the Team Builder. |
| GDD §5.5 Existing combo states | Trigger chases only on a new state application. An existing state remains visible until cleared but cannot retrigger by itself. | Removes ambiguity and accidental repeated chains. | Use separate fields for state presence and activation. |

---

## 10. Fight screen and controls

**Source:** [fight-screen.md §§3–5](/Users/bisheshkhanal/Desktop/projects/Anime-Combo-Quest/docs/01-gameplay/fight-screen.md:29).

| Item & sources | Recommendation | Rationale | Trade-off / watch-out |
|---|---|---|---|
| §3.1 Screen layout | Use a 960×540 reference canvas. Reserve top 14% for the turn strip and controls, middle 64% for combat and bottom 22% for actions. | Leaves the characters and chain motion dominant. | Reflow for wider phones and safe insets. |
| §3.1 Battlefield | Two staggered pairs per side, mirrored positions, clear slot labels and central combat space. No positional gameplay effects. | Supports readable 4v4 formations. | Vertical spacing must accommodate HP bars and floating targets. |
| §3.1 Combo counter | Upper-center, below the turn bar. Chaser portrait slides from the acting side. | Keeps the target and damage readable. | Prevent simultaneous banners from covering units. |
| §3.1 Manual dock | Active portrait, Attack, Skill, Ult and prospective chase count. Use at least 48×48 logical touch targets. | Fits the one-card and phone-first pillars. | Test actual physical tap size rather than reference-canvas dimensions alone. |
| §3.2 Manual targeting | Tap move, then target. Double-tap selected move to confirm Auto's suggested target. | Two deliberate taps for the principal decision. | Disable stale target submissions. |
| §3.2 Focus | One tap places focus, second removes it. Clear on death. Taunt overrides temporarily. | Gives meaningful control without requiring Manual. | The reticle should indicate suspended focus during Taunt. |
| §3.2 Inspect | Hold for 350 ms on touch, hover on desktop. Display status duration and relevant combat properties. | Reduces HUD clutter. | A hold must never submit an attack. |
| §3.2 Taunt | Lock icon on valid targets, dim invalid targets and show a short explanation. | Teaches through behavior. | Disabled targets should remain inspectable. |
| §3.3 Chain start | 450 ms at 1x. | Establishes the initiating action clearly. | Avoid excessive wind-up on ordinary attacks. |
| §3.3 Each Chase | 420 ms baseline at 1x, with multi-hit allowance up to 650 ms. | Four links remain readable without dragging. | Test long multi-hit chains at 2x. |
| §3.3 Ten hits | Accent color change, rising audio sting, short speed-lines. No extra gameplay delay. | Rewards successful construction. | Avoid repetitive noise. |
| §3.3 Twenty hits | Gold burst, short camera punch and 80 ms finishing hold. | Provides a recognizable high-combo milestone. | Respect reduced-motion settings. |
| §3.3 Super Armor | 180 ms metallic deflection cue and visible armor label. | Explains why the expected follow-up failed. | Do not show an incorrect knockback first. |
| §3.4 Victory | Show highest combo, earned rewards, stars and one-tap Next, Replay or Hub. | Sustains session flow. | Limit reward animations to approximately one second. |
| §3.4 Defeat | One specific diagnostic tip, Retry and Edit Team. No commerce prompt. | Turns the loss into a solvable team-building problem. | Tips must reflect actual battle data. |
| §3.4 Endless revive | No paid revive. Retry from the latest earned checkpoint. | Avoids monetizing frustration and competitive distortion. | Check whether long runs retain enough stakes. |
| §5 Q1 — Manual input | Authoritative server steps with validated intent and returned event slice. | Supports toggles, targeting and deterministic replay. | Measure latency on mobile connections. |
| §5 Q2 — Exact chain preview | Show potential chase count, unit sequence and hit count under current public conditions. Label it as potential when a death or conditional defense can interrupt it. | Strong teaching tool. | Never promise contingent outcomes or reveal future RNG. |
| §5 Q3 — Render pipeline | Pure 2D `ScreenGui` with `ImageLabel` sprite playback. | Full composition control, predictable pixel alignment and simple VFX integration. | Validate performance under an active 3D hub. |

---

## 11. Roster and kit design

**Source:** [roster-and-kits.md §§3–5](/Users/bisheshkhanal/Desktop/projects/Anime-Combo-Quest/docs/01-gameplay/roster-and-kits.md:30).

### 11.1 Launch matrix

| Rarity | Tank | Healer | Support | DPS | Total |
|---|---:|---:|---:|---:|---:|
| Rare | 1 | 1 | 0 | 2 | 4 |
| Epic | 0 | 1 | 2 | 0 | 3 |
| Legendary | 1 | 0 | 0 | 1 | 2 |
| Mythic | 0 | 0 | 1 | 0 | 1 |
| **Total** | **2** | **2** | **3** | **3** | **10** |

Each element receives two units. The first four units form a full free chain.

### 11.2 Recommended original roster

These are concrete concept directions for the planning matrix. They replace the one-to-one franchise inspirations.

Abbreviations are HF for High Float, LF for Low Float, KD for Knockdown and KB for Knockback.

| Unit | Rarity | Element | Role | Chase link | Main identity |
|---|---|---|---|---|---|
| **Kiteblade** | Rare | Wind | DPS | LF → HF | Folding wind-blade duelist |
| **Cinder Bell** | Epic | Fire | Support | HF → KD | Bell percussion and burning sound waves |
| **Breakwater** | Rare | Water | Tank | KD → KB | Tidal shield and anchor strikes |
| **Dawn Weaver** | Rare | Light | Healer | KB → LF | Radiant threads and cleansing |
| **Inkfang** | Rare | Dark | DPS | HF → End | Ink-claw burst finisher |
| **Mist Lantern** | Epic | Water | Healer | KD → LF | Healing lantern and mist barrier |
| **Brasswing** | Epic | Wind | Support | KB → HF | Clockwork wings and displacement |
| **Kilnkeeper** | Legendary | Fire | Tank | LF → KD | Ceramic armor and protective seals |
| **Sunwheel** | Legendary | Light | DPS | HF or LF → KB | Orbiting solar blades |
| **Night Conductor** | Mythic | Dark | Support | KD or KB → LF | Shadow instruments and control |

### 11.3 Starter team's guaranteed combo

| Step | Move | Incoming state | Outgoing state | Hits | Running total |
|---|---|---|---|---:|---:|
| 1 | Kiteblade Skill | — | HF | 4 | 4 |
| 2 | Cinder Bell Chase | HF | KD | 4 | 8 |
| 3 | Breakwater Chase | KD | KB | 3 | 11 |
| 4 | Dawn Weaver Chase | KB | LF | 2 | 13 |
| 5 | Kiteblade Chase | LF | HF | 3 | **16** |

The final High Float finds no remaining eligible chaser.

Unlike the original sample, this chain starts with the move Auto actually selects.

### 11.4 Kit and roster decisions

| Item & sources | Recommendation | Rationale | Trade-off / watch-out |
|---|---|---|---|
| §3.1 Roster count and distribution | Use the ten-unit matrix above. | Covers all elements and roles within the original MVP ceiling. | A small pool demands strong duplicate value. |
| §3.2 Chase graph | At least two accessible ways to produce each state, one guaranteed free four-link cycle and one competing finisher for the tutorial puzzle. | Gives players meaningful choices with few units. | Do not require two finishers for every state at ten units. That would inflate the roster. |
| §3.2 Starter grant | Grant the four named starters permanently after the prologue. Explicitly label them as guaranteed rewards. | Every player can execute the fantasy regardless of luck. | Random pulls must still provide exciting alternatives. |
| §3.3 Kit specification | Five parts exactly. All damaging moves reference a valid template. Each hero has one obvious job and one chase link. | Preserves card readability. | Avoid unique scripts per character. |
| §3.3 Rarity differentiation | Rare units have efficient simple links. Epic units add utility. Legendary and Mythic units gain flexible triggers or conditional passives. No rarity stat multiplier. | More choices at higher rarity without invalidating free characters. | Dual-trigger units must not become compulsory. |
| §3.4 Duplicates | Universal shards at 5/10/25/50. Maximum-awakening excess remains useful in the exchange shop. | Supports the high duplicate share demonstrated above. | Audit exchange prices alongside incoming shard quantities. |
| §3.5 Expansion cadence | One additional unit every four weeks after the first expansion, with challenge stages between releases. | Sustainable starting assumption for a small team. | Increase frequency only after measuring actual throughput. |
| §5 Q1 — Copy last enemy combo state | Reserve for a future original unit. Copy the most recently applied enemy-produced state during the current battle. Use Low Float when no history exists. | Deterministic, understandable and easy to preview. | Store the copied state in the combat log and snapshot. |
| §5 Q2 — Rare viability | Yes. Make every starter capable of reaching endgame through leveling and awakening. | Supports deep team construction and fair progression. | Track late-game pick rates, including free teams. |
| §5 Q3 — Phase 2 vs. Phase 3 count | Ten public-test units and fourteen first-expansion units. | Keeps production credible. | Do not market a giant collection before it exists. |
| Super Armor allocation | Zero at initial public release. One conditional Super Armor unit at fourteen units, with a non-Taunt kit. | Lets players learn chains before encountering hard counters. | Ensure armor does not suppress the game's defining mechanic too frequently. |

---

## 12. Progression, gear and pets

**Source:** [progression-gear-pets.md §§3–5](/Users/bisheshkhanal/Desktop/projects/Anime-Combo-Quest/docs/01-gameplay/progression-gear-pets.md:28).

### 12.1 Progression decisions

| Item & sources | Recommendation | Rationale | Trade-off / watch-out |
|---|---|---|---|
| §3.1 Level cap | Level 30 in public MVP. | Thirty useful levels are sufficient for ten stages and an endurance mode. | Keep room for later chapter expansion. |
| §3.1 Stat growth | HP and ATK grow by 3% of base per level, DEF by 2%. No rarity multiplier. | Predictable curves and manageable power gaps. | Maintain a consistent defense reference curve. |
| §3.1 Role profiles | Reference DPS 1,000 HP/200 ATK/50 DEF. Tank 1,300/145/75. Support 1,050/170/55. Healer 1,000/160/50. | Gives roles immediately understandable strengths. | Validate actual effective HP and support output. |
| §3.1 Level costs | For next level from current `L`, cost `10 + 5L` XP and `20 + 10L` Gold. | Easy to model and progressively more expensive. | Tune the entire economy from the same constants. |
| §3.1 Leveling UX | +1, +5 and affordable maximum. Show before/after stats and exact total price. | Keeps upgrading quick on a phone. | Avoid accidental expenditure of all resources. |
| §3.2 Awakening tiers | Three tiers costing 25, 50 and 100 universal shards plus 500, 1,000 and 2,000 Gold. | Creates a longer duplicate sink without excessive complexity. | Verify that a player can awaken favorite characters at a satisfying pace. |
| §3.2 Awakening effects | Tier 1 improves the existing passive by 10% relative. Tier 2 improves Ult potency by 10%. Tier 3 adds 5% base HP/ATK and a cosmetic frame. | Makes upgrades visible while preserving five-part kits. | Structural passives need explicitly authored equivalent upgrades. |
| §3.5 Team power | Use a server-derived reference score based on normalized HP, ATK and mitigation. Set starter squad at 1,000. Exclude chase synergy from displayed raw power. | Lets players discover that formation can outperform apparent power. | Avoid representing the number as a guaranteed outcome. |
| §3.5 Difficulty bands | Chapter 1 from 900–1,400; Chapter 2 from 1,400–1,900; Chapter 3 from 1,900–2,400. Waves 10/25/50/100 at 1,300/1,700/2,300/3,400. | Gives the simulator concrete comparison points. | Revisit after the reference team and progression curve stabilize. |
| §3.5 Strategic advantage | A coherent chain team should reliably defeat an incoherent team with 15% higher reference power. Use 25% as an exceptional matchup. | Makes composition valuable. | Test using controlled matchup samples. |

At these proposed level costs, taking one character from Level 1 to Level 30 costs 2,465 XP and 4,930 Gold. A full four-character squad costs 9,860 XP and 19,720 Gold before awakening and gear.

### 12.2 Gear decisions

| Item & sources | Recommendation | Rationale | Trade-off / watch-out |
|---|---|---|---|
| §3.3 and §5 Q1 — Slot count | **Two. Weapon and Charm.** | Eight equipped items across the entire team are manageable. | Extra slots would multiply sorting and balance work. |
| §3.3 Main stats | Weapons grant ATK. Charms grant HP or DEF, selected by item archetype. | Simple equipment comparison. | Keep high-rarity versions within modest power bands. |
| §3.3 Secondary stats | One secondary stat from Crit Rate, Crit Damage, Status Chance or Status Resist. | Allows specialization without complicated item inspection. | Introduce a second substat only after actual demand. |
| §3.3 Gear quality | Three grades, Common, Refined and Masterwork. Fixed archetype stats and visible upgrade values. | Clear progression without another large probability system. | Distinguish gear grade visually from character rarity. |
| §3.3 Set bonuses | None during MVP. | Team formation already supplies the strategic layer. | Consider two-piece defensive sets later for Arena. |
| §3.3 Upgrades | +0 to +5, always successful. Next level costs `10 × nextLevel` Ore and `50 × nextLevel` Gold. | Predictable resource sink. | A fully upgraded item costs 150 Ore and 750 Gold. |
| §3.3 Reforging | Choose a replacement secondary stat for 50 Ore and 250 Gold. No random reroll. | Useful deterministic sink with clean policy boundaries. | Check whether finished gear becomes too easy to acquire. |
| §3.3 Salvage and storage | 150 free gear slots. Salvage for 5/10/20 Ore. Protect equipped, favorited and upgraded items by default. | Generous initial inventory and simple cleanup. | Introduce expansion only when real users reach the limit. |
| §5 Q2 — Free swapping | Yes, always free outside active battles. | Encourages team experimentation. | Snapshot equipped gear at battle start. |
| §5 Q3 — Universal awakening | Yes. Universal shards are farmable through regular play and duplicates. | Ensures rare acquisitions can be developed without repeated copies. | Prevent excess material from becoming worthless. |

### 12.3 Pets

GDD §6.4 and §9 Q7 specify one passive and one opening effect per pet. Keep that constraint.

Launch six pets in Update 1.

| Pet | Team-wide passive | Battle-start effect |
|---|---|---|
| Stonebud | +3% HP | Shield the lowest-HP ally for 5% max HP. |
| Ember Finch | +3% ATK | Increase the first basic attack's damage by 5%. |
| Riverling | +5% healing received | Shield the healer for 5% max HP. |
| Cloud Moth | +4 percentage points Status Resist | Reduce the first incoming debuff's application chance by 10 points. |
| Brass Beetle | +3% DEF | Shield the tank for 8% max HP. |
| Moon Hare | +3 percentage points Crit Rate | Increase the first non-damaging support effect by 5%. |

| Item & sources | Recommendation | Rationale | Trade-off / watch-out |
|---|---|---|---|
| §3.4 Acquisition | Select one free pet through a Chapter 2 quest. Unlock others through deterministic Wave milestones and crafting. | Extends collection without creating another banner. | Costs must not compete heavily with unit leveling. |
| §3.4 Upgrades | Five pet levels using Gold and existing XP. Upgrade only passive magnitude, by 10% relative per level. No fusion. | Avoids another resource economy. | Cap aggregate effects and validate opening damage. |
| §3.4 Follower | One equipped pet visible beside the showcase unit in the hub. | Adds inexpensive visible ownership. | Cull distant pets before player avatars. |
| §3.4 Competitive effects | Disabled in ranked Arena initially. | Keeps competitive balancing manageable. | Communicate the exclusion in Arena rules. |

---

## 13. Onboarding and quests

**Source:** [quests-and-onboarding.md §§3–5](/Users/bisheshkhanal/Desktop/projects/Anime-Combo-Quest/docs/01-gameplay/quests-and-onboarding.md:29).

### 13.1 First 15 minutes

| Time | Experience | Intended result |
|---|---|---|
| 0–10 seconds after readiness | Enter battle. Tap the highlighted opening action or let Auto act. | Immediate participation. |
| 10–25 seconds | The starter Skill triggers the guaranteed 16-hit chain. | Understand the game's distinguishing feature. |
| 25–60 seconds | Win, retain the four starters and see the next objective. | Establish ownership. |
| 1–2 minutes | Open the earned summon reward and inspect a card. | Introduce collection. |
| 2–4 minutes | Clear Stages 1–2 and level one unit. | Establish the progression loop. |
| 4–6 minutes | Stage 3 teaches focus targeting. Stage 4 offers optional manual targeting. | Introduce agency. |
| 6–9 minutes | Stage 5 mid-boss and a short formation puzzle. | Demonstrate team-building depth. |
| 9–12 minutes | Equip first gear, try an alternate composition and clear Stages 6–7. | Establish investment. |
| 12–15 minutes | Attempt a harder stage, claim quests and see progress toward the next unlock. | Create a reason to return. |

The timeline is a test target. Faster players should always be allowed to advance.

### 13.2 Open questions and unlocks

| Item & sources | Recommendation | Rationale | Trade-off / watch-out |
|---|---|---|---|
| Gameplay overview Q3 and §3.2 — Chases | Active from the first action. | Chases are the main promise. | Keep introductory explanations minimal. |
| §3.2 Summon and leveling | After prologue and Stage 1 respectively. | Quickly teaches ownership and investment. | Avoid forcing a long multi-pull animation. |
| §3.2 Manual and focus | Focus tutorial at Stage 3. Manual introduced at Stage 4. Settings allow earlier access. | Keeps the opening accessible to casual players. | Avoid frustrating experienced players. |
| §3.2 Team Builder | Available immediately after prologue, actively taught at Stage 5. | Players can experiment early without a mandatory lesson. | Instrument the first successful voluntary change. |
| §3.2 Gear | Equip at Stage 6, upgrade at Stage 8. | Provides progression after the first team-building lesson. | Introduce only one item type per explanation. |
| §3.2 Waves and Awakening | Waves unlocked at Stage 10. Awakening introduced with the first 25 shards after Stage 8. | Provides a post-chapter goal while avoiding an inaccessible upgrade prompt. | Ensure adequate shards are available. |
| §3.2 Reforging, pets and Arena | Reforge after Wave 10. Pets after Chapter 2 Stage 3. Arena after Chapter 2 completion, when released. | Gives progression a clear order. | Hide unavailable future content. |
| §3.2 Endgame | Raids after Chapter 3. Auction house only when its separate release gate passes. | Prevents premature complexity. | Do not advertise unfinished modes. |
| §5 Q1 — Skip guided FTUE | Yes. Allow skip immediately after the prologue and remember it. | Respects returning players and alternate accounts. | Skipping must preserve all guaranteed grants. |
| §5 Q2 — Recurring Combo Trials | Yes. One optional formation puzzle per chapter. | Low-cost content that teaches the actual game. | Avoid repeating identical solutions. |
| §5 Q3 — First 15-minute summons | Five random pulls plus four guaranteed starter characters. | Prevents excessive early saturation of the ten-unit pool. | Compare early collection satisfaction against a ten-pull test cohort. |

### 13.3 Quest structure

| Item & sources | Recommendation | Rationale | Trade-off / watch-out |
|---|---|---|---|
| §3.3 Main quest | One active contextual objective, with a direct navigation button. | Always answers what to do next. | Never direct players to an unavailable feature. |
| §3.3 Dailies | Five tasks, complete any three for the main daily reward. Examples include three victories, ten chases, one upgrade, one team test and three Waves. | Supports roughly 10–15 minutes of ordinary play. | Substitute unavailable tasks for early players. |
| §3.3 Weeklies | Five tasks with a completion threshold of three. Include victories, cumulative chases, a new best combo, progression and Wave milestones. | Encourages return without requiring every day. | Do not require purchases or specific rare characters. |
| §3.3 Achievements | One-time rewards at 10, 15 and 20 hits, first four-link chain, roster milestones and chapter mastery. | Rewards learning and accomplishment. | Prevent the practice dummy from granting progression rewards. |
| §3.4 Trigger contract | Use `BATTLES_WON`, `MAX_COMBO_REACHED`, `CHASES_TRIGGERED`, `UNITS_LEVELED`, `SUMMONS_PERFORMED`, `WAVES_CLEARED`, `ARENA_PLAYED`, `GEAR_UPGRADED`, `TEAM_TESTED` and `STORY_CLEARED`. | A reusable server event vocabulary. | Distinguish cumulative totals from maxima and one-time events. |
| §3.1 Disconnect fallback | Persist each completed milestone and its grant together. Resume at the next unfinished objective. | Prevents repeated tutorials and duplicate starter grants. | Test disconnects before and after every reward. |

---

## 14. Modes and social systems

**Source:** [modes-and-social.md §§3–5](/Users/bisheshkhanal/Desktop/projects/Anime-Combo-Quest/docs/01-gameplay/modes-and-social.md:28).

| Item & sources | Recommendation | Rationale | Trade-off / watch-out |
|---|---|---|---|
| §3.1 Story size | One chapter of ten stages at public MVP, with miniboss at 5 and boss at 10. | Matches the lean founding scope. | Extend with harder variants after measuring completion time. |
| §3.1 Stars | One for victory, one for no ally defeat, one for the stage-specific combo objective. | Rewards chain mastery and survival. | Avoid forcing very high damage that kills before a chain finishes. |
| §3.1 Chapter chests | At 10, 20 and 27 stars out of 30. Fixed Gold, XP, Ore and cosmetic rewards. | Allows meaningful rewards without requiring perfection. | Include these in the economy ledger. |
| §3.1 Teaching sequence | Chapter 1 covers basic chains, elements, Shield and Taunt. Chapter 2 covers Poison, Silence and competing links. Chapter 3 introduces conditional armor. | Gradual rule introduction. | Avoid introducing an effect without giving the player a counter. |
| §3.2 Infinite Waves | Boss every five waves. One additional difficulty modifier every ten. | Short accomplishments suitable for mobile sessions. | Avoid infinitely stacking arbitrary numerical modifiers. |
| §3.2 Checkpoints | Permanent checkpoint every ten completed waves. Resume at the following wave with a fresh team. | Eliminates repetitive early grinding. | Prevent checkpoint resets from granting repeated one-time rewards. |
| §3.2 Scaling | Begin around Chapter 1 boss strength. Increase base enemy stats approximately 2% per wave initially, then use predictable difficulty bands and team changes. | Easy first curve to simulate. | Calibrate against the reference power milestones. |
| §3.2 Rewards | Repeatable Gold and XP. Fixed Ore and gear at boss milestones. Gems only for designated first clears. | Controls the free summon supply. | Avoid unlimited high-value gem or shard farming. |
| §3.2 Auto-repeat | Free. Continue until defeat, chosen checkpoint or user-defined run count. | Fits Auto-first play. | Enforce legal server pacing and prevent unattended economy abuse. |
| §5 Q1 — Training Dummy | Yes, as a small MVP feature. One-tap private test with optional server-verified public result. | Especially valuable for understanding chain construction. | No farmable rewards or unverified leaderboard scores. |
| §5 Q2 — Stamina | **No stamina.** | More experimentation, fewer interruptions. | Economy design must tolerate unlimited ordinary play. |
| §5 Q3 — Defense replays | Yes. Retain the latest ten Arena defense records for seven days from the Arena update onward. | Provides actionable competitive feedback. | Preserve the relevant simulator and content versions. |
| §3.4 Arena tickets | Five free attacks daily, cap ten stored, no purchases. | Limits repetitive rating farming fairly. | Simulate whether five fights are enough to establish ratings. |
| §3.4 Matchmaking | Initial Elo 1,000, `K=24`, search ±100 then widen to ±250. Three opponents per refresh. Avoid recent repeats. | Straightforward small-population matching. | Mark bots clearly and exclude them from competitive win-rate analysis. |
| §3.4 Seasons | Four weeks. Reset to `1000 + 0.5 × (rating − 1000)`. Bronze, Silver, Gold, Platinum and Champion. | Predictable progression with moderate soft resets. | Award cosmetics and fixed resources instead of competitive power. |
| §3.4 Competitive fairness | Normalize combat level, gear budget and awakening strength. Provide a rotating set of free counter units. | Reduces indirect purchased progression advantages. | Collection still influences team availability. Audit accessibility. |
| §3.5 Raids | Later, two to four players contributing separate authoritative battles against shared boss HP. | Reuses the simulator and avoids complicated synchronized animation. | Prevent contribution duplication and disconnect-based rewards. |
| §3.5 Real-time PvP | Defer indefinitely. If validated, use one ban per side, alternating picks, 15-second decisions and Auto on timeout. | Preserves the founding idea at limited planning cost. | Requires a separate latency, disconnect and matchmaking assessment. |

---

# Domain 02 — Visuals and audio

## 15. Render architecture and character production

**Sources:** [Visual overview §4](/Users/bisheshkhanal/Desktop/projects/Anime-Combo-Quest/docs/02-visuals-and-audio/OVERVIEW.md:51), [character-design-batching.md §§3–5](/Users/bisheshkhanal/Desktop/projects/Anime-Combo-Quest/docs/02-visuals-and-audio/character-design-batching.md:26), [Contracts §5 Q3](/Users/bisheshkhanal/Desktop/projects/Anime-Combo-Quest/docs/CONTRACTS.md:146).

| Item & sources | Recommendation | Rationale | Trade-off / watch-out |
|---|---|---|---|
| Overview Q1 — Renderer | Pure 2D combat using `ScreenGui`, `ImageLabel`, sprite rectangles and pixelated resampling. | Produces predictable pixel-art composition on phones. | Profile real-device rendering and background scene cost. |
| Overview Q2 and Character Q2 — Canvas | 64×64 transparent cells. Standard 512×512 atlas. | Enough detail for anime hair, weapons and readable silhouettes. | Use packed frame ranges. Nine dedicated rows do not fit. |
| Overview Q3 — Style | Chibi-heroic at approximately 2.75 heads tall, with strong silhouettes and exaggerated hands, weapons and hair. | Reads clearly in small battle and card displays. | Avoid characters differing only by hairstyle or palette. |
| §3.1 Pivot | Feet `(32,56)`, hit center `(32,34)`, default hand emitter `(45,32)` with manifest overrides. | Shared movement and impact anchors. | Oversized weapons need separate visual layers. |
| §3.1 Palette | Maximum 16 colors per base character, dark tinted outlines, consistent upper-left lighting and right-facing default. | Efficient recoloring and cohesive style. | Test mirrored asymmetric effects separately. |
| §3.1 Portrait | Separate 96×96 bust portrait plus generated smaller crops. | Reuses one asset across cards, turn order and Ult cut-ins. | Portrait production time must be included in unit costs. |
| §3.3 Body templates | Three initial templates — agile striker, weapon fighter and caster. Add a heavy template with the first dedicated tank. | Enough variety without building a full rig library. | Permit silhouette deviations that reinforce originality. |
| §3.4 Producer and throughput · Q1 | Commission the master templates and first three units. Plan one accepted finished unit every two weeks per part-time production artist until measured otherwise. | Realistic capacity planning beats aspirational batch sizes. | Actual production rate may be materially different. |
| §3.4 Workflow | Silhouette review → original identity check → idle and portrait → complete pose sheet → export checks → Roblox approval → in-game validation. | Catches expensive mistakes before all poses are produced. | Account for revisions and moderation delays. |
| §3.5 Rarity signals | Border, typography, hub aura and cut-in style. Keep battle silhouettes and hit visibility equal. | Rarity feels prestigious without larger combat production demands. | Avoid visual clutter on high-rarity teams. |
| §5 Q3 — Follower reuse | Yes. Reuse IDLE and DASH frames with procedural bobbing. | Free additional use of expensive character work. | Ensure the follower reads as a deliberate stylized companion. |

Roblox supports pixelated resampling for image UI. The project's chosen 512×512 budget is a sensible internal standard. The blanket assertion that every Roblox image asset is capped at 1024×1024 should be removed. Platform limits vary by asset type and rendering path. [Roblox image labels](https://create.roblox.com/docs/ui/labels) · [Texture specifications](https://create.roblox.com/docs/art/modeling/texture-specifications)

### 15.1 Canonical animation contract

Use contiguous frame indices rather than allocating a complete row per state.

| Pose ID | Frames | Atlas indices |
|---|---:|---|
| `IDLE` | 4 | 0–3 |
| `DASH` | 2 | 4–5 |
| `ATTACK_LIGHT` | 4 | 6–9 |
| `SKILL_CAST` | 5 | 10–14 |
| `ULT_CHARGE` | 3 | 15–17 |
| `ULT_RELEASE` | 3 | 18–20 |
| `HURT` | 2 | 21–22 |
| `AIR_FLOAT` | 2 | 23–24 |
| `KNOCKDOWN` | 1 | 25 |
| `KNOCKBACK` | 2 | 26–27 |
| `VICTORY` | 2 | 28–29 |
| `KO` | 1 | 30 |
| **Total** | **31** | **31 of 64 cells** |

This accommodates the entire base unit with spare capacity and permits clean data-driven playback.

### 15.2 Skin production targets

| Tier | Base price | Production target | Contents |
|---|---:|---:|---|
| Recolor | 49 R | ≤2 hours | Palette and small accessory variation. |
| Edition | 199 R | ≤5 hours | Distinct costume, matching portrait and effect tint. |
| Showpiece | 399 R | ≤10 hours | Costume, aura, Ult frame and original audio cue. |

These targets are production hypotheses. Measure them before promising a weekly release rhythm.

---

## 16. Moves, VFX and combat feel

**Source:** [move-and-vfx-design.md §§3–5](/Users/bisheshkhanal/Desktop/projects/Anime-Combo-Quest/docs/02-visuals-and-audio/move-and-vfx-design.md:30).

### 16.1 Move templates

Approve the eight existing template concepts. Make their timing explicit.

| Template | 1x baseline duration | Main use |
|---|---:|---|
| `MELEE_DASH_STRIKE` | 450 ms | Basic and Skill |
| `AIR_INTERCEPT_JUGGLE` | 480 ms | Float Chase |
| `BEHIND_TELEPORT_KICK` | 420 ms | Knockback Chase |
| `GROUND_SLAM_SHOCKWAVE` | 500 ms | Knockdown Chase |
| `PROJECTILE_VOLLEY` | 450 ms | Ranged actions |
| `BEAM_WAVE_FINISHER` | 850 ms | Single-target Ult |
| `AOE_DOMAIN_BURST` | 1,000 ms | AoE Ult |
| `SUPPORT_AURA_PULSE` | 450 ms | Heal, Shield and cleanse |

### 16.2 Physical state trajectories

Offsets are expressed in the 960×540 reference canvas. Negative Y means upward.

| State | Offset | Motion target | Watch-out |
|---|---|---|---|
| High Float | `(0, −100)` | 160 ms launch, controlled apex until interception | Keep the target below the turn strip. |
| Low Float | `(0, −42)` | 100 ms short pop | Must remain visually distinct from High Float. |
| Knockdown | `(0, 0)` | 120 ms accelerated slam and ground compression | Do not obscure the target behind overlays. |
| Knockback | `(±75, 0)` | 150 ms horizontal recoil away from attacker | Mirror direction and clamp within the combat lane. |

| Item & sources | Recommendation | Rationale | Trade-off / watch-out |
|---|---|---|---|
| §3.3 VFX library | Build 12 reusable effects for the prototype, expand to the proposed 20 for MVP. | Proves reuse before producing the whole library. | Preserve a distinctive element silhouette in addition to tint. |
| §3.4 Hitstop | Normal 20 ms, critical 40 ms, finisher 80 ms. Apply once per significant impact, never per cosmetic barrage hit. | Adds impact without delaying long chains. | Scale with playback speed and reduced motion. |
| §3.4 Camera movement | Maximum 4 reference pixels ordinary displacement, 8 on finishers, 4% Ult zoom. | Preserves combat readability. | Keep the HUD stationary. |
| §3.4 Multi-hit timing | 45–60 ms spacing at 1x. Group visible numbers at high speed while preserving the hit counter. | Avoids unreadable number spam. | Do not let hit count determine full animation length linearly. |
| §3.4 Low-end cap | Maximum six active VFX sprites, one afterimage per moving unit and twelve simultaneous floating labels. | Reasonable initial performance budget. | Adjust from frame-time measurements. |
| §5 Q1 — Ult cut-ins | Yes. Reuse the existing portrait, theme tint and speed-line template. | Strong visual reward with minimal bespoke content. | Make cut-ins interruptible through free skip. |
| §5 Q2 — Skip mode | 0.4-second resolve summary including final HP, state changes and combo count. | Retains readable feedback during farming. | Never let a client-side skip grant rewards sooner than the legal server schedule. |
| §5 Q3 — AoE primary target | Persistent gold reticle, downward marker, isolated combo-state icon and visual emphasis on impact. | Immediately explains why one enemy receives the chain. | Include shape and contrast cues for colorblind players. |

---

## 17. Environments and hub

**Source:** [environments-and-hub.md §§3–5](/Users/bisheshkhanal/Desktop/projects/Anime-Combo-Quest/docs/02-visuals-and-audio/environments-and-hub.md:28).

| Item & sources | Recommendation | Rationale | Trade-off / watch-out |
|---|---|---|---|
| §3.1 Hub footprint | Approximately 80×80 studs, compact floating-island dojo. Battle gate straight ahead, Summon left, training right, cosmetic preview along the approach. | Short walking distances and immediate landmarks. | Every important action must have a HUD shortcut. |
| §3.1 Stations | Battle gate, Summon Altar, Dummy, one showcase pedestal and personal-best display. | Enough to test the social hypothesis. | Defer VIP lounge, Auction Board and elaborate podiums. |
| §3.2 Follower | One showcase unit per player, plus one optional pet later. Full animation within 35 studs, simplified through 70, hidden beyond. | Limits clutter and rendering load. | Disable distant auras first. |
| §3.3 Arenas | Two original backdrops at MVP — Skybridge Courtyard and Storm Rift. Produce day/night and palette variations. | Ten stages do not require five independent backgrounds. | Add a new backdrop with Chapter 2. |
| §3.3 Background clarity | Three parallax layers maximum. Lower saturation and contrast than active fighters. | Keeps chase arcs readable. | Reduce to one static layer on low quality. |
| §5 Q1 — Hub population | 16 players per server initially. | Balances visible population and concurrent battle simulation. | Test sixteen active battle sessions simultaneously. |
| §5 Q2 — Teleport or overlay | Same server, local battle overlay, stationary protected hub avatar and disabled unnecessary scene effects. | Avoids transition loading and repeated server joins. | Profile server load and ensure the hub cannot interfere with combat. |

---

## 18. UI kit and audio

**Source:** [ui-kit-and-audio.md §§3–5](/Users/bisheshkhanal/Desktop/projects/Anime-Combo-Quest/docs/02-visuals-and-audio/ui-kit-and-audio.md:26).

| Item & sources | Recommendation | Rationale | Trade-off / watch-out |
|---|---|---|---|
| §3.1 Color tokens | Background `#111827`, panel `#202B42`, primary text `#F8FAFC`, accent `#FFD166`, secondary `#5DE2CF`. | Strong contrast and a coherent arcade-fantasy identity. | Verify contrast on a real phone in bright light. |
| §3.1 Rarity colors | Rare `#60A5FA`, Epic `#C084FC`, Legendary `#FBBF24`, Mythic `#FB7185`. | Familiar visual progression. | Pair with border shapes and rarity names. |
| §3.1 and §5 Q1 — Typography | Pixel display font for headers and combo numbers. BuilderSans for ordinary text, prices, odds and detailed descriptions. | Preserves the aesthetic without sacrificing legibility. | Verify font rights, character coverage and localization. |
| §3.1 Type scale | 16 logical pixels for body text, 20 for labels, 28 for headings and 44+ for the combo counter at the reference layout. | Establishes hierarchy. | Adapt size to viewport and user settings. |
| §3.1 Component library | Nine-slice panel, primary button, secondary button, purchase button, close button, tab, badge and progress bar. | Sufficient reusable foundation. | Avoid a separate custom UI component for each menu. |
| §3.2 and §5 Q2 — Icons | Adopt the proposed icon inventory. Double-up arrow for HF, single-up for LF, down-slam for KD and horizontal blast for KB. Use ▲, ▼ and neutral markers for elements. | Recognizable without relying on color. | Distinguish chain arrows from element advantage arrows. |
| §3.3 Unit card | Compact tile with role, element, rarity, level and chase pair. Expanded inspector shows five abilities and all seven stats. | Directly implements the founding simplicity pillar. | Allow expansion for details without hiding the main chase link. |
| §3.4 Combat audio | Nine basic impact and support cues, pitched combo ticks, distinct 10/20-hit stings and one victory jingle. | Audio reinforces the cause-and-effect sequence. | Limit stacked sounds and avoid unlicensed samples. |
| §3.4 Music | Three licensed or original loops for hub, regular battles and bosses. | Adequate identity without a large soundtrack budget. | Keep independent sound, music and impact volume controls. |
| §3.4 Cosmetic audio | Sell a previewable 35 R cosmetic finisher sound. Personal playback by default. | A low-production-cost commercial experiment. | Do not allow disruptive or arbitrary uploaded audio. |

---

# Domain 03 — Menus, acquisition and monetization

## 19. Menu architecture and navigation

**Source:** [menu-architecture-and-flows.md §§3–5](/Users/bisheshkhanal/Desktop/projects/Anime-Combo-Quest/docs/03-menus-and-shop/menu-architecture-and-flows.md:27).

| Item & sources | Recommendation | Rationale | Trade-off / watch-out |
|---|---|---|---|
| §3.1 HUD | Four primary destinations — Play, Team, Summon, Shop. Quests displayed as one contextual objective. | Prevents the hub becoming a wall of icons. | Gear and collection must remain discoverable inside Team. |
| §3.1 Mode selection | Play defaults to the next available Story stage, with alternate modes in the same panel. | Minimizes friction for returning users. | Remember the previous mode for farming players. |
| §3.1 Team Builder | Four numbered slots, tap-to-swap as primary interaction, drag optional, live chase sequence strip. | Makes formation order understandable on touchscreens. | Validate the displayed sequence using shared simulation logic. |
| §3.1 Auto-build | Offer “Build a chain” using compatible owned units, reserving one sustain option where possible. | Helps casual players reach the core fantasy. | Avoid always solving the entire strategic game for them. |
| §3.1 Loadouts | Three free presets. Additional three through a single later permanent entitlement. | Enough for experimentation without menu complexity. | Do not sell additional active combat slots. |
| §3.1 Filtering | Filter by applies state, chases state, role, element and rarity. | Chase-specific filtering will become essential as the roster expands. | Keep the initial view uncluttered. |
| §3.1 Quest drawer | Main, Daily, Weekly and Achievements. Claim All with a result summary. | Reduces repetitive claim tapping. | Claims must be idempotent. |
| §3.1 Settings | Sound, music, effects quality, reduced motion, auto-play, skip and gift preferences. | Accessibility and comfort are part of the core experience. | Avoid monetizing settings. |
| §3.2 Currency buttons | Gold and Free Gem shortcuts open their earning guides. Paid items display direct Robux prices. | Maintains the currency separation. | Do not send players looking for free gems to an unrelated cash offer. |
| §3.2 Commerce entry points | Voluntary HUD Shop, skin preview, showcase interaction, post-success badge and preset expansion. | Contextual discovery with minimal disruption. | No auto-opening proximity purchase modal. |
| §5 Q1 — Locked features | Hide until one progression step before unlock. Hide unreleased features entirely. | Keeps Session 1 readable. | A single upcoming unlock teaser is sufficient. |
| §5 Q2 — Team test | Yes, one-tap “Test Team” inside the Team Builder. | Immediate feedback encourages experimentation. | Shared preview and authoritative scoring must agree. |

### Three-tap audit

| Task | Recommended route | Game UI taps |
|---|---|---:|
| Continue Story | Play → Next Stage | 2 |
| Edit formation | Team → Select unit → Select slot | 3 |
| Summon | Summon → Pull | 2 |
| Claim quests | Quest → Claim All | 2 |
| Upgrade unit | Team → Unit → Level | 3 |
| Equip suggested gear | Team → Unit → Equip Best | 3 |
| Test team | Team → Test Team | 2 |
| View purchase | Shop → Item → Roblox prompt | 3 |

Mandatory Roblox confirmation and deliberate safety steps should remain intact even when they increase the total number of interactions.

---

## 20. Summoning and acquisition

**Sources:** [Menus overview §4](/Users/bisheshkhanal/Desktop/projects/Anime-Combo-Quest/docs/03-menus-and-shop/OVERVIEW.md:49), [summon-and-acquisition.md §§3–5](/Users/bisheshkhanal/Desktop/projects/Anime-Combo-Quest/docs/03-menus-and-shop/summon-and-acquisition.md:32), [currency-and-sinks.md §5](/Users/bisheshkhanal/Desktop/projects/Anime-Combo-Quest/docs/04-economy-and-liveops/currency-and-sinks.md:68).

### 20.1 Canonical banner

| Rarity | Base odds | Individual odds at ten units | Pity | Duplicate shards |
|---|---:|---:|---|---:|
| Rare | 60% | 15% each | — | 5 |
| Epic | 30% | 10% each | Epic or higher within 10 pulls | 10 |
| Legendary | 9% | 4.5% each | Legendary or higher within 30 pulls | 25 |
| Mythic | 1% | 1% | Mythic within 75 pulls | 50 |
| **Total** | **100%** | **100%** | | |

### Exact pity semantics

- Keep three independent counters for pulls since Epic+, Legendary+ and Mythic.
- When a guarantee is due, promote lower-rarity outcomes to the guaranteed tier while retaining higher-rarity outcomes.
- Apply the highest guarantee due.
- Reset every counter satisfied by the resulting rarity.
- Process a ten-pull sequentially using the same rules as ten single pulls.
- Never reset counters because a featured promotion expires.
- Save the complete operation before displaying its outcome.

At Epic pity, rates become 0/90/9/1. At Legendary pity, they become 0/0/99/1. At Mythic pity, Mythic is 100%.

### 20.2 Remaining decisions

| Item & sources | Recommendation | Rationale | Trade-off / watch-out |
|---|---|---|---|
| Overview Q1, §5 Q1 and D-02 | Option A. No Robux-to-random path. | Simplest model for this team and audience. | Requires ongoing resource-provenance checks. |
| §3.2 Banner structure | One permanent banner at MVP. Introduce featured rotations only when at least 16 units and two Mythics exist. | A single Mythic does not justify a separate featured banner. | Keep a stable free route to all characters. |
| §3.2 Featured behavior | Four-week rotation. Featured unit receives 50% of its rarity pool. Featured hard pity guarantees the displayed featured unit. | Predictable collection goal. | Display individual conditional odds before each pull. |
| §5 Q2 — Pity carryover | Yes, all pity carries forward across equivalent banner families. | Protects accumulated player effort. | Version pity rules and explicitly migrate changed counters. |
| §5 Q3 — Free daily pull | Yes. Grant 100 Gems through the cumulative daily claim, worth exactly one pull. | A clear daily reward without a separate token. | Include it in the weekly economic budget. |
| §3.2 Starter summon | Four fixed starter characters granted separately. First random summons use the ordinary published odds. | Avoids deceptive scripted randomness. | Ensure early pulls feel useful with the guaranteed team. |
| §3.3 Deterministic exchange | Any Rare for 25 shards, Epic for 75, Legendary for 200, Mythic for 500. | All outcomes have an eventual free, chosen route. | Shards also fund awakening, creating an intentional choice. |
| §3.3 Direct Robux shelf | No paid unit shelf during the three-item public test. Afterwards offer chosen Rare for 49 R, Epic 149 R, Legendary 399 R and Mythic 799 R, alongside the free exchange. | Tests the early-unlock model after proving demand. | Reject duplicate purchases, preserve free competitiveness and reassess the Mythic price. |
| §3.3 Universal Pity Exchange | Use the existing Awakening Shards. Do not add Exchange Tokens. | Avoids duplicating currencies that serve the same purpose. | Ensure players can distinguish pity guarantees from shard spending. |
| §3.4 Reveal | One-pull reveal ≤1.5 seconds. Multi-pull summary ≤3 seconds. Free instant skip. | Keeps the repeated activity fast. | Offer an optional replay of major acquisitions. |
| §3.4 Social announcement | Optional local-server Mythic announcement only, with player consent and a cooldown. | Preserves special moments without constant spam. | Entirely suppress announcements during combat. |
| §3.2 Odds display | Show base and current individual outcomes, pity progress and duplicate value in a labeled Details view. | Transparency remains valuable for earned summons. | Recalculate for every banner version and ownership-dependent outcome. |

The [Roblox paid random item guidelines](https://create.roblox.com/docs/production/monetization/paid-random-items) support direct or earnable alternatives and specify how paid outcomes and changing odds must be disclosed. Do not describe Option A as an automatic guarantee of a particular rating. Review the implemented reward graph and complete the questionnaire accurately.

---

## 21. Shop catalog, game passes and prices

**Source:** [shop-catalog-and-pricing.md §§3–5](/Users/bisheshkhanal/Desktop/projects/Anime-Combo-Quest/docs/03-menus-and-shop/shop-catalog-and-pricing.md:40).

### 21.1 Public test catalog

| SKU | Type | Base price | Exact benefit | Trial | Gift |
|---|---|---:|---|---|---|
| `PASS_STARTER_STYLE` | Pass | 49 R | Permanent Kiteblade launch recolor, portrait frame and showcase trail | Off | No |
| `PASS_COMBO_SOUND` | Pass | 35 R | Permanent alternate 16-hit finisher sound | Off | No |
| `PRODUCT_XP_5` | Developer Product | 29 R | Double fixed XP earned from the next five eligible PvE victories | N/A | No |

I deliberately recommend a cosmetic-only Starter Pack at the first public test. It avoids introducing a one-time consumable grant through an ownership entitlement while the team learns how to operate transactions.

If players clearly value a starter resource bundle more highly, test a separately designed one-time product later.

Roblox describes passes as appropriate for one-time privileges and developer products as repeat purchases. That distinction should take precedence over a target ratio between product types. [Passes](https://create.roblox.com/docs/production/monetization/passes) · [Developer products](https://create.roblox.com/docs/production/monetization/developer-products)

### 21.2 Expansion catalog

| SKU | Type | Base price | Exact benefit | Trial |
|---|---|---:|---|---|
| `PASS_PRESETS` | Pass | 99 R | Three additional saved formations | Off |
| `PASS_GEAR_BAG` | Pass | 149 R | 250 additional gear slots | Off |
| `PASS_VIP` | Pass | 299 R | Cosmetic nameplate, profile frame, hub aura and special pose | On after testing |
| `PRODUCT_XP_15` | Product | 79 R | Double fixed XP for fifteen eligible PvE victories | N/A |
| `SKIN_RECOLOR_*` | Permanent entitlement | 49 R | One clearly chosen recolor | Off |
| `SKIN_EDITION_*` | Permanent entitlement | 199 R | One chosen themed costume | Off |
| `SKIN_SHOWPIECE_*` | Permanent entitlement | 399 R | Chosen costume, aura and Ult presentation | Off |
| `BUNDLE_FESTIVAL_*` | One-time bundle | 799 R | Two 199 R editions and two 299 R premium editions, individually available for 996 R | Off |
| `PRODUCT_SERVER_CELEBRATION` | Product | 49 R | Server fireworks and a fixed 15-minute 1.5x PvE XP boost | N/A |

The 79 R and 35 R products demonstrate why price-band enums need to cover all intended prices. They should describe commercial positioning, without rejecting valid catalog entries.

### 21.3 Remaining catalog decisions

| Item & sources | Recommendation | Rationale | Trade-off / watch-out |
|---|---|---|---|
| Menus overview Q2 — MVP passes | Exactly the two permanent cosmetic passes above. Expand only when new permanent needs arise. | Avoids designing five unnecessary purchases. | Two cheap one-time sales will have limited repeat revenue. |
| §5 Q1 — Paid 3x | No. Keep 1x/2x and summary free. Add 3x free later if players want it. | Avoids placing the speed of ordinary play behind payment. | May reduce early monetization. |
| §5 Q2 — Trials | Initially disabled everywhere. Later enable VIP cosmetic effects only. | Expired trials create no inventory or permanent reward problem. | Verify effective ownership through `GetPassOwnershipAsync()`. |
| §5 Q3 — Starter price | 49 R. | Matches the playbook's test recommendation. | Test 99 R only once the sample size supports it. |
| §3.2 Auto-repeat | Free. | Core Auto-first behavior. | Bound unattended reward generation. |
| §3.2 Double drops | Remove. Replace with deterministic XP helpers. | Avoids paid changes to the number of random outcomes. | Lower perceived value requires clear benefit descriptions. |
| §3.2 Pet bag | Do not create one. One record per pet species initially. | Six pets do not require inventory expansion. | Revisit only after actual collection pressure. |
| §3.3 Offline earnings | None. | Avoids an additional inflation source with no proven retention benefit. | Players may request passive progress later. |
| §3.3 Paid revives | None. | Avoids purchase pressure after failure. | Endurance mode uses free checkpoints. |
| §3.3 Escalating slots | No escalating MVP products. Add the single preset entitlement after evidence of demand. | Reduces support and catalog complexity. | Avoid excessively generous free presets if they obscure navigation. |
| §3.3 Currency packs | None. | Direct prices preserve clarity. | Restricts traditional gacha revenue. |
| §3.4 Spend safeguard | Extra confirmation at 299 R of prompted repeat purchases per session. Stop offering repeat purchases at 999 R per session. | Concrete anti-regret protection. | Custom prompt controls cannot prevent independent purchases through other Roblox surfaces. |
| §3.4 Price ceiling | 1,299 R. | Provides a clear internal ceiling for the audience. | Regional pricing must preserve genuine comparative value. |
| §3.4 Refund behavior | Revoke attributable unused effects or entitlements, record the reversal and provide a support path. | Protects against losing payment history or revoking unrelated items. | Consumed effects require a clear ledger-based policy. |

### Important platform correction

Roblox Shop exposes eligible products through native and external surfaces. Passes are always listed, while developer products can be unlisted.

A custom in-game ownership check cannot be the sole protection for a product that can be purchased independently elsewhere. Contextual products, gift products and state-dependent products should remain unlisted unless they are safe to fulfill without a preceding custom UI interaction.

[Roblox Shop documentation](https://create.roblox.com/docs/production/monetization/shop)

---

## 22. Gifting, live offers and seasons

**Source:** [social-commerce-and-live-offers.md §§3–5](/Users/bisheshkhanal/Desktop/projects/Anime-Combo-Quest/docs/03-menus-and-shop/social-commerce-and-live-offers.md:44).

| Item & sources | Recommendation | Rationale | Trade-off / watch-out |
|---|---|---|---|
| §3.1 Giftable catalog | Begin with separately managed Edition and Showpiece cosmetics. Exclude boosts, Starter, subscriptions and permanent Roblox passes initially. | Limits entitlement and refund complexity. | Add more categories only after reliable delivery. |
| §3.1 Gift checks | Validate target ownership, recipient settings, entitlement compatibility, policy and allowable price-level relationship before prompting. | Protects recipients and regional pricing. | Revalidate before claim. |
| §3.1 Offline recipient | Persist a durable gift delivery record keyed by purchase identity. Deliver through an inbox. | A recipient leaving should never destroy a paid gift. | Avoid treating cross-server messaging as the sole record. |
| §3.1 Recipient already acquired item | Deliver an equal-value selectable cosmetic voucher to the intended recipient. Disclose fallback before purchase. | Prevents a paid transaction producing no benefit. | Voucher must provide a real, usable catalog. |
| §3.2 and §5 Q1 — All-Pass Bundle | Do not ship an All-Pass Bundle initially. Future bundles containing owned items should be hidden. | Dynamic prorating introduces unnecessary product combinations. | Avoid displaying conflicting benefits through native surfaces. |
| §3.2 Cosmetic bundle | Four themed outfits totaling 996 R, bundled at 799 R. Saving 197 R or approximately 19.8%. | Verifiable value. | Compute localized comparisons from actual current prices. |
| §3.2 Cosmetic starter bundle | Recolor 49 R, SFX 35 R and aura 49 R sold separately for 133 R. Bundle at 99 R. | Honest small bundle with approximately 25.6% saving. | Offer only once all components exist. |
| §3.3 and §5 Q2 — Server boosts | Current server only, 49 R, fixed XP multiplier and fireworks. No global purchase. | Simple, visible and bounded. | Persist paid treatment when a server shuts down unexpectedly. |
| §3.3 Queue | One active boost, queue identical boosts by adding duration up to 45 minutes. | Prevents accidental stacking and balance distortion. | Disable new prompts once the queue is full. |
| §3.4 Rotation | Start after 30 cosmetics. Four featured items changing every 72 hours, using a published UTC schedule. | Enough stock to make rotation meaningful. | Keep items available through a full catalog initially. |
| §3.4 Wishlist | In-game reminder when a wished-for item is featured. No forced interruptions. | Improves discovery without pressure. | Avoid notification fatigue. |
| §3.5 Season | 28 active days, seven rest days, ten tiers and a 299 R premium track. | Sustainable first experiment. | Require demonstrated weekly returns and a content reserve. |
| §3.5 Completion | Finishable in 17 ordinary active days, retroactive premium rewards, no paid tier skips. | Respects irregular schedules. | Monitor whether ordinary quests produce enough progress. |
| §3.5 Rewards | Free track contains XP, Gold, Ore, shards, portrait and one recolor. Premium contains only fixed cosmetics, a sound, title, aura, frame and showpiece costume. | Prevents paid access to random-acquisition resources. | Confirm the fixed reward quantity justifies the price. |
| Menus overview Q3 and §3.6 — Rewarded video | Defer until Phase 4. Offer one optional one-battle cosmetic trial, maximum three daily, with an equivalent free play route. | Limited incremental feature with manageable compliance. | Show only when Roblox confirms availability. |
| §3.6 Roblox Plus and private servers | Phase 5 only, after cooperative play creates a genuine reason for private sessions. | Avoids distracting from the core product. | Do not model referral revenue before evidence exists. |

Roblox provides a pricing-level API for managing cross-region transfers, and rewarded-video eligibility must be checked at the time an offer is displayed. [Regional pricing](https://create.roblox.com/docs/production/monetization/regional-pricing) · [Rewarded videos](https://create.roblox.com/docs/production/promotion/rewarded-video-ads)

---

# Domain 04 — Economy and LiveOps

## 23. Currencies, faucets and sinks

**Sources:** [Economy overview §3](/Users/bisheshkhanal/Desktop/projects/Anime-Combo-Quest/docs/04-economy-and-liveops/OVERVIEW.md:29), [currency-and-sinks.md §§3–5](/Users/bisheshkhanal/Desktop/projects/Anime-Combo-Quest/docs/04-economy-and-liveops/currency-and-sinks.md:26), [Contracts §2](/Users/bisheshkhanal/Desktop/projects/Anime-Combo-Quest/docs/CONTRACTS.md).

### 23.1 Exact MVP resources

Use **two visible currencies and three upgrade materials**.

| ID | Display name | Source | Sink | Paid path |
|---|---|---|---|---|
| `GOLD` | Gold | Battles and quests | Leveling, awakening, gear | No direct sale |
| `FREE_GEMS` | Gems | Daily claims, first clears, weeklies | Summons only | **Never** |
| `UNIT_XP` | Training XP | Battles and quests | Character levels | Fixed XP helpers only |
| `AWAKEN_MAT` | Awakening Shards | Duplicates and earned milestones | Awakening and selected unit exchange | No |
| `GEAR_ORE` | Forge Ore | Salvage and Waves | Gear upgrades and chosen reforge | No |

Reserve `ARENA_TICKET` and `EVENT_TOKEN` for the features that eventually require them.

Delete `PAID_GEMS` from the active schema.

### 23.2 Acquisition and resource budget

| Horizon | Cumulative earned Gems | Random pulls | Cumulative Gold target | Cumulative XP target | Expected milestone |
|---|---:|---:|---:|---:|---|
| First 15 minutes | 500 | 5 | 2,400 | 1,200 | Four starters, several alternatives, first equipment |
| Day 1 | 1,000 | 10 | 5,000 | 2,500 | Chapter 1 completion and Waves |
| Day 7 | 2,000 | 20 | 18,000 | 9,000 | A developed primary team and first awakenings |
| Day 30 | 5,500 | 55 | 65,000 | 32,500 | Several developed alternatives and exchange goals |

Exact ordinary summon supply for an active player:

- 300 Gems from the prologue.
- 100 Gems at Stage 5.
- 500 Gems at Chapter 1 completion.
- 100 Gems per active daily claim.
- 400 Gems from completed weekly objectives.

That produces 1,000 on Day 1, 2,000 on Day 7 and 5,500 on Day 30 assuming four completed weekly tracks.

The recurring steady-state supply is eleven pulls per active week. First-clear future chapters and special compensation are separately budgeted.

| Item & sources | Recommendation | Rationale | Trade-off / watch-out |
|---|---|---|---|
| Overview Q1 — Currency count | Five resource records with two permanent HUD counters. | Keeps the system understandable. | Do not introduce a different currency for every new feature. |
| Overview Q2 — Summon cadence | 5 in Session 1, 10 Day 1, 20 Week 1, 11 per steady week. | Matches the small roster's saturation behavior. | Test perceived generosity before lowering supply further. |
| §5 Q1 — Avoid Paid Gems | Yes. Direct Robux pricing throughout. | Simplifies offers and paid-random-item separation. | Requires a visually appealing direct shelf. |
| §5 Q2 — Pull price | 100 Gems for one, 1,000 for ten. Identical per-pull value. | Transparent, easy mental arithmetic. | Pity applies identically to singles and multis. |
| §3.1 Gold sinks | Levels, awakenings, upgrading, modifier selection and later cosmetic Gold shop. | Multiple useful sinks without energy or equipment removal costs. | Track median balances and spending rates. |
| §3.1 Gem sinks | Summons only during MVP. | Clean economic interpretation and no confusing alternate uses. | Large balances signal roster exhaustion. |
| §3.2 Farming | Normal repeat stage around 100 Gold/50 XP, suitable early Wave around 40 Gold/20 XP. Bosses award five times a normal Wave plus fixed Ore. | Starting values support the progression curve. | Balance by rewards per minute and highest accessible farm location. |
| §3.3 Paid accelerators | No VIP XP bonus and no permanent loot multiplier. Paid helpers affect base XP on eligible wins only. | Limits compounding advantages. | Model the revenue effect of removing permanent accelerators. |
| §3.3 Spender scenarios | Compare free player, 49 R cosmetic buyer, weekly five-win helper buyer and regular helper buyer. | Measures actual economic sensitivity. | Keep the free curve as the balance reference. |
| §3.4 Codes | Maximum ordinary promo-code allowance of 200 Gems per 28 days. Prefer cosmetics and titles. | Avoids destabilizing the banner economy. | Compensation for real failures should restore actual losses separately. |
| §3.4 Inflation monitoring | Alert when median seven-day income exceeds spending by more than 30% for two consecutive weeks on mature accounts. | Makes excess-resource problems measurable. | Separate new players from accounts already at progression caps. |

### Important economy correction

At ten characters, duplicate conversion and awakening inevitably become more important than the acquisition of new units.

The public test must measure:

1. Frequency of duplicate pulls.
2. Percentage of players who understand what shards do.
3. Percentage who use the deterministic exchange.
4. Time before a player considers their collection complete.
5. Whether players continue building alternate formations after obtaining their preferred team.

A poor result here cannot be repaired indefinitely by releasing more banners.

---

## 24. Retention and event cadence

**Source:** [retention-and-events.md §§3–5](/Users/bisheshkhanal/Desktop/projects/Anime-Combo-Quest/docs/04-economy-and-liveops/retention-and-events.md:30).

| Item & sources | Recommendation | Rationale | Trade-off / watch-out |
|---|---|---|---|
| §3.1 Daily session | Approximately 12–18 minutes. Start with an unfinished goal, play several encounters, change equipment or formation, claim rewards and select the next goal. | Encourages voluntary continuation. | Never artificially prolong an encounter to reach an engagement threshold. |
| §3.2 Newcomer calendar | Seven cumulative days, never reset. | Supports return without missed-day punishment. | Keep generous gifts aligned with the economy. |
| §3.2 Veteran calendar | A repeating 28-active-day cycle with milestone cosmetic rewards every seventh active day. | Low operational burden. | Do not let login rewards replace gameplay goals. |
| Overview Q3 and §3.3 — Cadence | Biweekly public updates. Weekly lightweight balancing and technical work. One new unit per four weeks initially. | More credible for limited art capacity. | Maintain one complete update in reserve. |
| §3.4 Event | Reuse one recolored backdrop, five modified stages, one fixed event store and one earnable costume. | Maximum content reuse. | Keep event code generic and configuration-driven. |
| §3.4 Event tokens | Earn-only, event-specific and expired seven days after the event ends. Notify clearly. No Gold conversion. | Protects the permanent economy. | Include a visible redemption period. |
| §5 Q1 — Offline chest | No. Keep progression active during MVP. | Avoids inflating XP and diverting the game toward idle collection. | Reconsider after measuring genuine return friction. |
| §5 Q2 — Day 7 reward | A guaranteed Legendary selector from the two launch Legendaries, with a shard alternative for owners of both. | Creates a clear, valuable goal while respecting choice. | Account for accelerated roster completion. |

### Newcomer reward schedule

Daily 100 Gems are included in the currency model above. These milestone rewards are additional.

| Cumulative day | Reward |
|---:|---|
| 1 | Starter portrait frame |
| 2 | Choice of an unowned Epic |
| 3 | 250 Training XP |
| 4 | Refined Weapon and Charm |
| 5 | 25 Awakening Shards |
| 6 | 50 Forge Ore |
| 7 | Legendary selector or 50 Shards if already complete |

For the veteran cycle, reuse the seven-day structure four times with increasing cosmetic milestones. Keep the daily Gem payout constant.

---

## 25. Auction house and trading

**Source:** [auction-house-and-trading.md §§3–5](/Users/bisheshkhanal/Desktop/projects/Anime-Combo-Quest/docs/04-economy-and-liveops/auction-house-and-trading.md:27).

My strongest recommendation is to make this feature conditional on demonstrated player demand. A healthy game can operate permanently without it.

| Item & sources | Recommendation | Rationale | Trade-off / watch-out |
|---|---|---|---|
| §3.1 MVP hooks | Immutable server-generated item UUID, creation time, origin, current owner, binding status and trade eligibility. Default all items to bound. | Supports future inventory administration without implementing a marketplace. | UUIDs alone do not prevent duplication. |
| §3.1 Escrow reservation | Reserve a schema-versioned optional transaction reference collection. No active escrow system yet. | Makes future migrations manageable. | Avoid pretending an empty field solves distributed transactions. |
| §3.2 Tradeable items | Earned, unequipped, unbound gear only. No characters, pets, paid cosmetics, currencies or paid-derived gear initially. | Limits fraud, refund and eligibility complexity. | Preserve provenance when upgrading and salvaging. |
| §3.2 Currency and fees | Gold only. 2% listing fee with minimum 10 Gold, 8% sale tax, 24-hour listing duration, five active listings. | Bounded marketplace and simple economic sink. | Evaluate fee levels against actual liquidity. |
| §5 Q1 — Auction type | Fixed-price buyout only. | Avoids timing, bidding and reservation disputes. | Add reliable reference-price information before trading begins. |
| §3.2 Escrow | Durable listing state, unique transaction identity, idempotent seller debit, buyer debit, ownership assignment and seller credit with reconciliation. | Handles crashes across multiple player profiles. | Profile session locks do not create an atomic multi-profile transaction. |
| §3.2 Eligibility | Account age 30 days, Chapter 2 completed and ten active gameplay days. Apply relevant trading policy checks. | Reduces low-effort abuse. | Monitor false positives affecting legitimate players. |
| §5 Q2 — Release threshold | At least 10,000 DAU sustained for 30 days, 60 days without unresolved inventory duplication, a named support owner and a tested recovery process. | Requires scale, liquidity and operational maturity. | This is an internal investment threshold, not a Roblox requirement. |

---

# Domain 05 — Technical architecture

## 26. Engineering foundations and content pipeline

**Sources:** [Technical overview §4](/Users/bisheshkhanal/Desktop/projects/Anime-Combo-Quest/docs/05-technical-architecture/OVERVIEW.md:64), [data-models-and-content-pipeline.md §§3–5](/Users/bisheshkhanal/Desktop/projects/Anime-Combo-Quest/docs/05-technical-architecture/data-models-and-content-pipeline.md:25).

| Item & sources | Recommendation | Rationale | Trade-off / watch-out |
|---|---|---|---|
| Overview Q1 — UI framework | Native Luau UI with reusable component modules and explicit state ownership. | Lowest initial dependency and learning burden. | Avoid uncontrolled event connections and deeply coupled imperative screens. |
| Overview Q2 — Test runner | Lune with a lightweight assertion runner for pure logic. Studio-based integration tests for Roblox services. | Fast headless testing without pretending Roblox APIs work identically offline. | Benchmark test time before promising a two-second CI suite. |
| Overview Q3 — Webhook hosting | Cloudflare Worker receiving verified webhook notifications, writing a durable event inbox and using narrowly scoped Open Cloud access for delivery. | Separates external HTTP handling from live Roblox servers. | Protect secrets, verify signatures and monitor failed delivery. |
| Data §5 Q1 — Authoring format | Start with strict Luau modules as the sole editable source. Generate CSV balance reports from them. | Avoids building an import system before the roster warrants one. | At approximately 25–30 units, reassess authoring friction. |
| §3.1 Schemas | Strict types, immutable definition records, server-private reward and commercial data, public projections where needed. | Enables validation and protects server authority. | Shared ModuleScripts are readable by clients. |
| §3.2 Validators | Validate IDs, references, kit counts, allowed tags, state links, odds, currency provenance, asset availability, grants, pity and reward definitions. | Prevents common content errors before release. | A valid schema cannot prove gameplay quality or legal clearance. |
| §3.3 Asset naming | `acq_<category>_<stableId>_<variant>_vNNN`. Never embed franchise names or balance values in immutable IDs. | Upgrade-friendly asset management. | Keep source artwork and approval history separate from deployment IDs. |
| §3.3 Emergency swap | Preapproved generic fallback manifest, remotely controlled disabled-asset list, replacement release and verification of all dependent surfaces. | Provides a realistic emergency response. | Fifteen minutes is a containment target, not an asset approval guarantee. |

### 26.1 Required schema corrections

[CONTRACTS.md §3](/Users/bisheshkhanal/Desktop/projects/Anime-Combo-Quest/docs/CONTRACTS.md) currently defines only part of the data needed to express the proposed game.

| Entity | Required additions or corrections |
|---|---|
| `UnitDef` | `statProfileId`, `awakeningTrackId`, permanent classification tags, stable acquisition mapping and definition version. |
| `MoveDef` | `initialCooldown`, `targetRule`, `effectList`, `effectTiming`, damage and healing formulas, `canCrit`, `canGlance` and state-application rules. |
| `PassiveDef` | Trigger, predicate, scope, effect, priority and stacking rule. Prohibit combo-state application. |
| `StatusDef` | Stack behavior, duration clock, tick timing, cleansing behavior, immunity and application conditions. |
| `VisualManifestDef` | Sheet ID, frame map, pivot, emitter sockets, portrait, fallback ID, revision and approval status. |
| `SkinDef` | Manifest override, base-unit requirement, entitlement ID and optional sale mapping. Avoid requiring every skin to have a product ID. |
| `ProductDef` | Stable SKU, Roblox ID, entitlement rules, grant version, listing eligibility, buyer/recipient checks, trial policy, refund behavior and base price. |
| `BannerDef` | Pool version, rarity weights, per-unit weights, pity family, guarantees, start/end UTC and duplicate rules. |
| `GearDef` | Slot, quality, main-stat curve, secondary-stat choices, salvage and upgrade definitions. |
| `GearInstance` | Immutable instance ID, definition, owner, origin, level, chosen secondary stat, binding and item version. |
| `StageDef` | Enemies, arena, opening side, unlock conditions, star conditions, first-clear rewards and repeat rewards. |
| `QuestDef` | Counter, aggregation type, target, eligibility, reset interval, reward and version. |
| `RewardDef` | Fixed grants, earned random pools, eligibility and provenance. |
| `BattleSnapshot` | Team definitions, calculated stats, gear, mode, content version, rule version and starting seed. |
| `BattleSettlement` | Battle ID, result, reward version, quest deltas and settlement state. |
| `Entitlement` | Source, effective access, purchase identity, expiration, refund and recipient. |
| `ContentVersion` | Combat version, economy version, catalog version and release identifier. |

The current `MoveDef` cannot cleanly represent several existing examples such as healing, cleansing, Guard, conditional Super Armor or copying a previous state. Solve that before designing a large roster.

---

## 27. BattleSim and playback protocol

**Sources:** [battle-sim-and-playback.md §§3–5](/Users/bisheshkhanal/Desktop/projects/Anime-Combo-Quest/docs/05-technical-architecture/battle-sim-and-playback.md:30), [Contracts §5 Q4](/Users/bisheshkhanal/Desktop/projects/Anime-Combo-Quest/docs/CONTRACTS.md:147).

| Item & sources | Recommendation | Rationale | Trade-off / watch-out |
|---|---|---|---|
| Contracts Q4 — RNG | Versioned deterministic 32-bit PRNG for combat only, initialized from a server-selected seed. Track its state and draw index. Keep summon RNG separate and private. | Enables reproducible balance testing and replays. | Never expose future random states to active players. |
| §3.1 Core interface | `create(snapshot)`, `step(state, intent)`, `run(snapshot, inputs)` and `previewChain(publicState, intent)`. | One combat implementation for all modes. | Replay must pin its rules and definitions. |
| §5 Q1 — Auto stepping | Simulate one decision step at a time for interactive PvE and interactive Arena attacks. | Allows changes on the next uncommitted decision. | Avoid a full network round trip for every visual hit. |
| §3.1 Pure Auto | Full `run()` only for headless simulations, replays and modes explicitly committed to noninteractive Auto. | Keeps the execution model honest. | Do not offer an interactive toggle after irrevocably deciding the battle. |
| §3.1 Manual request | Include `battleId`, `turnId`, `requestId`, move slot and primary target ID. Validate ownership, sequence, legality and session state. | Prevents stale or duplicate actions. | Return corrections for outdated clients. |
| §3.1 Auto/focus changes | Separate preference requests with increasing sequence numbers. Apply at the next uncommitted player decision. | Prevents confusing mid-animation changes. | Display pending changes where necessary. |
| §3.1 Preview | Shared pure traversal of visible combo states and eligibility. Never roll future damage or status outcomes. | Makes the UI reliable without trusting client predictions. | Conditional armor and lethal hits produce potential outcomes. |
| §3.3 Playback | One ordered event queue and shared presentation clock. Visual speed never changes combat resolution. | Avoids skipped state updates. | Reconcile from authoritative snapshots after interruption. |
| §3.3 Pause | Pause at the next decision boundary for up to three minutes in solo play. | Phone-friendly interruption handling. | No pause in future live competitive modes. |
| §3.3 Disconnect | Preserve completed settlement. For unfinished ordinary Story battles, restart without reward or penalty. Retain earned Wave checkpoints. | Simple and robust early behavior. | An Arena disconnect after commitment cannot grant unlimited retries. |
| §5 Q2 — Dummy | One immortal practice target and a real four-unit simulation. Server verifies records. No economic settlement. | Reuses actual combat logic and prevents fabricated scores. | Mark practice records separately from battle achievements. |

### 27.1 Canonical BattleLog

One ordered stream, versioned and referenced by combat, UI, animation and tests.

| Event family | Events |
|---|---|
| Lifecycle | `BATTLE_START`, `WAVE_START`, `ROUND_START`, `TURN_START`, `TURN_END`, `ROUND_END`, `WAVE_END`, `BATTLE_END` |
| Decisions | `ACTION_CAST`, `TURN_SKIPPED`, `COOLDOWN_CHANGED` |
| Damage | `HIT_LANDED`, `SHIELD_ABSORBED`, `HEAL_APPLIED`, `UNIT_DEFEATED` |
| Chains | `COMBO_STATE_APPLIED`, `COMBO_STATE_CLEARED`, `CHASE_TRIGGERED`, `CHAIN_ENDED`, `SUPER_ARMOR_BLOCKED` |
| Status | `STATUS_APPLIED`, `STATUS_REFRESHED`, `STATUS_TICK`, `STATUS_RESISTED`, `STATUS_EXPIRED`, `STATUS_CLEANSED`, `SHIELD_APPLIED` |

Every event requires a monotonically increasing sequence number and relevant actor, target and action identifiers.

Each damaging action rolls its damage and critical result according to the action rules. The presentation layer splits the total into cosmetic hits, distributing integer rounding remainder deterministically.

The sum of displayed hits must always equal the authoritative damage.

### 27.2 Mandatory testing

Approve the existing 1,000-fight fuzz requirement, and add:

- Every initiating move and all four physical states.
- Competing chasers in different positions.
- Self-follow-up and same-state loops.
- Target defeated on every possible chase index.
- AoE primary-target death.
- Conditional armor before and after damage.
- Stun immunity and turn expiry.
- Cleansing a control effect.
- Simultaneous defeat and draw resolution.
- Gear swaps during an attempted battle request.
- Duplicate, delayed and stale intents.
- Identical outcomes at every playback speed.
- Save failure during battle settlement.
- Content-version mismatch during replay.
- Property tests that hit count cannot change total damage.
- Full Auto simulation versus a repeated sequence of Auto steps.

Every balance release should run a larger offline matchup sample separately from the fast pull-request tests.

---

## 28. Persistence, commerce and infrastructure

**Source:** [persistence-and-commerce-infra.md §§3–5](/Users/bisheshkhanal/Desktop/projects/Anime-Combo-Quest/docs/05-technical-architecture/persistence-and-commerce-infra.md:31).

### 28.1 Profile schema

| Item & sources | Recommendation | Rationale | Trade-off / watch-out |
|---|---|---|---|
| §3.1 Profile v1 | Separate `meta`, `wallet`, `roster`, `inventory`, `teams`, `progression`, `commerce`, `transactions` and `settings`. | Clear ownership and migration boundaries. | Budget serialized profile size. |
| §3.1 Metadata | Schema version, timestamps, cumulative active days, tutorial progress, last successful save revision and migration state. | Enables recovery and onboarding continuation. | Test migrations against old real-shaped data. |
| §3.1 Units | One record per unit ID with level, XP, awakening, gear references and skin. | Matches the one-copy roster rule. | No redundant unit-specific shards. |
| §3.1 Inventory | UUID-keyed gear, owned cosmetic sets and later keyed pets. | Stable ownership and reference checking. | Validate equipped-item ownership and duplicate references. |
| §3.1 Progression | Story stars, first clears, highest Wave, checkpoint, pity counters, quest claims and claim periods. | Prevents repeated rewards. | Use UTC and server-calculated period IDs. |
| §3.1 Commerce | Active helper balances, durable product entitlement references, pending deliveries and adjustment records. | Supports purchase recovery. | Avoid duplicating live Roblox pass ownership as permanent saved truth. |

### 28.2 Purchases, gifts and refunds

| Item & sources | Recommendation | Rationale | Trade-off / watch-out |
|---|---|---|---|
| §3.2 Product receipt | One authoritative `ProcessReceipt` handler. Resolve immutable product mapping, acquire profile session, deduplicate purchase ID, grant, confirm durable persistence, then acknowledge. | Prevents most missing and duplicate grants. | Never acknowledge an unsaved purchase. |
| §3.2 Save confirmation | Verify the persisted revision contains the purchase and its grant before returning `PurchaseGranted`. | Calling a save method alone does not establish durability. | Persistence throttling and shutdown require retry handling. |
| §5 Q1 — Offline gifts | Use ProfileStore `MessageAsync()` with a durable transaction record and idempotent inbox claim. | ProfileStore replaced the older `GlobalUpdates` mechanism. | A message is a delivery mechanism, not the only purchase record. |
| §5 Q2 — Receipt retention | Keep 200 recently processed receipts inline for fast checks, plus a durable per-purchase archive with no arbitrary correctness expiration. | Protects against delayed duplicates and later refunds. | Archive before removing the inline record. Monitor storage costs. |
| §3.2 Gift intent | Persist a unique purchase intent and allow only one unresolved gift checkout per sender/product combination. | Prevents ambiguity when callbacks arrive in unexpected order. | Handle receipts that arrive without a matching intent through a recoverable voucher path. |
| §3.2 Cross-profile grants | Use a persistent transaction state machine, idempotent credit operation and reconciliation worker. | Roblox does not provide an assumed atomic commit across two player profiles. | Test crashes at every state transition. |
| §3.2 Refunds | Verify external notification, deduplicate transaction, enqueue account adjustment, revoke attributable benefits and record completion. | Allows safe offline recovery. | Never directly edit a profile currently owned by a live server through an independent writer. |
| Pass trials | Use effective access for temporary perks and owned state for ownership decisions. No permanent consumables during temporary trials. | Prevents trial grants becoming permanent. | Recheck at join and appropriate entitlement changes. |
| Policy failure | Default denied for restricted commerce, ads and transfers. Preserve ordinary earned gameplay. Retry with bounded backoff. | Safely handles policy lookup failures. | Do not punish a free player with a complete game lockout. |
| Pre-roll readiness | Wait for `Player.Presence` readiness, profile readiness and client UI readiness before starting timers or battle progression. | Protects players during loading and ads. | Some client versions report Connected early. Client readiness remains necessary. |

These technical corrections are supported by the current [ProfileStore documentation](https://madstudioroblox.github.io/ProfileStore/), [MarketplaceService reference](https://create.roblox.com/docs/reference/engine/classes/MarketplaceService), [Roblox passes documentation](https://create.roblox.com/docs/production/monetization/passes), [refund webhook documentation](https://create.roblox.com/docs/cloud/webhooks/webhook-notifications) and [Player.Presence reference](https://create.roblox.com/docs/reference/engine/classes/Player).

### 28.3 Refund rules by product category

| Category | Reversal rule |
|---|---|
| Pass | Re-evaluate Roblox ownership and remove dependent access. |
| Cosmetic product | Remove the attributable entitlement and unequip the cosmetic. |
| Storage | Disable additional capacity. Preserve existing items and prohibit new additions while over the limit. |
| Presets | Preserve excess formations in read-only form. |
| Unused helper | Remove outstanding boosted wins associated with the refunded purchase. |
| Partially consumed helper | Remove remaining benefits and record consumed benefit for review. Do not take unrelated earned property. |
| Gift | Reconcile the original transaction against the recipient entitlement or unclaimed voucher. |
| Season | Disable unclaimed premium access and reconcile attributed premium cosmetic grants consistently with disclosed terms. |

### 28.4 Arena infrastructure and defensive controls

| Item & sources | Recommendation | Rationale | Trade-off / watch-out |
|---|---|---|---|
| §3.3 Matchmaking | MemoryStore sorted rating buckets with durable DataStore rating and versioned defense snapshots. | Fast lookup with a reliable source of truth. | MemoryStore entries expire and must be rebuildable. |
| §3.3 Cold start | Clearly labeled practice bots and cached eligible defenses. | Keeps the mode available at low population. | Exclude bots from real-player rating conclusions. |
| §3.3 Leaderboards | Top verified combo, deepest Wave and Arena rating. Batch updates at most once per minute per active player. | Provides social goals without excessive writes. | Do not allow dummy, paid advantages or exploits to dominate competitive rankings. |
| §3.4 Remote limits | Initial budgets of five combat intents per second, ten UI mutations per second, one summon request per second and five code attempts per minute. Add short burst allowances where necessary. | Bounds accidental and abusive traffic. | Tune from measured legitimate usage and latency. |
| §3.4 Validation | Validate types, finite numbers, IDs, ownership, eligibility, sequence and current phase for every mutation. | Enforces server authority. | Rate limiting alone cannot validate a transaction. |
| §3.4 Reward pacing | Server-controlled battle progression and one settlement per battle ID. Never trust client duration or completion reports. | Prevents animation skipping from becoming unrestricted farming. | Honor legitimate summary-mode pacing without artificial delays. |

---

# Domain 06 — Production, compliance and launch

## 29. Team roles, budget and delivery

**Source:** [Production overview §§3–5](/Users/bisheshkhanal/Desktop/projects/Anime-Combo-Quest/docs/06-production-and-launch/OVERVIEW.md:28).

Actual staffing, skill levels and committed funding were not supplied. The following is the operating model I recommend.

| Item & sources | Recommendation | Rationale | Trade-off / watch-out |
|---|---|---|---|
| §4 Game and systems design | Sami as accountable product owner, consistent with the founding GDD. | One owner resolves contradictory feature priorities. | Confirm actual available time. |
| §4 Engineering | One lead Luau engineer owns simulation, persistence and integration. Assign a second engineer to client/UI only when available. | Keeps responsibilities explicit with a minimal team. | A single engineer becomes the largest delivery bottleneck. |
| §4 Art | One contracted pixel artist for template and character delivery, founder responsible for direction and acceptance. | Makes production cost measurable early. | Obtain appropriate commercial rights and editable source assets. |
| §4 Audio | Licensed asset library for baseline effects and contract original signature sounds. | Efficient initial quality. | Preserve license evidence for each asset. |
| §4 QA | Designer and engineer own internal QA. Recruit fresh external phone testers at each gate. | Actual newcomers uncover onboarding problems insiders miss. | Avoid relying entirely on friends. |
| §4 LiveOps | Product owner controls the calendar. Engineering owns emergency releases. | Prevents ambiguous incident responsibility. | Reserve at least 20% of engineering time after public launch for fixes. |
| §4 Initial commissioned art | Set an internal US$300–600 discovery budget for a reference hero, reference skin and revision cycle. | Buys production evidence before making a large commitment. | This is a proposed spending limit, not a vendor quote. |
| §4 MVP external budget | Use a provisional US$2,000–4,000 ceiling for character art, environments and sound, excluding labor and marketing. | Forces an explicit commercial decision. | Obtain real quotes before approving the full roster. |
| §5 Delivery timeline | Target approximately 8–14 weeks to a small public MVP after technical and art capacity are established. | Achievable planning range for a focused small team. | Rebaseline after the first finished unit and vertical slice. |

Do not authorize a full ten-character commission until the single-character production proof and combat presentation have passed.

---

## 30. Compliance and risk

**Source:** [compliance-and-risk.md §§3–5](/Users/bisheshkhanal/Desktop/projects/Anime-Combo-Quest/docs/06-production-and-launch/compliance-and-risk.md:41).

| Item & sources | Recommendation | Rationale | Trade-off / watch-out |
|---|---|---|---|
| §5 Q1 — Option A | Adopt it. Complete the questionnaire based on the actual implemented routes after a transitive audit. | Reduces paid-chance risks and engineering permutations. | No individual architecture decision guarantees a maturity classification. |
| §3.2 Maturity target | Mild, stylized fantasy violence, no realistic injury, gore or gambling presentation. | Broad accessibility and consistent art direction. | Report the actual maximum content intensity accurately. |
| §3.2 Creator prerequisites | Verify account standing, applicable identity/age verification, 2FA and the eligibility route immediately. | These are external dependencies unrelated to code quality. | Do not incur fees or subscriptions without a real business decision. |
| §3.2 Audience expansion | Start with eligible 16+ players. Track 100 unique highly engaged age-checked plays in the applicable 60-day window and the review outcome. | Converts platform eligibility into measurable work. | Ordinary visits do not necessarily qualify. |
| §3.3 IP audit | Original character brief, silhouette review, original naming and abilities, source ownership, independent similarity review and asset provenance. | Stronger prevention than renaming recognizable characters. | Include marketing and purchased art in the same review. |
| §3.3 Emergency response | Disable affected asset references, activate preapproved fallback, preserve evidence, review notice, correct all surfaces and document changes. | Contains a problem quickly while preserving player records. | A takedown can affect the experience itself. A sprite swap may be insufficient. |
| §3.4 Purchase clarity | Exact price, duration, effects, eligibility, ownership requirements and preview. | Protects buyers and reduces support demands. | Test with people unfamiliar with the product. |
| §3.4 Zero-spend week | Require successful progression through all released gameplay systems without Robux. | Directly tests the founding fairness principles. | Future unreleased modes do not belong in this MVP gate. |

Roblox's current publishing guidance distinguishes Kids eligibility at Minimal/Mild from Select eligibility that can include Moderate. It also describes the creator verification, fee or subscription, engaged-player and safety-review requirements. [Roblox Kids and Select](https://create.roblox.com/docs/production/publishing/kids-and-select)

### 30.1 Emulator and policy test matrix

| Persona | Expected behavior |
|---|---|
| US eligible adult | Earned summons and fixed shop items. Eligible optional ad features only when available. |
| US child | No rewarded-video control when ineligible. Plain-language pricing. Equivalent gameplay reward route. |
| Australian account | Same earnable summons and deterministic shop. No paid chance. |
| UK minor | Same earnable summons and deterministic shop. No paid chance. |
| Brazilian minor or unverified account | Same earnable summons and deterministic shop. No paid chance. |
| Belgium / Netherlands | Same earned-route behavior. Independently validate trading eligibility. |
| PolicyService failure | All restricted features denied. Ordinary free play remains available. |

Add four technical cases:

- A restricted purchase is attempted directly without using the intended UI.
- An unlisted gift product reaches the receipt handler without an active checkout.
- A refund arrives before the original grant has completed.
- A temporary pass entitlement expires while the player has dependent content equipped.

The emulator verifies application behavior. It does not independently establish legal compliance or DevEx eligibility.

---

## 31. Analytics, growth and marketing

**Sources:** [analytics-and-growth.md §§3–5](/Users/bisheshkhanal/Desktop/projects/Anime-Combo-Quest/docs/06-production-and-launch/analytics-and-growth.md:40), [Contracts §5 Q5](/Users/bisheshkhanal/Desktop/projects/Anime-Combo-Quest/docs/CONTRACTS.md:148).

### 31.1 Canonical telemetry contract

Use lower-case `snake_case` event names. Maintain a server-side event record with:

- `event_name`
- `event_version`
- `session_num`
- `player_stage`
- `placement`
- `mode`
- `content_version`
- `server_timestamp`

Add transaction, product and combat details as relevant.

Map a limited subset into native Roblox analytics. Roblox allows up to three custom fields for the applicable event types, so the skeleton should not assume that every arbitrary dimension can be attached to every Creator Hub event. [Roblox custom analytics fields](https://create.roblox.com/docs/production/analytics/custom-fields)

### 31.2 First-session funnel

Use one canonical ordered funnel.

| Step | Event |
|---:|---|
| 1 | `player_ready` |
| 2 | `prologue_started` |
| 3 | `first_chain_seen` |
| 4 | `prologue_won` |
| 5 | `starter_team_claimed` |
| 6 | `first_summon_completed` |
| 7 | `stage_1_cleared` |
| 8 | `first_upgrade_completed` |
| 9 | `first_team_change` |
| 10 | `stage_5_cleared` |
| 11 | `chapter_1_cleared` |

Track `session_10m_reached`, `manual_enabled`, `first_focus_set`, `first_team_test`, `first_20_hit_chain` and `first_voluntary_replay` as independent milestones because they can occur in different orders.

### 31.3 Other telemetry

| Item & sources | Recommendation | Rationale | Trade-off / watch-out |
|---|---|---|---|
| §3.1 Economy | Record every authoritative grant and spend with amount, balance, source, resource ID and boost contribution. | Supports inflation and pacing diagnosis. | Do not double-log retries. |
| §3.1 Commerce | Distinguish impression, preview, prompt, confirmed grant, refund and failure. Capture contextual placement and actual paid value where supported. | Identifies where purchase intent is lost. | A purchase prompt is never counted as revenue. |
| §3.1 Combat | Log mode, rounds, elapsed time, outcome, maximum hits, chase count, opening damage, first casualty, team composition and Auto participation. | Measures the founding gameplay promises directly. | Aggregate or sample high-volume combat details. |
| §3.1 Arena | Track attacker win rate by rating band, relative team strength, defense composition, opponent choice and opening outcome. | Separates matchup selection from combat imbalance. | Overall win rate alone obscures underlying problems. |
| §3.2 Phone protocol | Ten fresh testers initially across at least two physical phones. Repeat after major onboarding changes. | Provides direct usability evidence. | Include low-memory Android devices and variable networks. |
| §3.2 Performance | Stable 30 FPS baseline, p95 frame time ≤33 ms during ordinary combat, investigate sustained drops below 25 FPS. | A measurable mobile release target. | A Studio desktop preview is insufficient. |
| §3.3 Icon | One original recognizable hero silhouette, clear face and an upward combo spark. | Legible at small display sizes. | Avoid decorative detail that vanishes at thumbnail size. |
| §3.3 Thumbnails | Test an airborne 16-hit chain, a four-character confrontation and a formation-to-combo comparison. | Tests whether combat or collection drives interest. | Every visual must represent the actual game. |
| §3.3 Game video | 25 seconds of captured gameplay. Use 0–8s for the full chain, 8–15s for building the formation, 15–20s for acquisition and 20–25s for the boss or social demonstration. | Shows the differentiated experience quickly. | Do not imply a Mythic is guaranteed from ordinary pulls. |
| §3.3 Update invitations | One genuine update event every two weeks when meaningful content ships. | Gives players a specific reason to return. | Do not extrapolate a single developer's reported 3x result into a forecast. |
| §3.4 Experiment #1 | Test the first-chain opening and tutorial versus a shorter direct opening. | First-minute comprehension has higher leverage than price optimization. | Keep acquisition source and device distribution comparable. |
| §3.4 Experiment #2 | Test Team Builder guidance and the voluntary dummy demonstration. | Determines whether users discover the strategic layer. | Measure both formation edits and retention. |
| §3.4 Experiment #3 | Compare 49 R and 99 R starter positioning once traffic supports it. | Tests actual gross revenue per player. | Preserve existing entitlements and avoid misleading price changes. |
| §5 Q1 — Weekly dashboard | One Monday operating dashboard as specified below. | Makes decisions repeatable and visible. | Assign one owner to record the decision arising from each metric. |
| §5 Q2 — Learning ad budget | Maximum US$50 initially, released in small batches after phone testing and gameplay video approval. | Limits the cost of discovering a broken funnel. | No guaranteed number of strangers or qualifying engaged players. |

### 31.4 Monday dashboard

| Measure | Public-test gate | Healthy target | Response if weak |
|---|---:|---:|---|
| First-minute bounce | <25% | <20% | Improve loading and immediate interaction. |
| First chain seen | ≥85% of ready players | ≥95% | Investigate onboarding delays and crashes. |
| First voluntary formation change | ≥30% | ≥50% | Improve Team Builder feedback. |
| Day 1 retention | ≥8% | ≥10% | Fix first-session objectives. |
| Day 7 retention | Measure | ≥3% | Improve midgame goals. |
| Average session | ≥8 minutes | 13–18 minutes | Review combat and progression pacing. |
| Median session | Report separately | Increasing across cohorts | Check that long sessions are not hiding early abandonment. |
| Daily payer conversion | Establish baseline | 1–2% | Review product relevance and visibility. |
| Daily gross ARPDAU | Establish baseline | 2–5 R | Review conversion, order value and repeat purchases. |
| Seven-day repeat spending | Establish baseline | Increasing without retention harm | Evaluate meaningful repeatable purchases. |
| Refunds | No unexplained incidents | Near zero | Review grants, descriptions and accidental checkout. |
| Character production time | Measured | Within agreed budget | Reduce content promises. |
| Save and purchase integrity | No unresolved loss | No unresolved loss | Stop release expansion and repair. |

### 31.5 Sample-size discipline

A public test with 200 people and reported D1 of 8% means approximately 16 returners. That is too little evidence to distinguish small improvements reliably.

Use:

- Ten fresh players for qualitative usability findings.
- 200–500 strangers for early directional behavior.
- Approximately 1,000 acquired users before treating an 8–10% retention estimate as relatively informative.
- Larger cohorts and completed observation windows for monetization experiments.
- At least two complete weekly cycles when running a meaningful pricing comparison.

A $50 test is a learning expense. Do not assume it automatically buys statistical confidence or Roblox audience qualification.

---

# Part 3 — Recommended revised release gates

The current gates reward document completion and feature quantity. Replace them with the following.

## M0 — Approve the hypothesis

**Required**

- Original IP direction approved.
- Ten-unit MVP boundary approved.
- Earnable-only summon model approved.
- All eight root decisions recorded.
- Rendering and physical-device target selected.
- Four-unit starter chain defined.
- Art proof budget and owners established.
- No unresolved architectural fork affecting the prototype.

**Exit:** start building.

## M1 — Prove the core fantasy

**Required**

- Four-unit combat prototype.
- Actual 16-hit Auto opener.
- One complete original art sample and one skin.
- 1x, 2x and summary playback.
- Manual focus and action selection.
- Formation-order puzzle.
- No opening knockout in the reference equal-power test.
- Stable baseline-phone performance.
- Ten uncoached playtests.

**Exit:** at least eight understand the chain, six improve a formation and five voluntarily play another encounter.

## M2 — Prove the loop

**Required**

- Six playable units.
- Three encounters.
- Working team editor.
- First awakening and equipment demonstration.
- Persistent player data.
- Disconnect-safe rewards.
- Full first-session instrumentation.
- Measured unit production cost.

**Exit:** players understand why they should acquire another unit and what they want to improve in their current team.

## M3 — Public MVP

**Required**

- Ten units and ten stages.
- Infinite Waves.
- Complete earned summon path.
- Two gear slots and deterministic upgrading.
- Simple daily and weekly goals.
- Compact hub and showcase.
- Three paid products.
- Tested purchase and refund handling.
- Gameplay video, physical-device QA and policy checks.

**Exit:** D1 approximately 8% or higher, average sessions at least eight minutes, usable mobile controls and no unresolved economy or purchase-loss defects.

## M4 — Commercial validation

**Required**

- Demonstrated repeat demand for new units and cosmetics.
- Three consecutive sustainable content releases.
- Stronger midgame progression.
- Carefully expanded direct offers.
- Optional gifts after delivery reliability is established.
- Verified actual creator earnings and monthly costs.

**Exit:** D1 around 10%, improving D7, conversion around 1% or better, progress toward 2–5 gross ARPDAU and a credible route to covering operating costs.

## M5 — Conditional expansion

Add pets, Arena, seasons, co-op and other features independently according to demonstrated demand and capacity.

Do not treat every successful feature as an obligation to add another mode.

---

# Part 4 — What I would keep, change and remove

## Keep unchanged

- Four combat slots.
- Alternating turns.
- No speed stat.
- No mana or energy.
- Exactly five kit components.
- Four physical combo states.
- Five ordinary status effects.
- Once-per-round chase eligibility.
- No artificial chase falloff.
- AoE combo states on the primary target only.
- Auto-first, manual-optional play.
- Server-authoritative combat and economy.
- Data-defined content.
- Free animation skipping.
- Gear swapping without fees.
- Auction house built last, if ever.

These constraints give the project its identity.

## Change immediately

- Delayed chase onboarding.
- The opening damage benchmark.
- The example team's Auto incompatibility.
- Franchise-derived character concepts.
- Full planning freeze before experimentation.
- Paid random reward leakage.
- Unbounded roster expectations.
- Mandatory social hub complexity.
- The assumption that repeated products are automatically appropriate for permanent ownership.
- The requirement to fill every pricing tier before demand exists.
- Premature weekly character and event commitments.

## Remove from the active launch plan

- Paid 3x battle speed.
- Paid revives.
- Permanent double random drops.
- Paid summon currency.
- Paid Arena tickets.
- Premium-track summon gems.
- Random equipment reforging.
- Offline earnings chest.
- Global server-wide purchases.
- Numbered limited editions.
- All-Pass Bundle.
- Guild infrastructure.
- Auction house implementation.
- Real-time draft PvP.
- Membership and Plus referral targets.

These can consume a disproportionate amount of development and maintenance capacity while providing little evidence about the quality of the original game.

---

# Research basis

The judgments above are grounded in the six supplied research documents, particularly their distinctions between observed market behavior, anecdotal results and internal recommendations.

| Research document | Most relevant conclusion |
|---|---|
| [PLAYBOOK.md](/Users/bisheshkhanal/Desktop/projects/roblox-game-research/monetization/PLAYBOOK.md) | Prove solo-start comprehension and retention, test three items, expand deliberately. |
| [POLICY_AND_ETHICS.md](/Users/bisheshkhanal/Desktop/projects/roblox-game-research/monetization/POLICY_AND_ETHICS.md) | Avoid paid chance, deceptive urgency, purchases at loss and paid competitive advantages. |
| [MECHANICS_CATALOG.md](/Users/bisheshkhanal/Desktop/projects/roblox-game-research/monetization/MECHANICS_CATALOG.md) | Individual mechanics depend on collection size, social visibility, repeat demand and support capacity. |
| [PLATFORM_TOOLS.md](/Users/bisheshkhanal/Desktop/projects/roblox-game-research/monetization/PLATFORM_TOOLS.md) | Implement server-controlled commerce, live pricing, purchase recovery and player-specific eligibility. |
| [CASE_STUDIES.md](/Users/bisheshkhanal/Desktop/projects/roblox-game-research/monetization/CASE_STUDIES.md) | Borrow deterministic early access, cosmetic editions and per-battle helpers. Store listings alone do not establish revenue. |
| [GENRES.md](/Users/bisheshkhanal/Desktop/projects/roblox-game-research/genres/GENRES.md) | Anime RPGs carry substantial production, policy and ongoing content risks for a small builder, despite strong commercial potential. |

---

# Final recommendation

**Build the sixteen-hit chain before building the business around it.**

The most important moment in Anime Combo Quest is a player seeing an enemy launched into the air, watching their entire squad chase it across the screen, realizing why the formation worked and immediately wanting to try another combination.

That moment determines whether the roster is worth collecting, whether skins are worth displaying, whether gear is worth earning and whether another battle is worth starting.

The founding design already understands this exceptionally well. The planning skeleton should protect that insight.

Approve the eight root decisions, reduce the launch scope, validate one production-quality character, implement the four-unit simulator and put a complete chase sequence on a real phone.

If that experience works, the rest of the planning tree becomes valuable.

If it fails, discovering that after one or two weeks will have saved the team months of work.

**Review complete. No workspace files were created, edited or deleted.**
