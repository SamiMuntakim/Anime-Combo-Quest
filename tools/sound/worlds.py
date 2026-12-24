"""One battle song for each world of the story, in chapter order. world_songs.py says
how to read them.

A little tune of five notes, up to the third and the fifth (sol do mi re sol),
is the Chain that ties the worlds together. It is whole in "blank", in the quiet
scenes and, gone dark, in the Editor's song.
"""

from notes import again

# 1. A pirate harbor: a shanty in 6/8, counted in eighths. G major with an F in it.
HARBOR = {
    "chords": "G G F C G Em D G",
    "tune": """D5:2 B4:1 G4:2 A4:1 | B4:2 D5:1 G5:3 | F5:2 E5:1 C5:2 A4:1 | G4:2 C5:1 E5:3
        | D5:2 B4:1 G4:2 A4:1 | B4:1 C5:1 D5:1 E5:2 G5:1 | A5:2 F#5:1 D5:2 E5:1 | G5:5 -:1""",
    "lead": "accordion", "bass": "oompah", "drums": "jig", "comp": ("accordion", "..x..x"), "pad": None,
}
harbor = {
    "bpm": 324, "count": 6, "steps": 6, "held": 3, "hall": 0.12,
    "parts": [
        HARBOR,
        again(HARBOR, lead="fiddle", second=True, drums="jig stomp", chords="G G F C G Em C/D G", tune="""
            D5:2 B4:1 G4:2 A4:1 | B4:2 D5:1 G5:3 | F5:2 E5:1 C5:2 A4:1 | G4:2 C5:1 E5:3
            | D5:2 B4:1 G4:2 A4:1 | B4:1 C5:1 D5:1 E5:2 G5:1 | E5:1 G5:1 C6:1 A5:2 F#5:1 | G5:4 -:2"""),
        {
            "chords": "Em C G D Em C D D",
            "tune": """B5:3 G5:2 E5:1 | G5:2 E5:1 C5:3 | D5:1 G5:1 A5:1 B5:2 G5:1 | A5:4 F#5:1 A5:1
                | B5:2 C6:1 B5:2 G5:1 | E5:2 G5:1 C6:3 | A5:1 B5:1 A5:1 F#5:2 D5:1 | D5:1 E5:1 F#5:1 A5:3""",
            "lead": "whistle", "second": True, "bass": "oompah", "drums": "jig", "comp": ("accordion", "x.xx.x"),
            "pad": "strings", "fill": "jig",
        },
        {
            # The crew stamps; the fiddle answers low.
            "chords": "G F C G G F C D",
            "tune": """G4:1 G4:1 A4:1 B4:2 D5:1 | C5:2 A4:1 F4:3 | E4:1 G4:1 C5:1 E5:2 D5:1 | B4:2 G4:1 D5:3
                | G5:1 F5:1 D5:1 B4:2 D5:1 | C5:1 D5:1 F5:1 A5:3 | G5:2 E5:1 C5:2 E5:1 | D5:1 E5:1 F#5:1 A5:2 F#5:1""",
            "counter": """-:6 | -:3 A5:1 C6:1 A5:1 | -:6 | -:3 B5:1 A5:1 G5:1
                | -:6 | -:3 C6:1 A5:1 F5:1 | -:6 | -:6""",
            "counter_voice": "whistle",
            "lead": "fiddle", "bass": "oompah", "drums": "stomp", "comp": ("accordion", "x..x.."), "pad": None, "fill": "jig",
        },
        again(HARBOR, lead="accordion", second=True, drums="jig stomp", pad="strings"),
        {
            "chords": "Em C G D C G C/D G",
            "tune": """B5:3 G5:2 E5:1 | G5:2 E5:1 C5:3 | D5:1 G5:1 A5:1 B5:2 G5:1 | A5:4 F#5:1 A5:1
                | G5:1 E5:1 G5:1 C6:3 | B5:2 A5:1 G5:2 D5:1 | E5:1 G5:1 C6:1 A5:2 F#5:1 | G5:4 -:2""",
            "lead": "fiddle", "second": True, "bass": "oompah", "drums": "jig stomp", "comp": ("accordion", "x.xx.x"),
            "pad": "strings", "fill": "jig",
        },
    ],
}

