# Spicy Kill Streaks: draws the heat meter's "ON FIRE!" sound (Media/Heat/ignite.ogg) and its
# quieter copy for a friend catching fire (ignite-quiet.ogg, 75%, like sounds/quiet/).
# A whoosh of air rushing up into a flame, a deep thump as it catches, then the roar settling
# into crackles and a sizzle. Synthesised from scratch (no samples). Needs Python 3, numpy and ffmpeg:
#   python3 tools/heat/ignite.py SpicyKillStreaks/Media/Heat
import numpy as np, wave, subprocess, sys, os
OUT = sys.argv[1] if len(sys.argv) > 1 else '.'
os.makedirs(OUT, exist_ok=True); os.chdir(OUT)
SR = 44100; rng = np.random.default_rng(7)
D = 1.9
N = int(SR * D)
t = np.arange(N) / SR

def lp(x, c):
    # one-pole low-pass; c may be an array (a moving cutoff)
    c = np.broadcast_to(c, x.shape)
    a = np.exp(-2 * np.pi * c / SR); y = np.empty_like(x); p = 0.
    for i in range(len(x)): p = (1 - a[i]) * x[i] + a[i] * p; y[i] = p
    return y

def band(x, lo, hi): return lp(x, hi) - lp(x, lo)

CATCH = 0.34  # when the flame catches
def env(start, attack, decay):
    e = np.clip((t - start) / attack, 0, 1) ** 2
    return e * np.exp(-np.clip(t - start - attack, 0, None) * decay)

L, R = np.zeros(N), np.zeros(N)
# 1. The whoosh: air rushing up, the band sweeping higher, swelling into the catch
sweep = np.clip(t / CATCH, 0, 1)
for ch, seed in ((L, 1), (R, 2)):
    n = np.random.default_rng(seed).standard_normal(N)
    w = band(n, 200 + 900 * sweep ** 2, 700 + 4200 * sweep ** 1.5)
    ch += 1.1 * w * (sweep ** 2.4) * np.exp(-np.clip(t - CATCH, 0, None) * 9)
# 2. The thump as it catches: a low sine dropping in pitch, and a short burst of noise
f = 78 * np.exp(-np.clip(t - CATCH, 0, None) * 5) + 42
thump = np.sin(2 * np.pi * np.cumsum(f) / SR) * env(CATCH, 0.008, 7)
burst = lp(rng.standard_normal(N), 1800) * env(CATCH, 0.004, 22)
L += 1.3 * thump + 0.6 * burst; R += 1.3 * thump + 0.6 * burst
# 3. The roar: a low rumble of flame that settles down
for ch, seed in ((L, 3), (R, 4)):
    n = np.random.default_rng(seed).standard_normal(N)
    flick = 1 + 0.35 * lp(np.random.default_rng(seed + 10).standard_normal(N), 6) * 8
    ch += 0.75 * band(n, 60, 700) * env(CATCH - 0.03, 0.06, 2.1) * np.clip(flick, 0.3, 1.8)
# 4. Crackles: short snaps of wood and fat, thick at first, thinning out, each to one side
for _ in range(70):
    at = CATCH + 0.05 + rng.exponential(0.42)
    if at > D - 0.08: continue
    i, ln = int(at * SR), int(rng.uniform(0.0015, 0.006) * SR)
    snap = rng.standard_normal(ln) * np.exp(-np.arange(ln) / (ln / 4))
    snap = np.diff(np.concatenate([[0], snap]))  # brighter
    loud = rng.uniform(0.25, 0.9) * np.exp(-(at - CATCH) * 0.9)
    pan = rng.uniform(-1, 1)
    L[i:i + ln] += snap * loud * (1 - pan) * 0.8; R[i:i + ln] += snap * loud * (1 + pan) * 0.8
# 5. The sizzle: a hiss on top that fades with the roar
for ch, seed in ((L, 5), (R, 6)):
    n = np.random.default_rng(seed).standard_normal(N)
    ch += 0.12 * (n - lp(n, 5000)) * env(CATCH, 0.05, 1.6)

x = np.stack([L, R], 1)
x = np.tanh(1.3 * x / np.abs(x).max()); x = x / np.abs(x).max()
fade = int(SR * .25); x[-fade:] *= np.linspace(1, 0, fade)[:, None] ** 2
for name, gain in (('ignite', .75), ('ignite-quiet', .75 * .75)):  # (.75: the stingers' level)
    y = x * .95 * gain
    with wave.open(name + '.wav', 'wb') as w:
        w.setnchannels(2); w.setsampwidth(2); w.setframerate(SR); w.writeframes((y * 32767).astype(np.int16).tobytes())
    subprocess.run(['ffmpeg', '-nostdin', '-loglevel', 'error', '-y', '-i', name + '.wav', '-map_metadata', '-1',
                    '-c:a', 'libvorbis', '-q:a', '6', name + '.ogg'], check=True)
    os.remove(name + '.wav')
print('drew ignite.ogg and ignite-quiet.ogg')
