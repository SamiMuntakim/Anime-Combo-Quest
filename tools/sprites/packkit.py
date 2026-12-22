"""Sprite-pack production tool: one command set for every character.

    python tools/sprites/packkit.py new <id>              start a pack (card.json + folders)
    python tools/sprites/packkit.py prompt <id> [clip]    print generation prompts from the card
    python tools/sprites/packkit.py import <id> <clip> <strip.png|folder|anim.webp> [--frames N]
    python tools/sprites/packkit.py check <id> [--final]  validate what exists (--final: all of it)
    python tools/sprites/packkit.py build <id> [--wip]    atlases, timeline, contact sheet, game data
    python tools/sprites/packkit.py lineup                every reference side by side + silhouettes
    python tools/sprites/packkit.py status                which stage each pack is at

Needs Pillow. Guide: docs/02-visuals-and-audio/sprite-pack-workflow.md
"""
import argparse
import json
import re
import sys
from itertools import groupby
from pathlib import Path

from PIL import Image, ImageDraw, ImageSequence

ROOT = Path(__file__).resolve().parents[2]
CELL, COLUMNS = 128, 8
FEET_X, FEET_Y = 64, 116  # last pixel row of a grounded pose is FEET_Y
MAX_COLORS = 24
HEIGHT = (54, 72)  # standing height; ~60 is the norm, heavies may use the top of the range
KEYS = "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXY"  # Z = transparent
SCRIPT_LIMIT = 200_000  # characters Roblox accepts in one script

# clip: (frames, loops, (shortest, longest) total ms or None)
CLIPS = {
    "idle": (4, True, None),
    "chase": (8, False, (650, 1000)),
    "attack": (6, False, (400, 650)),
    "skill": (10, False, (800, 1200)),
    "ult": (14, False, (1900, 2600)),
    "dash": (2, True, None),
    "hurt": (1, False, None),
    "airborne": (2, True, None),
    "knockdown": (1, False, None),
    "knockback": (1, False, None),
    "ko": (1, False, None),
}
MOVES = ("chase", "attack", "skill", "ult")
SHARED = ("dash", "hurt", "airborne", "knockdown", "knockback", "ko")
STATES = ("HIGH_FLOAT", "LOW_FLOAT", "KNOCKDOWN", "KNOCKBACK")
GATES = ("originality", "design", "chase_in_game")

# Poses the battle client plays today -> (clip, first frame, frame count).
# SKILL and ULT are exported too, ready for when Actor.Pose gains them.
GAME_POSES = {
    "IDLE": ("idle", 0, 4), "DASH": ("dash", 0, 2), "WINDUP": ("skill", 0, 4),
    "ATTACK": ("attack", 0, 6), "CHASE": ("chase", 0, 8), "CAST": ("skill", 4, 6),
    "HURT": ("hurt", 0, 1), "AIR": ("airborne", 0, 2), "KNOCKDOWN": ("knockdown", 0, 1),
    "KNOCKBACK": ("knockback", 0, 1), "KO": ("ko", 0, 1),
    "SKILL": ("skill", 0, 10), "ULT": ("ult", 0, 14),
}

BODY_RULES = ("Full body, same scale and ground line in every frame, animated in place. Crisp hard-edged pixels, "
              "dark outline, limited palette, plain flat background. No glow, effects, motion trails, shadow or text.")


class Pack:
    def __init__(self, root, name):
        self.root, self.name = Path(root), name
        self.dir = self.root / "assets/sprites/packs" / name
        path = self.dir / "card.json"
        if not path.exists():
            sys.exit(f"{path} not found. Start it with: packkit.py new {name}")
        self.card = json.loads(path.read_text(encoding="utf-8"))

    def frames(self, clip, kind="body"):
        return [Image.open(p).convert("RGBA") for p in sorted((self.dir / kind / clip).glob("*.png"))]

    def reference(self):
        path = self.dir / "reference.png"
        return Image.open(path).convert("RGBA") if path.exists() else None


