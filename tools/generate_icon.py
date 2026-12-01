#!/usr/bin/env python3
"""Generate the application's multi-resolution ICO without image dependencies.

This is a BUILD-TIME utility only; the compiled Windows app remains standalone.
The geometry mirrors the original illustration in assets/wellness-icon.svg.
"""
import argparse
import pathlib
import struct
import zlib

SIZES = (16, 32, 48, 256)


def segment_distance_sq(x, y, ax, ay, bx, by):
    dx, dy = bx - ax, by - ay
    denominator = dx * dx + dy * dy
    t = max(0.0, min(1.0, ((x - ax) * dx + (y - ay) * dy) / denominator)) if denominator else 0.0
    return (x - ax - t * dx) ** 2 + (y - ay - t * dy) ** 2


def stroke(x, y, ax, ay, bx, by, width):
    return segment_distance_sq(x, y, ax, ay, bx, by) <= (width / 2) ** 2


def circle(x, y, cx, cy, radius):
    return (x - cx) ** 2 + (y - cy) ** 2 <= radius * radius


def foreground(x, y):
    runners = [
        ((87, 77, 14), ((91, 96, 87, 126, 13), (87, 126, 57, 154, 13),
                        (87, 126, 111, 151, 13), (90, 105, 65, 111, 11),
                        (89, 107, 110, 97, 11))),
        ((164, 81, 13), ((160, 101, 157, 131, 13), (157, 131, 134, 161, 13),
                         (157, 131, 188, 154, 13), (160, 110, 135, 112, 11),
                         (160, 110, 182, 99, 11))),
    ]
    for (cx, cy, radius), limbs in runners:
        if circle(x, y, cx, cy, radius):
            return True
        if any(stroke(x, y, *line) for line in limbs):
            return True
    return stroke(x, y, 75, 77, 64, 70, 7)


def rgba_at(x, y):
    if not circle(x, y, 128, 128, 118):
        return (0, 0, 0, 0)
    if foreground(x, y):
        return (255, 255, 255, 255)
    return (26, 151, 182, 255) if circle(x, y, 128, 128, 101) else (18, 98, 136, 255)


def chunk(kind, data):
    return struct.pack(">I", len(data)) + kind + data + struct.pack(">I", zlib.crc32(kind + data) & 0xffffffff)


def png_frame(size):
    samples = 4 if size <= 48 else 2
    rows = []
    scale = 256.0 / size
    for y in range(size):
        row = bytearray([0])
        for x in range(size):
            channels = [0, 0, 0, 0]
            for sy in range(samples):
                for sx in range(samples):
                    rgba = rgba_at((x + (sx + .5) / samples) * scale,
                                   (y + (sy + .5) / samples) * scale)
                    for index in range(4):
                        channels[index] += rgba[index]
            count = samples * samples
            row.extend((value + count // 2) // count for value in channels)
        rows.append(bytes(row))
    png = b"\x89PNG\r\n\x1a\n"
    png += chunk(b"IHDR", struct.pack(">IIBBBBB", size, size, 8, 6, 0, 0, 0))
    png += chunk(b"IDAT", zlib.compress(b"".join(rows), 9))
    return png + chunk(b"IEND", b"")


def build_icon():
    frames = [(size, png_frame(size)) for size in SIZES]
    offset = 6 + 16 * len(frames)
    directory = [struct.pack("<HHH", 0, 1, len(frames))]
    images = []
    for size, data in frames:
        dimension = 0 if size == 256 else size
        directory.append(struct.pack("<BBBBHHII", dimension, dimension, 0, 0, 1, 32,
                                     len(data), offset))
        images.append(data)
        offset += len(data)
    return b"".join(directory + images)


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("output", type=pathlib.Path)
    args = parser.parse_args()
    args.output.parent.mkdir(parents=True, exist_ok=True)
    args.output.write_bytes(build_icon())


if __name__ == "__main__":
    main()
