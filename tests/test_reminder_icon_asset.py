"""Verify approved reminder illustrations compile to two distinct ICO resources."""
import hashlib
import pathlib
import struct
import sys
import unittest

ROOT = pathlib.Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "tools"))
import generate_reminder_icons  # noqa: E402

ASSETS = {
    "stretch": "316185f7b811ab83b164a52018218d82d036f2fd35f2fb946d8fe30f1bf28726",
    "water": "f7b4f899fec4b28dedffbab34eaaaf37ce51c08f14b3aff5c1651b9021d000fe",
}


class ReminderIconTests(unittest.TestCase):
    def test_approved_source_integrity_and_icon_frames(self):
        binaries = []
        for name, expected in ASSETS.items():
            path = ROOT / "assets" / ("pixel-" + name + ".palette.b64")
            art = generate_reminder_icons.load_artwork(path)
            width, palette, indices, alpha = art
            raw = bytes([width, len(palette)//3]) + palette + indices + alpha
            self.assertEqual(hashlib.sha256(raw).hexdigest(), expected)
            self.assertEqual(width, 64)
            self.assertGreater(sum(1 for a in alpha if a), 300)
            binary = generate_reminder_icons.build_icon(art)
            self.assertEqual(binary, generate_reminder_icons.build_icon(art))
            self.assertEqual(struct.unpack_from("<HHH", binary), (0, 1, 4))
            dimensions = set()
            for i in range(4):
                w, h, _, _, planes, bits, length, at = struct.unpack_from(
                    "<BBBBHHII", binary, 6 + 16*i)
                dimensions.add((w or 256, h or 256))
                self.assertEqual((planes, bits), (1, 32))
                self.assertEqual(binary[at:at+8], b"\x89PNG\r\n\x1a\n")
                self.assertLessEqual(at+length, len(binary))
            self.assertEqual(dimensions, {(16, 16), (32, 32), (48, 48), (256, 256)})
            binaries.append(binary)
        self.assertNotEqual(binaries[0], binaries[1])


if __name__ == "__main__":
    unittest.main()
