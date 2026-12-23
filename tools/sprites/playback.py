"""Reads packs that come with a playback file for each move.

Such a file lists, moment by moment, where the body and every effect are on a 720 x 510 stage.
The game moves the body itself (MoveStaging.luau), so effects are measured from it here.
"""
import json

ROWS = ("charge", "orb", "kunai", "blink", "spark", "wind", "trail", "flash", "blast", "ring", "rocks", "dust", "crater")
GROUND = ROWS[ROWS.index("flash"):]  # what a slam leaves behind
# The same art under another name, so MoveStaging can place it differently: {(move, effect, frame): name}.
RENAME = {("chase", "blink", 8): "arrive", ("chase", "spark", 3): "graze",
          **{("attack", "spark", frame): "graze" for frame in (3, 6, 9)}}
# He appears somewhere else than in the preview: measure from the body of this frame.
MEASURE = {("chase", "arrive"): 9}


def events(move, entries, frames, feet, cell):
    """Every run of an effect as one event with a track."""
    pivots = {entry["frame"]: entry["pivot"] for entry in entries}
    starts = {i: sum(f["ms"] for f in frames[:i - 1]) for i in pivots}
    impact = next((entry["frame"] for entry in entries for layer in entry["layers"] if layer[0] == ROWS.index("flash")), None)
    result, running = [], {}
    for entry in entries:
        frame, seen = entry["frame"], set()
        for row, *rest in entry["layers"]:
            if row < 0:
                continue
            column, x, y, width, height, angle = (*rest, 0)[:6]
            effect = ROWS[row]
            if effect == "charge" and column >= 3:
                effect, column = "slash", column - 3  # in the spare cells of the first row
            if move == "attack" and effect == "kunai":
                continue  # flies to wherever the target is
            # Flashes of light stay where they began, and two can be seen at once.
            key = (effect, x, y) if effect == "blink" else effect
            event = running.get(key)
            if not event or (effect != "orb" and column < event["track"][-1]["cell"] and effect not in ("wind", "kunai")):
                name = RENAME.get((move, effect, frame), effect)
                event = running[key] = {"effect": name, "first": frame, "last": frame, "pin": [0, 0], "angle": angle,
                                        "delay": entry["t"] - starts[frame], "track": []}
                if effect == "blink" and name == "blink":
                    event["still"] = True
                result.append(event)
            seen.add(key)
            pivot = pivots[frame]
            if effect in GROUND:
                pivot = pivots[impact]
            elif effect == "blink":
                pivot = pivots[MEASURE.get((move, event["effect"]), event["first"])]
            step = {"ms": entry["ms"], "cell": column, "x": feet[0] + x - pivot[0], "y": feet[1] + y - pivot[1],
                    "scale": round(width / cell, 3), "tall": round(height / cell, 3)}
            track = event["track"]
            if track and all(track[-1][k] == step[k] for k in step if k != "ms"):
                track[-1]["ms"] += step["ms"]
            else:
                track.append(step)
            event["pin"] = [track[0]["x"], track[0]["y"]]
            event["last"] = frame
        running = {key: event for key, event in running.items() if key in seen}
    return result


def read(manifest):
    """The timeline, with effects that follow the playback files."""
    timeline = manifest["timeline"]
    body = {}
    for name, clip in timeline["body"].items():
        frames = [{k: f[k] for k in ("ms", "hand", "hit", "hits") if k in f} for f in clip["frames"]]
        body[name] = {"start": clip["start"], "loop": clip["loop"], "frames": frames, "events": []}
        file = clip.get("playback") or ("playback.json" if name == "chase" else None)
        if not file:
            continue
        entries = json.loads((manifest["folder"] / file).read_text(encoding="utf-8"))
        for i, frame in enumerate(frames, 1):
            shown = [entry for entry in entries if entry["frame"] == i]
            gone = sum(entry["ms"] for entry in shown if [-1] not in entry["layers"])
            if gone:
                assert [-1] in shown[0]["layers"] and [-1] not in shown[-1]["layers"], f"{name} {i}: gone too early"
                frame["vanish"] = gone
        # He holds the last pose until the effects are over.
        frames[-1]["ms"] = sum(entry["ms"] for entry in entries if entry["frame"] == len(frames))
        body[name]["events"] = events(name, entries, frames, timeline["feet"], manifest["fxCell"])
        for event in clip["events"]:
            if "flight" in event:
                body[name]["events"].append(
                    {k: event[k] for k in ("effect", "first", "last", "angle", "scale", "flight")}
                    | {"pin": frames[event["first"] - 1][event["pin"]]})

    effects, start = {}, 0
    for name, effect in timeline["effects"].items():
        effects[name] = {k: effect[k] for k in ("count", "ms", "loop")} | {"start": start}
        start += effect["count"]
    effects["arrive"] = effects["blink"] | {"alias": True}
    effects["graze"] = effects["spark"] | {"alias": True}
    return timeline | {"body": body, "effects": effects}
