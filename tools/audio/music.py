#!/usr/bin/env python3
"""The score, written out note by note and played by MuseScore's General soundfont (MIT).
There is one tune. It always stops a note early, until somebody finishes it.
python3 music.py <MuseScore_General.sf3> <out folder> [names]"""
import sys,types,os,subprocess,numpy as np
sys.modules.setdefault('pyaudio',types.ModuleType('pyaudio'))
import tinysoundfont
from scipy.signal import fftconvolve,butter,sosfilt
SF,OUT=sys.argv[1:3]; ONLY=sys.argv[3].split(',') if len(sys.argv)>3 else None; SR=44100
PIANO,CELESTA,ORGAN,PIZZ,HARP,TIMP,STR,SLOW,CHOIR,HORN,OBOE,CLAR,FLUTE,PAD,TAIKO,CELLO,BASS,VIOLA,VIOLIN,ACC,TROMB,BOX=0,8,19,45,46,47,48,49,52,60,68,71,73,89,116,42,43,41,40,21,57,10
N={'C':0,'D':2,'E':4,'F':5,'G':7,'A':9,'B':11}
def p(s):
    a=N[s[0]]; i=1
    while s[i] in '#b': a+=1 if s[i]=='#' else -1; i+=1
    return a+12*(int(s[i:])+1)
