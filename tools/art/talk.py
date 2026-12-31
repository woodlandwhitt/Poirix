#!/usr/bin/env python3
"""Teach the photographs to speak.

A video of every line would be hours of computing and a gigabyte of film. Instead, Ditto (Ant Group, Apache 2.0) listens to each
recording and says how the face should move; the most different faces it asks for are rendered once from the portrait with
LivePortrait's renderer; and the game blends between them, frame by frame, along the way each point of the face travels.

python3 talk.py motion|keys <ditto onnx folder> <voices .wav folder> <2x portraits> <poirix folder> <work> [names]"""
import sys,os,json,re,glob,pickle,numpy as np,cv2,onnxruntime as ort,soundfile as sf,librosa
from scipy.special import softmax
from scipy.optimize import nnls
from scipy.ndimage import gaussian_filter as G
STEP,M,VO,PO,ROOT,WK=sys.argv[1:7]; S=json.load(open(f"{ROOT}/story/script.json")); os.makedirs(WK,exist_ok=True); so=ort.SessionOptions(); so.intra_op_num_threads=2; so.log_severity_level=3; ses={}
def net(n,**f):
    if n not in ses: ses[n]=ort.InferenceSession(f"{M}/{n}.onnx",so,providers=['CPUExecutionProvider'])
    return ses[n].run(None,f)
class Safe(pickle.Unpickler):          # the settings file is a pickle: allow arrays and nothing else
    def find_class(s,m,n):
        if (m.split('.')[0],n) in {('numpy','_reconstruct'),('numpy','ndarray'),('numpy','dtype'),('numpy','scalar')}: return super().find_class(m,n)
        raise pickle.UnpicklingError(f"refused {m}.{n}")
CFG=Safe(open(f"{M}/v0.4_hubert_cfg_pytorch.pkl",'rb')).load()['default_kwargs']; CH=CFG['ch_info']; KS=[('scale',1),('pitch',66),('yaw',66),('roll',66),('t',3),('exp',63)]
deg=lambda v:(softmax(v.reshape(-1,66),axis=1)*np.arange(66)).sum(1)*3-97.5
CAST=[w for w in ("finn","mara","vance","poirix","caul","bess","hobb","ilka","dunmore")]; SEEN=set(S["seen"]); SEEN|={l["id"] for l in S["lines"].values() if l["who"]=="vance"}
ONLY=sys.argv[7].split(',') if len(sys.argv)>7 else CAST
FEEL=[(3,r"laugh|delight|thrilled|grinning|happy|triumph|friendly|smil|enjoy|savour|amused|teas|wry|fond"),(2,r"afraid|alarm|frighten|nervous|unsettled|whispering, half"),(5,r"asham|sad|remorse|holding together|small,|overcome|moved|guilty|embarrass|bitter|tired"),(6,r"astonish|disbeliev|surprised"),(0,r"harassed|booming|blunt|bone dry|gruff")]
def feeling(how):
    e=np.zeros(8,np.float32); e[4]=8
    for i,p in FEEL:
        if re.search(p,how): e[i]=8.4; break
    return softmax(e)
# ---------------------------------------------------------------- what the voice asks of the face
def hear(a):
    n=int(np.ceil(len(a)/16000*25)); L=6480; pad=np.concatenate([np.zeros(L-int(7*.04*16000)),a,np.zeros(L)]).astype(np.float32); out=[]
    for i in range(0,n,5): c=pad[int(i*640):int(i*640)+L]; out.append(net('hubert',input_values=c[None])[0].reshape(-1,1024)[-14:-4].reshape(5,2,1024).mean(1))
    return np.concatenate(out)[:n]
T=1000; b=np.cos((np.arange(T+1)/T+8e-3)/(1+8e-3)*np.pi/2)**2; b/=b[0]; ACP=np.cumprod(1-np.clip(1-b[1:]/b[:-1],0,.999))
def dream(kp,cond,rng,steps=24):
    tm=[int(x) for x in np.linspace(-1,T-1,steps+1)][::-1]; x=rng.standard_normal((1,80,265)).astype(np.float32)
    for t,u in zip(tm[:-1],tm[1:]):
        e,x0=net('lmdm_v0.4_hubert',x=x,cond_frame=kp,cond=cond,time_cond=np.array([t],np.int64))
        if u<0: x=x0; break
        a,an=ACP[t],ACP[u]; s=np.sqrt((1-a/an)*(1-an)/(1-a)); x=(x0*np.sqrt(an)+np.sqrt(1-an-s*s)*e+s*rng.standard_normal(x.shape)).astype(np.float32)
    return x
