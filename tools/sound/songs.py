"""The game's music, written out as notes. make_music.py plays it. The songs of
the ten worlds are in worlds.py.

A song: `bpm` (beats a minute), `count` (beats to a bar, 4), `steps` (the grid of
the drums, 16 to a bar), `held` (from how many beats a note sings, 1), `swing`
(where the second half of a beat falls, 0.5), `hall` (how much room is around
it), `shift` (halftones up, for the whole song), `once` (it ends by itself).

A part: a tune is bars of "note:beats" ("-" rests); a bar that doesn't add up is
an error. Chords are one per bar, or two with a "/".
- `lead` plays the tune, `second` adds a voice below it, `counter` is a second
  tune for `counter_voice`.
- `pad` holds the chords, `comp` hits them: (voice, pattern, loudness), where
  "x" is a hit and "-" holds it. `arp` breaks them up: a name, or (voice, every
  how many steps, order, lowest note).
- `bass` and `drums` are names of patterns in make_music.py; drums can be several.
- `fill` leads into the next part, `crash: False` starts without a cymbal,
  `level` is in dB against the rest of the song, `mix` the same for one of "tune",
  "counter", "band", "bass" and "drums" in this part, `stop` ends the band at that
  step of the last bar.
"""

from notes import again
from worlds import CHAIN, WORLDS

