# Spicy Kill Streaks: draws the Enemy radar's "Sonar" alert sounds (Media/Radar/sonar.ogg at ~420 Hz,
# sonar-high.ogg at ~640 Hz): a
# submarine sonar ping. A low, round tone with a soft attack that rings out briefly in a watery
# echo. Soft on purpose (well under the voices). Synthesised from scratch
# (no samples). Needs Python 3, numpy and ffmpeg:
#   python3 tools/radar/sonar.py SpicyKillStreaks/Media/Radar
import numpy as np, wave, subprocess, sys, os
OUT = sys.argv[1] if len(sys.argv) > 1 else '.'
os.makedirs(OUT, exist_ok=True); os.chdir(OUT)
SR = 44100
D = 1.1
N = int(SR * D)

def lp(x, c):
    a = np.exp(-2 * np.pi * c / SR); y = np.empty_like(x); p = 0.
    for i in range(len(x)): p = (1 - a) * x[i] + a * p; y[i] = p
    return y

def ping(f, dur, decay):
    # a round sine with a touch of its octave, a soft attack and a long ring; the pitch sags
    # very slightly as it rings (the "underwater" bend)
    t = np.arange(int(SR * dur)) / SR
    f_t = f * (1 - .012 * (1 - np.exp(-t * 3)))
    ph = 2 * np.pi * np.cumsum(f_t) / SR
    s = np.sin(ph) + .12 * np.sin(2 * ph) * np.exp(-t * 6)
    env = np.exp(-t * decay)
    n = int(SR * .012); env[:n] *= np.linspace(0, 1, n) ** 2
    m = int(SR * .2); env[-m:] *= np.linspace(1, 0, m) ** 2   # (no click where it's cut off)
    return s * env

def echo(x, delays, gains):
    y = x.copy()
    for d, g in zip(delays, gains):
        i = int(SR * d); y[i:] += g * x[:len(x) - i]
    return y

def place(b, s, at, gain):
    i = int(SR * at); b[i:i + len(s)] += gain * s[:len(b) - i]

def draw(freq, name):
    L = np.zeros(N); R = np.zeros(N)
    for ch, side in [(L, -1), (R, 1)]:
        place(ch, ping(freq, 1.0, 5.0), 0, 1.0)
        w = echo(ch.copy(), [.07 + side * .005, .13, .2 - side * .006], [.28, .17, .09])
        ch[:] = lp(w, 5200)                                    # watery: no hard top end
    x = np.stack([L, R], 1); x = np.tanh(1.1 * x / np.abs(x).max()); x = x / np.abs(x).max() * .95 * GAIN
    f = int(SR * .15); x[-f:] *= np.linspace(1, 0, f)[:, None]
    with wave.open(name + '.wav', 'wb') as w:
        w.setnchannels(2); w.setsampwidth(2); w.setframerate(SR); w.writeframes((x * 32767).astype(np.int16).tobytes())
    subprocess.run(['ffmpeg', '-nostdin', '-loglevel', 'error', '-y', '-i', name + '.wav', '-map_metadata', '-1',
                    '-c:a', 'libvorbis', '-q:a', '6', name + '.ogg'], check=True)
    os.remove(name + '.wav')

GAIN = .17  # as soft as Simmer: an alert you notice, not one that makes you jump
draw(420, 'sonar')
draw(640, 'sonar-high')
