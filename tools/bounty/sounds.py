# Spicy Kill Streaks: draws the bounty sounds (Media/Bounty/), synthesised from scratch (no samples):
#   claimed.ogg  an old cash register: the lever's clack, the drawer's thunk, a bright bell and
#                a spill of coins (a bounty claimed)
#   wanted.ogg   a spaghetti-western sting: a low twanged string and a whistle that falls and
#                bends back up (a wanted player nearby, a new poster)
# Needs Python 3, numpy and ffmpeg:
#   python3 tools/bounty/sounds.py SpicyKillStreaks/Media/Bounty
import numpy as np, wave, subprocess, sys, os
OUT = sys.argv[1] if len(sys.argv) > 1 else '.'
os.makedirs(OUT, exist_ok=True); os.chdir(OUT)
SR = 44100
rng = np.random.default_rng(31)

def env(n, attack, decay):
    t = np.arange(n) / SR
    return np.minimum(1, t / max(attack, 1e-4)) * np.exp(-t / decay)

def lp(x, c):
    a = np.exp(-2 * np.pi * c / SR); y = np.empty_like(x); p = 0.
    for i in range(len(x)): p = (1 - a) * x[i] + a * p; y[i] = p
    return y

def hp(x, c): return x - lp(x, c)

def place(buf, sig, at, pan=0.):
    i = int(at * SR); j = min(len(buf), i + len(sig))
    l, r = np.cos((pan + 1) * np.pi / 4), np.sin((pan + 1) * np.pi / 4)
    buf[i:j, 0] += sig[:j - i] * l * 1.414
    buf[i:j, 1] += sig[:j - i] * r * 1.414

def bell(f, dur, amp):
    # a struck bell: inharmonic partials, the high ones dying first
    n = int(SR * dur); t = np.arange(n) / SR
    out = np.zeros(n)
    for ratio, a, dec in ((1, 1, .9), (2.76, .55, .45), (5.40, .32, .22), (8.93, .18, .12), (.5, .25, 1.2)):
        if f * ratio > 15000: continue # (above that it would fold back down)
        out += a * np.sin(2 * np.pi * f * ratio * t + rng.uniform(0, 6.28)) * np.exp(-t / dec)
    return amp * out * np.minimum(1, t / .002) * np.clip((dur - t) / .4, 0, 1)

def ping(f, amp):
    # a coin: a short, high, slightly detuned metal ring
    n = int(SR * .25); t = np.arange(n) / SR
    s = sum(a * np.sin(2 * np.pi * f * r * t) * np.exp(-t / d) for r, a, d in ((1, 1, .05), (1.52, .6, .035), (2.31, .4, .02)) if f * r < 19000)
    return amp * s * np.minimum(1, t / .0008)

def write(name, x, gain):
    x = np.tanh(1.2 * x / np.abs(x).max()); x = x / np.abs(x).max() * .95 * gain
    f = int(SR * .05); x[-f:] *= np.linspace(1, 0, f)[:, None]
    with wave.open(name + '.wav', 'wb') as w:
        w.setnchannels(2); w.setsampwidth(2); w.setframerate(SR); w.writeframes((x * 32767).astype(np.int16).tobytes())
    subprocess.run(['ffmpeg', '-nostdin', '-loglevel', 'error', '-y', '-i', name + '.wav', '-map_metadata', '-1',
                    '-c:a', 'libvorbis', '-q:a', '6', name + '.ogg'], check=True)
    os.remove(name + '.wav')

# --- claimed: ka-CHING --------------------------------------------------------------------------
buf = np.zeros((int(SR * 2.3), 2))
# the lever: two dry clacks
for at, f in ((0.0, 2400), (0.045, 1700)):
    n = int(SR * .03)
    click = hp(rng.standard_normal(n), f) * env(n, .0005, .006)
    place(buf, click * .8, at)
# the drawer: a wooden thunk, a little rattle
n = int(SR * .18); t = np.arange(n) / SR
thunk = np.sin(2 * np.pi * (95 + 60 * np.exp(-t / .02)) * t) * env(n, .001, .05)
thunk += .3 * lp(rng.standard_normal(n), 700) * env(n, .001, .03)
place(buf, thunk * .9, 0.09)
# the bell: CHING (two bells a fifth apart, a hair apart in time)
place(buf, bell(2093, 2.1, .9), 0.11, -.15)
place(buf, bell(3136, 1.8, .45), 0.118, .2)
# the coins: a spill that thins out
at = 0.2
while at < 1.15:
    place(buf, ping(rng.uniform(4200, 7800), rng.uniform(.12, .32) * (1.25 - at)), at, rng.uniform(-.7, .7))
    at += rng.exponential(.03) + .008 + at * .03
write('claimed', buf, .8)

# --- wanted: twang and whistle ------------------------------------------------------------------
D = 1.55
buf = np.zeros((int(SR * D), 2))
# a low string, plucked: its harmonics, the high ones dying first, bent down a touch as it rings
def pluck(f, dur, amp, bright=.5):
    n = int(SR * dur); t = np.arange(n) / SR
    bend = 1 - .012 * (t / dur)
    ph = 2 * np.pi * np.cumsum(f * bend) / SR
    out = np.zeros(n)
    for h in range(1, 18):
        if f * h > 9000: break
        a = (1 / h ** (1.6 - bright)) * np.sin(h * np.pi * .23) # plucked near the end of the string
        out += a * np.sin(h * ph) * np.exp(-t * (1.2 + .55 * h * h / (1 + bright * 4)))
    return amp * out * np.minimum(1, t / .002)
place(buf, pluck(82.4, 1.5, .9, .55), 0.0, -.2)
place(buf, pluck(123.5, 1.2, .35, .6), 0.01, .2)
# the whistle: falls a fourth, then bends back up, with vibrato coming in
n = int(SR * 1.25); t = np.arange(n) / SR
pitch = np.where(t < .32, 1568 * (1 - .25 * (t / .32) ** 1.3), 1176 * (1 + .06 * np.clip((t - .55) / .5, 0, 1) ** 2))
vib = 1 + .012 * np.sin(2 * np.pi * 6 * t) * np.clip((t - .35) / .3, 0, 1)
ph = 2 * np.pi * np.cumsum(pitch * vib) / SR
amp = np.minimum(1, t / .05) * np.clip(1 - (t - .95) / .3, 0, 1) * (1 - .25 * np.exp(-((t - .33) / .05) ** 2))
whistle = (np.sin(ph) + .08 * np.sin(2 * ph)) * amp + .05 * lp(rng.standard_normal(n), 3000) * amp
place(buf, whistle * .5, 0.12, .1)
write('wanted', buf, .55)
print('wrote claimed.ogg and wanted.ogg in', os.getcwd())
