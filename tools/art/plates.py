#!/usr/bin/env python3
"""Poirix's own pictures, made from the game's: the opening and closing plates, the boss pages and the title.
Needs stills from ci/bot.gd in build/shots. python3 plates.py [title|plates|bosses ...]"""
import cv2,numpy as np,sys,os
from scipy.ndimage import gaussian_filter as G
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__))); import sketch
R=os.path.join(os.path.dirname(os.path.abspath(__file__)),"..",".."); B=f"{R}/build/shots/"; J=f"{R}/art/journal/"; want=sys.argv[1:] or ["title","plates","bosses"]
if "plates" in want:
    for s,n in (("pl1",1),("pl2",2),("kp",3),("pl4",4),("pl5",5),("pl6",6)):
        if os.path.exists(B+s+".jpg"): cv2.imwrite(f"{J}plate_{n}.webp",sketch.ink(cv2.imread(B+s+".jpg"),1280,.10),[cv2.IMWRITE_WEBP_QUALITY,86])
if "bosses" in want:
    for n,s,(x,y,w,h) in (("keeper","kp",(300,120,1020,600)),("heron","hp",(480,0,780,460)),("archivist","ap",(420,60,800,470))):
        if not os.path.exists(B+s+".jpg"): continue
        o=sketch.ink(cv2.imread(B+s+".jpg")[y:y+h,x:x+w],900,.22); cv2.imwrite(f"{J}{n}.webp",np.dstack([np.full_like(o,28),np.full_like(o,42),np.full_like(o,70),(o*.80).astype(np.uint8)]),[cv2.IMWRITE_WEBP_QUALITY,88])
if "title" in want:
    # The coast as it is, turning into the coast as he drew it.
    im=cv2.imread(B+"tt.jpg"); W,H=1920,864; ph=cv2.resize(im,(W,H),interpolation=cv2.INTER_CUBIC).astype(np.float32); sk=cv2.resize(sketch.ink(im,1600),(W,H)).astype(np.float32)/255
    v=cv2.resize(cv2.imread(f"{R}/art/tex/vellum.jpg"),(W,H)).astype(np.float32); page=v*(1-sk[...,None]*.9)+np.array([10,16,26])*sk[...,None]*.9
    r=np.random.default_rng(5); X=np.linspace(0,1,W)[None].repeat(H,0); Y=np.linspace(0,1,H)[:,None].repeat(W,1); n=G(r.standard_normal((H,W)),60); n/=n.std(); st=cv2.warpAffine(G(r.standard_normal((H,W)),(2,60)).astype(np.float32),cv2.getRotationMatrix2D((W/2,H/2),24,1.2),(W,H)); st/=st.std()
    m=np.clip((X-.40+n*.035+st*.045+(Y-.5)*.18)/.10+.5,0,1); m=m*m*(3-2*m); out=ph*m[...,None]+page*(1-m[...,None]); q=(X-.5)**2+(Y-.5)**2; out*=(1-.55*np.clip((q-.12)/.4,0,1))[...,None]
    cv2.imwrite(J+"title.webp",out.clip(0,255).astype(np.uint8),[cv2.IMWRITE_WEBP_QUALITY,90])
