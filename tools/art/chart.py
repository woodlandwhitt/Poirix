#!/usr/bin/env python3
"""Poirix's sea chart, engraved: brown ink with alpha, to lie on the page. python3 chart.py <out.webp> [seed]"""
import sys,math,numpy as np,cairo,cv2
from scipy.ndimage import gaussian_filter as G,distance_transform_edt as DT
W,H=2080,1612; U=W/1000; r=np.random.default_rng(int(sys.argv[2]) if len(sys.argv)>2 else 5)
P={"crossing":(170,640),"market":(455,560),"gale":(745,420),"library":(520,230),"page":(850,130)}
Y,X=np.mgrid[0:H,0:W].astype(np.float32); X/=U; Y/=U
def noise(s,seed): q=G(np.random.default_rng(seed).standard_normal((H//4,W//4)),s*U/4); return cv2.resize((q/q.std()).astype(np.float32),(W,H),interpolation=cv2.INTER_CUBIC)
n=noise(24,1)*.55+noise(9,2)*.28+noise(4,3)*.13
def blob(c,a,b,k=.30,rot=0): dx,dy=X-c[0],Y-c[1]; q=np.deg2rad(rot); u,v=dx*np.cos(q)+dy*np.sin(q),-dx*np.sin(q)+dy*np.cos(q); return 1-np.hypot(u/a,v/b)+n*k
F=np.maximum.reduce([blob((158,652),66,44,rot=-12),blob((214,622),25,17),blob((475,560),108,55,.26,8),blob((560,590),34,24)]+[blob((745+dx,420+dy),a,b,.22) for dx,dy,a,b in ((-52,26,17,12),(-16,-2,21,15),(22,20,14,11),(50,-16,24,17),(8,-40,13,10),(-46,-30,11,9))]+[blob((520,232),74,46,.30,-10),blob((600,262),22,14),blob((850,130),58,42,.28),blob((330,770),30,12),blob((930,640),44,60,.3),blob((70,300),34,52,.3),blob((990,300),40,60,.3)])
land=F>0; sea=DT(~land)/U; inn=DT(land)/U; jit=noise(16,7)*1.1+noise(5,8)*.6
sf=cairo.ImageSurface(cairo.FORMAT_ARGB32,W,H); c=cairo.Context(sf); c.scale(U,U); c.set_line_cap(1); c.set_line_join(1)
def ink(a=1,w=1.): c.set_source_rgba(.20,.115,.065,a); c.set_line_width(w*1.35)
def line(p,a=.9,w=1.1,shake=.35,close=False):
    p=np.array(p,float); p=p+r.normal(0,shake,p.shape)*(.6); ink(a,w); c.move_to(*p[0])
    for i in range(1,len(p)): m=(p[i-1]+p[i])/2; c.curve_to(*(p[i-1]*.5+m*.5),*m,*p[i])
    if close: c.close_path()
    c.stroke()
# the winds: lines from the rose across the whole sea
R=(255,205)
for i in range(32):
    a=i*math.pi/16+.03; ink(.17 if i%2==0 else .09,.55); c.move_to(R[0]+math.cos(a)*44,R[1]+math.sin(a)*44); c.line_to(R[0]+math.cos(a)*1300,R[1]+math.sin(a)*1300); c.stroke()
L=np.zeros((H,W),np.float32)          # coast, water-lining and hachures, cut from the distance to the shore
band=lambda d,at,w: np.clip(1-np.abs(d-at)/w*1.0,0,1)
wipe=np.clip(1-(X-790)/90+noise(14,21)*.35+(Y-150)/130,0,1)          # the last island was never finished
L=np.maximum(L,np.clip(band(np.where(land,-inn,sea),0,1.25)*2,0,1)*(.95))
for at,w,al in ((4.2,.55,.75),(8.2,.5,.60),(13.2,.45,.47),(19.5,.42,.36),(27.5,.40,.27),(38,.38,.18)): L=np.maximum(L,np.clip(band(sea+jit*at*.07,at,w*1.3)*1.8,0,1)*min(1,al*1.25)*((noise(6,int(at*10))>-1.25-.0)|(at<9)))
hach=(np.sin((X*.55+Y*1.0+jit*1.4)*2.35)>.25)&land&(inn<7+3.5*noise(7,31)); shade=np.clip(1-inn/9,0,1); L=np.maximum(L,hach*shade*.62*((X+Y*.4)%1>-1))
L*=np.where((X>740)&(Y<230),wipe,1); land_=land&~((X>740)&(Y<230))
# hills, trees
def hill(x,y,s):
    p=[(x-s,y),(x-s*.55,y-s*.75),(x-s*.05,y-s*1.05),(x+s*.45,y-s*.7),(x+s,y)]; line(p,.8,.95)
    for i in range(6): t=i/6; q=x+s*(.02+t*.8); h=s*(1.0-t*1.02); line([(q,y-h),(q-s*.13,y-h*.25)],.55,.6,.2)
def tree(x,y,s):
    line([(x,y),(x,y-s*.5)],.8,.8)
    for k in range(7): a=k*.9; line([(x+math.cos(a)*s*.32,y-s*.8+math.sin(a)*s*.3),(x+math.cos(a+.7)*s*.42,y-s*.8+math.sin(a+.7)*s*.38)],.75,.75,.4)
for q in ((108,650,10),(126,664,12),(97,668,9),(405,585,11),(427,596,12),(446,598,10),(388,560,9),(560,590,9),(466,250,10),(482,262,11),(584,258,7),(930,610,13),(925,650,14),(948,680,12),(62,290,12),(74,320,13)): hill(*q)
for q in ((214,628,8),(140,640,8),(520,600,9),(536,592,8),(506,610,8),(560,560,8)): tree(*q)
def hatch(x0,y0,x1,y1,gap,a=.5,slope=0):
    x=x0
    while x<x1: line([(x,y0+slope*(x-x0)),(x,y1)],a,.55,.12); x+=gap
# the light
x,y=176,628; line([(x-9,y),(x-6,y-46),(x+6,y-46),(x+9,y)],.95,1.3); line([(x-9.5,y-46),(x+9.5,y-46)],.95,1.4); line([(x-5,y-46),(x-5,y-56),(x,y-63),(x+5,y-56),(x+5,y-46)],.95,1.1); hatch(x+1,y-44,x+8,y-1,1.7,.6)
for a in range(-60,61,20):
    for s in (0,180): q=math.radians(a/2+s); line([(x+math.cos(q)*13,y-52+math.sin(q)*13),(x+math.cos(q)*24,y-52+math.sin(q)*24)],.6,.8,.15)
# the market behind its walls
x,y=470,560; line([(x-52,y+4),(x-52,y-20),(x+52,y-20),(x+52,y+4)],.9,1.1)
for i in range(11): q=x-52+i*10; line([(q,y-20),(q,y-25),(q+5,y-25),(q+5,y-20)],.9,.9,.12)
for t in (-52,0,52): line([(x+t-8,y+6),(x+t-8,y-32),(x+t+8,y-32),(x+t+8,y+6)],.95,1.2,.2); line([(x+t-10,y-32),(x+t,y-46),(x+t+10,y-32)],.95,1.2,.2); hatch(x+t+1,y-30,x+t+7,y+4,1.6,.6); line([(x+t,y-46),(x+t,y-55),(x+t+8,y-52),(x+t,y-49)],.9,.8,.2)
for t in (-32,-18,20,34): line([(x+t-7,y-3),(x+t,y-15),(x+t+7,y-3)],.85,.9,.2); hatch(x+t+1,y-9,x+t+6,y-3,1.4,.5)
line([(x-5,y+6),(x-5,y-10),(x,y-16),(x+5,y-10),(x+5,y+6)],.9,1,.2)
# the stacks and the wind
for dx,dy,h in ((-52,26,30),(-16,-2,44),(22,20,34),(50,-16,52),(8,-40,28),(-46,-30,24)):
    x,y=745+dx,420+dy; w=9+h*.08; line([(x-w,y+2),(x-w*.75,y-h*.6),(x-w*.6,y-h),(x+w*.55,y-h*1.03),(x+w*.8,y-h*.5),(x+w,y+2)],.95,1.15); hatch(x+1,y-h+1,x+w*.85,y,1.7,.62)
    for k in range(3): line([(x-w*.6,y-h*(.25+k*.24)),(x-w*.1,y-h*(.22+k*.24))],.5,.6)
for k in range(4):
    y=336+k*11; p=[(655+i*9+k*8,y+math.sin(i*.5+k)*3.2) for i in range(int(15-k*2))]; e=p[-1]; p+= [(e[0]+9*math.sin(t),e[1]-7+7*math.cos(t)) for t in (.6,1.4,2.3,3.2,4.0,4.8)]; line(p,.6,.85,.15)
# the library, up to its knees in the sea
x,y=520,230; line([(x-44,y+8),(x-44,y-16),(x+44,y-16),(x+44,y+8)],.95,1.2)
for i in range(7): q=x-38+i*12.6; line([(q-4,y+8),(q-4,y-4),(q,y-10),(q+4,y-4),(q+4,y+8)],.85,.9,.12); hatch(q-3,y-5,q+3.5,y+7,1.3,.55)
line([(x-22,y-16)]+[(x-22*math.cos(t),y-18-28*math.sin(t)) for t in np.linspace(0,math.pi,14)]+[(x+22,y-16)],.95,1.25,.15); hatch(x+3,y-40,x+20,y-17,1.8,.5,.55); line([(x,y-46),(x,y-58)],.95,1.1)
for k in range(5): line([(x-58+i*7+k*4,y+13+k*4+math.sin(i*.9+k)*1.5) for i in range(16-k)],.5,.7,.15)
# the last page: a frame, and nothing in it
x,y=850,130; line([(x-22,y-29),(x+22,y-29),(x+22,y+27),(x-22,y+27),(x-22,y-29)],.55,1.0,.3)
# waves, scattered
for _ in range(260):
    x,y=r.uniform(40,960),r.uniform(45,735); i,j=min(H-1,int(y*U)),min(W-1,int(x*U))
    if sea[i,j]<46 or math.hypot(x-R[0],y-R[1])<78 or (560<x<930 and 655<y<760) or (285<x<430 and 395<y<500) or (560<x<760 and 80<y<180): continue
    s=r.uniform(5,8); line([(x-s*1.6,y),(x-s*.8,y-s*.42),(x,y),(x+s*.8,y-s*.42),(x+s*1.6,y)],.34,.75,.2)
# a sea-serpent, because he liked drawing them
def serpent(x,y,s):
    for k,(dx,w,h) in enumerate(((0,17,20),(33,14,15),(61,10,10))):
        a=[(x+dx*s-w*s*math.cos(t),y-h*s*math.sin(t)) for t in np.linspace(0,math.pi,14)]; b=[(x+dx*s-(w-7+k)*s*math.cos(t),y-(h-7+k)*s*math.sin(t)) for t in np.linspace(0,math.pi,12)]; line(a,.9,1.15,.15); line(b,.75,.8,.15)
        for t in np.linspace(.25,2.9,13): line([(x+dx*s-w*s*math.cos(t),y-h*s*math.sin(t)),(x+dx*s-(w-4)*s*math.cos(t+.1),y-(h-4)*s*math.sin(t+.1))],.6,.6,.1)
        line([(x+(dx-w-5)*s,y+1),(x+(dx-w+4)*s,y+2.5),(x+(dx-w+11)*s,y+1)],.6,.7,.1); line([(x+(dx+w-11)*s,y+1),(x+(dx+w-3)*s,y+2.5),(x+(dx+w+5)*s,y+1)],.6,.7,.1)
    hx,hy=x-34*s,y-26*s; line([(x-24*s,y),(x-31*s,y-9*s),(x-29*s,y-20*s),(hx+1*s,hy-3*s),(hx-9*s,hy+1*s),(hx-15*s,hy+5*s),(hx-6*s,hy+6*s),(hx-1*s,hy+8*s),(x-38*s,y-9*s),(x-36*s,y)],.95,1.15,.15); line([(hx-15*s,hy+5*s),(hx-22*s,hy+3*s),(hx-25*s,hy+6*s)],.8,.7,.1); ink(.95); c.arc(hx-3*s,hy+1.4*s,1.1*s,0,7); c.fill()
    for k in range(4): line([(hx+(2+k*1.6)*s,hy-(2-k*3.2)*s),(hx+(7+k*1.4)*s,hy-(6-k*3)*s)],.8,.8,.1)
serpent(372,455,.92)
def ship(x,y,s):
    line([(x-20*s,y-4*s),(x-15*s,y+5*s),(x+13*s,y+5*s),(x+20*s,y-7*s),(x-20*s,y-4*s)],.95,1.15,.15); hatch(x-13*s,y-2*s,x+15*s,y+4*s,1.6,.55)
    for m,h in ((-9,27),(3,33),(13,22)): line([(x+m*s,y-4*s),(x+m*s,y-(h+4)*s)],.95,1.0,.1); [line([(x+(m-6+k)*s,y-(h-1-k*11)*s),(x+(m-1)*s,y-(h-5-k*11)*s),(x+(m-6)*s,y-(h-10-k*11)*s),(x+(m+5)*s,y-(h-10-k*11)*s),(x+(m+8)*s,y-(h-5-k*11)*s),(x+(m+5)*s,y-(h-1-k*11)*s),(x+(m-6+k)*s,y-(h-1-k*11)*s)],.85,.85,.12) for k in range(2 if h>24 else 1)]
    line([(x-20*s,y-5*s),(x-29*s,y-13*s)],.9,1,.1); [line([(x-(26-i*13)*s,y+8*s),(x-(20-i*13)*s,y+6.4*s),(x-(14-i*13)*s,y+8*s)],.5,.7,.1) for i in range(4)]
ship(655,170,.95)
# the rose
for i in range(16):
    a=i*math.pi/8-math.pi/2; l=58 if i%4==0 else (42 if i%2==0 else 29); w=.24 if i%4==0 else .2; b=13 if i%4==0 else 10
    for s in (-1,1):
        c.move_to(*R); c.line_to(R[0]+math.cos(a+s*w)*b,R[1]+math.sin(a+s*w)*b); c.line_to(R[0]+math.cos(a)*l,R[1]+math.sin(a)*l); c.close_path(); ink(.85,.8)
        if s>0: c.fill_preserve()
        c.stroke()
for q in (33,36,20): ink(.7,.7); c.arc(*R,q,0,7); c.stroke()
def text(t,x,y,s,f="IM FELL English",it=True,a=.95,gap=0,turn=0):
    c.save(); c.translate(x,y); c.rotate(math.radians(turn)); c.select_font_face(f,cairo.FONT_SLANT_ITALIC if it else cairo.FONT_SLANT_NORMAL); c.set_font_size(s); w=sum(c.text_extents(ch).x_advance+gap for ch in t)-gap; q=-w/2; ink(a)
    for ch in t: c.move_to(q,0); c.show_text(ch); q+=c.text_extents(ch).x_advance+gap
    c.restore(); return w
text("N",R[0],R[1]-64,19,it=False)
sf.flush(); art=np.ndarray((H,W,4),np.uint8,sf.get_data())[...,3].astype(np.float32)/255; c.save(); c.set_operator(cairo.OPERATOR_CLEAR); c.paint(); c.restore()
for t,x,y,s in (("The Crossing",178,716,21),("Saltmarket",478,645,25),("The Long Gale",748,482,22),("The Drowned Library",520,300,21)): text(t,x,y,s,gap=1.0)
sf.flush(); names=np.ndarray((H,W,4),np.uint8,sf.get_data())[...,3].astype(np.float32)/255; c.save(); c.set_operator(cairo.OPERATOR_CLEAR); c.paint(); c.restore()
text("Here be nothing yet",850,192,13,a=.5,gap=.6)
text("S E A   O F   D R A F T S",330,372,19,it=False,a=.42,gap=3.0,turn=-9); text("the shallows",620,690,14,a=.5,gap=1,turn=4)
# scale
x,y=640,728
for i in range(6): ink(.8,.8); c.rectangle(x+i*24,y,24,5); (c.fill if i%2==0 else c.stroke)()
text("Leagues, or thereabouts",x+72,y-6,13,a=.75)
# the frame, with its degrees
for q,w in ((14,1.8),(18,.7),(27,.7),(30,1.1)): ink(.8,w); c.rectangle(q,q,1000-2*q,H/U-2*q); c.stroke()
i=0
for x in np.arange(18,982,24.1):
    if i%2==0: ink(.7); c.rectangle(x,18,24.1,9); c.rectangle(x,H/U-27,24.1,9); c.fill()
    i+=1
i=0
for y in np.arange(27,H/U-27,23.9):
    if i%2: ink(.7); c.rectangle(18,y,9,23.9); c.rectangle(973,y,9,23.9); c.fill()
    i+=1
sf.flush(); A=np.ndarray((H,W,4),np.uint8,sf.get_data())[...,3].astype(np.float32)/255
halo=1-np.clip(G(cv2.dilate(names,np.ones((9,9))),3)*1.5,0,1)*.92; A=np.maximum(A,art)
A=np.maximum(A*np.where((X>770)&(Y<215)&(X<975)&(Y>32),np.clip(wipe+.25,0,1),1),L)*halo; A=np.maximum(A,names)
frame=(X<31)|(X>969)|(Y<31)|(Y>H/U-31); A=np.where(frame&(L>0),np.ndarray((H,W,4),np.uint8,sf.get_data())[...,3]/255.,A)
wear=np.clip(.86+.17*noise(3,41)+.10*noise(40,42),.25,1.08); A=np.clip(A*wear,0,1); A=np.clip(cv2.resize(A,(1560,1209),interpolation=cv2.INTER_AREA)*1.25,0,.96); H,W=1209,1560
o=np.dstack([np.full((H,W),v,np.uint8) for v in (24,40,66)]+[(A*255).astype(np.uint8)]); cv2.imwrite(sys.argv[1],o,[cv2.IMWRITE_WEBP_QUALITY,90])
bg=np.full((H,W,3),(150,190,214),np.float32); cv2.imwrite("/tmp/map.jpg",(bg*(1-A[...,None])+np.array([24,40,66])*A[...,None]).astype(np.uint8))
