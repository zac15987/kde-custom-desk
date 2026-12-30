"""Draws a wallpaper from the city renders and everything on top of it. Called by render.sh:
    compose.py network|target|boot|reactor <folder with the renders> <wallpaper.png or -> <art folder>
The same picture is also written in layers for the splash screens: background, lettering, and a list of the parts that appear one by one.
All positions are on a 1920 x 1080 sheet; what matters stays within x 100..1820, because a 16:10 screen cuts off the sides."""
import sys, math, random, json
import numpy as np
from PIL import Image,ImageDraw,ImageFont,ImageFilter
kind,SRC,out,ART=sys.argv[1:5]; SRC+='/'; W=3840; OX=0; H=W*9//16; K=W/1920; R=np.random.default_rng(4); rg=random.Random(4)
CY=(24,198,240); WH=(240,242,244); BK=(4,5,6)
FT={'c':'/usr/share/fonts/TTF/OpenSans-CondensedExtraBold.ttf','b':'/usr/share/fonts/liberation/LiberationSans-Bold.ttf','r':'/usr/share/fonts/liberation/LiberationSans-Regular.ttf','m':'/usr/share/fonts/Adwaita/AdwaitaMono-Regular.ttf','M':'/usr/share/fonts/Adwaita/AdwaitaMono-Bold.ttf'}
def ft(k,s): return ImageFont.truetype(FT[k],max(1,round(s*K*SS)))
SS=2; L=Image.new('RGBA',(W*SS,H*SS),(0,0,0,0)); D=ImageDraw.Draw(L); q=lambda *v:[(x+(0 if i%2 else OX))*K*SS for i,x in enumerate(v)]
TILES=[]; DATA={}; SHADE=[]
def shade(x,y,w,h,f): SHADE.append((x,y,x+w,y+h,f))   # darkens the city behind lettering; in the splash screens this comes and goes with the lettering
def tile(x,y,w,h,fx,t=0,p=0): TILES.append([round(v) for v in(x+OX,y,w,h)]+[fx,round(t,2),p])   # fx: how it appears, t: seconds, p: how far the login must be
def col(c,a=1): return (*c,int(255*a))
def under(a):   # alpha blend a primitive (ImageDraw overwrites instead)
    global L,D; L=Image.alpha_composite(L,a); D=ImageDraw.Draw(L)
def line(P,c=WH,w=1,a=1): D.line([tuple(q(*p)) for p in P],fill=col(c,a),width=max(1,round(w*K*SS)),joint='curve')
def box(x,y,w,h,c=WH,a=1,o=None): D.rectangle(q(x,y,x+w,y+h),fill=None if o else col(c,a),outline=col(c,a) if o else None,width=max(1,round((o or 0)*K*SS)))
def text(x,y,t,s,c=WH,f='m',a=1,an='la'): D.text(q(x,y),t,font=ft(f,s),fill=col(c,a),anchor=an)
def width(t,s,f): return ft(f,s).getlength(t)/K/SS
def circle(x,y,r,w,c=WH,a=1,a0=0,a1=360): D.arc(q(x-r,y-r,x+r,y+r),a0,a1,fill=col(c,a),width=max(1,round(w*K*SS)))
def rnd2(h,w,seed=0): return np.random.default_rng(seed).random((h,w),'f4')
def up(a,h=H,w=W): return np.asarray(Image.fromarray(a).resize((w,h),Image.BILINEAR))
def soft(a,r): return np.asarray(Image.fromarray((np.clip(a,0,1)*255).astype('u1')).filter(ImageFilter.GaussianBlur(r*K)),'f4')/255
def smear(a,k):    # one-sided horizontal streaks
    c=np.cumsum(np.pad(a,((0,0),(k,0))),1); return (c[:,k:]-c[:,:-k])/k
def glitch(t,x,y,size,c=WH,f='c',torn=.5,seed=1,track=0):
    "big title whose lower part is torn into shifted strips"
    r=random.Random(seed); F=ft(f,size); w=int(F.getlength(t))+int(80*K*SS); h=int(size*1.2*K*SS); m=Image.new('L',(w,h),0); ImageDraw.Draw(m).text((40*K*SS,size*1.0*K*SS),t,font=F,fill=255,anchor='ls'); a=np.array(m); ys=np.where(a.max(1)>0)[0]; y0,y1=ys[0],ys[-1]+1; u=max(1,round(size*.022*K*SS)); b=a.copy(); yy=y0
    while yy<y1:
        n=u*r.choice([1,1,2,2,3]); v=(yy-y0)/(y1-y0)
        if v>1-torn and r.random()<.8:   # move separate runs of this strip on their own
            xx=0
            while xx<w: k=int(r.uniform(.25,1.3)*size*K*SS); s=r.choice([0,0,0,1,-1,2,-2,3])*u*2; b[yy:yy+n,xx:xx+k]=np.roll(a[yy:yy+n],s,1)[:,xx:xx+k]; xx+=k
        elif v<.4 and r.random()<.1: b[yy:yy+n]=np.roll(a[yy:yy+n],r.choice([-2,2,4])*u,1)
        yy+=n
    for _ in range(9): k=int(r.uniform(.1,.4)*size*K*SS); xx=r.randrange(int(40*K*SS),w-k); yy=int(y0+(y1-y0)*r.uniform(.55,1)); b[yy:yy+u,xx:xx+k]=r.choice([0,255])
    z=Image.new('RGBA',L.size,(0,0,0,0)); z.paste(Image.new('RGBA',(w,h),col(c)),(int(x*K*SS-40*K*SS),int(y*K*SS-size*1.0*K*SS)),Image.fromarray(b)); under(z)
def emblem(x,y,r,w,c=WH):
    circle(x,y,r,w,c); p=[(x+r*.7*math.cos(math.radians(a)),y+r*.7*math.sin(math.radians(a))) for a in range(-90,270,60)]
    for a,b in((0,2),(2,4),(4,0),(0,1),(1,2),(2,3),(3,4),(4,5),(5,0)): line([p[a],p[b]],c,w)
    for a in((0,3),(1,4),(5,2)): pass
    D.polygon([tuple(q(*p[i])) for i in(1,3,5)],outline=None); line([p[1],p[3],p[5],p[1]],c,w*.45,.6)
    for v in p: D.ellipse(q(v[0]-w*.5,v[1]-w*.5,v[0]+w*.5,v[1]+w*.5),fill=col(c))
def tag(x,y,t,s,c=WH,ink=BK):
    w=width(t,s,'m')+s*.9; h=s*1.32; box(x,y-h-s*.75,w,h,c); D.polygon([tuple(q(*p)) for p in((x,y-s*.76),(x+s*.85,y-s*.76),(x,y))],fill=col(c)); text(x+s*.45,y-s*.75-h/2,t,s,ink,'m',an='lm')