# 2. A ninja village: plucks on tiptoe, a bamboo flute, a dash over the roofs. B minor, swung.
VILLAGE = {
    "chords": "Bm Bm G F#m Bm Bm G F#",
    "tune": """B4:.5 -:.5 F#5:.5 G5:.5 F#5:1 D5:1 | D5:.5 C#5:.5 B4:1 -:2
        | D5:.5 -:.5 G5:.5 F#5:.5 D5:1 B4:1 | C#5:1.5 B4:.5 F#4:1 -:1
        | B4:.5 -:.5 F#5:.5 G5:.5 F#5:1 D5:1 | B5:.5 F#5:.5 G5:.5 F#5:.5 D5:1 -:1
        | B5:.5 -:.5 G5:.5 F#5:.5 D5:.5 C#5:.5 B4:1 | C#5:1 F#5:.5 G5:.5 F#5:2""",
    "lead": "koto", "bass": "tiptoe", "bass_voice": "pizz", "drums": "sneak", "pad": None,
    "comp": ("pizz", "....x.......x..."),
}
village = {
    "bpm": 108, "swing": 0.6, "hall": 0.2,
    "parts": [
        VILLAGE,
        {
            "chords": "Em F#m G A Em F#m Bm F#",
            "tune": """G5:2 E5:1 B4:1 | A5:1.5 F#5:.5 C#5:2 | B5:2 A5:.5 G5:.5 D5:1 | E5:1.5 F#5:.5 A5:2
                | B5:1.5 A5:.5 G5:1 E5:1 | F#5:1 A5:1 C#6:2 | D6:1 C#6:.5 B5:.5 F#5:2 | F#5:1 E5:.5 C#5:.5 A#4:2""",
            "lead": "bamboo", "bass": "tiptoe", "bass_voice": "pizz", "drums": "sneak", "pad": "soft",
            "arp": ("koto", 2, "roll", 60),
        },
        again(VILLAGE, drums="sneak creep", pad="strings", arp=("pizz", 2, "up", 60), counter="""
            -:4 | -:2 F#5:1 D5:1 | -:4 | -:2 A4:.5 B4:.5 C#5:1 | -:4 | -:3 F#5:.5 A5:.5 | -:4 | -:2 C#6:1 A#5:1""",
            counter_voice="bamboo"),
        {
            "chords": "Bm A G F# Bm A G F#",
            "tune": """B4:.25 C#5:.25 D5:.5 B4:.5 F#5:.5 D5:.5 F#5:.5 B5:1 | A4:.25 B4:.25 C#5:.5 A4:.5 E5:.5 C#5:.5 E5:.5 A5:1
                | B5:.5 G5:.5 D5:1 G5:.5 F#5:.5 D5:1 | C#5:.5 F#5:.5 A#5:1 F#5:2
                | B4:.25 C#5:.25 D5:.5 B4:.5 F#5:.5 D5:.5 F#5:.5 B5:1 | A4:.25 B4:.25 C#5:.5 E5:.5 A5:.5 C#6:1 A5:1
                | B5:.75 A5:.75 G5:.5 D5:1 G5:1 | F#5:.5 -:.5 F#5:.5 -:.5 A#4:.5 C#5:.5 F#5:1""",
            "lead": "koto", "second": True, "bass": "drive", "drums": "dash", "pad": "strings",
            "comp": ("pizz", "..x...x...x...x."), "fill": "toms",
        },
    ],
}