# Each part of a song: its chords and its tune, bar by bar. `lead` picks the
# sound of the tune, `bass`, `drums` and `arp` how the band plays under it.
SONGS = {
    # The town: bright and strolling.
    "plaza": {
        "bpm": 116,
        "parts": [
            {
                "chords": "C G Am F C Em F G",
                "tune": """E5:1 G5:.5 E5:.5 D5:1 C5:1 | D5:1 G4:.5 A4:.5 B4:1 D5:1
                    | C5:1.5 B4:.5 A4:1 E5:1 | F5:.5 E5:.5 D5:.5 C5:.5 A4:2
                    | E5:1 G5:.5 A5:.5 G5:1 E5:1 | G5:1.5 F#5:.5 E5:1 B4:1
                    | A4:.5 C5:.5 F5:1 E5:.5 D5:.5 C5:1 | D5:1.5 E5:.5 D5:1 -:1""",
                "bass": "stroll", "drums": "stroll", "arp": "off",
            },
            {
                "chords": "C G Am F C Em F/G C",
                "tune": """E5:1 G5:.5 E5:.5 D5:1 C5:1 | D5:1 G4:.5 A4:.5 B4:1 D5:1
                    | C5:1.5 B4:.5 A4:1 E5:1 | F5:.5 E5:.5 D5:.5 C5:.5 A4:2
                    | E5:1 G5:.5 A5:.5 G5:1 E5:1 | G5:1 B5:1 E5:1 G5:1
                    | A5:1 G5:.5 F5:.5 D5:1 B4:1 | C5:3 -:1""",
                "bass": "stroll", "drums": "stroll", "arp": "off", "second": True,
            },
            {
                "chords": "F G Em Am Dm G C G",
                "tune": """A5:1.5 G5:.5 F5:1 A5:1 | B5:1 G5:1 D5:2
                    | G5:1.5 F#5:.5 E5:1 G5:1 | A5:1 E5:1 C5:2
                    | F5:.5 G5:.5 A5:1 D5:1 F5:1 | G5:.5 A5:.5 B5:1 G5:2
                    | C6:1.5 B5:.5 G5:1 E5:1 | D5:2 G4:.5 A4:.5 B4:.5 D5:.5""",
                "lead": "flute", "bass": "long", "drums": "light", "arp": "up",
            },
        ],
    },
    # Any fight: quick and hopeful, in A minor.
    "battle": {
        "bpm": 152,
        "parts": [
            {
                "chords": "Am F G Em Am F G E",
                "tune": """A4:.5 C5:.5 E5:1 D5:.5 C5:.5 E5:1 | F5:1 E5:.5 C5:.5 A4:2
                    | G4:.5 B4:.5 D5:1 C5:.5 B4:.5 D5:1 | E5:1 D5:.5 B4:.5 G4:1 B4:1
                    | A4:.5 C5:.5 E5:1 A5:1 G5:.5 E5:.5 | F5:1.5 E5:.5 C5:1 F5:1
                    | G5:.5 F5:.5 D5:1 B4:.5 D5:.5 G5:1 | G#5:1.5 F5:.5 E5:2""",
                "bass": "drive", "drums": "rock", "arp": "off",
            },
            {
                "chords": "F G Am Am F G C E",
                "tune": """C6:2 A5:1 C6:1 | B5:1.5 A5:.5 G5:2 | A5:1 E5:1 C5:1 E5:1 | A5:3 G5:.5 A5:.5
                    | C6:1.5 B5:.5 A5:1 F5:1 | G5:1 B5:1 D6:1 B5:1 | C6:1 G5:1 E5:1 G5:1 | B5:1 G#5:1 E5:2""",
                "bass": "drive", "drums": "rock", "arp": "up", "second": True,
            },
            {
                "chords": "Am Am F G Am Am Dm E",
                "tune": """A4:.75 A4:.75 C5:.5 D5:.75 C5:.75 A4:.5 | E5:.75 D5:.75 C5:.5 A4:2
                    | F4:.75 A4:.75 C5:.5 F5:.75 E5:.75 C5:.5 | D5:1 B4:1 G4:2
                    | A4:.75 A4:.75 C5:.5 D5:.75 C5:.75 A4:.5 | E5:.75 G5:.75 E5:.5 A5:2
                    | F5:.75 E5:.75 D5:.5 A5:1 F5:1 | E5:.5 F5:.5 G#5:.5 B5:.5 E5:2""",
                "bass": "stab", "drums": "break", "arp": "off", "second": True,
            },
        ],
    },
    # Bosses and raids: heavier and faster, in D minor with a dark Eb.
    "boss": {
        "bpm": 168,
        "parts": [
            {
                "chords": "Dm Eb Dm Eb Dm F Gm A",
                "tune": """D4:.5 D4:.5 D5:.5 D4:.5 C5:.5 D4:.5 A4:1 | Eb4:.5 Eb4:.5 Bb4:.5 Eb4:.5 G4:.5 Eb4:.5 Bb4:1
                    | D4:.5 D4:.5 D5:.5 D4:.5 C5:.5 D4:.5 A4:1 | Eb5:.5 D5:.5 Bb4:.5 G4:.5 Eb4:2
                    | D5:.5 E5:.5 F5:.5 G5:.5 A5:2 | C6:1 A5:1 F5:2
                    | Bb5:.5 A5:.5 G5:.5 F5:.5 D5:1 G5:1 | E5:1 C#5:1 A4:2""",
                "bass": "gallop", "drums": "heavy", "arp": "off", "second": True,
            },
            {
                "chords": "Dm Dm Bb A Dm Dm Eb A",
                "tune": """D5:1.5 A4:.5 D5:.5 E5:.5 F5:1 | E5:.5 F5:.5 D5:1 A4:2
                    | Bb4:.5 D5:.5 F5:1 E5:.5 D5:.5 Bb4:1 | C#5:1.5 E5:.5 A4:2
                    | D5:1.5 A4:.5 D5:.5 F5:.5 A5:1 | G5:.5 F5:.5 E5:.5 D5:.5 F5:2
                    | Eb5:1 G5:1 Bb5:1 G5:1 | A5:1 E5:.5 C#5:.5 A4:2""",
                "bass": "gallop", "drums": "heavy", "arp": "off",
            },
            {
                "chords": "Gm Bb C Dm Gm Bb A A",
                "tune": """Bb5:2 A5:1 G5:1 | F5:1.5 D5:.5 Bb4:2 | E5:1 G5:1 C6:1 G5:1 | A5:3 F5:1
                    | Bb5:1.5 A5:.5 G5:1 D5:1 | D6:2 Bb5:1 F5:1 | C#6:1 A5:1 E5:1 A5:1
                    | A5:.5 G5:.5 E5:.5 C#5:.5 A4:1 C#5:1""",
                "bass": "drive", "drums": "heavy", "arp": "up", "second": True,
            },
        ],
    },
    # The Arena: proud, in E minor.
    "pvp": {
        "bpm": 138,
        "parts": [
            {
                "chords": "Em C D Em Em C D B",
                "tune": """E5:1 B4:.5 E5:.5 F#5:.5 G5:.5 F#5:.5 E5:.5 | G5:1.5 E5:.5 C5:1 E5:1
                    | F#5:1 D5:.5 F#5:.5 A5:1 F#5:1 | G5:.5 F#5:.5 E5:1 B4:2
                    | E5:1 B4:.5 E5:.5 F#5:.5 G5:.5 F#5:.5 E5:.5 | C6:1.5 B5:.5 G5:1 E5:1
                    | A5:1 F#5:1 D5:.5 E5:.5 F#5:1 | D#5:1.5 F#5:.5 B5:2""",
                "bass": "drive", "drums": "march", "arp": "off",
            },
            {
                "chords": "C D G Em Am C B B",
                "tune": """G5:2 E5:1 G5:1 | A5:2 F#5:1 A5:1 | B5:1.5 A5:.5 G5:1 D5:1 | E5:1 G5:1 B5:2
                    | C6:1 B5:.5 A5:.5 E5:1 A5:1 | G5:1.5 F#5:.5 E5:1 C5:1
                    | F#5:1 B4:1 D#5:1 F#5:1 | B5:2 A5:.5 F#5:.5 D#5:1""",
                "bass": "drive", "drums": "rock", "arp": "up", "second": True,
            },
            {
                "chords": "Em Em C D Em G Am B",
                "tune": """E4:.75 G4:.75 B4:.5 E5:1 D5:1 | B4:.75 D5:.75 B4:.5 G4:2
                    | C5:.75 E5:.75 G5:.5 E5:2 | D5:.75 F#5:.75 A5:.5 F#5:2
                    | E5:.5 G5:.5 B5:1 G5:.5 B5:.5 E6:1 | D6:1.5 B5:.5 G5:2
                    | C6:.5 B5:.5 A5:.5 G5:.5 A5:1 C6:1 | B5:1 A5:.5 F#5:.5 D#5:1 F#5:1""",
                "bass": "stab", "drums": "march", "arp": "off", "second": True,
            },
        ],
    },
    # Summoning: slow bells over a shimmer.
    "summon": {
        "bpm": 88,
        "parts": [
            {
                "chords": "Fmaj G Em Am Fmaj G C C",
                "tune": """A5:3 G5:1 | B5:2 D5:2 | G5:3 E5:1 | C5:4
                    | A5:2 C6:2 | B5:1.5 A5:.5 G5:2 | E5:4 | -:2 G5:1 C6:1""",
                "lead": "bell", "bass": "long", "drums": "none", "arp": "shimmer",
            },
            {
                "chords": "Dm Em Fmaj G Ab Bb C G",
                "tune": """D6:2 C6:1 A5:1 | B5:3 G5:1 | A5:2 F5:1 A5:1 | G5:4
                    | C6:2 Ab5:1 Eb5:1 | D6:2 Bb5:1 F5:1 | E6:4 | D6:2 G5:2""",
                "lead": "bell", "bass": "long", "drums": "pulse", "arp": "shimmer", "second": True,
            },
        ],
    },
    # Played once. They end by themselves.
    "victory": {
        "bpm": 132,
        "once": True,
        "parts": [
            {
                "chords": "C F/G C C",
                "tune": """G4:.5 C5:.5 E5:.5 G5:1 E5:.5 G5:1 | A5:.75 F5:.75 A5:.5 B5:.75 G5:.75 B5:.5
                    | C6:4 | -:4""",
                "bass": "hits", "drums": "fanfare", "arp": "off", "second": True,
            },
        ],
    },
    "defeat": {
        "bpm": 92,
        "once": True,
        "parts": [
            {
                "chords": "F/E Am Am",
                "tune": "E5:1 D5:.5 C5:.5 B4:1.5 G#4:.5 | A4:4 | -:4",
                "lead": "flute", "bass": "long", "drums": "none", "arp": "off", "second": True,
            },
        ],
    },
}

