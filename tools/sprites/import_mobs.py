"""Rebuild one or both enemy crews from the shared 84px sheets."""
import sys
import import_character
from import_character import landing, one_per_tick, tracks

CREWS = ("redwake", "duskveil")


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
    catalog = import_character.roster()
    if faction not in CREWS:
        raise ValueError(f"Unknown crew: {faction}")
    for unit in catalog:
        if unit.startswith(faction + "_"):
            import_character.main(unit, catalog)


if __name__ == "__main__":
    for name in sys.argv[1:] or CREWS:
        main(name)
