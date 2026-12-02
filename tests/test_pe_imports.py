"""Unit-test PE import parsing, including an injected forbidden import fixture."""
import importlib.util
from pathlib import Path
import struct
import unittest

MODULE = Path(__file__).resolve().parents[1] / "tools" / "check_pe_imports.py"
spec = importlib.util.spec_from_file_location("wellness_pe", MODULE)
assert spec and spec.loader
pe = importlib.util.module_from_spec(spec)
spec.loader.exec_module(pe)


class PEImportTests(unittest.TestCase):
    def test_rejects_non_pe(self):
        with self.assertRaises(ValueError):
            pe.imports(b"not-an-exe")

    def test_pe_security_flags(self):
        blob = bytearray(256)
        blob[:2] = b"MZ"
        struct.pack_into("<I", blob, 0x3C, 0x80)
        blob[0x80:0x84] = b"PE\x00\x00"
        optional = 0x80 + 24
        struct.pack_into("<H", blob, optional, 0x20B)
        struct.pack_into("<H", blob, optional + 70, 0x4160)
        self.assertTrue(all(pe.security_flags(bytes(blob)).values()))
        struct.pack_into("<H", blob, optional + 70, 0x0140)
        self.assertFalse(pe.security_flags(bytes(blob))["Control Flow Guard"])

    def test_parses_fixture_import_dll(self):
        blob = bytearray(2048)
        blob[0:2] = b"MZ"
        struct.pack_into("<I", blob, 0x3C, 0x80)
        blob[0x80:0x84] = b"PE\x00\x00"
        coff = 0x84
        struct.pack_into("<HH", blob, coff, 0x8664, 1)
        struct.pack_into("<H", blob, coff + 16, 240)
        optional = coff + 20
        struct.pack_into("<H", blob, optional, 0x20B)
        struct.pack_into("<I", blob, optional + 120, 0x1020)
        section = optional + 240
        struct.pack_into("<IIII", blob, section + 8, 1024, 0x1000, 1024, 0x200)
        # Descriptor at RVA 0x1020 => file offset 0x220
        struct.pack_into("<IIIII", blob, 0x220, 0, 0, 0, 0x1090, 0)
        blob[0x290:0x29D] = b"winhttp.dll\x00"
        self.assertEqual(pe.imports(bytes(blob)), ["winhttp.dll"])
        self.assertIn("winhttp.dll", pe.FORBIDDEN_DIRECT_IMPORTS)


if __name__ == "__main__":
    unittest.main()
