"""Regenerate the app icons using only the Python standard library."""
from pathlib import Path
import math
import struct
import zlib

ROOT = Path(__file__).resolve().parents[1]


def icon(size):
    # Draw in a 100 by 100 coordinate system.
    rows = [bytearray(bytes((16, 27, 50)) * size) for _ in range(size)]

    def span(y, left, right, color):
        if not 0 <= y < size:
            return
        a = max(0, int(math.ceil(left * size / 100)))
        b = min(size, int(math.floor(right * size / 100)) + 1)
        if b > a:
            rows[y][a * 3:b * 3] = bytes(color) * (b - a)

    def polygon(points, color):
        for y in range(size):
            py = (y + .5) * 100 / size
            hits = []
            for (x1, y1), (x2, y2) in zip(points, points[1:] + points[:1]):
                if min(y1, y2) <= py < max(y1, y2):
                    hits.append(x1 + (py - y1) * (x2 - x1) / (y2 - y1))
            hits.sort()
            for i in range(0, len(hits) - 1, 2):
                span(y, hits[i], hits[i + 1], color)

    def circle(cx, cy, radius, color):
        for y in range(size):
            dy = (y + .5) * 100 / size - cy
            if abs(dy) <= radius:
                dx = math.sqrt(radius * radius - dy * dy)
                span(y, cx - dx, cx + dx, color)

    mint = (92, 245, 208)
    coral = (255, 115, 91)
    polygon([(15, 41), (32, 22), (38, 22), (20, 43)], (38, 65, 82))
    polygon([(12, 54), (30, 35), (34, 35), (16, 55)], (38, 65, 82))
    polygon([(56, 16), (35, 49), (49, 49), (43, 70), (69, 36), (53, 36)], mint)
    circle(33, 77, 4, (255, 228, 170))
    circle(68, 69, 4, (255, 228, 170))
    polygon([(22, 70), (29, 73), (70, 63), (78, 58), (75, 66), (30, 78), (24, 76)], coral)
    raw = b''.join(b'\x00' + row for row in rows)

    def chunk(kind, data):
        return struct.pack('>I', len(data)) + kind + data + struct.pack('>I', zlib.crc32(kind + data) & 0xffffffff)

    return (b'\x89PNG\r\n\x1a\n'
            + chunk(b'IHDR', struct.pack('>IIBBBBB', size, size, 8, 2, 0, 0, 0))
            + chunk(b'IDAT', zlib.compress(raw, 9)) + chunk(b'IEND', b''))


if __name__ == '__main__':
    files = list((ROOT / 'android/app/src/main/res').glob('mipmap-*/ic_launcher.png'))
    files += list((ROOT / 'ios/Runner/Assets.xcassets/AppIcon.appiconset').glob('*.png'))
    files += list((ROOT / 'web/icons').glob('*.png'))
    files += [ROOT / 'web/favicon.png']
    cache = {}
    for path in files:
        size = struct.unpack('>I', path.read_bytes()[16:20])[0]
        if size not in cache:
            cache[size] = icon(size)
        path.write_bytes(cache[size])