# 3. A court for spirits: tolling bells, a choir, then swords. F minor, slow and heavy.
COURT = {
    "chords": "Fm Db Ab Eb Fm Db Bbm C",
    "tune": """F5:1.5 G5:.5 Ab5:1 C5:1 | F5:3 Db5:1 | Eb5:1.5 F5:.5 C5:1 Ab4:1 | Bb4:3 G4:1
        | F5:1.5 G5:.5 Ab5:1 C6:1 | Ab5:1.5 F5:.5 Db5:2 | F5:1 Db5:1 Bb4:1 Db5:1 | C5:1 E5:1 G5:2""",
    "lead": "tubular", "bass": "long", "drums": "toll", "pad": "choir", "arp": ("staccato", 2, "roll", 60),
}
court = {
    "bpm": 92, "hall": 0.34,
    "parts": [
        COURT,
        {
            "chords": "Db Eb Fm Fm Bbm Eb Ab C",
            "tune": """Ab5:2 F5:1 Ab5:1 | Bb5:1.5 Ab5:.5 G5:2 | C6:1.5 Bb5:.5 Ab5:1 F5:1 | Ab5:.5 G5:.5 F5:1 C5:2
                | Db6:2 Bb5:1 F5:1 | G5:1 Bb5:1 Eb6:1.5 Db6:.5 | C6:2 Ab5:1 Eb5:1 | E5:1.5 F5:.5 G5:2""",
            "lead": "strings", "second": True, "bass": "heart", "drums": "toll slow", "pad": "choir",
            "arp": ("staccato", 1, "roll", 60),
        },
        {
            # The duel: the organ leads, the bells answer.
            "chords": "Fm Fm Ab Bbm Fm Db Bbm C",
            "tune": """F4:.75 Ab4:.75 C5:.5 F5:1 C5:1 | Ab4:.75 C5:.75 F5:.5 Ab5:1 F5:1
                | Eb5:1 C5:.5 Eb5:.5 Ab5:2 | Db5:.75 F5:.75 Ab5:.5 Bb5:2 | C6:1 Ab5:.5 F5:.5 C5:1 F5:1
                | Ab5:.75 F5:.75 Db5:.5 F5:2 | Db5:.5 F5:.5 Bb5:1 Db6:1 Bb5:1 | C6:1 G5:1 E5:1 C5:1""",
            "counter": "-:4 | -:3 C6:1 | -:4 | -:2 F5:1 Db5:1 | -:4 | -:2 Ab5:1 F5:1 | -:4 | G5:2 C6:2",
            "counter_voice": "tubular",
            "lead": "organ", "second": True, "bass": "drive", "drums": "duel", "pad": "choir",
            "comp": ("staccato", "x.xxx.x.x.xxx.x."), "fill": "toms",
        },
    ],
}

# 4. A night train: the wheels never stop, and a whistle calls in the dark. C minor.
RAILWAY = {
    "chords": "Cm Cm Fm Cm Ab Fm G7 G",
    "tune": """G4:.5 C5:.5 D5:.5 Eb5:1.5 C5:1 | G5:1 Gb5:.5 F5:.5 Eb5:1 C5:1
        | Ab4:.5 C5:.5 Eb5:.5 F5:1.5 C5:1 | Eb5:1.5 D5:.5 C5:2
        | C5:.5 Eb5:.5 G5:.5 Ab5:1.5 Eb5:1 | F5:1 Ab5:.5 G5:.5 F5:1 C5:1
        | D5:.5 F5:.5 G5:1 B4:.5 D5:.5 F5:1 | D5:1.5 C5:.5 B4:2""",
    "lead": "clarinet", "bass": "walk", "drums": "train", "pad": None, "comp": ("staccato", "x..xx..xx..xx..x"),
}
WHISTLE = "-:4 | -:4 | -:4 | -:2 G5:2 | -:4 | -:4 | -:4 | -:2 G5:2"
railway = {
    "bpm": 144, "hall": 0.16,
    "parts": [
        again(RAILWAY, counter=WHISTLE, counter_voice="steam"),
        again(RAILWAY, lead="trumpet", second=True, drums="train rail", pad="strings", fill="snare"),
        {
            # Out of the woods: the whole sky at once.
            "chords": "Ab Bb Cm Eb Fm Ab G G",
            "tune": """C6:2 Ab5:1 Eb5:1 | D6:1.5 C6:.5 Bb5:2 | Eb6:1.5 D6:.5 C6:1 G5:1 | Bb5:3 G5:1
                | Ab5:1.5 G5:.5 F5:1 Ab5:1 | C6:1.5 Bb5:.5 Ab5:1 Eb5:1 | G5:1 B5:1 D6:2 | B5:1 G5:.5 F5:.5 D5:2""",
            "lead": "strings", "second": True, "bass": "drive", "drums": "train", "pad": "soft",
            "arp": ("pluck", 1, "updown", 72),
        },
        {
            # The tunnel.
            "chords": "Cm Bb Ab G Cm Bb Ab G",
            "tune": """C5:.5 -:.25 C5:.25 Eb5:.5 C5:.5 G5:1 Eb5:1 | F5:.5 D5:.5 Bb4:1 D5:.5 F5:.5 Bb5:1
                | Ab5:.75 G5:.75 Eb5:.5 C5:1 Eb5:1 | D5:1 B4:1 G4:2
                | Eb5:.5 -:.25 Eb5:.25 G5:.5 Eb5:.5 C6:1 G5:1 | D6:.5 Bb5:.5 F5:1 Bb5:1 D6:1
                | C6:.75 Bb5:.75 Ab5:.5 Eb5:1 Ab5:1 | G5:.5 Ab5:.5 B5:1 D6:1 G5:1""",
            "counter": WHISTLE, "counter_voice": "steam",
            "lead": "trumpet", "second": True, "bass": "drive", "drums": "train rail", "pad": "organ",
            "comp": ("staccato", "x..x..x.x..x..x."), "fill": "snare",
        },
    ],
}

