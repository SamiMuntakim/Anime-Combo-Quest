# Endgame: Raids, Pets, Deep Waves, Gear Sets

> **Changed 2026-12-25:** four raid bosses (`raid_brrr`, `raid_fairshare`, `raid_lullaby`, `raid_boomerang`) and all gear sets are gone; what this page says about them is history. The other three bosses gave way to Limitless Frost, Black Wolf and Light Hawk, always open, and Ultra is gone ([modes §3.5](../01-gameplay/modes-and-social.md)). Unique items took the place of sets, and `tools/set_matrix` is now `tools/item_matrix`. See [power systems §5](../01-gameplay/power-systems.md).

> **Date:** 2026-12-22 · **State:** built headlessly, looked at in rendered pictures, never run in Studio · **Design docs:** [modes-and-social.md §3.2 and §3.5](../01-gameplay/modes-and-social.md), [progression-gear-pets.md §3.3 and §3.4](../01-gameplay/progression-gear-pets.md)

## What it is
What players do after and beside the story: seven raid bosses instead of three, 24 pets instead of 10, Infinite Waves that travel through the worlds from wave 61 on, and seven two-piece gear sets. Nothing here is sold or random.

## Where it lives
| File | What it does |
|---|---|
| [Data/Raids.luau](../../src/shared/Data/Raids.luau), [RaidMoves.luau](../../src/shared/Data/RaidMoves.luau) | Bosses, helpers, difficulties, what a boss carries (`set`, `pet`) |
| [Battle/RaidLooks.luau](../../src/client/Battle/RaidLooks.luau) | Which sheet a new boss borrows, and its recolour |
| [Data/Pets.luau](../../src/shared/Data/Pets.luau), [BattleSim/Pets.luau](../../src/shared/BattleSim/Pets.luau) | The pets; who a pet's act lands on |
| [tools/ui/draw_pets.py](../../tools/ui/draw_pets.py) | Draws all 24 into [UI/PetData.luau](../../src/client/UI/PetData.luau) |
| [Battle/PetText.luau](../../src/client/Battle/PetText.luau), [Pets/Ways.luau](../../src/client/Screens/Pets/Ways.luau) | What a pet does and where to get it, in words |
| [Data/WaveCrews.luau](../../src/shared/Data/WaveCrews.luau) | Line-ups and world of waves 61 and on |
| [Data/WaveTrim.luau](../../src/shared/Data/WaveTrim.luau) | Written by [tools/wave_tune.luau](../../tools/wave_tune.luau): how strong each line-up is |
| [Data/Stages.luau](../../src/shared/Data/Stages.luau) | `DEEP_MODIFIERS`, `DEEP_FIELDS`, `WAVE_PETS`, `WAVE_TITLES`, `setGear` |
| [Data/Gear.luau](../../src/shared/Data/Gear.luau) | `SETS`: names, texts, bonuses |
| [tools/item_matrix.luau](../../tools/item_matrix.luau) | How much each unique item helps |

## How to change it
- **A raid boss:** edit it in `BOSSES`, run `lune run tools/raid_check 40 raid_brrr`. Aim (four month-one players): Normal 230 to 270%, Hard 140 to 165%, Extreme 62 to 95%, Ultra about 100% for chapter nine.
- **A new boss:** add it at the end of `BOSSES`, a look in `RaidLooks`, `title_<id>` in [Cosmetics/Earned.luau](../../src/shared/Data/Cosmetics/Earned.luau), a set and a pet. The rotation is `week % #BOSSES`, so adding one reshuffles the calendar.
- **A pet:** edit it, then `lune run tools/pet_matrix 5000 10 10 <id>`; aim for +3 to +8. Art: `python tools/ui/draw_pets.py`.
- **A mob, a deep modifier or a deep battlefield changed:** `lune run tools/wave_tune` (about 5 minutes alone; `part` and `join` share the work), then `lune run tools/wave_tune check 60`. `tests/content/waves` fails with the wave's number when a line-up changed and wasn't measured; it can't notice when only numbers changed.
- **A set:** change `bonus` and `text` together, then `lune run tools/set_matrix 3000 30 <id>`. Stay below what +6% HP and ATK gives.
- **Real art for a raid boss:** remove its entry in `RaidLooks`, add the manifest to [Battle/Manifests.luau](../../src/client/Battle/Manifests.luau).

## Decisions
- **`Raids.drop` takes the day** and gives a piece of the boss's set (weapon on even UTC days). It replaces the fixed `gear` of a boss: Basalt used to give a plain DEF charm.
- **Pets come from the first Extreme win of the week, titles from the first Ultra win.** One more pet every seven weeks also helps the first one grow.
- **Duke Fairshare's cap is an amount, not a share** (`cap` × the difficulty's power): the pool grows with the party, one hit shouldn't.
- **Lady Lullaby's Harmony has HP of her own in every battle.** Only the Lady's HP counts as raid damage (`Meta/Replay`).
- **A pet's chance grows with its level**, like its amounts. `start.round` lets a pet wait; only Drum Tanuki does, because charged Ults in round 1 were worth +11.6.
- **Deep line-ups are rules, not lists**, so new mobs join by themselves. Giants of chapter 6 are cut down to 1,100 HP (level 1).
- **Deep waves have less HP and more ATK** (0.5 and 1.6 instead of 0.75 and 1.3): with the old numbers boss waves took up to 24 rounds.
- **Waves 1 to 60 are untouched.** A test holds their digest, taken from the version before.
- **Changed rule:** the test that a level 30 team can't go on forever now looks at wave 85 instead of 75, since 75 is no harder than its power says (22% at step 40, was under 10%).
- **Sets have ordinary numbers** and the bonus isn't in the power number. `equipBest` counts a set as 1.5% (`SET_WORTH`).
- **Set pieces share auction shelves** by slot and quality (`GEAR:set_WEAPON_ASTRAL`): 28 more shelves would have cost 28 more reads for "all gear". 16 shelves instead of 12. The price hint is therefore one for all sets.
- **Rejected:** SLEEP and FREEZE that always work (+14 and +11), a shop for sets, gems for deep waves.

