#!/usr/bin/env python3
"""The cast, photographed by a model: FLUX.2 klein 4B (black-forest-labs, Apache 2.0) through stable-diffusion.cpp. None of them exists.
python3 people.py <sd-cli> <models folder> <out folder>"""
import subprocess,sys,os
SD,M,OUT=sys.argv[1:4]; os.makedirs(OUT,exist_ok=True)
END=" Lips closed, looking into the lens, head upright and centred, arms down at the sides and hands out of frame. Waist-up portrait photograph, facing the camera straight on, standing. Seamless plain mid-grey backdrop, evenly lit. Soft overcast daylight from the front left, 50mm lens, everything in sharp focus, natural unretouched skin with pores and fine lines, real fabric texture, muted colours, 35mm film still from a period drama."
P={"finn":"A ferryman aged 28. Freckled wind-reddened skin, tousled sandy-red hair, short patchy beard, tired green eyes, the start of a crooked friendly smile. Thick navy wool fisherman's jumper with a frayed collar under an open worn oilskin coat.",
"mara":"A lighthouse keeper, a woman aged 67. Weathered wind-chapped face with deep wrinkles, deep-set grey eyes, silver hair loosely pinned with stray strands, dry calm expression. Old oiled-canvas coat buttoned over a high dark wool collar.",
"vance":"A dealer in drawings, an elegant Black woman aged 48. Close-cropped greying hair, high cheekbones, amused appraising eyes, small gold hoop earrings. Deep plum velvet coat with a high collar and an amber silk scarf.",
"poirix":"A gaunt man aged 58, once a great draughtsman. Mediterranean features, long grey-streaked black hair swept back, short grey beard, crooked nose, hollow tired dark eyes. Collarless linen shirt blotted with black ink, worn charcoal wool waistcoat, a smear of ink on one cheekbone.",
"caul":"A blind old monk aged 78. Thin kind face with deep wrinkles, open pale clouded milky eyes, wispy white beard, shaved head. Coarse undyed brown wool habit with a deep hood lying back on the shoulders, plain wooden beads.",
"bess":"A net mender, a sturdy woman aged 54. Broad ruddy sunburnt face, laughing blue eyes, grey-blonde hair in a thick plait over one shoulder, faded headscarf. Patched canvas apron over a mustard wool dress.",
"hobb":"A lean old retired soldier aged 74. Brown weathered South Asian face, heavy white moustache, stern white eyebrows, upright bearing. Faded red military tunic with tarnished brass buttons, threadbare at the collar.",
"ilka":"A shy woman aged 32. Pale Slavic features, faint dark circles under grey-blue eyes, dark brown hair in a loose untidy braid, soft uncertain expression. Moss-green knitted shawl over a cream linen blouse.",
"dunmore":"A big heavyset harbourmaster aged 45. Flushed round face, thick dark side whiskers, harassed raised eyebrows. Navy wool coat with two rows of brass buttons, black peaked cap pushed back on his head."}
SEED={"finn":21,"mara":7,"vance":33,"poirix":5,"caul":14,"bess":9,"hobb":3,"ilka":27,"dunmore":18}
# The market traders are met briefly, so theirs are a little smaller.
for k in (sys.argv[4].split(',') if len(sys.argv)>4 else P):
    o=f"{OUT}/{k}.png"
    if os.path.exists(o): continue
    subprocess.run([SD,"--diffusion-model",f"{M}/klein-q8.gguf","--llm",f"{M}/qwen3-4b-q4.gguf","--vae",f"{M}/flux2-vae.safetensors","-p",P[k]+END,"--cfg-scale","1.0","--steps","4","-W",*(("496","-H","720") if k in ("bess","hobb","ilka","dunmore") else ("576","-H","832")),"-t","2","--mmap","--seed",str(SEED[k]),"-o",o],stdout=subprocess.DEVNULL,stderr=subprocess.STDOUT)
    print(k,os.path.exists(o),flush=True)