# 5. A school at night: a music box waltz that slips where it shouldn't. E flat minor.
ACADEMY = {
    "chords": "Ebm Ebm Abm Bb Ebm B Abm Bb",
    "tune": """Bb5:1 Gb5:1 Eb5:1 | Gb5:1 E5:1 Eb5:1 | B5:1 Ab5:1 Eb5:1 | D5:2 F5:1
        | Bb5:1 Gb5:1 Eb5:1 | Gb5:1 B5:1 Bb5:1 | Ab5:1 B5:1 Ab5:1 | F5:2 -:1""",
    "lead": "musicbox", "bass": "waltz", "bass_voice": "pizz", "drums": "clock", "pad": "choir",
}
HAUNT = {
    "chords": "Ebm A Ebm A Abm Abm Bb Bb",
    "tune": """Eb5:2 Gb5:1 | E5:2 C#5:1 | Gb5:2 Bb5:1 | A5:2 E5:1
        | B5:2 Ab5:1 | Eb5:2 Ab5:1 | F5:1 Ab5:1 Bb5:1 | D6:2 -:1""",
    "lead": "theremin", "bass": "waltz", "bass_voice": "pizz", "drums": "clock", "pad": "choir",
    "arp": ("musicbox", 2, "updown", 72),
}
academy = {
    "bpm": 150, "count": 3, "steps": 12, "held": 2, "hall": 0.28,
    "parts": [
        ACADEMY,
        again(ACADEMY, second=True, drums="clock waltz", comp=("pizz", "....x...x..."), fill="waltz"),
        HAUNT,
        {
            "chords": "Ebm Abm Db Gb B Fdim Bb Bb7",
            "tune": """Eb5:1 Bb5:1 Gb5:1 | Ab5:1.5 Bb5:.5 B5:1 | Db5:1 Ab5:1 F5:1 | Gb5:1.5 Ab5:.5 Bb5:1
                | B4:1 Gb5:1 Eb5:1 | F5:1.5 Gb5:.5 Ab5:1 | Bb5:1 D5:1 F5:1 | Bb5:1 Ab5:1 F5:1""",
            "lead": "harpsichord", "second": True, "bass": "waltz", "drums": "whirl", "pad": "strings",
            "comp": ("staccato", "..x.xxx.x.x."),
        },
        {
            "chords": "Ebm Abm Db Gb B Fdim Bb Bb",
            "tune": """Bb5:1 Eb6:1 Db6:1 | B5:1 Eb6:1 B5:1 | F5:1 Ab5:1 Db6:1 | Bb5:1 Db6:1 Bb5:1
                | B5:1 Gb5:1 Eb5:1 | Ab5:1 B5:1 F5:1 | D5:1 F5:1 Ab5:1 | Bb5:2 -:1""",
            "lead": "strings", "second": True, "bass": "waltz", "drums": "whirl", "pad": "organ",
            "arp": ("musicbox", 2, "updown", 72), "fill": "waltz",
        },
        again(HAUNT, second=True, drums="clock waltz", comp=("pizz", "....x...x..."), fill="waltz"),
    ],
}

