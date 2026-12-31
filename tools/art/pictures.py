#!/usr/bin/env python3
"""Skies, vellum, ripples and a feather. python3 pictures.py <download folder> <art folder>"""
import sys,os,shutil,numpy as np,cv2
from scipy.ndimage import gaussian_filter,map_coordinates
SRC,ART=sys.argv[1:3]; rng=np.random.default_rng(4)
srgb=lambda x:np.where(x<=.0031308,12.92*x,1.055*np.clip(x,1e-9,None)**(1/2.4)-.055)
def noise(h,w,beta=2.0,seed=0):
    r=np.random.default_rng(seed); f=np.fft.fft2(r.standard_normal((h,w))); y=np.fft.fftfreq(h)[:,None]*h; x=np.fft.fftfreq(w)[None]*w
    k=np.hypot(x,y); k[0,0]=1; a=np.fft.ifft2(f/k**(beta/2)).real; a-=a.mean(); return a/a.std()
# --- skies: a sharp one to look at, a small bright one for light. c is linear light; the picture stores 1.06c/(c+.75)
for name,src,target,grade in [("belfast","belfast_sunset",.42,(1.0,.97,1.0)),("harbour","industrial_sunset",.46,(1.16,.98,.78)),("storm","overcast_soil",.30,(.93,1.0,1.07)),("night","qwantani_moonrise",.055,(.80,.95,1.12)),("white","kloofendal_misty_morning",.92,(1.0,.995,.97))]:
    p=f"{SRC}/hdri/{src}_4k.hdr"
    a=cv2.imread(p,cv2.IMREAD_UNCHANGED)[:,:,::-1].astype(np.float32); h,w=a.shape[:2]
    med=np.median(a[int(h*.1):int(h*.48)].mean(2)); c=a*(target/med)*np.array(grade,np.float32)
    s=1.06*c/(c+.75); out=(srgb(s).clip(0,1)*255+rng.random(s.shape)*.9).clip(0,255).astype(np.uint8)
    cv2.imwrite(f"{ART}/sky/{name}.jpg",out[:,:,::-1],[cv2.IMWRITE_JPEG_QUALITY,90])
    cv2.imwrite(f"{ART}/sky/{name}.hdr",cv2.resize(np.minimum(c,40),(512,256),interpolation=cv2.INTER_AREA)[:,:,::-1].astype(np.float32))
    g=cv2.GaussianBlur(a.max(2),(0,0),6); y,x=np.unravel_index(np.argmax(g[:h//2]),(h//2,w)); print(name,"sun az",round(x/w*360,1),"el",round(90-y/h*180,1),"horizon",(srgb(1.06*(q:=c[int(h*.485):int(h*.5)].mean((0,1)))/(q+.75)).clip(0,1)).round(2),q.round(2))
# --- ripples: a tiling normal map summed from waves at every angle
n=512; H=np.zeros((n,n)); Y,X=np.mgrid[0:n,0:n]/n*2*np.pi
for i in range(140):
    k=rng.integers(2,34); t=rng.normal(.6,.9); kx,ky=int(round(k*np.cos(t))),int(round(k*np.sin(t)))
    if kx==ky==0: continue
    ph=kx*X+ky*Y+rng.random()*6.28; H+=(1-np.abs(np.sin(ph/1)))*1.0/np.hypot(kx,ky)**1.25 if i%3==0 else np.sin(ph)/np.hypot(kx,ky)**1.25
gx=(np.roll(H,-1,1)-np.roll(H,1,1)); gy=(np.roll(H,-1,0)-np.roll(H,1,0)); s=1/np.percentile(np.hypot(gx,gy),97)
N=np.dstack([-gx*s,-gy*s,np.ones_like(gx)*1.2]); N/=np.linalg.norm(N,axis=2,keepdims=True); cv2.imwrite(f"{ART}/tex/ripple.png",((N*.5+.5)*255).astype(np.uint8)[:,:,::-1])
# --- vellum: skin, with follicles, veins, folds and four hundred years of thumbs
def vellum(h,w,seed,dirt=1.0):
    b=noise(h,w,2.6,seed); m=noise(h,w,1.7,seed+1); f=noise(h,w,.6,seed+2); fib=gaussian_filter(noise(h,w,.4,seed+3),(1.2,5))
    fib/=fib.std(); v=np.abs(noise(h,w,3.2,seed+4)); vein=np.exp(-(v/.035)**2)
    c=np.array([.835,.735,.565])[None,None]*(1+b[...,None]*.045+m[...,None]*.035+f[...,None]*.012+fib[...,None]*.014)
    c*=1-np.array([.07,.10,.14])*np.clip(b-.4,0,3)[...,None]*dirt; c*=1-vein[...,None]*np.array([.05,.07,.09])
    pores=gaussian_filter((np.random.default_rng(seed+5).random((h,w))>.9965).astype(float),.9); c*=1-np.clip(pores*3.2,0,.35)[...,None]*np.array([.5,.7,.9])
    fox=gaussian_filter((np.random.default_rng(seed+6).random((h,w))>.99997).astype(float),5); fox/=fox.max()+1e-9; c*=1-np.clip(fox*1.6,0,1)[...,None]*np.array([.16,.30,.44])*dirt
    return c.clip(0,1)
cv2.imwrite(f"{ART}/tex/vellum.jpg",(vellum(1024,1024,11,.6)*255)[:,:,::-1],[cv2.IMWRITE_JPEG_QUALITY,90])
np.save(f"{SRC}/page.npy",vellum(1080,1400,31).astype(np.float32))
# --- a flight feather
h,w=512,128; Y,X=np.mgrid[0:h,0:w]; y=Y/h; x=(X/w-.5)*2; shaft=.10*np.sin(y*2.2); u=x-shaft
width=np.where(u<0,.55,.86)*np.clip(np.sin(np.clip((y-.03)/.97,0,1)*np.pi)**.42,0,1)*np.where(y>.88,np.clip((1-y)/.12,0,1)**.5,1)
barb=np.sin((Y+np.abs(u)*72)*1.05)*.5+.5; r=noise(h,w,1.2,5); split=noise(h,w,.9,8); s2=np.sin((Y+np.abs(u)*72)*.085+split*.35)
a=(np.abs(u)<width*(1-.10*(s2>.93))+r*.012)&~((s2>.965)&(np.abs(u)>width*.35)); down=(y<.16)&(np.abs(u)<.5*np.clip(y/.16,0,1)+.05*r)&(barb>.35); a|=down; a|=np.abs(u)<.035*(1-y*.6)+.01
base=.60+.16*barb+.05*r-.22*np.clip(y-.55,0,1)*2; c=np.dstack([base*.97,base,base*1.06]); band=np.exp(-((y-.86)/.09)**2); c*=1-.45*band[...,None]
q=np.abs(u)<.035*(1-y*.7)+.008; c[q]=np.array([.86,.82,.72]); A=gaussian_filter(a.astype(float),.6)
from PIL import Image
Image.fromarray((np.dstack([c.clip(0,1),A.clip(0,1)])*255).astype(np.uint8)).save(f"{ART}/tex/plume.webp",quality=88)
# --- the surfaces the game uses
for t in "coast_sand_01 seaside_rock forest_ground_05 weathered_planks old_planks_02 hessian_230 medieval_blocks_02 slate_floor_02 coral_fort_wall_01 wood_planks_grey cobblestone_floor_08 damp_sand".split():
    for k in ("diff","nor","arm"):
        f=f"{SRC}/tex/{t}_{k}.jpg"
        if os.path.exists(f): cv2.imwrite(f"{ART}/tex/{t}_{k}.jpg",cv2.resize(cv2.imread(f),(1024,1024) if k!="arm" else (512,512),interpolation=cv2.INTER_AREA),[cv2.IMWRITE_JPEG_QUALITY,86])
        else: print("missing",f)
