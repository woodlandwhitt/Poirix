#!/usr/bin/env python3
"""The app icon: a page, a lighthouse in ink, a wax seal. python3 icon.py (after journal.py and the plates)"""
import cv2,numpy as np,os
R=os.path.join(os.path.dirname(os.path.abspath(__file__)),"..",".."); S=1024
v=cv2.imread(f"{R}/art/tex/vellum.jpg"); v=cv2.resize(v[:min(v.shape[:2]),:min(v.shape[:2])],(S,S)).astype(np.float32); y,x=np.mgrid[0:S,0:S]/S-.5; q=x*x+y*y; back=v*np.array([.86,.95,1.04])*(1.06-1.25*np.clip(q-.05,0,1))[...,None]
p=cv2.imread(f"{R}/art/journal/plate_4.webp",0).astype(np.float32)/255; h,w=p.shape; cx=int(w*.548); d=int(h*.86); c=p[int(h*.13):int(h*.13)+d,cx-d//2:cx-d//2+d]; ink=np.zeros((S,S),np.float32); k=int(S*.70); ink[int(S*.13):int(S*.13)+k,int(S*.13):int(S*.13)+k]=cv2.resize(c,(k,k),interpolation=cv2.INTER_CUBIC)
u=(np.abs(x)-.27)/.09; e=np.clip(1-np.maximum(u,(np.abs(y)-.27)/.09),0,1); ink=np.clip(ink*e*1.15,0,1)
f=np.zeros((S,S,4),np.float32); f[...,:3]=np.array([22,34,56]); f[...,3]=ink*.95
s=cv2.imread(f"{R}/art/journal/seal.webp",cv2.IMREAD_UNCHANGED).astype(np.float32); k=int(S*.30); s=cv2.resize(s,(k,k),interpolation=cv2.INTER_AREA); a=s[...,3:]/255; o=int(S*.555); sh=np.zeros((S,S),np.float32); sh[o+10:o+10+k,o+6:o+6+k]=a[...,0]; sh=cv2.GaussianBlur(sh,(0,0),14)*.55
def over(b,col,al): A=al+b[...,3]*(1-al); b[...,:3]=(col*al[...,None]+b[...,:3]*(b[...,3]*(1-al))[...,None])/np.maximum(A,1e-4)[...,None]; b[...,3]=A; return b
f=over(f,np.zeros(3,np.float32)+8,sh); full=np.zeros((S,S)); full[o:o+k,o:o+k]=a[...,0]; col=np.zeros((S,S,3),np.float32); col[o:o+k,o:o+k]=s[...,:3]; f=over(f,col,full.astype(np.float32))
al=f[...,3:]; flat=back*(1-al)+f[...,:3]*al
cv2.imwrite(f"{R}/icon_back.png",cv2.resize(back.clip(0,255).astype(np.uint8),(432,432),interpolation=cv2.INTER_AREA)); g=f.copy(); g[...,3]*=255; cv2.imwrite(f"{R}/icon_front.png",cv2.resize(g.clip(0,255).astype(np.uint8),(432,432),interpolation=cv2.INTER_AREA))
z=cv2.resize(flat,None,fx=1,fy=1)[int(S*.09):int(S*.91),int(S*.09):int(S*.91)]; z=cv2.resize(z,(512,512),interpolation=cv2.INTER_AREA); Y,X=np.mgrid[0:512,0:512]; rr=96; dx=np.maximum(np.abs(X-255.5)-(255.5-rr),0); dy=np.maximum(np.abs(Y-255.5)-(255.5-rr),0); m=np.clip(rr-np.hypot(dx,dy)+.5,0,1); cv2.imwrite(f"{R}/icon.png",np.dstack([z.clip(0,255),m*255]).astype(np.uint8))
