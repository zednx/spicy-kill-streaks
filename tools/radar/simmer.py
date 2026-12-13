# Spicy Kill Streaks: draws the Enemy radar's own alert sound, "Simmer" (Media/Radar/simmer.ogg):
# heat coming up. A warm chord swells in slowly, leaning up in pitch and opening up (brighter) as
# it comes, with a faint breath of air over it, then glows out. Soft on purpose (well under the
# voices). Synthesised from scratch (no samples). Needs Python 3, numpy and ffmpeg:
#   python3 tools/radar/simmer.py SpicyKillStreaks/Media/Radar
import numpy as np, wave, subprocess, sys, os
OUT = sys.argv[1] if len(sys.argv) > 1 else '.'
os.makedirs(OUT, exist_ok=True); os.chdir(OUT)
SR = 44100; rng = np.random.default_rng(23)
D = 1.7
N = int(SR * D)
t = np.arange(N) / SR

def lp(x, c):
    # one-pole low-pass; c may be an array (a moving cutoff)
    c = np.broadcast_to(c, x.shape)
    a = np.exp(-2 * np.pi * c / SR); y = np.empty_like(x); p = 0.
    for i in range(len(x)): p = (1 - a[i]) * x[i] + a[i] * p; y[i] = p
    return y

def saw(f_t, phase):
    # a soft saw: a few harmonics, falling off fast (warm, not buzzy)
    ph = 2 * np.pi * np.cumsum(f_t) / SR + phase
    return sum(np.sin(h * ph) / h ** 1.4 for h in range(1, 7))

# the rise: slow in, the pitch leaning up a little, the tone opening up
rise = np.clip(t / 1.05, 0, 1)
swell = rise ** 2.2 * np.exp(-np.clip(t - 1.05, 0, None) * 4.2)
bend = 1 + .045 * (rise ** 1.5)
cut = 250 + 2300 * rise ** 1.8
vib = 1 + .003 * np.sin(2 * np.pi * 5.2 * t) * rise

L = np.zeros(N); R = np.zeros(N)
CHORD = [(146.83, .55), (220.0, .45), (293.66, .40), (440.0, .22)] # D3, A3, D4, A4: open fifths
for ch, side in [(L, -1), (R, 1)]:
    pad = np.zeros(N)
    for f, a in CHORD:
        for det in (-1, 1):
            pad += a * saw(f * bend * vib * (1 + side * det * .0035), rng.uniform(0, 6.28))
    pad = lp(lp(pad, cut), cut)
    # a faint breath of air over it, opening with the rest (heat haze)
    air = lp(rng.standard_normal(N), 900 + 3000 * rise) - lp(rng.standard_normal(N), 400)
    ch += pad * swell + .05 * air * swell

GAIN = .24  # softer than the stingers (.75): an alert you notice, not one that makes you jump
x = np.stack([L, R], 1); x = np.tanh(1.1 * x / np.abs(x).max()); x = x / np.abs(x).max() * .95 * GAIN
f = int(SR * .1); x[-f:] *= np.linspace(1, 0, f)[:, None]
with wave.open('simmer.wav', 'wb') as w:
    w.setnchannels(2); w.setsampwidth(2); w.setframerate(SR); w.writeframes((x * 32767).astype(np.int16).tobytes())
subprocess.run(['ffmpeg', '-nostdin', '-loglevel', 'error', '-y', '-i', 'simmer.wav', '-map_metadata', '-1',
                '-c:a', 'libvorbis', '-q:a', '6', 'simmer.ogg'], check=True)
os.remove('simmer.wav')