WORDS=["systemd[1]: Reached target graphical.target","kwin_wayland: output HDMI-A-1 connected","plasmashell: loading local.custompanel","NetworkManager: state CONNECTED_GLOBAL","pipewire: node 47 linked","polkitd: rule set loaded","dbus-broker: ready, 212 names","kernel: x86_64 7.4.0-cachyos PREEMPT","sddm: session opened","bluez: adapter hci0 up"]
def micro(x,y,n,s=7,a=.55,w=250):
    for i in range(n):
        t=WORDS[(i*3+int(x))%len(WORDS)]
        while width(t,s,'r')>w: t=t[:-1]
        text(x,y+i*s*1.35,t,s,WH,'r',a)
def panel(x,y,w,h,t,n):
    tile(x-6,y-6,w+12,h+12,'panel',.35+(abs(x+w/2-960)<900 and y/1080*.9)+(x>960)*.12); box(x,y,w,h,BK,.93); box(x,y,w,h,WH,.4,1.1); box(x,y,w,20,WH); text(x+8,y+10,t,11.5,BK,'M',an='lm'); text(x+w-8,y+10,n,10,BK,'m',an='rm');
    for u,v in((0,0),(w,0),(0,h),(w,h)): line([(x+u-6 if u else x-5,y+v+(5 if v else -5)),(x+u+(5 if u else 6),y+v+(5 if v else -5))],WH,1.6,.9)
def grid():
    c=60
    for i in range(-1,33):
        x=i*c; line([(x,0),(x,1080)],WH,1.3,.15)
        for j in range(-1,19): y=j*c; line([(x,y),(x+c,y+c)],WH,1,.085); line([(x+c,y),(x,y+c)],WH,1,.085)
    for j in range(19): line([(0,j*c),(1920,j*c)],WH,1.3,.15)
    for i in range(33):
        for j in range(19): x,y=i*c,j*c; r=1.7; D.ellipse(q(x-r,y-r,x+r,y+r),fill=col(WH,.3))
    for _ in range(38):   # some triangles lit
        i,j,k=rg.randrange(32),rg.randrange(18),rg.randrange(4); x,y=i*c,j*c; m=(x+30,y+30); e=[(x,y),(x+c,y),(x+c,y+c),(x,y+c)]; D.polygon([tuple(q(*p)) for p in(e[k],e[(k+1)%4],m)],fill=col(CY if rg.random()<.22 else WH,rg.choice([.04,.07,.12])))
def flat(bg):  # overlay over background, then film-like scan texture
    a=Image.fromarray((np.clip(bg,0,1)*255).astype('u1')).convert('RGBA'); return Image.alpha_composite(a,L.resize((W,H),Image.LANCZOS)).convert('RGB')
