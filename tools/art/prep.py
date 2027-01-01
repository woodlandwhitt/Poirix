#!/usr/bin/env python3
"""Thin the scans for a phone and write them to art/. python3 prep.py <download folder> <out folder> [names]"""
import bpy,sys,os,math,random,json
SRC,OUT=sys.argv[1],sys.argv[2]; ONLY=sys.argv[3].split(',') if len(sys.argv)>3 else None
# name: (kind, triangles kept, texture size)
J={"coastal_cliff_01":("solid",15000,2048),"coastal_cliff_02":("solid",13000,2048),"coastal_cliff_04":("solid",18000,2048),"namaqualand_cliff_01":("solid",7000,1024),"namaqualand_cliff_02":("solid",9000,2048),
"mountainside":("solid",8000,2048),"rock_face_01":("solid",5000,1024),"coast_line_01":("patch",16000,2048),"coast_rocks_01":("patch",16000,2048),"coast_land_rocks_02":("patch",9000,1024),"coast_land_rocks_03":("patch",9000,1024),
"coast_rocks_05":("solid",5000,1024),"namaqualand_boulder_02":("solid",2600,1024),"namaqualand_boulder_05":("solid",700,1024),"boulder_01":("solid",1500,1024),
"modular_wooden_pier":("parts",9000,1024),"modular_fort_01":("parts",28000,1024),"dutch_ship_large_01":("solid",22000,1024),"dutch_ship_medium":("solid",16000,1024),"large_castle_door":("solid",4500,1024),
"dead_tree_trunk_02":("solid",3000,1024),"dead_quiver_trunk":("solid",1600,1024),"dead_tree_trunk":("solid",2000,1024),"island_tree_01":("tree",26000,1024),"island_tree_02":("tree",18000,1024),"quiver_tree_01":("solid",9000,1024),
"Lantern_01":("solid",3500,512),"wooden_lantern_01":("solid",3000,512),"treasure_chest":("solid",4000,512),"wine_barrel_01":("solid",1800,512),"wooden_crate_01":("solid",1500,512),"wooden_barrels_01":("parts",3500,512),
"wicker_basket_01":("solid",2600,512),"wooden_table_02":("solid",1500,512),"wooden_stool_01":("solid",1200,512),"brass_candleholders":("solid",3000,512),"wooden_bookshelf_worn":("solid",1500,512),
"book_encyclopedia_set_01":("solid",2500,512),"decorative_book_set_01":("solid",3000,512),"fishermans_hat":("solid",1500,512),"lambis_shell":("solid",2200,512),"large_iron_gate":("solid",5000,512),
"marble_bust_01":("solid",17000,2048),"gothic_statue":("solid",16000,2048),"horse_statue_01":("solid",8000,1024),"lion_head":("solid",6000,1024),"grass_medium_01":("foliage",420,512),"grass_medium_02":("foliage",380,512),
"shrub_01":("foliage",1200,512),"searsia_lucida":("foliage",4000,512),"root_cluster_01":("solid",5000,1024),"spinning_wheel_01":("solid",4000,512),"seadogs_compass":("solid",3000,512),"wooden_bucket_01":("solid",1600,512)}
random.seed(4)
FROM={"boulder_01":("namaqualand_boulder_04",.62)}      # our name: (the scan it comes from, scale)
def tris(o): o.data.calc_loop_triangles(); return len(o.data.loop_triangles)
def decimate(o,n):
    import bmesh
    for i in range(4):
        t=tris(o)
        if t<=n*1.08: return
        if i>=1:
            # Split points along seams stop the collapse: weld them once.
            bm=bmesh.new(); bm.from_mesh(o.data); bmesh.ops.remove_doubles(bm,verts=bm.verts,dist=max(o.dimensions)*(2e-5 if i<2 else 1.2e-3)); bm.to_mesh(o.data); bm.free()
        m=o.modifiers.new("d","DECIMATE"); m.ratio=n/t; m.use_collapse_triangulate=True
        bpy.context.view_layer.objects.active=o; bpy.ops.object.modifier_apply(modifier="d")
def select(l):
    bpy.ops.object.select_all(action='DESELECT')
    for o in l: o.select_set(True)
    bpy.context.view_layer.objects.active=l[0]