## Touches
- **Ids that must never change:** 14 pet ids, `raid_brrr`, `raid_fairshare`, `raid_lullaby`, `raid_lullaby_echo`, `raid_boomerang`, `weapon_<set>_<quality>`, `charm_<set>_<quality>`, `title_raid_<boss>`, `title_wave_hundred`, `title_wave_two_hundred`, fields `raid_tailwind`, `wave_paint`, `wave_wind`, `wave_echo`, `wave_ceiling`, `wave_snack`.
- **Saved fields:** none new. **Flags:** `RAIDS`, `PETS` as before.
- **Battle engine:** `set` on a unit, `PetTarget` `FRONT_ALLIES`, `ENEMIES`, `FRONT_ENEMY`, `start.round` ([Types](../../src/shared/BattleSim/Types.luau), [Turn](../../src/shared/BattleSim/Turn.luau), [Effects](../../src/shared/BattleSim/Effects.luau)). [Snapshot](../../src/shared/Content/Snapshot.luau): sets, and modifiers with `crit` and `immune`. [ArenaTeam](../../src/shared/Content/ArenaTeam.luau) keeps sets for Arena defenses.
- **Small edits in shared files:** [Fighters](../../src/shared/Data/Fighters.luau) (helpers), [Auction](../../src/shared/Data/Auction.luau) and [AuctionIndex](../../src/server/Lib/AuctionIndex.luau) (shelves), [Goods](../../src/client/Screens/Auction/Goods.luau), [Tiles](../../src/client/UI/Tiles.luau) (two arrows on a set piece), [Rig](../../src/client/Screens/Battle/Rig.luau), [Arenas](../../src/client/Battle/Arenas/init.luau) and [Music](../../src/client/UI/Music.luau) (world of a deep wave), [Stages/Detail](../../src/client/Screens/Stages/Detail.luau) (a wave's rule in the top line), [tools/stage_check](../../tools/stage_check.luau) (waves to 200), [preview/Market](../../tools/ui/preview/Market.luau).
- The Pet Den now needs 16 weeks to show every pet (was 12 at most).

## Checked
- `raid_check 20`, all seven bosses, four month-one players: Normal 224 to 271%, Hard 133 to 168%, Extreme 63 to 102%; Ultra for chapter nine 83 to 114%.
- `pet_matrix` 4,000 to 6,000 battles: new pets +2.5 (Chalk Snail) to +8.7 (Sun Lion). Sun Lion and Comma Dragon are just over the aim of +8.
- `wave_tune check 60`: 79% on average, 53 to 100%, 8.3 rounds. Written again since the crews changed: 80%, 52 to 100% ([balance](./balance.md)).
- `set_matrix 3000 30`: +0.8 to +7.3, where 3% more HP and ATK is +6.5.
- `economy_sim 5 12 60 FREE`: day 30 at wave 64, 10,690 Gems (goal 10,000), day 60 at wave 248, 18,330 Gems (goal 18,100). The simulation has no raids.
- Tests: `meta/`, `server/`, `battlesim`, `content/` and the client screens pass, except Hero Stories, which another piece of work was writing at the time. New: `battlesim/sets`, `content/waves`.
- luau-lsp and selene clean on `src`; stylua clean.
- Pictures looked at, desktop and phone: raid hall, a raid battle with Harmony, Stages waves, a battle in wave 81, gear tab, gear bag, pets.

## Known problems and open questions
- **Nobody has played any of this in Studio.** Colours of the borrowed raid sheets were judged in rendered pictures only.
- **Snow Day is weak on Auto with random teams** (+0.8): few kits Mark or freeze. It is for teams built around it. Raise `bonus` if nobody wears it.
- **Boss waves on deep healing crews are long:** wave 160 takes 18 rounds, 125 takes 15. Look at `DEEP_BOSS_HP`.
- **Single deep waves still differ:** 70, 74 and 136 are won about 55% at their power, 139 100%. The win rate jumps between two strengths, so the tuner can't meet 80% there.
- **Small battle seeds roll low first.** `xorshift32` seeded with 1 to 1,000 always makes the first chance come true. Real seeds are random up to a large number; tools and tests should use `seed * 7919`, as `pet_matrix` and `set_matrix` do now.
- `arena_check`, `sim_matrix` and the Arena half of `skill_gap` still use the small seeds 1, 2, 3...; the numbers in the docs were measured that way, so change both together.