# The town with lanterns up: the same tune a step higher, with festival drums.
STROLL = SONGS["plaza"]["parts"][2]
FEAST = again(SONGS["plaza"]["parts"][1], lead="whistle", drums="feast", pad="strings", comp=("koto", "..x...x...x...x."))
SONGS["festival"] = {
    "bpm": 124, "shift": 2, "hall": 0.14,
    "parts": [
        again(FEAST, second=False),
        {
            "chords": "Am Em F C Dm Am F G",
            "tune": """E5:.5 A5:.5 C6:1 A5:1 E5:1 | G5:.5 B4:.5 E5:1 G5:2 | A5:.5 C6:.5 A5:1 F5:1 C5:1 | E5:1.5 D5:.5 C5:2
                | D5:.5 F5:.5 A5:1 F5:1 D5:1 | C5:.5 E5:.5 A5:1 E5:2 | F5:.5 G5:.5 A5:1 C6:1 A5:1 | B5:1 G5:1 D5:1 G5:1""",
            "lead": "koto", "second": True, "bass": "stroll", "drums": "feast", "arp": "off", "comp": ("marimba", "x..x..x.x..x..x."),
            "fill": "toms",
        },
        again(FEAST, drums="feast tamb"),
        again(STROLL, lead="fiddle", second=True, drums="feast", arp=("marimba", 1, "updown", 72), fill="toms"),
    ],
}

