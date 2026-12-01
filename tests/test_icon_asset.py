"""Validate that the generated ICO is deterministic and contains every required image."""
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
