#!/usr/bin/env python3
"""The ancient journal, photographed in Blender's Cycles: the open book, its seal and its button.
python3 journal.py <download folder> <art folder> open|seal|button [samples]"""
import bpy,sys,math,numpy as np,random,os
from mathutils import Vector,noise
SRC,ART,WHAT=sys.argv[1:4]; SPP=int(sys.argv[4]) if len(sys.argv)>4 else 80
random.seed(8); bpy.ops.wm.read_factory_settings(use_empty=True); sc=bpy.context.scene; sc.render.engine='CYCLES'; sc.cycles.device='CPU'; sc.cycles.samples=SPP; sc.cycles.use_denoising=True; sc.cycles.max_bounces=5; sc.view_settings.view_transform='AgX'; sc.render.threads_mode='FIXED'; sc.render.threads=2
def img(p,data=False):
    i=bpy.data.images.load(p); i.colorspace_settings.name='Non-Color' if data else 'sRGB'; return i
def mat(name,tex=None,color=(.8,.8,.8),rough=.6,scale=1.0,bump=.4,tint=None,array=None,metal=0,coat=0):
    m=bpy.data.materials.new(name); m.use_nodes=True; n=m.node_tree.nodes; l=m.node_tree.links; b=n['Principled BSDF']; b.inputs['Roughness'].default_value=rough; b.inputs['Base Color'].default_value=(*color,1); b.inputs['Metallic'].default_value=metal; b.inputs['Coat Weight'].default_value=coat
    if tex or array is not None:
        uv=n.new('ShaderNodeTexCoord'); mp=n.new('ShaderNodeMapping'); mp.inputs['Scale'].default_value=(scale,)*3; l.new(uv.outputs['UV'],mp.inputs['Vector'])
        t=n.new('ShaderNodeTexImage'); t.image=array if array is not None else img(f"{SRC}/tex/{tex}_diff.jpg"); l.new(mp.outputs[0],t.inputs[0]); out=t.outputs[0]
        if tint: x=n.new('ShaderNodeMix'); x.data_type='RGBA'; x.blend_type='MULTIPLY'; x.inputs[0].default_value=1; l.new(out,x.inputs[6]); x.inputs[7].default_value=(*tint,1); out=x.outputs[2]
        l.new(out,b.inputs['Base Color'])
        if tex:
            nr=n.new('ShaderNodeTexImage'); nr.image=img(f"{SRC}/tex/{tex}_nor.jpg",True); l.new(mp.outputs[0],nr.inputs[0]); nm=n.new('ShaderNodeNormalMap'); nm.inputs[0].default_value=bump; l.new(nr.outputs[0],nm.inputs[1]); l.new(nm.outputs[0],b.inputs['Normal'])
            ar=n.new('ShaderNodeTexImage'); ar.image=img(f"{SRC}/tex/{tex}_arm.jpg",True); l.new(mp.outputs[0],ar.inputs[0]); sp=n.new('ShaderNodeSeparateColor'); l.new(ar.outputs[0],sp.inputs[0]); l.new(sp.outputs[1],b.inputs['Roughness'])
        else:
            bp=n.new('ShaderNodeBump'); bp.inputs['Strength'].default_value=bump; bp.inputs['Distance'].default_value=.02; l.new(t.outputs[0],bp.inputs['Height']); l.new(bp.outputs[0],b.inputs['Normal'])
    return m
def grid(name,nx,ny,f,m,smooth=True):
    v=[];uv=[]
    for j in range(ny+1):
        for i in range(nx+1): a,b=f(i/nx,j/ny); v.append(a); uv.append(b)
    fs=[(j*(nx+1)+i,j*(nx+1)+i+1,(j+1)*(nx+1)+i+1,(j+1)*(nx+1)+i) for j in range(ny) for i in range(nx)]
    me=bpy.data.meshes.new(name); me.from_pydata(v,[],fs); u=me.uv_layers.new()
    for p in me.polygons:
        p.use_smooth=smooth
        for li in p.loop_indices: u.data[li].uv=uv[me.loops[li].vertex_index]
    o=bpy.data.objects.new(name,me); sc.collection.objects.link(o); me.materials.append(m); return o
