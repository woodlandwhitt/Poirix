#!/usr/bin/env python3
"""From a portrait to somebody who can stand in the world: cut out, given depth, sharpened.
python3 cast.py <portraits> <models: biref.onnx depth.onnx esr1.onnx> <art/people> <work> [names]"""
import sys,os,glob,json,numpy as np,cv2,onnxruntime as ort
from PIL import Image
from scipy.ndimage import gaussian_filter as G,distance_transform_edt as edt
P,M,OUT,WK=sys.argv[1:5]; names=sys.argv[5].split(',') if len(sys.argv)>5 else [os.path.basename(f)[:-4] for f in sorted(glob.glob(P+'/*.png'))]
os.makedirs(OUT,exist_ok=True); os.makedirs(WK,exist_ok=True); so=ort.SessionOptions(); so.intra_op_num_threads=2; ses={}
def S(n):
    if n not in ses: ses.clear(); ses[n]=ort.InferenceSession(f"{M}/{n}.onnx",so,providers=['CPUExecutionProvider'])
    return ses[n]
def lay(rgb,al,p,quality=90):
    # Carry the colour on past the outline, where nobody can see it, so that shrinking the picture never drags darkness in.
    out=rgb*(al>.25)[...,None]; w=(al>.25).astype(np.float32); acc=out.copy(); ww=w.copy()
    for s in (2,5,12,30,80): b=np.stack([G(out[...,c],s) for c in range(3)],2); k=G(w,s); t=(ww<.5)&(k>1e-3); acc[t]=(b/np.maximum(k,1e-6)[...,None])[t]; ww[t]=1
    Image.fromarray((np.dstack([acc,al]).clip(0,1)*255).astype(np.uint8),"RGBA").save(p,quality=quality,exact=True,method=6)
mean=np.array([.485,.456,.406],np.float32); std=np.array([.229,.224,.225],np.float32)
def run(n,im,size):
    x=((cv2.resize(im,size,interpolation=cv2.INTER_AREA if im.shape[1]>size[0] else cv2.INTER_CUBIC).astype(np.float32)/255-mean)/std).transpose(2,0,1)[None]; s=S(n); return s.run(None,{s.get_inputs()[0].name:x})[0]
def up4(im,T=64,pad=6):
    # The enlarger takes 64 pixels square, no more and no less: lay overlapping tiles.
    s=S('esr1'); h,w=im.shape[:2]; o=np.zeros((h*4,w*4,3),np.float32); k=s.get_inputs()[0].name; st=T-2*pad; e=np.pad(im,((pad,T),(pad,T),(0,0)),mode='reflect').astype(np.float32)/255
    for y in range(0,h,st):
        for x in range(0,w,st):
            r=s.run(None,{k:e[y:y+T,x:x+T].transpose(2,0,1)[None]})[0][0].transpose(1,2,0)[pad*4:-pad*4,pad*4:-pad*4]; ye,xe=min(h,y+st),min(w,x+st); o[y*4:ye*4,x*4:xe*4]=r[:(ye-y)*4,:(xe-x)*4]
    return o.clip(0,1)
for n in names:
    im=cv2.cvtColor(cv2.imread(f"{P}/{n}.png"),cv2.COLOR_BGR2RGB); h,w=im.shape[:2]; big=f"{WK}/{n}_2x.png"
    if not os.path.exists(big):
        a=up4(im); a=cv2.resize(a,(w*2,h*2),interpolation=cv2.INTER_AREA); c=cv2.resize(im,(w*2,h*2),interpolation=cv2.INTER_CUBIC).astype(np.float32)/255
        # Keep most of the photograph's own grain; the enlarger is only there for edges and weave.
        r=np.random.default_rng(1); g=G(r.standard_normal((h*2,w*2)),.7)[...,None]*.016; cv2.imwrite(big,cv2.cvtColor(((a*.62+c*.38+g).clip(0,1)*255).astype(np.uint8),cv2.COLOR_RGB2BGR))
    f=cv2.cvtColor(cv2.imread(big),cv2.COLOR_BGR2RGB).astype(np.float32)/255
    m=run('biref',im,(1024,1024)).squeeze(); m=1/(1+np.exp(-m)) if m.min()<-.01 or m.max()>1.01 else m; m=cv2.resize(m.astype(np.float32),(w*2,h*2),interpolation=cv2.INTER_CUBIC).clip(0,1)
    # Take the studio out of the stray hairs.
    bg=np.stack([G(f[...,c]*(m<.02),40)/(G((m<.02).astype(np.float32),40)+1e-4) for c in range(3)],2); a=m[...,None]; fg=np.where(a>.03,(f-(1-a)*bg)/np.maximum(a,.03),f).clip(0,1); solid=m>.92
    near=np.stack([G(f[...,c]*solid,6)/(G(solid.astype(np.float32),6)+1e-3) for c in range(3)],2); fg=np.where(a<.55,fg*.35+near*.65,fg); al=np.clip((m-.06)/.88,0,1)
    d=run('depth',im,(518,742)).squeeze(); d=cv2.resize(d.astype(np.float32),(w,h)); ms=cv2.resize(m,(w,h)); lo,hi=np.percentile(d[ms>.9],[3,99.5]); d=((d-lo)/(hi-lo)).clip(0,1); e=edt(ms>.5); rnd=np.sqrt(np.clip(e/(w*.11),0,1)); d=(d*.62+rnd*.38)*np.clip(e/14,0,1); d=np.where(ms>.5,d,0); d=G(d,2.2)
    lay(fg,al,f"{OUT}/{n}.webp"); cv2.imwrite(f"{OUT}/{n}_d.webp",(cv2.resize(d,(288,416))*255).astype(np.uint8),[cv2.IMWRITE_WEBP_QUALITY,95]); print('cast',n,flush=True)
