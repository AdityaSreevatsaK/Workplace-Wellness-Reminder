#!/usr/bin/env python3
"""Build a Windows icon from one of the owner's approved reminder artworks.

Inputs are compact palette/alpha snapshots of the existing transparent pixel
illustrations. This build-time converter needs only the Python standard library.
The final EXE has no dependency on Python, image files or external services.
"""
import argparse
import base64
from pathlib import Path
import struct
import zlib

from generate_icon import SIZES, png_frame


def load_artwork(source: Path):
    compressed = base64.b64decode(source.read_text(encoding="ascii").strip(), validate=True)
    if len(compressed) > 16_384:
        raise ValueError("Unexpectedly large compressed reminder art")
    raw = zlib.decompress(compressed)
    if len(raw) < 2:
        raise ValueError("Truncated reminder art")
    width, count = raw[0], raw[1]
    if width != 64 or count != 48:
        raise ValueError("Unexpected reminder art dimensions or palette")
    beginning = 2 + 3 * count
    if len(raw) != beginning + 2 * width * width:
        raise ValueError("Incorrect reminder art payload size")
    palette = raw[2:beginning]
    indices = raw[beginning:beginning + width * width]
    alpha = raw[beginning + width * width:]
    if max(indices) >= count or sum(a != 0 for a in alpha) < 300:
        raise ValueError("Invalid palette entry or missing artwork")
    return width, palette, indices, alpha


def build_icon(artwork):
    frames = [(size, png_frame(size, artwork)) for size in SIZES]
    offset = 6 + 16 * len(frames)
    directory = [struct.pack("<HHH", 0, 1, len(frames))]
    payloads = []
    for size, frame in frames:
        extent = 0 if size == 256 else size
        directory.append(struct.pack("<BBBBHHII", extent, extent, 0, 0,
                                     1, 32, len(frame), offset))
        payloads.append(frame)
        offset += len(frame)
    return b"".join(directory + payloads)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("source", type=Path)
    parser.add_argument("output", type=Path)
    args = parser.parse_args()
    args.output.parent.mkdir(parents=True, exist_ok=True)
    args.output.write_bytes(build_icon(load_artwork(args.source)))


if __name__ == "__main__":
    main()