def area(at,to,size,power,col):
    d=bpy.data.lights.new('a','AREA'); d.size=size; d.energy=power; d.color=col; o=bpy.data.objects.new('a',d); o.location=at; o.rotation_euler=(Vector(to)-Vector(at)).to_track_quat('-Z','Y').to_euler(); sc.collection.objects.link(o)
def world(c,s): w=bpy.data.worlds.new('w'); sc.world=w; w.use_nodes=True; w.node_tree.nodes['Background'].inputs[0].default_value=(*c,1); w.node_tree.nodes['Background'].inputs[1].default_value=s
def prim(kind,m,**k): getattr(bpy.ops.mesh,'primitive_'+kind+'_add')(**k); o=bpy.context.object; o.data.materials.append(m); bpy.ops.object.shade_smooth(); return o
arr=np.load(f"{SRC}/page.npy"); H,W=arr.shape[:2]; pg=bpy.data.images.new('page',W,H); a=np.ones((H,W,4),np.float32); a[...,:3]=np.where(arr<=.04045,arr/12.92,((arr+.055)/1.055)**2.4) if False else arr; pg.colorspace_settings.name='sRGB'; pg.pixels.foreach_set(a[::-1].ravel()); pg.update()
PAGE=mat('page',array=pg,rough=.82,bump=.35); LEATHER=mat('leather','brown_leather',scale=1.6,tint=(.62,.40,.30),bump=.9); EDGE=mat('edge',array=pg,rough=.9,bump=.2,tint=(.80,.68,.50))
def feather(at,rot,L=7.5,Wd=1.25):
    m=bpy.data.materials.new('f'); m.use_nodes=True; n=m.node_tree.nodes; l=m.node_tree.links; t=n.new('ShaderNodeTexImage'); t.image=bpy.data.images.load(f"{ART}/tex/plume.webp"); b=n['Principled BSDF']; l.new(t.outputs[0],b.inputs['Base Color']); l.new(t.outputs[1],b.inputs['Alpha']); b.inputs['Roughness'].default_value=.6
    o=grid('quill',10,60,lambda u,v:(((u-.5)*Wd,v*L,.22+.9*math.sin(v*1.9)*.55+.10*math.sin(u*math.pi)),(u,1-v)),m); o.location=at; o.rotation_euler=rot
    s=mat('shaft',color=(.86,.80,.66),rough=.35); c=bpy.data.curves.new('s','CURVE'); c.dimensions='3D'; c.bevel_depth=.045; sp=c.splines.new('POLY'); sp.points.add(12)
    for i in range(13): v=-.42+i/12*1.0; sp.points[i].co=(0,v*L,.22+.9*math.sin(max(v,-.42)*1.9)*.55,1); sp.points[i].radius=1.5-1.1*i/12
    q=bpy.data.objects.new('s',c); sc.collection.objects.link(q); c.materials.append(s); q.location=at; q.rotation_euler=rot
