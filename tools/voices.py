#!/usr/bin/env python3
"""Voice every line with VoxCPM2 (Hugging Face: openbmb/VoxCPM2, Apache 2.0) through audio.cpp on the CPU.
First each character's voice is designed from its description, then every line is spoken in that voice.
python3 voices.py <audiocpp_cli> <voxcpm2.gguf> <work folder> refs|lines"""
import json,os,sys,subprocess
CLI,MODEL,W,STEP=sys.argv[1:5]; ROOT=os.path.join(os.path.dirname(os.path.abspath(__file__)),"..")
S=json.load(open(f"{ROOT}/story/script.json")); os.makedirs(f"{W}/refs",exist_ok=True); os.makedirs(f"{W}/raw",exist_ok=True)
REF={"poirix":"I used to think the hard part was beginning. It isn't. Any fool can begin. The hard part is to stop, and look, and leave it be.",
"mara":"Well, you can stand there dripping, or you can come in and make yourself useful. The kettle's on. It's always on. Mind the step.",
"finn":"So I said to him, that's not a rope, that's an eel. And he said, well, it's holding, isn't it? And I'll be honest with you, it was.",
"vance":"Now, let me tell you what I see. I see a careful hand, an impatient eye, and somebody who skipped breakfast to finish it.",
"caul":"Come in, come in. There's a chair somewhere to your left. I'd tell you what colour it was, but I'm afraid we never discussed it.",
"bess":"You want to try mending a net in a gale, my love! You catch your own sleeve, then your own hair, then the cat, and then your dinner!",
"hobb":"Thirty years in the regiment. Rain every day of it. Nobody tells you that. They tell you about the trumpets.",
"ilka":"I am sorry to bother you. I know you are busy. It is only a small thing. It is almost nothing, really.",
"dunmore":"Right! Who's moved the tide tables? I had them in my hand! I had them in this very hand not two minutes ago!",
"keeper":"The water was cold, and the water was dark, and I counted the waves, one, and one, and one.",
"heron":"I do not beg. I have never begged. I have stood on one leg in the worst of winter, and I did not ask for summer.",
"archivist":"Shelf nine. Third row. A letter, unsent. I have it here. I have everything here. I have been waiting to be asked."}
SEED={k:101+i for i,k in enumerate(REF)}
import zlib
hash_=lambda s: zlib.crc32(s.encode())
def run(reqs,extra=[]):
    # A rare take never stops talking: give each batch fifteen minutes.
    p=f"{W}/_req.json"; json.dump({"requests":reqs},open(p,"w"),indent=1)
    subprocess.run([CLI,"--task","tts","--family","voxcpm2","--model",MODEL,"--backend","cpu","--threads","2","--request-sequence",p]+extra,stdout=subprocess.DEVNULL,timeout=900)
if STEP in ("refs","all"):
    for k,t in REF.items():
        o=f"{W}/refs/{k}.wav"
        if os.path.exists(o): continue
        subprocess.run([CLI,"--task","tts","--family","voxcpm2","--model",MODEL,"--backend","cpu","--threads","2","--text",f"({S['cast'][k]['voice']}){t}","--seed",str(SEED[k]),"--out",o],stdout=subprocess.DEVNULL); print(k,flush=True)
if STEP in ("lines","all"):
    order=["finn","mara","keeper","poirix","caul","heron","archivist","bess","hobb","ilka","dunmore","vance"]
    todo=[l for w in order for l in S["lines"].values() if l["who"]==w and not os.path.exists(f"{W}/raw/{l['id']}.wav")]
    only=sys.argv[5].split(",") if len(sys.argv)>5 else None
    todo=[l for l in todo if not only or l["id"] in only]
    T=f"{W}/tries.json"; tries=json.load(open(T)) if os.path.exists(T) else {}      # a take that failed is not tried the same way twice
    for i in range(0,len(todo),5):
        part=todo[i:i+5]
        for l in part: tries[l["id"]]=tries.get(l["id"],0)+1
        json.dump(tries,open(T,"w"))
        try: run([{"id":l["id"],"text":f"({l['how']}){l.get('say',l['text'])}","voice_ref":f"{W}/refs/{l['who']}.wav","seed":700+(hash_(l["id"])%997)+1000*(tries[l["id"]]-1)} for l in part],["--out-dir",f"{W}/raw"])
        except subprocess.TimeoutExpired: print("gave up on a take",flush=True)
        print(i+len(part),"of",len(todo),flush=True)
