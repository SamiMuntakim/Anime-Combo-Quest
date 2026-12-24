# Chapter 9: Eclipse Keep

> **Date:** 2026-12-22 · **State:** built headlessly, not checked in Studio · **Thread:** [story-bible.md](../01-gameplay/story-bible.md) · **How it was built:** [world9](../build-log/world9.md)

A ruined black castle under a black sun with a thin ring of fire. The knights are paid to be gloomy and are bad at it. Mild throughout: nobody is hurt, the skeleton is only cold.

**In battle it is about lasting.** Enemies get up again, hide behind Shields and hit harder when wounded, and the eclipse weakens healing. Shields, Cleanse and the order in which enemies fall matter more than one big Ult.

## The letter
Crease is folded from the letter the Editor never sent. Its exact words, all of them; chapter 10 starts from them:

> Dear reader, I drew ten worlds for you.
> Did anybody like them?
> If not, that is all right. I will tidy up.

It was never sent, so nobody ever answered, and the Editor began to tidy up.

## Crew
Ids are `eclipse_<key>`. Moves and numbers: [Data/Worlds/EclipseKeep.luau](../../src/shared/Data/Worlds/EclipseKeep.luau).

| Key | Name, title | Element | Trick | Answer | Borrowed sheet |
|---|---|---|---|---|---|
| `squire` | Gloam, Gloomy Squire | Dark | Attack Up when a friend falls | Weaken all, then finish them together | `redwake_deckhand`, dusk blue |
| `bones` | Drafty, Chilly Skeleton | Water | Survives one deadly hit and heals 25% | Keep a chase or a second attacker for him | `duskveil_twin`, ivory |
| `armor` | Clank, Empty Armor | Wind | Starts with a Shield, new one every 3rd turn | Leave him for last, or break it in one turn | `redwake_guard`, grey steel |
| `crow` | Mope, Crow Keeper | Dark | Steals a buff, Shields first | Beat Mope before putting up Shields | `duskveil_smoke`, plum |
| `archer` | Smolder, Torch Archer | Fire | Burns the back row | Cleanse | `redwake_marksman`, dull rose |
| `knight` | Sir Sulk, Sulking Knight | Water | +6% damage per 10% HP lost, at most +50% | Don't leave him half beaten | `duskveil_boulder`, blue-green |
| `candle` | Taper, Candle Keeper | Light | Heals; once, revives a friend with 40% HP | First target | `redwake_surgeon`, cream |
| `minstrel` | Dirge, Sleepy Minstrel | Wind | 40% chance of Sleep | Cleanse, or let small hits wake you | `redwake_tempest`, brown and lilac |
| `rust` | Sir Rust, Elite Door Guard | Fire | Below | | `duskveil_cleaver`, green iron, orange rust |
| `king` | The Last King, Elite Ruler | Dark | Below | | `duskveil_umbra`, black and gold |

## Bosses
**Sir Rust (9-5).** A Shield of 20% at the start. At 65% HP the helmet falls off: Defense Down, Attack Up, and his Skill now hits everybody, because he can't see. At 30% the breastplate goes: twice the Defense Down, and his Attack hits neighbours. Plan: Ults are worth most once armour is off, and then it has to go fast.

**The Last King (9-10).** At the start of his own turn he calls back the first knight in the line who is down, once, with 45% HP. At 50% HP the sun goes dark: two buffs gone from every hero, Shields for his side, and `Total Eclipse` (everybody, half chance of Burn) instead of `Royal Sigh`. At 25% his HP holds, and his side heals 12%. He chases whoever Sir Sulk knocks down. Plan: beat Gloam first, so the weakest comes back, and put Shields up after the sun has gone, not before.

## Stages
| Stage | Who | Teaches |
|---|---|---|
| 1 The Long Drawbridge | Gloam ×3 | Spread damage, then finish |
| 2 The Drafty Hall | Drafty ×2, Gloam | An enemy that gets up |
| 3 Crow Tower | Mope ×2, Clank | Shields: theirs to break, yours to be stolen |
| 4 Half a Sun | Sulk, Smolder ×2, Drafty; field `eclipse_dim` | Healing −25%, and Burn |
| 5 Sir Rust | Rust, Clank, Gloam | Boss phases |
| 6 The Candle Room | Taper ×2, Drafty, Gloam | Breather: who falls first decides |
| 7 On, Off, On, Off | Dirge ×2, Sulk; field `eclipse_flip` | The odd one: light rounds heal all 5%, dark rounds hurt all 6% |
| 8 The King's Library | Clank, Mope ×2, Dirge | Everything against Shields and buffs |
| 9 The Last Watch | Clank, Sulk, Taper, Smolder; `eclipse_dim` | Order, with weak healing |
| 10 The Last King | Clank, King, Sulk, Gloam; `eclipse_dim` | All of it |

## Scenes
Intro, then: 1 before (despair practice), 5 before and after (nobody told him it was a library), 6 after (draughts, candles, Black Wolf), 8 after (all ten worlds in pencil, one page missing, folded into a bird), 9 after (Crease unfolds, reads the letter, leaves the tiny umbrella and flies off), 10 before and after.

- **From the end of 9-9 on Crease is gone.** No `CREASE` line in stage 10. In the last line the leader talks to Crease and gets no answer.
- The King gets the promise of a next page, and hands over the ninth Link. **Hook:** a white door in the castle that wasn't there yesterday.
- "Unfold and explain" is whispered here, once, and meant literally.

## When real sprites come
Take the mob's line out of `standIns` in [Battle/Worlds/EclipseKeep.luau](../../src/client/Battle/Worlds/EclipseKeep.luau) and set the `distance` of its staging again. Most in need of their own: the King (a crown and a cape; he has a ninja's pose now), Drafty (a skeleton with a scarf; now a pale fighter), Clank (nobody inside; now a bearded diver in grey), Mope (a crow on the arm). Sir Rust wants three looks, one per phase.

The backdrop is [eclipsekeep.py](../../tools/ui/arenas/eclipsekeep.py), the map [EclipseKeep.luau](../../src/client/Screens/Stages/Worlds/EclipseKeep.luau).