if WHAT=='open':
    X=lambda px:(px-960)/100; Y=lambda py:(540-py)/100; G=716
    world((.10,.13,.20),.55)
    T=mat('table','wood_table_worn',scale=1.0,tint=(.50,.40,.34),bump=.8); grid('table',2,2,lambda u,v:((-12+24*u,-8+16*v,-.55),(u*2.2,v*1.45)),T)
    def rag(k,s,amp=.055): return amp*(noise.noise(Vector((k*7.0,s*3.1,.5)))+.6*noise.noise(Vector((k*23.0,s*9.7,1.5)))+.3*noise.noise(Vector((k*61.0,s*5.3,2.5))))
    def leafs(side,w,top,bot,lift,m,seed,layers=False):
        def f(u,v):
            x=u*w; y=top+(bot-top)*v; r=0
            if u>.985: x+=rag(v,seed)
            if v<.012: y+=rag(u+3,seed)
            if v>.988: y+=rag(u+9,seed)
            z=lift*(1-math.exp(-x*2.3))*(1+.05*math.sin(x*.55))-.028*max(0,x-w*.72)**2+.014*noise.noise(Vector((x*.8,y*.8,seed)))
            return ((X(G)+side*x,y,z),((u if side>0 else 1-u)*.98+.01,1-v*.98-.01))
        return grid('leaf',150,110,f,m)
    for side,w in ((1,11.0),(-1,11.0)):
        for k in range(7): leafs(side,w+.10-.02*k+.03*random.random(),Y(104)+.05*random.random(),Y(972)-.05*random.random(),.30+.035*k,EDGE,k*3.3+side)
        leafs(side,w,Y(106),Y(968),.58,PAGE,20+side)
    def cover(u,v):
        x=X(G)-11.75+23.5*u; y=Y(60)+(Y(1012)-Y(60))*v; e=min(min(u,1-u)*23.5,min(v,1-v)*9.5); return ((x,y,-.42+.32*min(1,e/.16)**.5 if e<.16 else -.10),(u*4.4,v*1.9))
    grid('cover',400,180,cover,LEATHER)
    brass=mat('brass',color=(.72,.50,.22),rough=.32,metal=1)
    for px,py,rz in ((1812,78,0),(1812,996,-math.pi/2)):
        me=bpy.data.meshes.new('c'); me.from_pydata([(0,0,0),(-1.0,0,0),(0,-1.0,0),(0,0,.12),(-1.0,0,.12),(0,-1.0,.12)],[],[(3,4,5),(0,1,4,3),(1,2,5,4),(2,0,3,5)]); o=bpy.data.objects.new('c',me); sc.collection.objects.link(o); me.materials.append(brass); o.location=(X(px)+.55,Y(py)+(.12 if rz==0 else -.12),-.12); o.rotation_euler=(0,0,rz)
        b=o.modifiers.new('b','BEVEL'); b.width=.035; b.segments=3
    glass=mat('glass',color=(.03,.035,.05),rough=.05,coat=1); prim('cylinder',glass,radius=.52,depth=.62,location=(X(1862),Y(330),-.2),vertices=48); prim('torus',glass,major_radius=.27,minor_radius=.085,location=(X(1862),Y(330),.14)); prim('cylinder',mat('inkw',color=(.004,.004,.010),rough=.02),radius=.24,depth=.02,location=(X(1862),Y(330),.13),vertices=40)
    feather((X(1760),Y(1010),.62),(.0,.10,-.62),6.4,1.05)
    area((-7.5,6.5,6.5),(0,0,0),1.6,620,(1.0,.66,.36)); area((8.5,5.0,9),(2,0,0),6,430,(.86,.92,1.0)); area((1,-9,9),(2,0,0),7,170,(1.0,.88,.74))
    cam=bpy.data.cameras.new('c'); cam.type='ORTHO'; cam.ortho_scale=19.2; o=bpy.data.objects.new('c',cam); o.location=(0,0,20); sc.collection.objects.link(o); sc.camera=o; sc.render.resolution_x=1920; sc.render.resolution_y=1080; sc.view_settings.exposure=.12
