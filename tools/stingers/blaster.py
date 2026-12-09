# Spicy Kill Streaks: draws the "Blaster" stinger set (levels 1-5, Media/Stingers/blaster/).
# Synthesised from scratch (no samples). Needs Python 3, numpy and ffmpeg:
#   python3 tools/stingers/blaster.py SpicyKillStreaks/Media/Stingers/blaster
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

def lpsweep(x,c0,c1,k):
    y=np.empty_like(x); p=0.
    cs=c1+(c0-c1)*np.exp(-k*np.arange(len(x))/SR); a=np.exp(-2*np.pi*cs/SR)
    for i in range(len(x)): p=(1-a[i])*x[i]+a[i]*p; y[i]=p
    return y
def boom(d,seed,k=2.2):
    r=np.random.default_rng(seed); n=r.standard_normal(int(SR*d))
    n=lpsweep(n,3000,380,7)*ex(d,k,.001); return n/np.abs(n).max()
def sub(d,f0=95,f1=32,k=2.0):
    t=T(d); f=f1+(f0-f1)*np.exp(-t*12); return np.sin(2*np.pi*np.cumsum(f)/SR)*ex(d,k,.002)
def crackle(d,seed,rate=60):
    r=np.random.default_rng(seed); s=np.zeros(int(SR*d))
    for i in r.integers(0,len(s)-400,int(rate*d)): s[i:i+300]+=r.uniform(.2,1)*r.standard_normal(300)*np.exp(-np.arange(300)/40)
    return hp(s,1500)*np.exp(-1.6*T(d))
def growl(root,d,k,side):
    t=T(d); s=np.zeros(len(t))
    for r,a in [(1,1),(1.5,.6),(2,.5),(1.007,.8)]:
        f=root*r*(1+side*.004)
        ph=2*np.pi*f*t+.4*np.sin(2*np.pi*5.5*t)
        s+=a*(2*((ph/(2*np.pi))%1)-1)
    s=np.tanh(3*s/np.abs(s).max()); s=lp(s,1100)
    return s*ex(d,k,.01)
def ring(f,d,k):
    t=T(d); s=np.zeros(len(t))
    for r,a in [(1,1),(2.41,.5),(3.9,.3)]: s+=a*np.sin(2*np.pi*f*r*t)
    return s*ex(d,k,.03)
def heavyhit(L,R,root,at,dur,k,big=1.0):
    for ch,side,seed in [(L,-1,1),(R,1,2)]:
        place(ch,big*1.0*sub(min(dur,1.6),k=2.0+k*.3),at)
        place(ch,big*1.0*boom(dur,seed+int(root),k),at)
        place(ch,big*.1*lp(crackle(dur,seed+9),5000),at+.05)
        place(ch,1.4*growl(root,dur,k*.9,side),at+.01)
        place(ch,.22*ring(root*8,dur,k*.8),at+.06)

def pew(d,f0,f1,k,seed):
    t=T(d); f=f1+(f0-f1)*np.exp(-t*k)
    ph=2*np.pi*np.cumsum(f)/SR
    s=np.sin(ph+.8*np.sin(2*ph))+.35*np.sign(np.sin(ph))*.5   # bright, slightly square
    return s*ex(d,30,.0008)
def slap(x,ms,fb,n=5):
    D=int(SR*ms/1000); y=x.copy(); g=1.
    for i in range(1,n+1):
        g*=fb; y[D*i:]+=g*x[:len(x)-D*i]
    return y
def tone(f,d,k,side):
    t=T(d); s=np.zeros(len(t))
    for r,a in [(1,1),(2,.5),(1.5,.3)]:
        ph=f*r*(1+side*.003)*t; s+=a*(2*(ph%1)-1)
    return lp(s,1400)*ex(d,k,.006)
def punchk(d=.3):
    t=T(d); f=55+260*np.exp(-t*60); return np.sin(2*np.pi*np.cumsum(f)/SR)*np.exp(-t*14)
def crack(d,seed):
    n=np.random.default_rng(seed).standard_normal(int(SR*d)); return lp(hp(n,900),9000)*ex(d,55,.0003)
def thwack(d=.09):
    t=T(d); f=140+500*np.exp(-t*90); return np.tanh(3*np.sin(2*np.pi*np.cumsum(f)/SR))*np.exp(-t*40)
def laserhit(L,R,f,at,dur,k,big=1.0,top=950):
    for ch,side,seed in [(L,-1,1),(R,1,2)]:
        place(ch,big*1.6*punchk(),at)
        place(ch,big*1.1*crack(.07,seed+3),at)
        place(ch,big*.9*thwack(),at)
        place(ch,big*1.8*sub(min(dur,2.0),f0=120,f1=38,k=1.4),at)
        place(ch,big*1.1*lp(boom(min(dur,2.4),seed+int(f),k*1.0),1200),at)
        z=pew(.16,top*(1+side*.01),f*1.5,55,seed)
        place(ch,2.3*slap(np.concatenate([z,np.zeros(int(SR*.4))]),45+side*6,.55),at)
        place(ch,.7*tone(f,dur,k,side),at+.03)
        place(ch,.25*tone(f*4,dur*.6,k*1.6,side),at+.03)
NOTE={'F':174.6,'G':196.0,'A':220.0,'B':246.9,'C':261.6,'D':293.7}
for lvl,n in enumerate(['F','G','A','B'],1):
    d=3.0; L=np.zeros(int(SR*d)); R=np.zeros(int(SR*d))
    laserhit(L,R,NOTE[n],0,2.9,1.8,top=850+lvl*50); render(L,R,str(lvl),.25)
d=5.8; L=np.zeros(int(SR*d)); R=np.zeros(int(SR*d))
for i,n in enumerate(['A','B','C']): laserhit(L,R,NOTE[n],i*.13,.3,6,.8,top=1100)
laserhit(L,R,NOTE['D'],.5,5.2,.8,1.3,top=1300); laserhit(L,R,NOTE['D']/2,.5,5.2,.8,.6,top=650)
render(L,R,'5',.3)
