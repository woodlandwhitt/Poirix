#!/usr/bin/env python3
"""Turn pictures of the game into pen drawings: a firm contour, then hatching laid along three directions.
python3 sketch.py in.jpg out.webp [width] [fade]   White in the file is ink."""
import sys,numpy as np,cv2
from scipy.ndimage import gaussian_filter as G,map_coordinates
def ink(im,W=1280,fade=0.0,seed=2):
    h=int(im.shape[0]*W/im.shape[1]); im=cv2.resize(im,(W,h),interpolation=cv2.INTER_AREA); g=cv2.createCLAHE(2.2,(6,6)).apply(cv2.cvtColor(im,cv2.COLOR_BGR2GRAY)).astype(float)/255; g=cv2.bilateralFilter(g.astype(np.float32),9,.10,7).astype(float)
    r=np.random.default_rng(seed); n1=G(r.standard_normal((h,w:=W)),26); n1/=n1.std(); n2=G(r.standard_normal((h,w)),3); n2/=n2.std(); Y,X=np.mgrid[0:h,0:w].astype(float)
    n3=G(r.standard_normal((h,w)),1.1); n3/=n3.std()
    q=np.clip(g/(G(g,22)*1.02+.06),0,1.6)          # even out the light, so that dark things keep their drawing
    a,b=G(q,.95),G(q,1.6); D=19*a-18*b; line=np.clip(1-np.where(D>.70,1,1+np.tanh(5.0*(D-.70))),0,1)
    a,b=G(q,2.4),G(q,4.0); D=13*a-12*b; line=np.maximum(line,.85*np.clip(1-np.where(D>.58,1,1+np.tanh(4.5*(D-.58))),0,1))
    line=np.where(line>.12,line,0)
    t=np.clip(1-G(g,2.5),0,1)**1.15; out=np.clip(line*(.90+.12*n3.clip(-1.5,1)),0,1)
    for ang,f,th in ((52,.62,.42),(18,.58,.66),(98,.66,.82)):
        A=np.deg2rad(ang); u=X*np.cos(A)+Y*np.sin(A)+n1*4.2; v=-X*np.sin(A)+Y*np.cos(A); wob=G(r.standard_normal((h,w)),(9,9)); wob/=wob.std(); s=.5+.5*np.sin(u*f*2+wob*.55); w_=np.clip((t-th)*1.35,0,.62); brk=(np.sin(v*.045+n1*2.2+u*.35)>-.80); out=np.maximum(out,np.clip((s-(1-w_))/.22,0,1)*(.66+.10*n3.clip(-1.5,1))*(w_>0)*brk)
    if fade>0:
        d=np.maximum(np.abs(X/w-.5)*2,np.abs(Y/h-.5)*2)+n1*.045; out*=np.clip((1.02-d)/fade,0,1)
    return (np.clip(out,0,1)*255).astype(np.uint8)
if __name__=="__main__":
    im=cv2.imread(sys.argv[1]); W=int(sys.argv[3]) if len(sys.argv)>3 else 1280; o=ink(im,W,float(sys.argv[4]) if len(sys.argv)>4 else 0)
    if len(sys.argv)>5 and sys.argv[5]=="page":      # brown ink with alpha, to sit on a page
        rgba=np.dstack([np.full_like(o,28),np.full_like(o,42),np.full_like(o,70),(o*.80).astype(np.uint8)]); cv2.imwrite(sys.argv[2],rgba,[cv2.IMWRITE_WEBP_QUALITY,88])
    else: cv2.imwrite(sys.argv[2],o,[cv2.IMWRITE_WEBP_QUALITY,86])