def move(wav,how,seed):
    a,sr=sf.read(wav); a=a if a.ndim==1 else a.mean(1); a=librosa.resample(a.astype(np.float32),orig_sr=sr,target_sr=16000); f=hear(a); n=len(f); rng=np.random.default_rng(seed); s=CH['x_s_info_lst'][0]
    kp0=np.concatenate([(s[k].reshape(-1)-1 if k=='scale' else s[k].reshape(-1)) for k,_ in KS]).astype(np.float32)[None]; kp=kp0.copy()
    extra=np.concatenate([feeling(how),np.concatenate(CH['eye_open_lst'],0)[0].ravel(),np.concatenate(CH['eye_ball_lst'],0)[0].ravel(),np.asarray(CH['sc']).ravel()]).astype(np.float32); res=None; i=0
    f=np.concatenate([f,np.repeat(f[-1:],160,0)])
    while res is None or res.shape[1]<n:
        c=f[i:i+80]; c=np.concatenate([c,np.repeat(extra[None],80,0)],1)[None].astype(np.float32); p=dream(kp,c,rng)
        if res is None: res=p
        else: w=(np.arange(10)/10.)[None,:,None]; res=np.concatenate([res[:,:-10],res[:,-10:]*(1-w)+p[:,:10]*w,p[:,10:]],1).astype(np.float32)
        q=res.copy()
        for j in range(res.shape[1]): res[:,j,:202]=q[:,max(0,j-1):j+2,:202].mean(1)
        kp=kp0.copy(); kp[:,:202]=res[:,-11,:202]; i+=70
    r=res[0,:n]; lo,hi=np.asarray(CFG['v_min_max_for_clip'])[:2]; r=np.clip(r,lo,hi); at={}; o=0
    for k,d in KS: at[k]=r[:,o:o+d]; o+=d
    pose=np.stack([deg(at[k]) for k in ('pitch','yaw','roll')],1); return at['exp'],pose
LIP=[6,12,14,17,19,20]; EYE=[11,13,15,16,18]; A=np.full((21,3),.45,np.float32); A[LIP]=1.2; A[EYE]=0; A=A.ravel(); WGT=np.full((21,3),.5); WGT[LIP]=1; WGT[EYE]=0; WGT=WGT.ravel()
def fit(D,K,most=3):
    """Each face as a mixture of a few key faces and the face at rest."""
    W=np.zeros((len(D),len(K))); B=(K*WGT).T; big=.02*np.abs(B).max(); BB=np.vstack([B,np.full((1,len(K)),big)])
    for i,d in enumerate(D*WGT):
        w,_=nnls(BB,np.append(d,0)); 
        if most and (w>0).sum()>most: k=np.argsort(-w)[:most]; v,_=nnls(BB[:,k],np.append(d,0)); w=np.zeros(len(K)); w[k]=v
        W[i]=w/max(1,w.sum())
    return W
