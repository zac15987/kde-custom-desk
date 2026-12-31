#!/usr/bin/env python3
"""Makes the sounds of the splash screens (theme/sounds/*.ogg) from sines and a little noise: sounds.py [name ...]
Needs numpy and ffmpeg. Every time below is a moment in theme/splash/splash.js; docs/sound-study.md says where the habits come from.
name.ogg follows the animation from its start; name-end.ogg starts when the desktop is uncovered, which at a real login is never known beforehand."""
import json, os, subprocess, sys
import numpy as np
HERE=os.path.dirname(os.path.abspath(__file__)); OUT=os.path.join(HERE,'../sounds')
def scene(name): js=open(os.path.join(HERE,'../splash/scenes.js')).read(); return json.JSONDecoder().raw_decode(js[js.index('{',js.index('const '+name+' ')):])[0]
SR=48000; TAU=2*np.pi; R=np.random.default_rng(7)
T=lambda d: np.arange(int(d*SR))/SR
def band(x,lo,hi,soft=.35):
    n=len(x); f=np.fft.rfftfreq(n*2,1/SR); g=1/(1+np.exp(-(np.log2(np.maximum(f,1)/lo))/soft*4))/(1+np.exp((np.log2(np.maximum(f,1)/hi))/soft*4)); return np.fft.irfft(np.fft.rfft(x,n*2)*g)[:n]
