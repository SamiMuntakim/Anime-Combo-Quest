"""Draws the battle backdrops other than Sami's lantern quarter (draw_arena.py).

    python tools/ui/draw_arenas.py [name ...] [out=folder for preview PNGs]

Each scene is a file in tools/ui/arenas and becomes src/client/Battle/Arenas/<Name>.luau.
"""
from importlib import import_module
from pathlib import Path
import sys

from PIL import Image

from arenas import kit

NAMES = ["Harbor", "Village", "Storm", "Colosseum", "Lair", "Yard", "EclipseKeep", "MidnightRailway", "CurseboundAcademy", "CapelineCity", "BlankPage", "PalebellCourt", "CloudpeakTournament", "LastRampart"]

if __name__ == "__main__":
    out = next((Path(a[4:]) for a in sys.argv[1:] if a.startswith("out=")), None)
    wanted = [a for a in sys.argv[1:] if "=" not in a] or NAMES
    for name in wanted:
        scene = import_module(f"arenas.{name.lower()}")
        pictures = kit.render(scene.draw, scene.FRAMES, scene.SEED)
        kit.save(name, scene.NOTE, pictures, scene.MS, scene.DRIFT)
        if out:
            out.mkdir(parents=True, exist_ok=True)
            for i, picture in enumerate(pictures):
                big = Image.fromarray(picture).resize((kit.W * 2, kit.H * 2), 0)
                big.save(out / f"{name}-{i}.png")
