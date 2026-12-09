# Spicy Kill Streaks: draws the "Synth" stinger set (levels 1-5, Media/Stingers/synth/).
# Synthesised from scratch (no samples). Needs Python 3, numpy and ffmpeg:
#   python3 tools/stingers/synth.py SpicyKillStreaks/Media/Stingers/synth
import numpy as np, wave, subprocess, sys, os
OUT = sys.argv[1] if len(sys.argv) > 1 else '.'
os.makedirs(OUT, exist_ok=True); os.chdir(OUT)
SR=44100; rng=np.random.default_rng(11)
def T(d): return np.arange(int(SR*d))/SR
def lp(x,c):
    a=np.exp(-2*np.pi*c/SR); y=np.empty_like(x); p=0.
    for i in range(len(x)): p=(1-a)*x[i]+a*p; y[i]=p
    return y
def hp(x,c): return x-lp(x,c)
def comb(x,D,g):
    y=x.copy()
    for k in range(D,len(y),D): y[k:k+D]+=g*y[k-D:k-D+len(y[k:k+D])]
    return y
def allpass(x,D,g):
    y=np.zeros_like(x); xd=np.concatenate([np.zeros(D),x])[:len(x)]
    y[:]=-g*x+xd
    for k in range(D,len(y),D): y[k:k+D]+=g*y[k-D:k-D+len(y[k:k+D])]
    return y
def reverb(x,seed):
    r=np.random.default_rng(seed); out=np.zeros_like(x)
    for D in [1557,1617,1491,1422,1277,1356]:
        D+=int(r.integers(-40,40)); out+=comb(x,D,0.80)
    out/=6
    for D in [225,556,441]: out=allpass(out,D+int(r.integers(-15,15)),0.5)
    return lp(out,6500)
def ex(d,k,a=.004):
    e=np.exp(-k*T(d)); n=int(SR*a); e[:n]*=np.linspace(0,1,n); return e
def voice(f,d,k,det):
    # bright synth-bell: detuned saw-ish stack + FM sparkle
    t=T(d); s=np.zeros(len(t))
    for h in range(1,9): s+=np.sin(2*np.pi*f*h*(1+det)*t)/h*np.exp(-k*h*.35*t)
    s+=.25*np.sin(2*np.pi*f*4*t+1.5*np.sin(2*np.pi*f*7*t))*np.exp(-k*2.5*t)
    return s*ex(d,k)
def chord(root,d,k,side):
    ratios=[1,1.25,1.5,2,2.5,3,4]; amps=[.8,.6,.6,.7,.45,.4,.3]
    s=np.zeros(int(SR*d))
    for r,a in zip(ratios,amps): s+=a*voice(root*r,d,k,side*.0025*(r%2+.5))
    return s
def kick(d=.5):
    t=T(d); f=42+110*np.exp(-t*28); s=np.sin(2*np.pi*np.cumsum(f)/SR)*np.exp(-t*7)
    s[:int(SR*.004)]*=np.linspace(0,1,int(SR*.004)); return s
def shimmer(d,k,seed):
    n=np.random.default_rng(seed).standard_normal(int(SR*d)); return hp(n,5000)*ex(d,k,.002)
def place(b,s,at): i=int(SR*at); b[i:i+len(s)]+=s[:len(b)-i]
def hit(L,R,root,at,dur,k,big=1.0):
    for ch,side,seed in [(L,-1,1),(R,1,2)]:
        place(ch,big*1.3*kick(),at)
        place(ch,big*.55*hp(np.random.default_rng(seed+int(root)).standard_normal(int(SR*.06)),1500)*ex(.06,60,.001),at)
        place(ch,.12*lp(shimmer(min(dur,1.2),k*2.2,seed+7),9000),at)
        place(ch,.5*chord(root,dur,k,side),at+.008)
# 25% softer than the announcer voices (the voices peak near full scale)
GAIN=.75

def render(L,R,name,wet=.35):
    out=[]
    for ch,seed in [(L,3),(R,4)]: out.append(ch+wet*reverb(ch,seed))
    x=np.stack(out,1); x=np.tanh(1.3*x/np.abs(x).max()); x=x/np.abs(x).max()*.95*GAIN
    f=int(SR*.05); x[-f:]*=np.linspace(1,0,f)[:,None]
    with wave.open(name+'.wav','wb') as w:
        w.setnchannels(2); w.setsampwidth(2); w.setframerate(SR); w.writeframes((x*32767).astype(np.int16).tobytes())
    subprocess.run(['ffmpeg','-nostdin','-loglevel','error','-y','-i',name+'.wav','-map_metadata','-1','-c:a','libvorbis','-q:a','6',name+'.ogg'],check=True)
    os.remove(name+'.wav')

def power(root,d,k,side):
    t=T(d); s=np.zeros(len(t))
    for r,a in [(1,1),(1.5,.8),(2,.7),(3,.35),(.5,.6)]:
        f=root*r*(1+side*.003)
        for h in range(1,14): s+=a*np.sin(2*np.pi*f*h*t)/h*np.exp(-k*(1+h*.25)*t)
    s=np.tanh(2.2*s/np.abs(s).max())
    return s*ex(d,k,.002)
def punchhit(L,R,root,at,dur,k,big=1.0):
    for ch,side,seed in [(L,-1,1),(R,1,2)]:
        t=T(.45); f=50+180*np.exp(-t*40); kk=np.sin(2*np.pi*np.cumsum(f)/SR)*np.exp(-t*9)
        place(ch,big*1.6*kk,at)
        click=hp(np.random.default_rng(seed).standard_normal(int(SR*.008)),3000)*ex(.008,300,.0002)
        place(ch,big*.9*click,at)
        sn=lp(hp(np.random.default_rng(seed+5).standard_normal(int(SR*.14)),900),5000)*ex(.14,28,.001)
        place(ch,big*.7*sn,at+.003)
        place(ch,.45*power(root,dur,k,side),at+.004)
NOTE={'A':110.0,'B':123.47,'C#':138.59,'D':146.83,'E':164.81,'F#':185.0}
for lvl,n in enumerate(['A','B','C#','D'],1):
    d=1.9; L=np.zeros(int(SR*d)); R=np.zeros(int(SR*d))
    punchhit(L,R,NOTE[n]*2,0,1.7,2.3); render(L,R,str(lvl),.15)
d=3.6; L=np.zeros(int(SR*d)); R=np.zeros(int(SR*d))
punchhit(L,R,NOTE['C#']*2,0,.25,6,.9); punchhit(L,R,NOTE['D']*2,.14,.25,6,.9); punchhit(L,R,NOTE['E']*2,.28,.3,6,.9)
punchhit(L,R,NOTE['E']*2,.5,3.0,1.2,1.25)
render(L,R,'5',.2)