# Event battles: a street party with a brass band on a cart. E major.
PARTY = {
    "chords": "E A B E C#m A F#m B",
    "tune": """B4:.5 E5:.5 G#5:.5 E5:.5 B5:1 G#5:1 | A5:.5 C#6:.5 A5:1 E5:1 C#5:1 | D#5:.5 F#5:.5 B5:1 F#5:.5 D#5:.5 F#5:1
        | G#5:1.5 F#5:.5 E5:2 | E5:.5 G#5:.5 C#6:1.5 B5:.5 G#5:1 | A5:1 E5:.5 A5:.5 C#6:2
        | A5:.5 G#5:.5 F#5:1 A5:1 C#6:1 | B5:1.5 A5:.5 F#5:1 D#5:1""",
    "lead": "marimba", "bass": "stroll", "drums": "stroll clap", "pad": None, "comp": ("brass", "..x...x...x...x.", 0.6),
}
SONGS["event"] = {
    "bpm": 144, "swing": 0.56, "hall": 0.12,
    "parts": [
        PARTY,
        {
            "chords": "A B G#m C#m A B E B",
            "tune": """C#6:1.5 B5:.5 A5:1 E5:1 | B5:1 D#6:1 F#5:2 | D#6:1 B5:1 G#5:1 B5:1 | C#6:3 G#5:1
                | A5:.5 B5:.5 C#6:1 E6:1 C#6:1 | D#6:1.5 C#6:.5 B5:2 | G#5:1 B5:1 E6:1.5 D#6:.5 | B5:1 F#5:1 D#5:.5 F#5:.5 A5:1""",
            "lead": "whistle", "second": True, "bass": "drive", "drums": "stroll", "pad": "strings",
            "arp": ("marimba", 1, "updown", 72), "fill": "snare",
        },
        again(PARTY, lead="trumpet", second=True, drums="stroll clap tamb", comp=("marimba", "x..x..x.x..x..x.")),
        {
            "chords": "E D A E E D B B",
            "tune": """E5:.5 -:.25 E5:.25 G#5:.5 B5:.5 G#5:1 E5:1 | F#5:.5 -:.25 F#5:.25 A5:.5 D6:.5 A5:1 F#5:1
                | C#6:.75 A5:.75 E5:.5 A5:1 C#5:1 | B4:.5 E5:.5 G#5:1 B5:2
                | G#5:.5 -:.25 G#5:.25 B5:.5 E6:.5 B5:1 G#5:1 | A5:.5 -:.25 A5:.25 D6:.5 F#6:.5 D6:1 A5:1
                | D#6:1 B5:.5 F#5:.5 D#5:1 F#5:1 | B5:.5 A5:.5 F#5:.5 D#5:.5 B4:2""",
            "lead": "trumpet", "second": True, "bass": "stab", "drums": "feast clap", "pad": None,
            "comp": ("brass", "x..x............", 0.6), "fill": "toms",
        },
    ],
}

