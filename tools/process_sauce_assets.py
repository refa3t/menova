"""Draws the sauce icons in code: the tile of each sauce in the builder (the
sauce itself is poured in code on the product, as a liquid). A small white
dip cup filled with the sauce, glossy, with its herbs or seeds if any.

Colours come from the sauce tables (SAUCES in tools/build_pizza_catalog.py,
SWEET_SAUCES in tools/build_crepe_catalog.py, TORTILLA_SAUCES in
tools/build_tortilla_catalog.py), the single source.

Usage (from the repo root): python tools/process_sauce_assets.py
Writes assets_src/pizza/ingredients/ing_<id>_cup.webp (savoury sauces),
assets_src/crepe/ingredients/ing_<id>_cup.webp (sweet sauces) and
assets_src/tortilla/ingredients/ing_<id>_cup.webp (the wrap's own), 200 px.
"""
import math
import os
import sys

import numpy as np
from PIL import Image, ImageFilter

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from build_crepe_catalog import SWEET_SAUCES  # noqa: E402
from build_pizza_catalog import SAUCES  # noqa: E402
from build_tortilla_catalog import TORTILLA_SAUCES  # noqa: E402
from process_cheese_assets import downscale, save  # noqa: E402

SIZE = 200
SS = 4
N = SIZE * SS

# Bits in the sauce: colour, count, radius (of the icon).
BITS = {
    'ranch_sauce': ((74, 112, 52), 30, 0.011),
    'pesto_sauce': ((38, 66, 22), 46, 0.013),
    'hot_sauce': ((126, 24, 12), 26, 0.01),
    'honey_mustard': ((156, 104, 24), 34, 0.008),
    'strawberry_sauce': ((244, 206, 130), 20, 0.007),
    'pistachio_sauce': ((88, 116, 40), 28, 0.011),
    # A few sesame-hull flecks in the smooth tahini.
    'tahini': ((166, 136, 88), 18, 0.006),
}


def smooth(x):
    x = np.clip(x, 0, 1)
    return x * x * (3 - 2 * x)


def icon(sauce: str, argb: int) -> Image.Image:
    colour = np.array([(argb >> 16) & 255, (argb >> 8) & 255, argb & 255],
                      np.float32)
    yy, xx = np.mgrid[0:N, 0:N].astype(np.float32) / N
    cx, cy = 0.5, 0.47
    dx, dy = xx - cx, yy - cy
    r = np.hypot(dx, dy)
    theta = np.arctan2(dy, dx)
    cup_r, well_r = 0.42, 0.335
    light = 1 + 0.07 * ((0.5 - xx) + (0.5 - yy))

    # The cup: white ceramic, its rim rounded.
    rim = np.clip((r - well_r) / (cup_r - well_r), 0, 1)
    ceramic = np.array([247, 245, 239], np.float32)
    cup_shade = (0.84 + 0.16 * np.sin(math.pi * rim)) * light
    rgb = ceramic * cup_shade[..., None]

    # The sauce in it: shaded at the wall (more under the top edge), a slow
    # swirl, a gloss at the top left.
    edge = smooth((well_r - r) / 0.07)
    top = np.clip(-dy / well_r, 0, 1)
    shade = (0.8 + 0.2 * edge) * (1 - 0.1 * top * (1 - edge * 0.5)) * light
    shade = shade * (1 + 0.05 * np.sin(theta + r / well_r * 9))
    liquid = colour * shade[..., None]
    gx, gy = dx + 0.09, dy + 0.12
    a = math.radians(-28)
    u = gx * math.cos(a) - gy * math.sin(a)
    v = gx * math.sin(a) + gy * math.cos(a)
    gloss = np.exp(-((u / 0.11) ** 2 + (v / 0.035) ** 2)) * 0.55
    gloss += np.exp(-(((dx - 0.12) / 0.025) ** 2 + ((dy + 0.02) / 0.02) ** 2)) * 0.35
    liquid = liquid + (255 - liquid) * gloss[..., None]
    if bits := BITS.get(sauce):
        col, count, size = bits
        rng = np.random.default_rng(sum(map(ord, sauce)))
        for _ in range(count):
            rr = well_r * 0.88 * math.sqrt(rng.random())
            t = rng.random() * 2 * math.pi
            bx, by = cx + rr * math.cos(t), cy + rr * math.sin(t)
            s = size * rng.uniform(0.7, 1.3)
            d = np.hypot((xx - bx) / s, (yy - by) / (s * rng.uniform(0.5, 1)))
            m = smooth((1 - d) / 0.3)[..., None]
            liquid = liquid * (1 - m) + np.array(col, np.float32) * m
    inside = smooth((well_r - r) * N / 2)[..., None]
    rgb = rgb * (1 - inside) + liquid * inside

    cover = smooth((cup_r - r) * N / 2)
    # A soft shadow under the cup.
    shadow = Image.fromarray((cover * 255).astype(np.uint8)).filter(
        ImageFilter.GaussianBlur(N * 0.025))
    shadow = np.asarray(shadow, np.float32) / 255
    shadow = np.roll(shadow, (int(N * 0.03), int(N * 0.012)), axis=(0, 1)) * 0.35
    alpha = cover + shadow * (1 - cover)
    return downscale(rgb * cover[..., None], alpha, SIZE)


def main() -> None:
    for folder, table in (('pizza', SAUCES), ('crepe', SWEET_SAUCES),
                          ('tortilla', TORTILLA_SAUCES)):
        for key, *_, argb in table:
            save(icon(key, argb),
                 f'assets_src/{folder}/ingredients/ing_{key}_cup.webp')


if __name__ == '__main__':
    os.chdir(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..'))
    main()
