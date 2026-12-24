# Chapter 5: Cursebound Academy

> **Parent:** [story-bible.md](../01-gameplay/story-bible.md) · **Tools used:** [enemy-toolbox.md](../01-gameplay/enemy-toolbox.md) · **Build log:** [world5.md](../build-log/world5.md)

## Place
A school for sorcerers on a wooded hill above a big city, at dusk, in purple and teal. Two plain wooden gates with nothing on them, a clock tower, a round gym, and a snack machine with tape across it: button E4 is missing. Curses are grumpy ink blobs with teal eyes, looking over the yard wall. Pupils are overworked.

## In battle
Debuffs move here. They jump (Smudge), come back (Carbon) and go off (Nib). The closed classroom is the world's own law: no Ults before round 3, and from the 2nd chase of a chain on, chases do 30% more.

## Crew
Ids are `cursebound_<key>`.

| Key | Name | Element | Trick | Answer | Borrows |
|---|---|---|---|---|---|
| `pupil` | Nodd, Tired Pupil | Water | A hit puts to sleep 35% of the time | Beat Nodd early; any hit wakes a sleeper | Pip, teal |
| `smudge` | Smudge, Grumpy Curse | Dark | Poisons; once a round the Poison also jumps to a random hero | Cleanse, or beat Smudge first | Haze, violet |
| `locker` | Rattle, Locker Haunt | Wind | Can't be hurt while any friend stands | Leave Rattle for last | Nettle, grey-teal |
| `note` | Nib, Note Passer | Fire | First note marks, the next one on a marked hero always crits | Cleanse the Mark, or beat Nib between the two | Inka, pink and gold |
| `copycat` | Carbon, Copy Monitor | Light | Once a round a debuff on Carbon wipes two off and gives you Attack Down | Plain damage, or let a healer apply it | Echo, crimson |
| `vending` | Clunk, Machine Guard | Water | One hit effect takes at most a tenth of its HP | Chains; Burn and Poison | Dredge, red |
| `janitor` | Mop, Night Cleaner | Wind | Once, revives a fallen friend at 40% HP | Beat or Stun Mop first | Kip, yellow |
| `coach` | Coach Huff, Gym Teacher | Fire | Once, stays up at 1 HP with Attack Up | Keep a small hit for it | Thump, blue |
| `prefect` | **Prefect Nix**, boss at 5 | Light | See below | | Captain Rosa, pale blue |
| `headmaster` | **Headmaster Blot**, boss at 10 | Dark | See below | | Lord Umbra, teal |

## Stages
| # | Name | Enemies | Rule of the field | Teaches | Third star |
|---|---|---|---|---|---|
| 1 | The Wooden Gate | 3 Nodd | | Sleep | 12-hit combo |
| 2 | Ink on the Stairs | Smudge, Nodd, Smudge | | Poison that jumps | Chase 3 times |
| 3 | Locker Hall | Smudge, Rattle, Nodd | | Who to hit first | 3 rounds |
| 4 | Closed Classroom | Nodd, Nib, Carbon | Closed Class | The rule in an easy fight; Mark and copy | 14-hit combo |
| 5 | Prefect Nix | **Nix**, Nib, Carbon | | Change who ends the chain | 3 rounds |
| 6 | Button E4 (breather) | Clunk, Mop, Nodd | | The damage cap, the revive | 4 rounds |
| 7 | Gym Class | Huff, Carbon, Huff | Extra Laps: two chases each per round | Long chains, last stand | Chase 6 times |
| 8 | Pop Quiz (the weird one) | Clunk, Nib, Nodd, Rattle | Pop Quiz: a snack, a nap, Marks for all, and again | Plan by the round | Chase 8 times |
| 9 | The Name Cellar | Huff, Mop, Smudge, Carbon | | Everything together | Chase 4 times |
| 10 | Headmaster Blot | Smudge, **Blot**, Smudge, Mop | Closed Class | See below | Chase 5 times |

## Bosses
**Prefect Nix** keeps rules and punishes repeats. Whoever ends a chain of 2 or more on Nix gets Silence for 2 turns. So let different heroes finish, or one who only needs Attacks.
- 60%, "Rule 2: No Running!": a Shield for everybody, and Nix's Attack also lowers ATK.
- 30%, "Rule 99: No Winning!" (HP stops here): takes off debuffs, a Shield, and the Skill becomes a hit on everyone.

**Headmaster Blot** takes half of every hit aimed at a Smudge. That was meant to protect them, and it is the way to win: a move on everyone hurts Blot several times. The room is a closed classroom, and each phase adds a rule.
- Start: "Roll Call", damage to all and some Poison. Ult from Blot's 3rd turn.
- 60%, "Rule: No Talking!": a Shield, one hero gets Silence, and the Skill may Silence too.
- 30%, "Rule: Nobody Leaves!" (HP stops here): takes off debuffs, a Shield for everybody, a harder Skill every 2nd turn.

## Scenes
- **Opening, stage 1:** the team brings back the suitcase with the crossed-out name (end of chapter 4). Nodd falls asleep in the middle of a sentence.
- **After 3:** Rattle hides from "the red line". Crease wants to hide, too.
- **5:** Nix has a rule against paper birds. Then: curses were people in a story once.
- **6:** The machine gives Crease a tiny umbrella.
- **After 9:** Smudge had a name, and somebody drew a line through it. **The Editor speaks for the first time**, to correct Crease's grammar ("My friends and I. Please."), and says what they do: cut what is too loud. The last scene of chapter 10 comes back to that correction.
- **10:** Blot carries crossed-out names home and locks them in. Afterwards one Smudge finds the suitcase and reads the name under the line: Pemberton, nearly a wizard. Hook: "You will find there is nothing beyond the wall."

## For the next chapters
- Curses are characters **the Editor crossed out**. Their names can come back. Pemberton is a Smudge and has no id.
- Crease and the player have heard the Editor and seen a page with a collar, and heard that the Editor cuts what is too loud.
- Blot names the Last Rampart as "the wall around everything".
- Crease owns a tiny umbrella. It matters in chapters 8, 9 and 10.

## When real sprites come
Redraw in this order: Smudge (a round ink blob, not a person), Blot (robe, ink-stained hands, a big red pen), Nix (uniform, armband, handbook), Clunk (half person, half snack machine), Rattle (looks out of a locker door), Nodd (school uniform, rings under the eyes), then Nib, Carbon, Huff, Mop. Take each out of `standIns` in [the look file](../../src/client/Battle/Worlds/CurseboundAcademy.luau) and restage its moves there.
