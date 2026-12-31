#!/usr/bin/env python3
"""Weather, footsteps, paper and monsters, cut from CC0 recordings (OpenGameArt: AustralWaves, Kenney, rubberduck, jasinski) and a little synthesis.
python3 sounds.py <downloads> <out folder>"""
import sys,os,subprocess,glob,numpy as np
from scipy.signal import butter,sosfilt,resample_poly,fftconvolve
S,OUT=sys.argv[1:3]; SR=44100; rng=np.random.default_rng(6)
K=f"{S}/x/RPGsounds_Kenney/OGG"; R=f"{S}/x/80-CC0-RPG-SFX_0"; A=f"{S}/x/australwaves_cc0_ambience_pack/AustralWaves_CC0_Ambience_Pack"
def load(f,ss=0,t=None,ch=1):
    c=['ffmpeg','-v','error']+(['-ss',str(ss)] if ss else [])+['-i',f]+(['-t',str(t)] if t else [])+['-f','f32le','-ac',str(ch),'-ar',str(SR),'-']
    a=np.frombuffer(subprocess.run(c,capture_output=True).stdout,np.float32).copy(); return a.reshape(-1,ch) if ch>1 else a
def save(n,a,peak=.8,q=3):
    a=np.asarray(a,float); a=a/max(1e-9,np.abs(a).max())*peak; w=f"/tmp/{n}.f32"; a.astype('<f4').tofile(w); ch=1 if a.ndim==1 else a.shape[1]
    subprocess.run(['ffmpeg','-y','-v','error','-f','f32le','-ar',str(SR),'-ac',str(ch),'-i',w,'-c:a','libvorbis','-q:a',str(q),f"{OUT}/{n}.ogg"]); os.remove(w)
def filt(a,lo=None,hi=None,o=2):
    if lo: a=sosfilt(butter(o,lo,'high',fs=SR,output='sos'),a,axis=0)
    if hi: a=sosfilt(butter(o,hi,'low',fs=SR,output='sos'),a,axis=0)
    return a
def pitch(a,k): n=int(len(a)/k); return np.interp(np.arange(n)*k,np.arange(len(a)),a)
def hall(a,t=2.0,wet=.4,lo=150,hi=4000):
    n=int(t*SR); ir=filt(rng.standard_normal(n)*np.exp(-np.arange(n)/SR*5.5/t),lo,hi); ir/=np.sqrt((ir**2).sum()); a=np.pad(a,(0,n)); return a*(1-wet*.3)+fftconvolve(a,ir)[:len(a)]*wet
def loop(a,x=3.0):
    k=int(x*SR); f=np.linspace(0,1,k)[:,None]; f=np.sqrt(f); a=a.copy(); a[:k]=a[:k]*f+a[-k:]*np.sqrt(1-f**2); return a[:-k]
def env(n,at=.005,rl=.3): t=np.arange(n)/SR; return np.minimum(1,t/at)*np.exp(-t/rl)
def noise(t): return rng.standard_normal(int(t*SR))
def mix(*l):
    n=max(int(o*SR)+len(a) for a,o,g in l); m=np.zeros(n)
    for a,o,g in l: i=int(o*SR); m[i:i+len(a)]+=a*g
    return m
def nz(a): return a/max(1e-9,np.abs(a).max())
# --- weather, real
def bed(n,f,ss,t=42,lo=None,hi=None,peak=.5): save('bed_'+n,loop(filt(load(f,ss,t,2),lo,hi)),peak,2.5)
bed('waves',f"{A}/05_Ocean_Surf_Chuburna.mp3",20); bed('rain',f"{A}/01_Rainy_Morning_Wyoming.mp3",30,36); bed('night',f"{A}/09_Night_River_Crickets_Frogs.mp3",25,40); bed('drips',f"{A}/06_Cavern_Waves_Pico.mp3",15,40); bed('harbour',f"{A}/06_Cavern_Waves_Pico.mp3",70,40,90,2600)
w=loop(load(f"{S}/wind1.wav",0,28,2)); save('bed_wind',w,.5,2.5); st=load(f"{S}/wind3.wav",0,28,2); lo=filt(np.stack([noise(28),noise(28)],1)[:len(st)],40,240)*(1+.6*np.sin(np.arange(len(st))/SR*.9))[:,None]; save('bed_storm',loop(st/np.abs(st).max()+lo/np.abs(lo).max()*.6),.6,2.5)
t=np.arange(30*SR)/SR; wh=sum(np.sin(2*np.pi*f*t+rng.random()*6)*(.5+.5*np.sin(t*r+rng.random()*6)) for f,r in [(196,.21),(294,.17),(392,.13),(587,.11),(880,.07)])*.12+filt(noise(30),900,5200)*.05*(1+.5*np.sin(t*.4)); save('bed_white',loop(np.stack([wh,np.roll(wh,900)],1)),.4,2.5)
# --- feet
g=load(f"{A}/10_Footsteps_On_Sand.mp3",0,60); e=np.convolve(np.abs(g),np.ones(1800)/1800,'same'); pk=[]
for i in np.argsort(-e):
    if all(abs(i-j)>.38*SR for j in pk) and SR*.3<i<len(g)-SR*.4: pk.append(i)
    if len(pk)==4: break
