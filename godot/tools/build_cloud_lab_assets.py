#!/usr/bin/env python3
"""Prepare the experimental cloud-lab texture. Requires Pillow; not runtime code."""
from pathlib import Path
from PIL import Image
import random
root = Path(__file__).resolve().parents[1] / 'assets' / 'cloud_lab'
src = Image.open(root / 'bank_source.png').convert('RGB').resize((768, 384), Image.Resampling.LANCZOS)
out = Image.new('RGBA', src.size)
pixels = []
for r, g, b in src.getdata():
    level = max(r, g, b)
    alpha = max(0.0, min(1.0, (level - 5.0) / 55.0))
    if alpha <= 0.0:
        pixels.append((0, 0, 0, 0))
    else:
        pixels.append((min(255, round(r / alpha)), min(255, round(g / alpha)), min(255, round(b / alpha)), round(255 * alpha)))
out.putdata(pixels)
out.save(root / 'bank.png', optimize=True)
# Periodic 3D value noise, packed as 32 slices in an 8x4 2D atlas. A small
# fixed texture is cheaper than high-frequency 3D procedural shader noise.
rng = random.Random(39171)
size = 32
layers = []
for grid in (4, 8, 16):
    layers.append((grid, [rng.random() for _ in range(grid ** 3)]))
def smooth(x):
    return x * x * (3.0 - 2.0 * x)
def sample_layer(grid, values, x, y, z):
    def at(a, b, c):
        return values[((c % grid) * grid + (b % grid)) * grid + (a % grid)]
    x, y, z = x * grid / size, y * grid / size, z * grid / size
    ix, iy, iz = int(x), int(y), int(z)
    fx, fy, fz = smooth(x - ix), smooth(y - iy), smooth(z - iz)
    def mix(a, b, t): return a + (b - a) * t
    a = mix(mix(at(ix,iy,iz),at(ix+1,iy,iz),fx),mix(at(ix,iy+1,iz),at(ix+1,iy+1,iz),fx),fy)
    b = mix(mix(at(ix,iy,iz+1),at(ix+1,iy,iz+1),fx),mix(at(ix,iy+1,iz+1),at(ix+1,iy+1,iz+1),fx),fy)
    return mix(a, b, fz)
atlas = Image.new('L', (size * 8, size * 4))
for z in range(size):
    tile = Image.new('L', (size, size))
    samples = []
    for y in range(size):
        for x in range(size):
            value = sum(sample_layer(g, v, x, y, z) * w for (g, v), w in zip(layers, (0.6, 0.27, 0.13)))
            samples.append(round(max(0.0, min(1.0, value)) * 255))
    tile.putdata(samples)
    atlas.paste(tile, ((z % 8) * size, (z // 8) * size))
atlas.save(root / 'noise.png', optimize=True)
