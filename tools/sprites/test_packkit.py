"""End-to-end test with a drawn block figure: python tools/sprites/test_packkit.py"""
import json
import re
import shutil
import tempfile
import unittest
from pathlib import Path

from PIL import Image, ImageDraw

import packkit


SIZE = (300, 260)


def figure(step=0):
    """A block figure, 200 px tall, with soft-alpha and off-palette pixels, as a generator would return it."""
    image = Image.new("RGBA", SIZE)
    d = ImageDraw.Draw(image)
    d.rectangle((120, 20, 180, 80), fill=(200, 120, 60, 255))
    d.rectangle((115, 81, 185, 150), fill=(40 + step % 3, 90, 110, 255))
    d.rectangle((115, 151, 140, 219), fill=(30, 30, 45, 255))
    d.rectangle((160, 151, 185, 219), fill=(30, 30, 45, 255))
    d.rectangle((186, 85 + step, 200, 97 + step), fill=(200, 120, 60, 255))
    d.point((210, 150), fill=(255, 255, 255, 90))
    return image


class PackKit(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.root = Path(self.tmp.name)
        self.addCleanup(self.tmp.cleanup)
        for name in ("rokit.toml", "stylua.toml"):  # the importer formats what it writes
            shutil.copy(packkit.ROOT / name, self.root)
        self.run_kit("new", "block_tester")
        self.dir = self.root / "assets/sprites/Heroes/Block-Tester-200px/Normal"

    def run_kit(self, *args):
        packkit.main(["--root", str(self.root), *map(str, args)])

    def edit(self, change):
        path = self.dir / "card.json"
        card = json.loads(path.read_text())
        change(card)
        path.write_text(json.dumps(card))

    def strip(self, count, offset):
        image = Image.new("RGBA", (SIZE[0] * count, SIZE[1]))
        for i in range(count):
            image.paste(figure(offset + i), (SIZE[0] * i, 0))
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
                    f["hand"] = [264, 244]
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

    def data(self):
        return (self.root / "src/client/Battle/SpriteData/block_tester/init.luau").read_text(encoding="utf-8")

    def test_full_pack_builds_for_the_game(self):
        self.fill()
        self.assertEqual(self.errors(), [])
        self.run_kit("build", "block_tester")
        self.assertEqual(packkit.stage(packkit.Pack(self.root, "block_tester")), "done")
        manifest = json.loads((self.dir / "manifest.json").read_text())
        self.assertEqual((manifest["cell"], manifest["pivot"], manifest["standingHeight"]), ([448, 448], [224, 344], 200))
        self.assertEqual(manifest["timeline"]["body"]["attack"]["frames"][0]["hand"], [76, 86])
        text = self.data()
        first = re.search(r"\[1\] = \{\s*1,\s*\d+,\s*\d+,\s*\d+,\s*(\d+)", text)
        self.assertEqual(first[1], "200")
        for name in ("IDLE", "KO", "ATTACK", "CHASE", "SKILL", "ULT", "fx5"):
            self.assertRegex(text, rf"\t\t{name} = ")
        self.assertTrue((self.dir / "reference.png").exists())
        self.run_kit("build", "block_tester")  # again, over its own manifest

    def test_a_manifest_changed_by_hand_is_kept(self):
        self.fill()
        self.run_kit("build", "block_tester")
        path = self.dir / "manifest.json"
        manifest = json.loads(path.read_text())
        manifest["timeline"]["body"]["attack"]["frames"][0]["ms"] = 5
        path.write_text(json.dumps(manifest))
        with self.assertRaises(SystemExit):
            self.run_kit("build", "block_tester")
        self.assertEqual(json.loads(path.read_text()), manifest)
        self.run_kit("build", "block_tester", "--force")

    def test_moves_may_have_more_frames(self):
        self.fill()
        self.edit(lambda c: c["clips"]["chase"]["frames"].insert(0, {"ms": 40, "beat": "x", "hand": [264, 244]}))
        self.run_kit("import", "block_tester", "chase", self.strip(9, 60))
        self.assertEqual(self.errors(), [])

    def test_unfinished_pack_is_refused_unless_wip(self):
        self.run_kit("import", "block_tester", "reference", self.strip(1, 0))
        self.run_kit("import", "block_tester", "idle", self.strip(4, 0))
        with self.assertRaises(SystemExit):
            self.run_kit("build", "block_tester")
        with self.assertRaises(SystemExit):  # nothing to test without an effect
            self.run_kit("build", "block_tester", "--wip")
        self.edit(lambda c: c["effects"].update(puff={"look": "a puff", "frames": 4, "ms": 50, "loop": False}))
        self.run_kit("import", "block_tester", "puff", self.strip(4, 0))
        self.run_kit("build", "block_tester", "--wip")
        self.assertIn("ULT = ", self.data())
        self.assertFalse((self.dir / "manifest.json").exists())
        self.assertFalse((self.dir / "body/ult").exists())

    def test_wrong_height_is_caught(self):
        self.fill()
        path = self.dir / "design.png"
        image = Image.open(path).convert("RGBA")
        image.putpixel((224, 144), (30, 30, 45, 255))
        image.save(path)
        self.assertTrue(any("201px tall, expected 200" in e for e in self.errors()))

    def test_unsigned_originality_gate_blocks_final(self):
        self.fill()
        self.edit(lambda c: c["gates"].update(originality=None))
        self.assertEqual(self.errors(), ["missing gate: originality not signed"])

    def test_bad_frames_are_caught(self):
        self.fill()
        path = self.dir / "body/attack/03.png"
        good = Image.open(path).convert("RGBA")
        for expected, change in {
            "soft alpha": lambda im: im.putpixel((224, 200), (30, 30, 45, 120)),
            "not in the reference palette": lambda im: im.putpixel((224, 250), (255, 0, 255, 255)),
            "touches the cell edge": lambda im: im.putpixel((0, 250), (30, 30, 45, 255)),
            "ground is y=344": lambda im: im.putpixel((224, 350), (30, 30, 45, 255)),
        }.items():
            bad = good.copy()
            change(bad)
            bad.save(path)
            self.assertTrue(any(expected in e for e in self.errors()), expected)

    def test_frames_copied_from_another_character_are_caught(self):
        self.fill()
        copy = self.root / "assets/sprites/Heroes/Copycat-200px/Normal/body/attack"
        copy.mkdir(parents=True)
        (copy / "01.png").write_bytes((self.dir / "body/attack/01.png").read_bytes())
        self.assertTrue(any("identical to Copycat-200px" in e for e in self.errors()))


if __name__ == "__main__":
    unittest.main()
