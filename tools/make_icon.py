#!/usr/bin/env python3
"""Draws the Ner app icon (a Shabbat candle on navy) with only the standard library.
Usage: python3 tools/make_icon.py App/Assets.xcassets   -> writes AppIcon.appiconset/{icon.png,Contents.json} + root Contents.json"""
import json, math, os, struct, sys, zlib

N = 1024
NAVY = (11, 27, 51)
GOLD = (197, 162, 66)
GOLD_L = (240, 216, 138)
CREAM = (250, 247, 240)
BAND = (226, 221, 208)
WICK = (50, 38, 30)

OUTER = [(512, 230), (590, 350), (601, 430), (512, 480), (424, 430), (434, 350)]
INNER = [(512, 320), (556, 390), (560, 440), (512, 470), (464, 440), (468, 390)]

def inside(poly, x, y):
    c = False
    j = len(poly) - 1
    for i in range(len(poly)):
        xi, yi = poly[i]; xj, yj = poly[j]
        if (yi > y) != (yj > y) and x < (xj - xi) * (y - yi) / (yj - yi) + xi:
            c = not c
        j = i
    return c

def candle(x, y):
    if not (452 <= x < 573 and 500 <= y < 880):
        return False
    r = 30
    if y > 880 - r:
        if x < 452 + r and (x - (452 + r)) ** 2 + (y - (880 - r)) ** 2 > r * r: return False
        if x >= 573 - r and (x - (573 - r)) ** 2 + (y - (880 - r)) ** 2 > r * r: return False
    return True

def mix(a, b, t):
    return tuple(int(a[i] + (b[i] - a[i]) * t) for i in range(3))

rows = []
for y in range(N):
    row = bytearray([0])
    for x in range(N):
        d = math.hypot(x - 512, y - 400)
        g = max(0.0, 1 - d / 460) ** 1.6 * 0.30
        col = mix(NAVY, GOLD, g)
        if inside(INNER, x, y): col = GOLD_L
        elif inside(OUTER, x, y): col = GOLD
        elif 508 <= x < 516 and 480 <= y < 500: col = WICK
        elif candle(x, y): col = BAND if y < 541 else CREAM
        row += bytes(col)
    rows.append(bytes(row))

def chunk(t, data):
    c = struct.pack(">I", len(data)) + t + data
    return c + struct.pack(">I", zlib.crc32(t + data) & 0xffffffff)

png = b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", struct.pack(">IIBBBBB", N, N, 8, 2, 0, 0, 0)) \
      + chunk(b"IDAT", zlib.compress(b"".join(rows), 6)) + chunk(b"IEND", b"")

cat = sys.argv[1] if len(sys.argv) > 1 else "App/Assets.xcassets"
icon_dir = os.path.join(cat, "AppIcon.appiconset")
os.makedirs(icon_dir, exist_ok=True)
open(os.path.join(icon_dir, "icon.png"), "wb").write(png)
json.dump({"images": [{"filename": "icon.png", "idiom": "universal", "platform": "ios", "size": "1024x1024"}],
           "info": {"author": "xcode", "version": 1}}, open(os.path.join(icon_dir, "Contents.json"), "w"))
json.dump({"info": {"author": "xcode", "version": 1}}, open(os.path.join(cat, "Contents.json"), "w"))
print("icon written", len(png), "bytes")