# 6. The wall and the giants: war drums under a wide tune. G minor.
rampart = {
    "bpm": 100, "hall": 0.3,
    "parts": [
        {
            # Drums on the wall. The horns only call.
            "chords": "Gm Gm Eb D",
            "tune": "G4:3 D5:1 | Bb4:3 -:1 | G4:2 Bb4:1 Eb5:1 | D5:3 -:1",
            "lead": "horn", "second": True, "bass": "heart", "drums": "war", "pad": "choir", "level": -2,
        },
        {
            "chords": "Gm Gm Eb F Gm Bb Cm D",
            "tune": """G4:1.5 Bb4:.5 D5:2 | G5:1.5 F5:.5 D5:2 | Eb5:1.5 D5:.5 Bb4:1 G4:1 | A4:1.5 Bb4:.5 C5:2
                | D5:1.5 G5:.5 Bb5:2 | F5:1.5 D5:.5 F5:1 Bb5:1 | G5:1.5 Eb5:.5 C5:1 Eb5:1 | D5:1 F#5:1 A5:2""",
            "lead": "horn", "second": True, "bass": "heart", "drums": "war", "pad": "strings",
            "comp": ("staccato", "x.xxx.x.x.xxx.x."),
        },
        {
            "chords": "Eb Bb F Gm Eb Bb Cm D",
            "tune": """Bb5:3 G5:1 | D6:2 Bb5:1 F5:1 | C6:2 A5:1 C6:1 | Bb5:1.5 A5:.5 G5:2
                | G5:1 Bb5:1 Eb6:2 | D6:1.5 C6:.5 Bb5:1 F5:1 | Eb5:1 G5:1 C6:1.5 Bb5:.5 | A5:2 F#5:1 D5:1""",
            "counter": """G4:2 Bb4:2 | F4:4 | A4:2 F4:2 | G4:2 D5:2 | Eb5:3 D5:1 | Bb4:4 | C5:2 Eb5:2 | D5:4""",
            "counter_voice": "horn",
            "lead": "strings", "second": True, "bass": "drive", "drums": "war slow", "pad": "choir",
            "arp": ("staccato", 1, "roll", 60),
        },
        {
            # The charge.
            "chords": "Gm F Eb Bb Cm Gm Adim D",
            "tune": """D5:.5 D5:.25 D5:.25 G5:.5 A5:.5 Bb5:1 G5:1 | C5:.5 C5:.25 C5:.25 F5:.5 G5:.5 A5:1 F5:1
                | Bb4:.5 Eb5:.5 G5:1 Bb5:1 G5:1 | F5:1 D5:1 F5:1 Bb5:1
                | Eb5:.5 Eb5:.25 Eb5:.25 G5:.5 Bb5:.5 C6:1 G5:1 | Bb5:1 G5:1 D5:2
                | C5:.5 Eb5:.5 A5:1 C6:1 Eb6:1 | D6:2 C6:.5 A5:.5 F#5:1""",
            "lead": "trumpet", "second": True, "bass": "gallop", "drums": "charge", "pad": "strings",
            "comp": ("staccato", "x.xxx.xxx.xxx.xx"), "fill": "toms",
        },
    ],
}

