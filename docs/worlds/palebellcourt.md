# Chapter 3: Palebell Court

> **Status:** Built, borrowed art · **Parent:** [story-bible.md](../01-gameplay/story-bible.md) · **Tools it uses:** [enemy-toolbox.md](../01-gameplay/enemy-toolbox.md) · **How it was built:** [build-log/world3.md](../build-log/world3.md)

## The place
A white court of the afterlife under an evening that never ends. Bell towers, long stairs, paper lanterns, and walls made of drawers with everyone's file. Officers in dark coats have swords with names. Spirits queue with numbered tickets; the front of the queue means "well done" and a cup of cocoa. Nobody is judged for anything, and nobody dies: the court only files.

**In battle:** bells. This is the first chapter with battlefield rules, Marks and phases, so it shows them one at a time.

- **A stamp is a Mark.** Some enemies give it, one enemy looks for it, and the bell gives it to both sides.
- **A sword wakes up** when its owner is below half HP. On Lark it is one new Attack, on Judge Vesper two new Skills.

## Crew
Ids are `palebell_<key>`. All of them fight for the faction "Palebell Court".

| Key | Name | Element | The trick a player sees | The answer | Borrowed sheet |
|---|---|---|---|---|---|
| `spirit` | Forty-Three, Spirit in the Queue | Water | Heals 20% whenever a friend falls | Hurt them all, then finish | `duskveil_smoke`, moon-pale |
| `stamper` | Tamp, Stamp Officer | Fire | Stamps whoever Tamp hits (Mark) | Cleanse, or beat Rook | `duskveil_trainee`, red cap |
| `inspector` | Rook, Stamp Inspector | Dark | Goes after Marks and does 40% more to them | Beat Rook first | `redwake_viper`, navy |
| `officer` | Lark, Sword Officer | Wind | Below half HP the sword wakes up: hits the neighbors too, and knocks back | Finish Lark quickly, one at a time | `redwake_corsair`, black coat |
| `ringer` | Toll, Bell Ringer | Light | Every 2nd turn a Shield of 8% for everyone | Hit hard between the bells | `redwake_brute`, brass vest |
| `porter` | Hutch, Drawer Keeper | Water | Takes 35% of the damage aimed at the others | Beat Hutch, or use hits on everyone | `redwake_guard`, green brass |
| `archivist` | Folio, Archivist | Dark | Once, brings a friend back with 35% HP; heals a little | Beat Folio first | `redwake_surgeon`, blue |
| `lamplighter` | Glim, Lamplighter | Fire | Puts one hero to Sleep, half the time | Any hit wakes the hero | `redwake_tempest`, violet |
| `clerk` | **Clerk Moth**, Elite Head of Forms | Wind | See below | | `redwake_headsman`, two colors of ink |
| `judge` | **Judge Vesper**, Elite Judge | Light | See below | | `redwake_captain`, lavender |

Only Folio's healing is a trick from the first two chapters.

## Stages
| | Name | Teaches | Battlefield | Scene |
|---|---|---|---|---|
| 1 | Take A Number | Whom to beat first: a queue that heals | | before |
| 2 | The Stamp Desk | Mark: Tamp stamps, Rook collects | | |
| 3 | Evening Bell | Marks work for the player too: chase them | **Evening Bell**: every 2nd round a Mark for one on each side | |
| 4 | Swords Have Names | Phases, small: Lark | | after |
| 5 | **Clerk Moth** | A Shield that grows back; stamps on everyone | | both |
| 6 | Tea Break | The breather. Toll's bell, and focusing one enemy | **Tea Break**: every 2nd round everyone heals 6% | after |
| 7 | A Thousand Drawers | A bodyguard and a second chance, in front of Tamp and Rook | | |
| 8 | Now Serving | The weird one. A number is called, and maybe it's yours. Sleep | **Now Serving**: each round someone gets a Shield of 12% and 25% ATK | after |
| 9 | The Long Stairs | All of it: two swords, Shields, Sleep | | |
| 10 | **Judge Vesper** | The bell again, now with somebody who aims at Marks | **Evening Bell** | both |

## Bosses

