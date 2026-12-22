"""Build 84px standing frames without changing the logical coordinates of combat."""
import os
import hashlib
import json
from pathlib import Path

from PIL import Image

# Only the optional original-art generators use the archived inputs.
LEGACY = Path(os.environ.get("SPRITE_LEGACY_ROOT", Path(__file__).resolve().parents[2]))
ART = LEGACY / "assets/sprites/84"
SOURCES = json.loads((ART / "sources.json").read_text()) if (ART / "sources.json").exists() else {}
CELL = 128
FEET = 116


def override(unit, kind, name, index, image):
    key = f"{unit}/{kind}/{name}/{index:02}.png"
    if key not in SOURCES or SOURCES[key] != hashlib.sha256(image.tobytes()).hexdigest():
        return None
    return Image.open(ART / key).convert("RGBA")


def resize(image, size):
    # Scale2x for diagonal edges in legacy pixel art. Keep the original palette.
    if image.size == size:
        return image
    if image.height < size[1]:
        from make_raid_bosses import doubled
        image = doubled(image)
    return image.resize(size, Image.Resampling.NEAREST)


def bodies(unit, images, timeline):
    idle = images["idle"][0].getbbox()
    ratio = 84 / (idle[3] - idle[1])
    cx, fy = timeline["feet"]
    anchors = {}
    for name, frames in images.items():
        for i, image in enumerate(frames):
            l, t, r, b = image.getbbox()
            art = override(unit, "body", name, i+1, image)
            if art:
                if art.size == (180, 180):
                    x, y = art.getbbox()[:2]
                    x, y = x-90+64, y-163+FEET
                    art = art.crop(art.getbbox())
                else:
                    x = 64 + round(((l+r)/2-cx)*ratio - art.width/2)
                    y = FEET+1-art.height
            else:
                art = resize(image.crop((l,t,r,b)), (round((r-l)*ratio), round((b-t)*ratio)))
                x = 64 + round(((l+r)/2-cx)*ratio - art.width/2)
                y = FEET+1+round((b-idle[3])*ratio)-art.height
                if name == "idle" and i == 0:
                    art = art.crop(art.getbbox()).resize(art.size, Image.Resampling.NEAREST)
            assert max(art.size) <= CELL, (unit,name,i,art.size)
            # Rebase extended weapons in their cells, restoring their origin at draw time.
            dx = min(max(x, 0), CELL-art.width)-x
            dy = min(max(y, 0), CELL-art.height)-y
            if dx or dy:
                anchors[timeline["body"][name]["start"]+i+1] = [dx,dy]
            frame = Image.new("RGBA",(CELL,CELL))
            frame.paste(art,(x+dx,y+dy),art)
            frames[i] = frame
    box = images["idle"][0].getbbox()
    assert box[3] - box[1] == 84, (unit,box)
    return ratio, anchors


def effects(unit, pictures, art, ratio, source_cell, source_scale):
    # Pack centred squares, reserving full resolution for cut-ins, beams and explosions.
    side = 2*round(source_cell*ratio/2)
    if unit == "crimson_crow":
        side = 144  # 28 full-screen grasp frames share this 1024px texture
    for name, frames in pictures.items():
        for i, image in enumerate(frames):
            high = override(unit, "fx", name, i+1, image)
            frames[i] = resize(high or image, (side,side))
    return pack_effects(unit, pictures, art, side, source_cell, source_scale)


def pack_effects(unit, pictures, art, side, source_cell, source_scale):
    """`side` None: every effect has its own cell size, and margins aren't kept."""
    groups = []
    sides = {name: side or frames[0].width for name, frames in pictures.items()}
    keep = side is not None
    for name, frames in pictures.items():
        side = sides[name]
        extent = max(abs(p-side//2) for frame in frames for p in frame.getbbox())
        size = min(side, 2*extent+2)
        # Full-frame art with screen-relative anchors must keep the original margins.
        if keep and size >= side*0.72:
            size = side
        groups.append((size, name))
    rects = {}
    x = y = row = width = 0
    sheet = Image.new("RGBA",(1024,1024))
    for size, name in sorted(groups,reverse=True):
        side = sides[name]
        positions = []
        for frame in pictures[name]:
            if x+size > 1024:
                y += row
                x = row = 0
            assert y+size <= 1024, (unit,name,y+size)
            pad = (side-size)//2
            sheet.paste(frame.crop((pad,pad,side-pad,side-pad)),(x,y))
            positions.append([x,y])
            x += size
            row = max(row,size)
            width = max(width,x)
        rects[art[name]["start"]] = dict(rects=positions, pixels=size, display=round(source_cell*source_scale*size/side,5))
    count = sum(map(len,pictures.values()))
    cols = min(8,max((width+127)//128,(count+7)//8))
    return sheet.crop((0,0,cols*128,max(y+row,128*((count+cols-1)//cols)))), rects

