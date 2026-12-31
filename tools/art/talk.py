#!/usr/bin/env python3
"""Film every spoken line. Ditto (Ant Group, Apache 2.0) moves the portrait to the recorded voice, through audio.cpp.
python3 talk.py <audiocpp_cli> <ditto.gguf> <voices> <2x portraits> <art folder> <work> [ids]"""
import sys,os,json,subprocess,numpy as np,glob,shutil
CLI,GG,VO,PO,ART,WK=sys.argv[1:7]; R=os.path.join(os.path.dirname(os.path.abspath(__file__)),"..",".."); S=json.load(open(f"{R}/story/script.json")); FACE=json.load(open(f"{ART}/people/faces.json"))
