#!/usr/bin/env python3
"""How each picture should be stored on the phone. Run after the first import, then import again."""
import glob,re,os
R=os.path.join(os.path.dirname(os.path.abspath(__file__)),".."); n=0
def rule(p):
    if "/art/journal/" in p: return dict(mode=0,mip="false")
    if "/art/sky/" in p: return dict(mode=3,mip="false") if p.endswith(".hdr.import") else dict(mode=1,mip="false",q=0.93)
    if "/art/people/" in p and re.search(r"_(keys|flow|d)\.",p): return dict(mode=0,mip="false")
    if "/art/people/" in p: return dict(mode=2,hq="true",mip="true")
    if "/art/" in p: return dict(mode=2,mip="true",normal=1 if "_nor" in p or "ripple" in p else 2,limit=1024 if "_nor" in p else 512 if "_arm" in p else 0)      # colour is what the eye checks
for f in glob.glob(f"{R}/art/**/*.import",recursive=True):
    s=open(f).read()
    if 'importer="texture"' not in s: continue
    r=rule(f); t=re.sub(r"compress/mode=\d",f"compress/mode={r['mode']}",s); t=re.sub(r"mipmaps/generate=\w+",f"mipmaps/generate={r['mip']}",t); t=re.sub(r"compress/high_quality=\w+",f"compress/high_quality={r.get('hq','false')}",t); t=re.sub(r"compress/normal_map=\d",f"compress/normal_map={r.get('normal',0)}",t); t=re.sub(r"process/size_limit=\d+",f"process/size_limit={r.get('limit',0)}",t); t=re.sub(r"compress/lossy_quality=[\d.]+",f"compress/lossy_quality={r.get('q',0.7)}",t); t=re.sub(r"detect_3d/compress_to=\d","detect_3d/compress_to=0",t)
    if t!=s: open(f,"w").write(t); n+=1
print(n,"changed")
