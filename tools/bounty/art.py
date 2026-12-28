# Spicy Kill Streaks: draws the bounty art (Media/Bounty/), all from scratch (no samples):
#   poster.tga    the WANTED poster, 512x512: the poster is its left 400x512 (shown at 200x256 in
#                 game), aged parchment with folds, burnt edges and a curled corner, pinned up with
#                 a dagger, WANTED in woodtype, the guild's line, the portrait's frame and the red
#                 REWARD ribbon. The words that change (name, note, reward, who posted it) are drawn
#                 in game on top.
#   portrait.tga  64x64: an old photograph's vignette and scratches, over the class icon
#   stamp.tga     256x128: the red CLAIMED stamp, inked unevenly
#   coin.tga      64x64: a gold coin with the chilli struck into it (the coin shower, the reward)
#   rays.tga      256x256: soft golden rays, drawn additive behind a claimed poster
# Fonts: Anton and Black Ops One from Media/Fonts (SIL OFL). Needs Python 3 with numpy and Pillow:
#   python3 tools/bounty/art.py SpicyKillStreaks/Media/Bounty
import math, os, sys
import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont

OUT = sys.argv[1] if len(sys.argv) > 1 else '.'
ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..', 'SpicyKillStreaks', 'Media')
FONTS = os.path.join(ROOT, 'Fonts')
os.makedirs(OUT, exist_ok=True)
rng = np.random.default_rng(11)

