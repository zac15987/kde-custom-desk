"""Draws the wallpapers that have no splash screen of their own. Called by render.sh:
    extra.py globe|circuit|corridor|terrain|signal|daylight <wallpaper.png> [hall.png for corridor | chicago <art folder> <scene.json> for daylight]
land.json holds the coastlines of Natural Earth (public domain, naturalearthdata.com), rounded to 0.1 degree.
Positions are on a 1920 x 1080 sheet; what matters stays within x 100..1820, because a 16:10 screen cuts off the sides."""
import sys, os, math, random, json
import numpy as np, cairo
from PIL import Image, ImageDraw, ImageFilter
kind,OUT=sys.argv[1:3]; SRC=sys.argv[3] if len(sys.argv)>3 else None
W,H,K=3840,2160,2; WH=(.94,.95,.96); CY=(.094,.776,.94); BK=(.016,.02,.024); rg=random.Random(7); TAU=math.pi*2
sf=cairo.ImageSurface(cairo.FORMAT_RGB24,W,H); c=cairo.Context(sf); c.scale(K,K); c.set_source_rgb(*BK); c.paint(); c.set_line_join(cairo.LINE_JOIN_MITER)
mix=lambda a,b,u:a+(b-a)*u
cl=lambda v:max(0,min(1,v))
def line(P,col=WH,w=1,a=1,close=False,fill=None,fa=1):
    c.move_to(*P[0]); [c.line_to(*p) for p in P[1:]]
    if close: c.close_path()
    if fill: c.set_source_rgba(*fill,fa); c.fill_preserve()
    if w: c.set_line_width(w); c.set_source_rgba(*col,a); c.stroke()
    else: c.new_path()
def box(x,y,w,h,col=WH,a=1,o=0):
    c.rectangle(x,y,w,h); c.set_source_rgba(*col,a)
    if o: c.set_line_width(o); c.stroke()
    else: c.fill()
def ring(x,y,r,w=1,col=WH,a=1,a0=0,a1=TAU): c.new_sub_path(); c.arc(x,y,r,a0,a1); c.set_line_width(w); c.set_source_rgba(*col,a); c.stroke()
def dot(x,y,r,col=WH,a=1): c.new_sub_path(); c.arc(x,y,r,0,TAU); c.set_source_rgba(*col,a); c.fill()
def glow(x,y,r,col=CY,a=.5): g=cairo.RadialGradient(x,y,0,x,y,r); g.add_color_stop_rgba(0,*col,a); g.add_color_stop_rgba(1,*col,0); c.set_source(g); c.rectangle(x-r,y-r,2*r,2*r); c.fill()
def font(f,s): c.select_font_face(*{'m':('Adwaita Mono',0,0),'M':('Adwaita Mono',0,1),'r':('Liberation Sans',0,0),'b':('Liberation Sans',0,1)}[f]); c.set_font_size(s)
def wide(t,s,f='m'): font(f,s); return c.text_extents(t).x_advance
def text(x,y,t,s,col=WH,a=1,f='m',an=0): n=wide(t,s,f); c.set_source_rgba(*col,a); c.move_to(x-n*an,y+s*.36); c.show_text(t); return n   # y is the middle of the letters
def tag(x,y,t,s=17,col=WH,ink=BK,up=1):
    n=wide(t,s)+s*.9; h=s*1.36; b=y-s*.8 if up>0 else y+s*.8+h; box(x,b-h,n,h,col); line([(x,b-1),(x+s*.85,b-1),(x,y)] if up>0 else [(x,b-h+1),(x+s*.85,b-h+1),(x,y)],w=0,fill=col,close=True); text(x+s*.45,b-h/2,t,s,ink)
def words(x,y,rows,s=50,right=False):
    "lines of text, each on its own block"
    for i,(t,col,ink) in enumerate(rows): n=wide(t,s,'r')+s*.64; X=x-n if right else x; box(X,y+i*s*1.55,n,s*1.45,col); text(X+s*.32,y+i*s*1.55+s*.72,t,s,ink,1,'r')
def panel(x,y,w,h,t,n,bg=BK,ink=WH):
    box(x,y,w,h,bg,.93); box(x,y,w,h,ink,.45,1.1); box(x,y,w,20,ink); text(x+8,y+10,t,11.5,bg,1,'M'); text(x+w-8,y+10,n,10,bg,1,'m',1)
def ruler(col=WH,a=.6,top=True):
    for i in range(1,97): x=i*20; box(x,0,1,12 if i%5==0 else 6,col,a); i%10==0 and text(x+5,14,f'{i*125:05d}',8,col,a)
def noise(h,w,n,seed,octaves=5,gain=.5):
    "smooth hills, 0..1"
    r=np.random.default_rng(seed); z=np.zeros((h,w),'f4'); k=1
    for o in range(octaves):
        a=r.random((int(n*2**o*9/16)+4,int(n*2**o)+4),'f4'); z+=k*np.asarray(Image.fromarray(a).resize((w,h),Image.BICUBIC)); k*=gain
    z-=z.min(); return z/z.max()
