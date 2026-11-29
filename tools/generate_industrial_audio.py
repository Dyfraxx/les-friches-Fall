"""Original procedural industrial audio. Never overwrite user-provided music."""
import math,random,wave,array
from pathlib import Path
out=Path(__file__).resolve().parents[1]/"assets/friches/audio"
out.mkdir(parents=True,exist_ok=True)
sr=22050
rng=random.Random(9381)
def write(name,samples):
    p=out/(name+".wav")
    if p.exists():return
    peak=max(1,max(abs(x) for x in samples))
    data=array.array("h",(int(max(-1,min(1,x/peak)) * 27500) for x in samples))
    with wave.open(str(p),"wb") as w:
        w.setparams((1,2,sr,0,"NONE","not compressed"))
        w.writeframes(data.tobytes())
    print("Audio generated",name)
for name,duration,freq,noise in [("hit",.16,110,.65),("death",.32,75,.7),("gem",.18,880,.03),("level_up",.65,440,.02),("click",.08,520,.1),("hurt",.22,95,.35),("boss",1.3,48,.25)]:
    samples=[]
    for i in range(int(sr*duration)):
        t=i/sr
        env=min(1,t/.004)*math.exp(-5*t/duration)
        tone=math.sin(2*math.pi*freq*(t-.28*t*t/duration))
        metal=math.sin(2*math.pi*freq*2.71*t)*.3
        samples.append(env*((1-noise)*(tone+metal)+noise*rng.uniform(-1,1)))
    write(name,samples)
for name,bpm in [("menu",112),("run",138)]:
    beat=60/bpm
    duration=beat*32
    samples=[]
    notes=[55,55,65.406,49,55,55,73.416,49]
    for i in range(round(sr*duration)):
        t=i/sr
        b=t/beat
        step=int(b*4)
        pulse=(b%1)*beat
        kick=math.sin(2*math.pi*(48*pulse+3*(1-math.exp(-45*pulse))))*math.exp(-17*pulse)*.6
        h=(b*2%1)*beat/2
        hat=rng.uniform(-1,1)*math.exp(-65*h)*.085
        q=(b*4%1)*beat/4
        f=notes[(step//4)%len(notes)]
        ph=2*math.pi*f*q
        bass=(math.sin(ph)+.3*math.sin(2*ph)+.15*math.sin(3*ph))*min(1,q/.008)*math.exp(-12*q)*.19
        clank=rng.uniform(-1,1)*math.exp(-32*pulse)*.13 if int(b)%4 in (1,3) else 0
        edge=min(1,t/.008,(duration-t)/.008)
        samples.append((kick+hat+bass+clank)*max(0,edge))
    write(name,samples)