def pixels(image):
    raw = image.tobytes()
    return [tuple(raw[i:i + 4]) for i in range(0, len(raw), 4)]


def colors(image):
    return {p[:3] for p in pixels(image) if p[3]}


def all_packs(root):
    base = Path(root) / "assets/sprites/packs"
    return [Pack(root, p.parent.name) for p in sorted(base.glob("*/card.json"))]


# ---------------------------------------------------------------- new

def cmd_new(args):
    if not re.fullmatch(r"[a-z][a-z0-9_]*", args.id):
        sys.exit("id must be snake_case, e.g. lantern_diver")
    folder = Path(args.root) / "assets/sprites/packs" / args.id
    if folder.exists():
        sys.exit(f"{folder} already exists")

    def clip(name):
        count, _, span = CLIPS[name]
        ms = round(sum(span) / 2 / count / 10) * 10 if span else 180
        frame = {"ms": ms, "beat": "TODO"}
        if name in MOVES:
            frame["hand"] = None
        return {"frames": [dict(frame) for _ in range(count)]}

    clips = {name: clip(name) for name in CLIPS}
    for name in MOVES:
        clips[name] = {"name": "TODO", "idea": "TODO", "effects": [], **clips[name]}
    clips["chase"].update(starts_on="TODO", causes="TODO")
    card = {
        "id": args.id,
        "name": "TODO",
        "element": "TODO",
        "role": "TODO",
        "design": {
            "concept": "TODO: who they are, in one sentence, from our own world",
            "silhouette": "TODO: the one shape nobody else in the roster has",
            "outfit": "TODO",
            "prop": "TODO: weapon or tool, or 'none'",
            "main_colors": ["TODO", "TODO", "TODO"],
        },
        "gates": {gate: None for gate in GATES},
        "clips": clips,
        "effects": {},
    }
    folder.mkdir(parents=True)
    (folder / "card.json").write_text(json.dumps(card, indent=2) + "\n", encoding="utf-8")
    print(f"Created {folder / 'card.json'}. Fill in the TODOs, then: packkit.py prompt {args.id}")


# ---------------------------------------------------------------- prompt

def look(card):
    d = card["design"]
    return (f"{d['concept']}. Silhouette: {d['silhouette']}. Outfit: {d['outfit']}. Prop: {d['prop']}. "
            f"Main colours: {', '.join(d['main_colors'])}")


def cmd_prompt(args):
    pack = Pack(args.root, args.id)
    card = pack.card
    names = [args.clip] if args.clip else ["reference", *CLIPS, *card["effects"]]
    for name in names:
        if name == "reference":
            text = (f"Pixel art game sprite, original character, side view facing right, relaxed standing pose. "
                    f"{look(card)}. About 60 pixels tall. {BODY_RULES}")
        elif name in CLIPS:
            frames = card["clips"][name]["frames"]
            beats = " ".join(f"{i}) {f['beat']}." for i, f in enumerate(frames, 1))
            text = (f"Pixel art game sprite animation, side view facing right, same character as the reference. "
                    f"Action, {len(frames)} frames: {beats} {BODY_RULES}")
        elif name in card["effects"]:
            fx = card["effects"][name]
            text = (f"Pixel art game effect: {fx['look']}. {fx['frames']} frames, centred, "
                    f"{'seamless loop, ' if fx['loop'] else 'starts large and breaks into smaller pixels, '}"
                    f"crisp pixels, limited palette, plain flat background. No character, hands or text.")
        else:
            sys.exit(f"unknown clip or effect '{name}'")
        flag = "   <-- card still has TODOs" if "TODO" in text else ""
        print(f"## {name}{flag}\n{text}\n")


# ---------------------------------------------------------------- import