Y,X=np.mgrid[0:H,0:W].astype('f4'); U=X/W; V=Y/H
if kind=='network':
    a=np.load(SRC+'scan.npy'); face,dist,pat=a[...,0],a[...,1],a[...,2]; h0,w0=face.shape
    dx=lambda z:np.abs(np.diff(z,axis=1,prepend=z[:,:1])); dy=lambda z:np.abs(np.diff(z,axis=0,prepend=z[:1]))
    e=np.clip((np.maximum(dx(face),dy(face))>.2)*.9+(np.maximum(dx(dist),dy(dist))/np.maximum(dist,.05)>.035)*.8,0,1).astype('f4'); far=np.clip(dist/2.2,0,1); sky=dist<.001
    pat=pat*np.clip(1.25-far,0,1); base=e*.75+pat*.55; base[sky&(e<.1)]=0
    # broken up like a poor scan: patches missing, dashes, sideways streaks
    f=lambda n,m,s:up(rnd2(n,m,s),h0,w0); patch=np.clip((f(9,16,1)*.6+f(36,64,2)*.4-.33)*3.2,0,1); dash=(f(h0//2,w0//14,3)>.42)*.75+.25; b=base*(.12+.88*patch)*dash
    st=smear(b*(f(h0//2,w0//40,5)>.72),int(70*K)); gl=np.roll(b,int(9*K),1)*.28+np.roll(b,-int(16*K),1)*.16
    img=b*.85+st*.9+gl; blurv=soft(img,5) ; img=img+blurv*.45
    img*=.38+.75*np.exp(-((V-.42)/.2)**2)+.25*(U>.5); hot=(f(h0//3,w0//9,8)>.987)*(e>.3)*1.0; img+=hot*.8
    img*=1-.72*np.exp(-(((U-.5)/.27)**2+((V-.5)/.1)**2)); img=np.clip(img,0,1)**.95
    bg=np.stack([img*.93,img*.96,img],2)+.012; first=bg
    # the net: a few huge facets and one heavy cable
    c=Image.new('L',(W,H),0); d=ImageDraw.Draw(c)
    def cab(P,w,v): d.line([(x*K,y*K) for x,y in P],fill=int(255*v),width=max(1,round(w*K)))
    N={'a':(1640,-20),'b':(1905,330),'c':(1705,350),'d':(1500,300),'e':(1600,742),'f':(1385,700),'g':(1790,745),'h':(1240,640),'i':(1345,810),'j':(250,262),'k':(470,165),'l':(690,415),'m':(385,560),'n':(560,850),'o':(205,905),'p':(905,690),'q':(110,560),'r':(780,250),'s':(1940,620),'t':(1130,215)}
    EDGES=[('a','c',2.4,.8),('a','d',3,.9),('a','b',1.6,.6),('d','c',3.4,.95),('c','b',3.2,.95),('d','e',2.4,.8),('c','e',2,.7),('b','g',2.6,.85),('c','g',1.6,.5),('e','g',4.5,.95),('d','f',1.4,.5),('f','e',2.4,.8),('f','h',1.4,.6),('h','i',1.8,.7),('i','f',1.3,.6),('g','s',3,.8),('b','s',1.3,.5),('j','k',2,.75),('k','l',1.6,.6),('j','m',1.6,.6),('m','l',1.2,.5),('m','n',1.8,.65),('n','p',2,.7),('p','h',1.4,.6),('n','o',2,.7),('o','m',1,.4),('q','j',1.2,.5),('q','m',1,.4),('q','o',1.3,.5),('k','r',1.8,.7),('r','l',1.3,.5),('r','t',1,.4),('t','d',1.2,.45)]
    for u,v,w,s in EDGES: cab([N[u],N[v]],w,s)
    DATA['nodes']=N; DATA['edges']=EDGES; DATA['cable']=[[-20,790],[1960,18]]
    for o,w,s in((0,15,.8),(-13,2.5,.8),(15,1.6,.6),(24,1,.4)): cab([(-20,790+o*1.6),(1960,18+o)],w,s)
    for v in N.values(): d.ellipse([(v[0]-3.5)*K,(v[1]-3.5)*K,(v[0]+3.5)*K,(v[1]+3.5)*K],fill=255)
    n=np.asarray(c,'f4')/255; g=np.asarray(c.filter(ImageFilter.GaussianBlur(9*K)),'f4')/255; p=max(1,round(1.6*K)); mesh=((Y//p)%2*.45+.55)*(.55+.6*up(rnd2(H//2,W//5,9))); fade=.35+.65*up((rnd2(7,12,12)>.25).astype('f4'))
    t=(n*mesh*1.05+g*.35)*fade; keep=1-.0*t; bg=bg*(1-np.clip(n*.7,0,1))[...,None]+t[...,None]*np.array([.06,.62,.9],'f4')
    sz=176; tt='PLASMA_'; w=width(tt,sz,'c'); glitch(tt,960-w/2,602,sz,seed=6); x=960-w/2; tile(x-60,452,w+150,196,'glitch',.7); OX=36; tile(60,50,290,130,'wipe',.5)
    micro(70,60,5,7.5,.6); line([(70,120),(330,120)],WH,1.6,.9); text(70,128,'Node 0x2F. Connected_ Active_ Scale at 21.3%.',7.5,WH,'r',.6); [box(70+u,150+v,k,2.2) for u,v,k in((0,0,30),(0,8,62),(68,8,10),(0,14,46))]
    OX=0; text(x+6,624,'CACHYOS  /  KDE',15,WH,'b',.95); box(x+6+width('CACHYOS  /  KDE',15,'b')+12,626,150,13,CY); text(x+6+width('CACHYOS  /  KDE',15,'b')+18,626,'SESSION  CONNECTED',10,BK,'b')
elif kind=='target':
    import json
    a=np.load(SRC+'map.npy')[...,0]; q0=np.load(SRC+'mapcode.npy'); face,dist,pat=q0[...,0],q0[...,1],q0[...,2]; f=lambda n,m,s:up(rnd2(n,m,s))
    dx=lambda z:np.abs(np.diff(z,axis=1,prepend=z[:,:1])); dy=lambda z:np.abs(np.diff(z,axis=0,prepend=z[:1])); a=np.clip(a-.004,0,3)
    e=np.clip((np.maximum(dx(face),dy(face))>.2)*.8+(np.maximum(dx(dist),dy(dist))/np.maximum(dist,.05)>.012)*.7,0,1).astype('f4')
    P=f(8,14,1)*.55+f(30,52,2)*.45; m=np.clip((P-.3)*3.2,0,1); mv=lambda z,x,y:np.roll(z,(int(y*K),int(x*K)),(0,1)); dash=(f(H//2,W//16,3)>.35)*.7+.3
    img=a**.78*.8*(.6+.55*m)*(1+pat*.75)+pat*(.05+.16*m)*dash+e*(.1+.3*m)*dash; ghost=mv(a,7,-5)*.17+mv(a,14,-10)*.1+mv(e,5,-9)*.16*m+mv(e,-10,-4)*.09*m
    br=np.clip(a-.4,0,1); streak=smear(br*(f(H//3,W//50,4)>.55),int(46*K)); img=img+ghost+streak*.9+br*.4*(1-pat*.6)
    b=soft(img,2.2); k=np.clip(np.hypot((U-.5)*1.05,(V-.5)*1.0)*2.1-.62,0,1); img=img*(1-k*.6)+b*k*.6; img=np.clip(img*(1.12-.35*k),0,1)**.9
    bg=np.stack([img*.97,img*.98,img],2)+.01; first=np.stack([(e*.34*dash+img*.16)*z for z in(.7,.9,1)],2)+.008
    O=json.load(open(SRC+'map.json')); mid=lambda o:(sum(p[0] for p in o[5:])/4,sum(p[1] for p in o[5:])/4); area=lambda o:abs((o[5][0]-o[7][0])*(o[6][1]-o[8][1])-(o[6][0]-o[8][0])*(o[5][1]-o[7][1]))/2
    # places kept free for the big blocks
    used=[(1318,356,440,356),(100,48,300,300),(100,770,420,232),(1444,770,372,232),(1444,48,372,186),(0,0,1920,22)]
    hit=lambda b:any(b[0]<u[0]+u[2] and b[0]+b[2]>u[0] and b[1]<u[1]+u[3] and b[1]+b[3]>u[1] for u in used)
    def frame(o,c=WH,w=1.2,al=.9,fill=0):
        T=[tuple(p) for p in o[5:]]; G=[tuple(p) for p in o[1:5]]
        if fill: z=Image.new('RGBA',L.size,(0,0,0,0)); ImageDraw.Draw(z).polygon([tuple(q(*p)) for p in T],fill=col(c,fill)); under(z)
        line(T+[T[0]],c,w,al); line(G+[G[0]],c,w*.7,al*.6); [line([u,v],c,w*.7,al*.7) for u,v in zip(G,T)]
    tgt=min((o for o in O if area(o)>1800),key=lambda o:math.dist(mid(o),(890,560))-(o[0]>=4)*160); tx,ty=mid(tgt); used.append((tx-125,ty-125,250,250))
    bg[:int(24*K)]*=.25; bg[:,:int(52*K)]*=np.linspace(.25,1,int(52*K),dtype='f4')[None,:,None]
    # ground survey: crosses, contour rings, coordinates
    for i in range(0,33):
        for j in range(0,18): x,y=i*60+30,j*60+30; line([(x-3,y),(x+3,y)],WH,.8,.3); line([(x,y-3),(x,y+3)],WH,.8,.3)
    for i in range(32): line([(i*60+30,0),(i*60+30,8 if i%4 else 16)],WH,1,.6); i%4==0 and text(i*60+35,8,f'{i*250+1000:05d}E',8,WH,'m',.65)
    for j in range(17): line([(0,j*60+30),(8 if j%3 else 16,j*60+30)],WH,1,.6); line([(1920,j*60+30),(1912 if j%3 else 1904,j*60+30)],WH,1,.6); j%3==0 and text(20,j*60+26,f'{9200-j*250:05d}N',8,WH,'m',.65)
    for rr,al in((190,.5),(330,.35),(480,.28),(640,.2)):
        D.ellipse(q(tx-rr,ty-rr*.62,tx+rr,ty+rr*.62),outline=col(CY if rr==190 else WH,al),width=max(1,round(1.1*K*SS))); text(tx+rr*.72,ty-rr*.62*.69-10,f'{rr*2} m',8.5,WH,'m',al+.35)
    # fine web between roofs, then the main routes
    R_=sorted([o for o in O if area(o)>260],key=lambda o:rg.random()); node=[]
    for o in R_:
        p=mid(o)
        if all(math.dist(p,n)>74 for n in node) and len(node)<120: node.append(p)
    for i,p in enumerate(node):
        for o in sorted(node,key=lambda o:math.dist(o,p))[1:4]:
            line([p,o],WH,.8,.24)
            if i%3==0: u=rg.random(); box(p[0]+(o[0]-p[0])*u-1.6,p[1]+(o[1]-p[1])*u-1.6,3.2,3.2,CY,.95)
    def route(P,w=2.2,a=.85,dots=True):
        DATA.setdefault('routes',[]).append([[round(z) for z in v] for v in P]); Q=[P[0]]
        for i in range(1,len(P)-1):
            A,B,C=map(np.array,P[i-1:i+2]); u=(A-B)/np.linalg.norm(A-B); v=(C-B)/np.linalg.norm(C-B); s=B+u*26; t=B+v*26; Q+=[tuple((1-z)**2*s+2*z*(1-z)*B+z*z*t) for z in np.linspace(0,1,9)]
        line(Q+[P[-1]],CY,w,a)
        for A,B in zip(P,P[1:]):
            n=max(1,int(math.dist(A,B)/46))
            for z in range(1,n): x,y=A[0]+(B[0]-A[0])*z/n,A[1]+(B[1]-A[1])*z/n; box(x-1.8,y-1.8,3.6,3.6,CY)
    route([(-10,170),(560,330),(1180,505),(1930,700)],2.8); route([(120,640),(215,515),(660,420),(1090,540),(1130,515)],2.2); route([(470,232),(720,300),(1260,462)],1.7,.7); route([(1700,520),(1830,70),(1930,50)],4); route([(1180,300),(1720,250),(1930,232)],2,.8); route([(880,1090),(1010,880),(1420,760),(1930,905)],2,.75); route([(-10,905),(300,700),(560,770),(1010,880)],1.4,.55); route([(tx,ty),(700,690),(560,770)],1.6,.8); route([(tx,ty),(1010,690),(1010,880)],1.6,.8)
    # surveyed buildings: outline, id, small read-out
    pick=[]; box_=lambda o:(min(p[0] for p in o[1:]),min(p[1] for p in o[1:]),max(p[0] for p in o[1:]),max(p[1] for p in o[1:]))
    for o in sorted(O,key=lambda o:-o[0]*900-area(o)-rg.random()*2200):
        p=mid(o)
        if len(pick)<46 and area(o)>420 and all(math.dist(p,mid(n))>86 for n in pick) and math.dist(p,(tx,ty))>110 and not hit((p[0]-20,p[1]-20,40,40)): pick.append(o)
    for o in O:   # big roofs must not outshine the target
        if o[0]>=4 and area(o)>5200 and o is not tgt:
            z=Image.new('L',(W,H),0); d_=ImageDraw.Draw(z); P_=[tuple(v*K for v in p) for p in o[1:]]
            for f_ in((4,5,6,7),(0,1,5,4),(1,2,6,5),(2,3,7,6),(3,0,4,7)): d_.polygon([P_[n] for n in f_],fill=255)
            bg*=(1-.8*np.asarray(z.filter(ImageFilter.GaussianBlur(1.5*K)),'f4')/255)[...,None]
    for i,o in enumerate(pick): frame(o,CY if i%6==0 else WH,1.5 if i%6==0 else 1,.95 if i%6==0 else .6,.22 if i%6==0 else 0)
    names=['NETWORK MGR','PIPEWIRE','KWIN','SESSION BUS','SYSTEMD','POLKIT','BLUETOOTH','BALOO','PLASMASHELL','WAYLAND','UDEV','DBUS BROKER','SDDM','JOURNALD','WIREPLUMBER','XWAYLAND','PORTAL','KDE CONNECT']; sizes=[25,27,31,29,30,21,22,18,26,24,17,19,23,18,16,17,20,18]; k=0
    order=sorted(pick,key=lambda o:(int(mid(o)[0]//330)*7+int(mid(o)[1]//230)*3)%11)
    left=[]
    for o in order:
        x0,y0,x1,y1=box_(o); x,y=mid(o)
        if k<len(names):
            s=sizes[k]; w=width(names[k],s,'m')+s*.9; b=(x-6,y-s*2.2-6,w+12,s*2.2+16)
            if b[1]>24 and b[0]>98 and b[0]+w<1812 and not hit(b): tag(x,y,names[k],s); tile(x-1,y-s*2.08,w+2,s*2.1,'pop',.45+x/1920*1.1); DATA.setdefault('tags',[]).append([round(x),round(y),names[k]]); used.append(b); k+=1; continue
        left.append(o)
    for i,o in enumerate(left):
        x0,y0,x1,y1=box_(o); x,y=mid(o); b=(x1+4,y-10,92,34)
        if hit(b) or x1>1720 or x<100: continue
        used.append(b); tile(x1+3,y-9,72,31,'pop',.6+x/1920*1.1); shade(x1+4,max(0,y-9),70,min(31,y+22),.14); line([(x,y),(x1+4,y)],WH,1,.9); box(x-2.2,y-2.2,4.4,4.4,CY if i%4==0 else WH); text(x1+8,y-6,f'B-{rg.randrange(1000,9999)}',9.5,WH,'M',.95); text(x1+8,y+5,f'{rg.choice(("OPEN","IDLE","LINKED","SCAN"))} {rg.randrange(10,99)}%',8.5,WH,'m',.9); box(x1+8,y+17,60,2.4,WH,.3); box(x1+8,y+17,rg.uniform(12,58),2.4,CY if i%4==0 else WH,.95)
    # the lock
    x,y=tx,ty; DATA['target']=[round(x),round(y)]; tile(x-124,y-124,248,248,'pop',1.2,.5); frame(tgt,CY,2.2,1,.25)
    for sx in(-1,1):
        for sy in(-1,1): line([(x+sx*92,y+sy*62),(x+sx*92,y+sy*92),(x+sx*62,y+sy*92)],WH,4.5)
    circle(x,y,58,2.2,CY); circle(x,y,70,1.4,WH,.9,200,330); circle(x,y,70,1.4,WH,.9,20,120); box(x-4,y-4,8,8,CY); [line([(x+u*58,y+v*58),(x+u*118,y+v*118)],WH,1.3,.8) for u,v in((1,0),(-1,0),(0,1),(0,-1))]
    for g in range(0,360,10): u,v=math.cos(math.radians(g)),math.sin(math.radians(g)); line([(x+u*76,y+v*76),(x+u*(82 if g%30 else 88),y+v*(82 if g%30 else 88))],WH,1.2,.75)
    shade(x-96,y+96,192,16,.12); shade(x-96,y-111,192,16,.12)
    text(x-92,y+98,'LOCK 0x2F',10.5,WH,'M'); text(x+92,y+98,'98.6%',10.5,CY,'M',an='ra'); text(x-92,y-108,'TARGET',10.5,CY,'M'); text(x+92,y-108,'Z +041',10.5,WH,'m',.8,'ra')
    line([(x+118,y),(1230,y),(1262,612),(1338,612)],WH,1.6,.9)
    r=1730
    for i,(t,c,ink) in enumerate((('host identified',BK,WH),('cachyos',CY,BK),('plasma session',CY,BK),('access granted',CY,BK))): s=52; w=width(t,s,'r')+34; box(r-w,376+i*80,w,75,c); tile(r-w,376+i*80,w,76,'slide',1.3+i*.12,[.54,.62,.72,.9][i]); text(r-15,376+i*80+37,t,s,ink,'r',an='rm')
    def panel(x,y,w,h,t,n): tile(x-1,y-1,w+3,h+3,'panel',.5+(x+OX)/1920*1.0); shade(x+OX,y,w,h,.05); box(x,y,w,h,BK,.93); box(x,y,w,h,WH,.45,1.1); box(x,y,w,19,WH); text(x+8,y+9.5,t,11,BK,'M',an='lm'); text(x+w-8,y+9.5,n,9.5,BK,'m',an='rm')
    OX=48   # profile
    panel(56,52,292,290,'TARGET PROFILE','ID 47')
    for i,(u,v) in enumerate((('HOST','cachyos'),('SYSTEM','CachyOS x86_64'),('DESKTOP','KDE Plasma 6'),('SESSION','Wayland'),('SHELL','fish'),('PANEL','local.custompanel'),('AUDIO','PipeWire'),('INIT','systemd'))): text(68,82+i*17,u,10,WH,'m',.55); text(140,82+i*17,v,10.5,WH,'M',.98); line([(68,96+i*17),(336,96+i*17)],WH,.7,.18)
    for i in range(54): v=4+30*abs(math.sin(i*.31)*math.sin(i*.11+.7))*rg.uniform(.6,1); box(68+i*5,262-v,3,v,CY if 20<i<28 else WH,.92)
    for i in range(54):
        for j in range(4): rg.random()<.6 and box(68+i*5,270+j*7,3.4,4.6,WH,rg.choice([.15,.35,.8]))
    text(68,306,'TRUST',10,WH,'m',.6); [box(120+k*9,307,6,10,CY if k<21 else WH,1 if k<21 else .25) for k in range(24)]; text(68,322,'SIGNATURE  A7:3F:0C:91:E2:5B:D8:14',9,WH,'m',.75)
    OX=-56   # sector map
    panel(1504,52,364,178,'SECTOR','C-04')
    for g in range(13):
        for h in range(5): rg.random()<.86 and [box(1514+g*27+u*12,78+h*29.5+v*13,rg.uniform(6,11),rg.uniform(7,12),WH,rg.choice([.1,.16,.3,.5])) for u in(0,1) for v in(0,1)]
    line([(1514,150),(1640,150),(1690,120),(1858,120)],CY,2); line([(1700,224),(1700,150),(1758,92)],CY,1.4,.8); box(1660,112,58,46,WH,1,1.6); box(1686,132,6,6,CY); text(1724,146,'YOU ARE HERE',9,WH,'M')
    OX=48   # log
    panel(56,774,412,224,'EVENT LOG','LIVE')
    ev=['link up    enp4s0  1000 Mb/s','session    c2 opened on seat0','kwin       2 outputs, 144 Hz','portal     screencast ready','polkit     rule matched','pipewire   48000 Hz, 32 bit','bluetooth  headset paired','baloo      index 184 203 files','plasma     theme applied','udev       device added','journal    rotated','dbus       212 names']
    for i,t in enumerate(ev): y=801+i*16; text(68,y,f'12:{4+i*4:02d}:{(i*23+11)%60:02d}',9.5,CY if i==8 else WH,'m',.95 if i==8 else .5); text(136,y,t,9.5,WH,'m',.95 if i==8 else .8); box(412,y+2,44,9,CY if i==8 else WH,1 if i==8 else rg.choice([.2,.35,.6]))
    OX=-56   # traffic
    panel(1504,774,364,224,'TRAFFIC','24 H')
    for g in range(1,8): line([(1504+g*45.5,794),(1504+g*45.5,934)],WH,.8,.14)
    for g in range(1,5): line([(1505,794+g*28),(1867,794+g*28)],WH,.8,.14)
    y1=[56+34*math.sin(i*.09)+20*math.sin(i*.23+1)+rg.uniform(-5,5) for i in range(120)]; [box(1507+i*3,932-v,2,v,WH,.32) for i,v in enumerate(y1)]; line([(1508+i*3,932-v) for i,v in enumerate(y1)],WH,1.5); line([(1508+i*3,914-v*.45-14*math.sin(i*.13)) for i,v in enumerate(y1)],CY,1.7)
    for i,(u,v) in enumerate((('IN','118 MB'),('OUT','24 MB'),('PEERS','6'),('DROP','0.02%'))): text(1514+i*90,944,u,9,WH,'m',.55); text(1514+i*90,957,v,13.5,WH,'M')
    [box(1514+k*8.6,981,5.6,8,CY if k<27 else WH,1 if k<27 else .25) for k in range(40)]
    OX=0
else:
    bg=np.zeros((H,W,3),'f4')+np.array([.012,.013,.015],'f4'); grid(); grid_ink=L.copy(); L.paste((0,0,0,0),(0,0,*L.size)); LX,RX,LW=104,1426,390
if kind=='boot':
    ex,ey=960,392; emblem(ex,ey,232,9)
    for a in range(0,360,5): u,v=math.cos(math.radians(a)),math.sin(math.radians(a)); line([(ex+u*252,ey+v*252),(ex+u*(262 if a%15 else 272),ey+v*(262 if a%15 else 272))],WH,1.4,.55)
    circle(ex,ey,286,1.2,WH,.35); circle(ex,ey,286,4,CY,1,-62,-18); circle(ex,ey,286,4,WH,1,140,166); circle(ex,ey,300,1,WH,.3,90,260)
    tile(ex-304,ey-330,608,660,'fade',1.25); t='CACHYOS_'; s=158; w=width(t,s,'c'); tile(960-w/2-60,712,w+170,162,'glitch',.8); tile(760,874,400,24,'wipe',1.1); glitch(t,960-w/2,838,s,seed=9); x0=960-w/2; text(960,866,'KDE PLASMA   /   WAYLAND SESSION',15,WH,'b',.9,'ma')
    # left: unit log, memory map, traffic
    panel(LX,70,LW,236,'BOOT SEQUENCE','01'); U_=['local-fs.target','systemd-udevd','dbus-broker','NetworkManager','pipewire','bluetooth','polkit','sddm','kwin_wayland','plasmashell','custompanel']
    for i,t in enumerate(U_): y=101+i*18; text(LX+12,y,f'{i*.213+.104:7.3f}',10.5,WH,'m',.5); text(LX+78,y,t,11.5,WH,'m',.92); [box(LX+212+k*7,y+3,4.5,8,WH,.85 if k<14-(i*5)%4 else .2) for k in range(14)]; box(LX+LW-66,y,54,14,CY if i>8 else WH,1); text(LX+LW-39,y+7,'ACTIVE' if i>8 else 'OK',9.5,BK,'M',an='mm')
    panel(LX,346,LW,250,'MEMORY MAP','02')
    for i in range(12):
        y=375+i*17.6; text(LX+12,y,f'{0x7f3a00+i*0x40:08x}',10,CY,'m',.95)
        for k in range(12): v=rg.randrange(256); text(LX+84+k*19,y,f'{v:02x}',10,WH,'m',.85 if v>150 else .38)
        for k in range(8): box(LX+316+k*8.5,y+1,6,9,CY if rg.random()<.1 else WH,rg.choice([.08,.2,.5,.95]))
    panel(LX,636,LW,196,'NETWORK FLOW','03'); y=746; px=[]
    for i in range(75): x=LX+12+i*4.9; v=abs(math.sin(i*.17)*math.sin(i*.053+1))*62*rg.uniform(.55,1)+2; box(x,y-v,2.6,v,CY if i in range(50,58) else WH,.95); box(x,y+3,2.6,v*.45,WH,.28)
    line([(LX+12,y+1),(LX+LW-12,y+1)],WH,1,.6); [text(LX+12+i*94,800,t,10,WH,'m',.6) for i,t in enumerate(('RX 118M','TX 24M','ERR 0','PEER 6'))]
    # right: scope, map of links, title stack
    panel(RX,70,LW,236,'SIGNAL','04')
    for g in range(1,10): line([(RX+g*40,92),(RX+g*40,304)],WH,1,.12)
    for g in range(1,6): line([(RX+2,92+g*36),(RX+LW-2,92+g*36)],WH,1,.12)
    for c1,am,fr,wd,al in((WH,58,.045,2.2,1),(CY,38,.083,1.8,1),(WH,20,.021,1,.45)): line([(RX+4+i*2,198+am*math.sin(i*fr+am)*math.sin(i*.016+.3)+rg.uniform(-2.5,2.5)) for i in range(192)],c1,wd,al)
    panel(RX,346,LW,250,'LINK MAP','05'); pts=[(RX+30+rg.random()*340,388+rg.random()*184) for _ in range(23)]
    for i,p in enumerate(pts):
        for o in sorted(pts,key=lambda o:math.dist(o,p))[1:4]: line([p,o],CY if i%5==0 else WH,1.8 if i%5==0 else 1,.95 if i%5==0 else .4)
    for i,p in enumerate(pts): z=4.5 if i%5==0 else 2.6; box(p[0]-z,p[1]-z,2*z,2*z,CY if i%5==0 else WH)
    tag(pts[0][0],pts[0][1]-6,'HOST',11); tag(pts[10][0],pts[10][1]-6,'GATEWAY',11)
    panel(RX,636,LW,196,'KEY EXCHANGE','06')
    for i in range(24):
        for j in range(9):
            if rg.random()<.62: box(RX+14+i*9.4,670+j*16.4,7.4,12.5,CY if rg.random()<.09 else WH,rg.choice([.1,.25,.6,1]))
    text(RX+LW-14,664,'100',58,WH,'c',an='ra'); text(RX+LW-14,742,'PERCENT',11,WH,'M',.7,'ra'); box(RX+LW-128,772,114,18,CY); text(RX+LW-71,781,'VERIFIED',11,BK,'M',an='mm'); [box(RX+LW-128+k*7.7,800,5,10,WH,.9 if k<13 else .3) for k in range(15)]
    # links from the panels to the mark
    for sx,y in((-1,203),(-1,470),(1,203),(1,470)): x1=LX+LW if sx<0 else RX; x2=960+sx*math.sqrt(max(0,300**2-(y-ey)**2)); line([(x1,y),(x1-sx*60,y),(x2+sx*20,y+(12 if y<300 else -12)),(x2,y+(12 if y<300 else -12))],WH,1.2,.6); box(x1-3-sx*60,y-3,6,6,CY)
    micro(LX,30,2,7.5,.55); micro(RX,30,2,7.5,.55); tile(LX,28,280,24,'wipe',.3); tile(RX,28,280,24,'wipe',.4);
    tile(556,910,812,40,'fade',1.2,.985); DATA['bar']=[560,930,800,16]; line([(560,916),(1360,916)],WH,1.2,.4)
    seg=[(560,260,CY),(824,180,CY),(1008,90,WH),(1102,42,WH),(1148,18,CY)]; [box(x,930,w,16,c) for x,w,c in seg]; tile(0,1016,920,16,'wipe',.2); box(0,1020,820,9,CY); box(826,1020,60,9,WH); box(892,1020,20,9,WH,.5); text(1360,930,'READY',14,WH,'M',.9,'ra')
if kind=='boot':
    # ---- second layer of detail
    def ringtext(x,y,r,t,s,c=WH,a=.6,a0=0,step=None):
        global L,D
        F=ft('m',s); n=len(t); st=step or math.degrees(s*.62/r)
        for i,ch in enumerate(t):
            g=a0+i*st; z=Image.new('RGBA',(int(s*2*K*SS),)*2,(*c,0)); ImageDraw.Draw(z).text((z.width/2,z.height/2),ch,font=F,fill=col(c,a),anchor='mm'); z=z.rotate(-g-90,Image.BICUBIC); u=x+r*math.cos(math.radians(g)); v=y+r*math.sin(math.radians(g)); L.alpha_composite(z,(int(u*K*SS-z.width/2),int(v*K*SS-z.height/2)))
        D=ImageDraw.Draw(L)
    HX=lambda n:''.join(rg.choice('0123456789ABCDEF') for _ in range(n))
    ringtext(ex,ey,208,'KDE PLASMA // WAYLAND SESSION // KWIN COMPOSITOR // LOCAL.CUSTOMPANEL // ',9.5,WH,.75,-172); ringtext(ex,ey,208,HX(4)+' '+HX(4)+' '+HX(4)+' '+HX(4)+' '+HX(4)+' '+HX(4)+' '+HX(4)+' '+HX(4),9.5,CY,.95,22)
    circle(ex,ey,196,1,WH,.45); circle(ex,ey,219,1,WH,.3)
    # the solid inside the mark: finer facets and construction lines
    p=[(ex+162.4*math.cos(math.radians(g)),ey+162.4*math.sin(math.radians(g))) for g in range(-90,270,60)]
    lerp=lambda a,b,t:(a[0]+(b[0]-a[0])*t,a[1]+(b[1]-a[1])*t)
    for tri in((0,2,4),(1,3,5)):
        for z in range(3):
            A,B,C=p[tri[z]],p[tri[(z+1)%3]],p[tri[(z+2)%3]]
            for k in range(1,8): line([lerp(A,B,k/8),lerp(A,C,k/8)],CY if tri[0] else WH,.9,.34 if tri[0] else .2)
    for k in range(6): line([(ex,ey),p[k]],WH,1,.4); line([p[k],(ex+(p[k][0]-ex)*1.2,ey+(p[k][1]-ey)*1.2)],WH,1,.5); text(ex+(p[k][0]-ex)*1.12+7,ey+(p[k][1]-ey)*1.12-5,f'V{k}',9,CY,'M')
    circle(ex,ey,34,2,CY); circle(ex,ey,44,1,WH,.6,30,200); circle(ex,ey,22,1,WH,.8); box(ex-4,ey-4,8,8,CY)
    for g in range(0,360,30): u,v=math.cos(math.radians(g)),math.sin(math.radians(g)); text(ex+u*322,ey+v*322,f'{(g+90)%360:03d}',9,WH,'m',.55,'mm') if abs(u)<.95 and v<.8 else None
    for g in range(0,360,2): u,v=math.cos(math.radians(g)),math.sin(math.radians(g)); line([(ex+u*286,ey+v*286),(ex+u*291,ey+v*291)],WH,.8,.35)
    tile(488,28,944,40,'wipe',.4)   # top ruler
    line([(490,56),(1430,56)],WH,1,.5)
    for k in range(95): line([(490+k*10,56),(490+k*10,50 if k%5 else 44)],WH,1,.6)
    for k in range(19): text(494+k*50,32,f'{k*.125:.3f}',8.5,WH,'m',.6)
    box(700,60,92,5,CY); box(1130,60,34,5,WH)
    def cap(x,y,w,t,n=''): text(x,y,t,10.5,WH,'M',.95); text(x+w,y,n,9,CY,'m',.95,'ra'); line([(x,y+15),(x+w,y+15)],WH,1,.6)
    X0,WD=508,138; X1=1274
    for x in(X0,X1):
        for i,(y,h) in enumerate(((78,120),(210,200),(488,172))): tile(x-6,y,WD+14,h,'panel',.75+i*.22+(x>960)*.12)
    cap(X0,82,WD,'THREADS','16')
    for k in range(16): v=rg.uniform(.25,1); x=X0+k*8.7; [box(x,166-j*6,6.4,4,CY if k in(5,11) else WH,.95 if j/11<v else .16) for j in range(11)]
    cap(X0,214,WD,'PROCESS TREE','PID')
    for i,(d,t,n) in enumerate(((0,'systemd',1),(1,'sddm',812),(2,'startplasma',1204),(3,'kwin_wayland',1231),(3,'plasmashell',1302),(4,'custompanel',1318),(3,'kded6',1290),(1,'pipewire',1110),(2,'wireplumber',1113),(1,'dbus-broker',640),(1,'polkitd',655))): y=236+i*15.5; d and line([(X0+d*8-5,y-4),(X0+d*8-5,y+6),(X0+d*8+1,y+6)],WH,.9,.5); text(X0+d*8+4,y,t,9.5,CY if t=='custompanel' else WH,'m',.95 if d>2 else .7); text(X0+WD,y,str(n),9,WH,'m',.45,'ra')
    cap(X0,492,WD,'LEVELS','dB')
    for k in range(7): x=X0+4+k*19.5; line([(x,518),(x,640)],WH,1,.3); [line([(x-3,518+j*12.2),(x+3,518+j*12.2)],WH,.8,.4) for j in range(11)]; y=520+rg.uniform(8,100); box(x-1.5,y,3,640-y,WH,.7); box(x-6,y-3,12,6,CY if k==3 else WH); text(x,646,('31','62','125','250','500','1k','2k')[k],8,WH,'m',.5,'ma')
    # right column
    cap(X1,82,WD,'LOAD','AVG')
    for i,(v,t) in enumerate(((.72,'CPU'),(.46,'MEM'))): x=X1+34+i*74; circle(x,144,30,6,WH,.18); circle(x,144,30,6,CY if i==0 else WH,1,-90,-90+360*v); text(x,144,f'{int(v*100)}',15,WH,'M',an='mm'); text(x,184,t,9,WH,'m',.6,'ma')
    cap(X1,214,WD,'MODULES','LOADED')
    for i,t in enumerate(('nvidia_drm','btrfs','xhci_pci','iwlwifi','snd_hda','zram','hid_generic','tcp_bbr','nvme','i2c_dev','kvm_intel')): y=236+i*15.5; box(X1,y+2,7,7,CY if i in(0,8) else WH,1 if i%4 else .5); text(X1+14,y,t,9.5,WH,'m',.85); [box(X1+94+k*6,y+3,4,5,WH,.8 if rg.random()<.6 else .2) for k in range(8)]
    cap(X1,492,WD,'SPECTRUM','Hz')
    for k in range(35): v=8+100*abs(math.sin(k*.21+.4))*math.exp(-k*.03)*rg.uniform(.6,1); box(X1+k*4.1,640-v,2.7,v,CY if 8<k<13 else WH,.9)
    line([(X1,641),(X1+WD,641)],WH,1,.7); [text(X1+i*44,646,t,8,WH,'m',.5) for i,t in enumerate(('60','1k','8k','20k'))]
    # extra read-outs inside the panels
    text(RX+10,98,'CH1  2.4 GHz',9.5,WH,'M'); text(RX+10,111,'CH2  5.0 GHz',9.5,CY,'M'); text(RX+LW-10,98,'SNR 41 dB',9.5,WH,'m',.7,'ra'); [box(RX+8+i*6.4,300-v,4.4,v,WH,.4) for i,v in enumerate([rg.uniform(3,24) for _ in range(58)])]
    for i in range(1,23,4): pts[i][0]<RX+300 and text(pts[i][0]+6,pts[i][1]+3,f'10.0.{i}.{(i*37)%250}',8.5,WH,'m',.6)
    text(LX+12,666,'enp4s0',10,WH,'M'); text(LX+LW-12,666,'1.0 Gb/s',10,CY,'M',an='ra'); [box(LX+12+i*4.9,816,3,5+5*(i%3==0),WH,.3+.5*(i%7==0)) for i in range(75)]
    # terminals along the bottom
    for x,t,n in((LX,'JOURNAL','07'),(RX,'SHELL','08')): panel(x,872,LW,134,t,n)
    for i,t in enumerate(WORDS[:7]): text(LX+12,898+i*15,f'{(i*.137+.92):.3f}',9.5,CY if i==2 else WH,'m',.95 if i==2 else .5); text(LX+58,898+i*15,t,9.5,WH,'m',.95 if i==2 else .75)
    for i,(t,c1) in enumerate((('> custom-panel status',WH),('  look      target',WH),('  splash    sequence, full',WH),('> systemctl --user is-active plasmashell',WH),('  active',CY),('> uname -r',WH),('  7.4.0-cachyos',WH))): text(RX+12,898+i*15,t,9.5,c1,'m',.95 if t[0]=='>' or c1==CY else .65)
    box(RX+122,988,6,11,WH)
    # status blocks under the progress bar
    for i,(u,v) in enumerate((('KERNEL','7.4.0'),('SESSION','WAYLAND'),('SCALE','1.75'),('OUTPUTS','2'),('UNITS','312 OK'),('FAILED','0'),('UPTIME','00:00:02'))): x=560+i*116; tile(x-1,958,110,45,'pop',1.2+i*.09); box(x,960,106,40,BK,.9); box(x,960,106,40,WH,.4,1); box(x,960,3,40,CY if i in(1,4) else WH); text(x+11,965,u,8.5,WH,'m',.55); text(x+11,978,v,13,WH,'M')
    for i in range(40): box(560+i*20.2,952,10 if i%4 else 16,1.6,WH,.5)
if kind=='reactor':
    LW=330; RX=1820-LW; HX=lambda n:''.join(rg.choice('0123456789ABCDEF') for _ in range(n))
    panel(LX,70,LW,220,'CORE STATUS','01')
    for i,(u,v,z) in enumerate((('TEMPERATURE','1184 K',.71),('PRESSURE','15.5 MPa',.62),('FLUX','3.2e13',.83),('COOLANT','291 L/s',.55),('FIELD','4.7 T',.9),('FUEL','96.4 %',.96))): y=100+i*30; text(LX+12,y,u,10,WH,'m',.6); text(LX+LW-12,y-2,v,12.5,WH,'M',1,'ra'); box(LX+12,y+17,LW-24,3,WH,.2); box(LX+12,y+17,(LW-24)*z,3,CY if i in(2,4) else WH)
    panel(LX,330,LW,210,'CONTROL RODS','02')
    for k in range(20): x=LX+16+k*15.2; v=.3+.6*abs(math.sin(k*.42+.5)); box(x,360,8,150,WH,.14); box(x,360,8,150*v,CY if k in(6,13) else WH,.95); box(x-2,360+150*v-3,12,6,WH); text(x+4,518,f'{k+1:02d}',7.5,WH,'m',.5,'ma')
    panel(LX,580,LW,210,'NEUTRON FLUX','03')
    for g in range(1,8): line([(LX+g*41,600),(LX+g*41,788)],WH,1,.12)
    for g in range(1,6): line([(LX+2,600+g*31),(LX+LW-2,600+g*31)],WH,1,.12)
    for i in range(104): v=20+120*math.exp(-((i-52)/19)**2)*rg.uniform(.82,1)+rg.uniform(0,14); box(LX+8+i*3.03,784-v,2,v,CY if 45<i<59 else WH,.92)
    panel(RX,70,LW,220,'COOLANT LOOP','04')
    P_=[(RX+30,130),(RX+120,130),(RX+120,200),(RX+210,200),(RX+210,120),(RX+300,120),(RX+300,250),(RX+30,250),(RX+30,130)]; line(P_,CY,3); line([(RX+120,200),(RX+120,250)],WH,1.5,.7); line([(RX+210,200),(RX+210,250)],WH,1.5,.7)
    for (x,y),t in zip(P_[:7],('PUMP A','VALVE','CORE','HEAT EX','TURBINE','COND','PUMP B')): box(x-7,y-7,14,14,BK); box(x-7,y-7,14,14,WH,1,2); text(x-11 if x>RX+290 else x+11,y-17,t,8.5,WH,'m',.85,'ra' if x>RX+290 else 'la')
    panel(RX,330,LW,210,'CORE MAP','05')
    for i in range(15):
        for j in range(15):
            d=math.hypot(i-7,j-7)
            if d<7.6: box(RX+18+i*12.4,356+j*12,10,9.6,CY if d<2.3 else WH,1 if d<2.3 else max(.12,1-d/8.5)*rg.uniform(.6,1))
    for i in range(9): text(RX+216,358+i*19,HX(4)+' '+HX(4),10,CY if i==3 else WH,'m',.95 if i==3 else .5+.1*(i%3))
    panel(RX,580,LW,210,'SAFETY LOG','06')
    for i,t in enumerate(('interlocks armed','grid synchronised','rods at 62 percent','coolant pressure stable','containment sealed','magnet quench test ok','plasma confinement ok','handover to desktop')): y=610+i*21.5; text(RX+12,y,f'{i*.31+.2:.2f}',10,WH,'m',.5); text(RX+54,y,t,11,WH,'m',.9); box(RX+LW-44,y+1,32,11,CY if i>5 else WH); text(RX+LW-28,y+6.5,'OK',8.5,BK,'M',an='mm')
    line([(LX,810),(LX+LW,810)],WH,1,.4); line([(RX,810),(RX+LW,810)],WH,1,.4)
def film(im):   # bloom and faint scan lines
    a=np.asarray(im,'f4')/255; g=np.asarray(im.filter(ImageFilter.GaussianBlur(7*K)),'f4')/255; p=max(1,round(K*1.5)); return Image.fromarray((np.clip((a+g*g*.16)*(1-.05*((Y//p)%2))[...,None],0,1)*255).astype('u1'))
A_=(2560,1440); ink=L
if kind in('boot','reactor'): L=Image.alpha_composite(grid_ink,ink)
dark=bg.copy()
for x,y,u,v,f in SHADE: dark[int(y*K):int(v*K),int(x*K):int(u*K)]*=f
if out!='-': film(flat(dark)).save(out,optimize=True)
save=lambda a,n:film(Image.fromarray((np.clip(a,0,1)*255).astype('u1'))).resize(A_,Image.LANCZOS).save(f'{ART}/{n}.jpg',quality=88,subsampling=0,optimize=True)
if kind in('network','target'): save(bg,kind); save(first,kind+'-first')
if kind=='boot': L=grid_ink; film(flat(bg)).resize(A_,Image.LANCZOS).save(ART+'/boot.jpg',quality=88,subsampling=0,optimize=True)
ink=ink.resize(A_,Image.LANCZOS); u=2560/1920; z=Image.new('RGBA',A_,(0,0,0,0)); d_=ImageDraw.Draw(z)
for a,b,x,y,f in SHADE: d_.rectangle([v*u for v in(a,b,x,y)],fill=(0,0,0,int(255*(1-f))))
ink=Image.alpha_composite(z,ink); ink.save(f'{ART}/{kind}-ink.png',optimize=True)
for x,y,w,h,*_ in TILES: ink.paste((0,0,0,0),tuple(int(v*u) for v in(x,y,x+w,y+h)))
ink.save(f'{ART}/{kind}-rest.png',optimize=True); json.dump({'tiles':TILES,**DATA},open(f'{SRC}{kind}.scene.json','w'))
