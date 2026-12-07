"""Deterministic arcade ramp cues; standard-library waveform synthesis, no AI or source recordings."""
import math,struct,wave
from pathlib import Path
for name,duration in [('ramp_boing',.48),('ramp_land',.22)]:
    values=[];phase=0
    for i in range(int(22050*duration)):
        t=i/22050;u=t/duration
        hz=(180+560*math.exp(-u*5)*(1+.3*math.sin(u*25))) if name=='ramp_boing' else 100-65*u
        phase+=math.tau*hz/22050
        envelope=math.sin(math.pi*min(1,u*12)) if u<1/12 else math.exp(-u*5)
        sample=(math.sin(phase)+.25*math.sin(phase*2))*envelope*.55
        values.append(struct.pack('<h',int(max(-1,min(1,sample))*24000)))
    with wave.open(str((Path(__file__).resolve().parents[1]/'assets/audio')/(name+'.wav')),'wb') as out:out.setnchannels(1);out.setsampwidth(2);out.setframerate(22050);out.writeframes(b''.join(values))
