"""Sprite-pack production tool: one command set for every character.

    python tools/sprites/packkit.py new <id>              start a pack (folder + card.json)
    python tools/sprites/packkit.py prompt <id> [clip]    print generation prompts from the card
    python tools/sprites/packkit.py import <id> <clip> <strip.png|folder|anim.webp> [--frames N]
    python tools/sprites/packkit.py check <id> [--final]  validate what exists (--final: all of it)
    python tools/sprites/packkit.py build <id> [--wip]    manifest, contact sheet, game data
    python tools/sprites/packkit.py lineup                every 200 px hero side by side + silhouettes
    python tools/sprites/packkit.py status                which stage each pack is at

A pack lives in assets/sprites/Heroes/<Name>-200px/Normal/, the folder the game importer reads.
Sizes: assets/sprites/README.md. Needs Pillow. Guide: docs/02-visuals-and-audio/sprite-pack-workflow.md
"""
import argparse
import hashlib
import json
import re
import sys
import tempfile
from pathlib import Path

from PIL import Image, ImageDraw, ImageSequence

ROOT = Path(__file__).resolve().parents[2]
HEROES = "assets/sprites/Heroes"
CELL, FX_CELL = 448, 428
FEET_X, FEET_Y = 224, 344  # last pixel row of a grounded pose is FEET_Y
HEIGHT = 200  # of the reference and the first idle frame, exactly
DISPLAY = 268.8  # canvas pixels a cell is drawn at, which makes one art pixel 0.6
GRID = 0.3  # the game keeps motion on a 128 px grid with the feet at (64, 116)
MAX_COLORS = 24

# clip: (frames, at least that many for a move, loops, (shortest, longest) total ms or None)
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

PINS = ("hand", "offhand", "tip", "blade", "orb")
FRAME_KEYS = ("ms", "vanish", "hit", "hitDelay", "hits", "angle", "orbScale")  # copied to the game as they are
EVENT_KEYS = ("delay", "flight", "scale", "still", "stages")

BODY_RULES = ("Full body, same scale and ground line in every frame, animated in place. Crisp hard-edged pixels, "
              "dark outline, limited palette, plain flat background. No glow, effects, motion trails, shadow or text.")


def folder_of(root, name):
    return Path(root) / HEROES / f"{'-'.join(w.capitalize() for w in name.split('_'))}-200px" / "Normal"


class Pack:
    """`design.png` is the approved standing pose. The importer writes `reference.png` itself, from the idle."""

    def __init__(self, root, name):
        self.root, self.name = Path(root), name
        self.dir = folder_of(root, name)
        path = self.dir / "card.json"
        if not path.exists():
            sys.exit(f"{path} not found. Start it with: packkit.py new {name}")
        self.card = json.loads(path.read_text(encoding="utf-8"))

    def count(self, clip):
        """Moves may have more frames than the standard: as many as the card lists."""
        return max(CLIPS[clip][0], len(self.card["clips"][clip]["frames"])) if clip in MOVES else CLIPS[clip][0]

    def frames(self, clip, kind="body"):
        return [Image.open(p).convert("RGBA") for p in sorted((self.dir / kind / clip).glob("*.png"))]

    def reference(self):
        path = self.dir / "design.png"
        return Image.open(path).convert("RGBA") if path.exists() else None


def pixels(image):
    raw = image.tobytes()
    return [tuple(raw[i:i + 4]) for i in range(0, len(raw), 4)]


def colors(image):
    return {c[:3] for _, c in image.getcolors(image.width * image.height) if c[3]}


def soft(image):
    return any(a not in (0, 255) for _, a in image.getchannel("A").getcolors())


def all_packs(root):
    cards = sorted((Path(root) / HEROES).glob("*-200px/Normal/card.json"))
    return [Pack(root, json.loads(p.read_text(encoding="utf-8"))["id"]) for p in cards]


# ---------------------------------------------------------------- new

