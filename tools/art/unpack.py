#!/usr/bin/env python3
"""Turn each packed .glb into .gltf + .bin + pictures, so every picture has its own import settings. python3 unpack.py <folder>"""
import sys,os,glob,json,struct
D=sys.argv[1]
for f in sorted(glob.glob(f"{D}/*.glb")):
    n=os.path.basename(f)[:-4]; b=open(f,'rb').read(); l=struct.unpack('<I',b[12:16])[0]; j=json.loads(b[20:20+l]); body=b[28+l:]; views=j['bufferViews']; pic={}; seen={}
    role={}
    for m in j.get('materials',[]):
        t=j.get('textures',[]); g=lambda x:t[x['index']].get('source',t[x['index']].get('extensions',{}).get('EXT_texture_webp',{}).get('source')) if x else None
        for k,r in ((m.get('pbrMetallicRoughness',{}).get('baseColorTexture'),'diff'),(m.get('pbrMetallicRoughness',{}).get('metallicRoughnessTexture'),'arm'),(m.get('normalTexture'),'nor'),(m.get('occlusionTexture'),'arm'),(m.get('emissiveTexture'),'glow')):
            if k: role.setdefault(g(k),r)
    for i,im in enumerate(j.get('images',[])):
        v=views[im['bufferView']]; o=v.get('byteOffset',0); data=body[o:o+v['byteLength']]; ext='.png' if im['mimeType']=='image/png' else '.jpg'
        name=f"{n}_{i}_{role.get(i,'misc')}{ext}"; h=hash(data)
        if h in seen: name=seen[h]
        else: open(f"{D}/{name}",'wb').write(data); seen[h]=name
        pic[im['bufferView']]=1; j['images'][i]={"uri":name}
    out=bytearray(); new={}; keep=[]
    for i,v in enumerate(views):
        if i in pic: continue
        while len(out)%4: out.append(0)
        o=v.get('byteOffset',0); w=dict(v,byteOffset=len(out),buffer=0); out+=body[o:o+v['byteLength']]; new[i]=len(keep); keep.append(w)
    for a in j.get('accessors',[]):
        if 'bufferView' in a: a['bufferView']=new[a['bufferView']]
    j['bufferViews']=keep; j['buffers']=[{"uri":f"{n}.bin","byteLength":len(out)}]; open(f"{D}/{n}.bin",'wb').write(out); json.dump(j,open(f"{D}/{n}.gltf",'w'),separators=(',',':')); os.remove(f)
print(len(glob.glob(f"{D}/*.gltf")),"scans")
