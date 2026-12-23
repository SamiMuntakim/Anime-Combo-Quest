# Story Bible

> **Parent:** [OVERVIEW.md](./OVERVIEW.md) · **Uses:** [modes-and-social.md](./modes-and-social.md) §3.1, naming rules in [CONTRACTS.md](../CONTRACTS.md) §7

Ten worlds, each a pixel parody of a famous kind of anime, and one light thread that ties them together. The thread is new (PRD D-01 asked for worlds without an overarching story). It never blocks play: every scene can be skipped, and a player who skips them all misses nothing they need.

## The thread

Every world hangs on one great **Chain**. That is why a kick from one hero can be finished by another from a different world: chains are how worlds touch. Someone is cutting it, link by link. When a link breaks, its world is shut off, its heroes forget the others, and its strongest fighter goes wrong.

You are the one who can still link heroes together. **Crease**, a fussy little paper crane, flies with you and does the explaining. Each world's boss holds a **Link**. Win it back and the way to the next world opens.

The one cutting is **the Editor**: a tidy, polite, tired voice who thinks ten loud worlds are too many and one clean blank page would be better. Crease was folded from a page of the Editor's own work, a letter that was never sent (its pet text already says "Folded from a very important letter. Oops."). That is the twist of chapter 9 and the heart of chapter 10. The Editor isn't destroyed. They pick up a pen again.

| # | World | Kind of anime it winks at | Boss at 5 | Boss at 10 | What the thread does |
|---|---|---|---|---|---|
| 1 | Redwake Harbor | Pirates | Cinder | Captain Rosa | Crease finds you. The first Link. Rosa only wanted the sea back |
| 2 | Duskveil Village | Ninjas | Old Cleaver | Lord Umbra | Umbra got a neat letter with an offer. The Editor's first trace |
| 3 | Palebell Court | Spirit swords, afterlife officers | yes | yes | A court that files the dead. The Editor's stamps are on the paperwork |
| 4 | Midnight Railway | Demon hunters on a night train | yes | yes | The train has no last stop: its last page was torn out |
| 5 | Cursebound Academy | A school for sorcerers | yes | yes | Curses made of crossed-out names. First time the Editor speaks |
| 6 | The Last Rampart | Giants outside the wall | yes | yes | Beyond the wall is nothing but white. The low point: a Link is lost |
| 7 | Capeline City | Hero school and licensed heroes | yes | yes | Heroes from worlds 1 to 6 begin to answer. Hope |
| 8 | Cloudpeak Tournament | Martial arts, energy beams | yes | yes | The Editor hosts a tournament: winner's world stays |
| 9 | Eclipse Keep | Dark fantasy | yes | yes | Crease learns whose letter it is, and leaves for a while |
| 10 | The Blank Page | The empty manga page itself | yes | the Editor | Everyone comes back. The page is drawn full |

## Voice

- Funny first, warm second. Short lines a ten-year-old can read: at most 90 characters each, no hard words.
- A scene is 2 to 5 lines, before or after a fight. In a chapter, 4 to 6 scenes: the first stage, around the mid-boss, one breather, and before and after the boss. The other stages just play.
- **Crease** worries about creases, rain and scissors. Says "Unfold and explain!" never more than once a chapter.
- **You** never speak. The first fighter of the team may (`who = "LEAD"`), in lines that fit anyone.
- **The Editor** is polite, uses "please", and corrects other people's grammar. No portrait until chapter 10.
- Bosses are people with a reason, beaten and then a bit relieved. Nobody dies on screen.
- Every enemy has a name and one trick the player can see.

## Rules

- Our own names only: no names, places, attacks, symbols or catchphrases from any real series, and no near copies ([CONTRACTS.md](../CONTRACTS.md) §7).
- Mild: no blood, no gore, no romance, no real religion, no gambling, no real brands.
- No text says what to buy.

## Where it lives

`Data/Story/<World>.luau` holds the ten stages and their `scenes`; enemies and moves are in `Data/Worlds/<World>.luau`; how it all looks is in client `Battle/Worlds`, `Battle/Arenas` and `Screens/Stages/Worlds`.