if STEP=="motion":
    # Vance names what you draw in a word or two: hear those in one breath, then cut them apart.
    N=[l for l in S["lines"].values() if l["id"].startswith("n_") and l["who"] in ONLY and os.path.exists(f"{VO}/{l['id']}.wav") and not os.path.exists(f"{WK}/{l['id']}.npz")]
    for g in range(0,len(N),12):
        A_=[]; at=[]; n=0
        for l in N[g:g+12]: a,sr=sf.read(f"{VO}/{l['id']}.wav"); a=librosa.resample((a if a.ndim==1 else a.mean(1)).astype(np.float32),orig_sr=sr,target_sr=16000); a=np.pad(a,(0,(-len(a))%640)); at.append((l["id"],n,len(a)//640)); a=np.pad(a,(0,640*12)); n+=len(a)//640; A_.append(a)
        if A_:
            sf.write(f"{WK}/_n.wav",np.concatenate(A_),16000); e,p=move(f"{WK}/_n.wav","dry, warm",g)
            for i,o,k in at: np.savez(f"{WK}/{i}.npz",exp=e[o:o+k],pose=p[o:o+k])
            print("names",g+len(at),"of",len(N),flush=True)
    for who in ONLY:
        for l in S["lines"].values():
            o=f"{WK}/{l['id']}.npz"; w=f"{VO}/{l['id']}.wav"
            if l["who"]!=who or l["id"] not in SEEN or os.path.exists(o) or not os.path.exists(w): continue
            e,p=move(w,l["how"],sum(map(ord,l["id"]))); np.savez(o,exp=e,pose=p); print(l["id"],len(e),flush=True)
# ---------------------------------------------------------------- the faces themselves
def turn(p,y,r):
    p,y,r=np.deg2rad([p,y,r]); X=np.array([[1,0,0],[0,np.cos(p),-np.sin(p)],[0,np.sin(p),np.cos(p)]]); Y=np.array([[np.cos(y),0,np.sin(y)],[0,1,0],[-np.sin(y),0,np.cos(y)]]); Z=np.array([[np.cos(r),-np.sin(r),0],[np.sin(r),np.cos(r),0],[0,0,1]]); return (Z@Y@X).T
def crop(im,c,s,d): M_=np.array([[d/s,0,(s/2-c[0])*d/s],[0,d/s,(s/2-c[1])*d/s]]); return cv2.warpAffine(im,M_,(d,d),flags=cv2.INTER_AREA if s>d else cv2.INTER_CUBIC,borderMode=cv2.BORDER_REPLICATE)
def find(im,al):
    h,w=im.shape[:2]; ys=np.where((al>.5).sum(1)>w*.04)[0]; top=ys[0]; row=al[top+int(h*.11)]>.5; xs=np.where(row)[0]; c=np.array([xs.mean(),top+h*.155]); s=h*.34
    for _ in range(4):
        L=net('landmark203',input=(crop(im,c,s,224).astype(np.float32)/255).transpose(2,0,1)[None])[0].reshape(203,2)*224*s/224+(c-s/2); lo,hi=L.min(0),L.max(0); s=max(hi-lo)*1.5; c=(lo+hi)/2+[0,-.1*s]
    s=max(hi-lo)*2.3; return (lo+hi)/2+[0,-.125*s],s,L
def hem(who):
    """The colour of their coat where the photograph ends, and how wide they are there."""
    q=cv2.imread(f"{ROOT}/art/people/{who}.webp",cv2.IMREAD_UNCHANGED).astype(float)/255; r=q[int(len(q)*.93):]; a=r[...,3]>.9; c=np.median(r[a][:,:3][:,::-1],0); xs=np.where(a.mean(0)>.5)[0]; return [round(float(v),4) for v in (*c,xs[0]/q.shape[1],xs[-1]/q.shape[1])]
def drift(who):
    """Where the skin goes in each expression: gently, over the whole jaw, because a mouth opening is a change of picture and not a movement."""
    n=384; at=cv2.imread(f"{ROOT}/art/people/{who}_keys.webp"); K=[at[(i//6)*n:(i//6+1)*n,(i%6)*n:(i%6+1)*n] for i in range(18)]; dis=cv2.DISOpticalFlow_create(cv2.DISOPTICAL_FLOW_PRESET_MEDIUM); g=lambda q,s:cv2.GaussianBlur(cv2.cvtColor(q,cv2.COLOR_BGR2GRAY),(0,0),s); fl=np.zeros((64*3,64*6,3),np.uint8)
    for i,q in enumerate(K):
        f=dis.calc(g(K[0],1.5),g(q,1.5),None) if i else np.zeros((n,n,2)); f=cv2.resize(np.dstack([G(f[...,0],13),G(f[...,1],13)]).astype(np.float32),(64,64),interpolation=cv2.INTER_AREA); y,x=divmod(i,6); fl[y*64:(y+1)*64,x*64:(x+1)*64]=np.dstack([np.zeros((64,64)),np.clip(127.5+f[...,1]*5,0,255),np.clip(127.5+f[...,0]*5,0,255)]).round()
    cv2.imwrite(f"{ROOT}/art/people/{who}_flow.png",fl)
    # The renderer sets its faces down a hair away from the photograph: line them up.
    F=f"{ROOT}/art/people/faces.json"; J=json.load(open(F)); r=J[who]; b=cv2.imread(f"{ROOT}/art/people/{who}.webp",cv2.IMREAD_UNCHANGED)[...,:3]; H,W=b.shape[:2]; Y,X=np.mgrid[0:n,0:n].astype(np.float32)
    B=cv2.remap(b,((r[0]+(X+.5)/n*r[2])*W-.5).astype(np.float32),((r[1]+(Y+.5)/n*r[3])*H-.5).astype(np.float32),cv2.INTER_LINEAR); d=np.median(dis.calc(g(B,1),g(K[0],1),None)[90:330,100:290].reshape(-1,2),0); r[0]=round(float(r[0]-d[0]/n*r[2]),5); r[1]=round(float(r[1]-d[1]/n*r[3]),5); json.dump(J,open(F,"w")); print(who,"set down",d.round(2))
def keys(who):
    count=10 if who in ("bess","hobb","ilka","dunmore") else 16
    im=cv2.cvtColor(cv2.imread(f"{PO}/{who}_2x.png"),cv2.COLOR_BGR2RGB); al=cv2.imread(f"{ROOT}/art/people/{who}.webp",cv2.IMREAD_UNCHANGED)[...,3].astype(float)/255; h,w=im.shape[:2]; c,s,L=find(im,al); C=crop(im,c,s,512)
    x=(cv2.resize(C,(256,256),interpolation=cv2.INTER_AREA).astype(np.float32)/255).transpose(2,0,1)[None]; out=dict(zip(("pitch","yaw","roll","t","exp","scale","kp"),net('motion_extractor',image=x))); fs=net('appearance_extractor',image=x)[0]
    R=turn(*(float(deg(out[k])[0]) for k in ("pitch","yaw","roll"))); sc=float(out['scale'].ravel()[0]); kp=out['kp'].reshape(21,3); ex=out['exp'].reshape(21,3); t=out['t'].ravel()
    def place(d): k=(kp@R+ex+d.reshape(21,3))*sc; k[:,:2]+=t[:2]; return k[None].astype(np.float32)
    xs=place(np.zeros(63)); ratio=float(np.asarray(CH['x_s_info_lst'][0]['scale']).ravel()[0])/sc
    def render(d):
        xd=net('stitch_network',kp_source=xs,kp_driving=place(d))[0]; f=net('warp_network_ori',feature_3d=fs,kp_source=xs,kp_driving=xd)[0]; return (net('decoder',feature=f)[0][0].transpose(1,2,0).clip(0,1)*255).astype(np.uint8)
    ids=[l["id"] for l in S["lines"].values() if l["who"]==who and os.path.exists(f"{WK}/{l['id']}.npz")]; Dl={}; P={}
    for i in ids: z=np.load(f"{WK}/{i}.npz"); e=z['exp']; base=e[:3].mean(0); Dl[i]=(e-base)*A*ratio; P[i]=z['pose']-z['pose'][:3].mean(0)
    D=np.concatenate(list(Dl.values())); K=[D[np.argmax(((D*WGT)**2).sum(1))]]
    while len(K)<count: W=fit(D,np.array(K),0); err=(((D-W@np.array(K))*WGT)**2).sum(1); K.append(D[np.argmax(err)])
    K=np.array(K); W=fit(D,K); print(who,len(D),"frames; left over",round(float(np.sqrt((((D-W@K)*WGT)**2).sum(1).mean())/np.sqrt(((D*WGT)**2).sum(1).mean())),3),flush=True)
    eye=np.asarray(CFG['delta_eye_arr']); shut=eye[np.argmax((eye**2).sum(1))]; E=np.zeros((21,3)); E[EYE]=1; faces=[]
    for i,d in enumerate([np.zeros(63),shut*E.ravel()]+list(K)): faces.append(render(d)); print('  face',i,flush=True)
    n=384; at=np.zeros((n*3,n*6,3),np.uint8); faces+=[faces[0]]*(18-len(faces))
    for i,q in enumerate(faces): y,xx=divmod(i,6); at[y*n:(y+1)*n,xx*n:(xx+1)*n]=cv2.resize(q,(n,n),interpolation=cv2.INTER_AREA)
    cv2.imwrite(f"{ROOT}/art/people/{who}_keys.webp",cv2.cvtColor(at,cv2.COLOR_RGB2BGR),[cv2.IMWRITE_WEBP_QUALITY,92])
    F=f"{ROOT}/art/people/faces.json"; J=json.load(open(F)) if os.path.exists(F) else {}; J[who]=[round(float(v),5) for v in ((c[0]-s/2)/w,(c[1]-s/2)/h,s/w,s/h)]+[round(float(L[:,1].max()/h),5)]+hem(who); json.dump(J,open(F,"w")); drift(who)
    os.makedirs(f"{ROOT}/art/talk",exist_ok=True)
    for i in ids:
        W=fit(Dl[i],K); q=np.zeros((len(W),9),np.uint8); k=np.argsort(-W,1)[:,:3]; q[:,:3]=k+2; q[:,3:6]=np.round(np.take_along_axis(W,k,1)*255); q[:,6:]=np.clip(np.round(128+P[i]*6),0,255); q.tofile(f"{ROOT}/art/talk/{i}.bin")
if STEP=="drift":
    for who in ONLY: drift(who)
if STEP=="keys":
    for who in ONLY: keys(who)