### Clerk Moth (`palebell_clerk`)
A giant behind a tiny desk, hired because nobody else could lift the big stamp. Starts behind a Shield of 12% and adds 10% every 2nd turn. *Stamp, Stamp, Stamp* hits and marks a hero and the neighbors; Rook is standing right there. **At 50%, "Overtime":** two debuffs come off, and the Skill becomes *In Triplicate*, which hits and marks everybody.

**The plan:** beat Rook, so that stamps mean nothing. Break the paper with long chains, and keep an Ult for overtime.

### Judge Vesper (`palebell_judge`)
Dry, exact, secretly kind. The sword is called Verdict and opens in three steps:

| Step | From | Skill |
|---|---|---|
| Sealed | the start | *Sealed Verdict*: one hero, and Defense Down |
| "Open, Verdict" | 65% HP | *Open Verdict*: that hero and the neighbors. A Shield of 10% |
| "Ring, Verdict" | 30% HP, never skipped (`holds`) | *The Last Bell*: everybody, and Attack Down. Three debuffs come off, and every hero gets a Mark |

Vesper aims at Marks, and has a Chase, *Filed Under Ouch*, after a knockback. Only Lark's awake sword knocks back in this fight.

**The plan:** beat Lark quickly, or leave Lark above half HP. Watch whom the bell marks. Keep the Ults for the last bell.

## Story
The court files everything that ends. Lately neat white forms arrive that say whole worlds have ended, already stamped. Moth never checked, because the stamps were in order. Vesper read "ended", and took the Link into safekeeping.

- **Opening:** the stamp on Umbra's letter (end of chapter 2) leads here. Crease finds the clouds in alphabetical order.
- **1:** Forty-Three has waited so long that the reason is gone. In **8** the number is called at last. The friends in the queue say "well done" every day, so Forty-Three takes another ticket.
- **4:** Lark's sword is for opening letters. There are many letters now, all white and very neat.
- **5:** Moth sees the desk for the first time in years, and the files of Redwake Harbor and Duskveil Village: "ended". Crease objects: Rosa shouted on Tuesday.
- **6:** Toll says what waits at the front of the queue.
- **10:** "I do not explain. I file." Afterwards Vesper reads the small print: *unless somebody objects*. The Link comes back. Crease sees the neat writing again and pretends not to know it.
- **Hook:** the file holds one more thing, a ticket for the midnight train. The destination is blank.

**For later chapters.** Vesper speaks in short, complete sentences, never shouts, uses no contractions, calls Crease "bird", and hides kindness behind rules ("That was not advice. It was a ruling."). No text says "he" or "she" about Vesper, Moth or anyone else here; keep it that way.

## Look
- **Battle:** `PalebellCourt` in [tools/ui/arenas/palebellcourt.py](../../tools/ui/arenas/palebellcourt.py). Lavender stone, peach sky, dark blue tiles, warm lanterns. Two bells swing, spirits bob on the stairs, and forms drift down. The great bell in the middle is mostly behind the round counter in battle, so the smaller one stands to the left of it.
- **Map:** [Worlds/PalebellCourt.luau](../../src/client/Screens/Stages/Worlds/PalebellCourt.luau). Plaza and queue below, a street of archives, the bell tower above.
- **Rewards:** the frame "Palebell" at 20 stars; the title "Bell Ringer" and the skin "Palebell Empress" at 27.

## To redraw when real sprites come
- **Forty-Three:** a round, pale spirit with a paper ticket, like the ones on the stairs. No weapon.
- **Tamp:** a stamp on a long handle instead of the club. **Rook:** a magnifying glass and a ruler; the borrowed hood has a pirate's skull on it.
- **Lark:** a slim sword that gets longer and shows a pale green ribbon once it is awake.
- **Toll:** bells for fists. **Hutch:** a drawer for a shield, and no diving helmet. **Folio:** a stack of files. **Glim:** a lantern on a pole.
- **Clerk Moth:** a very large person with a very large stamp instead of the axe, sleeve covers and a green visor. Two clips: one stamp, and three.
- **Judge Vesper:** a long pale robe, a flat judge's hat and a sheathed sword. Three clips for the three steps; in the last a small bell hangs from the sword. Vesper's Chase now plays the Attack.
