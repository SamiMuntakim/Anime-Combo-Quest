# Music and Sounds

> **Date:** 2026-12-22 · **State:** built headlessly, heard by nobody, nothing uploaded · **Design doc:** [ui-kit-and-audio.md §3.4](../02-visuals-and-audio/ui-kit-and-audio.md)

> **Since the merge of 2026-12-23** seven songs (`plaza`, `summon`, `battle`, `boss`, `pvp`, `victory`, `defeat`) and the 40 older sounds are the set Sami approved, made by `songs.py`, `make_music.py` and `make_sounds.py`. What this page describes made the rest and now lives in `world_songs.py`, `worlds.py`, `make_world_music.py` (17 songs) and `make_story_sounds.py` (14 sounds). Read `make_music.py`, `songs.py` and `make_sounds.py` below as those.

## What it is
All music and sounds are made by Python scripts from waves and noise; there are no samples. This work added a song for each of the ten worlds, two boss songs, songs for raids, events, the festival town and story scenes, and 13 sounds. The game picks the song from the stage id. The full table of songs is in the design doc.

## Where it lives
| File | What it does |
|---|---|
| [songs.py](../../tools/sound/songs.py) | Notes of the town, battle, boss, raid, event and scene songs. Its header explains the format |
| [worlds.py](../../tools/sound/worlds.py) | Notes of the ten world songs, and `CHAIN`, the tune they share with the Editor |
| [notes.py](../../tools/sound/notes.py) | Reads note names, chords and bars |
| [make_music.py](../../tools/sound/make_music.py) | Instruments (`VOICES`), drums (`KIT`, `DRUMS`, `FILLS`), `BASS`, the mix (`BALANCE`) and the OGG files |
| [make_sounds.py](../../tools/sound/make_sounds.py) | The 50 WAV sounds |
| [check_sounds.py](../../tools/sound/check_sounds.py) | Measures files and notes, fails on what is broken |
| [assets/sounds](../../assets/sounds), [music](../../assets/sounds/music) | 50 WAV files and 24 OGG files (12 MB) |
| [Music.luau](../../src/client/UI/Music.luau) | Which song plays where, crossfade, `duck`, `scene`, `sting` |
| [SongIds.luau](../../src/client/UI/SongIds.luau) | Asset id, volume and `standIn` of every song |
| [SoundIds.luau](../../src/client/Battle/SoundIds.luau) | Asset id, volume and Roblox stand-in of every sound |
| [ambience.spec.luau](../../tests/client/ambience.spec.luau), [arenas.spec.luau](../../tests/content/arenas.spec.luau) | Tests: choice of song; every id has a file and every played cue exists |

## How to change it
Python needs `numpy` and `soundfile`. Run everything from the repo root.

**Change a song:** edit its notes, then
```sh
python tools/sound/make_music.py harbor   # only this one; no name makes all 24, some minutes
python tools/sound/check_sounds.py
```

**Add a song**
1. Add it to `SONGS` in `songs.py`, or to `WORLDS` in `worlds.py`.
2. Make and check it as above.
3. Add a row with the same name to `SongIds.luau`: `id = 0` and a `standIn` that already has a place.
4. Say where it plays in the tables at the top of `Music.luau` (`WORLDS` and `BOSSES` are in chapter order; also `BATTLES`, `PLACES`, `SCREENS`, `SCENES`, `LAST`).
5. `lune run tests/run ambience` and `lune run tests/run arenas`.

**Change or add a sound**
1. Edit `SOUNDS` in `make_sounds.py`. Add new ones **at the end**: they share one random generator, so one put in the middle changes the noise of all after it.
2. `python tools/sound/make_sounds.py` (makes all), then `check_sounds.py`.
3. Add a row to `SoundIds.luau` with a stand-in. Stay at least 0.25 in speed away from a `finisher_*` with the same stand-in file; `lune run tests/run "finisher sound"` checks that.
4. Play it with `Kit.Sound.play("name")` in menus or `self.sfx:play("name")` in battle.

**Louder or quieter:** `volume` in `SongIds` or `SoundIds`; no new file needed. For one part of a song use `level` or `mix`.

