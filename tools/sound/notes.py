"""Reads the way songs are written down: note names, chord names and bars.
Used by make_world_music.py, which plays them, and check_sounds.py, which checks them.
"""

import re

NAMES = {"C": 0, "D": 2, "E": 4, "F": 5, "G": 7, "A": 9, "B": 11}
SIGNS = {"#": 1, "b": -1, "": 0}
SHAPES = {
    "": (0, 4, 7), "m": (0, 3, 7), "maj": (0, 4, 7, 11), "dim": (0, 3, 6), "sus": (0, 5, 7), "5": (0, 7),
    "7": (0, 4, 7, 10), "m7": (0, 3, 7, 10),
}


def pitch(name):
    """The MIDI number of "F#5"."""
    letter, sign, octave = re.fullmatch(r"([A-G])([#b]?)(\d)", name).groups()
    return NAMES[letter] + SIGNS[sign] + 12 * (int(octave) + 1)


def chord(name):
    """The root (0-11) and the steps above it."""
    root, sign, shape = re.fullmatch(r"([A-G])([#b]?)(maj|m7|m|dim|sus|5|7)?", name).groups()
    return (NAMES[root] + SIGNS[sign]) % 12, SHAPES[shape or ""]


def bars(text, count=4):
    """[[(note name or "-", beats), ...] for every bar]"""
    out = []
    for i, bar in enumerate(text.split("|")):
        notes = [(n, float(beats)) for n, beats in (word.rsplit(":", 1) for word in bar.split())]
        total = sum(b for _, b in notes)
        assert abs(total - count) < 1e-6, f"bar {i + 1} has {total} beats: {bar}"
        out.append(notes)
    return out


def again(part, **changes):
    """The same part, played differently."""
    return {**part, **changes}