# 7. A city of licensed heroes: brass, a running bass, a skyline in the middle. B flat major.
CITY = {
    "chords": "Bb Eb/F Gm Eb Bb Dm Eb F",
    "tune": """D5:1.5 C5:.5 D5:.5 F5:1.5 | G5:1 Eb5:1 C5:1 A4:1 | Bb4:1.5 C5:.5 D5:.5 G5:1.5 | Bb5:1.5 G5:.5 Eb5:2
        | D5:1.5 C5:.5 D5:.5 F5:.5 Bb5:1 | A5:1.5 F5:.5 D5:1 F5:1 | G5:.5 F5:.5 G5:1 Bb5:1 Eb5:1 | C6:1.5 A5:.5 F5:2""",
    "lead": "trumpet", "second": True, "bass": "stab", "drums": "rock", "pad": "strings",
    "comp": ("brass", "x.....x.........", 0.5),
}
SKYLINE = {
    "chords": "Gm Eb Bb F Gm Eb Cm F",
    "tune": """D6:1.5 C6:.5 Bb5:1 G5:1 | Eb5:.5 G5:.5 Bb5:3 | D6:1 Bb5:1 F5:1 Bb5:1 | C6:2 A5:2
        | Bb5:.5 C6:.5 D6:1 G5:2 | Eb6:1.5 D6:.5 Bb5:1 G5:1 | C6:1 G5:1 Eb5:1 G5:1 | A5:1 C6:1 F5:.5 G5:.5 A5:1""",
    "counter": "Bb4:3 D5:1 | Eb5:4 | D5:2 F4:2 | A4:2 C5:2 | D5:4 | G4:2 Bb4:2 | Eb5:2 C5:2 | F5:3 -:1",
    "counter_voice": "horn",
    "lead": "strings", "second": True, "bass": "drive", "drums": "rock", "pad": "choir", "arp": ("pluck", 1, "updown", 72),
}
city = {
    "bpm": 132, "hall": 0.18,
    "parts": [
        CITY,
        again(CITY, drums="rock tamb", chords="Bb Eb/F Gm Eb Bb Dm Eb/F Bb", tune="""
            D5:1.5 C5:.5 D5:.5 F5:1.5 | G5:1 Eb5:1 C5:1 A4:1 | Bb4:1.5 C5:.5 D5:.5 G5:1.5 | Bb5:1.5 G5:.5 Eb5:2
            | D5:1.5 C5:.5 D5:.5 F5:.5 Bb5:1 | A5:1.5 F5:.5 D5:1 F5:1 | G5:1 Bb5:1 A5:1 C6:1 | Bb5:3 -:1""", fill="snare"),
        SKYLINE,
        {
            # Night patrol on the rooftops, and a cape in the wind.
            "chords": "Gb Ab Bb Bb Gb Ab Fsus/F F",
            "tune": """Db5:1 Gb5:1 Bb5:1.5 Ab5:.5 | C6:1 Ab5:1 Eb5:2 | D5:.5 F5:.5 Bb5:1 D6:2
                | F5:.5 F5:.25 F5:.25 D5:.5 F5:.5 Bb4:2 | Bb5:1 Gb5:1 Db5:1 Gb5:1 | Ab5:.5 Bb5:.5 C6:1 Eb6:2
                | C6:1 Bb5:1 A5:1 C6:1 | F5:.5 G5:.5 A5:1 C6:1 A5:1""",
            "lead": "horn", "second": True, "bass": "stab", "drums": "break", "pad": "strings",
            "comp": ("brass", "x..x..x.........", 0.5), "fill": "snare",
        },
    ],
}