elif WHAT=='seal':
    sc.render.film_transparent=True; world((.5,.45,.42),.5); wax=mat('wax',color=(.33,.012,.012),rough=.30,coat=.35); wax.node_tree.nodes['Principled BSDF'].inputs['Subsurface Weight'].default_value=.12
    def blob(u,v):
        a=u*2*math.pi; r=v*(1+.055*math.sin(a*3+1)+.045*math.sin(a*5+2.2)+.03*math.sin(a*9)); z=.16
        if v>.80: z=.16+.13*math.sin((v-.80)/.20*math.pi)-.16*max(0,(v-.93)/.07)**2
        z+=.012*noise.noise(Vector((math.cos(a)*r*4,math.sin(a)*r*4,0))); ring=.035*math.exp(-((v-.70)/.018)**2); return ((math.cos(a)*r,math.sin(a)*r,z+ring),(u,v))
    grid('wax',180,90,blob,wax)
    c=bpy.data.curves.new('t','FONT'); c.body='P'; c.size=1.15; c.extrude=.035; c.bevel_depth=.022; c.align_x='CENTER'; c.align_y='CENTER'; c.font=bpy.data.fonts.load(f"{ART}/../fonts/IMFellEnglish-Italic.ttf"); o=bpy.data.objects.new('t',c); o.location=(-.02,.03,.17); sc.collection.objects.link(o); c.materials.append(wax)
    area((-2.2,2.4,2.4),(0,0,0),.9,70,(1,.86,.72)); area((2.5,-1.5,3),(0,0,0),2,22,(.8,.88,1))
    cam=bpy.data.cameras.new('c'); cam.type='ORTHO'; cam.ortho_scale=2.35; o=bpy.data.objects.new('c',cam); o.location=(0,0,8); sc.collection.objects.link(o); sc.camera=o; sc.render.resolution_x=sc.render.resolution_y=460
else:
    sc.render.film_transparent=True; world((.35,.38,.45),.7)
    for side in (1,-1):
        for k in range(6): grid('l',60,20,lambda u,v,k=k,side=side:((side*u*(3.0-.03*k),(v-.5)*3.9,.10+.05*k+.52*math.sin(min(1,u*1.12)*math.pi)**.8*(1-u*.45)),(u,v)),PAGE if k==5 else EDGE)
    grid('cv',40,10,lambda u,v:(((u-.5)*6.6,(v-.5)*4.3,-.02+.10*abs(u-.5)),(u*2.6,v*1.6)),LEATHER)
    ink=mat('i',color=(.05,.03,.02),rough=.6)
    for i in range(7):
        c=bpy.data.curves.new('k','CURVE'); c.dimensions='3D'; c.bevel_depth=.018; sp=c.splines.new('POLY'); sp.points.add(20); y=1.25-i*.36; w=random.uniform(1.4,2.1)
        for j in range(21): u=.16+j/20*w/3; sp.points[j].co=(-u*3,y+.05*math.sin(j*1.9+i),.38+.52*math.sin(min(1,u*1.12)*math.pi)**.8*(1-u*.45)+.012,1)
        q=bpy.data.objects.new('k',c); sc.collection.objects.link(q); c.materials.append(ink)
    feather((1.0,-1.2,.72),(.35,.12,-.42),3.9,.72)
    area((-4,4,5),(0,0,0),1.6,330,(1,.80,.58)); area((5,-2,6),(0,0,0),4,130,(.85,.92,1))
    cam=bpy.data.cameras.new('c'); cam.lens=62; o=bpy.data.objects.new('c',cam); o.location=(0,-8.6,9.4); o.rotation_euler=(Vector((0,.1,.3))-Vector(o.location)).to_track_quat('-Z','Y').to_euler(); sc.collection.objects.link(o); sc.camera=o; sc.render.resolution_x=504; sc.render.resolution_y=450
sc.render.image_settings.file_format='PNG'; sc.render.image_settings.color_mode='RGBA'; sc.render.filepath=f"/tmp/journal_{WHAT}.png"; bpy.ops.render.render(write_still=True)
from PIL import Image
im=Image.open(f"/tmp/journal_{WHAT}.png"); os.makedirs(f"{ART}/journal",exist_ok=True)
if WHAT=='open':
    im.convert('RGB').save(f"{ART}/journal/open.webp",quality=92,method=6)
    l=im.convert('RGBA').crop((716,96,1836,986)); from PIL import ImageDraw,ImageFilter; m=Image.new('L',l.size,0); ImageDraw.Draw(m).rectangle((4,12,1098,868),fill=255); l.putalpha(m.filter(ImageFilter.GaussianBlur(2))); l.resize((840,668)).save(f"{ART}/journal/leaf.webp",quality=88)
else: im.save(f"{ART}/journal/{WHAT}.webp",quality=92)
print('saved',WHAT)