def noise(d,lo,hi): x=band(R.standard_normal(int(d*SR)+64),lo,hi)[:int(d*SR)]; return x/(x.std()*3+1e-9)
def gate(x,a=.0025,r=.005):          # hard edges, only just long enough not to crackle
    n=len(x); e=np.ones(n); i,j=min(n//2,int(a*SR)),min(n//2,int(r*SR)); e[:i]=np.linspace(0,1,i); e[n-j:]*=np.linspace(1,0,j); return x*e
def shelf(x,db,f0=1500):          # laptop speakers and the ear both want the top; the bottom gives way a little
    n=len(x); f=np.fft.rfftfreq(n*2,1/SR); u=1/(1+(f0/np.maximum(f,1))**2); return np.fft.irfft(np.fft.rfft(x,n*2)*(10**(-3/20)*(1-u)+10**(db/20)*u))[:n]
decay=lambda d,k: np.exp(-T(d)*k)
def sweep(d,f0,f1,c=1.): u=T(d)/d; f=f0*(f1/f0)**(u**c); return np.sin(TAU*np.cumsum(f)/SR)
def tone(d,f,h=(1,)): return sum(a*np.sin(TAU*f*(i+1)*T(d)) for i,a in enumerate(h))
hold=lambda x,n: np.repeat(x[::n],n)[:len(x)]            # fewer samples: the digital edge
def steps(d,rate,lo,hi):             # data: a new random pitch every step
    n=int(d*rate)+1; f=lo*(hi/lo)**R.random(n); q=np.repeat(f,int(SR/rate)+1)[:int(d*SR)]; return np.sign(np.sin(TAU*np.cumsum(q)/SR))*.35+np.sin(TAU*np.cumsum(q)/SR)*.65
class Mix:
    """Everything is added at its time. After ending(t) it goes to the second file, which starts at t."""
    def __init__(s,d): s.x=np.zeros((int((d+1.2)*SR),2)); s.w=np.zeros_like(s.x); s.main=None; s.cut=0
    def ending(s,t): s.main=(s.x,s.w); s.x=np.zeros_like(s.x); s.w=np.zeros_like(s.x); s.cut=t
    def add(s,t,x,db=0,pan=0,wet=0):
        i=int(t*SR); x=np.atleast_2d(x.T).T; x=x if x.shape[1]==2 else x*np.array([[np.cos((pan+1)*np.pi/4),np.sin((pan+1)*np.pi/4)]])*1.2
        n=min(len(x),len(s.x)-i)
        if n>0: s.x[i:i+n]+=x[:n]*10**(db/20); s.w[i:i+n]+=x[:n]*10**(db/20)*wet
# --- the vocabulary
SET=(1,2.09,2.63,3.71,5.18,6.94)                       # not whole multiples: glass and metal instead of an organ
def cap(f): return f<15500
def voice(d,f,buzz=61,idx=1.1,bright=.8,det=0,sq=True):    # f: number or an array, one value per sample
    n=int(d*SR); f=np.broadcast_to(np.asarray(f,float),n); q=np.cumsum(f)/SR; b=np.sin(TAU*buzz*T(d)); x=np.zeros(n)
    for i,r in enumerate(SET):
        top=f.max()*r
        if cap(top): x+=bright**i*np.sin(TAU*q*r*(1+det*(i%2-.5))+idx*(1+.35*i)*b+i*1.7)
    x*=1-.35*(.5+.5*b); x=np.tanh(x*(1.5 if sq else .7))*.6; return band(x,f.min()*.72,16500,.18) if f.min()>150 else x   # distortion leaves mud below the note: cut it, the clean floor is what sounds digital
def alt(d,f1,f2,rate): return np.where((T(d)*rate*2).astype(int)%2,f2,f1)
def warble(d,f1,f2,rate=10,**k):                          # two pitches taking turns, with a hair of silence between them
    u=(T(d)*rate*2)%1; return voice(d,alt(d,f1,f2,rate),**k)*np.minimum(1,np.minimum(u,1-u)*rate*2*0+np.minimum(u,1-u)*24)
def glass(f,d=.5,k=8,ratio=3.5,idx=4): t=T(d); return np.sin(TAU*f*t+idx*np.exp(-t*28)*np.sin(TAU*f*ratio*t))*np.exp(-k*t)*np.minimum(1,t/.0012)   # FM click with a glassy edge
def holo(f,d): t=T(d); return np.sin(TAU*f*t+1.6*np.sin(TAU*f*1.01*t))*.6+np.sin(TAU*f*2.003*t+.8*np.sin(TAU*f*2.02*t))*.25                             # shimmer
def comb(x,f,g=.75):
    k=int(SR/f); y=x.copy()
    for i in range(k,len(y),k): m=min(k,len(y)-i); y[i:i+m]+=g*y[i-k:i-k+m]
    return y/(1+g)
def hit(d=.5,f=320,lo=46,hi=190,sub=1.): # metal on top, a kick below, a crack at the front
    t=T(d); s=sweep(d,hi,lo,.5)*decay(d,3.2/d)*sub; s=np.tanh(s*2.2)*.5*np.minimum(1,(1-t/d)*6)
    top=voice(d,f,buzz=83,idx=1.6,bright=.86)*decay(d,9/d*.6)*np.minimum(1,(1-t/d)*6)*.95; n=int(.03*SR); s=s+top; s[:n]+=noise(.03,1200,14000)*decay(.03,90)*1.1; return s*np.minimum(1,t/.001)
def suck(d,f0=300,f1=3000): u=T(d)/d; return voice(d,f0*(f1/f0)**(u**1.8),buzz=70,idx=1.4,sq=False)*u**2.2+comb(noise(d,500,13000),190)*u**3*.6
def echo(m,t,x,db,pan,taps=3,gap=.082,fb=-9.5):       # a few quieter copies jumping from side to side
    for i in range(taps+1): m.add(t+i*gap,x,db+i*fb,pan=pan if i==0 else (-1)**i*.75)
# --- the big sounds (docs/sound-study.md, third and fourth round)
def iron(d,f,k=5.):                  # a heavy piece of metal is struck: many crooked partials, the low ones ring on
    t=T(d); return sum(.8**i*np.sin(TAU*f*r*t+i*2.1)*np.exp(-t*k*(1+.55*i)) for i,r in enumerate((1,1.47,2.09,2.56,3.39,4.08,5.43,6.62)))*np.minimum(1,t/.0015)*.5
# electricity (fourth round): a current is not a noise but a row of sparks, one per half wave of the mains. Slow they are single snaps, fast they are a buzz
def arc(d,rate,k=260.,rough=.8,lo=350,hi=14000,seed=1):
    """rate: sparks per second, a number or one value per sample. Every spark is a chirp that falls within a millisecond or two plus a puff of noise, no two equally strong"""
    r=np.random.default_rng(seed); n=int(d*SR); q=np.cumsum(np.broadcast_to(np.asarray(rate,float),n))/SR; c=int(q[-1])+3
    q=q+.16*np.interp(q,np.arange(c),r.standard_normal(c)); i=np.maximum.accumulate(np.clip(q.astype(int),0,c-1)); new=np.r_[True,np.diff(i)>0]; since=(np.arange(n)-np.maximum.accumulate(np.where(new,np.arange(n),0)))/SR
    amp=np.exp(rough*r.standard_normal(c)-rough**2/2)[i]; top=(3500+6500*r.random(c))[i]; low=(260+500*r.random(c))[i]; w=1100.
    x=np.sin(TAU*(low*since+(top-low)/w*(1-np.exp(-w*since))))*np.exp(-since*k)+r.standard_normal(n)*np.exp(-since*k*2.2)*.8
    return np.tanh(band(x*amp*np.minimum(1,since/.00006+.2),lo,hi)*1.8)
def flange(x,a,b,g=.8):              # the same sound a moment later, the moment growing from a to b ms: the stripes that sweep down behind an energy weapon
    n=len(x); t=np.arange(n); return (x+g*np.interp(t-np.geomspace(a,b,n)*SR/1000,t,x,left=0))/(1+g*.5)
def coil(d,f0,f1,fall,idx=(9,1.6),kidx=5.,hum=1.,off=9.):   # a magnet takes the current: the pitch drops like a stone and stays, the overtones close behind it. Switched off after `off` seconds it runs down
    t=T(d); f=(f1+(f0-f1)*np.exp(-t*fall))*2**(-np.clip(t-off,0,9)*1.1); q=TAU*np.cumsum(f)/SR; k=idx[1]+(idx[0]-idx[1])*np.exp(-t*kidx); x=np.sin(q+k*np.sin(q*hum)+.5*k*np.sin(q*2.01)); return np.tanh(x*1.6)
def zap(d,f0,f1,c,idx=2.): t=T(d); f=f1+(f0-f1)*np.exp(-t*c); q=TAU*np.cumsum(f)/SR; return np.sin(q+idx*np.sin(q*1.41)*np.exp(-t*c*.5))*np.minimum(1,t/.0004)
def discharge(m,at,size=1.,hold=.75):
    """A rail gun, not an explosion: no low noise anywhere. Contact, a sheaf of falling tones, the magnet, the arc that stands for `hold` seconds, then the current tears off and only sparks and a whine are left"""
    d=hold+1.7*size; t=T(d); stay=np.minimum(1,np.exp(-(t-hold)*3.4/size)); wide=np.clip((t-.05)/.35,0,1)
    m.add(at,zap(.03,12000,1800,160,3)*decay(.03,110),5); m.add(at,arc(.06,400,120,.3,900,15000,5)*decay(.06,45),4)                                             # contact
    for i,(a,b,c,p) in enumerate(((9000,210,34,0),(6200,140,22,-.5),(4300,95,15,.5),(2600,70,9,0))): e=.55; m.add(at+.004*i,zap(e,a,b,c)*decay(e,7+i)*np.minimum(1,(e-T(e))*20),0-i*.8,pan=p,wet=.35)
    rate=np.where(t<hold,120.,120*np.exp(-(t-hold)*2.4/size))                                                                                             # 60 Hz mains, two sparks per wave
    for ch in(-1,1):
        x=arc(d,rate,230,.75,420,13000,11)*.55+arc(d,rate,230,.9,420,13000,12+ch)*.75; x=flange(comb(x,241+ch*7,.55)*1.5,.35,7.5 if ch>0 else 6.2)
        m.add(at+.008,x*stay*(.45+.55*wide),6,pan=ch*.85,wet=.3)
        m.add(at+.01,coil(d,900,60*(1+ch*.004),16,(7,2.6),4,3,hold)*stay**1.5*(.6+.4*np.abs(np.sin(TAU*60*t))),0,pan=ch*.6,wet=.25)
    m.add(at,coil(d,420,55,11,(3.,.7),5,1,hold)*np.minimum(1,np.exp(-(t-hold)*4/size))*np.minimum(1,t/.002),4)                                                            # the magnet: weight with a pitch
    low=T(d-.16); m.add(at+.16,np.tanh(1.5*np.sin(TAU*np.cumsum(38+40*np.exp(-low*5))/SR))*np.minimum(1,low/.05)*np.minimum(1,np.exp(-(low-hold*.8)*3.6/size)),1)
    e=T(d-.1); v=e/e[-1]
    for ch in(-1,1): m.add(at+.1,np.sin(TAU*np.cumsum((3300+ch*17)*2**(-1.6*v**1.3))/SR+1.2*np.sin(TAU*120*e))*np.minimum(1,e/.1)*np.exp(-e*1.5/size),-15,pan=ch*.9,wet=.6)       # the capacitors, empty
    r=np.random.default_rng(21)
    for i in range(int(13*size)): o=.12*r.random(); x=arc(.05+o,60+300*r.random(),300,.6,900,14000,40+i)*decay(.05+o,14); m.add(at+hold+.12+1.35*size*r.random()**1.2,x,-7-9*i/13,pan=r.uniform(-1,1),wet=.45)     # last sparks jump somewhere in the room
def field(m,at,rise=.54,shut=1.42):
    """The counterpart of discharge(): nothing is fired, a magnetic field opens. It sings instead of crackling, it rises instead of falling, it is wide where the shot is narrow; then it closes to a point and locks"""
    d=shut+.05; t=T(d); up=np.clip(t/rise,0,1); down=np.clip((t-rise)/(shut-rise),0,1); env=up**3*(1-down)**1.7*np.minimum(1,(d-t)*30); cut=.6+22*up**4*(1-down)**3      # cut: how many overtones are let through
    spin=np.cumsum(7+20*up-22*down)/SR                                                                                                                      # it turns, faster and faster, then runs out
    for ch in(-1,1):
        x=0
        for f,a in((55,1),(82.5,.8),(110,.8),(165,.7),(220,.55),(247.5,.35)):                                                                                   # stacked fifths: large and open, neither glad nor sad
            q=TAU*np.cumsum(f*(1+ch*.0025)*2**(-.5*(1-up)**2))/SR; x=x+a*sum(np.sin(q*h+h*h+f*ch)*np.exp(-(h-1)/cut)/h**.35 for h in range(1,17) if f*h<9000)
        m.add(at,np.tanh(x*.2)*env*(1-.45*(.5+.5*np.sin(TAU*spin+ch*1.2))),3,pan=ch*.95,wet=.5)
        m.add(at,flange(band(R.standard_normal(len(t)),900,9000),5,.25,.9)/3*up**4*(1-down)**3,7,pan=ch,wet=.4)                                               # air is pushed past the ears: the stripes run up here, not down
        for i,f in enumerate((1320,1980,2640,3960)): m.add(at+.1*i,holo(f*(1+ch*.002),d-.1*i)*(env[int(.1*i*SR):])[:int((d-.1*i)*SR)]*(.5+.5*np.sin(TAU*(3+i)*T(d-.1*i)+ch*1.5)),-11-i*2,pan=ch*(.9-.2*i),wet=.7)
    b=T(1.); m.add(at+rise-.12,np.tanh(1.7*np.sin(TAU*np.cumsum(41+14*np.sin(np.pi*np.minimum(1,b/.5)))/SR))*np.minimum(1,b/.14)*np.exp(-np.maximum(0,b-.3)*5),0)                        # a soft push instead of a blow
    m.add(at+shut,iron(1.1,82,5),1,wet=.4); m.add(at+shut,iron(.5,247,11),-3,wet=.3); m.add(at+shut,coil(.4,190,55,30,(2,.4),16)*decay(.4,8),0); m.add(at+shut+.07,iron(.4,330,14),-7,pan=.2,wet=.3)   # shut: two bolts
    m.add(at+shut+.02,sum(np.sin(TAU*f*T(1.3)) for f in(55,110,165))/3*np.minimum(1,T(1.3)/.05)*decay(1.3,3),-7,wet=.5)
def limit(z,top,look=.004,release=.09):    # louder without the crushed edge of tanh: the gain goes down just before a peak and comes back slowly
    n=int(look*SR); need=np.minimum(1,top/np.maximum(np.abs(z).max(1),1e-9)); pad=np.r_[need,np.ones(n)]; g=np.lib.stride_tricks.sliding_window_view(pad,n+1).min(1); b=48; h=[]; c=1.; a=np.exp(-b/SR/release)
    for v in np.minimum.reduceat(g,np.arange(0,len(g),b)): c=min(v,1-(1-c)*a); h.append(c)
    h=np.array(h); h=np.minimum(h,np.r_[h[1:],1]); g=np.interp(np.arange(len(g)),np.arange(len(h))*b,h); return np.clip(z*np.minimum(g,1)[:,None],-top,top)
def master(m,name,lufs=-14,air=4.,room=1.1,film=False,quiet=()):
    n=int(room*SR); rs=np.random.default_rng(3); ir=np.stack([band(rs.standard_normal(n),*((90,5000) if film else (500,9000)))*np.exp(-T(room)*6/room) for _ in'lr'],1); ir/=np.sqrt((ir**2).sum(0))
    def space(x,w): N=len(x)+n; y=x+np.fft.irfft(np.fft.rfft(w,N,axis=0)*np.fft.rfft(ir,N,axis=0),N,axis=0)[:len(x)]*.5; return np.stack([band(y[:,k],24,15000) if film else shelf(band(y[:,k],36,15500),air,2200) for k in(0,1)],1)
    parts=[space(*m.main),space(m.x,m.w)]
    for a,b,db in quiet:   # the breath before a hit silences the room as well
        i,j=int(a*SR),int(b*SR); e=np.ones(len(parts[0])); e[i:j]=10**(db/20*np.minimum(1,np.arange(j-i)/(.05*SR))); parts[0]=parts[0]*e[:,None]
    if film: i=int((m.cut-.25)*SR); parts[0]=parts[0]*np.interp(np.arange(len(parts[0])),(i,i+int(.45*SR)),(1,.06))[:,None]     # both files sound at once here: the old one makes room
    def loud(z): p=subprocess.run(['ffmpeg','-f','f64le','-ar',str(SR),'-ac','2','-i','-','-af','ebur128','-f','null','-'],input=z.tobytes(),capture_output=True); return float(p.stderr.decode().rsplit('I:',1)[1].split()[0])
    g=1.; top=.86 if film else .8
    for _ in range(9): z=(limit(sum(parts)*g,top) if film else np.tanh(sum(parts)*g)*top); g*=10**((lufs-loud(z))/20*.9)
    for y,start,file in((parts[0],0,name),(parts[1],m.cut,name+'-end')):
        y=limit(y[int(start*SR):]*g,top) if film else np.tanh(y[int(start*SR):]*g)*top; last=np.nonzero(abs(y).max(1)>.0008)[0][-1]; y=y[:last+1]; y=y[:int(2.95*SR)] if film and start else y; k=min(len(y),int((.6 if film else .03)*SR));   # the player waits 1.5 s after the windows are gone
        y[-k:]*=np.linspace(1,0,k)[:,None]
        subprocess.run(['ffmpeg','-v','error','-y','-f','f64le','-ar',str(SR),'-ac','2','-i','-','-map_metadata','-1','-fflags','+bitexact','-flags:a','+bitexact','-c:a','libvorbis','-q:a','6',os.path.join(OUT,file+'.ogg')],input=y.tobytes(),check=True)
        print('%-14s %.2f s, peak %.1f dB'%(file,len(y)/SR,20*np.log10(abs(y).max())))

# --- the six splash screens
def sequence():
    m=Mix(6.8); G=gate
    m.add(0,G(hit(.1,420)),-5); m.add(.1,G(warble(.09,1240,1860,22)),-9)
    # scrambling: fast alternation that slows with the hexagon and climbs down to the note of "Login"
    d=.92; t=T(d); r=19*(1-.72*t/d); q=np.floor(np.cumsum(r)*2/SR).astype(int); tab=np.array([1480,2217,1760,2960,1318,2489,1975,3322]); f=tab[q%8]*np.where(t>.62,.75,1); u=(np.cumsum(r)*2/SR)%1
    m.add(.2,G(voice(d,f,buzz=73,idx=1.2)*np.minimum(1,np.minimum(u,1-u)*18)),-11); m.add(.2,G(voice(d,110*(1-.35*t/d),buzz=27,idx=2,bright=.7)),-12); m.add(.2,G(comb(hold(noise(d,900,11000),4),233)*(.4+.6*(u<.35))),-17)
    m.add(1.13,G(warble(.07,1760,2637,28)),-6); m.add(1.13,G(hit(.07,300)),-9); m.add(1.23,G(warble(.07,2637,3520,28)),-7); m.add(1.23,G(hit(.07,300)),-11)
    m.add(1.3,G(suck(.17,500,5200)),-4); m.add(1.47,G(glass(2350,.06,30)),-6)
    for i,p in enumerate((-.8,.8,0)): m.add(1.53+i*.035,G(glass(1568*(1.26**i),.034,20,idx=6)),-6,pan=p)
    m.add(1.62,G(hit(.31,392,44,210)),-1); m.add(1.64,G(warble(.27,784,1175,14.8,bright=.75)),-14)
    for k in range(6): x=glass([1175,1175,1397,1175,1568,2349][k],.05,22,idx=5); at=2+(k+1)/17; m.add(at,G(x),-5,pan=-.4+k*.16); m.add(at,G(tone(.045,196 if k<5 else 294,(1,.3,.2))),-9)
    m.add(2.41,G(voice(.09,2349,buzz=95)),-13); m.add(2.41,G(voice(.09,3520,buzz=95)),-16)
    for k in range(6): m.add(2.55+k/15,G(voice(.034,880*2**(k*3/12),buzz=120,idx=2)),-8+k*.4,pan=(-.75,.75)[k%2]); m.add(2.55+k/15,G(hold(noise(.034,1500,14000),3)),-17,pan=(.75,-.75)[k%2])
    m.add(2.95,G(suck(.16,700,4200)),-3)
    for i,(at,p) in enumerate(((3.11,-.9),(3.15,.9),(3.19,-.6),(3.23,0))): m.add(at,G(voice([.034,.034,.034,.1][i],[587,1175,740,440][i],buzz=[140,90,170,55][i],idx=3)),-5,pan=p); m.add(at,G(hit([.034,.034,.034,.1][i],500)),-8,pan=p*.4)
    # the square turns: a motor made of glass
    d=.46; v=T(d)/d; m.add(3.42,G(voice(d,165*(1+1.1*v**1.6),buzz=41,idx=2.2,bright=.8)*(.35+.65*v)),-9); m.add(3.42,G(warble(d,1320,1760,16)*(.2+.8*v)),-19)
    for at in(3.76,3.87): m.add(at,G(warble(.075,988,2637,27)),-7); m.add(at,G(hit(.075,494)),-5)
    for i,(at,f,p) in enumerate(((4.05,1175,-.6),(4.2,1397,.6),(4.35,1568,-.6),(4.5,2093,.6),(4.65,1047,0))): m.add(at,G(voice(.07,f,buzz=67+i*9,idx=1.5)),-6,pan=p); m.add(at,G(voice(.07,f/4,buzz=50,idx=1)),-9); m.add(at,G(glass(f*2,.07,18)),-12,pan=-p)
    m.add(4.82,G(suck(.34,180,3600)),-1)
    for at in(5.16,5.29): m.add(at,G(voice(.07,466,buzz=99,idx=3)),-4); m.add(at,G(hit(.07,233)),-4)
    m.add(5.42,G(warble(.07,2093,3136,28)),-7)
    m.add(5.53,hit(.8,294,40,230,1.15),2); m.add(5.53,G(warble(.21,1175,1760,19)),-9); m.add(5.55,noise(.25,3000,14000)*decay(.25,16),-14,wet=.6)
    echo(m,5.75,G(voice(.07,1760,buzz=88)),-10,-.4); echo(m,5.82,G(voice(.09,2637,buzz=88)),-9,.4)
    for f,g in((147,-15),(294,-17),(587,-19),(880,-23)): m.add(5.6,holo(f,1.15)*decay(1.15,3)*np.minimum(1,T(1.15)/.02),g,wet=.6)
    m.ending(5.9); d=.7; v=T(d)/d; e=np.minimum(1,v*10)*(1-v)**1.7                                    # the hexagon opens onto the desktop
    m.add(5.9,np.stack([(comb(noise(d,500,14000),f)*.8+voice(d,f*2.5*(1+1.5*v),buzz=60,idx=1.5,sq=False)*.5)*e for f in(220,233)],1),-3,wet=.4)
    master(m,'sequence')

def daylight():
    pts=scene('daylight')['points']
    L=5.6; reach=lambda d:(.5+.3*(d/1.08)**(1/1.7))*L; pan=lambda x:np.clip((x-960)/900,-.9,.9); m=Mix(7.6); G=gate
    # night: the grid idles. Low FM with a slow breath, and data ticking far away
    d=3.2; t=T(d); e=np.clip(t/.4,0,1)*np.clip((2.95-t)/.12,0,1)*(.75+.5*(t/d)**2); m.add(0,np.stack([voice(d,f,buzz=b,idx=1.6+.8*np.sin(TAU*.7*t),bright=.62,sq=False)*e for f,b in((55,27.5),(55.4,28.3))],1),-7)
    d=1.05; u=T(d)/d; x=[voice(d,440*2**(np.floor(u*14)/14*2),buzz=80+c*9,idx=1.3)*(.25+.75*((u*14)%1<.45))*np.minimum(1,u*8)*(1-u*.5) for c in(0,1)]; m.add(.1,np.stack(x,1),-17); m.add(.1,np.stack([comb(noise(d,900,12000),f)*np.sin(np.pi*u) for f in(150,163)],1),-15)   # the scan that draws the city
    for k in range(18): m.add(.5+k/22,G(voice(.014,3136 if k%3 else 4186,buzz=200)),-20,pan=-.65)
    m.add(.75,hit(.4,440,48,170),-4); m.add(.75,G(warble(.1,1175,1760,20)),-9); echo(m,.86,G(voice(.1,2349,buzz=70)),-10,0)
    key=[1175,1397,1568,1760,2093,2349,1568,1760,2349,2793,3136]
    for i,(n,x,y,s,far) in enumerate(pts):
        if not i: continue
        at=1.15+i*.11; p=pan(x); f=key[i]; m.add(at,G(voice(.36,f/2*(1+T(.36)/.36),buzz=55,idx=1,sq=False)*(T(.36)/.36)**1.5),-21,pan=p*.5)
        m.add(at+.36,G(warble(.055,f,f*1.5,30)),-9,pan=p); echo(m,at+.42,G(voice(.06,f*1.5,buzz=75+i*4)),-10,p,2)       # link, then label: low, high
        m.add(at+.36,glass(f/4,.12,24),-10,pan=p*.4)
        run=2.5+i*.03
        while run<reach(far)-.2: m.add(run,G(glass(f*2,.02,60)),-20,pan=p); run+=1.1
    # the wave breathes in, a moment of nothing, then it breaks
    d=.88; m.add(1.98,np.stack([suck(d,a,b) for a,b in((110,2600),(112,2500))],1),-1); m.add(1.98,G(alt(d,1,1,9)*warble(d,880,1320,13)*(T(d)/d)**2.5),-10)
    m.add(2.9,hit(1.5,220,38,240,1.3),3,wet=.12); m.add(2.9,hit(.35,740,60,300,.4),-3,wet=.3)
    d=1.9; u=T(d)/d; e=np.minimum(1,u*40)*(1-u)**1.5
    m.add(2.9,np.stack([(comb(noise(d,300,14000),f)*1.1+voice(d,f*(2+6*u**.7),buzz=47,idx=2,sq=False)*.55)*e for f in(110,123.5)],1),0,wet=.35)
    for i,p in enumerate(pts):                                    # buildings switch over: each label answers when the light is there
        if i: f=key[-i]*1.0; at=reach(p[4])+.02; m.add(at,G(warble(.05,f,f*2,30)),-11,pan=pan(p[1]),wet=.4); m.add(at+.05,glass(f*2,.3,14),-15,pan=pan(p[1]),wet=.6)
    for k in range(26): at=2.95+1.35*(k/26)**1.3; m.add(at,G(voice(.022,float(R.choice([1760,2349,2637,3520,4699])),buzz=150)),-17-k*.2,pan=(1 if k%2 else -1)*min(.95,.15+k/22))   # blocks of light, moving outwards
    # day: everything runs
    D=T(3.95); s=np.clip(D/.7,0,1)*np.clip((3.95-D)/.5,0,1)
    for f,g in((110,-14),(165,-17),(220,-16),(330,-18),(494,-20),(659,-22),(988,-26)): m.add(3.2,np.stack([holo(f*(1+q),3.95) for q in(-.0015,.0015)],1)*s[:,None]*(.7+.3*np.sin(TAU*3.4*D-f))[:,None],g,wet=.35)
    m.add(4.71,G(warble(.11,1568,2349,18)),-8); echo(m,4.83,G(voice(.13,3136,buzz=66)),-9,.2); m.add(4.71,hit(.25,392,60,160,.7),-7)
    m.add(5.05,G(warble(.08,2349,3136,25)),-12,pan=-.4)
    # the way back: from the sides to the middle, faster and higher, and shut
    m.ending(5.6); n=int(1.4*SR); u=np.arange(n)/n; w=((1-u)**1.1)[:,None]; a,b=suck(1.4,160,3400),suck(1.4,166,3300); mid=(a+b)/2; st=np.stack([a,b],1)+np.stack([noise(1.4,700,12000),noise(1.4,700,12000)],1)*(u**1.5*.35)[:,None]; mi=st.mean(1,keepdims=True)
    m.add(5.6,(mi+(st-mi)*w*1.3)*np.minimum(1,(1-u)*60)[:,None],1)
    at=5.65; gap=.16; k=0
    while at<6.97: p=(1-(at-5.6)/1.4)*.95; m.add(at,G(voice(.028,1175*2**((at-5.6)*1.2),buzz=110)),-12,pan=p*(-1)**k); at+=gap; gap=max(.028,gap*.9); k+=1
    m.add(7.0,hit(.45,587,44,200,1.1),1); echo(m,7.03,G(voice(.06,1760,buzz=80)),-9,0,3); echo(m,7.1,G(voice(.09,2637,buzz=80)),-8,0,4)
    master(m,'daylight')
def settle(m,at,notes):
    """The picture is already the wallpaper and the lettering goes out piece by piece: a last answer, and quiet."""
    for i,f in enumerate(notes): m.add(at+i*.07,gate(voice(.055,f,buzz=72)),-10+i,pan=(-.5,.5,0)[i%3]); m.add(at+i*.07,glass(f*2,.5,9),-16,wet=.7)
    for k in range(12): m.add(at+.16+k*.05,gate(voice(.014,float(R.choice([2349,3136,3520,4699])),buzz=160)),-20-k*.6,pan=R.uniform(-.9,.9))
    m.add(at+.14,hit(.45,notes[0]/2,46,130,.8),-5); m.add(at+.14,holo(notes[0]/4,.9)*decay(.9,4)*np.minimum(1,T(.9)/.02),-14,wet=.6)

def network():
    """A cable is tapped, and the signal takes over the mesh node by node."""
    S=scene('network'); N,E=S['nodes'],S['edges']; D={'m':0}; far=lambda a,b:np.hypot(N[a][0]-N[b][0],N[a][1]-N[b][1])
    for _ in range(20):
        for e in E:
            for x,y in((e[0],e[1]),(e[1],e[0])):
                if x in D: D[y]=min(D.get(y,1e9),D[x]+far(x,y))
    L=5.4; m=Mix(6.6); G=gate; pan=lambda x:float(np.clip((x-960)/950,-.9,.9)); T0,V=1.08,1150
    # white bars tear the dark open in steps, out and back
    m.add(0,G(hit(.12,370)),-3,pan=-.4)
    for k in range(11): at=.05+k*.078; m.add(at,G(voice(.05,[392,784,523,1175,440,988,587,1568,392,659,880][k],buzz=[140,60,110,75][k%4],idx=2.6)),-8+(k<6)*1.5,pan=-.7+k*.05*(-1)**k); m.add(at,G(comb(hold(noise(.05,700,12000),4),180+k*22)),-13,pan=-.5)
    for k in range(20): m.add(.22+k*.022,G(voice(.016,float(R.choice([2093,2637,3136,4186])),buzz=170)),-20,pan=R.uniform(-.9,.9))      # the city sharpens square by square
    m.add(.3,np.stack([suck(.4,120,1900),suck(.4,124,1850)],1),-6); m.add(.3,G(voice(.42,82,buzz=33,idx=2.4,bright=.72)),-12,pan=-.3)      # the cable
    # brackets close on the cable: caught
    for k in range(4): m.add(.72+k*.05,G(voice(.03,1175*1.19**k,buzz=90)),-11,pan=-.6)
    m.add(.92,hit(.42,523,46,210),0,pan=-.35); m.add(.92,G(warble(.12,1568,2349,20)),-9,pan=-.6)
    # the spread. Nodes near the tap answer first; the note climbs with the distance
    order=sorted(N,key=lambda k:D.get(k,0)); key=[784,880,1047,1175,1319,1568,1760,2093,2349,2637,2794,3136,3520]
    d=1.75; t=T(d); m.add(T0,np.stack([voice(d,f*(1+1.1*t/d),buzz=47,idx=1.8,bright=.75,sq=False)*np.minimum(1,t*6)*np.minimum(1,(d-t)*8) for f in(98,98.7)],1),-13)
    for i,k in enumerate(order):
        at=T0+D.get(k,0)/V; f=key[min(i*len(key)//len(order),len(key)-1)]; p=pan(N[k][0])
        if at>2.9: continue
        m.add(at,G(glass(f,.07,16,idx=5)),-9,pan=p); m.add(at,G(voice(.045,f*1.5,buzz=70+i*3)),-13,pan=p); m.add(at+.1,G(warble(.13,f,f*1.26,24)),-20,pan=p)
    m.add(2.2,G(suck(.19,600,3600)),-9); m.add(2.39,hit(.3,440,52,180,.8),-3); m.add(2.39,G(warble(.12,1175,1760,18)),-10)                     # the title's bar
    # one pulse down the cable, then a wave through everything that was taken
    for at,g in((2.95,0),(4.15,-1.5)):
        m.add(at-.35,G(voice(.33,220*2**(T(.33)/.33*1.5),buzz=55,idx=1.6,sq=False)*(T(.33)/.33)**1.4),-9+g,pan=-.75); m.add(at,hit(.6,294,42,170,1.05),-1+g)
        for i,k in enumerate(order): x=at+D.get(k,0)/1900; m.add(x,G(voice(.03,key[min(i*len(key)//len(order),len(key)-1)]*2,buzz=100)),-16+g,pan=pan(N[k][0]))
    D2=T(3.0); s=np.clip(D2/.8,0,1)*np.clip((3.0-D2)/.6,0,1)
    for f,g in((98,-17),(147,-18),(294,-20),(440,-23),(587,-24)): m.add(3.0,np.stack([holo(f*(1+q),3.0) for q in(-.0015,.0015)],1)*s[:,None],g,wet=.3)
    # connected
    m.add(4.5,np.stack([suck(.36,160,3000),suck(.36,165,2950)],1),-4); m.add(4.86,hit(.8,392,40,220,1.2),2,wet=.1); e=T(.9)/.9; m.add(4.86,np.stack([comb(noise(.9,500,14000),f)*(1-e)**1.8 for f in(196,220)],1),-3,wet=.4)
    echo(m,4.9,G(voice(.07,1568,buzz=80)),-9,-.5); echo(m,4.98,G(voice(.1,2349,buzz=80)),-8,.5)
    m.ending(L); settle(m,L,(1175,1760,2349)); master(m,'network')

def target():
    """A scan, a sight that tries one building after the other, and the lock."""
    L=5.8; m=Mix(7.); G=gate; at_p=lambda p:p*L; pan=lambda x:float(np.clip((x-960)/950,-.9,.9)); S=scene('target')
    m.add(0,G(hit(.12,494)),-4); m.add(0,np.stack([suck(.5,1800,300)[::-1]*.9,suck(.5,1750,310)[::-1]*.9],1),-9); m.add(.35,G(warble(.3,1568,1976,16)),-14); m.add(.52,G(glass(2637,.2,14)),-10)
    # the scan crosses the city from left to right, slow, fast, slow
    d=1.1; u=T(d)/d; v=np.where(u<.5,4*u**3,1-(-2*u+2)**3/2); speed=np.gradient(v); speed/=speed.max(); x=(voice(d,300*2**(v*2),buzz=64,idx=1.7,sq=False)*.6+comb(noise(d,700,14000),165)*.7)*(.15+.85*speed); a=(v*.9+.05)*np.pi/2
    m.add(.6,np.stack([x*np.cos(a),x*np.sin(a)],1)*1.3,-1); m.add(.6,G(voice(d,65,buzz=31,idx=2.2,bright=.7)*(.3+.7*speed)),-10)
    seen=0
    for i,g in enumerate(sorted(S['tags'],key=lambda g:g[0])):          # names appear as the scan passes
        q=np.clip((g[0]+20)/1920,0,1); at=.6+1.1*(np.cbrt(q/4) if q<.5 else 1-np.cbrt(2*(1-q))/2)+.06
        if at-seen<.035: at=seen+.035
        seen=at; m.add(at,G(warble(.05,1319*1.06**i,1976*1.06**i,32)),-13,pan=pan(g[0]))
    # hunting: a move, a comparison, no match
    step=(.58-.2)/6*L
    for i in range(6):
        t0=at_p(.2)+i*step; pp=(-.7,.6,-.4,.7,-.5,.1)[i]; last=i==5
        m.add(t0,G(voice(.13,330*(1+1.4*np.sin(np.pi*T(.13)/.13)),buzz=52,idx=2,sq=False)),-7,pan=pp); m.add(t0+.13,G(glass(1175,.03,40)),-8,pan=pp)
        m.add(t0+.15,G(warble(step*.38,1760*1.05**i,2349*1.05**i,27)),-13,pan=pp)
        if not last: m.add(t0+step*.68,G(voice(.05,311,buzz=120,idx=3)),-8,pan=pp); m.add(t0+step*.68+.06,G(voice(.05,233,buzz=120,idx=3)),-8,pan=pp)
    m.add(at_p(.58)-.42,np.stack([suck(.42,140,3800),suck(.42,146,3700)],1),-4)
    # locked. After it nothing for a moment
    t0=at_p(.58); m.add(t0,hit(.9,587,38,240,1.3),3,wet=.12)
    for k in range(3): m.add(t0+.03+k*.075,G(voice(.045,2349,buzz=95)),-6)
    # the file opens, one line of proof after the other
    m.add(at_p(.61),G(voice(.26,392*2**(T(.26)/.26*1.6),buzz=60,idx=1.5,sq=False)),-11,pan=.4)
    for k in range(22): m.add(at_p(.65)+k*.042,G(voice(.012,3136 if k%4 else 4186,buzz=210)),-21,pan=.6)
    for i,p in enumerate((.67,.72,.77,.83)): f=880*1.189**(i*2); m.add(at_p(p),G(suck(.17,500,2600)),-14,pan=.6); m.add(at_p(p)+.17,G(warble(.06,f,f*1.5,30)),-8,pan=.5); m.add(at_p(p)+.17,hit(.2,f/2,60,150,.7),-7,pan=.2)
    m.add(4.05,hit(.55,247,42,150,1.),-3); q=T(1.)/1.; m.add(4.05,np.stack([holo(494,1.)*(1-q)**2,holo(496,1.)*(1-q)**2],1),-15,wet=.6)
    # cleared
    t0=at_p(.9); m.add(t0-.3,np.stack([suck(.3,170,3000)]*2,1),-5); m.add(t0,hit(.75,440,40,210,1.2),1,wet=.1); e=T(.8)/.8; m.add(t0,np.stack([comb(noise(.8,500,14000),f)*(1-e)**1.8 for f in(220,247)],1),-4,wet=.4)
    for i,f in enumerate((1319,1760,2637)): echo(m,t0+.04+i*.075,G(voice(.06,f,buzz=80)),-9,(-.5,.5,0)[i])
    m.ending(L); settle(m,L,(1319,1976,2637)); master(m,'target')

def boot():
    """From one point outwards: ring, mark, lines, panels. Then a single beat drives all of it."""
    L=5.; m=Mix(6.2); G=gate
    m.add(0,G(glass(1175,.25,10)),-5); m.add(0,hit(.3,587,55,160,.8),-4)
    d=.45; u=T(d)/d; m.add(.25,np.stack([G(voice(d,196*2**(u*1.5),buzz=58,idx=1.7,sq=False)*(.3+.7*u)),G(voice(d,197*2**(u*1.5),buzz=61,idx=1.7,sq=False)*(.3+.7*u))],1),-6); m.add(.7,G(hit(.12,784)),-4)   # the ring closes
    for k in range(6): m.add(.5+k*.075,G(voice(.05,880*1.122**k,buzz=88)),-10,pan=.6*np.sin(k*np.pi/3))                       # six sides
    for k in range(3): m.add(.68+k*.133,G(glass(1760*1.26**k,.09,18)),-9,pan=.6*np.sin(k*TAU/3))                              # three sides
    for k in range(30): m.add(.6+.5*(1-(1-k/30)**(1/3)),G(voice(.01,3520,buzz=220)),-22,pan=.8*np.sin(k/30*TAU))               # the dial
    m.add(.7,np.stack([suck(.3,240,2400),suck(.3,240,2400)],1),-8)
    # panels come up on both sides, from the top down
    for i,(at,p) in enumerate(((1.,-.7),(1.05,.7),(1.12,-.75),(1.17,.75),(1.18,-.6),(1.24,-.8),(1.29,.8),(1.42,-.7),(1.54,.7))): f=[587,659,784,880,988,1175,1319,1568,1760][i]; m.add(at,G(voice(.09,f*np.linspace(.7,1,int(.09*SR)),buzz=74,idx=1.6)),-10,pan=p); m.add(at+.36,G(warble(.05,f*2,f*3,34)),-14,pan=p); m.add(at,G(hit(.09,f/2,70,140,.6)),-11,pan=p*.5)
    m.add(1.6,G(suck(.19,500,3300)),-7); m.add(1.79,hit(.35,440,48,200),-1); m.add(1.79,G(warble(.16,1175,1760,19)),-10)       # the title
    for k in range(7): m.add(1.62+k*.05,G(voice(.03,1319*1.09**k,buzz=105)),-13,pan=-.6+k*.2)
    # it runs: beat, answer from the panels, and the machine humming underneath
    D=T(3.1); s=np.clip(D/.5,0,1)*np.clip((3.1-D)/.35,0,1)
    m.add(1.9,np.stack([voice(3.1,f,buzz=b,idx=1.4+.6*np.sin(TAU*D/1.15),bright=.6,sq=False)*s for f,b in((73.4,36.7),(73.9,37.4))],1),-13)
    for f,g in((147,-19),(294,-21),(440,-24),(740,-27)): m.add(1.9,np.stack([holo(f*(1+q),3.1) for q in(-.0015,.0015)],1)*s[:,None],g,wet=.3)
    for b,g in((2.2,-1),(3.35,0)):
        m.add(b,hit(.5,294,43,180,1.1),g); m.add(b,G(voice(.09,587,buzz=66,idx=2)),-9)
        for i,p in enumerate((-.6,.6,-.8,.8)): m.add(b+.16+i*.055,G(warble(.045,1175*1.189**i,1760*1.189**i,34)),-13,pan=p)
        m.add(b+.45,G(voice(.03,2637,buzz=130)),-16)
    k=0
    while (at:=1.25+k*.115)<4.4: m.add(at,G(voice(.012,2093*2**(k/40),buzz=190)),-20,pan=-.4+k*.03); k+=1                      # the bar fills
    # all systems up
    m.add(4.1,np.stack([suck(.4,150,3400),suck(.4,156,3300)],1),-3); m.add(4.5,hit(.85,392,40,230,1.25),3,wet=.12); e=T(.9)/.9; m.add(4.5,np.stack([comb(noise(.9,500,14000),f)*(1-e)**1.8 for f in(147,165)],1),-3,wet=.4)
    for i,f in enumerate((1175,1480,2349)): echo(m,4.54+i*.08,G(voice(.07,f,buzz=78)),-9,(-.5,.5,0)[i])
    m.ending(L); settle(m,L,(1175,1480,2349)); master(m,'boot')

def reactor():
    """An electromagnetic gun being loaded: rings of iron land, capacitors charge spark by spark, locks close, nothing, discharge. See arc() and discharge()."""
    L=5.8; m=Mix(9.4); q=lambda v:(.27+v*.51)*L; F=.8*L
    for i in range(5):                                          # the rings are caught by magnets: a hum rushing up, iron on iron, a spark
        at=.08+i*.15; f=62*1.27**i; side=(-.45,.45)[i%2]; w=T(.5)/.5
        m.add(at,np.sin(TAU*np.cumsum(70*1.2**i*2**(w**2*2))/SR+2.5*w*np.sin(TAU*120*T(.5)))*w**2.5*np.minimum(1,(1-w)*30),-10,pan=side)
        m.add(at+.5,iron(1.3,f*1.5,5),-4,pan=side*.6,wet=.35); m.add(at+.5,coil(.3,300-i*12,58,26,(4,.6),14)*decay(.3,10),-4); m.add(at+.5,arc(.09,190,300,.5,900,14000,60+i)*decay(.09,30),-6,pan=side,wet=.3)
    for i,at in enumerate((.95,1.2,1.45)):                      # control panels: small, at both sides
        for p in(-.8,.8): m.add(at+.3,gate(voice(.07,[587,698,880][i],buzz=70+p*9,idx=1.7)),-16,pan=p)
    # the charge. All lines rise together, like a transformer driven far beyond its plate; the sparks start one by one and run together into a buzz
    d=F-.05-1.3; t=T(d); v=t/d; env=np.minimum(1,t*2)*(.35+.65*v**1.3); f=55*2**(v**1.5*2)
    for ch in(-1,1):
        x=sum(np.sin(TAU*np.cumsum(f*h*(1+ch*.002))/SR+h*h+.8*np.sin(TAU*60*t+h))/h**.7 for h in(1,2,3,4,6,7,9,11,14,18)); m.add(1.3,np.tanh(x*.7)*env,-10,pan=ch*.7,wet=.2)
        m.add(1.3,arc(d,3+117*v**2.6,230,.7,500,13000,70+ch)*(.45+.55*v)*np.minimum(1,t*3),-5,pan=ch*.85,wet=.3)
        m.add(1.3,np.sin(TAU*np.cumsum(420*2**(v**1.25*3.5)*(1+ch*.003))/SR+.9*np.sin(TAU*120*t))*v**1.4,-17,pan=ch*.5,wet=.35)                                             # capacitor whine, up to 4.7 kHz
    for i in range(12): at=q(i/12.5); p=.7*np.sin((i+.5)*TAU/12); m.add(at,coil(.16,520*2**(i/16),90,45,(5,.8),25)*decay(.16,17),-5,pan=p*.6); m.add(at,arc(.1,240,260,.5,800,14000,80+i)*decay(.1,26),-3,pan=p,wet=.3)   # each coil takes its load
    for i in range(4):                                          # four locks, heavier
        at=q(.27+i*.22); m.add(at,iron(.9,111*1.1**i,6),-3,pan=(-.4,.4)[i%2],wet=.35); m.add(at,coil(.35,260,52,20,(4,.6),12)*decay(.35,7),-2)
    # a chirp runs up out of hearing, a tenth of a second of nothing, then the shot
    for i,(a,b) in enumerate(((500,5200),(760,8200),(1150,12500))): w=T(.3)/.3; m.add(F-.32,np.sin(TAU*np.cumsum(a*(b/a)**(w**1.5))/SR+1.5*np.sin(TAU*120*T(.3)))*w**1.5*np.minimum(1,(1-w)*60),-9-i*2,pan=(0,-.6,.6)[i],wet=.1)
    B=F+.1; discharge(m,B,.8,.62)
    D=T(L+1.2-F-.6); s_=np.minimum(1,D/.4)*np.minimum(1,(D[-1]-D)/.5)
    for ch in(-1,1): m.add(F+.6,sum(np.sin(TAU*60*h*D*(1+ch*.001)+h*h)/h**.8 for h in(1,2,3,4,6,8,10))*s_*(.8+.2*np.sin(D*3.2)),-25,pan=ch*.6,wet=.2)                 # it runs: mains hum
    m.add(F+.72,gate(voice(.08,880,buzz=80)),-14,pan=.4)
    # the core floods everything: the swell belongs to the picture, the light is at its highest .54 s in. Then it sinks back and leaves the desktop
    n=int(B*SR); g=10**(np.interp(np.arange(n)/SR,(0,1.4,F),(-10,-10,-7.5))/20)[:,None]; m.x[:n]*=g; m.w[:n]*=g                                            # loud is a difference: everything before the shot stays below it
    m.ending(L); field(m,L); master(m,'reactor',lufs=-9,room=1.8,film=True,quiet=((F-.03,B-.004,-34),))

ALL={f.__name__:f for f in(sequence,network,target,daylight,boot,reactor)}
if __name__=='__main__':
    os.makedirs(OUT,exist_ok=True)
    for name in sys.argv[1:] or ALL: R=np.random.default_rng(7); ALL[name]()