# 8. A tournament over the clouds: guitars, claps, a lead that climbs. F sharp minor, fast.
TOURNAMENT = {
    "chords": "F#m F#m D E F#m A D C#",
    "tune": """F#5:.75 F#5:.75 E5:.5 F#5:.5 A5:1.5 | C#6:1 B5:.5 A5:.5 F#5:2
        | A5:.75 F#5:.75 D5:.5 F#5:1 A5:1 | B5:1.5 G#5:.5 E5:2
        | F#5:.75 F#5:.75 E5:.5 F#5:.5 A5:.5 C#6:1 | E6:1 C#6:.5 A5:.5 E5:1 A5:1
        | F#5:.5 A5:.5 D6:1.5 C#6:.5 A5:1 | G#5:1 F5:1 C#5:2""",
    "lead": "saw", "bass": "drive", "drums": "rock", "pad": None, "comp": ("guitar", "x-.x--..x-.x--.."),
}
SUMMIT = {
    "chords": "D E C#m F#m D E F#m C#",
    "tune": """A5:1 D6:1.5 C#6:.5 A5:1 | B5:1.5 G#5:.5 B5:1 E6:1 | C#6:1.5 B5:.5 G#5:1 E5:1 | A5:3 F#5:.5 G#5:.5
        | A5:1 D6:1 F#6:1 D6:1 | E6:1.5 D6:.5 B5:1 G#5:1 | A5:.5 B5:.5 C#6:1 F#6:2 | F6:1 C#6:1 G#5:2""",
    "lead": "saw", "second": True, "bass": "drive", "drums": "sprint", "pad": "strings", "arp": ("pluck", 1, "updown", 72),
    "comp": ("guitar", "x-------x-------", 0.7),
}
tournament = {
    "bpm": 160, "hall": 0.1,
    "parts": [
        TOURNAMENT,
        again(TOURNAMENT, second=True, drums="rock clap", pad="strings", fill="snare"),
        SUMMIT,
        {
            # The crowd: drums, claps and one voice against another.
            "chords": "F#m B F#m B D E C# C#",
            "tune": """C#5:.5 F#5:.5 -:.5 F#5:.5 A5:.5 F#5:.5 C#5:1 | D#5:.5 F#5:.5 -:.5 F#5:.5 B5:1 F#5:1
                | C#6:.5 A5:.5 -:.5 F#5:.5 A5:.5 F#5:.5 C#5:1 | D#6:1 B5:1 F#5:2
                | D6:.5 A5:.5 F#5:.5 A5:.5 D6:1 F#5:1 | E6:.5 B5:.5 G#5:.5 B5:.5 E6:1 G#5:1
                | C#5:.5 F5:.5 G#5:.5 C#6:.5 F6:2 | -:1 C#6:.5 B5:.5 G#5:1 F5:1""",
            "lead": "koto", "bass": "stab", "drums": "war clap", "pad": None, "comp": ("guitar", "x...............", 0.8), "fill": "toms",
            "mix": {"tune": -2, "drums": 3},
        },
        again(SUMMIT, lead="trumpet", drums="sprint clap", fill="snare"),
    ],
}

# 9. A keep under a black sun: a heavy slow turn in 6/8, counted in eighths. C sharp, with a D that weighs on it.
KEEP = {
    "chords": "C#m C#m D C#m A F#m G# G#",
    "tune": """C#5:3 G#4:2 C#5:1 | E5:2 D5:1 C#5:3 | D5:2 F#5:1 A5:3 | G#5:3 E5:3
        | C#5:2 E5:1 A5:3 | F#5:2 A5:1 C#6:3 | C6:3 G#5:3 | D#5:3 C5:3""",
    "lead": "horn", "second": True, "bass": "march6", "drums": "doom", "pad": "choir", "comp": ("guitar", "x--x--"),
}
ECLIPSE = {
    "chords": "F#m C#m D A F#m C#m D G#",
    "tune": """A5:4 G#5:1 F#5:1 | G#5:3 E5:2 C#5:1 | F#5:4 E5:1 D5:1 | E5:5 A5:1
        | C#6:4 B5:1 A5:1 | E6:3 C#6:2 G#5:1 | D6:3 A5:2 F#5:1 | G#5:2 A5:1 C6:3""",
    "lead": "choir", "second": True, "bass": "march6", "drums": "doom", "pad": "organ", "arp": ("staccato", 1, "updown", 60),
}
keep = {
    "bpm": 270, "count": 6, "steps": 6, "held": 3, "hall": 0.3,
    "parts": [
        again(KEEP, comp=None, pad="organ", level=-2),
        again(KEEP, fill="six"),
        ECLIPSE,
        {
            "chords": "C#m D C#m D A B G# G#",
            "tune": """C#5:1 C#5:1 E5:1 G#5:2 E5:1 | D5:1 D5:1 F#5:1 A5:2 F#5:1 | G#5:1 G#5:1 E5:1 C#6:2 G#5:1 | A5:2 F#5:1 D5:3
                | E5:1 A5:1 C#6:1 E6:2 C#6:1 | D#6:2 B5:1 F#5:3 | G#5:1 C6:1 D#6:1 C6:2 G#5:1 | C5:2 D#5:1 G#5:3""",
            "lead": "strings", "second": True, "bass": "run6", "drums": "doom run", "pad": "choir",
            "comp": ("guitar", "x.xx.x"), "fill": "six",
        },
        {
            "chords": "C#m D C#m D F#m A D G#",
            "tune": """E5:1 E5:1 G#5:1 C#6:2 G#5:1 | F#5:1 F#5:1 A5:1 D6:2 A5:1 | E6:1 E6:1 C#6:1 G#5:2 C#6:1 | D6:2 A5:1 F#5:3
                | A5:1 C#6:1 F#5:1 A5:2 C#6:1 | E6:2 C#6:1 A5:3 | F#5:1 A5:1 D6:1 F#5:2 A5:1 | G#5:2 D#5:1 C5:3""",
            "lead": "strings", "second": True, "bass": "run6", "drums": "doom run", "pad": "organ",
            "comp": ("guitar", "x.xx.x"), "fill": "six",
        },
        again(ECLIPSE, drums="doom run", comp=("guitar", "x--x--"), counter="""
            F#4:6 | E5:3 C#5:3 | D5:6 | C#5:5 -:1 | F#5:3 E5:3 | C#5:6 | F#5:3 D5:3 | D#5:6""", counter_voice="horn"),
    ],
}