def thin(o,n,grow):
    """Leaves: keep a random share of the loose pieces and make each a little larger."""
    import bmesh
    bm=bmesh.new(); bm.from_mesh(o.data); bm.faces.ensure_lookup_table(); seen=set(); isl=[]
    for f in bm.faces:
        if f.index in seen: continue
        st=[f]; seen.add(f.index); g=[]
        while st:
            a=st.pop(); g.append(a)
            for e in a.edges:
                for b in e.link_faces:
                    if b.index not in seen: seen.add(b.index); st.append(b)
        isl.append(g)
    total=sum(len(f.verts)-2 for f in bm.faces); keep=min(1,n/total)
    kill=[]; s=min(grow,(1/keep)**.42) if keep<1 else 1
    for g in isl:
        if random.random()>keep: kill+=g
        elif s>1.01:
            vs={v for f in g for v in f.verts}; c=sum((v.co for v in vs),vs.copy().pop().co*0)/len(vs)
            for v in vs: v.co=c+(v.co-c)*s
    bmesh.ops.delete(bm,geom=kill,context='FACES'); bm.to_mesh(o.data); bm.free()
rep={}
for name,(kind,n,ts) in J.items():
    if ONLY and name not in ONLY: continue
    src=FROM.get(name,(name,1))[0]; p=f"{SRC}/models/{src}/{src}.gltf"; out=f"{OUT}/{name}.glb"
    if not os.path.exists(p): print("MISSING",name); continue
    if os.path.exists(out) and not ONLY: continue
    bpy.ops.wm.read_factory_settings(use_empty=True)
    try: bpy.ops.import_scene.gltf(filepath=p)
    except Exception as e: print("IMPORT",name,e); continue
    ms=[o for o in bpy.data.objects if o.type=='MESH']
    for o in ms:
        o.data=o.data.copy() if o.data.users>1 else o.data
    select(ms); bpy.ops.object.parent_clear(type='CLEAR_KEEP_TRANSFORM'); bpy.ops.object.transform_apply(location=True,rotation=True,scale=True)
    for o in [o for o in bpy.data.objects if o.type!='MESH']: bpy.data.objects.remove(o)
    for o in ms:
        if o.data.shape_keys: o.shape_key_clear()
    before=sum(tris(o) for o in ms)
    if kind in("solid","patch"):
        if len(ms)>1: select(ms); bpy.ops.object.join()
        ms=[bpy.context.view_layer.objects.active or ms[0]]; ms=[o for o in bpy.data.objects if o.type=='MESH']; decimate(ms[0],n)
    elif kind=="parts":
        for o in ms: decimate(o,max(60,int(n*tris(o)/before)))
    elif kind=="foliage":
        for o in ms: thin(o,max(120,n*tris(o)/before),2.2)
    elif kind=="tree":
        select(ms); 
        if len(ms)>1: bpy.ops.object.join()
        o=[o for o in bpy.data.objects if o.type=='MESH'][0]; select([o]); bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.separate(type='MATERIAL'); bpy.ops.object.mode_set(mode='OBJECT')
        ms=[o for o in bpy.data.objects if o.type=='MESH']
        for o in ms:
            leaf=any(w in (o.data.materials[0].name if o.data.materials else '').lower() for w in ("leaf","leaves","twig","branch"))
            print("   ",name,o.data.materials[0].name if o.data.materials else None,tris(o),leaf)
            nm=(o.data.materials[0].name if o.data.materials else '').lower()
            if 'branch' in nm: thin(o,n*.16,2.6)
            elif leaf: thin(o,n*.62,5.6)
            else: decimate(o,int(n*.22))
    ms=[o for o in bpy.data.objects if o.type=='MESH']
    lo=[min((o.matrix_world@v.co)[i] for o in ms for v in o.data.vertices) for i in range(3)]; hi=[max((o.matrix_world@v.co)[i] for o in ms for v in o.data.vertices) for i in range(3)]
    k=FROM.get(name,(name,1))[1]
    if k!=1:
        for o in ms:
            for v in o.data.vertices: v.co*=k
        lo=[x*k for x in lo]; hi=[x*k for x in hi]
    if kind!="parts":
        c=((lo[0]+hi[0])/2,(lo[1]+hi[1])/2,lo[2] if kind!="patch" else 0)
        for o in ms:
            for v in o.data.vertices: v.co.x-=c[0]; v.co.y-=c[1]; v.co.z-=c[2]
    for o in ms:
        if kind in("solid","patch","parts"): 
            for f in o.data.polygons: f.use_smooth=True
    for im in bpy.data.images:
        if im.size[0]>ts: im.scale(ts,int(ts*im.size[1]/im.size[0]))
    fol=kind in("foliage","tree")
    bpy.ops.export_scene.gltf(filepath=out,export_format='GLB',export_image_format='AUTO' if fol else 'JPEG',export_jpeg_quality=86,export_yup=True,export_apply=True,export_animations=False)
    after=sum(tris(o) for o in ms); rep[name]=dict(tris=after,size=[round(hi[i]-lo[i],2) for i in range(3)],parts=[o.name for o in ms][:40])
    print("DONE",name,before,"->",after,rep[name]["size"],round(os.path.getsize(out)/1e6,2),"MB",flush=True)
json.dump(rep,open(f"{OUT}/_report.json","w"),indent=1)