def noise(w, h, scale, seed):
    r = np.random.default_rng(seed)
    small = r.random((max(2, h // scale), max(2, w // scale)))
    return np.asarray(Image.fromarray((small * 255).astype(np.uint8)).resize((w, h), Image.BICUBIC), np.float32) / 255

def fbm(w, h, seed, scales=(128, 64, 32, 16, 8, 4)):
    out, amp, tot = np.zeros((h, w), np.float32), 1.0, 0.0
    for i, s in enumerate(scales):
        out += amp * noise(w, h, s, seed + i)
        tot += amp
        amp *= 0.55
    return out / tot

def font(name, size): return ImageFont.truetype(os.path.join(FONTS, name), size)

def to_rgba(rgb, a):
    rgb = np.broadcast_to(rgb, a.shape + (3,))
    return Image.fromarray(np.dstack([np.clip(rgb, 0, 255), np.clip(a, 0, 255)]).astype(np.uint8), 'RGBA')

# =================================================================================================
# The poster (2x: 400x512 in the texture, 200x256 in game)
# =================================================================================================
PW, PH = 400, 512
TOP = 50                                  # the paper's top edge (the dagger's hilt sits above it)
yy, xx = np.mgrid[0:PH, 0:PW].astype(np.float32)

# the sheet's shape: a rectangle with a ragged edge, a bite out of the left and a curled corner
L, R, T, B = 14, PW - 14, TOP, PH - 8
d_edge = np.minimum(np.minimum(xx - L, R - xx), np.minimum(yy - T, B - yy))
CURL = 62                                 # the bottom right corner folds back this far along each edge
corner = (R - xx) + (B - yy)              # 0 at the corner
curl_d = (corner - CURL) / math.sqrt(2)   # < 0 past the fold line
rag = d_edge - 7 * fbm(PW, PH, 40, (24, 12, 6, 3)) - 3 * noise(PW, PH, 2, 41)
rag = np.minimum(rag, curl_d + 1)
bite = np.sqrt((xx - L + 4) ** 2 + ((yy - 300) * 0.55) ** 2) - 16 - 6 * noise(PW, PH, 4, 43)
rag = np.minimum(rag, bite)
paper_a = np.clip(rag / 1.4, 0, 1)

# the paper: warm parchment, crumpled, lit from the top left
height = fbm(PW, PH, 50, (96, 48, 24, 12))
gy, gx = np.gradient(height)
shade = 1 + 2.2 * (-gx * 0.6 - gy * 0.8)
tone = fbm(PW, PH, 60)
base = np.array([232, 205, 152], np.float32)
dark = np.array([196, 158, 98], np.float32)
rgb = base * (1 - 0.55 * tone[..., None]) + dark * (0.55 * tone[..., None])
rgb *= shade[..., None]
fib = np.asarray(Image.fromarray((noise(PW, PH, 1, 61) * 255).astype(np.uint8)).resize((PW // 10, PH)).resize((PW, PH), Image.BICUBIC), np.float32) / 255
rgb *= (0.95 + 0.08 * fib)[..., None]
rgb *= (0.97 + 0.06 * noise(PW, PH, 1, 62))[..., None]
# stains: a mug ring, a few blots
def ring(cx, cy, r, w, strength):
    d = np.abs(np.sqrt((xx - cx) ** 2 + (yy - cy) ** 2) - r)
    return strength * np.clip(1 - d / w, 0, 1) ** 2 * (0.6 + 0.4 * noise(PW, PH, 3, int(cx)))
stain = ring(300, 330, 38, 3.5, 0.20) + ring(296, 327, 36, 7, 0.07)
for cx, cy, r, s in ((80, 150, 46, 0.10), (330, 180, 36, 0.08), (120, 430, 52, 0.12), (250, 90, 28, 0.07)):
    dd = np.sqrt((xx - cx) ** 2 + (yy - cy) ** 2) / r
    stain += s * np.clip(1 - dd, 0, 1) ** 1.5 * (0.5 + noise(PW, PH, 6, int(cy)))
rgb *= (1 - stain)[..., None]
# a spatter of blood, low on the left
blood = np.zeros((PH, PW), np.float32)
for cx, cy, r in ((58, 440, 9), (71, 432, 5), (48, 425, 3.5), (83, 450, 2.5), (63, 459, 3), (92, 437, 1.8)):
    dd = np.sqrt((xx - cx) ** 2 + (yy - cy) ** 2) / r
    blood = np.maximum(blood, np.clip(1.4 - dd - 0.5 * noise(PW, PH, 2, int(cx * cy)), 0, 1))
rgb = rgb * (1 - 0.75 * blood[..., None]) + np.array([110, 14, 10], np.float32) * (0.75 * blood[..., None])
# the folds: one across, one down, each a dark crease beside a light ridge
for axis, at, seed in (('y', 300, 71), ('x', 196, 72)):
    p = (yy if axis == 'y' else xx) - at + 3 * (noise(PW, PH, 30, seed) - 0.5)
    crease = np.exp(-(p / 1.2) ** 2) * 0.22
    ridge = np.exp(-((p - 2.5) / 2.5) ** 2) * 0.10
    shadow = np.clip(-p / 18, 0, 1) * np.exp(-np.clip(-p, 0, None) / 18) * 0.10
    rgb *= (1 - crease + ridge - shadow)[..., None]
# burnt edges: browned towards the edge, charred right at it
burn = np.clip(1 - rag / 26, 0, 1) ** 1.8
char = np.clip(1 - rag / 7, 0, 1) ** 1.2
rgb = rgb * (1 - 0.55 * burn[..., None]) + np.array([120, 62, 22], np.float32) * (0.55 * burn[..., None])
rgb = rgb * (1 - 0.85 * char[..., None]) + np.array([34, 18, 10], np.float32) * (0.85 * char[..., None])
# the shadow the curled corner throws on the paper
under = np.clip(1 - curl_d / 16, 0, 1) * (curl_d > 0)
rgb *= (1 - 0.38 * under)[..., None]
paper = to_rgba(rgb, paper_a * 255)

# the curl: the cut-off corner, mirrored over the fold line onto the front (its back, paler)
back = ((corner >= CURL) & (corner < 2 * CURL - 4)).astype(np.float32)
back *= np.clip((2 * CURL - 4 - corner) / 2, 0, 1) * np.clip(d_edge / 1.5, 0, 1)
k = np.clip((corner - CURL) / CURL, 0, 1)
back_rgb = np.array([214, 186, 132], np.float32) * (0.72 + 0.32 * k[..., None]) * (0.96 + 0.05 * noise(PW, PH, 2, 81))[..., None]
back_img = to_rgba(back_rgb, back * 255)

# --- the print: double frame, WANTED, the guild's line, rules, portrait frame, REWARD ribbon ----
INK = (52, 28, 14)
RED = (150, 22, 16)
ink = Image.new('RGBA', (PW, PH), (0, 0, 0, 0))
d = ImageDraw.Draw(ink)
fx0, fy0, fx1, fy1 = 34, TOP + 16, PW - 34, PH - 22
d.rectangle([fx0, fy0, fx1, fy1], outline=INK + (210,), width=3)
d.rectangle([fx0 + 7, fy0 + 7, fx1 - 7, fy1 - 7], outline=INK + (170,), width=1)
for cx, cy in ((fx0, fy0), (fx1, fy0), (fx0, fy1), (fx1, fy1)):
    d.polygon([(cx, cy - 9), (cx + 9, cy), (cx, cy + 9), (cx - 9, cy)], fill=INK + (230,))
    d.polygon([(cx, cy - 4), (cx + 4, cy), (cx, cy + 4), (cx - 4, cy)], fill=(222, 196, 146, 255))

def spaced(text, f, y, fill, spacing):
    widths = [d.textlength(ch, font=f) for ch in text]
    x = (PW - sum(widths) - spacing * (len(text) - 1)) / 2
    for ch, cw in zip(text, widths):
        d.text((x, y), ch, font=f, fill=fill)
        x += cw + spacing

# WANTED: tall woodtype across the width, with a faint second print a hair off (misregistration)
big = font('Anton.ttf', 110)
wl = Image.new('L', (PW * 2, 220), 0)
wd = ImageDraw.Draw(wl)
x = 20
for ch in 'WANTED':
    wd.text((x, 0), ch, font=big, fill=255)
    x += wd.textlength(ch, font=big) + 7
wl = wl.crop(wl.getbbox()).resize((PW - 2 * 60, 72), Image.LANCZOS)
wpos = (60, TOP + 30)
for off, al in (((2, 2), 0.22), ((0, 0), 0.95)):
    layer = Image.new('RGBA', wl.size, INK + (0,))
    layer.putalpha(wl.point(lambda v, al=al: int(v * al)))
    ink.alpha_composite(layer, (wpos[0] + off[0], wpos[1] + off[1]))
y = wpos[1] + 72 + 7
spaced('*  BY ORDER OF THE GUILD  *', font('Anton.ttf', 15), y, INK + (225,), 2)
y += 25
d.line([(fx0 + 22, y), (fx1 - 22, y)], fill=INK + (210,), width=3)
d.line([(fx0 + 22, y + 6), (fx1 - 22, y + 6)], fill=INK + (170,), width=1)
# the portrait's frame: centre (200, 248) in the texture = (100, 124) in game, 108 px across
pcx, pcy, pr = 200, 248, 54
for pad, wdt, al in ((0, 5, 230), (9, 2, 190), (13, 1, 120)):
    d.rectangle([pcx - pr + pad, pcy - pr + pad, pcx + pr - pad, pcy + pr - pad], outline=INK + (al,), width=wdt)
for sx in (-1, 1):
    tx = pcx + sx * (pr + 10)
    d.polygon([(tx, pcy - 8), (tx + sx * 10, pcy), (tx, pcy + 8)], fill=INK + (220,))
    d.line([(tx + sx * 12, pcy), (tx + sx * 46, pcy)], fill=INK + (200,), width=2)
    d.ellipse([tx + sx * 48 - 3, pcy - 3, tx + sx * 48 + 3, pcy + 3], fill=INK + (200,))
# REWARD on a red ribbon with notched tails: y 386..412 in the texture (193..206 in game)
ry0, ry1 = 386, 412
rx0, rx1 = 92, PW - 92
rib = Image.new('L', (PW, PH), 0)
rd = ImageDraw.Draw(rib)
for sx, x_in in ((-1, rx0), (1, rx1)):
    x_out = x_in + sx * 40
    rd.polygon([(x_in, ry0 + 6), (x_out, ry0 + 6), (x_out - sx * 12, (ry0 + ry1) / 2 + 6), (x_out, ry1 + 6), (x_in, ry1 + 6)], fill=150)
rd.rectangle([rx0, ry0, rx1, ry1], fill=255)
rib_rgb = Image.new('RGBA', (PW, PH), RED + (0,))
rib_rgb.putalpha(rib.point(lambda v: int(v * 0.93)))
ink.alpha_composite(rib_rgb)
d = ImageDraw.Draw(ink)
spaced('REWARD', font('Anton.ttf', 21), ry0 + 1, (240, 216, 168, 255), 7)
for y2 in (ry0 + 3, ry1 - 3):
    d.line([(rx0 + 6, y2), (rx1 - 6, y2)], fill=(240, 216, 168, 150), width=1)
# the ink soaks in: blur a touch, then wear it with the paper's grain (and less where it's burnt)
ink = ink.filter(ImageFilter.GaussianBlur(0.55))
a = np.asarray(ink, np.float32).copy()
wear = fbm(PW, PH, 90, (16, 8, 4, 2))
a[..., 3] *= np.clip(0.72 + 0.55 * wear, 0, 1) * (0.9 + 0.1 * noise(PW, PH, 1, 91)) * (1 - 0.5 * burn) * paper_a
ink = Image.fromarray(a.astype(np.uint8), 'RGBA')

poster = Image.new('RGBA', (PW, PH), (0, 0, 0, 0))
poster.alpha_composite(paper)
poster.alpha_composite(ink)
poster.alpha_composite(back_img)
fold_line = np.exp(-((corner - CURL) / 1.3) ** 2) * (d_edge > 0)
poster.alpha_composite(to_rgba(np.array([40, 22, 10], np.float32), fold_line * 190))

# --- the dagger, through the top of the sheet -----------------------------------------------------
dag = Image.new('RGBA', (PW, 140), (0, 0, 0, 0))
dd = ImageDraw.Draw(dag)
cx = 200
dd.polygon([(cx - 7, 62), (cx + 7, 62), (cx + 5, 104), (cx - 5, 104)], fill=(178, 184, 192, 255))
dd.polygon([(cx - 1.2, 62), (cx + 1.2, 62), (cx + 0.8, 104), (cx - 0.8, 104)], fill=(120, 126, 138, 255))
dd.polygon([(cx - 7, 62), (cx - 3, 62), (cx - 2.5, 104), (cx - 5, 104)], fill=(226, 232, 240, 255))
dd.rounded_rectangle([cx - 30, 52, cx + 30, 63], radius=5, fill=(176, 126, 38, 255), outline=(92, 58, 14, 255), width=2)
for sx in (-1, 1):
    dd.ellipse([cx + sx * 30 - 7, 49, cx + sx * 30 + 7, 63], fill=(196, 146, 48, 255), outline=(92, 58, 14, 255), width=2)
dd.line([(cx - 24, 55), (cx + 24, 55)], fill=(244, 214, 120, 255), width=2)
dd.rounded_rectangle([cx - 7, 14, cx + 7, 53], radius=4, fill=(62, 34, 20, 255), outline=(28, 14, 8, 255), width=2)
for gy2 in range(18, 52, 6):
    dd.line([(cx - 6, gy2), (cx + 6, gy2 + 3)], fill=(96, 58, 34, 255), width=2)
dd.ellipse([cx - 11, 0, cx + 11, 20], fill=(186, 136, 44, 255), outline=(92, 58, 14, 255), width=2)
dd.ellipse([cx - 6, 4, cx + 6, 16], fill=(170, 18, 22, 255), outline=(70, 6, 8, 255), width=1)
dd.ellipse([cx - 3, 6, cx + 1, 10], fill=(255, 140, 130, 255))
dag = dag.filter(ImageFilter.GaussianBlur(0.4))
# the blade goes into the paper a little below its top edge: cut it off there
DY = TOP - 52                              # where the dagger image sits
cut_at = TOP + 38 - DY
da = np.asarray(dag, np.float32).copy()
da[cut_at:, :, 3] = 0
dag = Image.fromarray(da.astype(np.uint8), 'RGBA')
sh = Image.new('RGBA', dag.size, (0, 0, 0, 0))
sh.putalpha(dag.split()[3].point(lambda v: int(v * 0.45)).filter(ImageFilter.GaussianBlur(3)))
poster.alpha_composite(sh, (7, DY + 9))
wound = Image.new('RGBA', (PW, PH), (0, 0, 0, 0))
wd2 = ImageDraw.Draw(wound)
wd2.ellipse([cx - 9, TOP + 34, cx + 9, TOP + 42], fill=(30, 16, 8, 230))
wd2.arc([cx - 12, TOP + 31, cx + 12, TOP + 45], 200, 340, fill=(250, 232, 190, 200), width=2)
poster.alpha_composite(wound.filter(ImageFilter.GaussianBlur(0.6)))
poster.alpha_composite(dag, (0, DY))

tex = Image.new('RGBA', (512, 512), (0, 0, 0, 0))
tex.paste(poster, (0, 0))
tex.save(os.path.join(OUT, 'poster.tga'), compression='tga_rle')

# =================================================================================================
# The portrait overlay (64x64): the class icon looks like an old photograph under it
# =================================================================================================
S = 64
py, px = np.mgrid[0:S, 0:S].astype(np.float32)
r = np.sqrt(((px - S / 2) / (S / 2)) ** 2 + ((py - S / 2) / (S / 2)) ** 2)
vig = np.clip((r - 0.45) / 0.75, 0, 1) ** 1.4 * 200
im = Image.new('L', (S, S), 0)
sd = ImageDraw.Draw(im)
for _ in range(7):
    x0 = rng.uniform(0, S)
    sd.line([(x0, 0), (x0 + rng.uniform(-6, 6), S)], fill=int(rng.uniform(40, 90)), width=1)
for _ in range(30):
    x0, y0 = rng.uniform(0, S, 2)
    sd.point((x0, y0), fill=int(rng.uniform(60, 140)))
scr = np.asarray(im, np.float32)
grain = (noise(S, S, 1, 101) - 0.5) * 50
mix = (scr / 255)[..., None]
prgb = np.array([40, 24, 12], np.float32) * (1 - mix) + np.array([236, 214, 170], np.float32) * mix
palpha = np.maximum(np.clip(vig + np.maximum(grain, 0) * 0.5, 0, 230), scr * 0.9)
to_rgba(prgb, palpha).save(os.path.join(OUT, 'portrait.tga'), compression='tga_rle')

# =================================================================================================
# The CLAIMED stamp (256x128): red ink, uneven, a star either side
# =================================================================================================
SW, SH = 256, 128
st = Image.new('L', (SW * 2, SH * 2), 0)
sd = ImageDraw.Draw(st)
sd.rounded_rectangle([12, 26, SW * 2 - 13, SH * 2 - 27], radius=22, outline=255, width=12)
sd.rounded_rectangle([30, 44, SW * 2 - 31, SH * 2 - 45], radius=12, outline=255, width=4)
stencil = font('BlackOpsOne.ttf', 86)
w = sd.textlength('CLAIMED', font=stencil)
sd.text(((SW * 2 - w) / 2, 76), 'CLAIMED', font=stencil, fill=255)
def star(cx, cy, ro, ri):
    pts = []
    for i in range(10):
        ang = -math.pi / 2 + i * math.pi / 5
        rr = ro if i % 2 == 0 else ri
        pts.append((cx + rr * math.cos(ang), cy + rr * math.sin(ang)))
    sd.polygon(pts, fill=255)
star(50, SH, 12, 5)
star(SW * 2 - 50, SH, 12, 5)
st = st.resize((SW, SH), Image.LANCZOS)
m = np.asarray(st, np.float32) / 255
pressure = 0.8 + 0.35 * fbm(SW, SH, 111, (64, 32, 16)) - 0.18 * (np.mgrid[0:SH, 0:SW][1] / SW)
skip = fbm(SW, SH, 121, (8, 4, 2, 1))
m *= np.clip((skip - 0.2) * 3.4, 0, 1) ** 0.7 * np.clip(pressure, 0, 1)
bleed = np.asarray(Image.fromarray((m * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(1.2)), np.float32) / 255
m = np.maximum(m, bleed * 0.35)
stamp = np.zeros((SH, SW, 4), np.uint8)
stamp[..., 0], stamp[..., 1], stamp[..., 2] = 190, 24, 20
stamp[..., 3] = np.clip(m * 255, 0, 255).astype(np.uint8)
Image.fromarray(stamp, 'RGBA').save(os.path.join(OUT, 'stamp.tga'), compression='tga_rle')

# =================================================================================================
# The coin (64x64): gold, a raised rim and beads, the chilli struck in the middle, a shine
# =================================================================================================
C, SS = 64, 4
big = C * SS
cy, cx = np.mgrid[0:big, 0:big].astype(np.float32)
rr = np.sqrt((cx - big / 2) ** 2 + (cy - big / 2) ** 2) / (big / 2)
disc = np.clip((0.97 - rr) * big / 4, 0, 1)
lit = 0.5 + 0.5 * (-(cx - big / 2) * 0.6 - (cy - big / 2) * 0.8) / (big / 2)
gold_hi, gold_lo = np.array([255, 228, 124], np.float32), np.array([160, 98, 16], np.float32)
face = gold_lo + (gold_hi - gold_lo) * np.clip(lit, 0, 1)[..., None]
rim = ((rr > 0.80) & (rr < 0.97)).astype(np.float32)
rim_col = gold_lo + (gold_hi - gold_lo) * np.clip(1 - lit, 0, 1)[..., None]
face = face * (1 - rim[..., None]) + rim_col * rim[..., None]
beads = np.zeros_like(rr)
for i in range(28):
    ang = i / 28 * 2 * math.pi
    bx, by = big / 2 + math.cos(ang) * big / 2 * 0.72, big / 2 + math.sin(ang) * big / 2 * 0.72
    beads = np.maximum(beads, np.clip(1 - np.sqrt((cx - bx) ** 2 + (cy - by) ** 2) / (big * 0.022), 0, 1))
face = face * (1 - 0.35 * beads[..., None]) + gold_hi * (0.35 * beads[..., None])
chilli = Image.open(os.path.join(ROOT, 'Chilli.tga')).convert('RGBA').split()[3]
cs = int(big * 0.56)
chilli = chilli.resize((cs, cs), Image.LANCZOS)
cm = Image.new('L', (big, big), 0)
cm.paste(chilli, ((big - cs) // 2, (big - cs) // 2))
cma = np.asarray(cm, np.float32) / 255
lo_edge = np.clip(np.roll(np.roll(cma, 6, 0), 6, 1) - cma, 0, 1)
hi_edge = np.clip(np.roll(np.roll(cma, -6, 0), -6, 1) - cma, 0, 1)
face = face * (1 - 0.5 * lo_edge[..., None]) + gold_hi * (0.6 * hi_edge[..., None])
face = face * (1 - 0.14 * cma[..., None])
shine = np.clip(1 - np.abs((cx - cy) / big + 0.32) / 0.08, 0, 1) * (rr < 0.9)
face = face + (255 - face) * (0.55 * shine[..., None])
to_rgba(face, disc * 255).resize((C, C), Image.LANCZOS).save(os.path.join(OUT, 'coin.tga'), compression='tga_rle')

# =================================================================================================
# The rays (256x256): soft gold beams from the middle, for an additive glow
# =================================================================================================
RS = 256
ry, rx = np.mgrid[0:RS, 0:RS].astype(np.float32)
ang = np.arctan2(ry - RS / 2, rx - RS / 2)
rad = np.sqrt((rx - RS / 2) ** 2 + (ry - RS / 2) ** 2) / (RS / 2)
beams = (0.5 + 0.5 * np.cos(ang * 14)) ** 6 * 0.8 + (0.5 + 0.5 * np.cos(ang * 9 + 1.3)) ** 10 * 0.5
glow = np.clip(beams * np.clip(1 - rad, 0, 1) ** 1.6 + np.exp(-(rad / 0.28) ** 2) * 0.9, 0, 1)
to_rgba(np.dstack([glow * 255, glow * 196, glow * 90]), glow * 255).save(os.path.join(OUT, 'rays.tga'), compression='tga_rle')
print('wrote poster, portrait, stamp, coin and rays in', OUT)
