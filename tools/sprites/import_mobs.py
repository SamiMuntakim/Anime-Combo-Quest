"""Turns a crew in assets/mobs/ into the sprite data the game reads.

    python tools/sprites/import_mobs.py [faction]

Reads the crew's roster.json, each enemy's manifest.json and frames, and the
shared fx/ folder; or, for a crew drawn by make_duskveil.py, each enemy's own
Timeline.json and fx/. Writes SpriteData/<faction>_<enemy>/, the same files
import_character.py writes, with only the effects that enemy uses.
"""
import json
import sys

from import_character import ROOT, build, landing, one_per_tick, tracks

# faction id (the prefix of its enemies' ids in Data/Mobs.luau) -> folder
CREWS = {"redwake": "Redwake-Pirates-Sprites", "duskveil": "Duskveil-Squad-Sprites"}
MOVES = {"ATTACK": "attack", "SKILL": "skill"}


def convert(manifest):
    """An enemy manifest as the timeline `build` takes. All effects follow `ticks`."""
    tick, loops = manifest["tick_ms"], manifest["loops"]
    body, start = {}, 0
    for name, (sheet, _, count) in manifest["atlas"].items():
        if sheet == "body":
            frames = [{"ms": ms} for ms in manifest["body_ms"][name]]
            assert len(frames) == count, f"{name}: {len(frames)} timings for {count} frames"
            body[name] = {"start": start, "loop": name in loops, "frames": frames}
            start += count

    ticks = {name: one_per_tick(manifest["ticks"][name]) for name in manifest["moves"]}
    used = {layer[1] for layers in ticks.values() for tick_layers in layers for layer in tick_layers if layer[0] != "body"}
    effects = {}
    for name, (sheet, _, count) in manifest["atlas"].items():
        if sheet == "fx" and name in used:
            effects[name] = {"start": 4 * len(effects), "count": count, "ms": tick, "loop": False}
            assert count == 4, f"{name}: expected 4 frames"

    for name, move in manifest["moves"].items():
        frames = body[name]["frames"]
        frames[move["event_frame"] - 1]["hand"] = move["source"]
        land, delay = landing(frames, move["event_frame"], move.get("delay_ms", 0))
        frames[land - 1]["hit"] = True
        if delay:
            frames[land - 1]["hitDelay"] = delay
        body[name]["events"] = tracks(ticks[name], tick, effects)
    return {"cell": manifest["cell"][0], "feet": manifest["pivot"], "body": body, "effects": effects}


def main(faction):
    source = ROOT / "assets/mobs" / CREWS[faction]
    for enemy in json.loads((source / "roster.json").read_text(encoding="utf-8"))["enemies"]:
        if "timeline" in enemy:
            path = source / enemy["timeline"]
            timeline = json.loads(path.read_text(encoding="utf-8"))
            build(f"{faction}_{enemy['id']}", timeline, path.parent / "body", path.parent / "fx", enemy["moves"])
            continue
        path = source / enemy["manifest"]
        manifest = json.loads(path.read_text(encoding="utf-8"))
        moves = {slot: name for slot, name in MOVES.items() if name in manifest["moves"]}
        build(f"{faction}_{enemy['id']}", convert(manifest), path.parent / "body", source / "fx", moves)


if __name__ == "__main__":
    for name in sys.argv[1:] or CREWS:
        main(name)