for i,k in enumerate(pk): a=g[k-int(.13*SR):k+int(.22*SR)]*np.hanning(int(.13*SR)+int(.22*SR))**.5; save(f'step_sand_{i+1}',a,.55); save(f'step_paper_{i+1}',filt(a,900,7000),.35)
for i in range(4):
    f=load(f"{K}/footstep0{i+2}.ogg"); save(f'step_stone_{i+1}',hall(filt(f,120),.5,.18),.5); save(f'step_wood_{i+1}',mix((filt(pitch(f,.72),60,2400),0,1),(filt(load(f"{K}/creak{i%3+1}.ogg",0,.3),200)*.15,.02,.5)),.55)
    s=filt(noise(.34),500,6500)*env(int(.34*SR),.02,.07)*(1+np.sin(np.arange(int(.34*SR))/SR*170)*.5); save(f'step_wet_{i+1}',mix((nz(s),0,.8),(nz(filt(f,80,900)),.0,.4)),.5)
    save(f'rung_{i+1}',filt(pitch(load(f"{K}/bookPlace{i%3+1}.ogg"),.8),90,3000),.5)
save('land',mix((nz(filt(load(f"{K}/dropLeather.ogg"),50,2500)),0,1),(nz(load(f"{K}/cloth2.ogg")),.03,.4)),.7)
# --- the book
save('book',mix((nz(load(f"{K}/bookOpen.ogg")),0,1),(nz(load(f"{K}/handleSmallLeather.ogg")),.05,.5)),.7); save('book_shut',nz(load(f"{K}/bookClose.ogg")),.7)
for i in range(3): save(f'page_{i+1}',load(f"{K}/bookFlip{i+1}.ogg"),.6)
save('page_4',load(f"{R}/book_02.ogg"),.6)
for i in range(4):
    n=int((.10+.05*i)*SR); a=filt(noise(n/SR)[:n],1800,8500)*np.hanning(n)*(1+.8*np.sin(np.cumsum(rng.uniform(.02,.12,n)))); save(f'scratch_{i+1}',a,.4)
