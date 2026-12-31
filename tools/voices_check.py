#!/usr/bin/env python3
"""Listen back to every line with a speech recogniser and flag any that do not say what was written. python3 voices_check.py <work folder>"""
import json,os,sys,re,difflib
import soundfile as sf,librosa
from faster_whisper import WhisperModel
W=sys.argv[1]; ROOT=os.path.join(os.path.dirname(os.path.abspath(__file__)),".."); S=json.load(open(f"{ROOT}/story/script.json")); m=WhisperModel("base.en",device="cpu",compute_type="int8",cpu_threads=2); F=f"{W}/heard.json"; H=json.load(open(F)) if os.path.exists(F) else {}
w=lambda s: re.sub(r"[^a-z0-9 ]","",re.sub(r"[-—–]"," ",s.lower()).replace("colour","color")).split()
for l in S["lines"].values():
    f=f"{W}/dry/{l['id']}.wav"
    if not os.path.exists(f): continue
    t=os.path.getmtime(f)
    if H.get(l['id'],{}).get('t')!=t: a,sr=sf.read(f,dtype='float32'); s,_=m.transcribe(librosa.resample(a,orig_sr=sr,target_sr=16000),language="en",beam_size=3,initial_prompt="Poirix, Mara, Finn, Vance, Caul, Saltmarket."); H[l['id']]={"t":t,"heard":" ".join(x.text for x in s).strip()}
    a,b=w(l.get("say",l["text"])),w(H[l['id']]["heard"]); r=difflib.SequenceMatcher(None," ".join(a)," ".join(b)).ratio(); H[l['id']]["match"]=round(r,3)
    if r<.9: print(f"{r:.2f} {l['id']}: wrote: {l.get('say',l['text'])}\n        heard: {H[l['id']]['heard']}")
json.dump(H,open(F,"w"),indent=1); print(len(H),"heard; mean match",round(sum(h['match'] for h in H.values())/max(1,len(H)),3))
