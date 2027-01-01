#!/usr/bin/env python3
"""Download the CC0 scans this game is built from (Poly Haven). python3 fetch.py <folder>"""
import json,os,sys,urllib.request as u
from concurrent.futures import ThreadPoolExecutor
OUT=sys.argv[1]
MODELS={ # id: texture resolution
 "coastal_cliff_01":"2k","coastal_cliff_02":"2k","coastal_cliff_04":"2k","namaqualand_cliff_01":"1k","namaqualand_cliff_02":"2k","mountainside":"2k","rock_face_01":"1k",
 "coast_line_01":"4k","coast_rocks_01":"4k","coast_land_rocks_02":"2k","coast_land_rocks_03":"2k","coast_rocks_05":"1k","namaqualand_boulder_02":"1k","namaqualand_boulder_05":"1k","namaqualand_boulder_04":"1k",
 "modular_wooden_pier":"2k","modular_fort_01":"2k","dutch_ship_large_01":"2k","dutch_ship_medium":"2k","large_castle_door":"1k","dead_tree_trunk_02":"1k","dead_quiver_trunk":"1k","dead_tree_trunk":"1k",
 "island_tree_01":"2k","island_tree_02":"2k","quiver_tree_01":"1k","Lantern_01":"1k","wooden_lantern_01":"1k","treasure_chest":"1k","wine_barrel_01":"1k","wooden_crate_01":"1k","wooden_barrels_01":"1k","wicker_basket_01":"1k",
 "wooden_table_02":"1k","wooden_stool_01":"1k","brass_candleholders":"1k","wooden_bookshelf_worn":"1k","book_encyclopedia_set_01":"1k","decorative_book_set_01":"1k","fishermans_hat":"1k","lambis_shell":"1k","large_iron_gate":"1k",
 "marble_bust_01":"2k","gothic_statue":"2k","horse_statue_01":"1k","lion_head":"1k","grass_medium_01":"1k","grass_medium_02":"1k","shrub_01":"1k","searsia_lucida":"1k","root_cluster_01":"1k","spinning_wheel_01":"1k","seadogs_compass":"1k","wooden_bucket_01":"1k"}
TEX={"coast_sand_01":"1k","damp_sand":"1k","coast_sand_rocks_02":"1k","seaside_rock":"1k","aerial_beach_01":"1k","rocky_trail_02":"1k","cobblestone_floor_08":"1k","medieval_blocks_02":"1k","weathered_planks":"1k","old_planks_02":"1k","wood_planks_grey":"1k","brown_leather":"1k","leather_red_03":"1k","worn_planks":"1k","rough_linen":"1k","hessian_230":"1k","coral_fort_wall_01":"1k","low_tide_rocks":"1k","forest_ground_05":"1k","slate_floor_02":"1k","marble_01":"1k","wood_table_worn":"1k"}
HDRI={"belfast_sunset_puresky":"2k","qwantani_sunset_puresky":"2k","rosendal_park_sunset_puresky":"2k","overcast_soil_puresky":"2k","kloppenheim_07_puresky":"2k","qwantani_night_puresky":"2k","qwantani_moonrise_puresky":"2k","kloofendal_misty_morning_puresky":"2k","kloofendal_overcast_puresky":"2k","industrial_sunset_puresky":"2k","qwantani_dawn_puresky":"2k","wasteland_clouds_puresky":"2k","pizzo_pernice_puresky":"2k","table_mountain_2_puresky":"2k"}
def get(url,p):
    if os.path.exists(p) and os.path.getsize(p)>0: return
    os.makedirs(os.path.dirname(p),exist_ok=True)
    for i in range(4):
        try:
            b=u.urlopen(u.Request(url,headers={"User-Agent":"Poirix/1"}),timeout=120).read(); open(p,'wb').write(b); return
        except Exception as e: err=e
    print("FAILED",url,err)
def info(i): return json.load(u.urlopen(u.Request("https://api.polyhaven.com/files/"+i,headers={"User-Agent":"Poirix/1"}),timeout=60))
def model(kv):
    i,r=kv; f=info(i)
    if "gltf" not in f: return print("no gltf",i)
    r=r if r in f["gltf"] else sorted(f["gltf"])[0]; g=f["gltf"][r]["gltf"]; d=f"{OUT}/models/{i}"
    get(g["url"],f"{d}/{i}.gltf")
    for k,v in g["include"].items(): get(v["url"],f"{d}/{k}")
    # Leaves come with a separate cut-out: fold it into the colour picture's alpha.
    for key in f:
        if key.lower().endswith("alpha"):
            rr=r if r in f[key] else sorted(f[key])[0]; p=f"{d}/{key}.png"; get(f[key][rr]["png"]["url"],p)
            stem=f"{i}_leaves" if key.lower().startswith("leaves") else i; src=f"{d}/textures/{stem}_diff_{r}.jpg"
            if not os.path.exists(src): print("no colour for",key,i); continue
            from PIL import Image
            a=Image.open(p).convert("L"); c=Image.open(src).convert("RGB"); a=a.resize(c.size); c.putalpha(a); c.save(src[:-3]+"png")
            t=open(f"{d}/{i}.gltf").read().replace(f"textures/{stem}_diff_{r}.jpg",f"textures/{stem}_diff_{r}.png"); open(f"{d}/{i}.gltf","w").write(t)
    print("model",i)
def tex(kv):
    i,r=kv
    try: f=info(i)
    except Exception as e: return print("no texture",i)
    for key,name in [("Diffuse","diff"),("nor_gl","nor"),("arm","arm"),("Displacement","disp")]:
        if key in f and r in f[key] and "jpg" in f[key][r]: get(f[key][r]["jpg"]["url"],f"{OUT}/tex/{i}_{name}.jpg")
    print("tex",i)
def hdri(kv):
    i,r=kv
    try: get(info(i)["hdri"][r]["hdr"]["url"],f"{OUT}/hdri/{i}.hdr"); print("hdri",i)
    except Exception as e: print("no hdri",i,e)
ONLY=sys.argv[2].split(",") if len(sys.argv)>2 else None
with ThreadPoolExecutor(4) as ex:
    for fn,d in [(hdri,HDRI),(tex,TEX),(model,MODELS)]: list(ex.map(fn,[x for x in d.items() if not ONLY or x[0] in ONLY]))