# 10. The empty page: one note, a pencil, and then everybody. D major.
CHAIN = """A4:1 D5:1 F#5:1.5 E5:.5 | A5:3 E5:1 | B4:1 D5:1 G5:1.5 F#5:.5 | A5:2 F#5:1 D5:1
    | D5:1 F#5:1 B5:1.5 A5:.5 | C#6:2 A5:1 F#5:1 | B5:1.5 A5:.5 G5:1 D5:1 | E5:3 C#5:1"""
blank = {
    "bpm": 112, "hall": 0.32,
    "parts": [
        {
            "chords": "D D G D Bm A G A",
            "tune": """A4:1 D5:1 F#5:2 | -:4 | B4:1 D5:1 G5:2 | -:2 F#5:1 E5:1
                | D5:1 F#5:1 B5:2 | A5:3 -:1 | G5:1.5 F#5:.5 D5:2 | E5:3 -:1""",
            "lead": "piano", "bass": "none", "drums": "pencil", "pad": "choir", "level": -7, "mix": {"band": -7}, "crash": False,
        },
        {
            "chords": "D A G D Bm F#m G A",
            "tune": CHAIN,
            "lead": "piano", "bass": "long", "drums": "pencil light", "pad": "strings", "level": -4, "crash": False,
            "arp": ("harp", 2, "updown", 60),
        },
        {
            "chords": "G A Bm F#m G D Em A",
            "tune": """D6:1.5 C#6:.5 B5:1 G5:1 | C#6:2 A5:1 E5:1 | B5:1.5 C#6:.5 D6:1 F#5:1 | C#6:1 A5:1 F#5:2
                | B5:.5 C#6:.5 D6:1 G5:1 B5:1 | A5:1.5 F#5:.5 D5:1 A5:1 | G5:1 B5:1 E6:1.5 D6:.5 | C#6:2 A5:1 E5:1""",
            "lead": "strings", "second": True, "bass": "drive", "drums": "rock pencil", "pad": "soft", "level": -1.5,
            "arp": ("harp", 1, "updown", 60), "fill": "snare",
        },
        {
            "chords": "D A G D Bm F#m G/A D",
            "tune": """A4:.5 A4:.5 D5:1 F#5:1.5 E5:.5 | A5:1.5 E5:.5 C#5:1 E5:1 | B4:.5 B4:.5 D5:1 G5:1.5 F#5:.5
                | A5:1 F#5:.5 A5:.5 D6:2 | D6:1.5 C#6:.5 B5:1 F#5:1 | A5:1 C#6:1 F#5:2
                | G5:.5 B5:.5 D6:1 C#6:1 E6:1 | D6:2.5 -:1.5""",
            "counter": "F#5:4 | E5:2 C#6:2 | D6:4 | D6:2 A5:2 | F#5:4 | C#6:2 A5:2 | B5:2 A5:2 | F#5:2.5 -:1.5",
            "counter_voice": "strings",
            "lead": "trumpet", "second": True, "bass": "drive", "drums": "sprint tamb", "pad": "choir",
            "arp": ("harp", 1, "updown", 72), "comp": ("brass", "x.....x.........", 0.5), "stop": 10,
        },
    ],
}

WORLDS = {
    "harbor": harbor, "village": village, "court": court, "railway": railway, "academy": academy,
    "rampart": rampart, "city": city, "tournament": tournament, "keep": keep, "blank": blank,
}
