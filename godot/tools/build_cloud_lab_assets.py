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
# Cheap repeatable 2D lookup for the 3D cloud-lab shader.
rng = random.Random(39171)
noise = Image.new('L', (128, 128))
noise.putdata([rng.randrange(256) for _ in range(128 * 128)])
noise.save(root / 'noise.png', optimize=True)
