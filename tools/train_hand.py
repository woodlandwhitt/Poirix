import numpy as np,torch,torch.nn as nn,torch.nn.functional as F,json,time,sys
torch.set_num_threads(2); torch.manual_seed(1)
D='/home/claude/work/qd/'; names=json.load(open(D+'names.json'))
X=np.concatenate([np.load(D+n.replace(' ','_')+'.npy') for n in names]); Y=np.repeat(np.arange(len(names)),12000)
rng=np.random.default_rng(1); te=np.arange(len(X))%12==0
Xt=torch.from_numpy(X[te]); Yt=torch.from_numpy(Y[te]); Xr=torch.from_numpy(X[~te]); Yr=torch.from_numpy(Y[~te]); del X
class Net(nn.Module):
    def __init__(s,k):
        super().__init__()
        s.c1=nn.Conv2d(1,16,3,padding=1); s.c2=nn.Conv2d(16,32,3,padding=1); s.c3=nn.Conv2d(32,64,3,padding=1)
        s.f1=nn.Linear(64*3*3,96); s.f2=nn.Linear(96,k); s.b1=nn.BatchNorm2d(16); s.b2=nn.BatchNorm2d(32); s.b3=nn.BatchNorm2d(64)
    def forward(s,x):
        x=F.max_pool2d(F.relu(s.b1(s.c1(x))),2); x=F.max_pool2d(F.relu(s.b2(s.c2(x))),2); x=F.max_pool2d(F.relu(s.b3(s.c3(x))),2)
        x=x.flatten(1); x=F.dropout(x,.15,s.training); x=F.relu(s.f1(x)); return s.f2(x)
net=Net(len(names)).to(memory_format=torch.channels_last); print(sum(p.numel() for p in net.parameters()))
B=256; E=int(sys.argv[1]) if len(sys.argv)>1 else 5; steps=E*(len(Xr)//B)
opt=torch.optim.AdamW(net.parameters(),lr=3e-3,weight_decay=1e-3); sch=torch.optim.lr_scheduler.OneCycleLR(opt,4e-3,total_steps=steps+1)
t=time.time(); k=0
for e in range(E):
    p=torch.randperm(len(Xr))
    for i in range(0,len(p)-B,B):
        j=p[i:i+B]; x=Xr[j].float().div_(255).view(-1,1,28,28)
        # A finger is not a mouse: vary scale, tilt and stroke strength.
        a=(torch.rand(len(x))-.5)*.5; sx=1+(torch.rand(len(x))-.5)*.35; sy=1+(torch.rand(len(x))-.5)*.35
        th=torch.zeros(len(x),2,3); th[:,0,0]=torch.cos(a)*sx; th[:,0,1]=-torch.sin(a)*sx; th[:,1,0]=torch.sin(a)*sy; th[:,1,1]=torch.cos(a)*sy; th[:,:,2]=(torch.rand(len(x),2)-.5)*.16
        x=F.grid_sample(x,F.affine_grid(th,x.shape,align_corners=False),align_corners=False); x=(x*(.8+.9*torch.rand(len(x),1,1,1))).clamp(0,1).contiguous(memory_format=torch.channels_last)
        l=F.cross_entropy(net(x),Yr[j],label_smoothing=.05); opt.zero_grad(); l.backward(); opt.step(); sch.step(); k+=1
        if k%400==0: print(e,k,steps,round(l.item(),3),int(time.time()-t),flush=True)
    net.eval()
    with torch.no_grad(): P=torch.cat([net(Xt[i:i+1000].float().div(255).view(-1,1,28,28)) for i in range(0,len(Xt),1000)])
    net.train(); top=P.topk(3,1).indices; print('epoch',e,'top1',(top[:,0]==Yt).float().mean().item(),'top3',(top==Yt[:,None]).any(1).float().mean().item(),flush=True)
torch.save(net.state_dict(),'/home/claude/work/net.pt')
net.eval(); acc={names[c]:round((top[Yt==c,0]==c).float().mean().item(),2) for c in range(len(names))}; print(sorted(acc.items(),key=lambda z:z[1])[:20])
# Fold batch norm into the convolutions and write 8-bit weights.
import struct
def fold(c,b):
    g=b.weight/torch.sqrt(b.running_var+b.eps); return c.weight*g[:,None,None,None],b.bias+(c.bias-b.running_mean)*g
out=[]
for c,b in [(net.c1,net.b1),(net.c2,net.b2),(net.c3,net.b3)]: out+=list(fold(c,b))
out+=[net.f1.weight,net.f1.bias,net.f2.weight,net.f2.bias]
with open('/home/claude/poirix/story/hand.bin','wb') as f:
    for w in out: 
        w=w.detach().numpy().astype('<f4').ravel(); s=np.abs(w).max()/32767; f.write(struct.pack('<If',len(w),s)); f.write(np.round(w/s).astype('<i2').tobytes())
json.dump(names,open('/home/claude/poirix/story/hand.json','w'))
np.save('/home/claude/work/hand_test.npy',Xt[::97].numpy()); np.save('/home/claude/work/hand_test_y.npy',P[::97].numpy())
