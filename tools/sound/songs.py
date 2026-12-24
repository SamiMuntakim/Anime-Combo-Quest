"""The game's music, written out as notes. make_music.py plays it.

The style is a modern hero shooter: hard drums, a synth bass with bite, short
hooks with room between them. Hits, crits and chases must cut through, so the
tunes stay out of the way in the busiest parts. Everything is in C major or
A minor, like the sounds that carry a note.

A tune is bars of "note:beats" ("-" rests), four beats to a bar; a bar that
doesn't add up is an error. Chords are one per bar, or two with a "/".

Each part names its players. Anything a part leaves out comes from the song:
  lead     who plays the tune, as (voice, loudness) pairs
  harmony  who plays a second voice under it, from the chord
  pad      who holds the chords
  chop     (voice, pattern) for chords played in rhythm
  bass     (voice, pattern)
  arp      (voice, every so many steps)
  drums    patterns from make_music.py, played together
  fill     True ends the part with a drum fill
A song that is `soft` has small fills and no crashes.
"""

REST = " | ".join(["-:4"] * 8)

SONGS = {
    # The town: laid back, warm and clean. The longest loop, because players hear it for hours.
    "plaza": {
        "bpm": 100,
        "swing": 0.1,
        "soft": True,
        "band": {
            "lead": [("pluck", 0.9)], "harmony": None, "pad": ("pad", 0.9), "chop": None,
            "bass": ("sub", "lazy"), "arp": None, "drums": ["lounge"], "fill": False,
        },
        "parts": [
            {
                "chords": "Fmaj G Am Em Fmaj G C C",
                "tune": """-:.5 C5:.5 E5:.5 G5:1 E5:1.5 | D5:1.5 B4:.5 G4:2 | -:.5 A4:.5 C5:.5 E5:1 D5:1.5 | B4:3 -:1
                    | -:.5 C5:.5 E5:.5 G5:1 A5:1.5 | G5:1.5 D5:.5 B4:2 | C5:1.5 D5:.5 E5:2 | -:4""",
            },
            {
                "chords": "Fmaj G Am Em Fmaj G C C",
                "tune": """-:.5 C5:.5 E5:.5 G5:1 E5:1.5 | D5:1 E5:.5 D5:.5 G4:2 | -:.5 A4:.5 C5:.5 E5:1 G5:1.5 | E5:1.5 D5:.5 B4:2
                    | -:.5 C5:.5 E5:.5 G5:1 A5:1.5 | B5:1.5 G5:.5 D5:2 | E5:1.5 D5:.5 C5:2 | -:4""",
                "lead": [("pluck", 0.9), ("bell", 0.5)], "chop": ("stab", "lazy"), "drums": ["lounge", "shaker"], "fill": True,
            },
            {
                "chords": "Am Fmaj C G Am Fmaj Dm G",
                "tune": """E5:2 C5:2 | A5:2 G5:1 E5:1 | G5:3 -:1 | D5:2 B4:2
                    | E5:2 C5:2 | A5:2 C6:1 A5:1 | F5:2 A5:2 | G5:3 -:1""",
                "lead": [("bell", 0.9)], "pad": ("air", 0.9), "arp": ("arp", 2), "bass": ("sub", "long"), "drums": ["shaker", "ticks"],
            },
            {
                "chords": "Fmaj G Am Em Fmaj G C C",
                "tune": """-:.5 C5:.5 E5:.5 G5:1 E5:1.5 | D5:1 E5:.5 D5:.5 G4:2 | -:.5 A4:.5 C5:.5 E5:1 G5:1.5 | B5:1.5 G5:.5 E5:2
                    | C6:1.5 A5:.5 G5:1 E5:1 | D5:1 G5:1 B5:2 | C6:1.5 G5:.5 E5:2 | -:4""",
                "lead": [("pluck", 0.9), ("bell", 0.6)], "harmony": ("pluck", 0.35), "chop": ("stab", "lazy"), "arp": ("arp", 2),
                "drums": ["lounge", "shaker", "ticks"], "fill": True,
            },
        ],
    },
    # Any fight. A three-three-two hook over a pumping bass.
    "battle": {
        "bpm": 150,
        "band": {
            "lead": [("hard", 1.0)], "harmony": None, "pad": ("pad", 0.7), "chop": None,
            "bass": ("bass", "threes"), "arp": None, "drums": ["drive"], "fill": True,
        },
        "parts": [
            {
                "chords": "Am Am F G Am Am F E",
                "tune": """A4:.75 A4:.75 C5:.5 E5:1 -:1 | D5:.75 C5:.75 A4:.5 G4:1 -:1 | A4:.75 A4:.75 C5:.5 F5:1 -:1 | E5:.75 D5:.75 B4:.5 G4:1 -:1
                    | A4:.75 A4:.75 C5:.5 E5:1 -:1 | G5:.75 E5:.75 D5:.5 C5:1 -:1 | A4:.75 C5:.75 F5:.5 A5:1 -:1 | G#5:.75 E5:.75 B4:.5 E5:1 -:1""",
            },
            {
                "chords": "F G Am C F G Am Am",
                "tune": """A5:1.5 G5:.5 F5:1 C5:1 | D5:1.5 G5:.5 B5:2 | C6:1.5 B5:.5 A5:1 E5:1 | G5:3 -:1
                    | A5:1.5 G5:.5 F5:1 A5:1 | B5:1.5 A5:.5 G5:1 D5:1 | E5:1 G5:1 A5:2 | -:4""",
                "lead": [("lead", 0.95)], "pad": ("bright", 0.8), "bass": ("bass", "sixteens"), "drums": ["four", "drive"],
            },
            {
                "chords": "Am Am F F Dm Dm E E",
                "tune": """A4:.5 -:.5 A4:.5 -:.5 C5:.5 -:1.5 | -:4 | A4:.5 -:.5 A4:.5 -:.5 F5:.5 -:1.5 | -:4
                    | D5:.5 -:.5 D5:.5 -:.5 F5:.5 -:1.5 | -:4 | E5:.5 -:.5 G#5:.5 -:.5 B5:1 -:1 | -:4""",
                "arp": ("arp", 1), "bass": ("reese", "roll"), "drums": ["half", "ticks"],
            },
            {
                "chords": "F G Am C F G Am Am",
                "tune": """A5:1.5 G5:.5 F5:1 C5:1 | D5:1.5 G5:.5 B5:2 | C6:1.5 B5:.5 A5:1 E5:1 | G5:3 -:1
                    | A5:1.5 C6:.5 A5:1 F5:1 | B5:1.5 D6:.5 B5:1 G5:1 | C6:1 B5:1 A5:2 | -:4""",
                "lead": [("lead", 0.95), ("bell", 0.45)], "harmony": ("lead", 0.4), "pad": ("bright", 0.9), "chop": ("stab", "threes"),
                "bass": ("bass", "sixteens"), "drums": ["four", "drive"],
            },
        ],
    },
    # Bosses: half the speed, twice the weight. The flat second (Bb) keeps it wrong.
    "boss": {
        "bpm": 140,
        "band": {
            "lead": [("hard", 1.0)], "harmony": None, "pad": ("air", 0.9), "chop": None,
            "bass": ("reese", "stomp"), "arp": None, "drums": ["stomp"], "fill": True,
        },
        "parts": [
            {
                "chords": "Am Am Bb Am Am Am F E",
                "tune": """A4:.75 A4:.75 Bb4:.5 A4:1 -:1 | -:3 E5:.5 D5:.5 | Bb4:.75 Bb4:.75 D5:.5 F5:1 -:1 | E5:1 C5:1 A4:1 -:1
                    | A4:.75 A4:.75 Bb4:.5 A4:1 -:1 | -:3 E5:.5 G5:.5 | A5:.75 G5:.75 F5:.5 C5:1 -:1 | E5:1 B4:1 G#4:1 -:1""",
            },
            {
                "chords": "Am F Dm E Am F Bb E",
                "tune": """E5:3 A5:1 | C6:3 A5:1 | F5:2 A5:2 | G#5:3 -:1 | E5:3 A5:1 | C6:2 A5:1 F5:1 | D6:3 Bb5:1 | B5:3 -:1""",
                "lead": [("lead", 0.9)], "pad": ("bright", 0.8), "arp": ("arp", 2), "bass": ("reese", "roll"), "drums": ["half"],
            },
            {
                "chords": "Am Am Bb Bb Am Am E E",
                "tune": """A4:.5 -:1 A4:.5 C5:.5 -:1.5 | -:4 | Bb4:.5 -:1 Bb4:.5 D5:.5 -:1.5 | -:4
                    | A4:.5 -:1 A4:.5 E5:.5 -:1.5 | -:4 | E5:.5 -:1 E5:.5 G#5:.5 -:1.5 | B5:1 G#5:1 E5:2""",
                "chop": ("stab", "stabs"), "bass": ("reese", "stomp"), "drums": ["stomp", "build"],
            },
        ],
    },
    # Against another player: fast breaks, bright stabs, no time to think.
    "pvp": {
        "bpm": 172,
        "band": {
            "lead": [("hard", 0.95)], "harmony": None, "pad": ("pad", 0.8), "chop": None,
            "bass": ("reese", "roll"), "arp": None, "drums": ["break"], "fill": True,
        },
        "parts": [
            {
                "chords": "Am Am F F C C G G",
                "tune": """E5:1.5 E5:.5 D5:.5 E5:.5 -:1 | G5:1.5 E5:.5 D5:.5 C5:.5 -:1 | A4:1.5 C5:.5 F5:.5 C5:.5 -:1 | -:4
                    | E5:1.5 E5:.5 D5:.5 E5:.5 -:1 | G5:1.5 E5:.5 G5:.5 C6:.5 -:1 | B5:1.5 G5:.5 D5:.5 G5:.5 -:1 | -:4""",
            },
            {
                "chords": "Fmaj G Am Em Fmaj G C C",
                "tune": """A5:2 E5:2 | B5:2 D5:2 | C6:2 A5:1 E5:1 | G5:4 | A5:2 C6:2 | D6:2 B5:1 G5:1 | E6:3 D6:1 | C6:3 -:1""",
                "lead": [("lead", 0.9)], "pad": ("bright", 0.9), "arp": ("arp", 2),
            },
            {
                "chords": "Dm Dm F F Am Am E E",
                "tune": REST,
                "chop": ("stab", "threes"), "pad": ("air", 1.0), "arp": ("arp", 1), "bass": ("sub", "long"), "drums": ["build", "ticks"],
            },
            {
                "chords": "Fmaj G Am Em Fmaj G Am Am",
                "tune": """A5:2 E5:2 | B5:2 D5:2 | C6:2 A5:1 E5:1 | G5:4 | A5:2 C6:2 | D6:2 B5:1 D6:1 | E6:2 C6:1 B5:1 | A5:3 -:1""",
                "lead": [("lead", 0.9), ("bell", 0.4)], "harmony": ("lead", 0.35), "pad": ("bright", 0.9), "chop": ("stab", "stabs"),
            },
        ],
    },
    # Summoning: glass and a slow pulse, waiting for something. Nothing here competes with the reveals.
    "summon": {
        "bpm": 100,
        "soft": True,
        "band": {
            "lead": [("bell", 0.9)], "harmony": None, "pad": ("air", 1.0), "chop": None,
            "bass": ("sub", "long"), "arp": ("arp", 2), "drums": ["pulse"], "fill": False,
        },
        "parts": [
            {
                "chords": "Fmaj Fmaj G G Am Am G G",
                "tune": "C6:1.5 G5:.5 E5:2 | -:4 | D6:1.5 B5:.5 G5:2 | -:4 | E6:1.5 C6:.5 A5:2 | -:4 | D6:1 B5:1 G5:2 | -:4",
            },
            {
                "chords": "Fmaj Fmaj G G Am Am C C",
                "tune": """C6:1.5 E6:.5 G5:2 | A5:1 C6:1 E6:2 | D6:1.5 B5:.5 G5:2 | B5:1 D6:1 G5:2
                    | E6:1.5 C6:.5 A5:2 | C6:1 B5:1 A5:2 | G5:1 C6:1 E6:2 | -:4""",
                "lead": [("bell", 0.9), ("pluck", 0.35)], "pad": ("pad", 1.0), "drums": ["pulse", "ticks", "shaker"],
            },
        ],
    },
    # Played once. They end by themselves; how long they are is in SongIds.
    "victory": {
        "bpm": 132,
        "once": True,
        "band": {
            "lead": [("lead", 1.0), ("bell", 0.5)], "harmony": ("lead", 0.5), "pad": ("bright", 1.0), "chop": None,
            "bass": ("bass", "quarters"), "arp": ("arp", 1), "drums": ["fanfare"], "fill": False,
        },
        "parts": [
            {
                "chords": "Fmaj G C C",
                "tune": "A4:.75 C5:.75 E5:.5 A5:1 G5:1 | G5:.75 B5:.75 D6:.5 B5:1 D6:1 | E6:4 | -:4",
            },
        ],
    },
    "defeat": {
        "bpm": 92,
        "once": True,
        "band": {
            "lead": [("pluck", 0.9), ("bell", 0.5)], "harmony": None, "pad": ("pad", 1.0), "chop": None,
            "bass": ("sub", "long"), "arp": None, "drums": [], "fill": False,
        },
        "parts": [
            # Ends on F, not A minor: a door left open to try again.
            {"chords": "Am/G Fmaj Fmaj", "tune": "E5:1.5 C5:.5 D5:1 B4:1 | C5:4 | -:4"},
        ],
    },
}
