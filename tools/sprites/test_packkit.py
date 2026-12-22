"""End-to-end test with a drawn block figure: python tools/sprites/test_packkit.py"""
import json
import re
import tempfile
import unittest
from pathlib import Path

from PIL import Image, ImageDraw

import packkit


def figure(step=0, size=(100, 90)):
    """A block figure with soft-alpha and off-palette pixels, as a generator would return it."""
    image = Image.new("RGBA", size)
    d = ImageDraw.Draw(image)
    d.rectangle((40, 20, 58, 38), fill=(200, 120, 60, 255))
    d.rectangle((38, 39, 60, 60), fill=(40 + step % 3, 90, 110, 255))
    d.rectangle((38, 61, 46, 79), fill=(30, 30, 45, 255))
    d.rectangle((52, 61, 60, 79), fill=(30, 30, 45, 255))
    d.rectangle((61, 40 + step, 66, 44 + step), fill=(200, 120, 60, 255))
    d.point((70, 50), fill=(255, 255, 255, 90))
    return image


class PackKit(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.root = Path(self.tmp.name)
        self.addCleanup(self.tmp.cleanup)
        self.run_kit("new", "block_tester")
        self.dir = self.root / "assets/sprites/packs/block_tester"

    def run_kit(self, *args):
        packkit.main(["--root", str(self.root), *map(str, args)])

    def edit(self, change):
        path = self.dir / "card.json"
        card = json.loads(path.read_text())
        change(card)
        path.write_text(json.dumps(card))

    def strip(self, count, offset):
        image = Image.new("RGBA", (100 * count, 90))
        for i in range(count):
            image.paste(figure(offset + i), (100 * i, 0))
        path = self.root / "strip.png"
        image.save(path)
        return path

    def fill(self):
        def change(card):
            raw = json.dumps(card).replace('"starts_on": "TODO"', '"starts_on": "KNOCKDOWN"')
            raw = raw.replace('"causes": "TODO"', '"causes": "LOW_FLOAT"').replace("TODO", "x")
            card.update(json.loads(raw))
            card["gates"] = {g: "tester 2026-12-21" for g in packkit.GATES}
            for i in range(6):
                card["effects"][f"fx{i}"] = {"look": "a puff", "frames": 4, "ms": 50, "loop": False}
            for move in packkit.MOVES:
                clip = card["clips"][move]
                clip["effects"] = [{"effect": "fx0", "first": 3, "last": 3, "pin": "hand"}]
                for f in clip["frames"]:
                    f["hand"] = [80, 80]
                clip["frames"][2].update(hit=True, ms=clip["frames"][2]["ms"] + 40)
        self.edit(change)
        self.run_kit("import", "block_tester", "reference", self.strip(1, 0))
        offset = 0
        for clip, (count, *_) in packkit.CLIPS.items():
            self.run_kit("import", "block_tester", clip, self.strip(count, offset))
            offset += count
        for i in range(6):
            self.run_kit("import", "block_tester", f"fx{i}", self.strip(4, 0))

    def errors(self, final=True):
        return packkit.check(packkit.Pack(self.root, "block_tester"), final)[0]

    def test_full_pack_builds_and_data_decodes_to_the_atlas(self):
        self.fill()
        self.assertEqual(self.errors(), [])
        self.run_kit("build", "block_tester")
        self.assertEqual(packkit.stage(packkit.Pack(self.root, "block_tester")), "done")
        text = (self.root / "src/client/Battle/SpriteData/block_tester.luau").read_text()
        palette = {k: tuple(map(int, v.split(","))) for k, v in re.findall(r"\t\t(\w) = \{ ([\d, ]+) \}", text)}
        decoded = []
        for n, k in re.findall(r"(\d+)([a-zA-Z])", re.search(r'pixels = "(.*)"', text)[1]):
            decoded += [palette.get(k)] * int(n)
        sheet = Image.open(self.dir / "build/body_atlas.png")
        self.assertEqual(decoded, [p[:3] if p[3] else None for p in packkit.pixels(sheet)])
        for pose in packkit.GAME_POSES:
            self.assertIn(f"\t\t{pose} = ", text)

    def test_unfinished_pack_is_refused_unless_wip(self):
        self.run_kit("import", "block_tester", "reference", self.strip(1, 0))
        self.run_kit("import", "block_tester", "idle", self.strip(4, 0))
        with self.assertRaises(SystemExit):
            self.run_kit("build", "block_tester")
        self.run_kit("build", "block_tester", "--wip")

    def test_unsigned_originality_gate_blocks_final(self):
        self.fill()
        self.edit(lambda c: c["gates"].update(originality=None))
        self.assertEqual(self.errors(), ["missing gate: originality not signed"])

    def test_bad_frames_are_caught(self):
        self.fill()
        path = self.dir / "body/attack/03.png"
        good = Image.open(path).convert("RGBA")
        for expected, change in {
            "soft alpha": lambda im: im.putpixel((64, 40), (30, 30, 45, 120)),
            "not in the reference palette": lambda im: im.putpixel((64, 90), (255, 0, 255, 255)),
            "touches the cell edge": lambda im: im.putpixel((0, 90), (30, 30, 45, 255)),
            "ground is y=116": lambda im: im.putpixel((64, 118), (30, 30, 45, 255)),
        }.items():
            bad = good.copy()
            change(bad)
            bad.save(path)
            self.assertTrue(any(expected in e for e in self.errors()), expected)

    def test_frames_copied_from_another_character_are_caught(self):
        self.fill()
        copy = self.root / "assets/sprites/packs/copycat"
        (copy / "body/attack").mkdir(parents=True)
        (copy / "card.json").write_text((self.dir / "card.json").read_text())
        (copy / "body/attack/01.png").write_bytes((self.dir / "body/attack/01.png").read_bytes())
        self.assertTrue(any("identical to copycat" in e for e in self.errors()))


if __name__ == "__main__":
    unittest.main()
