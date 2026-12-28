# Spicy Kill Streaks: draws the heat meter's textures (SpicyKillStreaks/Media/Heat):
#   flame.tga  64x128  one tongue of flame: a white-hot core, yellow, orange, a red edge (drawn
#                      with ADD blending in game, so black is see-through)
#   glow.tga   64x64   a soft round glow, white (tinted in game): behind the gauge, the bar's
#                      bright tip and the embers
# Drawn from scratch (no images used). Needs Python 3 with numpy and Pillow:
#   python3 tools/heat/make_heat_art.py SpicyKillStreaks/Media/Heat
import numpy as np, sys, os
from PIL import Image
OUT = sys.argv[1] if len(sys.argv) > 1 else '.'
os.makedirs(OUT, exist_ok=True)
SS = 4  # drawn 4x bigger, then scaled down (smooth edges)

def save(rgba, name, size):
    im = Image.fromarray((np.clip(rgba, 0, 1) * 255).astype(np.uint8), 'RGBA')
    im = im.resize(size, Image.BOX)  # (box: no ringing at the soft edges)
    im.save(os.path.join(OUT, name))

# The flame: a teardrop that leans a little, widest a quarter of the way up, a long licking tip
W, H = 64 * SS, 128 * SS
y, x = np.mgrid[0:H, 0:W].astype(float)
v = 1 - y / (H - 1)                  # 0 at the bottom, 1 at the top
u = (x / (W - 1)) * 2 - 1            # -1..1 across
lean = 0.10 * np.sin(v * 2.6) * v    # the tip curls over a little
base = np.sqrt(np.clip(v / 0.30, 0, 1) * (2 - np.clip(v / 0.30, 0, 1)))  # a round bottom
taper = (1 - np.clip((v - 0.30) / 0.70, 0, 1)) ** 1.7                    # a long tip
half = 0.88 * base * taper
d = np.where(half > 0.012, np.abs(u - lean) / np.maximum(half, 1e-6), 9)  # 0 down the middle, 1 at the edge
inside = np.clip(1 - d, 0, 1)
fade_bottom = np.clip(v / 0.04, 0, 1)
heat = inside ** 0.85 * fade_bottom * np.clip((0.97 - v) / 0.25, 0, 1)  # the tip fades out
core = np.clip(1 - d / 0.42, 0, 1) * np.clip(1 - v / 0.55, 0, 1) * fade_bottom
# colour: red at the edge, orange, yellow, white-hot in the core
r = np.clip(0.55 + 0.9 * heat, 0, 1)
g = np.clip(0.05 + 1.05 * heat ** 1.35 + 0.4 * core, 0, 1)
b = np.clip(0.02 + 0.85 * core ** 1.4, 0, 1)
a = np.clip(heat ** 0.7 * 1.25, 0, 1)
# (ADD blending: colour times alpha is what shows, so darken the see-through part to black)
rgb = np.stack([r, g, b], -1) * a[..., None]
save(np.dstack([rgb, a]), 'flame.tga', (64, 128))

# The glow: a soft round falloff, white
G = 64 * SS
y, x = np.mgrid[0:G, 0:G].astype(float)
rr = np.hypot(x - (G - 1) / 2, y - (G - 1) / 2) / (G / 2)
a = np.clip(np.exp(-(rr / 0.48) ** 2 * 1.6) - np.exp(-1.6 / 0.48 ** 2), 0, 1)
a = a / a.max()
save(np.dstack([np.ones_like(a), np.ones_like(a), np.ones_like(a), a]), 'glow.tga', (64, 64))
print('drew flame.tga and glow.tga in', OUT)
