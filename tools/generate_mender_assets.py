#!/usr/bin/env python3
"""Mender elite sounds: channel hum + heal chime. Synthesized."""
import math, os, struct, wave
ROOT=os.path.dirname(os.path.dirname(os.path.abspath(__file__))); RATE=22050
def write(path,samples):
    with wave.open(path,"wb") as out:
        out.setnchannels(1);out.setsampwidth(2);out.setframerate(RATE)
        out.writeframes(b"".join(struct.pack("<h",int(max(-1,min(1,s))*32767)) for s in samples))
def channel(path):
    s=[]
    for i in range(int(RATE*1.1)):
        t=i/RATE; env=math.sin(math.pi*t/1.1)
        s.append(env*0.45*(math.sin(2*math.pi*(320+180*t)*t)+0.5*math.sin(2*math.pi*(480+270*t)*t)))
    write(path,s)
def heal(path):
    s=[]
    for i in range(int(RATE*0.7)):
        t=i/RATE; v=0
        for k,f in enumerate((523,659,784)):
            lt=t-0.12*k
            if lt>=0: v+=0.4*math.exp(-lt*6)*math.sin(2*math.pi*f*lt)
        s.append(v)
    write(path,s)
if __name__=="__main__":
    channel(os.path.join(ROOT,"sounds","mender_channel.wav"))
    heal(os.path.join(ROOT,"sounds","mender_heal.wav"))
