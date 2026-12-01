"""Validate that the generated ICO is deterministic and contains every required image."""
import hashlib
import importlib.util
import pathlib
import struct
import unittest

SCRIPT = pathlib.Path(__file__).resolve().parents[1] / "tools" / "generate_icon.py"
spec = importlib.util.spec_from_file_location("wellness_icon", SCRIPT)
assert spec and spec.loader
icon = importlib.util.module_from_spec(spec)
spec.loader.exec_module(icon)


class IconTests(unittest.TestCase):
    def test_approved_pixel_art_source(self):
        width, palette, indices, alpha = icon.load_artwork()
        self.assertEqual(width, 96)
        self.assertEqual(len(palette), 48 * 3)
        self.assertEqual(len(indices), width * width)
        self.assertEqual(len(alpha), width * width)
        self.assertGreater(sum(1 for value in alpha if value), 6000)
        self.assertGreater(len(set(indices)), 40)
        # Prevent accidental reintroduction of the obsolete procedural icon.
        raw = (bytes([width, 48]) + palette + indices + alpha)
        self.assertEqual(
            hashlib.sha256(raw).hexdigest(),
            "a0007551ac9eaedbfe0f96c928cfb45c967154e3a36005174d1fbf1e4deb388e",
        )

    def test_sizes_and_png_signatures(self):
        data = icon.build_icon()
        self.assertEqual(data, icon.build_icon(), "output must be deterministic")
        reserved, kind, count = struct.unpack_from("<HHH", data, 0)
        self.assertEqual((reserved, kind, count), (0, 1, 4))
        sizes = set()
        for idx in range(count):
            width, height, _, _, planes, depth, size, offset = struct.unpack_from(
                "<BBBBHHII", data, 6 + 16 * idx
            )
            actual_width = width or 256
            actual_height = height or 256
            sizes.add((actual_width, actual_height))
            self.assertEqual((planes, depth), (1, 32))
            self.assertEqual(data[offset:offset + 8], b"\x89PNG\r\n\x1a\n")
            self.assertGreater(size, 70)
            self.assertLessEqual(offset + size, len(data))
        self.assertEqual(sizes, {(16,16),(32,32),(48,48),(256,256)})


if __name__ == "__main__":
    unittest.main()