n=int(4.5*SR); m=np.interp(np.arange(n)/SR,np.arange(0,4.6,.13),rng.random(36)**1.5); save('scribble',filt(noise(4.5),1500,8000)*m*(1+.6*np.sin(np.arange(n)/SR*2*np.pi*37)),.4)
save('click',load(f"{K}/metalClick.ogg"),.4); save('seal',mix((nz(filt(load(f"{K}/bookPlace1.ogg"),60,1500)),0,1),(nz(load(f"{K}/dropLeather.ogg")),.02,.6)),.7); save('coins',mix((nz(load(f"{K}/handleCoins.ogg")),0,1),(nz(load(f"{K}/handleCoins2.ogg")),.22,.7)),.7)
def shimmer(ch,t=2.6): x=np.arange(int(t*SR))/SR; return sum(np.sin(2*np.pi*f*x)*np.exp(-np.maximum(0,x-d)/.8)*(x>d) for d,f in ch)
save('ink',hall(mix((nz(filt(noise(.9),700,6000)*env(int(.9*SR),.25,.35)),0,.5),(nz(shimmer([(.05,440),(.13,659),(.22,880),(.34,1318)],1.6)),.1,.35)),2,.5),.6)
save('gain',hall(nz(shimmer([(0,293.7),(.18,440),(.36,587.3),(.54,740),(.78,1174.7)],3.0)),2.8,.6),.6); save('still',hall(nz(shimmer([(0,146.8),(.1,220),(.2,329.6)],3)),3,.6,80),.55)
save('build',mix(*[(nz(load(f"{K}/{k}.ogg")),.12*i+rng.random()*.05,.5+.5*rng.random()) for i,k in enumerate(["bookPlace1","creak1","bookPlace2","chop","bookPlace3","creak2","bookPlace1","bookPlace2","chop","bookPlace3"])],(nz(filt(noise(1.5),300,4000)*env(int(1.5*SR),.4,.5)),0,.25)),.7)
save('erase',hall(filt(noise(1.1),900,9000)*np.hanning(int(1.1*SR))*(1+.9*np.sin(np.arange(int(1.1*SR))/SR*2*np.pi*11)),1.2,.3),.6)
# --- the world
wv=load(f"{S}/wave_01_cc0-18363__jasinski__alkaibeach.flac",0,4); save('splash',mix((nz(filt(noise(1.2),250,7000)*env(int(1.2*SR),.01,.3)),0,1),(nz(wv[:3*SR]*np.linspace(1,0,3*SR)),.05,.8)),.75)
save('thud',mix((nz(filt(noise(.5),40,260)*env(int(.5*SR),.003,.1)),0,1),(nz(load(f"{R}/item_stone_01.ogg")),0,.4)),.85); save('burner',filt(noise(1.6),120,1800)*np.hanning(int(1.6*SR))**.7,.6); save('match',mix((nz(load(f"{R}/spell_fire_02.ogg")),0,1),),.55); save('snuff',nz(filt(noise(.9),600,5000)*env(int(.9*SR),.05,.2)),.5)
save('flap',mix(*[(nz(filt(load(f"{K}/cloth{i+1}.ogg"),60,3000)),i*.10,.8) for i in range(3)],(nz(filt(noise(.5),60,500)*np.hanning(int(.5*SR))),0,.7)),.7)
x=np.arange(int(.7*SR))/SR; save('boing',np.sin(2*np.pi*(150*x+90*np.sin(x*38)*np.exp(-x*5)/38*6))*np.exp(-x*5),.5)
save('door',hall(mix((nz(load(f"{K}/metalLatch.ogg")),0,.7),(nz(pitch(load(f"{K}/creak2.ogg"),.55)),.25,1),(nz(pitch(load(f"{K}/doorOpen_1.ogg"),.7)),.3,.9)),1.8,.45),.75); ch=nz(load(f"{R}/chain_01.ogg")); save('gate',hall(mix(*[(ch,i*.42,.7) for i in range(7)],(nz(pitch(load(f"{K}/creak1.ogg"),.4)),.1,1),(nz(pitch(load(f"{K}/creak3.ogg"),.4)),1.4,1)),1.5,.35),.75)
for i in range(4): n=int(5.5*SR); a=noise(5.5); d=np.interp(np.arange(n)/SR,[0,.03,.2,.5,.8,1.4,2.4,5.5],[0,1,.45,.75,.35,.5,.18,0])*(1+.5*np.interp(np.arange(n)/SR,np.arange(0,6,.09),rng.random(67))); save(f'thunder_{i+1}',hall(filt(a,28,[900,420,260,600][i])*d,2.5,.5,30,600),.8)
# --- monsters
ro=[load(f"{R}/creature_roar_0{i}.ogg") for i in (1,2,3)]; mo=[load(f"{R}/creature_monster_0{i}.ogg") for i in (1,2,3,4)]
save('roar_keeper',hall(mix((nz(filt(pitch(ro[0],.30),30,1600)),0,1),(nz(filt(pitch(mo[1],.25),30,900)),.2,.8),(nz(filt(noise(5),30,130)*np.hanning(5*SR)),0,.7)),3.2,.5,40,2000),.9)
save('groan',hall(mix((nz(filt(pitch(mo[2],.28),30,900)),0,1),(nz(pitch(load(f"{K}/creak1.ogg"),.25)),.2,.6)),2.4,.45,40,1800),.8); save('listen',hall(nz(filt(pitch(mo[0],.35),40,700)),3,.7,50,1500),.6)
st_=[load(f"{R}/stones_0{i}.ogg") for i in (1,2,3,4)]; save('slam',hall(mix((nz(filt(noise(1.6),25,160)*env(int(1.6*SR),.004,.35)),0,1),*[(nz(pitch(a,.6)),.02+.07*i,.6) for i,a in enumerate(st_)],(nz(filt(noise(1.8),300,5000)*env(int(1.8*SR),.05,.5)),.05,.45)),2,.35,40),.95)
save('cry_heron',hall(mix((nz(filt(pitch(ro[1],.85),250,5000)),0,1),(nz(filt(pitch(load(f"{R}/creature_hurt_02.ogg"),.6),300,6000)),.25,.8)),2.6,.5,200,5000),.85)
save('gust',np.concatenate([filt(noise(5),120,1500)])*np.interp(np.arange(5*SR)/SR,[0,.6,3.8,5],[0,1,.8,0])*(1+.35*np.sin(np.arange(5*SR)/SR*7)),.85)
wh=filt(noise(3.2),1200,7000)*np.interp(np.arange(int(3.2*SR))/SR,np.arange(0,3.4,.11),rng.random(31)**1.3)*np.hanning(int(3.2*SR)); save('whisper',hall(wh,3,.6,300,6000),.6); save('breath',hall(filt(noise(2.4),250,2600)*np.interp(np.arange(int(2.4*SR))/SR,[0,1.2,1.35,2.4],[0,.7,1,0]),2,.4),.7)
print(len(glob.glob(OUT+'/*.ogg')),'sounds')
