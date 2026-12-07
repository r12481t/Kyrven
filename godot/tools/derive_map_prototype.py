#!/usr/bin/env python3
"""Generate an *unreviewed* terrain mask from the supplied illustrated map.

Requires Pillow. The source is an illustration with text, perspective and no
georeference, so this is a reproducible draft, NOT an authoritative map. The
front hemisphere maps a rectangular crop to longitudes -90..90 and latitudes
-75..75; the rest is ocean. Labels, shadows and biome colours can be misread.
Output RGB: R = approximate elevation, G = land confidence, B = rough biome color code.
"""
from pathlib import Path
from PIL import Image, ImageFilter

ROOT = Path(__file__).resolve().parents[2]
source = Image.open(ROOT / 'docs/kyrven-world-map-reference.png').convert('RGB')
# The crop excludes the compass, legend and most surrounding graphic furniture.
illustration = source.crop((50, 125, 1430, 810)).resize((512, 426), Image.Resampling.LANCZOS)
illustration = illustration.filter(ImageFilter.MedianFilter(5))
mask = Image.new('L', illustration.size)
heights = Image.new('L', illustration.size)
biomes = Image.new('L', illustration.size)
pix = illustration.load()
land = mask.load()
elev = heights.load()
biome = biomes.load()
for y in range(illustration.height):
    for x in range(illustration.width):
        r, g, b = pix[x, y]
        # Approximate the map's non-blue land colors and pale mountain/snow.
        is_land = r > 24 and g > 24 and r > b * 0.84 and g > b * 0.82
        if is_land:
            land[x, y] = 255
            # Artistic brightness is not an elevation measurement. Provisional.
            elev[x, y] = min(255, max(8, int((max(r, g, b) - 35) * 1.15)))
            # Very rough image-color categories; source labels/shadows and
            # illustration lighting can still misclassify the actual biome.
            if min(r, g, b) > 150:
                biome[x, y] = 240  # pale / snow
            elif r > g * 1.15 and r > b * 1.3:
                biome[x, y] = 80   # arid
            else:
                biome[x, y] = 160  # green or rocky
# Suppress single-pixel text and fragmented features, preserve broad landmasses.
mask = mask.filter(ImageFilter.MedianFilter(5)).filter(ImageFilter.GaussianBlur(1.0))
heights = heights.filter(ImageFilter.GaussianBlur(4.0))
biomes = biomes.filter(ImageFilter.GaussianBlur(2.0))
world = Image.new('RGB', (1024, 512), (0, 0, 0))
world_pixels = world.load()
land = mask.load(); elev = heights.load(); biome = biomes.load()
# Front hemisphere only; poles and reverse hemisphere default to ocean.
for y in range(426):
    for x in range(512):
        world_pixels[x + 256, y + 43] = (elev[x, y], land[x, y], biome[x, y])
output = ROOT / 'godot/assets/world/map-prototype.png'
world.save(output, optimize=True)
print(output)
