#!/usr/bin/env python3
"""Thief elite sounds: coin snatch jingle, escape whistle.
Synthesized locally, no external assets."""
import math, os, random, struct, wave
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
RATE = 22050
random.seed(20261228)
def write(path, samples):
    with wave.open(path, "wb") as out:
        out.setnchannels(1); out.setsampwidth(2); out.setframerate(RATE)
        out.writeframes(b"".join(struct.pack("<h", int(max(-1, min(1, s)) * 32767)) for s in samples))
def snatch(path):
    s=[]
    notes=[1568,2093,2637,2093,3136]
    for i in range(int(RATE*0.55)):
        t=i/RATE; idx=min(int(t/0.09),len(notes)-1); lt=t-idx*0.09
        f=notes[idx]
        s.append(0.55*math.exp(-lt*18)*math.sin(2*math.pi*f*t)
                 +0.25*math.exp(-lt*22)*math.sin(2*math.pi*f*2.76*t))
    write(path,s)
def escape(path):
    s=[]
    for i in range(int(RATE*0.6)):
        t=i/RATE; f=900+700*math.sin(2*math.pi*3*t)-500*t
        env=math.sin(math.pi*t/0.6)
        s.append(env*0.4*math.sin(2*math.pi*f*t))
    write(path,s)
if __name__=="__main__":
    snatch(os.path.join(ROOT,"sounds","thief_snatch.wav"))
    escape(os.path.join(ROOT,"sounds","thief_escape.wav"))