**Upload:** follow [Upload the sounds and music](../06-production-and-launch/studio-checklist.md#upload-the-sounds-and-music). In short: listen, upload, give the experience permission, paste the id. Changed audio is a new upload with a new id.

## Decisions
- Bosses of chapters 1 to 5 have `boss`; 6 to 9 and stage 5 of chapter 10 have `boss_hard`; `s10-10` and `h10-10` have `boss_editor`. Raids used `boss` and now have `raid`. Events used `battle` and now have `event`; event bosses keep `boss`.
- A song with id 0 is played by its `standIn`, so uploading in any order never silences a place that has music. The scene songs have none: until they are uploaded, `Music.scene` makes the current song quiet.
- While a scene is on, other songs wait and `Music.sting` returns false.
- `festival` plays only while an event's stages are open, not for a whole season, which would be most of the year.
- The seven older songs keep their notes but were rendered again, because the instruments and the mix changed.
- `pvp` was kept as it is. It passed every check.
- `blank` is left out of the check for a drop at the seam: it returns to an empty page on purpose (7 dB).

## Touches
- [Shell.luau](../../src/client/App/Shell.luau) (not a music file): sets `Kit.Music.festive` from `LiveOps.event`.
- Reads stage ids (`s3-07`, `h3-07`, `arena-`, `raid-`, `event-`) and the `music` setting. No saved fields, no new flags.
- File names, `SongIds` / `SoundIds` keys and script names must stay the same word.

**Cues**, checked again on 2026-12-23.

| Cue | Where it belongs | State |
|---|---|---|
| `talk` | [Dialogue](../../src/client/UI/Dialogue/init.luau), every few letters (made with the story scenes) | wired |
| `phase`, `field`, `revive` | [Player.luau](../../src/client/Battle/Player.luau): `PHASE_STARTED`, `FIELD_TRIGGERED`, `UNIT_REVIVED` | wired |
| `shatter` | `Player.luau`: `STATUS_BROKEN` of `FREEZE` | wired |
| `freeze`, `mark`, `sleep` | `Player.luau`: `STATUS_APPLIED` of that status | wired |
| `awaken` | [AwakenTab.luau](../../src/client/Screens/Units/AwakenTab.luau) | wired |
| `levelcap` | [LevelTab.luau](../../src/client/Screens/Units/LevelTab.luau), when a unit reaches its cap | wired |
| `breakthrough` | [Bag.luau](../../src/client/Screens/Units/Bag.luau), when gear is full | wired |
| `chapter` | [ChapterDone.luau](../../src/client/Screens/Battle/ChapterDone.luau), first win of a chapter's last stage | wired |
| `scene`, `page` | `Dialogue`: a scene opens, the next line | wired |
| `Music.scene("soft" or "tense")` | `Dialogue.play` calls it and hands the end to its window's scope | wired |

## Checked
- `check_sounds.py`: nothing broken. Songs are at −15.5 to −15.8 LUFS with peaks at −1.3 dB or lower; no silent gaps; 45 to 84% of the energy between 300 Hz and 5 kHz; at most 4 dB lost on a speaker without bass; loops have 88 to 100% of strong beats on the chord; world songs last 53 to 71 s.
- `lune run tests/run ambience`: 14 of 14. The file and cue tests in `arenas` pass. Types, selene and stylua are clean for the Luau files.
- **Nobody has checked:** how any of it sounds, the crossfades in Studio, or whether Roblox accepts the uploads.

**Listening checklist, for a person.** On a phone speaker first, then on headphones.
- [ ] Every loop twice round: no click, jump or hole at the seam.
- [ ] Does any tune remind you of a song you know? Name both. The script only knows 13 old tunes.
- [ ] Can you hum each world's tune after one round? Does it fit the place?
- [ ] Instruments that sound cheap or shrill. Start with `trumpet` (`city`), `choir` (`court`), `theremin` (`academy`), `guitar` (`tournament`, `keep`).
- [ ] Is the tune too loud over the band? It measures 1 to 7 dB above it.
- [ ] `blank`: does the quiet start feel meant, or broken?
- [ ] `scene_soft` and `scene_tense` under text: do they distract?
- [ ] Hits, `chase` and `ult` during `boss_hard` and `raid`: can you still hear them?
- [ ] Ten minutes of one world: does it get on your nerves?
- [ ] `freeze` / `shatter` and `awaken` / `breakthrough` / `levelcap`: can you tell them apart? Is `talk` tiring?

## Known problems and open questions
- **No music in the game:** every song id is 0. Upload them.
- **An uploaded song is silent:** the experience has no permission for the asset, or the id is in the wrong row.
- **"not made from today's notes"** from the check: the notes changed the song's length and the OGG is old. Make it again. It can't see a change that keeps the length.
- **"begins like something in …"**: two songs share their first eight steps. Change one; only `plaza` and `festival` may match.
- The song a scene cuts off pauses and goes on from there. Whether the fade back sounds right, only ears can tell.
