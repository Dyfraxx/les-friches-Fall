"""Original 32-bar industrial/acid loops, preserving all existing music."""
import math,random,array,wave
from pathlib import Path
out=Path(__file__).resolve().parents[1]/"assets/friches/audio"
out.mkdir(parents=True,exist_ok=True)
sr=22050; tau=math.tau
def write_track(name,bpm,menu=False):
    path=out/(name+"_r3.wav")
    if path.exists():return
    rng=random.Random(741 if menu else 793)
    beat=60/bpm; n=round(sr*beat*128)
    audio=array.array("f",[0])*n
    def add(start,length,fn,pan=1):
        for j in range(min(round(length*sr),n)):
            audio[(start+j)%n]+=fn(j/sr)*pan
    def kick(t):
        return .72*math.sin(tau*(49*t+2.9*(1-math.exp(-45*t))))*math.exp(-10*t)*min(1,t/.002)
    def hat(t):return rng.uniform(-1,1)*math.exp(-40*t)*.11
    def clap(t):
        return (rng.uniform(-1,1)*.8+math.sin(tau*185*t)*.2)*math.exp(-17*t)*.18
    notes=[43,43,43,46,43,48,41,43,43,43,50,43,46,43,41,41]
    def hz(m):return 440*2**((m-69)/12)
    for b in range(128):
        bar=b//4; pos=round(b*beat*sr)
        if bar not in (15,23) or b%4<2:add(pos,.36,kick,.65 if menu else 1)
        if b%2==1:add(pos,.18,clap,.7 if menu else 1)
        if bar>=4:
            add(round((b+.5)*beat*sr),.15,hat)
            if bar>=16:add(round((b+.75)*beat*sr),.08,hat,.5)
        for s in range(4):
            step=b*4+s
            if s==0 or (bar in (14,15,22,23) and s%2==0):continue
            f=hz(notes[step%16]-(12 if menu else 0))
            accent=1.3 if step%5==0 else .8
            cutoff=2+int(4*(.5+.5*math.sin(tau*bar/16)))
            def bass(t,f=f,accent=accent,cutoff=cutoff):
                phase=tau*f*t
                sig=sum(math.sin(phase*h)/(h**1.15) for h in range(1,cutoff+1))
                return math.tanh(sig*1.1)*min(1,t/.005)*math.exp(-11*t)*.16*accent
            add(round((b+s/4)*beat*sr),beat*.22,bass)
        if bar>=8 and bar%8<6 and b%2==0:
            f=hz([55,58,62,60][(b//2)%4])
            def lead(t,f=f):
                env=min(1,t/.009)*math.exp(-5*t)
                return (math.sin(tau*f*t)+.35*math.sin(tau*f*2.005*t)+.15*math.sin(tau*f*3*t))*env*.105
            add(round((b+.25)*beat*sr),beat*.65,lead,.5 if menu else 1)
            add(round((b+1)*beat*sr),beat*.65,lead,.28)
        if b%16==0:
            f=hz(43 if bar%16<8 else 46)
            def pad(t,f=f):
                duration=beat*4
                env=min(1,t/.15,max(0,(duration-t)/.35))
                return sum(math.sin(tau*f*r*t) for r in (1,1.498,2.0))*.027*env
            add(pos,beat*4,pad)
    pcm=array.array("h",(round(math.tanh(v*1.25)*28000) for v in audio))
    with wave.open(str(path),"wb") as w:
        w.setparams((1,2,sr,0,"NONE","not compressed"))
        w.writeframes(pcm.tobytes())
    print("Created",path,flush=True)
write_track("menu",116,True)
write_track("run",145)