def load_source(path, count):
    path = Path(path)
    if path.is_dir():
        return [Image.open(p).convert("RGBA") for p in sorted(path.glob("*.png"))]
    image = Image.open(path)
    if getattr(image, "n_frames", 1) > 1:
        return [f.convert("RGBA") for f in ImageSequence.Iterator(image)]
    image = image.convert("RGBA")
    if image.width % count:
        sys.exit(f"{path.name} is {image.width}px wide, not divisible into {count} frames. Pass --frames")
    w = image.width // count
    return [image.crop((i * w, 0, (i + 1) * w, image.height)) for i in range(count)]


def harden(image, palette=None):
    """Binary alpha, and every pixel snapped to the nearest palette colour."""
    cache, out = {}, bytearray()
    for r, g, b, a in pixels(image):
        if a < 128:
            out += b"\0\0\0\0"
            continue
        c = (r, g, b)
        if palette and c not in cache:
            cache[c] = min(palette, key=lambda p: sum((x - y) ** 2 for x, y in zip(p, c)))
        out += bytes((*(cache[c] if palette else c), 255))
    return Image.frombytes("RGBA", image.size, bytes(out))


def cmd_import(args):
    pack = Pack(args.root, args.id)
    clip = args.clip
    is_ref, is_fx = clip == "reference", clip in pack.card["effects"]
    if not (is_ref or is_fx or clip in CLIPS):
        sys.exit(f"'{clip}' is not a clip, 'reference', or an effect listed in card.json")
    want = 1 if is_ref else pack.card["effects"][clip]["frames"] if is_fx else CLIPS[clip][0]
    frames = load_source(args.source, args.frames or want)
    if args.pick:
        frames = [frames[int(i) - 1] for i in args.pick.split(",")]
    if len(frames) != want:
        sys.exit(f"{clip} needs {want} frames, source has {len(frames)}. Choose with --pick 1,2,4,...")

    ref = pack.reference()
    if not (is_ref or is_fx) and ref is None:
        sys.exit("import the reference first: its palette is what every frame is locked to")
    if is_ref:
        solid = harden(frames[0])
        if len(colors(solid)) > MAX_COLORS:  # reduce opaque pixels only, never dithered
            rgb = Image.new("RGB", (sum(1 for p in pixels(solid) if p[3]), 1))
            rgb.putdata([p[:3] for p in pixels(solid) if p[3]])
            reduced = rgb.quantize(MAX_COLORS, dither=Image.Dither.NONE).convert("RGB")
            frames = [harden(solid, sorted(set(c[:3] for c in pixels(reduced.convert("RGBA")))))]
    frames = [harden(f, None if is_ref or is_fx else sorted(colors(ref))) for f in frames]
    boxes = [f.getbbox() for f in frames]
    if None in boxes:
        sys.exit(f"frame {boxes.index(None) + 1} is empty")

    # One horizontal offset for the whole clip, so the motion between frames survives.
    if is_fx:
        dx, dy = (CELL - frames[0].width) // 2, (CELL - frames[0].height) // 2
    else:
        left, _, right, bottom = boxes[0]
        feet = frames[0].crop((left, bottom - 4, right, bottom)).getbbox()
        dx = FEET_X - (left + (feet[0] + feet[2]) // 2)
        dy = FEET_Y + 1 - bottom
    snap = not is_fx and clip != "airborne" and not args.no_snap
    out = []
    for i, (frame, box) in enumerate(zip(frames, boxes), 1):
        x = dx + args.dx
        y = (FEET_Y + 1 - box[3] if snap else dy) + args.dy
        placed = (box[0] + x, box[1] + y, box[2] + x, box[3] + y)
        if min(placed[:2]) < 0 or max(placed[2:]) > CELL:
            sys.exit(f"frame {i} would leave the {CELL}px cell {placed}. Fix the art or nudge with --dx/--dy")
        cell = Image.new("RGBA", (CELL, CELL))
        cell.paste(frame.crop(box), placed[:2])
        out.append(cell)

    if is_ref:
        out[0].save(pack.dir / "reference.png")
    else:
        folder = pack.dir / ("effects" if is_fx else "body") / clip
        folder.mkdir(parents=True, exist_ok=True)
        for old in folder.glob("*.png"):
            old.unlink()
        for i, cell in enumerate(out, 1):
            cell.save(folder / f"{i:02}.png")
    print(f"Imported {clip}: {len(out)} frame(s)")


# ---------------------------------------------------------------- check

def find_todos(value, path=""):
    if isinstance(value, dict):
        return [t for k, v in value.items() for t in find_todos(v, f"{path}.{k}" if path else k)]
    if isinstance(value, list):
        return [t for i, v in enumerate(value, 1) for t in find_todos(v, f"{path}[{i}]")]
    return [path] if isinstance(value, str) and "TODO" in value else []


def check(pack, final=False):
    """Returns (errors, warnings, missing). Missing work only blocks a final build."""
    errors, warnings, missing = [], [], []
    card = pack.card
    if card.get("id") != pack.name:
        errors.append(f"card id '{card.get('id')}' does not match folder '{pack.name}'")
    todos = find_todos(card)
    if todos:
        missing.append(f"card: {len(todos)} TODOs ({', '.join(todos[:4])}{', ...' if len(todos) > 4 else ''})")
    missing += [f"gate: {g} not signed" for g in GATES if not card["gates"].get(g)]

    ref = pack.reference()
    palette, ref_height = set(), None
    if ref is None:
        missing.append("reference.png")
    else:
        palette, box = colors(ref), ref.getbbox()
        ref_height = box[3] - box[1]
        if ref.size != (CELL, CELL):
            errors.append(f"reference is {ref.size}, expected {CELL}x{CELL}")
        if len(palette) > MAX_COLORS:
            errors.append(f"reference has {len(palette)} colours, limit {MAX_COLORS}")
        if not HEIGHT[0] <= ref_height <= HEIGHT[1]:
            errors.append(f"reference is {ref_height}px tall, expected {HEIGHT[0]}-{HEIGHT[1]}")

    seen = {}
    for other in all_packs(pack.root):
        if other.name != pack.name:
            for path in (other.dir / "body").glob("*/*.png"):
                seen[Image.open(path).convert("RGBA").tobytes()] = f"{other.name}/{path.parent.name}/{path.stem}"

    for clip, (count, _, span) in CLIPS.items():
        spec = card["clips"][clip]
        timing = spec["frames"]
        if len(timing) != count:
            errors.append(f"{clip}: card lists {len(timing)} frames, standard is {count}")
        total = sum(f["ms"] for f in timing)
        if span and not span[0] <= total <= span[1]:
            errors.append(f"{clip}: {total} ms, expected {span[0]}-{span[1]}")

        frames = pack.frames(clip)
        if not frames:
            missing.append(f"body/{clip}")
            continue
        if len(frames) != count:
            errors.append(f"{clip}: {len(frames)} images, expected {count}")
        for i, frame in enumerate(frames):
            at = f"{clip} {i + 1:02}"
            if frame.size != (CELL, CELL):
                errors.append(f"{at}: {frame.size}, expected {CELL}x{CELL}")
                continue
            box = frame.getbbox()
            if box is None:
                errors.append(f"{at}: empty")
                continue
            if {p[3] for p in pixels(frame)} - {0, 255}:
                errors.append(f"{at}: soft alpha (baked glow or blur?)")
            if box[0] == 0 or box[1] == 0 or box[2] == CELL or box[3] == CELL:
                errors.append(f"{at}: touches the cell edge {box}")
            extra = colors(frame) - palette
            if ref and extra:
                errors.append(f"{at}: {len(extra)} colours not in the reference palette")
            in_air = clip == "airborne" or (i < len(timing) and timing[i].get("air"))
            if not in_air and box[3] - 1 != FEET_Y:
                errors.append(f"{at}: lowest pixel at y={box[3] - 1}, ground is y={FEET_Y} (mark \"air\": true if leaping)")
            if clip == "idle" and ref_height and abs(box[3] - box[1] - ref_height) > 10:
                errors.append(f"{at}: {box[3] - box[1]}px tall, reference is {ref_height}")
            data = frame.tobytes()
            if data in seen:
                (warnings if seen[data].startswith(pack.name) else errors).append(f"{at}: identical to {seen[data]}")
            seen[data] = f"{pack.name}/{clip}/{i + 1:02}"

        if clip in MOVES:
            hits = [f for f in timing if f.get("hit")]
            if not hits:
                errors.append(f"{clip}: no frame marked \"hit\": true (support moves: mark the heal/shield/buff cue)")
            if clip == "attack" and len(hits) > 3:
                errors.append(f"attack: {len(hits)} hit frames, limit 3")
            if hits and max(f["ms"] for f in hits) < total / count:
                warnings.append(f"{clip}: the biggest hit has no hold, make one hit frame longer than average")
            for i, f in enumerate(timing, 1):
                hand = f.get("hand")
                if not (isinstance(hand, list) and len(hand) == 2 and all(0 <= v < CELL for v in hand)):
                    errors.append(f"{clip} {i:02}: needs a \"hand\": [x, y] pin")
            if not spec["effects"]:
                errors.append(f"{clip}: no effects listed")
            for event in spec["effects"]:
                if event["effect"] not in card["effects"]:
                    errors.append(f"{clip}: effect '{event['effect']}' is not defined in card.effects")
                if not 1 <= event["first"] <= event["last"] <= count:
                    errors.append(f"{clip}: effect '{event['effect']}' runs frames {event['first']}-{event['last']}")
                elif isinstance(event["pin"], str) and any(
                        not timing[n - 1].get(event["pin"]) for n in range(event["first"], event["last"] + 1)):
                    errors.append(f"{clip}: effect '{event['effect']}' needs a \"{event['pin']}\" pin on every frame it covers")

    chase = card["clips"]["chase"]
    if chase["starts_on"] not in STATES and "TODO" not in chase["starts_on"]:
        errors.append(f"chase starts_on '{chase['starts_on']}' is not one of {', '.join(STATES)}")
    if chase["causes"] not in (*STATES, "NONE") and "TODO" not in chase["causes"]:
        errors.append(f"chase causes '{chase['causes']}' is not one of {', '.join(STATES)}, NONE")

    if not 6 <= len(card["effects"]) <= 10:
        missing.append(f"effects: {len(card['effects'])} defined, aim for about 8 (6-10)")
    for name, fx in card["effects"].items():
        frames = pack.frames(name, "effects")
        if not 4 <= fx["frames"] <= 6:
            errors.append(f"effect {name}: {fx['frames']} frames, expected 4-6")
        if not frames:
            missing.append(f"effects/{name}")
            continue
        if len(frames) != fx["frames"]:
            errors.append(f"effect {name}: {len(frames)} images, card says {fx['frames']}")
        for i, frame in enumerate(frames, 1):
            if frame.size != (CELL, CELL):
                errors.append(f"effect {name} {i:02}: {frame.size}, expected {CELL}x{CELL}")
            if {p[3] for p in pixels(frame)} - {0, 255}:
                errors.append(f"effect {name} {i:02}: soft alpha")
    if final:
        errors, missing = errors + [f"missing {m}" for m in missing], []
    return errors, warnings, missing


def report(pack, final):
    errors, warnings, missing = check(pack, final)
    for label, items in (("ERROR", errors), ("warn", warnings), ("todo", missing)):
        for item in items:
            print(f"  {label:5} {item}")
    print(f"{pack.name}: {len(errors)} errors, {len(warnings)} warnings, {len(missing)} still to do")
    return not errors


def cmd_check(args):
    if not report(Pack(args.root, args.id), args.final):
        sys.exit(1)


# ---------------------------------------------------------------- build

def atlas(frames):
    sheet = Image.new("RGBA", (COLUMNS * CELL, max(1, -(-len(frames) // COLUMNS)) * CELL))
    for i, frame in enumerate(frames):
        sheet.paste(frame, (i % COLUMNS * CELL, i // COLUMNS * CELL))
    return sheet


def contact_sheet(sheet, labels):
    zoom = 2
    out = Image.new("RGBA", (sheet.width * zoom, sheet.height * zoom), (110, 120, 135, 255))
    out.alpha_composite(sheet.resize(out.size, Image.Resampling.NEAREST))
    draw = ImageDraw.Draw(out)
    for i, (label, frame) in enumerate(labels):
        x, y = i % COLUMNS * CELL * zoom, i // COLUMNS * CELL * zoom
        draw.line((x, y + (FEET_Y + 1) * zoom, x + CELL * zoom, y + (FEET_Y + 1) * zoom), fill=(70, 80, 95, 255))
        draw.text((x + 4, y + 4), label, fill="white")
        for pin, color in (("hand", "yellow"), ("offhand", "cyan"), ("tip", "red")):
            if frame.get(pin):
                px, py = (v * zoom for v in frame[pin])
                draw.rectangle((x + px - 2, y + py - 2, x + px + 2, y + py + 2), outline=color)
    return out


def sprite_data(pack, sheet, starts):
    cells = [p[:3] if p[3] else None for p in pixels(sheet)]
    used = sorted({c for c in cells if c})
    key = {c: KEYS[i] for i, c in enumerate(used)}
    key[None] = "Z"
    runs = "".join(f"{len(list(g))}{k}" for k, g in groupby(key[c] for c in cells))
    lines = ["--!strict", f"-- Generated from assets/sprites/packs/{pack.name}/ by tools/sprites/packkit.py.",
             "-- Do not edit by hand.", "", "return {", f"\twidth = {sheet.width},", f"\theight = {sheet.height},",
             f"\tcell = {CELL},", f"\tfeetY = {FEET_Y + 1},", f"\tdisplaySize = {CELL * 2},", "\tposes = {"]
    for pose, (clip, first, count) in GAME_POSES.items():
        if clip in starts:
            ms = [f["ms"] for f in pack.card["clips"][clip]["frames"][first:first + count]]
            fps = f"{count * 1000 / sum(ms):.2f}".rstrip("0").rstrip(".")
            loop = str(CLIPS[clip][1]).lower()
            lines.append(f"\t\t{pose} = {{ start = {starts[clip] + first}, count = {count}, fps = {fps}, loop = {loop} }},")
    lines += ["\t},", "\tpalette = {"]
    lines += [f"\t\t{key[c]} = {{ {c[0]}, {c[1]}, {c[2]} }}," for c in used]
    lines += ["\t},", f'\tpixels = "{runs}",', "}", ""]
    return "\n".join(lines)


def cmd_build(args):
    pack = Pack(args.root, args.id)
    if not report(pack, final=not args.wip):
        sys.exit("Not built. Fix the errors above" + ("" if args.wip else ", or use --wip for an in-game test") + ".")
    card = pack.card
    body, labels, starts, timeline = [], [], {}, {"cell": CELL, "feet": [FEET_X, FEET_Y], "body": {}, "effects": {}}
    for clip, (_, loop, _) in CLIPS.items():
        frames = pack.frames(clip)
        if frames:
            starts[clip] = len(body)
            body += frames
            spec = card["clips"][clip]
            labels += [(f"{clip} {i}{' HIT' if f.get('hit') else ''}", f) for i, f in enumerate(spec["frames"], 1)]
            timeline["body"][clip] = {"start": starts[clip], "loop": loop, **spec}
    if "idle" not in starts:
        sys.exit("Not built. Idle is needed first: the game falls back to it.")
    fx = []
    for name, spec in card["effects"].items():
        frames = pack.frames(name, "effects")
        if frames:
            timeline["effects"][name] = {"start": len(fx), "count": len(frames), "ms": spec["ms"], "loop": spec["loop"]}
            fx += frames

    sheet = atlas(body)
    source = sprite_data(pack, sheet, starts)
    if len(source) > SCRIPT_LIMIT:
        sys.exit(f"Not built. Game data is {len(source)} characters, Roblox's limit is {SCRIPT_LIMIT}.")
    out = pack.dir / "build"
    out.mkdir(exist_ok=True)
    sheet.save(out / "body_atlas.png")
    if fx:
        atlas(fx).save(out / "effects_atlas.png")
    contact_sheet(sheet, labels).save(out / "contact_sheet.png")
    (out / "timeline.json").write_text(json.dumps(timeline, indent=1) + "\n", encoding="utf-8")
    data = pack.root / "src/client/Battle/SpriteData" / f"{pack.name}.luau"
    data.parent.mkdir(parents=True, exist_ok=True)
    data.write_text(source, encoding="utf-8", newline="\n")
    print(f"Built {len(body)} body + {len(fx)} effect frames, {len(source) // 1000}k characters of game data -> {out}")


# ---------------------------------------------------------------- roster views

def cmd_lineup(args):
    packs = [(p, p.reference()) for p in all_packs(args.root)]
    packs = [(p, r) for p, r in packs if r]
    if not packs:
        sys.exit("No references yet.")
    zoom, per_row = 2, 8
    size = CELL * zoom
    out = Image.new("RGBA", (min(len(packs), per_row) * size, -(-len(packs) // per_row) * size * 2), (225, 228, 235, 255))
    draw = ImageDraw.Draw(out)
    for i, (pack, ref) in enumerate(packs):
        x, y = i % per_row * size, i // per_row * size * 2
        big = ref.resize((size, size), Image.Resampling.NEAREST)
        out.alpha_composite(big, (x, y))
        out.paste((25, 25, 35, 255), (x, y + size), big.getchannel("A"))
        draw.text((x + 6, y + 6), pack.name, fill=(40, 40, 60))
    path = Path(args.root) / "assets/sprites/packs/lineup.png"
    out.save(path)
    print(f"{len(packs)} characters -> {path}")


def stage(pack):
    done = {c for c in CLIPS if pack.frames(c)}
    gates = pack.card["gates"]
    if not gates.get("originality") or find_todos(pack.card["design"]):
        return "1 brief"
    if not gates.get("design"):
        return "2 reference"
    if "idle" not in done:
        return "3 idle"
    if not gates.get("chase_in_game"):
        return "4 chase"
    if not done.issuperset(MOVES):
        return "5 moves"
    if not done.issuperset(SHARED):
        return "6 shared poses"
    return "7 final check" if check(pack, final=True)[0] else "done"


def cmd_status(args):
    for pack in all_packs(args.root):
        count = sum(len(pack.frames(c)) for c in CLIPS)
        print(f"{pack.name:28} {stage(pack):16} {count:2}/50 body frames")


def main(argv=None):
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--root", default=ROOT, help=argparse.SUPPRESS)
    sub = parser.add_subparsers(dest="command", required=True)
    for name, run in (("new", cmd_new), ("prompt", cmd_prompt), ("import", cmd_import), ("check", cmd_check),
                      ("build", cmd_build), ("lineup", cmd_lineup), ("status", cmd_status)):
        p = sub.add_parser(name)
        p.set_defaults(run=run)
        if name not in ("lineup", "status"):
            p.add_argument("id")
        if name == "prompt":
            p.add_argument("clip", nargs="?")
        if name == "check":
            p.add_argument("--final", action="store_true", help="treat missing work as errors")
        if name == "build":
            p.add_argument("--wip", action="store_true", help="build an unfinished pack for an in-game test")
        if name == "import":
            p.add_argument("clip")
            p.add_argument("source")
            p.add_argument("--frames", type=int, help="frames in the source strip, if not the clip's own count")
            p.add_argument("--pick", help="which source frames to keep, e.g. 1,2,4,5")
            p.add_argument("--dx", type=int, default=0)
            p.add_argument("--dy", type=int, default=0)
            p.add_argument("--no-snap", action="store_true", help="keep vertical motion (leaping frames)")
    args = parser.parse_args(argv)
    args.run(args)


if __name__ == "__main__":
    main()
