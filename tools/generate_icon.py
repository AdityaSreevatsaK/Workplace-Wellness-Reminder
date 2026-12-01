#!/usr/bin/env python3
"""Generate the Windows ICO from the approved pixel-art running duo.

The 96px palette source is a compact rendition of the user-approved artwork.
Only Python's standard library is required at build time. The Windows binary
does not depend on Python or external image libraries.
"""
import argparse
import base64
from pathlib import Path
import struct
import zlib

SIZES = (16, 32, 48, 256)
ARTWORK = Path(__file__).resolve().parents[1] / "assets" / "pixel-runners.palette.b64"


def load_artwork():
    data = zlib.decompress(base64.b64decode(ARTWORK.read_text(encoding="ascii")))
    width, colour_count = data[0], data[1]
    if width != 96 or colour_count != 48:
        raise ValueError("Unexpected source art dimensions or palette size")
    start = 2 + colour_count * 3
    pixel_count = width * width
    if len(data) != start + 2 * pixel_count:
        raise ValueError("Invalid source art payload length")
    palette = data[2:start]
    indices = data[start:start + pixel_count]
    alpha = data[start + pixel_count:]
    if max(indices) >= colour_count:
        raise ValueError("Source art references an invalid palette entry")
    return width, palette, indices, alpha


def png_chunk(kind, data):
    return (struct.pack(">I", len(data)) + kind + data +
            struct.pack(">I", zlib.crc32(kind + data) & 0xffffffff))


def png_frame(size, artwork=None):
    width, palette, indices, alpha = artwork or load_artwork()
    rows = []
    for y in range(size):
        source_y = min(width - 1, ((2 * y + 1) * width) // (2 * size))
        row = bytearray([0])
        for x in range(size):
            source_x = min(width - 1, ((2 * x + 1) * width) // (2 * size))
            offset = source_y * width + source_x
            pixel_alpha = alpha[offset]
            if pixel_alpha:
                colour = indices[offset] * 3
                row.extend(palette[colour:colour + 3])
                row.append(pixel_alpha)
            else:
                row.extend((0, 0, 0, 0))
        rows.append(bytes(row))
    return (b"\x89PNG\r\n\x1a\n" +
            png_chunk(b"IHDR", struct.pack(">IIBBBBB", size, size, 8, 6, 0, 0, 0)) +
            png_chunk(b"IDAT", zlib.compress(b"".join(rows), 9)) +
            png_chunk(b"IEND", b""))


def build_icon():
    artwork = load_artwork()
    frames = [(size, png_frame(size, artwork)) for size in SIZES]
    offset = 6 + 16 * len(frames)
    directory = [struct.pack("<HHH", 0, 1, len(frames))]
    images = []
    for size, frame in frames:
        dimension = 0 if size == 256 else size
        directory.append(struct.pack("<BBBBHHII", dimension, dimension, 0, 0,
                                     1, 32, len(frame), offset))
        images.append(frame)
        offset += len(frame)
    return b"".join(directory + images)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("output", type=Path)
    args = parser.parse_args()
    args.output.parent.mkdir(parents=True, exist_ok=True)
    args.output.write_bytes(build_icon())


if __name__ == "__main__":
    main()
