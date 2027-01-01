#!/usr/bin/env python3
"""Trim, level and treat every spoken line. python3 voices_finish.py <work folder>
raw/ in, dry/ (what the faces listen to) and audio/vo/ (what the player hears) out, with the same timing."""
import json,os,sys,subprocess,numpy as np,soundfile as sf,pyloudnorm as pl
from scipy.signal import butter,sosfiltfilt,fftconvolve
W=sys.argv[1]; ROOT=os.path.join(os.path.dirname(os.path.abspath(__file__)),".."); S=json.load(open(f"{ROOT}/story/script.json")); O=f"{ROOT}/audio/vo"; os.makedirs(O,exist_ok=True); os.makedirs(f"{W}/dry",exist_ok=True); R=48000
sos=lambda k,f,n=2: butter(n,np.array(f)/(R/2),k,output='sos')
def shift(x,semi):
    a,b=f"{W}/_a.wav",f"{W}/_b.wav"; sf.write(a,x,R); subprocess.run(["ffmpeg","-y","-loglevel","error","-i",a,"-af",f"rubberband=pitch={2**(semi/12)}:formant=shifted",b],check=True); y,_=sf.read(b); y=np.pad(y,(0,max(0,len(x)-len(y))))[:len(x)]; return y
def room(sec,bright,seed,pre=.012,density=1.0):
    r=np.random.default_rng(seed); n=int(sec*1.6*R); t=np.arange(n)/R; h=r.standard_normal((n,2))*np.exp(-t*6.9/sec)[:,None]; h=sosfiltfilt(sos('low',bright),h,axis=0); h=sosfiltfilt(sos('high',140),h,axis=0); h=np.concatenate([np.zeros((int(pre*R),2)),h]); return h/np.sqrt((h**2).sum(0))
def wet(x,h,mix,tail): y=np.pad(x,(0,int(tail*R))); return y[:,None]*(1-mix*.35)+np.stack([fftconvolve(y,h[:,c])[:len(y)] for c in (0,1)],1)*mix
H={"keeper":room(3.4,2600,1,.03),"heron":room(1.6,5200,2,.02),"archivist":room(2.6,3600,3,.025),"near":room(.35,5000,4,.006),"hall":room(1.8,4200,5,.02)}
def squash(x,th=.12,ratio=2.6,att=.006,rel=.12):
    e=np.abs(x); g=np.zeros_like(e); a,b=np.exp(-1/(att*R/32)),np.exp(-1/(rel*R/32)); m=0; k=e[:len(e)//32*32].reshape(-1,32).max(1); o=[]
    for v in k: m=v+(a if v>m else b)*(m-v); o.append(m)
    env=np.interp(np.arange(len(x)),np.arange(len(o))*32,o) if o else e; gain=np.where(env>th,(env/th)**(1/ratio-1),1); return x*gain
met=pl.Meter(R,block_size=.2)
def level(x,t):
    l=met.integrated_loudness(x); x=x*10**((t-l)/20) if np.isfinite(l) else x; p=np.abs(x).max(); return x*(.93/p) if p>.93 else x
bad=[]; total=0
for l in S["lines"].values():
    f=f"{W}/raw/{l['id']}.wav"; o=f"{O}/{l['id']}.ogg"
    if not os.path.exists(f) or (os.path.exists(o) and os.path.getmtime(o)>os.path.getmtime(f) and len(sys.argv)<3): continue
    x,sr=sf.read(f); x=x if x.ndim==1 else x.mean(1)
    if sr!=R: import librosa; x=librosa.resample(x,orig_sr=sr,target_sr=R)
    x=sosfiltfilt(sos('high',65),x); e=np.convolve(np.abs(x),np.ones(960)/960,'same'); on=np.where(e>max(.004,e.max()*.025))[0]
    if len(on)==0: bad.append(l['id']); continue
    x=x[max(0,on[0]-int(.06*R)):on[-1]+int(.22*R)]; n=len(x); k=int(.02*R); x[:k]*=np.linspace(0,1,k); k=int(.12*R); x[-k:]*=np.linspace(1,0,k)**2; x=level(squash(x/max(1e-6,np.abs(x).max())*.8),-19); sf.write(f"{W}/dry/{l['id']}.wav",x,R)
    who=l["who"]
    if who=="keeper": a=shift(x,-5); b=shift(x,-12); y=a*.8+b*.7+sosfiltfilt(sos('low',500),shift(x,-17))*.5; y=wet(y*(1+.18*np.sin(2*np.pi*4.3*np.arange(n)/R)),H["keeper"],.75,2.6)
    elif who=="heron": a=shift(x,-3); d=int(.017*R); y=a+np.pad(shift(x,4),(d,0))[:n]*.28; y=wet(np.tanh(y*1.6)/1.4,H["heron"],.42,1.3)
    elif who=="archivist": a=shift(x,-2); d=int(.031*R); q=np.pad(shift(x,-9),(d,0))[:n]; r=sosfiltfilt(sos('high',1800),x)*np.random.default_rng(9).uniform(.2,1,n); y=wet(a+q*.42+np.pad(r,(2*d,0))[:n]*.7,H["archivist"],.5,1.9)
    elif who=="poirix": lo=sosfiltfilt(sos('low',220),x)*.45; y=wet(x+lo,H["near"],.12,.3)
    elif who=="caul": y=wet(x,H["hall"],.16,1.0)
    else: y=wet(x,H["near"],.07,.2)
    y=level(y,-17.5); y[-int(.05*R):]*=np.linspace(1,0,int(.05*R))[:,None]; sf.write(f"{W}/_o.wav",y,R); mono=who not in ("keeper","heron","archivist","caul")
    subprocess.run(["ffmpeg","-y","-loglevel","error","-i",f"{W}/_o.wav","-ac","1" if mono else "2","-ar","44100","-c:a","libvorbis","-q:a","5",o],check=True); total+=n/R; print(l['id'],round(n/R,2),flush=True)
print("silent:",bad,"seconds:",round(total,1))
