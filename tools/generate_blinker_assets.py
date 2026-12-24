#!/usr/bin/env python3
"""Blinker elite sounds: channel shimmer, vanish sweep, appear pop.
Synthesized locally, no external assets."""
import math, os, random, struct, wave
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
RATE = 22050
random.seed(20261227)
def write(path, samples):
    with wave.open(path, "wb") as out:
        out.setnchannels(1); out.setsampwidth(2); out.setframerate(RATE)
        out.writeframes(b"".join(struct.pack("<h", int(max(-1, min(1, s)) * 32767)) for s in samples))
def channel(path):
    s=[]
    for i in range(int(RATE*0.7)):
        t=i/RATE; env=math.sin(math.pi*t/0.7)
        f=500+1400*t
        s.append(env*(0.45*math.sin(2*math.pi*f*t)+0.25*math.sin(2*math.pi*f*2.01*t))*(0.7+0.3*math.sin(2*math.pi*18*t)))
    write(path,s)
def vanish(path):
    s=[]; noise=0.0
    for i in range(int(RATE*0.35)):
        t=i/RATE; noise=noise*0.6+random.uniform(-1,1)*0.4
        s.append(math.exp(-t*6)*(0.5*noise+0.45*math.sin(2*math.pi*(1600-3200*t)*t)))
    write(path,s)
def pop(path):
    s=[]
    for i in range(int(RATE*0.45)):
        t=i/RATE
        s.append(0.75*math.exp(-t*16)*math.sin(2*math.pi*(220+900*t)*t)
                 +0.35*math.exp(-t*9)*math.sin(2*math.pi*1560*t)
                 +0.25*math.exp(-t*5)*math.sin(2*math.pi*150*t))
    write(path,s)
if __name__=="__main__":
    channel(os.path.join(ROOT,"sounds","blink_channel.wav"))
    vanish(os.path.join(ROOT,"sounds","blink_vanish.wav"))
    pop(os.path.join(ROOT,"sounds","blink_pop.wav"))