# Raids: something huge, and a crowd that fights it together. B flat minor.
SIEGE = {
    "chords": "Bbm Bbm Gb Ab Bbm Db Ebm F",
    "tune": """Bb4:1 F5:1 Db5:.5 Eb5:.5 F5:1 | Bb5:1.5 Ab5:.5 F5:2 | Bb4:1 Gb5:1 Db5:.5 Eb5:.5 Gb5:1 | C6:1.5 Bb5:.5 Ab5:2
        | Db6:1 Bb5:1 F5:.5 Gb5:.5 Bb5:1 | Ab5:1.5 F5:.5 Db5:2 | Eb5:.5 Gb5:.5 Bb5:1 Eb6:1 Bb5:1 | A5:1.5 Bb5:.5 C6:2""",
    "lead": "horn", "second": True, "bass": "gallop", "drums": "war rock", "pad": "choir",
    "comp": ("staccato", "x.xxx.x.x.xxx.x."),
}
TOGETHER = {
    "chords": "Gb Ab Bbm Db Gb Ab F F",
    "tune": """Db6:3 Bb5:1 | C6:1 Eb6:1 Ab5:2 | Bb5:1 Db6:1 F6:1.5 Eb6:.5 | Db6:2 Ab5:2
        | Gb5:1 Bb5:1 Db6:1 Gb5:1 | Eb6:1.5 Db6:.5 C6:1 Ab5:1 | C6:2 A5:1 F5:1 | F5:.5 A5:.5 C6:1 Eb6:1 C6:1""",
    "counter": "Bb4:4 | C5:2 Ab4:2 | F5:4 | F5:2 Db5:2 | Bb4:2 Db5:2 | C5:4 | A4:4 | A4:2 C5:2",
    "counter_voice": "horn",
    "lead": "strings", "second": True, "bass": "drive", "drums": "war rock", "pad": "choir", "arp": ("pluck", 1, "updown", 72),
    "fill": "toms",
}
SONGS["raid"] = {
    "bpm": 150, "hall": 0.22,
    "parts": [
        SIEGE,
        TOGETHER,
        {
            # Stamp and shout.
            "chords": "Bbm Ebm Bbm F Bbm Ebm Cdim F",
            "tune": """F5:.5 F5:.5 -:.5 Db5:.5 Bb4:1 Db5:1 | Gb5:.5 Gb5:.5 -:.5 Eb5:.5 Bb4:1 Eb5:1
                | Bb5:.5 Bb5:.5 -:.5 F5:.5 Db5:1 F5:1 | C5:1 F5:1 A5:2
                | F5:.5 F5:.5 -:.5 Bb5:.5 Db6:1 Bb5:1 | Gb5:.5 Gb5:.5 -:.5 Bb5:.5 Eb6:1 Bb5:1
                | Gb5:1 C6:1 Eb6:1 C6:1 | A5:1 C6:1 F5:1 A5:1""",
            "lead": "choir", "second": True, "bass": "stab", "drums": "war clap", "pad": None,
            "comp": ("guitar", "x.x...x.x-------"), "fill": "toms",
        },
        again(SIEGE, lead="trumpet", drums="war heavy", comp=("guitar", "x.xxx.x.x.xxx.x."), fill="snare"),
        again(TOGETHER, drums="war sprint", comp=("guitar", "x-------x-------", 0.7)),
    ],
}

