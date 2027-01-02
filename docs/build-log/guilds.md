# Guilds

> **Built:** 2027-01-02, headlessly. Rules and numbers: [guilds.md](../01-gameplay/guilds.md).

## Where things are

| Part | File |
|---|---|
| Numbers: points, tiers, boss levels, emblems | `src/shared/Data/Guilds.luau` |
| One player's side: points, attack of the day, claims | `src/shared/Meta/Domains/Guild.luau`, `Meta/GuildPoints.luau`, `Meta/State/Guild.luau` |
| The shared record, pure | `src/server/Lib/GuildBook.luau` |
| Saving, lists, name filter, boss battle | `src/server/Services/GuildService.luau` |
| Screen and results page | `src/client/Screens/Guild/` |
| Stand-in for previews and client tests | `tools/ui/preview/Guildhall.luau` |
| Tests | `tests/meta/guild`, `tests/server/guild`, `tests/client/guild` |

## How it works

- **One DataStore record for each guild** (`Guilds`), and one for each name (`GuildNames`), so two guilds can't share a name.
- **Rows hold a player's weekly totals, never "+10".** A write keeps the higher of the old and the new, so writing twice can't count twice. The guild's total is the sum of the rows.
- **Rows of players who left stay** until the week is over, and someone who comes back goes on from theirs.
- **A server writes each guild at most once a minute** and when it closes, and reads it about every two minutes. Your own points show at once, those from other servers a little later.
- **The record decides who is a member.** The player's save follows it: accepted or removed somewhere else, it is put right when they play.
- **Lists** are MemoryStore maps: guilds with a free place, and this week's points for the top 50.
- **Damage** comes only from the server's replay, as in raids.

## How to change it

- **Points, prizes, HP:** `Data/Guilds.luau`, then the tables in the design page. Measure damage with `lune run tools/raid_check 8 guild`.
- **A new emblem:** one line in `EMBLEMS`. It uses an icon of `tools/ui/draw_menu_icons.py`.
- **Switch it off:** the flags `GUILDS` and `GUILD_BOSS`, also without a release ([checklist](../06-production-and-launch/studio-checklist.md)).

## Not checked

Real DataStores and MemoryStores, the real name filter, and two real servers writing one guild. Guilds aren't in `tools/economy_sim`.
