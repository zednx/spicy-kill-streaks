# Spicy Kill Streaks: draws the Enemy radar's own alert sound, "Simmer" (Media/Radar/simmer.ogg):
# a pot coming up to a simmer. Bubbles that start sparse and quicken, over a warm swell that
# rises in pitch and glows out. Soft on purpose (well under the voices). Synthesised from scratch
# (no samples). Needs Python 3, numpy and ffmpeg:
#   python3 tools/radar/simmer.py SpicyKillStreaks/Media/Radar
import numpy as np, wave, subprocess, sys, os
OUT = sys.argv[1] if len(sys.argv) > 1 else '.'
os.makedirs(OUT, exist_ok=True); os.chdir(OUT)
SR = 44100; rng = np.random.default_rng(23)
D = 1.6
N = int(SR * D)
t = np.arange(N) / SR

def lp(x, c):
    # one-pole low-pass; c may be an array (a moving cutoff)
    c = np.broadcast_to(c, x.shape)
    a = np.exp(-2 * np.pi * c / SR); y = np.empty_like(x); p = 0.
    for i in range(len(x)): p = (1 - a[i]) * x[i] + a[i] * p; y[i] = p
    return y

def bubble(f0, dur, rise):
    # a bubble: a sine whose pitch glides up as it pops, with a fast decay
    tt = np.arange(int(SR * dur)) / SR
    f = f0 * (1 + rise * tt / dur)
    s = np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-tt * (9 / dur))
    n = int(SR * .002); s[:n] *= np.linspace(0, 1, n)
    return s

def place(b, s, at, gain):
    i = int(SR * at)
    if i >= len(b): return
    b[i:i + len(s)] += gain * s[:len(b) - i]

# the swell: shaped noise, its cutoff rising, coming in then easing off
env = np.clip(t / .9, 0, 1) ** 1.6 * np.clip((D - t) / .5, 0, 1)
noise = rng.standard_normal(N)
cut = 180 + 700 * np.clip(t / 1.1, 0, 1)
swell = lp(lp(lp(noise, cut), cut), cut) * env
swell /= np.abs(swell).max()

# the warm tone underneath: a soft fifth that leans up as it comes in
tone = np.zeros(N)
for f, a in [(220.0, .5), (330.0, .32), (440.0, .14)]:
    f_t = f * (1 + .06 * np.clip(t / 1.0, 0, 1))
    tone += a * np.sin(2 * np.pi * np.cumsum(f_t) / SR)
tone *= np.clip((t - .25) / .8, 0, 1) ** 2 * np.exp(-np.clip(t - 1.05, 0, None) * 4.5)

L = np.zeros(N); R = np.zeros(N)
for ch, side in [(L, -1), (R, 1)]:
    ch += .10 * swell + .24 * tone
    # bubbles: sparse at first, quicker as it comes up to the simmer
    at = .05
    while at < 1.25:
        gap = .16 - .12 * (at / 1.25) + rng.uniform(-.02, .02)
        f0 = rng.uniform(380, 900) * (1 + .5 * at)
        g = .25 + .45 * min(1, at / 1.0)
        pan = .7 + .3 * rng.random() if (rng.random() < .5) == (side < 0) else .45
        place(ch, bubble(f0, rng.uniform(.025, .05), rng.uniform(.6, 1.4)), at, g * pan)
        at += max(.035, gap)

GAIN = .3  # softer than the stingers (.75): an alert you notice, not one that makes you jump
x = np.stack([L, R], 1); x = np.tanh(1.2 * x / np.abs(x).max()); x = x / np.abs(x).max() * .95 * GAIN
f = int(SR * .08); x[-f:] *= np.linspace(1, 0, f)[:, None]
with wave.open('simmer.wav', 'wb') as w:
    w.setnchannels(2); w.setsampwidth(2); w.setframerate(SR); w.writeframes((x * 32767).astype(np.int16).tobytes())
subprocess.run(['ffmpeg', '-nostdin', '-loglevel', 'error', '-y', '-i', 'simmer.wav', '-map_metadata', '-1',
                '-c:a', 'libvorbis', '-q:a', '6', 'simmer.ogg'], check=True)
os.remove('simmer.wav')