def cmd_new(args):
    if not re.fullmatch(r"[a-z][a-z0-9_]*", args.id):
        sys.exit("id must be snake_case, e.g. lantern_diver")
    folder = folder_of(args.root, args.id)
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
                    f"{look(card)}. Exactly {HEIGHT} pixels tall. {BODY_RULES}")
        elif name in CLIPS:
            frames = card["clips"][name]["frames"]
            beats = " ".join(f"{i}) {f['beat']}." for i, f in enumerate(frames, 1))
            text = (f"Pixel art game sprite animation, side view facing right, same character as the reference. "
                    f"{HEIGHT} pixels tall when standing. Action, {len(frames)} frames: {beats} {BODY_RULES}")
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
    want = 1 if is_ref else pack.card["effects"][clip]["frames"] if is_fx else pack.count(clip)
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
    side = FX_CELL if is_fx else CELL
    if is_fx:
        dx, dy = (side - frames[0].width) // 2, (side - frames[0].height) // 2
    else:
        left, top, right, bottom = boxes[0]
        feet = frames[0].crop((left, max(top, bottom - 12), right, bottom)).getbbox()
        dx = FEET_X - (left + (feet[0] + feet[2]) // 2)
        dy = FEET_Y + 1 - bottom
    snap = not is_fx and clip != "airborne" and not args.no_snap
    out = []
    for i, (frame, box) in enumerate(zip(frames, boxes), 1):
        x = dx + args.dx
        y = (FEET_Y + 1 - box[3] if snap else dy) + args.dy
        placed = (box[0] + x, box[1] + y, box[2] + x, box[3] + y)
        if min(placed[:2]) < 0 or max(placed[2:]) > side:
            sys.exit(f"frame {i} would leave the {side}px cell {placed}. Fix the art or nudge with --dx/--dy")
        cell = Image.new("RGBA", (side, side))
        cell.paste(frame.crop(box), placed[:2])
        out.append(cell)

    if is_ref:
        out[0].save(pack.dir / "design.png")
    else:
        folder = pack.dir / ("fx" if is_fx else "body") / clip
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


def digest(image):
    return hashlib.sha1(image.tobytes()).digest()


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
        missing.append("design.png (import <id> reference)")
    else:
        palette, box = colors(ref), ref.getbbox()
        ref_height = box[3] - box[1]
        if ref.size != (CELL, CELL):
            errors.append(f"reference is {ref.size}, expected {CELL}x{CELL}")
        if len(palette) > MAX_COLORS:
            errors.append(f"reference has {len(palette)} colours, limit {MAX_COLORS}")
        if ref_height != HEIGHT:
            errors.append(f"reference is {ref_height}px tall, expected {HEIGHT}. Draw it again, never resize it")

    seen = {}
    for path in (pack.root / HEROES).glob("*-200px/*/body/*/*.png"):
        folder = path.parents[2]
        if folder != pack.dir:
            seen[digest(Image.open(path).convert("RGBA"))] = f"{folder.parent.name}/{path.parent.name}/{path.stem}"

    for clip, (_, _, span) in CLIPS.items():
        count = pack.count(clip)
        spec = card["clips"][clip]
        timing = spec["frames"]
        if len(timing) != count:
            errors.append(f"{clip}: card lists {len(timing)} frames, the standard is {CLIPS[clip][0]}")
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
            if soft(frame):
                errors.append(f"{at}: soft alpha (baked glow or blur?)")
            if box[0] == 0 or box[1] == 0 or box[2] == CELL or box[3] == CELL:
                errors.append(f"{at}: touches the cell edge {box}")
            extra = colors(frame) - palette
            if ref and extra:
                errors.append(f"{at}: {len(extra)} colours not in the reference palette")
            in_air = clip == "airborne" or (i < len(timing) and timing[i].get("air"))
            if not in_air and box[3] - 1 != FEET_Y:
                errors.append(f"{at}: lowest pixel at y={box[3] - 1}, ground is y={FEET_Y} (mark \"air\": true if leaping)")
            tall = box[3] - box[1]
            if clip == "idle" and (tall != HEIGHT if i == 0 else abs(tall - HEIGHT) > 24):
                errors.append(f"{at}: {tall}px tall, expected {HEIGHT}{' exactly' if i == 0 else ''}")
            data = digest(frame)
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
                elif isinstance(event["pin"], str) and event["pin"] not in PINS:
                    errors.append(f"{clip}: pin '{event['pin']}' is not one of {', '.join(PINS)}")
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
        frames = pack.frames(name, "fx")
        if not 4 <= fx["frames"] <= 6:
            errors.append(f"effect {name}: {fx['frames']} frames, expected 4-6")
        if not frames:
            missing.append(f"fx/{name}")
            continue
        if len(frames) != fx["frames"]:
            errors.append(f"effect {name}: {len(frames)} images, card says {fx['frames']}")
        for i, frame in enumerate(frames, 1):
            if frame.size != (FX_CELL, FX_CELL):
                errors.append(f"effect {name} {i:02}: {frame.size}, expected {FX_CELL}x{FX_CELL}")
            if not frame.getbbox():
                errors.append(f"effect {name} {i:02}: empty")
            if soft(frame):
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

def contact_sheet(clips, card):
    """One row for each clip, with the pins and the ground line."""
    out = Image.new("RGBA", (max(map(len, clips.values())) * CELL, len(clips) * CELL), (110, 120, 135, 255))
    draw = ImageDraw.Draw(out)
    for row, (clip, frames) in enumerate(clips.items()):
        for i, (image, frame) in enumerate(zip(frames, card["clips"][clip]["frames"])):
            x, y = i * CELL, row * CELL
            out.alpha_composite(image, (x, y))
            draw.line((x, y + FEET_Y + 1, x + CELL, y + FEET_Y + 1), fill=(70, 80, 95, 255))
            draw.text((x + 8, y + 8), f"{clip} {i + 1}{' HIT' if frame.get('hit') else ''}", fill="white", font_size=24)
            for pin, color in (("hand", "yellow"), ("offhand", "cyan"), ("tip", "red")):
                if frame.get(pin):
                    px, py = x + frame[pin][0], y + frame[pin][1]
                    draw.rectangle((px - 4, py - 4, px + 4, py + 4), outline=color, width=2)
    return out


def on_grid(point):
    """From pixels of the art to the grid the game keeps motion on."""
    return [round(64 + (point[0] - FEET_X) * GRID, 1), round(116 + (point[1] - FEET_Y) * GRID, 1)]


def manifest_of(pack, clips, effects):
    """The manifest import_character.py reads. `clips` and `effects` are the pictures."""
    card, body, fx, atlas = pack.card, {}, {}, {}
    start = 0
    for row, (clip, images) in enumerate(clips.items()):
        frames = []
        for frame in card["clips"][clip]["frames"]:
            data = {k: frame[k] for k in FRAME_KEYS if k in frame}
            data |= {pin: on_grid(frame[pin]) for pin in PINS if frame.get(pin)}
            if "orb" in data:
                data.setdefault("orbScale", 1)
            frames.append(data)
        if clip in MOVES and not any(f.get("hit") for f in frames):
            frames[-1]["hit"] = True  # only in an unfinished pack
        body[clip] = {"start": start, "loop": CLIPS[clip][1], "frames": frames}
        if clip in MOVES:
            body[clip]["events"] = [
                {"effect": e["effect"], "first": e["first"], "last": e["last"],
                 "pin": e["pin"] if isinstance(e["pin"], str) else on_grid(e["pin"]), "angle": e.get("angle", 0),
                 **{k: e[k] for k in EVENT_KEYS if k in e}}
                for e in card["clips"][clip]["effects"] if e["effect"] in effects]
        atlas[clip] = ["body", row, len(images)]
        start += len(images)
    start = 0
    for row, (name, images) in enumerate(effects.items()):
        spec = card["effects"][name]
        fx[name] = {"start": start, "count": len(images), "ms": spec["ms"], "loop": spec["loop"]}
        atlas[name] = ["fx", row, len(images)]
        start += len(images)
    left = clips["idle"][0].getbbox()[0]
    return {
        "unit": pack.name, "cell": [CELL, CELL], "pivot": [FEET_X, FEET_Y], "atlas": atlas, "fxCell": FX_CELL,
        "scale": 2, "displaySize": DISPLAY, "standingHeight": HEIGHT, "anchors": {},
        "slots": {move.upper(): move for move in MOVES},
        "timeline": {"cell": 128, "feet": [64, 116], "body": body, "effects": fx},
        "idleLeft": round(64 + (left - FEET_X) * 0.42),
    }


def stamp(manifest):
    """Tells whether a manifest is still as `build` wrote it."""
    rest = {k: v for k, v in manifest.items() if k != "packkit"}
    return hashlib.sha1(json.dumps(rest, sort_keys=True).encode()).hexdigest()


def cmd_build(args):
    import import_character

    pack = Pack(args.root, args.id)
    if not report(pack, final=not args.wip):
        sys.exit("Not built. Fix the errors above" + ("" if args.wip else ", or use --wip for an in-game test") + ".")
    path = pack.dir / "manifest.json"
    if path.exists() and not args.force:
        old = json.loads(path.read_text(encoding="utf-8-sig"))
        if old.get("packkit") != stamp(old):
            sys.exit(f"Not built. {path} was changed by hand. Move the change to card.json, or use --force to lose it.")
    for other in (pack.root / "assets/sprites").rglob("manifest.json"):
        if other != path and json.loads(other.read_text(encoding="utf-8-sig")).get("unit") == pack.name:
            sys.exit(f"Not built. {other} already is the art of {pack.name}.")

    clips = {clip: pack.frames(clip) for clip in CLIPS}
    effects = {name: images for name in pack.card["effects"] if (images := pack.frames(name, "fx"))}
    if not clips["idle"] or not effects:
        sys.exit("Not built. An in-game test needs the idle and at least one effect.")
    drawn = {clip: images for clip, images in clips.items() if images}
    for clip, images in clips.items():
        if not images:  # stands still until it is drawn
            clips[clip] = [clips["idle"][0]] * pack.count(clip)
    manifest = manifest_of(pack, clips, effects)

    import_character.ROOT = pack.root
    if args.wip:  # the stand-ins stay out of the pack
        with tempfile.TemporaryDirectory() as folder:
            for kind, art in (("body", clips), ("fx", effects)):
                for name, images in art.items():
                    (Path(folder) / kind / name).mkdir(parents=True)
                    for i, image in enumerate(images, 1):
                        image.save(Path(folder) / kind / name / f"{i:02}.png")
            import_character.native(pack.name, manifest | {"folder": Path(folder)})
    else:
        import_character.native(pack.name, manifest | {"folder": pack.dir})
        path.write_text(json.dumps(manifest | {"packkit": stamp(manifest)}, indent=1) + "\n", encoding="utf-8")
    contact_sheet(drawn, pack.card).save(pack.dir / "contact.png")
    print(f"Built {sum(map(len, drawn.values()))} body + {sum(map(len, effects.values()))} effect frames of {pack.name}"
          + (". Undrawn clips stand still." if args.wip else f" -> {path}"))


# ---------------------------------------------------------------- roster views

def cmd_lineup(args):
    looks = []
    for folder in sorted((Path(args.root) / HEROES).glob("*-200px/Normal")):
        found = [folder / n for n in ("design.png", "reference.png") if (folder / n).exists()]
        if found:
            looks.append((folder.parent.name.removesuffix("-200px"), Image.open(found[0]).convert("RGBA")))
    if not looks:
        sys.exit("No references yet.")
    per_row = 6
    out = Image.new("RGBA", (min(len(looks), per_row) * CELL, -(-len(looks) // per_row) * CELL * 2), (225, 228, 235, 255))
    draw = ImageDraw.Draw(out)
    for i, (name, look) in enumerate(looks):
        x, y = i % per_row * CELL, i // per_row * CELL * 2
        out.alpha_composite(look, (x, y))
        out.paste((25, 25, 35, 255), (x, y + CELL), look.getchannel("A"))
        draw.text((x + 10, y + 10), name, fill=(40, 40, 60), font_size=24)
    path = Path(args.root) / "assets/sprites/lineup.png"
    out.save(path)
    print(f"{len(looks)} characters -> {path}")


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
        print(f"{pack.name:28} {stage(pack):16} {count:2}/{sum(map(pack.count, CLIPS))} body frames")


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
            p.add_argument("--force", action="store_true", help="overwrite a manifest that was changed by hand")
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
