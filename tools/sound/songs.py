"""The game's music, written out as notes. make_music.py plays it.

A tune is bars of "note:beats" ("-" rests), four beats to a bar; a bar that
doesn't add up is an error. Chords are one per bar, or two with a "/".
"""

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