class Piece:
    def __init__(s,bpm,beats,seed=1): s.q=60/bpm; s.beats=beats; s.ev=[]; s.r=np.random.default_rng(seed)
    def n(s,inst,beat,dur,pitch,vel,loose=.012):
        pitch=p(pitch) if isinstance(pitch,str) else pitch
        t=beat*s.q+abs(s.r.normal(0,loose)); s.ev.append((t,inst,pitch,float(np.clip(vel*(1+s.r.normal(0,.06)),.02,1)),dur*s.q))
    def chords(s,inst,prog,each,vel,start=0,gap=0): 
        for i,c in enumerate(prog):
            for x in c.split(): s.n(inst,start+i*each,each-gap,x,vel,.03)
    def arp(s,inst,prog,each,pat,step,vel,start=0,ring=1.0):
        for i,c in enumerate(prog):
            k=c.split()
            for j,d in enumerate(pat):
                if d is None: continue
                s.n(inst,start+i*each+j*step,step*ring,p(k[d%len(k)])+12*(d//len(k)),vel*(1.12 if j==0 else .9 if j%2 else 1))
    def tune(s,inst,notes,vel,start=0,up=0):
        for b,d,x in notes: s.n(inst,start+b,d*.97,p(x)+up,vel,.02)
    def render(s,wet=.3,cut=None):
        L=s.beats*s.q; syn=tinysoundfont.Synth(samplerate=SR,gain=-6); sf=syn.sfload(SF); ch={}
        ev=[]
        for rep in range(2):
            for t,i,x,v,d in s.ev:
                if i not in ch: ch[i]=len(ch) if len(ch)<9 else len(ch)+1; syn.program_select(ch[i],sf,0,i)
                ev+=[(t+rep*L,1,ch[i],x,v),(t+d+rep*L,0,ch[i],x,0)]
        ev.sort(key=lambda e:(e[0],e[1])); out=[]; now=0
        for t,on,c,x,v in ev+[(2*L,0,0,0,0)]:
            k=int(t*SR); 
            if k>now: out.append(np.frombuffer(syn.generate(k-now),np.float32).reshape(-1,2).copy()); now=k
            (syn.noteon(c,x,int(v*127)) if on else syn.noteoff(c,x))
        a=np.concatenate(out)[:int(2*L*SR)]
        g=np.random.default_rng(3); n=int(3.2*SR); e=np.exp(-np.arange(n)/SR*2.1)[:,None]; ir=g.standard_normal((n,2))*e; ir[:int(.018*SR)]=0
        ir=sosfilt(butter(2,[180,5200],'band',fs=SR,output='sos'),ir,axis=0); ir/=np.sqrt((ir**2).sum(0))
        w=np.stack([fftconvolve(a[:,c],ir[:,c])[:len(a)] for c in (0,1)],1); a=a*(1-wet*.4)+w*wet
        a=a[int(L*SR):]; a=sosfilt(butter(2,32,'high',fs=SR,output='sos'),a,axis=0); a*=.085/np.sqrt((a**2).mean()); a=np.tanh(a*1.05)/1.02
        return a
    def save(s,name,**k):
        a=s.render(**k); w=f"/tmp/{name}.f32"; a.astype('<f4').tofile(w)
        subprocess.run(['ffmpeg','-y','-v','error','-f','f32le','-ar',str(SR),'-ac','2','-i',w,'-c:a','libvorbis','-q:a','3.2',f"{OUT}/{name}.ogg"]); os.remove(w); print(name,round(len(a)/SR,1),'s',flush=True)
# The tune, in D minor: it climbs, looks round, and stops on the step below home.
TUNE=[(0,1,'A4'),(1,1,'D5'),(2,3,'F5'),(5,1,'E5'),(6,1,'C5'),(7,1,'D5'),(8,3,'A4'),(12,1,'Bb4'),(13,1,'D5'),(14,3,'G5'),(17,1,'F5'),(18,1,'D5'),(19,1,'C5'),(20,4,'F5'),
      (24,1,'A4'),(25,1,'D5'),(26,3,'F5'),(29,1,'G5'),(30,2,'A5'),(32,3,'G5'),(35,1,'F5'),(36,1,'E5'),(37,1,'F5'),(38,1,'D5'),(39,1,'C#5'),(40,5,'E5')]
HOME=[(46,8,'D5')]
A=['D3 A3 D4 F4','Bb2 F3 D4 F4','F2 C3 A3 C4','C3 G3 C4 E4','G2 D3 Bb3 D4','D3 A3 D4 F4','A2 E3 A3 C#4','A2 E3 G3 C#4']
def title(done=False):
    s=Piece(66,64 if not done else 72); R=[0,1,2,3,4,3,2,1]
    prog=A+(A[:6]+['A2 E3 G3 C#4']+(['D3 A3 D4 F#4'] if done else ['A2 E3 G3 D4']))+(['D3 A3 D4 F#4'] if done else [])
    s.arp(PIANO,prog,4,R,.5,.34,ring=2.6); s.chords(SLOW,prog[8:],4,.20,32); s.tune(CELLO,TUNE,.46,8,-12); s.tune(PIANO,TUNE[:14],.30,32,12); s.tune(VIOLIN,TUNE[14:],.24,16+0,0)
    for i,c in enumerate(prog): s.n(BASS,i*4,3.8,p(c.split()[0])-12,.26)
    if done: s.tune(CELLO,[(b,d,x) for b,d,x in HOME],.5,8,-12); s.tune(VIOLIN,HOME,.34,16); s.chords(CHOIR,['D4 F#4 A4'],8,.24,64)
    s.save('finished' if done else 'title',wet=.38)
def crossing():
    s=Piece(63,64,2); g=['F2 C3 A3 E4','G2 D3 B3 D4','F2 C3 A3 C4','C3 G3 E4 G4','A2 E3 C4 E4','F2 C3 A3 C4','D3 A3 F4 A4','G2 D3 C4 D4']
    s.arp(HARP,g*2,4,[0,1,2,3,4,None,3,2],.5,.28,ring=3); s.chords(SLOW,g*2,4,.17); s.tune(FLUTE,[(2,2,'E5'),(4,3,'D5'),(7,1,'B4'),(8,5,'C5'),(16,2,'E5'),(18,1,'G5'),(19,1,'A5'),(20,4,'G5'),(26,1,'F5'),(27,1,'E5'),(28,4,'D5')],.34); 
    s.tune(CELLO,[(32,3,'A3'),(35,1,'C4'),(36,4,'B3'),(40,2,'A3'),(42,2,'G3'),(44,4,'E4'),(48,3,'C4'),(51,1,'E4'),(52,4,'F4'),(56,3,'A3'),(59,1,'C4'),(60,3,'D4')],.42)
    for i in range(8): s.n(CELESTA,i*8+3.5,1,['E6','D6','C6','G6','B5','A5','F6','D6'][i],.16)
    s.save('crossing',wet=.42)
def market():
    s=Piece(156,96,3); g=['G2 D3 Bb3 D4','G2 D3 Bb3 D4','C3 G3 E4 G4','C3 G3 E4 G4','G2 D3 Bb3 D4','F2 C3 A3 C4','Eb3 Bb3 G4 Bb4','D3 A3 F#4 A4']*2
    for i,c in enumerate(g):
        k=c.split(); b=i*6
        s.n(PIZZ,b,1,k[0],.5); s.n(PIZZ,b+3,1,k[1],.38)
        for j in (1,2,4,5): [s.n(ACC,b+j,.6,x,.17) for x in k[2:]]
        for j in (0,2,3,5): s.n(HARP,b+j,1.5,p(k[(j*2+i)%4])+12,.20)
    m=[(0,2,'D5'),(2,1,'Bb4'),(3,2,'G4'),(5,1,'A4'),(6,3,'Bb4'),(9,3,'D5'),(12,2,'E5'),(14,1,'C5'),(15,2,'G4'),(17,1,'C5'),(18,5,'E5'),(24,2,'D5'),(26,1,'Bb4'),(27,2,'G4'),(29,1,'Bb4'),(30,2,'C5'),(32,1,'A4'),(33,3,'F4'),(36,2,'G4'),(38,1,'Bb4'),(39,2,'Eb5'),(41,1,'D5'),(42,5,'F#4')]
    s.tune(CLAR,m,.42); s.tune(VIOLIN,m,.26,48); s.tune(FLUTE,m[:12],.24,48,12); s.tune(CELLO,[(48+i*6,5.6,x) for i,x in enumerate(['G3','D3','C3','E3','G3','A3','G3','F#3'])],.3); s.save('market',wet=.26)
def gale():
    s=Piece(100,64,4); g=['C3 G3 C4 Eb4','Ab2 Eb3 C4 Eb4','F2 C3 Ab3 C4','G2 D3 B3 D4']*4
    s.arp(STR,g,4,[0,0,2,0,1,0,2,1]*2,.25,.26,ring=.7); s.chords(SLOW,g,4,.2)
    for i,c in enumerate(g): s.n(BASS,i*4,3.6,p(c.split()[0])-12,.42); s.n(TIMP,i*4,1,p(c.split()[0]),.24)
    s.tune(HORN,[(16,3,'G3'),(19,1,'C4'),(20,4,'Eb4'),(24,2,'D4'),(26,2,'C4'),(28,4,'B3'),(32,3,'G3'),(35,1,'C4'),(36,4,'Eb4'),(40,2,'F4'),(42,2,'Eb4'),(44,4,'D4')],.42); s.tune(OBOE,[(48,3,'C5'),(51,1,'Bb4'),(52,4,'Ab4'),(56,2,'Ab4'),(58,2,'F4'),(60,4,'G4')],.32); s.save('gale',wet=.36)
def library():
    s=Piece(54,64,5); g=['E3 B3 F#4 G4','C3 G3 E4 F#4','A2 E3 C4 B4','B2 F#3 D4 A4','E3 B3 G4 B4','G2 D3 B3 A4','C3 G3 E4 B4','B2 F#3 E4 F#4']
    s.arp(CELESTA,g*2,4,[None,2,3,None,5,None,3,None],.5,.24,ring=3); s.chords(CHOIR,g*2,4,.15); s.chords(PAD,g[:]*2,4,.12)
    s.tune(CELLO,[(8,2,'B3'),(10,2,'E4'),(12,4,'D4'),(16,3,'G4'),(19,1,'F#4'),(20,4,'D4'),(24,2,'E4'),(26,2,'C4'),(28,4,'B3'),(40,2,'E4'),(42,2,'G4'),(44,4,'A4'),(48,3,'B4'),(51,1,'A4'),(52,4,'G4'),(56,4,'E4'),(60,4,'F#4')],.38)
    for i in range(16): s.n(HARP,i*4,4,p(g[i%8].split()[0])-0,.28)
    s.save('library',wet=.5)
def page():
    s=Piece(50,48,6); g=['D3 A3 E4 F#4','B2 F#3 D4 A4','G2 D3 B3 F#4','A2 E3 D4 E4']*3
    s.arp(PIANO,g,4,[0,None,1,2,None,3,None,None],.5,.24,ring=5); s.chords(SLOW,g,4,.10,0); s.tune(PIANO,[(b,d,x.replace('F5','F#5').replace('C5','C#5').replace('Bb4','B4')) for b,d,x in TUNE],.28,4,0); s.save('page',wet=.5)
def boss(name,bpm,g,meter,ost,mel,seed,extra=None,wet=.3):
    n=len(g); s=Piece(bpm,n*meter,seed)
    s.arp(STR,g,meter,ost,.5,.34,ring=.75); s.arp(CELLO,g,meter,ost,.5,.30,0,.7)
    for i,c in enumerate(g):
        r=p(c.split()[0]); s.n(BASS,i*meter,meter*.95,r-12,.5); s.n(TROMB,i*meter,meter*.6,r,.24)
        for b,v in [(0,.85),(meter*.375,.42),(meter*.5,.6),(meter*.875,.5)]: s.n(TAIKO,i*meter+b,1,48,v)
        if i%4==3: [s.n(TAIKO,i*meter+meter-1+j*.25,.3,50,.35+j*.14) for j in range(4)]
        s.n(TIMP,i*meter,1.5,r,.5)
    s.chords(CHOIR,g[n//2:],meter,.26,n//2*meter); s.tune(HORN,mel,.55,0); s.tune(TROMB,mel,.4,n//2*meter,-12); s.tune(VIOLIN,mel,.36,n//2*meter,12)
    if extra: extra(s)
    s.save(name,wet=wet)
def bosses():
    if want('keeper'): boss('keeper',84,['D2 A2 D3 F3','D2 A2 D3 F3','Bb1 F2 D3 F3','A1 E2 C#3 E3']*4,4,[0,None,0,1,0,None,2,1],[(0,3,'A3'),(3,1,'D4'),(4,4,'F4'),(8,3,'E4'),(11,1,'D4'),(12,4,'C#4'),(16,3,'A3'),(19,1,'D4'),(20,4,'F4'),(24,3,'G4'),(27,1,'F4'),(28,4,'E4')],7)
    if want('heron'): boss('heron',138,['C2 G2 Eb3 G3','Ab1 Eb2 C3 Eb3','F2 C3 Ab3 C4','G1 D2 B2 D3']*4,7,[0,2,1,2,0,2,1,2,3,2,0,1,2,1],[(0,5,'G4'),(5,2,'C5'),(7,7,'Eb5'),(14,5,'D5'),(19,2,'C5'),(21,7,'B4')],8,lambda s:s.arp(PIZZ,['C4 Eb4 G4 C5','C4 Eb4 Ab4 C5','C4 F4 Ab4 C5','B3 D4 G4 B4']*4,7,[0,1,2,3,2,1,0],1,.3))
    if want('archivist'): boss('archivist',96,['E2 B2 G3 B3','C2 G2 E3 G3','F2 C3 A3 C4','B1 F#2 D#3 F#3']*4,4,[0,1,2,3,2,1,0,1],[(0,2,'B3'),(2,2,'E4'),(4,4,'G4'),(8,3,'A4'),(11,1,'G4'),(12,4,'F#4')],9,lambda s:(s.arp(CELESTA,['E5 G5 B5 F#6']*16,4,[3,2,1,0,3,2,1,0]*2,.25,.18),s.chords(ORGAN,['E3 B3 G4','C3 G3 E4','F3 C4 A4','B2 F#3 D#4']*4,4,.15)),.45)
    if want('unmaker'): boss('unmaker',108,['D2 A2 D3 F3','Bb1 F2 D3 F3','G1 D2 Bb2 D3','A1 E2 C#3 E3']*4,4,[0,0,1,0,2,0,1,0],[(b,d,x) for b,d,x in TUNE if b<32],10,lambda s:(s.arp(PIANO,['D4 F4 A4 D5','D4 F4 Bb4 D5','D4 G4 Bb4 D5','C#4 E4 A4 C#5']*4,4,[0,1,2,3]*4,.25,.36)),.4)
want=lambda n:not ONLY or n in ONLY
for f in (crossing,market,gale,library,page):
    if want(f.__name__): f()
if want('title'): title()
if want('finished'): title(True)
bosses()