# Bosses of chapters 6 to 9 and the last mid-boss: faster than "boss", in B minor, with a C that bites.
WRATH = {
    "chords": "Bm Bm G F# Bm D Em F#",
    "tune": """B4:.5 B4:.25 B4:.25 D5:.5 F#5:.5 B5:1 F#5:1 | B5:.5 A5:.5 F#5:.5 E5:.5 D5:1 F#5:1
        | G5:.5 G5:.25 G5:.25 F#5:.5 D5:.5 B4:1 D5:1 | C#5:1 A#4:1 F#5:2
        | D5:.5 D5:.25 D5:.25 F#5:.5 B5:.5 D6:1 B5:1 | A5:1 F#5:.5 A5:.5 D6:2
        | G5:.5 B5:.5 E6:1.5 D6:.5 B5:1 | C#6:1.5 A#5:.5 F#5:2""",
    "lead": "saw", "bass": "gallop", "drums": "heavy", "pad": None, "comp": ("guitar", "x.xxx.xxx.xxx.xx"),
}
FURY = {
    "chords": "G A Bm Bm Em C F# F#",
    "tune": """D6:2 B5:1 G5:1 | C#6:1.5 B5:.5 A5:1 E5:1 | D6:1 B5:1 F#5:2 | D5:.5 E5:.5 F#5:1 B5:2
        | E6:2 B5:1 G5:1 | G5:1 C6:1 E6:1.5 D6:.5 | C#6:3 A#5:1 | F#5:.5 G5:.5 A#5:.5 C#6:.5 C#6:1 A#5:1""",
    "lead": "trumpet", "second": True, "bass": "drive", "drums": "storm", "pad": "choir", "arp": ("staccato", 1, "updown", 60),
    "comp": ("guitar", "x-------x-------", 0.7), "fill": "toms",
}
SONGS["boss_hard"] = {
    "bpm": 176, "hall": 0.16,
    "parts": [
        WRATH,
        again(WRATH, second=True, drums="storm", pad="choir", fill="snare"),
        FURY,
        {
            "chords": "Bm C Bm C Em F# G F#",
            "tune": """B4:.75 D5:.75 F#5:.5 B5:.75 F#5:.75 D5:.5 | C5:.75 E5:.75 G5:.5 C6:.75 G5:.75 E5:.5
                | D5:.75 F#5:.75 B5:.5 D6:.75 B5:.75 F#5:.5 | E6:1 C6:1 G5:2
                | E5:.75 G5:.75 B5:.5 E6:.75 B5:.75 G5:.5 | F#5:.75 A#5:.75 C#6:.5 A#5:1 F#5:1
                | G5:.5 B5:.5 D6:1 B5:1 G5:1 | F#5:.5 C#6:.5 A#5:.5 C#6:.5 F#5:2""",
            "lead": "strings", "second": True, "bass": "three", "drums": "three", "pad": "organ",
            "comp": ("guitar", "x--x--x-x--x--x-"), "fill": "snare",
        },
        again(FURY, lead="saw", drums="storm war", counter="""
            B4:4 | C#5:2 E5:2 | F#5:4 | B4:2 D5:2 | G5:4 | E5:2 C5:2 | A#4:4 | C#5:4""", counter_voice="horn"),
    ],
}

# The Editor: tidy and ticking, then all of it at once. D minor; the Chain in the
# dark, and in the last part the page's own tune, as it was before the cutting.
VERDICT = {
    "chords": "Dm Am Gm Dm Bb C A A",
    "tune": """A4:1 D5:1 F5:1.5 E5:.5 | A5:1.5 E5:.5 C5:2 | Bb4:1 D5:1 G5:1.5 F5:.5 | A5:2 F5:1 D5:1
        | D5:1 F5:1 Bb5:1.5 A5:.5 | C6:2 G5:1 E5:1 | C#6:1.5 B5:.5 A5:2 | E5:1 A5:1 G5:1 E5:1""",
    "lead": "horn", "second": True, "bass": "drive", "drums": "war rock", "pad": "choir", "arp": ("staccato", 1, "updown", 60),
}
SONGS["boss_editor"] = {
    "bpm": 148, "hall": 0.24,
    "parts": [
        {
            "chords": "Dm A Dm Gm Dm Bb Edim A",
            "tune": """D5:.5 F5:.5 A5:.5 F5:.5 D5:.5 F5:.5 A5:1 | C#5:.5 E5:.5 A5:.5 E5:.5 C#5:.5 E5:.5 G5:1
                | F5:.5 A5:.5 D6:.5 A5:.5 F5:1 D5:1 | G5:1 Bb5:.5 A5:.5 G5:1 D5:1
                | A5:.5 F5:.5 D5:.5 F5:.5 A5:.5 D6:.5 F6:1 | D6:1 Bb5:.5 F5:.5 D5:1 F5:1
                | E5:.5 G5:.5 Bb5:.5 G5:.5 E5:1 Bb5:1 | A5:1 C#5:.5 E5:.5 A4:2""",
            "lead": "harpsichord", "bass": "tiptoe", "bass_voice": "pizz", "drums": "ticking pulse", "pad": "soft", "level": -2.5,
            "comp": ("pizz", "....x.......x..."),
        },
        VERDICT,
        {
            # Scissors.
            "chords": "Dm Ab Dm Ab Gm Eb A A",
            "tune": """D5:.5 -:.5 F5:.5 D5:.5 A5:.5 -:.5 F5:1 | C5:.5 -:.5 Eb5:.5 C5:.5 Ab5:.5 -:.5 Eb5:1
                | A5:.5 -:.5 F5:.5 A5:.5 D6:.5 -:.5 A5:1 | C6:1 Ab5:1 Eb5:2
                | Bb5:.5 A5:.5 G5:1 D6:1 Bb5:1 | G5:.5 F5:.5 Eb5:1 Bb5:1 G5:1
                | E5:.5 A5:.5 C#6:1 E6:1.5 D6:.5 | C#6:1 A5:1 E5:1 C#5:1""",
            "lead": "strings", "second": True, "bass": "stab", "drums": "break snip", "pad": "organ",
            "comp": ("guitar", "x...x.x...x.x..."), "fill": "snare",
        },
        again(VERDICT, lead="trumpet", drums="war storm", comp=("guitar", "x-------x-------", 0.7), fill="toms", counter="""
            F5:4 | E5:2 C5:2 | D5:4 | F5:2 A5:2 | F5:4 | E5:4 | E5:2 C#5:2 | A4:4""", counter_voice="strings"),
        {
            "chords": "D A G D Bm F#m G A",
            "tune": CHAIN,
            "lead": "strings", "second": True, "bass": "drive", "drums": "war rock", "pad": "choir",
            "arp": ("harp", 1, "updown", 72), "fill": "snare",
        },
    ],
}

