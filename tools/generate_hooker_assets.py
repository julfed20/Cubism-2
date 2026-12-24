#!/usr/bin/env python3
"""Hooker elite sounds: cast whoosh, catch clank, chain snap.
Synthesized locally, no external assets."""
import math, os, random, struct, wave
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
RATE = 22050
random.seed(20261226)
def write(path, samples):
    with wave.open(path, "wb") as out:
        out.setnchannels(1); out.setsampwidth(2); out.setframerate(RATE)
        out.writeframes(b"".join(struct.pack("<h", int(max(-1, min(1, s)) * 32767)) for s in samples))
def cast(path):
    s=[]; noise=0.0
    for i in range(int(RATE*0.5)):
        t=i/RATE; env=math.sin(math.pi*t/0.5)
        noise=noise*0.7+random.uniform(-1,1)*0.3
        s.append(env*(0.5*noise+0.25*math.sin(2*math.pi*(900-900*t)*t)))
    write(path,s)
def catch(path):
    s=[]
    for i in range(int(RATE*0.45)):
        t=i/RATE
        s.append(0.7*math.exp(-t*9)*math.sin(2*math.pi*620*t)+0.4*math.exp(-t*14)*math.sin(2*math.pi*1240*t)+0.3*math.exp(-t*5)*math.sin(2*math.pi*180*t))
    write(path,s)
def snap(path):
    s=[]; noise=0.0
    for i in range(int(RATE*0.35)):
        t=i/RATE; noise=noise*0.45+random.uniform(-1,1)*0.55
        s.append(math.exp(-t*12)*(0.65*noise+0.45*math.sin(2*math.pi*(1500-2500*t)*t)))
    write(path,s)
if __name__=="__main__":
    cast(os.path.join(ROOT,"sounds","hook_cast.wav"))
    catch(os.path.join(ROOT,"sounds","hook_catch.wav"))
    snap(os.path.join(ROOT,"sounds","hook_snap.wav"))