def film():
    a=np.ndarray((H,W,4),'u1',sf.get_data())[...,2::-1].copy(); im=Image.fromarray(a); a=a.astype('f4')/255; g=np.asarray(im.filter(ImageFilter.GaussianBlur(14)),'f4')/255
    z=(a+g*g*.2)*(1-.05*((np.arange(H)//3)%2))[:,None,None]; Image.fromarray((np.clip(z,0,1)*255).astype('u1')).save(OUT,optimize=True)
def paint(a):   # a picture, h x w x 3, 0..1
    b=np.ndarray((H,W,4),'u1',sf.get_data()); sf.flush(); b[...,2::-1]=(np.clip(a,0,1)*255).astype('u1'); sf.mark_dirty()

def globe():
    X,Y,R=1210,548,432; lo0,la0=math.radians(119),math.radians(20)
    def v(lon,lat,r=1):
        o,a=math.radians(lon)-lo0,math.radians(lat); x,y,z=math.cos(a)*math.sin(o),math.sin(a),math.cos(a)*math.cos(o); y,z=y*math.cos(la0)-z*math.sin(la0),y*math.sin(la0)+z*math.cos(la0); return x*r,y*r,z*r
    at=lambda p:(X+p[0]*R,Y-p[1]*R)
    for _ in range(420): x,y=rg.uniform(0,1920),rg.uniform(0,1080); dot(x,y,rg.choice([.5,.6,.8,1.2]),WH,rg.uniform(.1,.6))
    for i in range(33): line([(i*60,0),(i*60,1080)],w=1,a=.045)
    for i in range(19): line([(0,i*60),(1920,i*60)],w=1,a=.045)
    M=Image.new('L',(3600,1800)); d=ImageDraw.Draw(M)
    shapes=json.load(open(os.path.join(os.path.dirname(os.path.abspath(__file__)),'land.json')))   # polygons: outline, then holes
    for poly in shapes:
        for n,r in enumerate(poly): d.polygon([((x+180)*10,(90-y)*10) for x,y in r],fill=0 if n else 255)
    M=np.asarray(M)>0; land=lambda lon,lat:M[min(1799,int((90-lat)*10)),int((lon+180)%360*10)%3600]
    # rings round the globe
    glow(X,Y,R*1.55,CY,.2); ring(X,Y,R+34,1,a=.5); ring(X,Y,R+62,1,a=.25); ring(X,Y,R+48,9,CY,.9,-2.2,-1.72); ring(X,Y,R+48,9,WH,.9,.5,.62); ring(X,Y,R+48,3,WH,.7,2.2,2.9)
    for i in range(360):
        a=i*TAU/360; r0=R+34; r1=r0+(14 if i%10==0 else 9 if i%5==0 else 5); line([(X+r*math.cos(a),Y+r*math.sin(a)) for r in(r0,r1)],w=1,a=.7 if i%5==0 else .35)
        if i%30==0: text(X+(R+80)*math.cos(a),Y+(R+80)*math.sin(a),f'{(i+90)%360:03d}',10,a=.6,an=.5)
    g=cairo.RadialGradient(X-120,Y-150,40,X,Y,R); g.add_color_stop_rgb(0,.055,.07,.085); g.add_color_stop_rgb(.8,.02,.027,.034); g.add_color_stop_rgb(1,.03,.09,.115); c.arc(X,Y,R,0,TAU); c.set_source(g); c.fill()
    for lat in range(-75,90,15):
        P=[v(q,lat) for q in range(-180,181,2)]; [line([at(a),at(b)],w=.9,a=.05+.17*a[2]) for a,b in zip(P,P[1:]) if a[2]>0 and b[2]>0]
    for lon in range(-180,180,15):
        P=[v(lon,q) for q in range(-90,91,2)]; [line([at(a),at(b)],w=.9,a=.05+.17*a[2]) for a,b in zip(P,P[1:]) if a[2]>0 and b[2]>0]
    N=noise(180,360,14,3,4); lat=-88
    while lat<88:   # land as rows of small squares, brighter where more goes on
        n=max(1,int(360*math.cos(math.radians(lat))/.95))
        for i in range(n):
            lon=-180+360*i/n; p=v(lon,lat)
            if p[2]<=.02 or not land(lon,lat): continue
            q=float(N[int(90-lat)%180,int(lon+180)%360]); b=cl((q-.3)*2.1)*(.35+.65*p[2]); s=(1.6+3.1*b)*(.55+.45*p[2]); x,y=at(p); hot=rg.random()<.022*b*2; box(x-s/2,y-s/2,s,s,CY if hot else WH,1 if hot else .2+.75*b)
        lat+=.95
    for poly in shapes:
        P=[v(x,y) for x,y in poly[0]]; [line([at(a),at(b)],w=1,a=.2+.45*a[2]) for a,b in zip(P,P[1:]) if a[2]>.02 and b[2]>.02]
    for poly in shapes:   # home
        if len(poly[0])<60 and all(119.9<x<122.2 and 21.7<y<25.5 for x,y in poly[0]): glow(*at(v(121,23.7)),46,CY,.8); line([at(v(x,y)) for x,y in poly[0]],WH,1.2,1,True,CY)
    ring(X,Y,R,2,CY,.85); ring(X,Y,R-3,1,WH,.3)
    C={'TOKYO':(139.7,35.7),'SINGAPORE':(103.8,1.3),'MUMBAI':(72.9,19.1),'SYDNEY':(151.2,-33.9),'SEOUL':(127,37.6),'DUBAI':(55.3,25.2),'PERTH':(115.9,-32),'TAIWAN':(121.2,24.1),'NOVOSIBIRSK':(82.9,55),'HELSINKI':(24.9,60.2),'ANCHORAGE':(-149.9,61.2),'NAIROBI':(36.8,-1.3),'AUCKLAND':(174.8,-36.9),'KATHMANDU':(85.3,27.7),'GUAM':(144.8,13.4)}
    def arc(a,b,w=1.6,col=CY,al=.9):
        A,B=np.array(v(*C[a])),np.array(v(*C[b])); t=math.acos(cl(float(A@B))) if A@B>0 else math.acos(float(A@B)); P=[]
        for i in range(61): u=i/60; q=(math.sin((1-u)*t)*A+math.sin(u*t)*B)/math.sin(t); P.append(q*(1+.36*t/2*math.sin(u*math.pi)))
        for i,(p,q) in enumerate(zip(P,P[1:])):
            if p[2]>0 or math.hypot(p[0],p[1])>1: line([at(p),at(q)],col,w,al)
        for u in(17,38): x,y=at(P[u]); (P[u][2]>0) and box(x-2.6,y-2.6,5.2,5.2)
    for a,b in(('TAIWAN','TOKYO'),('TAIWAN','SINGAPORE'),('TAIWAN','MUMBAI'),('SINGAPORE','SYDNEY'),('SINGAPORE','DUBAI'),('TOKYO','SYDNEY'),('TAIWAN','NOVOSIBIRSK'),('NOVOSIBIRSK','HELSINKI'),('TOKYO','ANCHORAGE'),('SINGAPORE','PERTH'),('MUMBAI','NAIROBI')): arc(a,b,2.2)
    for a,b in(('GUAM','TOKYO'),('GUAM','AUCKLAND'),('KATHMANDU','NOVOSIBIRSK'),('SEOUL','NOVOSIBIRSK'),('PERTH','NAIROBI')): arc(a,b,1.1,WH,.6)
    for k,q in C.items():
        p=v(*q)
        if p[2]<.04: continue
        x,y=at(p); glow(x,y,34 if k=='TAIWAN' else 22,CY,.6); k=='TAIWAN' and (ring(x,y,24,1.6),ring(x,y,37,1,WH,.6)); box(x-3.5,y-3.5,7,7); ring(x,y,11,1.3,CY)
        if k not in('SEOUL','KATHMANDU','GUAM','ANCHORAGE'): tag(x,y-4,k,26 if k=='TAIWAN' else 17 if k=='SINGAPORE' else 15,CY if k=='TAIWAN' else WH)
    for r,tilt,e,s in((1.33,-.42,.3,.8),(1.46,.5,.2,3.9)):   # satellites
        P=[(X+R*r*(math.cos(a)*math.cos(tilt)-e*math.sin(a)*math.sin(tilt)),Y+R*r*(math.cos(a)*math.sin(tilt)+e*math.sin(a)*math.cos(tilt)),math.sin(a)) for a in np.linspace(0,TAU,241)]
        for p,q in zip(P,P[1:]):
            if p[2]>0 or math.hypot(p[0]-X,p[1]-Y)>R: line([p[:2],q[:2]],w=1.2,a=.5)
        x,y,_=P[int(s/TAU*240)]; box(x-5,y-5,10,10); box(x-19,y-3,11,6,CY); box(x+8,y-3,11,6,CY)
    words(112,120,[('one network',WH,BK),('fifteen nodes',CY,BK),('no borders',CY,BK)],50)
    text(112,372,'LINK STATUS  STABLE',12,a=.7); box(112,388,330,1,a=.5); [box(112+i*8.4,398,5.4,12,CY if i<31 else WH,1 if i<31 else .3) for i in range(39)]
    panel(112,640,390,316,'ROUND TRIP','ms')
    for i,(n,t) in enumerate((('TAIWAN',2),('SEOUL',34),('TOKYO',41),('SINGAPORE',46),('GUAM',58),('PERTH',88),('MUMBAI',96),('SYDNEY',121),('DUBAI',133),('NOVOSIBIRSK',148),('NAIROBI',187),('HELSINKI',204))): y=680+i*22.5; text(124,y,n,12,a=.9); box(236,y-4,210,8,a=.14); box(236,y-4,t,8,CY if i==0 else WH,.95); text(490,y,str(t),12,f='M',an=1)
    text(1806,1010,'ORTHOGRAPHIC  20N 119E',10,a=.55,an=1); ruler(a=.4)

def circuit():
    for x in range(0,1920,12):
        for y in range(0,1080,12): box(x,y,1.2,1.2,a=.1)
    X,Y,Q=960,512,226; p=6.6
    def bundle(side,pos,to,n,start,ends,col,a,w):
        s=1 if to>pos else -1
        for i in range(n):
            o=(i-(n-1)/2)*p; d=start-s*o*.414; S=abs(to-pos); L=ends[i%len(ends)]; P=[(Q+16,pos+o),(d,pos+o),(d+S,to+o),(max(L,d+S+6),to+o)]
            T={'l':lambda u,t:(X-u,Y+t),'r':lambda u,t:(X+u,Y+t),'t':lambda u,t:(X+t,Y-u),'b':lambda u,t:(X+t,Y+u)}[side]; P=[T(*q) for q in P]; line(P,col,w,a)
            if L<1000: x,y=P[-1]; dot(x,y,3.4,col,a); dot(x,y,1.5,BK)
    for lay,al in((0,.17),(1,.8)):   # a dim lower layer, then the top one
        for side in 'lrtb':
            m=9; far=1040 if side in 'lr' else 620
            for b in range(m):
                u=(b-(m-1)/2); pos=u*2*Q/m*.94+(0 if lay else 14); to=u*(118 if side in 'lr' else 88)+(0 if lay else 33); n=rg.choice([3,4,5,5]) if lay else 6
                L=[rg.uniform(.45,.98)*far for _ in range(n)] if rg.random()<.5 else [far+60]; cyan=lay and rg.random()<.2
                bundle(side,pos,to,n,Q+rg.choice([38,44]),L,CY if cyan else WH,1 if cyan else al*rg.uniform(.55,1),1.5 if lay else 1.2)
    for _ in range(190):   # small parts
        x,y=rg.uniform(280,1640),rg.uniform(40,1040)
        if abs(x-X)<Q+70 and abs(y-Y)<Q+70: continue
        f=rg.random()<.5; al=rg.choice([.35,.6,.9]); a,b=(16,8) if f else (8,16); box(x-2,y-2,a+4,b+4,BK); box(x,y,a,b,WH,.12)
        for k in(0,1): box(x+k*11*f,y+k*11*(not f),5 if f else 8,8 if f else 5,WH,al)
    def chip(x,y,w,h,t,sub,side='x',col=WH):
        n=int((h if side=='x' else w)/11)
        for i in range(n):
            for s in(0,1): (box(x-9+s*(w+9),y+8+i*(h-16)/n,9,5,a=.85) if side=='x' else box(x+8+i*(w-16)/n,y-9+s*(h+9),5,9,a=.85))
        box(x,y,w,h,BK); box(x,y,w,h,col,.9,1.6); box(x+5,y+5,w-10,h-10,WH,.18,1); dot(x+14,y+14,3,WH,.8); text(x+w/2,y+h/2-8,t,15,f='M',an=.5); text(x+w/2,y+h/2+12,sub,10,a=.6,an=.5)
    for i in range(4): chip(150,90+i*232,112,176,'DDR5',f'BANK {i}'); chip(1658,90+i*232,112,176,'NVME' if i%2 else 'GDDR',f'LANE {i*4}-{i*4+3}')
    for i in range(6): x=640+i*110; box(x,62,60,52,BK); box(x,62,60,52,WH,.8,1.4); ring(x+30,88,17,1.3,a=.7); text(x+30,88,'R15',10,an=.5)
    chip(420,868,196,92,'WI-FI 7','2.4 / 5 / 6 GHz','y'); chip(1300,868,196,92,'TPM 2.0','SEALED','y',CY); chip(452,96,120,96,'BIOS','32 MB','y'); chip(1366,96,120,96,'USB4','40 Gb/s','y')
    # package and die
    glow(X,Y,430,CY,.2); box(X-Q-16,Y-Q-16,2*Q+32,2*Q+32,BK); box(X-Q-16,Y-Q-16,2*Q+32,2*Q+32,WH,1,3)
    for i in range(52): u=-Q-6+i*(2*Q+12)/51; [box(X+u-2,Y+s*(Q+8)-3,4,6,a=.85) for s in(-1,1)]; [box(X+s*(Q+8)-3,Y+u-2,6,4,a=.85) for s in(-1,1)]
    line([(X-Q-16,Y-Q+12),(X-Q+12,Y-Q-16),(X-Q-16,Y-Q-16)],w=0,close=True,fill=CY)
    def cells(x,y,w,h,k,col):   # rows of logic
        if k=='mem':
            nx,ny=max(2,int(w/13)),max(2,int(h/9))
            for i in range(nx):
                for j in range(ny): box(x+i*w/nx+1,y+j*h/ny+1,w/nx-2,h/ny-2,col,rg.choice([.2,.28,.4,.62]))
        else:
            yy=y
            while yy<y+h-3:
                xx=x
                while xx<x+w-2: n=min(rg.choice([2,3,5,8,13]),x+w-xx); rg.random()<.85 and box(xx,yy,n-1,2.7,col,rg.choice([.15,.3,.5,.9])); xx+=n
                yy+=4.2
    def block(x,y,w,h,t,k='log',col=WH):
        x+=X-Q;y+=Y-Q; box(x,y,w,h,BK); cells(x+4,y+4,w-8,h-8,k,col); box(x,y,w,h,col,.95,1.6)
        if t: n=wide(t,12,'M')+12; box(x+w/2-n/2,y+h/2-10,n,20,col if col==CY else BK); col!=CY and box(x+w/2-n/2,y+h/2-10,n,20,WH,.9,1); text(x+w/2,y+h/2,t,12,BK if col==CY else WH,1,'M',.5)
    for i in range(4): block(8+i*68,8,62,104,f'CPU {i}'); block(8+i*68,196,62,104,f'CPU {i+4}')
    block(8,118,266,72,'L3 CACHE 32 MB','mem'); block(282,8,162,176,'GPU'); block(282,190,162,110,'NPU','mem',CY); block(8,308,120,66,'DDR PHY','mem'); block(134,308,140,66,'FABRIC'); block(282,308,162,66,'DISPLAY'); block(8,380,90,64,'PCIE','mem'); block(104,380,90,64,'USB'); block(200,380,120,64,'MEDIA'); block(326,380,118,64,'SECURE','mem')
    for t,(x,y),(u,w) in(('SCHEDULER',(X-Q+24,Y-Q+24),(612,250)),('COMPOSITOR',(X+Q-24,Y-Q+40),(1244,262)),('WORKLOAD 61%',(X+Q-24,Y+30),(1262,560)),('INTERCONNECT',(X-Q+22,Y+Q-22),(560,790))): line([(x,y),(u,w)],w=1.6,a=.95); dot(x,y,4,CY); tag(u,w,t,18,CY if '%' in t else WH)

def corridor():   # a photograph should look like one: no scan lines, a little grain and glare, few labels
    im=Image.open(SRC).convert('RGB'); a=np.asarray(im,'f4')/255; g=np.asarray(im.filter(ImageFilter.GaussianBlur(26)),'f4')/255; a=1-(1-a)*(1-.16*g*g); a=np.clip(a,0,1)**.9
    y,x=np.mgrid[0:H,0:W].astype('f4'); a*=(1-.2*(((x/W-.5)/.62)**2+((y/H-.5)/.75)**2))[...,None]; a+=np.random.default_rng(2).normal(0,.008,(H,W,1)); paint(a)
    # the camera of hall.py, so that the marks sit on the racks
    e=np.array([-.1,0,1.3]); f=np.array([.14,8,1.2])-e; f/=np.linalg.norm(f); rt=np.cross(f,[0,0,1]); rt/=np.linalg.norm(rt); up=np.cross(rt,f); L=1920*24/36
    def at(x,y,z): d=np.array([x,y,z])-e; k=d@f; return 960+L*(d@rt)/k,540-L*(d@up)/k
    face=lambda sd,i,q,z:at(sd*.62,-.9+(i+q)*.6,z)   # on rack i: q across it, z metres up
    def frame(sd,i,z0,z1,col,a=.9,q0=.05,q1=.95,k=.16):   # corners round a part of a rack, and a thin line between them
        P=[face(sd,i,q0,z0),face(sd,i,q1,z0),face(sd,i,q1,z1),face(sd,i,q0,z1)]; line(P+P[:1],col,1,a*.45)
        for n in range(4):
            for m in(n-1,(n+1)%4): (x,y),(u,v)=P[n],P[m]; g=min(k,26/max(1,math.hypot(u-x,v-y))) if k<.2 else k; line([(x,y),(x+(u-x)*g,y+(v-y)*g)],col,3.2,a)
        return P
    # rack numbers, smaller with distance
    for sd,name in((-1,'A'),(1,'B')):
        for i,sz in((4,25),(5,21),(6,17),(8,13)):
            if (sd,i)==(-1,8): continue   # behind the backup label
            x,y=face(sd,i,.1 if sd<0 else .9,1.8); box(x-3,y-3,6,6,WH); tag(x,y-3,f'{name}-{i+1:02d}',sz)
    # what the racks hold
    P=frame(1,4,.98,1.62,CY); glow(*face(1,4,.5,1.3),90,CY,.16); tag(P[3][0],P[3][1]-4,'/HOME',36,CY)
    P=frame(1,3,1.17,1.40,WH,q0=.22); tag(P[2][0],P[2][1]-4,'ARRAY 03',26)
    P=frame(-1,3,1.1,1.42,WH,.8); tag(P[3][0],P[3][1]-4,'DATABASE',28)
    P=frame(-1,4,.62,.9,WH,.7); tag(P[3][0],P[3][1]-4,'CACHE',24)
    home=frame(-1,7,1.0,1.6,CY)[3]
    # the copy on its way: from /home up into the tray, over the aisle, down to the backup
    way=[(.6,1.64,1.62),(.6,1.64,2.4),(.6,3.6,2.4),(-.6,3.6,2.4),(-.6,3.6,1.6)]; pts=[]
    for a,b in zip(way,way[1:]): pts+=[at(*(np.array(a)+(np.array(b)-a)*t)) for t in np.linspace(0,1,30)]
    line(pts,CY,9,.16); line(pts,CY,2.4,.95); [box(pts[n][0]-4,pts[n][1]-4,8,8,WH) for n in(12,38,52,71,84,101)]; tag(*pts[74],'SNAPSHOT 0412',22); tag(home[0],home[1]-3,'BACKUP',24,CY)
    for m in(4,6,9): (x,y),(u,v)=at(-.56,m,0),at(.56,m,0); line([(x,y),(x+(u-x)*.14,y)],w=2,a=.9); line([(u-(u-x)*.14,v),(u,v)],w=2,a=.9); text((x+u)/2,y,f'{m:02d} M',max(13,60/m+6),f='M',an=.5,a=.9)
    x,y=at(0,17.1,1.1); ring(x,y,26,1.6); ring(x,y,36,1,WH,.5); tag(x+18,y-18,'EXIT',19)
    words(112,846,[('nothing is lost',WH,BK),('it is only stored',CY,BK)],46)
    panel(1452,846,356,166,'/HOME','ENCRYPTED')
    for i,(k,v) in enumerate((('USED','1.24 TB'),('FREE','0.76 TB'),('LAST BACKUP','00:12 AGO'))): text(1470,896+i*28,k,16,a=.7); text(1790,896+i*28,v,17,f='M',an=1)
    [box(1470+i*8.05,978,5.6,14,CY if i<25 else WH,1 if i<25 else .3) for i in range(40)]

def terrain():
    h=noise(H,W,3.2,19,6,.46); yy,xx=np.mgrid[0:H,0:W].astype('f4'); u,v=xx/W,yy/H
    for a,b,s,k in((.60,.40,.15,.62),(.27,.66,.11,.36),(.83,.74,.09,.32),(.36,.24,.09,.26)): h+=k*np.exp(-(((u-a)*16/9)**2+(v-b)**2)/2/s**2)
    h=(h-h.min())/(h.max()-h.min()); gy,gx=np.gradient(h); g=np.hypot(gx,gy)+1e-7
    def lines(n,w): f=h*n; d=np.abs(f-np.round(f))/(g*n); return np.clip(w/2+.5-d,0,1)
    fine=lines(64,1.5)*np.clip(1.3-g*64*1.6,.15,1); thick=lines(12.8,3.4); lit=np.clip((-gx*.7-gy*.7)*560+.34,0,1)
    dotm=(((xx//1)%8<2)&((yy//1)%8<2))*np.clip((h-.25)*1.1,0,.6)*(.25+lit); lake=h<.2
    img=(fine*.42+thick*.62)*(.24+.9*h+.35*lit)+dotm*.42+h**2*.075*lit; img[lake]*=.0; hatch=((xx+yy)%14<1.6)*lake*.24; shore=np.clip(2.2-np.abs(h-.2)/g,0,1)
    z=np.stack([img*.95,img*.97,img],2)+np.array(BK,'f4'); z+=hatch[...,None]*np.array(CY,'f4')+shore[...,None]*np.array(CY,'f4')*.9; paint(z)
    for i in range(1,17): x=i*120; line([(x,0),(x,1080)],w=1,a=.1); text(x+5,1066,f'{120+i:03d} E',9,a=.5)
    for i in range(1,9): y=i*120; line([(0,y),(1920,y)],w=1,a=.1); [line([(j*120-6,y),(j*120+6,y)],w=1.2,a=.7) for j in range(1,16)]; [line([(j*120,y-6),(j*120,y+6)],w=1.2,a=.7) for j in range(1,16)]
    H2=np.asarray(Image.fromarray(h).resize((480,270),Image.BILINEAR)); peaks=[]
    for f in np.argsort(-H2.ravel())[:40000]:
        j,i=divmod(int(f),480); x,y=i*4+2,j*4+2
        if 130<x<1700 and 110<y<960 and not (x>1240 and y>700) and all(math.hypot(x-a,y-b)>165 for a,b,_ in peaks) and H2[max(0,j-6):j+7,max(0,i-6):i+7].max()<=H2[j,i]+1e-6: peaks.append((x,y,float(H2[j,i])))
        if len(peaks)>=11: break
    # the way up: always the gentlest step (Dijkstra on a coarse grid)
    import heapq
    def way(a,b):
        s,e=(int(a[1]/4),int(a[0]/4)),(int(b[1]/4),int(b[0]/4)); D={s:0}; prev={}; q=[(0,s)]
        while q:
            d,n=heapq.heappop(q)
            if n==e: break
            if d>D[n]: continue
            for dj in(-2,-1,0,1,2):
                for di in(-2,-1,0,1,2):
                    m=(n[0]+dj,n[1]+di)
                    if (dj or di) and 0<=m[0]<270 and 0<=m[1]<480: k=d+math.hypot(dj,di)*(1+(500*abs(H2[m]-H2[n])/math.hypot(dj,di))**1.6+(30 if H2[m]<.21 else 0)); k<D.get(m,9e9) and (D.__setitem__(m,k),prev.__setitem__(m,n),heapq.heappush(q,(k,m)))
        P=[e]
        while P[-1]!=s: P.append(prev[P[-1]])
        P=np.array([(i*4+2,j*4+2) for j,i in P[::-1]],'f4'); k=np.ones(9)/9; Q=np.stack([np.convolve(np.pad(P[:,n],4,'edge'),k,'valid') for n in(0,1)],1); return [tuple(map(float,q)) for q in Q]
    top=peaks[0]; left=min(peaks[1:],key=lambda q:q[0]-q[2]*300); right=max(peaks[1:],key=lambda q:q[0]+q[2]*300)
    for a,b,w in(((60,1010),left,3.4),(left,top,3.4),(top,right,2)):
        P=way(a,b); line(P,BK,w+5,.75); c.set_dash([] if w>3 else [9,6]); line(P,CY,w); c.set_dash([])
        for q in P[8::16]: w>3 and (dot(*q,3.6,BK),dot(*q,2.4))
    names=['MOUNT /','MOUNT /HOME','MOUNT /BOOT','MOUNT /VAR','MOUNT /USR','MOUNT /DATA','MOUNT /OPT','MOUNT /TMP','MOUNT /PROC','MOUNT /DEV','MOUNT /SRV']
    for i,(x,y,e) in enumerate(peaks): line([(x-8,y+6),(x+8,y+6),(x,y-9)],w=0,close=True,fill=CY if i==0 else WH); s=30 if i==0 else max(14,24-i); tag(x,y-12,names[i],s,CY if i==0 else WH); t=f'{int(600+e*3352):,} m'.replace(',',' '); n=wide(t,12,'M'); box(x+13,y-7,n+8,16,BK,.85); text(x+17,y+1,t,12,f='M')
    x,y,_=top; [ring(x,y,r,1.3,CY if r==60 else WH,a) for r,a in((60,1),(104,.5),(150,.3))]; [line([(x+a*60,y+b*60),(x+a*104,y+b*104)],w=1.4,a=.9) for a,b in((1,0),(-1,0),(0,1),(0,-1))]
    # cross section along the way
    panel(1424,796,384,176,'CROSS SECTION','y = 540'.upper()); r=np.asarray(H2[135]); P=[(1436+i*.75,956-float(r[i])*118) for i in range(480)]; line([(1436,960)]+P+[(1795,960)],w=0,close=True,fill=WH,fa=.18); line(P,w=1.6); [line([(1425,830+i*26),(1807,830+i*26)],w=.8,a=.15) for i in range(5)]
    i=int(top[0]/4); line([(1436+i*.75,820),(1436+i*.75,960)],CY,1.5)

def signal():
    n=58; r=np.random.default_rng(11); xs=np.linspace(-1,1,900)
    for i in range(n):
        u=i/(n-1); y=300+660*u**1.55; w=760+640*u**1.3; amp=32+175*math.exp(-((u-.56)/.2)**2)+40*u; env=np.exp(-(xs/.46)**4)*.94+.02
        z=np.zeros_like(xs)
        for k in range(26): m,s=r.normal(0,.27),r.uniform(.008,.05); z+=r.random()**2.4*np.exp(-((xs-m)/s)**2)
        z+=np.convolve(r.random(900+8),np.ones(9)/9,'valid')*.14; mid=np.exp(-((xs-.08)/.16)**2); z=z*env*(.5+1.0*mid)*amp*.62; hot=i==34; z*=1.35 if hot else 1; a=.16+.84*u**.8
        P=[(960+x*w,y-q) for x,q in zip(xs.tolist(),z.tolist())]; c.move_to(P[0][0],y+40); [c.line_to(*p) for p in P]; c.line_to(P[-1][0],y+40); c.set_source_rgb(*BK); c.fill()
        g=cairo.LinearGradient(960-w,0,960+w,0); col=CY if hot else WH; [g.add_color_stop_rgba(s,*col,q*(1 if hot else a)) for s,q in((0,0),(.2,.55),(.35,1),(.65,1),(.8,.55),(1,0))]; [c.line_to(*p) for p in P]; c.set_source(g); c.set_line_width(3.2 if hot else 1.2+.9*u); c.stroke()
        if hot: j=int(np.argmax(z)); hx,hy=P[j]; hold=(hx,hy)
    x,y=hold; glow(x,y,60,CY,.6); box(x-4.5,y-4.5,9,9); tag(x,y-5,'CARRIER FOUND',20,CY); text(112,112,'5.180 GHz',30,f='M'); box(112,146,330,1.4,a=.8); [box(112+i*16.5,146,1.2,11 if i%5==0 else 6,a=.8) for i in range(21)]; box(270,139,30,14,CY); text(112,176,'CHANNEL 36   80 MHz   -41 dBm',12,a=.65)

def daylight():
    """The splash screen of the same name shows this picture in layers, so they are written as well: <art folder> <scene.json>"""
    global c,sf
    ART,SCENE=sys.argv[4:6]; INK=(.043,.047,.055); SEA=(0,.56,.76); day=Image.open(SRC+'/day.jpg'); when=Image.open(SRC+'/when.png')
    under,uc=sf,c; sf=cairo.ImageSurface(cairo.FORMAT_ARGB32,W,H); c=cairo.Context(sf); c.scale(K,K); tiles=[]
    P=[('WAYLAND',964,505),('SYSTEMD',1200,242),('KWIN',1553,218),('PIPEWIRE',752,304),('POLKIT',1506,451),('BLUETOOTH',590,572),('NETWORK MGR',1230,836),('DBUS BROKER',1620,757),('UDEV',898,182),('PLASMASHELL',530,398),('PORTAL',165,262)]; hx,hy=P[0][1:]
    for i in range(34):   # registration marks
        x,y=rg.uniform(110,1800),rg.uniform(60,1040); r=rg.choice([3,4,5])
        if x<760 and y>760 or any(abs(x-q[1]-40)<90 and abs(y-q[2]+15)<50 for q in P): continue
        box(x-r,y-.8,2*r,1.6,INK,.85); box(x-.8,y-r,1.6,2*r,INK,.85); i%5==0 and text(x+9,y-13,f'{rg.randrange(7,97):02d}',13,INK,.85,'b')
    for n,x,y in P[1:]: mx,my=(x+hx)/2,min(y,hy)-60; c.move_to(hx,hy); c.curve_to(mx,my,mx,my,x,y); c.set_source_rgba(*SEA,1); c.set_line_width(2.6); c.stroke()
    ring(hx,hy,30,3,SEA); ring(hx,hy,48,1.6,INK)
    data=[]
    for i,(n,x,y) in enumerate(P):
        s=26 if i==0 else 17; box(x-5,y-5,10,10,INK); box(x-2.5,y-2.5,5,5,WH); tag(x,y-5,n,s,INK if i else CY,WH if i else INK); w=wide(n,s)+s*.9
        tiles.append([round(x-7),round(y-5-s*2.2),round(w+9),round(s*2.2+12),'flick',0,0]); data.append([n,x,y,s,round(when.getpixel((x,min(1079,y+6)))/255,3)])
    for i,(t,col,ink) in enumerate((('good morning',INK,WH),('everything is running',CY,INK))): words(112,800+i*78,[(t,col,ink)],50); tiles.append([112,800+i*78,round(wide(t,50,'r')+33),73,'bar',0,0])
    a=np.ndarray((H,W,4),'u1',sf.get_data())[...,[2,1,0,3]].astype('f4'); a[...,:3]=np.clip(a[...,:3]*255/np.maximum(a[...,3:],1),0,255); ink=Image.fromarray(a.astype('u1')); full=day.convert('RGBA'); full.alpha_composite(ink)
    sf,c=under,uc; paint(np.asarray(full.convert('RGB'),'f4')/255)
    A=(2560,1440); day.resize(A,Image.LANCZOS).save(ART+'/daylight.jpg',quality=90,subsampling=0,optimize=True); Image.open(SRC+'/night.jpg').resize(A,Image.LANCZOS).save(ART+'/daylight-first.jpg',quality=88,subsampling=0,optimize=True); when.save(ART+'/daylight-when.png',optimize=True)
    ink=ink.resize(A,Image.LANCZOS); ink.save(ART+'/daylight-ink.png',optimize=True)
    for x,y,w,h,*_ in tiles: ink.paste((0,0,0,0),tuple(round(v*4/3) for v in(x,y,x+w,y+h)))
    ink.save(ART+'/daylight-rest.png',optimize=True); json.dump({'tiles':tiles,'points':data},open(SCENE,'w'))
globals()[kind]()
if kind in('daylight','corridor'): Image.fromarray(np.ndarray((H,W,4),'u1',sf.get_data())[...,2::-1].copy()).save(OUT,optimize=True)
else: film()