# Story scenes. Quiet, slow, little between 300 and 3000 Hz that would fight the words.
SONGS["scene_soft"] = {
    "bpm": 76, "hall": 0.34,
    "parts": [
        {
            "chords": "F C Dm Bb F Am Bb C",
            "tune": """C5:1 F5:1 A5:1.5 G5:.5 | C6:2 G5:1 E5:1 | F5:1.5 E5:.5 D5:1 A4:1 | D5:1 F5:1 D5:2
                | C5:1 F5:1 A5:1.5 Bb5:.5 | C6:1.5 Bb5:.5 A5:1 E5:1 | D5:1 F5:1 Bb5:1.5 A5:.5 | G5:3 E5:1""",
            "lead": "piano", "bass": "long", "drums": "none", "pad": "strings", "arp": ("harp", 2, "updown", 60),
        },
        {
            "chords": "Bb C Am Dm Bb F Gm C",
            "tune": """D6:2 Bb5:1 F5:1 | E5:1 G5:1 C6:2 | C6:1.5 A5:.5 E5:2 | F5:1 A5:1 D5:2
                | F5:1 Bb5:1 D6:1.5 C6:.5 | A5:2 C5:1 F5:1 | G5:1.5 A5:.5 Bb5:1 G5:1 | E5:2 G5:1 E5:1""",
            "lead": "musicbox", "second": True, "bass": "long", "drums": "none", "pad": "strings", "arp": ("harp", 2, "updown", 60),
        },
    ],
}
SONGS["scene_tense"] = {
    "bpm": 72, "hall": 0.36,
    "parts": [
        {
            "chords": "Cm Ab Fm G Cm Eb Fm G",
            "tune": """G5:2 Eb5:1 D5:1 | C5:3 Eb5:1 | Ab5:2 F5:1 C5:1 | B4:3 D5:1
                | G5:2 C6:1 G5:1 | Bb5:2 G5:1 Eb5:1 | F5:1.5 G5:.5 Ab5:1 F5:1 | D5:2 B4:2""",
            "lead": "piano", "bass": "long", "drums": "beat", "pad": "strings",
        },
        {
            "chords": "Ab Bb Gm Cm Fm Ddim G G",
            "tune": """C6:2 Ab5:2 | Bb5:1 D5:1 F5:2 | D6:2 Bb5:1 G5:1 | C6:1 G5:1 Eb5:2
                | Ab5:1 C6:1 F5:2 | F5:1 Ab5:1 D5:2 | G5:1.5 Ab5:.5 B5:1 D5:1 | D5:3 -:1""",
            "lead": "strings", "second": True, "bass": "heart", "drums": "beat", "pad": "choir",
            "arp": ("piano", 2, "updown", 60),
        },
    ],
}

SONGS.update(WORLDS)
